#!/usr/bin/env bash
# Decides for the required check "Plan" whether a pull request needs a Terraform
# plan. Prints "ready=true" or "ready=false" for $GITHUB_OUTPUT; fails if a plan
# is needed but the credentials are missing, so that no infrastructure change
# merges without a plan.
#
# Usage: tools/plan_needed.sh <base> <head>
# Environment: HCLOUD_TOKEN, TAILSCALE_OAUTH_CLIENT_ID, AWS_ROLE, AUTHOR
set -euo pipefail

workflow=.github/workflows/terraform.yml
changed="$(git diff --name-only --no-renames "$1" "$2" -- infra/hetzner "$workflow")"

if [ -z "$changed" ]; then
  echo "::notice::No change to the infrastructure, nothing to plan." >&2
  echo "ready=false"
elif [ -n "${HCLOUD_TOKEN:-}" ] && [ -n "${TAILSCALE_OAUTH_CLIENT_ID:-}" ] && [ -n "${AWS_ROLE:-}" ]; then
  echo "ready=true"
elif [ "${AUTHOR:-}" = "dependabot[bot]" ] && [ "$changed" = "$workflow" ]; then
  # Dependabot gets no secrets; it only bumps pinned actions in the workflow.
  echo "::notice::Dependabot changed only the workflow, not the infrastructure; no plan." >&2
  echo "ready=false"
else
  echo "::error::The infrastructure changes, but the credentials are missing (docs/runbooks/cluster.md); no plan possible." >&2
  exit 1
fi
