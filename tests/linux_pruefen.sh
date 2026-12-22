#!/bin/bash
# Prüft den Arbeitsstand vom Mac aus auf einem Linux-Rechner mit PureBasic, auf unsichtbaren Bildschirmen (xvfb).
#   tests/linux_pruefen.sh alles            bauen, dann Unit-Tests, Selbsttest und Mausprobe gleichzeitig
#   tests/linux_pruefen.sh bau|tests|selbsttest|maus     einzeln
#   tests/linux_pruefen.sh dialog 3 5       Einstellungsdialog, Reiter 3 und 5 fotografieren
# Rechner: SSH-Name in $SIMPLINC_LINUX oder in der Datei ~/.config/simplinc-pb-linux (gehört nicht ins Repo).
# Fotos landen in build/linux/. Auf dem Linux-Rechner nötig: pb, xvfb, xdotool, ffmpeg, bubblewrap.
cd "$(dirname "$0")/.." || exit 1
R=${SIMPLINC_LINUX:-$(cat ~/.config/simplinc-pb-linux 2>/dev/null)}
[ -n "$R" ] || { echo "Kein Linux-Rechner eingetragen (siehe Kopf dieser Datei)"; exit 1; }
mkdir -p build/linux
fern() { ssh -o BatchMode=yes "$R" "$@"; }

bau() {
  rsync -a --delete --exclude .git --exclude build --exclude "*.app" --exclude docs/screenshots --exclude .syncsicherung ./ "$R:Projects/SimpliNcPB/" || return 1
  fern 'cd ~/Projects/SimpliNcPB; mkdir -p build; rm -f build/simplinc-pb; ~/.local/bin/pb build simplinc_pb.pb build/simplinc-pb 2>&1 | head -20; [ -x build/simplinc-pb ] && echo "BAU OK"'
}

# Alle Suiten gleichzeitig, aber in EINEM xvfb: mehrere „xvfb-run -a“ stören sich
unittests() {
  fern 'cat > /tmp/spb_tests.sh; timeout 110 xvfb-run -a bash /tmp/spb_tests.sh; rm -f /tmp/spb_tests.sh' <<'E'
cd ~/Projects/SimpliNcPB; export PATH=$HOME/.local/bin:$PATH; L=$(mktemp -d /tmp/spb-tests.XXXX)
for t in tests/test_*.pb; do ( n=$(basename $t .pb); timeout 80 pb test $t > $L/$n.log 2>&1; r=$?; echo "$n rc=$r $(grep -o '[0-9]* successful tests' $L/$n.log)"; [ $r = 0 ] || grep -E "rror|ailed|ssert" $L/$n.log | cut -c1-280 | head -14 ) & done; wait; rm -rf $L
E
}

selbsttest() {
  fern 'cat > /tmp/spb_selbst.sh; bash /tmp/spb_selbst.sh; rm -f /tmp/spb_selbst.sh' <<'E'
cd ~/Projects/SimpliNcPB; T=$(mktemp -d /tmp/simplinc-pb-gui.XXXX); mkdir -p $T/daten/unter $T/konf
for i in $(seq -w 1 1000); do : > $T/daten/datei$i.txt; done; printf x > $T/daten/unter/drin.txt; ln -s datei0001.txt $T/daten/verweis
SIMPLINC_PB_CACHE_DIR=$T/cache SIMPLINC_PB_CONFIG_DIR=$T/konf SIMPLINC_PB_ALT_EINSTELLUNGEN=$T/nix.json timeout 85 xvfb-run -a -s "-screen 0 1920x1200x24" build/simplinc-pb --selbsttest $T/daten > $T/log 2>&1
echo "Selbsttest rc $? · $(grep -c '  ok ' $T/log) ok"; grep -E "FEHL|SELBSTTEST" $T/log; rm -rf $T
E
}

dialog() {
  fern "cat > /tmp/spb_dialog.sh; timeout 55 xvfb-run -a -s '-screen 0 1000x800x24' bash /tmp/spb_dialog.sh $*; rm -f /tmp/spb_dialog.sh /tmp/spb_dprobe" <<'E'
cd ~/Projects/SimpliNcPB; export PATH=$HOME/.local/bin:$PATH; pb build tests/dialog_probe.pb /tmp/spb_dprobe 2>&1 | tail -2
for r in "$@"; do SIMPLINC_PB_PROBE_HALTEN=5 SIMPLINC_PB_PROBE_REITER=$r timeout 25 /tmp/spb_dprobe >/dev/null 2>&1 & p=$!; sleep 3; ffmpeg -loglevel error -y -f x11grab -video_size 1000x800 -i $DISPLAY -frames:v 1 /tmp/spb-dialog-$r.png; wait $p; done
E
  for r in "$@"; do scp -q "$R:/tmp/spb-dialog-$r.png" build/linux/; done
}

# Echte Mausbewegungen per xdotool. SICHERHEIT: Das Programm läuft unter bubblewrap – alles außer /tmp ist nur lesbar,
# und HOME ist ein Wegwerf-Ordner. So kann ein Fehler im Skript nie echte Dateien treffen (Lehre vom 22.12.2026).
maus() {
  fern 'command -v bwrap >/dev/null || { echo "bubblewrap fehlt – Mausprobe läuft nicht ungeschützt"; exit 1; }
    cat > /tmp/spb_maus.sh; P=$HOME/Projects/SimpliNcPB/build/simplinc-pb
    timeout 60 xvfb-run -a -s "-screen 0 1400x900x24" bwrap --ro-bind / / --dev-bind /dev /dev --proc /proc --bind /tmp /tmp bash /tmp/spb_maus.sh $P; rm -f /tmp/spb_maus.sh' <<'E'
touch /usr/spb-schreibprobe 2>/dev/null && { echo "Schutz wirkt nicht – Abbruch"; exit 1; }
T=$(mktemp -d /tmp/simplinc-pb-maus.XXXX); export HOME=$T/home; mkdir -p $T/konf $T/a $T/b $HOME/{Dokumente,Bilder,Musik,Videos,Schreibtisch,Downloads}
mkdir -p $HOME/.config; printf 'XDG_%s_DIR="$HOME/%s"\n' DESKTOP Schreibtisch DOWNLOAD Downloads DOCUMENTS Dokumente MUSIC Musik PICTURES Bilder VIDEOS Videos > $HOME/.config/user-dirs.dirs
unset XDG_CONFIG_HOME; echo eins > $T/a/eins.txt; echo zwei > $T/a/zwei.txt
export SIMPLINC_PB_CACHE_DIR=$T/cache SIMPLINC_PB_CONFIG_DIR=$T/konf SIMPLINC_PB_ALT_EINSTELLUNGEN=$T/nix.json SIMPLINC_PB_EREIGNISSE=1
echo "{\"PfadLinks\":\"$T/a\",\"PfadRechts\":\"$T/b\",\"AutoAnordnung\":0}" > $T/konf/settings.json
"$1" > $T/log 2>&1 & p=$!; sleep 2.5
eval "$(xdotool getwindowgeometry --shell $(xdotool search --name 'SimpliNC PB' | tail -1))"
xy() { xdotool mousemove $((X+$1)) $((Y+$2)); }
foto() { ffmpeg -loglevel error -y -f x11grab -video_size 1100x700 -i $DISPLAY+$X,$Y -frames:v 1 /tmp/spb-maus-$1.png; }
wert() { python3 -c "import json;print(json.load(open('$T/konf/settings.json',encoding='utf-8-sig')).get('$1'))"; }
ist() { if [ "$2" = "$3" ]; then echo "  ok   $1"; else echo "  FEHL $1: $2 statt $3"; fi; }
zieh() { xy $1 $2; sleep .3; xdotool mousedown 1; for i in $(seq 1 12); do xy $(($1+($3-$1)*i/12)) $(($2+($4-$2)*i/12)); sleep .05; done; sleep .4; foto $5; xdotool mouseup 1; sleep 1.2; }
foto start
# Lage der Zeilen (Schrift des Rechners): Kopf Laufwerke 46, System 76, Kopf Orte 110, Wurzel 140, danach alle 30
zieh 80 260 82 190 leiste                                # „Musik“ in die obere Hälfte von „Dokumente“
ist "Ort umsortiert: Musik steht vor Dokumente" "$(wert OrteReihenfolge | tr -d "[]',\"" | sed "s#$HOME#~#g" | cut -d' ' -f1-4)" "/ ~ ~/Musik ~/Dokumente"
xy 60 46; xdotool click 1; sleep .5; ist "Klick auf Laufwerke klappt ein" "$(wert LeisteZu)" 1
xdotool click 1; sleep .5; ist "zweiter Klick klappt aus" "$(wert LeisteZu)" 0
zieh 400 125 880 400 datei                               # eins.txt ins rechte Fenster (freie Fläche)
foto ende
ist "Datei gezogen: im eigenen Programm wird verschoben" "$(ls $T/a | tr '\n' ' ')| $(ls $T/b | tr '\n' ' ')" "zwei.txt | eins.txt "
grep -E "Ablegen|DragFiles" $T/log | sed "s#$T#T#g"
kill $p; wait $p 2>/dev/null; rm -rf $T
E
  for f in start leiste datei ende; do scp -q "$R:/tmp/spb-maus-$f.png" build/linux/; done
}

case "$1" in
  bau) bau ;; tests) unittests ;; selbsttest) selbsttest ;; maus) maus ;; dialog) shift; dialog "$@" ;;
  alles) bau | tee /dev/stderr | grep -q "BAU OK" || exit 1; unittests & selbsttest & maus & wait ;;
  *) sed -n 2,8p "$0" ;;
esac
