---
title: "ADR-0021: Keep logs for at most 14 days"
date: 2026-12-10
status: Proposed
---

# ADR-0021 – Keep logs for at most 14 days

**Status:** Proposed
**Date:** 2026-12-10
**Author:** kemperfekt

---

## 1. Context

The privacy statements of the sites on this platform promise that logs are kept for at most 14 days. Since story 6 the platform is reachable from the internet, and Traefik writes an access log with the real client address of every request (ADR-0018), so the logs now hold personal data.

Today nothing enforces the promise. On the server, logs arise in four places, and none of them is limited by age:

| Log | Where | Limit today |
| --- | --- | --- |
| Container logs (Traefik access log, applications, Flux, cert-manager, oauth2-proxy) | `/var/log/pods/` | The kubelet rotates by size only (10 MB, 5 files); a quiet container keeps lines for months |
| System journal (k3s, Tailscale, SSH, kernel) | `/var/log/journal/` | By size only (up to 10 % of the disk) |
| Text logs of the system (`syslog`, `auth.log`, `dpkg.log`, …) | `/var/log/` | logrotate: weekly with 4 files, some monthly with 12 |
| containerd's own log from k3s | `/var/lib/rancher/k3s/agent/containerd/containerd.log` | None |

Central logging with Loki follows in story 8 and adds a fifth place. Constraints: no manual changes to the server (hard rule 2); cloud-init runs only when the server is created (ADR-0015).

---

## 2. Options Considered

### Option A – Limits on the server, set by cloud-init
cloud-init configures journald (one file per day, deleted after 13 days), sets logrotate to daily with 13 old files, and installs a daily systemd timer that deletes rotated container logs and the lines of current container logs older than 14 days. Story 8 sets Loki's retention to 14 days.
Pros: the limits live where the logs are written, with plain host tools; no privileged pod in the cluster. Cons: takes effect only on a newly created server; trimming a log file that containerd is writing can lose the lines of a few milliseconds.

### Option B – A daily clean-up job in the cluster
A Kubernetes CronJob with the host's log directories mounted deletes old files and lines; delivered by Flux.
Pros: takes effect without recreating the server. Cons: a container with write access to the host's file system is a door from the cluster to the server; it cannot change journald's settings without more host access.

### Option C – Keep fewer logs
Switch off Traefik's access log, or drop the client address from it.
Pros: no personal data in the access log at all. Cons: loses the address that explains attacks and errors; the other logs still grow without limit, so the promise is still not kept.

---

## 3. Decision

**Chosen option:** Option A – limits on the server, set by cloud-init; story 8 keeps the 14 days in Loki.

Details:

- **journald:** `MaxFileSec=1day`, `MaxRetentionSec=13day`, so no entry is older than 14 days.
- **logrotate:** every rule daily, with 13 old files; containerd's log gets its own rule.
- **Timer `fruehlux-log-retention`:** daily; deletes files under `/var/log` (outside the journal) that were not written for 14 days, and removes older lines from the current container logs, whose lines start with a UTC time stamp.
- **Story 8:** Loki deletes log entries after 14 days (`retention_period: 336h`, compactor retention switched on). Any other store that copies logs off the server must keep the same limit.
- **Effective from** the next creation of the server. The current server was created on 2026-12-09, so it must be recreated before 2026-12-23.

---

## 4. Consequences

**Positive:**
- The promise is enforced by code and holds for every application without work on its side.
- One limit for all logs: 14 days, on the server and later in Loki.

**Negative / Trade-offs:**
- Troubleshooting looks back two weeks at most.
- The server has to be recreated once for the limits to apply.
- The clean-up script is own code on the server that has to be maintained.

**Risks:**
- If the timer stops working, logs grow beyond 14 days unnoticed. Story 8 can alert on it; until then the runbook has a check.
- Trimming a current container log can lose the lines written during that moment, once a day.
- Logs outside the server are not covered: OpenAI keeps API requests for up to 30 days for abuse monitoring; GitHub and Hetzner keep their own logs.

---

## 5. References

- ADR-0015 – k3s server provisioning and access
- ADR-0018 – Ingress and TLS
- Story 8 (docs/roadmap.md) – observability with Loki
- [Kubernetes: log rotation](https://kubernetes.io/docs/concepts/cluster-administration/logging/#log-rotation)
- [OpenAI: your data](https://developers.openai.com/api/docs/guides/your-data)
- [journald.conf](https://www.freedesktop.org/software/systemd/man/latest/journald.conf.html)
