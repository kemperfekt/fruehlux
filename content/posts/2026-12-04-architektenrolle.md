---
title: "Vom Abnicken zum Entscheiden: meine Rolle als Architekt"
date: 2026-12-04
draft: false
tags: ["fruehlux", "arbeitsweise", "architektur", "agentische-entwicklung"]
---

## Worum es ging

Bisher lief fruehlux Schritt für Schritt: Vor jeder Story ein Briefing zur
Technologie, dann ein Gespräch, in dem ich sie in eigenen Worten erkläre, danach
jeder Umsetzungsschritt mit meiner Freigabe, und am Ende habe ich jeden Pull Request
selbst gemergt. Das war gründlich, aber ich war der Engpass. Meine Zeit ging in
Freigaben von Details, die ich gar nicht im Einzelnen beurteilen muss, während die
Entscheidungen, die die Plattform wirklich prägen, nicht mehr Aufmerksamkeit bekamen
als eine einzeilige Änderung.

Dazu kommt: Meine Stärke lag nie im Programmieren, sondern darin, Anforderungen zu
verstehen, Lösungen zu spezifizieren und zu entscheiden. Wenn die Umsetzung von
einem KI-Assistenten kommt, ist genau das der knappe Teil.

## Was sich ändert

[ADR-0013](https://github.com/kemperfekt/fruehlux/blob/main/content/adr/0013-owner-as-architect-agentic-delivery.md) hält die neue
Arbeitsweise fest. Meine Rolle hat drei Teile:

- **Entscheiden:** Jede Architekturentscheidung steht als ADR im Repository und wird
  erst gebaut, wenn ich sie freigegeben habe.
- **Spezifizieren:** Pro Story gebe ich Ziel und Rahmen vor.
- **Beurteilen:** Ich prüfe Ergebnisse auf Architekturebene, nicht Zeile für Zeile.

Innerhalb dieses Rahmens arbeitet Claude selbstständig. Pull Requests mit grüner CI
werden automatisch gemergt. Ausnahmen warten auf mich: neue ADRs, neue laufende
Kosten und Änderungen, die Ressourcen mit Daten zerstören oder ersetzen.

## Kontrolle ohne jede Zeile zu lesen

Die naheliegende Sorge ist Kontrollverlust. Die Antwort darauf ist nicht, wieder
alles einzeln freizugeben, sondern die Kontrolle zu verlagern: vom Prüfen des Codes
zum Gestalten der Leitplanken. Die CI ist die verbindliche Prüfung, `main` ist
geschützt, Schritte bleiben klein und umkehrbar, und die Infrastruktur lässt sich aus
Code anlegen und wieder abbauen. Später kommen Monitoring und ein Ausfalltest dazu.

Autonomie heißt dabei nicht Funkstille. Ich sitze auf dem Beifahrersitz: zu Beginn
jeder Story eine kurze Ansage, welche Bausteine kommen und was zu entscheiden ist,
unterwegs eine Nachricht, wenn etwas Wesentliches passiert, und am Ende ein
Architektur-Durchgang als Gespräch.

## Die richtige Flughöhe

Ich muss nicht jedes Werkzeug bedienen können. Ich muss jeden Baustein begründen
können. Dafür gibt es vier Fragen:

1. Welches Problem löst er, und wo sitzt er im Gesamtbild?
2. Warum haben wir ihn gewählt und nicht die Alternative?
3. Was sind seine Stärken und Schwächen?
4. Was geht typischerweise schief, und wie merkt man es?

Die Antworten sammle ich in einer wachsenden
[Architekturübersicht](https://github.com/kemperfekt/fruehlux/blob/main/docs/architecture.md),
ein paar Sätze pro Baustein. Syntax und Details hole ich mir, wenn ich sie brauche.

## So kannst du es erklären

Ich arbeite an fruehlux wie ein Architekt mit einem Entwicklungsteam: Ich entscheide,
was gebaut wird und warum, und gebe den Rahmen vor. Umgesetzt wird autonom, und die
CI prüft jede Änderung. Kontrolle entsteht durch Leitplanken und regelmäßige
Abstimmung, nicht durch das Abnicken jedes einzelnen Schritts.

## Was ich daraus mitnehme

Das Briefing vor jeder Technologie hat mir Wissen gebracht, aber zu langsam. Wichtiger
als jedes Detail ist, das Zusammenspiel zu verstehen und Entscheidungen begründen zu
können. Ob die Leitplanken halten, zeigt sich ab Story 3.
