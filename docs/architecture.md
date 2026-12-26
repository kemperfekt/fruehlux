# Architecture overview

A short entry for each building block of the platform: what it is for, why it was chosen, and what to watch out for. Each story adds or updates the entries for the building blocks it introduces ([ADR-0013](architecture/adr/0013-owner-as-architect-agentic-delivery.md)). Details live in the ADRs and the German blog posts; threats and their mitigations are in the [threat model](architecture/threat-model.md).

## Terraform

- **Purpose:** describes cloud resources as code, so that they can be created, changed and destroyed reproducibly.
- **Why:** widely used, one tool for AWS and Hetzner; the alternative of clicking resources together cannot be reviewed or repeated.
- **Strengths and weaknesses:** a plan shows changes before they happen; the state file is a single source of truth that must be protected.
- **What goes wrong:** drift through manual changes, or a broken state; noticed as unexpected differences in `terraform plan`.

## Terraform state in S3

- **Purpose:** stores what Terraform has created outside the repository and outside any single machine.
- **Why:** state must never be committed (contains resource details) and must be shared between local runs and CI ([ADR-0003](architecture/adr/0003-terraform-remote-state-management.md), [ADR-0011](architecture/adr/0011-s3-native-state-locking.md)).
- **Strengths and weaknesses:** versioned and encrypted; depends on AWS even for Hetzner resources.
- **What goes wrong:** two runs at the same time corrupt the state; prevented by locking, noticed as a lock error.

## CI on GitHub Actions

- **Purpose:** runs the same checks on every pull request and is the binding control before anything reaches `main`.
- **Why:** lives next to the code, no extra service; the alternative of local checks only depends on discipline and does not run in cloud sessions.
- **Strengths and weaknesses:** every change is checked the same way; a check that is missing lets errors through silently.
- **What goes wrong:** a failing or flaky check blocks merging; visible as a red check on the pull request.

## Checkov

- **Purpose:** checks the Terraform code against security policies before anything is created, for example encryption, public access and least privilege.
- **Why:** finds misconfigurations in the pull request instead of in the cloud; broad policy set for AWS without an account or service. Trivy can scan Terraform too, but Checkov's policies are more detailed, so each tool has one job.
- **Strengths and weaknesses:** fast and free; reports many generic best practices that do not fit a small platform, so accepted findings are skipped next to the resource with a reason.
- **What goes wrong:** findings are skipped without thought until the list means nothing; noticed by reviewing the skip reasons, which are visible in the code.

## Trivy

- **Purpose:** scans the repository for committed secrets and for dependencies with known vulnerabilities; later also container images.
- **Why:** one scanner for secrets, dependencies and images, widely used and free; the alternative of separate tools per job adds more to maintain.
- **Strengths and weaknesses:** a committed key fails the check before it is merged; the scanner itself is part of the supply chain: its GitHub Action was hijacked in March 2026, so it is installed from a pinned, checksum-verified release.
- **What goes wrong:** a new vulnerability in a dependency turns a previously green check red without any code change; visible as a red check naming the package.

## k3s on a Hetzner Cloud server

- **Purpose:** the Kubernetes cluster on which the platform's applications run: one server with k3s, created and destroyed from `infra/hetzner` ([ADR-0009](architecture/adr/0009-k3s-on-hetzner-cloud.md), [ADR-0015](architecture/adr/0015-k3s-server-provisioning-and-access.md)).
- **Why:** a permanently reachable cluster within budget; k3s is a complete Kubernetes in one binary. Own Terraform with cloud-init instead of a large community module, so that every line can be explained.
- **Strengths and weaknesses:** about 17 EUR a month, created in minutes; one server means no high availability, and k3s upgrades are manual. Allowed server types are capped in code.
- **What goes wrong:** the server type is sold out (apply fails with `resource_unavailable`), or a change to cloud-init would replace the server; both show up in the plan or the apply log.

## Log retention on the server

- **Purpose:** no log on the server is older than 14 days, as the sites' privacy statements promise ([ADR-0021](architecture/adr/0021-log-retention-14-days.md)); story 8 keeps the same limit in Loki.
- **Why:** set by cloud-init with the host's own tools (journald, logrotate, a systemd timer) instead of a cluster job with write access to the host.
- **Strengths and weaknesses:** holds for every application without work on its side; takes effect only on a newly created server, and the timer is own code.
- **What goes wrong:** the timer stops and logs grow beyond 14 days unnoticed; checked with `systemctl list-timers fruehlux-log-retention` ([runbook](runbooks/cluster.md)).

## Tailscale

- **Purpose:** a private network between the owner's devices and the server, so that SSH and the Kubernetes API need no open port on the internet.
- **Why:** an open SSH port is exposed to the whole internet; opening it per change slows every debugging session. Tailscale needs no inbound port and works from a phone.
- **Strengths and weaknesses:** the firewall allows only ICMP; access is tied to the owner's identity. It adds a third provider and depends on Tailscale's coordination service.
- **What goes wrong:** the server does not join the tailnet (expired key, failed boot); noticed as a missing device in the Tailscale admin console, fixed through the Hetzner web console or by recreating the server.

## Plan and apply pipeline with short-lived credentials

- **Purpose:** every change to the cluster's infrastructure is planned on the pull request and applied by CI after merge; nobody applies from a laptop ([ADR-0014](architecture/adr/0014-ci-credentials-and-apply-pipeline.md)).
- **Why:** the merge is the approval, and the plan shows what will change before it happens. AWS and Tailscale credentials are short-lived through OIDC instead of stored keys; pull request plans can only read.
- **Strengths and weaknesses:** a branch, even with changed workflow code, cannot change infrastructure; write credentials exist only in the GitHub environment `production`, which only `main` may use. The Hetzner token is still a long-lived secret, because Hetzner offers no OIDC.
- **What goes wrong:** an aborted run leaves a state lock (lock error in the next run, released with `terraform force-unlock`); a wrong branch rule on the environment would expose write credentials, so it is part of the setup checklist in the [runbook](runbooks/cluster.md).

## Budget alarm

- **Purpose:** an e-mail before running costs exceed the budget: 25 EUR a month at Hetzner, 5 USD at AWS.
- **Why:** a forgotten or mis-sized resource should be noticed within days, not on the invoice.
- **Strengths and weaknesses:** the AWS budget is code; the Hetzner alert is a console setting, because Hetzner offers no API for it. Both only warn, they do not stop anything.
- **What goes wrong:** the alert address is outdated and nobody reads the e-mail; checked during the weekly summary.

## Flux

- **Purpose:** keeps the cluster equal to `clusters/fruehlux/` and `apps/` on `main`; it runs inside the cluster and pulls, so no pipeline needs cluster access ([ADR-0017](architecture/adr/0017-gitops-with-flux-and-sops.md)).
- **Why:** smaller than Argo CD on a 4 GB server, with built-in SOPS decryption and no extra web login.
- **Strengths and weaknesses:** every cluster change is a revertable commit; installed by cloud-init at first boot and upgraded by pull request. No graphical overview.
- **What goes wrong:** a broken manifest stops its sync while the last good state keeps running; visible in `kubectl get kustomizations -A` ([runbook](runbooks/gitops.md)).

## SOPS with age

- **Purpose:** secrets live encrypted in Git; Flux decrypts them in the cluster.
- **Why:** no extra controller and no paid secret store; plain values stay in GitHub environment secrets.
- **Strengths and weaknesses:** encrypted files are reviewable; anyone can encrypt with the public key. One key for the platform, not per server, so a rebuild needs no new encryption (ADR-0028); CI rejects files encrypted for another key.
- **What goes wrong:** the key is missing in a new cluster and the `apps` sync reports a decryption error; the apply job installs it and fails visibly if Flux does not become `Ready`.

## Platform key sealed with AWS KMS

- **Purpose:** keeps the private half of the platform's age key in Git, encrypted with the KMS key `alias/fruehlux-sops`; the apply job unseals it and installs it over Tailscale SSH ([ADR-0030](architecture/adr/0030-platform-sops-key-sealed-with-aws-kms.md)).
- **Why:** nobody copies key material by hand, and the existing OIDC trust to AWS is the only anchor; a GitHub secret would need a manual paste and logs no access.
- **Strengths and weaknesses:** only the apply role can unseal, every unseal is in CloudTrail, about 1 USD a month. The apply job gets root SSH to the server through the tailnet tag `tag:ci`; rebuilds depend on AWS being reachable.
- **What goes wrong:** the Tailscale or KMS step of the apply job fails and the server runs without the key; the job is red and can be re-run.

## Bot pull requests

- **Purpose:** the workflows *Update images*, *Encrypt secrets* and *Update Flux* change the repository through pull requests opened by the GitHub App `fruehlux-bot`.
- **Why:** pull requests opened with the built-in `GITHUB_TOKEN` start no workflows, so they would never get the required checks.
- **Strengths and weaknesses:** every automatic change passes the same checks as any other; the app's key is one more long-lived secret that can write to this repository; it lives only in environments that only `main` may use.
- **What goes wrong:** the key is missing or revoked, the workflows fail at *Create bot token*.

## Fixed public addresses

- **Purpose:** one IPv4 and one IPv6 address that DNS points to and that survive a server replacement ([ADR-0018](architecture/adr/0018-ingress-and-tls.md)).
- **Why:** without them every rebuild would change the address and break DNS until updated by hand; a load balancer would cost about 6 EUR a month.
- **Strengths and weaknesses:** no extra cost while a server exists; *Destroy cluster* keeps them. They are protected against deletion, so removing them is a deliberate two-step change.
- **What goes wrong:** a rebuilt server comes up without them if the link in Terraform is missing; DNS then points nowhere, visible in the plan and in an external check (story 8).

## Traefik

- **Purpose:** the single entry from the internet: terminates TLS, redirects HTTP to HTTPS, sets default security headers and routes by host name to each application.
- **Why:** bundled with k3s and already running; ingress-nginx is no longer maintained, Envoy Gateway would add components and memory.
- **Strengths and weaknesses:** configured from Git through a `HelmChartConfig`; supports the Gateway API for later. Its version follows k3s.
- **What goes wrong:** a wrong route or middleware answers 404 or 502 for one host; visible in Traefik's access log ([runbook](runbooks/ingress.md)).

## cert-manager

- **Purpose:** obtains and renews Let's Encrypt certificates for every host name of an `Ingress`.
- **Why:** certificates become Kubernetes objects that can be checked; Traefik's own ACME client would need a persistent volume.
- **Strengths and weaknesses:** automatic renewal, same tool as in large platforms; three more pods and a dependency on Let's Encrypt.
- **What goes wrong:** a challenge fails (DNS wrong, port 80 blocked); the `Certificate` reports not ready ([runbook](runbooks/ingress.md)).

## Landing pages (attentionmatters-dev/sites)

- **Purpose:** serves attentionmatters.dev, with the journal and the project pages under their own paths, from one image built in attentionmatters-dev/sites ([ADR-0020](architecture/adr/0020-landing-pages-from-one-repository.md), [ADR-0024](architecture/adr/0024-project-pages-under-attentionmatters-dev.md)). The project domains redirect to their page; Traefik answers those redirects in `apps/redirects/`.
- **Why:** one theme, one pipeline and one image for pages that share almost everything; a new project page is a file there; a new site with its own domain is a folder there and a host name here.
- **Strengths and weaknesses:** tiny (one nginx pod, 64 MiB limit, no outgoing connections), strict Content-Security-Policy set by the pages; one broken build blocks every site.
- **What goes wrong:** the image cannot be pulled (package not public) or a host is missing in the image's nginx map; the pod stays in `ImagePullBackOff` or the host answers 404 ([runbook](runbooks/ingress.md)).

## Monitoring stack on the Synology

- **Purpose:** runs Prometheus, the Pushgateway, the blackbox exporter, Loki and Grafana on the owner's Synology NAS, outside the cluster it watches ([ADR-0034](architecture/adr/0034-metrics-stack-on-synology.md)). Compose file and configuration live in `monitoring/`; nothing is configured by hand.
- **Why:** monitoring that runs on the watched server fails together with it; a larger Hetzner server was too expensive. Docker Compose is the native way to run containers on the NAS; Flux does not reach it.
- **Strengths and weaknesses:** independent of the cluster, no added running cost; a home device becomes part of the platform, and deployment is a script rather than GitOps: the NAS runs it itself every day at 09:00 and deploys only a new version of `monitoring/` from `main` ([ADR-0036](architecture/adr/0036-monitoring-deploys-itself-on-the-nas.md)).
- **What goes wrong:** the NAS or the home connection goes down and all figures stop; noticed by a dead-man's switch outside both (healthchecks.io). A deploy whose services do not answer rolls back to the previous version and alerts; a daily run that stops reporting alerts after 26 hours.

## Prometheus

- **Purpose:** stores metrics as time series. On the NAS it pulls ("scrapes") the Pushgateway and the blackbox exporter every 30 seconds; the cluster's series arrive by remote write from Alloy.
- **Why:** the standard for metrics in Kubernetes; pull means a target that stops answering is noticed at once.
- **Strengths and weaknesses:** simple single binary, powerful query language (PromQL); not meant for long-term storage at large scale, which this platform does not need (kept 400 days, at most 10 GB).
- **What goes wrong:** a target is unreachable; visible as `up == 0` for that target.

## Pushgateway

- **Purpose:** holds figures that a job computes once a day (prefix `outcome_`, for example DORA values or the WuffChat test-set score) until Prometheus scrapes them.
- **Why:** Prometheus pulls, but a daily job exits before it could be scraped; the Pushgateway bridges that ([ADR-0034](architecture/adr/0034-metrics-stack-on-synology.md)).
- **Strengths and weaknesses:** simple; keeps the last pushed value forever, so a job that stops pushing looks current unless its push time is checked.
- **What goes wrong:** stale figures; noticed through `push_time_seconds`, and the website shows the date of its figures.

## Blackbox exporter

- **Purpose:** calls the public addresses from outside, as a visitor does, and reports availability, response time and certificate expiry.
- **Why:** measures what a visitor experiences, independent of what the cluster reports about itself.
- **Strengths and weaknesses:** small and cheap; probes from one place only, so a problem of the home connection looks like an outage.
- **What goes wrong:** false alarms when the NAS's internet connection is down; noticed because all probes fail at once.

## Loki

- **Purpose:** stores logs and makes them searchable in Grafana; deletes them after 14 days ([ADR-0021](architecture/adr/0021-log-retention-14-days.md)).
- **Why:** indexes only labels, not the full text, so it needs far less memory and disk than a full-text search engine; same query style as Prometheus.
- **Strengths and weaknesses:** light for a small platform; searching large time ranges by text is slow.
- **What goes wrong:** the compactor does not delete old logs; checked by the configured retention, which a test guards.

## Grafana

- **Purpose:** shows metrics and logs as dashboards and sends alerts.
- **Why:** the common user interface for Prometheus and Loki; data sources, dashboards and alert rules are provisioned from files in `monitoring/grafana/`, so the repository stays the source of truth. Alerts reach the owner's phone through Pushover, a one-time app licence; Grafana and the dead man's switch service both support it natively.
- **Strengths and weaknesses:** rich and widely known; dashboard JSON is verbose to review.
- **What goes wrong:** a dashboard is changed in the UI and lost on restart; prevented by read-only provisioning. If the NAS is down, no alert is sent at all; the dead man's switch on healthchecks.io notices the missing heartbeat and alerts through Pushover.

## Umami

- **Purpose:** shows which pages of attentionmatters.dev are read, where visits come from and whether contact links are clicked ([ADR-0037](architecture/adr/0037-web-analytics-with-umami.md), [ADR-0038](architecture/adr/0038-umami-next-to-the-monitoring-stack.md)). Runs with its own PostgreSQL next to the monitoring stack, behind a small nginx filter.
- **Why:** open source and run by ourselves, so visit data stays with the owner; access logs show no clicks, hosted services cost money or hold the data.
- **Strengths and weaknesses:** no cookies, no stored IP addresses, one entry per further website; a database to keep current, and requests of visitors reach the monitoring infrastructure.
- **What goes wrong:** the daily deletion after 90 days stops; an alert fires after 26 hours. If the stack is down, visits are not counted; pages are not affected. A daily report of totals goes to the owner's private repository ([ADR-0040](architecture/adr/0040-daily-report-of-web-analytics.md)); if it stops, the workflow there fails.

## Grafana Alloy

- **Purpose:** the one agent in the cluster: it collects server metrics (embedded node exporter), container metrics from the kubelet, workload state from kube-state-metrics and the logs of every pod, and sends them to Prometheus and Loki on the NAS over Tailscale ([ADR-0034](architecture/adr/0034-metrics-stack-on-synology.md), push).
- **Why:** push means nothing in the cluster listens for the NAS and a rebuilt server needs no change on the NAS; one agent for metrics and logs instead of three (node-exporter, a log shipper, a Prometheus agent).
- **Strengths and weaknesses:** small, buffers short outages of the NAS, configured as code in `platform/monitoring/alloy.yaml`; its own configuration language is one more thing to learn.
- **What goes wrong:** the NAS is unreachable for longer than the buffer holds, and figures are lost for that time; noticed as a gap in the dashboards and by the dead-man's switch.

## kube-state-metrics

- **Purpose:** turns the state of Kubernetes objects into metrics: which pods run, restart or wait, and how many replicas a deployment wants and has.
- **Why:** the kubelet reports resource use, but not whether a workload is healthy from Kubernetes' point of view; this is the standard source for that.
- **Strengths and weaknesses:** small and read-only; describes only the object kinds listed in its configuration (no secrets, no config maps).
- **What goes wrong:** it stops, and workload panels go empty while node panels still show data; noticed in the dashboards.
