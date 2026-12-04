---
title: "Ich lese nicht mehr jeden Pull Request"
date: 2026-12-04
draft: false
tags: ["fruehlux", "arbeitsweise", "architektur", "agentic-engineering"]
---

## Der Schritt

Ab heute lese und genehmige ich nicht mehr jeden Pull Request in fruehlux. Das ist
eine bewusste Entscheidung, und auf sie habe ich hingearbeitet.

Bisher habe ich die Rolle eines Full-Stack-Entwicklers im Dialog gespielt: Ich habe
jede Technologie vorab im Detail verstanden, jeden Schritt besprochen und jeden Pull
Request selbst gemergt. So ist das Fundament entstanden: ADR-Prozess, Terraform-State
in S3, Least Privilege, die Entscheidung für k3s auf Hetzner. Der Preis war, dass ich
der Engpass war. Jeder Schritt wartete auf mich, und meine Aufmerksamkeit verteilte
sich gleichmäßig auf Wichtiges und Unwichtiges.

## Meine neue Rolle

Jetzt arbeite ich als Platform Architect mit einem agentischen Entwicklungsteam
([ADR-0013](https://github.com/kemperfekt/fruehlux/blob/main/content/adr/0013-owner-as-architect-agentic-delivery.md)).
Ich entscheide, was gebaut wird und warum. Ich setze pro Story Ziel und Rahmen. Und
ich beurteile die Ergebnisse auf Architekturebene. Wie gebaut wird, entscheidet
Claude innerhalb dieses Rahmens. Pull Requests mit grüner CI werden automatisch
gemergt; neue ADRs, laufende Kosten und destruktive Änderungen bleiben bei mir.

Für diese Arbeitsweise gibt es seit Anfang 2026 einen Namen: Agentic Engineering.
Für mich ist es eine Mischung aus Architekt, Product Owner und Entwicklungsleiter.
Genau dort lag schon immer meine Stärke: Anforderungen verstehen, Lösungen
spezifizieren, entscheiden.

## Wie ich die Kontrolle behalte

Kontrolle heißt für mich nicht mehr, jede Zeile zu lesen, sondern den Rahmen zu
gestalten: CI mit Sicherheitschecks als verbindliche Prüfung, ein geschützter `main`,
kleine umkehrbare Schritte, Infrastruktur, die sich aus Code anlegen und abbauen lässt.

Zwei Risiken habe ich dabei im Blick. Erstens tut ein Agent genau, was die Vorgabe
sagt, auch wenn sie subtil falsch ist. Meine Spezifikation muss also besser werden.
Zweitens heißt grüne CI nur, dass die vorhandenen Prüfungen bestanden sind. Jede
Lücke, die ich finde, wird zu einer neuen Prüfung.

Damit mein Verständnis nicht flach wird, beantworte ich für jeden Baustein vier
Fragen: Welches Problem löst er? Warum er und nicht die Alternative? Was sind seine
Stärken und Schwächen? Was geht typischerweise schief? Die Antworten sammle ich in
der [Architekturübersicht](https://github.com/kemperfekt/fruehlux/blob/main/docs/architecture.md).

## Was das für die weitere Entwicklung bedeutet

Das Tempo bestimmt jetzt die Umsetzung, nicht meine freie Zeit. Mehrere Stories
können parallel laufen, und Vorhaben, die früher zu groß gewesen wären, werden
machbar. Lernen will ich vor allem drei Dinge: Vorgaben so zu schreiben, dass sie ohne
Rückfrage richtig umgesetzt werden, Ergebnisse an den richtigen Signalen zu
beurteilen, und die Plattform im Betrieb zu verstehen. Der Ausfalltest am Ende des
MVP zeigt, ob das gelingt.
