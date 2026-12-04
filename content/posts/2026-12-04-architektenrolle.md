---
title: "Ich lese nicht mehr jeden Pull Request"
date: 2026-12-04
draft: false
tags: ["fruehlux", "arbeitsweise", "architektur", "agentic-engineering"]
---

## Der Schritt

Ab heute lese und genehmige ich nicht mehr jeden Pull Request in fruehlux. Das ist
eine bewusste Entscheidung, und auf sie habe ich hingearbeitet.

Bisher habe ich die Rolle eines Full-Stack-Entwicklers im Dialog gespielt: Jede
Technologie vorab im Detail verstehen, jeden Schritt besprechen, jeden Pull Request
selbst mergen. Das hat das Fundament gelegt: ADR-Prozess, Terraform-State in S3,
Least Privilege, die Entscheidung für k3s auf Hetzner. Jetzt steht der Rahmen, und
meine Zeit hat dort den größten Wert, wo Entscheidungen fallen, nicht bei Details.

## Die neue Rolle

Ich arbeite als Platform Architect mit agentischer Umsetzung, in
[ADR-0013](https://github.com/kemperfekt/fruehlux/blob/main/content/adr/0013-owner-as-architect-agentic-delivery.md)
festgehalten:

- **Entscheiden:** Jede Architekturentscheidung wird erst gebaut, wenn ich das ADR
  freigegeben habe.
- **Spezifizieren:** Pro Story setze ich Ziel und Rahmen.
- **Beurteilen:** Ich prüfe Ergebnisse auf Architekturebene.

Innerhalb des Rahmens arbeitet Claude selbstständig. Pull Requests mit grüner CI
werden automatisch gemergt. Neue ADRs, laufende Kosten und destruktive Änderungen
bleiben bei mir.

## Kontrolle durch Leitplanken

Kontrolle heißt nicht, jede Zeile zu lesen. Sie entsteht durch den Rahmen: CI als
verbindliche Prüfung mit Sicherheitschecks, ein geschützter `main`, kleine
umkehrbare Schritte, Infrastruktur, die sich aus Code anlegen und abbauen lässt.
Später kommen Monitoring und ein Ausfalltest dazu.

Dazu gehört Kommunikation: eine kurze Ansage zu Beginn jeder Story, eine Nachricht
bei wesentlichen Ereignissen und am Ende ein Architektur-Durchgang. Für jeden
Baustein beantworte ich vier Fragen: Welches Problem löst er? Warum er und nicht die
Alternative? Was sind seine Stärken und Schwächen? Was geht typischerweise schief?
Die Antworten stehen in der
[Architekturübersicht](https://github.com/kemperfekt/fruehlux/blob/main/docs/architecture.md).

## So kannst du es erklären

Ich führe fruehlux wie ein Architekt sein Entwicklungsteam: Ich entscheide, was
gebaut wird und warum, und setze den Rahmen. Umgesetzt wird autonom, die CI prüft
jede Änderung, und ich kann jeden Baustein begründen.
