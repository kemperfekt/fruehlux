variable "server_type" {
  description = "Hetzner Cloud server type (ADR-0015)."
  type        = string
  default     = "cpx22"

  # Cost guard: only types up to about 20 EUR a month (December 2026 prices).
  validation {
    condition     = contains(["cx23", "cx33", "cax11", "cax21", "cpx22"], var.server_type)
    error_message = "Allowed server types: cx23, cx33, cax11, cax21, cpx22. Larger types need an owner decision."
  }
}

variable "location" {
  description = "Hetzner Cloud location."
  type        = string
  default     = "hel1"

  validation {
    condition     = contains(["hel1", "nbg1", "fsn1"], var.location)
    error_message = "Allowed locations: hel1, nbg1, fsn1 (EU)."
  }
}

variable "k3s_version" {
  description = "k3s release installed at first boot."
  type        = string
  default     = "v1.37.3+k3s1"
}

variable "hostname" {
  description = "Server name at Hetzner and in the tailnet."
  type        = string
  default     = "fruehlux-k3s"
}

variable "tailscale_tag" {
  description = "Tailscale tag of the server; defined in the tailnet policy by the owner."
  type        = string
  default     = "tag:fruehlux"
}
