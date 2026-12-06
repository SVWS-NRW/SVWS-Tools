#!/usr/bin/env bash
# Lädt das neueste SVWS-Tools-Release von GitHub und entpackt es in den Zielordner.
# Die mitgelieferten Dateien im Zielordner werden ersetzt (alte Dateien früherer Versionen entfallen).
# Eigene Dateien des IT-Dienstleisters bleiben erhalten:
#   start/sichtbarkeit.js, start/svws-tools-config.js, <tool>/impressum.js, <tool>/impressum.md
#
# Aufruf:
#   ./install-svws-tools-latest.sh                  # Ziel: /opt/app/svws/tools
#   ./install-svws-tools-latest.sh /anderer/ordner

set -euo pipefail

REPO="SVWS-NRW/SVWS-Tools"
TARGET="${1:-/opt/app/svws/tools}"
TARGET="${TARGET%/}"

if [[ -z "$TARGET" || "$TARGET" == "/" ]]; then
  echo "✖ Ungültiger Zielordner: '${1:-}'" >&2
  exit 1
fi

for cmd in curl unzip; do
  command -v "$cmd" >/dev/null || { echo "✖ '$cmd' ist nicht installiert." >&2; exit 1; }
done

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "▶ Suche neuestes Release von $REPO …"
URL="$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" \
  | grep -o '"browser_download_url": *"[^"]*\.zip"' \
  | head -n1 \
  | sed 's/.*"\(https[^"]*\)"/\1/')"

if [[ -z "$URL" ]]; then
  echo "✖ Kein ZIP im neuesten Release gefunden." >&2
  exit 1
fi

echo "▶ Lade $URL"
curl -fsSL -o "$TMP_DIR/release.zip" "$URL"

# Erst nach erfolgreichem Download den Zielordner anfassen: zuerst in ein Zwischenverzeichnis entpacken
echo "▶ Entpacke und prüfe das Paket"
unzip -q "$TMP_DIR/release.zip" -d "$TMP_DIR/new"
[[ -f "$TMP_DIR/new/start/index.html" ]] || { echo "✖ Das Paket enthält keine start/index.html." >&2; exit 1; }

# Eigene Dateien sichern (gehören nicht zum Paket und dürfen ein Update überleben)
mkdir -p "$TMP_DIR/keep"
if [[ -d "$TARGET" ]]; then
  (
    cd "$TARGET"
    find . -maxdepth 2 -type f \( \
      -path './start/sichtbarkeit.js' -o -path './start/svws-tools-config.js' \
      -o -path './*/impressum.js' -o -path './*/impressum.md' \) \
      -exec cp --parents -p {} "$TMP_DIR/keep" \;
  )
  echo "▶ Ersetze vorhandenen Inhalt von $TARGET"
  find "$TARGET" -mindepth 1 -delete
fi
mkdir -p "$TARGET"

echo "▶ Installiere nach $TARGET"
cp -a "$TMP_DIR/new/." "$TARGET/"
if [[ -n "$(ls -A "$TMP_DIR/keep")" ]]; then
  cp -a "$TMP_DIR/keep/." "$TARGET/"
  echo "▶ Eigene Dateien behalten:"
  (cd "$TMP_DIR/keep" && find . -type f | sed 's|^\./|    |')
fi

echo "✔ Fertig: $(basename "$URL") → $TARGET"
