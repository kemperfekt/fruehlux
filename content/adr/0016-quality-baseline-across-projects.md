---
title: "ADR-0016: A shared quality baseline across projects"
date: 2026-12-08
status: Proposed
---

# ADR-0016 – A shared quality baseline across projects

**Status:** Proposed
**Date:** 2026-12-08
**Author:** kemperfekt

---

## 1. Context

The author develops three projects in the same way: fruehlux (platform), DogBot (RAG application) and Klarflux (workflow automation with Google). All three are delivered agentically: the owner sets goal and frame, approves decisions and judges results; the owner does not review code (ADR-0013, Klarflux spike 0010). CI is the binding control.

This works only as far as the frame and the checks reach. A review of the three repositories in December 2026 found that the process is mature (hard rules, ADRs, duty of care, shared building blocks), but four gaps remain:

1. **Quality goals are implicit.** Principles and the duty of care exist, but no project states which quality attributes matter most and how they are measured. Performance, for example, is not defined anywhere. An agent cannot meet a target that is not written down, and the owner cannot judge a result against one.
2. **Supply chain.** Klarflux and DogBot do not scan dependencies for known vulnerabilities. Third-party GitHub Actions are pinned by tag, not by commit, in all three projects, while agents merge on green checks.
3. **Architecture erosion is checked by instruction only.** Klarflux defines warning signs (a module beyond 300 lines, a change touching more than two modules), but no check enforces them.
4. **Session cost is uneven.** Klarflux has rules that keep agent sessions small; fruehlux and DogBot do not. Long sessions, large instruction files, reflexive review sessions and full evaluation runs on every change cost credits and API budget without adding quality.

The three projects differ in what quality means: the platform is judged by security, reproducibility, cost and operability; the applications by the correctness and usefulness of what they produce. A single list of quality goals would fit none of them.

---

## 2. Options Considered

### Option A – Each project closes its gaps on its own
No shared anchor. Little coordination, but the same gaps are solved three times and drift again.

### Option B – A shared baseline here, project-specific quality goals in each repository
This ADR fixes what every project has (the baseline); each project writes down its own quality goals. Distribution follows ADR-0012: the baseline items are shared building blocks in `docs/factory.md`. Little extra effort; consistent with the decision to defer a template.

### Option C – A template repository now
Extract the baseline into a "software factory" template. Clean, but ADR-0012 deliberately defers this until after the MVP, and the conventions are still changing.

---

## 3. Decision

**Chosen option:** Option B – A shared baseline here, project-specific quality goals in each repository

### 3.1 Quality goals per project

- Every project keeps `docs/quality.md` with three to five prioritised quality goals.
- Each goal states a scenario, a measure, a threshold and where it is checked: CI, evaluation, monitoring, or a named review point. A goal without an automated check is marked as a gap, with the reason.
- A story names the quality goals it affects in its acceptance criteria. Every pull request contains the line `Quality goals: none | <goal IDs> checked`.
- Starting points (each project decides its own list):
  - **fruehlux:** security, reproducibility (create and destroy from code, drift check), running costs (budget alarm), operability (alert, runbook).
  - **DogBot:** answer quality (test set), robustness against prompt injection and off-topic input, latency and cost per conversation.
  - **Klarflux:** completeness and precision of the qualification (nothing relevant missed, nothing irrelevant kept), privacy, a daily run that can be repeated safely, budget cap.

### 3.2 Supply-chain baseline

- Every project scans its dependencies for known vulnerabilities in CI. The scanner is Trivy, installed pinned and checksum-verified as in fruehlux (`tools/install_tools.sh`).
- Third-party GitHub Actions are pinned to a full commit SHA, with the version as a comment; Dependabot keeps them current.
- Workflows declare minimal permissions; checkouts do not persist credentials unless a step needs them.

### 3.3 Erosion checks

- A CI check flags source files beyond 300 lines (from Klarflux D1). Exceptions are listed explicitly with a reason.
- Where an ADR defines a boundary between parts of an application (for example the seams in Klarflux P6, or DogBot ADR-002), the project enforces it with an import rule in CI instead of relying on instruction.

### 3.4 Session economy

- The rules of Klarflux "Keeping sessions small" become a shared building block: one session per phase and issue, a handover in the issue, selective reading, tests in stages and full checks once before pushing.
- `CLAUDE.md` holds the hard rules and points to further documents; process detail lives in `CONTRIBUTING.md` and is read when needed. Target size: about 6 KB.
- A separate review session runs only for pull requests that report a raised risk or wait for the owner's merge.
- Dependabot updates are grouped weekly; patch and minor updates merge automatically on green checks.

### 3.5 Cost of model evaluations

- Applications that call a model run a small smoke set on pull requests that change prompts, knowledge or model (path filter). The full set runs on demand and before a story with user-facing behaviour is accepted.
- Evaluation reports state cost and latency besides quality.

### 3.6 Rollout

- Supply chain (3.2) is closed in each project with one enabler story, because agents merge on green checks and the gap is a security risk.
- Everything else is adopted as a by-product of the next story that touches the affected files (ADR-0012).
- `docs/factory.md` lists each baseline item with its origin.

---

## 4. Consequences

**Positive:**
- The owner can judge results against written targets instead of impressions.
- Agents know which qualities have priority and get feedback from checks, not from review.
- Known vulnerabilities and unpinned actions no longer pass unnoticed.
- Credits and API budget go into building, not into long sessions and repeated full runs.

**Negative / Trade-offs:**
- Three `quality.md` files to keep current.
- Pinning by SHA makes workflow files less readable; Dependabot pull requests become more frequent, which grouping offsets.
- The line-count check produces occasional justified exceptions.

**Risks:**
- Quality goals are written once and then ignored. The line in every pull request and the review at the end of a story make this visible.
- A smoke set misses a regression that the full set would find. The full set before acceptance catches it before the owner merges.

---

## 5. References

- ADR-0012 (shared building blocks)
- ADR-0013 (owner as architect, agentic delivery)
- Klarflux principles D1, P6, P7 and "Keeping sessions small"
- DogBot ADR-002, ADR-005
