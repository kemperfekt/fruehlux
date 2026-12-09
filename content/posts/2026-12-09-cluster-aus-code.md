---
title: "Mein erster Cluster steht, ohne offene Tür"
date: 2026-12-09
draft: false
tags: ["fruehlux", "kubernetes", "k3s", "hetzner", "terraform", "tailscale", "oidc"]
---

Seit gestern läuft auf fruehlux ein Kubernetes-Cluster. `kubectl get nodes` zeigt
einen Knoten im Zustand `Ready`. Entstanden ist er komplett aus Code, angelegt hat ihn
die Pipeline nach einem Merge, nicht ich von Hand.

## Was gebaut wurde

Ein Server bei Hetzner in Helsinki, auf dem beim ersten Start k3s installiert wird,
eine schlanke Kubernetes-Distribution. Die kleinen, günstigen Servertypen sind bei
Hetzner seit Monaten ausverkauft. Ich habe deshalb Alternativen in Frankreich und
Deutschland verglichen und bin bei Hetzner geblieben: rund 17 Euro im Monat für
2 CPUs und 4 GB RAM.

Pull Requests zeigen nur mit Lese-Rechten, was sich ändern würde. Erst nach dem Merge
darf die Pipeline schreiben. Gespeicherte Cloud-Schlüssel gibt es dafür nicht mehr:
GitHub stellt pro Lauf einen kurzlebigen Ausweis aus, den AWS und Tailscale prüfen.
Budget-Alarme bei AWS und Hetzner melden sich, bevor die Kosten wehtun.

## Keine offene Tür

Die Entscheidung, die mir am wichtigsten war: Der Server hat keinen offenen Port für
die Verwaltung. Die Firewall lässt nur Ping herein. Zugang gibt es über Tailscale, ein
privates Netz zwischen meinem Handy und dem Server, das der Server von sich aus
aufbaut. Änderungen laufen ohnehin über GitHub, Tailscale ist nur zum Nachsehen da und
für den Notfall.

## Was nicht glatt lief

Der erste Aufbau brauchte drei Anläufe. Einmal fehlten Rechte in AWS. Einmal hatte
GitHub das Format seiner Ausweise für neue Repositories geändert, und AWS lehnte sie
ab. Und Tailscale brauchte eine Angabe, die beim Bauen übersehen worden war. Jedes Mal hat die
Pipeline sauber abgebrochen, bevor etwas Falsches entstanden ist, und genau dafür ist
sie da. Die Lehren stehen jetzt im Runbook.

## Was ich daraus mitnehme

Die Ersteinrichtung über drei Anbieter hinweg war der mühsamste Teil, und sie lässt sich
vorab kaum testen. Was danach kommt, ist einfach: Eine Änderung heißt ein Pull Request,
ein Abriss heißt ein Klick. Als Nächstes sollen meine Anwendungen von selbst aus dem
Repository auf den Cluster kommen.
