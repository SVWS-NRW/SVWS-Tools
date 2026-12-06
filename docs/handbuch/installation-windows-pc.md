# 1. Installation auf dem Windows-PC

[← Übersicht](../index.md)

Die Desktop-App bringt alle SVWS-Tools mit. Sie brauchen dafür **keinen Webserver** und müssen nichts auf dem SVWS-Server ablegen. Die App muss den SVWS-Server nur im Netzwerk erreichen.

## Voraussetzungen

- Windows 10 oder 11 (64-Bit)
- Netzwerkzugriff auf Ihren SVWS-Server
- Die Adresse Ihres SVWS-Servers, z. B. `https://svws.schule.de` (ggf. mit Port, z. B. `https://svws.schule.de:8443`)
- Optional: der Name Ihres Schemas (Datenbank der Schule)

## Installieren

1. Laden Sie `SVWS-Tools-Setup-<version>.exe` von der [Release-Seite](https://github.com/SVWS-NRW/SVWS-Tools/releases/latest) herunter.
2. Starten Sie die Datei mit einem Doppelklick.
3. Wählen Sie die Installationsart:
   - **Nur für mich**: Es sind keine Administratorrechte nötig.
   - **Für alle Benutzer dieses Computers**: Windows fragt nach Administratorrechten.
4. Bestätigen oder ändern Sie den **Installationsordner**.
5. Schließen Sie die Installation ab. Die App legt ein Symbol auf dem Desktop und im Startmenü (Ordner **SVWS**) an und startet am Ende.

> **Windows-Sicherheitswarnung (SmartScreen):** Ist der Installer nicht signiert, zeigt Windows evtl. „Der Computer wurde durch Windows geschützt“. Klicken Sie auf **Weitere Informationen** und dann auf **Trotzdem ausführen**. Bei einem signierten Installer nennt Windows den Herausgeber.

## Erster Start: Server einrichten

Beim ersten Start erscheint die Seite **SVWS-Server einrichten**:

1. Tragen Sie die **Adresse des SVWS-Servers** ein, z. B. `https://svws.schule.de`. Die Adresse muss mit `http://` oder `https://` beginnen.
2. Tragen Sie optional ein **Standard-Schema** ein, z. B. den Namen Ihrer Schule. Es erlaubt Buchstaben, Ziffern sowie `_`, `.` und `-`.
3. Klicken Sie auf **Speichern und starten**.

Die App zeigt danach die **Startseite** mit den Kacheln. Die Adresse und das Schema füllen die Anmeldemasken der Tools vor (Import, Prognos, Konferenz). **Benutzername und Passwort** geben Sie dort wie gewohnt ein. Sie werden nicht gespeichert.

## Alltag

- **Tools öffnen:** Ein Klick auf eine Kachel öffnet das Tool im App-Fenster. Zurück zur Startseite kommen Sie über das Menü **Datei → Startseite**.
- **SVWS-Client, SVWS-Admin und Open-API** öffnen im Standardbrowser, weil sie direkt auf dem SVWS-Server laufen.
- **Server oder Schema ändern:** Menü **Datei → SVWS-Server einstellen …**
- **Zoom:** Strg + `+`, Strg + `-`, Strg + `0` (Normalgröße)
- **Nur eine Instanz:** Ein zweiter Start bringt das vorhandene Fenster nach vorn.

Ihre Einstellungen liegen unter `%APPDATA%\SVWS Tools\config.json`.

## Aktualisieren

Laden Sie die neue Version des Installers herunter und führen Sie ihn aus. Ihre Server-Adresse bleibt erhalten, weil sie nicht im Installationsordner liegt.

## Deinstallieren

**Einstellungen → Apps → Installierte Apps → SVWS Tools → Deinstallieren.** Ihre Einstellungen unter `%APPDATA%\SVWS Tools` bleiben dabei erhalten. Löschen Sie den Ordner von Hand, wenn Sie auch diese entfernen möchten.

## Probleme?

Siehe [Hilfe bei Problemen](hilfe.md).
