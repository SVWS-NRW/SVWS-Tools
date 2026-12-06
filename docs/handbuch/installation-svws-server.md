# 2. Installation im SVWS-Server (unter /app/start)

[← Übersicht](../index.md)

Der SVWS-Server kann die Tools selbst ausliefern. Alle Benutzerinnen und Benutzer erreichen sie dann im Browser, ohne etwas zu installieren:

| Adresse | Inhalt |
|---|---|
| `https://<server>/app/start/` | Startseite mit allen Kacheln |
| `https://<server>/app/import/` | SVWS-Import |
| `https://<server>/app/prognos/` | SVWS-Prognos |
| `https://<server>/app/konferenz/` | SVWS-Konferenz |
| `https://<server>/app/gradehub/` | SVWS-GradeHub |
| `https://<server>/app/laufbahn/` | SVWS-Laufbahnplanung |

Das gilt für **Linux- und Windows-Server** gleichermaßen. Nur die Befehle unterscheiden sich.

## Wie es funktioniert

Der SVWS-Server liefert unter `/app/<Ordnername>/` die Dateien aus einem **Apps-Verzeichnis** aus. Sein Pfad steht in der Datei `svwsconfig.json` im Eintrag `AppsPath`:

```json
"AppsPath" : "/opt/app/svws/tools"
```

Das Paket `svws-tools-<version>.zip` enthält je Tool einen Ordner (`start`, `import`, `prognos`, …). Sie entpacken es **direkt** in dieses Apps-Verzeichnis, ohne einen zusätzlichen Ordner darum.

> **Wichtig:** Der SVWS-Server liest die vorhandenen Dateien nur **beim Start**. Nach jeder Installation, nach einem Update und nach dem Anlegen neuer Dateien müssen Sie den SVWS-Server **neu starten**. Änderungen an bereits vorhandenen Dateien wirken dagegen sofort.

## Voraussetzungen

- Ein laufender SVWS-Server und Administratorzugriff auf den Server-Rechner
- Der Pfad des Apps-Verzeichnisses. Fehlt der Eintrag `AppsPath` in der `svwsconfig.json`, legen Sie einen Ordner an (z. B. `/opt/app/svws/tools`) und tragen Sie ihn ein.
- Hinweis: Auf Linux liegt die `svwsconfig.json` bei einer Installation mit dem SVWS-Linux-Installer unter `/etc/app/svws/conf/`. Bei Docker steht `AppsPath` in der Vorlage als `../apps`. Bei der Windows-Installation prüfen Sie den Ordner der Server-Installation, in dem die `svwsconfig.json` liegt.

## Linux

### Variante A: Skript (empfohlen für die Erstinstallation)

Das Skript [install-svws-tools-latest.sh](../../scripts/install-svws-tools-latest.sh) lädt das neueste Release und entpackt es.

```bash
sudo ./install-svws-tools-latest.sh                  # Ziel: /opt/app/svws/tools
sudo ./install-svws-tools-latest.sh /anderer/ordner  # anderes Apps-Verzeichnis
sudo systemctl restart svws.service
```

Voraussetzungen: `curl` und `unzip`.

> **Achtung:** Das Skript **löscht das Zielverzeichnis vollständig** und legt es neu an. Dabei gehen Ihre eigenen Dateien `start/sichtbarkeit.js` und `start/svws-tools-config.js` verloren (siehe [Konfiguration](konfiguration.md)). Sichern Sie diese Dateien vorher und legen Sie sie nach dem Update wieder ab. Für Updates ist Variante B schonender.

### Variante B: von Hand (auch für Updates)

```bash
cd /tmp
tag=$(curl -sI https://github.com/SVWS-NRW/SVWS-Tools/releases/latest | sed -n 's|^location: .*/tag/\(v[^[:space:]]*\).*|\1|Ip')
curl -sLO "https://github.com/SVWS-NRW/SVWS-Tools/releases/download/$tag/svws-tools-${tag#v}.zip"
sudo unzip -o svws-tools-${tag#v}.zip -d /opt/app/svws/tools
sudo systemctl restart svws.service
```

`unzip -o` überschreibt die mitgelieferten Dateien und lässt Ihre eigenen Dateien (`sichtbarkeit.js`, `svws-tools-config.js`) unberührt. Passen Sie den Zielordner an Ihr `AppsPath` an.

## Windows-Server

1. Laden Sie `svws-tools-<version>.zip` von der [Release-Seite](https://github.com/SVWS-NRW/SVWS-Tools/releases/latest) herunter.
2. Entpacken Sie das ZIP **direkt** in das Apps-Verzeichnis, z. B. `C:\SVWS\apps`. Die Ordner `start`, `import`, `prognos` usw. müssen unmittelbar darin liegen. In PowerShell:

   ```powershell
   Expand-Archive -Path svws-tools-<version>.zip -DestinationPath C:\SVWS\apps -Force
   ```

   `-Force` überschreibt die mitgelieferten Dateien und lässt Ihre eigenen Dateien unberührt.
3. Prüfen Sie, dass `AppsPath` in der `svwsconfig.json` auf diesen Ordner zeigt.
4. Starten Sie den SVWS-Server neu (Dienst **neu starten** in der Windows-Dienste-Verwaltung, oder das Server-Programm beenden und neu starten).

## Prüfen

Öffnen Sie `https://<server>/app/start/` im Browser. Die Startseite mit den Kacheln erscheint. Die Kacheln **SVWS-Client**, **SVWS-Admin** und **Open-API** zeigen auf den Server selbst, die anderen auf die Tools im Apps-Verzeichnis.

Tragen Sie in den Tools die **Server-URL** zunächst von Hand ein. Wie die Adresse automatisch vorbelegt wird, steht im Kapitel [Konfiguration](konfiguration.md).

## Aktualisieren

Spielen Sie das neue ZIP wie bei der Installation ein (Linux Variante B bzw. Windows Schritt 2) und starten Sie den SVWS-Server neu.

Welche Tool-Version enthalten ist, steht in `versions.json` im Apps-Verzeichnis. Der SVWS-Server liefert die Datei nicht aus, sie dient nur der Dokumentation. Öffnen Sie sie direkt auf dem Server.

## Probleme?

Siehe [Hilfe bei Problemen](hilfe.md).
