# Anwenderhandbuch: SVWS-Tools

Die **SVWS-Tools** sind eine Sammlung von Web-Anwendungen rund um den SVWS-Server. Eine gemeinsame **Startseite** bündelt sie als Kacheln:

| Kachel | Zweck | Quelle |
|---|---|---|
| SVWS-Client, SVWS-Admin, Open-API, Dokumentation | Zugang zum SVWS-Server selbst | SVWS-Server |
| SVWS-Konferenz | Konferenzübersicht mit Noten aus dem Server | [SVWS-Conference](https://github.com/SVWS-NRW/SVWS-Conference) |
| SVWS-Import | Daten aus Fremdprogrammen in den Server importieren | [SVWS-Import](https://github.com/SVWS-NRW/SVWS-Import) |
| SVWS-Prognos | Abschlussprognosen berechnen | [SVWS-Prognos](https://github.com/SVWS-NRW/SVWS-Prognos) |
| SVWS-Foto | Schüler- und Lehrerfotos zuordnen | [SVWS-Foto](https://github.com/SVWS-NRW/SVWS-Foto) |
| SVWS-GradeHub | Notenerfassung und Rückmeldungen | [SVWS-GradeHub](https://github.com/SVWS-NRW/SVWS-GradeHub) |
| SVWS-Laufbahnplanung | Laufbahnplanung der gymnasialen Oberstufe | [SVWS-Server](https://github.com/SVWS-NRW/SVWS-Server) |

Dieses Handbuch richtet sich an **Administratorinnen und Administratoren sowie Anwenderinnen und Anwender, die die SVWS-Tools einrichten wollen**. Die Bedienung der einzelnen Tools steht in deren eigenen Handbüchern.

## Welche Installation passt zu mir?

| Ich möchte … | Kapitel |
|---|---|
| die Tools **auf meinem eigenen Windows-PC** nutzen, ohne Server-Zugriff auf die Dateien | [1. Installation auf dem Windows-PC](handbuch/installation-windows-pc.md) |
| die Tools **auf dem SVWS-Server** bereitstellen, damit alle im Browser unter `/app/start` darauf zugreifen (Windows- und Linux-Server) | [2. Installation im SVWS-Server](handbuch/installation-svws-server.md) |
| die Tools **als IT-Dienstleister** für viele Arbeitsplätze verteilen (Windows-Installer, auch still und auf Netzlaufwerken) und zusätzlich im SVWS-Server anbieten | [3. Installation durch den IT-Dienstleister](handbuch/installation-it-dienstleister.md) |

Gemeinsam für alle Varianten:

- [Startseite und Vorbelegung konfigurieren](handbuch/konfiguration.md): Kacheln ausblenden, Server-Adresse und Schema vorbelegen
- [Hilfe bei Problemen](handbuch/hilfe.md)

## Wo gibt es die Downloads?

Auf der [Release-Seite](https://github.com/SVWS-NRW/SVWS-Tools/releases/latest) des Projekts:

| Datei | Verwendung |
|---|---|
| `SVWS-Tools-Setup-<version>.exe` | Windows-Installer (Desktop-App) |
| `svws-tools-<version>.zip` | Paket für den SVWS-Server (alle Tools und Startseite) |
| `setup-svws-tools-debian.sh` | Installations- und Update-Skript für Debian/Ubuntu-Server (siehe [Kapitel 2](handbuch/installation-svws-server.md)) |

## Entwicklerdokumentation

Technische Hintergründe für Entwicklung und Release stehen im [README](../README.md) und in den Entscheidungsdokumenten (ADR):

- [ADR 001: Gebündeltes Deployment als Release-ZIP](adr/adr001-svws-tools-deployment.md)
- [ADR 002: Windows-Installer (Electron)](adr/adr002-electron-installer.md)
