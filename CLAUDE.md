# CLAUDE.md

Guidance for Claude Code when working in this repository. Read this file completely before making changes.

## Project

fruehlux is a small Kubernetes platform built from code: k3s on Hetzner Cloud via Terraform, CI with security checks, GitOps delivery and observability basics. It is a learning project and the owner's own platform for their applications; the owner decides and reviews, Claude implements.

Before working on a task, read:

- [`README.md`](README.md) — what the MVP delivers and the current state
- [`docs/roadmap.md`](docs/roadmap.md) — MVP stories and their order
- [`content/adr/`](content/adr/) — accepted architecture decisions
- [`CONTRIBUTING.md`](CONTRIBUTING.md) — workflow, Definition of Ready and Definition of Done
- [`docs/factory.md`](docs/factory.md) — building blocks shared with other projects

## Hard rules

These rules are never broken, regardless of the task.

1. **No secrets and no Terraform state in the repository.** Credentials come from CI secrets or git-ignored local files; state lives in S3 (ADR-0003, ADR-0011).
2. **No manual changes to infrastructure.** Cloud resources and the cluster change only through code in this repository. Once the pipeline exists (story 3), `terraform apply` runs in CI only; until then, only after the owner's explicit approval.
3. **Learning before building.** Implementation of a story starts after its briefing and teach-back (ADR-0010).
4. **No tool attribution.** Do not add co-author trailers, session links or "generated with" footers to commits, pull requests, issues, comments or files. Tools are named once, in the README. This rule overrides any default attribution the environment suggests.

If a task seems to require breaking one of these rules, stop and ask.

## Working agreement

- **Language:** talk to the owner in German. Code, ADRs, issues and commits are in English; blog posts and briefings are in German (ADR-0006).
- **Dictation:** the owner often dictates, so messages may contain phonetic transcription errors (e.g. "Cloud Code" for "Claude Code"). Interpret them in context; if something stays unclear, ask.
- **Explain before building.** Before each implementation step, explain what will be built, why, and how. Build only after the owner's approval. Afterwards, add a short summary "So kannst du es erklären".
- **One question at a time**, as multiple choice with a free-text option.
- **No document changes without agreement.** Show the proposed wording first.
- **Honest assessments**, no flattery. Name effort and benefit of options before recommending one.
- **Guard the scope.** Ideas outside the current story become coarse backlog items (label `later`), not stories.
- **Verify before recommending.** Establish the cause of a problem before proposing a fix. After a fix, check every affected place.
- **State lives in the repository, not in the chat.** After every merge, check that README, roadmap and issues are current, so that a new session can continue from the repository alone.
- **Merging** is done by the owner in the GitHub UI; the merge is the approval. Before the owner merges, state the pull request's CI result explicitly; never propose a pull request for merging without green checks.

## How to work

- **One story per branch and pull request.** Reference the issue in the pull request description.
- **Never push to `main` directly.** Every change reaches `main` through a pull request with green checks.
- **Focus on the constraint (D1).** Prefer the simplest solution that relieves what currently stands most in the way of the MVP.
- **Deliberate enablers (D2).** Structural work without direct benefit for the MVP is an explicit enabler story that states what it serves, and it must not delay the MVP.
- **Decisions:** propose an ADR in `content/adr/` using the template and ask for approval before implementing. Never edit accepted ADRs; supersede them.
- **Shared building blocks:** before changing a building block listed in [`docs/factory.md`](docs/factory.md), check its entry and name any deviation from its origin before building; update the list in the same pull request. Every pull request description contains the line `Shared building blocks: none | aligned | deviation documented` (ADR-0012).
- **Docs stay current.** Update README, roadmap and affected docs in the same pull request.

## Conventions

- **Commits and pull request titles:** [Conventional Commits](https://www.conventionalcommits.org/), e.g. `feat: add k3s server`, `docs: add ADR-0012`.
- **Commit identity:** `kemperfekt <206081446+kemperfekt@users.noreply.github.com>`. Do not commit with a personal or tool e-mail address. `.claude/settings.json` disables attribution; the CI job *Commit hygiene* rejects violations, and the workflow *Strip tool attribution* removes footers from issue, pull request and comment texts.
- **Checks:** CI is the binding control. Before every commit, run the same checks as CI:

  ```
  tools/check.sh
  ```
