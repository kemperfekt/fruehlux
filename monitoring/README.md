# Monitoring on the Synology

Prometheus, Pushgateway, blackbox exporter, Loki and Grafana for the fruehlux platform, and Umami for web analytics, run with Docker Compose on the owner's Synology ([ADR-0034](../docs/architecture/adr/0034-metrics-stack-on-synology.md), [ADR-0038](../docs/architecture/adr/0038-umami-next-to-the-monitoring-stack.md)). The files in this folder are the only source of truth; nothing is configured in the Grafana UI.

| Path | Content |
| --- | --- |
| `compose.yaml` | Services, pinned images, limits, hardening |
| `deploy.sh` | Deployment on the NAS: download, `.env` on first run, start, health check; `--unattended` for the daily task with rollback (ADR-0036) |
| `deploy-env.sh` | Part of `deploy.sh`: bind address and secrets in `.env` |
| `example.env` | Template for the git-ignored `.env` on the NAS |
| `prometheus/prometheus.yml` | Scrape jobs on the NAS; the cluster's series arrive by remote write |
| `blackbox/blackbox.yml` | Probe modules for the public addresses and WuffChat's AI notice |
| `loki/loki.yaml` | Log storage, deleted after 14 days (ADR-0021) |
| `umami/` | Umami: filter in front of it, set-up, monthly totals, deletion, dump and daily report |
| `grafana/provisioning/`, `grafana/dashboards/` | Data sources, dashboards, alert rules and their delivery to Pushover |

## Design rules

- Images pinned by tag and digest; Dependabot proposes updates.
- Every container has a memory limit and a CPU weight (the Synology kernel refuses hard CPU limits), restarts unless stopped, a read-only root file system, no capabilities and no Docker socket.
- Only Grafana, Prometheus (remote write from the cluster), Loki (log push from the cluster) and the Pushgateway publish a port, and Umami only through its filter, on `BIND_ADDRESS` (`127.0.0.1` on the Synology, reached through Tailscale). Data stays in named Docker volumes.
- Pushed figures carry the prefix `outcome_`, low-cardinality labels only, never content or names (platform contract). Exception: the expiry dates of keys, `key_`, pushed by attentionmatters-dev/Attention-Matters with the key's display name as label, never a value.
- Applications push their figures from their own workflows (ADR-0034). A workflow joins the tailnet as an ephemeral node under `tag:metrics`, which reaches only ports 9090, 9091 and 3003 (report of the web analytics) on the NAS. Set-up per repository: in Tailscale, a trust credential (OpenID Connect, issuer `https://token.actions.githubusercontent.com`, subject of the repository's `main` branch with `*` in place of the account name, custom claim `repository_id` with the repository's ID, scope *Auth keys: write*, tag `tag:metrics` only); its client ID in the repository variable `TAILSCALE_METRICS_CLIENT_ID`, the NAS's tailnet address in `NAS_TAILNET_ADDRESS`. fruehlux's own figures come from the workflow *Outcome figures*.

## Deploy on the NAS

Over SSH as the administrator, the first time:

```
curl -fsSL https://codeload.github.com/attentionmatters-dev/fruehlux/tar.gz/main | tar -xz -C /tmp fruehlux-main/monitoring && sudo bash /tmp/fruehlux-main/monitoring/deploy.sh
```

Every later deployment uses the copy on the NAS:

```
sudo bash /volume1/docker/fruehlux-monitoring/current/deploy.sh
```

The script takes `monitoring/` from the latest commit on `main`, keeps the previous version in `previous/`, writes `.env` once (bind address, Grafana password asked once, at least 16 characters, no spaces, quotes, backslashes, `$`, `#` or backticks; the Pushover user key, app token and healthchecks.io ping URL and the Umami admin password from 1Password, asked once each; Umami's other secrets are generated on the first installation; if one is lost later, the script stops, because the existing database only opens with the old value), starts the stack and checks Prometheus, Pushgateway, blackbox exporter, Grafana, Loki and Umami. The bind address is the Tailscale address if it is on a network interface, otherwise `127.0.0.1`: Tailscale on Synology runs in userspace networking mode by default, has no interface and forwards tailnet connections to `127.0.0.1`, which also keeps the ports closed to the home network. Before every update the script dumps Umami's database; if that fails, it stops before any change (`--skip-umami-backup` overrides this in a run by hand). `DEPLOYED` records the commit of the latest change to `monitoring/` and the time. Loki started on 2026-12-20, after the privacy statement named the NAS as a storage location of access logs (ADR-0034); `--with-loki` is still accepted and changes nothing.

### Daily deployment (ADR-0036)

A scheduled task in DSM runs the copy on the NAS every day at 09:00 (noisy jobs on the NAS run only between 09:00 and 22:00; Hyper Backup starts at 10:00):

```
bash /volume1/docker/fruehlux-monitoring/current/deploy.sh --unattended
```

It deploys only if the latest commit that changed `monitoring/` on `main` differs from `DEPLOYED`, and it never asks: without `.env` or a secret in it, it stops before any change. If a service does not answer after the start, it moves the new version to `failed/`, restores `previous/` and starts that again. The data in the volumes is not rolled back; only Umami is saved before the update, see [Restore Umami after a failed update](#restore-umami-after-a-failed-update). Losing metrics and logs in such a case is accepted (owner's decision, 2026-12-25). Every run pushes `fruehlux_monitoring_deploy_success` and `fruehlux_monitoring_deploy_timestamp_seconds` to the Pushgateway (job `monitoring_deploy`). A change merged after 09:00 arrives the next day; an urgent one is deployed by hand as above.

Set up once, as the administrator in DSM:

- Control Panel
- Task Scheduler
- Create, Scheduled Task, User-defined script
- General: task name `fruehlux monitoring deploy`, user `root`
- Schedule: daily, first run 09:00
- Task Settings: the command above; notification by e-mail only on abnormal termination, if wanted

## Alerts

Grafana evaluates the rules in `grafana/provisioning/alerting/rules.yaml` (platform), `applications.yaml` (the applications' figures and probes) and `keys.yaml` (expiring keys) every minute and sends firing and resolved alerts to the owner's phone through Pushover (owner's choice 2026-12-20):

| Rule | Fires when |
| --- | --- |
| Website not reachable | a public address has not answered for 5 minutes, or the probes deliver no results at all |
| Certificate expires soon | a certificate is valid for less than 14 days, so its renewal failed |
| No data from the cluster | no server metrics have arrived for 10 minutes |
| Server memory low | less than 10 % memory is available for 10 minutes |
| Server disk filling up | less than 15 % of the root disk is free for 30 minutes |
| Container keeps restarting | a container restarted more than 3 times in 15 minutes |
| Monitoring deploy failed | the daily deployment rolled back because a service did not answer |
| Monitoring deploy not running | the daily deployment has not reported for more than 26 hours, or its data has been missing entirely for an hour |
| Key expires soon | a key or token expires in less than 14 days, or has expired; repeated every three days |
| Key expiry check not running | the daily check has not reported for more than 50 hours, or its data has been missing entirely for an hour |
| WuffChat AI notice missing | the chat page has not stated "Balu ist eine KI" for 30 minutes (probe once a minute, EU AI Act Art. 50) |
| WuffChat evaluation below target | the weekly evaluation pushed a quality below 85 % or a failed check (role, risky advice) |
| WuffChat evaluation overdue | the weekly evaluation has not reported for more than eight days, or its data has been missing entirely for an hour |
| Klarflux daily run missing | the daily run has not pushed its figures for more than 26 hours (failed or not started), or they have been missing entirely for an hour |
| Web analytics clean-up overdue | deletion after 90 days and the dump have not succeeded for more than 26 hours, or their data has been missing entirely for an hour |
| Klarflux sorted out too many wrongly | the latest weekly sample found more than 1 in 20 postings sorted out wrongly (klarflux quality goal Q6) |

An outage of the NAS itself silences every rule. The dead man's switch covers that (ADR-0034): the rule *Heartbeat* fires as long as Prometheus and Grafana work and pings a check on healthchecks.io every five minutes; if the pings stop for ten minutes, healthchecks.io alerts through Pushover.

## Web analytics (ADR-0038)

- **Ports:** 3001 takes page views from the server and passes nothing but `POST /api/send`; 3002 is the dashboard, only for the owner's devices; 3003 hands out the daily report, only for CI runs under `tag:metrics`. The tailnet policy must not give the server ports 3002 or 3003, nor CI runs port 3002.
- **Networks:** Umami and its database have no route to the internet or to the other services. The maintenance container also reaches the Pushgateway.
- **Account:** `admin`. The set-up replaces Umami's default password with the one from `.env` before the filter starts; a password changed in Umami later stays.
- **Websites:** listed in `umami/setup.sql`. A further website is one more row there.
- **Retention:** every day at 10:30 UTC, `umami/retention.sql` writes monthly totals (visits, pages, sources, campaigns, events) to the table `totals.monthly` and deletes single records after 90 days. A dump, daily and before every update, is kept for 14 days in the volume `umami-backups`. Keep Docker's volumes out of other backups, or the promised deletion does not hold.
- **Report (ADR-0040):** after the deletion, `umami/report.sql` writes totals of the last 28 days to `report.json`, up to and including yesterday. Attention-Matters fetches it from port 3003. If writing fails, the old file stays and the reader notices the old date; the deletion alert is not affected.

Read the monthly totals, or restore a dump into an empty database (`<date>` as in the file name):

```
sudo docker exec fruehlux-monitoring-umami-db-1 psql -U umami -c 'SELECT * FROM totals.monthly ORDER BY month, kind, total DESC'
sudo docker exec fruehlux-monitoring-umami-maintenance-1 sh -c 'createdb restored && pg_restore -d restored --exit-on-error /var/lib/postgresql/data/umami-<date>.dump'
```

### Restore Umami after a failed update

Only needed if Umami does not work after a rollback, because the failed version had already changed the database. This replaces the whole database with the dump; visits counted since then are lost.

```
cd /volume1/docker/fruehlux-monitoring/current
dc() { sudo docker compose --env-file ../.env "$@"; }   # or docker-compose
tool() { dc run --rm --no-deps -T --entrypoint sh umami-maintenance -euc "$1"; }
tool 'ls -l /var/lib/postgresql/data'
dc stop umami-filter umami-maintenance umami
tool 'f=/var/lib/postgresql/data/<file>; pg_restore --list "$f" >/dev/null; dropdb --force umami; createdb umami; pg_restore -d umami --exit-on-error "$f"'
dc up -d umami-filter
```

## Try it locally

```
cp example.env .env   # set GRAFANA_ADMIN_PASSWORD and the UMAMI_ values, any 30 characters for the Pushover keys and any URL for the ping
docker compose up -d
```

Grafana then answers on http://127.0.0.1:3000. `docker compose down -v` removes the stack and its data.

## Status

Story 8: the stack runs on the NAS since 2026-12-20 and receives the cluster's metrics and logs; the tailnet policy lets the server reach the NAS on ports 9090 and 3100 only. Alert rules deliver to Pushover, the dead man's switch runs on healthchecks.io. Since ADR-0036 the NAS deploys new versions itself every day at 09:00. fruehlux, WuffChat and klarflux push their business figures under `tag:metrics`, and a daily workflow in sites publishes them (ADR-0034).
