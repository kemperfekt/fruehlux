---
title: "ADR-000: AI-Assisted Learning with Human Competence as Primary Outcome"
date: 2026-02-18
status: Superseded by ADR-0010
---

## Context

fruehlux is built with AI assistance. The risk inherent in this approach is that AI
accelerates output without building the underlying competence required to take
professional responsibility for the work delivered to clients.

## Decision

AI is used as a thinking partner and accelerator, not as a replacement for
understanding. Every User Story requires two mandatory acceptance criteria before
it can be closed:

**Definition of Done (DoD)** confirms that the output was built correctly.
It answers: Was the infrastructure provisioned? Does the toolchain return valid
output? Is the pipeline green?

**Definition of Grown (DoG)** confirms that the Engineer who built it has
internalized the underlying competence. It answers three questions:
- Reproducibility: Can this be set up independently, without AI assistance?
- Transferability: Can the concept be extended, alternatives be evaluated,
  and trade-offs be explained?
- Fault competence: When something breaks, can the error be diagnosed and
  resolved without AI providing the answer?

Both criteria are equal in weight. A Story that fulfills DoD but not DoG
is not closed.

## Consequences

- Progress is deliberately slower but competence is verifiable
- Every deliverable can be explained and defended in a technical review
- AI usage is transparent and intentional, never a shortcut that bypasses understanding
- Velocity is explicitly subordinate to competence at all times
- This principle takes precedence over all other decisions in this project
