#!/bin/bash
# Prüft die Ansicht für HTML-Dateien (src/plattform/htmlansicht.pbi): Kommt aus einer gesperrten Seite etwas ins Netz, läuft ein Skript,
# wohin führen Klicks? Ein Horchposten auf 127.0.0.1 zählt jede Verbindung. Ohne Internet, alles in einem Wegwerf-Ordner.
cd "$(dirname "$0")/.." || exit 1
export PATH=$HOME/.local/bin:$PATH
T=$(cd "$(mktemp -d /tmp/simplinc-pb-html.XXXXXX)" && pwd -P); trap 'kill $SRV 2>/dev/null; wait $SRV 2>/dev/null; rm -rf "$T"' EXIT
python3 tests/html_server.py "$T/zaehler" > "$T/port" & SRV=$!
for _ in $(seq 1 40); do [ -s "$T/port" ] && break; sleep 0.1; done
pb build -cl tests/html_probe.pb "$T/simplinc-pb-htmlprobe" > "$T/bau.log" 2>&1 || { cat "$T/bau.log"; exit 1; }
timeout 75 "$T/simplinc-pb-htmlprobe" "$(cat "$T/port")" "$T" 2> "$T/fehler"; R=$?
grep -E "CRITICAL|WARNING" "$T/fehler" | grep -v "Sandboxed.WebProcess" | sort | uniq -c | head -5
[ $R -gt 1 ] && { echo "HTMLPROBE brach ab (rc $R)"; tail -5 "$T/fehler"; }
[ -n "$1" ] && cp "$T"/foto*.png "$1" 2>/dev/null
exit $R
