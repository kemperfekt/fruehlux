# Short-lived AWS credentials for GitHub Actions (ADR-0014). GitHub signs an
# OIDC token per run; AWS exchanges it for a role session of at most an hour.

locals {
  # Repositories created after 2026-07-15 get OIDC subjects with immutable
  # owner and repository IDs ("owner@id/repo@id"); this repository was created
  # on 2026-12-03. The IDs bind the trust to this account and repository, so a
  # recreated repository with the same name cannot assume the roles. The owner
  # name is part of the subject too, so a rename changes it: during the rename
  # of kemperfekt to philippkemper (#29) both names are trusted, each with the
  # same IDs. Remove "kemperfekt" once the rename is done.
  github_owners = ["kemperfekt", "philippkemper"]
  github_repos  = [for owner in local.github_owners : "${owner}@206081446/fruehlux@1481849521"]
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
      variable = "token.actions.githubusercontent.com:sub"
      values   = [for repo in local.github_repos : "repo:${repo}:pull_request"]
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
      values   = [for repo in local.github_repos : "repo:${repo}:environment:production"]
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

# Apply: read and write the state of the Hetzner stack and its lock file.
data "aws_iam_policy_document" "apply" {
  statement {
    actions   = ["s3:ListBucket"]
    resources = [local.state_bucket]
  }
  statement {
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = [local.hetzner_state, "${local.hetzner_state}.tflock"]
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
