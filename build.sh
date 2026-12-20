#!/bin/bash
# Baut build/SimpliNC PB.app (Retina-scharf mit -da; pb build ergänzt Bundle-ID, Version aus #VERSION$, Erlaubnistexte
# aus simplinc_pb.info.plist und signiert ad hoc). Danach: open "build/SimpliNC PB.app"
set -e
cd "$(dirname "$0")"
mkdir -p build
PB_FLAGS="-da" pb build simplinc_pb.pb "build/SimpliNC PB.app"
