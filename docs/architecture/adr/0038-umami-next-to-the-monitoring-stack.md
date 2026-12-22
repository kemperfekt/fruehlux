---
title: "ADR-0038: Umami runs next to the monitoring stack"
date: 2026-12-21
status: Accepted
---

# ADR-0038 – Umami runs next to the monitoring stack

**Status:** Accepted on 2026-12-22  
**Date:** 2026-12-21  
**Author:** kemperfekt  
**Amends:** [ADR-0037](0037-web-analytics-with-umami.md) (placement, backup, path)

---

## 1. Context

ADR-0037 placed Umami and its database in the cluster and the backup in S3. The owner questioned both before anything was built: web analytics belongs to the monitoring toolchain, which runs on separate infrastructure for good reasons (ADR-0034), and a day without figures does no harm. A hosted service was also considered.

---

## 2. Options Considered

### Option A – On the separate monitoring infrastructure *(chosen)*
- Pro: the cluster stays stateless and keeps its memory; same delivery, access and care as the monitoring stack; no running cost; data stays with the owner.
- Con: for the first time, requests of arbitrary visitors reach that infrastructure, though only through our server; if it is down, visits are not counted.

### Option B – In the cluster, backup in S3 (ADR-0037)
- Pro: independent of the monitoring infrastructure.
- Con: first database in the cluster; AWS becomes a processor of visit data.

### Option C – Umami Cloud
- Pro: nothing to operate, free for one website.
- Con: a US company with subprocessors mostly in the USA. Rejected by the owner for that reason.

### Option D – A hosted service from the EU (Pirsch, Plausible, TelemetryDeck)
- Pro: nothing to operate, data in the EU.
- Con: Pirsch and Plausible cost about 6 to 9 USD a month. TelemetryDeck has a free plan, but focuses on app analytics. With any of them, visit data leaves the owner's hands.

---

## 3. Decision

**Chosen option:** Option A. The owner chose it on 2026-12-22, after weighing the risks and comparing hosted services.

- **Placement:** Umami and PostgreSQL join the Compose stack in `monitoring/` and are delivered with it (ADR-0036), hardened like the other services: pinned images, memory limits, no capabilities. Both sit in a network of their own without access to the internet, to the other services or to other data. The memory gate of ADR-0037 applies to this infrastructure: free memory is measured before the build.
- **Path:** the counting script sends to attentionmatters.dev. A small forwarder on the server passes only the counting address, limits size and rate, and sends the message over Tailscale. A second filter in front of Umami accepts nothing but the counting address, so a taken-over server reaches no other interface.
- **Dashboard:** only over Tailscale, with a login, on a separate port that the server may not reach.
- **Backup:** a daily database dump next to the stack, kept for 14 days and excluded from other backups, so that the promised deletion holds. There is no off-site copy: the loss of all figures is accepted.
- **Unchanged from ADR-0037:** our own counting script, the data collected, 90 days of retention with monthly totals, Do Not Track and Global Privacy Control, and the order: counting starts only after the privacy statement is updated.

---

## 4. Consequences

**Positive:**
- No state and no additional memory use in the cluster; no AWS credential.
- One place for metrics, logs and web analytics; if the monitoring moves, Umami moves with it.

**Negative / Trade-offs:**
- Umami and PostgreSQL must be kept current by us.
- Figures have gaps when the monitoring infrastructure is down. Pages are not affected, because the script sends in the background.
- The tailnet policy needs one more port from the server.

**Risks:**
- A vulnerability in Umami's counting address together with a container escape would reach the monitoring infrastructure. Both filters, the isolated network, missing capabilities and prompt updates reduce this; the owner accepts the remaining risk. The threat model is extended in the pull request that builds it.
- Whether counting without consent is permitted stays open as described in ADR-0037.

---

## 5. References

- [ADR-0034](0034-metrics-stack-on-synology.md), [ADR-0036](0036-monitoring-deploys-itself-on-the-nas.md), [ADR-0037](0037-web-analytics-with-umami.md)
- Umami Cloud [subprocessors](https://umami.is/subprocessors), [Pirsch](https://pirsch.io/pricing), [Plausible](https://plausible.io/#pricing), [TelemetryDeck](https://telemetrydeck.com/faq/)
