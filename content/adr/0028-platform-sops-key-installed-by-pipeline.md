---
title: "ADR-0028: One SOPS key for the platform, installed by the pipeline"
date: 2026-12-11
status: Accepted
---

# ADR-0028 – One SOPS key for the platform, installed by the pipeline

**Status:** Accepted
**Date:** 2026-12-11
**Author:** kemperfekt

Supersedes the bullets "Age key" and "Plain values live in GitHub" in the decision of ADR-0017. Everything else in ADR-0017 stays.

---

## 1. Context

ADR-0017 has cloud-init generate a new age key pair on every new server. The private key never leaves the server; the public key has to reach CI by hand. Every rebuild therefore needs three manual steps (runbook *GitOps*, "After recreating the cluster"):

1. read the public key over Tailscale SSH,
2. type it into the repository variable `SOPS_AGE_RECIPIENT`,
3. start *Encrypt secrets* and wait for its pull request.

On 2026-12-11 these steps went wrong: the workflow encrypted for the previous cluster's key, Flux could not decrypt, and all applications stayed down for about 30 minutes ([postmortem](../../docs/postmortems/2026-12-11-sops-key-mismatch.md)). The platform goal is a rebuild without manual steps; a value copied by hand on a phone cannot be part of it.

Constraints: no key in the repository (hard rule 1); no long-lived cloud credentials in the cluster; the apply job in the environment `production` already holds the Hetzner read-and-write token, so it can already replace or rescue the server.

---

## 2. Options Considered

### Option A – Keep a key per server, automate the three steps

After `terraform apply`, the apply job joins the tailnet, reads the new public key over Tailscale SSH, encrypts and opens the pull request.

- Pro: the private key still never leaves the server.
- Con: every rebuild rewrites the encrypted files and waits for a pull request and CI before applications start; the encrypted history in Git belongs to keys that no longer exist; the job still needs SSH access to the server.

### Option B – One platform key, installed by the apply job

One age key pair for the platform, not per server. The private key is stored once as secret `SOPS_AGE_KEY` of the environment `production`; the public key is committed in `.sops.yaml`. cloud-init no longer generates a key. After `terraform apply`, the apply job joins the tailnet with the existing OIDC trust credential and writes the key into the cluster as secret `flux-system/sops-age` over Tailscale SSH, through standard input, so it appears in no file, log or process list.

- Pro: a rebuild needs no re-encryption and no pull request; the recipient is fixed in Git and the variable disappears; *Encrypt secrets* runs only when a secret value changes.
- Con: the private key is long-lived and stored in GitHub; whoever can run a job in `production` can read it. CI gets root SSH to the server.

### Option C – One platform key, passed by Terraform through cloud-init

Like B, but Terraform passes the key as a sensitive variable into `user_data`.

- Pro: no Tailscale step in CI, simplest to build.
- Con: the key ends up in the Terraform state, which the plan role can read in pull requests, and in Hetzner's metadata service, which every pod in the cluster can reach at `169.254.169.254`. A server-side request forgery in an application would expose it.

### Option D – AWS KMS instead of an age key

SOPS encrypts with an AWS KMS key; Flux decrypts by calling KMS with a cluster identity federated to AWS (the k3s service account issuer as an OIDC provider in AWS).

- Pro: no key material anywhere; access is logged and revocable in AWS. This is the common pattern on managed Kubernetes.
- Con: k3s's issuer and its signing keys must be published and change with every server, so they would need their own automation; a further AWS dependency for running the cluster (today AWS only holds the Terraform state). Fits the later EKS variant better than a single k3s server.

---

## 3. Decision

**Chosen option:** B – one platform key, installed by the apply job.

It removes all three manual steps and the failure class of 2026-12-11, without putting the key into the Terraform state or the metadata service. The added CI access does not widen what the environment `production` can do: its Hetzner token can already rebuild the server. D is the better long-term pattern and is revisited with the EKS variant.

Build details:

- **First key:** the key of the running cluster (`age16fwcp…`) becomes the platform key, so no secret has to be encrypted again. The owner reads it once over Tailscale SSH and stores it as `SOPS_AGE_KEY` in `production`.
- **Tailscale:** the apply job joins the tailnet as an ephemeral node with tag `tag:ci`; the policy allows SSH from `tag:ci` to `tag:fruehlux` as `root` with action `accept`, and nothing else for `tag:ci`.
- **Apply job:** after `terraform apply` it waits for the node, writes the secret only if it is missing or differs, and fails unless the Flux Kustomizations report `Ready` within ten minutes. A rebuild is therefore green only when the applications are back.
- **Check in CI:** the job *Checks* fails if an encrypted file names another recipient than `.sops.yaml`, so a bot pull request with a wrong key can no longer merge.
- **Rotation:** generate a new key, store it in `production`, run *Encrypt secrets*, run *Terraform*. If the key may have leaked, also rotate the secret values, because old encrypted files stay readable in the Git history.

---

## 4. Consequences

**Positive:**
- A rebuild is *Destroy cluster* plus *Terraform*, with no value copied by hand.
- The apply job reports whether the applications are back, instead of a person in a browser.
- `SOPS_AGE_RECIPIENT` and runbook steps 4 and 6 for rebuilds disappear.

**Negative / Trade-offs:**
- The private key leaves the server and is long-lived; ADR-0017's property "never passes through CI" no longer holds.
- The apply job gets a tailnet identity and root SSH to the server; the Tailscale policy and trust credential change once (owner's click).
- The apply job takes a few minutes longer on a rebuild.

**Risks:**
- A compromised `production` environment reveals the key and with it every secret in Git: mitigated by the `main`-only rule of `production`, by keeping the secret values few, and by the rotation above.
- If the Tailscale step fails, the server runs without the key and Flux reports a decryption error; the apply job fails visibly and can be re-run.

---

## 5. References

- [ADR-0017](0017-gitops-with-flux-and-sops.md) – GitOps with Flux and SOPS
- [ADR-0014](0014-ci-credentials-and-apply-pipeline.md), [ADR-0015](0015-k3s-server-provisioning-and-access.md) – CI credentials, server and Tailscale access
- [Postmortem 2026-12-11](../../docs/postmortems/2026-12-11-sops-key-mismatch.md)
- [Flux: Manage Kubernetes secrets with SOPS](https://fluxcd.io/flux/guides/mozilla-sops/)
- [tailscale/github-action](https://github.com/tailscale/github-action) – supports workload identity federation through the input `audience`
