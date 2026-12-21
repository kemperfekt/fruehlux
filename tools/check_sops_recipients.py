"""Fails if an encrypted file is not encrypted for the platform key.

The age recipient in .sops.yaml is the platform key (ADR-0028); every
encrypted file under apps/ and platform/ must name exactly that recipient.
A file encrypted for another key would merge and then stop Flux (postmortem
2026-12-11).

Usage: python3 tools/check_sops_recipients.py [file ...]
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

RECIPIENT = re.compile(r"(?:^|\s)(?:age|recipient):\s*(age1[0-9a-z]+)", re.MULTILINE)


def platform_recipient(config: str) -> str:
    found = RECIPIENT.findall(config)
    if len(set(found)) != 1:
        raise ValueError(
            f".sops.yaml must name exactly one age recipient, found {sorted(set(found))}"
        )
    return found[0]


def wrong_recipients(text: str, expected: str) -> list[str]:
    found = RECIPIENT.findall(text)
    if not found:
        return ["<none>"]
    return sorted({r for r in found if r != expected})


def main(argv: list[str]) -> int:
    expected = platform_recipient(Path(".sops.yaml").read_text(encoding="utf-8"))
    files = [Path(a) for a in argv] or sorted(
        p for root in ("apps", "platform") for p in Path(root).rglob("*.sops.yaml")
    )
    failed = 0
    for path in files:
        wrong = wrong_recipients(path.read_text(encoding="utf-8"), expected)
        if wrong:
            print(
                f"::error file={path}::encrypted for {', '.join(wrong)}, not for the platform key {expected}"
            )
            failed += 1
    print(f"{len(files)} encrypted file(s) checked, {failed} for another key.")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
