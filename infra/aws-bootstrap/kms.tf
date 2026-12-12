# KMS key that seals the platform's SOPS age key in Git (ADR-0030). Only the
# apply role may use it (statement in oidc.tf); the plan role gets no access.
# Administration stays with the account, so the key cannot lock itself out.

data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "sops_key" {
  #checkov:skip=CKV_AWS_109:Key policy; "*" is this key only, and account administration is the AWS default that prevents a locked-out key
  #checkov:skip=CKV_AWS_111:Key policy; "*" is this key only, see above
  #checkov:skip=CKV_AWS_356:Key policy; "*" is this key only, see above
  statement {
    sid = "AccountAdministration"
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
    # In a key policy, "*" means this key only.
    actions   = ["kms:*"]
    resources = ["*"]
  }
}

resource "aws_kms_key" "sops" {
  description             = "Seals the fruehlux SOPS age key in Git (ADR-0030)"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  policy                  = data.aws_iam_policy_document.sops_key.json

  tags = {
    Project   = "fruehlux"
    ManagedBy = "terraform"
  }
}

resource "aws_kms_alias" "sops" {
  name          = "alias/fruehlux-sops"
  target_key_id = aws_kms_key.sops.key_id
}

output "sops_kms_key_arn" {
  description = "KMS key for the sealed platform key; referenced in .sops.yaml."
  value       = aws_kms_key.sops.arn
}
