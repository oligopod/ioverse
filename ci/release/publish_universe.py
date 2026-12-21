"""Promote reviewed candidates to the branches tracked by oligopod R-universe.

Default: local plan only. --check-remote is read-only. Only --publish updates
main/master. Rerun with the same frozen inputs to resume a partial publication.
"""
import json
import subprocess
import sys
import time

import push_coordinated_release as release
from check_distribution import ROOT
from push_coordinated_release import PushError

# Hard dependencies plus the trade integration tested by antitrustBayes.
REQUIRES = {
    "antitrust": (),
    "coordination": ("antitrust",),
    "vertical": ("antitrust",),
    "financial": ("antitrust",),
    "trade": ("antitrust", "coordination"),
    "competitiontoolbox": ("antitrust", "vertical", "trade"),
    "antitrustBayes": ("antitrust", "coordination", "trade"),
}
REQUIRED = {"source", "linux-release", "windows-release", "macos-release"}


def request(endpoint, method="GET"):
    try:
        result = subprocess.run(
            ["curl", "-fsS", "--max-time", "45", "-X", method, ROOT + "/api/" + endpoint],
            capture_output=True, check=True, timeout=50,
        )
    except subprocess.SubprocessError as error:
        raise PushError(f"R-universe {method} {endpoint} failed; check service and resume.") from error
    if method == "GET":
        return json.loads(result.stdout)


def ready(item, record):
    """A successful source upload can still contain failed binary checks."""
    name = item["package"]
    if not record or record.get("RemoteSha") != item["sha"]:
        return False
    if record.get("Version") != item["version"]:
        raise PushError(f"{name}: wrong version at the reviewed SHA")
    if record.get("_status") in ("failure", "failed", "error"):
        raise PushError(f"{name}: build failed at {item['sha']}")
    passed = set()
    for job in record.get("_jobs", []):
        config, check = job["config"], job.get("check")
        if check in (None, "pending", "queued", "in_progress"):
            continue
        if check not in ("OK", "NOTE"):
            raise PushError(f"{name}: {config} returned {check} at {item['sha']}")
        # Strip architecture suffixes such as -x86_64, but keep release/devel.
        passed.add("-".join(config.split("-")[:2]))
    return (record.get("_status") == "success" and REQUIRED <= passed
            and all(j.get("check") in ("OK", "NOTE") for j in record["_jobs"]))


def stages(plan, only):
    items = {i["package"]: i for i in plan}
    selected = set(only or [n for n, i in items.items() if i["target_sha"] != i["sha"]])
    needed = set(selected)
    pending = list(selected)
    while pending:
        name = pending.pop()
        pending.extend(set(REQUIRES[name]) - needed)
        needed.update(REQUIRES[name])
    done = set()
    while needed:
        batch = [n for n in REQUIRES if n in needed and done.issuperset(REQUIRES[n])]
        if not batch:
            raise PushError("Invalid release dependency graph")
        yield [items[n] for n in batch]
        done.update(batch)
        needed.difference_update(batch)


def inspect(root, item, allow_push):
    refs = release.remote_refs(root / item["package"], item)
    current = refs.get(item["target_ref"])
    if current == item["sha"]:
        return False
    if not allow_push or current != item["target_sha"] or refs.get(item["ref"]) != item["sha"]:
        raise PushError(f"{item['package']}: unreviewed branch state or missing candidate")
    return True


def wait_live(items, timeout, poll, sync):
    deadline = time.monotonic() + timeout
    while True:
        records = {r["Package"]: r for r in request("packages")}
        pending = [i["package"] for i in items if not ready(i, records.get(i["package"]))]
        if not pending:
            return
        if sync:
            # A prior attempt may have stopped after the push but before sync.
            request("sync", "PATCH")
            sync = False
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            raise PushError(f"Publication timed out waiting for {pending}")
        print("Waiting for R-universe:", ", ".join(pending), flush=True)
        time.sleep(min(poll, remaining))


def publish(args, plan):
    batches = list(stages(plan, args.only))
    for number, batch in enumerate(batches, 1):
        print(f"Stage {number}:", ", ".join(
            f"{i['package']} {i['sha']} -> {i['target_ref']}" for i in batch))
    if not batches:
        print("No changes in the handoff.")
    if not (args.check_remote or args.publish):
        return
    root = args.repositories_root

    def selected(item):
        return not args.only or item["package"] in args.only

    # Check every destination before mutating even the first one.
    for batch in batches:
        for item in batch:
            inspect(root, item, selected(item))
    if not args.publish:
        return
    previous = []
    for batch in batches:
        for item in previous:
            inspect(root, item, False)
        pushed = False
        for item in batch:
            if inspect(root, item, selected(item)):
                target = dict(item, ref=item["target_ref"], remote_sha=item["target_sha"])
                release.push_one(root / item["package"], target)
                pushed = True
                print("Promoted", item["package"], item["sha"], flush=True)
        if pushed:
            request("sync", "PATCH")
        previous.extend(batch)
        wait_live(previous, args.timeout, args.poll, sync=not pushed)
        for item in previous:
            inspect(root, item, False)
        print("Verified:", ", ".join(i["package"] for i in batch), flush=True)


def main(argv=None):
    parser = release.plan_parser(__doc__)
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--check-remote", action="store_true")
    modes.add_argument("--publish", action="store_true", help="fast-forward main/master in stages")
    parser.add_argument("--only", nargs="+", choices=release.ORDER)
    parser.add_argument("--timeout", type=int, default=3600, help="seconds per stage")
    parser.add_argument("--poll", type=int, default=60, help="seconds between checks")
    args = parser.parse_args(argv)
    if min(args.timeout, args.poll) <= 0:
        parser.error("timeout and poll must be positive")
    try:
        publish(args, release.local_plan(args))
    except (PushError, release.ManifestError, OSError, ValueError, KeyError, TypeError) as error:
        print("Publication stopped:", error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
