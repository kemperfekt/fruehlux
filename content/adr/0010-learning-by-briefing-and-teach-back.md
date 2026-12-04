---
title: "ADR-0010: Learn by briefing and teach-back instead of quiz gates"
date: 2026-12-02
status: Superseded in part by ADR-0013
---

# ADR-0010 – Learn by briefing and teach-back instead of quiz gates

**Status:** Superseded in part by ADR-0013
**Date:** 2026-12-02
**Author:** kemperfekt
**Supersedes:** ADR-0000, ADR-0005

---

## 1. Context

ADR-0000 and ADR-0005 required a prep-learning session before each story and a Definition of Grown assessment before closing it, aiming at reproducing the work without AI assistance. In practice the multiple-choice assessments were laborious and did not lead to lasting understanding.

The working mode has also changed: Claude implements, the author decides and reviews at the level of architecture. The goal is not to set everything up by hand, but to understand each technology well enough to give the right instructions, to explain why it was chosen, and to take decisions when something breaks in operation or needs to evolve.

---

## 2. Options Considered

### Option A – Briefing and teach-back
Before a story, a one-page briefing per technology: what it is for, what is special about it, what to watch out for, how it works with the rest, alternatives and why we choose it. Then a short conversation in which the author explains it in plain words and gaps are named. After the build, an architecture walkthrough with a short "how to explain it" summary. One incident drill at the end of the MVP. About 30–45 minutes per story.

### Option B – Briefing only
As A without the conversation. About 15 minutes, but felt understanding is never checked.

### Option C – Briefing, teach-back and an incident drill per story
Strongest preparation for operation, about one hour more per story.

---

## 3. Decision

**Chosen option:** Option A – Briefing and teach-back

Explaining in one's own words and applying knowledge to real cases retain better than recognising answers in a quiz. The briefing and the walkthrough become the German blog post for the story, so there is no double effort. Code reviews by the author are the exception, for particularly important changes.

Learning before building remains a gate: implementation of a story starts after its briefing and teach-back.

---

## 4. Consequences

**Positive:**
- Less effort per story, more lasting understanding.
- The author can explain and defend each decision.
- Learning material and blog content are the same artefact.

**Negative / Trade-offs:**
- The author is no longer expected to reproduce the work without AI assistance.

**Risks:**
- Teach-back can stay superficial if gaps are not named honestly. The incident drill at the end of the MVP checks understanding under realistic conditions.

---

## 5. References

- ADR-0000, ADR-0005 (superseded)
- ADR-0006 (language policy: learning sessions and blog in German)
