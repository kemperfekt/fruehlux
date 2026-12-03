# ADR-0006: Project Language Policy

## Status

Accepted

## Date

2026-02-19

## Context

fruehlux targets a professional, international audience in regulated environments. All technical artifacts — code, configuration, documentation, ADRs, GitHub Issues, commit messages, and pull request descriptions — must be readable and credible to engineers and decision-makers who may not speak German. Consistency in language also reduces cognitive overhead when switching between artifact types during development.

At the same time, the project's blog serves a different purpose: it documents the learning journey for a German-speaking audience, and reaches a local German-speaking community. Enforcing English here would reduce authenticity and reach without adding value.

A third context exists: the Learning Gate sessions (see ADR-0005) are personal, pedagogical, and conversational in nature. Restricting these to English would create unnecessary friction in a context where learning fluency matters more than artifact consistency.

## Decision

The project uses English as the default language for all technical and governance artifacts. This includes without exception:

- Source code and comments
- Configuration files and IaC
- GitHub Issues, pull request titles and descriptions
- Commit messages
- ADRs
- README and all repository documentation

German is used exclusively in:

- Blog posts published under `content/posts/`
- Learning Gate sessions (Prep-Learning and DoG review conversations)

No other exceptions are defined. If a new artifact type is introduced, it defaults to English unless explicitly added to the German exception list via a revision of this ADR.

## Consequences

- All technical artifacts are internationally legible from day one, supporting the project's market-readiness goal.
- The blog retains its intended voice and audience without compromising repository professionalism.
- Contributors or reviewers (current or future) can navigate the repository without language as a barrier.
- The language boundary is explicit and enforceable — there is no ambiguity about which context uses which language.

## Alternatives Considered

- **German throughout**: Reduces friction during development but limits credibility and reach for a project with market ambitions.
- **English throughout including blog**: Increases consistency but reduces blog authenticity and may limit the target readership for public learning documentation.
- **No defined policy**: Creates drift over time, particularly in commit messages and issue descriptions, which are the artifacts most likely to default to the author's native language under time pressure.
