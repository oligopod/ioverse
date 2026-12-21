# Coordinated releases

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
Historical [antitrust evidence](https://github.com/luciu5/antitrust/tree/c0da3f45d3a547e4f7639f31311682fe6b0fbba2/artifacts)
stays with the revision that produced it.

These tools originated in [antitrust](https://github.com/luciu5/antitrust/tree/c0da3f45d3a547e4f7639f31311682fe6b0fbba2/ai/package_audit)
under CC0. The former static template is replaced by make_template.py.

## Verify publication

Update expected.csv with the seven versions and full commit IDs at each
coordinated release. Run `python3 ci/release/check_distribution.py` with curl
on PATH to compare the public R-universe index and each source archive's
DESCRIPTION against those IDs. Supply a new directory as an optional argument
to keep the verified archives for installation. A pending build or a newer
revision also fails this exact snapshot check.
