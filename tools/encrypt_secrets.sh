#!/usr/bin/env bash
# Encrypts DogBot's secrets for the cluster with SOPS and age (ADR-0017).
#
# Run by the workflow "Encrypt secrets". Reads from the environment:
#   SOPS_AGE_RECIPIENT  public age key of the cluster (/etc/fruehlux-age-recipient)
#   OPENAI_API_KEY   DogBot's model key
#   GHCR_PULL_TOKEN     optional: classic token with read:packages, only while the
#                       DogBot image is private; without it no pull secret is written
# Writes encrypted files under apps/dogbot/ and lists them in its kustomization.
# Plain values only ever exist in a private temporary directory.
set -euo pipefail
cd "$(dirname "$0")/.."

: "${SOPS_AGE_RECIPIENT:?}" "${OPENAI_API_KEY:?}"
files=(secret.sops.yaml)

app=apps/dogbot
plain="$(mktemp -d)"
trap 'rm -rf "$plain"' EXIT
chmod 700 "$plain"

# The rules in .sops.yaml (recipient, encrypted fields) apply to every file
# under apps/; written first, so that they always name the current key.
printf 'creation_rules:\n  - path_regex: ^apps/.*\\.sops\\.yaml$\n    encrypted_regex: ^(data|stringData)$\n    age: %s\n' \
  "$SOPS_AGE_RECIPIENT" > .sops.yaml

encrypt() { # name
  sops --encrypt --filename-override "$app/$1" --input-type yaml --output-type yaml \
    "$plain/$1" > "$app/$1"
}

cat > "$plain/secret.sops.yaml" <<YAML
apiVersion: v1
kind: Secret
metadata:
  name: dogbot
  namespace: dogbot
type: Opaque
stringData:
  OPENAI_API_KEY: "$OPENAI_API_KEY"
YAML

encrypt secret.sops.yaml

if [ -n "${GHCR_PULL_TOKEN:-}" ]; then
  auth="$(printf 'kemperfekt:%s' "$GHCR_PULL_TOKEN" | base64 -w0)"
  cat > "$plain/ghcr-pull.sops.yaml" <<YAML
apiVersion: v1
kind: Secret
metadata:
  name: ghcr-pull
  namespace: dogbot
type: kubernetes.io/dockerconfigjson
stringData:
  .dockerconfigjson: '{"auths":{"ghcr.io":{"auth":"$auth"}}}'
YAML
  encrypt ghcr-pull.sops.yaml
  files+=(ghcr-pull.sops.yaml)
else
  # Public image: no pull secret; drop one left from an earlier run.
  rm -f "$app/ghcr-pull.sops.yaml"
  sed -i '/^  - ghcr-pull.sops.yaml$/d' "$app/kustomization.yaml"
fi

for file in "${files[@]}"; do
  grep -q -- "- $file" "$app/kustomization.yaml" ||
    sed -i "/^  - network-policy.yaml$/a\\  - $file" "$app/kustomization.yaml"
done

echo "Encrypted secrets written for recipient $SOPS_AGE_RECIPIENT"
