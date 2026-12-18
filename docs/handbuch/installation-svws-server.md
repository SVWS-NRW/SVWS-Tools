# 2. Installation im SVWS-Server (unter /app/start)

[← Übersicht](../index.md)

Der SVWS-Server kann die Tools selbst ausliefern. Alle Benutzerinnen und Benutzer erreichen sie dann im Browser, ohne etwas zu installieren:

| Adresse | Inhalt |
|---|---|
| `https://<server>/app/start/` | Startseite mit allen Kacheln |
| `https://<server>/app/import/` | SVWS-Import |
| `https://<server>/app/prognos/` | SVWS-Prognos |
| `https://<server>/app/konferenz/` | SVWS-Konferenz |
| `https://<server>/app/foto/` | SVWS-Foto |
| `https://<server>/app/gradehub/` | SVWS-GradeHub |
| `https://<server>/app/laufbahn/` | SVWS-Laufbahnplanung |

Das gilt für **Linux- und Windows-Server** gleichermaßen. Nur die Befehle unterscheiden sich.

## Wie es funktioniert

Der SVWS-Server liefert unter `/app/<Ordnername>/` die Dateien aus einem **Apps-Verzeichnis** aus. Sein Pfad steht in der Datei `svwsconfig.json` im Eintrag `AppsPath`:

```json
"AppsPath" : "/opt/app/svws/tools"
```

Das Paket `svws-tools-<version>.zip` enthält je Tool einen Ordner (`start`, `import`, `prognos`, `foto`, …). Sie entpacken es **direkt** in dieses Apps-Verzeichnis, ohne einen zusätzlichen Ordner darum.

> **Wichtig:** Der SVWS-Server liest die vorhandenen Dateien nur **beim Start**. Nach jeder Installation, nach einem Update und nach dem Anlegen neuer Dateien müssen Sie den SVWS-Server **neu starten**. Änderungen an bereits vorhandenen Dateien wirken dagegen sofort.

## Voraussetzungen

- Ein laufender SVWS-Server und Administratorzugriff auf den Server-Rechner
- Der Pfad des Apps-Verzeichnisses. Fehlt der Eintrag `AppsPath` in der `svwsconfig.json`, legen Sie einen Ordner an (z. B. `/opt/app/svws/tools`) und tragen Sie ihn ein.
- Hinweis: Auf Linux liegt die `svwsconfig.json` bei einer Installation mit dem SVWS-Linux-Installer unter `/etc/app/svws/conf/`. Bei Docker steht `AppsPath` in der Vorlage als `../apps`. Bei der Windows-Installation prüfen Sie den Ordner der Server-Installation, in dem die `svwsconfig.json` liegt.

## Linux

### Variante A: Komplett-Skript für Debian/Ubuntu (empfohlen)

Das Skript [setup-svws-tools-debian.sh](../../scripts/setup-svws-tools-debian.sh) ist für Systeme gedacht, auf denen der SVWS-Server mit dem SVWS-Linux-Installer installiert wurde. Es erledigt alle Schritte in einem Durchgang:

1. Es prüft die Voraussetzungen (root, Debian/Ubuntu) und installiert fehlende Pakete (`curl`, `unzip`, `jq`) per `apt`.
2. Es kontrolliert die `svwsconfig.json` (`/etc/app/svws/conf/`). Ein vorhandener `AppsPath` bleibt unverändert. Fehlt er oder ist er leer, trägt das Skript `/opt/app/svws/tools` ein und legt vorher eine Sicherung `svwsconfig.json.bak-<Zeitstempel>` an.
3. Es wählt die zur Server-Version passende SVWS-Tools-Version und installiert sie in das Apps-Verzeichnis. Ist diese Version schon installiert, passiert nichts und der Server wird nicht neu gestartet. Eigene Dateien bleiben erhalten (siehe Variante B).
4. Es startet den SVWS-Server neu und prüft, ob er läuft.

Das Skript liegt als Datei am neuesten Release und hat immer denselben Namen:

```bash
curl -fsSLO https://github.com/SVWS-NRW/SVWS-Tools/releases/latest/download/setup-svws-tools-debian.sh
chmod +x setup-svws-tools-debian.sh
```

```bash
sudo ./setup-svws-tools-debian.sh --check      # nur prüfen, nichts ändern
sudo ./setup-svws-tools-debian.sh              # installieren bzw. aktualisieren
```

**Welche Version passt?** SVWS-Tools `X.Y.Z` passen zu einem SVWS-Server `X.Y.*`, also SVWS-Tools 1.6.1 zu Server 1.6.x. Läuft ein **SNAPSHOT-Server** (z. B. 1.6.0-SNAPSHOT), darf auch die Minor-Version darunter installiert werden, hier SVWS-Tools 1.5.x. Das Skript nimmt jeweils die höchste passende Version. Die Server-Version fragt es beim laufenden Server über `/status/version` ab (Port `PortHTTPS` aus der `svwsconfig.json`, Standard 443; andere Adresse mit `--server-url`). Läuft der Server nicht, liest es sie ersatzweise aus den Dateinamen unter `/opt/app/svws`. Lässt sie sich nicht ermitteln, gibt es eine Warnung und das neueste Release wird installiert. Dann hilft die Option `--server-version`. Die installierte Version steht in `versions.json` im Apps-Verzeichnis.

Weitere Optionen: `--force` (auch installieren, wenn die Version schon passt), `--server-version <Version>` (z. B. `1.6.0-SNAPSHOT`), `--server-url <Adresse>` (z. B. `https://localhost:8443`), `--no-restart` (Server nicht neu starten), `--config <Pfad>` (andere `svwsconfig.json`), `--apps <Ordner>` (anderes Apps-Verzeichnis, wird in die Konfiguration eingetragen) und `--service <Name>` (anderer Dienstname als `svws.service`).

Hinweis: Wird die `svwsconfig.json` geändert, formatiert `jq` die Datei neu. Inhaltlich ändert sich nur `AppsPath`.

### Variante B: Skript nur für das Entpacken

Das Skript [install-svws-tools-latest.sh](../../scripts/install-svws-tools-latest.sh) lädt das neueste Release und entpackt es.

```bash
sudo ./install-svws-tools-latest.sh                  # Ziel: /opt/app/svws/tools
sudo ./install-svws-tools-latest.sh /anderer/ordner  # anderes Apps-Verzeichnis
sudo systemctl restart svws.service
```

Voraussetzungen: `curl` und `unzip`.

Das Skript ersetzt den Inhalt des Zielverzeichnisses durch das neue Paket, sodass keine alten Dateien früherer Versionen zurückbleiben. **Eigene Dateien bleiben erhalten:** `start/sichtbarkeit.js`, `start/svws-tools-config.js` sowie `<tool>/impressum.js` und `<tool>/impressum.md` (siehe [Konfiguration](konfiguration.md)). Alle anderen Dateien im Zielverzeichnis, die nicht zum Paket gehören, werden gelöscht. Das Skript lädt das Paket zuerst vollständig herunter, bevor es etwas im Zielverzeichnis ändert.

### Variante C: von Hand

```bash
cd /tmp
tag=$(curl -sI https://github.com/SVWS-NRW/SVWS-Tools/releases/latest | sed -n 's|^location: .*/tag/\(v[^[:space:]]*\).*|\1|Ip')
curl -sLO "https://github.com/SVWS-NRW/SVWS-Tools/releases/download/$tag/svws-tools-${tag#v}.zip"
sudo unzip -o svws-tools-${tag#v}.zip -d /opt/app/svws/tools
sudo systemctl restart svws.service
```

`unzip -o` überschreibt die mitgelieferten Dateien und lässt alle anderen Dateien unberührt. Dateien, die in einer neuen Version entfallen sind, bleiben dabei jedoch liegen. Passen Sie den Zielordner an Ihr `AppsPath` an.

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

Spielen Sie das neue ZIP wie bei der Installation ein (Linux Skript (Variante A oder B) oder Variante C, bzw. Windows Schritt 2) und starten Sie den SVWS-Server neu.

Welche Tool-Version enthalten ist, steht in `versions.json` im Apps-Verzeichnis. Der SVWS-Server liefert die Datei nicht aus, sie dient nur der Dokumentation. Öffnen Sie sie direkt auf dem Server.

## Probleme?

Siehe [Hilfe bei Problemen](hilfe.md).
