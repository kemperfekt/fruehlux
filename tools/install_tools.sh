#!/usr/bin/env bash
# Installs the infrastructure check tools: Terraform and Trivy in the versions
# pinned in tools/tool-versions.env, each download verified against its pinned
# SHA-256, and Checkov from requirements-checkov.txt in its own virtual
# environment.
#
# Usage: tools/install_tools.sh [install-dir]   (default: ~/.local/bin)
#
# Trivy is installed from the release archive, not through a GitHub Action:
# in March 2026 the trivy-action tags were hijacked (CVE-2026-33634). A pinned
# checksum makes a replaced download fail instead of run.
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=tools/tool-versions.env
source tools/tool-versions.env

dest="${1:-$HOME/.local/bin}"
mkdir -p "$dest"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

fetch_verified() { # url file expected-sha256
  curl -fsSL --retry 3 -o "$work/$2" "$1"
  actual="$(sha256sum "$work/$2" | cut -d' ' -f1)"
  if [ "$actual" != "$3" ]; then
    echo "::error::Checksum mismatch for $2: expected $3, got $actual" >&2
    exit 1
  fi
}

echo "== Terraform $TERRAFORM_VERSION"
tf_zip="terraform_${TERRAFORM_VERSION}_linux_amd64.zip"
fetch_verified "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/${tf_zip}" "$tf_zip" "$TERRAFORM_SHA256"
unzip -o -q "$work/$tf_zip" terraform -d "$dest"

echo "== Trivy $TRIVY_VERSION"
trivy_tgz="trivy_${TRIVY_VERSION}_Linux-64bit.tar.gz"
fetch_verified "https://github.com/aquasecurity/trivy/releases/download/v${TRIVY_VERSION}/${trivy_tgz}" "$trivy_tgz" "$TRIVY_SHA256"
# Cross-check: the release's own checksum file must list the pinned value too.
curl -fsSL --retry 3 -o "$work/trivy_checksums.txt" \
  "https://github.com/aquasecurity/trivy/releases/download/v${TRIVY_VERSION}/trivy_${TRIVY_VERSION}_checksums.txt"
if ! grep -qx "${TRIVY_SHA256}  ${trivy_tgz}" "$work/trivy_checksums.txt"; then
  echo "::error::Pinned Trivy checksum is not listed in the release's checksum file" >&2
  exit 1
fi
tar -xzf "$work/$trivy_tgz" -C "$dest" trivy

echo "== Checkov"
venv="${CHECKOV_VENV:-$HOME/.local/share/fruehlux/checkov}"
python3 -m venv "$venv"
"$venv/bin/pip" install --quiet --disable-pip-version-check -r requirements-checkov.txt
ln -sf "$venv/bin/checkov" "$dest/checkov"

"$dest/terraform" version
"$dest/trivy" --version
"$dest/checkov" --version
