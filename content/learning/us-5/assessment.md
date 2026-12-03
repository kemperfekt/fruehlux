---
title: "DoG Assessment – Story #5: ADR Framework & Documentation Standard"
date: 2026-02-20
story: US-5
status: closed
---

## DoG Assessment

### Frage 1
Was macht ein ADR zu einem Governance-Artefakt — und was würde fehlen, damit es das nicht mehr ist?

**Antwort:**
Ein Prozess, wann, wie und von wem er erstellt wird, sowie ein Template mit definierten Inhalten (Anlass, Zweck, Entscheidungsoptionen, getroffene Entscheidung, Konsequenzen, Referenzen, Status, Datum). Fehlen Struktur, Prozess und Verbindlichkeit, wird ein ADR für Governance nutzlos.

---

### Frage 2
Ein Kollege schlägt vor, Architekturentscheidungen stattdessen als GitHub-Issues zu dokumentieren — mit Label "architecture". Was antwortest du?

**Antwort:**
GitHub Issues haben ein vorgegebenes Datenmodell und Workflow — aber das stärkste Argument dagegen ist inhaltlich: Ein Issue dokumentiert eine Aufgabe oder ein Problem, ein ADR einen Entscheidungsmoment mit Abwägungslogik und verworfenen Optionen. Das ist strukturell nicht dasselbe.

---

### Frage 3
ADR-0003 beschreibt eine Entscheidung, die heute nicht mehr gelebte Praxis ist. Kein neuerer ADR existiert. Was tust du — und in welcher Reihenfolge?

**Antwort:**
Erst prüfen ob ein neuerer ADR existiert und ein supersede nur nicht gekennzeichnet wurde. Da keiner existiert: neuen ADR verfassen, der die aktuelle Praxis begründet und ADR-0003 explizit supersedet. In ADR-0003 den Status auf "superseded" setzen mit Verweis auf den neuen ADR.

---

### Frage 4
Du reviewst einen ADR eines Kollegen. Der ADR ist gut strukturiert, hat Kontext, Optionen und eine Entscheidung — aber du lehnst ihn ab. Was könnte der Grund sein?

**Antwort:**
Die Abwägungslogik fehlt. Optionen ohne Abwägungslogik sind eine Liste, kein Entscheidungsnachweis — ein Auditor kann nicht rekonstruieren, warum Option A gewann.

---

### Frage 5
Du onboardest einen neuen Contributor in einem regulierten Umfeld. Er fragt: "Muss ich wirklich für jede Entscheidung einen ADR schreiben?" Was antwortest du?

**Antwort:**
Nicht für jede Entscheidung. Der Auslöser ist im Prozess definiert — die Prozessdokumentation und das Template zeigen, was einen ADR erfordert. Der Prozess definiert den Auslöser, nicht das Bauchgefühl des Contributors.

---

## Abnahme

Alle fünf Fragen beantwortet. Kernkonzepte — Governance-Artefakt, Abgrenzung zu Issues, Status-Lifecycle, Abwägungslogik als Pflichtbestandteil, prozessgesteuerter Auslöser — wurden korrekt und in eigenen Worten formuliert.

**Assessment closed. Story #5 DoG passed. Date: 2026-02-20**
