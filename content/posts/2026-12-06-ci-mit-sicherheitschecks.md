---
title: "Keine Änderung ohne Sicherheitsschleuse"
date: 2026-12-06
draft: false
tags: ["fruehlux", "ci", "sicherheit", "terraform", "checkov", "trivy"]
---

Story 3 ist die erste, die ich als Architekt geführt habe: Ich habe Ziel und Rahmen
gesetzt, die Agenten haben gebaut, die CI hat geprüft. Am Ende stand ein
Architektur-Durchgang, in dem ich jeden Baustein begründen musste.

## Was jetzt gilt

Keine Änderung erreicht `main`, ohne vier Prüfungen zu bestehen: Terraform prüft
Format und Gültigkeit, Checkov den Infrastruktur-Code gegen Sicherheitsregeln, Trivy
das Repository nach Geheimnissen und bekannten Lücken. Und ein Schloss im Terraform-State
verhindert, dass zwei Läufe gleichzeitig die Infrastruktur verändern.

„Plan bei Pull Request, Apply nach Merge“ habe ich bewusst in Story 4 verschoben. Erst
dann gibt es Infrastruktur, die die Pipeline verändern soll.

## Ein Einstiegspunkt für alle Prüfungen

Lokal und in GitHub läuft dasselbe Skript. Neue Prüfungen kommen dort hinein, die
Schutzregeln für `main` bleiben unverändert. Fehlt in der CI ein Werkzeug, bricht sie
ab, statt die Prüfung still zu überspringen.

## Ausnahmen nur mit Begründung

Checkov meldet auch Best Practices, die zu einer kleinen Plattform nicht passen. Sechs
von 27 Prüfungen habe ich bewusst akzeptiert, zum Beispiel die Replikation des
State-Buckets in eine zweite Region: Sie würde die Kosten verdoppeln, gegen Verlust
schützt bereits die Versionierung. Jede Ausnahme steht mit Begründung neben der
Ressource im Code, und ihre Zahl verfolge ich im Wochenbericht. So wird aus einer
Ausnahme keine Gewohnheit.

## Auch Prüfwerkzeuge sind ein Risiko

Die wichtigste Entscheidung dieser Story betrifft die Werkzeuge selbst. Im März 2026
wurde die offizielle GitHub-Action von Trivy gekapert und hat Zugangsdaten aus
CI-Läufen gestohlen. Ein Scanner läuft mit Zugriff auf Code und später auf
Zugangsdaten. Wird er unterwandert, hat der Angreifer einen Generalschlüssel. Deshalb
laufen bei mir alle Prüfwerkzeuge in fester Version, und ihre Prüfsumme wird vor dem
Start verglichen. Weicht sie ab, startet das Werkzeug nicht.

Den Schutz habe ich getestet: Ein absichtlich eingebauter AWS-Schlüssel wurde
blockiert, bevor er `main` erreichen konnte.

## Was schiefgehen kann

Zwei Situationen habe ich mir eingeprägt. Ist die CI eines Morgens rot, obwohl niemand
Code geändert hat, wurde über Nacht eine Lücke in einer Abhängigkeit bekannt. Das ist
gewollt. Und meldet Terraform „state locked“, prüfe ich zuerst, ob wirklich kein
anderer Lauf mehr aktiv ist, und entsperre erst dann.

## Nächster Schritt

In Story 4 entsteht der Cluster auf Hetzner. Dann bekommt die Pipeline echte Arbeit:
Sie zeigt bei jedem Pull Request, was sich ändern würde, und wendet es nach dem Merge an.
