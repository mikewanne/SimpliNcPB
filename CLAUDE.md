# SimpliNC PB – Kurzbeschreibung für KIs

Nativer Dateimanager in PureBasic 6.50 für macOS und Linux. Dieses Repo ist **öffentlich**: keine Rechnernamen, Adressen,
Zugangsdaten oder private Angaben hineinschreiben. Zuerst `HANDOFF.md` lesen, dann `UEBERGABE.md` (Aufbau, Entscheidungen)
und `PLAN.md` (Fahrplan). Entwickelt wird nur auf dem Mac.

## Prüfen (vor jedem Bau für Mike, auf beiden Systemen)
- **Mac:** `pb check simplinc_pb.pb` · `for f in tests/test_*.pb; do pb test $f; done` · `./tests/selbsttest.sh` ·
  `pb run tests/dialog_probe.pb` · `./tests/termkern_pruefen.sh` (Terminal-Kern mit Speicherprüfung) · `./tests/fensterlage_pruefen.sh` · `./tests/web_pruefen.sh` (Internetseiten gegen einen eigenen Webserver) · `./tests/film_pruefen.sh` (Player ohne NC, stumm) · `./tests/html_pruefen.sh` (HTML und SVG gegen einen Horchposten: Gesperrt darf nichts ins Netz)
- **Linux, vom Mac aus:** `./tests/linux_pruefen.sh alles` überträgt, baut und startet Unit-Tests, Selbsttest, Webprobe und Mausprobe
  gleichzeitig (rund 1 Minute). Einzeln: `bau`, `tests`, `selbsttest`, `web`, `film` (Player), `html` (HTML-Ansicht), `maus`, `maus2` bis `maus6` (Terminal), `maus7` (Videos), `maus8` (Markieren mit Umschalt), `maus9` (HTML) und `maus10` (3D-Modelle), `dialog 3 5` (Reiter fotografieren).
  Fotos landen in `build/linux/` und werden **angesehen**. Den Rechner nennt `~/.config/simplinc-pb-linux`.

- **Tempo, vor jeder neuen Version (Mike, 22.12.2026):** `./tests/tempo_start.sh` misst Start, Arbeitsspeicher und Größe gegen die letzte
  veröffentlichte Version (rund 1 Minute, Fenster blitzen kurz auf). Bei „MERKLICH SCHLECHTER“ erst die Ursache suchen, dann bauen. Mike die Werte nennen.

## Mit simulierter Maus prüfen
Der Selbsttest ruft Prozeduren direkt auf. Ob eine echte Maus sie überhaupt auslöst, zeigt er nicht. So blieb bis 0.5.6 unbemerkt,
dass Linux auf dem Canvas kein `DragStart` meldet. Darum bekommt **jede neue Mausbedienung** einen Schritt in `maus()` in
`tests/linux_pruefen.sh`: `xdotool` bewegt die Maus auf einem unsichtbaren Bildschirm, geprüft wird das Ergebnis
(Einstellungsdatei, Dateien), nicht nur das Foto.
- **Immer eingesperrt:** Die Mausprobe läuft unter `bwrap`, alles außer `/tmp` ist nur lesbar, `HOME` ist ein Wegwerf-Ordner.
  Nie ohne diesen Schutz starten: Am 22.12.2026 lief eine Probe wegen eines falschen Dateinamens im echten Home-Ordner.
- **Optimierer nur in `maus3` bedienen:** eigener, strengerer Käfig (leeres `/tmp`, kein Systembus, kein `pkexec`), weil er wirklich aufräumt und deinstalliert.
- Auf dem Mac geht das nicht: Dort würde sich Mikes eigene Maus bewegen. Ziehen auf dem Mac probiert Mike selbst.

## Feste Regeln
- Vor jedem Bau für Mike `#VERSION$` erhöhen, dann `./build.sh`. Committen, pushen und veröffentlichen nur auf Auftrag.
- Fensterlagen nur über `MacFensterY`/`MacFensterSetzen`/`MacMausFensterY`, nie `WindowY` direkt.
- Neue Menüpunkte, die nicht auf die Dateilisten wirken, in `VerdecktSperre` (`src/ui/internet.pbi`) eintragen; sonst sind sie bei offenem Brief oder offener Seite gesperrt.
- Terminal nur mit Attrappen in Wegwerf-Ordnern prüfen, nie mit einer echten KI. Prüfläufe nutzen `TmProbeAblage`, damit die Zwischenablage heil bleibt. Farben, Tasten und Prozesse liegen in `src/plattform/terminal.pbi` und `termkern.c`, das Fenster in `src/ui/terminal.pbi`.
- Player: Schnittstelle `Fp…` in `src/plattform/film.pbi`, Leiste in `src/ui/film.pbi`. Der Hauptthread wartet nie auf den Player. Unter Linux gehört die GTK-Hauptschleife fest dem Hauptthread (`g_main_context_acquire`), sonst greift GStreamer selbst in GTK ein.
- HTML-Ansicht: Schnittstelle `Hv…` in `src/plattform/htmlansicht.pbi`, Bedienung in `src/ui/html.pbi`. Jede Änderung daran nur mit `html_pruefen.sh` auf beiden Systemen: Aus einer gesperrten Seite darf nichts ins Netz gehen und kein Skript laufen.
- 3D-Modelle: Lesen und Malen `src/kern/stl.pbi` (ohne Oberfläche), Bedienung `Dm…` in `src/ui/modell.pbi`. Solange der Thread malt, gehört ihm das Modell: nie freigeben, sondern über `DmWeg`.
- NC installiert nichts und fragt nicht danach: Was PureBasic oder das System nicht kann, öffnet das Programm des Systems.
- Gadgets nur im Hauptthread, kein verschachteltes `StartDrawing`, Quelltexte UTF-8 mit BOM.
- Nie auf echten Daten testen, nie wirklich drucken. Änderungen an `src/kern/auftraege.pbi`, `src/kern/aufraeumen.pbi` und `src/kern/entfernen.pbi` nur mit Tests und Review.
- Neue PureBasic-Erkenntnisse ins Wiki `~/Projects/Wissen/programmieren/purebasic/PROBLEME.md`, danach `~/bin/wissen-sichern`.
