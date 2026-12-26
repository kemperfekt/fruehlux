# One Hetzner Cloud server with k3s, reachable only through Tailscale (ADR-0015).

locals {
  labels = {
    project    = "fruehlux"
    managed-by = "terraform"
  }
}

# Public key without a private key: its private half was discarded when it was
# generated. It only stops Hetzner from setting a root password; nobody can log
# in with it. Access is Tailscale SSH (ADR-0015).
resource "hcloud_ssh_key" "no_login" {
  name       = "${var.hostname}-no-login"
  public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIARvzZR7YDPqbjGevoTkwQYGpc5sZ3FpQ4sdFpbw9o/1 fruehlux-no-login"
  labels     = local.labels
}

# Inbound only ICMP, HTTP and HTTPS (ADR-0018). Management stays on the
# tailnet, which connects outbound; SSH and the Kubernetes API stay closed.
resource "hcloud_firewall" "server" {
  name   = var.hostname
  labels = local.labels

  rule {
    description = "ICMP (ping, path MTU)"
    direction   = "in"
    protocol    = "icmp"
    source_ips  = ["0.0.0.0/0", "::/0"]
  }

  # Only the Let's Encrypt challenge and the redirect to HTTPS.
  rule {
    description = "HTTP"
    direction   = "in"
    protocol    = "tcp"
    port        = "80"
    source_ips  = ["0.0.0.0/0", "::/0"]
  }

  rule {
    description = "HTTPS"
    direction   = "in"
    protocol    = "tcp"
    port        = "443"
    source_ips  = ["0.0.0.0/0", "::/0"]
  }
}

# One-off, pre-approved, tagged key with which the server joins the tailnet at
# first boot. Tailscale revokes it after use; unused, it expires after an hour.
# It stays in the state, but is worthless by then.
resource "tailscale_tailnet_key" "server" {
  reusable            = false
  ephemeral           = false
  preauthorized       = true
  expiry              = 3600
  tags                = [var.tailscale_tag]
  description         = "fruehlux k3s server"
  recreate_if_invalid = "never"
}

resource "hcloud_server" "k3s" {
  name         = var.hostname
  server_type  = var.server_type
  location     = var.location
  image        = "ubuntu-24.04"
  ssh_keys     = [hcloud_ssh_key.no_login.id]
  firewall_ids = [hcloud_firewall.server.id]
  labels       = local.labels

  # The fixed addresses from ip.tf, so that a new server takes them (ADR-0018).
  # Used only when a server is created: see ignore_changes below.
  public_net {
    ipv4_enabled = true
    ipv4         = hcloud_primary_ip.ipv4.id
    ipv6_enabled = true
    ipv6         = hcloud_primary_ip.ipv6.id
  }

  user_data = templatefile("${path.module}/cloud-init.yaml.tftpl", {
    hostname          = var.hostname
    k3s_version       = var.k3s_version
    flux_base_url     = "https://raw.githubusercontent.com/attentionmatters-dev/fruehlux/main/clusters/fruehlux/flux-system"
    tailscale_authkey = tailscale_tailnet_key.server.key
  })

  lifecycle {
    # cloud-init runs only at first boot. A new auth key, k3s version or Flux
    # step must not replace the server and destroy the cluster; such changes
    # take effect when the cluster is next recreated (Destroy cluster, then apply).
    # public_net: the running server already holds the fixed addresses, but
    # its state records them as 0. Updating public_net in place would power the
    # server off, unassign the address and try to delete it, so the link only
    # applies to a newly created server.
    ignore_changes = [user_data, ssh_keys, image, public_net]
  }
}
