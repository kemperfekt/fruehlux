# Short-lived AWS credentials for GitHub Actions (ADR-0014). GitHub signs an
# OIDC token per run; AWS exchanges it for a role session of at most an hour.

locals {
  # Repositories created after 2026-07-15 get OIDC subjects with immutable
  # owner and repository IDs ("owner@id/repo@id"); this repository was created
  # on 2026-12-03. IDs survive renames, so a renamed or recreated repository
  # with the same name cannot assume the roles.
  github_repo = "kemperfekt@206081446/fruehlux@1481849521"

  # The same repository by its IDs only, whatever the account is called. The
  # wildcard stands for the account name; it is safe only together with the
  # conditions on both IDs, which every statement using it must have.
  github_owner_id      = "206081446"
  github_repository_id = "1481849521"
  github_repo_by_id    = "*@206081446/fruehlux@1481849521"

  state_bucket  = aws_s3_bucket.terraform_state.arn
  hetzner_state = "${aws_s3_bucket.terraform_state.arn}/hetzner/terraform.tfstate"
}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]

  tags = {
    Project   = "fruehlux"
    ManagedBy = "terraform"
  }
}

# Trust: only this repository, and only the given subject (pull request runs,
# or runs in the GitHub environment "production", which only main may use).
data "aws_iam_policy_document" "trust_plan" {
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
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${local.github_repo_by_id}:pull_request"]
    }
  }
}

data "aws_iam_policy_document" "trust_apply" {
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
      values   = ["repo:${local.github_repo}:environment:production"]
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
      values   = ["production"]
    }
    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${local.github_repo_by_id}:environment:production"]
    }
  }
}

# Plan: read the state, write only the lock file.
data "aws_iam_policy_document" "plan" {
  statement {
    actions   = ["s3:ListBucket"]
    resources = [local.state_bucket]
  }
  statement {
    actions   = ["s3:GetObject"]
    resources = [local.hetzner_state]
  }
  statement {
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${local.hetzner_state}.tflock"]
  }
}

# Apply: read and write the state of the Hetzner stack and its lock file, and
# use the KMS key of the platform's SOPS key.
data "aws_iam_policy_document" "apply" {
  statement {
    actions   = ["s3:ListBucket"]
    resources = [local.state_bucket]
  }
  statement {
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = [local.hetzner_state, "${local.hetzner_state}.tflock"]
  }
  # Seal and unseal the platform's SOPS age key (ADR-0030).
  statement {
    actions   = ["kms:Encrypt", "kms:Decrypt", "kms:DescribeKey"]
    resources = [aws_kms_key.sops.arn]
  }
}

resource "aws_iam_role" "terraform_plan" {
  name                 = "fruehlux-terraform-plan"
  description          = "Terraform plan on pull requests (ADR-0014)"
  assume_role_policy   = data.aws_iam_policy_document.trust_plan.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy" "terraform_plan" {
  name   = "hetzner-state-read"
  role   = aws_iam_role.terraform_plan.id
  policy = data.aws_iam_policy_document.plan.json
}

resource "aws_iam_role" "terraform_apply" {
  name                 = "fruehlux-terraform-apply"
  description          = "Terraform apply and destroy on main (ADR-0014)"
  assume_role_policy   = data.aws_iam_policy_document.trust_apply.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy" "terraform_apply" {
  name   = "hetzner-state-write"
  role   = aws_iam_role.terraform_apply.id
  policy = data.aws_iam_policy_document.apply.json
}

output "terraform_plan_role_arn" {
  description = "Role for pull request plans; stored as repository variable AWS_PLAN_ROLE_ARN."
  value       = aws_iam_role.terraform_plan.arn
}

output "terraform_apply_role_arn" {
  description = "Role for apply and destroy; stored as repository variable AWS_APPLY_ROLE_ARN."
  value       = aws_iam_role.terraform_apply.arn
}
