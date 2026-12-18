# SVWS-Tools

Bündelt die Web-Apps der SVWS-Tools zu einem ZIP-Paket `svws-tools-<version>.zip`, das der Installer des SVWS-Servers aus dem latest Release dieses Repositorys bezieht.

## Paket abrufen (Installer)

Der Dateiname enthält die Version. Der Installer ermittelt sie in zwei Schritten, ohne GitHub-API und ohne API-Limit:

1. `https://github.com/SVWS-NRW/SVWS-Tools/releases/latest` aufrufen, ohne der Weiterleitung zu folgen. Der Header `Location` zeigt auf `…/releases/tag/v<version>`.
2. `https://github.com/SVWS-NRW/SVWS-Tools/releases/download/v<version>/svws-tools-<version>.zip` laden.

```bash
tag=$(curl -sI https://github.com/SVWS-NRW/SVWS-Tools/releases/latest | sed -n 's|^location: .*/tag/\(v[^[:space:]]*\).*|\1|Ip')
curl -sLO "https://github.com/SVWS-NRW/SVWS-Tools/releases/download/$tag/svws-tools-${tag#v}.zip"
```

Hintergrund und Entscheidungen: [docs/adr/adr001-svws-tools-deployment.md](docs/adr/adr001-svws-tools-deployment.md)

## Paketstruktur

```
svws-tools-<version>.zip
├── start/          Startseite (aus src/start) mit Vorlagen sichtbarkeit.example.js und svws-tools-config.example.js
├── konferenz/      SVWS-Conference
├── import/         SVWS-Import
├── prognos/        SVWS-Prognos
├── foto/           SVWS-Foto
├── gradehub/       SVWS-GradeHub
├── laufbahn/       SVWS-Laufbahnplanung (aus dem SVWS-Server-Release)
└── versions.json   Paketversion und enthaltene Tool-Versionen
```

Die Ordner liegen im ZIP auf oberster Ebene, ohne umschließenden Ordner. Das ZIP wird direkt in das Apps-Verzeichnis des SVWS-Servers entpackt (dort unter `/app/<name>/` erreichbar). Jedes Tool liegt mit seiner `index.html` direkt in `<name>/`. Die Ordnernamen sind verbindlich.

## Kacheln auf der Startseite ein- und ausblenden

Der IT-Dienstleister entscheidet, welche Kacheln in der Schule auf der Startseite erscheinen. Dazu kopiert er auf dem Server im Ordner der Startseite die Vorlage `start/sichtbarkeit.example.js` nach `start/sichtbarkeit.js` und setzt die gewünschten Kacheln auf `false`:

```js
window.SVWS_TOOLS_SICHTBARKEIT = {
  "client": true,
  "admin": false,
  "dokumentation": true,
  "konferenz": true,
  "foto": true,
  "gradehub": true,
  "import": true,
  "laufbahn": true,
  "prognos": false,
  "openapi": false
};
```

- Nur `false` blendet aus. Fehlt ein Eintrag oder die ganze Datei, bleibt die Kachel sichtbar.
- Ausgeblendete Tools bleiben installiert und sind über ihre URL weiter erreichbar.
- **SVWS-Server neu starten, wenn die Datei neu angelegt wurde.** Der Server ermittelt die Dateien unter `/app/` nur beim Start. Spätere Änderungen an einer vorhandenen `sichtbarkeit.js` wirken dagegen sofort.
- `sichtbarkeit.js` ist nicht im Paket enthalten und wird deshalb bei einem Update nicht überschrieben. Der Installer darf beim Update nur die mitgelieferten Dateien ersetzen und nicht den Ordner `start/` komplett löschen.

Warum JavaScript und nicht JSON: Der SVWS-Server liefert unter `/app/` nur Dateien in einem App-Ordner und nur bestimmte Typen aus (`.html`, `.js`, `.css`, Bilder, Schriften), aber kein `.json`.

Die Namen der Kacheln stehen im Attribut `data-tool` der Startseite [src/start/index.html](src/start/index.html). Der Build erzeugt die Vorlage daraus automatisch.

## Tools verwalten

Alle Tools stehen in [tools.json](tools.json):

```json
{
  "name": "import",
  "title": "SVWS-Import",
  "repo": "SVWS-NRW/SVWS-Import",
  "asset": "SVWS-Import-{version}-webapp.zip",
  "version": null
}
```

| Feld | Bedeutung |
|---|---|
| `name` | Zielordner im Paket (a-z, 0-9, `-`) |
| `title` | Anzeigename für Release-Notes und `versions.json` |
| `repo` | GitHub-Repository des Tools |
| `asset` | Dateiname des Web-App-ZIPs im Release, `{version}` = Version ohne führendes `v` |
| `version` | `null` = latest Release, sonst feste Version ohne führendes `v`, z. B. `"0.3.3"` (Release-Tag `v0.3.3`) |
| `path` | nur für Inhalte aus diesem Repository, z. B. `"src/start"` |
| `patches` | optional: Textstellen in ausgelieferten Dateien ersetzen, siehe unten |

**Neues Tool aufnehmen:** Eintrag in `tools.json` ergänzen und auf der Startseite [src/start/index.html](src/start/index.html) eine Kachel mit `href="../<name>"` und `data-tool="<name>"` anlegen. Fehlt die Kachel, warnt der Build.

**Dateien eines Tools anpassen:** Mit `patches` ersetzt der Build nach dem Entpacken einzelne Textstellen, z. B. um in GradeHub den Adminbereich standardmäßig einzuschalten:

```json
"patches": [
  { "file": "config.js", "search": "// admintoolVisible: true,", "replace": "admintoolVisible: true," }
]
```

Ersetzt wird das erste Vorkommen. Fehlt die Datei oder die gesuchte Stelle, z. B. weil eine neue Tool-Version die Datei geändert hat, bricht der Build ab.

**Fehlerhaftes Tool-Release überspringen:** `version` von `null` auf die letzte funktionierende Version setzen. Hatte das Asset in dieser Version einen anderen Namen, muss auch `asset` angepasst werden.

## Windows-Installer (Electron)

Zusätzlich zum ZIP für den SVWS-Server entsteht `SVWS-Tools-Setup-<version>.exe`, ein Installer für Windows-Arbeitsplätze. Er enthält dieselben Tools wie das ZIP und startet mit der Startseite. Die Tools laufen lokal in der App, es ist kein Webserver nötig.

- **Erster Start:** Die App fragt die Adresse des SVWS-Servers ab (z. B. `https://svws.schule.de`) und optional ein Standard-Schema und speichert beides in `%APPDATA%\SVWS Tools\config.json`. Ohne diese Adresse sind die Kacheln SVWS-Client, SVWS-Admin und Open-API nicht erreichbar.
- **Später ändern:** Menü *Datei → SVWS-Server einstellen …*
- Client, Admin, Open-API und Dokumentation öffnen im Standardbrowser, die Tools im App-Fenster. Die Tools Import und Prognos fragen ihre Verbindungsdaten (Server, Schema, Benutzer) weiterhin selbst ab.
- Die Server-Adresse steht den Tools als Vorbelegung unter `app/start/svws-tools-config.js` zur Verfügung (`window.SVWS_TOOLS_CONFIG.serverUrl` und optional `.schema`). Auf dem SVWS-Server kann der IT-Dienstleister die Datei aus `start/svws-tools-config.example.js` anlegen (nicht im Paket enthalten, damit Updates sie nicht überschreiben; neu angelegte Dateien erst nach Neustart des SVWS-Servers erreichbar).
- Der Installer fragt Installationsordner und Installationsart (nur für den aktuellen Benutzer oder für alle Benutzer) ab, legt Desktop-Symbol und Startmenüeintrag (Ordner *SVWS*) an und startet die App am Ende.

### Installation durch den IT-Dienstleister

Der Installer ist ein NSIS-Installer (electron-builder) und unterstützt die üblichen Parameter. Die Parameter und das Verhalten sind noch nicht auf Windows getestet, siehe ADR 002:

| Parameter | Wirkung |
|---|---|
| `/S` | Stille Installation ohne Dialoge |
| `/D=<Ordner>` | Installationsordner, muss der **letzte** Parameter sein, **ohne Anführungszeichen** (auch bei Leerzeichen), z. B. `/D=\\server\freigabe\SVWS-Tools` oder `/D=C:\Program Files\SVWS Tools` |
| `/allusers` | Für alle Benutzer installieren (erfordert Administratorrechte) |
| `/currentuser` | Nur für den aktuellen Benutzer |

```bat
SVWS-Tools-Setup-<version>.exe /S /allusers /D=C:\Program Files\SVWS Tools
SVWS-Tools-Setup-<version>.exe /S /D=\\server\freigabe\SVWS-Tools
```

Die Deinstallation läuft mit `"<Installationsordner>\Uninstall SVWS Tools.exe" /S`.

**Vorgaben für alle Arbeitsplätze:** Liegt neben `SVWS Tools.exe` im Installationsordner eine Datei `svws-tools.config.json`, nutzt die App deren Werte, solange der Benutzer noch keine eigene Server-Adresse gespeichert hat. Dann entfällt die Einrichtungsseite beim ersten Start. Bei einer Installation auf einem Netzlaufwerk gilt die Datei für alle Benutzer:

```json
{ "serverUrl": "https://svws.schule.de", "schema": "schulname" }
```

`schema` ist optional. Die Eingaben des Benutzers (*Datei → SVWS-Server einstellen …*) haben Vorrang. Ob die Datei eine Neuinstallation oder ein Update im selben Ordner übersteht, ist nicht geprüft. Im Zweifel nach dem Update neu ablegen.

**Netzlaufwerk:** Programmdateien liegen auf dem Netzlaufwerk, Einstellungen des Benutzers (`config.json`, Browserdaten) bleiben lokal in `%APPDATA%\SVWS Tools`. Der Start von einem Netzlaufwerk ist langsamer als lokal. Der Benutzer braucht Leserechte, die Installation Schreibrechte auf der Freigabe. Die Verknüpfungen werden auf dem Rechner angelegt, auf dem der Installer läuft.

```bash
npm run electron:dev          # Tools bauen und die App lokal starten
npm run electron:build:win    # Tools bauen und release/SVWS-Tools-Setup-<version>.exe erzeugen
```

Der Windows-Installer lässt sich auch unter Linux bauen (benötigt Wine). Das Icon liegt in [electron/](electron/) (`icon.svg` ist die Quelle, `icon.png` 256×256 wird daraus erzeugt). Hintergrund: [docs/adr/adr002-electron-installer.md](docs/adr/adr002-electron-installer.md)

## Voraussetzungen

- Node.js ≥ 20
- `zip` und `unzip`
- für Releases: [GitHub CLI](https://cli.github.com/) (`gh auth login`) und Wine (Windows-Installer unter Linux)

Der Build braucht keine GitHub-API und unterliegt daher keinem API-Limit: Das aktuelle Release ermittelt er über die Weiterleitung von `https://github.com/<repo>/releases/latest`, die ZIPs lädt er über die öffentlichen Download-Links.

## Bauen

```bash
npm run build
```

Erzeugt `release/svws-tools-<version>.zip` (Version aus `package.json`) und `release/RELEASE_NOTES.md`. Pakete früherer Versionen in `release/` werden dabei entfernt. Zwischenstände liegen in `build/`. Heruntergeladene ZIPs bleiben in `.cache/downloads/` und werden wiederverwendet, solange sich die Version nicht ändert. Den Cache leeren mit `rm -rf .cache`. Fehlt ein Asset oder ist eine `index.html` nicht vorhanden, bricht der Build ab.

## Release erstellen

```bash
npm run release          # patch: 0.1.0 → 0.1.1
npm run release minor    # minor: 0.1.0 → 0.2.0
npm run release major    # major: 0.1.0 → 1.0.0
npm run release 0.1.0    # feste Version (z. B. für das erste Release)
```

Das Skript [scripts/release.mjs](scripts/release.mjs) führt nacheinander aus:

1. Prüfen der Voraussetzungen (sauberes Arbeitsverzeichnis, `gh` angemeldet, Upstream vorhanden) und, falls der Token da ist, PIN-Abfrage für die Signierung
2. `npm version …` – erhöht die Version in `package.json`, erzeugt Commit und Tag `v<version>`
3. `npm run release:build` – baut das ZIP-Paket und den Windows-Installer, danach Signierung des Installers
4. `git push --follow-tags` – pusht Commit und Tag
5. `npm run release:github` – legt den Release-Entwurf „Release `<version>`“ mit `svws-tools-<version>.zip`, `SVWS-Tools-Setup-<version>.exe`, `setup-svws-tools-debian.sh` und den erzeugten Release-Notes an

**Signierung:** Ist der SafeNet-USB-Token eingesteckt und `winsign` ([svws-sign-linux](../svws-sign-linux)) im `PATH`, fragt das Skript zu Beginn einmal die PIN ab (verdeckt, wird nirgends gespeichert) und signiert den Installer vor dem Upload. Ohne Token wird mit Warnung unsigniert veröffentlicht, `npm run release -- --no-sign` überspringt die Signierung. Details: [ADR 002](docs/adr/adr002-electron-installer.md).

Anschließend auf GitHub unter **Releases** den Entwurf prüfen und mit **Publish release** veröffentlichen. Erst danach liefert die Latest-URL das neue Paket aus.

Fehlerfälle:

- **Build schlägt fehl:** Commit und Tag der Versionserhöhung werden lokal zurückgenommen.
- **Push oder Upload schlägt fehl:** Version und Dateien sind vorhanden. Nach Behebung ohne neuen Build fortsetzen:

  ```bash
  git push --follow-tags
  npm run release:github
  ```

- **Release existiert bereits:** `gh` bricht ab. Den Entwurf auf GitHub löschen und `npm run release:github` erneut ausführen.
