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
  echo "Branch $branch exists already; its pull request is still open."
  exit 0
fi

git switch -c "$branch"
git add -A
git -c user.name=kemperfekt -c user.email=206081446+kemperfekt@users.noreply.github.com \
  commit -q -m "$title"
git push -q origin "$branch"
url="$(gh pr create --base main --head "$branch" --title "$title" --body "$body")"
echo "Opened $url"
if [ "$auto" = "--auto-merge" ]; then
  gh pr merge --auto --squash "$url"
fi
