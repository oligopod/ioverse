# Coordinated releases

Use this process for breaking changes that span repositories. Routine fixes
use the minimum versions in DESCRIPTION and the published package index.
They do not require a candidate branch, changes to sibling repositories or
an update to expected.csv. That file records a release snapshot. Run
check_distribution.py against a matching snapshot when certifying a release.

Keep sibling checkouts of ioverse and the seven packages under one directory.
Run these commands from the ioverse root with Python 3.11+, PyYAML, Git, Bash and R.
The tests use temporary repositories. The workflow check executes local selector
scripts, so use trusted checkouts.

```sh
python3 -B -m unittest discover -s ci/release
python3 -B ci/release/check_release_workflows.py ..
python3 -B ci/release/make_template.py my-release > candidate.json
```

The template generator reads the seven DESCRIPTION files, including dependency
minima and Remotes. Replace each PENDING value with the reviewed full commit ID
in dependency order. Check the actual committed metadata and release pins with
`python3 -B ci/release/check_release_manifest.py candidate.json`. Pinning an
upstream version in DESCRIPTION is separate from freezing the exact source.

The default directory for a new coordinated handoff is `ioverse/artifacts/`.
Use `--help` on push_coordinated_release.py and release_workflows.py for explicit
manifest, handoff, validation, and repository paths. The push tool defaults to
a local dry run. The automated tests never publish candidate branches.
Historical [antitrust evidence](https://github.com/oligopod/antitrust/tree/c0da3f45d3a547e4f7639f31311682fe6b0fbba2/artifacts)
stays with the revision that produced it.

These tools originated in [antitrust](https://github.com/oligopod/antitrust/tree/c0da3f45d3a547e4f7639f31311682fe6b0fbba2/ai/package_audit)
under CC0. The former static template is replaced by make_template.py.

## Publish to oligopod R-universe

R-universe tracks the seven default branches. Use staged promotion for
breaking changes requiring a coordinated release. Pushing all default branches directly bypasses these checks.

First run the reviewed candidate push above with `--push`. It only creates
or updates `release/...` branches. Use the same manifest, handoff, validation
and sibling repositories for these commands from the ioverse root.

```sh
# Print the offline plan, then check the remote branches without changing them.
python3 -B ci/release/publish_universe.py
python3 -B ci/release/publish_universe.py --check-remote

# Promote the reviewed commits to main/master and wait between stages.
python3 -B ci/release/publish_universe.py --publish
```

| Stage | Packages |
| --- | --- |
| 1 | antitrust |
| 2 | coordination, vertical, financial |
| 3 | trade |
| 4 | competitiontoolbox, antitrustBayes |

The publisher only advances reviewed fast-forwards and checks the old SHA
again at push time. Each changed stage requests one universe sync. The next
stage waits for the exact versions and commit IDs, successful source and
Linux, Windows and macOS release checks, and completion of all other listed
checks. OK and NOTE pass. A failed check blocks promotion even if the overall
upload succeeded.

## Independent updates

Use the full process for coordinated releases. For a compatible change to
one package, including financial or antitrustBayes, keep the seven-entry
manifest and update just the affected entries. Check out the selected
packages and their prerequisites with enough history to verify ancestry.
The handoff and validation files may contain only the selected packages,
in the usual order. Only those packages need new release branches and
check reports. The release_workflows.py dispatcher is for the full cohort.

For example, to release financial with antitrust already published, run
these commands from ioverse after preparing the review files.

```sh
python3 -B ci/release/push_coordinated_release.py --only financial --check-remote
python3 -B ci/release/push_coordinated_release.py --only financial --push
python3 -B ci/release/publish_universe.py --only financial --check-remote
python3 -B ci/release/publish_universe.py --only financial --publish
```

The publisher verifies the exact reviewed prerequisite heads and live
builds before advancing a dependent. A pin to an earlier commit of an
unselected prerequisite can stay in place if it is an ancestor of the
reviewed commit and the reviewed version meets the declared minimum.
For transitive dependencies the intermediate package supplies the minimum.
Unrelated CI-only pins remain fixed inputs to the package tests.
Pins to selected packages and all pins in full releases must match exactly.
Update the corresponding rows in expected.csv after independent updates.

Package checks cover ordinary edits. Changes to NAMESPACE or matching
generic, registry and class files trigger integration. Dispatch integration
manually for behavioral API changes outside those paths. The hub also
runs weekly across Linux, Windows and macOS.

Polling defaults to 60 seconds with a one-hour limit per stage. Adjust
`--poll` and `--timeout` in seconds. On failure or interruption, check the
reported build or ref, then repeat the same publication command with the
same inputs. Matching heads are verified without pushing again. A missing
publication can trigger a fresh sync. No rollback is attempted. If a branch
moved to an unreviewed commit, prepare a new reviewed handoff.

## Verify publication

Update expected.csv with the seven versions and full commit IDs at each
coordinated release. Run `python3 ci/release/check_distribution.py` with curl
on PATH to compare the public R-universe index and each source archive's
DESCRIPTION against those IDs. Supply a new directory as an optional argument
to keep the verified archives for installation. A pending build or a newer
revision also fails this exact snapshot check.
