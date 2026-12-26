---
title: "ADR-0040: A daily report of totals from the web analytics"
date: 2026-12-26
status: Proposed
---

# ADR-0040 – A daily report of totals from the web analytics

**Status:** Proposed on 2026-12-26  
**Date:** 2026-12-26  
**Author:** attentionmatters-dev  
**Amends:** [ADR-0038](0038-umami-next-to-the-monitoring-stack.md) (one more port, totals leave the infrastructure)

---

## 1. Context

The owner plans content for attentionmatters.dev with ChatGPT and wants it to see the web analytics every day. ChatGPT runs at OpenAI, cannot join the tailnet and already reads the owner's private repository on GitHub. Umami's dashboard stays reachable for the owner's devices only.

---

## 2. Options Considered

### Option A – A workflow of the private repository fetches a report of totals *(chosen)*
- Pro: no stored key, because the workflow signs in to the tailnet with a short-lived identity as the key check does; only totals leave the infrastructure.
- Con: one more port in the tailnet policy; GitHub and OpenAI see totals.

### Option B – A job next to Umami writes to GitHub
- Pro: no new port.
- Con: a stored key with write access to the private repository, outside GitHub, to be renewed every year.

### Option C – Access to Umami for ChatGPT
- Pro: any question can be asked at any time.
- Con: Umami would have to be reachable from the internet, with the single records of visits behind it.

---

## 3. Decision

**Chosen option:** Option A.

- The daily maintenance writes one file of totals (`monitoring/umami/report.sql`): daily visitors, visits, page views, average time of visits with several pages, and lists of pages, entry pages, languages, sources, campaigns and contact clicks for 7 and 28 days.
- **Nothing about single visits:** no visitor code, no time of a visit, no combination of two properties. A page, source or campaign is named only from 3 in 28 days on; an average needs 3 visits.
- **Countries stay out.** ADR-0037 excludes locations; the languages of the pages answer the question well enough.
- The filter hands out this file, and nothing else, on port 3003. In the tailnet policy, `tag:metrics` may reach it.
- The private repository fetches the file, checks every name against the pages of the website or a narrow format, and writes the page that ChatGPT reads. It starts only after the privacy statement names this use.

---

## 4. Consequences

**Positive:**
- No key to store or renew; Umami itself is not opened further.

**Negative / Trade-offs:**
- Totals per day are kept on GitHub for longer than 90 days, in the history of the page. The privacy statement promised monthly totals only and is changed first.
- Two parts in two repositories have to fit together; the file carries a version number.

**Risks:**
- With few visits, a total can stand for one person. It names nobody and is not linked to other properties.
- Visitors can send invented names of pages and sources, which an AI would read. The check in the private repository keeps free text out.

---

## 5. References

- [ADR-0034](0034-metrics-stack-on-synology.md), [ADR-0037](0037-web-analytics-with-umami.md), [ADR-0038](0038-umami-next-to-the-monitoring-stack.md)
