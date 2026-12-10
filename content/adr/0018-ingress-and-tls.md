---
title: "ADR-0018: Public entry with a fixed IP, Traefik and cert-manager"
date: 2026-12-10
status: Proposed
---

# ADR-0018 – Public entry with a fixed IP, Traefik and cert-manager

**Status:** Proposed
**Date:** 2026-12-10
**Author:** kemperfekt

---

## 1. Context

Story 6 makes applications on the cluster reachable from the internet over HTTPS. Until now the firewall lets in only ICMP; the cluster is managed over the tailnet only (ADR-0015), and that stays so.

What has to be reachable: the platform will host several independent websites, each on its own domain, all served by this one cluster:

- `fruehlux.de`: the site of this project with its blog (story 7),
- `wuffchat.de`: WuffChat, the public name of DogBot. Its chat API runs on the cluster since story 5, its user interface is built by the DogBot project. DogBot asks for a request timeout of at least 60 seconds and the real client address in `X-Forwarded-For` (kemperfekt/dogbot, `docs/deployment/`),
- later `attentionmatters.dev` (the owner's personal homepage and journal, with `attentionmatters.de` redirecting to it), `klarflux.de` and `halokline.de`, each built in its own repository.

Constraints: one server with 4 GB RAM shared with observability (story 8); Terraform ignores cloud-init changes on the running server, so the server is replaced now and then; the public IPv4 address belongs to the server today and changes with every replacement, which would break DNS each time; everything in the cluster comes from Git through Flux (ADR-0017); no credential for the cluster outside it.

Three things have to be decided: how the address stays fixed, which ingress controller receives the traffic, and where certificates come from.

---

## 2. Options Considered

### Fixed address

**Option A – Primary IPs as Terraform resources.** IPv4 and IPv6 are created as `hcloud_primary_ip` with `auto_delete = false` and assigned to the server. A replaced server gets the same addresses. IPv4 costs 0.50 EUR per month net, which is paid today already as part of the server; it is paid on its own only while no server exists. IPv6 is free.

**Option B – Hetzner load balancer in front of the server.** Fixed address and health checks, about 6 EUR per month, one more hop that hides the client address unless the PROXY protocol is configured.

**Option C – Keep the changing address and update DNS after every replacement.** No cost, but each replacement means downtime until DNS is updated and caches expire.

### Ingress controller

**Option D – Traefik as bundled with k3s.** Already installed and running; configured through a `HelmChartConfig` that Flux applies. Supports Kubernetes `Ingress` and, later, the Gateway API. About 50–80 MB of memory.

**Option E – ingress-nginx.** For years the most common choice, but the Kubernetes project ended its maintenance in March 2026; not an option for a new platform.

**Option F – Envoy Gateway (Gateway API only).** Modern and vendor-neutral, but two more components and more memory than the Traefik that is already there.

### Certificates

**Option G – cert-manager with Let's Encrypt (HTTP-01).** The de-facto standard in Kubernetes: certificates are Kubernetes objects, stored as secrets, renewed automatically; works with any DNS provider. Three small pods, about 100–150 MB of memory, installed by Flux as a Helm release.

**Option H – Traefik's built-in ACME client.** No extra component, but Traefik stores the certificates in a file that needs a persistent volume; without one, every restart requests new certificates and runs into Let's Encrypt's rate limits. Certificates are not visible as Kubernetes objects.

**Option I – a proxy service in front (e.g. Cloudflare).** Certificates and DDoS protection from the provider, but DNS moves there, traffic passes through a US company, and the platform shows less of its own operation.

---

## 3. Decision

**Chosen options:** A – Primary IPs, D – Traefik from k3s, G – cert-manager with Let's Encrypt.

They reuse what is already running, keep the address stable across server replacements at no extra cost during normal operation, and produce certificates the cluster manages itself.

Details:

- **Firewall:** TCP 80 and 443 open for IPv4 and IPv6. Port 80 serves only the Let's Encrypt challenge and the redirect to HTTPS. The Kubernetes API (6443) and SSH stay closed; management stays on the tailnet.
- **Primary IPs:** created once with `prevent_destroy`; *Destroy cluster* removes the server but keeps the addresses. Introducing them replaces the server once (planned with the next cloud-init change or on its own; the cluster holds no data).
- **Traefik settings** (Git, via `HelmChartConfig`): redirect HTTP to HTTPS, `externalTrafficPolicy: Local` so applications see the real client address, response timeout of at least 60 seconds for DogBot, access log to stdout for story 8.
- **Default security headers** as a Traefik middleware on every route: HSTS, `X-Content-Type-Options`, `Referrer-Policy`, a restrictive `Content-Security-Policy` per application.
- **cert-manager** is installed by Flux as a Helm release in a new layer `clusters/fruehlux/infrastructure/`, which Flux applies before `apps/` (`dependsOn`). Two issuers: Let's Encrypt *staging* for the first test of every new host name, *production* afterwards.
- **One site, one host name, one folder:** routing is by host name only. Each site lives in its own folder under `apps/`, named after the site (for example `apps/fruehlux-site/`, not `apps/blog/`), and brings its own `Ingress`. A new domain is one more folder and DNS record; the platform does not change.
- **Redirects** such as `attentionmatters.de` to `attentionmatters.dev` or `www.` to the bare domain are a Traefik middleware on a route of their own, with a certificate for the redirecting name.
- **Sites from other repositories** are delivered like DogBot (ADR-0017): their repository builds and publishes an image, this repository runs it. The update workflow is generalised when the second such site arrives.
- **DNS:** `A` and `AAAA` records for each host name point to the fixed addresses, starting with `fruehlux.de` and `wuffchat.de`. Whether they are managed by Terraform depends on where the domains are hosted; if they are at Hetzner DNS, Terraform manages them in `infra/hetzner`, otherwise the owner sets them once and the runbook records them.
- **Routes:** each application brings its own `Ingress` in its folder under `apps/`; the platform provides the controller, issuers and middleware. This becomes part of the platform contract (issue #21).

### Traefik in four questions (ADR-0013)

1. **Problem and place:** the single door from the internet into the cluster; it terminates TLS and routes by host name to the applications' services.
2. **Why over the alternative:** it is already part of k3s and running; ingress-nginx is no longer maintained, and Envoy Gateway would add components and memory for no gain at this size.
3. **Strengths and weaknesses:** small, configurable from Git, supports the Gateway API for a later switch. Its upgrades follow the k3s version, not a separate release.
4. **What goes wrong and how it is noticed:** a wrong route or middleware answers with 404 or 502 for one host; visible in the access log and, from story 8, in an alert on error rates and an external availability check.

### cert-manager in four questions (ADR-0013)

1. **Problem and place:** obtains and renews TLS certificates for every host name in an `Ingress`, inside the cluster.
2. **Why over the alternative:** Traefik's ACME needs a persistent volume and hides certificates in a file; a proxy provider moves DNS and traffic to a third party.
3. **Strengths and weaknesses:** certificates are visible and checkable as Kubernetes objects, renewal is automatic, the same setup is used in large platforms. Three more pods and a dependency on Let's Encrypt.
4. **What goes wrong and how it is noticed:** a challenge fails (DNS wrong, port 80 blocked) or renewal fails; the `Certificate` object reports not ready, and from story 8 an alert fires well before expiry.

---

## 4. Consequences

**Positive:**
- Blog and DogBot get stable HTTPS addresses that survive server replacements.
- Management access is unchanged: no administrative port is open to the internet.
- Every route, certificate and header is in Git and reviewable.

**Negative / Trade-offs:**
- About 150–230 MB more memory (cert-manager, Traefik already counted in k3s).
- The server is replaced once to take the primary IPs.
- The IPv4 address costs 0.50 EUR per month on its own while no server exists.

**Risks:**
- Attack surface grows: ports 80 and 443 are open to the internet. Only Traefik listens there; applications are reachable only through their routes, and DogBot already limits message size, rate per address and messages per day.
- DogBot becomes usable by anyone and spends OpenAI money; its own daily limit and the spend limit of the cluster's OpenAI key cap the cost.
- Let's Encrypt rate limits if issuance fails repeatedly against production; mitigated by testing every new host against staging first.

---

## 5. References

- ADR-0013, ADR-0015, ADR-0017
- DogBot deployment requirements: kemperfekt/dogbot, `docs/deployment/`
- Hetzner IP prices: https://docs.hetzner.com/general/infrastructure-and-availability/ipv4-pricing
- k3s packaged Traefik: https://docs.k3s.io/networking/networking-services
- cert-manager HTTP-01: https://cert-manager.io/docs/configuration/acme/http01/
- Ingress-nginx retirement: https://kubernetes.io/blog/2025/11/11/ingress-nginx-retirement/
