"""Checks for deploy.sh, the deployment of the monitoring stack on the NAS.

ADR-0034 (manual deploy) and ADR-0036 (daily unattended deploy with rollback).
"""

from __future__ import annotations

import subprocess
from pathlib import Path
from typing import Any

import yaml

ROOT = Path(__file__).resolve().parent.parent / "monitoring"
ALERTING = ROOT / "grafana" / "provisioning" / "alerting"


def all_rules() -> list[dict[str, Any]]:
    return [
        rule
        for name in ("rules.yaml", "applications.yaml")
        for group in yaml.safe_load((ALERTING / name).read_text(encoding="utf-8"))[
            "groups"
        ]
        for rule in group["rules"]
    ]


def test_deploy_script_starts_every_service() -> None:
    # The privacy statement names the NAS as storage of access logs (2026-12-20).
    script = (ROOT / "deploy.sh").read_text(encoding="utf-8")
    line = next(x for x in script.splitlines() if x.startswith("SERVICES=("))
    listed = line.removeprefix("SERVICES=(").removesuffix(")").split()
    compose = yaml.safe_load((ROOT / "compose.yaml").read_text(encoding="utf-8"))
    assert sorted(listed) == sorted(compose["services"])


def test_deploy_script_is_valid_bash_and_rejects_unknown_arguments(
    tmp_path: Path,
) -> None:
    script = ROOT / "deploy.sh"
    assert subprocess.run(["bash", "-n", str(script)], check=False).returncode == 0
    result = subprocess.run(
        ["bash", str(script), "--unknown"],
        env={"PATH": "/usr/bin:/bin", "MONITORING_DIR": str(tmp_path)},
        capture_output=True,
        text=True,
        check=False,
    )
    assert result.returncode != 0
    assert "unknown argument" in result.stderr
    assert not any(tmp_path.iterdir())


def test_deploy_script_binds_only_to_loopback_or_tailscale() -> None:
    script = (ROOT / "deploy.sh").read_text(encoding="utf-8")
    assert (
        r'[[ "$1" == "127.0.0.1" || "$1" =~ ^100\.[0-9]+\.[0-9]+\.[0-9]+$ ]]' in script
    )
    # Userspace Tailscale (Synology default) has no interface: fall back to loopback.
    assert 'echo "127.0.0.1"' in script


def test_deploy_recreates_containers():
    """Bind mounts point into current/, which every deploy replaces."""
    script = (ROOT / "deploy.sh").read_text()
    assert "up -d --force-recreate" in script


def run_unattended(tmp_path: Path, commit: str) -> subprocess.CompletedProcess[str]:
    """Runs deploy.sh --unattended against a local source, without Docker."""
    return subprocess.run(
        ["bash", str(ROOT / "deploy.sh"), "--unattended"],
        env={
            "PATH": "/usr/bin:/bin",
            "MONITORING_DIR": str(tmp_path / "nas"),
            "MONITORING_SOURCE": str(ROOT),
            "MONITORING_COMMIT": commit,
        },
        capture_output=True,
        text=True,
        check=False,
        timeout=60,
    )


def test_unattended_deploy_never_asks_without_env(tmp_path: Path) -> None:
    # ADR-0036: the scheduled task stops before any change.
    result = run_unattended(tmp_path, "c1")
    assert result.returncode != 0
    assert ".env missing" in result.stderr
    assert not (tmp_path / "nas" / "current").exists()


def test_unattended_deploy_stops_on_a_missing_secret(tmp_path: Path) -> None:
    nas = tmp_path / "nas"
    nas.mkdir()
    (nas / ".env").write_text(
        "BIND_ADDRESS=127.0.0.1\nGRAFANA_ADMIN_PASSWORD=x\n", encoding="utf-8"
    )
    result = run_unattended(tmp_path, "c2")
    assert result.returncode != 0
    assert "PUSHOVER_USER_KEY missing" in result.stderr
    assert not (nas / "current").exists()


def test_unattended_deploy_skips_an_unchanged_commit(tmp_path: Path) -> None:
    nas = tmp_path / "nas"
    nas.mkdir()
    (nas / ".env").write_text("BIND_ADDRESS=127.0.0.1\n", encoding="utf-8")
    (nas / "DEPLOYED").write_text("c1 2026-12-21T09:00:00Z\n", encoding="utf-8")
    result = run_unattended(tmp_path, "c1")
    assert result.returncode == 0, result.stderr
    assert "up to date at c1" in result.stdout
    assert not (nas / "current").exists()


def test_failed_deploy_rolls_back_and_alerts() -> None:
    script = (ROOT / "deploy.sh").read_text(encoding="utf-8")
    assert "healthy || rollback" in script
    assert 'mv "$DIR/previous" "$DIR/current"' in script
    # The deployed version is only recorded after the services answered.
    assert script.index("healthy || rollback") < script.index('>"$DIR/DEPLOYED"')
    rule = {r["uid"]: r for r in all_rules()}
    failed = rule["monitoring-deploy-failed"]["data"][0]["model"]["expr"]
    missing = rule["monitoring-deploy-missing"]["data"][0]["model"]["expr"]
    assert "fruehlux_monitoring_deploy_success" in failed
    assert "fruehlux_monitoring_deploy_timestamp_seconds" in missing
    assert "fruehlux_monitoring_deploy_success" in script
    assert "fruehlux_monitoring_deploy_timestamp_seconds" in script
