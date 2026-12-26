"""Bump an application's image tag in Git when the registry has a newer one (ADR-0017).

The applications' CI pushes one tag per merge to their main branch, of the form
``main-<YYYYMMDDHHMMSS>-<short sha>`` (attentionmatters-dev/dogbot, attentionmatters-dev/sites).
The timestamp sorts by merge order, so the newest tag is the largest one.

Usage: ``python3 tools/update_image_tag.py <owner/repository> <app folder>``,
e.g. ``attentionmatters-dev/sites sites``, with ``GH_TOKEN`` set to a token that may read
the package. Writes ``tag=<new tag>`` to ``$GITHUB_OUTPUT`` and
changes the kustomization when a newer tag exists; otherwise changes nothing.
"""

from __future__ import annotations

import base64
import json
import os
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

TAG = re.compile(r"^main-(?P<ts>[0-9]{14})-[0-9a-f]{7}$")
NEW_TAG_LINE = re.compile(r"^(?P<indent>[ \t]*)newTag:[ \t]*(?P<tag>\S+)[ \t]*$", re.MULTILINE)


def newest(tags: list[str]) -> str | None:
    """Return the newest deployable tag, or None if there is none."""
    candidates = [tag for tag in tags if TAG.match(tag)]
    return max(candidates, key=lambda tag: TAG.match(tag)["ts"], default=None)


def is_newer(candidate: str, current: str) -> bool:
    """True if candidate sorts after the current tag (any non-matching tag is older)."""
    match = TAG.match(current)
    return match is None or TAG.match(candidate)["ts"] > match["ts"]


def current_tag(text: str) -> str:
    return NEW_TAG_LINE.search(text)["tag"]


def with_tag(text: str, tag: str) -> str:
    return NEW_TAG_LINE.sub(lambda m: f"{m['indent']}newTag: {tag}", text, count=1)


def _get(url: str, headers: dict[str, str]) -> tuple[dict, str]:
    request = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response), response.headers.get("Link", "")


def registry_tags(token: str, repository: str) -> list[str]:
    """List all tags of the image in GitHub Container Registry."""
    basic = base64.b64encode(f"x:{token}".encode()).decode()
    auth, _ = _get(
        f"https://ghcr.io/token?service=ghcr.io&scope=repository:{repository}:pull",
        {"Authorization": f"Basic {basic}"},
    )
    headers = {"Authorization": f"Bearer {auth['token']}"}
    tags: list[str] = []
    url = f"https://ghcr.io/v2/{repository}/tags/list?n=1000"
    while url:
        page, link = _get(url, headers)
        tags.extend(page.get("tags") or [])
        next_page = re.search(r"<([^>]+)>;\s*rel=\"next\"", link)
        url = f"https://ghcr.io{next_page[1]}" if next_page else ""
    return tags


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        print(__doc__)
        return 2
    repository, app = argv
    kustomization = Path("apps") / app / "kustomization.yaml"
    if not kustomization.exists():
        print(f"{kustomization} does not exist; nothing to update.")
        return 0
    try:
        tags = registry_tags(os.environ["GH_TOKEN"], repository)
    except urllib.error.HTTPError as error:
        # No image yet, or this repository has no read access to the package.
        print(f"::warning::Cannot list tags of ghcr.io/{repository}: HTTP {error.code}")
        return 0
    text = kustomization.read_text(encoding="utf-8")
    candidate = newest(tags)
    if candidate is None or not is_newer(candidate, current_tag(text)):
        print("No newer image.")
        return 0
    kustomization.write_text(with_tag(text, candidate), encoding="utf-8")
    with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as output:
        output.write(f"tag={candidate}\n")
    print(f"Newer image: {candidate}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
