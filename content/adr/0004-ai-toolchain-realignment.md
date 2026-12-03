---
title: "ADR 0004: AI Toolchain Realignment – From Gemini to Claude"
date: 2026-02-18
tags: ["Architecture", "AI-Tools", "Workflow", "Toolchain"]
---

# ADR 0004: AI Toolchain Realignment

## Status
Accepted

## Context
The project phases of strategy, structuring, and initial planning were carried out with Gemini.
As the project scope increased and the focus shifted from planning to implementation, systematic
limitations became apparent: context loss in long conversations, replacement of project-specific
decisions with generic patterns, and repetition of already completed points.

Important limitation: the hallucinations that occurred were recognizable — an underestimated
quality factor. Undetected hallucinations are the real risk in AI-assisted workflows. Gemini
successfully completed the strategy phase.

## Decision
Switch to Claude (Anthropic) as the primary AI tool for the implementation phase.
Two-tool model:

- **Claude (Web):** Strategy, architectural decisions, documentation, review
- **Claude Code (CLI):** Implementation directly in the repository, with CLAUDE.md as
  persistent project memory

## Consequences
- **Positive:** Lower hallucination rate in technical reasoning; direct repo integration via
  Claude Code; CLAUDE.md as a stable context anchor replaces ephemeral chat memory
- **Negative:** Onboarding effort; context transfer of existing work required; ongoing costs
  (Claude Pro / API)
- **Neutral:** Gemini remains an option for tasks requiring very large document context
