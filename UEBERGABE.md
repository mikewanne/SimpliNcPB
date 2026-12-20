# SimpliNcPB · SimpliNC in PureBasic (Ersatz für die Python-Fassung)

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

## Ziel und Entscheidungen zum Ersatz (Mike, 20.12.2026)
Mike: „ich möchte es genau so bauen und es soll ein Ersatz werden“. Grundlage: `FUNKTIONSLISTE.md` (475 Funktionen
aus dem Python-Code, mit Fundstellen und Abgleich). Abweichungen vom Original nur nach diesen Entscheidungen:
1. **Verschieben auf ein anderes Laufwerk:** wie im Original nur kopieren, die Quelle bleibt. Meldung „Anderes
   Laufwerk: kopiert statt verschoben.“
2. **Sortierung:** natürlich wie im Finder (datei2 vor datei10). Das Original sortiert Zeichen für Zeichen, meinte
   laut Kommentar aber „natürlich“.
3. **Datumsspalte:** Erstellungsdatum wie im Original. Das Änderungsdatum steht im Info-Dialog.
4. **Extras behalten:** Pfeile, Enter, Rücktaste, Tab und die Menüleiste (Über, Einstellungen, Beenden).
Plan: zwei Wochen beide parallel, danach SimpliNC PB im Dock. Die Python-Fassung bleibt als Rückweg im Archiv.
Zorin behält vorerst Python.

## Wissen sichern (Mike, 20.12.2026: „Erkenntnisse und Lösungen gehören ins Wiki“)
Das Wiki ist `~/Projects/Wissen/programmieren/purebasic/`. **Sofort** eintragen, nicht erst am Ende:
- gelöster Fehler → `PROBLEME.md` (Symptom, Ursache, Lösung)
- neue Falle → `FALLSTRICKE.md` mit [Geprüft] und Ausgabe
- im Projekt getesteter, wiederverwendbarer Baustein → `bausteine/` samt Tests, mit Verweis auf dieses Projekt
  (Kandidaten: einstellungen.pbi, orte.pbi `OrtDfAuswerten`, leser.pbi, später die Canvas-Liste)

## Stand (20.12.2026, Version 0.4.0 – Annäherung an das Original nach FUNKTIONSLISTE.md)
- **geprüft und läuft:**
  - 113 PureUnit-Tests grün, darunter Motor 44 (mit Rückgängig) und Einstellungen 8 (mit Übernahme aller
    SimpliNC-Einstellungen).
  - GUI-Selbsttest bestanden. Neu darin: automatisches Aktualisieren und Auspacken direkt in den Zielordner.
- **seit 0.3.0 wie im Original umgebaut:**
  - Konfliktdialog mit Texten wie im Original: Standard „Überspringen“, „Zusammenführen“ bei Ordnern.
  - Fehler-Rückfrage mit Wiederholen, Überspringen und Auftrag abbrechen.
  - Anderes Laufwerk = kopieren, mit Meldung.
  - Packen und Auspacken in den Ordner der anderen Seite, Packdialog mit „Klein“.
  - **Kontextmenü genau wie im Original:**
    - Nur „X“ …, n markierte Einträge …
    - Verschieben nach und Kopieren nach mit Unterordnern, „..“, anderem Fenster, Favoriten und „Anderer Ordner …“
    - Neuer Ordner mit Auswahl, Rückgängig (prüft Gerät und Inode), Löschen, Pfad kopieren
    - Terminal mit Codex, Claude oder Muse (Skripte wie im Original, Terminal oder iTerm2, Agent-Parameter)
    - Neue Datei, Neuer Ordner, Paketinhalt zeigen, Symbolischen Link erstellen
    - Menü ohne Mittelsteg, Sortieren nach
  - .app gilt als App (Doppelklick startet sie). Art, Größe und Datum (Erstellungsdatum) werden wie im Original
    angezeigt.
  - Automatisches Aktualisieren: 2-s-Signatur wie im Original, im Hintergrund alle 10 s; ist der Ordner weg,
    springt die Seite zurück.
  - Der erste Klick ins inaktive Fenster wirkt sofort (acceptsFirstMouse).
  - Ablegen auf Ordnerzeilen und „..“ im selben Fenster; zwischen den Fenstern nur mit der Einstellung.
  - **Einstellungsdialog wie im Original:** 5 Reiter, Abbrechen und Speichern, 5 Farbschemata (von Sonnet). Alle
    Darstellungs-Einstellungen wirken: Ordnerfarbe, fette Namen, kompakt/bequem, Spaltenköpfe, Pfad- und
    Fußzeilen, Mittelsteg und Knopfgröße, Schrift der Seitenleiste, Pfad und Frei-Anzeige im Titel, Schonmodus.
  - Beim ersten Start werden alle SimpliNC-Einstellungen einmalig übernommen.
- **noch offen (Priorität 1/2 aus FUNKTIONSLISTE Abschnitt 11):**
  - federnde Ordner. Der Mac liefert während DragFiles keine Zwischenereignisse, dafür braucht es ein natives
    Drag-Ziel.
  - Drag-Vorschau mit Namen
  - Seitenleisten-Kontextmenü mit Auswerfen
  - Laufwerke live erkennen
  - 3-Fenster-Modus
  - Filterverlauf und -vorschlag
  - Autobreite der Seitenleiste
  - dynamische Fensterhöhen
  - Fehlerprotokoll
  - Statuszeile (Meldungen erscheinen bisher im Titel)
  - Papierkorb-Rückfrage je Datei wie im Original
- **Hinweis:** Läuft eine Instanz aus der PureBasic-IDE (`/tmp/PureBasic.0.app`), meldet die gebaute App zu Recht
  „läuft bereits“, weil die Einzelinstanz-Sperre im Einstellungsordner liegt.

## Start und Prüfen
- Bauen: `./build.sh` → `build/SimpliNC PB.app` (öffnen mit `open "build/SimpliNC PB.app"`)
- Tests: `for f in tests/test_*.pb; do pb test $f; done` · GUI: `./tests/selbsttest.sh` (`--zeigen` hält das Fenster offen, `--zeigen --dialoge` führt Auftragsfenster und Konfliktdialog vor)
- Ereignisse mitschreiben: `SIMPLINC_PB_EREIGNISSE=1`

## Nächste Schritte
1. Mike nimmt ab (Liste oben, vor allem Drag&Drop und Dialoge).
2. Danach ins Dock (Entscheidung 7).

## Verlauf
- 20.12.2026 · Claude + Sonnet · Funktionsliste (475 Funktionen), Umzug nach ~/Projects/SimpliNcPB, 0.4.0 Original-Treue: Konflikt/Fehler/Laufwerk, Kontextmenü, Rückgängig, App-Bündel, Auto-Aktualisieren, Einstellungsdialog (Sonnet), Einstellungen wirksam
- 20.12.2026 · Claude + Sonnet · 3 Motorfehler aus Sonnet-Tests behoben (Symlink-Ziel, unerlaubtes Ersetzen, ZIP-Links + PB-Zählfehler), DragStart gebunden + eigene Mausverfolgung, NFC-Filter, Zeitzone
- 20.12.2026 · Claude + Sonnet · Stufe 2+3 (0.3.0): Systemschicht posix, Auftragsmotor nach DeepSeek-Prüfung (RENAME_EXCL, Byte-Prüfung, Journal, Einzelinstanz), Dialoge, Auftragsfenster, Drag&Drop, Cache, Terminal
- 20.12.2026 · Claude · Stufe 1 (0.1.0) gebaut: Liste, Seitenleiste, Hauptfenster, GUI-Selbsttest, Klicktests; 6 neue Erkenntnisse ins Wiki
- 20.12.2026 · Claude + Sonnet-Helfer · Interview, Plan mit DeepSeek-Prüfung, Kern-Bausteine mit Tests
- 20.12.2026 · Claude · Ordner und Übergabe angelegt, Funktionsumfang von SimpliNC gesichtet (README, 10.133 Zeilen Python).
