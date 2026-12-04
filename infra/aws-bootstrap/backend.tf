terraform {
  backend "s3" {
    bucket  = "fruehlux-terraform-state-1771107730"
    key     = "global/s3/terraform.tfstate"
    region  = "eu-central-1"
    encrypt = true
    # S3 native state locking (ADR-0011): Terraform writes a .tflock object
    # next to the state. The IAM policy in iam.tf already covers it (bucket/*).
    use_lockfile = true
  }
}
