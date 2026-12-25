"""Checks for the cluster agents of the monitoring stack (ADR-0034, push).

Alloy and kube-state-metrics run in the cluster and only send to the NAS.
These tests guard that they stay pinned, limited, least-privileged and that
nothing in the namespace accepts traffic from outside.
"""

from __future__ import annotations

from pathlib import Path
from typing import Any

import yaml

ROOT = Path(__file__).resolve().parent.parent / "platform" / "monitoring"


def documents(name: str) -> list[dict[str, Any]]:
    text = (ROOT / name).read_text(encoding="utf-8")
    return [d for d in yaml.safe_load_all(text) if d]


def release(name: str) -> dict[str, Any]:
    for doc in documents(f"{name}.yaml"):
        if doc["kind"] == "HelmRelease":
            return doc
    raise AssertionError(f"no HelmRelease in {name}.yaml")


def test_every_resource_is_listed() -> None:
    listed = documents("kustomization.yaml")[0]["resources"]
    present = {p.name for p in ROOT.glob("*.yaml")} - {"kustomization.yaml"}
    assert set(listed) == present


def test_charts_are_pinned_to_a_minor_version() -> None:
    for name in ("alloy", "kube-state-metrics"):
        version = release(name)["spec"]["chart"]["spec"]["version"]
        assert version.endswith(".x") and version.count(".") == 2, name


def test_alloy_reads_no_secrets_and_no_kubelet_proxy() -> None:
    rbac = release("alloy")["spec"]["values"]["rbac"]
    resources = {
        r for rule in rbac["rules"] + rbac["clusterRules"] for r in rule["resources"]
    }
    assert not resources & {"secrets", "configmaps", "nodes/proxy"}
    for rule in rbac["rules"] + rbac["clusterRules"]:
        assert set(rule["verbs"]) <= {"get", "list", "watch"}


def test_kube_state_metrics_does_not_describe_secrets() -> None:
    collectors = release("kube-state-metrics")["spec"]["values"]["collectors"]
    assert "secrets" not in collectors
    assert "configmaps" not in collectors


def test_alloy_is_limited_and_runs_as_non_root_read_only() -> None:
    alloy = release("alloy")["spec"]["values"]["alloy"]
    assert alloy["resources"]["limits"]["memory"]
    assert alloy["resources"]["requests"]["memory"]
    context = alloy["securityContext"]
    assert context["runAsNonRoot"] is True
    assert context["readOnlyRootFilesystem"] is True
    assert context["allowPrivilegeEscalation"] is False
    assert alloy["enableReporting"] is False


def test_host_mounts_are_read_only() -> None:
    values = release("alloy")["spec"]["values"]
    host = {
        v["name"] for v in values["controller"]["volumes"]["extra"] if "hostPath" in v
    }
    for mount in values["alloy"]["mounts"]["extra"]:
        if mount["name"] in host:
            assert mount["readOnly"] is True, mount["name"]


def test_alloy_sends_only_to_the_nas_endpoints_from_the_secret() -> None:
    values = release("alloy")["spec"]["values"]["alloy"]
    assert values["envFrom"] == [{"secretRef": {"name": "alloy-endpoints"}}]
    config = values["configMap"]["content"]
    assert 'sys.env("PROMETHEUS_REMOTE_WRITE_URL")' in config
    assert 'sys.env("LOKI_PUSH_URL")' in config
    assert "http://" not in config and "https://" not in config


def test_network_policies_cover_both_agents_and_alloy_accepts_nothing() -> None:
    policies = {d["metadata"]["name"]: d for d in documents("network-policy.yaml")}
    assert set(policies) == {"alloy", "kube-state-metrics"}
    for policy in policies.values():
        assert policy["spec"]["policyTypes"] == ["Ingress", "Egress"]
    assert "ingress" not in policies["alloy"]["spec"]
    blocks = {
        name: {
            r["to"][0]["ipBlock"]["cidr"]: {p["port"] for p in r["ports"]}
            for r in policy["spec"]["egress"]
            if "ipBlock" in r.get("to", [{}])[0]
        }
        for name, policy in policies.items()
    }
    tailnet = "100.64.0.0/10"
    assert blocks["alloy"].pop(tailnet) == {9090, 3100}
    assert list(blocks["alloy"].values()) == [{6443, 10250}]
    assert list(blocks["kube-state-metrics"].values()) == [{6443}]
    assert blocks["alloy"].keys() == blocks["kube-state-metrics"].keys()
    assert all(cidr.endswith("/32") for cidr in blocks["alloy"])


def test_only_dns_may_go_anywhere() -> None:
    for policy in documents("network-policy.yaml"):
        for rule in policy["spec"]["egress"]:
            assert rule.get("to") or {p["port"] for p in rule["ports"]} == {53}


def test_endpoints_secret_is_encrypted() -> None:
    secret = documents("endpoints.sops.yaml")[0]
    assert "sops" in secret
    for value in secret["stringData"].values():
        assert value.startswith("ENC[")
