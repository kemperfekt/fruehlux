#!/usr/bin/env bash
# Moves the platform's SOPS age key between the cluster and its sealed copy in
# Git (ADR-0028, ADR-0030). Runs in GitHub Actions in the environment
# "production", after the runner joined the tailnet as tag:ci and assumed the
# AWS apply role, which alone may use the KMS key.
#
# Usage: tools/platform_key.sh seal     read the key from the running cluster, seal it with KMS
#        tools/platform_key.sh install  unseal the key and install it in the cluster
#        tools/platform_key.sh wait     wait until every Flux Kustomization is Ready
#
# The key travels only through pipes and a private temporary directory; it is
# never printed.
set -euo pipefail
cd "$(dirname "$0")/.."

sealed=infra/hetzner/sops-age-key.sops.json
deadline_s="${WAIT_SECONDS:-600}"

# The newest online node with tag:fruehlux; a rebuilt server may carry a
# suffixed name while its predecessor is still listed.
server() {
  tailscale status --json | python3 -c '
import json, sys
peers = json.load(sys.stdin).get("Peer", {}).values()
live = [p for p in peers if p.get("Online") and "tag:fruehlux" in (p.get("Tags") or [])]
live.sort(key=lambda p: p.get("Created", ""))
print(live[-1]["TailscaleIPs"][0] if live else "")'
}

on_server() { # command
  tailscale ssh "root@$host" "$1"
}

wait_for_server() {
  local end=$((SECONDS + deadline_s))
  host=""
  until [ -n "$host" ] && on_server "k3s kubectl -n flux-system get deploy kustomize-controller" >/dev/null 2>&1; do
    if [ "$SECONDS" -ge "$end" ]; then
      echo "::error::No reachable server with Flux in the tailnet after ${deadline_s}s"
      exit 1
    fi
    sleep 15
    host="$(server)"
  done
  echo "Server $host is reachable and runs Flux."
}

private_directory() { # sets tmp, removed when the script ends
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  chmod 700 "$tmp"
}

# Reads "kubectl get kustomizations -o json" and names every Kustomization that
# is not Ready or has not yet handled the latest reconcile request, so that a
# Ready from before the request does not count.
pending() {
  python3 -c '
import json, sys
items = json.load(sys.stdin)["items"]
if not items:
    print("no Kustomization found")
for item in items:
    status = item.get("status", {})
    if item.get("spec", {}).get("suspend"):
        continue
    asked = item["metadata"].get("annotations", {}).get("reconcile.fluxcd.io/requestedAt")
    ready = any(
        c["type"] == "Ready" and c["status"] == "True" for c in status.get("conditions", [])
    )
    if not ready or (asked and status.get("lastHandledReconcileAt") != asked):
        print(item["metadata"]["name"])'
}

case "${1:-}" in
  seal)
    wait_for_server
    private_directory
    on_server "k3s kubectl -n flux-system get secret sops-age -o jsonpath='{.data.age\.agekey}'" |
      base64 -d > "$tmp/key"
    grep -q '^AGE-SECRET-KEY-' "$tmp/key" || { echo "::error::sops-age holds no age key"; exit 1; }
    sops --encrypt --input-type binary --output-type json \
      --filename-override "$sealed" "$tmp/key" > "$sealed"
    echo "Sealed the cluster's key in $sealed."
    ;;
  install)
    wait_for_server
    # Checked before anything reaches the cluster: in a pipe, a failed
    # decryption would replace the key there with an empty one.
    private_directory
    sops --decrypt --input-type json --output-type binary "$sealed" > "$tmp/key"
    grep -q '^AGE-SECRET-KEY-' "$tmp/key" || { echo "::error::$sealed holds no age key"; exit 1; }
    on_server "set -o pipefail; k3s kubectl -n flux-system create secret generic sops-age --from-file=age.agekey=/dev/stdin --dry-run=client -o yaml | k3s kubectl apply -f -" < "$tmp/key"
    on_server "k3s kubectl -n flux-system annotate kustomizations --all reconcile.fluxcd.io/requestedAt=\"\$(date +%s)\" --overwrite" >/dev/null
    echo "Installed the platform key and asked Flux to reconcile."
    ;;
  wait)
    wait_for_server
    end=$((SECONDS + deadline_s))
    until state="$(on_server "k3s kubectl -n flux-system get kustomizations -o json" 2>/dev/null)" &&
      waiting="$(pending <<<"$state" 2>/dev/null)" && [ -z "$waiting" ]; do
      if [ "$SECONDS" -ge "$end" ]; then
        on_server "k3s kubectl get kustomizations -A"
        echo "::error::Flux Kustomizations not Ready after ${deadline_s}s: ${waiting:-state unknown}" | tr '\n' ' '
        exit 1
      fi
      sleep 15
    done
    on_server "k3s kubectl get kustomizations -A"
    ;;
  *)
    echo "Usage: $0 seal|install|wait" >&2
    exit 2
    ;;
esac
