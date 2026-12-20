---
title: "ADR-0012: Share proven building blocks across projects"
date: 2026-12-02
status: Superseded by Attention-Matters ADR-0001
---

# ADR-0012 – Share proven building blocks across projects

**Status:** Superseded on 2026-12-20 by ADR-0001 of the umbrella repository Attention-Matters (private): the software factory moved there; projects keep their `docs/factory.md` lists as before.
**Date:** 2026-12-02
**Author:** kemperfekt

---

## 1. Context

The author works on more than one project in the same way: AI-assisted implementation, CI as the binding check, decisions as ADRs, no tool attribution. The most mature version of these conventions lives in Klarflux, a separate, currently private application project by the same author. fruehlux took over its first building blocks in December 2026: the commit hygiene check and the removal of tool attribution.

Copies of the same building block drift apart unnoticed, and improvements made in one project do not reach the other. A shared toolkit designed up front would cost time the MVP does not have, and would standardise conventions before they have proven themselves.

---

## 2. Options Considered

### Option A – Copy freely, no tracking
Take over what is useful, without recording it. No effort, but drift stays invisible.

### Option B – A list of shared building blocks, checked when one is touched
Record every shared building block with its origin and status, and check the list whenever a change touches one. Little effort; drift becomes visible in every pull request.

### Option C – A shared repository or template now
Extract shared building blocks into their own repository with an automated drift check. Clean, but designs before anything is proven and delays the MVP.

---

## 3. Decision

**Chosen option:** Option B – A list of shared building blocks, checked when one is touched

- A shared building block is a convention, rule, CI job or tool that is used in more than one project. Once it has proven itself in two projects, it is a candidate for a common standard.
- [`docs/factory.md`](../../factory.md) lists every shared building block with its origin, its status (same, adapted, diverging) and the reason for any deviation. The origin is recorded per building block; no single project is the reference for all of them.
- When a change touches a shared building block, the list is checked and deviations are named before building. Every pull request states whether it touches one.
- Work on shared building blocks happens as a by-product of a story that touches them anyway. Separate work needs an explicit enabler story, and only when drift between projects has become a real constraint.
- There is no shared repository, no template and no automated drift check for now. This is revisited after the MVP, once the list has been in use for a few weeks.

---

## 4. Consequences

**Positive:**
- Deviations between projects are visible and justified.
- Improvements can flow back to their origin, for example the hardened commit hygiene job.
- Almost no extra effort; the MVP keeps priority.

**Negative / Trade-offs:**
- The list is maintained by hand.
- The check depends on a rule and a line in each pull request; CI does not enforce it.

**Risks:**
- The list goes stale. The line in every pull request makes a missed update visible; an automated drift check remains an option after the MVP.

---

## 5. References

- ADR-0008 (MVP scope and public visibility)
- [`docs/factory.md`](../../factory.md)
