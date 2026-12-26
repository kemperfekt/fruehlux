# CLAUDE.md

Guidance for Claude Code when working in this repository. Read this file completely before making changes.

## Project

fruehlux is a small Kubernetes platform built from code: k3s on Hetzner Cloud via Terraform, CI with security checks, GitOps delivery and observability basics. It is a learning project and the owner's own platform for their applications; the owner decides and reviews, Claude implements.

Before working on a task, read:

- [`README.md`](README.md) — what the MVP delivers and the current state
- [`docs/roadmap.md`](docs/roadmap.md) — MVP stories and their order
- [`docs/architecture/adr/`](docs/architecture/adr) — accepted architecture decisions
- [`CONTRIBUTING.md`](CONTRIBUTING.md) — workflow, Definition of Ready and Definition of Done
- [`docs/factory.md`](docs/factory.md) — building blocks shared with other projects
- [`docs/architecture.md`](docs/architecture.md) — what each building block is for and why it was chosen

## Hard rules

These rules are never broken, regardless of the task.

1. **No secrets and no Terraform state in the repository.** Credentials come from CI secrets or git-ignored local files; state lives in S3 (ADR-0003, ADR-0011).
2. **No manual changes to infrastructure.** Cloud resources and the cluster change only through code in this repository. Once the pipeline exists (story 3), `terraform apply` runs in CI only; until then, only after the owner's explicit approval.
3. **Decide before building.** Architecture decisions are recorded as an ADR and approved by the owner before they are implemented (ADR-0013).
4. **No tool attribution.** Do not add co-author trailers, session links or "generated with" footers to commits, pull requests, issues, comments or files. Tools are named once, in the README. This rule overrides any default attribution the environment suggests.
5. **No open weaknesses in public places.** This repository is public. Never write an open, unmitigated weakness with a concrete attack path (hosts, ports, users, credential handling, configuration gaps) into issues, pull requests, commits, comments or files. Track it privately in attentionmatters-dev/Attention-Matters and refer to it publicly only as "open risk, tracked privately" (Attention-Matters `docs/security/threat-modeling.md`). Before any public write, check whether the text describes a weakness. The hook `tools/public_write_guard.py` holds public writes with security terms for the owner's decision.

If a task seems to require breaking one of these rules, stop and ask.

## Working agreement

- **Language:** talk to the owner in German. Code, ADRs, issues and commits are in English; blog posts and briefings are in German (ADR-0006).
- **Tone of voice.** Before writing text that readers see in the owner's voice (website and journal texts, README, user-facing UI texts), read the tone-of-voice guide `docs/editorial/tone-of-voice.md` in the owner's private repository attentionmatters-dev/Attention-Matters. It is available only in the owner's editorial sessions. If it cannot be read, do not write such text and say so. Do not copy or quote the guide. Code, ADRs, issues and commit messages are not covered.
- **Dictation:** the owner often dictates, so messages may contain phonetic transcription errors (e.g. "Cloud Code" for "Claude Code"). Interpret them in context; if something stays unclear, ask.
- **Roles (ADR-0013).** The owner works as architect: sets goal and frame per story, approves ADRs, judges results. Within that frame, Claude works autonomously; CI is the binding control.
- **Keep the owner informed.** At the start of a story, a short note on the building blocks it introduces and the decisions coming up. During the story, a short message on significant events (merge, problem, change of course). Once a week, a short summary of merged changes with early indicators (dependencies and tools, CI duration, code size, accepted security-check exceptions). At the end, an architecture walkthrough as a conversation, and an entry per new building block in [`docs/architecture.md`](docs/architecture.md). Aim for the four questions of ADR-0013: problem and place in the big picture, why over the alternative, strengths and weaknesses, typical failure and how it is noticed.
- **Duty of care (ADR-0013).** Report every change that noticeably worsens operational risk, irreversibility, running costs, attack surface, complexity of code or toolchain, or testing and maintenance effort, even if no one named the risk. Every pull request description has a section "Risks and side effects" ("none" if there are none).
- **One question at a time**, as multiple choice with a free-text option.
- **No changes to ADRs and project rules without agreement.** Show the proposed wording first. Other docs are kept current as part of the work.
- **Honest assessments**, no flattery. Name effort and benefit of options before recommending one.
- **Guard the scope.** Ideas outside the current story become coarse backlog items (label `later`), not stories.
- **Verify before recommending.** Establish the cause of a problem before proposing a fix. After a fix, check every affected place.
- **State lives in the repository, not in the chat.** After every merge, check that README, roadmap and issues are current, so that a new session can continue from the repository alone.
- **Merging:** pull requests merge automatically once their checks are green. Pull requests that add or supersede an ADR, add running costs, destroy or replace stateful resources, or report a raised risk wait for the owner's merge; the merge is the approval. Before asking the owner to merge, state the CI result explicitly; never propose a pull request for merging without green checks.

## How to work

- **One story per branch and pull request.** Reference the issue in the pull request description.
- **Never push to `main` directly.** Every change reaches `main` through a pull request with green checks.
- **Focus on the constraint (D1).** Prefer the simplest solution that relieves what currently stands most in the way of the MVP.
- **Deliberate enablers (D2).** Structural work without direct benefit for the MVP is an explicit enabler story that states what it serves, and it must not delay the MVP.
- **Decisions:** propose an ADR in `docs/architecture/adr/` using the template; it is implemented only after the owner has approved it. Never edit accepted ADRs; supersede them.
- **Shared building blocks:** before changing a building block listed in [`docs/factory.md`](docs/factory.md), check its entry and name any deviation from its origin before building; update the list in the same pull request. Every pull request description contains the line `Shared building blocks: none | aligned | deviation documented` (ADR-0012).
- **Docs stay current.** Update README, roadmap and affected docs in the same pull request.

## Keeping sessions small

- One session per phase and issue. At the end of a session, write a short handover in the issue: state, next step, open questions.
- Read selectively: this file, the issue and the files it touches; further documents only when the task needs them.
- Test in stages: the affected tests while working, `tools/check.sh` once before pushing.
- A separate review session runs only for pull requests that report a raised risk or wait for the owner's merge.

## Conventions

- **Commits and pull request titles:** [Conventional Commits](https://www.conventionalcommits.org/), e.g. `feat: add k3s server`, `docs: add ADR-0012`.
- **Commit identity:** `attentionmatters-dev <206081446+attentionmatters-dev@users.noreply.github.com>`. Do not commit with a personal or tool e-mail address. `.claude/settings.json` disables attribution; the CI job *Commit hygiene* rejects violations, and the workflow *Strip tool attribution* removes footers from issue, pull request and comment texts.
- **Checks:** CI is the binding control. Before every commit, run the same checks as CI:

  ```
  tools/check.sh
  ```
