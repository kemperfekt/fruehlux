# Logbuch: Bereitstellung der IaC-Umgebung via Ubuntu-Base-Image

**Datum:** 17.02.2026
**Status:** Abgeschlossen

## Technische Entscheidung
Die Entwicklungsumgebung wurde von der `universal`-Standard-Runtime auf `mcr.microsoft.com/devcontainers/base:ubuntu` umgestellt.

## Begründung
Das Standard-Image von GitHub Codespaces führt bei der parallelen Installation von `aws-cli` und `terraform` via DevContainer-Features zu Versionskonflikten und Build-Abbrüchen (Error 1302). Die Verwendung eines minimalen Ubuntu-Basis-Images eliminiert diese Seiteneffekte und erlaubt eine saubere, deterministische Installation der Toolchain.

## Ergebnis
- `terraform` und `aws-cli` sind erfolgreich integriert.
- Der Container-Build ist stabil und reproduzierbar.
- Die Basis für die anstehenden Terraform-Deployments ist geschaffen.
