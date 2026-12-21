"""Verify the published R-universe sources against a coordinated release."""
import csv
import json
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile

ROOT = "https://oligopod.r-universe.dev"


def fetch(url):
    return subprocess.check_output(["curl", "-fsSL", "--retry", "2", "--max-time", "90", url])


def verify(package, archive):
    name = package["Package"]
    with tarfile.open(archive) as tar:
        description = tar.extractfile(f"{name}/DESCRIPTION").read().decode().splitlines()
    for field, value in package.items():
        if f"{field}: {value}" not in description:
            raise ValueError(f"{name} archive does not match {field} {value}")


def main(destination):
    with Path(__file__).with_name("expected.csv").open() as source:
        expected = list(csv.DictReader(source))
    live = {p["Package"]: p for p in json.loads(fetch(ROOT + "/api/packages"))}
    pending = []
    for package in expected:
        name = package["Package"]
        item = live.get(name, {})
        if item.get("_status") != "success" or any(item.get(k) != v for k, v in package.items()):
            pending.append(f"{name} {item.get('Version')} {item.get('RemoteSha')} {item.get('_status')}")
    if pending:
        sys.exit("Missing, stale or unsuccessful builds\n" + "\n".join(pending))
    with tempfile.TemporaryDirectory() as tmp:
        for package in expected:
            filename = "{Package}_{Version}.tar.gz".format(**package)
            archive = Path(tmp) / filename
            archive.write_bytes(fetch(f"{ROOT}/src/contrib/{filename}"))
            verify(package, archive)
            print("Verified", filename)
        if destination:
            import shutil
            shutil.copytree(tmp, destination)


if __name__ == "__main__":
    main(*sys.argv[1:] or [None])
