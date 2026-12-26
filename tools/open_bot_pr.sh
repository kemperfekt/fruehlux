#!/usr/bin/env bash
# Commits the working tree to a new branch and opens a pull request as the
# fruehlux-bot app, so that CI runs on it (ADR-0017). Needs GH_TOKEN set to the
# app's token and a checkout made with that token.
#
# Usage: tools/open_bot_pr.sh <branch> <title> <body> [--auto-merge]
set -euo pipefail

branch="$1" title="$2" body="$3" auto="${4:-}"

if [ -z "$(git status --porcelain)" ]; then
  echo "No changes."
  exit 0
fi
if git ls-remote --exit-code --heads origin "$branch" >/dev/null; then
  states="$(gh pr list --head "$branch" --state all --json state --jq '.[].state')"
  if grep -qx OPEN <<<"$states"; then
    echo "Branch $branch exists already; its pull request is still open."
    exit 0
  fi
  if [ -n "$states" ]; then
    # Closed on purpose, or merged and reverted: opening it again every run
    # would ignore that decision, staying silent would hide the standstill.
    echo "::warning::Branch $branch exists, but its pull request is closed. Delete the branch to have it opened again."
    exit 0
  fi
  echo "Branch $branch exists without a pull request, an earlier run stopped halfway; opening it now."
else
  git switch -c "$branch"
  git add -A
  # The same identity as the pull request's author. GitHub's squash merge adds the
  # commit's author as co-author; the commit hygiene check accepts only bots there.
  git -c user.name='fruehlux-bot[bot]' \
    -c user.email='367011200+fruehlux-bot[bot]@users.noreply.github.com' \
    commit -q -m "$title"
  git push -q origin "$branch"
fi
url="$(gh pr create --base main --head "$branch" --title "$title" --body "$body")"
echo "Opened $url"
if [ "$auto" = "--auto-merge" ]; then
  gh pr merge --auto --squash "$url"
fi
