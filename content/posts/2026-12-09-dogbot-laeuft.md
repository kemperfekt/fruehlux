---
title: "Balu läuft auf meinem Cluster"
date: 2026-12-09
draft: false
tags: ["fruehlux", "dogbot", "gitops", "flux", "sops", "kubernetes"]
---

Heute Abend um 22:35 Uhr UTC habe ich einen Pull Request gemergt, der in einer Datei
eine 0 durch eine 1 ersetzt. Gut eine Minute später lief DogBot auf fruehlux, meine
erste eigene Anwendung auf dem eigenen Cluster.

![kubectl zeigt den DogBot-Pod: 1/1 Running, 0 Restarts](/images/2026-12-09-dogbot-pod.jpeg)

## Wie DogBot auf den Cluster kommt

Ich habe mich nicht auf den Server eingeloggt, um etwas zu installieren. Auf dem Cluster
läuft Flux und schaut jede Minute in mein Repository. Was dort unter `apps/` steht,
stellt Flux her, und was dort fehlt, räumt es weg. Starten und Stoppen ist damit eine
Zeile im Repository: eine Instanz oder keine.

Neue Versionen kommen genauso. DogBot baut sein Container-Image in seinem eigenen
Repository und hat auf fruehlux keine Schreibrechte. Ein geplanter Job in fruehlux
schaut nach, ob es ein neueres Image gibt, und öffnet dann selbst einen Pull Request.
Ist die CI grün, wird er automatisch gemergt, und Flux liefert aus. Jede Version auf
dem Cluster hat damit einen Eintrag in der Git-Historie.

Der OpenAI-Schlüssel liegt verschlüsselt im öffentlichen Repository. Den passenden
privaten Schlüssel erzeugt der Server beim ersten Start selbst, und er verlässt den
Cluster nie. Ich trage den Klartext nur einmal in GitHub ein, ein Workflow verschlüsselt
ihn. Der Cluster hat einen eigenen Schlüssel, getrennt von dem, den DogBot für
Entwicklung und Messung nutzt. So sehe ich die Kosten getrennt und kann jeden einzeln
sperren.

## Wo die beiden Projekte stehen

DogBot hat seit dem letzten Beitrag einen Agent-Kern, eine Chat-Schnittstelle mit
Grenzen für Länge und Anfragen und ein öffentliches Container-Image. fruehlux hat einen
Cluster aus Code, eine Pipeline mit Sicherheitschecks und jetzt die Auslieferung aus
Git. Abgestimmt haben sich die beiden Projekte über eine Fragenliste im DogBot-Repository,
nicht im Chat. Sechs Fragen, sechs Antworten per Pull Request, alles nachlesbar.

Von außen erreichbar ist Balu noch nicht. Er läuft nur im Cluster, ich spreche ihn über
Tailscale an. Eine öffentliche Adresse mit Zertifikat folgt in der nächsten Story.
Vorher bekommt der Schlüssel des Clusters ein Ausgabenlimit, denn jede Antwort kostet
Geld, und DogBots eigene Grenzen pro Nutzer und Tag sind nur die erste Linie.

## Was nicht glatt lief

Damit Flux schon beim ersten Start da ist, musste ich den Cluster einmal komplett neu
aufbauen. Das war ein Klick, aber eben ein bewusster. Beim Einrichten des Bots, der die
Pull Requests öffnet, habe ich auf dem Handy den falschen Schlüssel kopiert. Und der
geplante Job, der neue Versionen abholt, ist bisher noch nie von selbst gelaufen, nur
auf Knopfdruck. Dem gehe ich als Nächstes nach.

## Was ich daraus mitnehme

Die Plattform ist an einer echten Anwendung gewachsen, nicht an einer Beispiel-App.
Jede Anforderung von DogBot hat eine Entscheidung auf fruehlux ausgelöst, und keine war
überflüssig. Als Nächstes bekommt Balu eine öffentliche Adresse.
