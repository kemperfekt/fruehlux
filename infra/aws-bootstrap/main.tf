resource "aws_s3_bucket" "terraform_state" {
  # Accepted findings for a single-owner state bucket (story 3):
  #checkov:skip=CKV_AWS_18:Access logging needs a second bucket; CloudTrail and versioning cover the audit need at this size.
  #checkov:skip=CKV2_AWS_62:No consumer for bucket event notifications.
  #checkov:skip=CKV2_AWS_61:State versions are kept on purpose; a lifecycle rule for old versions is a later cost optimisation.
  #checkov:skip=CKV_AWS_144:Cross-region replication doubles cost; versioning protects against loss of the state file.
  #checkov:skip=CKV_AWS_145:SSE-S3 (AES256) encrypts at rest; a customer-managed KMS key adds cost without a stated requirement.
  bucket = "fruehlux-terraform-state-1771107730"

  tags = {
    Project   = "fruehlux"
    ManagedBy = "terraform"
    Purpose   = "terraform-state"
  }
}

resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
