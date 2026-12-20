# PureBasic-Test · SimpliNC in PureBasic

## Auftrag (Mike, 20.12.2026, wörtlich)
„sag mir wenn du soweit bist dann bauen wir was erstelle dafür ein verzeichniss/projekte/purebasic test und ich würde
gerne diesen datemanger umgesetzt haben mit allen funktionen“ – dazu ein Bildschirmfoto von SimpliNC 0.5.38
(Python/Qt, `~/Projects/SimpliNC`).

Zweck: erstes echtes PureBasic-Projekt, prüft die neue Kette `pb check/run/build/test` und die Wissensdatenbank
`~/Projects/Wissen/programmieren/purebasic/`.

## Entscheidungen aus dem Interview (20.12.2026, alle wie empfohlen)
1. **Dateilisten selbst gezeichnet** (CanvasGadget): Optik wie SimpliNC, auf Mac und Linux gleich. Dazu gehören die
   orange Dauermarkierung mit Häkchen, der blaue Cursor, der Rahmen der aktiven Seite, das Spaltenziehen und die
   Drag-Vorschau.
2. **Bedienung wie SimpliNC plus Navigationstasten:**
   - Markieren mit Umschalt+Klick oder Umschalt+Ziehen. Aktionen über Knöpfe und Kontextmenü.
   - Zusätzlich Pfeile, Enter zum Öffnen, Backspace für den Ordner darüber, Tab für den Seitenwechsel.
   - Keine Kurzbefehle zum Kopieren oder Löschen.
3. **3 Stufen**, jede endet mit einer lauffähigen App:
   1. Zwei Listen, Navigation, Seitenleiste, Filter, Anordnung, Einstellungen
   2. Kopieren, Verschieben, Papierkorb, Umbenennen und Neu als sichere Hintergrundaufträge mit Konfliktfrage
   3. Drag&Drop, Archive, Cache, Feinschliff
4. **Plattformneutral schreiben**, die Mac-Teile getrennt halten. Gebaut und getestet wird zuerst auf dem Mac, der
   Linux-Build folgt, sobald PureBasic auf Zorin liegt (spätestens Stufe 3).
5. **Name „SimpliNC PB“**, Bundle-ID `de.mikehammerer.simplinc-pb`, Version aus `#VERSION$`, Start bei 0.1.0. Eigene
   Einstellungen; die Python-Fassung bleibt unberührt.
6. **Lesezeichen aus SimpliNC einmalig und nur lesend übernehmen.** Alles andere startet mit Standardwerten.
7. **Ablage:** `build/SimpliNC PB.app` im Projekt. Ins Dock erst nach Mikes Abnahme von Stufe 1.

## Wissen sichern (Mike, 20.12.2026: „Erkenntnisse und Lösungen gehören ins Wiki“)
Das Wiki ist `~/Projects/Wissen/programmieren/purebasic/`. **Sofort** eintragen, nicht erst am Ende:
- gelöster Fehler → `PROBLEME.md` (Symptom, Ursache, Lösung)
- neue Falle → `FALLSTRICKE.md` mit [Geprüft] und Ausgabe
- im Projekt getesteter, wiederverwendbarer Baustein → `bausteine/` samt Tests, mit Verweis auf dieses Projekt
  (Kandidaten: einstellungen.pbi, orte.pbi `OrtDfAuswerten`, leser.pbi, später die Canvas-Liste)

## Stand (20.12.2026, Version 0.1.0 = Stufe 1)
- **geprüft und läuft:**
  - 58 PureUnit-Tests grün: `for f in tests/test_*.pb; do pb test $f; done`.
  - GUI-Selbsttest mit 18 Prüfungen bestanden: `./tests/selbsttest.sh`. Er arbeitet mit einem Wegwerf-Ordner aus
    1000 Dateien, einem Unterordner und einem Link, und mit Wegwerf-Einstellungen.
  - Echte Mausklicks per CGEvent: Klick setzt den Cursor, Umschalt+Klick markiert, Doppelklick öffnet den Ordner.
    Die Fußzeile zeigt dann „2 markiert (2 hier nicht sichtbar)“.
  - Bildschirmfotos dunkel/hell sowie breit (nebeneinander) und schmal (untereinander, untere Leiste zweireihig)
    angesehen.
  - Freier Speicher, Laufwerke, Orte und Favoriten in der Seitenleiste.
- **gebaut, nicht ausprobiert:** Einstellungsfenster (Schrift, Thema, Spalten), Stern-Menü (Favoriten
  hinzufügen/entfernen), Kontextmenü (Im Finder zeigen, Pfad kopieren), Spaltenbreiten ziehen, Teilung am Griff
  ziehen, Tastatur (Pfeile, Enter, Backspace, Tab), Mausrad, Dateien mit dem Standardprogramm öffnen,
  Mac-Datenschutzabfragen bei Schreibtisch/Dokumente/Downloads → **Abnahme durch Mike**.
- **kaputt oder fehlt:**
  - Stufe-2-Funktionen (ausgegraut).
  - Der erste Klick in das inaktive Fenster aktiviert es nur (Mac-Standard).
  - macOS liefert Umlaute in Dateinamen teils zerlegt (NFD). Sortieren und Filter nach Umlauten sind ungeprüft.

## Start und Prüfen
- Bauen: `./build.sh` → `build/SimpliNC PB.app` (öffnen mit `open "build/SimpliNC PB.app"`)
- Tests: `for f in tests/test_*.pb; do pb test $f; done` · GUI: `./tests/selbsttest.sh` (`--zeigen` hält das Fenster offen)
- Ereignisse mitschreiben: `SIMPLINC_PB_EREIGNISSE=1`

## Nächste Schritte
1. Mike nimmt Stufe 1 ab (Liste oben „gebaut, nicht ausprobiert“).
2. Danach Stufe 2: sichere Dateiaktionen (PLAN.md).

## Verlauf
- 20.12.2026 · Claude · Stufe 1 (0.1.0) gebaut: Liste, Seitenleiste, Hauptfenster, GUI-Selbsttest, Klicktests; 6 neue Erkenntnisse ins Wiki
- 20.12.2026 · Claude + Sonnet-Helfer · Interview, Plan mit DeepSeek-Prüfung, Kern-Bausteine mit Tests
- 20.12.2026 · Claude · Ordner und Übergabe angelegt, Funktionsumfang von SimpliNC gesichtet (README, 10.133 Zeilen Python).
