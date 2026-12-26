#!/bin/bash
# Prüft den Player-Baustein (src/plattform/film.pbi) mit winzigen, selbst erzeugten Filmen aus tests/film. Stumm, in einem Wegwerf-Ordner.
# Auf dem Mac blitzt kurz ein kleines Fenster auf. Rückgabe 0 = bestanden.
set -e
cd "$(dirname "$0")/.."
T=$(mktemp -d /tmp/simplinc-pb-film.XXXXXX); trap 'rm -rf "$T"' EXIT
cp tests/film/* "$T/"; { head -c 40 tests/film/klein.mp4; seq 1 2000; } > "$T/kaputt.mp4"; mkfifo "$T/rohr.mp4"
pb build -cl tests/film_probe.pb "$T/probe" > "$T/bau.txt" 2>&1 || true; [ -x "$T/probe" ] || { cat "$T/bau.txt"; exit 1; }
if [ "$(uname)" = Darwin ]; then "$T/probe" "$T"; exit $?; fi
r=0; env -u DBUS_SESSION_BUS_ADDRESS GDK_BACKEND=x11 xvfb-run -a -s "-screen 0 1000x700x24" "$T/probe" "$T" > "$T/log" 2>&1 || r=$?; cat "$T/log"
grep -qE '(Gtk|Gdk|GLib|GLib-GObject)-(WARNING|CRITICAL)' "$T/log" && { echo "  FEHLER  GTK meldet einen Zugriff aus dem falschen Thread"; r=1; }
exit $r
