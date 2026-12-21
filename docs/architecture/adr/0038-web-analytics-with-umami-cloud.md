---
title: "ADR-0038: Web analytics with Umami Cloud"
date: 2026-12-21
status: Proposed
---

# ADR-0038 – Web analytics with Umami Cloud

**Status:** Proposed  
**Date:** 2026-12-21  
**Author:** kemperfekt  
**Supersedes:** [ADR-0037](0037-web-analytics-with-umami.md)

---

## 1. Context

ADR-0037 decided to run Umami and its database on the platform. Before anything was built, the discussion of backup and placement showed how much a first stateful service would add: a database, backups, restores and permanent updates, for figures whose loss would do little harm. Umami is also offered as a hosted service. The goal is unchanged: page views, sources and contact clicks for attentionmatters.dev.

---

## 2. Options Considered

### Option A – Umami Cloud, reached through our own server *(recommended)*
- Pro: no database, no backup, no updates on the platform; free for one website and 100,000 events a month.
- Con: a company in the USA becomes a processor; the free plan keeps data for 6 months and covers one website.

### Option B – Self-hosted Umami (ADR-0037)
- Pro: data stays on the owner's infrastructure, retention is ours to set.
- Con: first stateful service, with the maintenance named above.

---

## 3. Decision

**Chosen option:** Option A. The owner chose it on 2026-12-21.

- **Service:** Umami Cloud, free plan, data region EU. The processing agreement of the provider, with the EU standard contractual clauses, applies with the account.
- **Script:** our own small counting script, as in ADR-0037: page address, referring domain, campaign parameters and contact clicks; no cookies, no screen size, no stored values. Browsers that send Do Not Track or Global Privacy Control are not counted.
- **Path:** the script sends to attentionmatters.dev. Our server shortens the visitor's IP address and forwards the message to Umami. The visitor's browser never contacts Umami, and the full address never leaves our server.
- **Dashboard:** at Umami, with the owner's account and a second factor if the plan offers it. No public share links.
- **Order:** counting starts only after the privacy statement is updated.

---

## 4. Consequences

**Positive:**
- The platform stays stateless; nothing to back up or restore.
- The Content-Security-Policy of the pages opens only for scripts and connections of their own domain.

**Negative / Trade-offs:**
- Visit data is processed by a third party, with subprocessors mostly in the USA. The provider states no SOC 2 or ISO 27001 certification.
- The shortened address makes the visitor count less exact.
- A second website needs the paid plan (20 USD a month as of 2026-12-21), which is a new owner decision.
- The web server gets its first outgoing connection, limited to this one purpose.

**Risks:**
- Whether counting without consent is permitted is not settled, and the transfer to a US company adds to this uncertainty. If the assessment changes, counting is switched off by a change in Git.
- The provider changes price or terms: script and path are ours, so another service, or self-hosting as in ADR-0037, can take its place. History older than 6 months is lost in any case unless it is exported.
- Anyone can send false page views; the figures are for orientation only.

---

## 5. References

- [ADR-0037](0037-web-analytics-with-umami.md), [ADR-0020](0020-landing-pages-from-one-repository.md)
- Umami Cloud: [plans](https://umami.is/pricing), [data processing agreement](https://umami.is/dpa), [subprocessors](https://umami.is/subprocessors), [security](https://umami.is/security)
