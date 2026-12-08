"""Fail if a tracked source file is longer than 300 lines (ADR-0016).

Long files are an early sign of architecture erosion. Documentation, lock
files and data files are not checked. A file that must stay longer is listed
in EXCEPTIONS with a reason.

Usage: tools/check_file_size.py [files]  (default: all files tracked by git)
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

LIMIT = 300
SOURCE_SUFFIXES = {".py", ".sh", ".tf", ".tftpl", ".yml", ".yaml", ".toml"}
# Path -> reason. Keep this list short; every entry needs a reason.
EXCEPTIONS: dict[str, str] = {}


def is_source(path: str) -> bool:
    return Path(path).suffix in SOURCE_SUFFIXES


def too_long(path: str, lines: int, exceptions: dict[str, str] = EXCEPTIONS) -> bool:
    return lines > LIMIT and path not in exceptions


def tracked_files() -> list[str]:
    result = subprocess.run(["git", "ls-files"], capture_output=True, text=True, check=True)
    return result.stdout.splitlines()


def main(argv: list[str]) -> int:
    files = [f for f in (argv or tracked_files()) if is_source(f)]
    failed = False
    for path in files:
        lines = len(Path(path).read_text(encoding="utf-8").splitlines())
        if too_long(path, lines):
            print(f"{path}: {lines} lines (limit {LIMIT}); split it or add an exception with a reason")
            failed = True
    if failed:
        return 1
    print(f"{len(files)} source file(s) within {LIMIT} lines.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
