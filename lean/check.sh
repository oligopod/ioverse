#!/usr/bin/env bash
# Run from the lean directory. Only the three standard foundational axioms
# are allowed, including transitively through imported results.
set -euo pipefail
lake build
log=$(mktemp)
trap 'rm -f "$log"' EXIT
lake env lean Audit.lean | tee "$log"
python3 - "$log" <<'PY'
from pathlib import Path
import re
import sys

expected = set()
for source in Path("Ioverse").rglob("*.lean"):
    expected.update(re.findall(r"^theorem (\w+)", source.read_text(), re.M))
seen = set()
for line in Path(sys.argv[1]).read_text().splitlines():
    match = re.fullmatch(r"'Ioverse\.(\w+)' depends on axioms: \[(.*)\]", line)
    if match:
        name, raw = match.groups()
        extra = set(raw.split(", ")) - {"propext", "Classical.choice", "Quot.sound"}
        if extra:
            sys.exit(f"Unexpected axioms for {name}: {extra}")
        seen.add(name)
    elif line.endswith("does not depend on any axioms"):
        seen.add(line.split("'")[1].removeprefix("Ioverse."))
if not expected or expected != seen:
    sys.exit(f"Update Audit.lean for {expected ^ seen}")
print(f"Checked assumptions of {len(seen)} theorems.")
PY
