---
title: "Balu redet jetzt frei, und ich kann es messen"
date: 2026-12-09
draft: false
tags: ["dogbot", "fruehlux", "ki", "openai", "evaluation"]
---

DogBot ist ein eigenes Projekt und wird die erste Anwendung auf fruehlux. Seit November
baue ich es neu, und seit heute weiß ich, wie gut es ist: Mit dem neuen Systemprompt
erfüllt Balu 83 statt 53 % der Kriterien meines Testsets.

## Warum ich V2 beendet habe

In DogBot erklärt der Hund Balu sein Verhalten selbst, aus seiner Sicht und über vier
Instinkte: Jagd, Territorium, Rudel und Sexualität. Das Wissen dahinter stammt aus den
Schulungsunterlagen einer zertifizierten Fachkraft für Hundetraining.

V2 lief 2025 im Netz, aber das Gespräch folgte einer Zustandsmaschine, also festen
Schritten im Code. Passte eine Antwort nicht zum erwarteten Schritt, drehte sich der Bot
im Kreis. Ein erster Neuversuch mit selbst gebauter Agenten-Logik fragte immer wieder
nach Dingen, die er längst wusste. Und ob eine Änderung die Antworten besser machte,
habe ich nie gemessen, nur gefühlt. Ich habe V2 deshalb mit einer Bilanz abgeschlossen
und im [öffentlichen Repository](https://github.com/kemperfekt/dogbot) neu begonnen.

## Drei Entscheidungen für V3

Das Modell führt das Gespräch. Der Code setzt nur harte Grenzen wie Eingabelänge und
Themenbereich, denn feste Regeln für den Gesprächsverlauf waren in V2 die Fehlerquelle.

Das ganze Wissen passt in den Kontext, also in die Anweisungen, die das Modell bei
jeder Antwort mitliest. Eine Vektordatenbank, die passende Textstücke heraussucht,
entfällt. Ein kurzer Vergleich mit gezieltem Nachschlagen ergab gleiche Qualität bei
schnelleren Antworten und ähnlichen Kosten.

Das Testset ist der Maßstab: 20 Szenarien, in denen ein simulierter Hundehalter mit
Balu spricht und ein zweites Modell jedes Kriterium bewertet. Ziel sind mindestens
85 %, und Grenzfälle wie ein Notfall für den Tierarzt müssen immer bestehen.

## Was nicht glatt lief

Der Bewerter urteilte zu streng. Er wertete schon kurze Wendungen wie „Wenn du magst“
als Wiederholung. Ich habe fünf Gespräche selbst bewertet, das Kriterium daraufhin
geschärft, und der Anteil stieg auf 93 %. Mit zwei Läufen zusammen liegt er bei etwa
85 %, die Messung streut also merklich, und einzelne Grenzfälle scheitern noch an
Fachbegriffen.

Außerdem hat mein Ausgabenlimit bei OpenAI die Messungen gestoppt, mitten in der Arbeit
am nächsten Prompt. Jeder Lauf kostet Geld, vor allem der Bewerter. Ich messe jetzt
zuerst mit wenigen Szenarien und erst am Ende mit dem ganzen Set.

## Was ich daraus mitnehme

Gebaut sind bisher Wissensbasis, Systemprompt und Messung. Balu spricht nur in der
Evaluation, noch nicht mit Menschen: Agent-Kern, Chat-Schnittstelle und die
Bereitstellung auf fruehlux sind geplant, nicht umgesetzt. Erst messen, dann bauen,
fühlt sich langsamer an, aber jede Entscheidung hat jetzt eine Zahl. Als Nächstes baue
ich den Agent-Kern, der Balu aus der Evaluation in ein echtes Gespräch holt.
