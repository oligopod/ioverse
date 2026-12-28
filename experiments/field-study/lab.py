"""Archive observable actions and enforce a separate deadline for each turn."""
from contextlib import contextmanager
import ctypes
import json
import os
from pathlib import Path
import shutil
import signal
import struct
import sys
import time

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import field_review as review


class Deadline(Exception):
    pass


@contextmanager
def limit(seconds):
    def expired(*_):
        raise Deadline()

    previous = signal.signal(signal.SIGALRM, expired)
    signal.setitimer(signal.ITIMER_REAL, seconds)
    try:
        yield
    finally:
        signal.setitimer(signal.ITIMER_REAL, 0)
        signal.signal(signal.SIGALRM, previous)


@contextmanager
def watch(freeze):
    """Record document opens. Use a dedicated freeze per concurrent worker."""
    libc = ctypes.CDLL(None, use_errno=True)
    fd = libc.inotify_init1(os.O_CLOEXEC | os.O_NONBLOCK)
    if fd < 0:
        raise OSError(ctypes.get_errno(), "inotify initialization failed")
    try:
        dirs, opened = {}, set()
        roots = [(freeze / "docs", Path("/docs"))]
        roots.extend((p, Path("/rlib") / p.parent.name / "help")
                     for p in (freeze / "lib").glob("*/help"))
        for root, visible in roots:
            for item in [root, *root.rglob("*")]:
                if item.is_dir():
                    wd = libc.inotify_add_watch(fd, os.fsencode(item), 0x20)
                    if wd < 0:
                        raise OSError(ctypes.get_errno(), "inotify watch failed")
                    dirs[wd] = visible / item.relative_to(root)
        yield opened
        while True:
            try:
                events = os.read(fd, 65536)
            except BlockingIOError:
                break
            i = 0
            while i < len(events):
                wd, mask, _, size = struct.unpack_from("iIII", events, i)
                i += 16
                if mask & 0x4000:
                    raise RuntimeError("Documentation watch overflow")
                if not mask & 0x40000000:
                    name = os.fsdecode(events[i:i + size].rstrip(b"\0"))
                    opened.add(str(dirs[wd] / name))
                i += size
    finally:
        os.close(fd)


def save(path, data):
    with path.open("x", encoding="utf-8") as stream:
        json.dump(data, stream, indent=2)


def copy_files(source, target):
    expected = review.digest(source)
    shutil.copytree(source, target)
    if expected != review.digest(target):
        raise ValueError("Workspace changed while copying")


def check(stage):
    files = review.digest(stage)
    files.pop("manifest.json")
    if files != json.loads((stage / "manifest.json").read_text()):
        raise ValueError("Checkpoint changed")
    return json.loads((stage / "time.json").read_text())["timeout"]


def turn(agent, work, freeze, stage, prompt, budget, probe=None):
    stage.mkdir()
    (stage / "prompt.txt").write_text(prompt)
    start = time.monotonic()
    calls = 0

    def execute(command):
        nonlocal calls
        calls += 1
        if probe is not None:
            if command != "check_lab" or calls != 1:
                raise ValueError("Unexpected preflight command")
            command = probe
        dest = stage / f"call-{calls:03}"
        dest.mkdir()
        (dest / "command.sh").write_text(command)
        # Do not interrupt evidence capture halfway through a lab command.
        signal.setitimer(signal.ITIMER_REAL, 0)
        with watch(freeze) as opened:
            remaining = budget - (time.monotonic() - start)
            if remaining <= 0:
                raise Deadline()
            code, log = review.execute_offline(
                work, freeze, ["/bin/bash", "--noprofile", "--norc", "-c", command], timeout=min(remaining, 140))
        (dest / "console.txt").write_bytes(log)
        save(dest / "documentation.json", sorted(opened))
        copy_files(work, dest / "files")
        elapsed = time.monotonic() - start
        save(dest / "status.json", dict(exit=code, elapsed=elapsed))
        if elapsed >= budget:
            raise Deadline()
        signal.setitimer(signal.ITIMER_REAL, budget - elapsed)
        if probe is not None:
            if code or not log.rstrip().endswith(b"Offline R checks passed"):
                raise RuntimeError("Offline lab preflight failed")
            return "PASS"
        return f"exit {code}\n" + log[:35000].decode(errors="replace")

    try:
        with limit(budget):
            answer = agent.turn(prompt, execute)
        if time.monotonic() - start > budget:
            raise Deadline()
        if probe is not None and (calls != 1 or answer.strip() != "PASS"):
            raise RuntimeError("Missing live lab check")
        (stage / "answer.md").write_text(answer)
        timeout = False
    except Deadline:
        timeout = True
    save(stage / "time.json", dict(timeout=timeout, seconds=time.monotonic() - start, budget=budget))
    copy_files(work, stage / "files")
    save(stage / "manifest.json", review.digest(stage))
    return not check(stage)
