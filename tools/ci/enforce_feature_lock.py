#!/usr/bin/env python3
"""Fail-closed PR change-scope and provenance gate for Enjogerere.

This is a code-review gate, not a substitute for repository branch protection.
"""
import argparse
import fnmatch
import json
import re
import subprocess
import sys
from pathlib import Path

MANIFEST = Path(".github/feature-lock.json")
VECTORS = {"connect", "player", "offline", "ui", "infra"}
ENVIRONMENTS = {"development", "staging", "production", "none"}
BRANCH_RE = re.compile(
    r"^(?:feature/(connect|player|offline|ui)-[a-z0-9][a-z0-9-]*|"
    r"fix/(connect|player|offline|ui)-[a-z0-9][a-z0-9-]*|"
    r"recovery/(connect|player|offline|ui)-[a-z0-9][a-z0-9-]*|"
    r"infra/[a-z0-9][a-z0-9-]*)$"
)
# A narrow baseline: shared or cross-vector files require an explicitly
# reviewed infrastructure contract, never an accidental feature PR edit.
FORBIDDEN = {
    "connect": ["**/download*/**", "**/player*/**", "**/tv_shelf_layout.dart", "**/presentation-v1.json"],
    "player": ["**/connect*/**", "**/download*/**", "**/pair*/**"],
    "offline": ["**/connect*/**", "**/pair*/**", "**/tvhome.dart", "**/sidemenu.dart"],
    "ui": ["**/connect*/**", "**/pair*/**", "**/download*/**", "**/player*/**"],
}
GLOBAL_SENSITIVE = (
    ".github/workflows/**",
    "AGENTS.md",
    "**/utils/constant.dart",
    "**/utils/constants.dart",
    "**/AndroidManifest.xml",
    "**/pubspec.yaml",
    "**/build.gradle*",
    "**/gradle.properties",
)

def run_git(*args):
    return subprocess.check_output(["git", *args], text=True).strip()

def matches(path, patterns):
    return any(fnmatch.fnmatchcase(path, pattern) for pattern in patterns)

def validate(meta, branch, base_branch, changed, ancestry_ok):
    errors = []
    needed = {"schema_version", "feature_id", "feature_vector", "reason",
              "source_branch", "source_commit", "target_branch",
              "target_environment", "allowed_paths", "protected_components",
              "acceptance_tests"}
    missing = needed - meta.keys()
    if missing:
        return ["Missing manifest fields: " + ", ".join(sorted(missing))]
    vector = meta["feature_vector"]
    match = BRANCH_RE.fullmatch(branch)
    if not match:
        errors.append("Branch name violates feature/fix/recovery/infra policy")
    elif vector != ("infra" if branch.startswith("infra/") else next(v for v in match.groups() if v)):
        errors.append("Branch feature vector differs from manifest")
    if vector not in VECTORS:
        errors.append("Unknown feature vector")
    if meta["schema_version"] != 1:
        errors.append("Unsupported manifest schema_version")
    if not isinstance(meta["source_branch"], str) or not meta["source_branch"].strip():
        errors.append("Source branch is required")
    if base_branch != "main" or meta["target_branch"] != base_branch:
        errors.append("PR must target main and manifest must agree")
    if meta["target_environment"] not in ENVIRONMENTS:
        errors.append("Invalid target environment")
    if not re.fullmatch(r"[a-f0-9]{40}", str(meta["source_commit"])):
        errors.append("Source must be a full immutable 40-character commit SHA")
    if not ancestry_ok:
        errors.append("Source commit is not an ancestor of PR HEAD")
    allowed = meta["allowed_paths"]
    if not isinstance(allowed, list) or not allowed or not all(isinstance(x, str) and x for x in allowed):
        errors.append("Nonempty allowed_paths list required")
        allowed = []
    if not isinstance(meta["protected_components"], list):
        errors.append("protected_components must be a list")
    if not isinstance(meta["acceptance_tests"], list) or not meta["acceptance_tests"]:
        errors.append("acceptance_tests must be nonempty")
    if not isinstance(meta["reason"], str) or not meta["reason"].strip():
        errors.append("Reason is required")
    if not matches(str(MANIFEST), allowed):
        errors.append("Manifest itself must be in allowed_paths")
    for path in changed:
        if not matches(path, allowed):
            errors.append("Out-of-scope change: " + path)
        if matches(path, meta["protected_components"]) and vector != "infra":
            errors.append("Protected component requires independent review: " + path)
        if vector != "infra" and matches(path, GLOBAL_SENSITIVE):
            errors.append("Cross-cutting configuration requires dedicated infra review: " + path)
        if vector in FORBIDDEN and matches(path, FORBIDDEN[vector]):
            errors.append("Cross-feature modification blocked: " + path)
        if path in {".github/CODEOWNERS", ".github/workflows/feature-boundary.yml",
                    "tools/ci/enforce_feature_lock.py", "AGENTS.md"} and vector != "infra":
            errors.append("Governance file restricted to infra PR: " + path)
    return errors

def self_test():
    from copy import deepcopy
    good = {
        "schema_version": 1, "feature_id": "ENJ-PLAYER-1", "feature_vector": "player",
        "reason": "Repair player initialization", "source_branch": "main",
        "source_commit": "a" * 40, "target_branch": "main",
        "target_environment": "development",
        "allowed_paths": [".github/feature-lock.json", "enjogeleletv/lib/pages/video.dart"],
        "protected_components": [], "acceptance_tests": ["flutter test"]
    }
    assert not validate(good, "feature/player-init", "main",
                        [".github/feature-lock.json", "enjogeleletv/lib/pages/video.dart"], True)
    assert validate(good, "feature/player-init", "main", ["unrelated.dart"], True)
    assert validate(good, "feature/ui-init", "main", [".github/feature-lock.json"], True)
    assert validate(good, "feature/player-init", "main", [".github/feature-lock.json"], False)
    assert validate(good, "feature/player-init", "staging", [".github/feature-lock.json"], True)
    altered = deepcopy(good)
    altered["allowed_paths"] = [".github/feature-lock.json", "enjogeleletv/lib/connect/pair.dart"]
    assert validate(altered, "feature/player-init", "main",
                    [".github/feature-lock.json", "enjogeleletv/lib/connect/pair.dart"], True)
    print("PASS: six provenance/scope negative and positive checks")

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--branch")
    parser.add_argument("--base", default="main")
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return 0
    if not args.branch:
        parser.error("--branch is required")
    try:
        meta = json.loads(MANIFEST.read_text(encoding="utf-8"))
        source = meta.get("source_commit", "")
        head = run_git("rev-parse", "HEAD")
        ancestry = subprocess.run(["git", "merge-base", "--is-ancestor", source, head],
                                  check=False).returncode == 0
        changed = run_git("diff", "--name-only", f"origin/{args.base}...{head}").splitlines()
        errors = validate(meta, args.branch, args.base, changed, ancestry)
    except (OSError, ValueError, subprocess.CalledProcessError) as exc:
        print(f"FAIL CLOSED: {exc}", file=sys.stderr)
        return 1
    for problem in errors:
        print("BLOCK: " + problem, file=sys.stderr)
    if errors:
        return 1
    print(f"PASS: {args.branch} | source {source[:12]} | {len(changed)} scoped paths")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
