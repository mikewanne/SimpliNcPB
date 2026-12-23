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

### Todo, in dieser Reihenfolge (Mike, 23.12.2026) – noch nichts davon gebaut
1. **Internet-Schnellwahl in den Werkzeugen**
   - [ ] Höchstens **3 Seiten**, Name und Adresse stellt man in den Einstellungen selbst ein.
   - [ ] Überdeckt die Dateifenster wie der Brief-Editor und lässt sich als eigenes Fenster lösen.
   - [ ] Zurück, Neu laden, „Im Browser öffnen“. Keine Tabs, keine gespeicherten Passwörter, keine Downloads.
   - [ ] Lädt erst beim Anklicken, wird beim Schließen ganz entladen. Arbeitsspeicher vorher und nachher messen.
   - [ ] Linux braucht WebKitGTK: prüfen, ob es da ist, sonst anbieten.
2. **Aufräumen und Optimieren in den Werkzeugen (macOS und Linux)**
   - [ ] **Aufräumen:** Zwischenspeicher, Protokolle, alte Installationsdateien mit Größe anzeigen; man hakt an, dann in den Papierkorb. Nie automatisch.
   - [ ] **Programme:** Größe und letzte Benutzung, Entfernen samt Resten (zugeordnet über die Bundle-ID, nicht über den Namen).
   - [ ] **Schneller machen:** Schalter für **Siri, Spotlight und Animationen**, dazu Autostart. Grund: Das System fühlt sich damit schneller an.
     Jeder Schalter zeigt den jetzigen Zustand und lässt sich zurückstellen.
   - [ ] Vor dem Bau klären: welche Schalter macOS einem Programm erlaubt und welche nur über die Systemeinstellungen gehen;
     was ohne Spotlight nicht mehr geht (Suche im System und in Mail) und beim Schalter dazuschreiben.
   - [ ] Linux: Paket-Zwischenspeicher, Systemprotokoll, ungenutzte Flatpak-Laufzeiten nur anzeigen und einzeln bestätigen. Vorschläge der
     Paketverwaltung nie ungesehen übernehmen: Sie enthielten im Versuch auch benutzte Pakete. `flatpak uninstall --unused` hat keinen Probelauf.
   - [ ] Löschen und Systemschalter sind Hochrisiko: Plan-Review vor dem Code, Tests nur auf Wegwerf-Ordnern.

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
