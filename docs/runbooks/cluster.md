# Runbook: cluster on Hetzner

How the k3s cluster of story 4 is set up, reached, changed and removed ([ADR-0009](../../content/adr/0009-k3s-on-hetzner-cloud.md), [ADR-0014](../../content/adr/0014-ci-credentials-and-apply-pipeline.md), [ADR-0015](../../content/adr/0015-k3s-server-provisioning-and-access.md)).

## One-time setup

Done by the owner in the web consoles; none of these values is committed. Variables (not secrets) hold identifiers that are not confidential.

1. **GitHub environments** (*Settings → Environments*):
   - `production`: *Deployment branches and tags* → *Selected branches* → `main` only. This rule is what keeps write credentials away from branches.
   - `bootstrap`: same rule, `main` only.
2. **AWS bootstrap** (OIDC roles and budget, once):
   - The IAM user `fruehlux-iam-terraform` needs, besides its IAM policy rights from ADR-0007, the inline policy `fruehlux-bootstrap-oidc-budget` (set by hand on 2026-12-08; inline policies of a user share a limit of 2,048 characters, hence the compact form):

     ```json
     {"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":["iam:*OpenIDConnectProvider*"],"Resource":"arn:aws:iam::033225839513:oidc-provider/token.actions.githubusercontent.com"},{"Effect":"Allow","Action":["iam:CreateRole","iam:GetRole","iam:DeleteRole","iam:UpdateRole","iam:UpdateAssumeRolePolicy","iam:TagRole","iam:UntagRole","iam:PutRolePolicy","iam:GetRolePolicy","iam:DeleteRolePolicy","iam:ListRolePolicies","iam:ListAttachedRolePolicies","iam:ListInstanceProfilesForRole"],"Resource":"arn:aws:iam::033225839513:role/fruehlux-terraform-*"},{"Effect":"Allow","Action":["budgets:*"],"Resource":"arn:aws:budgets::033225839513:budget/fruehlux-monthly"}]}
     ```

   - In the AWS console, create an access key for the IAM user `fruehlux-iam-terraform`.
   - Store it in the environment `bootstrap` as secrets `AWS_BOOTSTRAP_ACCESS_KEY_ID` and `AWS_BOOTSTRAP_SECRET_ACCESS_KEY`, and the alert address as secret `BUDGET_EMAIL`.
   - Run *Actions → AWS bootstrap* with mode `plan`, check the summary, then run it with mode `apply`.
   - Copy the two role ARNs from the summary into repository variables `AWS_PLAN_ROLE_ARN` and `AWS_APPLY_ROLE_ARN`.
   - Delete the access key in AWS and the two key secrets in GitHub.
3. **Hetzner** (project `fruehlux`, *Security → API tokens*):
   - Token *Read*: repository secret `HCLOUD_TOKEN_READ`.
   - Token *Read & Write*: secret `HCLOUD_TOKEN` in the environment `production`.
   - *Usage → cost alert* for the project at 25 EUR a month.
4. **Tailscale** (admin console):
   - In *Access controls*, add the tag and the SSH rule:

     ```json
     "tagOwners": { "tag:fruehlux": ["autogroup:admin"] },
     "ssh": [
       { "action": "check", "src": ["autogroup:admin"], "dst": ["tag:fruehlux"], "users": ["root", "autogroup:nonroot"] }
     ]
     ```

     If the policy no longer allows all traffic, also grant `autogroup:admin` access to `tag:fruehlux`.
   - In *Trust credentials*, create two OpenID Connect credentials with issuer `https://token.actions.githubusercontent.com`:
     - Plan: subject `repo:kemperfekt@206081446/fruehlux@1481849521:pull_request`, scope *Auth keys: read*. Client ID into repository variable `TAILSCALE_PLAN_CLIENT_ID`.
     - Apply: subject `repo:kemperfekt@206081446/fruehlux@1481849521:environment:production`, scope *Auth keys: write*, tag `tag:fruehlux`. Client ID into repository variable `TAILSCALE_APPLY_CLIENT_ID`.
5. **First apply:** run *Actions → Terraform* on `main` by hand. About two minutes after it finishes, the server `fruehlux-k3s` appears in the Tailscale admin console.
6. **Check:** in the Tailscale admin console, *Machines → fruehlux-k3s → SSH to machine* as `root`, then `kubectl get nodes`. First done on 2026-12-08: one node `Ready`, role `control-plane`, version `v1.37.3+k3s1`.

Lessons from the first setup on 2026-12-08: the bootstrap user lacked the rights for the OIDC provider and the budget (now step 2), GitHub issues OIDC subjects with immutable IDs for repositories created after mid-July 2026, and the Tailscale provider needs the audience `api.tailscale.com/<client ID>` with workload identity federation (set in the workflows). If a subject changes, update both the AWS roles (rerun *AWS bootstrap*) and the Tailscale trust credentials.

**Account rename kemperfekt → philippkemper (#29).** The owner name is part of every OIDC subject. Before the rename, the AWS roles trust both names (rerun *AWS bootstrap* with the code from #29). Tailscale trust credentials hold one subject each, so they are edited right after the rename: replace `kemperfekt@` with `philippkemper@` in both subjects; the client IDs stay. Terraform runs only on pull requests and merges that touch `infra/hetzner/`, so no run falls into the gap if nothing is merged in between. Afterwards remove `kemperfekt` from `github_owners` in `infra/aws-bootstrap/oidc.tf` and rerun *AWS bootstrap*.

## Reaching the cluster

- Shell: `tailscale ssh root@fruehlux-k3s` from a device in the tailnet (the Tailscale app on a phone has an SSH client too).
- Cluster state: `tailscale ssh root@fruehlux-k3s kubectl get nodes` shows one node in state `Ready`.
- `kubectl` on a laptop: copy `/etc/rancher/k3s/k3s.yaml` from the server and replace `127.0.0.1` with `fruehlux-k3s`. The file grants full cluster access; keep it out of the repository.
- Emergency: the Hetzner web console (*Server → Console*) works without Tailscale; set a root password there through *Rescue → Reset root password*.

## Changes

- Every change goes through a pull request: the job *Plan* shows the plan in its summary; after merge the job *Apply* applies it.
- Applications and Flux change through Git, not here: see the [GitOps runbook](gitops.md).
- cloud-init runs only at first boot. Changes to it, a new k3s version or a new image take effect only on a new server; Terraform ignores them on the running one on purpose.
- A plan that replaces or destroys the server destroys the cluster and everything in it; such a pull request waits for the owner's merge.

## Destroy and recreate

- Destroy: *Actions → Destroy cluster*, type `hetzner`. Afterwards remove the device `fruehlux-k3s` in the Tailscale admin console, so that a new server gets the same name.
- Recreate: run *Actions → Terraform* on `main` by hand.

## Typical failures

| Symptom | Cause | Remedy |
| --- | --- | --- |
| Apply fails with `resource_unavailable` | Server type sold out at the location | Retry later, or change `server_type`/`location` through a pull request |
| Plan or apply fails with a lock error | An aborted run left the S3 lock file | Make sure no run is active, then `terraform force-unlock <id>` in a run with the apply role |
| Server missing in Tailscale | Auth key expired before first boot, or cloud-init failed | Check the log with the Hetzner console (`/var/log/cloud-init-output.log`), or destroy and recreate |
| Job *Plan* says credentials are not set up | Setup above incomplete | Finish the one-time setup |
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` | OIDC subject in the trust policy does not match the token, e.g. old format `repo:owner/repo` instead of `repo:owner@id/repo@id` | Compare with the subject format above; the same applies to the Tailscale trust credentials |
| `Provider credentials error: one of 'oauth_client_secret', 'identity_token', or 'audience' are mandatory` | Tailscale provider runs without the audience for the GitHub OIDC token | Set `TAILSCALE_AUDIENCE` to `api.tailscale.com/<client ID>` in the workflow |
