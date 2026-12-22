#!/bin/bash
# Linux: richtet SimpliNC PB für den angemeldeten Nutzer ein. Im fertigen Paket liegt das Programm bei, sonst wird es
# übersetzt (kein root nötig):
#   Programm und Symbol nach ~/Programme/SimpliNcPB, Starter ins Programmmenü und auf den Schreibtisch.
# Nur zum Übersetzen nötig: „pb“ (PureBasic 6.50, C-Backend). Ein vorhandenes SimpliNC (Python) bleibt unberührt.
set -e
cd "$(dirname "$0")"
[ "$(uname)" = "Linux" ] || { echo "Nur für Linux (macOS: ./build.sh)"; exit 1; }
ZIEL="$HOME/Programme/SimpliNcPB"
mkdir -p "$ZIEL" "$HOME/.local/share/applications"
if [ -f simplinc_pb.pb ]; then
  PB="$(command -v pb || echo "$HOME/.local/bin/pb")"
  mkdir -p build
  "$PB" build simplinc_pb.pb build/simplinc-pb
  PROGRAMM=build/simplinc-pb; SYMBOL=assets/SimpliNC-PB.png
else
  PROGRAMM=simplinc-pb; SYMBOL=SimpliNC-PB.png
fi
install -m 755 "$PROGRAMM" "$ZIEL/simplinc-pb.neu"
mv -f "$ZIEL/simplinc-pb.neu" "$ZIEL/simplinc-pb"       # läuft die alte Fassung noch, bleibt sie bis zum Beenden heil
install -m 644 "$SYMBOL" "$ZIEL/SimpliNC-PB.png"
STARTER="$HOME/.local/share/applications/simplinc-pb.desktop"
cat > "$STARTER" <<D
[Desktop Entry]
Type=Application
Version=1.0
Name=SimpliNC PB
Comment=Dateimanager mit zwei Fenstern
Exec=env GDK_BACKEND=x11 "$ZIEL/simplinc-pb"
Icon=$ZIEL/SimpliNC-PB.png
Terminal=false
Categories=Utility;FileManager;
StartupWMClass=simplinc-pb
D
chmod 755 "$STARTER"
SCHREIBTISCH="$(xdg-user-dir DESKTOP 2>/dev/null || true)"
if [ -d "$SCHREIBTISCH" ] && [ "$SCHREIBTISCH" != "$HOME" ]; then
  install -m 755 "$STARTER" "$SCHREIBTISCH/SimpliNC PB.desktop"
  gio set "$SCHREIBTISCH/SimpliNC PB.desktop" metadata::trusted true 2>/dev/null || echo "Hinweis: Starter per Rechtsklick → „Starten erlauben“ freigeben"
fi
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
echo "Fertig: $ZIEL/simplinc-pb"
