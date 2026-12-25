"""Checks for platform_key.sh and encrypt_secrets.sh with stand-ins for the tools."""

from __future__ import annotations

import json
import os
import shutil
import subprocess
from pathlib import Path
from typing import Any

import pytest

ROOT = Path(__file__).resolve().parent.parent
KEY = "AGE-SECRET-KEY-" + "TEST"
TAILSCALE = """#!/bin/bash
if [ "$1" = status ]; then
  echo '{"Peer":{"a":{"Online":true,"Tags":["tag:fruehlux"],"TailscaleIPs":["100.64.0.1"]}}}'
  exit
fi
case "$3" in
  *"create secret"*) cat > "$OUT/installed" ;;
  *"-o json"*) cat "$OUT/state.json" ;;
  *) echo "$3" >> "$OUT/commands" ;;
esac
"""


def tools(tmp_path: Path, sops: str) -> dict[str, str]:
    for name, text in (
        ("tailscale", TAILSCALE),
        ("sops", f"#!/bin/bash\n{sops}\n"),
        # Time passes without waiting.
        ("sleep", "#!/bin/bash\n"),
    ):
        (tmp_path / name).write_text(text, encoding="utf-8")
        (tmp_path / name).chmod(0o755)
    return {
        "PATH": f"{tmp_path}:{os.environ['PATH']}",
        "OUT": str(tmp_path),
        "WAIT_SECONDS": "2",
    }


def run(tmp_path: Path, command: str, sops: str = ":") -> subprocess.CompletedProcess:
    return subprocess.run(
        ["bash", str(ROOT / "tools" / "platform_key.sh"), command],
        env=tools(tmp_path, sops),
        capture_output=True,
        text=True,
        check=False,
        timeout=30,
    )


def test_install_sends_the_decrypted_key(tmp_path: Path) -> None:
    result = run(tmp_path, "install", f"echo {KEY}")
    assert result.returncode == 0, result.stderr
    assert (tmp_path / "installed").read_text(encoding="utf-8") == f"{KEY}\n"
    assert KEY not in result.stdout + result.stderr


@pytest.mark.parametrize("sops", ["exit 1", ":", "echo something else"])
def test_failed_decryption_leaves_the_cluster_alone(tmp_path: Path, sops: str) -> None:
    assert run(tmp_path, "install", sops).returncode != 0
    assert not (tmp_path / "installed").exists()
    assert "annotate" not in (tmp_path / "commands").read_text(encoding="utf-8")


def kustomization(ready: str, handled: str, **spec: Any) -> dict[str, Any]:
    return {
        "metadata": {
            "name": "apps",
            "annotations": {"reconcile.fluxcd.io/requestedAt": "2"},
        },
        "spec": spec,
        "status": {
            "conditions": [{"type": "Ready", "status": ready}],
            "lastHandledReconcileAt": handled,
        },
    }


@pytest.mark.parametrize(
    ("items", "passes"),
    [
        ([kustomization("True", "2")], True),
        ([kustomization("True", "1")], False),
        ([kustomization("False", "2")], False),
        ([kustomization("True", "2"), kustomization("False", "1")], False),
        ([kustomization("True", "2"), kustomization("False", "1", suspend=True)], True),
        ([], False),
    ],
)
def test_wait_ignores_a_ready_from_before_the_request(
    tmp_path: Path, items: list[dict[str, Any]], passes: bool
) -> None:
    (tmp_path / "state.json").write_text(json.dumps({"items": items}), "utf-8")
    result = run(tmp_path, "wait")
    assert (result.returncode == 0) is passes, result.stdout


def test_new_secret_restarts_dogbot(tmp_path: Path) -> None:
    copy = tmp_path / "repo"
    (copy / "tools").mkdir(parents=True)
    shutil.copy(ROOT / "tools" / "encrypt_secrets.sh", copy / "tools")
    shutil.copy(ROOT / ".sops.yaml", copy)
    shutil.copytree(ROOT / "apps" / "dogbot", copy / "apps" / "dogbot")
    deployment = copy / "apps" / "dogbot" / "deployment.yaml"
    before = deployment.read_text(encoding="utf-8").splitlines()
    subprocess.run(
        ["bash", str(copy / "tools" / "encrypt_secrets.sh")],
        env=tools(tmp_path, "echo encrypted") | {"OPENAI_API_KEY": "test"},
        check=True,
        capture_output=True,
    )
    after = deployment.read_text(encoding="utf-8").splitlines()
    changed = [new for old, new in zip(before, after, strict=True) if old != new]
    assert len(changed) == 1
    assert "fruehlux/secrets-updated" in changed[0]
