#!/bin/bash
# GUI-Selbsttest: baut die App, legt einen Wegwerf-Testordner an (1000 Dateien, Unterordner, Link) und lässt die App
# sich selbst durchklicken. Einstellungen gehen in einen Wegwerf-Ordner (nie die echten). Rückgabe 0 = bestanden.
# Mit --zeigen bleibt das Fenster einige Sekunden stehen (für ein Bildschirmfoto).
set -e
cd "$(dirname "$0")/.."
./tests/fensterlage_pruefen.sh
./build.sh >/dev/null
T=$(mktemp -d /tmp/simplinc-pb-selbsttest.XXXXXX)      # nicht $TMPDIR: Unter /var zählt die App keine Ordnergrößen
python3 tests/web_server.py > "$T/port" & SRV=$!            # eigene Internetseiten auf 127.0.0.1
trap 'kill $SRV 2>/dev/null; rm -rf "$T"' EXIT
mkdir -p "$T/daten/unter" "$T/konf"
for i in $(seq -w 1 1000); do : > "$T/daten/datei$i.txt"; done
printf 'x' > "$T/daten/unter/drin.txt"
ln -s datei0001.txt "$T/daten/verweis"
[ -n "${THEMA:-}" ] && printf '{"Thema": "%s"}' "$THEMA" > "$T/konf/settings.json"
for _ in $(seq 1 40); do [ -s "$T/port" ] && break; sleep 0.1; done
SIMPLINC_PB_FILMPROBE="$PWD/tests/film" SIMPLINC_PB_WEBPROBE="http://127.0.0.1:$(cat "$T/port")" SIMPLINC_PB_EREIGNISSE="${SIMPLINC_PB_EREIGNISSE:-}" SIMPLINC_PB_CACHE_DIR="$T/cache" SIMPLINC_PB_CONFIG_DIR="$T/konf" SIMPLINC_PB_ALT_EINSTELLUNGEN="$T/gibtsnicht.json" \
  "build/SimpliNC PB.app/Contents/MacOS/SimpliNC PB" --selbsttest "$T/daten" ${1:-} ${2:-}
