"""Report recent default-branch package pushes with read-only GitHub CLI calls."""

import argparse
import csv
from datetime import datetime
import json
import subprocess
import sys


BRANCHES = {
    "antitrust": "master", "antitrustBayes": "main", "competitiontoolbox": "master",
    "coordination": "main", "financial": "main", "trade": "master", "vertical": "main",
}


def api(package, path):
    endpoint = f"repos/oligopod/{package}/actions/{path}"
    return json.loads(subprocess.check_output(
        ["gh", "api", "--hostname", "github.com", "--method", "GET", endpoint],
        timeout=60,
    ))


def seconds(start, end):
    def parse(timestamp):
        return datetime.fromisoformat(timestamp.replace("Z", "+00:00"))

    # Skipped jobs can have missing or reversed timestamps.
    if start and end:
        return max(0, int((parse(end) - parse(start)).total_seconds()))


def report(package, limit):
    query = f"runs?branch={BRANCHES[package]}&event=push&status=completed&per_page={limit}"
    for run in api(package, query)["workflow_runs"]:
        if run["name"] not in ("R tests", "Package documentation"):
            continue
        attempt = run["run_attempt"]
        jobs = api(package, f"runs/{run['id']}/attempts/{attempt}/jobs")["jobs"]
        active = [job for job in jobs if job["conclusion"] != "skipped"]
        build = next((j for j in active if j["name"] in ("build", "fast / tests")), {})
        steps = {s["name"]: seconds(s["started_at"], s["completed_at"])
                 for s in build.get("steps") or [] if s["conclusion"] != "skipped"}
        # For reruns, the original creation time can be days before this attempt.
        start = run["created_at"] if attempt == 1 else run["run_started_at"]
        yield [
            package, run["head_sha"], run["name"], attempt, start, run["conclusion"],
            " ".join(build.get("labels", [])), seconds(start, run["updated_at"]),
            sum(seconds(j["started_at"], j["completed_at"]) or 0 for j in active),
            seconds(build.get("started_at"), build.get("completed_at")),
            steps.get("Run r-lib/actions/setup-r@v2"),
            steps.get("Run r-lib/actions/setup-r-dependencies@v2"),
            steps.get("Run the fast regression suite"),
            next((v for k, v in steps.items() if "pkgdown::build_site" in k), None),
            next((j["conclusion"] for j in jobs if j["name"] == "deploy"), None),
            run["html_url"],
        ]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--package", choices=BRANCHES, help="default: all seven packages")
    parser.add_argument("--limit", type=int, default=10, help="recent push runs per package (1-100)")
    args = parser.parse_args()
    if not 1 <= args.limit <= 100:
        parser.error("--limit must be between 1 and 100")
    output = csv.writer(sys.stdout)
    output.writerow(["package", "sha", "workflow", "attempt", "start_utc", "result", "runner",
                     "elapsed_s", "job_total_s", "build_or_test_s", "setup_r_s", "dependencies_s",
                     "regression_s", "render_s", "deploy", "url"])
    for package in [args.package] if args.package else BRANCHES:
        try:
            output.writerows(report(package, args.limit))
        except (OSError, subprocess.SubprocessError, ValueError) as error:
            sys.exit(f"{package}: could not read GitHub Actions data ({type(error).__name__})")


if __name__ == "__main__":
    main()
