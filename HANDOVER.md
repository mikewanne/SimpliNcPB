# HANDOVER · SimpliNcPB (Kurz-Einstieg)

Die **vollständige Übergabe** steht in [`UEBERGABE.md`](UEBERGABE.md). Dort findest du Auftrag, Entscheidungen, Stand,
alle offenen Punkte, Sackgassen und den Verlauf. Diese Datei ist nur der Einstieg, damit es keine zwei Stände gibt.

**In dieser Reihenfolge lesen:**
1. `UEBERGABE.md`
2. `FUNKTIONSLISTE.md`: das Soll, 475 Funktionen des Python-Originals mit Fundstellen
3. `git log --oneline | head -20`
4. Wiki `~/Projects/Wissen/programmieren/purebasic/README.md`, `PROBLEME.md`, `FALLSTRICKE.md`

**Stand 20.12.2026:**
- Version 0.4.5, nur macOS. App: `./SimpliNC PB.app`, Bau: `./build.sh`.
- Prüfung: 128 Tests (`for f in tests/test_*.pb; do pb test $f; done`) und `./tests/selbsttest.sh`, alles grün.
- **Erste Aufgabe:** den Abgleich in FUNKTIONSLISTE Abschnitt 11 für 0.4.0 neu machen und dann die Punkte nach
  Priorität abarbeiten. Federnde Ordner und Drag-Vorschau zuerst, danach Statuszeile, Seitenleiste und Filter.

**Regeln:**
- Tests nie mit echten Daten.
- Am Kopiermotor (`src/kern/auftraege.pbi`) nur mit Tests und DeepSeek-Prüfung arbeiten.
- Neue Erkenntnisse sofort ins Wiki, danach `wissen-sichern` aufrufen.
- Commit je Schritt, nie pushen ohne Auftrag.
