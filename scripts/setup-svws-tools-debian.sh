#!/usr/bin/env bash
# Richtet die SVWS-Tools auf einem Debian-/Ubuntu-System ein, auf dem der SVWS-Server mit dem
# SVWS-Linux-Installer installiert wurde:
#   1. prüft Voraussetzungen (root, Debian/Ubuntu, curl, unzip, jq) und installiert fehlende Pakete per apt
#   2. kontrolliert die svwsconfig.json und trägt AppsPath ein, falls er fehlt oder leer ist
#   3. wählt die passende SVWS-Tools-Version und installiert sie in das Apps-Verzeichnis
#      (ist sie schon installiert, passiert nichts)
#   4. startet den SVWS-Server neu und prüft, ob er läuft
#
# Versionsregel: SVWS-Tools X.Y.Z passen zu einem SVWS-Server X.Y.*. Läuft ein SNAPSHOT-Server
# (z. B. 1.6.0-SNAPSHOT), darf auch die Minor-Version darunter installiert werden (SVWS-Tools 1.5.x).
# Es wird jeweils die höchste passende Version gewählt. Die Server-Version wird aus den Dateien unter
# /status/version des laufenden Servers (sonst aus Dateien unter /opt/app/svws) ermittelt oder mit
# --server-version angegeben. Lässt sie sich nicht ermitteln, wird
# das neueste Release installiert.
#
# Eigene Dateien des IT-Dienstleisters bleiben bei einem Update erhalten:
#   start/sichtbarkeit.js, start/svws-tools-config.js, <tool>/impressum.js, <tool>/impressum.md
#
# Aufruf (als root):
#   sudo ./setup-svws-tools-debian.sh                  # installieren bzw. aktualisieren
#   sudo ./setup-svws-tools-debian.sh --check          # nur prüfen, nichts ändern
#   sudo ./setup-svws-tools-debian.sh --no-restart     # Server nicht neu starten
#   sudo ./setup-svws-tools-debian.sh --force          # auch installieren, wenn die Version schon passt
#   sudo ./setup-svws-tools-debian.sh --server-version 1.6.0-SNAPSHOT
#   sudo ./setup-svws-tools-debian.sh --server-url https://localhost:8443   # Adresse für /status/version
#   sudo ./setup-svws-tools-debian.sh --config /pfad/svwsconfig.json --apps /opt/app/svws/tools --service svws.service

set -euo pipefail

REPO="SVWS-NRW/SVWS-Tools"
CONFIG="/etc/app/svws/conf/svwsconfig.json"
DEFAULT_APPS="/opt/app/svws/tools"
APPS_OVERRIDE=""
SERVICE="svws.service"
SERVER_VERSION=""
SERVER_URL=""
SERVER_BASE="/opt/app/svws"
FORCE=0
CHECK_ONLY=0
RESTART=1

die()  { echo "✖ $*" >&2; exit 1; }
info() { echo "▶ $*"; }
warn() { echo "! $*" >&2; }

usage() { sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'; exit 0; }

# Server-Version über den Endpunkt /status/version (Antwort: JSON-String, z. B. "1.6.0-SNAPSHOT").
# Der Server läuft auf diesem Rechner. Port aus der svwsconfig.json (PortHTTPS, Standard 443), sonst PortHTTP.
detect_server_version_api() {
  local https http base body v
  https="$(jq -r '.PortHTTPS // 443' "$CONFIG" 2>/dev/null || echo 443)"
  http="$(jq -r '.PortHTTP // empty' "$CONFIG" 2>/dev/null || true)"
  for base in ${SERVER_URL:+"$SERVER_URL"} "https://localhost:$https" ${http:+"http://localhost:$http"}; do
    body="$(curl -fsSk --max-time 10 "${base%/}/status/version" 2>/dev/null || true)"
    v="$(grep -oE '[0-9]+\.[0-9]+\.[0-9]+(-SNAPSHOT)?' <<< "$body" | head -n1 || true)"
    if [[ -n "$v" ]]; then echo "$v"; return 0; fi
  done
}

# Ersatz, falls der Server nicht läuft: Dateinamen wie svws-server-app-1.6.0-SNAPSHOT.jar unter /opt/app/svws
detect_server_version_files() {
  [[ -d "$SERVER_BASE" ]] || return 0
  find "$SERVER_BASE" -maxdepth 4 -type f -name 'svws-*.jar' 2>/dev/null \
    | sed -n 's|.*-\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\(-SNAPSHOT\)\{0,1\}\)\.jar$|\1|p' \
    | sort -V | tail -n1
}

# Höchste passende SVWS-Tools-Version aus der Liste (stdin) für die Server-Version $1
select_version() {
  local sv="$1" smaj smin snap=0 v maj min
  [[ "$sv" == *-SNAPSHOT ]] && snap=1
  sv="${sv%-SNAPSHOT}"
  smaj="${sv%%.*}"; smin="${sv#*.}"; smin="${smin%%.*}"
  while read -r v; do
    v="${v#v}"; maj="${v%%.*}"; min="${v#*.}"; min="${min%%.*}"
    [[ "$maj" == "$smaj" ]] || continue
    if [[ "$min" == "$smin" ]] || { [[ $snap -eq 1 ]] && [[ "$min" == "$((smin - 1))" ]]; }; then
      echo "$v"
    fi
  done | sort -V | tail -n1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --check)      CHECK_ONLY=1 ;;
    --no-restart) RESTART=0 ;;
    --config)     CONFIG="${2:?--config braucht einen Pfad}"; shift ;;
    --apps)       APPS_OVERRIDE="${2:?--apps braucht einen Pfad}"; shift ;;
    --force)      FORCE=1 ;;
    --server-version) SERVER_VERSION="${2:?--server-version braucht eine Version}"; shift ;;
    --server-url) SERVER_URL="${2:?--server-url braucht eine Adresse}"; shift ;;
    --service)    SERVICE="${2:?--service braucht einen Namen}"; shift ;;
    -h|--help)    usage ;;
    *)            die "Unbekannte Option: $1 (siehe --help)" ;;
  esac
  shift
done

# --- 1. Voraussetzungen --------------------------------------------------------------------------
[[ $EUID -eq 0 ]] || die "Bitte als root ausführen (sudo $0)."

if [[ -r /etc/os-release ]]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  case " ${ID:-} ${ID_LIKE:-} " in
    *" debian "*|*" ubuntu "*) ;;
    *) die "Dieses Skript ist für Debian/Ubuntu gedacht (erkannt: ${PRETTY_NAME:-unbekannt})." ;;
  esac
else
  die "/etc/os-release fehlt, das System wurde nicht erkannt."
fi

missing=()
for cmd in curl unzip jq; do
  command -v "$cmd" >/dev/null || missing+=("$cmd")
done
if [[ ${#missing[@]} -gt 0 ]]; then
  if [[ $CHECK_ONLY -eq 1 ]]; then
    warn "Fehlende Pakete: ${missing[*]} (würden per apt installiert)"
  else
    info "Installiere fehlende Pakete: ${missing[*]}"
    apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${missing[@]}"
  fi
fi

# --- 2. svwsconfig.json kontrollieren ------------------------------------------------------------
[[ -f "$CONFIG" ]] || die "svwsconfig.json nicht gefunden: $CONFIG (anderer Pfad: --config)"
command -v jq >/dev/null || die "jq wird zum Prüfen der svwsconfig.json benötigt."
jq empty "$CONFIG" 2>/dev/null || die "$CONFIG ist kein gültiges JSON. Bitte zuerst reparieren."
info "Konfiguration: $CONFIG"

CONFIG_DIR="$(dirname "$CONFIG")"
CURRENT_APPS="$(jq -r '.AppsPath // empty' "$CONFIG")"
CHANGE_CONFIG=0

if [[ -n "$APPS_OVERRIDE" ]]; then
  APPS="$APPS_OVERRIDE"
  [[ "$CURRENT_APPS" == "$APPS" ]] || CHANGE_CONFIG=1
elif [[ -n "$CURRENT_APPS" ]]; then
  APPS="$CURRENT_APPS"
else
  APPS="$DEFAULT_APPS"
  CHANGE_CONFIG=1
fi

if [[ "$APPS" != /* ]]; then
  warn "AppsPath ist relativ ($APPS). Er wird relativ zu $CONFIG_DIR aufgelöst."
  APPS="$(realpath -m "$CONFIG_DIR/$APPS")"
fi
APPS="${APPS%/}"
[[ -n "$APPS" && "$APPS" != "/" ]] || die "Ungültiges Apps-Verzeichnis: '$APPS'"

if [[ $CHANGE_CONFIG -eq 1 ]]; then
  if [[ -z "$CURRENT_APPS" ]]; then
    info "AppsPath fehlt in der svwsconfig.json und wird auf $APPS gesetzt."
  else
    info "AppsPath wird von $CURRENT_APPS auf $APPS geändert."
  fi
else
  info "AppsPath ist gesetzt: $APPS"
fi

# --- Versionen ermitteln -------------------------------------------------------------------------
VERSION_SOURCE="Angabe"
if [[ -z "$SERVER_VERSION" ]]; then
  SERVER_VERSION="$(detect_server_version_api)"; VERSION_SOURCE="/status/version"
fi
if [[ -z "$SERVER_VERSION" ]]; then
  SERVER_VERSION="$(detect_server_version_files)"; VERSION_SOURCE="Dateien unter $SERVER_BASE"
fi
if [[ -n "$SERVER_VERSION" ]]; then
  info "SVWS-Server-Version: $SERVER_VERSION (aus: $VERSION_SOURCE)"
else
  warn "Die Server-Version konnte nicht ermittelt werden (läuft der Server? Angabe mit --server-version). Es wird das neueste Release gewählt."
fi

INSTALLED=""
[[ -f "$APPS/versions.json" ]] && INSTALLED="$(jq -r '.version // empty' "$APPS/versions.json" 2>/dev/null || true)"
if [[ -n "$INSTALLED" ]]; then
  info "Installierte SVWS-Tools: $INSTALLED"
elif [[ -f "$APPS/start/index.html" ]]; then
  info "SVWS-Tools sind installiert, die Version ist unbekannt (keine versions.json)."
else
  info "SVWS-Tools sind noch nicht installiert."
fi

info "Suche Releases von $REPO …"
TAGS="$(curl -fsSL "https://github.com/$REPO/releases.atom" 2>/dev/null \
  | grep -o 'href="[^"]*/releases/tag/v[0-9][0-9.]*"' | sed 's|.*/tag/\(v[^"]*\)"|\1|' | sort -uV || true)"
if [[ -z "$TAGS" ]]; then
  [[ $CHECK_ONLY -eq 1 ]] && warn "Die Releases konnten nicht abgerufen werden." && TARGET=""
  [[ $CHECK_ONLY -eq 1 ]] || die "Die Releases von $REPO konnten nicht abgerufen werden."
elif [[ -n "$SERVER_VERSION" ]]; then
  TARGET="$(select_version "$SERVER_VERSION" <<< "$TAGS")"
  [[ -n "$TARGET" ]] || die "Kein SVWS-Tools-Release passt zum SVWS-Server $SERVER_VERSION. Vorhanden: $(echo "$TAGS" | tr '\n' ' ')"
else
  TARGET="$(tail -n1 <<< "$TAGS")"; TARGET="${TARGET#v}"
fi
[[ -z "${TARGET:-}" ]] || info "Passende SVWS-Tools-Version: $TARGET"

UP_TO_DATE=0
[[ -n "$INSTALLED" && "$INSTALLED" == "${TARGET:-}" && $FORCE -eq 0 ]] && UP_TO_DATE=1

if [[ $CHECK_ONLY -eq 1 ]]; then
  [[ -d "$APPS" ]] && info "Apps-Verzeichnis vorhanden." || warn "Apps-Verzeichnis $APPS existiert noch nicht."
  if [[ $UP_TO_DATE -eq 1 ]]; then info "Die installierte Version ist aktuell."
  elif [[ -n "${TARGET:-}" ]]; then info "Installation/Update auf $TARGET steht an."; fi
  if systemctl is-active --quiet "$SERVICE" 2>/dev/null; then info "$SERVICE läuft."; else warn "$SERVICE läuft nicht oder ist unbekannt."; fi
  echo "✔ Prüfung beendet, es wurde nichts geändert."
  exit 0
fi

if [[ $CHANGE_CONFIG -eq 1 ]]; then
  BACKUP="$CONFIG.bak-$(date +%Y%m%d-%H%M%S)"
  cp -a "$CONFIG" "$BACKUP"
  info "Sicherung: $BACKUP"
  NEW_CONFIG="$(mktemp)"
  jq --arg p "$APPS" '.AppsPath = $p' "$CONFIG" > "$NEW_CONFIG"
  jq empty "$NEW_CONFIG" || { rm -f "$NEW_CONFIG"; die "Die geänderte Konfiguration ist ungültig, nichts wurde geschrieben."; }
  # Inhalt in die vorhandene Datei schreiben, damit Besitzer und Rechte erhalten bleiben
  cat "$NEW_CONFIG" > "$CONFIG"
  rm -f "$NEW_CONFIG"
  info "AppsPath in der svwsconfig.json gesetzt (Datei wurde von jq neu formatiert)."
fi

# --- 3. SVWS-Tools laden und installieren --------------------------------------------------------
NEED_RESTART=$CHANGE_CONFIG
if [[ $UP_TO_DATE -eq 1 ]]; then
  info "SVWS-Tools $INSTALLED sind bereits aktuell, es wird nichts installiert (erzwingen: --force)."
else
NEED_RESTART=1
if [[ -n "$INSTALLED" && -n "$TARGET" && "$INSTALLED" != "$TARGET" ]]; then
  info "Ändere SVWS-Tools von $INSTALLED auf $TARGET"
fi
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

TAG="v$TARGET"
URL="https://github.com/$REPO/releases/download/$TAG/svws-tools-$TARGET.zip"

info "Lade $URL"
curl -fsSL -o "$TMP_DIR/release.zip" "$URL" || die "Download fehlgeschlagen."

info "Entpacke und prüfe das Paket"
unzip -q "$TMP_DIR/release.zip" -d "$TMP_DIR/new"
[[ -f "$TMP_DIR/new/start/index.html" ]] || die "Das Paket enthält keine start/index.html."

# Eigene Dateien sichern, die ein Update überleben sollen
mkdir -p "$TMP_DIR/keep"
if [[ -d "$APPS" ]]; then
  (
    cd "$APPS"
    find . -maxdepth 2 -type f \( \
      -path './start/sichtbarkeit.js' -o -path './start/svws-tools-config.js' \
      -o -path './*/impressum.js' -o -path './*/impressum.md' \) \
      -exec cp --parents -p {} "$TMP_DIR/keep" \;
  )
  info "Ersetze vorhandenen Inhalt von $APPS"
  find "$APPS" -mindepth 1 -delete
fi
mkdir -p "$APPS"
cp -a "$TMP_DIR/new/." "$APPS/"
if [[ -n "$(ls -A "$TMP_DIR/keep")" ]]; then
  cp -a "$TMP_DIR/keep/." "$APPS/"
  info "Eigene Dateien behalten:"
  (cd "$TMP_DIR/keep" && find . -type f | sed 's|^\./|    |')
fi
# Der Server-Benutzer muss alles lesen können
chmod -R a+rX "$APPS"
info "Installiert: $TAG → $APPS"
fi

# --- 4. Server neu starten -----------------------------------------------------------------------
# Der Server ermittelt die Dateien unter /app/ nur beim Start.
if [[ $NEED_RESTART -eq 0 ]]; then
  info "Kein Neustart nötig."
elif [[ $RESTART -eq 1 ]]; then
  if systemctl cat "$SERVICE" >/dev/null 2>&1; then
    info "Starte $SERVICE neu"
    systemctl restart "$SERVICE"
    sleep 3
    if systemctl is-active --quiet "$SERVICE"; then
      info "$SERVICE läuft."
    else
      die "$SERVICE läuft nach dem Neustart nicht. Prüfen mit: journalctl -u $SERVICE -n 50 (Sicherung der Konfiguration: ${BACKUP:-keine Änderung})"
    fi
  else
    warn "Dienst $SERVICE nicht gefunden. Bitte den SVWS-Server von Hand neu starten (Dienstname: --service)."
  fi
else
  warn "Kein Neustart gewünscht. Der SVWS-Server muss neu gestartet werden, damit /app/start/ erscheint."
fi

echo "✔ Fertig. Startseite: https://<server>/app/start/"
