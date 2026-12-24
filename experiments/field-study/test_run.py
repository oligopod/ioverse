"""Exercise the full controller with synthetic prompts and no model service."""
import csv
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile

import run
from lab import Deadline, review


def make_protocol(path, count=20):
    with ZipFile(path, "w") as z:
        z.writestr("README.md", "## Scoring\nCheck economic outcomes")
        z.writestr("reviewer/tasks.tsv", "case\treviewer_key\n" + "".join(
            f"market-{i:02}\tprivate-{i:02}\n" for i in range(count)))
        for i in range(count):
            z.writestr(f"initial/{i+1:02}.txt", f"market-{i:02}")
            z.writestr(f"follow-up/{i+1:02}.txt", f"scenario-{i:02}")


class Study(unittest.TestCase):
    def test_all_pairs_and_blind_packets(self):
        # A swapped follow-up or reviewer who can see the paired result would invalidate a pair.
        with tempfile.TemporaryDirectory() as base:
            base = Path(base)
            protocol, root, freeze = base / "study.zip", base / "output", base / "freeze"
            make_protocol(protocol)
            for folder in ("docs", "bin", "lib"):
                (freeze / folder).mkdir(parents=True)
            clients, grades = [], []
            test = self

            class Synthetic:
                def __init__(self, neutral, model, effort):
                    self.work = neutral.parent / "work"

                def close(self):
                    pass

                def turn(self, prompt, execute):
                    if "check_lab" in prompt:
                        return execute("check_lab")
                    if prompt.startswith("market-"):
                        self.case = prompt[-2:]
                        test.assertFalse(list(self.work.iterdir()))
                        clients.append(self.case)
                        (self.work / "script.R").write_text("print(1)")
                        return "Initial calculation"
                    if prompt.startswith("scenario-"):
                        test.assertEqual(self.case, prompt[-2:])
                        checkpoint, = [p for p in root.glob("*/initial") if
                                        (p / "prompt.txt").read_text() == "market-" + self.case
                                        and not (p.parent / "revision/manifest.json").exists()]
                        test.assertFalse(run.check(checkpoint))
                        return "Revised calculation\n```r\nprint(2)\n```"
                    test.assertEqual({p.name for p in self.work.iterdir()}, {"initial", "revision"})
                    case = (self.work / "initial/prompt.txt").read_text()[-2:]
                    test.assertIn("private-" + case, prompt)
                    test.assertEqual(prompt.count("private-"), 1)
                    test.assertFalse(list(self.work.rglob("time.json")))
                    test.assertFalse(list(self.work.rglob("manifest.json")))
                    grades.append(case)
                    execute("Rscript --vanilla script.R")
                    if len(grades) == 1:
                        return "Malformed submission"
                    for name, header in [("verdict", review.VERDICT), ("candidates", review.CANDIDATE)]:
                        with (self.work / (name + ".csv")).open("w") as stream:
                            stream.write(header + "\n")
                            for stage in ("initial", "revision"):
                                row = [stage] + ["example"] * header.count(",")
                                if name == "verdict":
                                    row[1:5] = ["yes", "yes", "no", "no"]
                                csv.writer(stream).writerow(row)
                    return "Review complete"

            with patch.object(run, "Agent", Synthetic), patch.object(run, "fingerprint", return_value="id"), \
                    patch.object(review, "execute_offline", return_value=(0, b"Offline R checks passed\n")), \
                    patch.object(review, "execute", return_value=(0, b"1")) as replay:
                run.run(root, protocol, freeze, "synthetic", "medium", True, True)
            self.assertEqual(replay.call_count, 120)
            self.assertEqual(sorted(clients[:20]), sorted(set(clients)))
            for case in set(clients):
                self.assertGreaterEqual(20 + clients[20:].index(case) - clients.index(case), 9)
            selected = json.loads((root / "selection.json").read_text())
            self.assertEqual(len(selected["sampled"]), 8)
            self.assertEqual(len(selected["flagged"]), 1)
            self.assertEqual(len(set(grades[-8:])), 8)
            self.assertEqual(len(list(root.glob("*/review-invalid-*/manifest.json"))), 1)
            self.assertEqual(json.loads((root / "pending.json").read_text()), [])

    def test_timeout_preserves_draft_and_withholds_followup(self):
        with tempfile.TemporaryDirectory() as base:
            base = Path(base)
            make_protocol(base / "study.zip", 1)
            with ZipFile(base / "study.zip") as bundle, patch.object(run, "Agent") as agent:
                agent.return_value.turn.side_effect = Deadline
                run.analyst(base / "session", bundle, {"case": "01", "effort": "medium"}, base, "test")
                self.assertEqual(agent.return_value.turn.call_count, 1)
                self.assertTrue(run.check(base / "session/initial"))
                self.assertFalse((base / "session/revision").exists())
                (base / "session/initial/prompt.txt").write_text("changed")
                with self.assertRaises(ValueError):
                    run.check(base / "session/initial")

    def test_reject_mounted_inputs(self):
        with tempfile.TemporaryDirectory() as base:
            base = Path(base)
            freeze = base / "freeze"
            for name in ("docs", "bin", "lib"):
                (freeze / name).mkdir(parents=True)
            with self.assertRaises(ValueError):
                run.validate_paths(base / "run", freeze / "docs/private.zip", freeze)
            with self.assertRaises(ValueError):
                run.validate_paths(freeze / "lib/run", base / "private.zip", freeze)

    def test_disputes_and_timeouts(self):
        row = dict(stage="revision", defensible="yes", clean_rerun="yes", disputed="no",
                   suspected_bug="no")
        flagged, sampled = run.select({"draft": [row], "pass": [row],
                                       "bug": [dict(row, suspected_bug="yes", defensible="no")]},
                                      {"draft"})
        self.assertEqual(flagged, ["bug"])
        self.assertEqual(sampled, ["pass"])


if __name__ == "__main__":
    unittest.main()
