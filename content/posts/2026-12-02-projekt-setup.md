---
title: "Projekt-Setup: Regeln, die im Repository stehen statt im Chat"
date: 2026-12-02
draft: false
tags: ["fruehlux", "setup", "ci", "software-factory"]
---

## Worum es ging

Bevor auf fruehlux ein Cluster entsteht, sollte das Projekt so aufgestellt sein, wie
ich es betreibe: Claude setzt um, ich entscheide und prüfe. Bisher standen viele
Absprachen nur im Chat. Eine neue Session musste sie jedes Mal neu lernen.

In meinem zweiten Projekt, Klarflux, ist diese Arbeitsweise schon ausgereift. Story 2
übernimmt sie, und zwar bewusst: Was sich in zwei Projekten bewährt, wird ein
gemeinsamer Baustein meiner eigenen kleinen „Software Factory“.

## Was jetzt im Repository steht

- **CLAUDE.md:** harte Regeln (keine Secrets, keine manuellen Änderungen an der
  Infrastruktur, erst lernen, dann bauen, keine Tool-Attribution) und die
  Arbeitsweise: erst erklären, dann bauen; eine Frage nach der anderen; ehrliche
  Einschätzungen.
- **CONTRIBUTING.md:** wie eine Idee zur Änderung wird, mit Definition of Ready und
  Definition of Done. Eine Story ist erst fertig, wenn sich ihre Infrastruktur aus
  Code anlegen und wieder abbauen lässt und ich sie erklären kann.
- **ADR-0012 und docs/factory.md:** eine Liste der Bausteine, die fruehlux mit anderen
  Projekten teilt, mit Herkunft und Abweichungen. Jeder Pull Request sagt, ob er einen
  davon berührt.
- **tools/check.sh:** ein einziger Einstiegspunkt für alle Prüfungen. Lokal, im
  Pre-commit-Hook und in der CI läuft dasselbe Skript.
- **Gepinnte Versionen und Dependabot:** Werkzeuge laufen in festen Versionen,
  Updates kommen jede Woche als Pull Request.
- **Ordnerstruktur:** Der Terraform-Code für das AWS-Fundament liegt jetzt in
  `infra/aws-bootstrap/`. Der Cluster bekommt später einen eigenen Ordner.

## Warum ich es so aufgebaut habe

Regeln, die nur im Chat stehen, gehen verloren. Deshalb stehen sie im Repository,
und die CI prüft, was sich prüfen lässt. Alle Prüfungen haben einen Einstiegspunkt,
damit lokal nichts anderes läuft als in der Pipeline. Und was ich in mehreren
Projekten gleich mache, halte ich in einer Liste fest, damit die Projekte nicht
unbemerkt auseinanderlaufen.

## Was ich daraus mitnehme

Eine Kontrolle, die nur dokumentiert ist, wirkt nicht. Die Hooks laufen in meinen
Cloud-Sessions vom Smartphone gar nicht. Verbindlich ist deshalb die CI. Wie
Prüfungen auch dort zuverlässig laufen, untersuche ich nach dem MVP.
