# Fixed public addresses (ADR-0018). DNS points to them, so they must outlive
# the server: auto_delete is off, delete protection and prevent_destroy are on,
# and "Destroy cluster" removes only the server and its companions.
# IPv4 costs 0.50 EUR a month net; it is paid on its own only while no server
# exists. IPv6 is free.

resource "hcloud_primary_ip" "ipv4" {
  name              = "${var.hostname}-ipv4"
  type              = "ipv4"
  location          = var.location
  assignee_type     = "server"
  auto_delete       = false
  delete_protection = true
  labels            = local.labels

  lifecycle {
    prevent_destroy = true
    # The server takes the address through its public_net block (main.tf);
    # while no server exists, Hetzner reports the address as unassigned.
    ignore_changes = [assignee_id, assignee_type]
  }
}

resource "hcloud_primary_ip" "ipv6" {
  name              = "${var.hostname}-ipv6"
  type              = "ipv6"
  location          = var.location
  assignee_type     = "server"
  auto_delete       = false
  delete_protection = true
  labels            = local.labels

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [assignee_id, assignee_type]
  }
}
