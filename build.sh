#!/bin/bash
# Baut build/SimpliNC PB.app (Retina-scharf mit -da; pb build ergänzt Bundle-ID, Version aus #VERSION$, Erlaubnistexte
# aus simplinc_pb.info.plist und signiert ad hoc), bettet das App-Icon ein, signiert neu und aktualisiert ./SimpliNC PB.app.
set -e
cd "$(dirname "$0")"
mkdir -p build
PB_FLAGS="-da" pb build simplinc_pb.pb "build/SimpliNC PB.app"
if [ -f "assets/SimpliNC-PB.icns" ]; then
  mkdir -p "build/SimpliNC PB.app/Contents/Resources"
  cp "assets/SimpliNC-PB.icns" "build/SimpliNC PB.app/Contents/Resources/SimpliNC-PB.icns"
  codesign --force --deep -s - "build/SimpliNC PB.app"
  codesign --verify --deep --strict "build/SimpliNC PB.app"
fi
rm -rf "./SimpliNC PB.app"
ditto "build/SimpliNC PB.app" "./SimpliNC PB.app"
touch "./SimpliNC PB.app"
