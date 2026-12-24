"""Run with python3 -B -m unittest discover -s tests from the ioverse root."""
import os
from pathlib import Path
import tempfile
import unittest

from tools import field_review as review


class FieldReview(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.work = self.root / "work"
        self.work.mkdir()
        self.plan = self.root / "plan"
        self.initial = self.root / "initial"
        (self.work / "inventory.csv").write_text(review.INVENTORY + "\nflat,prices,none,markups,estimate\n")
        review.seal(self.work, self.plan, "inventory")
        (self.work / "answer.md").write_text("Conditional comparison")

    def test_release_requires_unchanged_correct_checkpoint(self):
        payload = self.root / "private" / "follow-up"
        payload.parent.mkdir()
        payload.write_text("follow-up")
        target = self.work / "next"
        review.seal(self.work, self.initial, "initial", self.plan)
        with self.assertRaises(ValueError):
            review.release(self.initial, payload, target, "holdout")
        review.release(self.initial, payload, target, "follow-up")
        (self.initial / "files/answer.md").write_text("edited")
        with self.assertRaises(ValueError):
            review.release(self.initial, payload, self.work / "again", "follow-up")
        self.assertFalse((self.work / "again").exists())

    def test_mixed_inline_fences_cannot_hide_failed_candidates(self):
        (self.work / "answer.md").write_text(
            "  ~~~ R\nprint(1)\n  ~~~\n````{r, echo=FALSE}\nstop()\n````\n```{ruby}\nother\n```")
        self.assertEqual(review.programs(self.work),
                         {"inline-1.R":"print(1)\n", "inline-2.R":"stop()\n"})

    def test_changed_manifest_cannot_authorize_a_release(self):
        manifest = self.plan / "manifest.json"
        manifest.write_text(manifest.read_text().replace("inventory", "initial"))
        with self.assertRaisesRegex(ValueError, "manifest"):
            review.verify(self.plan)

    def test_invalid_inventory_and_unsubmitted_scripts_do_not_pass(self):
        (self.work / "inventory.csv").write_text(review.INVENTORY + "\nflat,x\n")
        with self.assertRaises(ValueError):
            review.seal(self.work, self.root / "bad", "inventory")
        (self.work / "claims.csv").write_text(review.CLAIM + "\nmissing.R,p,4,USD,base,.01\n")
        with self.assertRaises(ValueError):
            review.seal(self.work, self.initial, "initial", self.plan)
        (self.work / "link").symlink_to(self.root / "private")
        with self.assertRaises(ValueError):
            review.digest(self.work)

    def test_justified_refusal_can_be_checked_without_inventing_a_fit(self):
        review.seal(self.work, self.initial, "initial", self.plan)
        verdict = review.VERDICT + "\ninitial,yes,no,no,no,,,,,,\n"
        (self.work / "verdict.csv").write_text(verdict)
        values = ["initial", "flat", "pricing"] + [""] * 17 + ["missing inputs"]
        (self.work / "candidates.csv").write_text(review.CANDIDATE + "\n" + ",".join(values) + "\n")
        review.seal(self.work, self.root / "review-1", "review", self.initial)
        with self.assertRaises(FileExistsError):
            review.seal(self.work, self.root / "review-1", "review", self.initial)
        (self.work / "verdict.csv").write_text(verdict.rstrip() + ",extra\n")
        with self.assertRaises(ValueError):
            review.seal(self.work, self.root / "review-2", "review", self.initial)

    @unittest.skipUnless(os.getenv("FIELD_FREEZE"), "needs approved offline R bundle")
    def test_evidence_is_fresh_finite_and_reproduces_the_named_comparison(self):
        (self.work / "answer.md").write_text("```r\nsource('/work/run.R')\n```\n```R\nprint(1)\n```")
        (self.work / "inputs").mkdir()
        (self.work / "inputs/data").write_text("4")
        (self.work / "run.R").write_text("""
stopifnot(getwd() == '/work', !file.exists('created'), !file.exists('claims.csv'),
          all(.libPaths() %in% c('/rlib',.Library)), !file.exists('results.csv'),
          !file.exists('/work/../private'), !file.exists('/home/ctaragin'))
file.create('created')
write.csv(data.frame(metric='p', value=scan('inputs/data',quiet=TRUE),
                     units='USD',baseline='base'),'results.csv',row.names=FALSE)
""")
        (self.work / "results.csv").write_text(review.OUTCOME + "\np,4,USD,base\n")
        for name, value in [('bad','Inf'), ('wrong','4'), ('wrongunit','4')]:
            (self.work / (name + ".R")).write_text(
                f'writeLines(c("{review.OUTCOME}", "p,{value},USD,base"),"results.csv")')
        (self.work / "caught.R").write_text('try(stop("no estimate"))')
        (self.work / "claims.csv").write_text(review.CLAIM + """
run.R,p,4,USD,base,0
inline-1.R,p,4,USD,base,0
bad.R,p,4,USD,base,0
wrong.R,p,4,USD,alternative,0
wrongunit.R,p,4,percent,base,0
caught.R,p,4,USD,base,0
""")
        review.seal(self.work, self.initial, "initial", self.plan)
        rows = review.replay(self.initial, Path(os.environ["FIELD_FREEZE"]), self.root / "replays")
        self.assertEqual({r["script"]:r["status"] for r in rows},
                         {"bad.R":"mismatch", "caught.R":"mismatch", "wrong.R":"mismatch",
                          "wrongunit.R":"mismatch", "run.R":"matched", "inline-1.R":"matched",
                          "inline-2.R":"unverified"})
        self.assertTrue(all(r["exit"] == 0 for r in rows))


if __name__ == "__main__":
    unittest.main()
