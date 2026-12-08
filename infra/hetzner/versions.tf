terraform {
  required_version = "~> 1.17"

  required_providers {
    hcloud = {
      source  = "hetznercloud/hcloud"
      version = "~> 1.71"
    }
    tailscale = {
      source  = "tailscale/tailscale"
      version = "~> 0.29"
    }
  }
}

# HCLOUD_TOKEN comes from CI: a read-only token for pull request plans, a
# read-write token only in the GitHub environment "production" (ADR-0014).
provider "hcloud" {}

# Authenticated through workload identity federation: the provider exchanges
# the GitHub Actions OIDC token for a short-lived Tailscale token.
# TAILSCALE_OAUTH_CLIENT_ID is the federated identity's client ID, not a secret;
# TAILSCALE_AUDIENCE (api.tailscale.com/<client ID>) makes the provider request
# a GitHub token for that audience. Both are set by the workflows.
provider "tailscale" {}
