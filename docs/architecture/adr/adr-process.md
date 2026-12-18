# ADR Process – fruehlux

## 1. Purpose

Architecture Decision Records (ADRs) document decisions that shape the fruehlux platform in a lasting way. They create an auditable trail of why things are built the way they are — not just what was built. This is essential for regulated environments where decisions must be defensible, transferable, and reviewable.

---

## 2. ADR-Worthy Trigger

A decision warrants an ADR when it meets one or more of the following criteria:

- It affects the architecture, toolchain, or platform in a lasting way
- It involves a meaningful trade-off between alternatives
- It will be questioned later — by a client, auditor, or team member
- It overrides or supersedes a previous decision
- It establishes a principle or standard that governs future work

Operational decisions, minor configuration choices, and reversible tweaks do not require an ADR. When in doubt: if you would need to explain the reasoning in a client engagement, document it.

An ADR is created before or immediately after the decision is made — not retrospectively to justify a completed implementation.

---

## 3. Process

1. **Trigger identified** — A decision meets the criteria above
2. **Draft created** — New file using `adr-template.md`, status set to `Proposed`
3. **Options documented** — All considered alternatives are captured honestly
4. **Decision made** — Reasoning and criteria documented, status set to `Accepted`
5. **Linked** — Related GitHub Issues and ADRs are referenced
6. **Committed** — ADR is committed to `docs/architecture/adr/` and pushed

If an accepted ADR is later superseded, its status is updated to `Superseded by ADR-XXXX`. The original content is never rewritten.

---

## 4. Template

All ADRs use the standard template at `docs/architecture/adr/adr-template.md`.

---

## 5. Existing ADRs

ADRs created before this process was formally established (ADR-0000 through ADR-0006) are accepted as-is. They follow a reduced structure (Context – Decision – Consequences) and are not retroactively reformatted. The full template applies to all ADRs from this point forward.

---

## 6. Naming Convention & Location

- **Location:** `docs/architecture/adr/`
- **Filename:** `adr-{XXXX}-{kebab-case-title}.md` — e.g. `adr-0007-remote-state-management.md`
- **Numbering:** Sequential, zero-padded to four digits
- **Title:** Short, decision-focused — what was decided, not what was considered
