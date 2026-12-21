---
title: "ADR-0034: Run the metrics stack on the owner's Synology, outside the cluster"
date: 2026-12-18
status: Accepted
---

# ADR-0034 – Run the metrics stack on the owner's Synology, outside the cluster

**Status:** Accepted (by the owner on 2026-12-21)  
**Date:** 2026-12-18  
**Author:** kemperfekt

---

## 1. Context

ADR-0033 (metrics platform service, renumbered from 0029) places Prometheus, Grafana and Loki inside the k3s cluster on the CPX22 and leaves a larger server as a later owner decision. Since then the owner has decided against a larger Hetzner server because of the cost (CPX32 about 35 EUR a month instead of about 19 EUR) and has upgraded the memory of his Synology NAS for this purpose (2026-12-17).

A monitoring system that runs on the infrastructure it watches fails together with it: if the server is down, the alert that says so is down too. Enterprise setups therefore keep monitoring on separate infrastructure.

Note: the number 0029 was used twice (metrics service and release candidate 1 criteria). The metrics ADR is renumbered to ADR-0033 in the same pull request.

---

## 2. Options Considered

### Option A – Keep ADR-0033: stack in the cluster
No new infrastructure, but competes for 4 GB RAM with the applications, and fails together with the cluster.

### Option B – Stack on the Synology, cluster sends data over Tailscale *(recommended)*
Prometheus, Grafana and Loki run in Synology Container Manager (Docker Compose). The cluster keeps only light agents (node-exporter, kube-state-metrics, a log shipper) and sends metrics and logs to the NAS over the existing Tailscale network (ADR-0015).
- Pro: independent of the watched infrastructure; no extra Hetzner cost; leaves the cluster's memory to the applications; same tools and interfaces as ADR-0033.
- Con: the NAS is at home: its uptime, power and internet connection now matter, and an outage of the NAS stops monitoring and the daily export. Configuration on the NAS is outside Flux unless it is kept as code in the repository and deployed by a script.

### Option C – Larger Hetzner server
Rejected by the owner (cost).

---

## 3. Decision

**Chosen option:** Option B – stack on the Synology. The owner chose it (2026-12-17/18): monitoring belongs to the platform but runs on separate hardware, so it does not fail together with what it watches, and a larger Hetzner server is too expensive.

- **Placement:** Prometheus, Grafana, Loki on the Synology; their Compose file and configuration live in this repository (`monitoring/`) and are the only source of truth. No manual configuration in the Grafana UI; dashboards and alerts are provisioned from files.
- **Collection, continuous metrics (push):** Grafana Alloy in the cluster scrapes node-exporter, kube-state-metrics and DogBot's `/metrics` inside the cluster and sends the series to Prometheus on the NAS by remote write over Tailscale; it ships logs to Loki the same way and buffers short outages of the NAS. Nothing in the cluster listens for the NAS, and a rebuilt server needs no change on the NAS. The owner chose push over pull on 2026-12-20 so that the server gets no new listening ports. A blackbox exporter on the NAS probes the public addresses from outside, as a visitor sees them: availability, response time, time to recovery. Nothing on the NAS is exposed to the internet; Grafana is reached only over Tailscale.
- **Collection, business figures (push from each application):** each application computes its own figures where they arise and pushes them to the Pushgateway on the NAS from its own workflow: fruehlux the time from change to live after each deployment, DogBot the test-set score after each evaluation, klarflux its funnel shares and sample rate after its daily run. The workflows join the tailnet as ephemeral nodes under a separate tag (`tag:metrics`) that may reach only the Pushgateway and Prometheus on the NAS, never the server. The NAS runs no job of its own and needs no access to application data. Pushed series carry the prefix `outcome_`, low-cardinality labels only, and no content, names, employers or postings. The owner chose this over a central job on the NAS on 2026-12-20, so that no personal data reaches the NAS and each application owns its figures.
- **Scope:** monitoring and evaluation are a capability of the fruehlux platform, even though they run on separate hardware. Each application defines its own KPIs, their calculation and their privacy rules in its own repository (klarflux, dogbot, later halokline); fruehlux does the same for its own KPIs (DORA with performance levels, availability, response time, utilisation, cost), in its double role as platform and product. The technical contract for delivering figures is part of `docs/platform-contract.md`. The cross-project principle and the choice of figures shown publicly are documented in kemperfekt/Attention-Matters.
- **Alerting:** Grafana alerts on the platform; a dead-man's switch outside both (for example a free heartbeat service) notices when the NAS itself stops reporting.
- **Publication:** a daily workflow in kemperfekt/sites joins the tailnet the same way, queries Prometheus for an allowlist of series (`outcome_` figures and availability) and opens a pull request with JSON figures; Hugo renders them as static SVG. The NAS holds no credential that can write to a repository (owner's choice 2026-12-20).
- **Retention:** logs 14 days (ADR-0021) also on the NAS; the privacy statement names the NAS as a storage location of access logs.

---

## 4. Consequences

**Positive:** monitoring survives a cluster failure; no added running cost; cluster memory stays with the applications; no public ingest endpoint.

**Negative / Trade-offs:** a home device becomes part of the platform; its availability and updates are the owner's responsibility. Deployment to the NAS is a script, not GitOps; drift must be checked.

**Risks:** access logs with IP addresses leave the Hetzner server for the owner's home (privacy statement must say so); the NAS needs a Tailscale node with tight ACLs so the cluster cannot reach the rest of the home network; a NAS outage silently stops the daily figures (the page shows their date). The NAS accepts metric and log writes from the cluster, so cluster figures are only as trustworthy as the cluster; the tailnet policy allows the server to reach only these two ports on the NAS. Likewise, published figures are only as trustworthy as the application workflows that push them; `tag:metrics` reaches only Prometheus and the Pushgateway on the NAS.

---

## 5. References

- ADR-0015 (server, Tailscale), ADR-0021 (logs 14 days), ADR-0033 (metrics platform service, renumbered from 0029)
