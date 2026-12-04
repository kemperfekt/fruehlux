---
title: "Ich lese nicht mehr jeden Pull Request"
date: 2026-12-04
draft: false
tags: ["fruehlux", "arbeitsweise", "architektur", "agentic-engineering"]
---

## Wie ich bisher gearbeitet habe

In meiner beruflichen Laufbahn war ich nie derjenige, der den Code schreibt. Meine
Arbeit war, Anforderungen zu verstehen, sie in Spezifikationen zu übersetzen und
Lösungen auf einer höheren Ebene zu entwerfen.

In fruehlux habe ich trotzdem eine andere Rolle gespielt: die eines
Full-Stack-Entwicklers im Dialog. Bevor ich eine Technologie eingesetzt habe, wollte
ich sie komplett verstanden haben. Jeden Umsetzungsschritt habe ich mit Claude
besprochen, jeden Pull Request selbst gelesen und gemergt. So ist das Fundament
entstanden, und ich habe viel dabei gelernt.

## Was mich zum Umdenken gebracht hat

Mit der Zeit habe ich gemerkt, dass ich der Engpass bin. Jeder Schritt wartete auf
mich. Und ehrlich betrachtet habe ich viele Details freigegeben, die ich gar nicht im
Einzelnen beurteilen konnte. Das war keine echte Kontrolle, sondern ein Gefühl davon.

Dazu kam eine Frage, die ich mir immer wieder gestellt habe: Ist es noch zeitgemäß,
jede Technologie bis ins Detail zu lernen, bevor ich sie einsetze? Die Werkzeuge
ändern sich schneller, als ich sie lernen kann. Was bleibt, sind die Konzepte und das
Zusammenspiel der Bausteine.

## Meine neue Rolle

Deshalb arbeite ich ab jetzt wie ein Architekt mit eigenem Entwicklungsteam, und dieses
Team sind KI-Agenten. Ich entscheide, was gebaut wird und warum. Ich setze pro Story Ziel
und Rahmen. Und ich beurteile die Ergebnisse. Wie gebaut wird, entscheiden die Agenten.
Für diese Arbeitsweise gibt es seit diesem Jahr einen Namen: Agentic Engineering. Für mich
ist es eine Mischung aus Architekt, Product Owner und Entwicklungsleiter, und damit genau
das, was ich beruflich immer gemacht habe.

Festgehalten ist das in
[ADR-0013](https://github.com/kemperfekt/fruehlux/blob/main/content/adr/0013-owner-as-architect-agentic-delivery.md).

## Wie ich die Kontrolle behalte

Kontrolle heißt für mich jetzt nicht mehr, jede Zeile zu lesen. Ich gestalte den
Rahmen: Die CI prüft jede Änderung mit Sicherheitschecks, Infrastruktur ändert sich nur
über die Pipeline, und ein Budget-Alarm begrenzt die Kosten. Weil auch ein guter Rahmen
Lücken hat, will ich merken, wenn etwas durchrutscht: Eine Drift-Prüfung vergleicht
Code und Wirklichkeit, Monitoring schlägt Alarm, und jede Woche bekomme ich eine kurze
Zusammenfassung der Änderungen.

Viele Risiken kenne ich heute noch gar nicht, also kann ich sie auch nicht vorab
aufzählen. Deshalb gilt ein Prinzip: Jede Änderung, die Betriebsrisiko, Kosten,
Angriffsfläche, Komplexität oder Testaufwand spürbar erhöht oder schwer umkehrbar
ist, muss gemeldet werden, auch wenn niemand dieses Risiko vorher benannt hat. Solche
Änderungen warten auf meine Entscheidung. Das verstehe ich als die Sorgfaltspflicht
meiner neuen Rolle.

Architekturentscheidungen gebe ich weiterhin selbst frei. Bevor eine neue Technologie
dazukommt, muss ich vier Fragen beantworten können: Welches Problem löst sie? Warum sie
und nicht die Alternative? Was sind ihre Stärken und Schwächen? Was geht typischerweise
schief? Und bevor ich den Betrieb übernehme, will ich die Plattform einmal unter
Druck erlebt haben, mit Runbook und einem Ausfalltest.

## Was ich daraus mitnehme

Den Rahmen zu gestalten, ist anspruchsvoller als jeden Schritt abzunicken. Meine
Vorgaben müssen präziser werden, denn ein Agent baut genau das, was dort steht. Dafür
bestimmt jetzt nicht mehr meine freie Zeit das Tempo, und Vorhaben, die früher zu groß
gewesen wären, werden machbar. Ich bin gespannt, wohin das fruehlux trägt.
