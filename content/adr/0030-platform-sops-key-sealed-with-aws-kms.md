---
title: "ADR-0030: Keep the platform SOPS key in Git, sealed with AWS KMS"
date: 2026-12-12
status: Proposed
---

# ADR-0030 – Keep the platform SOPS key in Git, sealed with AWS KMS

**Status:** Proposed
**Date:** 2026-12-12
**Author:** kemperfekt

Supersedes the build detail "First key" and the storage of the private key as GitHub secret `SOPS_AGE_KEY` in ADR-0028. Everything else in ADR-0028 stays: one age key for the platform, installed by the apply job over Tailscale SSH, followed by the readiness check.

---

## 1. Context

ADR-0028 stores the platform's private age key as a secret of the environment `production`. Two weaknesses remain: the owner has to paste the key once by hand, and GitHub records no access to a secret, so a leak would go unnoticed. The owner wants no value copied by hand and asked for the professional variant if it costs little more (2026-12-12).

Every bootstrap needs one root of trust set by a person ("secret zero"). fruehlux already has one: the OIDC trust between GitHub Actions and AWS (ADR-0014). Using it for the key adds no new anchor.

---

## 2. Options Considered

### Option A – GitHub environment secret (ADR-0028 as accepted)
- Pro: no AWS change, no cost.
- Con: one manual paste of the private key; no access log; the key is readable by every job in `production`.

### Option B – Key in Git, encrypted with AWS KMS; only the apply role can decrypt
SOPS encrypts the age key file with a customer managed KMS key. The apply job decrypts it with its OIDC role and installs it in the cluster. A one-time workflow reads the key of the running cluster over Tailscale SSH and opens a pull request with the sealed file.
- Pro: nobody copies the key; every decryption is logged in AWS CloudTrail; the KMS key policy limits use to the apply role; disabling the KMS key cuts off access at once; the KMS key itself never leaves AWS.
- Con: about 1 USD a month for the KMS key; one run of *AWS bootstrap* with a temporary IAM key to create the KMS key and grant the apply role (an established procedure, no key material copied besides the temporary IAM key it already uses).

### Option C – Cluster decrypts with KMS through a server identity
The cluster itself calls KMS, so no age key exists at all.
- Con: Hetzner servers have no cloud identity; this needs a published service account issuer for k3s or a cloud with instance identity at two to three times the server price. Revisited with the EKS variant.

### Option D – Own secret store (OpenBao) on the owner's NAS
- Con: a further service to run, secure and keep available; the platform's rebuild would depend on a home network.

---

## 3. Decision

**Chosen option:** B – key in Git, sealed with AWS KMS. Chosen by the owner on 2026-12-12.

Build details:

- **KMS key:** `alias/fruehlux-sops` in `infra/aws-bootstrap`, symmetric, automatic yearly rotation on. Key policy: administration by the account, `kms:Encrypt` and `kms:Decrypt` only for the role `fruehlux-terraform-apply`; the plan role gets no access.
- **Sealed file:** `infra/hetzner/sops-age.key.sops` (outside the paths Flux reads), encrypted by SOPS with the KMS key. `.sops.yaml` gets a creation rule for this path.
- **First key:** a workflow *Seal platform key* (manual, environment `production`) joins the tailnet, reads `flux-system/sops-age` from the running cluster over Tailscale SSH, seals it with KMS and opens a pull request through the bot app. The key appears in no log and no workspace file outlives the job.
- **Apply job:** decrypts the file with KMS and installs the key as in ADR-0028.
- **Rotation:** generate a new age key in the workflow, seal it, run *Encrypt secrets* and *Terraform*; KMS rotates its own key material by itself.
- **Owner's one-time steps:** run *AWS bootstrap* with a temporary IAM key, adjust the Tailscale policy for `tag:ci` (ADR-0028), start *Seal platform key* once. No key is copied by hand.

---

## 4. Consequences

**Positive:**
- No manual copy of key material, for the first setup or any rebuild.
- Access to the key is limited to one role and logged in CloudTrail (event history, 90 days, free).
- The secret `SOPS_AGE_KEY` from ADR-0028 is not needed.

**Negative / Trade-offs:**
- New running cost of about 1 USD a month at AWS (limit 5 USD, quality goal Q3).
- Rebuilds depend on AWS KMS being reachable, as they already depend on the S3 state.

**Risks:**
- If the KMS key is deleted, the sealed file is lost; the cluster's copy and a new seal from it remain the way back. Deletion has a waiting period of at least 7 days, set to 30.
- A compromised apply role can decrypt the key; mitigated by the `main`-only rule of `production` and visible in CloudTrail.

---

## 5. References

- [ADR-0028](0028-platform-sops-key-installed-by-pipeline.md) – one platform key, installed by the pipeline
- [ADR-0014](0014-ci-credentials-and-apply-pipeline.md) – CI credentials over OIDC
- [SOPS: encrypting with AWS KMS](https://getsops.io/docs/#encrypting-using-aws-kms)
- [AWS KMS pricing](https://aws.amazon.com/kms/pricing/)
