#!/bin/bash
# Prüft den Arbeitsstand vom Mac aus auf einem Linux-Rechner mit PureBasic, auf unsichtbaren Bildschirmen (xvfb).
#   tests/linux_pruefen.sh alles            bauen, dann Unit-Tests, Selbsttest, Webprobe und Mausprobe gleichzeitig
#   tests/linux_pruefen.sh bau|tests|selbsttest|web|maus     einzeln (maus2 = nur Auswerfen und Einrasten, maus3 = nur Optimierer und Rechtsklick-Menü,
#                                           maus7 = nur Videos, maus8 = nur Markieren, maus9 = nur HTML, maus10 = nur 3D-Modelle, film = nur der Player ohne NC, html = nur die HTML-Ansicht ohne NC)
#   tests/linux_pruefen.sh dialog 3 5       Einstellungsdialog, Reiter 3 und 5 fotografieren
# Rechner: SSH-Name in $SIMPLINC_LINUX oder in der Datei ~/.config/simplinc-pb-linux (gehört nicht ins Repo).
# Fotos landen in build/linux/. Auf dem Linux-Rechner nötig: pb, xvfb, xdotool, ffmpeg, bubblewrap.
cd "$(dirname "$0")/.." || exit 1
R=${SIMPLINC_LINUX:-$(cat ~/.config/simplinc-pb-linux 2>/dev/null)}
[ -n "$R" ] || { echo "Kein Linux-Rechner eingetragen (siehe Kopf dieser Datei)"; exit 1; }
mkdir -p build/linux
fern() { ssh -o BatchMode=yes "$R" "$@"; local r=$?; [ $r = 255 ] && echo "  FEHL Verbindung zum Linux-Rechner abgewiesen: dieser Teil lief nicht"; return $r; }

hin() { rsync -a --delete --exclude .git --exclude build --exclude "*.app" --exclude docs/screenshots --exclude .syncsicherung ./ "$R:Projects/SimpliNcPB/"; }

bau() {
  hin || return 1
  fern 'cd ~/Projects/SimpliNcPB; mkdir -p build; rm -f build/simplinc-pb; ~/.local/bin/pb build simplinc_pb.pb build/simplinc-pb 2>&1 | head -20; [ -x build/simplinc-pb ] && echo "BAU OK"'
}

# Alle Suiten gleichzeitig, aber in EINEM xvfb: mehrere „xvfb-run -a“ stören sich
unittests() {
  fern 'cat > /tmp/spb_tests.sh; timeout 110 xvfb-run -a bash /tmp/spb_tests.sh; rm -f /tmp/spb_tests.sh' <<'E'
cd ~/Projects/SimpliNcPB; export PATH=$HOME/.local/bin:$PATH; L=$(mktemp -d /tmp/spb-tests.XXXX)
for t in tests/test_*.pb; do ( n=$(basename $t .pb); timeout 80 nice -n 10 pb test $t > $L/$n.log 2>&1; r=$?; echo "$n rc=$r $(grep -o '[0-9]* successful tests' $L/$n.log)"; [ $r = 0 ] || { touch $L/$n.rot; grep -E "rror|ailed|ssert" $L/$n.log | cut -c1-280 | head -14; } ) & done; wait
echo "UNIT-TESTS: $(ls $L/*.log | wc -l) Suiten, $(ls $L/*.rot >/dev/null 2>&1 && echo ROT: || echo alle grün)$(ls $L/*.rot 2>/dev/null | xargs -rn1 basename | tr '\n' ' ')"; rm -rf $L
E
}

# Zwei Läufe gleichzeitig: erst alles vor dem Terminal, daneben Terminal und Filme. Zusammen ist das der ganze Selbsttest.
selbsttest() { selbstlauf rest & selbstlauf terminal & wait; }
selbstlauf() {
  fern "cat > /tmp/spb_selbst_$1.sh; bash /tmp/spb_selbst_$1.sh $1; rm -f /tmp/spb_selbst_$1.sh" <<'E'
cd ~/Projects/SimpliNcPB; T=$(mktemp -d /tmp/simplinc-pb-gui.XXXX); mkdir -p $T/daten/unter $T/konf
for i in $(seq -w 1 1000); do : > $T/daten/datei$i.txt; done; printf x > $T/daten/unter/drin.txt; ln -s datei0001.txt $T/daten/verweis
python3 tests/web_server.py > $T/port & w=$!; for _ in $(seq 1 40); do [ -s $T/port ] && break; sleep .1; done      # eigene Internetseiten auf 127.0.0.1
SIMPLINC_PB_NUR=$1 SIMPLINC_PB_FILMPROBE=$PWD/tests/film SIMPLINC_PB_WEBPROBE=http://127.0.0.1:$(cat $T/port) SIMPLINC_PB_CACHE_DIR=$T/cache SIMPLINC_PB_CONFIG_DIR=$T/konf SIMPLINC_PB_ALT_EINSTELLUNGEN=$T/nix.json timeout 85 xvfb-run -a -s "-screen 0 1920x1200x24" build/simplinc-pb --selbsttest $T/daten > $T/log 2>&1
echo "Selbsttest ($1) rc $? · $(grep -c '  ok ' $T/log) ok · GTK-Fehler: $(grep -c 'Gtk-CRITICAL\|Gdk-CRITICAL' $T/log)"; grep -E "FEHL|SELBSTTEST|  übersprungen" $T/log || { echo "abgebrochen nach:"; tail -3 $T/log; }; kill $w; rm -rf $T
E
}

# Seitenansicht (WebKitGTK) gegen den eigenen Webserver, ohne Internet
web() { fern 'cd ~/Projects/SimpliNcPB; export PATH=$HOME/.local/bin:$PATH; timeout 110 xvfb-run -a -s "-screen 0 1000x800x24" ./tests/web_pruefen.sh 2>&1 | grep -E "FEHL|WEBPROBE|mit gemerkten"'; }

# Player-Baustein mit kleinen Testfilmen, ohne NC zu starten
film() { fern 'cd ~/Projects/SimpliNcPB; export PATH=$HOME/.local/bin:$PATH; timeout 110 ./tests/film_pruefen.sh 2>&1 | tail -40'; }

# HTML-Ansicht gegen einen Horchposten: Aus der gesperrten Seite darf nichts ins Netz gehen
html() { fern 'cd ~/Projects/SimpliNcPB; export PATH=$HOME/.local/bin:$PATH; timeout 110 xvfb-run -a -s "-screen 0 1000x800x24" ./tests/html_pruefen.sh 2>&1 | tail -60'; }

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
    timeout 100 xvfb-run -a -s "-screen 0 1400x900x24" bwrap --ro-bind / / --dev-bind /dev /dev --proc /proc --bind /tmp /tmp bash /tmp/spb_maus.sh $P || echo "  FEHL Mausprobe maus brach ab (rc $?, 124 = Zeit um)"; rm -f /tmp/spb_maus.sh' <<'E'
touch /usr/spb-schreibprobe 2>/dev/null && { echo "Schutz wirkt nicht – Abbruch"; exit 1; }
T=$(mktemp -d /tmp/simplinc-pb-maus.XXXX); export HOME=$T/home; mkdir -p $T/konf $T/a $T/b $HOME/{Dokumente,Bilder,Musik,Videos,Schreibtisch,Downloads}
mkdir -p $HOME/.config; printf 'XDG_%s_DIR="$HOME/%s"\n' DESKTOP Schreibtisch DOWNLOAD Downloads DOCUMENTS Dokumente MUSIC Musik PICTURES Bilder VIDEOS Videos > $HOME/.config/user-dirs.dirs
mkdir -p $HOME/.local/share/applications; D=$HOME/.local/share/applications/probe.desktop
printf '[Desktop Entry]\nType=Application\nName=Zzprobe Programm\nExec=/bin/true\nIcon=folder\n' > $D
unset XDG_CONFIG_HOME XDG_DATA_HOME; echo eins > $T/a/eins.txt; echo zwei > $T/a/zwei.txt
export SIMPLINC_PB_CACHE_DIR=$T/cache SIMPLINC_PB_CONFIG_DIR=$T/konf SIMPLINC_PB_ALT_EINSTELLUNGEN=$T/nix.json SIMPLINC_PB_EREIGNISSE=1 SIMPLINC_PB_STARTPROBE=$T/gestartet
echo "{\"PfadLinks\":\"$T/a\",\"PfadRechts\":\"$T/b\",\"AutoAnordnung\":0,\"LastAnzeige\":1}" > $T/konf/settings.json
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
# Filterfeld: Klick auf die Lupe setzt die Schreibmarke, ✕ leert. Ginge ✕ nicht, stünde im Verlauf „zweieins“.
xy 21 655; xdotool click 1; sleep .4; xdotool type zwei; sleep .4; foto filter; xy 188 655; xdotool click 1; sleep .4; foto filterleer
xy 21 655; xdotool click 1; sleep .4; xdotool type eins; sleep .3; xdotool key Return; sleep .4; xy 188 655; xdotool click 1; sleep .4
xy 60 46; xdotool click 1; sleep .4; xdotool click 1; sleep .5; ist "Filter getippt, mit ✕ geleert, neu getippt" "$(wert FilterVerlauf)" "['eins']"      # Klappen speichert
zieh 400 125 880 400 datei                               # eins.txt ins rechte Fenster (freie Fläche)
foto ende
ist "Datei gezogen: im eigenen Programm wird verschoben" "$(ls $T/a | tr '\n' ' ')| $(ls $T/b | tr '\n' ' ')" "zwei.txt | eins.txt "
mkdir -p $T/a/tief/unten; echo drei > $T/a/tief/unten/gesucht.txt
xy 400 400; xdotool click 1; sleep .4                       # linkes Fenster aktiv
xdotool key ctrl+f; sleep .8; foto suchdialog
xdotool type gesucht; sleep .3; xdotool key Return; sleep 1.5; xdotool key Escape; sleep .8; foto esc     # Esc: zurück zum Ordner
xy 1030 682; xdotool click 1; sleep .8                      # Knopf „Suchen“, letzte Eingabe steht schon da
xdotool windowfocus $(xdotool search --name '^Suchen$' | tail -1); sleep .3    # macht sonst die Fensterverwaltung, hier läuft keine
xdotool key Return; sleep 1.5; foto suche
zieh 400 125 880 400 treffer                              # der Treffer steht in der Zeile unter „..“
ist "Treffer der Suche ins andere Fenster gezogen" "$(ls $T/a/tief/unten | tr '\n' ' ')| $(ls $T/b | tr '\n' ' ')" "| eins.txt gesucht.txt "
# Werkzeuge: Knopf, Taschenrechner mit Maus und Tasten, Programm hinzufügen und starten, Ampel anklicken
xy 100 627; xdotool click 1; sleep 1; foto werkzeuge
xy 60 80; xdotool click 1; sleep .5; foto wzzu; ist "Klick auf „Eingebaut“ klappt ein" "$(wert WerkzeugeZu)" 1
xdotool click 1; sleep .5; ist "zweiter Klick klappt aus" "$(wert WerkzeugeZu)" 0
rechts() { xdotool mousedown 3; sleep .1; xdotool mouseup 3; sleep .6; }      # so lange drückt ein Mensch; ein Klick ohne Dauer prüft das Menü nicht
rechts; foto wzmenue; xy 95 100; xdotool click 1; sleep .6; foto wzaus; ist "Rechtsklick: Taschenrechner ausgeblendet" "$(wert WerkzeugeAus)" 1
xy 60 80; rechts; xy 95 258; xdotool click 1; sleep .6; ist "„Alle anzeigen“ holt ihn zurück" "$(wert WerkzeugeAus)" 0
xy 90 110; xdotool click 1; sleep .6; foto rechner
xy 30 225; xdotool click 1; sleep .2; xdotool type "7,5*2="; sleep .5; foto gerechnet
xy 100 102; xdotool click 1; sleep .4; ist "Taschenrechner: 7-Taste, dann 7,5*2= getippt" "$(grep "Werkzeug 8" $T/log | sed 's/.*Anzeige //')" "155"
xdotool key Escape; sleep .6; foto zurueck
xy 100 627; xdotool click 1; sleep .6; xy 100 465; xdotool click 1; sleep 1.2
xdotool windowfocus $(xdotool search --name '^Programm hinzufügen$' | tail -1); sleep .3; xdotool type zzprobe; sleep .5; foto programme
xdotool key Return; sleep .8; xy 100 465; xdotool click 1; sleep .5; foto programm
ist "Programm hinzugefügt und per Klick gestartet" "$(cat $T/gestartet 2>/dev/null)" "$D"
xy 60 688; xdotool click 1; sleep .5; ist "Klick auf die Ampel öffnet den Systemmonitor" "$(sed -n 2p $T/gestartet | grep -c /usr/bin/)" 1
# Schalter der Ampel wirklich im Dialog klicken: aus und wieder an, geprüft wird die gespeicherte Einstellung.
# Der Weg dorthin prüft die Reiterleiste: Klick auf „Internet“ (zweite Reihe), Pfeil rechts → „Leistung“
ampel() { xy 660 481; xdotool click 1; sleep 1.2; W=$(xdotool search --name 'Einstellungen' | tail -1); xdotool windowfocus $W; eval "$(xdotool getwindowgeometry --shell $W | grep -E '^(X|Y|HEIGHT)=' | sed 's/^/D/')"
  xdotool mousemove $((DX+105)) $((DY+69)) click 1; sleep .4; xdotool key Right; sleep .4; xdotool mousemove $((DX+44)) $((DY+317)) click 1; sleep .4; foto $1; xdotool mousemove $((DX+821)) $((DY+DHEIGHT-30)) click 1; sleep 1.2; foto $1-danach; }
ampel ampelaus; ist "Ampel im Dialog ausgeschaltet" "$(wert LastAnzeige)" 0
ampel ampelan; ist "Ampel im Dialog eingeschaltet" "$(wert LastAnzeige)" 1
# Umwandeln: Film mit 5.1-Ton und Bild markieren, Knopf der Mittelleiste, Fenster mit Return bestätigen
ffmpeg -nostdin -loglevel error -y -f lavfi -i testsrc2=s=1920x1080:r=25:d=14 -f lavfi -i sine=d=14 -c:v libx265 -preset ultrafast -x265-params log-level=error -c:a ac3 -ac 6 $T/a/clip.mkv; ffmpeg -nostdin -loglevel error -y -f lavfi -i color=red:s=800x600 -frames:v 1 $T/a/foto.png
xy 400 400; xdotool click 1; sleep .3; xdotool key Escape; sleep 1; xdotool keydown shift; xy 300 150; xdotool click 1; sleep .2; xy 300 176; xdotool click 1; xdotool keyup shift; sleep .4; foto uw1
xy 661 587; xdotool click 1; sleep 1.6; xdotool windowfocus $(xdotool search --name '^Umwandeln$' | tail -1); sleep .3; foto uw2; xdotool key Return; sleep .4; xy 661 361; xdotool click 1; sleep 1; foto uw3
for i in $(seq 1 40); do [ -s $T/b/clip.mp4 ] && [ -s $T/b/foto.jpg ] && break; sleep .25; done; sleep .6; foto uw4
ist "Film und Bild umgewandelt, Originale da" "$(ls $T/a | LC_ALL=C sort | tr '\n' ' ')| $(ls $T/b | LC_ALL=C sort | tr '\n' ' ')" "clip.mkv foto.png tief zwei.txt | clip.mp4 eins.txt foto.jpg gesucht.txt "
ist "Film ist H.264 mit Stereoton" "$(ffprobe -v error -show_entries stream=codec_name,channels -of csv=p=0 $T/b/clip.mp4 2>&1 | tr '\n' ' ')" "h264 aac,2 "
# Auftragsfenster ist noch offen: Klick daneben schickt es in den Hintergrund
offen() { xdotool search --onlyvisible --name "$1" 2>/dev/null | wc -l; }
ist "Auftragsfenster steht offen" "$(offen 'Aufträge & Fortschritt')" 1; xy 400 500; xdotool click 1; sleep .6; foto daneben
ist "Klick in die Dateiliste schickt es in den Hintergrund" "$(offen 'Aufträge & Fortschritt')" 0
# Vergleichen: Werkzeugleiste, „Angleichen“ anklicken. Ersetztes muss im (Wegwerf-)Papierkorb liegen, drüben Neueres bleiben
printf neu > $T/a/neu.txt; printf alt > $T/b/neu.txt; touch -d '2024-01-01' $T/b/neu.txt; printf x > $T/a/alt.txt; touch -d '2024-01-01' $T/a/alt.txt; printf y > $T/b/alt.txt
xy 400 400; xdotool click 1; sleep .3; xdotool key Escape; sleep .3; xy 100 627; xdotool click 1; sleep .6; foto vgl1; xy 90 170; xdotool click 1; sleep 1.5
W=$(xdotool search --name '^Ordner vergleichen$' | tail -1); xdotool windowfocus $W; eval "$(xdotool getwindowgeometry --shell $W | sed 's/^\([XY]\)=/D\1=/' | grep '^D')"; sleep .3; foto vgl2
xdotool mousemove $((DX+844)) $((DY+594)) click 1; for i in $(seq 1 20); do [ -s $T/b/zwei.txt ] && [ -s $T/b/clip.mkv ] && [ "$(cat $T/b/neu.txt)" = neu ] && break; sleep .2; done; sleep .4; foto vgl3
ist "Ordner angeglichen, drüben Neueres bleibt" "$(cat $T/b/neu.txt $T/b/alt.txt $T/b/zwei.txt | tr -d '\n') $(ls $T/b | LC_ALL=C sort | tr '\n' ' ')" "neuy$(tr -d '\n' < $T/a/zwei.txt) alt.txt clip.mkv clip.mp4 eins.txt foto.jpg foto.png gesucht.txt neu.txt tief zwei.txt "
ist "alte Fassung liegt im Papierkorb" "$(cat $(find $HOME -path '*Trash/files/neu.txt') 2>/dev/null)" alt
# Ordner sichern: „Neuer Job …“ anklicken, Vorschlag mit Return übernehmen, Job anklicken (öffnet nur das Menü), „Jetzt sichern“: ZIP mit Datum liegt im Ziel, kein Rest daneben
xy 400 400; xdotool click 1; sleep .3; xy 100 627; xdotool click 1; sleep .6; xy 90 388; xdotool click 1; sleep 1
xdotool windowfocus $(xdotool search --name '^Neue Ordner-Sicherung$' | tail -1); sleep .3; foto sich1; xdotool key Return; sleep .8; foto sich2; xy 60 384; xdotool mousedown 1; sleep .1; xdotool mouseup 1; sleep .8; foto sichmenue
ist "Klick auf den Job startet noch nichts" "$(ls $T/b/a\ 20*.zip 2>/dev/null | wc -l)" 0
xy 95 398; xdotool click 1
for i in $(seq 1 30); do ls $T/b/a\ 20*.zip >/dev/null 2>&1 && break; sleep .2; done; sleep .6; foto sich3
ist "Ordner per Klick gesichert" "$(python3 -c "import zipfile,glob;z=zipfile.ZipFile(glob.glob('$T/b/a 20??-??-?? ??-??.zip')[0]);print(z.testzip(),z.read('a/neu.txt').decode(),len(z.namelist())==$(find $T/a | wc -l))" 2>&1 | tail -1)" "None neu True"
ist "keine Zwischendatei übrig" "$(ls -A $T/b | grep -c '^\.')" 0
xy 180 426; sleep .3; xy 120 384; sleep .4; xy 122 385; sleep 1.6; foto sichtipp
xdotool key Escape; sleep .4
ist "Hinweis „gesichert“ bleibt stehen" "$(wert SicherHinweis)" a; foto hinweis; xy 100 664; xdotool click 1; sleep .5
ist "Klick auf den Hinweis bestätigt" "$(wert SicherHinweis)" ""
# Briefe: über die Werkzeugleiste öffnen, tippen, mit Strg+S und Namen speichern, rechtsbündig per Knopf
xy 100 627; xdotool click 1; sleep .6; foto brief1; xy 90 140; xdotool click 1; sleep 1; foto brief2
xdotool type "Max Beispiel"; sleep .4; xdotool key ctrl+s; sleep 1; xdotool windowfocus $(xdotool search --name '^Speichern$' | tail -1); sleep .3; xdotool key ctrl+a; xdotool type "Probebrief"; sleep .3; foto brief3; xdotool key Return; sleep 1.2; foto brief4
B=$HOME/Dokumente/Briefe; ist "Brief getippt und mit Strg+S gespeichert" "$(grep -c "^Max Beispiel$" "$B/Probebrief.txt" 2>/dev/null)" 1
ist "Formatdatei liegt versteckt daneben" "$(ls -A "$B" 2>/dev/null | LC_ALL=C sort | tr '\n' ' ')" ".Probebrief.txt.format Probebrief.txt "
grep -E "Ablegen|DragFiles" $T/log | sed "s#$T#T#g"
kill $p; wait $p 2>/dev/null; rm -rf $T
E
  for f in start leiste filter filterleer datei ende suchdialog esc suche treffer werkzeuge wzzu wzmenue wzaus hinweis rechner gerechnet zurueck programme programm ampelaus ampelaus-danach ampelan ampelan-danach uw1 uw2 uw3 uw4 daneben vgl1 vgl2 vgl3 sich1 sich2 sichmenue sich3 sichtipp brief1 brief2 brief3 brief4; do scp -q "$R:/tmp/spb-maus-$f.png" build/linux/; done
}

# Zweiter Durchgang mit eigenem Fenster: Auswurf-Symbol (nachgestellter USB-Stick, nur im Käfig vorhanden) und „Einrasten“
maus2() {
  fern 'command -v bwrap >/dev/null || { echo "bubblewrap fehlt – Mausprobe läuft nicht ungeschützt"; exit 1; }
    cat > /tmp/spb_maus2.sh; P=$HOME/Projects/SimpliNcPB/build/simplinc-pb
    timeout 75 xvfb-run -a -s "-screen 0 1400x900x24" bwrap --ro-bind / / --dev-bind /dev /dev --proc /proc --bind /tmp /tmp --tmpfs /media --dir /media/stick --tmpfs /media/stick bash /tmp/spb_maus2.sh $P || echo "  FEHL Mausprobe maus2 brach ab (rc $?, 124 = Zeit um)"; rm -f /tmp/spb_maus2.sh' <<'E'
touch /usr/spb-schreibprobe 2>/dev/null && { echo "Schutz wirkt nicht – Abbruch"; exit 1; }
T=$(mktemp -d /tmp/simplinc-pb-maus2.XXXX); export HOME=$T/home; mkdir -p $T/konf $T/a $T/b $HOME; echo x > /media/stick/drauf.txt; unset XDG_CONFIG_HOME XDG_DATA_HOME
export SIMPLINC_PB_CACHE_DIR=$T/cache SIMPLINC_PB_CONFIG_DIR=$T/konf SIMPLINC_PB_ALT_EINSTELLUNGEN=$T/nix.json SIMPLINC_PB_EREIGNISSE=1
echo "{\"PfadLinks\":\"$T/a\",\"PfadRechts\":\"$T/b\",\"AutoAnordnung\":0,\"LastAnzeige\":1,\"Fehlerprotokoll\":1,\"Webseiten\":[{\"Name\":\"Probe\",\"Adresse\":\"127.0.0.1:59998\"},{\"Name\":\"Zwei\",\"Adresse\":\"localhost:59998\"}]}" > $T/konf/settings.json
"$1" > $T/log 2>&1 & p=$!; sleep 2.5; H=$(xdotool search --name 'SimpliNC PB' | tail -1)
eval "$(xdotool getwindowgeometry --shell $H)"; xy() { xdotool mousemove $((X+$1)) $((Y+$2)); }
foto() { ffmpeg -loglevel error -y -f x11grab -video_size 1100x700 -i $DISPLAY+$X,$Y -frames:v 1 /tmp/spb-maus-$1.png; }
ist() { if [ "$2" = "$3" ]; then echo "  ok   $1"; else echo "  FEHL $1: $2 statt $3"; fi; }
offen() { xdotool search --onlyvisible --name "$1" 2>/dev/null | wc -l; }
rein() { eval "$(xdotool getwindowgeometry --shell $(xdotool search --onlyvisible --name "$1" | tail -1) | sed 's/^/D/')"; xdotool mousemove $((DX+DWIDTH-$2)) $((DY+$3)); sleep .3; }
xy 60 106; xdotool click 1; sleep .8; links() { python3 -c "import json;print(json.load(open('$T/konf/settings.json',encoding='utf-8-sig')).get('PfadLinks'))"; }
xy 188 106; sleep .4; foto raus1; xdotool click 1; sleep 1.5; foto raus2
ist "Klick auf das Symbol wirft aus (im Käfig verweigert)" "$(grep -rl 'umount: /media/stick' $T 2>/dev/null | wc -l)" 1
xy 60 46; xdotool click 1; sleep .5; xdotool click 1; sleep .5; ist "das Dateifenster hat das Laufwerk vorher verlassen" "$(links)" "$HOME"      # Klappen speichert
# Internet: Im Käfig lässt sich die Seite nicht noch einmal abschotten, darum steht dort der Hinweis. Knöpfe und Sperre sind dieselben.
xy 100 627; xdotool click 1; sleep .6; xy 90 305; xdotool click 1; sleep 1; foto net1; xdotool key ctrl+f; sleep .6; ist "Internetseite offen: Strg+F ist gesperrt" "$(offen '^Suchen$')" 0; foto net2
xy 966 49; xdotool click 1; sleep 1; ist "Internetseite abgekoppelt" "$(offen '^Internet$')" 1; rein '^Internet$' 85 20; foto net3
xdotool click 1; sleep 1; ist "Internetseite eingerastet" "$(offen '^Internet$')" 0
xdotool windowfocus $H; xy 1078 49; xdotool click 1; sleep .6; foto net4; xdotool key ctrl+f; sleep .6; ist "mit ✕ geschlossen: Strg+F geht wieder" "$(offen '^Suchen$')" 1; xdotool windowfocus $(xdotool search --name '^Suchen$' | tail -1); xdotool key Escape; sleep .5
xdotool windowfocus $H; xy 90 305; xdotool click 1; sleep .8; xy 183 43; xdotool click 1; sleep .6; foto net5; xy 100 200; xdotool click 1; sleep .8; foto net6; xdotool key ctrl+f; sleep .6; ist "Klick auf einen Ort links schließt die Seite" "$(offen '^Suchen$')" 1
xdotool windowfocus $(xdotool search --name '^Suchen$' | tail -1); xdotool key Escape; sleep .5; xdotool windowfocus $H
xy 100 627; xdotool click 1; sleep .6; xy 90 140; xdotool click 1; sleep 1; foto ein1
xy 966 49; xdotool click 1; sleep 1; ist "Brief abgekoppelt" "$(offen '^Neuer Brief')" 1; rein '^Neuer Brief' 85 20; foto ein2
xdotool click 1; sleep 1; ist "Brief eingerastet" "$(offen '^Neuer Brief')" 0; foto ein3
xy 100 656; xdotool click 1; sleep .6; xy 90 110; xdotool click 1; sleep .6; foto ein4; xy 163 43; xdotool click 1; sleep .8
ist "Taschenrechner abgekoppelt" "$(offen '^Taschenrechner$')" 1; rein '^Taschenrechner$' 55 19; foto ein5; xdotool click 1; sleep .8
ist "Taschenrechner eingerastet" "$(offen '^Taschenrechner$')" 0
xdotool windowfocus $H; xy 100 102; xdotool click 1; sleep .2; xdotool type "8*8="; sleep .4; xdotool click 1; sleep .3; foto ein6
ist "und rechnet dort weiter" "$(grep "Werkzeug 8" $T/log | tail -1 | sed 's/.*Anzeige //')" 64
kill $p; wait $p 2>/dev/null; rm -rf $T
E
  for f in raus1 raus2 net1 net2 net3 net4 net5 net6 ein1 ein2 ein3 ein4 ein5 ein6; do scp -q "$R:/tmp/spb-maus-$f.png" build/linux/; done
}

# Optimierer und Rechtsklick-Menü. Strengerer Käfig: leeres /tmp und /var/tmp (dort sucht der Optimierer), kein pkexec, kein Systembus.
maus3() {
  fern 'command -v bwrap >/dev/null || { echo "bubblewrap fehlt – Mausprobe läuft nicht ungeschützt"; exit 1; }
    rm -rf /tmp/spb-maus3; mkdir -p /tmp/spb-maus3; cat > /tmp/spb-maus3/lauf.sh; export P=$HOME/Projects/SimpliNcPB/build/simplinc-pb
    timeout 75 xvfb-run -a -s "-screen 0 1400x900x24" bash -c "exec bwrap --ro-bind / / --dev-bind /dev /dev --proc /proc --tmpfs /tmp --tmpfs /var/tmp --tmpfs /mnt --tmpfs /run/dbus --ro-bind /bin/false /usr/bin/pkexec --ro-bind /tmp/.X11-unix /tmp/.X11-unix --ro-bind \"\$XAUTHORITY\" /tmp/xauth --setenv XAUTHORITY /tmp/xauth --bind /tmp/spb-maus3 /tmp/spb-maus3 bash /tmp/spb-maus3/lauf.sh \$P"' <<'E'
touch /usr/spb-schreibprobe 2>/dev/null && { echo "Schutz wirkt nicht – Abbruch"; exit 1; }
[ "$(ls /tmp | tr '\n' ' ')" = "spb-maus3 xauth " ] && [ -z "$(ls /var/tmp)" ] || { echo "/tmp ist nicht leer – Abbruch"; ls /tmp; exit 1; }
unset DBUS_SESSION_BUS_ADDRESS XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME
T=/mnt/m3; mkdir $T; export HOME=$T/home; mkdir -p $T/konf $T/a $T/b $HOME/.cache/Altprogramm $HOME/.cache/pip/x $HOME/.cache/google-chrome $HOME/.var/app/org.weg.Programm/{cache,data}
head -c 3000000 /dev/zero > $HOME/.cache/Altprogramm/alt.tmp; head -c 900000 /dev/zero > $HOME/.cache/pip/x/rad.whl; echo x > $HOME/.cache/google-chrome/nie; echo x > $HOME/.var/app/org.weg.Programm/cache/c; echo x > $HOME/.var/app/org.weg.Programm/data/d
echo eins > $T/a/eins.txt; echo lose > /tmp/lose.tmp
export SIMPLINC_PB_CACHE_DIR=$T/cache SIMPLINC_PB_CONFIG_DIR=$T/konf SIMPLINC_PB_ALT_EINSTELLUNGEN=$T/nix.json SIMPLINC_PB_EREIGNISSE=1 SIMPLINC_PB_UHR_VOR=40
echo "{\"PfadLinks\":\"$T/a\",\"PfadRechts\":\"$T/b\",\"AutoAnordnung\":0,\"LastAnzeige\":1}" > $T/konf/settings.json
"$1" > $T/log 2>&1 & p=$!; sleep 2.5; H=$(xdotool search --name 'SimpliNC PB' | tail -1)
eval "$(xdotool getwindowgeometry --shell $H)"; xy() { xdotool mousemove $((X+$1)) $((Y+$2)); }
foto() { ffmpeg -loglevel error -y -f x11grab -video_size 1100x700 -i $DISPLAY+$X,$Y -frames:v 1 /tmp/spb-maus3/$1.png; }
ist() { if [ "$2" = "$3" ]; then echo "  ok   $1"; else echo "  FEHL $1: $2 statt $3"; fi; }
wert() { python3 -c "import json;print(json.load(open('$T/konf/settings.json',encoding='utf-8-sig')).get('$1'))"; }
klick() { xy $1 $2; sleep .1; xdotool click 1; sleep ${3:-.5}; }
klick 100 627 .8; klick 90 200 4; foto op1
fokus() { xdotool windowfocus $(xdotool search --onlyvisible --name "$1" | tail -1); sleep .3; }
klick 400 200; foto op2; klick 1030 670 1; fokus '^Aufräumen$'; foto op3; xdotool key Return; sleep 4; xdotool windowfocus $H; foto op4
K=$HOME/.local/share/Trash/files; ist "Aufgeräumt: ein Ordner im Papierkorb, darin der alte Pfad" "$(ls $K | wc -l) $(stat -c %s "$K"/*"$HOME"/.cache/Altprogramm/alt.tmp)" "1 3000000"
ist "nicht Angehaktes und Gesperrtes liegt noch da" "$(cd $HOME; ls .cache/pip/x/rad.whl .cache/google-chrome/nie .var/app/org.weg.Programm/data/d /tmp/lose.tmp | LC_ALL=C sort | tr '\n' ' ')" ".cache/google-chrome/nie .cache/pip/x/rad.whl .var/app/org.weg.Programm/data/d /tmp/lose.tmp "
klick 405 53 1; foto op5; xdotool type v; sleep .6; foto op6; klick 1069 53 1; foto op7
# Rechtsklick-Menü: letzter Punkt „Menü anpassen …“ führt zum Reiter
xy 270 125; xdotool mousedown 3; sleep .1; xdotool mouseup 3; sleep .8; foto ko1; xdotool key Up; sleep .3; xdotool key Return; sleep 1.5; foto ko2
W=$(xdotool search --onlyvisible --name 'Einstellungen' | tail -1); xdotool windowfocus $W; eval "$(xdotool getwindowgeometry --shell $W | grep -E '^(X|Y|HEIGHT)=' | sed 's/^/D/')"
xd() { xdotool mousemove $((DX+$1)) $((DY+$2)); }; ziehk() { xd $1 $2; sleep .2; xdotool mousedown 1; for i in $(seq 1 14); do xd $(($1+($3-$1)*i/14)) $(($2+($4-$2)*i/14)); sleep .05; done; sleep .4; xdotool mouseup 1; sleep .8; }
xd 45 207; sleep .1; xdotool click 1; sleep .5; ziehk 95 552 95 186; foto ko3; xd 821 $((DHEIGHT-30)); sleep .1; xdotool click 1; sleep 1.2; xdotool windowfocus $H
ist "Vorschau ausgeblendet, Löschen nach oben gezogen" "$(wert KontextAus) $(wert KontextFolge | cut -d, -f1-2)" "['vorschau'] ['loeschen', 'oeffnen'"
xy 270 125; xdotool mousedown 3; sleep .1; xdotool mouseup 3; sleep .8; foto ko4; xdotool key Escape; sleep .3
kill $p; wait $p 2>/dev/null; rm -rf $T
E
  rm -rf build/linux/maus3; scp -qr "$R:/tmp/spb-maus3" build/linux/maus3
}

# Doppelklick, Markdown-Ansicht und Ausführrecht. Gestartet wird nichts: SIMPLINC_PB_STARTPROBE schreibt nur auf, was gestartet würde.
maus4() {
  fern 'command -v bwrap >/dev/null || { echo "bubblewrap fehlt – Mausprobe läuft nicht ungeschützt"; exit 1; }
    cat > /tmp/spb_maus4.sh; P=$HOME/Projects/SimpliNcPB/build/simplinc-pb
    timeout 75 xvfb-run -a -s "-screen 0 1400x900x24" bwrap --ro-bind / / --dev-bind /dev /dev --proc /proc --bind /tmp /tmp bash /tmp/spb_maus4.sh $P || echo "  FEHL Mausprobe maus4 brach ab (rc $?, 124 = Zeit um)"; rm -f /tmp/spb_maus4.sh' <<'E'
touch /usr/spb-schreibprobe 2>/dev/null && { echo "Schutz wirkt nicht – Abbruch"; exit 1; }
T=$(mktemp -d /tmp/simplinc-pb-maus4.XXXX); export HOME=$T/home; mkdir -p $T/konf $T/a $T/b $HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME DBUS_SESSION_BUS_ADDRESS
printf '#!/bin/sh\ntouch %s/GELAUFEN\n' "$T" > "$T/a/1 skript.sh"; chmod 644 "$T/a/1 skript.sh"; printf '# Seite\n\n[netz](https://example.org/seite) und [weiter](zwei.md)\n\nText mit **fett**.\n' > $T/a/2seite.md
cp /bin/true $T/a/3prog; chmod 644 $T/a/3prog; echo '<p>Hallo</p>' > $T/a/4brief.html; printf '# Zweite\n' > $T/a/zwei.md
export SIMPLINC_PB_CACHE_DIR=$T/cache SIMPLINC_PB_CONFIG_DIR=$T/konf SIMPLINC_PB_ALT_EINSTELLUNGEN=$T/nix.json SIMPLINC_PB_EREIGNISSE=1 SIMPLINC_PB_STARTPROBE=$T/gestartet
echo "{\"PfadLinks\":\"$T/a\",\"PfadRechts\":\"$T/b\",\"AutoAnordnung\":0}" > $T/konf/settings.json; : > $T/gestartet
"$1" > $T/log 2>&1 & p=$!; sleep 2.5; H=$(xdotool search --name 'SimpliNC PB' | tail -1)
eval "$(xdotool getwindowgeometry --shell $H)"; xy() { xdotool mousemove $((X+$1)) $((Y+$2)); }
foto() { ffmpeg -loglevel error -y -f x11grab -video_size 1100x700 -i $DISPLAY+$X,$Y -frames:v 1 /tmp/spb-maus-$1.png; }
ist() { if [ "$2" = "$3" ]; then echo "  ok   $1"; else echo "  FEHL $1: $2 statt $3"; fi; }
wert() { python3 -c "import json;print(json.load(open('$T/konf/settings.json',encoding='utf-8-sig')).get('$1'))"; }
klick() { xy $1 $2; sleep .1; xdotool click 1; sleep ${3:-.5}; }; doppel() { xy $1 $2; sleep .1; xdotool click --repeat 2 --delay 90 1; sleep ${3:-1}; }
rechts() { xy $1 $2; sleep .1; xdotool mousedown 3; sleep .1; xdotool mouseup 3; sleep .7; }
letzte() { tail -1 $T/gestartet | sed "s|$T/||g"; }
foto dk0; doppel 300 150; foto dk1
klick 260 91; foto dk2; ist "Knopf „Quelltext“ geklickt und gemerkt" "$(wert MarkdownRoh)" 1; klick 260 91
klick 243 193; foto dk3; ist "Klick auf einen Link geht an den Browser" "$(letzte)" "programm https://example.org/seite"
klick 324 193 1; foto dk4; xdotool key Left; sleep .8; foto dk5; xdotool key Escape; sleep .6
doppel 300 124; foto dk6; ist "Doppelklick auf ein Skript startet nichts" "$(ls $T/GELAUFEN 2>/dev/null; wc -l < $T/gestartet)" 1; xdotool key Escape; sleep .6
rechts 300 124; foto dk7; klick 380 289 1; foto dk8; ist "Rechtsklick → Ausführbar setzt das Recht" "$(stat -c %a "$T/a/1 skript.sh")" 755
rechts 300 124; foto dk9; klick 380 318 1; foto dk10; ist "Rechtsklick → Im Terminal ausführen" "$(letzte)" "terminal cd 'a' && 'a/1 skript.sh'"
doppel 300 176; foto dk11; ist "Programm ohne Ausführrecht startet nicht" "$(wc -l < $T/gestartet)" 2
chmod 755 $T/a/3prog; doppel 300 176; ist "Programm mit Ausführrecht startet" "$(letzte)" "starten a/3prog"
doppel 300 202; ist "HTML geht an sein Programm" "$(letzte)" "programm a/4brief.html"
kill $p; wait $p 2>/dev/null; rm -rf $T
E
  scp -q "$R:/tmp/spb-maus-dk*.png" build/linux/
}

# Tasten: tippen springt zur Datei, F1 bis F8, Entf mit Rückfrage, KI im Rechtsklick-Menü. Alles in einem Wegwerf-Ordner, auch der Papierkorb.
maus5() {
  fern 'command -v bwrap >/dev/null || { echo "bubblewrap fehlt – Mausprobe läuft nicht ungeschützt"; exit 1; }
    cat > /tmp/spb_maus5.sh; P=$HOME/Projects/SimpliNcPB/build/simplinc-pb
    timeout 75 xvfb-run -a -s "-screen 0 1400x900x24" bwrap --ro-bind / / --dev-bind /dev /dev --proc /proc --bind /tmp /tmp bash /tmp/spb_maus5.sh $P || echo "  FEHL Mausprobe maus5 brach ab (rc $?, 124 = Zeit um)"; rm -f /tmp/spb_maus5.sh' <<'E'
touch /usr/spb-schreibprobe 2>/dev/null && { echo "Schutz wirkt nicht – Abbruch"; exit 1; }
T=$(mktemp -d /tmp/simplinc-pb-maus5.XXXX); export HOME=$T/home; mkdir -p $T/konf $T/a $T/b $HOME/.local/bin; unset XDG_CONFIG_HOME XDG_DATA_HOME DBUS_SESSION_BUS_ADDRESS
for n in Apfel Birne "Birne neu" Zitrone; do echo x > "$T/a/$n.txt"; done; printf '#!/bin/sh\n' > $HOME/.local/bin/claude; chmod 755 $HOME/.local/bin/claude
export SIMPLINC_PB_CACHE_DIR=$T/cache SIMPLINC_PB_CONFIG_DIR=$T/konf SIMPLINC_PB_ALT_EINSTELLUNGEN=$T/nix.json SIMPLINC_PB_STARTPROBE=$T/gestartet
echo "{\"PfadLinks\":\"$T/a\",\"PfadRechts\":\"$T/b\",\"AutoAnordnung\":0}" > $T/konf/settings.json; : > $T/gestartet
"$1" > $T/log 2>&1 & p=$!; sleep 2.5; H=$(xdotool search --name 'SimpliNC PB' | tail -1)
eval "$(xdotool getwindowgeometry --shell $H)"; xy() { xdotool mousemove $((X+$1)) $((Y+$2)); }
foto() { ffmpeg -loglevel error -y -f x11grab -video_size 1100x700 -i $DISPLAY+$X,$Y -frames:v 1 /tmp/spb-maus-$1.png; }
ist() { if [ "$2" = "$3" ]; then echo "  ok   $1"; else echo "  FEHL $1: $2 statt $3"; fi; }
da() { (cd $T/$1; ls | tr '\n' '|'); }; taste() { xdotool key "$1"; sleep ${2:-.9}; }; dialog() { xdotool search --name "^$1$" 2>/dev/null | tail -1; }
fokus() { xdotool windowfocus $(dialog "$1"); sleep .3; }; zurueck() { xdotool windowfocus $H; sleep .3; }
xy 300 400; xdotool click 1; sleep .3; xdotool type --delay 60 "birne n"; sleep .4; foto ta0; taste F5 1.2; foto ta1
ist "„birne n“ getippt, F5 kopiert genau diese Datei" "$(da b)" "Birne neu.txt|"
taste Delete; foto ta2; fokus Löschen; xdotool key Escape; sleep .6; zurueck; ist "Entf fragt, Esc lässt die Datei liegen" "$(ls "$T/a/Birne neu.txt" | wc -l)" 1
taste Delete; fokus Löschen; xdotool key Return; sleep 1.2; zurueck; ist "Entf und Enter: im Papierkorb" "$(da a)$(ls $HOME/.local/share/Trash/files)" "Apfel.txt|Birne.txt|Zitrone.txt|Birne neu.txt"
K=$HOME/.local/share/Trash; alle="Apfel.txt|Birne neu.txt|Birne.txt|Zitrone.txt|0"; foto rg1; xdotool key ctrl+z; sleep 1.2; foto rg2; ist "Strg+Z holt sie zurück, der Papierkorb ist leer" "$(da a)$(ls $K/files $K/info | grep -c Birne)" "$alle"
taste Delete; fokus Löschen; xdotool key Return; sleep 1.2; zurueck; xy 575 653; sleep .3; xdotool mousedown 1; sleep .1; xdotool mouseup 1; sleep 1.2; ist "Klick auf „Rückgängig“ unten in der Zeile" "$(da a)$(ls $K/files $K/info | grep -c Birne)" "$alle"
taste Delete; fokus Löschen; xdotool key Return; sleep 1.2; zurueck; xy 300 400
sleep 1; xdotool type zit; sleep .3; taste F6 1.2; ist "F6 verschiebt" "$(da a)$(da b)" "Apfel.txt|Birne.txt|Birne neu.txt|Zitrone.txt|"
taste F7; fokus "Neuer Ordner"; xdotool key Return; sleep 1; zurueck; ist "F7 legt einen Ordner an" "$(da a)" "Apfel.txt|Birne.txt|Neuer Ordner|"
sleep .5; xdotool type apf; sleep .3; taste F2; fokus Umbenennen; xdotool type Kirsche; sleep .3; xdotool key Return; sleep 1; zurueck; foto ta3; ist "F2 benennt um" "$(da a)" "Birne.txt|Kirsche.txt|Neuer Ordner|"
taste F1; foto ta4; taste F5; taste F8; foto ta5; ist "Übersicht offen: F5 und F8 tun nichts" "$(da b)$(dialog Löschen)" "Birne neu.txt|Zitrone.txt|"; taste F1 .6
xdotool type bir; sleep .3; xdotool keydown F5; sleep 2; xdotool keyup F5; sleep .8; foto ta6; ist "F5 gehalten: nur einmal kopiert" "$(da b)$(xdotool search --onlyvisible --name . 2>/dev/null | while read w; do xdotool getwindowname $w; done | grep -ciE 'vorhanden|gibt es|Konflikt')" "Birne neu.txt|Birne.txt|Zitrone.txt|0"
xy 300 150; sleep .1; xdotool mousedown 3; sleep .1; xdotool mouseup 3; sleep .7; foto ta7; xy 432 595; sleep .2; xdotool mousedown 1; sleep .1; xdotool mouseup 1; sleep .9
ist "„Claude mit dieser Datei öffnen“ angeklickt" "$(grep -c "terminal cd '$T/a' && '$HOME/.local/bin/claude' -- " $T/gestartet)" 1; f=$(grep -o '/tmp/simplinc-pb-agent-[0-9A-F]*\.txt' $T/gestartet | tail -1); ist "… mit dem Namen der Datei" "$(grep -c '^- Birne.txt$' "$f")" 1; rm -f "$f"
kill $p; wait $p 2>/dev/null; rm -rf $T
E
  scp -q "$R:/tmp/spb-maus-ta*.png" "$R:/tmp/spb-maus-rg*.png" build/linux/
}

# Eingebautes Terminal mit echter Maus: öffnen, tippen, markieren und einfügen, eigenes Fenster, verstecken, „exit“
maus6() {
  fern 'command -v bwrap >/dev/null || { echo "bubblewrap fehlt – Mausprobe läuft nicht ungeschützt"; exit 1; }
    cat > /tmp/spb_maus6.sh; P=$HOME/Projects/SimpliNcPB/build/simplinc-pb
    timeout 75 xvfb-run -a -s "-screen 0 1400x900x24" bwrap --ro-bind / / --dev-bind /dev /dev --proc /proc --bind /tmp /tmp bash /tmp/spb_maus6.sh $P || echo "  FEHL Mausprobe maus6 brach ab (rc $?, 124 = Zeit um)"; rm -f /tmp/spb_maus6.sh' <<'E'
touch /usr/spb-schreibprobe 2>/dev/null && { echo "Schutz wirkt nicht – Abbruch"; exit 1; }
T=$(mktemp -d /tmp/simplinc-pb-maus6.XXXX); export HOME=$T/home; mkdir -p $T/konf $T/a $T/b $HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME DBUS_SESSION_BUS_ADDRESS; echo x > $T/a/Apfel.txt
printf '#!/bin/bash\nexport HISTFILE=/dev/null PS1="> "; exec /bin/bash --norc --noprofile -i\n' > $T/shell; chmod 755 $T/shell; export SHELL=$T/shell
export SIMPLINC_PB_CACHE_DIR=$T/cache SIMPLINC_PB_CONFIG_DIR=$T/konf SIMPLINC_PB_ALT_EINSTELLUNGEN=$T/nix.json
echo "{\"PfadLinks\":\"$T/a\",\"PfadRechts\":\"$T/b\",\"AutoAnordnung\":0}" > $T/konf/settings.json
"$1" > $T/log 2>&1 & p=$!; sleep 2.5; H=$(xdotool search --name 'SimpliNC PB' | tail -1)
eval "$(xdotool getwindowgeometry --shell $H)"; xy() { xdotool mousemove $((X+$1)) $((Y+$2)); sleep .15; }; klick() { xy $1 $2; xdotool mousedown ${3:-1}; sleep .1; xdotool mouseup ${3:-1}; sleep ${4:-.7}; }
foto() { ffmpeg -loglevel error -y -f x11grab -video_size 1100x700 -i $DISPLAY+$X,$Y -frames:v 1 /tmp/spb-maus-$1.png; }
ist() { if [ "$2" = "$3" ]; then echo "  ok   $1"; else echo "  FEHL $1: $2 statt $3"; fi; }
da() { (cd $T/$1; ls | tr '\n' '|'); }; tippe() { xdotool type --delay 25 "$1"; xdotool key Return; sleep ${2:-.6}; }
klick 100 646; foto te0; klick 90 222 1 1.2; foto te1
tippe "touch aus-dem-terminal"; ist "Klick auf „Terminal“, getippt: läuft im Ordner links" "$(da a)" "Apfel.txt|aus-dem-terminal|"
xdotool key F5; xdotool key F8; xdotool key F1; sleep .5; ist "F5, F8 und F1 gehen ans Terminal" "$(da a)$(da b)" "Apfel.txt|aus-dem-terminal|"; xdotool key ctrl+c; sleep .3
tippe clear; tippe "echo geklebt"; foto te2
xy 245 103; xdotool click --repeat 2 --delay 80 1; sleep .4; foto te3; xdotool key ctrl+shift+c; sleep .3; xdotool type --delay 25 "touch neu-"; xdotool key ctrl+shift+v; sleep .5; xdotool key Return; sleep .6
ist "Doppelklick markiert, Strg+Umschalt+C und V" "$(ls $T/a | grep neu)" "neu-geklebt"
klick 500 400 3; foto te4; xdotool key Escape; sleep .3
tippe "sleep 297"; klick 1071 49; foto te5; f=$(xdotool search --name '^Terminal schließen$' | tail -1); ist "✕ fragt, weil etwas läuft" "$([ -n "$f" ] && echo ja)" ja; xdotool windowfocus $f; sleep .2; xdotool key Escape; sleep .6
xdotool windowfocus $H; sleep .3; klick 60 200 1 1.2; foto te6; ist "Optimierer geöffnet, das Programm läuft versteckt weiter" "$(pgrep -fx 'sleep 297' | wc -l)" 1
klick 90 222 1 .9; klick 300 300 1 .3; xdotool key ctrl+c; sleep .5; ist "wieder da, Strg+C beendet es" "$(pgrep -fx 'sleep 297' | wc -l)" 0
klick 963 49 1 1.3; F=$(xdotool search --name '^Terminal – ' | tail -1); foto te7; ist "eigenes Fenster" "$([ -n "$F" ] && echo ja)" ja; xdotool windowfocus $F; sleep .3; tippe "touch im-fenster"; ist "… Tasten kommen auch dort an" "$(ls $T/a | grep fenster)" "im-fenster"
ffmpeg -loglevel error -y -f x11grab -video_size 1400x900 -i $DISPLAY -frames:v 1 /tmp/spb-maus-te8.png
tippe exit 1.2; foto te9; ist "„exit“ schließt das Fenster" "$(xdotool search --name '^Terminal – ' | wc -l)" 0; ist "keine Shell bleibt übrig" "$(pgrep -P $p -f norc | wc -l)" 0
xdotool windowfocus $H; sleep .3; klick 400 124; xdotool key F5; sleep 1.3; ist "danach gehört F5 wieder der Dateiliste" "$(da b)" "Apfel.txt|"
# Startdatei der Shell fragt etwas, während ein Befehl aus dem Rechtsklick-Menü wartet; danach eine Shell, die Eingefügtes nicht erkennt
printf '#!/bin/bash\necho "cd %s; head -n 1 > frage.txt; read -n1 taste; PS1=\\"> \\"" > %s/rc; export HISTFILE=/dev/null; exec /bin/bash --rcfile %s/rc -i\n' $T/b $T $T > $T/shell
printf '#!/bin/sh\necho lief > %s/b/lief.txt\n' $T > $T/a/Apfel.sh; chmod 755 $T/a/Apfel.sh; sleep 2.5
klick 300 124 1 .3; klick 300 124 3; foto te10; klick 405 318 1 3; F=$(xdotool search --name '^(Terminal|head|bash) – ' | tail -1); xdotool windowfocus $F; sleep .3; foto te11
ist "„Im Terminal ausführen“: Startdatei fragt noch, der Befehl wartet" "$(ls $T/b | grep -c lief)" 0; tippe antwort; xdotool key j; sleep 1.5
ist "… danach läuft er" "$(cat $T/b/lief.txt $T/b/frage.txt 2>/dev/null | tr '\n' '|')" "lief|antwort|"; tippe "exec dash" .8
eval "$(xdotool getwindowgeometry --shell $F)"; xdotool mousemove $((X+30)) $((Y+55)); xdotool mousedown 1; for i in 1 2 3 4; do xdotool mousemove $((X+30+20*i)) $((Y+55+8*i)); sleep .05; done; xdotool mouseup 1; sleep .3; xdotool key ctrl+shift+c; sleep .3; xdotool key ctrl+shift+v; sleep .8
ist "mehrere Zeilen in eine einfache Shell: fragt" "$(xdotool search --name '^Mehrere Zeilen einfügen$' | wc -l)" 1; ffmpeg -loglevel error -y -f x11grab -video_size 1400x900 -i $DISPLAY -frames:v 1 /tmp/spb-maus-te12.png
kill $p; wait $p 2>/dev/null; rm -rf $T
E
  scp -q "$R:/tmp/spb-maus-te*.png" build/linux/
}

# Videos und Musik (1.6.0): Doppelklick spielt, Leiste mit der Maus, Vollbild, Drehen. Stumm: ohne Tonausgabe im Käfig.
maus7() {
  fern 'command -v bwrap >/dev/null || { echo "bubblewrap fehlt – Mausprobe läuft nicht ungeschützt"; exit 1; }
    cat > /tmp/spb_maus7.sh; P=$HOME/Projects/SimpliNcPB/build/simplinc-pb; Q=$HOME/Projects/SimpliNcPB/tests/film
    timeout 75 xvfb-run -a -s "-screen 0 1400x900x24" bwrap --ro-bind / / --dev /dev --proc /proc --bind /tmp /tmp bash /tmp/spb_maus7.sh $P $Q || echo "  FEHL Mausprobe maus7 brach ab (rc $?, 124 = Zeit um)"; rm -f /tmp/spb_maus7.sh' <<'E'
touch /usr/spb-schreibprobe 2>/dev/null && { echo "Schutz wirkt nicht – Abbruch"; exit 1; }
T=$(mktemp -d /tmp/simplinc-pb-maus7.XXXX); export HOME=$T/home; mkdir -p $T/konf $T/a $T/b $HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME DBUS_SESSION_BUS_ADDRESS XDG_RUNTIME_DIR PULSE_SERVER
ffmpeg -loglevel error -f lavfi -i "testsrc2=s=480x270:r=15:d=60" -c:v libx264 -preset ultrafast -pix_fmt yuv420p $T/a/Afilm.mp4; cp $2/ecke.png $T/a/Bild.png; cp $2/ton.mp3 $T/a/Cton.mp3
export SIMPLINC_PB_CACHE_DIR=$T/cache SIMPLINC_PB_CONFIG_DIR=$T/konf SIMPLINC_PB_ALT_EINSTELLUNGEN=$T/nix.json
echo "{\"PfadLinks\":\"$T/a\",\"PfadRechts\":\"$T/b\",\"AutoAnordnung\":0,\"FilmLaut\":50}" > $T/konf/settings.json
"$1" > $T/log 2>&1 & p=$!; sleep 2.5; H=$(xdotool search --name 'SimpliNC PB' | tail -1)
eval "$(xdotool getwindowgeometry --shell $H)"; xy() { xdotool mousemove $((X+$1)) $((Y+$2)); sleep .15; }; klick() { xy $1 $2; xdotool mousedown ${3:-1}; sleep .08; xdotool mouseup ${3:-1}; sleep ${4:-.6}; }
foto() { ffmpeg -loglevel error -y -f x11grab -video_size ${2:-1100x700} -i $DISPLAY+${3:-$X,$Y} -frames:v 1 /tmp/spb-maus-$1.png; }
wert() { python3 -c "import json;print(json.load(open('$T/konf/settings.json',encoding='utf-8-sig')).get('$1'))"; }
ist() { if [ "$2" = "$3" ]; then echo "  ok   $1"; else echo "  FEHL $1: $2 statt $3"; fi; }
# Bewegt sich das Bild? Zwei Fotos eines Ausschnitts im Abstand von 0,5 s vergleichen
lauft() { for i in 1 2; do ffmpeg -loglevel error -y -f x11grab -video_size 300x200 -i $DISPLAY+$((X+${1:-550})),$((Y+${2:-250})) -frames:v 1 -f rawvideo $T/r$i; sleep .5; done; cmp -s $T/r1 $T/r2 && echo steht || echo laeuft; }
xy 300 124; xdotool click --repeat 2 --delay 90 1; sleep 2; foto fi1; ist "Doppelklick auf das Video: es läuft" "$(lauft)" laeuft
klick 600 300 1 .5; ist "Klick aufs Bild hält an" "$(lauft)" steht; cp $T/r2 $T/vorher
xy 430 641; xdotool mousedown 1; for i in $(seq 1 8); do xy $((430+i*35)) 641; done; xdotool mouseup 1; sleep .7; lauft >/dev/null; foto fi2
ist "Zeitleiste gezogen: anderes Bild, steht weiter" "$(cmp -s $T/vorher $T/r2 && echo gleich || echo anders)$(lauft)" anderssteht
klick 1027 641 1 .4; ist "Lautstärke angeklickt und gemerkt" "$(wert FilmLaut)" 75; xy 600 300; xdotool click 4; sleep .4; klick 947 641; klick 947 641; klick 1027 641
klick 290 641 1 .5; ist "Startknopf" "$(lauft)" laeuft
klick 1069 641 1 1; V=$(xdotool search --name '^Vollbild$' | tail -1); foto fi3 1400x900 0,0; ist "Knopf „Vollbild“: ganzer Bildschirm, der Film läuft weiter" "$(xdotool getwindowgeometry $V | grep -o '1400x900')$(lauft)" 1400x900laeuft
sleep 2.8; foto fi4 1400x900 0,0; xy 700 500; sleep .3; foto fi5 1400x900 0,0
xdotool windowfocus $V; sleep .2; xdotool key space; sleep .5; ist "Leertaste im Vollbild hält an" "$(lauft)" steht
xdotool key Escape; sleep .8; foto fi6; ist "Esc verlässt nur das Vollbild" "$(xdotool search --name '^Vollbild$' | wc -l)$(lauft)" 0steht
xy 600 300; xdotool click --repeat 2 --delay 90 1; sleep .9; ist "Doppelklick aufs Bild: Vollbild" "$(xdotool search --name '^Vollbild$' | wc -l)" 1
xdotool windowfocus $(xdotool search --name '^Vollbild$' | tail -1); xdotool key F11; sleep .8; ist "F11 verlässt es wieder" "$(xdotool search --name '^Vollbild$' | wc -l)" 0
xdotool windowfocus $H; sleep .3; xdotool key Down; sleep .9; foto fi7; klick 1009 681 1 .5; foto fi8
xdotool key Down; sleep .8; foto fi9; xdotool key Escape; sleep .5; foto fi10
echo "  Prozessorlast mit offener Liste danach: $(ps -o %cpu= -p $p)"; kill $p; wait $p 2>/dev/null; grep -iE 'critical|warning' $T/log | sort | uniq -c | head -5; rm -rf $T
E
  scp -q "$R:/tmp/spb-maus-fi*.png" build/linux/
}

# Mehrere Dateien: erste anklicken, weitere mit Umschalt (1.6.1). Geprüft wird, was F5 wirklich kopiert.
maus8() {
  fern 'command -v bwrap >/dev/null || { echo "bubblewrap fehlt – Mausprobe läuft nicht ungeschützt"; exit 1; }
    cat > /tmp/spb_maus8.sh; P=$HOME/Projects/SimpliNcPB/build/simplinc-pb
    timeout 60 xvfb-run -a -s "-screen 0 1400x900x24" bwrap --ro-bind / / --dev-bind /dev /dev --proc /proc --bind /tmp /tmp bash /tmp/spb_maus8.sh $P || echo "  FEHL Mausprobe maus8 brach ab (rc $?, 124 = Zeit um)"; rm -f /tmp/spb_maus8.sh' <<'E'
touch /usr/spb-schreibprobe 2>/dev/null && { echo "Schutz wirkt nicht – Abbruch"; exit 1; }
T=$(mktemp -d /tmp/simplinc-pb-maus8.XXXX); export HOME=$T/home; mkdir -p $T/konf $T/a/Ordner $T/b $HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME DBUS_SESSION_BUS_ADDRESS
for n in Apfel Birne Citrone Dattel Erbse; do echo x > $T/a/$n.txt; done
export SIMPLINC_PB_CACHE_DIR=$T/cache SIMPLINC_PB_CONFIG_DIR=$T/konf SIMPLINC_PB_ALT_EINSTELLUNGEN=$T/nix.json
echo "{\"PfadLinks\":\"$T/a\",\"PfadRechts\":\"$T/b\",\"AutoAnordnung\":0}" > $T/konf/settings.json
"$1" > $T/log 2>&1 & p=$!; sleep 2.5; H=$(xdotool search --name 'SimpliNC PB' | tail -1)
eval "$(xdotool getwindowgeometry --shell $H)"; klick() { xdotool mousemove $((X+$1)) $((Y+$2)); sleep .15; xdotool mousedown 1; sleep .08; xdotool mouseup 1; sleep ${3:-.5}; }; umschalt() { xdotool keydown shift; klick 300 $1 .2; xdotool keyup shift; sleep .2; }
foto() { ffmpeg -loglevel error -y -f x11grab -video_size 1100x700 -i $DISPLAY+$X,$Y -frames:v 1 /tmp/spb-maus-$1.png; }
ist() { if [ "$2" = "$3" ]; then echo "  ok   $1"; else echo "  FEHL $1: $2 statt $3"; fi; }
da() { (cd $T/$1; ls | tr '\n' '|'); }; taste() { xdotool key "$1"; sleep ${2:-1.3}; }
# Zeilen: 98 „..“, 124 Ordner, 150 Apfel, 176 Birne, 202 Citrone, 228 Dattel, 254 Erbse
klick 300 150; umschalt 176; umschalt 202; foto mk1; taste F5; ist "Apfel angeklickt, Birne und Citrone mit Umschalt: alle drei kopiert" "$(da b)" "Apfel.txt|Birne.txt|Citrone.txt|"
rm $T/b/*; sleep 2.5; umschalt 228; foto mk2; taste F5; ist "danach nur Dattel mit Umschalt: nur sie" "$(da b)" "Dattel.txt|"
rm $T/b/*; klick 300 124; taste Return; taste BackSpace; umschalt 254; foto mk3; taste F5; ist "Ordner auf und wieder zu: er zählt danach nicht mit" "$(da b)" "Erbse.txt|"
kill $p; wait $p 2>/dev/null; rm -rf $T
E
  scp -q "$R:/tmp/spb-maus-mk*.png" build/linux/
}

# HTML-Dateien (1.6.1): Doppelklick, Link, Rad, Knöpfe, Tasten nach einem Klick in die Seite. Jede Seite hat ihre eigene Farbe, daran wird sie erkannt.
# Im Käfig der Probe darf WebKit keinen eigenen Käfig bauen. Der erste Teil prüft damit den Rückfall auf den Browser. Danach steht an der Stelle von
# bwrap eine Attrappe, und WebKit läuft ohne eigenen Käfig in dem der Probe (nur hier und nur mit eigenen Testseiten; den echten prüft „html“).
maus9() {
  fern 'command -v bwrap >/dev/null || { echo "bubblewrap fehlt – Mausprobe läuft nicht ungeschützt"; exit 1; }
    cat > /tmp/spb_maus9.sh; P=$HOME/Projects/SimpliNcPB/build/simplinc-pb; printf "#!/bin/sh\nexit 0\n" > /tmp/spb_bwrap9; chmod 755 /tmp/spb_bwrap9
    k="--ro-bind / / --dev-bind /dev /dev --proc /proc --bind /tmp /tmp"
    timeout 25 xvfb-run -a -s "-screen 0 1400x900x24" bwrap $k bash /tmp/spb_maus9.sh $P rueckfall & a=$!
    timeout 60 xvfb-run -a -s "-screen 0 1400x900x24" bwrap $k --ro-bind /tmp/spb_bwrap9 /usr/bin/bwrap --setenv WEBKIT_DISABLE_SANDBOX_THIS_IS_DANGEROUS 1 bash /tmp/spb_maus9.sh $P seite || echo "  FEHL Mausprobe maus9 brach ab (rc $?, 124 = Zeit um)"
    wait $a || echo "  FEHL Mausprobe maus9 (Rückfall) brach ab"; rm -f /tmp/spb_maus9.sh /tmp/spb_bwrap9' <<'E'
touch /usr/spb-schreibprobe 2>/dev/null && { echo "Schutz wirkt nicht – Abbruch"; exit 1; }
T=$(mktemp -d /tmp/simplinc-pb-maus9.XXXX); export HOME=$T/home; mkdir -p $T/konf $T/a $T/b $HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME DBUS_SESSION_BUS_ADDRESS
A='display:block;height:60px;background:#dddddd'
echo "<body style='margin:0;background:#14b43c'><script>document.body.style.background='#c82828'</script><a href='zwei.html' style='$A'>zwei</a><div style='height:3000px'></div><div style='height:900px;background:#1e3cdc'></div>" > $T/a/eins.html
echo "<body style='margin:0;background:#dcb414'>zwei" > $T/a/zwei.html
export SIMPLINC_PB_CACHE_DIR=$T/cache SIMPLINC_PB_CONFIG_DIR=$T/konf SIMPLINC_PB_ALT_EINSTELLUNGEN=$T/nix.json SIMPLINC_PB_STARTPROBE=$T/gestartet
echo "{\"PfadLinks\":\"$T/a\",\"PfadRechts\":\"$T/b\",\"AutoAnordnung\":0}" > $T/konf/settings.json
"$1" > $T/log 2>&1 & p=$!; sleep 2.5; H=$(xdotool search --name 'SimpliNC PB' | tail -1)
eval "$(xdotool getwindowgeometry --shell $H)"; klick() { xdotool mousemove $((X+$1)) $((Y+$2)); sleep .15; xdotool mousedown 1; sleep .08; xdotool mouseup 1; sleep ${3:-.5}; }
doppel() { xdotool mousemove $((X+$1)) $((Y+$2)); sleep .15; xdotool click --repeat 2 --delay 90 1; sleep ${3:-1.5}; }
foto() { ffmpeg -loglevel error -y -f x11grab -video_size 1100x700 -i $DISPLAY+$X,$Y -frames:v 1 /tmp/spb-maus-$1.png; }
ist() { if [ "$2" = "$3" ]; then echo "  ok   $1"; else echo "  FEHL $1: $2 statt $3"; fi; }
farbe() { ffmpeg -loglevel error -f x11grab -video_size 2x2 -i $DISPLAY+$((X+${1:-700})),$((Y+${2:-450})) -frames:v 1 -f rawvideo -pix_fmt rgb24 - | head -c 3 | xxd -p; }
# Zeilen: 98 „..“, 124 eins.html, 150 zwei.html
doppel 300 124 2
if [ "$2" = rueckfall ]; then
  ist "WebKit darf keinen Käfig bauen: Der Browser übernimmt, keine Ansicht bleibt offen" "$(sed "s|$T/||g" $T/gestartet)" "programm a/eins.html"; foto ht0; kill $p; wait $p 2>/dev/null; rm -rf $T; exit 0
fi
foto ht1; ist "Doppelklick zeigt die Seite, ihr Skript lief nicht (sonst rot)" "$(farbe)" 14b43c
xdotool mousemove $((X+700)) $((Y+400)); xdotool click --repeat 60 --delay 15 5; sleep .7; ist "Mausrad rollt die Seite" "$(farbe)" 1e3cdc
klick 700 400 .4; xdotool key Home; sleep .6; ist "nach einem Klick in die Seite gehören die Tasten weiter NC (Pos1)" "$(farbe)" 14b43c
klick 261 91 .7; foto ht2; ist "Knopf „Quelltext“" "$(farbe | grep -c 14b43c)" 0; klick 261 91 1.2; ist "… und wieder die Seite" "$(farbe)" 14b43c
klick 352 91 1.5; foto ht3; ist "Knopf „Netz erlauben“: Das Skript läuft" "$(farbe)" c82828; klick 352 91 1.5; ist "„Netz sperren“: wieder ohne Skript" "$(farbe)" 14b43c
klick 300 140 1.5; foto ht4; ist "Link angeklickt: die andere Datei" "$(farbe)" dcb414; klick 252 91 1.5; foto ht5; ist "„Zurück“" "$(farbe)" 14b43c
klick 1072 680 .8; klick 1072 680 .8; foto ht6; ist "„+“ vergrößert: Der Link ist höher als vorher" "$(farbe 700 178)" dddddd
klick 700 400 .4; xdotool key Escape; sleep .6; foto ht7; ist "Esc schließt, auch nach einem Klick in die Seite" "$(farbe | grep -c 14b43c)" 0
sleep 2; ist "kein Prozess von WebKit bleibt übrig" "$(pgrep -c -P $p)" 0; ist "nichts ging an ein anderes Programm" "$(cat $T/gestartet 2>/dev/null)" ""
kill $p; wait $p 2>/dev/null; grep -iE 'critical|warning|bwrap' $T/log | sort | uniq -c | head -5; rm -rf $T
E
  scp -q "$R:/tmp/spb-maus-ht*.png" build/linux/
}

# 3D-Modell: ziehen, schieben, zoomen. Gemessen wird der Umriss des Modells im Bildschirmfoto (Breite Höhe Mitte-x Mitte-y)
maus10() {
  fern 'command -v bwrap >/dev/null || { echo "bubblewrap fehlt – Mausprobe läuft nicht ungeschützt"; exit 1; }
    cat > /tmp/spb_maus10.sh; P=$HOME/Projects/SimpliNcPB/build/simplinc-pb
    timeout 60 xvfb-run -a -s "-screen 0 1400x900x24" bwrap --ro-bind / / --dev-bind /dev /dev --proc /proc --bind /tmp /tmp bash /tmp/spb_maus10.sh $P || echo "  FEHL Mausprobe maus10 brach ab (rc $?, 124 = Zeit um)"; rm -f /tmp/spb_maus10.sh' <<'E'
touch /usr/spb-schreibprobe 2>/dev/null && { echo "Schutz wirkt nicht – Abbruch"; exit 1; }
T=$(mktemp -d /tmp/simplinc-pb-maus10.XXXX); export HOME=$T/home; mkdir -p $T/konf $T/a $T/b $T/bin $HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME DBUS_SESSION_BUS_ADDRESS
printf '#!/bin/sh\necho "$@" >> %s/gestartet\n' "$T" > $T/bin/xdg-open; chmod 755 $T/bin/xdg-open; export PATH=$T/bin:$PATH
python3 - $T/a <<'PY'
import struct,sys
def stab(p,x,y,z):
    e=[(a*x,b*y,c*z) for c in(0,1) for b in(0,1) for a in(0,1)]; f=((0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)); d=b''
    for q in f:
        for t in((0,1,2),(0,2,3)): d+=struct.pack('<12fH',0,0,0,*sum((e[q[i]] for i in t),()),0)
    open(p,'wb').write(b' '*80+struct.pack('<I',12)+d)
stab(sys.argv[1]+'/a-stab.stl',60,10,10); open(sys.argv[1]+'/b-kaputt.stl','w').write('kein Modell')
PY
cat > $T/umriss.py <<'PY'
import sys
b,h=860,560; d=sys.stdin.buffer.read(); g=d[:3]; xs=[];ys=[]
for y in range(0,h):
    z=d[y*b*3:(y+1)*b*3]
    tr=[x for x in range(0,b,2) if max(abs(z[x*3+i]-g[i]) for i in(0,1,2))>14]
    if tr: ys.append(y); xs+= [tr[0],tr[-1]]
print(max(xs)-min(xs),max(ys)-min(ys),(max(xs)+min(xs))//2,(max(ys)+min(ys))//2) if xs else print("0 0 0 0")
PY
export SIMPLINC_PB_CACHE_DIR=$T/cache SIMPLINC_PB_CONFIG_DIR=$T/konf SIMPLINC_PB_ALT_EINSTELLUNGEN=$T/nix.json
echo "{\"PfadLinks\":\"$T/a\",\"PfadRechts\":\"$T/b\",\"AutoAnordnung\":0}" > $T/konf/settings.json
"$1" > $T/log 2>&1 & p=$!; sleep 2.5; H=$(xdotool search --name 'SimpliNC PB' | tail -1)
eval "$(xdotool getwindowgeometry --shell $H)"; m() { xdotool mousemove $((X+$1)) $((Y+$2)); }
foto() { ffmpeg -loglevel error -y -f x11grab -video_size 1100x700 -i $DISPLAY+$X,$Y -frames:v 1 /tmp/spb-maus-$1.png; }
mess() { m 1090 690; sleep .5; set -- $(ffmpeg -loglevel error -f x11grab -video_size 860x560 -i $DISPLAY+$((X+225)),$((Y+92)) -frames:v 1 -f rawvideo -pix_fmt rgb24 - | python3 $T/umriss.py); B=$1; HO=$2; MX=$3; MY=$4; }
zieh() { m $2 $3; sleep .15; xdotool mousedown $1; for i in 1 2 3 4 5 6 7 8 9 10; do m $(($2+$4*i/10)) $(($3+$5*i/10)); sleep .03; done; sleep .1; xdotool mouseup $1; sleep .3; }
gut() { if [ "$2" -ge "$3" ] && [ "$2" -le "$4" ]; then echo "  ok   $1 ($2)"; else echo "  FEHL $1: $2, erwartet $3 bis $4"; fi; }
doppel() { m $1 $2; sleep .2; xdotool click --repeat 2 --delay 90 1; sleep 1.5; }
doppel 300 124; foto dm1; mess; B0=$B; H0=$HO; X0=$MX; Y0=$MY; gut "Doppelklick: Das Modell steht breit in der Ansicht" $B 700 800
zieh 1 550 400 -150 0; foto dm2; mess; gut "150 Punkte nach links gezogen: Der Stab zeigt nach vorn, schmal" $B 60 $((B0/3))
zieh 1 550 300 0 162; foto dm3; mess; gut "nach unten gezogen: von oben gesehen länger, als das Fenster hoch ist" $HO 540 560
m 908 680; sleep .2; xdotool click 1; sleep .6; mess; gut "„Einpassen“: wieder wie am Anfang" $B $((B0-4)) $((B0+4)); gut "… auch die Höhe" $HO $((H0-4)) $((H0+4))
m 550 370; xdotool click --repeat 5 --delay 60 5; sleep .6; foto dm4; mess; B1=$B; gut "Mausrad: kleiner" $B $((B0*45/100)) $((B0*70/100)); X1=$MX; Y1=$MY
xdotool keydown shift; zieh 1 550 370 120 60; xdotool keyup shift; mess; foto dm5; gut "Umschalt + Ziehen verschiebt nach rechts" $((MX-X1)) 114 126; gut "… und nach unten" $((MY-Y1)) 54 66; gut "… ohne zu drehen" $B $((B1-4)) $((B1+4)); X1=$MX
zieh 3 550 370 -80 0; mess; gut "rechte Maustaste schiebt auch" $((X1-MX)) 74 86
xdotool key Escape; sleep .7; foto dm6; [ -s $T/gestartet ] && echo "  FEHL Es wurde etwas gestartet: $(cat $T/gestartet)" || echo "  ok   nichts ging an ein anderes Programm"
doppel 300 150; foto dm7; sleep .5; grep -q b-kaputt.stl $T/gestartet 2>/dev/null && echo "  ok   kaputte Datei: das Programm des Systems übernimmt" || echo "  FEHL kaputte Datei wurde nicht übergeben"
kill $p; wait $p 2>/dev/null; grep -iE 'critical' $T/log | sort | uniq -c | head -5; rm -rf $T
E
  scp -q "$R:/tmp/spb-maus-dm*.png" build/linux/
}

case "$1" in
  bau) bau ;; tests) unittests ;; web) web ;; film) hin && film ;; html) hin && html ;; selbsttest) selbsttest ;; maus) for t in maus maus2 maus3 maus4 maus5 maus6 maus7 maus8 maus9 maus10; do $t & sleep .4; done; wait ;; maus2) maus2 ;; maus3) maus3 ;; maus4) maus4 ;; maus5) maus5 ;; maus6) maus6 ;; maus7) maus7 ;; maus8) maus8 ;; maus9) maus9 ;; maus10) maus10 ;; dialog) shift; dialog "$@" ;;
  alles) bau | tee /dev/stderr | grep -q "BAU OK" || exit 1; for t in unittests selbsttest web film html maus maus2 maus3 maus4 maus5 maus6 maus7 maus8 maus9 maus10; do $t & sleep .4; done; wait ;;      # gestaffelt: Zu viele Anmeldungen auf einmal weist sshd ab, und der Teil fehlte dann einfach
  *) sed -n 2,8p "$0" ;;
esac
