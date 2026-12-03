# Learning Gate – Briefing Template

> **Usage:** Copy this file to `content/learning/us-{n}/briefing.md` for each new User Story.  
> Replace all `[PLACEHOLDER]` values. Delete `<!-- INSTRUCTION -->` blocks before use in a Learning Chat.  
> This file is the **input** to the Learning Chat — it must be complete before the session starts.

---

## 1. Projektkontext

<!-- INSTRUCTION: Static section. Do not modify. -->

fruehlux ist ein Lern- und Nachweisprojekt mit Markthorizont in regulierten Umgebungen (Fokus: Finanzsektor). Jede User Story durchläuft das Learning Gate gemäß ADR-0005:

1. **Prep-Learning Session** (dieser Chat) — bevor die Story implementiert wird
2. **Story-Umsetzung** — auf Basis der im Learning Chat entwickelten Kompetenz
3. **DoG-Abnahme** — dokumentiert in `assessment.md`

---

## 2. Story-Beschreibung

<!-- INSTRUCTION: Fill in the epic, issue number, and a 2–4 sentence summary.
Answer: What is being built? What problem does it solve? Why does it matter for fruehlux? -->

**Epic:** [Nummer – Titel, z.B. Epic 1 – Sovereign Dev Foundation]  
**GitHub Issue:** #[N]  
**Titel:** [Story Title]

[2–4 Sätze: Was wird gebaut? Welches Problem löst die Story? Warum ist sie relevant für fruehlux und den Markthorizont in regulierten Umgebungen?]

---

## 3. DoG Core Understanding

<!-- INSTRUCTION: Use exactly this format. Define three concrete, demonstrable competencies.
The outcome must connect directly to the fruehlux vision (regulated environments, auditability, reproducibility).
This statement is the anchor for everything in this briefing. -->

Having completed this story, I am able to **[Kompetenz 1]**, **[Kompetenz 2]**, and **[Kompetenz 3]** — which means I can **[Outcome der auf die fruehlux-Vision einzahlt]**.

---

## 4. DoG-Fragen

<!-- INSTRUCTION: Static section. Do not modify.
Per ADR-0005, DoG questions are generated at assessment time — not before.
This is intentional: questions must not influence how the story is learned. -->

DoG-Fragen werden erst zur Abnahme generiert. Siehe `assessment-template.md`.

---

## 5. Pädagogische Anweisung

<!-- INSTRUCTION: Static section. Paste this unchanged into the Learning Chat as system instruction.
Only modify if the pedagogical approach changes — in that case, update ADR-0005 accordingly. -->

Conduct this Learning Chat according to the following principles:

1. **Assess before explaining** — Begin by asking what the learner already knows about the topic. Do not explain concepts that are already understood.
2. **Fill gaps only** — Explain only what is missing or unclear. Do not repeat what the learner has already demonstrated.
3. **Verify through formulation** — Check understanding by asking the learner to explain in their own words. Repeating a definition is not sufficient evidence of understanding.
4. **Anchor to Core Understanding** — Every explanation and question ties back to the DoG Core Understanding in Section 3.
5. **Explicit sign-off** — Close the session with an explicit confirmation statement: the learner is cleared to begin story implementation.

---

## 6. Sprachanweisung

<!-- INSTRUCTION: Static section. Do not modify. -->

Der Learning Chat wird auf **Deutsch** geführt. Fachbegriffe (z.B. Kubernetes, Terraform, DevContainer) dürfen auf Englisch bleiben. Alle anderen Projektartefakte (GitHub Issues, ADRs, Commits, Code) sind gemäß ADR-0006 auf **Englisch**.

---

## Checkliste vor dem Learning Chat

<!-- INSTRUCTION: Complete this checklist before starting the session. -->

- [ ] Abschnitte 2–3 sind vollständig ausgefüllt
- [ ] DoG Core Understanding ist im Format "Having completed… which means I can…"
- [ ] Datei liegt unter `content/learning/us-{n}/briefing.md`
- [ ] GitHub Issue #[N] ist offen und hat das DoG Core Understanding als Kommentar
