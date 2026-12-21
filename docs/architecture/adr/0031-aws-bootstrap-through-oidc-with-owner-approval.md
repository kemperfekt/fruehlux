---
title: "ADR-0031: Run the AWS bootstrap through an OIDC role with the owner's approval"
date: 2026-12-12
status: Accepted
---

# ADR-0031 – Run the AWS bootstrap through an OIDC role with the owner's approval

**Status:** Accepted (merged by the owner on 2026-12-12)
**Date:** 2026-12-12
**Author:** kemperfekt

Supersedes the bootstrap exception of ADR-0014 (temporary access key of the IAM user `fruehlux-iam-terraform` for every run of *AWS bootstrap*). The key stays as a break-glass path.

---

## 1. Context

ADR-0014 keeps the stack `infra/aws-bootstrap` (state bucket, IAM, OIDC roles, budget, and since ADR-0030 the KMS key) outside the normal pipeline: CI must not be able to change its own permissions. Every run therefore needs a temporary access key: create it in the AWS console, store its ID and secret in two GitHub secrets, run, delete everything. On 2026-12-12 this took four attempts on a phone (values swapped, environment and repository secrets mixed up) and is the last place where the owner copies credentials by hand. The owner wants it gone (2026-12-12).

---

## 2. Options Considered

### Option A – Keep the temporary access key
- Pro: CI has no standing right to change IAM.
- Con: credentials copied by hand for every run, error-prone on a phone; a long-lived user with IAM rights exists anyway.

### Option B – OIDC role for the bootstrap, gated by the owner's approval
A role `fruehlux-terraform-bootstrap` that only runs in the GitHub environment `bootstrap` can assume. That environment admits only `main` and has the protection rule *Required reviewers* with the owner, so every run waits for an approval click. The role's rights cover exactly the resources of the stack.
- Pro: no credentials copied; the approval replaces the key as the human gate; every run is logged in GitHub and CloudTrail.
- Con: a role with IAM rights exists permanently. It can change the pipeline roles, including itself, so a run approved by mistake could widen CI's rights.

### Option C – Apply the stack from the AWS CloudShell
- Con: breaks hard rule 2 (infrastructure changes only through CI) and leaves no run log in the repository.

---

## 3. Decision

**Chosen option:** B – OIDC role with the owner's approval. Chosen by the owner on 2026-12-12.

- **Role:** `fruehlux-terraform-bootstrap`, trust only for `repo:…:environment:bootstrap`, session at most one hour, rights limited to the named resources of the stack (state bucket and its own state object, the state policy of the CI user, the GitHub OIDC provider, roles `fruehlux-terraform-*`, the budget, the KMS key and its alias; `kms:CreateKey` and `kms:ListAliases` need `*`).
- **Gate:** the environment `bootstrap` keeps the rule "main only" and gets *Required reviewers* with the owner. Runs started by an agent wait for that click.
- **Break-glass:** if the secrets `AWS_BOOTSTRAP_ACCESS_KEY_ID` and `AWS_BOOTSTRAP_SECRET_ACCESS_KEY` exist, the workflow uses them instead, e.g. if the role itself is broken. After such a run, key and secrets are deleted.
- **First run:** the role is created by one last run with an access key; from the next run on, the workflow signs in with the role.

---

## 4. Consequences

**Positive:**
- No AWS credentials are copied by hand any more, neither for the cluster nor for the bootstrap.
- ADR-0014's property "CI cannot change its own permissions without the owner" still holds through the approval gate.

**Negative / Trade-offs:**
- A standing role with IAM rights; its misuse needs both a change on `main` and the owner's approval.
- Each bootstrap run needs one approval click in GitHub.

**Risks:**
- Approving without reading the plan: mitigated by running `plan` and `apply` as separate runs, the plan visible in the run summary.
- Missing rights in the role surface only on the first run that needs them; the break-glass key covers that case.

---

## 5. References

- [ADR-0007](0007-iam-user-separation-least-privilege.md) – IAM users and least privilege
- [ADR-0014](0014-ci-credentials-and-apply-pipeline.md) – CI credentials and apply pipeline
- [ADR-0030](0030-platform-sops-key-sealed-with-aws-kms.md) – KMS key in the bootstrap stack
- [GitHub: Required reviewers for environments](https://docs.github.com/en/actions/managing-workflow-runs-and-deployments/managing-deployments/managing-environments-for-deployment#required-reviewers)
