# Startseite und Vorbelegung konfigurieren

[← Übersicht](../index.md)

Diese Einstellungen gelten für die Bereitstellung **im SVWS-Server** (`/app/start`). Die Desktop-App hat eigene Einstellungen, siehe [Kapitel 1](installation-windows-pc.md) und [Kapitel 3](installation-it-dienstleister.md).

Beide Dateien gehören in den Ordner `start` des Apps-Verzeichnisses. Sie sind **nicht im Paket enthalten**, damit ein Update sie nicht überschreibt. Im Paket liegen nur Vorlagen (`*.example.js`).

> **Neue Dateien erst nach einem Neustart des SVWS-Servers:** Der Server liest die Dateien beim Start. Änderungen an einer bereits vorhandenen Datei wirken sofort.

Die Dateien sind JavaScript und kein JSON, weil der SVWS-Server unter `/app/` keine `.json`-Dateien ausliefert.

## Kacheln ein- und ausblenden: `sichtbarkeit.js`

Sie entscheiden, welche Kacheln die Schule auf der Startseite sieht.

1. Kopieren Sie `start/sichtbarkeit.example.js` nach `start/sichtbarkeit.js`.
2. Setzen Sie nicht benötigte Kacheln auf `false`:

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

3. Starten Sie den SVWS-Server neu (nur bei neu angelegter Datei).

- Nur `false` blendet aus. Fehlt ein Eintrag oder die ganze Datei, bleibt die Kachel sichtbar.
- Ausgeblendete Tools bleiben installiert und sind über ihre Adresse weiter erreichbar. Das ist keine Zugriffssperre.

## Server-Adresse und Schema vorbelegen: `svws-tools-config.js`

Import, Prognos und Konferenz fragen beim Anmelden nach der Server-URL und dem Schema. Mit dieser Datei sind beide Felder vorausgefüllt.

1. Kopieren Sie `start/svws-tools-config.example.js` nach `start/svws-tools-config.js`.
2. Tragen Sie die Werte ein:

   ```js
   window.SVWS_TOOLS_CONFIG = {
     serverUrl: "https://svws.schule.de",
     schema: "schulname" // optional
   };
   ```

3. Starten Sie den SVWS-Server neu (nur bei neu angelegter Datei).

- Es werden **nur Adresse und Schema** vorbelegt. Benutzername und Passwort geben die Anwender selbst ein.
- Bereits gespeicherte oder eingegebene Werte in den Tools haben Vorrang.
- Fehlt die Datei, ändert sich nichts. Die Tools funktionieren dann wie bisher.
- Die Vorbelegung funktioniert erst, wenn das jeweilige Tool in einer Version enthalten ist, die sie unterstützt (neuere Releases von Import, Prognos und Konferenz).
- Die Desktop-App erzeugt diese Datei selbst aus den Einstellungen der App.
