# Threat model

- **Purpose:** Threats to fruehlux, their risk and the mitigations in place, following the threat modeling standard of Attention Matters (STRIDE). Base model: none; this is the base model for every application on the platform.
- **Status:** Draft
- **Date:** 2026-12-22 (last change)

Headings and table columns follow the standard; do not change them.

## 1. What are we working on?

fruehlux is one Hetzner Cloud server with k3s that runs the owner's applications (WuffChat/DogBot, the landing pages from attentionmatters-dev/sites, redirects). Everything is built from this repository: Terraform creates the server through a CI pipeline, Flux inside the cluster pulls the desired state from `main`, and the owner manages the server only over Tailscale ([architecture overview](../architecture.md), [platform contract](../platform-contract.md)). The owner's Synology NAS is part of the model: the monitoring stack runs on it since 2026-12-20 (metrics and logs), a Claude Code container for remote work is planned ([ADR-0034](adr/0034-metrics-stack-on-synology.md)); planned flows are marked *planned*.

Data that needs protection:

- **Credentials:** the platform's age key (decrypts every secret in the cluster), the OpenAI API key, the Hetzner read-write token, the Tailscale OAuth clients, the private key of the GitHub App `fruehlux-bot`.
- **Personal data:** access logs with client IP addresses (kept at most 14 days, [ADR-0021](adr/0021-log-retention-14-days.md)); what an application stores is covered by its own threat model.
- **Integrity of `main`:** whoever changes `main` changes the cluster ([ADR-0017](adr/0017-gitops-with-flux-and-sops.md)).

The Terraform state holds no usable secrets ([ADR-0015](adr/0015-k3s-server-provisioning-and-access.md)) and is protected for integrity, not confidentiality.

```mermaid
flowchart LR
  visitor([Visitor]) -->|F1 HTTPS| traefik
  owner([Owner device]) -->|F4 Tailscale SSH, kubectl| server
  dev([Development session]) -->|F10 branch, pull request| repo
  subgraph github [Trust boundary: GitHub]
    repo[(fruehlux repository, main)]
    apprepos[(Application repositories)] -->|F11 image| ghcr[(GHCR)]
    subgraph prod [Trust boundary: environments production and bootstrap]
      apply[Apply and secret jobs]
    end
    bots[Update workflows, bot app] -->|F7 pull request, auto-merge| repo
    repo --> apply
  end
  subgraph cloud [Trust boundary: AWS, Hetzner, Tailscale APIs]
    aws[(S3 state, KMS, IAM)]
    hcloud[Hetzner API]
    ts[Tailscale API]
  end
  apply -->|F8 OIDC, tokens| aws
  apply -->|F8| hcloud
  apply -->|F8| ts
  apply -->|F12 owner approval| aws
  subgraph tailnet [Trust boundary: tailnet]
    subgraph server [Trust boundary: Hetzner server, k3s cluster]
      traefik[Traefik] -->|F2| apps[Applications]
      flux[Flux]
    end
    nas[(Synology NAS)]
  end
  apply -->|F9 Tailscale SSH as root| server
  flux -->|F5 pull, public| repo
  server -->|F6 image pull| ghcr
  apps -->|F3 HTTPS| openai[OpenAI API]
  server -->|F13 metrics and logs push| nas
  appci[CI runs: fruehlux, dogbot, klarflux, sites, Attention-Matters] -->|F14 tag:metrics, push and read figures| nas
  server -->|F18 page views| nas
  owner -->|F15 SSH| nas
  nas -->|F17 daily pull of monitoring/, public| repo
  subgraph home [Trust boundary: NAS in the home network]
    agent[Claude Code container, planned]
  end
  nas --- agent
  agent -.->|F16 HTTPS, planned| repo
```

| ID | Element | Type | Trust boundary |
| --- | --- | --- | --- |
| F1 | Visitor → Traefik (ports 80 and 443) | Data flow | Internet → cluster |
| F2 | Traefik → application pods | Data flow | Ingress → application namespace |
| F3 | Application → external API (OpenAI) | Data flow | Cluster → internet |
| F4 | Owner device → server (Tailscale SSH, Kubernetes API) | Data flow | Tailnet → server |
| F5 | Flux → fruehlux repository | Data flow | Cluster → GitHub |
| F6 | Cluster → GitHub Container Registry | Data flow | Cluster → GitHub |
| F7 | Update workflows and bot app → pull requests with auto-merge | Data flow | GitHub Actions → `main` |
| F8 | Apply and secret jobs → AWS, Hetzner, Tailscale | Data flow | GitHub environment `production` → cloud APIs |
| F9 | Apply job → server as root (installs the age key, [ADR-0028](adr/0028-platform-sops-key-installed-by-pipeline.md)) | Data flow | GitHub Actions → tailnet → server |
| F10 | Development sessions and contributors → branches and pull requests | Data flow | Development → repository |
| F11 | Application repositories → images on GHCR | Data flow | Other repository → platform supply chain |
| F12 | *AWS bootstrap* workflow → IAM, KMS, budget ([ADR-0031](adr/0031-aws-bootstrap-through-oidc-with-owner-approval.md)) | Data flow | GitHub environment `bootstrap` → AWS IAM |
| F13 | Cluster → NAS: metrics by remote write, logs by Loki push (ADR-0034, live since 2026-12-20) | Data flow | Server → tailnet → home network |
| F14 | CI runs of the applications → NAS under `tag:metrics` (ADR-0034, live since 2026-12-20): fruehlux, dogbot and klarflux push `outcome_` figures to the Pushgateway; the sites workflow reads an allowlist of figures from Prometheus and publishes them as a pull request; Attention-Matters pushes the expiry dates of keys, names and dates only, and fetches the daily totals of the web analytics ([ADR-0040](adr/0040-daily-report-of-web-analytics.md)) | Data flow | GitHub Actions → tailnet → home network |
| F15 | Owner device → NAS (SSH) | Data flow | Home network, tailnet → NAS |
| F16 | Claude Code container on the NAS → GitHub, model API, package registry (planned) | Data flow | NAS → internet |
| F17 | NAS → GitHub: a scheduled task fetches the latest version of `monitoring/` from `main` every day and deploys it as root (ADR-0036) | Data flow | Internet → NAS |
| F18 | Server → NAS: page views and contact clicks of visitors, passed on by a forwarder to Umami's filter ([ADR-0038](adr/0038-umami-next-to-the-monitoring-stack.md)) | Data flow | Internet → server → tailnet → home network |

## 2. What can go wrong?

| ID | Element | STRIDE | Threat | Risk | Reason |
| --- | --- | --- | --- | --- | --- |
| T1 | F1 | T, I | Traffic is read or changed on the way, or downgraded to HTTP. | low | TLS everywhere, certificates managed in the cluster. |
| T2 | F1 | D | Request floods make all sites and the chat unavailable. | medium | One server without high availability ([ADR-0008](adr/0008-mvp-scope-and-public-visibility.md)); no rate limit at the ingress yet. |
| T3 | F1, F2 | E | A flaw in an exposed application gives an attacker code execution, which they use against other workloads or the host. | medium | Ports 80 and 443 are open to the internet; DogBot is public ([ADR-0027](adr/0027-release-wuffchat-without-login.md)). |
| T4 | F1, F3 | D | Abuse of a public application spends money at an external API. | medium | Covered in the application's model (WuffChat); the platform's share is passing the real client address. |
| T5 | F1 | I | Access logs with IP addresses are kept longer than promised or leave the server. | medium | Personal data; the privacy statements promise 14 days. |
| T6 | F4 | S, E | Someone gets into the owner's tailnet or Tailscale account and becomes root on the server. | medium | Root on the server reveals every secret of the cluster ([ADR-0017](adr/0017-gitops-with-flux-and-sops.md)); likelihood low, no management port is open to the internet. |
| T7 | F5, F10 | T, E | A harmful change reaches `main` and Flux or the apply job carries it into the cluster. | high | Whoever changes `main` controls the cluster; development sessions write code at high speed. |
| T8 | F6, F11 | T | A compromised application repository or image is deployed automatically within 15 minutes. | medium | Image updates merge on green checks ([ADR-0017](adr/0017-gitops-with-flux-and-sops.md)). |
| T9 | F8, F10 | S, E | A branch or another repository obtains write credentials for AWS, Hetzner or Tailscale. | high | These credentials can change or destroy all infrastructure. |
| T10 | F8, F9 | I | The private age key leaks and every encrypted secret in the repository can be read. | high | One key for the whole platform ([ADR-0028](adr/0028-platform-sops-key-installed-by-pipeline.md)). |
| T11 | F7 | S, E | The bot app's key is misused to open and merge pull requests. | medium | The key can write to this repository and its pull requests merge on green checks. |
| T12 | F12 | E | CI changes its own permissions in AWS. | medium | The bootstrap role holds IAM rights. |
| T13 | F3 | I | The OpenAI API key is read from the cluster or from Git. | medium | Paid key; leakage costs money. |
| T14 | F4, F8 | R | A change to the cluster or the cloud cannot be traced to a person or a run. | low | Manual changes over the tailnet are technically possible. |
| T15 | F13 | E | A compromised cluster uses the NAS's tailnet node to reach the owner's home network. | high | The NAS is a home device with private data. |
| T16 | F13 | I | Access logs on the NAS are kept longer than 14 days or are readable by others. | medium | Personal data leaves the Hetzner server. |
| T17 | F14 | S, T, I | False figures are pushed to the Pushgateway, or a workflow that joins the tailnet under `tag:metrics` is misused to read from or flood Prometheus and the Pushgateway. | low | Figures are published daily on the website, and the pull request merges automatically. |
| T18 | F4 | D | The owner loses access to the server (Tailscale account lost, device does not join). | low | No open management port; emergency access exists. |
| T19 | F15 | S | Someone gains a shell on the NAS through its SSH access. | high | A shell on the NAS reaches the owner's private data and, once monitoring runs, the tailnet. |
| T20 | F16 | I, T | A compromised agent session in the container reads credentials or changes files on the NAS. | high | Agents process untrusted content (prompt injection). |
| T21 | F16 | T | A compromised tool package runs inside the container. | medium | Supply chain of the agent tooling. |
| T22 | F16 | D | A runaway process in the container exhausts the NAS and stops other services. | medium | The monitoring stack is planned on the same NAS. |
| T23 | F13 | T, D | A compromised cluster sends false or excessive data to the ingest services on the NAS, or attacks them. | medium | With push, the NAS accepts connections from the cluster. |
| T24 | F17 | T, D | A harmful change to `monitoring/` reaches `main` and runs as root on the NAS at the next daily deploy, or a broken version stops the monitoring. | medium | No human step between the merge and the NAS. |
| T25 | F18 | E | A flaw in Umami's counting address gives a visitor, or a compromised cluster, code execution on the NAS. | high | For the first time, content sent by arbitrary visitors is processed on a home device with private data; likelihood low, because it needs a flaw in Umami and a container escape. |
| T26 | F18 | D, T | The counting address is flooded, or false page views are sent. | low | Figures are for orientation; pages do not depend on them. |
| T27 | F18 | I | Visit records are kept longer than promised or are read by others. | medium | The privacy statement will promise 90 days. |

## 3. What are we doing about it?

| Threat | Decision | Mitigation | Evidence |
| --- | --- | --- | --- |
| T1 | mitigate | Let's Encrypt certificates through cert-manager, HTTP redirected to HTTPS, HSTS for one year on every route. | [`traefik.yaml`](../../platform/controllers/traefik.yaml), [`cluster-issuers.yaml`](../../platform/config/cluster-issuers.yaml) |
| T2 | accept | Single server by design for the MVP; a coarse rate limit per client address at the ingress is planned ([platform contract](../platform-contract.md)). An outage is noticed by the external availability check of story 8. Accepted by the owner on 2026-12-18. | [ADR-0008](adr/0008-mvp-scope-and-public-visibility.md); **gap:** no external check yet ([quality goal Q4](../quality.md)) |
| T3 | mitigate | Own namespace per application, non-root, read-only root file system, all capabilities dropped, seccomp `RuntimeDefault`, resource limits; network policies: the landing pages make no outgoing connections, their counting forwarder reaches only Umami's filter, DogBot reaches only DNS and port 443. Known limit: inbound traffic is not yet restricted to the ingress, and DogBot's outgoing port 443 is not restricted by address. | [`apps/dogbot/deployment.yaml`](../../apps/dogbot/deployment.yaml), [`apps/dogbot/network-policy.yaml`](../../apps/dogbot/network-policy.yaml), [`apps/sites/network-policy.yaml`](../../apps/sites/network-policy.yaml), Checkov in CI |
| T4 | transfer | The application protects itself with its own limits; the platform passes the real client address (`externalTrafficPolicy: Local`). | [ADR-0027](adr/0027-release-wuffchat-without-login.md), [`traefik.yaml`](../../platform/controllers/traefik.yaml) |
| T5 | mitigate | Logs older than 14 days are deleted on the server by journald, logrotate and a systemd timer. Known limit: takes effect only on a newly created server. | [ADR-0021](adr/0021-log-retention-14-days.md), [`cloud-init.yaml.tftpl`](../../infra/hetzner/cloud-init.yaml.tftpl), check in the [cluster runbook](../runbooks/cluster.md) |
| T6 | mitigate | Firewall allows inbound only ICMP, 80 and 443; sshd is disabled, Tailscale SSH replaces it. The owner's access requires a fresh login (`check` rule); tags limit what devices may reach. Known limit: the tailnet policy and the protection of the owner's accounts are settings outside this repository. | [`main.tf`](../../infra/hetzner/main.tf), [`cloud-init.yaml.tftpl`](../../infra/hetzner/cloud-init.yaml.tftpl), tailnet policy in the [cluster runbook](../runbooks/cluster.md) |
| T7 | mitigate | Branch protection on `main`: pull request required, checks *Checks*, *Commit hygiene* and *Plan* required, no force push, no bypass, also not for administrators (since 2026-12-25). CI runs Checkov, Trivy, pinned actions, commit hygiene. Pull requests that raise a risk, add an ADR or replace stateful resources wait for the owner's merge. Development sessions hold no cloud or cluster credentials. Known limit: no approving review is required, and other pull requests merge on green checks ([ADR-0013](adr/0013-owner-as-architect-agentic-delivery.md)). | [`protect-main.json`](../../.github/rulesets/protect-main.json), [`ci.yml`](../../.github/workflows/ci.yml), [`tools/check.sh`](../../tools/check.sh) |
| T8 | mitigate | Application repositories protect their `main` and scan their images; tags are immutable and every version is a revertable commit here; runtime hardening of T3 limits the damage. Known limit: images are not verified by signature or digest, and no admission policy rejects non-conforming workloads yet (backlog). | [`update-images.yml`](../../.github/workflows/update-images.yml), [platform contract](../platform-contract.md) |
| T9 | mitigate | AWS through OIDC with roles pinned to this repository and environment; plans can only read; write tokens for Hetzner and Tailscale exist only in the environment `production`, which only `main` may use. Known limits: the Hetzner token is long-lived (no OIDC at Hetzner); the IAM user from before OIDC still exists with its access key deactivated and is removed in a cleanup. | [`oidc.tf`](../../infra/aws-bootstrap/oidc.tf), [`terraform.yml`](../../.github/workflows/terraform.yml), [ADR-0014](adr/0014-ci-credentials-and-apply-pipeline.md), setup checklist in the [cluster runbook](../runbooks/cluster.md) |
| T10 | mitigate | The age key is sealed with AWS KMS; only the apply role may decrypt it, every use is in CloudTrail; it appears in no log. CI rejects files encrypted for another key. Known limit: root on the server can read the key (T6). | [ADR-0030](adr/0030-platform-sops-key-sealed-with-aws-kms.md), [`kms.tf`](../../infra/aws-bootstrap/kms.tf), [`check_sops_recipients.py`](../../tools/check_sops_recipients.py) |
| T11 | mitigate | The app may write only to this repository; its pull requests pass the same required checks; it cannot bypass the branch protection. Its key is stored only in the environments `bot` and `production`, which only `main` may use, so workflows on other branches cannot read it (since 2026-12-20). | [`protect-main.json`](../../.github/rulesets/protect-main.json), [`update-images.yml`](../../.github/workflows/update-images.yml), [GitOps runbook](../runbooks/gitops.md) |
| T12 | mitigate | Separate role trusted only for the environment `bootstrap`, which needs the owner's approval and runs on `main` only; plan and apply are separate runs. | [ADR-0031](adr/0031-aws-bootstrap-through-oidc-with-owner-approval.md), [`bootstrap_role.tf`](../../infra/aws-bootstrap/bootstrap_role.tf) |
| T13 | mitigate | Stored encrypted with SOPS, delivered as an environment variable, plain value only in the environment `production`; the key has a spend limit at OpenAI. | [`apps/dogbot/secret.sops.yaml`](../../apps/dogbot/secret.sops.yaml), [`encrypt-secrets.yml`](../../.github/workflows/encrypt-secrets.yml) |
| T14 | mitigate | Every intended change is a commit on `main` or a logged workflow run; KMS use is in CloudTrail; Flux reverts drift of the objects it manages. Known limit: commands over Tailscale SSH are not recorded centrally. | Git history, workflow logs, [ADR-0017](adr/0017-gitops-with-flux-and-sops.md) |
| T15 | mitigate | Only the owner's devices and the server may reach the NAS on the tailnet. The server's only grant is the two ingest ports (metrics, logs) and the counting port of Umami's filter, never the rest of the home network; the NAS has no grant into the tailnet. The ingest services listen only on the NAS's loopback address, which Tailscale forwards to, so the home network cannot reach them either. In the cluster, the agent has no ingress and its egress is limited to the tailnet range on these two ports plus the Kubernetes API, kubelet and DNS. | [ADR-0034](adr/0034-metrics-stack-on-synology.md), [`monitoring/README.md`](../../monitoring/README.md), [`platform/monitoring/network-policy.yaml`](../../platform/monitoring/network-policy.yaml); tailnet policy in the Tailscale admin console |
| T16 | mitigate | Loki on the NAS keeps logs for 14 days as on the server and is reachable only from the tailnet; Grafana needs a login. The privacy statement names the NAS as storage location of server logs; Loki started only after it was published. | [ADR-0021](adr/0021-log-retention-14-days.md), [ADR-0034](adr/0034-metrics-stack-on-synology.md), [`monitoring/loki/loki.yaml`](../../monitoring/loki/loki.yaml), privacy statement (attentionmatters-dev/sites [#41](https://github.com/attentionmatters-dev/sites/pull/41)) |
| T17 | mitigate | Each run joins as an ephemeral node through a Tailscale trust credential (OIDC) that accepts only the `main` branch of its repository; no secret is stored. `tag:metrics` reaches only Prometheus and the Pushgateway on the NAS (tcp 9090, 9091), not the cluster or SSH. In dogbot a separate job pushes, without the OpenAI key. The sites export reads only an allowlist of queries and writes numbers; its pull request passes the checks before it merges. Remaining: whoever can merge to `main` of one of these repositories can push false figures, which is the same trust as for its code. | [ADR-0034](adr/0034-metrics-stack-on-synology.md); `.github/workflows/outcome.yml`, monitoring/README.md |
| T18 | accept | Hetzner web console and rescue system as emergency access; a new server joins with a fresh key. Accepted by the owner on 2026-12-18. | [ADR-0015](adr/0015-k3s-server-provisioning-and-access.md), [cluster runbook](../runbooks/cluster.md) |
| T19 | mitigate | SSH on the NAS accepts key-based authentication only; remote access only over the tailnet; one administrator account, other accounts restricted and with two-factor authentication; the management interface only over HTTPS; unused packages removed (all 2026-12-19). Known limit: system updates of the NAS can reset the SSH settings, so they are checked again after each update. | Tested on 2026-12-19 (spike [#128](https://github.com/attentionmatters-dev/fruehlux/issues/128)) |
| T20 | mitigate | The earlier container was removed on 2026-12-19. Its replacement runs as a non-root user, sees only its own folders, has no access to the container runtime and runs only during sessions. | spike [#128](https://github.com/attentionmatters-dev/fruehlux/issues/128); **gap:** replacement not built yet |
| T21 | mitigate | The earlier container was removed on 2026-12-19; the replacement is built as an image with pinned versions, together with the monitoring. | spike [#128](https://github.com/attentionmatters-dev/fruehlux/issues/128); **gap:** not built yet; T21 — open risk, tracked privately |
| T22 | mitigate | The earlier container was removed on 2026-12-19; the replacement has memory and CPU limits and runs only during sessions. | spike [#128](https://github.com/attentionmatters-dev/fruehlux/issues/128); **gap:** not built yet; T22 — open risk, tracked privately |
| T23 | mitigate | Only the two ingest ports are reachable from the cluster (see T15). Every container on the NAS has a memory limit, a read-only file system, no capabilities, no privilege escalation and no access to the container runtime; Prometheus storage is capped in size, so a flood fills at most its own storage. The NAS kernel does not support hard CPU limits; containers have CPU weights instead. Known limit: dashboards and alerts that mark gaps and outliers are not built yet. | [ADR-0034](adr/0034-metrics-stack-on-synology.md), [`monitoring/compose.yaml`](../../monitoring/compose.yaml) |
| T24 | mitigate | Changes reach `main` only through a pull request with the required checks; the script fetches the exact commit from GitHub over HTTPS and never asks for input. Images are pinned by digest. If a service does not answer after the start, the previous version is restored and an alert fires; Umami's database is dumped before every update, other data is not rolled back; a run that stops reporting alerts after 26 hours. Known limit: pull requests with green checks merge without the owner's review, including Dependabot's image updates (see T7). | [ADR-0036](adr/0036-monitoring-deploys-itself-on-the-nas.md), [`monitoring/deploy.sh`](../../monitoring/deploy.sh), [`protect-main.json`](../../.github/rulesets/protect-main.json) |
| T25 | mitigate | Two filters in a row, the forwarder on the server and the one in front of Umami, pass only the counting address, with limits on size and rate and without the visitor's other headers. Umami and its database run in a network without a route to the internet, the home network or the other services, without capabilities, with a read-only file system, a memory limit and no folder of the NAS. Images are pinned and updated weekly. The remaining risk was accepted by the owner with ADR-0038 on 2026-12-22. | [ADR-0038](adr/0038-umami-next-to-the-monitoring-stack.md), [`apps/sites/counting.yaml`](../../apps/sites/counting.yaml), [`monitoring/umami/filter.conf`](../../monitoring/umami/filter.conf), [`monitoring/compose.yaml`](../../monitoring/compose.yaml), `tests/test_monitoring_umami.py`; tailnet policy in the Tailscale admin console |
| T26 | accept | Rate limits per visitor and in total, memory limits; a page works without the counter. Forged page views cannot be ruled out and are accepted in ADR-0037. | [`monitoring/umami/filter.conf`](../../monitoring/umami/filter.conf) |
| T27 | mitigate | A daily job deletes records after 90 days and dumps after 14 days; an alert fires if it has not succeeded for 26 hours. IP addresses and locations are not stored, the filter writes no access log. The dashboard needs a login and is not reachable for the server. The daily report holds totals only, without visitor codes or combined properties, and its port has no connection to Umami (ADR-0040). | [`monitoring/umami/retention.sql`](../../monitoring/umami/retention.sql), [`monitoring/umami/maintain.sh`](../../monitoring/umami/maintain.sh) |

## 4. Did we do a good job?

- **Last review:** 2026-12-26, reason: daily report of totals from the web analytics (F14, T27, ADR-0040); before that, expiry dates of keys pushed by Attention-Matters (F14, T17 unchanged); before that, Umami next to the monitoring stack (F18, T25 to T27, ADR-0038); before that, the NAS deploys the monitoring stack itself (F17, T24, ADR-0036); before that, figures of the applications under `tag:metrics` (F14, T17). First version 2026-12-18 (attentionmatters-dev/Attention-Matters#34).
- **Pull requests** answer: "Does this change the threat model?"
