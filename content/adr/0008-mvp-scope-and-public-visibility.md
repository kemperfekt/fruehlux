---
title: "ADR-0008: Reposition fruehlux as a finishable platform MVP in public"
date: 2026-12-02
status: Accepted
---

# ADR-0008 – Reposition fruehlux as a finishable platform MVP in public

**Status:** Accepted
**Date:** 2026-12-02
**Author:** kemperfekt
**Supersedes:** ADR-0001, ADR-0002, Epic Map v2 (blog post of 2026-02-19)

---

## 1. Context

fruehlux was paused in February 2026 after the foundation was built: Terraform state in S3, least-privilege IAM, a devcontainer and the ADR framework. Its vision spanned five epics up to a Kubernetes platform for regulated environments, with DORA, NIS2 and ISO 27001 as policy-as-code, AI workloads and productized IaC.

The goal has changed. fruehlux is now meant to become the author's own cloud platform: built with infrastructure as code, and running the author's own applications. The author wants to bring existing projects to a sensible close instead of starting new ones.

Two earlier decisions stand in the way of that goal:

- ADR-0001 makes regulatory compliance as policy-as-code a core part of the platform. A credible mapping of DORA, NIS2 and ISO 27001 takes weeks and cannot be verified without a real audit.
- ADR-0002 keeps the repository private and the site behind Basic Auth until the learning project has reached a state significant enough to be public. That state is reached, and the blog and applications on the platform are meant to be publicly reachable.

---

## 2. Options Considered

### Option A – Keep the five-epic vision
Continue with Epic 2 to Epic 5 as planned. Strong long-term story, but no finishable state for months, and the regulatory epic dominates effort.

### Option B – Small MVP, lightweight security checks, public repository
Cut the scope to one platform that runs a real application automatically and reproducibly, with security checks as a CI gate instead of a regulatory mapping. Make the repository public once the documentation matches what is built.

### Option C – Small MVP without any policy checks
As B, but without security checks in CI. Saves about a day, but gives up a cheap and relevant safeguard for everything that runs on the platform.

---

## 3. Decision

**Chosen option:** Option B – Small MVP, lightweight security checks, public repository

The MVP is done when all of the following are true:

- CI checks every change: Terraform formatting and validation, security checks (Checkov for IaC, Trivy for container images), a plan on every pull request and an apply only after merge.
- The cluster and its network are created and destroyed from code with one command each.
- Applications are delivered by GitOps from this repository, not by hand.
- Observability basics are in place: metrics with dashboards, logs and at least one alert.
- A placeholder application and the project blog are reachable at a public URL with TLS.
- The documentation shows the architecture, a runbook from zero to running, teardown, and honest limits.

Out of scope for the MVP: high availability, multiple clusters, service mesh and AI workloads.

Regulatory compliance (DORA, NIS2, ISO 27001) as policy-as-code moves to a separate, later project. A public demo of Klarflux (a separate application project) is a candidate for the final MVP story; that is decided at the Klarflux MVP review on 2026-12-14.

The repository becomes public once README, roadmap and ADRs describe the actual state. The site is no longer hidden behind Basic Auth.

---

## 4. Consequences

**Positive:**
- A finishable scope that fits the time available, targeted for the end of December 2026.
- The repository is public early, before the platform is complete.
- Security checks in CI catch common misconfigurations at low cost.

**Negative / Trade-offs:**
- The regulatory depth that made fruehlux distinctive is postponed.
- Earlier blog posts describe the old vision; they stay as a record of the learning path.

**Risks:**
- Public visibility makes unfinished parts visible. The README must state the current state honestly.

---

## 5. References

- ADR-0001, ADR-0002 (superseded)
- ADR-0009 (platform), ADR-0010 (learning format), ADR-0011 (state locking)
- Klarflux spike 0008 on a hosted demo
