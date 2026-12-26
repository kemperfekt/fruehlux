#!/usr/bin/env bash
# Encrypts DogBot's secrets for the cluster with SOPS and age (ADR-0017), for
# the platform key named in .sops.yaml (ADR-0028), which stays the same across
# rebuilds.
#
# Run by the workflow "Encrypt secrets". Reads from the environment:
#   OPENAI_API_KEY   DogBot's model key
#   GHCR_PULL_TOKEN     optional: classic token with read:packages, only while the
#                       DogBot image is private; without it no pull secret is written
# Writes encrypted files under apps/dogbot/, lists them in its kustomization and
# renews the annotation in its deployment, so that the pod restarts.
# Plain values only ever exist in a private temporary directory.
set -euo pipefail
cd "$(dirname "$0")/.."

: "${OPENAI_API_KEY:?}"
files=(secret.sops.yaml)

app=apps/dogbot
plain="$(mktemp -d)"
trap 'rm -rf "$plain"' EXIT
chmod 700 "$plain"

# The rules in .sops.yaml (recipient, encrypted fields) apply to every file
# under apps/; written first, so that they always name the current key.

encrypt() { # name [folder]
  local dir="${2:-$app}"
  sops --encrypt --filename-override "$dir/$1" --input-type yaml --output-type yaml \
    "$plain/$1" > "$dir/$1"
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
  auth="$(printf 'attentionmatters-dev:%s' "$GHCR_PULL_TOKEN" | base64 -w0)"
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

# DogBot reads its key only at start; a new value here restarts it.
stamp="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
sed -i "s|^\( *fruehlux/secrets-updated: \).*|\1\"$stamp\"|" "$app/deployment.yaml"
grep -q "secrets-updated: \"$stamp\"" "$app/deployment.yaml" || {
  echo "::error::$app/deployment.yaml has no annotation fruehlux/secrets-updated"
  exit 1
}

echo "Encrypted secrets written for recipient $(sed -n 's/^ *age: //p' .sops.yaml)"
