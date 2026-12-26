# SimpliNC PB · Plan (Stand 20.12.2026, Claude)

Vorbild: SimpliNC 0.5.38 (`~/Projects/SimpliNC`, README Abschnitte „Bedienung“, „Funktionen und Sicherheit“).
Entscheidungen: `UEBERGABE.md`. Wissen: `~/Projects/Wissen/programmieren/purebasic/` (README, FALLSTRICKE, PRAXIS).

## Grundregeln für den Code
- PureBasic 6.50, `EnableExplicit` in jeder Datei, UTF-8 mit BOM. `pb` setzt die BOM, übersetzt mit `-t` und
  bessert die App nach.
- **Ein Hauptthread für alle Fenster und Gadgets.** Hintergrundarbeit wie Ordner lesen oder freien Platz abfragen
  läuft in Threads. Die Threads melden sich nur per `PostEvent()` und übergeben Daten über eine Mutex-geschützte
  Übergabe (FALLSTRICKE 10.1).
- **Testbare Logik** steht in `src/kern/*.pbi` ohne GUI. PureUnit-Tests liegen in `tests/`. Die Oberfläche steht in
  `src/ui/*.pbi`, Mac- und Linux-Teile in `src/plattform/` hinter `CompilerIf #PB_Compiler_OS`.
- **Tests nie auf echten Daten:**
  - `SIMPLINC_PB_CONFIG_DIR` lenkt die Einstellungen um.
  - Dateitests nutzen Wegwerf-Ordner unter `GetTemporaryDirectory()`.
  - Die SimpliNC-Lesezeichen werden in Tests aus einer Kopie gelesen.
- Version nur in `#VERSION$` (Hauptdatei), der Fenstertitel `SimpliNC PB 0.1.0 — <Pfad>` wird daraus gebaut.
- Eigene Prozedurnamen vor dem Anlegen gegen `handbuch/INDEX.md` prüfen (Namensfalle SplitList).
- Rechnen mit Größen und Prozenten nur in `.q`/`.d`; Umwandlung mit `Int()` statt Zuweisung (Rundungsfalle).
- `#PB_Menu_Quit` (Cmd+Q) und das Schließen des Fensters beenden beide geordnet. Vorher wird gespeichert.

## Aufbau
```
simplinc_pb.pb              Hauptdatei: #VERSION$, Fenster, Ereignisschleife, Verdrahtung
simplinc_pb.info.plist      Zusatz-Plist (Anzeigename, später Erlaubnistexte)
src/werkzeugkasten.pbi      Kopie aus Wissen/bausteine (Min/Max, StringSplit …)
src/kern/format.pbi         Größe „1,2 MB“, Datum „Heute, 13:07“ / „22.07.26, 13:07“, Zähler „3 Ordner, 5 Dateien“
src/kern/eintraege.pbi      Struktur Eintrag (Name, Typ Ordner/Datei/Link, Größe, Datum, versteckt) · Sortieren
                            (Name/Art/Größe/Datum, auf/ab, Ordner zuerst, natürliche Zahlenfolge) · Filter (Joker * ?)
src/kern/pfade.pbi          Elternordner, Zusammensetzen, Anzeige mit ~, Prüfen ob erreichbar
src/kern/anordnung.pbi      Nebeneinander/untereinander aus Fensterbreite + Schriftgröße, mit Hysterese
src/kern/einstellungen.pbi  JSON laden/speichern (atomar: tmp + RenameFile), Standardwerte, Lesezeichen-Import
src/kern/orte.pbi           Orte (Persönlicher Ordner, Dokumente, Bilder, Musik, Videos, Schreibtisch, Downloads,
                            Sync, Dropbox, iCloud), Laufwerke (/Volumes bzw. /proc/mounts), freier Platz (df -Pk)
src/kern/leser.pbi          Ordner im Thread lesen; Auftragsnummer verwirft veraltete Ergebnisse; PostEvent
src/ui/thema.pbi            Farben Hell/Dunkel, System-Modus (macOS: CocoaMessage, PRAXIS 3.2), Schrift
src/ui/liste.pbi            Selbst gezeichnete Dateiliste (CanvasGadget): Kopf mit Sortierpfeil, Zeilen, Cursor blau,
                            Markierung orange mit Häkchen, Rollen (Rad/Leiste), Spaltengriffe, Tastatur, Rahmen
src/ui/seitenleiste.pbi     Seitenleiste (Canvas): Gruppen Laufwerke/Orte/Favoriten, Filterfeld, „Frei x/y GB“
src/ui/leisten.pbi          Mittlere Knopfleiste + untere Funktionsleiste (Stufe 1: nur Ansicht/Stern/Einstellungen aktiv)
src/ui/dialoge.pbi          Einstellungen (Ansicht, Schrift, Spalten, Thema), Lesezeichen verwalten
src/plattform/mac.pbi       Dunkelmodus, Dock/Menü-Eigenheiten · src/plattform/linux.pbi: Gegenstücke
tests/test_*.pb             PureUnit je kern-Datei
build.sh                    pb build → build/SimpliNC PB.app
```

## Festlegungen nach DeepSeek-Prüfung (20.12.2026, Urteil „überarbeiten“, alle 3 Punkte übernommen)
1. **macOS-Zugriffsrechte (TCC):** Keine Sandbox. Die App ist normal und ad-hoc signiert, wie SimpliNC. Die
   Basis-Plist `simplinc_pb.info.plist` enthält ab Stufe 1 diese Erlaubnistexte:
   - `NSDesktopFolderUsageDescription`, `NSDocumentsFolderUsageDescription` und `NSDownloadsFolderUsageDescription`
   - `NSRemovableVolumesUsageDescription` und `NSNetworkVolumesUsageDescription`
   Wird ein Zugriff verweigert, zeigt die Liste eine verständliche Fehlerzeile („Kein Zugriff – Systemeinstellungen →
   Datenschutz“) statt einer leeren Liste. Offen: Ob macOS erteilte Rechte nach jedem Neubau mit neuer
   Ad-hoc-Signatur erneut abfragt, wird bei der Abnahme beobachtet und notiert.
2. **Markierungsmodell:**
   - Jede Seite hat einen eigenen **Korb voller Pfade** (`Map` mit dem Pfad als Schlüssel), nicht Zeilennummern.
   - Ordnerwechsel und Aktualisieren behalten den Korb. Verschwindet eine Datei, fällt sie beim nächsten Einlesen
     aus dem Korb.
   - Der Filter blendet nur aus. Die Fußzeile zeigt dann „3 markiert (1 hier nicht sichtbar)“.
   - Wer zur anderen Seite wechselt, leert den Korb der verlassenen Seite, wie bei SimpliNC.
   - Stufe 2: Eine Aktion gilt für den ganzen Korb. Enthält er Einträge, die gerade nicht sichtbar sind, nennt die
     Rückfrage diese ausdrücklich (Anzahl und Liste). Nie still mitnehmen.
3. **Beenden mit Threads:**
   - **Stufe 1:** Ordner-Leser lesen nur. Beim Beenden bekommen sie ein Haltesignal und höchstens 2 s Wartezeit.
     Hängt einer an einem Netzlaufwerk, endet der Prozess trotzdem, denn es geht dabei nichts verloren. Die
     Einstellungen werden vorher atomar gespeichert.
   - **Stufe 2:** Wer mit laufenden oder wartenden Aufträgen beenden will, bekommt die Wahl wie bei SimpliNC:
     weiterarbeiten, nach Abschluss schließen, oder abbrechen und nach dem Aufräumen schließen. Abbrechen geht nur
     an sicheren Punkten: zwischen Dateien bzw. Blöcken, nie zwischen Umbenennen des Ziels und Löschen der Quelle.
     Eigene Zwischendateien heißen `.simplinc-pb-tmp-<id>`; beim Start werden Reste gesucht und gemeldet.

## Stufe 1 · Zwei Listen, Navigation, Seitenleiste, Einstellungen (0.1.x)
Fertig heißt, dass Mike die App benutzen kann, um zu **schauen und zu navigieren**:
1. **Fenster:** Titel mit Version und aktivem Pfad. Größe, Position und Teilung werden gespeichert, getrennt für
   quer und hochkant. Mindestgröße.
2. **Zwei Dateiseiten**, je mit Pfadkopf und Liste:
   - Spalten Name/Art/Größe/Datum. Art, Größe und Datum sind ausblendbar, `DIR` steht für Ordner.
   - Klick auf einen Spaltenkopf sortiert, ein zweiter Klick dreht die Reihenfolge um. Ordner stehen zuerst.
   - Spaltenbreiten lassen sich ziehen; eine Grenze ändert nur ihre beiden Nachbarn, `Name` nimmt den Rest.
   - Die Zeile `..` führt nach oben. Doppelklick oder Enter öffnet einen Ordner, Backspace geht eine Ebene höher.
   - Eine Datei öffnet sich bei Doppelklick oder Enter mit dem Standardprogramm (`open` bzw. `xdg-open`).
   - Versteckte Dateien lassen sich ein- und ausblenden.
3. **Aktive Seite:** blauer Rahmen und leicht blaue Pfadleiste; die inaktive Seite ist zurückgenommen. Ein Klick
   oder Tab wechselt die Seite.
4. **Markieren:**
   - Umschalt+Klick schaltet die orange Dauermarkierung mit Häkchen um, Umschalt+Ziehen markiert oder demarkiert
     alle überfahrenen Zeilen.
   - Der Cursor ist davon unabhängig.
   - Marken bleiben beim Ordnerwechsel innerhalb einer Seite bestehen; beim Wechsel zur anderen Seite werden die
     Marken der verlassenen Seite geleert.
   - Zähler in der Fußzeile.
5. **Tastatur:** Pfeil hoch/runter, Bild auf/ab, Pos1/Ende, Enter, Backspace, Tab. Keine Kurzbefehle zum Kopieren
   oder Löschen.
6. **Anordnung:** Schmales Fenster stapelt die Seiten untereinander, breites zeigt sie nebeneinander, mit Hysterese.
   Der Knopf ↔/↕ schaltet für die laufende Sitzung um; eine Einstellung schaltet die Automatik ein oder aus.
7. **Seitenleiste:**
   - Gruppen Laufwerke, Orte und Favoriten. Ein Klick öffnet den Ort in der aktiven Seite.
   - Unten ein Filterfeld, das die aktive Liste per Joker filtert und beim Ordnerwechsel geleert wird.
   - Ganz unten „Frei x GB / y GB“.
8. **Favoriten (Stern):** Aufrufen, aktuellen Ordner hinzufügen, entfernen. Beim ersten Start werden die
   `bookmarks` aus `~/Library/Application Support/SimpliNC/settings.json` einmalig und nur lesend übernommen.
9. **Einstellungen (Zahnrad):** Thema System/Hell/Dunkel, Schrift und Größe, bequemer Zeilenabstand, Spalten,
   Automatik der Anordnung, versteckte Dateien. Gespeichert unter `~/Library/Application Support/SimpliNC PB/`
   (Linux: `~/.config/SimpliNC PB/`).
10. **Ordner lesen im Thread:**
    - Die Oberfläche wartet nie.
    - Ist ein Startordner nicht erreichbar, erscheint eine Fehlerzeile statt eines Hängers.
    - Aktualisieren über das Orte-Menü sowie selbsttätig, wenn das Fenster wieder aktiv wird.
11. **Knöpfe für Stufe 2** (Kopieren, Verschieben, Papierkorb, Info, Editor, Neu …) sind schon sichtbar, aber
    ausgegraut. So steht das Layout fest.

**Nicht in Stufe 1:** alle verändernden Dateiaktionen, Drag&Drop, Archive, Cache, Netzwerk-Lesezeichen,
Fehlerprotokoll, Terminal öffnen.

**Abnahme Stufe 1:**
- Alle `tests/` laufen grün (`pb test tests/test_*.pb`).
- `pb build` liefert eine gültige App.
- Ein Bildschirmfoto im Hell- und im Dunkelmodus, bei breitem und bei schmalem Fenster, steht neben SimpliNC.
- 1.000 Dateien in einem Testordner scrollen flüssig.
- Ein nicht erreichbarer Pfad lässt die App nicht hängen.
- Mike probiert die App selbst aus.

## Stufe 2 · Sichere Dateiaktionen (0.2.x)
Kopieren und Verschieben laufen als Aufträge im Thread mit Warteschlange (höchstens 2, im Schonmodus 1).
- Das Ziel wird zuerst unter einem Zwischennamen geschrieben und erst dann umbenannt (atomar).
- Beim Verschieben wird die Quelle erst gelöscht, wenn das Ziel geprüft ist.
- Konfliktdialog mit den Angaben beider Dateien; die Wahl gilt einzeln oder für alle.
- Abbruch räumt die halbe Datei weg.

Papierkorb: macOS über Finder/NSFileManager `trashItemAtURL`, Linux über `gio trash`. Endgültiges Löschen nur nach
Rückfrage. Dazu kommen Umbenennen (Endung nicht vorausgewählt), neuer Ordner und neue Datei (nie überschreiben),
Info und Editor, Fortschritt im Titel, Auftragsfenster und Stopp. Tests ausschließlich in Wegwerf-Ordnern, auch für
Fehlerfälle wie volles Ziel, fehlende Rechte und Ziel im Quellordner.

## Stufe 3 · Drag&Drop, Archive, Cache, Linux (0.3.x)
- Drag&Drop: intern verschieben, mit Option kopieren; von außen nur kopieren; Vorschau am Mauszeiger.
- Archive: ZIP packen, ZIP und TAR entpacken mit dem PureBasic-Packer; 7z und RAR über `7zz`.
- SQLite-Cache für große Ordner.
- Netzwerkorte.
- Linux-Build auf Zorin.

## Fahrplan ab 0.5.7 (Interview mit Mike 22.12.2026, genehmigt; nach jeder Version probiert Mike aus)
Alles systemunabhängig (macOS und Linux). Die erste Linux-Fassung wurde als 0.5.5 vorgezogen.
- **0.5.7 Seitenleiste** (fertig 22.12.2026, von Mike bestätigt; „Suche an“ kommt erst mit 0.6 auf die Seite „Leistung“): Klick auf Laufwerke/Orte/Favoriten klappt ein und aus. Rechtsklick auf einen Ort: ausblenden; auf die
  Überschrift: Liste aller Orte mit Häkchen. Orte per Ziehen umsortieren. Breite automatisch nach längstem Namen (120–420, Ziehen
  am Rand schaltet ab). Knopfgröße „Automatisch“. Neue Einstellungsseite „Leistung“ (echte Symbole an, Ordnergrößen aus,
  Git-Stand an, Suche an, schonend kopieren; Schalter ziehen um, bestehende Werte bleiben). Info zählt große Ordner im Hintergrund fertig.
- **0.6 Suche** (gebaut 22.12.2026 als 0.6.0, wartet auf Mikes Probe): eigene Suche ohne Spotlight, ab aktuellem Ordner mit Unterordnern, nach Namen; Haken „auch im Text suchen“
  (ab Werk aus); in den Einstellungen abschaltbar; Treffer als normale Dateiliste.
- **0.7 Werkzeuge** (gebaut 22.12.2026 als 0.7.0, wartet auf Mikes Probe): Knopf in der Seitenleiste überdeckt sie mit einer Werkzeugleiste, Schließen bringt sie zurück. Einfacher
  Taschenrechner. Eigene Programme als Verknüpfung mit Symbol, je System getrennt gemerkt; fehlende werden nicht gezeigt, einmal
  Hinweis. Eigene Werkzeuge sind fest eingebaut (je eine Quelldatei) und lassen sich als eigenes Fenster öffnen. SimpliTresor bleibt eigene App.
  Dazu (Mike 22.12.2026) eine kleine Anzeige für CPU und Arbeitsspeicher als Ampel, ab Werk aus, schaltbar unter „Leistung“: auf dem
  Mac rechts in der Titelleiste (Fortschritts-Pille hat Vorrang), unter Linux unten in der Seitenleiste. Beim Speicher zählt der
  Druck des Systems, nicht „frei“. Kein Plattenplatz (steht in der Fußzeile), keine Temperatur.
- **0.8 Briefe:** TXT mit kleiner Formatdatei daneben, PDF und Drucken. „Neuer Brief“ = Vorlage mit Absender (nur lokal) und Datum,
  passend zum Fensterumschlag; „Neue Notiz“ leer. Liste des Briefordners links. Name beim ersten Speichern, nie still
  überschreiben, Zwischensicherung. 3 Schriftarten, 4 Größen, links/rechts, Tabs.
- **0.9 Umwandeln:** keine Skripte. Knopf in der Mittelleiste (abschaltbar), aktiv bei markierten Bildern/Videos. Ein Fenster für alle:
  nur Bilder / nur Videos / beides, je Größe und Qualität, zeigt vorhandene Auflösung und Ton. Ziel wählbar, Vorgabe Ordner im
  anderen Fenster. Originale bleiben, nie vergrößern. Video über installiertes ffmpeg, nur Apple-TV-taugliches MP4 (H.264, AAC
  Stereo, höchstens 1080p); Mehrkanalton wird je Film gemessen und angeglichen, keine Hörproben.
- **1.0 Vergleichen:** zwei Ordner mit Unterordnern nach Name, Größe, Datum; Haken „Inhalt genau vergleichen“. Ergänzen in gewählte
  Richtung mit Vorschau, einzeln abwählbar; Ersetztes in den Papierkorb. „Nur drüben vorhanden“ eigene Gruppe, immer ohne
  Häkchen; nie automatisch löschen.

### Feinplan 0.8 bis 1.0 (22.12.2026, Mike: „3 große Versionen bauen“) – umgesetzt am 22.12.2026
**0.8 Briefe** · `src/kern/brief.pbi` (reine Logik), `src/ui/briefe.pbi` (Fläche), `src/plattform/briefsatz.pbi` (Seiten setzen).
- Aufruf: Werkzeugleiste „Briefe“ und Menü. Fläche = Liste links (alle `.txt` des Briefordners, neueste oben), Knopfzeile, Textfeld
  (`EditorGadget`). Steht über den Dateifenstern oder als eigenes Fenster, die Wahl wird gemerkt.
- Datei: `Name.txt` (UTF-8) und daneben `.Name.txt.format` (JSON: Art Brief/Notiz, Schrift, Größe, Tabweite, rechtsbündige Absätze als
  Zeilennummer + Prüfsumme der Zeile). Fehlt sie oder passt sie nicht, gelten Vorgaben; der Text ist nie betroffen.
- Vorlage: Absender, Leerzeile, Empfänger, Leerzeile, Datum (rechts), Betreff, Text. Beim Setzen als Brief kommt der zweite Block in das
  Anschriftfeld nach DIN 5008 Form B (25 mm von links, 62,7 mm von oben), der Rest beginnt bei 98,5 mm.
- Schriften Arial, Times New Roman, Courier New (Linux: die maßgleichen Liberation-Schriften), 10/11/12/14 pt. „Ansehen“ zeichnet die Seiten mit
  demselben Satz wie das PDF. Drucken geht über das PDF in Originalgröße.
- Speichern: Zwischendatei im selben Ordner exklusiv anlegen, fsync, dann umbenennen. Neuer Name ohne Überschreiben (RENAME_EXCL); gibt es ihn
  schon: fragen (Ersetzen = alte Fassung in den Papierkorb, oder „Name 2“). Hat sich eine geöffnete Datei auf der Platte geändert: fragen.
- Zwischensicherung: 2 s nach der letzten Änderung in den Einstellungsordner; nach Absturz oder Beenden beim nächsten Öffnen wieder da.

**0.9 Umwandeln** · `src/kern/umwandeln.pbi` (Endungen, Zielmaße, ffmpeg-Zeilen, Mischrechnung), `src/plattform/bildwandel.pbi`, `src/ui/umwandeln.pbi` (Fenster).
- Läuft als neue Auftragsart im Kopiermotor: Pille, Auftragsfenster, Abbrechen, Problemliste gibt es dort schon. Fortschritt nach Spielzeit:
  „Film 3 von 10 · 45 % · noch 12 min“, dazu der Gesamtbalken.
- Ergebnis zuerst in eine Zwischendatei im Zielordner, nach Prüfung (lesbar, Spieldauer ±2 s) Umbenennen ohne Überschreiben, sonst „Name 2“.
  Originale werden nie angefasst. Abbruch beendet ffmpeg und räumt die Zwischendatei weg (Journal wie beim Kopieren).
- ffmpeg: vor dem Start prüfen. Fehlt es, anbieten: macOS `brew install ffmpeg`, Linux `sudo apt install ffmpeg`, beides sichtbar im Terminal
  nach Mikes Klick; danach „Erneut prüfen“. Bilder gehen auch ohne.
- Video: MP4, H.264 High 4.2, yuv420p, höchstens 1920×1080 und 60 Bilder/s, nie vergrößern. Ist das Bild schon passend, wird es auf Wunsch unverändert
  übernommen (schnell). HDR wird nach SDR umgerechnet, wenn ffmpeg das kann, sonst übersprungen und gemeldet.
- Ton: AAC Stereo. Deutsche Spur, sonst die Standardspur. Stereo und Mono bleiben in der Lautstärke, wie sie sind. Mehrkanal: Mitte und Rest je Film mit
  `ebur128` messen, Mitte anheben (höchstens +6 dB gegenüber der üblichen Mischung), dann alles auf −18 LUFS mit Begrenzer bei −1,5 dB.
- Bilder: JPG/PNG, Original/Full HD/1280/eigene Kante, drei Qualitäten, Drehung aus EXIF angewendet, Aufnahmedaten und Farbprofil behalten.
- Ziel: Ordner im anderen Fenster, bei gleichem Ordner Unterordner „Umgewandelt“.

**1.0 Vergleichen** · `src/kern/vergleich.pbi` (Thread, reine Einordnung getrennt testbar), `src/ui/vergleich.pbi`.
- Vergleicht die Ordner zweier Dateifenster mit Unterordnern. Links werden nicht verfolgt. Gleich = Größe gleich und Zeit ±2 s (FAT) oder genau ±1 h
  (Sommerzeit auf FAT); mit Haken zusätzlich Inhalt byteweise. Namen werden NFC-gleich verglichen, Groß-/Kleinschreibung zählt.
- Gruppen: fehlt drüben (Häkchen an), hier neuer (an), drüben neuer (nie anhakbar zum Überschreiben), gleiche Zeit und andere Größe (aus),
  nur drüben vorhanden (aus; zurückkopieren oder Papierkorb), gleich (ausgeblendet), nicht lesbar (nur Anzeige).
- Ausführen als neue Auftragsart mit Liste „Quelle → Zielordner“: unmittelbar vorher wird jede Datei noch einmal mit dem Stand aus dem Vergleich
  verglichen (Größe, Zeit, Inode); hat sich etwas geändert, wird sie übersprungen und gemeldet. Ersetztes kommt erst in den Papierkorb,
  dann wird ohne Überschreiben veröffentlicht. Hat das Laufwerk keinen Papierkorb, wird vorher einmal gefragt.
- Bricht der Vergleich ab oder ist ein Unterordner nicht lesbar, gilt dessen Inhalt nie als „nur drüben vorhanden“ oder „fehlt“.

## Offene Punkte

### Betrachter in NC (Mike, 26.12.2026, Auftrag „lass uns das so umsetzen“)
Doppelklick oder Leertaste zeigt Bilder, Videos, Musik, HTML und STL in NC, über den Dateifenstern oder als eigenes Fenster wie bisher.
**Grundregel (Mike):** Was PureBasic oder das System schon mitbringt, macht NC selbst. NC installiert nichts und fragt nicht danach. Was nicht geht, öffnet das Programm des Systems.

- **Etappen, nach jeder probiert Mike aus:** 1.6.0 Videos, Musik, Bilder (gebaut und geprüft am 26.12.2026, Mike: „video geht“) · 1.6.1 HTML und SVG (gebaut und geprüft am 26.12.2026) · 1.6.2 STL (gebaut und geprüft am 26.12.2026) · danach 1.7.0 Duplikate und Foto-Ordner · 1.8.0 System optimieren und Dienste.
- **Gemessen am 26.12.2026 (PureBasic 6.50, macOS 27, Zorin 18.2):**
  - `LoadMovie`/`PlayMovie` nutzen auf dem Mac `AVPlayerView`. MP4, MOV (H.264, HEVC), MPG laufen; MKV, WebM, AVI, WMV nicht. Bei MP3 und FLAC fehlen Länge, Stand und Springen (alles 0).
  - Die Film-Bibliothek kostet auf dem Mac rund 65 ms bei jedem Programmstart, auch ohne Film (feste Einbindung von AVKit).
  - Unter Linux bindet sie `libvlc` fest ein: Ohne VLC startet das Programm nicht. Auf Zorin fehlt VLC, GStreamer ist da (WebKitGTK braucht es) und spielt MP4, MOV, MKV, WebM, AVI, WMV, MP3, FLAC; MPG nicht.
- **Folge:** eigener Baustein `src/plattform/film.pbi` mit gleicher Schnittstelle (`Fp…`), alles erst beim ersten Film geladen:
  - Mac: `AVPlayer` + `AVPlayerLayer` (AVFoundation zur Laufzeit), gesteuert über Cocoa; `CMTime` in ein paar Zeilen C.
  - Linux: `playbin` + `gtksink` aus GStreamer per `dlopen`, Meldungen vom Bus im 100-ms-Takt, kein Rückruf aus fremden Threads. Bildschirmschoner aus, solange ein Video läuft (`org.freedesktop.ScreenSaver`).
  - Es gibt immer nur einen Film. Schließen, anderer Eintrag und Programmende beenden ihn ganz.
- **Bedienung:** eigene Leiste unter dem Bild: −10 s, Start/Pause, +10 s, Zeit, Zeitleiste zum Ziehen, Lautstärke, Vollbild. Leertaste = Pause, ← → = 10 s, Esc schließt, Klick aufs Bild = Pause, Doppelklick = Vollbild. ↑ ↓ wechselt wie bisher die Datei.
  - Wer öffnet, will sehen: Es spielt sofort. Beim Weiterblättern mit ↑ ↓ steht nur das erste Bild da, damit nicht jede Datei losplärrt.
  - Lautstärke wird gemerkt. Schalter in den Einstellungen: „Videos und Musik in NC abspielen“ (an).
- **Rückfall:** Doppelklick auf ein Format, das das System hier nicht kann → gleich das Programm des Systems. Merkt der Player es erst beim Laden (fehlender Codec), übergibt NC nach dem Doppelklick von selbst; bei der Leertaste steht es da, mit „Öffnen“.
- **Vollbild** (Bilder, PDF, Video): randloses Fenster über dem ganzen Monitor, die Tasten bleiben in der Liste wie beim eigenen Fenster. Esc verlässt erst das Vollbild. Kommt ein Dialog, endet das Vollbild von selbst. Leiste verschwindet nach 2,5 s ohne Maus.
- **Bilder:** „Drehen“ (nur Ansicht und Druck, die Datei bleibt), ← → zum vorigen/nächsten Bild, bewegte GIFs mit PureBasic (`SetImageFrame`, Obergrenze Speicher, darüber Standbild), unter Linux HEIC, WebP, AVIF über gdk-pixbuf, wenn das System sie kennt.
- **HTML (1.6.1):** eingebaute Internetansicht, getrennt von der Schnellwahl: ohne Netz und ohne Skripte, Knopf zum Erlauben, Zugriff nur auf den Ordner der Datei, Knopf „Quelltext“. Fehlt WebKitGTK, öffnet der Browser. So gebaut; „Netz erlauben“ gilt nur für die gezeigte Datei und wird nie gemerkt.
- **STL (1.6.2):** selbst gemalt, ohne OpenGL: Drehen mit der Maus, Zoom, Maße in mm. So gebaut. Gemessen (1800 × 1200 Punkte, je Bild): 100.000 Dreiecke 17 ms, 1 Million 82 ms auf dem Mac.
  - Offen, erst messen: Der Optimierer des Übersetzers (`-z`) macht das Malen zwei- bis dreimal schneller. Er gälte für die ganze App, darum nur mit allen Prüfungen.
- **Prüfen:** Unit-Tests für `src/kern/film.pbi` (Zeiten, Formate, Sprungziele), Selbsttest mit winzigen selbst erzeugten Filmen (stumm), Mausprobe `maus7`, Speicher und Prozesse nach dem Schließen, `tempo_start.sh` (kein Aufschlag beim Start).

- [x] **Markieren mit Umschalt** (Mike, 26.12.2026, in 1.6.1): Die angeklickte Datei bekommt beim ersten Umschalt-Klick auch einen Haken.
- [x] **Tasten, Tippen, KI-Menü, kurzes Datum** (Mike, 24.12.2026, in 1.4.3): F1 bis F8 mit Übersicht, Tippen springt zur Datei, Rechtsklick öffnet Codex, Claude, Antigravity, OpenCode oder Pi mit den markierten Dateien, Datum kürzt sich in schmalen Spalten.
- [x] **Rückgängig beim Löschen** (Mike, 24.12.2026, in 1.4.4): Cmd+Z / Strg+Z, Knopf in der Fußzeile, Rechtsklick; bis zu 20 Schritte, Löschen und Verschieben.
- [ ] **Nur vorgeschlagen:** Dateien mit der Maus ins Terminal ziehen (fügt den Pfad ein).
- [ ] **Ganz zuletzt:** ein kleiner MCP-Server nur zum Lesen und Zeigen. Kein Chat und keine Schlüssel in der App.
- [x] **Eingebautes Terminal, genau eins** (Mike, 24.12.2026, in 1.5.0): kein Terminal-Ersatz, sondern schnell eine KI oder eine Shell im aktuellen Ordner, um ein Skript zu erstellen oder etwas im System nachzusehen. Andockbar und lösbar wie der Brief. In den Einstellungen wählbar, was startet: Terminal, Codex oder Claude, nur was installiert ist.
  - So gebaut wird: Nicht installiert = grau. Installiert, aber nicht angemeldet = wählbar mit Hinweis, weil man sich genau in diesem Fenster anmeldet. Endet die KI, bleibt die Shell offen. Läuft beim Schließen noch etwas, fragt NC.
  - **Aufbau:** Mac mit eigenem Kern `src/plattform/termkern.c` (PTY, libvterm 0.3.3 als Quelltext in `src/fremd/`, MIT) und eigener Zeichnung im Canvas; Linux bettet das VTE des Systems ein, geladen zur Laufzeit wie WebKitGTK. Entscheidungen ohne Oberfläche in `src/kern/terminalwahl.pbi`. Andocken und Kopfzeile in `src/ui/terminal.pbi`.
  - **Verstecken statt beenden:** Nur „X“ und das Ende der App schließen das Terminal. Brief, Internetseite oder ein Klick auf ein Laufwerk verstecken es, das Programm darin läuft weiter und der Knopf zeigt einen Punkt.
  - **Ein Befehl bekommt immer eine frische Shell** und ist dort die erste Eingabe. So vermischt er sich nie mit halb Getipptem, und nach Strg+Z holt `fg` das Programm zurück. Läuft schon ein Programm: abbrechen, externes Terminal oder beenden und neu starten.
  - **Sicherheit:** Vor dem Abspalten ist alles vorbereitet, geerbte Dateien werden geschlossen, Senden verliert nichts und blockiert nicht, Eingefügtes verliert Steuerzeichen, mehrere Zeilen fragen nach, Programme dürfen nicht in die Zwischenablage schreiben. Tests nur mit Attrappen, nie mit einer echten KI.
  - Geprüft auf dem Mac: `codex login status` und `claude auth status` liefern 0 = angemeldet, 1 = nicht, in rund 0,1 bis 0,2 s. Ob das Abo noch Guthaben hat, sagen sie nicht.
  - Bausteine: Mac PTY + `libvterm` (C-Brücke aus einem eigenen Nebenprojekt), Linux `libvte-2.91`.
- [x] **Reiter der Einstellungen in zwei Reihen** (Mike, 23.12.2026, in 1.4.1): vier von neun Namen waren abgeschnitten.
- [x] **Doppelklick zeigt Dateien in NC an, Markdown formatiert, „Ausführbar“** (Mike, 23.12.2026, in 1.4.2): Text, Markdown, Bilder und PDF öffnen in der Ansicht, Programme starten, Skripte werden nur angezeigt; Knopf „Quelltext“; Rechtsklick „Ausführbar“ mit Haken und „Im Terminal ausführen“. Enter bleibt, wie es ist. Abschaltbar unter Einstellungen → Fenster → Dateivorschau.
- [x] **Rechtsklick-Menü selbst zusammenstellen** (Mike, 23.12.2026, in 1.4.0): Einträge an- und abwählen, Reihenfolge ziehen, Einstellungen, Reiter „Rechtsklick“.

### Todo, in dieser Reihenfolge (Mike, 23.12.2026) – die Schnellwahl ist gebaut, vom Optimierer die erste Etappe (1.4.0)
1. **Internet-Schnellwahl in den Werkzeugen**
   - [x] Höchstens **3 Seiten**, Name und Adresse stellt man in den Einstellungen selbst ein.
   - [x] Überdeckt die Dateifenster wie der Brief-Editor und lässt sich als eigenes Fenster lösen.
   - [x] Zurück, Neu laden, „Im Browser öffnen“. Keine Tabs, keine gespeicherten Passwörter, keine Downloads.
   - [x] Lädt erst beim Anklicken, wird beim Schließen ganz entladen. Gemessen: Nachrichtenseiten 300 bis 450 MB, nach dem Schließen läuft kein WebKit-Prozess mehr.
   - [x] Nachgereicht (Mike, 23.12.2026): Schließen beendet alles, keine frühere Seite im Speicher; Cookie-Hinweise auf Wunsch automatisch annehmen.
   - [x] Linux braucht WebKitGTK: fehlt es, steht der Befehl zum Nachinstallieren da.
2. **„Optimierer“ (macOS und Linux), eigenes Werkzeug für sich, erst nach der Schnellwahl.** Mike, 23.12.2026: zwei Bereiche
   - **Entschieden im Interview (Mike, 23.12.2026, 8 Fragen, abgeschlossen; sein Ja kam am 23.12.2026):**
     - Ein Eintrag „Optimierer“ in der Werkzeugleiste unter „Eingebaut“, darin beide Bereiche; ausblendbar wie die anderen.
     - Reihenfolge: Aufräumen, Programme und Reste, Duplikate und Fotos, System optimieren.
     - Beim ersten Mal angehakt: nur Ungefährliches (Zwischenspeicher und Protokolle, älter als 30 Tage).
     - Die Auswahl wird beim Beenden gemerkt und gilt beim nächsten Mal wieder.
     - **Nur unproblematische Gruppen:** Papierkorb, alte Protokolle, alte Zwischenspeicher, alte temporäre Dateien, alte Systemaktualisierungen, Reste bereits
       entfernter Programme. Downloads, Browser, Mail-Anhänge und Bildschirmaufnahmen **entfallen ganz** (geht der Gruppenliste weiter unten vor).
     - **Programme deinstallieren** gehört zum Aufräumen, auf macOS und Linux. Linux: Pakete (apt), Flatpak, Snap, AppImage; vorher zeigen, was sonst noch mit entfernt würde.
     - **Deinstallieren entfernt nur das Programm selbst**, Einstellungen und Daten bleiben für eine spätere Neuinstallation (macOS: Papierkorb; `apt remove` statt `purge`;
       Flatpak ohne `--delete-data`). Snap löscht die Daten mit und legt nur eine befristete Sicherung an: vorher sagen.
     - **Reste entfernter Programme:** angehakt nur Zwischenspeicher und Protokolle; Einstellungen und Daten mit Größe anzeigen, ohne Haken.
     - **Duplikate:** nichts vorab angehakt; Knöpfe „älteste behalten“ und „diesen Ordner behalten“ haken für alle Gruppen auf einmal an. Eine Datei je Gruppe bleibt immer.
     - **Zwei Foto-Ordner:** Vergleich nach Inhalt, Ergebnis nur links / nur rechts / in beiden; danach „Fehlende kopieren“ in beide Richtungen, hier wird nichts gelöscht.
     - **System optimieren:** einzelne Schalter mit jetzigem Zustand und einem Satz, was man verliert, dazu „Alles zurückstellen“. Erlaubt macOS einen Schalter nicht, öffnet der Knopf die passende Systemeinstellung.
     - **Dazu gewünscht (Mike): Hintergrunddienste anzeigen, abschalten, entfernen.** Vorschlag: Name, zugehöriges Programm, läuft / nach Zeitplan / aus, Arbeitsspeicher samt Unterprozessen,
       letzter Fehler, „Programm fehlt“. Dienste von Apple und vom Linux-System nicht zum Abschalten anbieten. macOS: `launchctl disable` und `bootout` (nur `bootout` hält nicht bis nach der Anmeldung);
       `/Library` braucht das Admin-Kennwort. Linux: `systemctl --user` und `~/.config/autostart`, Systemdienste nur aus einer geprüften Liste.
       **Entschieden:** zwei Schritte. Erst abschalten (umkehrbar), „Entfernen“ nur bei abgeschalteten Diensten, die Datei geht in den Papierkorb.
     - Vorschlag dazu: größte Verbraucher (RAM, CPU, je Programm zusammengefasst, mit normalem Beenden), Transparenz verringern, Dateiindex, unter Linux „was bremst den Start“, Messung vorher/nachher.
       Kein „RAM frei machen“. Für den Gewinn durch weniger Transparenz gibt es viele Empfehlungen, aber keine belastbare Messung: nicht versprechen.
     - **Etappen:** ✅ 1.4.0 Aufräumen und Deinstallieren (gebaut 23.12.2026, wartet auf Mikes Probe) · 1.7.0 Duplikate und Foto-Ordner · 1.8.0 System optimieren und Dienste (1.5.0 ist das Terminal, 1.6.x die Betrachter). Nach jeder probiert Mike aus.
     - **In 1.4.0 bewusst weggelassen, später möglich:** Einstellungsreste von apt-Paketen (Zustand „rc“), nicht mehr gebrauchte Abhängigkeiten (`autoremove`), ungenutzte
       Flatpak-Laufzeiten, AppImage, alte Installationsdateien in Downloads, letzte Benutzung eines Programms.
     - Für die Duplikate merken: Kopien auf demselben APFS-Laufwerk sind oft Klone (auch die von NC selbst) und belegen kaum Platz; Löschen bringt dort fast nichts. Nicht als „frei werdend“ versprechen.
     - Folgen, vor dem Bau zu klären: Papierkorb leeren ist endgültig (eigene Rückfrage, nur was schon lange darin liegt, nie das eben Aufgeräumte);
       macOS schützt den Papierkorb und `/Library/Updates`; unter Linux brauchen Pakete und Paket-Zwischenspeicher das Admin-Kennwort. Reste nur bei eindeutiger Zuordnung anhaken.
   - **Bereich A – Aufräumen und Löschen:** Aufräumen, Programme, dazu **Duplikate finden** und **zwei Foto-Ordner vergleichen**.
   - **Bereich B – System optimieren:** Siri, Spotlight, Animationen, Autostart.
   - [ ] **Duplikate:** gleiche Dateien über Größe, dann Teil-Prüfsumme, dann volle Prüfsumme. Von jeder Gruppe bleibt immer mindestens eine Datei.
     Foto- und Musik-Mediathek ausgeschlossen, Ordner frei wählbar.
   - [ ] **Zwei Foto-Ordner vergleichen:** was ist in beiden, was nur links, was nur rechts, nach Inhalt statt nach Name. Prüfen, wie viel „Ordner vergleichen“ schon kann.
   - [x] **Aufräumen:** Zwischenspeicher, Protokolle mit Größe anzeigen (Installationsdateien aus Downloads entfallen); man hakt an, dann in den Papierkorb. Nie automatisch.
   - [x] **Programme:** Größe und Deinstallieren; Reste stehen getrennt unter „Aufräumen“ (zugeordnet über die Bundle-ID, nicht über den Namen).
   - [ ] **Schneller machen:** Schalter für **Siri, Spotlight und Animationen**, dazu Autostart. Grund: Das System fühlt sich damit schneller an.
     Jeder Schalter zeigt den jetzigen Zustand und lässt sich zurückstellen.
   - [ ] Vor dem Bau klären: welche Schalter macOS einem Programm erlaubt und welche nur über die Systemeinstellungen gehen;
     was ohne Spotlight nicht mehr geht (Suche im System und in Mail) und beim Schalter dazuschreiben.
   - [x] Linux: Paket-Zwischenspeicher, Systemprotokoll (gebaut); ungenutzte Flatpak-Laufzeiten nur anzeigen und einzeln bestätigen. Vorschläge der
     Paketverwaltung nie ungesehen übernehmen: Sie enthielten im Versuch auch benutzte Pakete. `flatpak uninstall --unused` hat keinen Probelauf.
   - [ ] Löschen und Systemschalter sind Hochrisiko: Plan-Review vor dem Code, Tests nur auf Wegwerf-Ordnern.
   - **Regeln aus dem Vorgänger SimpliClean (Python, 12/2026), übernehmen:**
     - Suchen und Löschen getrennt. Genau eine Stelle löscht, sie prüft jeden Pfad neu, nur in den Papierkorb, mit Protokoll und „Zurücklegen“.
     - **Erlaubnisliste je Kategorie**, nicht nur Sperrliste: Zwischenspeicher nur unter `~/Library/Caches`, Protokolle nur unter `~/Library/Logs`,
       Installationsdateien (`.dmg`, `.pkg`, `.mpkg`) nur in Downloads bis zwei Ebenen tief, iPhone-Sicherungen nur als Ganzes. Alles andere wird abgelehnt.
     - **Nie anfassen:** Systemordner, Schlüsselbund, `.ssh`, iCloud und andere Cloud-Ordner, Mail, Nachrichten, Kalender, Cookies, Safari-Verlauf,
       Foto-, Musik- und Filmmediatheken, `com.apple.*` (außer Safari-Zwischenspeicher und Mail-Downloads), Links, vom System geschützte Dateien.
     - Hauptordner wie Downloads oder `Library/Caches` nie als Ganzes. Browser vorher schließen; nur den Zwischenspeicher, nie Verlauf oder Passwörter.
     - Vorschlag ab 30 Tagen Alter, Programme ab 6 Monaten. iPhone-Sicherungen, große Dateien und unsichere Reste nie vorausgewählt; KI-Modelle nur anzeigen.
     - Startelemente nur ab- und einschalten, nie löschen. Sprachdateien in Programmen nie entfernen (zerstört die Unterschrift).
     - Jede Suche muss sich abbrechen lassen und Fortschritt zeigen: Ein Python-Zwischenspeicher hatte 2,8 Mio. Dateien, daran hing der Vorgänger.
   - [ ] **Falle:** „Zuletzt benutzt“ kommt auf dem Mac von Spotlight. Ist Spotlight aus, bleibt das Datum stehen und ein täglich benutztes
     Programm sieht unbenutzt aus. Dann kein Datum anzeigen, sondern „unbekannt“, und nichts vorschlagen.
   - **Aufbau der Seiten (Mike, 23.12.2026: Bildschirmfotos eines vergleichbaren Programms als Hinweis; Gliederung ja, Aussehen, Texte und Symbole eigene):**
     - **Suche läuft:** Ring mit Prozent, gefundene Menge zählt hoch, darunter der Ordner, der gerade geprüft wird. Abbrechen jederzeit.
     - **Ergebnis:** links Gruppen mit Haken, Symbol und Größe, rechts Erklärung in einfachen Worten und die einzelnen Einträge. Haken mit drei Zuständen
       (alles, teilweise, nichts), „Alle abwählen“, nach Größe sortiert, leere Gruppen grau mit „0“.
     - **Fußzeile:** „ausgewählt“ und „gesamt“ groß nebeneinander, dazu ein einziger Knopf „In den Papierkorb“.
     - **Gruppen:** Zwischenspeicher der Programme · Browser · Protokolle · Installationsdateien · Downloads · Mail-Anhänge · Xcode-Reste ·
       Bildschirmaufnahmen · Papierkorb (nur Größe). Downloads, Browser, Mail-Anhänge und Bildschirmaufnahmen nie vorausgewählt.
     - Eigene Gruppe **„Entwickler-Werkzeuge“** (uv, pip, npm, Homebrew): liegt teils in `~/.cache` und `~/.npm`, wird von vergleichbaren Programmen
       leicht übersehen und kann mehrere GB groß sein. Nicht vorausgewählt.
     - **Programme:** Liste nach Größe, aufklappbar mit zugehörigen Resten; links „Alle“, „Datenreste“ (Programm schon weg), „Groß und alt“, „Ausgewählt“, jeweils mit Anzahl.
     - Neu gegenüber SimpliClean: Zwischenspeicher liegen auch in `~/Library/Containers/<Programm>/Data/Library/Caches`. Dort fragt macOS evtl.
       nach Zugriff auf Daten anderer Programme; vor dem Bau ausprobieren.
     - **Bleibt draußen:** System-Zwischenspeicher und System-Protokolle (`/Library`, brauchen Admin-Rechte und ein Hilfsprogramm) und der „löschbare
       Speicherplatz“ (gibt macOS bei Bedarf selbst frei). Beides höchstens als Größe anzeigen.
   - Ideen aus der Oberfläche vergleichbarer Programme: DNS-Zwischenspeicher leeren, Spotlight-Verzeichnis neu aufbauen, Xcode-Reste, verwaiste Startdienste
     erkennen. „RAM frei machen“ weglassen: macOS verwaltet den Speicher selbst.

### Ältere offene Punkte
- Holt sich die selbst gezeichnete Liste die Systemschrift richtig? Ein Muster für `LoadFont` mit der Systemschrift
  ist zu prüfen (FALLSTRICKE: `LoadFont` meldet auch bei fehlender Schrift Erfolg).
- Retina: Die Canvas zeichnet mit `-da` in doppelter Auflösung (PRAXIS 3.7). Ob `-da` immer an sein soll, wird mit
  dem ersten Bildschirmfoto entschieden.

## Vorschau (P8, erster Teil · umgesetzt in 0.4.20 · Mike 22.12.2026: eigene Vorschau, muss auch unter Linux laufen, PDF ja, kein Video)
**Ziel:** Leertaste/F3 auf der Cursorzeile öffnet ein nichtmodales Vorschaufenster im Farbschema. ↑/↓ bewegt den Cursor der
aktiven Liste, die Vorschau folgt. ←/→ PDF-Seite, +/−/0 Zoom, Leertaste/F3/Esc schließt. Nur lesen, nie schreiben.
Virtuelles Öffnen von ZIP als Ordner ist ein späterer Teil.
**So gebaut (`src/ui/vorschau.pbi`), abweichend vom Entwurf unten:** alles in einem Canvas statt EditorGadget; kein dauerhafter
Arbeiter, sondern ein Thread je Auftrag (normal einer, bei Hängern über 3 s höchstens drei); Bilder auf dem Mac immer über ImageIO.

| Art | Anzeige | macOS | Linux |
|---|---|---|---|
| Bild (jpg png gif bmp tif tga jp2) | Canvas, eingepasst, EXIF-Drehung | PB-Decoder | PB-Decoder |
| Bild (heic webp avif) | wie oben | ImageIO | Hinweis „nicht unterstützt“ |
| PDF | Canvas, eine Seite | CoreGraphics (C-Brücke) | `pdfinfo`/`pdftoppm` (Poppler), fehlt es: Hinweis |
| Text/Code | EditorGadget nur lesen, erste 1 MB | gleich | gleich |
| Hex (alles Unbekannte) | EditorGadget, erste 64 KB | gleich | gleich |
| Archiv (zip 7z tar) | Liste der Einträge, höchstens 5000 | PB-Packer | PB-Packer |
| Audio/Video, Ordner | nur Angaben | gleich | gleich |

**Bausteine**
- `src/kern/vorschau.pbi` (ohne GUI, Vorsilbe `Vor`, liest nur): Enumeration `#Vor_Nichts #Vor_Ordner #Vor_Bild #Vor_Pdf #Vor_Text
  #Vor_Hex #Vor_Archiv #Vor_Medien`;
  `VorArtErkennen.i(pfad.s)` (Endung, sonst Inhalt: %PDF, Bild-/ZIP-Kennung, Text ohne NUL-Byte → Text, sonst Hex);
  `VorTextLaden.s(pfad.s, maxBytes.i, *gekuerzt.Integer, *kodierung.String)` (BOM UTF-8/16LE/16BE, gültiges UTF-8 – am
  Schnittende darf ein Zeichen angeschnitten sein –, sonst Windows-1252; CRLF/CR → LF; NUL-Zeichen ersetzen);
  `VorHexLaden.s(pfad.s, maxBytes.i)` (Zeile: 8-stelliger Versatz, 16 Bytes, Klartext);
  `VorArchivListe.s(pfad.s, maxEintraege.i, *fehler.String)` (Größe rechtsbündig, Name; Kopfzeile mit Anzahl und Summe);
  `VorExifDrehung.i(pfad.s)` (JPEG-Orientierung 1–8, 1 = keine/unlesbar, robust gegen kaputte Längenangaben).
- `src/plattform/pdf.pbi`: `PdfSeite.i(pfad.s, seite.i, breitePx.i, hoehePx.i, *seiten.Integer, *fehler.String)` → PB-Bild, in den
  Rahmen eingepasst. macOS CoreGraphics, sonst Poppler über stdout (keine Zwischendateien).
- `src/ui/vorschau.pbi`: Fenster und **ein** Arbeits-Thread. Der Hauptthread legt nur den jeweils neuesten Wunsch ab (Mutex +
  Semaphore, ältere werden ersetzt); Ergebnisse tragen eine Nummer, veraltete verwirft der Hauptthread. Der Thread fasst nie
  Gadgets an und meldet per PostEvent. Hängt er länger als 3 s an einer Datei (Netzlaufwerk), wird er aufgegeben (Nummer
  veraltet, er räumt sich selbst auf) und ein neuer gestartet, höchstens 3 gleichzeitig.
**Schutz:** nur normale Dateien lesen (stat; FIFO/Gerät → nur Angaben), Bilder über 150 Megapixel oder 300 MB ablehnen,
Bilder im Thread auf höchstens 4096 px verkleinern, Beenden wartet nicht auf einen hängenden Thread.

## 1.2.0 – Ordner sichern, Brief als A4-Blatt, Reste auf Wechsellaufwerken (22.12.2026)
**Ziel:** Kleine, oft geänderte Ordner auf Knopfdruck als ZIP sichern, höchstens drei Stände je Job. Eine Richtung, die Quelle wird nie
verändert. Kein Backup-Programm: kein Zeitplan, kein Zuwachs, kein Zurückspielen außer „ZIP mit Enter öffnen, herauskopieren“.
Entschieden: Die älteste Sicherung wird VOR dem Packen gelöscht (alle Prüfungen davor), Grenze 15 GB (einstellbar bis 25), immer schnellste
Kompression, nie eine halbe Sicherung unter richtigem Namen.

- `src/kern/zipschreiben.pbi` (Vorsilbe `Zip`, ohne Oberfläche): schreibt ein ZIP auf einen offenen Dateideskriptor. `ZipNeu(fd, stufe)`,
  `ZipOrdner(*z, name, sek, modus)`, `ZipLink(*z, name, ziel, sek)`, `ZipDatei(*z, name, pfad, *stand, *halt)`, `ZipFertig(*z, kommentar)`,
  `ZipPruefen(fd, …)` (liest alles zurück und vergleicht CRC), `ZipKommentar(pfad)`. zlib des Systems, je Datei „stored“, wenn Proben zeigen,
  dass sie sich nicht verdichten lässt. ZIP64 ab 4 GB oder 65535 Einträgen. Namen UTF-8 mit Kennzeichen, Unix-Rechte, Zeit in Sekunden (UT).
- `src/kern/sichern.pbi` (Vorsilbe `Sich`): `SicherJob` (Id, Name, Quelle, Ziel, Zuletzt), `SicherAuftrag(*a)` als `#Art_Sichern`.
  1. Quelle lesbar und nicht leer, Ziel da und nicht in der Quelle · 2. Baum lesen, jede Datei öffnen · 3. Grenze (sonst: größter Unterordner) ·
  4. eigene Stände finden · 5. Platz: volle Größe ohne Kompression ≤ frei + Größe der ältesten; FAT32 höchstens 4 GB · 6. Zwischendatei
  exklusiv im Ziel anlegen, ins Journal · 7. älteste löschen, bis zwei übrig sind · 8. packen · 9. fsync, zurücklesen, umbenennen ohne Überschreiben.
  Scheitert 1–6, wird nichts gelöscht. Scheitert 7–9, wird die Zwischendatei gelöscht.
- **Eigene Stände erkennen:** Das ZIP trägt im Kommentar „SimpliNC PB Sicherung <Id>“ (Id zufällig je Job), der Name endet auf
  ` JJJJ-MM-TT HH-MM.zip`. Nur wenn beides stimmt, zählt und löscht der Job eine Datei. Umbenannte oder fremde Dateien bleiben immer liegen.
- **Datei ändert sich beim Packen:** bleibt im ZIP, wird namentlich gemeldet. Verschwindet sie oder ist sie nicht mehr lesbar: keine Sicherung.
- **Journal (`auftraege.pbi`):** Nach neuem Einhängen hat ein Wechsellaufwerk eine andere Gerätenummer; Reste wurden darum nicht erkannt. Neu:
  Name + Inode genügen, die Gerätenummer nicht mehr. Ist der Ordner nicht da (Laufwerk ab), bleibt der Eintrag stehen und wird beim nächsten Start
  und vor jedem Auftrag erneut versucht. Das Aufräumen beim Start läuft in einem Thread (hängendes Laufwerk). Ebenso bleibt der Eintrag, wenn das
  Laufwerk mitten im Schreiben abgezogen wird (`JournalWegwerfen`, beim Ausprobieren gefunden).
- **Packen** nutzt denselben ZIP-Schreiber: Bisher blieb bei vollem Laufwerk ein kaputtes ZIP liegen, weil `ClosePack` nichts meldet. Links bleiben beim Packen wie bisher draußen und werden gemeldet, nur „Ordner sichern“ nimmt sie auf.
- **Oberfläche:** Werkzeugleiste, Gruppe „Ordner sichern“ mit Jobs und „Neuer Job …“. Klick sichert sofort, Rechtsklick: Ändern, Sicherungen zeigen, Entfernen.
- **Brief als A4-Blatt:** Textfeld in Blattbreite (210 mm), Ränder wie im Druck, Umbruch bei 165 mm, ringsum abgesetzter Hintergrund; Briefliste schmaler.
- **Reviews (`deepseek-flash`, beide „revise“):** Plan: gleiche Minute und Platzrechnung übernommen, Volume-Kennung im Journal nicht (62 Zufallsbits im Namen + Inode).
  Code: 5 Befunde; übernommen: verschwundener Link, Platz für Linkziele, Inode-Prüfung beim Wegwerfen. Widerlegt durch Gegenprobe: zu langer Name (60 UTF-16-Zeichen sind
  höchstens 180 Bytes), Link als eigener Stand (wird beim Öffnen schon abgelehnt; die Prüfung steht trotzdem drin).
- **Stand:** gebaut und geprüft am 22.12.2026.

## 1.3.0 – Internet-Schnellwahl (23.12.2026)
Bis zu drei Internetseiten, Name und Adresse stellt man in den Einstellungen selbst ein. Klick in der Werkzeugleiste (Gruppe „Internet“) zeigt die
Seite über den Dateifenstern, wie der Brief-Editor, oder in einem eigenen Fenster. Kein Browser: keine Tabs, keine Adresszeile, keine Downloads.

- `src/plattform/webansicht.pbi` (`Wa…`, gebaut und geprüft): genau eine Ansicht. macOS WKWebView, Linux WebKitGTK 4.1, beide **erst zur Laufzeit geladen**
  (`OpenLibrary` beim ersten Öffnen): kein Einfluss auf Start und Speicher, Linux startet auch ohne das Paket. Die Seiten laufen in eigenen Prozessen des
  Systems, unter Linux nur mit Abschottung durch bubblewrap, sonst bleibt die Seite zu. Schließen gibt alles frei.
- **Sperren:** Hauptseite nur `http`/`https`; `file:`, `mailto:` und fremde Schemata werden abgelehnt und gemeldet. Neue Fenster und `window.open` gehen in
  derselben Ansicht auf. Downloads, Hochladen, Kamera, Mikrofon, `alert()` sind aus. Ungültige Zertifikate werden abgelehnt. Keine Brücke von der Seite ins
  Programm (kein Skript-Rückruf, keine eigenen Schemata).
- **Cookies bleiben** (sonst fragt jede Seite jedes Mal neu); Knopf „Cookies und Zwischenspeicher löschen“ in den Einstellungen. In Tests nichts auf der Platte.
- `src/kern/webseiten.pbi` (ohne Oberfläche, Tests): `SeAdresse(roh)` ergänzt `https://`, lässt nur `http`/`https` mit gültigem Rechnernamen durch, lehnt
  Leerzeichen, Steuerzeichen und Zugangsdaten (`name:kennwort@`) ab; `SeRechner(adresse)`; `SeName(name, adresse)`.
- Einstellungen: Liste `Webseiten` (Name, Adresse), `InternetFenster`, Lage des eigenen Fensters. Reiter „Internet“ mit drei Zeilen.
- `src/ui/internet.pbi` (`In…`): `InArt` 0 zu, 1 Hauptfenster, 2 eigenes Fenster. Kopf (selbst gezeichnet): Zurück, Vor, Neu laden, die Seiten als Knöpfe, Titel
  und **immer der Rechnername** (bei `http` mit „unverschlüsselt“), Im Browser öffnen, Eigenes Fenster/Einrasten, Schließen. Darunter die Ansicht; bei Fehlern
  statt ihrer eine Fläche mit Grund. Ein Zeitgeber (250 ms, nur solange offen) liest Titel, Ladestand und Fehler.
- **Wechsel ins eigene Fenster** hängt die Ansicht um, die Seite lädt nicht neu. Reihenfolge: neue Fläche, umhängen, dann alte freigeben.
- **Überdecken:** Dateifenster, Mittelknöpfe und Funktionsknöpfe sind verborgen, solange die Seite im Hauptfenster steht. Solange gilt eine
  Positivliste (`VerdecktSperre`): Alle anderen Menüpunkte und Kürzel sind gesperrt und melden „Erst die Internetseite schließen“. „Aktualisieren“ lädt die Seite neu. Tasten in der Seite erreichen nur die
  Seite. Öffnet man einen Brief, geht die Seite zu; liegt ein ungespeicherter Brief offen, wird erst gefragt. Klick auf einen Ordner in der Seitenleiste schließt die Seite.
- **macOS-Angabe:** `NSAllowsArbitraryLoadsInWebContent`, damit selbst eingetragene `http`-Seiten gehen; gilt nur für die Ansicht, nicht für das Programm.
- **Tests:** Suite für `webseiten.pbi`; `tests/web_pruefen.sh` (eigener Webserver auf 127.0.0.1, beide Systeme); Selbsttest (Öffnen, Überdecken, Umhängen, Schließen,
  Brief-Wechsel); Mausprobe unter Linux; Tempo-Messung; Speicher mit und ohne offene Seite.
- **Review `deepseek-flash`:** Plan „revise“, 3 Befunde: Abschottung Pflicht und Positivliste übernommen, Belastungstest beim Umhängen ergänzt. Code, 5 Befunde: Druckdialog
  unter Linux gesperrt, Abbruch mitten in der Seite lässt den geladenen Teil stehen, Tastaturziel bei Fehlschlag, „Aktualisieren“ gilt der Seite; „Dateien
  hineinziehen“ nachgemessen und widerlegt (kein Teil der Ansicht nimmt etwas an). Der danach entstandene Code (alles beenden, Cookie-Hinweise) ist nur durch eigene Tests geprüft.
