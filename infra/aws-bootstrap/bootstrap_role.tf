# Role for the workflow "AWS bootstrap" (ADR-0031): replaces the temporary
# access key of the IAM user fruehlux-iam-terraform. Only runs in the GitHub
# environment "bootstrap" can assume it; that environment admits only main and
# waits for the owner's approval before every run. The rights cover exactly the
# resources of this stack.

locals {
  account_id   = data.aws_caller_identity.current.account_id
  global_state = "${aws_s3_bucket.terraform_state.arn}/global/s3/terraform.tfstate"
}

data "aws_iam_policy_document" "trust_bootstrap" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${local.github_repo}:environment:bootstrap"]
    }
  }
  # The same by ID; the statement above goes once this one is proven.
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:repository_owner_id"
      values   = [local.github_owner_id]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:repository_id"
      values   = [local.github_repository_id]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:environment"
      values   = ["bootstrap"]
    }
    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${local.github_repo_by_id}:environment:bootstrap"]
    }
  }
}

data "aws_iam_policy_document" "bootstrap" {
  #checkov:skip=CKV_AWS_109:Manages the IAM of this stack by design; limited to its named resources and gated by the owner's approval (ADR-0031)
  #checkov:skip=CKV_AWS_111:KMS key creation cannot be limited to a resource; all other write actions are
  #checkov:skip=CKV_AWS_356:kms:CreateKey and kms:ListAliases only work on "*"
  statement {
    sid       = "StateBucket"
    actions   = ["s3:ListBucket", "s3:GetBucket*", "s3:GetEncryptionConfiguration", "s3:GetLifecycleConfiguration", "s3:GetReplicationConfiguration", "s3:GetAccelerateConfiguration", "s3:PutBucketVersioning", "s3:PutEncryptionConfiguration", "s3:PutBucketPublicAccessBlock", "s3:PutBucketTagging"]
    resources = [aws_s3_bucket.terraform_state.arn]
  }
  statement {
    sid       = "OwnState"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = [local.global_state, "${local.global_state}.tflock"]
  }
  statement {
    sid       = "StatePolicyOfTheCiUser"
    actions   = ["iam:GetPolicy", "iam:GetPolicyVersion", "iam:ListPolicyVersions", "iam:CreatePolicyVersion", "iam:DeletePolicyVersion", "iam:TagPolicy", "iam:UntagPolicy", "iam:AttachUserPolicy", "iam:DetachUserPolicy", "iam:ListAttachedUserPolicies"]
    resources = ["arn:aws:iam::${local.account_id}:policy/fruehlux-terraform-state-policy", "arn:aws:iam::${local.account_id}:user/github-actions-terraform"]
  }
  statement {
    sid       = "GitHubOidcProvider"
    actions   = ["iam:GetOpenIDConnectProvider", "iam:UpdateOpenIDConnectProviderThumbprint", "iam:AddClientIDToOpenIDConnectProvider", "iam:RemoveClientIDFromOpenIDConnectProvider", "iam:TagOpenIDConnectProvider", "iam:UntagOpenIDConnectProvider"]
    resources = [aws_iam_openid_connect_provider.github.arn]
  }
  statement {
    sid       = "PipelineRoles"
    actions   = ["iam:CreateRole", "iam:DeleteRole", "iam:GetRole", "iam:UpdateRole", "iam:UpdateAssumeRolePolicy", "iam:TagRole", "iam:UntagRole", "iam:PutRolePolicy", "iam:GetRolePolicy", "iam:DeleteRolePolicy", "iam:ListRolePolicies", "iam:ListAttachedRolePolicies", "iam:ListInstanceProfilesForRole"]
    resources = ["arn:aws:iam::${local.account_id}:role/fruehlux-terraform-*"]
  }
  statement {
    sid       = "Budget"
    actions   = ["budgets:ViewBudget", "budgets:ModifyBudget", "budgets:ListTagsForResource", "budgets:TagResource", "budgets:UntagResource"]
    resources = ["arn:aws:budgets::${local.account_id}:budget/fruehlux-monthly"]
  }
  statement {
    sid       = "SopsKey"
    actions   = ["kms:DescribeKey", "kms:GetKeyPolicy", "kms:PutKeyPolicy", "kms:GetKeyRotationStatus", "kms:EnableKeyRotation", "kms:ListResourceTags", "kms:TagResource", "kms:UntagResource", "kms:UpdateKeyDescription"]
    resources = [aws_kms_key.sops.arn]
  }
  statement {
    sid       = "KmsListing"
    actions   = ["kms:CreateKey", "kms:ListAliases"]
    resources = ["*"]
  }
  statement {
    sid       = "SopsAlias"
    actions   = ["kms:CreateAlias", "kms:UpdateAlias", "kms:DeleteAlias"]
    resources = ["arn:aws:kms:eu-central-1:${local.account_id}:alias/fruehlux-sops", aws_kms_key.sops.arn]
  }
}

resource "aws_iam_role" "terraform_bootstrap" {
  name                 = "fruehlux-terraform-bootstrap"
  description          = "AWS bootstrap workflow, after the owner's approval (ADR-0031)"
  assume_role_policy   = data.aws_iam_policy_document.trust_bootstrap.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy" "terraform_bootstrap" {
  name   = "bootstrap-stack"
  role   = aws_iam_role.terraform_bootstrap.id
  policy = data.aws_iam_policy_document.bootstrap.json
}

output "terraform_bootstrap_role_arn" {
  description = "Role of the workflow AWS bootstrap; its ARN is fixed in the workflow."
  value       = aws_iam_role.terraform_bootstrap.arn
}
