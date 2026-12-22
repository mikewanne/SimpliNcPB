#!/bin/bash
# PureBasic rechnet Bildschirmlagen (y) auf Macs mit verschieden hohen Monitoren falsch um, sobald der Fokus nicht auf dem
# ersten Monitor liegt (siehe MacFensterY in src/plattform/mac.pbi). Außerhalb von src/plattform/ sind sie darum verboten.
cd "$(dirname "$0")/.."
if grep -nE '(^|[^A-Za-z])WindowY\(|ScreenCoordinate|DesktopMouse[XY]\(|(^|[^A-Za-z])ResizeWindow\([^,]+, *[^#,]+,|(^|[^A-Za-z])ResizeWindow\([^,]+, *#PB_Ignore, *[^# ]' \
  simplinc_pb.pb $(find src -name '*.pbi' -not -path 'src/plattform/*'); then
  echo "FEHLER: Fensterlage nur über MacFensterY/MacFensterSetzen"; exit 1
fi
echo "Fensterlage: OK"
