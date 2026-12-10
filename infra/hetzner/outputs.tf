output "server_name" {
  description = "Server name at Hetzner and in the tailnet."
  value       = hcloud_server.k3s.name
}

output "server_ipv4" {
  description = "Fixed public IPv4 address for DNS A records (ADR-0018)."
  value       = hcloud_primary_ip.ipv4.ip_address
}

output "server_ipv6" {
  description = "Fixed public IPv6 network; DNS AAAA records use its first address (::1)."
  value       = hcloud_primary_ip.ipv6.ip_network
}

output "server_type" {
  description = "Server type, as a check on running costs."
  value       = hcloud_server.k3s.server_type
}
