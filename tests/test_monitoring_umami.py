"""Checks for Umami in the monitoring stack (ADR-0038)."""

from __future__ import annotations

import re
from pathlib import Path
from typing import Any

import yaml

ROOT = Path(__file__).resolve().parent.parent / "monitoring"
COMPOSE: dict[str, Any] = yaml.safe_load(
    (ROOT / "compose.yaml").read_text(encoding="utf-8")
)
SERVICES: dict[str, Any] = COMPOSE["services"]


def test_umami_and_database_have_no_way_out() -> None:
    assert COMPOSE["networks"]["umami"]["internal"] is True
    for name in ("umami", "umami-db"):
        assert SERVICES[name]["networks"] == ["umami"]
        assert "ports" not in SERVICES[name]
    # The filter must not reach the other services.
    assert "default" not in SERVICES["umami-filter"]["networks"]


def test_filter_passes_only_the_counting_address() -> None:
    config = (ROOT / "umami" / "filter.conf").read_text(encoding="utf-8")
    counting = config.split("listen 8081;")[1].split("listen 8082;")[0]
    locations = re.findall(r"location (.+) \{", counting)
    assert locations == ["= /healthz", "= /api/send", "/"]
    assert counting.count("proxy_pass ") == 1
    assert "proxy_pass_request_headers off;" in counting
    assert "CF-IPCountry XX" in counting
    assert "access_log off;" in counting


def test_report_port_hands_out_one_file_and_never_asks_umami() -> None:
    config = (ROOT / "umami" / "filter.conf").read_text(encoding="utf-8")
    report = config.split("listen 8083;")[1]
    assert re.findall(r"location (.+) \{", report) == ["= /report.json", "/"]
    assert "proxy_pass" not in report
    assert "umami-report:/report:ro" in SERVICES["umami-filter"]["volumes"]


def test_report_holds_totals_only() -> None:
    sql = (ROOT / "umami" / "report.sql").read_text(encoding="utf-8")
    output = sql.split("SELECT jsonb_build_object(\n    'version'")[1]
    for column in ("session_id", "visit_id", "created_at"):
        assert column not in output
    # Rare names are added up, and an average needs several visits.
    assert "count(*) OVER (PARTITION BY kind, name) >= 3 THEN name" in sql
    assert "count(*) FILTER (WHERE views > 1) >= 3 THEN round(avg(seconds)" in sql


def test_failed_report_does_not_stop_the_maintenance() -> None:
    script = (ROOT / "umami" / "maintain.sh").read_text(encoding="utf-8")
    assert 'report || echo "report failed"' in script
    assert script.index("if run; then") < script.index("report || echo")


def test_filter_starts_after_the_default_password_is_replaced() -> None:
    assert SERVICES["umami-filter"]["depends_on"] == {
        "umami-maintenance": {"condition": "service_healthy"}
    }
    script = (ROOT / "umami" / "maintain.sh").read_text(encoding="utf-8")
    assert script.index("setup.sql") < script.index("touch /tmp/ready")


def test_missing_umami_secrets_do_not_stop_the_other_services() -> None:
    # Compose refuses the whole file if a variable marked with :? is missing.
    text = (ROOT / "compose.yaml").read_text(encoding="utf-8")
    assert not re.search(r"\$\{UMAMI_\w+:\?", text)
    script = (ROOT / "deploy-env.sh").read_text(encoding="utf-8")
    for name in set(re.findall(r"\$\{(UMAMI_\w+)", text)):
        assert name in script


def test_records_are_deleted_after_90_days_and_watched() -> None:
    sql = (ROOT / "umami" / "retention.sql").read_text(encoding="utf-8")
    assert "interval '90 days'" in sql
    assert sql.index("INSERT INTO totals.monthly") < sql.index("DELETE FROM %I.%I")
    script = (ROOT / "umami" / "maintain.sh").read_text(encoding="utf-8")
    alerts = ROOT / "grafana" / "provisioning" / "alerting" / "applications.yaml"
    metric = "fruehlux_umami_maintenance_timestamp_seconds"
    assert metric in script
    assert metric in alerts.read_text(encoding="utf-8")


def test_forwarder_passes_only_the_counting_address() -> None:
    apps = ROOT.parent / "apps" / "sites"
    documents = list(
        yaml.safe_load_all((apps / "counting.yaml").read_text(encoding="utf-8"))
    )
    by_kind = {d["kind"]: d for d in documents}
    config = by_kind["ConfigMap"]["data"]["default.conf"]
    locations = re.findall(r"location (.+) \{", config)
    assert locations == ["= /healthz", "= /api/send", "@lost", "/"]
    assert "proxy_pass_request_headers off;" in config
    assert '$http_dnt = "1"' in config
    assert '$http_sec_gpc = "1"' in config
    assert by_kind["NetworkPolicy"]["spec"]["egress"] == [
        {
            "to": [{"ipBlock": {"cidr": "100.64.0.0/10"}}],
            "ports": [{"port": 3001, "protocol": "TCP"}],
        }
    ]
