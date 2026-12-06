# 3. Installation durch den IT-Dienstleister

[← Übersicht](../index.md)

Dieses Kapitel beschreibt, wie Sie die SVWS-Tools für **viele Arbeitsplätze** bereitstellen. Sie können zwei Wege kombinieren:

- **Windows-Installer (Electron)** auf den Arbeitsplätzen, interaktiv oder **still** (automatisiert), auch auf einem **Netzlaufwerk**
- **Bereitstellung im SVWS-Server** unter `/app/start`, siehe [Kapitel 2](installation-svws-server.md)

Beide Wege liefern dieselben Tools, die Startseite sieht gleich aus.

## Windows-Installer

### Interaktive Installation

Der Installer fragt Installationsart (aktueller Benutzer oder alle Benutzer) und **Installationsordner** ab. Die Schritte stehen in [Kapitel 1](installation-windows-pc.md).

### Stille Installation (Silent Install)

Für die automatische Verteilung (Softwareverteilung, Skripte, GPO) unterstützt der Installer die üblichen NSIS-Parameter:

| Parameter | Wirkung |
|---|---|
| `/S` | Stille Installation ohne Dialoge |
| `/D=<Ordner>` | Installationsordner. Muss der **letzte** Parameter sein, **ohne Anführungszeichen**, auch bei Leerzeichen im Pfad |
| `/allusers` | Für alle Benutzer installieren (Administratorrechte nötig) |
| `/currentuser` | Nur für den aktuellen Benutzer |

Beispiele:

```bat
:: Für alle Benutzer nach Program Files
SVWS-Tools-Setup-<version>.exe /S /allusers /D=C:\Program Files\SVWS Tools

:: Auf ein Netzlaufwerk (UNC-Pfad)
SVWS-Tools-Setup-<version>.exe /S /D=\\server\freigabe\SVWS-Tools
```

Deinstallation still:

```bat
"<Installationsordner>\Uninstall SVWS Tools.exe" /S
```

> **Bitte testen Sie die Parameter vor einer großen Verteilung** an einem Testrechner, insbesondere die Installation auf eine Netzwerkfreigabe und die Deinstallation. Die Parameter entsprechen den Standards von NSIS-Installern, wurden für diese App aber noch nicht auf Windows geprüft.

### Installation auf einem Netzlaufwerk

- Die **Programmdateien** liegen auf der Freigabe, die **Einstellungen der Benutzer** (`config.json`, Browserdaten) bleiben lokal unter `%APPDATA%\SVWS Tools`.
- Für die Installation brauchen Sie Schreibrechte auf der Freigabe, die Benutzer brauchen Leserechte und Ausführungsrechte.
- Die Verknüpfungen (Desktop, Startmenü) entstehen auf dem Rechner, auf dem der Installer läuft. Auf weiteren Arbeitsplätzen legen Sie sie selbst an (z. B. per Anmeldeskript) oder führen den Installer dort ebenfalls mit demselben Zielordner aus.
- Der Start von einem Netzlaufwerk ist langsamer als von der lokalen Platte.

### Server-Adresse für alle Arbeitsplätze vorgeben

Ohne Vorgabe fragt die App beim ersten Start jeden Benutzer nach der Server-Adresse. Sie können die Adresse zentral festlegen: Legen Sie neben der `SVWS Tools.exe` im Installationsordner die Datei **`svws-tools.config.json`** an:

```json
{
  "serverUrl": "https://svws.schule.de",
  "schema": "schulname"
}
```

- `schema` ist optional.
- Die App nutzt diese Werte, solange der Benutzer noch keine eigene Server-Adresse gespeichert hat. Die Einrichtungsseite entfällt dann beim ersten Start.
- Eigene Eingaben des Benutzers (**Datei → SVWS-Server einstellen …**) haben Vorrang.
- Bei einer Installation auf einem Netzlaufwerk gilt die Datei für alle Benutzer, die von dort starten.
- Ob die Datei eine Neuinstallation oder ein Update im selben Ordner übersteht, ist nicht geprüft. Legen Sie sie nach einem Update bei Bedarf neu ab.

### Signatur

Releases werden signiert, wenn der Signier-Token beim Veröffentlichen zur Verfügung stand. Prüfen Sie die Signatur in den Dateieigenschaften (Reiter **Digitale Signaturen**). Eine Allowlist oder Richtlinie (AppLocker, Defender) kann auf den Herausgeber des Zertifikats aufbauen.

## Bereitstellung im SVWS-Server

Für die Bereitstellung unter `/app/start` folgen Sie [Kapitel 2](installation-svws-server.md). Für den Betrieb in mehreren Schulen oder bei vielen Updates:

- Ein Update besteht aus dem Entpacken des neuen ZIP und einem Neustart des SVWS-Servers.
- Eigene Einstellungen (`start/sichtbarkeit.js`, `start/svws-tools-config.js`) liegen nicht im Paket und werden bei einem Update mit `unzip -o` bzw. `Expand-Archive -Force` nicht überschrieben. Das Skript `install-svws-tools-latest.sh` behält sie ebenfalls und entfernt zusätzlich veraltete Dateien früherer Versionen, siehe Kapitel 2.
- Kacheln ausblenden und die Server-Adresse in den Tools vorbelegen: [Konfiguration](konfiguration.md).

## Empfehlung für die Einführung

1. Tools im SVWS-Server bereitstellen und die Kacheln nach Bedarf ausblenden (Kapitel 2 und Konfiguration).
2. Den Windows-Installer nur dort verteilen, wo die Desktop-App gewünscht ist, z. B. für Arbeitsplätze ohne Browser-Nutzung der Server-Seiten.
3. Server-Adresse einmal zentral festlegen (`svws-tools.config.json` bzw. `svws-tools-config.js`), damit die Anwender sie nicht eingeben müssen.

## Probleme?

Siehe [Hilfe bei Problemen](hilfe.md).
