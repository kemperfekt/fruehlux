output "server_name" {
  description = "Server name at Hetzner and in the tailnet."
  value       = hcloud_server.k3s.name
}

output "server_ipv4" {
  description = "Public IPv4 address (no inbound management port is open)."
  value       = hcloud_server.k3s.ipv4_address
}

output "server_type" {
  description = "Server type, as a check on running costs."
  value       = hcloud_server.k3s.server_type
}
