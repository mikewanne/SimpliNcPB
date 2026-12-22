#!/bin/bash
# Linux: baut das fertige Paket build/SimpliNC-PB-<Version>-linux-x86_64.tar.gz (Programm, Symbol, Lizenzen, Installation).
set -e
cd "$(dirname "$0")"
V="$(sed -n 's/^#VERSION\$ = "\(.*\)".*/\1/p' simplinc_pb.pb)"
N="SimpliNC-PB-$V-linux-$(uname -m)"
PB="$(command -v pb || echo "$HOME/.local/bin/pb")"
mkdir -p build; rm -rf "build/$N"; mkdir "build/$N"
"$PB" build simplinc_pb.pb "build/$N/simplinc-pb"
cp assets/SimpliNC-PB.png LICENSE docs/LIZENZEN-KOMPONENTEN.txt linux_installieren.sh "build/$N/"
cat > "build/$N/LIESMICH.txt" <<T
SimpliNC PB $V für Linux ($(uname -m)) – erste Fassung, im Alltag noch wenig erprobt.

Braucht: glibc 2.38 oder neuer (Ubuntu 24.04, Zorin OS 18), GTK 3. Für PDF-Vorschau: poppler-utils.
Einrichten:  ./linux_installieren.sh   (ohne root; legt Starter ins Menü und auf den Schreibtisch)
Nur starten: GDK_BACKEND=x11 ./simplinc-pb
Entfernen:   ~/Programme/SimpliNcPB, ~/.local/share/applications/simplinc-pb.desktop und den Starter löschen.

Quelltext und Lizenz (MIT): https://github.com/mikewanne/SimpliNcPB
T
tar -C build --owner=0 --group=0 --numeric-owner -czf "build/$N.tar.gz" "$N"
rm -rf "build/$N"
echo "build/$N.tar.gz"
