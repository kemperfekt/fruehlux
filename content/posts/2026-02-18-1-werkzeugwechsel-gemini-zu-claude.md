---
title: "Logbuch: Werkzeugwechsel – Von Gemini zu Claude"
date: 2026-02-18
tags: ["Logbuch", "AI-Tools", "Workflow", "Meta"]
---

# 18. Februar 2026: Neuausrichtung mit dem richtigen Werkzeug

## Vorgeschichte

Dieses Vorhaben begann mit Gemini. Die strategische Grundlage – 
Vision, User Stories, erste ADRs – wurde gemeinsam mit Gemini erarbeitet. Das 
hat gut funktioniert. Gemini war stark im Strukturieren, im Aufbauen von Zusammenhängen, 
im Entwickeln eines kohärenten Plans aus einer vagen Ausgangslage.

Mit wachsendem Projekt traten Grenzen zutage: In langen Konversationen verlor 
das Modell etablierte Fakten – bereits abgeschlossene Punkte wurden neu 
vorgeschlagen, projektspezifischer Kontext durch generische Patterns ersetzt. 
Was mich dabei weniger störte als erwartet: Die Halluzinationen waren erkennbar. 
Das ist kein Nebenpunkt – eine KI, die falsch liegt und es nicht zeigt, ist 
gefährlicher als eine, deren Fehler sichtbar sind. Gemini hat seinen Dienst 
bis hierher gut gemacht.

Der Vergleich fällt trotzdem deutlich aus: Nach Jahren mit ChatGPT Plus war 
mir Kontext-Verlust in dieser Deutlichkeit nicht bekannt. Kein Benchmark, 
aber eine klare persönliche Erfahrung.

## Die Entscheidung

Der Wechsel zu Claude ist keine Abwertung von Gemini – es ist eine 
Neuausrichtung für die nächste Phase. Der Schwerpunkt verschiebt sich von 
Planung zu Implementierung. Dafür braucht es ein Werkzeug mit geringerer 
Halluzinationsrate bei technischen Reasoning-Aufgaben und direkter Integration 
in den Entwicklungsworkflow.

## Arbeitsmodell ab sofort

- **Claude (Web):** Strategie, Architektur, Dokumentation, Review
- **Claude Code (CLI):** Implementierung im Repo, CLAUDE.md als persistentes 
  Projektgedächtnis
