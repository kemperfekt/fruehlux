---
title: "Logbuch: Die Umgebung als Code – DevContainers & Secrets"
date: 2026-02-16
tags: ["DevOps", "Codespaces", "BestPractices", "Security"]
---

# 16.Februar 2026: Standardisierung der Entwicklungsumgebung

Nach der manuellen Installation der AWS CLI und dem daraus resultierenden Cleanup wurde heute ein entscheidender Schritt zur Professionalisierung des Projekts unternommen: Die Umstellung auf eine containerbasierte Entwicklungsumgebung.

### Warum DevContainer?
Statt Tools manuell im Betriebssystem des Codespaces zu installieren, nutzen wir eine `devcontainer.json`. Diese Datei dient als "Rezept" für die gesamte Umgebung. Sie definiert exakt, welche Werkzeuge (Terraform, AWS CLI) und welche VS Code Extensions für das Projekt benötigt werden.

**Die Vorteile:**
* **Reproduzierbarkeit:** Die Umgebung ist identisch, egal von wo aus das Projekt gestartet wird.
* **Sauberkeit:** Das Repository bleibt frei von binären Installationsdateien.
* **Effizienz:** Tools und Sprachunterstützung sind beim Start des Codespaces sofort einsatzbereit.

### Sicherheit durch GitHub Secrets
Ein zentraler Aspekt der neuen Umgebung ist der Umgang mit sensiblen Daten. Um die AWS-Zugangsdaten (Access Keys) nicht bei jeder Sitzung manuell exportieren zu müssen, werden nun **GitHub Codespaces Secrets** verwendet. 

Diese verschlüsselten Variablen werden beim Start des Containers sicher in die Umgebung injiziert. Damit wird das Risiko minimiert, dass Credentials versehentlich im Quellcode landen, während gleichzeitig ein nahtloser Workflow ermöglicht wird. 

Infrastructure-as-Code fängt somit bereits bei der Definition der eigenen Arbeitsumgebung an.
