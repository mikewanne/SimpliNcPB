# SimpliNcPB · SimpliNC als PureBasic-App (Ersatz für die Python-Fassung)

**Für die nächste Instanz:** Diese Datei ist die vollständige Übergabe. Danach lesen: `FUNKTIONSLISTE.md` (Soll),
`git log --oneline | head -20` (Ist) und das Wiki `~/Projects/Wissen/programmieren/purebasic/README.md`
(Werkzeug `pb`, Fallen). Stand: **26.12.2026, Version 1.6.2**, letzter Bearbeiter Claude. Kurzfassung: `HANDOFF.md`.

## Auftrag (Mike, wörtlich)
- 20.12.2026: „erstelle dafür ein Verzeichnis … und ich würde gerne diesen Dateimanager umgesetzt haben mit allen
  Funktionen“ (Bild von SimpliNC 0.5.38).
- „mal ganz ehrlich lass uns das mal fertig bauen, das ist saueschnell und sieht verdammt gut aus“
- „ich möchte es genau so bauen und es soll ein Ersatz werden“ – `/Users/mikehammerer/Projects/SimpliNC` analysieren,
  fehlende Funktionen ergänzen, nach `~/Projects/SimpliNcPB` umziehen, die Python-Fassung dauerhaft ersetzen
  („wesentlich ressourcenfreundlicher“).
- „Linux ist noch nicht relevant, ich möchte erstmal schauen, was überhaupt geht“ → **nur macOS**.
- „Erkenntnisse und Lösungen, die wir uns erarbeiten, gehören ins Wiki.“

## Entscheidungen
**Aus dem Interview:**
1. Die Dateilisten sind **selbst gezeichnet** (CanvasGadget).
2. **Bedienung wie SimpliNC:** Markieren nur mit Umschalt+Maus, zusätzlich Pfeile, Enter, Rücktaste und Tab.
3. Gebaut wurde in Stufen; inzwischen ist das Ziel „Ersatz“.
4. Anfangs nur macOS; seit 0.5.5 auch Linux (Mikes Wunsch vom 22.12.2026).
5. Name **„SimpliNC PB“**, Bundle-ID `de.mikehammerer.simplinc-pb`, Version nur in `#VERSION$` (`simplinc_pb.pb`).
6. Beim ersten Start werden die SimpliNC-Einstellungen **einmalig und nur lesend** übernommen.
7. Die App liegt im Projekt (`./SimpliNC PB.app`, Bau unter `build/`). Ins Dock erst nach Mikes Abnahme.

**Zum Ersatz:** Abweichungen vom Original gibt es nur bei diesen Punkten:
- **Anderes Laufwerk:** nur kopieren, die Quelle bleibt. Meldung „Anderes Laufwerk: kopiert statt verschoben.“
- **Sortierung:** natürlich wie im Finder (datei2 vor datei10).
- **Datumsspalte:** Erstellungsdatum wie im Original. Das Änderungsdatum steht im Info-Dialog.
- **Extras bleiben:** Pfeiltasten, Enter, Rücktaste, Tab und die Menüleiste (Über, Einstellungen, Beenden).
- **Spalten wie im Original:** Art, Größe und Datum gelten für beide Seiten gemeinsam, Name je Seite. Mike: „im
  Original machen beide Seiten dasselbe, was ja auch Sinn macht“.
- **Einstellungsdialog genau wie im Original** (5 Reiter).

**Plan:** zwei Wochen beide Fassungen parallel. Danach kommt SimpliNC PB ins Dock, die Python-Fassung bleibt als
Rückweg im Archiv. Zorin behält vorerst Python.

**DeepSeek-Prüfungen** (beide übernommen): Plan Stufe 1 (TCC-Texte, Markierungskorb, Beenden mit Threads) und
Entwurf Stufe 2 (RENAME_EXCL, Byte-Prüfung vor dem Löschen der Quelle, Journal + Einzelinstanz). Siehe `PLAN.md`
und `STUFE2_ENTWURF.md`.

## Start, Bauen, Prüfen
- **Versionsnummer:** Vor jedem Bau, den Mike bekommt, `#VERSION$` erhöhen (Mike, 20.12.2026: „damit ich sehe, ob neue Version oder nicht“). Kleine Korrekturen erhöhen die letzte Stelle.
- **Bauen & Starten (Mike, 21.12.2026: „baue immer neue app … und starte auch zum ausprobieren“):** `./build.sh` baut `build/SimpliNC PB.app` (mit `-da`, Bundle-ID, Version, Erlaubnistexte aus `simplinc_pb.info.plist`, App-Icon `assets/SimpliNC-PB.icns`, ad-hoc signiert) und kopiert das fertige Bundle direkt nach `./SimpliNC PB.app`. Danach laufende Alt-Instanz beenden und `open "./SimpliNC PB.app"` starten. Läuft schon eine Instanz, auch eine aus der IDE als `/tmp/PureBasic.0.app`, meldet die App zu Recht „läuft bereits“ (Sperre `~/Library/Application Support/SimpliNC PB/instanz.lock`).
- **Unit-Tests:** `for f in tests/test_*.pb; do pb test $f; done`. Das sind **607 Tests in 49 Dateien** (1.6.2; einige gibt es nur auf dem Mac), unter anderem: Motor 48, Leistenordnung 15, Archive 20, Einträge 18, Anordnung 15, Fehlerprotokoll 9, Fensterlage 9, Filterverlauf 8, Format 13, Tempo 13,
  Vorschau 13, Härtung 11, Einstellungen 9, Pfade 9, posix 9, Git 8, git-Aufruf 8, Ordnergrößen 8, Orte 6, Rauch 1. Alle laufen in
  Wegwerf-Ordnern; die Motor-Tests hängen kurz eine RAM-Disk ein.
- **Linux vom Mac aus:** `./tests/linux_pruefen.sh alles` (Unit-Tests, Selbsttest, simulierte Maus; Näheres in `CLAUDE.md`).
- **GUI-Selbsttest:** `./tests/selbsttest.sh`, 467 Prüfungen (Linux 429). Er baut die App und bedient sie selbst in einem Wegwerf-Ordner
  mit Wegwerf-Einstellungen: Navigation, Sortieren, Filter, Korb, Anordnung, Einstellungen, Cache, Kopieren, Konflikt,
  Verschieben, Papierkorb, Packen, Auspacken, automatisches Aktualisieren, keine Reste, Vorschau, Knöpfe, Symbole, Archive,
  Ziehen, Git-Stand, Ordnergrößen.
  - `./tests/selbsttest.sh --zeigen` hält das Fenster für Fotos offen.
  - `--zeigen --dialoge` führt zusätzlich Auftragsfenster und Konfliktdialog vor.
  - `SIMPLINC_PB_EREIGNISSE=1` protokolliert die Canvas-Ereignisse.
  - `SIMPLINC_PB_BILD=/pfad/name` speichert beide Listen als `name-0.png` und `name-1.png` (Sichtprüfung ohne
    Bildschirm, auch bei gesperrtem Bildschirm).
- **Echte Mausklicks** (Werkzeuge im Sitzungs-Zwischenordner, bei Bedarf neu bauen, siehe Wiki README „Oberflächen
  automatisch testen“): nur klicken, wenn genau die Test-PID vorne liegt. Künstliches Drag&Drop löst **kein**
  Ablegen aus; das prüft nur Mike von Hand.
- **Tempo messen:** Der Selbsttest druckt `MESSUNG`-Zeilen (Zeichnen, Anordnen, Größe ändern). Richtwerte 0.4.4 bei
  1000 Dateien: Liste zeichnen 3,5 ms (lange Namen 5 ms), Anordnen 5 ms. Immer auch mit langen Namen messen.
- **Helfer:** `python3 ~/.claude/tools/lokaler_helfer.py status`. Sonnet über das API-Guthaben hat bisher 4 Läufe
  gemacht: Kern-Bausteine, Motor-Tests (fand 3 echte Fehler), Einstellungsdialog, Härtungstests (0.4.4).

## Aufbau
```
simplinc_pb.pb              Hauptprogramm: Fenster, Anordnung, Ereignisse (Verarbeite), Navigation, Selbsttest
simplinc_pb.info.plist      Erlaubnistexte (Schreibtisch/Dokumente/Downloads/Wechsel-/Netzlaufwerke)
src/werkzeugkasten.pbi      Min/Max/Clamp, IIf, StringSplit/Join … (Kopie aus dem Wiki)
src/kern/format.pbi         Größe (wie human_size), Datum, Zähler
src/kern/eintraege.pbi      Struktur Eintrag (inkl. App), natürliche Sortierung (eigener Merge-Sort), Filter, Art
src/kern/pfade.pbi          Pfad-Hilfen      src/kern/anordnung.pbi  neben/untereinander mit Hysterese
src/kern/einstellungen.pbi  JSON atomar, alle 56 Original-Schlüssel, Übernahme aus SimpliNC
src/kern/orte.pbi           Laufwerke (/Volumes), Orte, Favoriten, freier Platz (df -Pk)
src/kern/leser.pbi          Ordner im Thread lesen (Auftragsnummer verwirft Veraltetes, Signatur im selben Lauf)
src/kern/cache.pbi          SQLite-Verzeichnis-Cache (nur Anzeige)
src/kern/auftraege.pbi      SICHERER MOTOR: Kopieren/Verschieben/Papierkorb/Packen/Auspacken/Rückgängig, Journal
src/kern/beobachter.pbi     automatisches Aktualisieren (2-s-Signatur)
src/kern/vorschau.pbi       Inhalte für die Dateivorschau
src/kern/archiv.pbi         Archive wie Ordner ansehen (nur lesend, private Zwischenkopien)
src/kern/git.pbi, gitlauf.pbi  Git-Stand auswerten bzw. git im Hintergrund aufrufen
src/kern/groessen.pbi       Ordnergrößen in einem Hintergrund-Thread (ab Werk aus)
src/plattform/posix.pbi     Systemaufrufe: O_EXCL-Anlegen (C-Hülle), RENAME_EXCL, lstat, copyfile, realpath, NFC,
                            Papierkorb (NSFileManager), Ortszeit
src/plattform/mac.pbi       Cocoa: erster Klick wirkt, Drag-Session, Rückruf beim Ziehen, Titelleiste
src/plattform/dateisymbole.pbi  echte Datei-/Programmsymbole (macOS)
src/plattform/posix_linux.pbi, linux.pbi  Linux-Gegenstücke, seit 0.5.5 unter Linux übersetzt und getestet
src/ui/knoepfe.pbi, symbole.pbi  selbst gezeichnete Knöpfe und Vektorsymbole
src/plattform/terminal.pbi  ein Terminal: Mac zeichnet selbst (termkern.c + libvterm), Linux bettet libvte ein; gleiche Schnittstelle (Tm…)
src/plattform/termkern.c    PTY, Tasten, Rücklauf, Beenden (nur macOS); termkern_bauen.sh → build/libtermkern.a
src/kern/terminalwahl.pbi   Entscheidungen dazu ohne Oberfläche (Tw…); src/ui/terminal.pbi  Kopfzeile, Andocken, Fragen (Te…)
src/fremd/libvterm-0.3.3/   fremder Quelltext, MIT, unverändert
src/plattform/film.pbi      Player (Fp…): Mac AVPlayer, Linux GStreamer mit eigenem Thread; src/kern/film.pbi Formate, Zeiten, GIF; src/ui/film.pbi Leiste, Rückfall (Fi…)
src/ui/reiter.pbi           Reiterleiste der Einstellungen in zwei Reihen
src/kern/markdown.pbi       Markdown zerlegen (ohne Oberfläche), Ziele von Links einordnen
src/ui/markdown.pbi         Markdown setzen und zeichnen, Links und Sprungmarken
src/kern/starten.pbi        Was macht ein Doppelklick? Ausführrecht, „Im Terminal“
src/ui/starten.pbi          Doppelklick und Ausführrecht im Thread, Meldungen
src/ui/hintergrund.pbi      Git-Stand/-Menü und Takt der Ordnergrößen
src/ui/sicherhinweis.pbi    Hinweis „✓ Name gesichert“ bis zum Klick
src/ui/thema.pbi            5 Farbschemata wie Original (Sonnet), Schriften
src/ui/liste.pbi            selbst gezeichnete Dateiliste (Pixel mit -da, Korb, Spalten, eigene Mausverfolgung)
src/ui/seitenleiste.pbi     Seitenleiste (Canvas)      src/ui/dialoge.pbi  modale Dialoge mit Weiterreichen
src/ui/einstellungen_dialog.pbi  Einstellungsdialog wie Original (Sonnet)
src/ui/aktionen.pbi         Knöpfe, Auftragsfenster, Titel-Fortschritt, Fragen der Aufträge, Meldung
src/ui/kontext.pbi          Kontextmenü wie Original, Agenten-Terminal, Rückgängig-Schritte
tests/                      PureUnit-Tests + selbsttest.sh
FUNKTIONSLISTE.md           Soll: 475 Funktionen des Originals mit Fundstellen + Abgleich (Stand 0.3.0!)
```

## Stand (1.2.0)
**Neu seit 0.4.23** (Selbsttest und Tests, nicht alles von Hand erprobt):
- 0.4.24: selbst gezeichnete Knöpfe und Vektorsymbole (auch Seitenleiste).
- 0.4.25: Datei- und Programmsymbole vom System, abschaltbar; ZIP, 7z, TAR, tar.gz, tar.bz2 mit Enter wie ein Ordner, nur lesend; herauskopieren, ansehen, öffnen; abschaltbar.
- 0.4.26: beim Ziehen Zielrahmen und „Verschieben/Kopieren nach …“, Ordner springt nach 1 s auf; aus Archiven nur innerhalb der App ziehen.
- 0.4.27: Git-Stand in der Fußzeile mit Menü (fetch, pull --ff-only, stash), abschaltbar; Ordnergrößen im Hintergrund, ab Werk aus.
- 1.2.0: Ordner sichern (`src/kern/sichern.pbi`, `src/ui/sichern.pbi`, Auftragsart `#Art_Sichern`): Jobs in `Einst\Sicherungen()`, alle Prüfungen in `SichVorpruefen`, dann `SichAlteWeg` (Mikes Entscheidung: älteste zuerst löschen), packen, zurücklesen, umbenennen. Eigene Stände = ZIP-Kommentar mit Job-Id UND Datum im Namen. Eigener ZIP-Schreiber `src/kern/zipschreiben.pbi` (zlib, ZIP64), auch fürs normale Packen, weil `ClosePack` ein volles Laufwerk nicht meldet. Journal: nur Name + Inode, Einträge für abgezogene Laufwerke warten in `JournalAlt` (`dev:ino:seit`, ein halbes Jahr), Nachholen im Thread beim Start, bei Laufwerkswechsel und vor jedem Auftrag; Zwischendateien immer über `JournalWegwerfen` löschen. Brief als A4-Blatt: `BrBlattLegen`, `BrMass` = Punkte je mm, genaue Schriftgröße über `TfSchriftNeu`; Linux rundet Buchstabenbreiten, `TfRundung` misst das und passt die Blattbreite an.
- 1.1.0: Briefliste im Hauptfenster anstelle der Laufwerke (`BrPlatz(…, leisteB, leisteH)`, Überschrift `BrListeK`), der Werkzeuge-Knopf bleibt darunter. „Eigenes Fenster“/„Einrasten“ fest neben ✕ bei Briefen, auch im Taschenrechner-Fenster (`#WzA_EigenesFenster` in beiden Flächen). Auswurf-Symbol in der Seitenleiste (`Ort\Auswerfbar`, `#LSA_Auswerfen`): `OrtAuswerfbare` fragt nur `getfsstat(MNT_NOWAIT)`, nie das Laufwerk; `OrtDarfRaus` schließt die Startplatte und Verstecktes aus. Linux: nur `/media` und `/run/media`, nicht `/mnt`.
- 1.0.0: Ordner vergleichen (`src/kern/vergleich.pbi`, `src/ui/vergleich.pbi`): Thread liest beide Bäume, `VglEinordnen` ordnet ein, `VglErlaubt` sperrt gefährliche Taten, `AbgleichAuftrag` prüft jede Datei direkt vorher noch einmal (`VglNochSo`: Inode, Zeiten samt `ctime`, Größe; Ordner mit Prüfsumme über den Baum). Ersetztes geht über `AuftragErsetzenMitKorb` in den Papierkorb. Kopiermotor allgemein: Eine Antwort gilt nur für die Fassung, die beim Fragen da war (`AuftragNochDa`), überall dort, wo eine Rückfrage offen stehen kann. `SysOrtszeit` rechnet mit der Sommerzeit des jeweiligen Tages.
- 0.9.0: Umwandeln (`src/kern/umwandeln.pbi`, `src/plattform/bildwandel.pbi`, `src/ui/umwandeln.pbi`): Auftragsart `#Art_Umwandeln`, höchstens eine gleichzeitig, läuft neben dem Kopieren. Fehlt ffmpeg, bietet das Fenster die Installation im Terminal an. Behoben: Bei offenem Auftragsfenster wurden Dateien mehrfach bearbeitet (gemeinsamer Lesezeiger der Quellenliste, auch in 0.5.7) – die Anzeige liest jetzt nur `Quelle1`/`QuellenZahl`.
- 1.6.2 (26.12.2026), 3D-Modelle (STL) in der Ansicht:
  - **Aufbau:** `src/kern/stl.pbi` liest und malt ohne Oberfläche (Tiefenspeicher, 32-Bit-Punkte), `src/ui/modell.pbi` (`Dm…`) bedient. Art `#Vor_Modell`; das fertige Bild liegt in `VsBild`, ist aber immer so groß wie die Fläche. Einstellung `ModellInNC`, Schalter `StlAn` für die Threads.
  - **Lesen:** binär, wenn `84 + Anzahl × 50` in die Datei passt; „solid“ am Anfang beweist nichts. Normalen werden immer selbst gerechnet, Dreiecke mit NaN oder über 10⁹ fallen weg, die Textfassung fängt bei jedem „facet“ neu an. Grenzen: 6 Millionen Dreiecke, 500 MB Text.
  - **Malen:** Ecken auf 1/256 Punkt, danach ganze Zahlen mit Füllregel. Die erste Fassung mit Toleranz ließ Innenwände als Sprenkel durchblitzen. `StlKanten` zieht dunkle Linien, `StlGlaetten` mittelt vier Punkte.
  - **Thread:** je Modell höchstens einer. `DmFrisch` vergleicht `DmStand()` mit dem gemalten Stand: in Bewegung grob (bei großen Modellen halbe oder drittel Größe, `DmTeiler`), nach 150 ms Ruhe fein. Der Hauptthread wartet höchstens 40 ms. Geht die Ansicht zu, während gemalt wird, wartet das Modell in `DmAlt()` auf seinen Thread.
  - **Maßstab** kommt aus der Anfangsansicht und bleibt beim Drehen fest, sonst pumpt das Modell. Lange Teile können darum beim Drehen über den Rand ragen.
  - **Rückfall:** unlesbar oder zu groß → nach einem Doppelklick das Programm des Systems, bei der Leertaste steht der Grund da. Drucken ist aus: Unter Linux bekäme `lp` die STL-Datei selbst.
  - **Härtetest:** 1.800 zufällig beschädigte Dateien unter `libgmalloc` gelesen und gemalt, kein Speicherfehler. Kein externer Review.
- 1.6.1 (26.12.2026), HTML und SVG in der Ansicht, Markieren mit Umschalt:
  - **Aufbau:** Regeln für Adressen und Links `src/kern/html.pbi`, Fläche von WebKit `src/plattform/htmlansicht.pbi` (`Hv…`, getrennt von der Internetansicht `Wa…`), Bedienung `src/ui/html.pbi` (`Hs…`). Der Text der Datei ist immer mit geladen: für „Quelltext“ und als Rückfall.
  - **Gesperrt heißt:** Skripte aus und zwei unabhängige Sperren. Mac: `WKContentRuleList`, die nur `file:///`, `data:`, `blob:`, `about:` durchlässt, dazu ein eigener flüchtiger Speicher mit totem Proxy (`127.0.0.1:9`). Linux: Content-Security-Policy und derselbe tote Proxy, dazu der Käfig von WebKitGTK; ohne ihn übernimmt der Browser. Geladen wird erst, wenn die Regel auf dem Mac fertig übersetzt ist.
  - **Freigeben** gilt für die gezeigte Datei (`HsFrei`), wird nie gespeichert und endet mit der nächsten Datei. Fremde Dateien liest ein Skript auch dann nicht.
  - **Links** verlassen die Seite nie selbst: Sie landen in `HvLink`, `HsLink` entscheidet. Netz geht an den Browser, Dateien zeigt NC (auch außerhalb des Ordners: Gezeigt ist nicht ausgeführt), Geräte und Röhren nicht.
  - **Grenze:** Beim Klick auf einen Netz-Link baut WebKit auf dem Mac schon eine Verbindung auf, bevor es fragt. Fremde Rechner sperrt der Proxy (gemessen), nur Adressen des eigenen Rechners umgehen ihn; dort kommt eine leere Verbindung ohne Anfrage an.
  - **Tasten:** Solange gesperrt ist, holt `HsTakt` den Fokus nach einem Klick zurück, damit Leertaste, Esc und Pfeile NC gehören. Freigegeben bleibt er in der Seite (Eingabefelder).
  - **SVG** malt das System als Bild (`BildSvg`: Mac `NSImage`, Linux librsvg über gdk-pixbuf), beim Zoomen neu und scharf. `src/kern/svg.pbi` schätzt vorher den Aufwand: Neun Ebenen `<use>` in 1 KB hielten den Ladethread auf dem Mac ohne Ende fest. An 1459 echten SVG gegengeprüft, keins abgelehnt. Offen: Extreme Filter rechnen unter Linux lange; das läuft außerhalb von `BildMutex` und hält nichts anderes auf.
  - **Markieren:** Der erste Umschalt-Klick nimmt die selbst angewählte Zeile mit (`Liste\Wahl`, `ListeUmschaltKlick`), nicht eine, auf der der Cursor nur von allein steht.
  - **Review (DeepSeek Flash, Code):** fünf Punkte. Übernommen: SVG-Bomben, `file://rechner/…`, verschlüsselte `/` und `..` in Links, Gerätedateien; der doppelte Rückruf war schon gefunden. Verworfen: Links nur im eigenen Ordner (HTML-Hilfen verweisen oft nach oben), eigener Hilfsprozess für SVG. Widerlegt durch Messung: übrig bleibende Prozesse beim schnellen Wechsel.
- 1.6.0 (26.12.2026), Videos, Musik und Bilder in der Ansicht:
  - **Warum nicht die Film-Befehle von PureBasic:** Auf dem Mac kosten sie rund 65 ms bei jedem Start, MP3 und FLAC haben weder Länge noch Springen; unter Linux startet das Programm ohne VLC gar nicht. Darum eigener Baustein mit gleicher Schnittstelle, alles erst beim ersten Film geladen.
  - **Linux:** Jeder Film hat einen Arbeitsthread; der Hauptthread fragt nur ab und wartet nie. Beim Schließen parkt das Widget in einem nie gezeigten Fenster, der Thread beendet playbin, erst danach gibt der Hauptthread es frei (`FpRest`). Eine hängende Netzquelle hält weder Schließen noch Programmende auf.
  - **Falle 1:** `gtksink` ruft GTK über `g_main_context_invoke`. PureBasic besitzt die Hauptschleife nur, während sie läuft; dazwischen übernahm sie ein GStreamer-Thread und griff in GTK ein (5 von 14 Läufen unter Last, einer hing). Abhilfe: Hauptthread behält sie mit `g_main_context_acquire`.
  - **Falle 2:** `decodebin` verschluckt bei rund 3 % der Versuche den Fehler einer kaputten Datei. Darum fängt der Player nach 3 und nach 9 s ohne Fortschritt von vorn an.
  - **Terminal unter Linux (steckte schon in 1.5.0):** libvte lässt sein Mausfenster stehen, wenn der Behälter bleibt. Stand der Zeiger darin, stürzte NC beim Neustart des Terminals oder beim nächsten Befehl ab. `TmSichtWeg` räumt es selbst weg.
  - **Vollbild:** randloses Fenster auf normaler Ebene, damit Dialoge nie dahinter liegen. Dialog, Fehler, Musik und abgezogener Monitor beenden es.
  - **Rückfall:** Nach einem Doppelklick übernimmt das Programm des Systems, wenn der Player die Datei nicht kann (`FiRueckfall`, `StaProgramm`); nach der Leertaste steht nur eine Meldung da.
  - **Reviews (DeepSeek Flash):** Plan: drei Befunde, alle übernommen, nur der eigene Hilfsprozess verworfen. Code: zwei Befunde; Zuordnung des Rückfalls zur Datei übernommen, „zweimal doppelgeklickt startet zweimal“ verworfen (so gewollt). Die beiden Linux-Fallen fand nicht das Review, sondern der Test unter Last.
- 1.5.0 (24.12.2026), ein eingebautes Terminal (`TeOeffnen(befehl, ordner)`; `#False` = außerhalb öffnen):
  - **Ein Befehl bekommt immer eine frische Shell** und ist ihre erste Eingabe. Er wartet, bis die Eingabezeile da ist (Einzelzeichen ohne Echo, `lage()` bzw. `TmLage()`). Fragt die Startdatei der Shell vorher etwas, bekommt nur Getipptes diese Frage. Läuft schon ein Programm: abbrechen, nach draußen oder beenden und neu.
  - **Beenden:** erst HUP, höchstens rund 1 s warten, dann KILL. Vor dem KILL wird geprüft, ob die Gruppe noch zur Sitzung dieses Terminals gehört, sonst könnte eine neu vergebene Nummer ein fremdes Programm treffen. Was HUP bewusst überhört und dessen Shell schon weg ist (`nohup`), läuft weiter, wie in jedem Terminal.
  - **Tasten (Mac):** Der Canvas verschluckt Tottasten und Tab. Darum bekommt nur dieses eine Gadget zur Laufzeit eine eigene Klasse (`keyDown:`, `performKeyEquivalent:`, `copy:`, `paste:`). F1 bis F8 ruhen als Fensterkürzel, solange das Terminal die Tasten hat (`FKuerzel` in `src/ui/tasten.pbi`). Linux: Handler am Fenster gibt sie zuerst an VTE.
  - **Programmname:** aus der Startzeile (`TwProgrammName`), weil Claude als Prozess wie seine Version heißt. `tk_startzeile` liest nie über `argc` hinaus, dahinter liegt die Umgebung.
  - **Einfügen:** Steuerzeichen raus, mehrere Zeilen fragen nach. Mac kennt den Zustand des Programms, Linux geht nach dem Namen (`TwKlammerBekannt`), weil libvte ihn nicht verrät.
  - **Maus:** Rad und einfacher Klick gehen an Programme, die die Maus wollen; Ziehen markiert immer. Der erste Klick holt nur die Tasten her.
  - **Prüfläufe** nutzen `TmProbeAblage` (eigene Zwischenablage) und `TeProbeShell`.
- 1.4.4 (24.12.2026), Rückgängig beim Löschen:
  - **Motor:** `SysInKorb` nennt den Platz im Papierkorb. Mac: `resultingItemURL:`. Linux: GIO sagt ihn nicht, darum sucht `SysKorbOrt` nach Laufwerk und Inode in den drei möglichen Papierkörben (zweiter gleicher Name heißt `Brief.2.tar.gz`). `AuftragKorbMerken` legt `KorbStueck` an (`Ort`, `Kennung`, `Von`), `#Art_AusKorb` holt in umgekehrter Reihenfolge zurück.
  - **Sicherheit:** Zurück kommt nur, was noch dieselbe `KorbKennung` hat (Laufwerk, Inode, Typ, Erstellungszeit, bei Dateien auch Größe und Änderungszeit). Überschrieben wird nie, fehlende Ordner werden nicht neu angelegt; dann bleibt der Eintrag im Papierkorb und die Meldung sagt es. Kann ein Laufwerk nicht „umbenennen, nur wenn frei“ (manche exFAT- und Netzlaufwerke), bleibt wie bei jedem Verschieben eine winzige Lücke zwischen Prüfen und Umbenennen.
  - **Oberfläche:** `RueckSchritte` (`src/ui/kontext.pbi`) merkt bis zu 20 Schritte, Löschen und Verschieben, nur im Speicher. `MeldungZeigen` hat einen dritten Wert für einen Knopf in der Fußzeile (`ListeAufMeldung`, wirkt beim Loslassen).
  - **Cmd+Z auf dem Mac** läuft über „Widerrufen“ im Menü. Früher ging es von der Liste ans Fenster und änderte den Text im Filterfeld. Jetzt beantwortet die Canvas-Klasse `undo:` selbst (`MacWiderrufEinhaengen`); im Brief und in Textfeldern bleibt alles wie gewohnt.
  - **Prüfen:** `tests/test_rueckgaengig.pb` (16, zwei davon mit dem echten Papierkorb), Selbsttest-Schritte 396 bis 401, `maus5` mit Strg+Z und Klick auf den Knopf. Der Selbsttest bleibt im Hintergrund, und dort hat „Widerrufen“ kein Ziel; er löst den Befehl deshalb direkt am Dateifenster aus.
- 1.4.3 (24.12.2026), Tasten, Tippen, KI-Menü, kurzes Datum:
  - **Tasten** (`src/ui/tasten.pbi`): F1 bis F8 sind Menüpunkte. Auf dem Mac gelten Menütasten in jedem Fenster der App, darum prüft `TastenSperre` in der Ereignisschleife: richtiges Fenster, keine Ansicht über den Listen, keine gehaltene Taste (700 ms). Löschen per Taste fragt (`TasteLoeschen`), der Knopf mit der Maus wie bisher nicht. Die Übersicht ist eine Markdown-Datei im Cache-Ordner, gezeigt von der eigenen Ansicht.
  - **Tippen** (`src/kern/tippen.pbi`): Pause 1,2 s. Die Leertaste gehört zum Namen, solange getippt wird, sonst öffnet sie die Ansicht. Cmd/Strg liest `ListeBefehlstaste` auf dem Mac aus dem Ereignis: `#PB_Canvas_Modifiers` meldet, was jetzt gedrückt ist, nicht was beim Tastendruck galt.
  - **KI-Menü** (`src/kern/ki.pbi`): fünf Programme, Muse entfernt. Mitgegeben werden nur Namen, dazu die Bitte, erst zu fragen. Der Text liegt in einer Zwischendatei, die der Befehl selbst löscht (`"$(cat 'f'; rm -f 'f')"`), weil eine frische Shell höchstens 1024 Zeichen je getippter Zeile nimmt. Namen mit Steuerzeichen: dann nur der Ordner.
  - **Datum:** `FmtDatumStufe`, drei Längen; die Liste nimmt die längste, die in die Spalte passt.
  - **Ältere Fehler unter Linux, dabei gefunden:** Nach jedem Dialog waren Pfeiltasten und Entf tot, bis man in die Liste klickte (`DisableWindow` nimmt den Fokus weg; `DialogSchliessen` gibt ihn zurück). Umbenennen wählte den ganzen Namen samt Endung vor.
  - **Prüfen:** Selbsttest-Schritte 386 bis 395 mit echten Tastendrücken, Mausprobe `maus5`.
- 1.4.2 (23.12.2026), Doppelklick, Markdown, Ausführrecht:
  - **Doppelklick:** `DoppelklickOeffnen` (nur bei `Einst\DoppelklickZeigen`, sonst wie früher `Oeffnen`). `StaWas` entscheidet im Thread nach Inhalt, nicht nur nach Endung. Regeln: Ein Skript startet nie, aus einem Archiv startet nie etwas (auch kein Windows-Programm und kein Installer), Programme ohne Ausführrecht melden, wo man es setzt. Enter und „Öffnen“ laufen weiter über `Oeffnen`.
  - **Markdown:** `MdLesen` zerlegt im Vorschau-Thread, `MzSatz`/`MzMalen` setzen und zeichnen selbst (kein HTML, keine Bilder aus dem Netz). Links: nur http, https, mailto, Sprungmarken und Dateien; eine Datei wird immer nur angezeigt. Jedes ausgegebene Zeichen geht durch das Makro `MdAus`, nur dort steht die Puffergrenze.
  - **Ausführrecht:** `sta_recht` (C) öffnet mit `O_NOFOLLOW`, prüft auf normale Datei und sieht danach nach, ob das Laufwerk es behalten hat (FAT meldet Erfolg und tut nichts).
  - **Terminal:** `TerminalMitBefehl` lehnt Befehle mit Steuerzeichen ab. Ein Ordnername darf Strg+C enthalten; im Terminal getippt bricht das den Befehl ab, und der Rest des Namens liefe als neuer Befehl. Betraf bis 1.4.1 auch „Terminal mit Codex/Claude“.
  - **Prüfen ohne Starten:** `PrgProbe` (`SIMPLINC_PB_STARTPROBE`) schreibt jeden Start nur auf; Mausprobe `maus4`.
- 1.4.1 (23.12.2026): **Reiter der Einstellungen in zwei Reihen** (`src/ui/reiter.pbi`, `RlNeu`/`RlEreignis`/`RlSetzen`). Der Systemreiter kann nur eine Reihe und kürzte bei neun Reitern die Namen. Das `PanelGadget` bleibt als Seitenträger, seine Leiste ist ausgeblendet (`setTabViewType: 6`, `gtk_notebook_set_show_tabs`). Reiter nur über `EinstReiterZeigen` wechseln, sonst laufen Leiste und Seite auseinander. Pfeiltasten gehen auch. Ein zehnter Reiter passt noch ins Raster (`#EinstReiterJeReihe` = 5).
- 1.4.0 (23.12.2026), Optimierer Etappe 1 und eigenes Rechtsklick-Menü:
  - **Aufteilung:** `src/kern/aufraeumen.pbi` (`Ar…`, Suchen und Wegräumen), `src/kern/entfernen.pbi` (`En…`, Programme, Pakete, Linux-Papierkorb), `src/ui/optimierer.pbi` (`Op…`, Seite `#G_OpSeite` über den Dateifenstern).
  - **Löschweg:** Einzige Stelle ist `ArWegraeumen`. Erlaubnisliste je Gruppe (`ArErlaubt`), Merkmale aus der Suche direkt davor neu geprüft, bei ganzen Ordnern neu gezählt (`ArUnveraendert`), übergeordneter Ordner muss dem Benutzer gehören (`ArElternGut`). Dann `rename` ohne Überschreiben in `<Einstellungsordner>/aufgeraeumt/SimpliNC aufgeräumt <Zeit>/<alter Pfad>` und als EIN Eintrag in den Papierkorb. „Zurücklegen“ überschreibt nie.
  - **Reste:** Zu einer Einstellungsdatei muss macOS noch etwas anderes unter derselben Kennung angelegt haben (`ArWarProgramm`), sonst war es nur ein Skript. Die erste Fassung hielt sonst u. a. `org.cups.PrintingPrefs` und Handkopien für Reste.
  - **Pakete (Linux):** Probelauf beim Anzeigen, vor dem Kennwort und noch einmal danach (`EnAptSkript`, Ende-Code 9 = Liste hat sich geändert). `journalctl` ohne `--rotate`, damit nur Angezeigtes geht.
  - **Tempo:** Entwickler-Ordner (im Versuch 640.000 Dateien) zählt ein zweiter Durchgang still nach (`#Op_Zaehlen`); jede Aktion hält ihn an. Suche bis zur Anzeige 20 s → 0,16 s.
  - **Rechtsklick-Menü:** `src/kern/menueordnung.pbi`, `Einst\KontextFolge()`/`KontextAus()`, neue Einträge späterer Versionen erscheinen an ihrem gewohnten Platz.
  - **Review `deepseek-flash`:** Plan 3 Befunde übernommen; Code 5 Befunde: übernommen sind geänderter Papierkorb-Inhalt, geänderte ganze Ordner, fremde Elternordner, Paketliste nach dem Kennwort, `--rotate`, Mega-Ordner. Nicht übernommen: angefangene Paket-Downloads mitzählen (der Ordner ist für normale Benutzer nicht lesbar; es sind Bruchstücke von Downloads).
- 1.3.2 (23.12.2026):
  - **Leck behoben:** Nach einer Sicherung blieb `SichDaten\E()` (eine Zeile je Datei) am Auftrag hängen, solange er in der Anzeige stand; bei 837.000 Einträgen über 260 MB. `SicherAuftrag` gibt die Liste jetzt am Ende frei, `SichBaum` sammelt über der Grenze nicht mehr, sondern zählt nur noch.
  - **Klick daneben** schickt das Auftragsfenster in den Hintergrund (`AuftraegeDaneben`, aus jedem Gadget-Ereignis anderer Fenster; auf dem Mac zusätzlich beim Aktivieren über `MacKlickNeben`, weil Titelleiste und Internetseite keinen Klick melden). Ausnahmen: gerade erst geöffnet (400 ms), wegen Problemen von selbst geöffnet (`AuftragBleibt`). Pille und Knopf „Aufträge“ schalten um (`AuftraegeUmschalten`).
  - **Trennstriche** zwischen den Gruppen der Werkzeugleiste (`WzTrenner`).
- 1.3.1 (23.12.2026), Feinschliff nach Mikes Probe:
  - **Keine angeschnittene Zeile:** Steht die Seitenleiste (`*b\Oben = 0`) oder eine Dateiliste (`*l\Versatz = 0`, `ListeGanzeZeilen`) auf einer ganzen Zeile, bleibt unten der Rest leer. Er gehört zu keinem Eintrag (`Leiste\Grenze`, `ListeZeileBei` liefert dort mindestens `Anzahl`). Beim weichen Rollen dazwischen werden Zeilen wie bisher angeschnitten. Reicht die Seitenleiste nicht, steht rechts ein schmaler Balken.
  - **Bild verschieben** (`ListeZeichnen(…, #True)`): Auf ganzen Zeilen wandert der leere Rest nicht mit (`y2`); beim Wechsel zwischen ganz und angeschnitten wird voll gezeichnet.
  - **Einrasten:** Zeitgeber 15 wartet nach dem Ziehen am Fensterrand auf das Loslassen (`RastTakt`), dann setzt `FensterEinrasten` die Höhe auf die nächste Kante (`AnoEinrasten`, `LeistePassHoehe`). Die nicht gezogene Kante bleibt stehen. Nicht bei Maximieren, Kacheln, seitlichem Ziehen oder bildschirmhohem Fenster. Nur macOS: Unter Linux zieht der Fensterverwalter, das Programm erfährt das Loslassen nicht.
  - **Filterfeld:** randloses `#G_Filter` im gezeichneten Rahmen `#G_FilterRahmen` (Lupe, ✕, farbiger Rand beim Tippen oder bei gefilterter Liste). `Einst\FilterFeld` blendet es aus; der Platz geht an die Seitenleiste, ein laufender Filter wird dabei geleert.
  - **Aktionen in der Werkzeugleiste** („Neuer Job …“, „Hinzufügen …“, „Seiten einstellen …“) sind umrandete Knöpfe (`WzKnopfZeile`), damit man sie nicht für Einträge hält.
- 1.3.0 (23.12.2026), Internet-Schnellwahl:
  - **Aufteilung:** `src/kern/webseiten.pbi` (Adressen, `Se…`), `src/plattform/webansicht.pbi` (genau eine Ansicht, `Wa…`), `src/ui/internet.pbi` (Kopfleiste, Fläche, Fensterwechsel, `In…`). `InArt` 0 zu, 1 über den Dateifenstern, 2 eigenes Fenster. Zeitgeber 14 (250 ms) läuft nur bei offener Seite.
  - **WebKit wird erst beim ersten Öffnen geladen** (`OpenLibrary`), nicht fest eingebunden: kein Aufschlag beim Start, und unter Linux startet das Programm ohne das Paket.
  - **Sperren:** nur `http`/`https`, keine Downloads, kein Hochladen (auch nicht per Ziehen), keine Kamera, kein Mikrofon, kein `alert()`, kein Druckdialog. Unter Linux ohne Abschottung durch bubblewrap wird die Seite gar nicht geöffnet.
  - **`VerdecktSperre(m)`** ist eine Positivliste: Verdeckt eine Seite oder ein Brief die Dateifenster, wirken nur die dort genannten Menüpunkte. **Neue Menüpunkte sind dann erst einmal gesperrt** und müssen eingetragen werden, wenn sie nicht auf die Dateilisten wirken. Vorher ging „Umwandeln“ bei offenem Brief auf die unsichtbare Auswahl.
  - **Zu heißt zu (Mike):** `WaWeg` schließt die Ansicht ausdrücklich (`_close`), sichert die Cookies auf die Platte und merkt sich Prozessgruppe und Speicher. Eine Sekunde später beendet `WaRest` (über `InTakt`, `InRestAb`) Grafik- und Netzwerk-Prozess, die WebKit sonst stehen lässt. Nach „Cookies löschen“ läuft dasselbe nach 3 s (`InNachDialog`). `WaRest` nie direkt vor dem Löschen rufen: Dann stirbt der Prozess, der löschen soll. Frühere Seiten hält WebKit nicht im Speicher (`_setUsesPageCache`/`enable_page_cache` aus). Die Aufrufe mit Unterstrich sind nicht öffentlich dokumentiert, darum jeder nur nach `WaKann`.
  - **Cookie-Hinweise annehmen** (`src/plattform/cookies.js`, `Einst\InternetCookies`, ab Werk aus): Skript in jedem Rahmen, in eigener Welt. Bekannte Dienste über feste Kennungen, sonst Knöpfe mit genau passendem Text in einem Fenster, das von Cookies handelt. Nie Abo, Kauf, Anmeldung oder Formulare mit Mail/Kennwort. Testseiten dazu in `tests/web_server.py` (`/hinweis1` bis `3`, `/vertrag`).
  - **Umhängen:** erst die neue Fläche, dann `WaUmhaengen`, dann die alte freigeben; deshalb ist `InFlaeche` eine Nummer aus `#PB_Any` und keine feste.
  - **macOS:** `NSAllowsArbitraryLoadsInWebContent` in `simplinc_pb.info.plist`, sonst lehnt das System `http`-Seiten im Programmpaket ab (Fehler -1022). Cookies liegen beim System, Proben laufen mit `WaFluechtig`.
- 1.2.3 (23.12.2026):
  - **Sicherungsjobs:** Ein Klick öffnet das Menü des Jobs (Mike: ein versehentlicher Klick startete, Ändern und Entfernen fand niemand), „⋯“ macht es sichtbar. Beim Darüberfahren stehen die vorhandenen Stände da (`SichUebersicht`, im Thread gelesen).
  - **Mehrere Ordner je Job** (`SicherJob\Weitere()`): je Ordner ein eigener Auftrag, eigene Id, eigenes ZIP, eigene drei Stände. Packen und Löschen sind unverändert. `SichTeile` vergibt die Namen, `SiLaufEnde` meldet einmal für alle; fehlt einer, steht im Hinweis „! … nur 1 von 2“. Nimmt man einen Ordner heraus, bleiben seine Sicherungen liegen. Ältere Versionen lesen nur den ersten Ordner.
  - **Feste Unterschrift:** `signatur_einrichten.sh` legt einmalig ein Zertifikat in einem eigenen Schlüsselbund an, `build.sh` benutzt es. Am Vertrauen des Systems ändert sich nichts.
  - **Oberfläche:** Knopf „Werkzeuge“ farbig mit Symbol; Einstellungen rollen auf Bildschirmen unter etwa 800 Punkten Höhe (`SIMPLINC_PB_PROBE_PLATZ` stellt das nach).
- 1.2.2 (23.12.2026):
  - **Symbol-Vorrat:** Programmsymbole liegen als fertige Pixel in `verzeichnisse.db` (Tabelle `symbole`, Schlüssel mit Größe und Pfad, Marke aus `SysBuendelMarke`). `DsAusVorrat` liefert sofort, der Thread prüft danach, ob das Programm neuer ist. `SymboleVorladen` holt nach dem Zeichnen auch die Programme weiter unten.
  - **Größen:** Programme werden mitgezählt, alle Größen auf Platte gemerkt (Tabelle `groessen`), Programme gelten 7 Tage bei gleicher Marke. Solange gezählt wird, ist die Spalte leer.
  - **Hinweis „✓ Name gesichert“** (`src/ui/sicherhinweis.pbi`, `Einst\SicherHinweis`): bleibt bis zum Klick, auch nach Neustart. Mac: Titelleiste links neben der Ampel; dort zählt macOS die Teile von rechts nach links. Linux: Zeile in der Seitenleiste.
  - **Werkzeugleiste:** Gruppen klappen (`Einst\WerkzeugeZu`, Bits), eingebaute Werkzeuge per Rechtsklick ausblenden (`Einst\WerkzeugeAus`), eigene Farbe aus dem Akzent des Schemas (`ThemaWerkzeuge`, Kontrast der Titel mindestens 6 oder volle Textfarbe).
  - **Einstellungen:** Überschriften groß und fett über der Kachel (`EinstGruppe`). „Zugriff auf Ordner“ (Mac): Freigaben ansehen und per `tccutil` zurücksetzen, immer nur für die eigene Kennung.
  - **Abbrechen:** „Wird abgebrochen …“ steht sofort da, der Knopf verschwindet, danach geht das Auftragsfenster von selbst zu (`AuftraegeFensterNachAbbruch`). Eigener Text für Sicherungen.
  - **Linux:** Rechtsklick-Menüs gehen erst beim Loslassen auf (`#MenueKlick`). Zwischenspeicher wartet nicht mehr nach jedem Eintrag auf die Platte.
- 1.2.1 (Durchsicht „Fehler, Ablauf, Oberfläche“, 22.12.2026):
  - **Motor:** Sofort-Kopie mit `clonefile` auf demselben APFS-Laufwerk; „Geschützte“ Dateien und Löschsperren (ACL) werden kopiert, der Schutz kommt erst nach dem Umbenennen dazu (`SysSchutzLoesen`/`SysSchutzNachziehen`). Auspacken setzt Rechte, Zeit und Hardlinks richtig (`src/kern/archivinfo.pbi` fragt die eingebaute libarchive direkt). `AuftragOhneKlon` erzwingt in Tests den Block-Weg.
  - **Nichts mehr verschweigen:** unlesbare Ordner beim Packen und Kopieren, nicht gespeicherte Einstellungen, misslungenes Journal, unvollständige Sicherung und abgelehnte Druckaufträge (Linux) werden gemeldet. Meldungen aus dem Hintergrund warten auf einen offenen Dialog (`MeldeDialog`).
  - **Falsches Ziel ausgeschlossen:** Solange ein neuer Ordner lädt, gehören die gezeigten Zeilen zum alten (`ListenPfad`, `ListeOrdner`). Vor Papierkorb, Kopieren und Verschieben fragt `KorbErlaubt`, wenn markierte Einträge gerade nicht zu sehen sind. Der Abgleich prüft vor jedem Schritt, ob beide Wurzelordner noch dieselben sind.
  - **Bedienung:** Nach dem Löschen steht der Cursor auf dem nächsten Eintrag (`ListeCursorRetten`), Doppelklick auf den Rollbalken öffnet nichts mehr, Dialogknöpfe sind so breit wie ihre Aufschrift, Mindestfenster 560 × 460, Hex- und Listenvorschau rollt seitwärts.
- 0.8.0: Briefe (`src/kern/brief.pbi`, `src/plattform/briefsatz.pbi`, `src/plattform/textfeld.pbi`, `src/ui/briefe.pbi`): TXT plus versteckte Formatdatei, Satz nach DIN 5008 Form B, PDF und Drucken aus demselben Satz.
- 0.7.0: Werkzeugleiste (`src/ui/werkzeuge.pbi`): `WzHaupt\Modus` 0 aus / 1 Liste / 2 Rechner, liegt als eigene Canvas über der Seitenleiste; `WzMalen` zeichnet auch das eigene Rechnerfenster (`#Fenster_Rechner`), der Rechenstand ist gemeinsam (`src/kern/rechner.pbi`). Eigene Programme: Listenlogik `src/kern/verknuepfung.pbi`, finden/starten/Symbol `src/plattform/programme.pbi`; ob es sie noch gibt, prüft ein Thread. Ampel für Prozessor und Speicher: messen `src/plattform/last.pbi`, zeigen `src/ui/lastanzeige.pbi`, ab Werk aus. Die Titelleisten-Funktionen in `mac.pbi` kennen jetzt zwei Teile (`MacPille`, `MacLast`), die Pille hat Vorrang. `SIMPLINC_PB_STARTPROBE` = Datei: Prüfskripte schreiben Starts nur auf.
- 0.6.0: Eigene Suche (`src/kern/suche.pbi`, `src/ui/suche.pbi`): Cmd/Strg+F, Menü, Knopf „Suchen“; je Suche ein Thread, Treffer alle 250 ms abgeholt, höchstens 20.000. `Seite\Suche` <> "" heißt Trefferliste, `Seite\Pfad` bleibt der Startordner, jeder Treffer trägt `VollPfad` und `Ort`. Nach Aufträgen wird nicht neu gesucht, nur Verschwundenes entfernt. Packen lehnt gleich heißende Einträge aus verschiedenen Ordnern ab. Abschaltbar (Leistung).
- 0.5.7: Seitenleiste: Gruppen klappen, Orte ausblenden (Rechtsklick), Orte und Favoriten mit der Maus umsortieren, automatische Breite; Knopfgröße „Automatisch“; Einstellungsseite „Leistung“; Info zählt große Ordner im Hintergrund fertig. Linux: Ziehen im eigenen Programm verschiebt jetzt wie auf dem Mac (bis 0.5.6 wurde kopiert), Rollen am Rand lag um die Menüzeile daneben.
- 0.5.6: Einstellung „Anordnung“ (automatisch / immer nebeneinander / immer untereinander, `AutoAnordnung` 1/0/2). Automatik stapelt im Querformat erst unter etwa 950 statt 1390 Punkten, auf Hochkant-Monitoren wie bisher.
- 0.5.5: Erste Linux-Fassung (Zorin OS 18.2). Behoben: ZIP mit Umlauten (Fehler im PureBasic-Packer), sichere Dateikennung auf ext4 (`sp_kennung`), Menüleiste/Eingabefelder im dunklen Schema, abgeschnittene Knopfreihe, Filter-Vorschlag. `linux_installieren.sh` übersetzt und legt Starter mit Icon an.
- 0.5.4: Auf dem Hochkant-Monitor reagierten die gezeichneten Knöpfe nicht (seit 0.4.24) und Fensterlagen lagen 700 Punkte daneben. PureBasic rechnet y nach dem Monitor mit dem Fokus um. Lagen nur noch über `MacFensterY`/`MacFensterSetzen`; `tests/fensterlage_pruefen.sh` verbietet die alten Aufrufe. **Tests im Hintergrund zeigen solche Fehler nicht**, die App muss dafür vorn sein.
- 0.5.3: Dialoge liegen immer ganz auf dem Monitor des Hauptfensters; Schnellfilter mit Verlauf, grauem Vorschlag und „beim Verlassen zurücksetzen“; Fehlerprotokoll; Meldungen in der Fußzeile des aktiven Fensters; Cursor auf der ersten angekommenen Datei; Tooltip für gekürzte Namen; Liste rollt beim Umschalt+Ziehen am Rand mit; Laufwerke und Orte werden im Hintergrund gelesen.
- 0.5.2: Start etwa doppelt so schnell (`MacAufbau` in `mac.pbi`): Bis das Fenster zu sehen ist, werden keine Anfragen von Hilfsprogrammen mit Bedienungshilfen-Zugriff bearbeitet.
- 0.5.1: Vorschau mit Zoom-Knöpfen (−, +, Einpassen, Breite), Spreizen auf dem Trackpad, Cmd + Mausrad, seitlichem Rollen; Knopf „Eigenes Fenster“ / „Ins Hauptfenster“.
- 0.5.0: Linux vorbereitet (`posix_linux.pbi`, `linux.pbi`). Dort **noch nie übersetzt**, nur die PureBasic-Syntax auf dem Mac geprüft.

**Frühere Stände (Stand 0.4.0):**
**Geprüft und läuft:** alle oben genannten Tests und der Selbsttest; Bildschirmfotos aller Ansichten und Dialoge;
echte Klicks (Cursor, Umschalt-Markieren, Doppelklick, Umschalt+Ziehen-Markieren, Start eines Drags).

**Wie im Original umgesetzt:**
- Konfliktdialog mit Original-Texten: Standard „Überspringen“, „Zusammenführen“ bei Ordnern.
- Fehler-Rückfrage mit Wiederholen, Überspringen und Auftrag abbrechen.
- Anderes Laufwerk = kopieren.
- Packen und Auspacken in die andere Seite.
- Kontextmenü komplett: Verschieben nach und Kopieren nach, Neuer Ordner mit Auswahl, Rückgängig, Nur „X“,
  Terminal mit KI-Programmen, Symlink, Paketinhalt, Sortieren.
- App-Bündel; Art, Größe und Datum wie im Original.
- Automatisches Aktualisieren und „Ordner weg“.
- Der erste Klick wirkt.
- Ablegen auf Ordnerzeilen und „..“.
- Einstellungsdialog mit 5 Reitern; alle Darstellungs-Einstellungen wirken.
- Übernahme aller SimpliNC-Einstellungen.

**Gebaut, nicht von Mike erprobt:** Ablegen bei Drag&Drop (intern, vom Finder, auf die Seitenleiste), Spalten und
Teiler ziehen, Dialoge per Hand, RAR (braucht 7zz), Agenten-Terminal, Datenschutzabfragen, Einstellungsdialog per
Hand, „Anwendung auswählen …“.

## Offene Punkte – vollständig, nach Wichtigkeit
**Linux:** Alltagsprobe mit echter Maus (Ziehen, Dialoge, mehrere Monitore) und Drucken stehen aus.

Die Tabelle in `FUNKTIONSLISTE.md` Abschnitt 11 stammt von **0.3.0**. Viele Zeilen sind inzwischen erledigt (siehe
oben). **Erste Aufgabe der nächsten Instanz:** den Abgleich für 0.4.0 neu machen (Helfer mit derselben Vorgabe,
Abschnitt 11 aktualisieren). Bekannt offen sind:

**Priorität 1 – merkt Mike sofort:**
1. **Mike-Abnahme**, vor allem Drag&Drop (Zielrahmen, federnde Ordner), Archive, Git-Menü, Spalten und Dialoge.

**Priorität 2 – sichtbarer Unterschied im Alltag:**
- ~~Statuszeile (F-06) statt Meldung im Titel~~ in 0.5.3 bewusst in der Fußzeile des aktiven Fensters statt als eigene
  Zeile (nichts springt). Offen: restliche Statusmeldungen des Originals, Rückgängig-Meldungen (H-10).
- **Seitenleiste:**
  - Autobreite 100–420 px (F-110, F-111, S-20, S-21)
  - Orte umsortieren per Ziehen (F-04)
  - ~~Orte im Hintergrund (S-06, S-07, K-97)~~ 0.5.3: eigener Thread ohne Zeitlimit; hängt er, bleibt die letzte Liste stehen
- **Filter:**
  - ~~Verlauf mit grauem Vorschlag, Return, Esc, Modus „leave“ (F-106, F-108, S-27 bis S-29, P-77)~~ 0.5.3
  - klickbarer Hinweis „Filter „x“ · n von m ✕“ (P-62)
- **Stern- bzw. Orte-Menü wie Original** (M-28, M-29, S-19): alle Orte, Cloud, Laufwerke, Favoriten,
  „★ Lesezeichen entfernen“.
- **Auftragsfenster wie Original** (F-34, F-35): ~~Zeilen mit Balken, „Aktuell:“, Tempo, Abbrechen je Zeile,
  „Erledigte ausblenden“, „Keine Aufträge“~~ in 0.4.8/0.4.9 umgesetzt: Aufträge laufen standardmäßig immer im Hintergrund mit klickbarer Fortschritts-Pille rechts in der Fenstertitelleiste (`NSTitlebarAccessoryViewController`); Klick öffnet/schließt das nichtmodale Auftrags- & Warteschlangenfenster („Im Hintergrund“ schließt zurück in die Titelleiste). Dazu noch offen:
  - Stopp nur für Kopieren und Verschieben (F-65)
  - Texte von Abbruch und Kurzfassung (F-66, F-66a)
  - Konfliktdialog nicht modal (D-05)
  - Papierkorb-Rückfrage je Datei mit „Papierkorb erneut versuchen“ (K-20)
- **Info-Dialog wie Original** (D-11, A-20, A-02, D-12): Format, erste Markierung, Ordnergröße im Info-Dialog im Hintergrund statt 2-s-Grenze.
- **Editor-Knopf ohne Datei:** ungespeicherter neuer Text statt einer angelegten Datei; Editor-Wahl beim Knopf (A-03, K-88).
- **Liste:**
  - ~~Tooltip für abgeschnittene Namen (P-45), Auto-Scroll beim Umschalt-Ziehen (P-48)~~ 0.5.3
  - ~~Schrumpf-Automatik der Spalten bis 44 px (P-25)~~ erledigt in 0.4.5, mit bewusster Abweichung: Der Name
    behält die halbe Listenbreite (höchstens 140), im Original schrumpft er bis 56. Mike kann „wie Original“ verlangen:
    dann `#Ano_NameSoll` in `src/kern/anordnung.pbi` auf 56 setzen und die Tests anpassen.
  - Zählertext wie Original (P-73)
  - Zeilenhöhe +7, mindestens 26 (P-43)
  - ~~Cursor nach einem Auftrag auf die erste angekommene Datei (H-13, K-42)~~ 0.5.3
  - Spalten-Formel für paarweises Ziehen gegen das Original prüfen (P-21)
- **Mittelsteg:** Knopfgrößen wie im Original (F-30b), Trennlinien (F-30a), Fenster-Mindestbreite 320 (F-22).
- Ausnahmen beim Seitenwechsel (F-80).

**Priorität 3:** etwa 155 kleinere Punkte (Optik, seltene Optionen) in `FUNKTIONSLISTE.md` Abschnitt 11, darunter:
- ~~**dynamische Fensterhöhen** (Entwickler-Einstellung, `auto_fit_panel_heights`)~~ erledigt in 0.4.6 (`AnoHoehenPassen` nach F-29, `StapelhoehenNachziehen`)
- ~~Fehlerprotokoll (`error_logging`, 5 Tage)~~ 0.5.3

**Bekannte Eigenheiten:**
- Archive im Archiv erst herauskopieren; `.tar.xz` und RAR lassen sich nicht wie ein Ordner öffnen.
- Links in Archiven werden angezeigt, beim Auspacken aber nicht angelegt (Schutz vor Links, die aus dem Zielordner hinausführen); der Auftrag meldet sie.
- RAR wird mit 7zz in einen neuen Unterordner ausgepackt, weil 7zz sonst überschreiben würde.
- Meldungen erscheinen 4–5 s in der Fußzeile des aktiven Fensters; ohne Fußzeile im Fenstertitel.
- Ruckel-/Streifenprüfung nur per **Video** (`screencapture -v`, Einzelbilder mit ffmpeg, helle Spalten zählen). Einzelfotos frischen die Anzeige vorher auf und zeigen den Fehler nicht.

## Sackgassen und Erkenntnisse (Einzelheiten im Wiki PROBLEME.md)
- `RunProgram`: Ein `"` im Dateinamen zerlegt den Parameter. Pfade immer über `PfadArg()` (`src/kern/pfade.pbi`) geben.
- Journal: Austragen wird nur gemerkt, geschrieben wird beim nächsten Eintragen und am Auftragsende (`JournalAbschliessen`).
  Das ist Absicht (Tempo) und sicher, siehe Kommentar an `JournalAustragen`.
- Neuladen desselben Ordners läuft still (`LaedtStill`), ohne Cache-Schnappschuss. Wer eine Zeile ins Bild holen will,
  ruft `Gehe(s, pfad, name)`; das automatische Aktualisieren ruft mit `zeigen = #False`.
- DeepSeek-Befunde vom 20.12.2026, die bewusst **nicht** umgesetzt sind:
  - Ersatzweg ohne `RENAME_EXCL` (Netzlaufwerke) bleibt „prüfen, dann umbenennen“. Ein Weg über `link()` wäre dort meist
    auch nicht verfügbar und nicht testbar.
  - Löschen über `openat`/`unlinkat`: nur die billige Nachprüfung „noch derselbe Ordner“ ist eingebaut.
  - `fsync` des Zielordners vor dem Löschen der Quelle.
- Nach `DragStart` liefert macOS keine MouseMove mehr. Darum DragStart per `BindGadgetEvent` binden und intern selbst
  verfolgen (`ListeVerfolgen`, `GriffVerfolgen`).
- Künstliche CGEvent-Drags erzeugen kein `GadgetDrop`; das ist auch im Minimalprogramm so.
- Ein zweiter `ExaminePack`-Durchlauf bricht bei ZIP-Link-Einträgen ab (PureBasic-Fehler). Deshalb wird für jeden
  Durchlauf `OpenPack` neu aufgerufen.
- `open()` ist variadisch und braucht deshalb eine C-Hülle. ImportC-Namen brauchen einen Unterstrich davor.
- lstat liefert UTC, PureBasic rechnet in Ortszeit → `SysOrtszeit`.
- Dateinamen liegen als NFD vor → Filter vergleicht in NFC.
- Die Reihenfolge, in der Argumente ausgewertet werden, ist nicht festgelegt.
- Modale Dialoge müssen Hintergrund-Ereignisse weiterreichen.

## Offene Fragen an Mike
- Wie ist die Abnahme von 0.4.0 ausgefallen, vor allem Drag&Drop und Spalten?
- Soll RAR wie im Original direkt in die andere Seite gehen? Das ginge nur über Auspacken in einen Zwischenordner
  mit anschließendem sicheren Verschieben.
- Wann kommt die App ins Dock, und wann wandert SimpliNC (Python) ins Archiv? Geplant ist das nach zwei Wochen
  Parallelbetrieb.

## Wissen sichern (Mike: „Erkenntnisse und Lösungen gehören ins Wiki“)
- Gelöster Fehler → `~/Projects/Wissen/programmieren/purebasic/PROBLEME.md`.
- Neue Falle → `FALLSTRICKE.md`.
- Wiederverwendbarer, getesteter Baustein → `bausteine/` mit Verweis hierher.
- Danach `wissen-sichern` aufrufen (sonst sichert ein Hintergrunddienst alle 2 h automatisch nach GitHub
  `mikewanne/Wissen`, privat).

## Verlauf
- 24.12.2026 · Claude (Opus) + DeepSeek Flash (15 Tests, Review) · 1.4.4 · Rückgängig beim Löschen: Cmd+Z / Strg+Z, Knopf in der Fußzeile, bis zu 20 Schritte.
- 24.12.2026 · Claude (Opus) + DeepSeek Flash (19 Tests) · 1.4.3 · Tasten F1 bis F8, Tippen springt zur Datei, KI-Menü mit fünf Programmen, kurzes Datum; Fokus nach Dialogen unter Linux behoben.
- 23.12.2026 · Claude (Opus) + DeepSeek Flash (26 Tests, Review) · 1.4.2 · Doppelklick zeigt Dateien, Markdown formatiert mit Links, Ausführrecht und „Im Terminal ausführen“.
- 23.12.2026 · Claude (Opus) · 1.4.1 · Reiter der Einstellungen in zwei Reihen, kein Name mehr abgeschnitten.
- 23.12.2026 · Claude (Opus) + DeepSeek Flash (32 Tests, 2 Reviews) · 1.4.0 · Optimierer: Aufräumen und Deinstallieren; Rechtsklick-Menü selbst zusammenstellen.
- 23.12.2026 · Claude (Opus) · 1.3.2 · Speicherleck nach Sicherungen, Klick daneben schließt das Auftragsfenster, Trennstriche in der Werkzeugleiste.
- 23.12.2026 · Claude (Opus) · 1.3.1 · Keine angeschnittenen Zeilen, Fensterhöhe rastet ein, neues Filterfeld (ausblendbar), Aktionen der Werkzeugleiste als Knöpfe.
- 23.12.2026 · Claude (Opus) + DeepSeek Flash (14 Tests, Review) · 1.3.0 · Internet-Schnellwahl mit drei Seiten, Reiter „Internet“, Dateiaktionen gesperrt, solange etwas die Listen verdeckt.
- 23.12.2026 · Claude (Opus) + DeepSeek Flash (12 Tests, Review) · 1.2.3 · Job-Menü „⋯“, mehrere Ordner je Job, feste Unterschrift, Knopf „Werkzeuge“ sichtbar, Einstellungen rollen auf niedrigen Bildschirmen.
- 23.12.2026 · Claude (Opus) + DeepSeek Flash (12 Tests) · 1.2.2 · Symbol-Vorrat, Programmgrößen, Hinweis „gesichert“, Werkzeugleiste klappbar und farbig, Ordnerfreigaben, sichtbares Abbrechen, Linux-Menüs. Auf Zorin gebaut, geprüft und installiert.
- 22.12.2026 · Claude (Opus) + DeepSeek Flash (Tests, Lesearbeit) · 1.2.1 · Durchsicht der ganzen App: Fehler, Ablauf, Oberfläche, Tempo. Einzelheiten unter „Stand“. Am 23.12. auf Zorin gebaut, geprüft und installiert.
- 22.12.2026 · Claude · 0.4.24–0.5.0 · Eigene Knöpfe und Symbole, Archive als Ordner, Zielanzeige beim Ziehen, Git-Stand und Ordnergrößen, Linux-Vorbereitung (ungetestet). Einzelheiten unter „Stand“.
- 22.12.2026 · Claude (Opus) + Sonnet (Tests) · 0.4.17 · Weiches Scrollen, Systemschrift, ruhigere Liste, volle Breite auf dem Hochkant-Monitor, Tempo (Filter, Cache im Hintergrund, statfs, Abgleich-Pause). Einzelheiten: `HANDOFF.md`.
- 22.12.2026 · Claude (Opus) · 0.4.18 · Drei Fenster untereinander wirklich nutzbar (oben, Mitte, unten), Ein-Fenster-Modus, Zielfenster bei Kopieren/Verschieben/Packen/Auspacken wählbar.
- 22.12.2026 · Claude (Opus) · 0.4.19 · Fenster besser unterscheidbar (Rahmen, Nummer + Pfad, Griffbalken), gezogene Höhe gilt bis zum Ordnerwechsel, Einstellungen in sechs Reitern neu geordnet.
- 22.12.2026 · Claude (Opus) + Sonnet (kern/vorschau.pbi, Tests) · 0.4.20 · Eigene Dateivorschau (Leertaste/F3), Ort „Wurzelverzeichnis“.
- 22.12.2026 · Claude (Opus) · 0.4.21 · Vorschau an der Stelle eines Dateifensters (Standard) oder als eigenes Fenster, dazu Öffnen (Cmd+O), Kopie speichern (Cmd+S), Drucken (Cmd+P).
- 22.12.2026 · Claude (Opus) · 0.4.22 · Vorschau überdeckt standardmäßig alle Dateifenster samt Knopfleisten (Mike: im einzelnen Fenster zu klein); die beiden anderen Arten bleiben wählbar.
- 22.12.2026 · Claude (Opus) · 0.4.23 · Dateifenster deutlich voneinander abgehoben (Karten, kräftige Kopfzeile, 12 statt 7 Punkte Abstand), abschaltbar unter Einstellungen → Aussehen → Barrierefreiheit.
- 22.12.2026 · Gemini (Antigravity) · 0.4.16 · Paket 3 (Smarte Seitenleiste + Server-Integration): (1) Live-Laufwerk-Erkennung alle 2 s (`OrtLaufwerkeSignatur` auf `/Volumes` bzw. `/proc/mounts` ohne Inhalte zu lesen — USB, DMG und Finder-gemountete SMB/NAS-Freigaben erscheinen/verschwinden automatisch), (2) Rechtsklick-Menü in der Seitenleiste (`#M_LeisteKontext`: im aktiven/anderen Fenster öffnen, im Finder zeigen, externes Laufwerk im Hintergrund-Thread sicher auswerfen inkl. vorherigem Wechsel ins Home bei offenem Volume, Favorit umbenennen/entfernen/merken, Laufwerke aktualisieren, „Mit Server verbinden …“ über `DialogEingabe` + `open smb://…`), (3) alle Cloud-Ordner aus `~/Library/CloudStorage/*` mit sauberen Namen (`OrtCloudName`: Google Drive, OneDrive, Dropbox, Nextcloud, pCloud, Box), (4) ziehbarer Seitenleisten-Trenner (`#G_LeisteGriff`, 120–420 px, flüssig per 10-ms-Takt + `CATransaction`, gespeichert), Hover-Highlight & Ellipsis-Kürzung in der Seitenleiste. `test_orte.pb` (6/6) + GUI-Selbsttest grün; App 0.4.16 gebaut und gestartet
- 21.12.2026 · Gemini (Antigravity) · 0.4.15 · Mikes Screenshots: Im schmalen Hochformat-Fenster rutschten rechts im Mittelsteg `⚙` (Einstellungen) und `↔` (Ansicht) aus dem Fenster, weil `MitteKnoepfe()` feste 546 px Breite brauchte. Jetzt schrumpfen bei engem Platz zuerst die Lücken und dann proportional die Knopfbreite/-höhe (`ClampI(..., 24, ...)`), sodass alle 10 Knöpfe auch bei schmalen/niedrigen Fenstern immer komplett sichtbar bleiben. GUI-Selbsttest grün; App 0.4.15 gebaut und gestartet
- 21.12.2026 · Gemini (Antigravity) · 0.4.14 · Paket 1 + 2 der Roadmap umgesetzt: (1) Kompakte Ansicht mit proportional kleineren Icons (11×9 pt statt 14×11 pt), (2) Fußzeile mit Markierungs-Größensumme (`Korb.q()` mit Byte-Summe + Erhalt beim Umbenennen) und farbigem Speicher-Füllbalken (`LFreiBelegt`: Akzent / >85 % Bernsteingelb / >95 % Rot), (3) System-Hell/Dunkel wechselt bei Thema „System“ automatisch live mit, (4) Einstellungsdialog lädt die ~182 Systemschriften erst bei Bedarf (wenn „Systemschrift verwenden“ abgehakt wird), (5) Klickbare Pfad-Brotkrumen (`~ › Projects › SimpliNcPB › src` mit Hover-Highlight, Direkt-Sprung per Klick, automatischer `…`-Kürzung bei tiefen Pfaden), direkte Pfadeingabe per Klick rechts oder `Cmd+L`/`Ctrl+L` (`#G_PfadEingabe` mit `~`-Expansion) sowie Rechtsklick-Menü auf die Pfadzeile („Pfad kopieren“ / „Pfad eingeben …“). `dialog_probe.pb` (43/43) + GUI-Selbsttest grün; App 0.4.14 gebaut und gestartet
- 21.12.2026 · Gemini (Antigravity) · 0.4.13 · Mikes Wunsch zu den Einstellungen: Live-Vorschau für alle Einstellungsänderungen (`EinstLiveHandler` / `EinstLiveAnwenden`) — Farbschema, Schrift, Abstände, Spalten, Leisten, Anordnung u. v. m. wirken sofort im Hauptfenster, noch bevor gespeichert wird; Fenstertitel zeigt „(ungespeichert)“. Beim Schließen mit ungespeicherten Änderungen (rotes X, Esc oder Abbrechen) erscheint eine eigene Rückfrage (`#EI_FrageFenster`) mit **Speichern**, **Verwerfen** (setzt Hauptfenster samt manueller Anordnung sauber auf den Ausgangszustand zurück) und **Weiter bearbeiten**. `tests/dialog_probe.pb` (42/42 ok) + GUI-Selbsttest grün; App 0.4.13 gebaut und gestartet
- 21.12.2026 · Gemini (Antigravity) · 0.4.12 · Mikes Rückmeldung zu `/Applications` und `Utilities` (Dienstprogramme): macOS-Systemprogramme aus `/System/Applications` bzw. `/System/Applications/Utilities` werden in `/Applications` und `/Applications/Utilities` wie im Finder zusammengeführt (mit echtem `VollPfad` je Eintrag, sodass Starten, Info, Finder und Kopieren exakt auf den Realpfad zeigen); Symlink-Apps wie `Safari.app` und `Feedback Assistant.app` werden jetzt korrekt als App (`—`) statt als Ordner (`?`) angezeigt. GUI-Selbsttest grün; App 0.4.12 gebaut und gestartet (lokal committet)
- 21.12.2026 · Gemini (Antigravity) · 0.4.11 · Öffentliches GitHub-Release vorbereitet & veröffentlicht (`mikewanne/SimpliNcPB`, MIT-Lizenz, `README.md`, saubere Demo-Screenshots in `docs/screenshots/` via `MacFensterFoto`, Praxisvergleich-PDF `docs/Vergleich-PureBasic-vs-Python.pdf` mit echten Messwerten); PureBasic-Wiki (`PROBLEME.md` thematisch gegliedert, `bausteine/mac.pbi` synchronisiert, 6.21-Altlasten archiviert) + alle 4 KI-Konfigurationen auf dem Mac aktualisiert
- 21.12.2026 · Gemini (Antigravity) · 0.4.11 · Mikes Bild: Im Leerlauf zeigte die Titelleiste rechts ein weißes abgerundetes Rechteck (unbemaltes `CanvasGadget`, weil `NSTitlebarAccessoryViewController setHidden:YES` vor dem Fenster-Anzeigen nicht reichte). Jetzt wird der Accessory-Controller im Leerlauf komplett ausgehängt (`removeTitlebarAccessoryViewControllerAtIndex:` + `HideGadget`) und erst nach dem Zeichnen der Pille eingehängt; Ebenenfarbe dunkel statt weiß. GUI-Selbsttest grün; App 0.4.11 gebaut und gestartet
- 21.12.2026 · Gemini (Antigravity) · 0.4.10 · Mikes Bild: Das Auftragsfenster hatte unter einer einzelnen Karte viel leeren schwarzen Platz (feste Höhe 380 px) und rechts 10 px unnötigen Rollbalken-Rand. Jetzt passt sich die Fensterhöhe automatisch kompakt an die tatsächlichen Karten an (124–520 pt, 1 Karte ~168 pt), straffere Kartenabstände, Rollbalken-Platz nur bei Bedarf. GUI-Selbsttest grün; App 0.4.10 gebaut und gestartet
- 21.12.2026 · Gemini (Antigravity) · 0.4.9 · Mikes Wunsch: Aufträge laufen standardmäßig immer im Hintergrund; rechts in der macOS-Fenstertitelleiste (`NSTitlebarAccessoryViewController` in `src/plattform/mac.pbi`) erscheint eine klickbare, abgerundete Fortschritts-Pille (`Kopieren 77 % · 366 MB/s · noch 13 s · +1`, Mini-Balken, Hover, `▾`/`▴`, kurz `✓ Fertig`, dauerhaft `⚠ Problem` bei Fehlern). Klick auf die Pille öffnet/schließt das Auftragsfenster; „Im Hintergrund“ schließt zurück in die Titelleiste; der Fenstertitel behält den aktuellen Pfad. GUI-Selbsttest grün; App 0.4.9 gebaut und gestartet
- 21.12.2026 · Gemini (Antigravity) · 0.4.8 · Mikes Rückmeldung „kein Kopierdialog / Fortschritt / im Hintergrund weiterarbeiten / Aufträge anhängen“: Nichtmodales, themengerechtes Fortschritts- & Warteschlangenfenster (`#Fenster_Auftraege` in `src/ui/aktionen.pbi` mit Canvas-Karten, Fortschrittsbalken, Dateizähler, Bytes, Tempo MB/s, Restzeit, „Aktuell:“, Abbrechen/Entfernen je Karte, „Nacheinander (Warteschlange)“, „Erledigte ausblenden“ und „Im Hintergrund“). Öffnet automatisch nach 300 ms bzw. sofort beim Anhängen weiterer Kopier-/Verschiebeaufträge, ohne das Hauptfenster zu blockieren; fertige Teilaufträge frischen betroffene Seiten sofort auf. Motor-Tests (44 + 11) + GUI-Selbsttest grün; App 0.4.8 gebaut und gestartet
- 21.12.2026 · Gemini (Antigravity) · 0.4.7 · Eigenes macOS-App-Icon erstellt (`assets/simplinc_pb.svg` + `assets/SimpliNC-PB.icns`, Squircle im SimpliNC-Look mit „PB“-Badge, Doppelpfeil und Fortschrittsbalken), in `simplinc_pb.info.plist` (`CFBundleIconFile`) und `build.sh` (automatisches Einbetten, Neusignieren + Kopie nach `./SimpliNC PB.app`) eingebunden; App 0.4.7 gebaut und zum Ausprobieren gestartet
- 21.12.2026 · Gemini (Antigravity) · 0.4.6 · Mikes Meldung „unten Platzverschwendung“ + „Drag&Drop zwischen Fenstern geht nicht“: (1) Untere Funktionsleiste auf textbreiten Umbruch wie Original F-33 (`AnoKnopfleiste`, `RequiredSize`, kompakte Höhe 26 px statt 2×36 px – bei 895 px Fensterbreite jetzt 1 statt 2 Reihen). (2) Dynamische Stapelhöhen (`HoehenAnpassen` / `auto_fit_panel_heights`, `AnoHoehenPassen` nach F-29) aktiviert, sodass im gestapelten Modus ein kurzes unteres Fenster seinen Leerplatz ans volle obere Fenster abgibt. (3) Ursache für kaputtes Drag&Drop gefunden (PureBasic 6.50 `PB_CanvasView` startet nie eine Cocoa-Drag-Session, `DragFiles()` schreibt ins leere `PB_DragDrop_PasteBoard`; außerdem brach `intern`-Prüfung wegen `DragEnde = 0` während des Drags und `FileSize` vor `PfadNormal`). Jetzt native `NSDraggingSession` mit `NSURL`, Vorschaukarte (bis 5 Namen), 6-pt-Schwelle, `DragEventSent`-Reset und korrigiertem `AblegenVerarbeiten`. 131 PureUnit-Tests + GUI-Selbsttest grün. Mike muss Drag&Drop und Platz unten bestätigen
- 20.12.2026 · Claude (Fable) · 0.4.5 · Mikes Bild: In schmaler Liste liefen Name, Größe und Datum übereinander. Ursache: negativer Rest für den Namen und `ListeTextKurz` gab bei Breite ≤ 0 den ganzen Text zurück. Jetzt Spalten einpassen (`AnoSpaltenPassen`, nach P-25, Name behält die halbe Breite bis 140), Kopf- und Größentext gekürzt, Spaltengrenze ziehen wie Original P-21 (begrenzen statt verweigern, Mindestbreite 56, richtige Nachbarspalte bei ausgeblendeter Art). Selbsttest kann die Listen als Bild speichern. 128 Tests + Selbsttest grün. Mike muss bestätigen
- 20.12.2026 · Claude (Fable) + Sonnet + DeepSeek · 0.4.4 · Durchsicht „Fehler, Tempo, Oberfläche“ (Mike). **Tempo:** lange Namen zeichnen 20 → 5 ms (`ListeTextKurz` halbiert), Sortieren 50.000 Einträge 283 → 118 ms (vorbereitete Schlüssel), viele kleine Dateien kopieren 1,9 → 1,5 s je 3000 (Journal schreibt je Datei einmal), Fußzeilen-Zähler nicht mehr je Bild. **Fehler:** `"` im Dateinamen (Öffnen, Editor, Finder, Terminal, 7zz, df) über `PfadArg`; neue Zeile nach Umbenennen/Neu wieder im Bild (Rückfall aus 0.4.3); „lädt …“ flackert nicht mehr beim Auto-Aktualisieren. **Kopiermotor nach DeepSeek (8 Befunde, 6 umgesetzt):** Pipes/Sockets werden übersprungen statt zu hängen, kaputte ZIPs lesen nicht mehr hinter den Speicher, Packen in den eigenen Ordner nimmt das Archiv nicht in sich auf, Quelle wird vor dem Löschen noch einmal verglichen, Ziel-über-Link gilt als derselbe Ordner, Löschen prüft den Ordner nach. Zweite DeepSeek-Runde auf den Patch: 1 Befund (Pack-Ausnahme nur für genau die eigene Datei) übernommen. Tests: 124 + Selbsttest grün. Mike muss 0.4.3 (Sprung) und 0.4.4 noch bestätigen
- 20.12.2026 · Claude · 0.4.3 · Mike: „springt immer noch“ (0.4.2) – Ursache: zweiter, unbedingter `ListeCursorZeigen` in `OrdnerGelesen` hob den 0.4.1-Fix auf; entfernt. Selbsttest prüft jetzt Rollposition beim Auto-Aktualisieren (alter Stand rot: Oben 0, neu grün). Mike muss bestätigen
- 20.12.2026 · Claude · 0.4.2 · Weiße Streifen beim Teiler-Ziehen endgültig behoben: Umbau in CATransaction begin/commit (per Video gemessen 40 → 0 Streifenbilder), Teiler per 10-ms-Takt statt Schleife – **von Mike bestätigt: „sauber, sehr gut“**; Messwerkzeug `wackeln` + Video-Auswertung (Wiki bausteine/gui-test)
- 20.12.2026 · Claude · 0.4.1 · Mike-Rückmeldung: helle Streifen beim Teiler-/Fensterziehen behoben (MacJetztAnzeigen, Ebenenfarbe), Liste springt beim Auto-Aktualisieren nicht mehr nach oben; Mike muss beides noch bestätigen
- 20.12.2026 · Claude · Übergabe vervollständigt, App in den Projektordner gelegt, Wiki um Bausteine aus diesem Projekt ergänzt
- 20.12.2026 · Claude + Sonnet · Funktionsliste (475 Funktionen), Umzug nach ~/Projects/SimpliNcPB, 0.4.0 Original-Treue: Konflikt/Fehler/Laufwerk, Kontextmenü, Rückgängig, App-Bündel, Auto-Aktualisieren, Einstellungsdialog (Sonnet), Einstellungen wirksam
- 20.12.2026 · Claude + Sonnet · 3 Motorfehler aus Sonnet-Tests behoben (Symlink-Ziel, unerlaubtes Ersetzen, ZIP-Links + PB-Zählfehler), DragStart gebunden + eigene Mausverfolgung, NFC-Filter, Zeitzone
- 20.12.2026 · Claude + Sonnet · Stufe 2+3 (0.3.0): Systemschicht posix, Auftragsmotor nach DeepSeek-Prüfung (RENAME_EXCL, Byte-Prüfung, Journal, Einzelinstanz), Dialoge, Auftragsfenster, Drag&Drop, Cache, Terminal
- 20.12.2026 · Claude · Stufe 1 (0.1.0) gebaut: Liste, Seitenleiste, Hauptfenster, GUI-Selbsttest, Klicktests; 6 neue Erkenntnisse ins Wiki
- 20.12.2026 · Claude + Sonnet-Helfer · Interview, Plan mit DeepSeek-Prüfung, Kern-Bausteine mit Tests
- 20.12.2026 · Claude · Ordner und Übergabe angelegt, Funktionsumfang von SimpliNC gesichtet (README, 10.133 Zeilen Python).
- 22.12.2026 · Claude · 0.5.1 · Vorschau: Zoom-Knöpfe, Trackpad-Spreizen, Knopf für das eigene Fenster; README und Bilder erneuert (Fotomodus blendet Laufwerke und Dienste des Rechners aus).
- 22.12.2026 · Claude · 0.5.2 · Start beschleunigt (0,57 → 0,24 s), Messwerte im README unter gleichen Bedingungen neu erhoben.
- 22.12.2026 · Claude · 0.5.2 · README ehrlicher: nur noch gleich gemessene Vergleiche, Speicher „etwa gleich“ samt Spitzen; überholtes Vergleichs-PDF entfernt (in der Git-Historie bis `d8f69c0`).
- 22.12.2026 · Claude (Tests: Sonnet) · 0.5.3 · Dialoge auf dem richtigen Monitor, wirkungslose Einstellungen verdrahtet, Meldungen in der Fußzeile, Orte im Hintergrund.
- 22.12.2026 · Claude · 0.5.4 · Knöpfe und Fensterlagen auf dem Hochkant-Monitor (Mikes Meldung; 0.5.3 hatte nur einen Nebenfall behoben).
- 22.12.2026 · Claude · 0.5.5 · Erste Linux-Fassung, Starter auf dem Zorin-Schreibtisch, Fahrplan 0.5.6–1.0 in PLAN.md.
- 22.12.2026 · Claude (Tests teils Sonnet, Review DeepSeek Flash) · 0.6.0–1.0.0 · Suche, Werkzeugleiste, Ampel, Briefe, Umwandeln, Ordner vergleichen.
- 22.12.2026 · Claude (Tests teils DeepSeek Flash, Bildprüfung DeepSeek Flash) · 1.1.0 · Briefliste in der Seitenleiste, Einrasten, Auswurf-Symbol.
- 22.12.2026 · Claude (Tests DeepSeek Flash, Code-Review DeepSeek Flash) · 1.2.0 · Ordner sichern, Brief als A4-Blatt, Reste auf abgezogenen Laufwerken, ZIP mit Umlauten von Windows/Python auch auf dem Mac.
- 24.12.2026 · Claude (Plan- und Code-Review DeepSeek Flash) · 1.4.4, 1.5.0 · Rückgängig beim Löschen; ein eingebautes Terminal für Shell, Codex oder Claude.
- 26.12.2026 · Claude (Plan- und Code-Review DeepSeek Flash, Tests zum Film-Kern DeepSeek Flash) · 1.6.0 · Videos, Musik und Bilder in der Ansicht; Absturz des Terminals unter Linux behoben.
- 26.12.2026 · Claude (Code-Review DeepSeek Flash, Tests zu `html.pbi` und `svg.pbi` DeepSeek Flash) · 1.6.1 · HTML und SVG in der Ansicht, gesperrt für Netz und Skripte; Umschalt-Klick nimmt die angewählte Datei mit.
- 26.12.2026 · Claude (Tests zu `stl.pbi` DeepSeek Flash) · 1.6.2 · 3D-Modelle (STL) in der Ansicht, selbst gemalt; `linux_pruefen.sh` startet seine Teile gestaffelt und meldet abgewiesene Verbindungen.
