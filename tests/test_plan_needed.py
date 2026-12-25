"""Checks for the required check "Plan" and its script plan_needed.sh."""

from __future__ import annotations

import json
import subprocess
from pathlib import Path

import pytest
import yaml

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "tools" / "plan_needed.sh"
WORKFLOW = ".github/workflows/terraform.yml"
CREDENTIALS = {"HCLOUD_TOKEN": "x", "TAILSCALE_OAUTH_CLIENT_ID": "x", "AWS_ROLE": "x"}


def git(cwd: Path, *args: str) -> None:
    identity = ["-c", "user.name=t", "-c", "user.email=t@example.com"]
    subprocess.run(["git", *identity, *args], cwd=cwd, check=True, capture_output=True)


def decide(
    tmp_path: Path, changed: list[str], env: dict[str, str]
) -> subprocess.CompletedProcess[str]:
    git(tmp_path, "init", "-q")
    for name in ("infra/hetzner/main.tf", WORKFLOW, "README.md"):
        (tmp_path / name).parent.mkdir(parents=True, exist_ok=True)
        (tmp_path / name).write_text("old", encoding="utf-8")
    git(tmp_path, "add", "-A")
    git(tmp_path, "commit", "-q", "-m", "base")
    for name in changed:
        (tmp_path / name).write_text("new", encoding="utf-8")
    git(tmp_path, "commit", "-q", "-a", "-m", "change")
    return subprocess.run(
        ["bash", str(SCRIPT), "HEAD^1", "HEAD"],
        cwd=tmp_path,
        env={"PATH": "/usr/bin:/bin", **env},
        capture_output=True,
        text=True,
        check=False,
    )


@pytest.mark.parametrize("changed", ["infra/hetzner/main.tf", WORKFLOW])
def test_infrastructure_change_is_planned(tmp_path: Path, changed: str) -> None:
    result = decide(tmp_path, [changed], CREDENTIALS)
    assert (result.returncode, result.stdout) == (0, "ready=true\n")


def test_other_change_needs_no_plan_and_no_credentials(tmp_path: Path) -> None:
    result = decide(tmp_path, ["README.md"], {})
    assert (result.returncode, result.stdout) == (0, "ready=false\n")


@pytest.mark.parametrize("missing", sorted(CREDENTIALS))
def test_infrastructure_change_without_credentials_fails(
    tmp_path: Path, missing: str
) -> None:
    env = CREDENTIALS | {missing: "", "AUTHOR": "dependabot[bot]"}
    result = decide(tmp_path, ["infra/hetzner/main.tf", WORKFLOW], env)
    assert result.returncode != 0
    assert "ready=" not in result.stdout


def test_dependabot_may_bump_actions_in_the_workflow(tmp_path: Path) -> None:
    result = decide(tmp_path, [WORKFLOW], {"AUTHOR": "dependabot[bot]"})
    assert (result.returncode, result.stdout) == (0, "ready=false\n")


def test_unknown_revision_fails(tmp_path: Path) -> None:
    git(tmp_path, "init", "-q")
    result = subprocess.run(
        ["bash", str(SCRIPT), "HEAD^1", "HEAD"],
        cwd=tmp_path,
        capture_output=True,
        check=False,
    )
    assert result.returncode != 0


def test_every_required_check_reports_on_every_pull_request() -> None:
    ruleset = json.loads((ROOT / ".github/rulesets/protect-main.json").read_text())
    required = {
        check["context"]
        for rule in ruleset["rules"]
        if rule["type"] == "required_status_checks"
        for check in rule["parameters"]["required_status_checks"]
    }
    assert required == {"Checks", "Commit hygiene", "Plan"}
    always = set()
    for name in ("ci.yml", "terraform.yml"):
        workflow = yaml.safe_load((ROOT / ".github/workflows" / name).read_text())
        trigger = workflow[True]["pull_request"]  # YAML 1.1 reads "on" as true
        assert not trigger or not {"paths", "paths-ignore"} & set(trigger)
        always |= {job["name"] for job in workflow["jobs"].values()}
    assert required <= always
