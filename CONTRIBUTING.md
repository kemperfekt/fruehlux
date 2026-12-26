# Contributing

This document describes how work flows from an idea to a merged change in fruehlux. It applies to human and AI-assisted contributions alike.

## Workflow overview

1. **Backlog:** The MVP stories are listed in the [roadmap](docs/roadmap.md). A story gets a GitHub issue when it starts; ideas outside the current story become coarse issues with the label `later`.
2. **Ready:** A story is implemented only when it meets the Definition of Ready. The owner sets goal and frame; the story is then delivered autonomously within that frame ([ADR-0013](docs/architecture/adr/0013-owner-as-architect-agentic-delivery.md)).
3. **Branch:** Create a short-lived branch from `main`.
4. **Pull request:** Open a pull request that references the issue (`Closes #12`) states whether it touches a shared building block ([ADR-0012](docs/architecture/adr/0012-shared-building-blocks.md)), states the affected quality goals in the line `Quality goals: none | <IDs> checked` ([`docs/quality.md`](docs/quality.md)), and has a section "Risks and side effects" ([ADR-0013](docs/architecture/adr/0013-owner-as-architect-agentic-delivery.md)), and answers the question "Does this change the threat model?" in the line `Threat model: unchanged | updated` ([threat model](docs/architecture/threat-model.md)).
5. **Merge:** Pull requests merge automatically with a squash merge once CI is green. Pull requests that add or supersede an ADR, add running costs, destroy or replace stateful resources, or report a raised risk wait for the owner's merge. Dependabot patch and minor updates merge automatically on green checks, except Terraform updates; major updates wait for a decision. `main` is always in a working state.

## Issue types

| Type | Purpose | Format |
| --- | --- | --- |
| **Story** | Moves the platform towards the MVP. | Outcome from the roadmap plus acceptance criteria |
| **Enabler** | Structural work without direct benefit for the MVP (principle D2). | What it enables, which constraint it serves, why it does not delay the MVP |
| **Bug** | Deviation from expected behaviour. | Steps, expected vs. actual behaviour |

## Definition of Ready

A story is ready when:

- [ ] Its outcome is clear and matches the roadmap.
- [ ] Acceptance criteria are written in Given/When/Then form and are testable.
- [ ] It is small enough for one pull request, or split into steps that each leave `main` working.
- [ ] Dependencies on other stories are known.
- [ ] Open questions that would change the solution are answered.
- [ ] New running costs are named and accepted by the owner.
- [ ] Architecture decisions the story needs are approved as ADRs; a new technology's ADR answers the four questions of ADR-0013 and has been discussed with the owner.

## Definition of Done

A story is done when:

- [ ] All acceptance criteria are met.
- [ ] All CI checks are green.
- [ ] The quality goals the story affects ([`docs/quality.md`](docs/quality.md)) are checked, and `docs/quality.md` is updated if a goal or a gap changed.
- [ ] Infrastructure created by the story can be created and destroyed from code.
- [ ] No secrets, state files or personal data are contained in code, docs or commit messages.
- [ ] Significant architecture decisions are recorded as an ADR.
- [ ] README, roadmap and affected docs are updated.
- [ ] [`docs/factory.md`](docs/factory.md) is updated if a shared building block changed.
- [ ] `docs/architecture/threat-model.md` is updated if a trust boundary, a kind of data, an external service or an access path changed.
- [ ] [`docs/architecture.md`](docs/architecture.md) has an entry for each new building block.
- [ ] The architecture walkthrough has taken place, and a short German blog post reports on the story in the owner's own words (first person, not addressed to the reader).

## Local development

Run the same checks as CI before every commit:

```
tools/check.sh
```

Install the local hooks once per clone; they run `tools/check.sh` before every commit and check the commit message:

```
pre-commit install --hook-type pre-commit --hook-type commit-msg
pre-commit run --all-files
```

CI is the binding control. Local hooks are an early warning only; in cloud sessions they usually do not run.

## Commit identity and hygiene

All commits use the anonymous GitHub identity of the repository owner:

```
git config user.name  "attentionmatters-dev"
git config user.email "206081446+attentionmatters-dev@users.noreply.github.com"
```

Commits, pull requests and issues contain no tool attribution (no co-author trailers, "generated with" footers or session links). The CI job *Commit hygiene* enforces this for every commit, together with anonymous author and committer addresses. Tools are named once, in the README. The workflow *Strip tool attribution* removes footers that development environments append to issue, pull request and comment texts; to clean all existing texts, run it manually (*Actions → Strip tool attribution → Run workflow*).

## Commit messages and pull request titles

We use [Conventional Commits](https://www.conventionalcommits.org/):

```
<type>(<optional scope>): <description>

[optional body]

[optional footer, e.g. Closes #12]
```

Common types: `feat`, `fix`, `docs`, `test`, `refactor`, `chore`, `ci`, `build`. Pull request titles follow the same format, because they become the commit on `main`; CI checks them. Commit messages are written in English.

## Architecture decisions

Significant decisions are proposed as ADRs in `docs/architecture/adr/` using the [template](docs/architecture/adr/adr-template.md), following the [ADR process](docs/architecture/adr/adr-process.md). Accepted ADRs are never edited; they are superseded.
