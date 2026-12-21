---
title: "ADR-0037: Web analytics with self-hosted Umami"
date: 2026-12-21
status: Superseded in part by ADR-0038
---

# ADR-0037 – Web analytics with self-hosted Umami

**Status:** Superseded in part by [ADR-0038](0038-umami-next-to-the-monitoring-stack.md) (placement, backup, path); accepted on 2026-12-21  
**Date:** 2026-12-21  
**Author:** kemperfekt

---

## 1. Context

The owner wants to see which pages of attentionmatters.dev are read, where visits come from and whether contact links are clicked. Today only the access logs exist; they are kept for 14 days and show no clicks. The capability should be reusable for further websites without a new deployment for each.

Constraints:

- The pages load nothing from other origins, run no script and set no cookies (kemperfekt/sites); the privacy statement promises the same.
- The platform holds no state so far. A database, a volume or a backup needs an owner decision (platform contract).
- One CPX22 server with 4 GB RAM; a larger server was rejected for its cost (ADR-0034).

---

## 2. Options Considered

### Option A – Umami with our own small counting script *(recommended)*
Umami and PostgreSQL run in the cluster. A script of our own sends the page address, the referring domain and contact-link clicks.
- Pro: answers all three questions; reads very little in the visitor's browser; further websites need only an entry.
- Con: first stateful service on the platform; the script is ours to maintain.

### Option B – Umami with its standard script
- Pro: same figures, less to build.
- Con: also reads screen size, browser language and local storage, which makes the case for counting without consent weaker.

### Option C – Evaluate the access logs
- Pro: no script, no new service, no database.
- Con: no contact clicks, more bots in the figures.

---

## 3. Decision

**Chosen option:** Option A. The owner chose it on 2026-12-21, together with the retention, the privacy text and the change of the script rule in kemperfekt/sites.

- **Placement:** Umami (3.5.1 or later) and PostgreSQL in their own namespace, delivered by Flux, hardened as the platform contract requires. The database accepts connections only from Umami and the backup and clean-up jobs. Umami gets no outgoing connections except to the database; its telemetry is off.
- **Memory gate:** a local test on 2026-12-21 used about 300 MB for Umami and 70 MB for PostgreSQL after 3,000 page views. Before anything is deployed, the free memory of the server is measured. If less than 1 GB would stay free (the threshold of ADR-0033), the owner decides again.
- **Public surface:** only the counting address `/api/send`, served under attentionmatters.dev itself, so the pages keep talking to their own domain only. Login, dashboard and every other interface are reachable only over Tailscale. Public share links are not used.
- **Data:** page address, referring domain, campaign parameters, click event, time, browser, operating system, device type and a visitor code. Umami derives the code from the IP address and the browser identification, and it changes daily. The IP address is not stored. The proxy overrides the location header, so no location is stored. Browsers that send Do Not Track or Global Privacy Control are not counted.
- **Retention:** single records 90 days, deleted by a daily job, because Umami has no retention setting for self-hosting that we found. Monthly totals without the visitor code are kept.
- **Backup:** daily database dump, encrypted before it leaves the cluster, stored in S3 for 14 days. The credential in the cluster may only add backups, not read or delete them. A restore is rehearsed before counting starts.
- **Order:** counting starts only after the privacy statement is updated.

---

## 4. Consequences

**Positive:**
- Page views, sources and contact clicks are visible, without cookies and without a third party.
- The Content-Security-Policy of the pages opens only for scripts and connections of their own domain.

**Negative / Trade-offs:**
- First database on the platform: updates, backups and restores become a permanent task.
- About 400 MB less memory for other applications.
- The figures are approximations: blockers, bots and missing referrers distort them, and a click is not an enquiry.
- A cent amount for S3 is expected; no additional server cost as long as the memory gate holds.

**Risks:**
- Whether counting without consent is permitted depends on the exact configuration; the guidance of the German data protection authorities gives no general approval. The decision reduces the data read in the browser but does not remove this uncertainty. If the assessment changes, counting is switched off by a change in Git.
- Vulnerabilities in Umami: updates follow the normal update path, and the small public surface limits what can be reached.
- Anyone can send false page views to a public counting address; the figures are for orientation, not for billing.
- A rebuilt server loses the data since the last backup, at most one day.

---

## 5. References

- [ADR-0017](0017-gitops-with-flux-and-sops.md), [ADR-0018](0018-ingress-and-tls.md), [ADR-0020](0020-landing-pages-from-one-repository.md), [ADR-0033](0033-metrics-platform-service-and-outcome-figures.md), [ADR-0034](0034-metrics-stack-on-synology.md)
- [Platform contract](../../platform-contract.md), row *State*
- [Umami](https://github.com/umami-software/umami)
- [Guidance of the German data protection conference on digital services](https://datenschutzkonferenz-online.de/media/oh/OH_Digitale_Dienste.pdf) (German)
