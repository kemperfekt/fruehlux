resource "aws_iam_policy" "terraform_state" {
  name        = "fruehlux-terraform-state-policy"
  description = "Minimal permissions for Terraform S3 state management"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "arn:aws:s3:::fruehlux-terraform-state-1771107730/*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetBucketVersioning"
        ]
        Resource = "arn:aws:s3:::fruehlux-terraform-state-1771107730"
      }
    ]
  })
}

resource "aws_iam_user_policy_attachment" "terraform_state" {
  #checkov:skip=CKV_AWS_40:Dedicated technical IAM user per ADR-0007; replaced by an OIDC role when CI gets cloud credentials.
  user       = "github-actions-terraform"
  policy_arn = aws_iam_policy.terraform_state.arn
}
