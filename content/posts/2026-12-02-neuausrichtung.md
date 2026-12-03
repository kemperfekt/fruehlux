---
title: "Neuausrichtung: Weniger Vision, ein Ziel, das ich abschließen kann"
date: 2026-12-02
draft: false
tags: ["fruehlux", "adr", "kubernetes", "mvp"]
---

## Neun Monate Pause

Im Februar stand das Fundament: Terraform-State in S3, IAM mit geringsten Rechten,
Devcontainer, ein ADR-Prozess. Darüber spannte sich eine Vision über fünf Epics, von
der Kubernetes-Plattform über KI-Workloads bis zu DORA, NIS2 und ISO 27001 als
Policy-as-Code. Dann ruhte das Projekt.

Beim Wiederaufnehmen war die ehrliche Frage: Wofür baue ich das eigentlich? Und
werde ich damit in absehbarer Zeit fertig?

## Was sich geändert hat

Mein Ziel ist heute konkreter. fruehlux wird meine eigene Cloud-Plattform: aufgebaut
mit Infrastructure as Code, und darauf laufen meine eigenen Anwendungen. Und ich will
Projekte abschließen, statt neue anzufangen.

Daraus folgen vier Entscheidungen, jede als eigene ADR:

- **ADR-0008: Ein kleines MVP, öffentlich.** Eine Plattform, auf der Anwendungen
  automatisiert und reproduzierbar laufen: CI mit Sicherheitsprüfungen, Cluster aus
  Code, GitOps, Observability-Grundlagen, öffentliche URL. Die Regulatorik wird ein
  eigenes, späteres Projekt. Das Repository wird öffentlich.
- **ADR-0009: k3s auf einem Hetzner-Server statt EKS.** Rund 10 bis 12 Euro im Monat,
  dauerhaft erreichbar, deutscher Anbieter. EKS hätte dauerhaft über 150 Euro gekostet
  oder ständiges Auf- und Abbauen bedeutet.
- **ADR-0010: Lernen durch Briefing und Erklären statt Multiple-Choice.** Die alten
  Tests waren aufwendig und blieben nicht hängen. Jetzt gibt es vor jeder Story eine
  Seite pro Technologie, die ich anschließend in eigenen Worten erkläre.
- **ADR-0011: State-Locking direkt in S3.** Eine Korrektur: Die alte ADR beschrieb
  DynamoDB, gebaut war gar kein Locking.

## Was ich daraus mitnehme

Eine große Vision motiviert, aber sie lässt sich nicht abschließen. Ein MVP mit sechs
prüfbaren Punkten schon. Der Rest ist nicht gestrichen, er steht auf der Roadmap unter
„später“.

Ziel ist der Jahreswechsel. Dieser Blog wird dann selbst auf der Plattform laufen.
