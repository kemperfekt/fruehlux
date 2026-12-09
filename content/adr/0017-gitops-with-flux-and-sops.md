---
title: "ADR-0017: Deliver applications with Flux, encrypt secrets with SOPS and age"
date: 2026-12-08
status: Accepted
---

# ADR-0017 – Deliver applications with Flux, encrypt secrets with SOPS and age

**Status:** Accepted
**Date:** 2026-12-08
**Author:** kemperfekt

---

## 1. Context

Story 5 delivers applications to the cluster by GitOps: the cluster pulls its desired state from this repository, nobody deploys by hand. The first application is DogBot (kemperfekt/dogbot). Its requirements, agreed through `docs/deployment/` in that repository, shape this decision:

- DogBot's CI builds the image and pushes it to GitHub Container Registry (`ghcr.io/kemperfekt/dogbot`) with an immutable, time-sortable tag `main-<YYYYMMDDHHMMSS>-<short sha>` per merge to its `main`.
- Every such image is deployed; the deployed version is visible and revertable in Git. DogBot's CI gets no write access to this repository.
- The image stays private until DogBot is made public; pulling it needs a classic personal access token with `read:packages`.
- DogBot needs one secret (the Anthropic API key), one replica at most, no storage.

Constraints from earlier decisions: no secrets in the repository or in Terraform state (ADR-0003, ADR-0015); no manual changes to infrastructure; development sessions and CI have no access to the cluster, the kubeconfig stays on the server (ADR-0015); 4 GB RAM shared with observability (story 8); `main` changes only through pull requests with green checks.

Three things have to be decided: the GitOps tool, how a new image version gets into Git, and how secrets get into the cluster.

---

## 2. Options Considered

### GitOps tool

**Option A – Flux.** A set of small controllers (source, kustomize, helm) without a user interface. Reads plain manifests and Kustomize from Git; decrypts SOPS secrets natively. About 150–250 MB of memory for the controllers used here.

**Option B – Argo CD.** Widely used, with a web interface that shows sync state and diffs. Needs about 0.5–1 GB of memory, a further exposed or tunnelled web interface and its own user management.

### New image versions into Git

**Option C – Flux image automation in the cluster.** Two more controllers watch the registry and commit the new tag to Git. They need a write credential for this repository inside the cluster, and because `main` is protected they can only push to a side branch; a workflow would then still have to open the pull request.

**Option D – Scheduled update workflow in this repository.** A GitHub Actions workflow runs every 15 minutes, lists the tags of the DogBot image in the registry, and if a newer `main-…` tag exists opens a pull request that bumps it. The pull request runs CI and merges automatically. It reads the private package through DogBot's package settings, which grant this repository read access, so it needs no token. Delay of up to 15 minutes plus CI.

**Option E – Push from DogBot's CI.** Fastest, but DogBot's CI would need write access to this repository; excluded by DogBot's requirements.

### Secrets

**Option F – SOPS with age.** Secrets are encrypted with a public key and committed; Flux decrypts them in the cluster with the private key. Encrypting needs only the public key.

**Option G – Sealed Secrets.** A controller in the cluster holds the key; secrets are encrypted against its certificate. One more controller, and a recreated cluster has a new key, so every secret must be sealed again.

**Option H – External Secrets Operator with a cloud secret store** (e.g. AWS Secrets Manager). Plain values stay outside Git, but the cluster needs credentials for the store, plus one more controller and a paid service.

---

## 3. Decision

**Chosen options:** A – Flux, D – scheduled update workflow, F – SOPS with age.

They are the smallest combination that keeps every change in Git, needs no write credential inside the cluster and fits in the memory budget.

Details:

- **Flux installation without cluster access:** cloud-init places the pinned Flux manifests and one `GitRepository` with a `Kustomization` for `clusters/fruehlux/` in k3s's auto-deploy directory. k3s applies them at boot, and from then on Flux manages itself and everything else from this repository. The repository is public, so Flux reads it without a credential. Only the source, kustomize and helm controllers are installed; helm is needed for story 8.
- **Layout:** `clusters/fruehlux/` holds what the cluster syncs: Flux itself and one folder per application under `apps/` (DogBot first; the placeholder and the blog follow in story 7).
- **Bot pull requests:** workflows open their pull requests through a GitHub App (`fruehlux-bot`) with write access to this repository only, because pull requests opened with the built-in `GITHUB_TOKEN` start no workflows and would never get the required checks (owner decision of 2026-12-08, after acceptance).
- **Image updates:** the workflow of option D picks the newest tag by its timestamp and opens a pull request; it merges automatically when CI is green, like any other change. A wrong version is reverted by reverting that pull request.
- **Start and stop:** the replica count of an application (0 or 1) is changed in Git.
- **Age key:** cloud-init generates the age key pair on the server at first boot and stores the private key only there, as the Kubernetes secret Flux uses for decryption. It never passes through Terraform, CI or the repository. The public key is committed in `.sops.yaml`.
- **Plain values live in GitHub:** the owner stores the Anthropic key and the registry token as secrets of the environment `production`. A manual workflow *Encrypt secrets* encrypts them with the public key and opens a pull request with the encrypted files. After a cluster is recreated, its new public key is committed and the workflow runs once more; losing the age key therefore loses nothing.
- **Registry token:** while the DogBot image is private, the cluster pulls it with a classic personal access token with `read:packages`, an expiry date and no other scope, stored as described above.

### Flux in four questions (ADR-0013)

1. **Problem and place:** keeps the cluster equal to what is in Git; it sits inside the cluster and pulls from this repository, so nobody and no pipeline needs access to the cluster.
2. **Why over the alternative:** Argo CD's interface is convenient, but it costs several hundred megabytes of memory on a 4 GB server and adds another web login to protect. Flux has no interface; its state is read with `kubectl` or `flux` over the tailnet.
3. **Strengths and weaknesses:** small, declarative, built-in SOPS support, upgrades by pull request. No graphical overview; errors are visible only in the cluster until story 8 adds alerting.
4. **What goes wrong and how it is noticed:** a broken manifest stops the sync of its `Kustomization`, and the cluster keeps the last good state; visible in `flux get kustomizations` and, from story 8, in an alert.

### SOPS with age in four questions (ADR-0013)

1. **Problem and place:** secrets must be in Git for GitOps, but never readable there. SOPS encrypts the values of a Kubernetes secret file; age is the key format.
2. **Why over the alternatives:** Sealed Secrets needs one more controller and re-sealing after every new cluster; an external secret store needs cloud credentials in the cluster and costs money. SOPS needs neither.
3. **Strengths and weaknesses:** no extra controller, encrypted files are reviewable in pull requests, anyone with the public key can add a secret. Rotating a value means encrypting it again; the private key on the server is a single point of decryption.
4. **What goes wrong and how it is noticed:** the cluster's key does not match `.sops.yaml` (for example after a rebuild), Flux fails to decrypt and the application's `Kustomization` reports a decryption error; fixed by committing the new public key and running *Encrypt secrets*.

---

## 4. Consequences

**Positive:**
- Every change to the cluster, including new DogBot versions, is a reviewed and revertable commit.
- No credential for the cluster exists outside it, and none inside it can write to GitHub.
- Plain secret values live in one place (GitHub environment secrets); the cluster key is disposable.
- About 150–250 MB of memory instead of 0.5–1 GB for Argo CD.

**Negative / Trade-offs:**
- Terraform ignores cloud-init changes on the running server, so Flux arrives only with a recreated server: the owner runs *Destroy cluster* and *Terraform* once. The cluster holds no data yet, so nothing is lost.
- New DogBot versions arrive with up to 15 minutes delay plus CI time.
- The update workflow runs every 15 minutes (free for public repositories) and produces one pull request per DogBot merge.
- After every cluster rebuild, two steps follow: commit the new public key, run *Encrypt secrets*. Reading the public key needs the owner once over the tailnet until this is automated.
- No graphical view of the sync state.

**Risks:**
- The classic registry token can read all of the owner's private packages and expires; on expiry new pods cannot pull the image, while running pods keep running. It is renewed in GitHub and encrypted again. The risk ends when DogBot's image becomes public.
- Anyone who can merge to `main` controls the cluster; branch protection and CI are therefore part of the cluster's security.
- The private age key lives only on the server; root access to the server reveals all secrets of the cluster.

---

## 5. References

- ADR-0003, ADR-0013, ADR-0014, ADR-0015
- Issue #27 (story 5)
- DogBot deployment requirements and questions: kemperfekt/dogbot, `docs/deployment/`
- Flux SOPS guide: https://fluxcd.io/flux/guides/mozilla-sops/
- k3s auto-deploying manifests: https://docs.k3s.io/installation/packaged-components
