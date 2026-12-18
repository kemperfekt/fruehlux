# Roadmap

This roadmap replaces the Epic Map v2 of 2026-02-19 ([ADR-0008](architecture/adr/0008-mvp-scope-and-public-visibility.md)). Target for the MVP: end of December 2026.

Every story starts from a goal and frame set by the owner, is delivered autonomously within that frame and ends with an architecture walkthrough ([ADR-0013](architecture/adr/0013-owner-as-architect-agentic-delivery.md)).

## Done

- Development environment, ADR framework, Terraform state in S3, IAM with least privilege

## MVP

| # | Story | Outcome |
| --- | --- | --- |
| 1 | Reposition and open up | ADRs 0008–0011, README, roadmap, repository public |
| 2 | Project setup | CLAUDE.md, CONTRIBUTING, folder layout, pinned tool versions, Dependabot |
| 3 | CI with security checks | Format, validate, Checkov, Trivy; S3 state locking |
| 4 | Cluster from code | Hetzner server with k3s via Terraform, create and destroy in one command each; plan on pull request, apply after merge, with short-lived cloud credentials (OIDC); budget alarm |
| 5 | GitOps | Applications delivered from this repository |
| 6 | Ingress and TLS | Public domain with certificates |
| 7 | Applications | Placeholder service and the project blog on the cluster |
| 8 | Observability | Metrics, dashboards, logs kept for 14 days (ADR-0021), one alert; scheduled drift check |
| 9 | Runbook and incident drill | Zero-to-running and teardown documented; one drill with a deliberate fault; operations gate before the owner takes over operation (ADR-0013) |

A public demo of Klarflux may replace or join the placeholder as the final story; decided on 2026-12-14.

## Release Candidate 1

After the MVP, the platform becomes stable in two steps ([ADR-0029](architecture/adr/0029-release-candidate-1-criteria.md)): `v1.0.0-rc.1` once every release criterion is met (use, operation, security and cost), `v1.0.0` after 14 days without a blocking incident. Besides stories 8 and 9 this needs the rebuild without manual steps ([ADR-0028](architecture/adr/0028-platform-sops-key-installed-by-pipeline.md), [ADR-0030](architecture/adr/0030-platform-sops-key-sealed-with-aws-kms.md)) and a reliable trigger for image updates (ADR-0025).

## Later, not planned

- EKS variant of the cluster
- Regulatory compliance (DORA, NIS2, ISO 27001) as policy-as-code, as a separate project
- AI workloads on Kubernetes
