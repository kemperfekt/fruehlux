# fruehlux

fruehlux is a small Kubernetes platform built from code: infrastructure, delivery and observability are automated and reproducible, and every decision is documented as an ADR.

It is a learning project with a practical goal: a cloud platform of the author's own, built with infrastructure as code, on which the author's own applications run. It is not meant to be a production platform for others.

> **Status (December 2026):** The foundation is built. The platform MVP is in progress, targeted for the end of December 2026. See the [roadmap](docs/roadmap.md).

## What the MVP delivers

- **CI for every change:** Terraform formatting and validation, security checks with Checkov and Trivy, a plan on every pull request, an apply only after merge.
- **Cluster from code:** k3s on a Hetzner Cloud server, created and destroyed with one command each ([ADR-0009](docs/architecture/adr/0009-k3s-on-hetzner-cloud.md)).
- **GitOps delivery:** applications are deployed from this repository, not by hand.
- **Observability basics:** metrics with dashboards, logs and an alert.
- **Two applications at a public URL with TLS:** a placeholder service and this project's blog.

Out of scope for now: high availability, multiple clusters, service mesh, AI workloads and regulatory compliance mapping ([ADR-0008](docs/architecture/adr/0008-mvp-scope-and-public-visibility.md)).

## Current state

| Part | State |
| --- | --- |
| Terraform state in S3 with versioning and encryption | Done |
| IAM separation with least privilege | Done |
| ADR framework | Done |
| Project setup: working agreement, contribution workflow, pinned tools, Dependabot | Done |
| State locking in S3 ([ADR-0011](docs/architecture/adr/0011-s3-native-state-locking.md)) | Done |
| CI checks: Terraform format and validate, Checkov, Trivy | Done |
| CI plan on pull request, apply after merge, short-lived credentials ([ADR-0014](docs/architecture/adr/0014-ci-credentials-and-apply-pipeline.md)) | Done |
| Cluster: k3s on Hetzner, reachable through Tailscale, budget alarm ([ADR-0015](docs/architecture/adr/0015-k3s-server-provisioning-and-access.md)) | Done, running since 2026-12-08 |
| GitOps with Flux, SOPS secrets, DogBot as first application ([ADR-0017](docs/architecture/adr/0017-gitops-with-flux-and-sops.md)) | DogBot running since 2026-12-09, reachable inside the cluster only; story 5 closes after the walkthrough |
| Ingress and TLS: fixed addresses, Traefik, cert-manager ([ADR-0018](docs/architecture/adr/0018-ingress-and-tls.md)) | In progress (story 6) |
| GitHub login in front of unreleased applications ([ADR-0019](docs/architecture/adr/0019-platform-login-with-github.md)) | Removed, unused since WuffChat went public ([ADR-0032](docs/architecture/adr/0032-remove-the-platform-login.md)) |
| Logs kept for at most 14 days ([ADR-0021](docs/architecture/adr/0021-log-retention-14-days.md)) | Accepted; applies from the next server creation (before 2026-12-23) |
| Landing pages from attentionmatters-dev/sites ([ADR-0020](docs/architecture/adr/0020-landing-pages-from-one-repository.md), [ADR-0022](docs/architecture/adr/0022-journal-on-attentionmatters-dev.md), [ADR-0023](docs/architecture/adr/0023-wuffchat-landing-page-and-app-host.md), [ADR-0024](docs/architecture/adr/0024-project-pages-under-attentionmatters-dev.md), #63) | attentionmatters.dev served with the project pages under its own paths; fruehlux.de, klarflux.de, halokline.de and wuffchat.de redirect there (ADR-0024 proposed) |
| Observability: metrics stack on the Synology ([ADR-0034](docs/architecture/adr/0034-metrics-stack-on-synology.md)) | In progress (story 8): stack as code in `monitoring/`, cluster agents in `platform/monitoring/`; running on the NAS since 2026-12-20, deploys itself daily ([ADR-0036](docs/architecture/adr/0036-monitoring-deploys-itself-on-the-nas.md)) |

## Project history

- **February 2026:** fruehlux starts as a private learning project. The foundation is built: development environment, ADR framework, Terraform state in S3 and IAM with least privilege. The decisions and the learning path from that time are kept in [`docs/architecture/adr/`](docs/architecture/adr) and the blog under [`content/posts/`](content/posts).
- **December 2026:** the project is realigned to a small platform MVP that can be finished ([ADR-0008](docs/architecture/adr/0008-mvp-scope-and-public-visibility.md), blog post [Neuausrichtung](https://attentionmatters.dev/journal/2026-12-02-neuausrichtung/)) and made public once the documentation matched what was built. The public repository starts with a single commit; the earlier work is contained in its files.

## How it is built

Claude (Anthropic's AI assistant) implements; the author works as architect: sets goal and frame for each story, approves every architecture decision and must be able to explain every part. Within that frame, stories are delivered autonomously, with CI as the binding control, and each story ends with an architecture walkthrough ([ADR-0013](docs/architecture/adr/0013-owner-as-architect-agentic-delivery.md)). The [architecture overview](docs/architecture.md) summarises each building block, the [platform contract](docs/platform-contract.md) what the platform and each application are responsible for, the [outcome KPIs](docs/outcome-kpis.md) what fruehlux itself achieves. The learning path is documented in German in the [journal on attentionmatters.dev](https://attentionmatters.dev/journal/) ([ADR-0022](docs/architecture/adr/0022-journal-on-attentionmatters-dev.md)); the posts from February 2026 stay under `content/posts/` as an archive.

## Repository layout

| Path | Content |
| --- | --- |
| `infra/aws-bootstrap/` | Terraform for the AWS foundation: state bucket, IAM, OIDC roles for CI, budget |
| `infra/hetzner/` | Terraform for the cluster: server with k3s, firewall, Tailscale key |
| `clusters/fruehlux/` | What Flux syncs: Flux itself, the platform layer, monitoring agents and the list of applications |
| `apps/` | One folder per application, with encrypted secrets |
| `platform/monitoring/` | Cluster agents that send metrics and logs to the NAS: Alloy, kube-state-metrics (ADR-0034) |
| `monitoring/` | Monitoring stack for the Synology: Prometheus, Pushgateway, blackbox exporter, Loki, Grafana (ADR-0034); Umami for web analytics (ADR-0038) |
| `docs/architecture/adr/` | Architecture decision records |
| `content/posts/` | Blog archive from February 2026 (German); newer posts are in attentionmatters-dev/sites |
| `docs/` | Roadmap, architecture overview, shared building blocks and runbooks |
| `tools/`, `tests/` | Repository checks, pinned check tools and their tests |

How work flows from an idea to a merged change is described in [CONTRIBUTING](CONTRIBUTING.md).

## Costs

The cluster runs on one Hetzner Cloud server at about 17 EUR a month (CPX22, prices of December 2026, excluding VAT); the AWS foundation costs a few cents. Tailscale is used on its free plan. Budget alarms warn at 25 EUR (Hetzner) and 5 USD (AWS).

## License

MIT, see LICENSE. The PaperMod theme under themes/ keeps its own license.
