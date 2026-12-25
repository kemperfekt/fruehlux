"""Checks for open_bot_pr.sh with a local remote and a stand-in for gh."""

from __future__ import annotations

import subprocess
from pathlib import Path

import pytest

from tools.check_commit_hygiene import Commit, violations

SCRIPT = Path(__file__).resolve().parent.parent / "tools" / "open_bot_pr.sh"
GH = """#!/bin/bash
echo "$1 $2" >> "$CALLS"
case "$1 $2" in
  "pr list") printf '%s' "$STATES" ;;
  "pr create") echo https://example.com/pr/1 ;;
esac
"""


def git(cwd: Path, *args: str) -> str:
    return subprocess.run(
        ["git", "-c", "user.name=t", "-c", "user.email=t@example.com", *args],
        cwd=cwd,
        check=True,
        capture_output=True,
        text=True,
    ).stdout


def run(tmp_path: Path, *, branch_exists: bool, states: str = "") -> tuple[str, str]:
    """Runs the script on a changed checkout; returns its output and the gh calls."""
    remote, work, bin_dir = (tmp_path / n for n in ("remote", "work", "bin"))
    for folder in (remote, work, bin_dir):
        folder.mkdir()
    git(remote, "init", "-q", "--bare")
    git(work, "init", "-q", "-b", "main")
    git(work, "remote", "add", "origin", str(remote))
    (work / "file").write_text("old", encoding="utf-8")
    git(work, "add", "-A")
    git(work, "commit", "-q", "-m", "start")
    git(work, "push", "-q", "origin", "main")
    if branch_exists:
        git(work, "push", "-q", "origin", "main:bot/x")
    (work / "file").write_text("new", encoding="utf-8")
    (bin_dir / "gh").write_text(GH, encoding="utf-8")
    (bin_dir / "gh").chmod(0o755)
    calls = tmp_path / "calls"
    calls.touch()
    result = subprocess.run(
        ["bash", str(SCRIPT), "bot/x", "chore: x", "Body", "--auto-merge"],
        cwd=work,
        env={
            "PATH": f"{bin_dir}:/usr/bin:/bin",
            "HOME": str(tmp_path),
            "CALLS": str(calls),
            "STATES": states,
        },
        check=True,
        capture_output=True,
        text=True,
    )
    assert "bot/x" in git(work, "ls-remote", "--heads", "origin")
    return result.stdout, calls.read_text(encoding="utf-8")


def test_new_branch_gets_a_pull_request(tmp_path: Path) -> None:
    output, calls = run(tmp_path, branch_exists=False)
    assert "Opened" in output
    assert calls == "pr create\npr merge\n"


def test_commit_carries_the_identity_of_the_bot(tmp_path: Path) -> None:
    run(tmp_path, branch_exists=False)
    log = git(tmp_path / "remote", "log", "-1", "--format=%an|%ae|%ce|%B", "bot/x")
    author, author_email, committer_email, message = log.strip().split("|")
    assert author == "fruehlux-bot[bot]"
    assert violations(Commit("x", author_email, committer_email, message)) == []


def test_branch_without_pull_request_gets_one(tmp_path: Path) -> None:
    output, calls = run(tmp_path, branch_exists=True)
    assert "Opened" in output
    assert calls == "pr list\npr create\npr merge\n"


def test_open_pull_request_is_left_alone(tmp_path: Path) -> None:
    output, calls = run(tmp_path, branch_exists=True, states="CLOSED\nOPEN\n")
    assert "still open" in output
    assert calls == "pr list\n"


@pytest.mark.parametrize("state", ["CLOSED", "MERGED"])
def test_closed_pull_request_is_reported(tmp_path: Path, state: str) -> None:
    output, calls = run(tmp_path, branch_exists=True, states=f"{state}\n")
    assert "::warning::" in output
    assert calls == "pr list\n"
