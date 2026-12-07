---
title: "ADR-0014: Short-lived CI credentials and an apply pipeline for Terraform"
date: 2026-12-06
status: Accepted
---

# ADR-0014 – Short-lived CI credentials and an apply pipeline for Terraform

**Status:** Accepted
**Date:** 2026-12-06
**Author:** kemperfekt

---

## 1. Context

Story 4 creates the first infrastructure that CI changes: a Hetzner Cloud server with k3s (ADR-0009). ADR-0013 sets the frame: no cloud credentials in development sessions, `terraform apply` only in CI after merge, the plan visible on the pull request. CI therefore needs credentials for two providers:

- **AWS**, for the Terraform state in S3 and its lock file (ADR-0003, ADR-0011).
- **Hetzner Cloud**, for the server itself.
- **Tailscale**, to create the key with which the server joins the private network (ADR-0015).

GitHub Actions can obtain short-lived AWS credentials through OpenID Connect (OIDC): GitHub signs a token for each run, and AWS exchanges it for a role session of about an hour. Hetzner Cloud has no such mechanism; it only offers long-lived API tokens per project, either read-only or read-write. Tailscale offers OAuth clients with scopes, also long-lived.

Pull request plans run the code of the branch, which may come from a development session. Whatever credentials the plan job has, a branch can in principle use them.

---

## 2. Options Considered

### Option A – Long-lived keys as repository secrets
An AWS access key of the existing IAM user `github-actions-terraform` and one read-write Hetzner token, available to every workflow run. Simplest to set up. A leaked AWS key stays valid until rotated by hand, and every pull request plan holds full write access to the cloud.

### Option B – OIDC for AWS, separate tokens for plan and apply
- **AWS:** an OIDC identity provider and two IAM roles. The *plan* role may read the state and write only the lock file. The *apply* role may also write the state, and can be assumed only from runs on `main` in the GitHub environment `production`.
- **Hetzner:** a read-only token for plans and a read-write token stored only in the environment `production`, which only runs on `main` can use.
- **Tailscale:** the same split with two OAuth clients, one that may only read keys and one that may create them.
- **Pipeline:** the workflow *Terraform* plans on every pull request and shows the plan in the job summary; after merge it plans again and applies that plan on `main`. A separate workflow *Destroy cluster* is started by hand, requires typing the stack name and runs in `production`.

No long-lived AWS key exists anymore. A branch can read infrastructure but cannot change it. Costs more setup: an OIDC provider, two roles, a GitHub environment and two Hetzner tokens.

### Option C – Option B with manual approval of every apply
As B, plus a required reviewer on the environment `production`. Every apply waits for the owner. Contradicts ADR-0013, where the merge already is the approval and only some pull requests wait for the owner.

---

## 3. Decision

**Chosen option:** Option B – OIDC for AWS, separate tokens for plan and apply

The decisive criterion is that development sessions, and the branches they push, never hold credentials that can change infrastructure. Option B achieves this with the least standing access: AWS credentials live for one run, and the only long-lived write credentials, the Hetzner read-write token and the Tailscale OAuth client that may create keys, are bound to `main`.

Details:

- The OIDC provider and both roles are added to `infra/aws-bootstrap`. That stack manages IAM and stays outside CI: CI must not be able to change its own permissions. It is applied through a separate workflow *AWS bootstrap* that the owner starts by hand, with a temporary access key of the IAM user `fruehlux-iam-terraform` (ADR-0007) stored as a secret only for that run and deleted right after. This is a documented exception to "apply only with short-lived credentials"; the stack changes rarely, and the run stays visible in the workflow log.
- The old access key of `github-actions-terraform` is deactivated once the OIDC roles work; the IAM user is removed in a later cleanup.
- Pull request plans of a stack whose state does not exist yet show the full creation.
- `terraform plan` and `apply` use the pinned Terraform version from `tools/tool-versions.env`, installed with the existing checksum check.

---

## 4. Consequences

**Positive:**
- No long-lived AWS credentials; a role session expires after one run.
- A pull request cannot change or destroy infrastructure, even with modified workflow code.
- Merge is the approval for an apply, as ADR-0013 intends.
- Create and destroy each start from one action: a merge, or the destroy workflow.

**Negative / Trade-offs:**
- Different kinds of credentials for three providers; Hetzner tokens and Tailscale OAuth clients must be rotated by hand.
- The bootstrap stack is applied by the owner outside CI.
- The state, which pull request plans can read, must not contain secrets. Story 4 keeps secrets out of Terraform (ADR-0015).

**Risks:**
- A leaked Hetzner read-write token allows full control of the Hetzner project until revoked. It is reachable only from runs on `main`, whose code has passed CI and merge. Noticed through the Hetzner cost alert and the drift check (story 8).
- A wrong trust condition on the OIDC role could let other repositories or branches assume it. The conditions pin repository, branch and environment, and Checkov checks the trust policy.
- An apply that fails halfway leaves partial infrastructure and possibly a stale lock; the next run shows it in the plan, the lock is released with `terraform force-unlock` (runbook).

---

## 5. References

- ADR-0003, ADR-0007, ADR-0011, ADR-0013
- GitHub: Configuring OpenID Connect in Amazon Web Services: https://docs.github.com/en/actions/security-for-github-actions/security-hardening-your-deployments/configuring-openid-connect-in-amazon-web-services
- Hetzner Cloud API tokens: https://docs.hetzner.com/cloud/api/getting-started/generating-api-token/
