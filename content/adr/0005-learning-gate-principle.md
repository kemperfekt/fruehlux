# ADR-0005: Learning Gate Principle

## Status

Superseded by ADR-0010

## Date

2026-02-19

## Context

fruehlux is simultaneously a learning project and a market-facing platform. Every User Story represents not only a technical deliverable but an opportunity to build genuine, transferable competence. Without a formal gate, there is a risk of building things that work without understanding why they work — producing a functional platform but a fragile engineer.

The project already defines a dual acceptance criterion through DoD and DoG (see ADR-0000). The Learning Gate operationalizes this for the *build phase*: it governs when work on a story may begin, not only when it may close.

The concept is directly analogous to Policy-as-Code in a CI/CD pipeline. Just as a deployment is blocked until infrastructure satisfies defined policies, a Story is blocked until the engineer satisfies a defined knowledge baseline. The shift-left principle applies equally: knowledge gaps are cheaper to close before building than after.

## Decision

Work on a User Story may not begin until a Prep-Learning session has been completed for that story. The session must cover:

- The core concepts underlying the story's technical scope
- The most relevant use cases and failure modes
- Sufficient understanding to make intentional decisions during implementation

Completion of the Prep-Learning session is self-certified by the engineer and documented as a comment on the GitHub Issue before the issue moves to *In Progress*.

Before a story is closed, an independent review session is conducted to assess whether the engineer can reproduce, explain, and troubleshoot the work without AI assistance. This maps to the DoG dimensions defined in ADR-0000: Reproducibility, Transferability, and Fault Competence.

The Learning Gate is enforced per story, not per epic. If multiple stories are worked in parallel, each requires its own Prep-Learning session. Overlapping concepts are acknowledged and cross-referenced but do not exempt a story from its own gate.

The Prep-Learning session format is intentionally separate from the build environment — a dedicated learning context, not a build assistant. Its purpose is to teach foundations and use cases, not to produce answers to DoG questions. DoG questions are generated at closure time, not during preparation.

## Consequences

- Stories will not begin until foundational knowledge is established, which will slow initial throughput but increase confidence and retention.
- The engineer develops genuine competence incrementally, aligned with the build sequence, rather than accumulating deferred learning debt.
- The Learning Gate creates a traceable record of when and how knowledge was acquired — a credible narrative for the project's public documentation and eventual market positioning.
- Perspectively, the Learning Gate model is a candidate for productization as part of Epic 5: a structured, knowledge-gated path through a regulated-environment platform for other engineers.

## Alternatives Considered

- **No gate, learn as you go**: Faster start, but risks building without understanding. Violates the DoG principle at its root.
- **Learning at story closure only**: Shifts all knowledge work to the end, reducing the connection between theory and practice during the build. Less effective pedagogically.
- **Single upfront learning sprint for all epics**: Disconnects learning from implementation context too far. Retention suffers without proximate application.
