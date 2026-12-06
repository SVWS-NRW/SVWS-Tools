# Hilfe bei Problemen

[← Übersicht](../index.md)

## Desktop-App (Windows)

**Die Seite „SVWS-Server einrichten“ erscheint bei jedem Start.**
Die Adresse wurde nicht gespeichert. Prüfen Sie, ob Sie in Ihrem Benutzerordner schreiben dürfen (`%APPDATA%\SVWS Tools`). In Umgebungen mit servergespeicherten Profilen kann die Datei beim Abmelden verloren gehen. Hinterlegen Sie die Adresse dann zentral in `svws-tools.config.json`, siehe [Kapitel 3](installation-it-dienstleister.md).

**Beim Speichern erscheint „Das ist keine gültige Adresse“.**
Die Adresse muss mit `http://` oder `https://` beginnen, z. B. `https://svws.schule.de`.

**Die Kacheln „SVWS-Client“, „Admin“ oder „Open-API“ öffnen die Einrichtungsseite.**
Es ist noch keine Server-Adresse gespeichert. Tragen Sie sie ein.

**Meine Darstellung (hell/dunkel) ist nach dem Start zurückgesetzt.**
Die App nutzt den festen Port 47831. Ist er von einem anderen Programm belegt, wählt sie einen freien Port und die Browserdaten der Tools gehen dabei verloren. Beenden Sie das Programm, das den Port belegt.

**Das Zertifikat meines SVWS-Servers ist selbstsigniert.**
Die App akzeptiert selbstsignierte Zertifikate des SVWS-Servers.

**SmartScreen warnt vor dem Installer.**
Siehe [Kapitel 1](installation-windows-pc.md).

## SVWS-Server (/app/start)

**`/app/start/` liefert „nicht gefunden“.**
- Liegen die Ordner (`start`, `import`, …) **direkt** im Apps-Verzeichnis, und nicht in einem zusätzlichen Unterordner (z. B. `tools/start`)?
- Zeigt `AppsPath` in der `svwsconfig.json` auf dieses Verzeichnis?
- Haben Sie den SVWS-Server nach dem Entpacken **neu gestartet**?

**Eine neu angelegte `sichtbarkeit.js` oder `svws-tools-config.js` wirkt nicht.**
Der Server liest Dateien nur beim Start. Starten Sie ihn neu. Prüfen Sie außerdem, dass die Datei im Ordner `start` liegt und nicht im Apps-Verzeichnis selbst.

**Die Vorbelegung der Server-URL funktioniert in einem Tool nicht.**
Das Tool muss eine Version enthalten, die `svws-tools-config.js` unterstützt. Prüfen Sie die Tool-Version in `versions.json`. Öffnen Sie im Browser die Entwicklerwerkzeuge: Eine Meldung „404“ für `svws-tools-config.js` zeigt, dass die Datei fehlt oder der Server nicht neu gestartet wurde.

**Die Kacheln „SVWS-Client“ oder „Admin“ führen ins Leere.**
Die Links der Startseite sind relativ (`../../`, `../../admin`) und setzen voraus, dass die Startseite unter `/app/start/` des SVWS-Servers liegt.

**Nach einem Update fehlen meine Einstellungen.**
Das Skript `install-svws-tools-latest.sh` behält nur `start/sichtbarkeit.js`, `start/svws-tools-config.js`, `<tool>/impressum.js` und `<tool>/impressum.md`. Andere selbst angelegte Dateien im Apps-Verzeichnis löscht es. Aktualisieren Sie in diesem Fall per `unzip -o`. Siehe [Kapitel 2](installation-svws-server.md).

## Weitere Hilfe

Fehler und Wünsche melden Sie im [Issue-Tracker](https://github.com/SVWS-NRW/SVWS-Tools/issues) des Projekts.
