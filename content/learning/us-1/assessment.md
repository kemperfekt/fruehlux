---
title: "DoG Assessment – Story #1: Containerized Development Environment"
date: 2026-02-19
story: US-1
status: closed
---

## DoG Assessment

### Frage 1
Du bekommst ein fruehlux-Repository ohne jede Anleitung. Beschreibe Schritt
für Schritt, was du tust, um die Entwicklungsumgebung zu starten – von null
bis zu einem laufenden Hugo-Build.

**Antwort:**
Ich melde mich bei GitHub im Browser an, navigiere zum Repository und prüfe
unter dem Reiter "Code", ob ein Dev Container vorhanden ist. Ich starte den
Container und öffne sofort die Logdateien, um Abbrüche oder Fehler zur
Laufzeit zu erkennen. Falls Hugo Extended fehlt oder ein Template SCSS
voraussetzt, passe ich die devcontainer.json an und stelle sicher, dass die
Konfiguration sauber durchläuft. Zur Verifikation führe ich `which hugo` aus
um den Installationspfad zu prüfen, und `hugo version` um zu bestätigen dass
Hugo Extended installiert ist. Abschließend starte ich `hugo server` und
teste den Build.

---

### Frage 2
Jemand fragt dich: "Warum nicht einfach Hugo lokal installieren? Das ist
doch viel einfacher." Begründe die Entscheidung für den Dev Container –
nicht allgemein, sondern konkret im Kontext von fruehlux als Projekt für
regulierte Umgebungen.

**Antwort:**
Eine lokale Installation bedeutet andere Systemvoraussetzungen als die
CI/CD-Pipeline und die Produktivumgebung. Probleme die dort entstehen lassen
sich dann lokal nicht reproduzieren. Der Dev Container stellt Parität her.
Darüber hinaus bekommen alle Beteiligten eine identische, versionierte,
auditierbare Umgebung – das ist mit lokalen Installationen kaum erreichbar.
In regulierten Umgebungen können bereits bei der Einrichtung der
Entwicklungsumgebung Policies gelten, die sich in einer definierten
Container-Konfiguration wesentlich besser durchsetzen und nachweisen lassen
als in individuellen lokalen Installationen.

---

### Frage 3
Du hast die devcontainer.json vor dir. Wie würdest du begründen, warum
jedes der drei Tools – Hugo Extended, gh CLI, und das gewählte Base-Image –
drin ist und nicht einfach weggelassen werden kann?

**Antwort:**
Das Base-Image definiert einen minimalen, kontrollierten Kontext. Ich
entscheide explizit, welche Tools in welcher Version vorhanden sind, ohne
unnötigen Ballast oder Versionskonflikte. Hugo Extended ist notwendig weil
Templates häufig SCSS voraussetzen – Standard Hugo würde den Build
abbrechen. Hugo Extended zu wählen ist die sichere Entscheidung sobald
Templates im Spiel sind. gh CLI ist enthalten damit GitHub-Operationen nicht
per Mausklick erfolgen müssen sondern programmatisch ausführbar und
skriptbar sind – und diese Skripte selbst wieder versioniert werden können.

---

### Frage 4
Der Dev Container startet, aber `hugo server` schlägt fehl. Du hast keine
Fehlermeldung aus einer früheren funktionierenden Umgebung zum Vergleich.
Beschreibe dein Vorgehen zur Diagnose – welche Informationsquellen nutzt du,
in welcher Reihenfolge, und woran erkennst du, dass das Problem behoben ist?

**Antwort:**
Ich starte mit der Fehlermeldung von `hugo server` selbst – sie gibt meist
den direktesten Hinweis. Danach schaue ich in die Build-Logs des Containers
und achte auf farblich hervorgehobene Einträge. Dann prüfe ich die
devcontainer.json auf Syntax und Konfiguration, insbesondere den Zeitpunkt
der Hugo-Installation. Falls nötig, recherchiere ich bekannte Fehlermuster
und grepe gezielt durch die Logs. Das Problem gilt als behoben, wenn
`hugo server` ohne Fehler durchläuft.

---

### Frage 5
Ein neues Teammitglied soll die Umgebung selbst aufsetzen. Du darfst ihm
nur die devcontainer.json und einen einzigen erklärenden Satz mitgeben.
Was steht in diesem Satz, und warum reicht das?

**Antwort:**
"Bitte den Dev Container aus dem Repo starten." Das reicht, weil die
devcontainer.json im Kontext des Repositories die vollständige Spezifikation
der Entwicklungsumgebung enthält. Wer sie startet, bekommt alles was
benötigt wird – ohne weitere Erklärung oder manuelle Schritte.

---

### Frage 6
fruehlux wird in einem regulierten Umfeld betrieben. Inwiefern trägt die
Entscheidung, die Entwicklungsumgebung als Dev Container zu definieren, zur
Auditierbarkeit und Nachvollziehbarkeit bei – und wo sind die Grenzen
dieses Ansatzes?

**Antwort:**
Die devcontainer.json beschreibt die Entwicklungsumgebung explizit und
versioniert. Da sie im Repository eingecheckt ist, entsteht eine
auditierbare Entwicklungshistorie der Umgebung selbst, die sich mit Policies
festschreiben lässt. Parität mit der CI/CD-Pipeline und der Kontext des
Repositories sind nachvollziehbar dokumentiert. Die Grenzen liegen in
mutwilligen oder versehentlichen Änderungen an der Konfiguration – diese
wären zwar nachvollziehbar, aber ihre Absicherung durch Security-Policies
müsste im Einzelfall bewertet werden. In der Praxis stellt sich auch die
Frage, ob situative Abweichungen von der Spezifikation erforderlich werden,
die nicht durch Policies erfasst sind.

