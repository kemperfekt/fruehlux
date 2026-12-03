title: “GitHub Token Scopes und Codespace Permissions – was der Default-Token nicht kann”
date: 2026-02-22
draft: false
tags: [“github”, “codespaces”, “security”, “devcontainer”]
Ein Kollege wurde als Collaborator ins fruehlux Repository eingeladen. Kurz danach die Rückmeldung: er kann pushen. Berechtigung war als Read gedacht – das Gegenteil war passiert.
Der Versuch über Mobile
Der erste Impuls: schnell in den GitHub Repository Settings die Permission ändern. Auf der mobilen Website landet man unter Collaborators zwar beim richtigen Bereich, aber eine Rollenänderung ist dort nicht möglich. Der Name des Collaborators führt auf sein Profil, nicht auf ein Berechtigungs-Dropdown. GitHub mobile ist für diese Operation schlicht nicht ausgelegt.
Warum der gh CLI im Codespace scheitert
Der nächste Versuch: gh CLI direkt im Codespace. Der Befehl war korrekt, das Ergebnis ein 403. Der Grund liegt in der Architektur von GitHub Codespaces. Jeder Codespace bekommt automatisch einen GITHUB_TOKEN injiziert – ein kurzlebiges Token mit bewusst limitierten Scopes. Administrative Operationen wie das Ändern von Collaborator-Permissions sind explizit ausgeschlossen. Das ist kein Bug, sondern ein Sicherheitsentscheid: ein kompromittierter Codespace soll keinen vollen Repo-Admin-Zugriff haben.
GitHub Tokens – die drei relevanten Typen
GITHUB_TOKEN ist das automatisch injizierte Codespace- und Actions-Token. Es lebt nur für die Dauer der Session oder des Workflow-Runs, hat fest definierte Scopes und kann nicht erweitert werden. Für CI/CD-Operationen innerhalb des Repos ist es ausreichend. Für Admin-Aufgaben nicht.
Personal Access Token (classic) ist ein manuell erstelltes Token unter github.com/settings/tokens. Die Scopes werden bei der Erstellung festgelegt – repo für Repository-Zugriff, read:org für Organisationskontext, der für gh auth login erforderlich ist. Das Token gilt bis zum konfigurierten Ablaufdatum und kann jederzeit widerrufen werden.
Fine-grained Personal Access Token ist der modernere Ansatz: Token auf einzelne Repositories beschränkt, mit granularen Berechtigungen pro Ressource. Für regulierte Umgebungen der bevorzugte Standard.
Die Lösung: PAT als Codespace Secret
Ein PAT mit repo und read:org Scope wird einmalig erstellt und als Codespace Secret GH_ADMIN_TOKEN hinterlegt. In der devcontainer.json wird das Secret über “secrets”: [“GH_ADMIN_TOKEN”] referenziert und steht damit in jeder Session als Umgebungsvariable zur Verfügung.
Da der GITHUB_TOKEN Vorrang hat, muss er vor der Authentifizierung mit dem PAT deaktiviert werden:
unset GITHUB_TOKEN && echo $GH_ADMIN_TOKEN | gh auth login –with-token
Danach funktioniert der API-Aufruf mit den nötigen Berechtigungen:
gh api repos/kemperfekt/fruehlux/collaborators/Claude -X PUT -f permission=pull
Einordnung
Das Muster ist relevant über fruehlux hinaus. In jedem Setup wo Codespaces oder CI/CD-Pipelines administrative GitHub-Operationen ausführen müssen, stößt der Default-Token an seine Grenzen. Die saubere Lösung ist immer dieselbe: minimaler PAT, als Secret verwaltet, explizit aktiviert wenn nötig. Nicht als Dauertoken in der Umgebung, sondern als gezieltes Werkzeug für administrative Eingriffe.