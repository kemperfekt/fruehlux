"""Check our Traefik settings against the Helm chart that k3s ships.

k3s bundles Traefik as a Helm chart. The chart refuses the whole set of values
if a single key is unknown, and its keys move between major versions. This check
reads the pinned k3s version, looks up the chart version in that k3s release and
validates the values against the chart's own schema.

Usage: tools/check_traefik_values.py   (needs access to raw.githubusercontent.com)
"""

from __future__ import annotations

import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

import jsonschema
import yaml

SETTINGS = Path("platform/controllers/traefik.yaml")
VARIABLES = Path("infra/hetzner/variables.tf")
K3S = "https://raw.githubusercontent.com/k3s-io/k3s/{}/manifests/traefik.yaml"
SCHEMA = (
    "https://raw.githubusercontent.com/traefik/traefik-helm-chart/v{}/traefik/values.schema.json"
)


def k3s_version(variables: str) -> str:
    """The default of the Terraform variable k3s_version."""
    match = re.search(r'variable "k3s_version" \{.*?default\s*=\s*"([^"]+)"', variables, re.S)
    if not match:
        raise ValueError(f"no default for k3s_version in {VARIABLES}")
    return match.group(1)


def chart_version(manifest: str) -> str:
    """The upstream version of the Traefik chart (without the CRD chart) in k3s's manifest."""
    match = re.search(r"/traefik-\d[^/\s]*\+up(\d+\.\d+\.\d+)\.tgz", manifest)
    if not match:
        raise ValueError("no Traefik chart in the k3s manifest")
    return match.group(1)


def values(settings: str) -> dict:
    """The chart values inside our HelmChartConfig."""
    for document in yaml.safe_load_all(settings):
        if document and document.get("kind") == "HelmChartConfig":
            return yaml.safe_load(document["spec"]["valuesContent"])
    raise ValueError(f"no HelmChartConfig in {SETTINGS}")


def problems(content: dict, schema: dict) -> list[str]:
    """Every place where the values break the chart's schema."""
    validator = jsonschema.validators.validator_for(schema)(schema)
    return [
        f"{'.'.join(map(str, error.absolute_path)) or 'top level'}: {error.message}"
        for error in validator.iter_errors(content)
    ]


def fetch(url: str) -> str:
    for attempt in range(3):
        try:
            with urllib.request.urlopen(url, timeout=20) as response:
                return response.read().decode("utf-8")
        except urllib.error.URLError:
            if attempt == 2:
                raise
            time.sleep(2)
    raise AssertionError("unreachable")


def main() -> int:
    k3s = k3s_version(VARIABLES.read_text(encoding="utf-8"))
    chart = chart_version(fetch(K3S.format(urllib.parse.quote(k3s))))
    schema = yaml.safe_load(fetch(SCHEMA.format(chart)))
    found = problems(values(SETTINGS.read_text(encoding="utf-8")), schema)
    for problem in found:
        print(f"::error file={SETTINGS}::{problem}")
    if not found:
        print(f"ok: valid for Traefik chart {chart} (k3s {k3s})")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
