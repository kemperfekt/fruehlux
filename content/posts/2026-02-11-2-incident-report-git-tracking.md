---
title: "Incident Report: Git Tracking-Fehler & DORA Implikationen"
date: 2026-02-11
tags: ["Git", "DORA", "Incident-Report", "Compliance"]
---

# Incident Report: Wenn .gitignore ignoriert wird

## 1. Was ist passiert? (Root Cause Analysis)
Trotz einer vorhandenen `.gitignore`-Datei, die den Ordner `public/` explizit ausschloss, wurden die Build-Artefakte vom Repository erfasst.
* **Ursache:** Die Dateien im Ordner `public/` wurden mittels `git add .` in den Staging-Bereich aufgenommen, *bevor* die `.gitignore` finalisiert oder von Git für diese Dateien angewendet wurde. 
* **Git-Logik:** Sobald eine Datei "tracked" ist, greifen die Regeln der `.gitignore` für diese Datei nicht mehr. Git priorisiert den bestehenden Index über die Ignore-Regeln.

## 2. Konsequenzen aus DORA-Sicht
Hätten wir diesen Zustand beibehalten, ergäben sich folgende Risiken für die operative Resilienz:
* **Mangelnde Integrität:** Es gäbe keine Garantie, dass der Code im Repo (`/content`) mit den ausgelieferten Artefakten (`/public`) übereinstimmt. Ein Angreifer könnte theoretisch die HTML-Dateien im Repo manipulieren, ohne den Quellcode zu ändern.
* **Audit-Falle:** Auditoren fordern die Nachvollziehbarkeit vom Quellcode zum Deployment. "Artefakt-Drift" (Unterschiede zwischen Quelle und Build) verletzt die Prinzipien des IKT-Risikomanagements.
* **Blähung des Repos:** Binäre oder generierte Daten verschlechtern die Performance und erschweren die Wiederherstellbarkeit (Recovery Time Objective - RTO) des Quellcodes.

## 3. Der Fix (Remediation)
Wir haben das Problem durch eine chirurgische Entfernung der Dateien aus dem Git-Index gelöst, ohne die lokalen Dateien zu löschen:

```bash
# Entfernen der Verfolgung, Behalten der lokalen Daten
git rm -r --cached public/
# Fixieren des Zustands
git commit -m "fix: remove public folder from tracking"
git push origin main
```
## 4. Warum das wichtig ist (Architektur-Prinzipien)
• Idempotenz: Unser Build-Prozess muss idempotent sein. Das bedeutet: Aus demselben Quellcode muss in der CI/CD-Pipeline (GitHub Actions) immer exakt das gleiche Ergebnis entstehen. Die "Wahrheit" liegt im Prozess, nicht im gespeicherten Ergebnis.
• Separation of Concerns: Quellcode (Source) und Artefakte (Build) gehören getrennt. Nur so ist eine saubere Pipeline-Automatisierung möglich.
• DORA-Compliance: Durch das automatische Generieren in einer geschützten Pipeline-Umgebung (GitHub Actions) stellen wir sicher, dass niemand "heimlich" manuelle Änderungen am Live-System vornimmt, die nicht im Quellcode dokumentiert sind.