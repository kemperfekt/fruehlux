"""Checks for deploy.sh, the deployment of the monitoring stack on the NAS.

ADR-0034 (manual deploy) and ADR-0036 (daily unattended deploy with rollback).
"""

from __future__ import annotations

import subprocess
from pathlib import Path
from typing import Any

import pytest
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
    script = (ROOT / "deploy-env.sh").read_text(encoding="utf-8")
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


# Runs the functions of deploy.sh without its main part.
FUNCTIONS = (ROOT / "deploy.sh").read_text(encoding="utf-8").split('\nmkdir -p "$DIR"')[0]
ENV_FUNCTIONS = (ROOT / "deploy-env.sh").read_text(encoding="utf-8")


def run_functions(tmp_path: Path, commands: str) -> subprocess.CompletedProcess[str]:
    (tmp_path / "deploy-env.sh").write_text(ENV_FUNCTIONS, encoding="utf-8")
    script = tmp_path / "functions.sh"
    script.write_text(f"{FUNCTIONS}\n{commands}\n", encoding="utf-8")
    return subprocess.run(
        ["bash", str(script)],
        env={"PATH": "/usr/bin:/bin", "MONITORING_DIR": str(tmp_path)},
        capture_output=True,
        text=True,
        check=False,
        timeout=30,
        cwd=tmp_path,
    )


def test_env_is_read_as_text_and_never_run(tmp_path: Path) -> None:
    (tmp_path / ".env").write_text(
        "BIND_ADDRESS=127.0.0.1\nGRAFANA_ADMIN_PASSWORD=a b & $(touch ran) (\n",
        encoding="utf-8",
    )
    result = run_functions(tmp_path, "env_value BIND_ADDRESS")
    assert result.stdout == "127.0.0.1\n"
    assert result.stderr == ""
    assert not (tmp_path / "ran").exists()
    assert '. "$DIR/.env"' not in FUNCTIONS


@pytest.mark.parametrize("character", [" ", "$", "#", "'", '"', "`", "\\"])
def test_password_that_compose_would_change_is_refused(
    tmp_path: Path, character: str
) -> None:
    (tmp_path / "password").write_text(f"sixteen{character}characters", "utf-8")
    result = run_functions(
        tmp_path,
        'BIND_ADDRESS=127.0.0.1 GRAFANA_ADMIN_PASSWORD="$(cat password)"\nwrite_env',
    )
    assert result.returncode != 0
    assert "must not contain" in result.stderr
    assert not (tmp_path / ".env").exists()


def test_ordinary_password_is_accepted(tmp_path: Path) -> None:
    result = run_functions(
        tmp_path,
        "BIND_ADDRESS=127.0.0.1 GRAFANA_ADMIN_PASSWORD='Sixteen-chars.&(ok)!'\nwrite_env",
    )
    assert result.returncode == 0, result.stderr
    assert "PASSWORD=Sixteen-chars.&(ok)!\n" in (tmp_path / ".env").read_text("utf-8")


@pytest.mark.parametrize(
    ("docker", "message"),
    [
        ("echo fruehlux-monitoring_umami-data", "but Umami has data"),
        ("return 1", "cannot list the Docker volumes"),
    ],
)
def test_lost_umami_keys_are_not_replaced(
    tmp_path: Path, docker: str, message: str
) -> None:
    env = "UMAMI_ADMIN_PASSWORD=sixteen-characters\nUMAMI_DB_PASSWORD=kept\n"
    (tmp_path / ".env").write_text(env, encoding="utf-8")
    result = run_functions(
        tmp_path, f"docker() {{ {docker}; }}\nensure_umami_secrets"
    )
    assert result.returncode != 0
    assert message in result.stderr
    assert (tmp_path / ".env").read_text(encoding="utf-8") == env


def test_new_installation_generates_umami_keys(tmp_path: Path) -> None:
    (tmp_path / ".env").write_text(
        "UMAMI_ADMIN_PASSWORD=sixteen-characters\n", encoding="utf-8"
    )
    result = run_functions(tmp_path, "docker() { :; }\nensure_umami_secrets")
    assert result.returncode == 0, result.stderr
    names = [x.split("=")[0] for x in (tmp_path / ".env").read_text("utf-8").split()]
    assert {"UMAMI_DB_PASSWORD", "UMAMI_APP_SECRET", "UMAMI_TWO_FACTOR_KEY"} <= set(
        names
    )


def test_health_check_covers_blackbox_and_no_request_hangs() -> None:
    healthy = FUNCTIONS.split("\nhealthy() {")[1].split("\n}")[0]
    assert "check_blackbox" in healthy
    calls = [x for x in FUNCTIONS.splitlines() if "curl -" in x]
    assert calls
    assert all("--max-time" in x for x in calls), calls


def test_umami_is_saved_before_anything_changes() -> None:
    main = (ROOT / "deploy.sh").read_text(encoding="utf-8")[len(FUNCTIONS) :]
    assert main.index("backup_umami ||") < main.index('fetch "$commit"')


@pytest.mark.parametrize(
    ("setup", "succeeds", "dumps"),
    [
        ("umami_installed() { return 1; }", True, False),  # first installation
        ("umami_installed() { :; }", True, True),
        ("umami_installed() { :; }; UMAMI_BACKUP=0", True, False),
        ("umami_installed() { :; }; stack() { return 1; }", False, False),
    ],
)
def test_umami_backup(
    tmp_path: Path, setup: str, succeeds: bool, dumps: bool
) -> None:
    result = run_functions(
        tmp_path, f'stack() {{ echo "stack $*"; }}\n{setup}\nbackup_umami'
    )
    assert (result.returncode == 0) is succeeds, result.stderr
    assert ("pg_dump" in result.stdout) is dumps


def test_dump_before_an_update_is_deleted_like_the_daily_ones() -> None:
    # The privacy statement promises the deletion.
    maintain = (ROOT / "umami" / "maintain.sh").read_text(encoding="utf-8")
    assert "BACKUPS=/var/lib/postgresql/data\n" in maintain
    assert "-name 'umami-*'" in maintain
    assert 'file="/var/lib/postgresql/data/umami-$(date' in FUNCTIONS
