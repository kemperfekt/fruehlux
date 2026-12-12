---
title: "ADR-0029: Release Candidate 1 and the criteria for a stable platform"
date: 2026-12-12
status: Proposed
---

# ADR-0029 – Release Candidate 1 and the criteria for a stable platform

**Status:** Proposed
**Date:** 2026-12-12
**Author:** kemperfekt

---

## 1. Context

The MVP of ADR-0008 is defined by nine stories ([roadmap](../../docs/roadmap.md)). Stories 1 to 6 are done, story 7 is effectively done (landing pages and WuffChat run on the cluster instead of a placeholder), stories 8 (observability) and 9 (runbook and incident drill) are open. The applications are therefore further along than the operation of the platform.

The owner wants a first stable state that goes beyond the MVP (2026-12-12): the platform can be used for its purpose without restriction, runs without manual care, and disturbances are handled until the intended state is restored. That state needs a name, checkable criteria and a release step, so that "stable" is not a matter of perception.

Common practice in the software lifecycle:

- **MVP:** the smallest version that proves the idea; known gaps are accepted.
- **Alpha / beta:** features still change; used by the builder or a few testers.
- **Release candidate (RC):** feature freeze. The candidate is believed to be releasable; only fixes are allowed. It becomes the release if no blocking defect appears during a test or soak period; otherwise the next candidate (RC2) follows.
- **General availability (GA, 1.0):** the stable release, supported in production.

For operations, many organisations hold a *production readiness review* before go-live: a checklist of monitoring, alerting, runbooks, recovery, security and capacity, signed off by the people who will operate the service (for example Google's SRE practice).

---

## 2. Options Considered

### Option A – Call the current state stable

- Pro: no further work.
- Con: no alert, no drill, manual rebuild steps; quality goals Q2 and Q4 (`docs/quality.md`) are not met. The failure of 2026-12-11 was noticed in a browser.

### Option B – RC1 with release criteria and a soak period, then 1.0

The criteria below must all be met; then `v1.0.0-rc.1` is tagged. If 14 days pass without a blocking incident, the same state is tagged `v1.0.0`. A blocking incident leads to a fix and `rc.2`.

- Pro: "stable" is checkable; matches common practice; the soak period shows the platform runs without care.
- Con: more work before the label, about stories 8 and 9 plus the automation of ADR-0028.

### Option C – Full enterprise baseline before 1.0

Like B, plus signed images and admission control, an immutable server image and a second environment (stages 2 and 3 of the automation assessment).

- Pro: higher assurance.
- Con: about four more days and more memory on a 4 GB node; the owner chose stage 1 for now (2026-12-12).

---

## 3. Decision

**Chosen option:** B – RC1 with release criteria and a soak period.

Scope is the platform: what fruehlux promises to the applications on it. Each application decides its own release (WuffChat in its repository); RC1 only requires that the applications on the platform are reachable and recoverable.

### Release criteria for RC1

**Use**

- U1: every host in `docs/runbooks/ingress.md` answers over HTTPS with a valid certificate; redirects work.
- U2: a new application version reaches the cluster within 30 minutes of its image without a manual step, even if a scheduled GitHub run is skipped (ADR-0025).

**Operation**

- O1: a rebuild from `main` is *Destroy cluster* plus *Terraform*, without values copied by hand, and the apply job fails unless all Flux Kustomizations are `Ready` (ADR-0028; quality goal Q2).
- O2: the owner learns of an outage within 15 minutes on the phone: node down, a site down from outside, Flux failing, a certificate expiring within 14 days (Q4, story 8).
- O3: metrics and logs of the last 14 days can be viewed (story 8, ADR-0021); a nightly drift check reports differences between code and cloud.
- O4: service level objective: 99 % monthly availability per public host, measured from outside. A single server cannot promise more; the target is about 7 hours of downtime a month, including rebuilds.
- O5: recovery: the platform is stateless; a rebuild from zero restores every host within 60 minutes (recovery time objective). There is no data to lose (no recovery point objective).
- O6: runbooks cover every alert of O2 with symptom, cause and remedy; one drill with a deliberate fault has been run and recorded (story 9).
- O7: security updates of the operating system install automatically; updating k3s is described.

**Security and cost**

- S1: quality goals Q1 and Q3 are met (no open high or critical finding without an accepted exception; costs below the limits).
- S2: application pods cannot reach the Hetzner metadata service and run under the Kubernetes Pod Security Standard *restricted* or a documented exception.
- S3: rotating the SOPS key and every secret value is described and has been done once.

### Release step

- When all criteria are met, a pull request ticks them off in `docs/release-1.0.md` with evidence (links to runs, drill record). The owner's merge is the sign-off; then `v1.0.0-rc.1` is tagged.
- From then on only fixes merge into `main` for 14 days; application version bumps continue. A blocking incident (an RC1 criterion broken) leads to a fix and `rc.2` with a new 14-day period.
- After 14 days without a blocking incident, `v1.0.0` is tagged.

---

## 4. Consequences

**Positive:**
- "Stable" becomes checkable and has a date; quality goals Q2 and Q4 get closed.
- The roadmap gets a clear end: MVP stories 8 and 9 plus ADR-0028 lead to RC1.

**Negative / Trade-offs:**
- The 14-day freeze delays new platform features.
- 99 % availability is an honest target for one server, but low by enterprise standards; a higher target needs a second node or a managed cluster.

**Risks:**
- Criteria can be ticked formally without real evidence: each needs a link to a run, an alert or a record.
- The soak period can be interrupted by events outside the platform (Hetzner, GitHub, Let's Encrypt); such incidents count as blocking only if the platform did not recover by itself or with the runbook.

---

## 5. References

- [ADR-0008](0008-mvp-scope-and-public-visibility.md) – MVP scope
- [ADR-0013](0013-owner-as-architect-agentic-delivery.md) – operations gate before the owner takes over operation
- [ADR-0028](0028-platform-sops-key-installed-by-pipeline.md) – rebuild without manual key steps
- [Quality goals](../../docs/quality.md)
- [Google SRE: Production readiness review](https://sre.google/sre-book/evolving-sre-engagement-model/)
