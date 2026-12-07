terraform {
  backend "s3" {
    bucket       = "fruehlux-terraform-state-1771107730"
    key          = "hetzner/terraform.tfstate"
    region       = "eu-central-1"
    encrypt      = true
    use_lockfile = true # ADR-0011
  }
}
