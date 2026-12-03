---
title: "Das Henne-Ei-Problem: IAM Least Privilege mit Terraform"
date: 2026-02-23
draft: false
tags: ["terraform", "iam", "aws", "security", "us7"]
---

## Das Problem

Wer darf entscheiden, wer was darf?

Diese Frage klingt philosophisch, ist aber in der AWS-Praxis sehr konkret. Im Rahmen von US7 – Cloud Infrastructure State Management – stand ich vor genau diesem Problem: Terraform sollte eine IAM Policy für den User `github-actions-terraform` anlegen. Aber `github-actions-terraform` selbst hat keine Rechte, IAM Policies zu erstellen. Und das ist richtig so.

## Least Privilege ist kein Selbstzweck

Im regulierten Umfeld ist Least Privilege kein Nice-to-have. Es ist eine Grundanforderung. Jeder User, jeder Service, jede Rolle bekommt genau die Rechte, die er für seinen definierten Zweck braucht – nicht mehr.

`github-actions-terraform` verwaltet den Terraform State in S3. Das ist seine Aufgabe. IAM-Operationen gehören nicht dazu.

## Die Lösung: Zwei User, klare Scopes

Statt einem User mit breiten Rechten haben wir zwei User mit je einem klar definierten Scope:

- `github-actions-terraform`: S3 State Management – lesen, schreiben, versionieren
- `fruehlux-iam-terraform`: IAM Management – Policies erstellen, an User attachen

Beide User, ihre Policies und Attachments leben in `iam.tf`. Terraform ist die einzige Source of Truth.

## Der Bootstrap-Schritt

Jedes System hat einen Anfang, der außerhalb des Systems liegt. Um `fruehlux-iam-terraform` anzulegen, brauchten wir einmalig Admin-Zugang über die AWS Console. Dieser Schritt ist kein Makel – er ist ein dokumentierter, bewusster Ausnahmefall. In ADR-0007 festgehalten, auditierbar, nicht-wiederkehrend.

## Was ich mitgenommen habe

Terraform und IAM zu kombinieren bedeutet, das Bootstrap-Problem zu akzeptieren und explizit zu machen. Wer das unter den Tisch kehrt – mit einem Admin-User der alles darf – hat kurzfristig weniger Aufwand und langfristig ein Governance-Problem.

Der Umweg über zwei User, zwei Profile und einen dokumentierten Bootstrap-Schritt ist kein Overhead. Er ist die Architektur.
