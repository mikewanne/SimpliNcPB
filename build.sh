#!/bin/bash
# Baut build/SimpliNC PB.app (Retina-scharf mit -da; pb build ergänzt Bundle-ID, Version aus #VERSION$, Erlaubnistexte
# aus simplinc_pb.info.plist und signiert ad hoc), bettet das App-Icon ein, unterschreibt neu und aktualisiert ./SimpliNC PB.app.
set -e
cd "$(dirname "$0")"
mkdir -p build
./src/plattform/termkern_bauen.sh
PB_FLAGS="-da" pb build simplinc_pb.pb "build/SimpliNC PB.app"
if [ -f "assets/SimpliNC-PB.icns" ]; then
  mkdir -p "build/SimpliNC PB.app/Contents/Resources"
  cp "assets/SimpliNC-PB.icns" "build/SimpliNC PB.app/Contents/Resources/SimpliNC-PB.icns"
  cp src/fremd/libvterm-0.3.3/LICENSE "build/SimpliNC PB.app/Contents/Resources/libvterm-Lizenz.txt"      # MIT: Der Hinweis gehört in jede Kopie
  # Feste Unterschrift, wenn signatur_einrichten.sh gelaufen ist; sonst ad hoc (dann fragt macOS nach jedem Bau neu nach den Ordnern)
  BUND="$HOME/Library/Keychains/simplinc-pb-signatur.keychain-db"; WER="-"
  if [ -e "$BUND" ]; then
    if security find-generic-password -s simplinc-pb-signatur -w 2>/dev/null | { read -r P && security unlock-keychain -p "$P" "$BUND"; }; then
      WER=$(security find-identity -p codesigning "$BUND" | awk '/[0-9]+\)/{print $2; exit}')
    fi
    [ -n "$WER" ] && [ "$WER" != "-" ] || { WER="-"; echo "HINWEIS: Schlüsselbund nicht lesbar, nur ad hoc unterschrieben." >&2; }
  fi
  if [ "$WER" = "-" ]; then codesign --force --deep -s - "build/SimpliNC PB.app"
  else codesign --force --deep --keychain "$BUND" -s "$WER" "build/SimpliNC PB.app"; security lock-keychain "$BUND"; fi
  codesign --verify --deep --strict "build/SimpliNC PB.app"
fi
rm -rf "./SimpliNC PB.app"
ditto "build/SimpliNC PB.app" "./SimpliNC PB.app"
touch "./SimpliNC PB.app"
