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

## Stand (20.12.2026, Version 0.3.0, nur macOS – Mike: „Linux ist noch nicht relevant“)
App 2,7 MB · 4.828 Zeilen PureBasic · 1.906 Zeilen Tests.
- **geprüft und läuft:**
  - **111 PureUnit-Tests grün:** Kern 58, Systemschicht 9, Rauchtest 1 und Auftragsmotor 43 (von Sonnet, deckte 3
    echte Fehler auf, alle behoben).
  - **GUI-Selbsttest mit 30 Prüfungen** (`./tests/selbsttest.sh`): Navigation, Sortierung, Filter, Korb, Anordnung,
    Einstellungen, Cache, Kopieren, Konflikt, Verschieben, Papierkorb, Packen, Auspacken, keine Reste.
  - **Echte Mausereignisse:** Klick, Umschalt+Klick, Doppelklick, Umschalt+Ziehen-Markieren, Start eines Datei-Drags.
  - **Bildschirmfotos:** alle Ansichten, Auftragsfenster, Konfliktdialog.
- **gebaut, nicht ausprobiert (Abnahme durch Mike):**
  - **Ablegen** bei Drag&Drop, zwischen den Seiten und vom Finder. Künstliche Mausereignisse lösen auf dem Mac kein
    Ablegen aus, das ist im Wiki dokumentiert.
  - Spaltenbreiten und Teilung ziehen (über die neue eigene Mausverfolgung).
  - Dialoge per Hand (Umbenennen, Neu, Info, Packen, Beenden mit Aufträgen, Stopp, Endgültig löschen), RAR,
    Einstellungsfenster, Stern- und Kontextmenü, Tastatur, Datenschutzabfragen.
- **kaputt oder fehlt:**
  - Der erste Klick in das inaktive Fenster aktiviert nur.
  - Kein eigenes Drag-Vorschaubild.
  - Keine SMB-Lesezeichen.
  - TAR-Archive mit Links sind ungeprüft (Link-Erkennung gibt es nur für ZIP).

## Start und Prüfen
- Bauen: `./build.sh` → `build/SimpliNC PB.app` (öffnen mit `open "build/SimpliNC PB.app"`)
- Tests: `for f in tests/test_*.pb; do pb test $f; done` · GUI: `./tests/selbsttest.sh` (`--zeigen` hält das Fenster offen, `--zeigen --dialoge` führt Auftragsfenster und Konfliktdialog vor)
- Ereignisse mitschreiben: `SIMPLINC_PB_EREIGNISSE=1`

## Nächste Schritte
1. Mike nimmt ab (Liste oben, vor allem Drag&Drop und Dialoge).
2. Danach ins Dock (Entscheidung 7).

## Verlauf
- 20.12.2026 · Claude + Sonnet · 3 Motorfehler aus Sonnet-Tests behoben (Symlink-Ziel, unerlaubtes Ersetzen, ZIP-Links + PB-Zählfehler), DragStart gebunden + eigene Mausverfolgung, NFC-Filter, Zeitzone
- 20.12.2026 · Claude + Sonnet · Stufe 2+3 (0.3.0): Systemschicht posix, Auftragsmotor nach DeepSeek-Prüfung (RENAME_EXCL, Byte-Prüfung, Journal, Einzelinstanz), Dialoge, Auftragsfenster, Drag&Drop, Cache, Terminal
- 20.12.2026 · Claude · Stufe 1 (0.1.0) gebaut: Liste, Seitenleiste, Hauptfenster, GUI-Selbsttest, Klicktests; 6 neue Erkenntnisse ins Wiki
- 20.12.2026 · Claude + Sonnet-Helfer · Interview, Plan mit DeepSeek-Prüfung, Kern-Bausteine mit Tests
- 20.12.2026 · Claude · Ordner und Übergabe angelegt, Funktionsumfang von SimpliNC gesichtet (README, 10.133 Zeilen Python).
