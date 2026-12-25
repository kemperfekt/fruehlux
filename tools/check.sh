#!/usr/bin/env bash
# Runs the same checks locally, in the pre-commit hook and in CI.
#
# Usage: tools/check.sh [revision-range]
# The commit hygiene check covers the given range, by default origin/main..HEAD
# when origin/main exists.
#
# The infrastructure checks need terraform, checkov and trivy (install them with
# tools/install_tools.sh and requirements-dev.txt). Locally a missing tool is
# skipped with a warning; in CI (CI=true) it fails the run.
set -euo pipefail
cd "$(dirname "$0")/.."

need() { # tool
  if command -v "$1" >/dev/null; then
    return 0
  fi
  if [ "${CI:-}" = "true" ]; then
    echo "::error::$1 is not installed" >&2
    exit 1
  fi
  echo "-- $1 not installed, skipping (CI runs it)"
  return 1
}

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

echo "== GitHub Actions pinned to commit SHAs"
python3 tools/check_action_pins.py

echo "== Encrypted files for the platform key"
python3 tools/check_sops_recipients.py

echo "== Traefik settings against the chart of the pinned k3s version"
python3 tools/check_traefik_values.py

echo "== Source files within 300 lines"
python3 tools/check_file_size.py

if need terraform; then
  echo "== Terraform format"
  terraform fmt -check -recursive -diff infra

  for stack in infra/*/; do
    echo "== Terraform validate ($stack)"
    terraform -chdir="$stack" init -backend=false -input=false -no-color >/dev/null
    terraform -chdir="$stack" validate -no-color
  done
fi

if need checkov; then
  echo "== Checkov (Terraform policies)"
  checkov --config-file .checkov.yaml
fi

if need trivy; then
  echo "== Trivy (secrets and vulnerable dependencies)"
  trivy fs --config trivy.yaml .
fi
