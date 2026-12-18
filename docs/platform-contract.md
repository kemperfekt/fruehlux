# Platform contract

What fruehlux provides to every application, and what every application brings. It applies to all applications on the platform (DogBot/WuffChat first, then the fruehlux website, Klarflux, halokline and the personal homepage) and is agreed with the owner on 2026-12-10. Conflicts between an application's wishes and this contract are decided by the owner.

Guiding rule: **the platform provides what every application needs in the same way; the application keeps what only it knows.** Applications stay loosely coupled: no application depends on another one, and none needs access to the cluster or to this repository.

## Division of responsibilities

| Topic | Platform (fruehlux) | Application |
| --- | --- | --- |
| Build | – | Builds, tests and scans its container image in its own CI and publishes it to GitHub Container Registry, public, with an immutable time-sortable tag `main-<YYYYMMDDHHMMSS>-<short sha>` |
| Delivery and updates | Detects new tags, opens a pull request per version, merges it when green, Flux rolls it out (ADR-0017) | Decides what reaches `main`; every published tag may be deployed |
| Rollback, start, stop | Revert of the update pull request; replicas `0` or `1` in Git | Says how many replicas it tolerates |
| Runtime hardening | Own namespace, non-root, read-only root file system, resource requests and limits, network policy (out: only what is declared; in: only from the ingress, planned once it is tested that health probes still pass) | Runs under these constraints and declares port, memory, CPU and outbound destinations |
| Secrets | Stores and encrypts them (SOPS, workflow *Encrypt secrets*), delivers them as environment variables | Names the secrets it needs; never puts them in the image, the repository or the frontend |
| Domain, TLS, routing | DNS records, certificates (Let's Encrypt), routing by host name, HTTP→HTTPS, `www` redirect (ADR-0018) | Names its domain and the paths it serves |
| Security headers | HSTS, `nosniff`, referrer policy, frame protection on every route | Its own Content-Security-Policy, if it serves HTML |
| Access before release | GitHub login in front of the route; only the owner gets through (ADR-0019) | Asks for release; the owner releases by merging the pull request that removes the login |
| Abuse protection | Login before release; later a coarse rate limit per client address at the ingress | Its own business limits (messages, size, cost per day), because only it knows its costs |
| Health | Uses the health endpoint for readiness and liveness; an availability check from outside and an alert (story 8) | Provides a cheap health endpoint that calls no paid service |
| Logs and metrics | Collects standard output of every application, dashboards, alerts (story 8); deletes every log after 14 days (ADR-0021) | Logs to standard output, without secrets or personal data |
| Outcome figures (ADR-0034, proposed) | Prometheus, Pushgateway and Grafana on the owner's Synology, reached over Tailscale; a daily export of an allowlist of `outcome_` series to the website | Defines its own KPIs and their calculation in its own repository; exposes `/metrics` or pushes daily figures with the prefix `outcome_`, low-cardinality labels only, never content, names or identifiers of people, employers or postings |
| Functional checks | Runs none: a check that calls a paid service on every rollout costs money and belongs to the application | Tests its function in its own CI before publishing; the owner checks it in production through its user interface |
| State | None by default; a database, volume or backup needs an owner decision (ADR) | Is stateless unless agreed otherwise |
| User interface and login of users | – (the platform login only gates unreleased applications) | Builds its own frontend; user accounts, if ever needed, are the application's decision |

## How an application joins

1. It records its requirements in its own repository (for DogBot: `docs/deployment/` in kemperfekt/dogbot); questions go into that repository's `questions.md`.
2. fruehlux adds one folder under `apps/` named after the application, with deployment, service, network policy, ingress and encrypted secrets; the update workflow learns its image.
3. The route starts behind the GitHub login; the owner releases it later.

## Checked where

- In the application's CI: image builds, tests, image scan, health test.
- In fruehlux's CI: manifests are scanned by Checkov; later the cluster rejects non-conforming workloads with admission policies (backlog).
