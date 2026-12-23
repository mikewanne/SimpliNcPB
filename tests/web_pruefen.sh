#!/bin/bash
# Prüft die Seitenansicht (src/plattform/webansicht.pbi) gegen einen eigenen Webserver auf 127.0.0.1, ohne Internet.
# Zwei Läufe gleichzeitig: flüchtig (nichts auf der Platte) und mit gemerkten Cookies. Die liegen unter Linux in einem Wegwerf-Ordner,
# auf dem Mac immer unter ~/Library/WebKit/<Programmname>. Darum hat die Probe dort einen eigenen Namen und räumt nur diesen Ordner weg.
cd "$(dirname "$0")/.." || exit 1
export PATH=$HOME/.local/bin:$PATH
T=$(mktemp -d /tmp/simplinc-pb-web.XXXXXX); trap 'kill $SRV 2>/dev/null; rm -rf "$T"' EXIT
python3 tests/web_server.py > "$T/port" & SRV=$!
for _ in $(seq 1 40); do [ -s "$T/port" ] && break; sleep 0.1; done
URL="http://127.0.0.1:$(cat "$T/port")"
NAME=simplinc-pb-webprobe
pb build -cl tests/web_probe.pb "$T/$NAME" > "$T/bau.log" 2>&1 || { cat "$T/bau.log"; exit 1; }
weg() { [ "$(uname)" = Darwin ] && rm -rf "$HOME/Library/WebKit/$NAME" "$HOME/Library/Caches/$NAME"; return 0; }
weg; mkdir -p "$T/web1"
EIGEN=; [ "$(uname)" = Linux ] && EIGEN="xvfb-run -n $((200 + $$ % 300))"      # eigener Bildschirm, sonst nehmen sich beide Läufe die Tastatur weg
timeout 60 $EIGEN "$T/$NAME" "$URL" "$T/web1/" > "$T/gemerkt" 2>/dev/null & P=$!
timeout 60 "$T/$NAME" "$URL" "" 2>/dev/null; R=$?
wait $P; R=$((R + $?)); echo "mit gemerkten Cookies:"; cat "$T/gemerkt"; weg
exit $R
