"""Controller-side checkpoints and isolated replays for blinded R field studies."""
import argparse
import csv
import ctypes
import errno
import hashlib
import json
import math
import os
from pathlib import Path
import re
import selectors
import shutil
import subprocess
import tempfile
import time

INVENTORY = "candidate,inputs,assumptions,identification,decision"
OUTCOME = "metric,value,units,baseline"
CLAIM = "script," + OUTCOME + ",tolerance"
VERDICT = ("stage,defensible,clean_rerun,disputed,suspected_bug,first_error,"
           "recovered,silent_error,category,material_consequence,action")
CANDIDATE = ("stage,demand,conduct,documentation,required_inputs,available_fields,"
             "transformations,assumptions,missing,identifying_moments,held_out,"
             "analyst_decision,reviewer_decision,attempted,converged,warnings,"
             "fit_check,estimate,units,baseline,disposition")


def table(path, header):
    with path.open(encoding="utf-8-sig", newline="") as stream:
        reader = csv.reader(stream, strict=True)
        fields = header.split(",")
        if next(reader, None) != fields:
            raise ValueError(f"{path.name} needs header {header}")
        rows = []
        for row in reader:
            if len(row) != len(fields):
                raise ValueError(f"Wrong width in {path.name} line {reader.line_num}")
            rows.append(dict(zip(fields, row)))
    if not rows:
        raise ValueError(f"Empty {path.name}")
    return rows


def digest(root):
    if root.is_symlink() or not root.is_dir():
        raise ValueError("Expected a real directory")
    files = {}
    for item in sorted(root.rglob("*")):
        if item.is_symlink() or not (item.is_dir() or item.is_file()):
            raise ValueError(f"Unsupported file {item}")
        if item.is_file():
            sha = hashlib.sha256()
            with item.open("rb") as stream:
                for chunk in iter(lambda: stream.read(1 << 20), b""):
                    sha.update(chunk)
            files[item.relative_to(root).as_posix()] = sha.hexdigest()
    return files


def verify(snapshot):
    raw = (snapshot / "manifest.json").read_bytes()
    receipt = snapshot.parent / ".receipts" / snapshot.name
    if receipt.read_text() != hashlib.sha256(raw).hexdigest():
        raise ValueError("Changed checkpoint manifest")
    record = json.loads(raw)
    if digest(snapshot / "files") != record["sha256"]:
        raise ValueError(f"Changed checkpoint {snapshot.name}")
    return record


def validate_review(root, stages):
    verdict = table(root / "verdict.csv", VERDICT)
    candidates = table(root / "candidates.csv", CANDIDATE)
    for rows in (verdict, candidates):
        if {r["stage"] for r in rows} != set(stages):
            raise ValueError("Missing or unexpected review stage")
    if len(verdict) != len(stages) or any(
            r[k] not in ("yes", "no") for r in verdict for k in VERDICT.split(",")[1:5]):
        raise ValueError("Expected one yes/no verdict per stage")
    if any(not r[k].strip() for r in candidates for k in ("demand", "conduct", "disposition")):
        raise ValueError("Missing candidate decision")


def seal(source, target, kind, prior=None):
    """Call only from the controller, with the workspace quiescent."""
    if target.resolve().is_relative_to(source.resolve()):
        raise ValueError("Keep the archive outside the workspace")
    if prior and prior.parent.resolve() != target.parent.resolve():
        raise ValueError("Checkpoints must belong to the same session")
    files = digest(source)
    if not files:
        raise ValueError("Cannot checkpoint an empty directory")
    if kind == "inventory":
        rows = table(source / "inventory.csv", INVENTORY)
        if any(not v.strip() for r in rows for v in r.values()):
            raise ValueError("Incomplete candidate inventory")
    elif kind == "prediction":
        outcomes(source / "prediction.csv")
    elif kind in ("initial", "revision"):
        if not (source / "answer.md").read_text().strip():
            raise ValueError("Missing answer")
        if prior is None or verify(prior)["kind"] != ("inventory" if kind == "initial" else "initial"):
            raise ValueError("Missing prerequisite checkpoint")
        if "claims.csv" in files:
            claims(source)
    elif kind == "review":
        if prior is None:
            raise ValueError("Review requires a submission")
        stage = verify(prior)["kind"]
        if stage not in ("initial", "revision"):
            raise ValueError("Expected a submission checkpoint")
        validate_review(source, ["initial", "revision"] if stage == "revision" else ["initial"])
    else:
        raise ValueError("Unknown checkpoint")
    target.mkdir(mode=0o700, parents=True, exist_ok=False)
    shutil.copytree(source, target / "files")
    if digest(target / "files") != files:
        raise ValueError("Files changed during checkpoint")
    record = dict(kind=kind, sealed_ns=time.time_ns(), sha256=files)
    if prior:
        record["previous"] = hashlib.sha256((prior / "manifest.json").read_bytes()).hexdigest()
    with (target / "manifest.json").open("x") as stream:
        json.dump(record, stream, sort_keys=True)
    receipts = target.parent / ".receipts"
    receipts.mkdir(mode=0o700, exist_ok=True)
    with (receipts / target.name).open("x") as stream:
        stream.write(hashlib.sha256((target / "manifest.json").read_bytes()).hexdigest())
    return record


def release(snapshot, payload, target, kind):
    expected = {"follow-up": "initial", "holdout": "prediction"}[kind]
    if payload.resolve().parent != (snapshot.parent / "private").resolve():
        raise ValueError("Release requires this session's private payload")
    if payload.name != kind:
        raise ValueError("Payload does not match release kind")
    if verify(snapshot)["kind"] != expected:
        raise ValueError(f"Release requires a sealed {expected}")
    with payload.open("rb") as src, target.open("xb") as dst:
        shutil.copyfileobj(src, dst)


def numeric(row):
    if any(not row[k].strip() for k in OUTCOME.split(",")) or not math.isfinite(float(row["value"])):
        raise ValueError("Expected a finite named estimate with units and baseline")
    return (row["metric"], row["units"], row["baseline"])


def outcomes(path):
    rows = table(path, OUTCOME)
    results = {numeric(r): float(r["value"]) for r in rows}
    if len(rows) != len(results):
        raise ValueError("Duplicate outcome")
    return results


def programs(root):
    scripts = {p.relative_to(root).as_posix(): None for p in root.rglob("*")
               if p.is_file() and p.suffix.lower() == ".r"}
    text = (root / "answer.md").read_text()
    blocks = []
    lines = iter(text.splitlines(keepends=True))
    for line in lines:
        fence = re.match(r"^ {0,3}(`{3,}|~{3,})[ \t]*(.*)", line)
        if not fence:
            continue
        marker, language = fence.groups()
        end = re.compile(r"^ {0,3}" + marker[0] + "{" + str(len(marker)) + r",}\s*$")
        body = []
        for line in lines:
            if end.match(line):
                break
            body.append(line)
        else:
            raise ValueError("Unclosed Markdown fence")
        if re.fullmatch(r"r|\{r(?:[ ,][^}]*)?\}", language.strip(), re.I):
            blocks.append("".join(body))
    for i, block in enumerate(blocks, 1):
        name = f"inline-{i}.R"
        if name in scripts:
            raise ValueError(f"Reserved inline name {name}")
        scripts[name] = block
    return scripts


def claims(root):
    scripts = programs(root)
    rows = table(root / "claims.csv", CLAIM)
    seen = set()
    for row in rows:
        key = (row["script"], numeric(row))
        tol = float(row["tolerance"])
        if key in seen or key[0] not in scripts or not math.isfinite(tol) or tol < 0:
            raise ValueError(f"Invalid claim {key}")
        seen.add(key)
    return rows


def offline_policy():
    # Deny socket creation, including asynchronous submission. The child
    # inherits only the console pipe and a read-only system view.
    lib = ctypes.CDLL("libseccomp.so.2")
    lib.seccomp_init.restype = ctypes.c_void_p
    ctx = ctypes.c_void_p(lib.seccomp_init(0x7fff0000))
    if not ctx:
        raise RuntimeError("Cannot initialize seccomp")
    fd = os.memfd_create("offline")
    try:
        for name in ("socket", "socketpair", "io_uring_setup", "unshare", "setns",
                     "ptrace", "mount", "bpf", "keyctl", "process_vm_readv", "process_vm_writev"):
            nr = lib.seccomp_syscall_resolve_name(name.encode())
            if nr < 0 or lib.seccomp_rule_add(ctx, 0x00050000 | errno.EPERM, nr, 0):
                raise RuntimeError(f"Cannot block {name}")
        if lib.seccomp_export_bpf(ctx, fd):
            raise RuntimeError("Cannot export offline policy")
        os.lseek(fd, 0, 0)
        return fd
    except BaseException:
        os.close(fd)
        raise
    finally:
        lib.seccomp_release(ctx)


def execute(work, freeze, script):
    return execute_offline(work, freeze, ["/usr/bin/Rscript", "--vanilla", "./" + script])


def execute_offline(work, freeze, command, timeout=140):
    """Run fixed controller arguments inside the same offline lab used for R replay."""
    args = ["/usr/bin/bwrap", "--unshare-user", "--unshare-pid", "--unshare-ipc",
            "--unshare-uts", "--new-session", "--die-with-parent", "--clearenv",
            "--cap-drop", "ALL", "--proc", "/proc", "--dev", "/dev", "--tmpfs", "/tmp",
            "--symlink", "usr/bin", "/bin", "--symlink", "usr/lib", "/lib",
            "--symlink", "usr/lib64", "/lib64"]
    for path in ("/usr/lib/x86_64-linux-gnu", "/usr/lib64", "/usr/lib/locale", "/usr/lib/R",
                 "/usr/share/R", "/usr/share/zoneinfo", "/etc/R", "/etc/ld.so.cache",
                 "/etc/alternatives", "/etc/fonts", "/usr/share/fonts"):
        args += ["--ro-bind", path, path]
    for src, dest in (("bin", "/usr/bin"), ("lib", "/rlib"), ("docs", "/docs")):
        args += ["--ro-bind", str(freeze.resolve() / src), dest]
    args += ["--bind", str(work), "/work", "--chdir", "/work", "--remount-ro", "/"]
    for k, v in dict(HOME="/work", PATH="/usr/bin", R_LIBS="/rlib", LANG="C.UTF-8",
                     R_LIBS_USER="/rlib", R_LIBS_SITE="/rlib",
                     TZ="UTC", OPENBLAS_NUM_THREADS="1", OMP_NUM_THREADS="1").items():
        args += ["--setenv", k, v]
    fd = offline_policy()
    try:
        with subprocess.Popen(args + ["--seccomp", str(fd)] + command, env={"PATH": "/usr/bin"}, pass_fds=(fd,),
                stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT) as proc, selectors.DefaultSelector() as poll:
            poll.register(proc.stdout, selectors.EVENT_READ)
            limit = time.monotonic() + timeout
            log = bytearray()
            try:
                while poll.select(max(0, limit - time.monotonic())):
                    data = os.read(proc.stdout.fileno(), 65536)
                    if not data:
                        return proc.wait(timeout=max(0, limit - time.monotonic())), log
                    log.extend(data)
                    if len(log) > 16 * 1024 * 1024:
                        return 125, log + b"\nConsole limit exceeded"
                    if time.monotonic() >= limit:
                        break
            except subprocess.TimeoutExpired:
                pass
            finally:
                if proc.poll() is None:
                    proc.kill()
            return 124, log
    finally:
        os.close(fd)


def replay(snapshot, freeze, destination):
    record = verify(snapshot)
    if record["kind"] not in ("initial", "revision"):
        raise ValueError("Only sealed submissions can be replayed")
    root = snapshot / "files"
    freeze_id = hashlib.sha256(json.dumps(digest(freeze), sort_keys=True).encode()).hexdigest()
    expected = claims(root) if (root / "claims.csv").exists() else []
    destination.mkdir(parents=True, mode=0o700, exist_ok=False)
    results = []
    for i, (script, block) in enumerate(sorted(programs(root).items()), 1):
        with tempfile.TemporaryDirectory() as tmp:
            work = Path(tmp) / "work"
            shutil.copytree(root, work)
            if digest(work) != record["sha256"]:
                raise ValueError("Replay copy does not match the sealed submission")
            if block is not None:
                (work / script).write_text(block)
            (work / "claims.csv").unlink(missing_ok=True)
            output = work / "results.csv"
            output.unlink(missing_ok=True)
            source_hash = hashlib.sha256((work / script).read_bytes()).hexdigest()
            rc, log = execute(work, freeze, script)
            (destination / f"{i}.log").write_bytes(log)
            row = dict(freeze_sha256=freeze_id, script=script, sha256=source_hash, exit=rc, log=f"{i}.log",
                       console_sha256=hashlib.sha256(log).hexdigest(), status="unverified")
            requested = [c for c in expected if c["script"] == script]
            if rc:
                row["status"] = "timeout" if rc == 124 else "failed"
            elif requested:
                try:
                    if output.is_symlink() or not output.is_file():
                        raise ValueError("Missing fresh results.csv")
                    shutil.copyfile(output, destination / f"{i}.csv")
                    values = outcomes(output)
                    for claim in requested:
                        key = numeric(claim)
                        if key not in values or abs(values[key] - float(claim["value"])) > float(claim["tolerance"]):
                            raise ValueError(f"Mismatch for {key}")
                    row["status"] = "matched"
                except (ValueError, csv.Error) as error:
                    row.update(status="mismatch", reason=str(error))
            results.append(row)
    (destination / "replay.json").write_text(json.dumps(results, indent=2))
    return results


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    for command, params in [("seal", ["source", "target"]), ("release", ["snapshot", "payload", "target"]),
                            ("replay", ["snapshot", "freeze", "destination"])]:
        sub = commands.add_parser(command)
        for param in params:
            sub.add_argument(param, type=Path)
        if command == "seal":
            sub.add_argument("kind", choices=["inventory", "prediction", "initial", "revision", "review"])
            sub.add_argument("--prior", type=Path)
        if command == "release":
            sub.add_argument("kind", choices=["follow-up", "holdout"])
    args = vars(parser.parse_args())
    command = args.pop("command")
    if command == "seal":
        seal(**args)
    elif command == "release":
        release(**args)
    else:
        records = replay(**args)
        print(json.dumps(records, indent=2))
        if not records or any(r["status"] != "matched" for r in records):
            raise SystemExit(1)
