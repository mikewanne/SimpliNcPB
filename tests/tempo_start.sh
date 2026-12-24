#!/bin/bash
# Misst Startzeit (bis das Fenster sichtbar ist), Arbeitsspeicher und Größe der jetzigen Fassung gegen eine ältere (nur macOS).
#   ./tests/tempo_start.sh           gegen die letzte veröffentlichte Version (jüngstes v-Etikett)
#   ./tests/tempo_start.sh d8f69c0   gegen einen bestimmten Stand
# Beide werden in einem Wegwerf-Ordner übersetzt und abwechselnd mit gleichen Ordnern, gleicher Fenstergröße und eigenen
# Wegwerf-Einstellungen gestartet. Ein laufendes SimpliNC PB bleibt unberührt; Fenster blitzen kurz auf. Dauer rund 1 Minute.
# Rückgabe 1, wenn die neue Fassung merklich schlechter ist (Start über 15 % und 30 ms, Speicher über 10 % und 10 MB).
set -e
[ "$(uname)" = Darwin ] || { echo "Nur für macOS."; exit 2; }
cd "$(dirname "$0")/.."
ALT=${1:-$(git tag -l 'v*' --sort=-v:refname | head -1)}
git rev-parse -q --verify "$ALT^{commit}" >/dev/null || { echo "Stand „$ALT“ gibt es nicht."; exit 2; }
T=$(mktemp -d "${TMPDIR:-/tmp}/simplinc-pb-tempo.XXXXXX")
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/alt" "$T/neu" "$T/daten/unter"
git archive "$ALT" | tar -x -C "$T/alt"
git ls-files -co --exclude-standard | while IFS= read -r f; do [ -e "$f" ] && printf '%s\n' "$f"; done | tar -cf - -T - | tar -x -C "$T/neu"
for i in $(seq -w 1 1000); do printf x > "$T/daten/datei$i.txt"; done
for i in $(seq 1 30); do mkdir "$T/daten/unter/ordner$i"; done
cat > "$T/start.swift" <<'E'
import Foundation
import CoreGraphics
let p = Process(); p.executableURL = URL(fileURLWithPath: CommandLine.arguments[1])
p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
let t = DispatchTime.now().uptimeNanoseconds
try! p.run()
while DispatchTime.now().uptimeNanoseconds - t < 15_000_000_000 {
  for w in (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]]) ?? [] {
    guard (w[kCGWindowOwnerPID as String] as? Int32) == p.processIdentifier, (w[kCGWindowLayer as String] as? Int) == 0,
          let b = w[kCGWindowBounds as String] as? [String: Double], b["Width"]! > 300, b["Height"]! > 300 else { continue }
    print(p.processIdentifier, Double(DispatchTime.now().uptimeNanoseconds - t) / 1e6); exit(0)
  }
  usleep(3000)
}
print(p.processIdentifier, -1)
E
(cd "$T/alt" && { [ ! -f src/plattform/termkern_bauen.sh ] || ./src/plattform/termkern_bauen.sh; } && PB_FLAGS=-da pb build simplinc_pb.pb "$T/alt.app" >"$T/alt.log" 2>&1) & A=$!
(cd "$T/neu" && ./src/plattform/termkern_bauen.sh && PB_FLAGS=-da pb build simplinc_pb.pb "$T/neu.app" >"$T/neu.log" 2>&1) & N=$!
swiftc -O "$T/start.swift" -o "$T/start" & W=$!
wait $A || { cat "$T/alt.log"; exit 2; }; wait $N || { cat "$T/neu.log"; exit 2; }; wait $W
for a in alt neu; do mkdir -p "$T/$a.app/Contents/Resources"; cp "$T/$a/assets/SimpliNC-PB.icns" "$T/$a.app/Contents/Resources/"; codesign --force --deep -s - "$T/$a.app" 2>/dev/null; done
python3 -I - "$T" "$ALT" <<'E'
import glob, json, os, re, shutil, signal, statistics as st, subprocess, sys, time
T, alt = sys.argv[1:3]
STARTS, SPEICHER = 9, 3                    # je Fassung; ein weiterer Start vorweg zählt nicht
prog = {a: [f for f in glob.glob(f'{T}/{a}.app/Contents/MacOS/*')][0] for a in ('alt', 'neu')}
def version(a): return re.search(r'#VERSION\$\s*=\s*"([^"]+)"', open(f'{T}/{a}/simplinc_pb.pb', encoding='utf-8-sig').read())[1]
def start(a, n):
    k = f'{T}/k/{a}{n}'; os.makedirs(k)
    json.dump(dict(PfadLinks=T + '/daten', PfadRechts=T + '/daten/unter', Thema='dark', LesezeichenUebernommen=1, AllesUebernommen=1,
                   FensterB=1280, FensterH=760, FensterX=60, FensterY=60, AutoAnordnung=0), open(k + '/settings.json', 'w'))
    e = dict(os.environ, SIMPLINC_PB_CONFIG_DIR=k, SIMPLINC_PB_CACHE_DIR=k + '/c', SIMPLINC_PB_ALT_EINSTELLUNGEN=k + '/nix.json')
    pid, ms = subprocess.run([T + '/start', prog[a]], env=e, capture_output=True, text=True).stdout.split()
    if float(ms) < 0: os.kill(int(pid), signal.SIGTERM); sys.exit(f'{a}: nach 15 s kein Fenster')
    return int(pid), float(ms)
def speicher(pid):
    t = subprocess.run(['footprint', '-p', str(pid)], capture_output=True, text=True).stdout
    def f(n):
        m = re.search(n + r':\s*([\d.]+)\s*(MB|KB)', t); return float(m[1]) / (1 if m[2] == 'MB' else 1024)
    return f('phys_footprint'), f('phys_footprint_peak')
zeit, ruhe, spitze = ({'alt': [], 'neu': []} for _ in range(3))
for n in range(STARTS + 1):
    offen = []
    for a in (('alt', 'neu') if n % 2 else ('neu', 'alt')):
        pid, ms = start(a, n); offen.append((a, pid))
        if n: zeit[a].append(ms)
        time.sleep(.7)
        if n <= STARTS - SPEICHER: os.kill(pid, signal.SIGTERM); offen.pop(); time.sleep(.3)
    if offen:
        time.sleep(7)
        werte = {a: [] for a, _ in offen}         # Ruhewert = kleinster von vier: Beim Neuzeichnen springt der Speicher kurz hoch
        for _ in range(4):
            for a, pid in offen: werte[a].append(speicher(pid))
            time.sleep(.8)
        for a, w in werte.items(): ruhe[a].append(min(r for r, _ in w)); spitze[a].append(max(s for _, s in w))
        for a, pid in offen: os.kill(pid, signal.SIGTERM)
        time.sleep(.3)
def zeile(name, w, einheit): print(f'{name:<26}' + ''.join(f'{st.median(w[a]):>7.0f} {einheit} ({min(w[a]):.0f}–{max(w[a]):.0f})'.ljust(27) for a in ('alt', 'neu')))
print(f'{"":<26}' + f'  alt: {version("alt")} ({alt})'.ljust(27) + f'  neu: {version("neu")}')
zeile('Start bis Fenster', zeit, 'ms'); zeile('Speicher in Ruhe', ruhe, 'MB'); zeile('Speicher, Spitze', spitze, 'MB')
gr = {a: int(subprocess.run(['du', '-sk', f'{T}/{a}.app'], capture_output=True, text=True).stdout.split()[0]) / 1024 for a in prog}
print(f'{"Größe der App":<26}' + ''.join(f'{gr[a]:>7.1f} MB'.ljust(27) for a in ('alt', 'neu')))
print(f'Median aus {STARTS} Starts, Speicher aus {SPEICHER}. Auslastung des Macs: {os.getloadavg()[0]:.1f}')
m = lambda w: (st.median(w['alt']), st.median(w['neu'])); schlecht = []
a, b = m(zeit);  schlecht += ['Start']    if b > a * 1.15 and b - a > 30 else []
a, b = m(ruhe);  schlecht += ['Speicher'] if b > a * 1.10 and b - a > 10 else []
print('MERKLICH SCHLECHTER: ' + ', '.join(schlecht) if schlecht else 'TEMPO OK'); sys.exit(1 if schlecht else 0)
E
