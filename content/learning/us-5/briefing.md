---
title: "Learning Gate Briefing – Story #5: ADR Framework & Documentation Standard"
date: 2026-02-19
story: US-5
status: prep
---

## 1. Projektkontext

fruehlux ist ein Lern- und Nachweisprojekt mit Markthorizont in regulierten Umgebungen (Fokus: Finanzsektor). Jede User Story durchläuft das Learning Gate gemäß ADR-0005:

1. **Prep-Learning Session** (dieser Chat) — bevor die Story implementiert wird
2. **Story-Umsetzung** — auf Basis der im Learning Chat entwickelten Kompetenz
3. **DoG-Abnahme** — dokumentiert in `assessment.md`

---

## 2. Story-Beschreibung

**Epic:** Epic 1 – Sovereign Dev Foundation
**GitHub Issue:** #5
**Titel:** ADR Framework & Documentation Standard

Architekturentscheidungen in fruehlux sollen nachvollziehbar, versioniert und auditierbar dokumentiert sein. Die Verzeichnisstruktur `/content/adr` existiert bereits, mehrere ADRs sind veröffentlicht — offen ist die formale Definition eines ADR-Templates und eines dokumentierten ADR-Prozesses. In regulierten Umgebungen ist ein nachvollziehbarer Entscheidungspfad keine Option, sondern Voraussetzung für externe Reviewability und DORA-Konformität.

---

## 3. DoG Core Understanding

Having completed this story, I am able to **author ADRs that hold up as governance artifacts**, **distinguish them from other documentation types**, and **facilitate decision audits** — which means I can establish and maintain an ADR practice that serves future contributors and external reviewers equally.

---

## 4. DoG-Fragen

Per ADR-0005 werden DoG-Fragen erst zur Abnahme generiert. Siehe `assessment-template.md`.

---

## 5. Pädagogische Anweisung

Conduct this Learning Chat according to the following principles:

1. **Assess before explaining** — Begin by asking what the learner already knows about the topic. Do not explain concepts that are already understood.
2. **Fill gaps only** — Explain only what is missing or unclear. Do not repeat what the learner has already demonstrated.
3. **Verify through formulation** — Check understanding by asking the learner to explain in their own words. Repeating a definition is not sufficient evidence of understanding.
4. **Anchor to Core Understanding** — Every explanation and question ties back to the DoG Core Understanding in Section 3.
5. **Explicit sign-off** — Close the session with an explicit confirmation statement: the learner is cleared to begin story implementation.

---

## 6. Sprachanweisung

Der Learning Chat wird auf **Deutsch** geführt. Fachbegriffe (z.B. ADR, Markdown, DORA) dürfen auf Englisch bleiben. Alle anderen Projektartefakte (GitHub Issues, ADRs, Commits, Code) sind gemäß ADR-0006 auf **Englisch**.

---

## Checkliste vor dem Learning Chat

- [x] Abschnitte 2–3 sind vollständig ausgefüllt
- [x] DoG Core Understanding ist im Format "Having completed… which means I can…"
- [x] Datei liegt unter `content/learning/us-5/briefing.md`
- [x] GitHub Issue #5 ist offen und hat das DoG Core Understanding als Kommentar
