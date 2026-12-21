---
title: "ADR-0036: The NAS deploys the monitoring stack itself"
date: 2026-12-21
status: Proposed
---

# ADR-0036 – The NAS deploys the monitoring stack itself

**Status:** Proposed  
**Date:** 2026-12-21  
**Author:** kemperfekt  
**Amends:** [ADR-0034](0034-metrics-stack-on-synology.md) (deployment of the stack)

---

## 1. Context

Since ADR-0034 the monitoring stack runs on the owner's Synology NAS. The cluster is delivered by Flux; the NAS is not part of the cluster and has so far been deployed by hand: after every merge that touches `monitoring/`, the owner runs `deploy.sh` over SSH. This step is easy to forget, so the NAS can lag behind `main` without anyone noticing (backlog [#147](https://github.com/kemperfekt/fruehlux/issues/147)). The owner wants the NAS to follow `main` without a manual step. Noisy jobs on the NAS run only between 09:00 and 22:00 (owner's rule); Hyper Backup starts at 10:00.

---

## 2. Options Considered

### Option A – The NAS pulls *(recommended)*
A scheduled task on the NAS checks `main` once a day and deploys when `monitoring/` has changed. No inbound access to the NAS, no credential at GitHub.

### Option B – GitHub Actions pushes over SSH
A workflow deploys over SSH after the merge. Fast, but CI would need a key and network access to a shell on the NAS, which widens its attack surface considerably.

### Option C – Manual, with a reminder
A daily check compares `DEPLOYED` with `main` and sends a reminder. Safest, but the manual step stays.

---

## 3. Decision

**Chosen option:** Option A – the NAS deploys the monitoring stack itself.

A scheduled task in DSM runs every day at 09:00 as root and starts `deploy.sh --unattended` from the currently deployed version. The script deploys only if the latest change to `monitoring/` on `main` differs from the commit in `DEPLOYED`. In unattended mode it never asks: if a secret is missing in `.env`, it stops without change. After the start it checks every service; if one does not answer, it restores `previous/`, starts it again and records the failed deploy in the Pushgateway, where an alert picks it up. A manual run over SSH stays possible.

---

## 4. Consequences

**Positive:**
- No manual step after a merge; the NAS needs no inbound access and GitHub no credential for it.
- A failed deploy rolls back by itself and alerts; if the NAS stops entirely, the dead man's switch alerts.
- The drift check (#147) is covered by this.

**Negative / Trade-offs:**
- Whatever reaches `monitoring/` on `main` runs on the NAS the next day at 09:00 without a human step; the protection is the pull request with green checks on `main`.
- A change merged after 09:00 reaches the NAS only the next day; an urgent change is deployed by hand.

**Risks:**
- The task stops running (DSM update, script error before the first record): every run records its time in the Pushgateway, and an alert fires when no run has reported for 26 hours.

---

## 5. References

- [ADR-0034](0034-metrics-stack-on-synology.md) (metrics stack on the Synology)
- [`monitoring/deploy.sh`](../../../monitoring/deploy.sh), [`monitoring/README.md`](../../../monitoring/README.md)
