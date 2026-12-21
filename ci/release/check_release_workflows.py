#!/usr/bin/env python3
"""Statically validate and smoke-test the seven-package release workflows.

This guards material CI failures: duplicate YAML keys, invalid job-level GitHub
contexts, malformed Bash, Rscript before R setup, and certification paths that
accept mutable or missing release SHA inputs. Release selectors are exercised
with local event/environment stubs; no remote refs are fetched.
"""

from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any

try:
    import yaml
except ImportError as error:  # pragma: no cover - environment diagnostic
    raise SystemExit("PyYAML is required to validate GitHub workflow files") from error


PACKAGES = (
    "antitrust",
    "antitrustBayes",
    "competitiontoolbox",
    "coordination",
    "financial",
    "trade",
    "vertical",
)
JOB_ENV_CONTEXTS = {"github", "needs", "strategy", "matrix", "vars", "secrets", "inputs"}
WORKFLOW_ENV_CONTEXTS = {"github", "vars", "secrets", "inputs"}
EXPRESSION_RE = re.compile(r"\$\{\{(.*?)\}\}", re.DOTALL)
CONTEXT_RE = re.compile(r"\b([A-Za-z_][A-Za-z0-9_]*)\s*(?:\.|\[)")
SHA_RE = re.compile(r"^[0-9a-fA-F]{40}$")



class DuplicateKeyLoader(yaml.SafeLoader):
    """Safe YAML loader that rejects duplicate keys at every mapping depth."""


def construct_unique_mapping(loader: DuplicateKeyLoader, node: Any, deep: bool = False) -> dict:
    loader.flatten_mapping(node)
    result = {}
    for key_node, value_node in node.value:
        key = loader.construct_object(key_node, deep=deep)
        try:
            duplicate = key in result
        except TypeError as error:
            raise yaml.constructor.ConstructorError(
                "while constructing a mapping", node.start_mark,
                "found an unhashable mapping key", key_node.start_mark,
            ) from error
        if duplicate:
            raise yaml.constructor.ConstructorError(
                "while constructing a mapping", node.start_mark,
                f"found duplicate key {key!r}", key_node.start_mark,
            )
        result[key] = loader.construct_object(value_node, deep=deep)
    return result


DuplicateKeyLoader.add_constructor(
    yaml.resolver.BaseResolver.DEFAULT_MAPPING_TAG, construct_unique_mapping
)


def fail(message: str) -> None:
    raise ValueError(message)


def load_workflow(path: Path) -> dict[str, Any]:
    try:
        document = yaml.load(path.read_text(encoding="utf-8"), Loader=DuplicateKeyLoader)
    except (OSError, yaml.YAMLError) as error:
        fail(f"{path}: invalid or duplicate-key YAML: {error}")
    if not isinstance(document, dict) or not isinstance(document.get("jobs"), dict):
        fail(f"{path}: workflow must define a jobs mapping")
    return document


def event_config(document: dict[str, Any]) -> dict[str, Any]:
    # PyYAML's YAML 1.1 resolver treats the GitHub key "on" as boolean True.
    value = document.get("on", document.get(True, {}))
    return value if isinstance(value, dict) else {}


def strings(value: Any):
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for nested in value.values():
            yield from strings(nested)
    elif isinstance(value, (list, tuple)):
        for nested in value:
            yield from strings(nested)


def check_context_mapping(mapping: Any, allowed: set[str], label: str) -> None:
    if not isinstance(mapping, dict):
        return
    for key, value in mapping.items():
        for text in strings(value):
            for expression in EXPRESSION_RE.findall(text):
                for match in CONTEXT_RE.finditer(expression):
                    context = match.group(1)
                    if context not in allowed:
                        fail(f"{label}.{key} uses unavailable GitHub context {context!r}")


def step_list(job: dict[str, Any]) -> list[dict[str, Any]]:
    steps = job.get("steps", [])
    return steps if isinstance(steps, list) else []


def validate_workflow(path: Path, document: dict[str, Any]) -> None:
    check_context_mapping(
        document.get("env"), WORKFLOW_ENV_CONTEXTS, f"{path}: workflow env"
    )
    for job_name, job in document["jobs"].items():
        if not isinstance(job, dict):
            fail(f"{path}: job {job_name!r} must be a mapping")
        check_context_mapping(
            job.get("env"), JOB_ENV_CONTEXTS, f"{path}: job {job_name} env"
        )
        steps = step_list(job)
        r_setup = [
            index for index, step in enumerate(steps)
            if str(step.get("uses", "")).startswith("r-lib/actions/setup-r@")
        ]
        for index, step in enumerate(steps):
            script = step.get("run")
            if not isinstance(script, str):
                continue
            shell = str(step.get("shell", "")).strip().lower()
            runs_on = " ".join(str(item) for item in (job.get("runs-on", "") if isinstance(job.get("runs-on", ""), list) else [job.get("runs-on", "")])).lower()
            bash_script = shell == "bash" or (not shell and ("ubuntu" in runs_on or "linux" in runs_on))
            if bash_script:
                result = subprocess.run(
                    ["bash", "-n"], input=script, text=True, capture_output=True, check=False
                )
                if result.returncode:
                    fail(f"{path}: job {job_name} step {index + 1} fails bash -n: {result.stderr.strip()}")
            calls_r = shell.startswith("rscript") or re.search(r"(^|[\s;&|])Rscript(?:\s|$)", script) is not None
            if calls_r and (not r_setup or r_setup[0] >= index):
                fail(f"{path}: job {job_name} step {index + 1} calls Rscript before setup-r")

    dispatch = event_config(document).get("workflow_dispatch", {})
    inputs = dispatch.get("inputs", {}) if isinstance(dispatch, dict) else {}
    release_inputs = [name for name in inputs if name.endswith("_release_sha")]
    if not release_inputs:
        return
    if "release_certification" not in inputs:
        fail(f"{path}: release SHA inputs exist without a release_certification dispatch input")

    bindings: list[tuple[str, str]] = []
    for job in document["jobs"].values():
        if not isinstance(job, dict):
            continue
        scopes = [document.get("env", {}), job.get("env", {})]
        steps = step_list(job)
        scopes.extend(step.get("env", {}) for step in steps if isinstance(step, dict))
        for scope in scopes:
            if isinstance(scope, dict):
                bindings.extend((str(key), str(value)) for key, value in scope.items())
    for field in release_inputs:
        package = field.removesuffix("_release_sha").upper().replace("-", "_")
        aliases = {
            name for name, value in bindings
            if name in {f"{package}_RELEASE_SHA", f"{package}_RELEASE_SHA_INPUT"}
            and f"inputs.{field}" in value
        }
        if not aliases:
            fail(f"{path}: {field} is not bound to a raw release SHA environment variable")
        # Guards may live in scripts or composite actions. Exercise the
        # actual selector below with every raw input missing and malformed.
        if path.parent.parent.parent.name not in SELECTORS:
            fail(f"{path}: release inputs have no registered selector smoke test")


def parse_dcf(path: Path) -> dict[str, str]:
    fields: dict[str, str] = {}
    current: str | None = None
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line.strip():
            continue
        if line[0].isspace() and current:
            fields[current] += " " + line.strip()
        elif ":" in line:
            current, value = line.split(":", 1)
            fields[current.strip()] = value.strip()
    return fields


def description_remotes(package_root: Path) -> dict[str, str]:
    entries = parse_dcf(package_root / "DESCRIPTION").get("Remotes", "").split(",")
    result = {}
    for entry in filter(None, (item.strip() for item in entries)):
        match = re.fullmatch(r"luciu5/([^/@]+)@([0-9a-fA-F]{40})", entry)
        if not match or match.group(1) in result:
            fail(f"{package_root.name}: malformed or duplicate full-SHA Remote {entry!r}")
        result[match.group(1)] = match.group(2).lower()
    return result


# Workflow, job, selector step, dependency names in release order.
STACK = ("antitrust", "coordination", "trade")
SELECTORS = {
    "antitrustBayes": ("qa.yml", "fast", "dependency-refs", STACK),
    "competitiontoolbox": (
        "dependency-stack-qa.yml", "dependency-stack",
        "Initialize isolated library and provenance", STACK + ("vertical",),
    ),
    "coordination": ("R-CMD-check.yaml", "check", "antitrust-ref", STACK[:1]),
    "financial": ("qa.yml", "check", "antitrust-ref", STACK[:1]),
    "trade": ("qa.yml", "check", "release-pins", STACK[:2]),
    "vertical": ("R-CMD-check.yaml", "check", "refs", STACK),
}


def check_core(root: Path) -> None:
    # The core has no upstream package to select. Its suite must test this
    # exact event revision through a fixed reusable workflow.
    workflow = load_workflow(root / ".github/workflows/suite.yml")
    job = workflow["jobs"].get("integration", {})
    target = "oligopod/ioverse/.github/workflows/suite.yml@"
    uses = job.get("uses", "")
    if not uses.startswith(target) or not SHA_RE.fullmatch(uses[len(target):]):
        fail("antitrust: missing or mutable shared integration workflow")
    if job.get("with", {}).get("antitrust_sha") != "${{ github.sha }}":
        fail("antitrust: integration must pass the event SHA")


def selector_pins(root: Path, names: tuple[str, ...]) -> tuple[Path, dict[str, str]]:
    if root.name == "competitiontoolbox":
        source, pins = Path("DESCRIPTION"), description_remotes(root)
    elif root.name == "coordination":
        source = Path(".github/antitrust-release-sha")
        pins = {"antitrust": (root / source).read_text().strip()}
    else:
        source = Path("ci/release-dependencies.json")
        pins = json.loads((root / source).read_text())
    if not isinstance(pins, dict) or set(pins) != set(names) or not all(
        isinstance(pin, str) and SHA_RE.fullmatch(pin) for pin in pins.values()
    ):
        fail(f"{root.name}: expected exact release pins for {names}")
    return source, {name: pins[name].lower() for name in names}


def selector_step(steps, selector):
    for step in steps:
        if selector in (step.get("id"), step.get("name")) and isinstance(step.get("run"), str):
            return step["run"]
    fail(f"Missing release selector step {selector!r}")


def selector_scripts(root: Path, workflow: str, job: str, selector: str, names):
    document = load_workflow(root / ".github/workflows" / workflow)
    inputs = event_config(document)["workflow_dispatch"]["inputs"]
    if {key for key in inputs if key.endswith("_release_sha")} != {f"{n}_release_sha" for n in names}:
        fail(f"{root.name}: untested or missing release inputs")
    steps = step_list(document["jobs"][job])
    if root.name == "antitrustBayes":
        if not any(step.get("uses") == "./ci/setup-stack" for step in steps):
            fail("Bayesian QA no longer calls the tested setup action")
        action = yaml.load((root / "ci/setup-stack/action.yml").read_text(), Loader=DuplicateKeyLoader)
        steps = action["runs"]["steps"]
    automatic = selector_step(steps, selector)
    # Trade uses a distinct dispatch step and falls back to requested refs
    # for checkout when its automatic selector is skipped.
    manual = selector_step(steps, "Validate dependency refs for release certification") \
        if root.name == "trade" else automatic
    return automatic, manual


def key_values(path: Path) -> dict[str, str]:
    if not path.exists():
        return {}
    result = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if "=" in line:
            key, value = line.split("=", 1)
            result[key] = value
    return result


def selector_environment(package: str, temp: Path) -> dict[str, str]:
    env = os.environ.copy()
    env.update({
        "RUNNER_TEMP": str(temp),
        "GITHUB_OUTPUT": str(temp / "output"),
        "GITHUB_ENV": str(temp / "env"),
        "GITHUB_STEP_SUMMARY": str(temp / "summary"),
        "GITHUB_EVENT_NAME": "push",
        "GITHUB_REF": "refs/heads/release/validator-smoke",
        "GITHUB_HEAD_REF": "",
        "GITHUB_BASE_REF": "",
        "RELEASE_CERTIFICATION": "false",
        "RELEASE_PIN_BUILD": "true",
        "AUTOMATIC_RELEASE_PINS": "true",
        "ANTITRUST_RELEASE_SHA": "",
        "ANTITRUST_RELEASE_SHA_INPUT": "",
        "COORDINATION_RELEASE_SHA": "",
        "COORDINATION_RELEASE_SHA_INPUT": "",
        "TRADE_RELEASE_SHA": "",
        "VERTICAL_RELEASE_SHA": "",
        "ANTITRUST_REQUESTED_REF": "master",
        "COORDINATION_REQUESTED_REF": "main",
        "TRADE_REQUESTED_REF": "master",
        "ANTITRUST_REF": "master",
        "COORDINATION_REF": "main",
        "TRADE_REF": "master",
        "VERTICAL_REF": "main",
        "ANTITRUST_DEVELOPMENT_REF": "master",
        "TEST_TIER": "FAST",
        "RELEASE_BRANCH_BUILD": "true",
    })
    if package == "coordination":
        env.update({
            "EVENT_NAME": "push",
            "EVENT_REF": env["GITHUB_REF"],
            "EVENT_HEAD_REF": "",
            "EVENT_BASE_REF": "",
        })
    if package == "competitiontoolbox":
        bin_dir = temp / "bin"
        bin_dir.mkdir()
        stub = bin_dir / "git"
        stub.write_text("#!/bin/sh\nprintf '" + ("0" * 40) + "\\n'\n", encoding="utf-8")
        stub.chmod(0o755)
        env["PATH"] = str(bin_dir) + os.pathsep + env.get("PATH", "")
    return env


def smoke_selector(sources_root: Path, package: str) -> str:
    root = sources_root / package
    workflow, job, selector, names = SELECTORS[package]
    automatic, manual = selector_scripts(root, workflow, job, selector, names)
    source, pins = selector_pins(root, names)
    if package == "competitiontoolbox" and not shutil.which("Rscript"):
        fail("Rscript is required to exercise the toolbox DESCRIPTION parser")

    with tempfile.TemporaryDirectory(prefix="release-selector-") as temp_name:
        temp = Path(temp_name)
        base = selector_environment(package, temp)
        for path in (source, "ci/select-refs.py", "ci/dependency-refs.py",
                     "ci/release_pins.py", ".ci/dependency-refs.sh"):
            if (root / path).is_file():
                (temp / path).parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(root / path, temp / path)

        def run(label, candidates=None, reject=False):
            env = base.copy()
            script = automatic
            if candidates is not None:
                script = manual
                env.update(GITHUB_EVENT_NAME="workflow_dispatch", GITHUB_REF="refs/heads/main",
                           RELEASE_CERTIFICATION="true", RELEASE_BRANCH_BUILD="false",
                           AUTOMATIC_RELEASE_PINS="false")
                for name, value in candidates.items():
                    env[name.upper() + "_RELEASE_SHA"] = value
                    if package == "trade":
                        env[name.upper() + "_RELEASE_SHA_INPUT"] = value
                        env[name.upper() + "_REQUESTED_REF"] = value or base[name.upper() + "_REQUESTED_REF"]
            script = script.replace("${{ github.run_id }}", "validator-run").replace("${{ github.run_attempt }}", "1")
            for key in ("GITHUB_OUTPUT", "GITHUB_ENV"):
                Path(env[key]).unlink(missing_ok=True)
            result = subprocess.run(
                ["bash", "-e"], input=script, cwd=temp, env=env,
                text=True, capture_output=True, timeout=30, check=False,
            )
            if reject:
                if not result.returncode:
                    fail(f"{label} was accepted")
                return
            if result.returncode:
                fail(f"{label} failed: {result.stderr.strip()}")
            if package == "trade" and candidates is not None:
                return  # The dispatch step validates inputs without writing outputs.
            outputs = key_values(Path(env["GITHUB_ENV" if package == "competitiontoolbox" else "GITHUB_OUTPUT"]))
            for name in names:
                key = {"antitrustBayes": f"{name}_ref", "competitiontoolbox": f"{name.upper()}_REF",
                       "coordination": "ref", "financial": "antitrust_ref"}.get(package, name)
                if outputs.get(key, "").lower() != pins[name]:
                    fail(f"{label}: expected {key}={pins[name]}, got {outputs.get(key)!r}")

        run("release push")
        run("valid manual certification", pins)
        for name in names:
            for bad in ("", "main", "g" * 40):
                run(f"manual {name}={bad!r}", {**pins, name: bad}, reject=True)
        original = (temp / source).read_text()
        for name in names:
            corrupted = re.sub(pins[name], "main", original, flags=re.IGNORECASE)
            (temp / source).write_text(corrupted)
            run(f"mutable automatic {name} pin", reject=True)
    return f"{package}: exact release pins verified, invalid automatic and manual inputs rejected"


def validate_all(sources_root: Path) -> None:
    workflows = []
    for package in PACKAGES:
        package_root = sources_root / package
        if not package_root.is_dir():
            fail(f"missing staged source root: {package_root}")
        paths = sorted(
            path for path in (package_root / ".github/workflows").glob("*")
            if path.suffix in {".yml", ".yaml"}
        )
        if not paths:
            fail(f"{package}: no GitHub workflow YAML files found")
        for path in paths:
            document = load_workflow(path)
            validate_workflow(path, document)
            workflows.append(path)
    print(f"Static workflow checks passed for {len(workflows)} files across {len(PACKAGES)} roots")
    check_core(sources_root / "antitrust")
    print("antitrust: pinned integration workflow and event SHA verified")
    smoke_errors = []
    for package in SELECTORS:
        try:
            print(smoke_selector(sources_root, package))
        except (OSError, ValueError, subprocess.SubprocessError, json.JSONDecodeError) as error:
            smoke_errors.append(f"{package}: {error}")
            print(f"{package}: selector smoke failed: {error}", file=sys.stderr)
    if smoke_errors:
        fail("automatic selector smoke failures: " + "; ".join(smoke_errors))


def main() -> int:
    default_root = Path(__file__).resolve().parents[3]
    sources_root = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else default_root
    try:
        validate_all(sources_root)
    except (OSError, ValueError, subprocess.SubprocessError, json.JSONDecodeError) as error:
        print(f"release workflow validation failed: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
