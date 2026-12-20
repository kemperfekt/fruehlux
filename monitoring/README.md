# Monitoring on the Synology

Prometheus, Pushgateway, blackbox exporter, Loki and Grafana for the fruehlux platform, run with Docker Compose on the owner's Synology ([ADR-0034](../docs/architecture/adr/0034-metrics-stack-on-synology.md)). The files in this folder are the only source of truth; nothing is configured in the Grafana UI.

| Path | Content |
| --- | --- |
| `compose.yaml` | Services, pinned images, limits, hardening |
| `example.env` | Template for the git-ignored `.env` on the NAS |
| `prometheus/prometheus.yml` | Scrape jobs on the NAS; the cluster's series arrive by remote write |
| `blackbox/blackbox.yml` | Probe modules for the public addresses |
| `loki/loki.yaml` | Log storage, deleted after 14 days (ADR-0021) |
| `grafana/provisioning/`, `grafana/dashboards/` | Data sources and dashboards |

## Design rules

- Images pinned by tag and digest; Dependabot proposes updates.
- Every container has a memory and CPU limit, restarts unless stopped, a read-only root file system, no capabilities and no Docker socket.
- Only Grafana, Prometheus (remote write from the cluster), Loki (log push from the cluster) and the Pushgateway publish a port, on `BIND_ADDRESS` (default `127.0.0.1`). Data stays in named Docker volumes.
- Pushed figures carry the prefix `outcome_`, low-cardinality labels only, never content or names (platform contract).

## Try it locally

```
cp example.env .env   # set GRAFANA_ADMIN_PASSWORD
docker compose up -d
```

Grafana then answers on http://127.0.0.1:3000. `docker compose down -v` removes the stack and its data.

## Status

Steps 1 and 2 of story 8: the stack as code and the cluster agents (`platform/monitoring/`), tested locally. The agents send to the NAS once it runs the stack and the tailnet policy allows the server to reach it. Next: tailnet policy, deployment on the NAS, the daily job and alerting.
