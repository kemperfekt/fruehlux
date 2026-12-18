# Outcome KPIs

fruehlux in its double role: as the platform it collects and publishes the figures of every application (ADR-0033, ADR-0034); as a product it has KPIs of its own, defined here and shown on its project page on attentionmatters.dev.

## Delivery (DORA)

Each value is also placed in the performance levels of the DORA research (levels to be checked against the current report before building).

| KPI | Definition | Source |
| --- | --- | --- |
| Deployment frequency | Merged deployment pull requests per day; since start and 30-day average | GitHub API |
| Lead time for changes | Image published to deployment merged; last deployment compared with the average, fastest | GitHub API |
| Change failure rate | Share of deployments followed within one hour by a failed availability probe or a revert | Blackbox probes, GitHub API |
| Time to restore | Duration from the first failed probe to the first successful one | Blackbox probes |

## Healthy operation

| KPI | Definition | Source |
| --- | --- | --- |
| Availability | Share of successful probes of the public addresses from outside, 30 days | Blackbox exporter on the Synology |
| Response time | Median and 95th percentile of the probes | Blackbox exporter |
| Utilisation | CPU and memory of the server, average and peak | node-exporter |
| Cost | Monthly price of the server | Terraform variables |

Each page shows tiles (since start, current average, best value) and one or more trends.
