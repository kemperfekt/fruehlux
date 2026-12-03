---
title: "Learning Gate Briefing – Story #2: Web Presence & Technical Manifesto"
date: 2026-02-19
story: US-2
status: prep
---

## 1. Projektkontext

fruehlux ist ein Lern- und Nachweisprojekt mit Markthorizont in regulierten Umgebungen (Fokus: Finanzsektor). Jede User Story durchläuft das Learning Gate gemäß ADR-0005:

1. **Prep-Learning Session** (dieser Chat) — bevor die Story implementiert wird
2. **Story-Umsetzung** — auf Basis der im Learning Chat entwickelten Kompetenz
3. **DoG-Abnahme** — dokumentiert in `assessment.md`

---

## 2. Story-Beschreibung

**Epic:** Epic 5 – Productized IaC & Market Readiness
**GitHub Issue:** #2
**Titel:** Web Presence & Technical Manifesto

fruehlux benötigt eine professionelle Web-Präsenz, die gleichzeitig als technisches Manifest dient. Hugo Extended wird mit dem PaperMod-Theme als Git-Submodule aufgesetzt, konfiguriert und mit dem veröffentlichten Vision-Post befüllt. Die Struktur muss modular sein, um künftige ADR-Sektionen und IaC-Showcases ohne Refactoring integrieren zu können. Im Kontext regulierter Umgebungen signalisiert eine saubere, auditierbare Site-Struktur technische Reife gegenüber professionellen Entscheidern.

---

## 3. DoG Core Understanding

Having completed this story, I am able to **operate and extend the Hugo pipeline**, **articulate what the technical manifesto communicates to a professional audience**, and **assess its credibility gaps** — which means I can own the project's public presence and evolve it as the platform matures.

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

Der Learning Chat wird auf **Deutsch** geführt. Fachbegriffe (z.B. Hugo, PaperMod, Git Submodule) dürfen auf Englisch bleiben. Alle anderen Projektartefakte (GitHub Issues, ADRs, Commits, Code) sind gemäß ADR-0006 auf **Englisch**.

---

## Checkliste vor dem Learning Chat

- [x] Abschnitte 2–3 sind vollständig ausgefüllt
- [x] DoG Core Understanding ist im Format "Having completed… which means I can…"
- [x] Datei liegt unter `content/learning/us-2/briefing.md`
- [x] GitHub Issue #2 ist offen und hat das DoG Core Understanding als Kommentar
