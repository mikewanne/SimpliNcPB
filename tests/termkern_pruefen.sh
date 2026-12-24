#!/bin/bash
# Prüft den Terminal-Kern (src/plattform/termkern.c) mit zsh und bash und mit Speicherprüfung, je in einem Wegwerf-Ordner. Nur macOS, rund 15 s.
cd "$(dirname "$0")/.."; [ "$(uname)" = Darwin ] || { echo "nur macOS"; exit 0; }
V=src/fremd/libvterm-0.3.3; A=$(mktemp -d /private/tmp/simplinc-pb-termkern.XXXXXX); trap 'rm -rf "$A"' EXIT
cc -std=gnu11 -O1 -g -w -fsanitize=address,undefined -fno-sanitize-recover=undefined -Isrc/plattform -I$V/include -I$V/src tests/termkern_probe.c src/plattform/termkern.c $V/src/*.c -framework Carbon -o "$A/probe" || exit 1
for sh in zsh bash; do
  D="$A/$sh"; mkdir "$D"; touch "$D/$(printf 'A\xcc\x88pfel')"
  ( HOME=$D SIMPLINC_PB_PROBE=1 timeout 80 "$A/probe" /bin/$sh "$D" > "$A/$sh.txt" 2>&1; echo "Rückgabe $?" >> "$A/$sh.txt" ) &
done; wait
cat "$A/zsh.txt" "$A/bash.txt"
if grep -qE 'FEHL|ERROR|runtime error|Rückgabe [1-9]' "$A"/*.txt; then echo "TERMKERN: Fehler"; exit 1; fi; echo "TERMKERN OK"
