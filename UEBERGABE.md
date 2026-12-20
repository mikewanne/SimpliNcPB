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

## Stand
- geprüft und läuft: Kern-Bausteine mit 58 PureUnit-Tests, alle grün (`for t in tests/test_*.pb; do pb test $t; done`).
  Dazu gehören format, eintraege, pfade und anordnung (Sonnet, 46 Tests) sowie einstellungen und orte (Claude, 12).
- gebaut, nicht ausprobiert: src/kern/leser.pbi (Thread-Leser), src/ui/thema.pbi
- kaputt oder fehlt: alles (noch kein Code)

## Nächste Schritte
1. Recherche zu Fallstricken und Hilfsmitteln abschließen (läuft).
2. Projekt-Interview mit Mike (Umfang, Stufen, Linux, Daten getrennt von SimpliNC).
3. Plan mit DeepSeek-Prüfung, dann bauen.

## Verlauf
- 20.12.2026 · Claude + Sonnet-Helfer · Interview, Plan mit DeepSeek-Prüfung, Kern-Bausteine mit Tests
- 20.12.2026 · Claude · Ordner und Übergabe angelegt, Funktionsumfang von SimpliNC gesichtet (README, 10.133 Zeilen Python).
