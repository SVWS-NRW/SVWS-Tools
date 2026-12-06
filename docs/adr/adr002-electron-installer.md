# ADR 002: Windows-Installer (Electron) für die SVWS-Tools

- **Status:** Angenommen
- **Datum:** 2026-12-06
- **Autor:** Frank Pfotenhauer

## Kontext

[ADR 001](adr001-svws-tools-deployment.md) bündelt die Tools als `svws-tools-<version>.zip` für den SVWS-Server. Die Einzelprojekte SVWS-Import, SVWS-Prognos, SVWS-GradeHub und SVWS-Conference liefern zusätzlich einen Windows-Installer (Electron, electron-builder, NSIS). Auch die Tools-Sammlung soll so installierbar sein, z. B. für Arbeitsplätze ohne Zugriff auf die Server-Verzeichnisse. Die App startet mit der Startseite. Die Verbindungsdaten zum SVWS-Server müssen beim ersten Start abgefragt und gespeichert werden.

Randbedingungen aus den vorhandenen Projekten und aus ADR 001:

- Die Startseite verlinkt relativ: `../konferenz` usw. für die Tools, `../../`, `../../admin` und `../../debug` für Client, Admin und Open-API des SVWS-Servers. Diese Links sollen unverändert funktionieren, die Startseite hat nur eine Fassung für Server und App.
- Die Tools sind Web-Apps und erwarten einen Webserver-Kontext (GradeHub z. B. nutzt dafür in seiner eigenen Electron-App einen lokalen Express-Server).
- Die Tools Import und Prognos fragen Server, Schema und Benutzer in ihrer eigenen Anmeldemaske ab. Eine zentrale Übergabe ist dort nicht vorgesehen.
- Electron-Konfiguration (appId, NSIS, Icon) folgt der Vorlage der SVWS-Projekte (Desktop- und Startmenü-Verknüpfung, Menügruppe `SVWS`, 256×256-PNG als Icon), mit einer bewussten Abweichung bei `oneClick` (siehe „Installation“).
- IT-Dienstleister wollen den Installationsordner wählen (z. B. Netzlaufwerk) und den Installer automatisiert und still verteilen.

## Entscheidung

### Inhalt des Installers

Der Installer enthält genau das Paket aus `npm run build` (`build/svws-tools/`, siehe ADR 001), eingebunden über `extraResources` nach `resources/svws-tools/`. ZIP und Installer haben damit immer denselben Inhalt und dieselben Tool-Versionen. Die Tools werden nicht neu gebaut.

### Auslieferung: lokaler HTTP-Server auf 127.0.0.1

Der Hauptprozess ([electron/main.cjs](../../electron/main.cjs)) startet einen kleinen HTTP-Server, der `resources/svws-tools/` unter `/app/<name>/` ausliefert, also in derselben Struktur wie der SVWS-Server. Dadurch funktionieren die relativen Links der Startseite ohne Änderung.

- Der Server bindet nur an `127.0.0.1`. Bevorzugt wird der feste Port `47831`, damit die Browserdaten der Tools (z. B. Hell/Dunkel-Darstellung) beim nächsten Start erhalten bleiben. Ist er belegt, wird ein freier Port genommen.
- Ordner ohne abschließenden `/` werden umgeleitet, Pfade außerhalb des Tool-Verzeichnisses sind nicht erreichbar.
- Alles außerhalb von `/app/` (`/`, `/admin`, `/debug`) leitet der Server auf den konfigurierten SVWS-Server um. Ist keiner konfiguriert, auf die Einrichtungsseite.
- Der Server-Client, Admin, Open-API und externe Links öffnen im Standardbrowser. Das App-Fenster verlässt die lokale Adresse nie.
- Wie in den anderen SVWS-Electron-Apps werden selbstsignierte Zertifikate akzeptiert und die CORS-Antworten des SVWS-Servers korrigiert (`allow-origin: *` zusammen mit `credentials: true` ist ungültig).
- Es läuft nur eine Instanz der App.

Verworfen:
- **`file://` mit `loadFile`** (wie Import und Prognos): Verzeichnis-Links wie `../konferenz` liefern keine `index.html`, `../../admin` wäre ein Dateipfad. Die Startseite müsste für die App angepasst werden.
- **Eigenes Protokoll (`svws-tools://`)**: Braucht Sonderregistrierung, bringt für Mixed-Content und CORS gegenüber `http://` zum SVWS-Server zusätzliche Risiken. Ein lokaler HTTP-Server ist in GradeHub erprobt.
- **Startseite für die App umbauen:** Zwei Fassungen pflegen, widerspricht ADR 001 (eine Startseite in `src/start/`).

### Installation

Abweichend von den anderen SVWS-Apps ist `oneClick` **aus**. Mit `oneClick: true` gibt es keinen Dialog für den Installationsordner und der Pfad (`%LOCALAPPDATA%\Programs`) ist fest. Die Konfiguration:

- `oneClick: false`, `allowToChangeInstallationDirectory: true`, `perMachine: false`, `allowElevation: true`: Der Benutzer wählt Ordner und Installationsart (aktueller Benutzer oder alle Benutzer).
- Silent-Installation über die NSIS-Parameter `/S`, `/D=<Ordner>` (Netzlaufwerke und UNC-Pfade möglich), `/allusers` und `/currentuser`. Sie funktionieren unabhängig von `oneClick`. Details im README.
- Die Benutzerdaten (`config.json`, Browserdaten) bleiben beim Benutzer in `%APPDATA%\SVWS Tools`, auch wenn das Programm auf einem Netzlaufwerk liegt. `deleteAppDataOnUninstall` ist aus.
- **Vorgaben per Datei:** Eine optionale Datei `svws-tools.config.json` neben der `.exe` im Installationsordner (`serverUrl`, `schema`) wird als Standard verwendet, solange der Benutzer keine eigene Server-Adresse gespeichert hat. So können IT-Dienstleister die Adresse mit der Verteilung festlegen, ohne dass jeder Benutzer die Einrichtungsseite ausfüllen muss. Das ist ein eigener Kanal neben dem Installer-Parameter, weil NSIS keine freien Parameter wie `/SERVER=` kennt, ohne das Installer-Skript zu erweitern.

Nicht geprüft: Die stille Installation, `/D` mit UNC-Pfad und `/allusers` wurden nicht auf Windows getestet. Der Installer lässt sich unter Wine in der Entwicklungsumgebung nicht ausführen. Vor der Freigabe auf einem Windows-Rechner prüfen, insbesondere eine Installation auf eine Netzwerkfreigabe und die Deinstallation.

### Signierung

Der Installer wird beim Release auf dem Entwicklungsrechner mit dem OV-Code-Signing-Zertifikat auf dem SafeNet-USB-Token signiert, mit dem Skript `winsign` aus dem Projekt `svws-sign-linux` (jsign, siehe SVWS-GradeHub ADR 0009). `npm run release` ([scripts/release.mjs](../../scripts/release.mjs)) geht so vor:

1. **Vor jeder Änderung** prüft das Skript, ob `winsign` vorhanden ist und der Token eingesteckt ist (`pkcs11-tool --list-slots` zeigt ein Token-Label).
2. Ist beides der Fall, fragt es die **PIN einmal verdeckt** ab (oder übernimmt `TOKEN_PIN` aus der Umgebung, falls gesetzt). Die PIN wird nicht in Dateien, Konfiguration oder Git geschrieben und nur über die Umgebung an den Signierprozess weitergegeben. Eine leere Eingabe verzichtet auf die Signierung.
3. Nach dem Bauen wird `release/SVWS-Tools-Setup-<version>.exe` an Ort und Stelle signiert, **bevor** Commit und Tag gepusht und der Installer hochgeladen werden.
4. Schlägt das Signieren fehl, wird wie bei einem Build-Fehler die Versionserhöhung zurückgenommen. Es gibt keinen automatischen zweiten Versuch, damit eine falsche PIN den Token nicht sperrt.
5. Ohne Token, ohne `winsign`, ohne Konsole für die PIN-Abfrage oder mit `npm run release -- --no-sign` wird mit deutlicher Warnung **unsigniert** veröffentlicht.

Anpassbar über `SIGN_CMD` (Standard `winsign`) und `SAFENET_MODULE` (Standard `/usr/lib/libeToken.so`).

Grenzen:
- Signiert wird nur der Installer. Die darin enthaltene `SVWS Tools.exe` und der Uninstaller bleiben unsigniert. Für SmartScreen zählt vor allem die heruntergeladene Datei. Soll auch die App selbst signiert werden, muss die Signierung in den electron-builder-Lauf (`win.sign`) verlegt werden, was den Token für den gesamten Build erfordert.
- `winsign` übergibt die PIN an `jsign` als Kommandozeilenargument (`--storepass`). Sie ist dadurch für die Dauer des Signierens in der Prozessliste (`ps`) sichtbar. Auf einem Einzelplatzrechner unkritisch; auf geteilten Rechnern in `svws-sign-linux` auf eine Übergabe über Datei oder Umgebung umstellen.
- `npm run release:build` und `npm run electron:build:win` signieren nicht.
- `latest.yml` und `.blockmap` (Auto-Update) werden nicht veröffentlicht, ihre Prüfsummen würden durch die Signatur nicht mehr passen.
- Die Erkennung des Tokens und die Abfrage der PIN wurden nur mit gezogenem Token geprüft (kein Token, also Warnung und unsigniert). Ein vollständiger Signierlauf steht aus.

### Verbindungsdaten zum SVWS-Server

- Gespeichert werden die **Adresse** des Servers (`serverUrl`) und ein optionales **Standard-Schema** (`schema`, nur Buchstaben, Ziffern, `_ . -`) in `config.json` im Benutzerdatenordner der App (Windows: `%APPDATA%\SVWS Tools\config.json`). **Keine Zugangsdaten:** Benutzer und Passwort fragen die Tools wie bisher selbst ab, das Schema ist dort nur vorbelegt.
- Beim ersten Start (keine Adresse vorhanden) lädt die App die Einrichtungsseite [electron/setup.html](../../electron/setup.html) statt der Startseite. Sie prüft die Eingabe (nur `http://` oder `https://`, ohne Parameter und Fragment) und speichert sie.
- Änderung später über *Datei → SVWS-Server einstellen …*.
- Eine Datei `svws-tools.config.json` im Installationsordner liefert Standardwerte (siehe „Installation“), die Eingaben des Benutzers haben Vorrang.
- Die Einrichtungsseite spricht den Hauptprozess über einen Preload mit drei Funktionen an (`getConfig`, `saveConfig`, `openStart`). `contextIsolation` bleibt an, `nodeIntegration` aus. Der Hauptprozess akzeptiert die Aufrufe nur von Seiten der lokalen Adresse.
- Der Server wird nicht auf Erreichbarkeit geprüft. Er kann zum Zeitpunkt der Einrichtung vorübergehend nicht erreichbar sein, und eine Prüfung ohne Anmeldung gibt es nicht.

### Vorbelegung der Tools: `svws-tools-config.js`

Die Tools sollen die Server-Adresse als Vorbelegung ihres Feldes „Server-URL“ übernehmen. Dazu gibt es eine gemeinsame Datei `start/svws-tools-config.js` (URL `/app/start/svws-tools-config.js`). Sie liegt in `start/` und nicht auf oberster Ebene, weil der SVWS-Server unter `/app/` nur Dateien innerhalb eines App-Ordners ausliefert (siehe ADR 001), die `window.SVWS_TOOLS_CONFIG = { serverUrl: "…", schema: "…" }` setzt (`schema` ist optional, leer = kein Default).

- In der Electron-App erzeugt der lokale Server die Datei aus der gespeicherten Adresse.
- Auf dem SVWS-Server legt sie der IT-Dienstleister an, wie `start/sichtbarkeit.js`. Das Paket enthält nur die Vorlage `start/svws-tools-config.example.js` (vom Build erzeugt), damit ein Update die Datei nicht überschreibt. Wie bei `sichtbarkeit.js` wird eine neu angelegte Datei erst nach einem Neustart des SVWS-Servers ausgeliefert.
- Jedes Tool bindet die Datei optional per `<script src="../start/svws-tools-config.js">` in der `index.html` ein und liest `window.SVWS_TOOLS_CONFIG?.serverUrl` und `?.schema` nur als Standardwert. Gespeicherte oder eingegebene Werte des Tools haben Vorrang. Fehlt die Datei (HTTP 404), ändert sich nichts.
- Nur Server-Adresse und Schema werden übergeben, keine Zugangsdaten.
- JavaScript statt JSON aus demselben Grund wie bei `sichtbarkeit.js` (ADR 001).

Verworfen: URL-Parameter (Adresse in Verlauf und URL, geht bei Navigation verloren) und Injektion über den Electron-Preload (funktioniert nicht auf dem SVWS-Server).

Die Anpassungen in den Tools (Import, Prognos, Conference) erfolgen in deren Projekten.

### Build und Release

- `npm run electron:dev` baut das Paket und startet die App lokal.
- `npm run electron:build:win` baut das Paket und `release/SVWS-Tools-Setup-<version>.exe`.
- `npm run release` verwendet `release:build` (Paket plus Installer) und hängt `SVWS-Tools-Setup-<version>.exe` zusätzlich zum ZIP an den Release-Entwurf an. Der Installer nutzt dieselbe Paketversion wie das ZIP.
- Der Build entfernt alte `svws-tools-*.zip` und `SVWS-Tools-Setup-*.exe` aus `release/`.
- Nur Windows (NSIS). Linux und macOS sind nicht Teil des Installers, die App lässt sich dort per `electron:dev` starten.
- Das Icon liegt abweichend von der Vorlage der anderen Projekte in `electron/` und nicht in `build/`, weil `build/` hier das Arbeitsverzeichnis von `npm run build` ist und bei jedem Build geleert wird.

## Konsequenzen

**Positiv**
- Dieselbe Startseite und dieselben Tool-Pakete für Server und Arbeitsplatz-Installer.
- Neue Tools in `tools.json` sind automatisch im Installer enthalten.
- Verbindungsdaten werden einmal eingegeben, Zugangsdaten werden nicht gespeichert.

**Negativ / Risiken**
- Der Installer ist groß (ca. 110 MB, Electron-Laufzeit) und enthält die Tool-Stände zum Bauzeitpunkt. Ein Update der Tools erfordert einen neuen Installer.
- Ein lokaler Port wird geöffnet (nur Loopback). Andere lokale Programme können die Tool-Dateien abrufen; die sind nicht vertraulich.
- Ohne Signatur warnt Windows SmartScreen. Releases werden signiert, wenn der Token beim Release verfügbar ist (siehe „Signierung“); sonst bleibt der Installer unsigniert.
- `sichtbarkeit.js` (ADR 001) wird in der App nicht ausgeliefert, alle Kacheln sind sichtbar.
- Der Windows-Build unter Linux braucht Wine.
