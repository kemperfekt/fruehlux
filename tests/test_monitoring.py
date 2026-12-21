"""Checks for the monitoring stack on the Synology (ADR-0034, monitoring/).

The stack is deployed by a script, not by Flux, so these tests are the guard
that its configuration stays pinned, limited, hardened and private.
"""

from __future__ import annotations

import json
import subprocess
from pathlib import Path
from typing import Any

import yaml

ROOT = Path(__file__).resolve().parent.parent / "monitoring"
PUBLISHING = {"grafana", "loki", "prometheus", "pushgateway"}


def load(path: str) -> Any:
    return yaml.safe_load((ROOT / path).read_text(encoding="utf-8"))


def services() -> dict[str, dict[str, Any]]:
    result: dict[str, dict[str, Any]] = load("compose.yaml")["services"]
    return result


def test_images_are_pinned_by_tag_and_digest() -> None:
    for name, service in services().items():
        image = service["image"]
        assert "@sha256:" in image, name
        assert ":" in image.split("@")[0], name


def test_every_service_is_limited_and_restarts() -> None:
    for name, service in services().items():
        assert service.get("mem_limit"), name
        # The Synology kernel refuses cpus (no CFS quota); weights instead.
        assert "cpus" not in service, name
        assert service.get("cpu_shares"), name
        assert service.get("restart") == "unless-stopped", name


def test_every_service_is_hardened() -> None:
    for name, service in services().items():
        assert service.get("read_only") is True, name
        assert service.get("cap_drop") == ["ALL"], name
        assert "no-new-privileges:true" in service.get("security_opt", []), name
        assert "privileged" not in service, name
        assert "network_mode" not in service, name


def test_no_service_mounts_the_docker_socket() -> None:
    for name, service in services().items():
        for volume in service.get("volumes", []):
            assert "docker.sock" not in volume, name


def test_only_ingest_and_grafana_publish_ports_on_the_bind_address() -> None:
    publishing = {name for name, s in services().items() if s.get("ports")}
    assert publishing == PUBLISHING
    for name in publishing:
        for port in services()[name]["ports"]:
            assert port.startswith("${BIND_ADDRESS:-127.0.0.1}:"), name


def test_grafana_requires_a_password_and_has_no_anonymous_access() -> None:
    env = services()["grafana"]["environment"]
    assert env["GF_SECURITY_ADMIN_PASSWORD"].startswith("${GRAFANA_ADMIN_PASSWORD:?")
    assert env["GF_AUTH_ANONYMOUS_ENABLED"] == "false"
    assert env["GF_USERS_ALLOW_SIGN_UP"] == "false"
    assert env["GF_ANALYTICS_REPORTING_ENABLED"] == "false"


def test_loki_deletes_logs_after_14_days() -> None:
    config = load("loki/loki.yaml")
    assert config["limits_config"]["retention_period"] == "336h"
    assert config["compactor"]["retention_enabled"] is True


def test_prometheus_scrapes_pushgateway_with_honored_labels() -> None:
    jobs = {
        job["job_name"]: job
        for job in load("prometheus/prometheus.yml")["scrape_configs"]
    }
    assert jobs["pushgateway"]["honor_labels"] is True
    assert {"prometheus", "pushgateway", "blackbox-https"} <= set(jobs)


def test_prometheus_receives_the_cluster_by_remote_write_only() -> None:
    # ADR-0034, push: the NAS never scrapes the cluster.
    assert "--web.enable-remote-write-receiver" in services()["prometheus"]["command"]
    jobs = load("prometheus/prometheus.yml")["scrape_configs"]
    for job in jobs:
        assert "file_sd_configs" not in job, job["job_name"]
        assert "kubernetes_sd_configs" not in job, job["job_name"]


def test_probed_addresses_are_public_https() -> None:
    jobs = {
        job["job_name"]: job
        for job in load("prometheus/prometheus.yml")["scrape_configs"]
    }
    targets = jobs["blackbox-https"]["static_configs"][0]["targets"]
    assert targets
    assert all(t.startswith("https://") for t in targets)


def test_dashboards_are_valid_and_read_only() -> None:
    dashboards = list((ROOT / "grafana" / "dashboards").glob("*.json"))
    assert dashboards
    for path in dashboards:
        dashboard = json.loads(path.read_text(encoding="utf-8"))
        assert dashboard["uid"], path.name
        assert dashboard["editable"] is False, path.name


def test_example_env_has_no_password() -> None:
    lines = (ROOT / "example.env").read_text(encoding="utf-8").splitlines()
    assert "GRAFANA_ADMIN_PASSWORD=" in lines
    assert "PUSHOVER_USER_KEY=" in lines
    assert "PUSHOVER_APP_TOKEN=" in lines
    assert "HEALTHCHECKS_PING_URL=" in lines


def test_grafana_does_not_depend_on_loki() -> None:
    assert "loki" not in services()["grafana"].get("depends_on", [])


def test_deploy_script_starts_every_service() -> None:
    # The privacy statement names the NAS as storage of access logs (2026-12-20).
    script = (ROOT / "deploy.sh").read_text(encoding="utf-8")
    assert "SERVICES=(prometheus pushgateway blackbox loki grafana)" in script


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


def test_dashboard_panels_have_explicit_thresholds():
    """Grafana's default turns every value above 80 red, e.g. a valid certificate."""
    dashboard = json.loads(
        (ROOT / "grafana/dashboards/public-addresses.json").read_text()
    )
    for panel in dashboard["panels"]:
        assert panel["fieldConfig"]["defaults"].get("thresholds"), panel["title"]


ALERTING = ROOT / "grafana/provisioning/alerting"


def test_pushover_keys_come_from_the_environment() -> None:
    contact = yaml.safe_load(
        (ALERTING / "contact-points.yaml").read_text(encoding="utf-8")
    )
    settings = contact["contactPoints"][0]["receivers"][0]["settings"]
    assert settings["userKey"] == "${PUSHOVER_USER_KEY}"
    assert settings["apiToken"] == "${PUSHOVER_APP_TOKEN}"
    env = services()["grafana"]["environment"]
    assert env["PUSHOVER_USER_KEY"].startswith("${PUSHOVER_USER_KEY:?")
    assert env["PUSHOVER_APP_TOKEN"].startswith("${PUSHOVER_APP_TOKEN:?")


def test_every_alert_goes_to_pushover() -> None:
    policies = yaml.safe_load((ALERTING / "policies.yaml").read_text(encoding="utf-8"))
    assert policies["policies"][0]["receiver"] == "pushover"


def all_rules() -> list[dict]:
    files = ("rules.yaml", "applications.yaml")
    groups = [
        g
        for f in files
        for g in yaml.safe_load((ALERTING / f).read_text(encoding="utf-8"))["groups"]
    ]
    return [r for g in groups for r in g["rules"]]


def test_alert_rules_are_complete() -> None:
    uids = set()
    for group in [{"rules": all_rules()}]:
        for rule in group["rules"]:
            uids.add(rule["uid"])
            assert rule["condition"] in {d["refId"] for d in rule["data"]}, rule["uid"]
            assert rule["annotations"]["summary"], rule["uid"]
            assert "$$" not in rule["annotations"]["summary"], rule["uid"]
    assert len(uids) == len(all_rules())
    assert {"site-down", "certificate-expiry", "cluster-silent"} <= uids


def test_silent_cluster_alerts() -> None:
    # No data from the cluster is the failure itself, not a gap to ignore.
    rules = yaml.safe_load((ALERTING / "rules.yaml").read_text(encoding="utf-8"))
    rule = next(
        r for g in rules["groups"] for r in g["rules"] if r["uid"] == "cluster-silent"
    )
    assert rule["noDataState"] == "Alerting"


def test_deploy_asks_for_alert_secrets() -> None:
    script = (ROOT / "deploy.sh").read_text(encoding="utf-8")
    assert "ensure_alert_secrets" in script
    assert "^[A-Za-z0-9]{30}$" in script
    assert "HEALTHCHECKS_PING_URL" in script


def test_heartbeat_pings_the_dead_mans_switch() -> None:
    contact = yaml.safe_load(
        (ALERTING / "contact-points.yaml").read_text(encoding="utf-8")
    )
    heartbeat = next(c for c in contact["contactPoints"] if c["name"] == "heartbeat")
    assert heartbeat["receivers"][0]["settings"]["url"] == "${HEALTHCHECKS_PING_URL}"
    route = yaml.safe_load((ALERTING / "policies.yaml").read_text(encoding="utf-8"))[
        "policies"
    ][0]["routes"][0]
    assert route["receiver"] == "heartbeat"
    assert route["object_matchers"] == [["heartbeat", "=", "true"]]
    # healthchecks.io expects a ping every 5 minutes, grace 10 minutes.
    assert route["repeat_interval"] == "5m"
    rules = yaml.safe_load((ALERTING / "rules.yaml").read_text(encoding="utf-8"))
    rule = next(
        r for g in rules["groups"] for r in g["rules"] if r["uid"] == "heartbeat"
    )
    assert rule["labels"] == {"heartbeat": "true"}


def test_ai_notice_is_probed_and_alerts_when_missing() -> None:
    # dogbot docs/quality.md Q8: the probe looks for the phrase the chat page states.
    modules = load("blackbox/blackbox.yml")["modules"]
    assert modules["ai_notice"]["http"]["fail_if_body_not_matches_regexp"] == [
        "Balu ist eine KI"
    ]
    jobs = {
        job["job_name"]: job
        for job in load("prometheus/prometheus.yml")["scrape_configs"]
    }
    assert jobs["blackbox-ai-notice"]["params"]["module"] == ["ai_notice"]
    # Below the 5-minute staleness of Prometheus, or the series has gaps.
    assert jobs["blackbox-ai-notice"]["scrape_interval"] == "1m"
    rule = {r["uid"]: r for r in all_rules()}
    assert rule["ai-notice-missing"]["noDataState"] == "Alerting"
    assert {"wuffchat-quality", "wuffchat-eval-stale"} <= set(rule)
    assert {"klarflux-run-missing", "klarflux-sample-miss"} <= set(rule)
