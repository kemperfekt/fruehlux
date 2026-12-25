# Runbook: GitOps with Flux

How applications reach the cluster ([ADR-0017](../architecture/adr/0017-gitops-with-flux-and-sops.md)). Flux runs in the cluster and syncs `clusters/fruehlux/` and `apps/` from `main`; nobody deploys by hand.

## One-time setup

1. **Bot app** (so that pull requests opened by workflows run CI): GitHub → *Settings → Developer settings → GitHub Apps → New GitHub App*, name `fruehlux-bot`, webhook off, repository permissions *Contents* and *Pull requests* read and write, installable only on this account. Install it on `fruehlux` only. Client ID into repository variable `BOT_CLIENT_ID`, a generated private key as secret `BOT_PRIVATE_KEY` into the environments `bot` (deployment branch `main` only) and `production`, never as a repository secret, so that branch workflows cannot read it; delete the downloaded key file.
2. **Flux manifests:** run *Actions → Update Flux* and merge its pull request.
3. **Recreate the cluster** so that cloud-init installs Flux and the age key: *Destroy cluster*, then *Terraform* (see the [cluster runbook](cluster.md)).
4. **Platform key** (ADR-0028, ADR-0030), once, after the [cluster runbook](cluster.md)'s steps for KMS and `tag:ci`: run *Actions → Seal platform key*. It reads the age key of the running cluster over Tailscale SSH, seals it with the KMS key `alias/fruehlux-sops` and opens a pull request with `infra/hetzner/sops-age-key.sops.json`, which merges on green checks. From then on every *Terraform* apply installs this key and waits until Flux is `Ready`. The public half is the `age` recipient in `.sops.yaml`.
5. **Plain values** as secrets of the environment `production`: `OPENAI_API_KEY`, and, only once a private DogBot image exists, `GHCR_PULL_TOKEN` (classic personal access token with only `read:packages`, with an expiry date). Without it no pull secret is written, which is right for a public image. `OPENAI_API_KEY` is a key of its own for the cluster, separate from the key DogBot uses for development and evaluation (owner decision of 2026-12-09), so costs are visible per key and either can be revoked alone.
6. **Encrypt:** run *Actions → Encrypt secrets*; its pull request merges automatically on green checks.
7. **Registry access:** the DogBot image is public (dogbot Q1, changed 2026-12-09), so neither the update job nor the cluster needs a token. If it ever becomes private: add `fruehlux` with role *Read* under *Package settings → Manage Actions access*, store `GHCR_PULL_TOKEN`, run *Encrypt secrets* and add `imagePullSecrets: [{name: ghcr-pull}]` to the deployment.

## Daily operation

- **New DogBot or landing page version:** nothing to do. *Update images* runs every 15 minutes per application and opens a pull request that merges on green checks; Flux deploys it within a minute.
- **Roll back:** revert the bump pull request.
- **Check DogBot before story 6:** `tailscale ssh root@fruehlux-k3s`, then `kubectl -n dogbot port-forward svc/dogbot 8000:80 &` and `curl -s localhost:8000/healthz` (answers `ok`).
- **Start or stop DogBot:** set `replicas` in `apps/dogbot/deployment.yaml` to 1 or 0 by pull request.
- **Change a secret:** update it in the environment `production`, run *Encrypt secrets*. Its pull request also restarts DogBot, which reads its key only at start; the chat is away for a few seconds. Disable the old key only after the new pod answers.
- **Rotate the platform key:** not automated yet; follow-up of ADR-0030.
- **Upgrade Flux:** change the action pin and `FLUX_VERSION` in `.github/workflows/update-flux.yml` together; the merge starts the workflow, whose pull request waits for the owner.
- **State:** `tailscale ssh root@fruehlux-k3s kubectl get gitrepositories,kustomizations -A` shows whether every sync is `Ready`.

## After recreating the cluster

Nothing to do: the apply job installs the platform key and fails unless every Flux Kustomization has reconciled with it and is `Ready` within ten minutes. Its log shows the state of every Kustomization.

## Typical failures

| Symptom | Cause | Remedy |
| --- | --- | --- |
| Kustomization `apps` reports a decryption error | The platform key is missing in the cluster, e.g. the apply job's step *Install the platform key* failed | Rerun *Terraform* on `main` |
| Job *Checks* reports a file "encrypted for … not for the platform key" | The file was encrypted for another key than `.sops.yaml` names | Run *Encrypt secrets* again |
| Apply step *Join the tailnet* fails | `TAILSCALE_CI_CLIENT_ID` missing, or the trust credential lacks `tag:ci` | Cluster runbook, Tailscale step |
| DogBot pod in `ImagePullBackOff` | Registry token expired or missing | New token in `GHCR_PULL_TOKEN`, run *Encrypt secrets* |
| *Update images* warns `Cannot list tags … HTTP 403/404` | No image yet, or step 7 missing | Step 7 |
| Bot pull request has no checks | `BOT_CLIENT_ID` or `BOT_PRIVATE_KEY` missing or the app not installed | Step 1 |
| Nothing syncs after a new server | Flux manifests missing on `main` when the server booted | Step 2, then recreate |
