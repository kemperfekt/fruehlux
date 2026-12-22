# Hypotheses

- **Purpose:** The bets behind fruehlux: the effect we expect and the simplest way to check it.
- **Status:** Current
- **Date:** 2026-12-22 (last change)

Hypotheses steer the work; measured figures ([`outcome-kpis.md`](outcome-kpis.md), [`quality.md`](quality.md)) provide the evidence. Each hypothesis describes an effect of the platform, not whether it can be built. At its review point, the result is recorded with the date and source of the evidence.

Status: **open** (being tested), **confirmed**, **refuted**, **withdrawn** (could not be tested, or no longer relevant). The same four statuses are used in every project.

## Register

### F1 — The platform largely runs itself

| | |
| --- | --- |
| **Statement** | Agents and automation handle the operating tasks of the platform (updates, deliveries, alerts, faults); a human hardly has to decide or step in. |
| **Evidence and review point** | Human interventions per month and the share of operating tasks done without a manual step, while availability stays at 99 % or more over 30 days. Reviewed monthly from the start of the monitoring (story 8). |
| **Status** | Open |
| **Result** | — |
| **Note** | The original idea behind fruehlux. Not reached yet. |

### F2 — Applications get privacy and security controls from the platform

| | |
| --- | --- |
| **Statement** | Applications on the platform receive privacy and security controls centrally and do not have to build them themselves. |
| **Evidence and review point** | Controls that the platform provides for every application and that are shown to work (for example TLS, log retention, secrets handling, security headers), and what each application still has to add ([`platform-contract.md`](platform-contract.md)). Reviewed with every new application. |
| **Status** | Open |
| **Result** | — |
| **Note** | Added later, on 2026-12-22; it carries on the first idea of a platform that makes regulation easy to use. |
