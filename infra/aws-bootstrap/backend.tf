terraform {
  backend "s3" {
    bucket         = "fruehlux-terraform-state-1771107730"
    key            = "global/s3/terraform.tfstate"
    region         = "eu-central-1"
    encrypt        = true
    # Note: Since we are saving costs and using S3 native locking 
    # (available in newest TF versions), we skip DynamoDB for now.
  }
}
