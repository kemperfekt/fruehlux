# Runbook: cluster on Hetzner

How the k3s cluster of story 4 is set up, reached, changed and removed ([ADR-0009](../architecture/adr/0009-k3s-on-hetzner-cloud.md), [ADR-0014](../architecture/adr/0014-ci-credentials-and-apply-pipeline.md), [ADR-0015](../architecture/adr/0015-k3s-server-provisioning-and-access.md)).

## One-time setup

Done by the owner in the web consoles; none of these values is committed. Variables (not secrets) hold identifiers that are not confidential.

1. **GitHub environments** (*Settings → Environments*):
   - `production`: *Deployment branches and tags* → *Selected branches* → `main` only. This rule is what keeps write credentials away from branches.
   - `bootstrap`: same rule, `main` only.
2. **AWS bootstrap** (OIDC roles and budget, once):
   - The IAM user `fruehlux-iam-terraform` needs, besides its IAM policy rights from ADR-0007, the inline policy `fruehlux-bootstrap-oidc-budget` (set by hand on 2026-12-08, the KMS statement added for ADR-0030; inline policies of a user share a limit of 2,048 characters, hence the compact form):

     ```json
     {"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":["iam:*OpenIDConnectProvider*"],"Resource":"arn:aws:iam::033225839513:oidc-provider/token.actions.githubusercontent.com"},{"Effect":"Allow","Action":["iam:CreateRole","iam:GetRole","iam:DeleteRole","iam:UpdateRole","iam:UpdateAssumeRolePolicy","iam:TagRole","iam:UntagRole","iam:PutRolePolicy","iam:GetRolePolicy","iam:DeleteRolePolicy","iam:ListRolePolicies","iam:ListAttachedRolePolicies","iam:ListInstanceProfilesForRole"],"Resource":"arn:aws:iam::033225839513:role/fruehlux-terraform-*"},{"Effect":"Allow","Action":["budgets:*"],"Resource":"arn:aws:budgets::033225839513:budget/fruehlux-monthly"},{"Effect":"Allow","Action":["kms:CreateKey","kms:DescribeKey","kms:GetKeyPolicy","kms:PutKeyPolicy","kms:GetKeyRotationStatus","kms:EnableKeyRotation","kms:ListResourceTags","kms:TagResource","kms:ScheduleKeyDeletion","kms:*Alias*"],"Resource":"*"}]}
     ```

   - In the AWS console, create an access key for the IAM user `fruehlux-iam-terraform`. It has a name (the access key ID, `AKIA…`, 20 characters) and a value (the secret access key, 40 characters, shown only once).
   - In GitHub, *Settings → Environments → bootstrap → Environment secrets*: one secret for the name, `AWS_BOOTSTRAP_ACCESS_KEY_ID`, and one for the value, `AWS_BOOTSTRAP_SECRET_ACCESS_KEY`; also the alert address as secret `BUDGET_EMAIL`. Environment secrets win over repository secrets of the same name.
   - This key is needed only for the first run, which creates the role `fruehlux-terraform-bootstrap`, and as break-glass later (ADR-0031). Afterwards the workflow signs in with that role.
   - Run *Actions → AWS bootstrap* with mode `plan`, check the summary, then run it with mode `apply`.
   - Copy the two role ARNs from the summary into repository variables `AWS_PLAN_ROLE_ARN` and `AWS_APPLY_ROLE_ARN`.
   - Delete the access key in AWS and the two key secrets in GitHub.
   - In *Settings → Environments → bootstrap*, turn on *Required reviewers* with yourself: every later run waits for your approval (ADR-0031). The approval works only in a browser; the GitHub iOS app shows the waiting run without the *Review deployments* button.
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
   - For the apply job's access to the server (ADR-0028), add the tag `tag:ci` and let it reach the server by SSH as `root` without a further check:

     ```json
     "tagOwners": { "tag:ci": ["autogroup:admin"] },
     "ssh": [
       { "action": "accept", "src": ["tag:ci"], "dst": ["tag:fruehlux"], "users": ["root"] }
     ]
     ```

     If the policy no longer allows all traffic, also grant `tag:ci` access to `tag:fruehlux` on port 22.
   - In *Trust credentials*, create three OpenID Connect credentials with issuer `https://token.actions.githubusercontent.com` and the custom claim `repository_id` = `1481849521`. The `*` stands for the account name, so a rename of the account does not matter; it is safe only together with the claim:
     - Plan: subject `repo:*@206081446/fruehlux@1481849521:pull_request`, scope *Auth keys: read*. Client ID into repository variable `TAILSCALE_PLAN_CLIENT_ID`.
     - Apply: subject `repo:*@206081446/fruehlux@1481849521:environment:production`, scope *Auth keys: write*, tag `tag:fruehlux`. Client ID into repository variable `TAILSCALE_APPLY_CLIENT_ID`.
     - CI node: same subject as *Apply*, scope *Auth keys: write*, tag `tag:ci` only. Client ID into repository variable `TAILSCALE_CI_CLIENT_ID`.
5. **First apply:** run *Actions → Terraform* on `main` by hand. About two minutes after it finishes, the server `fruehlux-k3s` appears in the Tailscale admin console.
6. **Check:** in the Tailscale admin console, *Machines → fruehlux-k3s → SSH to machine* as `root`, then `kubectl get nodes`. First done on 2026-12-08: one node `Ready`, role `control-plane`, version `v1.37.3+k3s1`.

Lessons from the first setup on 2026-12-08: the bootstrap user lacked the rights for the OIDC provider and the budget (now step 2), GitHub issues OIDC subjects with immutable IDs for repositories created after mid-July 2026, and the Tailscale provider needs the audience `api.tailscale.com/<client ID>` with workload identity federation (set in the workflows). If a subject changes, update both the AWS roles (rerun *AWS bootstrap*) and the Tailscale trust credentials.

## Reaching the cluster

- Shell: `tailscale ssh root@fruehlux-k3s` from a device in the tailnet (the Tailscale app on a phone has an SSH client too).
- Cluster state: `tailscale ssh root@fruehlux-k3s kubectl get nodes` shows one node in state `Ready`.
- `kubectl` on a laptop: copy `/etc/rancher/k3s/k3s.yaml` from the server and replace `127.0.0.1` with `fruehlux-k3s`. The file grants full cluster access; keep it out of the repository.
- Emergency: the Hetzner web console (*Server → Console*) works without Tailscale; set a root password there through *Rescue → Reset root password*.

## Changes

- Every change goes through a pull request: the job *Plan* is required and shows the plan in its summary, or that nothing in the infrastructure changes; after merge the job *Apply* applies it.
- Applications and Flux change through Git, not here: see the [GitOps runbook](gitops.md).
- cloud-init runs only at first boot. Changes to it, a new k3s version or a new image take effect only on a new server; Terraform ignores them on the running one on purpose.
- A plan that replaces or destroys the server destroys the cluster and everything in it; such a pull request waits for the owner's merge.

## Destroy and recreate

- Destroy: *Actions → Destroy cluster*, type `hetzner`. Removing the old device `fruehlux-k3s` in the Tailscale admin console keeps the name tidy but is not required: the apply job finds the new server by its tag.
- Recreate: run *Actions → Terraform* on `main` by hand. The job installs the platform's SOPS key and is green only once every Flux Kustomization is `Ready` (ADR-0028).

## Log retention

No log on the server is older than 14 days ([ADR-0021](../architecture/adr/0021-log-retention-14-days.md)). Check over Tailscale SSH:

- `systemctl list-timers fruehlux-log-retention` shows the last and next run; `journalctl -u fruehlux-log-retention` its output.
- `journalctl --header | grep -i 'head timestamp'` and `ls -l /var/log` show nothing older than 14 days.

The limits come from cloud-init and apply only to a server created after ADR-0021 was merged.

## Typical failures

| Symptom | Cause | Remedy |
| --- | --- | --- |
| Apply fails with `resource_unavailable` | Server type sold out at the location | Retry later, or change `server_type`/`location` through a pull request |
| Plan or apply fails with a lock error | An aborted run left the S3 lock file | Make sure no run is active, then `terraform force-unlock <id>` in a run with the apply role |
| Server missing in Tailscale | Auth key expired before first boot, or cloud-init failed | Check the log with the Hetzner console (`/var/log/cloud-init-output.log`), or destroy and recreate |
| Job *Plan* fails with "credentials are missing" | Setup above incomplete, or a Dependabot pull request, which gets no secrets | Finish the one-time setup; for Dependabot, open a pull request with the same change |
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` | OIDC subject in the trust policy does not match the token, e.g. old format `repo:owner/repo` instead of `repo:owner@id/repo@id` | Compare with the subject format above; the same applies to the Tailscale trust credentials |
| `Provider credentials error: one of 'oauth_client_secret', 'identity_token', or 'audience' are mandatory` | Tailscale provider runs without the audience for the GitHub OIDC token | Set `TAILSCALE_AUDIENCE` to `api.tailscale.com/<client ID>` in the workflow |
