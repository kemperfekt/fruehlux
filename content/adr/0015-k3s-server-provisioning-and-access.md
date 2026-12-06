---
title: "ADR-0015: Provision the k3s server with cloud-init and reach it through Tailscale"
date: 2026-12-06
status: Proposed
---

# ADR-0015 – Provision the k3s server with cloud-init and reach it through Tailscale

**Status:** Proposed
**Date:** 2026-12-06
**Author:** kemperfekt

---

## 1. Context

ADR-0009 chose k3s on one Hetzner Cloud server. Story 4 has to decide how the server is built, how k3s gets onto it, how the owner reaches the cluster and what caps the costs.

Since ADR-0009 the market has moved: on 2026-12-06 the cost-optimised types (CX, CAX, 6–11 EUR a month) have not been orderable since late June 2026, and prices of the regular types (CPX) rose by about 150 % on 2026-06-15. The cheapest suitable type, CPX22 (2 vCPU, 4 GB RAM, 80 GB disk), costs about 17 EUR a month in Helsinki and about 20 EUR in Nuremberg or Falkenstein, excluding VAT and including IPv4. ADR-0009 anticipated this risk ("a comparable type is used if needed"); the budget of 30 EUR a month still holds.

Constraints: ADR-0014 lets pull request plans read the state, so the state must not contain secrets. The owner works mostly from a smartphone. Development sessions get no access to the cluster.

---

## 2. Options Considered

### Installing k3s

**Option A – Own Terraform with cloud-init.** Terraform creates the server, a firewall and an SSH key; a short cloud-init file installs k3s in a pinned version on first boot. About 100 lines of code that are fully understood. Upgrading k3s means replacing the server or upgrading by hand.

**Option B – Community module kube-hetzner.** A large Terraform module with openSUSE MicroOS, automatic upgrades and high availability options. Much functionality, but hundreds of resources and options that nobody here needs or can explain, and a dependency on one community project.

**Option C – The hetzner-k3s command line tool.** Creates clusters quickly, but outside Terraform: no plan, no state, no drift check.

### Reaching the cluster

**Option D – SSH open with key only, Kubernetes API closed.** The firewall allows port 22 from anywhere; password login is disabled. `kubectl` runs through an SSH tunnel. Port 6443 is not reachable from the internet.

**Option E – SSH closed by default.** Port 22 is opened through a pull request when needed. Smallest attack surface, but every debugging session needs a pull request and a CI run; the Hetzner web console remains for emergencies.

**Option F – Tailscale.** A mesh VPN: server and owner devices join a private network (tailnet) through outbound connections. No open management port, but a new service and account in the chain.

---

## 3. Decision

**Chosen options:** A – own Terraform with cloud-init, and F – Tailscale as the only way in.

A is the simplest solution that can be explained line by line and runs through plan, state and drift check. F was chosen by the owner over D: the server has no open management port at all, so scans and brute force attempts do not reach SSH or the Kubernetes API, and access stays possible from the owner's phone and laptop without opening anything per session.

Details:

- **Server:** one CPX22 in Helsinki (`hel1`), Ubuntu 24.04, public IPv4 and IPv6. Server type and location are variables. A validation in code allows only types up to about 20 EUR a month, so a typo or a later change cannot multiply the cost unnoticed. If CPX22 cannot be ordered, an OVH instance replaces Hetzner through a new ADR.
- **k3s:** installed by cloud-init with a pinned version (`INSTALL_K3S_VERSION`); the install script verifies the binary's checksum. Traefik, the built-in ingress, stays on for story 6. The API server certificate includes the server's Tailscale name.
- **Tailscale:** cloud-init installs Tailscale and joins the owner's tailnet with a tagged, one-off, pre-approved auth key that Terraform creates through the Tailscale provider and that expires after one hour. The owner reaches the server with Tailscale SSH and `kubectl` over the tailnet. The tag and who may use it are defined once in the tailnet policy by the owner; the rest of the owner's tailnet is not managed from this repository.
- **No usable secrets in the state:** k3s generates its own cluster token on the server; the kubeconfig is read over the tailnet and never passes through Terraform or CI. The only secret Terraform sees is the Tailscale auth key; it is used once at first boot and then revoked by Tailscale, or expires unused after an hour. Changing the key later does not replace the server.
- **Credentials for Tailscale in CI:** two OAuth clients as in ADR-0014, one read-only for plans and one that may create auth keys, stored only in the environment `production`.
- **Firewall:** a Hetzner Cloud firewall allows no inbound traffic except ICMP. Tailscale connects outbound. HTTP and HTTPS follow in story 6. The owner's public SSH key is still placed on the server so that Hetzner does not create and e-mail a root password; SSH is only reachable over the tailnet.
- **Emergency access:** the Hetzner web console and rescue system, if Tailscale fails.
- **Budget alarm:** a cost alert in the Hetzner console at 25 EUR a month for the project (Hetzner offers no API for it, so it is a documented manual setting), and an AWS budget of 5 USD a month in `infra/aws-bootstrap`. Both send an e-mail; the address is passed as a variable and is not committed.

### Tailscale in four questions (ADR-0013)

1. **Problem and place:** a private network between the owner's devices and the server, so that management access needs no open port. It sits next to the cluster, not in the path of public traffic.
2. **Why over the alternatives:** an open SSH port is exposed to the whole internet; opening it per pull request makes every debugging session slow. Tailscale needs no port, works from a phone and is free for personal use (Personal plan, up to six users).
3. **Strengths and weaknesses:** no inbound port, access tied to the owner's identity, setup of a few lines. It adds a third provider with its own account and a dependency on a US company's coordination service.
4. **What goes wrong and how it is noticed:** the server does not join the tailnet (expired key, failed boot) and is unreachable; visible as a missing device in the Tailscale admin console, fixed through the Hetzner web console or by recreating the server. If Tailscale's coordination service is down, new connections may fail; the Hetzner console remains.

---

## 4. Consequences

**Positive:**
- Small, readable code; create and destroy run through the pipeline of ADR-0014.
- No inbound port for management; the attack surface on the internet is ICMP only until story 6.
- The state holds no usable secrets, so readable plans do not leak access.
- Costs are capped twice: by the allowed server types in code and by the alerts.

**Negative / Trade-offs:**
- About 17 EUR a month instead of 10–12 EUR as estimated in ADR-0009.
- Helsinki is in Finland, not in Germany; data stays in the EU with the same provider.
- 4 GB RAM is tight for observability in story 8; a lightweight stack is needed, or a larger type later.
- k3s and operating system upgrades are manual until a later story automates them; Ubuntu installs security updates automatically.
- A third provider (Tailscale) with an account, two OAuth clients and a one-time policy entry by the owner.
- The Hetzner cost alert and the tailnet policy entry are not managed as code.

**Risks:**
- Losing access to the Tailscale account locks the owner out of the server; the Hetzner web console is the fallback.
- A leaked Tailscale OAuth client that may create keys can add tagged devices to the owner's tailnet. It is stored only in the environment `production`, and the tag limits what such devices may reach.
- The chosen type may be unavailable at the moment of creation; the apply then fails with `resource_unavailable` and is retried or the type changed through a pull request.
- Replacing the server, for example to change cloud-init, destroys the cluster and everything in it. Until GitOps (story 5) recreates the workloads, such plans wait for the owner's merge.

---

## 5. References

- ADR-0009, ADR-0013, ADR-0014
- Hetzner Cloud prices: https://www.hetzner.com/cloud/regular-performance and https://www.hetzner.com/cloud/cost-optimized
- Hetzner billing FAQ (cost alerts): https://docs.hetzner.com/cloud/billing/faq/
- k3s installation options: https://docs.k3s.io/installation/configuration
- Tailscale auth keys: https://tailscale.com/kb/1085/auth-keys
- Tailscale OAuth clients: https://tailscale.com/kb/1215/oauth-clients
- Tailscale Terraform provider: https://tailscale.com/kb/1210/terraform-provider
- Tailscale pricing change (April 2026): https://tailscale.com/blog/pricing-v4
