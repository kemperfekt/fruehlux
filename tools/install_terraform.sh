#!/usr/bin/env bash
# Installs Terraform in the version pinned in tools/tool-versions.env and
# refuses a download whose SHA-256 differs from the pinned one.
#
# Usage: tools/install_terraform.sh [install-dir]   (default: ~/.local/bin)
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=tools/tool-versions.env
source tools/tool-versions.env

dest="${1:-$HOME/.local/bin}"
mkdir -p "$dest"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

tf_zip="terraform_${TERRAFORM_VERSION}_linux_amd64.zip"
echo "== Terraform $TERRAFORM_VERSION"
curl -fsSL --retry 3 -o "$work/$tf_zip" \
  "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/${tf_zip}"
actual="$(sha256sum "$work/$tf_zip" | cut -d' ' -f1)"
if [ "$actual" != "$TERRAFORM_SHA256" ]; then
  echo "::error::Checksum mismatch for $tf_zip: expected $TERRAFORM_SHA256, got $actual" >&2
  exit 1
fi
unzip -o -q "$work/$tf_zip" terraform -d "$dest"
"$dest/terraform" version
