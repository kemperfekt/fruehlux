---
title: "ADR-0009: Run the platform on k3s on Hetzner Cloud"
date: 2026-12-02
status: Accepted
---

# ADR-0009 – Run the platform on k3s on Hetzner Cloud

**Status:** Accepted
**Date:** 2026-12-02
**Author:** kemperfekt

---

## 1. Context

The MVP (ADR-0008) needs a Kubernetes cluster that hosts a placeholder application and the project blog at a permanently reachable public URL, and later possibly a public Klarflux demo. The budget is below 30 EUR a month. All infrastructure must be managed as code. The existing foundation runs on AWS in eu-central-1 (Terraform state in S3, IAM).

Prices below were checked on 2026-12-01, exclude VAT and are rounded.

---

## 2. Options Considered

### Option A – Amazon EKS, on demand only
Control plane 0.10 USD per hour (about 73 USD a month), plus nodes and a load balancer: about 150–200 EUR a month if always on. Created only for building and demos, about 10–25 EUR a month. Strongest signal for AWS-centred customers and fits the existing foundation. No permanently reachable URL, each demo needs 15–20 minutes of setup, and a forgotten environment breaks the budget.

### Option B – k3s on one Hetzner Cloud server
One server (CX33 or CAX21) about 8.50–10.50 EUR plus an IPv4 address about 0.50 EUR: about 10–12 EUR a month, always on. Managed with the Terraform provider for Hetzner Cloud; state stays in the existing S3 backend. Running the control plane ourselves teaches more about Kubernetes internals. Hetzner is a German provider with data centres in Germany, which keeps data protection simple for a later demo with user data. Less common at large customers than EKS.

### Option C – Both in the MVP
B as the permanent home, plus EKS on demand from Terraform. About 12–20 EUR a month and 3–5 working days more.

---

## 3. Decision

**Chosen option:** Option B – k3s on one Hetzner Cloud server

The decisive criterion is a permanently reachable URL within budget. GitOps, Helm, observability and CI work the same on k3s and EKS, so the skills transfer. An EKS variant can follow after the MVP as a separate story.

---

## 4. Consequences

**Positive:**
- About 10–12 EUR a month, always online.
- Simple data protection position with a German provider.
- The AWS foundation stays in use as the Terraform state backend.

**Negative / Trade-offs:**
- A single server has no high availability; this is accepted for the MVP (ADR-0008).
- Operating k3s ourselves (upgrades, backups of cluster state) is our responsibility.
- Two cloud providers to manage credentials for.

**Risks:**
- Hetzner raised cloud prices in 2026 and some low-cost server types were reported as temporarily unavailable. Availability is checked before the build; a comparable type is used if needed.

---

## 5. References

- ADR-0008 (MVP scope)
- Amazon EKS pricing: https://aws.amazon.com/eks/pricing/
- Hetzner price adjustment: https://docs.hetzner.com/general/infrastructure-and-availability/price-adjustment/
