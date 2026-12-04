---
title: "ADR-0013: Owner works as architect, stories are delivered agentically"
date: 2026-12-04
status: Accepted
---

# ADR-0013 – Owner works as architect, stories are delivered agentically

**Status:** Accepted
**Date:** 2026-12-04
**Author:** kemperfekt
**Supersedes:** ADR-0010 in part (briefing and teach-back before each story, owner approval of each step and pull request)

---

## 1. Context

ADR-0010 made a briefing and teach-back per technology a gate before each story, and the working agreement asked for the owner's approval before each implementation step and for the owner to merge every pull request. In practice this made the owner the bottleneck: time went into approving individual steps whose details the owner does not need, while the decisions that shape the platform got no more attention than a one-line change.

The owner's strength has always been at the level of requirements, specification and solution design, not at writing code. With an AI assistant that implements, the scarce resource is no longer implementation capacity but clear goals, sound architecture decisions and the judgement to tell whether a result is right. Technology also changes faster than per-technology deep dives can keep up with; what lasts is understanding the concepts and how the parts fit together.

At the same time, the owner wants to stay in control and be able to explain every building block: what it is for, why it was chosen, and what its limits are.

---

## 2. Options Considered

### Option A – Keep step-by-step approval
Briefing and teach-back before each story, approval of each step, owner merges every pull request. Maximum visibility, but slow, and most approvals add no value because the owner cannot judge line-level detail anyway.

### Option B – Fully autonomous delivery
The owner sets the goal of a story; everything else, including architecture decisions, is decided and merged by the assistant. Fastest, but the owner loses control over decisions that are hard to reverse and cannot explain the platform.

### Option C – Owner as architect, agentic delivery with guardrails
The owner sets goal and frame per story and approves every architecture decision (ADR) before it is built. Within that frame the assistant works autonomously; CI is the binding control, and pull requests with green checks are merged without individual approval. The owner is kept informed throughout and walks through the architecture at the end of each story.

---

## 3. Decision

**Chosen option:** Option C – Owner as architect, agentic delivery with guardrails

The owner's role is to decide, specify and judge:

- **Decide:** approve each ADR before implementation. Decisions that are hard to reverse stay with the owner.
- **Specify:** give each story a goal and a frame (scope, constraints, acceptance criteria).
- **Judge:** assess results at the level of architecture, supported by CI, observability and the incident drill, not by reading every line.

The owner deliberately no longer approves individual implementation steps or pull requests, and no longer needs to know how to operate each tool in detail. Syntax and tool details are looked up when needed, together with the assistant.

**Guardrails.** Control moves from reviewing code to designing the frame around it:

- CI is the binding control; a pull request merges only with green checks on a protected `main`.
- Pull requests merge automatically once their checks are green, except pull requests that add or supersede an ADR, add running costs, destroy or replace stateful resources, or report a raised risk (see duty of care). Those wait for the owner's merge.
- Small, reversible steps: one story per branch, `main` always works, infrastructure can be created and destroyed from code.
- Minimal rights for agents: no cloud credentials in development sessions; `terraform apply` runs only in CI after merge, and the plan is visible on the pull request.
- Security checks in CI: formatting, validation, Checkov, Trivy and a secret scan.
- A budget alarm caps running costs.

**Duty of care.** The owner cannot list every risk in advance, so the frame is a principle, not a list. A change that noticeably worsens one of these dimensions must be reported, whether or not anyone named the specific risk:

- operational risk,
- irreversibility,
- running costs,
- attack surface,
- complexity of code or toolchain,
- testing and maintenance effort.

Every pull request description contains a section "Risks and side effects" that states such effects or says "none" as a deliberate statement. A pull request that reports a raised risk waits for the owner's merge, so the owner decides consciously whether to accept it.

**Detection.** Guardrails can have gaps, so what slips through must become visible:

- A scheduled drift check compares the real infrastructure with the code (`terraform plan`).
- Monitoring with at least one alert (story 8).
- A short weekly summary of merged changes for the owner, with early indicators: number of dependencies and tools, CI duration, code size, and accepted exceptions to security checks.
- Each gap found becomes a new check, so the same mistake cannot pass twice.

**Learning gates.** The owner keeps up with new technologies through two gates that do not slow delivery:

- **Decision gate:** a new technology enters only through an ADR that answers the four questions below. Before approving, the owner and the assistant go through it in a short conversation (about ten minutes).
- **Operations gate:** before the owner takes responsibility for operating the platform, there is a walkthrough, a runbook and an incident drill. For the MVP this is bundled in story 9.

**Communication.** Autonomy does not mean silence. The owner is kept informed so that the owner can explain each decision:

- At the start of a story: a short note on which building blocks it introduces and which decisions are coming.
- During a story: a short message when something significant happens, such as a merge, a problem or a change of course.
- At the end of a story: an architecture walkthrough as a conversation.
- A living overview in [`docs/architecture.md`](../../docs/architecture.md) states for each building block in a few sentences what it is for and why it was chosen.

**Level of understanding.** For each building block the owner can answer four questions:

1. Which problem does it solve, and where does it sit in the overall picture?
2. Why was it chosen over the alternative?
3. What are its strengths and weaknesses?
4. What typically goes wrong, and how is it noticed?

From ADR-0010 the following remains in force: the architecture walkthrough becomes the German blog post of the story. The incident drill at the end of the MVP is now part of the operations gate.

---

## 4. Consequences

**Positive:**
- Stories move at the speed of implementation and CI, not of approvals.
- The owner's time goes into decisions, specification and judgement, where it has the most effect.
- The overview and the walkthroughs keep the owner able to explain and defend the platform.

**Negative / Trade-offs:**
- Drift check, budget alarm and weekly summary are additional work in the stories they belong to.
- The owner no longer sees every change before it reaches `main`.
- The quality of results depends more directly on the quality of goals, frames and CI checks.
- Automatic merging requires auto-merge to be enabled for the repository.

**Risks:**
- An agent may not recognise a side effect. The principle, the mandatory section in every pull request and the trend indicators make this less likely, and the walkthrough at the end of a story asks what became more complex.
- Understanding can stay superficial if walkthroughs are skipped. The Definition of Done includes the walkthrough and the overview entry, and the incident drill checks understanding at the end of the MVP.
- A gap in CI lets a faulty change through unnoticed. The drift check, monitoring and weekly summary make such changes visible, and every gap found becomes a new check.

---

## 5. References

- ADR-0010 (superseded in part)
- ADR-0006 (language policy)
- ADR-0012 (shared building blocks)
- [`docs/architecture.md`](../../docs/architecture.md)
