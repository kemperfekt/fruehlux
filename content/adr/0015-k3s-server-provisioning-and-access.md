---
title: "ADR-0015: Provision the k3s server with cloud-init and reach it over SSH"
date: 2026-12-06
status: Proposed
---

# ADR-0015 – Provision the k3s server with cloud-init and reach it over SSH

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

**Option F – VPN such as Tailscale.** No open management port, but a new service and account in the chain.

---

## 3. Decision

**Chosen options:** A – own Terraform with cloud-init, and D – SSH with key only, Kubernetes API closed.

A is the simplest solution that can be explained line by line and runs through plan, state and drift check. D keeps debugging possible from anywhere with a known, well-hardened service; E and F can follow if the SSH port causes trouble.

Details:

- **Server:** one CPX22 in Helsinki (`hel1`), Ubuntu 24.04, public IPv4 and IPv6. Server type and location are variables. A validation in code allows only types up to about 20 EUR a month, so a typo or a later change cannot multiply the cost unnoticed.
- **k3s:** installed by cloud-init with a pinned version (`INSTALL_K3S_VERSION`); the install script verifies the binary's checksum. Traefik, the built-in ingress, stays on for story 6.
- **No secrets in Terraform:** k3s generates its own cluster token on the server; the kubeconfig is read over SSH and never passes through Terraform or CI. Terraform only knows the owner's public SSH key, which is not secret.
- **Firewall:** a Hetzner Cloud firewall allows inbound SSH (22) and ICMP only. HTTP and HTTPS follow in story 6.
- **Budget alarm:** a cost alert in the Hetzner console at 25 EUR a month for the project (Hetzner offers no API for it, so it is a documented manual setting), and an AWS budget of 5 USD a month in `infra/aws-bootstrap`. Both send an e-mail; the address is passed as a variable and is not committed.

---

## 4. Consequences

**Positive:**
- Small, readable code; create and destroy run through the pipeline of ADR-0014.
- The state holds no secrets, so readable plans do not leak access.
- Costs are capped twice: by the allowed server types in code and by the alerts.

**Negative / Trade-offs:**
- About 17 EUR a month instead of 10–12 EUR as estimated in ADR-0009.
- Helsinki is in Finland, not in Germany; data stays in the EU with the same provider.
- 4 GB RAM is tight for observability in story 8; a lightweight stack is needed, or a larger type later.
- k3s and operating system upgrades are manual until a later story automates them; Ubuntu installs security updates automatically.
- The Hetzner cost alert is not managed as code.

**Risks:**
- An open SSH port attracts scans and brute force attempts. Key-only login makes them harmless; noticed in the server's auth log, later in observability.
- The chosen type may be unavailable at the moment of creation; the apply then fails with `resource_unavailable` and is retried or the type changed through a pull request.
- Replacing the server, for example to change cloud-init, destroys the cluster and everything in it. Until GitOps (story 5) recreates the workloads, such plans wait for the owner's merge.

---

## 5. References

- ADR-0009, ADR-0013, ADR-0014
- Hetzner Cloud prices: https://www.hetzner.com/cloud/regular-performance and https://www.hetzner.com/cloud/cost-optimized
- Hetzner billing FAQ (cost alerts): https://docs.hetzner.com/cloud/billing/faq/
- k3s installation options: https://docs.k3s.io/installation/configuration
