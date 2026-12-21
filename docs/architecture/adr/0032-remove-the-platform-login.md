---
title: "ADR-0032: Remove the platform login"
date: 2026-12-18
status: Accepted
---

# ADR-0032 – Remove the platform login

**Status:** Accepted (merged by the owner on 2026-12-18)
**Date:** 2026-12-18
**Author:** kemperfekt

Supersedes [ADR-0019](0019-platform-login-with-github.md).

---

## 1. Context

ADR-0019 put a GitHub login (oauth2-proxy) in front of applications that are not released yet. Its only user was the WuffChat chat, which went public without the login (ADR-0027, 2026-12-11). Since then no route uses it. Its OAuth credentials were never stored, so the HelmRelease has failed since it was added, and the Kustomization `platform-auth` has never been `Ready`.

Since ADR-0028 the apply job fails unless every Flux Kustomization is `Ready`. The first apply with the sealed platform key (2026-12-18) was red only because of `platform-auth`. A component that is permanently red hides real failures, and an unused one costs memory, updates and attention. The owner's goal is a lightweight, robust, low-cost and highly automated platform; he decided to remove the login completely (2026-12-18).

---

## 2. Options Considered

### Option A – Store the OAuth credentials and keep the login
- Pro: ready for the next unreleased application.
- Con: about ten minutes of manual setup for a service nobody uses; one more component to update and watch.

### Option B – Suspend it in Flux
- Pro: one line, quick to turn back on.
- Con: dead code stays in the repository and in the docs; a suspended Kustomization is easy to forget.

### Option C – Remove it
- Pro: less code, no failing component, no OAuth app to maintain. It is in the Git history if ever needed.
- Con: a future application that must stay closed before release needs its own solution or a new decision.

---

## 3. Decision

**Chosen option:** C – remove the login. Chosen by the owner on 2026-12-18.

- `platform/auth/` and the Kustomization `platform-auth` are deleted; Flux prunes the namespace `auth` and everything in it.
- *Encrypt secrets* no longer handles `OAUTH_CLIENT_ID` and `OAUTH_CLIENT_SECRET`.
- The platform contract no longer offers access control before release. Until a new decision, an application that must not be public yet is not given a public route.

---

## 4. Consequences

**Positive:**
- The apply job's readiness check turns green; a red check means a real failure again.
- One HelmRelease, one namespace and one Helm chart less to update.

**Negative / Trade-offs:**
- No ready-made way to show an unreleased application to the owner only; port-forwarding over Tailscale remains for tests.

**Risks:**
- None beyond the trade-off above; the change removes a component that serves no route.

---

## 5. References

- [ADR-0019](0019-platform-login-with-github.md) – GitHub login in front of unreleased applications (superseded)
- [ADR-0027](0027-release-wuffchat-without-login.md) – WuffChat released without the login
- [ADR-0028](0028-platform-sops-key-installed-by-pipeline.md) – readiness check in the apply job
