import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import check_traefik_values as check  # noqa: E402

SCHEMA = {
    "type": "object",
    "additionalProperties": False,
    "properties": {
        "ports": {
            "type": "object",
            "properties": {
                "web": {
                    "type": "object",
                    "additionalProperties": False,
                    "properties": {"http": {"type": "object"}},
                }
            },
        }
    },
}


def test_reads_the_pinned_k3s_version():
    text = 'variable "a" {\n  default = "x"\n}\nvariable "k3s_version" {\n  default     = "v1.2.3+k3s1"\n}'
    assert check.k3s_version(text) == "v1.2.3+k3s1"


def test_reads_the_chart_version_and_skips_the_crd_chart():
    manifest = (
        "chart: https://x/static/charts/traefik-crd-41.6.101+up41.6.1.tgz\n"
        "chart: https://x/static/charts/traefik-42.4.101+up42.4.1.tgz\n"
    )
    assert check.chart_version(manifest) == "42.4.1"


def test_missing_versions_fail():
    with pytest.raises(ValueError):
        check.k3s_version("")
    with pytest.raises(ValueError):
        check.chart_version("")


def test_reports_a_key_the_chart_does_not_know():
    assert check.problems({"ports": {"web": {"http": {}}}}, SCHEMA) == []
    (problem,) = check.problems({"ports": {"web": {"redirections": {}}}}, SCHEMA)
    assert problem.startswith("ports.web:") and "redirections" in problem


def test_repository_settings_redirect_and_set_headers():
    root = Path(__file__).resolve().parents[1]
    content = check.values((root / check.SETTINGS).read_text(encoding="utf-8"))
    ports = content["ports"]
    assert ports["web"]["http"]["redirections"]["entryPoint"]["permanent"] is True
    assert ports["websecure"]["http"]["middlewares"]
    assert content["service"]["spec"]["externalTrafficPolicy"] == "Local"
