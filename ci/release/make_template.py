"""Write a draft release manifest to stdout from sibling package descriptions."""
import argparse
import json
from pathlib import Path

from check_release_manifest import PACKAGE_NAMES, parse_dcf, parse_package_minima, parse_remotes


def template(root, release_id):
    packages = {}
    for name in PACKAGE_NAMES:
        path = root / name / "DESCRIPTION"
        d = parse_dcf(path.read_text(encoding="utf-8"), str(path))
        if d["Package"] != name:
            raise ValueError(f"Unexpected package in {path}")
        packages[name] = dict(repository=f"oligopod/{name}", version=d["Version"], sha="PENDING",
                              minimums=parse_package_minima(d, name), remotes=list(parse_remotes(d, name)))
    return dict(schema_version=1, release_id=release_id, packages=packages)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("release_id")
    p.add_argument("--repositories-root", type=Path, default=Path(__file__).resolve().parents[3])
    args = p.parse_args()
    print(json.dumps(template(args.repositories_root, args.release_id), indent=2))
