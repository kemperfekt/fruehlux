---
title: "ADR-0033: Metrics platform service and published outcome figures"
date: 2026-12-11
status: Superseded in part by ADR-0034
---

# ADR-0033 – Metrics platform service and published outcome figures

**Status:** Superseded in part by ADR-0034 (placement on the owner's Synology, ingest over Tailscale). Renumbered from 0029, which was used twice.  
**Date:** 2026-12-11
**Author:** kemperfekt

---

## 1. Context

The project pages on attentionmatters.dev should show what each project achieves, updated daily: platform KPIs for fruehlux, a funnel and a weekly trend for klarflux, and comparable figures for WuffChat and halokline. The owner wants this built as a platform service that every application uses, in the way an enterprise platform would do it, not as one export script per project.

Story 8 of the roadmap (observability: metrics, dashboards, logs kept for 14 days, one alert) has not started yet. This decision is its metrics part plus the publication of a curated subset.

Constraints:

- **Small cluster.** One CPX22 server (2 vCPU, 4 GB RAM, ADR-0015) already runs k3s, Flux, Traefik, cert-manager, the login proxy, DogBot and the landing pages. The free memory has not been measured yet; a larger server type needs an owner decision.
- **Not every source runs in the cluster.** klarflux runs as a daily GitHub Actions job and keeps its data in the candidate's Google sheet; halokline runs experiments on a local Mac; delivery figures of fruehlux live in GitHub.
- **The website stays static.** The CSP of the sites image allows no scripts and no external requests (ADR-0020). Charts must be rendered at build time as SVG; a live Grafana embed is ruled out.
- **No personal data and no content.** Published figures are aggregates only: no employers, postings, chat texts or IP addresses (klarflux P8, ADR-0011 there; WuffChat privacy texts).
- **State lives in Git.** What reaches the website should be reviewable in a repository.

### Criteria

1. **Enterprise relevance and learning value** (ADR-0000, ADR-0009): the owner learns tools and patterns that are common in enterprise platforms and transfer to EKS or a managed cloud.
2. **Fits the cluster** (ADR-0015: 4 GB RAM, "a lightweight stack is needed, or a larger type later").
3. **Running costs and operating effort.**
4. **Privacy and attack surface.**

### Relation to existing ADRs

| ADR | Relation | Effect of this decision |
| --- | --- | --- |
| ADR-0008 MVP scope | Requires metrics with dashboards, logs and one alert | Fulfils its metrics part; publication on the website is an addition outside the MVP and must not delay it |
| ADR-0009 k3s on Hetzner | Skills should transfer to EKS | Prometheus, OTLP, PromQL and Grafana are the same on EKS and in managed form (Amazon Managed Prometheus and Grafana, Azure Managed Grafana) |
| ADR-0015 Server | 4 GB RAM, lightweight stack or larger type | Main tension: Option A likely breaks it, Option B must be measured, Option C avoids it |
| ADR-0016 Quality baseline | Quality goals may be checked by "monitoring" | Gives that check a home, e.g. cost per conversation for DogBot, the daily run for klarflux |
| ADR-0017 GitOps, no cluster access from CI | Kubeconfig stays on the server | Unchanged: jobs outside push over HTTPS to an ingest address, not via kubectl. New: the cluster holds a GitHub credential (bot app key, SOPS-encrypted) to open the data pull request in sites |
| ADR-0018 Ingress and TLS | Public hosts through Traefik | One new public host for OTLP ingest; new attack surface |
| ADR-0019 Platform login | Unreleased tools behind GitHub login | Grafana sits behind it |
| ADR-0020 Landing pages, strict CSP | No scripts, no external requests | Kept: figures are rendered at build time; no Grafana embed |
| ADR-0021 Log retention 14 days | Loki in story 8 keeps 14 days | Kept for logs; metrics hold no personal data, so longer retention for `outcome_` series is allowed |
| ADR-0005 Learning gate | Prep-learning per story | Story 8 gets its prep-learning session on Prometheus, PromQL and Grafana before building |
| ADR-0012 Shared building blocks | Conventions used by several projects are listed | The metrics contract (`outcome_` prefix, label rules) becomes a shared building block in `docs/factory.md` |
| klarflux ADR-0017 (Google access) | The run reads only the alert buffer and writes the sheet | New outbound flow from the run: counts only; needs a decision in klarflux too |

No accepted ADR is contradicted; ADR-0015 is the one that may have to be superseded if the stack does not fit.

---

## 2. Options Considered

### Option A – Full kube-prometheus-stack plus Loki
Prometheus Operator, Prometheus, Alertmanager, Grafana, node-exporter, kube-state-metrics and Loki via the community Helm charts.
- Pro: the de facto enterprise standard; most documentation and examples.
- Con: about 1.5 to 2 GB of memory with defaults; likely needs a larger server and raises running costs. Many components to keep current.

### Option B – Same standards, trimmed to the cluster *(recommended)*
Prometheus (version 3, with its built-in OTLP receiver) without the operator, Grafana, kube-state-metrics, node-exporter, and Loki in single-binary mode for the 14-day logs (ADR-0021). Short retention for raw metrics, long retention only for a handful of daily outcome series.
- Pro: high enterprise relevance like Option A, and each part is visible instead of hidden behind an operator; the same interfaces as Option A (Prometheus exposition format, OTLP, PromQL, Grafana), so moving to Option A later is a configuration change, not a rewrite. Estimated 0.6 to 1 GB of memory; to be measured before building.
- Con: fewer ready-made dashboards and alerts than the full stack; more of the configuration is our own.

### Option C – Managed service (Grafana Cloud free tier)
Applications and jobs push to Grafana Cloud; the cluster runs only a collector.
- Pro: almost no cluster load; nothing to operate.
- Con: an external processor (new data flow, data processing agreement); retention and series limits of the free tier; teaches less about running a platform, which is a goal of fruehlux.

### Option D – No metrics stack; one export script per project
Each source repository writes its figures as JSON for the website.
- Pro: cheapest, fastest.
- Con: not a platform service; no internal dashboards or alerts; story 8 would still need a stack.

---

## 3. Decision

**Chosen option:** Option B – Same standards, trimmed to the cluster

The owner chose it on 2026-12-11: enterprise-relevant tools (Prometheus, Grafana, Loki) without the full stack and without a managed service. Option A fails criterion 2 on the current server; Option C fails criterion 1 and adds an external processor; Option D is not a platform service.

### Stack and sizing
- Prometheus 3 (single instance, no operator), kube-state-metrics, node-exporter, Grafana, Loki in single-binary mode; delivered by Flux from `platform/`, with memory requests and limits on every component.
- Before building, the memory in use on the server is measured. The stack stays on the CPX22 if at least 1 GB stays free with the stack running; otherwise the owner decides between a larger server (supersedes the cost guard of ADR-0015) and leaving out components.
- Retention: metrics 30 days (one global setting in Prometheus), logs 14 days (ADR-0021). Prometheus is not the long-term store for outcome figures: the export job appends each day's values to the JSON files in kemperfekt/sites, so their Git history holds the trend. The graphs therefore start short and grow day by day; a source may deliver its own history once, as a file in the same format.

### Metrics contract for applications
- Every application emits metrics in Prometheus or OTLP format. Long-running services in the cluster expose `/metrics` and are scraped. Jobs outside the cluster (klarflux in GitHub Actions, halokline experiments) push via OTLP to one ingest address behind Traefik with a per-source token.
- Business figures use the prefix `outcome_` and carry only low-cardinality labels (`project`, `stage`, `kind`); no label may hold content, names or identifiers of people, employers or postings. The source repository decides and tests what it emits.

### Figures per project (first set)
| Project | Figures | Source |
| --- | --- | --- |
| fruehlux | deployments per day, lead time from image to live, changes by pull request vs. by hand, availability of the public hosts, monthly cost | Flux and Traefik metrics, GitHub API job, cost as a fixed value from Terraform |
| WuffChat | conversations per day, share ending in the trial limit, model cost per conversation, availability | DogBot `/metrics` |
| klarflux | funnel found → fits → shortlist → apply decision → applied → interview → offer, weekly trend, AI cost | daily run pushes counts after writing the sheet |
| halokline | to be defined once the first experiment exists (e.g. experiments run, models evaluated) | push from experiment runs |

### Publication
A daily CronJob in the cluster (`outcome-export`) queries Prometheus for an allowlist of series and writes one JSON file per project. The fruehlux-bot app opens a pull request with these files in kemperfekt/sites that merges automatically when its checks are green, as image updates already do (ADR-0017). Hugo renders the tiles, funnel and trend as inline SVG from `data/outcome/`; the existing image and deployment pipeline does the rest. Git history of the JSON files is the long-term record of the published figures.

Grafana is internal only, reachable through the platform login (ADR-0019).

---

## 4. Consequences

**Positive:**
- One way for every application to report figures; new projects only emit metrics.
- Internal dashboards and the alert of story 8 come from the same stack.
- The website stays static and script-free; published figures are reviewable in Git.

**Negative / Trade-offs:**
- More components to run and update on a small server.
- Two bot pull requests a day (sites data, then the image deploy).
- DogBot and klarflux each need a change to emit metrics; klarflux's run gains a network push.

**Risks:**
- Memory pressure on the server; mitigated by measuring first and setting limits. If it does not fit, the owner decides between a larger server and dropping Loki.
- The OTLP ingest address is a new public endpoint (attack surface); token per source, rate limit, accepts only `outcome_` series.
- A bug in an emitting job could leak content into a label; mitigated by the allowlist in the export job and a check in each source's tests.
- A missed daily run shows stale figures; the page shows the date of the figures.

---

## 5. References

- ADR-0015 (server), ADR-0017 (GitOps), ADR-0019 (platform login), ADR-0020 (landing pages), ADR-0021 (log retention)
- Roadmap story 8 (observability)
- Prometheus OTLP receiver: https://prometheus.io/docs/guides/opentelemetry/
