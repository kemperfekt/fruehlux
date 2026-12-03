---
title: "ADR-0007: IAM User Separation and Least Privilege for Terraform Operations"
date: 2026-02-23
status: Accepted
deciders: kemperfekt
---

## Context

Terraform requires AWS credentials to manage infrastructure. A single IAM user `github-actions-terraform` was created for Terraform operations. When implementing the S3 state management policy (US7), it became clear that creating IAM policies requires elevated permissions that should not be granted to the same user managing application infrastructure.

## Decision

We separate IAM responsibilities into two dedicated IAM users with strictly scoped permissions:

- `github-actions-terraform`: S3 state management only (read/write state, no IAM permissions)
- `fruehlux-iam-terraform`: IAM policy and attachment management only (no application resource permissions)

IAM resources are managed exclusively via Terraform and committed to `iam.tf` as the single source of truth. The initial creation of `fruehlux-iam-terraform` required a one-time bootstrap step via the AWS Admin Console, which is documented here as an auditable exception.

## Consequences

- Clear separation of concerns between infrastructure state management and IAM governance
- Least privilege enforced at the user level, not only at the policy level
- Each Terraform operation uses the appropriate profile: `AWS_PROFILE=iam-terraform` for IAM changes, default profile for infrastructure changes
- Bootstrap dependency on Admin Console access is explicit, documented, and non-recurring
