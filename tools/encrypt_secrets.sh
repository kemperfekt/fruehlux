#!/usr/bin/env bash
# Encrypts DogBot's secrets for the cluster with SOPS and age (ADR-0017).
#
# Run by the workflow "Encrypt secrets". Reads from the environment:
#   SOPS_AGE_RECIPIENT  public age key of the cluster (/etc/fruehlux-age-recipient)
#   ANTHROPIC_API_KEY   DogBot's model key
#   GHCR_PULL_TOKEN     classic token with read:packages, while the image is private
# Writes encrypted files under apps/dogbot/ and lists them in its kustomization.
# Plain values only ever exist in a private temporary directory.
set -euo pipefail
cd "$(dirname "$0")/.."

: "${SOPS_AGE_RECIPIENT:?}" "${ANTHROPIC_API_KEY:?}" "${GHCR_PULL_TOKEN:?}"

app=apps/dogbot
plain="$(mktemp -d)"
trap 'rm -rf "$plain"' EXIT
chmod 700 "$plain"

encrypt() { # name
  sops --encrypt --age "$SOPS_AGE_RECIPIENT" --encrypted-regex '^(data|stringData)$' \
    --input-type yaml --output-type yaml "$plain/$1" > "$app/$1"
}

cat > "$plain/secret.sops.yaml" <<YAML
apiVersion: v1
kind: Secret
metadata:
  name: dogbot
type: Opaque
stringData:
  ANTHROPIC_API_KEY: "$ANTHROPIC_API_KEY"
YAML

auth="$(printf 'kemperfekt:%s' "$GHCR_PULL_TOKEN" | base64 -w0)"
cat > "$plain/ghcr-pull.sops.yaml" <<YAML
apiVersion: v1
kind: Secret
metadata:
  name: ghcr-pull
type: kubernetes.io/dockerconfigjson
stringData:
  .dockerconfigjson: '{"auths":{"ghcr.io":{"auth":"$auth"}}}'
YAML

encrypt secret.sops.yaml
encrypt ghcr-pull.sops.yaml

for file in secret.sops.yaml ghcr-pull.sops.yaml; do
  grep -q -- "- $file" "$app/kustomization.yaml" ||
    sed -i "/^  - network-policy.yaml$/a\\  - $file" "$app/kustomization.yaml"
done

printf 'creation_rules:\n  - path_regex: ^apps/.*\\.sops\\.yaml$\n    encrypted_regex: ^(data|stringData)$\n    age: %s\n' \
  "$SOPS_AGE_RECIPIENT" > .sops.yaml
echo "Encrypted secrets written for recipient $SOPS_AGE_RECIPIENT"
