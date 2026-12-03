# Learning Gate – Briefing

## 1. Projektkontext

fruehlux ist ein Lern- und Nachweisprojekt mit Markthorizont in regulierten Umgebungen (Fokus: Finanzsektor). Jede User Story durchläuft das Learning Gate gemäß ADR-0005:

1. **Prep-Learning Session** (dieser Chat) — bevor die Story implementiert wird
2. **Story-Umsetzung** — auf Basis der im Learning Chat entwickelten Kompetenz
3. **DoG-Abnahme** — dokumentiert in `assessment.md`

---

## 2. Story-Beschreibung

**Epic:** Epic 1 – Sovereign Dev Foundation
**GitHub Issue:** #7
**Titel:** Cloud Infrastructure State Management

This story establishes the remote state backend for all Terraform-managed infrastructure within fruehlux. It solves the fundamental problem of state corruption and concurrent modification risk that arise in automated or collaborative IaC workflows. By anchoring state in AWS S3 with DynamoDB locking, the story creates an auditable, recoverable, and access-controlled foundation — a prerequisite for every subsequent infrastructure delivery across Epic 2 (Kubernetes platform) and Epic 3 (AI infrastructure). In regulated environments, the ability to demonstrate state integrity and controlled change history is not optional; it is an operational baseline.

---

## 3. DoG Core Understanding

Having completed this story, I am able to **manage remote infrastructure state in AWS**, **reproduce and recover from state drift without data loss**, and **explain the blast radius of state corruption to a team** — which means I can **take ownership of infrastructure state in any automated or collaborative context, and demonstrate the auditability and integrity required in regulated environments**.

---

## 4. DoG-Fragen

DoG-Fragen werden erst zur Abnahme generiert. Siehe `assessment-template.md`.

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

Der Learning Chat wird auf **Deutsch** geführt. Fachbegriffe (z.B. Kubernetes, Terraform, DevContainer) dürfen auf Englisch bleiben. Alle anderen Projektartefakte (GitHub Issues, ADRs, Commits, Code) sind gemäß ADR-0006 auf **Englisch**.

---

## Checkliste vor dem Learning Chat

- [x] Abschnitte 2–3 sind vollständig ausgefüllt
- [x] DoG Core Understanding ist im Format "Having completed… which means I can…"
- [ ] Datei liegt unter `content/learning/us-7/briefing.md`
- [ ] GitHub Issue #7 ist offen und hat das DoG Core Understanding als Kommentar
