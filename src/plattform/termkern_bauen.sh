#!/bin/bash
# Übersetzt termkern.c und libvterm zu build/libtermkern.a (nur macOS; nur wenn sich etwas geändert hat)
set -e
cd "$(dirname "$0")/../.."
[ "$(uname)" = Darwin ] || exit 0
V=src/fremd/libvterm-0.3.3; Z=build/libtermkern.a; mkdir -p build
[ -f "$Z" ] && [ -z "$(find src/plattform/termkern.c src/plattform/termkern.h src/plattform/termkern_bauen.sh "$V" -newer "$Z" -print -quit)" ] && exit 0
O=$(mktemp -d); trap 'rm -rf "$O"' EXIT
for f in "$V"/src/*.c; do cc -std=c99 -O2 -w -mmacosx-version-min=11.0 -I"$V/include" -I"$V/src" -c "$f" -o "$O/v_$(basename "$f" .c).o" & done; wait
cc -std=gnu11 -O2 -Wall -Wextra -Werror -mmacosx-version-min=11.0 -I"$V/include" -I"$V/src" -c src/plattform/termkern.c -o "$O/termkern.o"
rm -f "$Z"; ar rcs "$Z" "$O"/*.o
