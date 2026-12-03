#!/usr/bin/env bash
# Runs the same checks locally, in the pre-commit hook and in CI.
# Story 3 adds the Terraform checks here.
#
# Usage: tools/check.sh [revision-range]
# The commit hygiene check covers the given range, by default origin/main..HEAD
# when origin/main exists.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== Tool tests"
python3 -m pytest -q tests

range="${1:-}"
if [ -z "$range" ] && git rev-parse --verify --quiet origin/main >/dev/null; then
  range="origin/main..HEAD"
fi
if [ -n "$range" ]; then
  echo "== Commit hygiene ($range)"
  python3 tools/check_commit_hygiene.py "$range"
fi
