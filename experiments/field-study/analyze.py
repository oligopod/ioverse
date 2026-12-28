"""Recalculate the reconciled study from public rows. Optionally check private evidence."""
import argparse
from collections import Counter
import csv
from hashlib import sha256
import io
import json
from pathlib import Path
from statistics import median
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent
STAGES = ("initial", "revision")


def read(name):
    with (HERE / (name + ".csv")).open(encoding="utf-8", newline="") as stream:
        return list(csv.DictReader(stream, strict=True))


def require(condition, message):
    if not condition:
        raise ValueError(message)


def summarize(scores, sessions, effort):
    cohort = [s for s in sessions if effort in ("all", scores[s, "initial"]["effort"])]
    first, total = [], []
    for s in cohort:
        a, b = (scores[s, stage] for stage in STAGES)
        elapsed = float(a["minutes"]) + float(b["minutes"])
        total.append(elapsed)
        if a["reconciled"] == "pass":
            first.append(float(a["minutes"]))
        elif b["reconciled"] == "pass":
            first.append(elapsed)

    def count(stage, key="reconciled", value="pass"):
        return sum(scores[s, stage][key] == value for s in cohort)

    return dict(effort=effort, n=len(cohort), initial_pass=count("initial"),
                final_pass=count("revision"), timeout=count("revision", value="timeout"),
                final_core=count("revision", "core_answer", "yes"), ever_pass=len(first),
                median_minutes_to_first_defensible=round(median(first), 2),
                median_total_minutes=round(median(total), 2))


def analyze():
    decisions = read("decisions")
    scores = {(r["session"], r["stage"]): r for r in decisions}
    cases = [f"{i:02}" for i in range(1, 21)]
    sessions = [c + replica for c in cases for replica in "AB"]
    require(len(decisions) == 80 and set(scores) == {(s, t) for s in sessions for t in STAGES},
            "Expected two complete records per case, two stages per record")
    checks = read("checkpoints")
    require(sorted(r["session"] for r in checks) == sessions and
            all(float(r["follow_up_after_checkpoint_ms"]) > 0 for r in checks), "Checkpoint order")
    pairs = read("paired")
    require([r["case_id"] for r in pairs] == cases, "Missing or duplicated pair")
    report = (HERE / "report.md").read_text(encoding="utf-8").splitlines()
    labels = {"pass": "P", "fail": "F", "timeout": "Timeout"}
    for pair in pairs:
        case = pair["case_id"]
        line, = [line for line in report if line.startswith("| " + case + " ")]
        for i, stage in enumerate(STAGES):
            results = []
            for rep in "AB":
                row = scores[case + rep, stage]
                grade = row["reconciled"]
                require(pair[("initial_" if i == 0 else "final_") + rep] == grade and
                        pair["effort_" + rep] == row["effort"], f"Pair mismatch {case}{rep}")
                results.append(grade)
            require(line.split("|")[i + 2].strip() == " / ".join(labels[v] for v in results),
                    f"Report mismatch {case}")
        outcome = "timeout" if "timeout" in results else ("neither", "one", "both")[results.count("pass")]
        require(pair["paired_result"] == outcome, f"Pair classification {case}")
    aggregates = [summarize(scores, sessions, e) for e in ("all", "xhigh", "medium")]
    require([{k: str(v) for k, v in r.items()} for r in aggregates] == read("by-effort"),
            "Effort totals or timing differ")
    for row in aggregates:
        print(row)
    for stage in STAGES:
        print(stage, Counter(scores[s, stage]["reconciled"] for s in sessions))
    print("Pairs", Counter(r["paired_result"] for r in pairs))
    print("Transitions", Counter(tuple(scores[s, t]["reconciled"] for t in STAGES) for s in sessions))
    print("Preliminary final", Counter(scores[s, "revision"]["preliminary"] for s in sessions))
    print("Input table timing", Counter(r["observation"] for r in read("input-table-timing")))
    audit = read("audit-comparison")
    for stage in STAGES:
        rows = [r for r in audit if r["stage"] == stage]
        require(len(rows) == len({r["case_id"] for r in rows}) == 8 and
                all(r["reconciled"] == scores[r["case_id"] + r["replica"], stage]["reconciled"]
                    for r in rows), "Audit sample")
        print(stage, "reviewer agreement", sum(r["medium"] == r["high"] for r in rows), "/", len(rows))
    replay = read("replays")
    print("Replays", Counter((r["source"], r["exit"]) for r in replay))
    print("No code", sorted(set(scores) - {(r["session"], r["stage"]) for r in replay}))
    ledger = read("candidate-audit")
    require(len(ledger) == 249 and all(int(r["row"]) == i and (r["session"], r["stage"]) in scores
                                      for i, r in enumerate(ledger, 1)), "Candidate IDs")
    classes = Counter(r["replay_class"] for r in ledger)
    print("Candidate dispositions", classes)
    print("Attempted", classes["numeric output"] + classes["failed or unverified attempt"])
    for key in ("unsupported_acceptance", "false_exclusion"):
        print(key, sum(int(r[key]) for r in ledger))
    print("Warnings", Counter(r["unaddressed_material_warning"] for r in ledger))
    covered = []
    for row in read("model-coverage"):
        ids = row["rows"].split()
        cases = {ledger[int(i) - 1]["session"][:2] for i in ids}
        require(len(ids) == int(row["candidate_rows"]) and sorted(cases) == row["case_ids"].split(),
                row["model"])
        covered.extend(ids)
    require(sorted(covered) == sorted(r["row"] for r in ledger if r["replay_class"] == "numeric output"),
            "Coverage must assign every numerical candidate exactly once")
    return scores


def checked(name, raw):
    expected, = [r for r in read("archives") if r["file"] == name]
    require(len(raw) == int(expected["bytes"]) and sha256(raw).hexdigest() == expected["sha256"], name)
    return ZipFile(io.BytesIO(raw))


def verify_evidence(path, protocol, scores):
    with checked("reconciled.zip", path.read_bytes()) as bundle:
        for name in ("clean-reruns.zip", "high-review-evidence.zip", "luna-evidence.zip"):
            with checked(name, bundle.read(name)) as archive:
                require(archive.testzip() is None, name)
        for table in ("decisions", "paired", "by-effort", "checkpoints", "input-table-timing",
                      "audit-comparison", "replays", "candidate-audit", "model-coverage"):
            public = read(table)
            source = csv.DictReader(io.StringIO(bundle.read(table + ".csv").decode("utf-8-sig")))
            require(public == [{k: r[k] for k in public[0]} for r in source], table)
        with ZipFile(io.BytesIO(bundle.read("luna-evidence.zip"))) as raw:
            for record in read("checkpoints"):
                s = record["session"]
                for stage, prompt, budget in zip(STAGES, ("initial", "follow-up"), (1800, 900)):
                    prefix = f"{s}/{stage}/"
                    manifest = raw.read(prefix + "manifest.json")
                    require(sha256(manifest).hexdigest() == record[stage + "_sha256"], prefix)
                    for name, digest in json.loads(manifest).items():
                        require(sha256(raw.read(prefix + name)).hexdigest() == digest, prefix + name)
                    tm = json.loads(raw.read(prefix + "time.json"))
                    row = scores[s, stage]
                    require(tm["budget"] == budget and tm["timeout"] == (row["reconciled"] == "timeout")
                            and round(tm["seconds"] / 60, 4) == float(row["minutes"]), prefix)
                    if protocol:
                        require(raw.read(prefix + "prompt.txt") == protocol.read(f"{prompt}/{s[:2]}.txt"),
                                prefix + "prompt")
    print("Private archives, published CSV fields and 80 stage manifests verified")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--evidence", type=Path, help="private reconciled.zip")
    parser.add_argument("--protocol", type=Path, help="original private protocol ZIP")
    args = parser.parse_args()
    scores = analyze()
    if args.protocol:
        with checked("oligopod-field-test.zip", args.protocol.read_bytes()) as protocol:
            if args.evidence:
                verify_evidence(args.evidence, protocol, scores)
            print("Protocol checksum verified")
    elif args.evidence:
        verify_evidence(args.evidence, None, scores)
