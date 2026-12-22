"""Exercise real Git promotion against disposable remotes and a simulated registry."""
import contextlib
import io
import unittest
from unittest.mock import patch

import publish_universe as pub
import test_push_coordinated_release as fixtures


def record(item):
    return dict(Package=item["package"], Version=item["version"], RemoteSha=item["sha"],
                _status="success", _jobs=[dict(config=c, check="OK") for c in
                ("source", "linux-release-x86_64", "windows-release-x86_64", "macos-release-arm64")])


class BuildTests(unittest.TestCase):
    def test_stale_or_incomplete_build_cannot_unlock_next_stage(self):
        item = dict(package="antitrust", version="1.0", sha="a" * 40)
        data = record(item)
        self.assertTrue(pub.ready(item, data))
        self.assertFalse(pub.ready(item, dict(data, RemoteSha="b" * 40)))
        self.assertFalse(pub.ready(item, dict(data, _status="pending")))
        for job in data["_jobs"]:
            self.assertFalse(pub.ready(item, dict(data, _jobs=[j for j in data["_jobs"] if j != job])))
        data["_jobs"][0]["check"] = "NOTE"
        self.assertTrue(pub.ready(item, data))
        data["_jobs"][2]["check"] = "FAIL"
        with self.assertRaisesRegex(pub.PushError, "windows-release"):
            pub.ready(item, data)
        with self.assertRaisesRegex(pub.PushError, "wrong version"):
            pub.ready(item, dict(data, Version="2.0"))

    def test_old_binary_failure_does_not_mask_a_new_success(self):
        item = dict(package="trade", version="1.0", sha="a" * 40)
        fresh = record(item)
        stale = dict(fresh, RemoteSha="b" * 40, _status="failure")
        with patch.object(pub, "request", side_effect=[[stale], None, [fresh]]) as request, \
             patch.object(pub.time, "sleep") as sleep:
            pub.wait_live([item], 60, 10, sync=True)
            sleep.assert_called_once_with(10)
            self.assertEqual(request.call_args_list[1].args, ("sync", "PATCH"))

    def test_stalled_publication_times_out_without_repeated_sync(self):
        item = dict(package="trade", version="1.0", sha="a" * 40)
        with patch.object(pub, "request", return_value=[]) as request, \
             patch.object(pub.time, "monotonic", side_effect=[0, 1, 61]), \
             patch.object(pub.time, "sleep"):
            with self.assertRaisesRegex(pub.PushError, "timed out"):
                pub.wait_live([item], 60, 10, sync=True)
        self.assertEqual([c.args for c in request.call_args_list].count(("sync", "PATCH")), 1)


class PromotionTests(unittest.TestCase):
    def setUp(self):
        self.git = fixtures.ReleasePushTests()
        self.addCleanup(self.git.doCleanups)
        self.git.setUp()
        self.assertEqual(self.git.invoke("--push"), 0)
        self.inputs = ["--repositories-root", str(self.git.local)]
        for name, path in self.git.paths.items():
            self.inputs.extend(["--" + name, str(path)])
        self.plan = pub.release.local_plan(pub.release.plan_parser("test").parse_args(self.inputs))
        self.syncs = []
        self.live = []
        self.request = patch.object(pub, "request", side_effect=self.registry)
        self.mock = self.request.start()
        self.addCleanup(self.request.stop)

    def promoted(self):
        return {i["package"] for i in self.plan if self.git.git(
            self.git.remotes / i["package"], "rev-parse", i["target_ref"]) == i["sha"]}

    def registry(self, endpoint, method="GET"):
        if (endpoint, method) == ("sync", "PATCH"):
            names = self.promoted()
            self.syncs.append(names)
            self.live = [record(i) for i in self.plan if i["package"] in names]
        else:
            self.assertEqual((endpoint, method), ("packages", "GET"))
        return self.live

    def invoke(self, *flags):
        with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            return pub.main(self.inputs + ["--timeout", "2", "--poll", "1"] + list(flags))

    def test_failed_binary_blocks_dependents_and_resume_does_not_repush(self):
        self.assertEqual(self.invoke(), 0)
        self.assertEqual(self.invoke("--check-remote"), 0)
        self.mock.assert_not_called()
        self.assertEqual(self.promoted(), set())
        def broken(endpoint, method="GET"):
            data = self.registry(endpoint, method)
            data[0]["_jobs"][2]["check"] = "FAIL"
            return data
        self.mock.side_effect = broken
        self.assertEqual(self.invoke("--publish"), 1)
        self.assertEqual(self.promoted(), {"antitrust"})
        self.live[0]["_jobs"][2]["check"] = "OK"
        self.mock.side_effect = self.registry
        self.assertEqual(self.invoke("--publish"), 0)
        middle = {"antitrust", "coordination", "vertical", "financial"}
        self.assertEqual(self.syncs, [{"antitrust"}, middle, middle | {"trade"}, set(pub.REQUIRES)])
        with patch.object(pub.release, "push_one", side_effect=AssertionError("duplicate push")):
            self.assertEqual(self.invoke("--publish"), 0)
        self.assertEqual(len(self.syncs), 4)
        self.git.assert_preserved()

    def test_independent_release_never_moves_unselected_heads(self):
        self.assertEqual(self.invoke("--publish", "--only", "financial"), 1)
        self.assertEqual(self.promoted(), set())
        self.assertEqual(self.invoke("--publish", "--only", "antitrust"), 0)
        self.git.git(self.git.local / "antitrust", "update-ref", "-d", self.git.ref)
        self.assertEqual(self.invoke("--publish", "--only", "financial"), 0)
        self.assertEqual(self.promoted(), {"antitrust", "financial"})
        self.assertEqual(len(self.syncs), 2)

    def test_missing_last_candidate_prevents_first_promotion(self):
        self.git.git(self.git.remotes / "antitrustBayes", "update-ref", "-d", self.git.ref)
        self.assertEqual(self.invoke("--publish"), 1)
        self.assertEqual(self.promoted(), set())
        self.mock.assert_not_called()
