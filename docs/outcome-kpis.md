# Outcome KPIs

fruehlux in its double role: as the platform it collects and publishes the figures of every application (ADR-0033, ADR-0034); as a product it has KPIs of its own, defined here and shown on its project page on attentionmatters.dev.

## Delivery (DORA)

Each value is also placed in the performance levels of the DORA research (levels to be checked against the current report before building).

| KPI | Definition | Source |
| --- | --- | --- |
| Deployment frequency | Merged deployment pull requests per day; since start and 30-day average | GitHub API |
| Lead time for changes | Change merged on the application's main branch to deployment pull request merged (`tools/outcome_lead_time.py`, workflow *Outcome figures*); levels from the DORA 2024 report; last deployment compared with the average, fastest | GitHub API |
| Change failure rate | Share of deployments followed within one hour by a failed availability probe or a revert | Blackbox probes, GitHub API |
| Time to restore | Duration from the first failed probe to the first successful one | Blackbox probes |

## Healthy operation

| KPI | Definition | Source |
| --- | --- | --- |
| Availability | Share of successful probes of the public addresses from outside, 30 days | Blackbox exporter on the Synology |
| Response time | Median and 95th percentile of the probes | Blackbox exporter |
| Utilisation | CPU and memory of the server, average and peak | node-exporter |
| Cost | Monthly price of the server | Terraform variables |

## Public selection (owner, 2026-12-20)

The project page shows two figures, readable without technical knowledge. fruehlux stands for reliable operation from code.

- **Availability** (headline): share of successful probes of the public addresses, last 30 days, in percent. Target at least 99 %; an outage of more than 15 minutes raises an alarm.
- **Lead time for changes:** time from change to live, last and average, with its DORA performance level as a badge.

The other values above stay internal: they serve operation and alarms, not the project page. Deployment frequency, change failure rate and time to restore depend on few events and would fluctuate strongly.
