---
title: "Story 3: Jede Änderung muss durch die Sicherheitsschleuse"
date: 2026-12-06
draft: false
tags: ["fruehlux", "ci", "sicherheit", "terraform", "checkov", "trivy"]
---

Story 3 ist die erste Story im neuen Arbeitsmodus: Ich habe Ziel und Rahmen
vorgegeben, Claude hat selbstständig umgesetzt, die CI war die harte Prüfung. Am
Ende stand ein Architektur-Durchgang als Gespräch. Das hier ist seine Zusammenfassung.

## Was jetzt bei jeder Änderung passiert

Jeder Pull Request läuft durch vier Prüfungen, bevor er auf `main` darf:

1. **Terraform-Format und -Validierung:** Ist der Code sauber und in sich gültig?
2. **Checkov:** Verstößt der Infrastruktur-Code gegen Sicherheitsregeln?
3. **Trivy:** Ist ein Schlüssel eingecheckt, oder hat eine Abhängigkeit eine bekannte
   schwere Lücke?
4. **State-Locking:** Zwei Terraform-Läufe gleichzeitig sind ausgeschlossen.

Bewusst verschoben habe ich „Plan bei Pull Request, Apply nach Merge“. Das kommt mit
Story 4, wenn es Infrastruktur gibt, die die CI verändern soll.

## Die CI als Türsteher

Lokal, im Git-Hook und in GitHub läuft dasselbe Skript. Neue Prüfungen kommen in
dieses Skript, die Schutzregeln für `main` müssen nie angepasst werden. Der Preis:
In GitHub sieht man nur einen Job und muss ins Log schauen, welche Prüfung rot ist.
Damit keine Prüfung still ausfällt, bricht die CI ab, wenn ein Werkzeug fehlt.

## Checkov: Regeln für Infrastruktur-Code

Checkov liest den Terraform-Code, bevor irgendetwas angelegt wird, und findet
Fehlkonfigurationen wie öffentliche Buckets oder fehlende Verschlüsselung. Es meldet
aber auch viel Best Practice, die zu einer kleinen Plattform nicht passt. Sechs von 27
Prüfungen haben wir bewusst akzeptiert, etwa die Replikation des State-Buckets in eine
zweite Region: Das würde die Kosten verdoppeln, und gegen Verlust schützt schon die
Versionierung. Jede Ausnahme steht mit Begründung direkt neben der Ressource im Code.
Die Gefahr ist, Ausnahmen gedankenlos durchzuwinken, bis die Liste nichts mehr
bedeutet. Deshalb kommt ihre Zahl in den Wochenbericht.

## Trivy und die Frage, wem man trauen kann

Trivy sucht eingecheckte Geheimnisse und Abhängigkeiten mit bekannten Lücken. Ein
absichtlich eingebauter AWS-Schlüssel wurde im Test blockiert.

Die eigentliche Lehre dieser Story liegt aber woanders: Im März 2026 wurde die
offizielle GitHub-Action von Trivy gekapert und hat Zugangsdaten aus CI-Läufen
gestohlen. Ein Sicherheitsscanner läuft mit Zugriff auf den Code und später auf
Zugangsdaten. Wird er unterwandert, ist er ein Angreifer mit Generalschlüssel. Darum
laden wir jedes Prüfwerkzeug in fester Version und prüfen seine Prüfsumme. Stimmt sie
nicht, startet das Werkzeug gar nicht.

Ein typischer Moment, den man einordnen können muss: Die CI ist morgens rot, obwohl
niemand Code geändert hat. Über Nacht wurde in einer Abhängigkeit eine neue Lücke
bekannt. Das ist gewollt.

## State-Locking: das Schloss am Bauplan

Terraform führt im „State“ Buch darüber, was es angelegt hat. Laufen zwei Läufe
gleichzeitig, kann diese Liste kaputtgehen. Der erste Lauf legt deshalb eine
Sperrdatei neben den State in S3, der zweite bricht ab. Früher brauchte man dafür
eine eigene Datenbank-Tabelle, seit Terraform 1.10 kann S3 das selbst.

Bricht ein Lauf hart ab, bleibt die Sperre liegen, und jeder weitere Lauf meldet
„state locked“. Dann wird erst geprüft, ob wirklich kein anderer Lauf mehr aktiv ist,
und erst danach bewusst entsperrt.

## So kannst du es erklären

> Jede Änderung an fruehlux läuft durch eine automatische Sicherheitsschleuse:
> Terraform prüft Form und Gültigkeit, Checkov prüft den Infrastruktur-Code gegen
> Sicherheitsregeln, Trivy sucht nach Geheimnissen und bekannten Lücken. Ausnahmen
> sind erlaubt, aber nur begründet und sichtbar im Code. Weil auch Prüfwerkzeuge
> angegriffen werden, laufen sie nur in fester Version mit geprüfter Prüfsumme. Und
> ein Schloss im State verhindert, dass zwei Läufe gleichzeitig die Infrastruktur
> verändern.
