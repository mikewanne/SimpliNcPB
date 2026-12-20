# SimpliNC 0.5.38 – vollständige Funktionsliste als Vorlage für den PureBasic-Nachbau

Stand: 20.12.2026 · Quelle: Code von `~/Projects/SimpliNC` (`simplinc.py`, `ui/*.py`, `core/*.py`, Startskripte; 10.224 Zeilen), README nur ergänzend · Nur gelesen, im Python-Projekt nichts geändert.
Abgleich am Ende (Abschnitt 11) gegen die PureBasic-Fassung 0.3.0 in `~/Projects/PureBasic-Test` (`simplinc_pb.pb`, `src/ui/*.pbi`, `src/kern/*.pbi`, `UEBERGABE.md`).

## Lesehilfe

- Jede Funktion hat eine feste ID: **F-** Hauptfenster (`ui/mainwindow.py` bis Z. 1311, `buttonbar.py`, `heightfit.py`, `taskbar.py`) · **P-** Dateiliste (`ui/panel.py`, `ui/filemodel.py`) · **M-** Menüs · **A-** Aktionen · **H-** Hintergrund/Lebenszyklus (`ui/mainwindow.py` ab Z. 1312) · **S-** Seitenleiste · **E-** Einstellungsdialog · **D-** Dialoge und Darstellung (`ui/sidebar.py`, `ui/dialogs.py`, `ui/appearance.py`) · **K-** Kern (`core/*.py`, `simplinc.py`, Bau). Die Nummern sind in Themenblöcken vergeben und laufen nicht lückenlos durch.
- Texte in „…“ sind wörtlich aus dem Code. Einstellungsschlüssel stehen als `schluessel` mit Standardwert aus `core/settings.py`. Maße sind logische Qt-Pixel.
- **OFFEN:** steht dort, wo der Code keine eindeutige Antwort gibt. Nichts davon ist geraten.
- Querverweise: Das Kontextmenü der Seitenleiste steht in S-14 (Abschnitt 4), der Beenden-Dialog bei laufenden Aufträgen in H-25 bis H-27 (Abschnitt 8), die Auftragsanzeige im Titel in F-60/F-66 (Abschnitt 1), die vollständige Schlüsseltabelle am Ende von Abschnitt 7.

## Eigenheiten des Originals, die beim Nachbau eine Entscheidung brauchen

Diese Punkte haben die Leser im Code gefunden und, wo nötig, nachgeprüft. Der Nachbau muss für jeden entscheiden, ob er das Original genau so übernimmt:

1. **Verschieben auf ein anderes Laufwerk kopiert nur** (K-31, K-17, H-12): Die Quelle bleibt liegen, der Titel wechselt zu „Kopiere …“, die Statuszeile meldet „Anderes Laufwerk: kopiert statt verschoben.“ (nachgeprüft in `core/fsops.py:717-757`). Die PB-Fassung löscht die Quelle dagegen nach dem Kopieren.
2. **Keine natürliche Zahlensortierung** (P-30, K-111): Der Kommentar in `core/formats.py:15` verspricht „Ziffern natürlich“, der Code nutzt nur `locale.strxfrm(casefold)` (nachgeprüft). Die PB-Fassung sortiert natürlich.
3. **Konfliktdialog**: Standardknopf ist „Überspringen“. Bei Ordner gegen Ordner heißt der dritte Knopf „Zusammenführen“ (D-06). Esc liefert „Überspringen“ samt angehaktem „für alle“, das Fenster-X liefert „Überspringen“ ohne „für alle“ (D-10).
4. **Datumsspalte** zeigt das Erstellungsdatum (btime), sonst das Änderungsdatum (P-16). Die **Art-Spalte** zeigt die Endung klein, ohne Endung „Datei“, bei Apps „App“ (P-12). Ordner haben in der Größenspalte „?“ (P-14).
5. **Packen** legt das ZIP im Ordner des **anderen** Fensters an (A-17, D-03). **Auspacken** packt **direkt** in den Ordner des anderen Fensters aus, ohne Unterordner (A-18, K-62). Ein Fehler beendet den ganzen Auspack-Auftrag (K-72).
6. Unbenutzte Schlüssel: `confirm_overwrite_default` (K-25), `sidebar_width` (Altwert, F-111). Die Themenfarben `mark`/`mark_text` werden nicht benutzt, die Markierung ist fest RGBA(245,158,11,215) mit Text #1a1206 (D-22).
7. **Einzelinstanz** gibt es nur über `LSMultipleInstancesProhibited` im Bundle, im Code nicht (K-118).
8. Kleinere Fehler im Original: Die Pfadanzeige macht aus `/Users/x2` „~2“ (P-03). Bei ausgeblendeten Spaltenköpfen passt sich die Namensspalte nicht mehr an (P-24). Im Zwei-Fenster-Modus heißt das rechte Fenster in Menüs „Fenster 3“ (Abschnitt 3, Vorbemerkungen). Eine von Hand gezogene Seitenleistenbreite springt nach 30 ms zurück (F-113).
9. Es gibt keine Menüleiste und keine Tastenkürzel außer Return/Enter, Rücktaste und dem Verschlucken von Leertaste/Einfg (F-09, P-60). Markiert wird nur mit Umschalt + linker Maus (P-47).


## 1. Hauptfenster & Layout

### Grundgerüst und Startablauf des Hauptfensters

- **F-01 Startreihenfolge (Konstruktor)** – Ablauf exakt in dieser Reihenfolge: (1) Verzeichnis-Cache, Auftragsverwaltung (`TaskManager`), Fehlerprotokoll anlegen (`error_logging`, Standard: False); `manager.set_gentle(gentle_operations)` (Standard: False); `manager.interactive_errors = True`. (2) Spalten-Speicher-Timer anlegen (F-40). (3) Fenstertitel „SimpliNC {VERSION}“. (4) Statuszeile anlegen, aber unsichtbar (F-06). (5) Einmalig installierte CLI-Agenten-Terminals ermitteln (Details: Teil B). (6) Oberfläche bauen (F-02). (7) Fehler-Signal jedes Panels ans Fehlerprotokoll. (8) Panel-Poll-Timer und Laufwerks-Poll-Timer starten (F-41, F-42). (9) Rückkehr in die App abonnieren (F-48). (10) Auftrags-Signale (hinzugefügt, Fortschritt, fertig, geändert) an F-60 hängen, F-60 einmal ausführen. (11) Erscheinungsbild anwenden (F-70). (12) Systemfarbschema-Wechsel abonnieren (F-71). (13) Spaltenbreiten-Migrationen: erst F-93 (Datum), dann F-95 (Art), dann F-94 (Wiederherstellen). (14) Geometrie-, Layout- und Höhen-Timer anlegen (F-43–F-45). (15) Geometrie wiederherstellen (F-07). (16) `_sync_panel_layout(force=True)` (F-21). (17) Cache-Leerlauf-Timer anlegen (F-46); Auftrag-gestartet-Signal hängt Cache-Pflege aus und setzt Panel-Refresh aus (Teil B). (18) `show_hidden` (Standard: False) auf alle drei Panels. (19) Sortierung anwenden (F-99). (20) Startpfade setzen: links `left_path`, Mitte `middle_path`, rechts `right_path` (Standard je: Benutzer-Home), jeweils durch F-100 geprüft. (21) `active_side` (Standard: "left"; "right" → rechtes, "middle" → mittleres, alles andere → linkes Panel) per Ein-Schuss-Timer 0 ms aktivieren, ohne Speichern (F-80 mit save=False). Fundstelle: `ui/mainwindow.py:73`.

- **F-02 Grundaufbau des Fensterinhalts** – Wurzel-Widget mit horizontalem Layout, Ränder links/oben/rechts/unten = 6/4/6/4 px, Abstand 4 px. Darin genau ein horizontaler Seitenleisten-Splitter (Streckfaktor 1) mit zwei Teilen: [0] Seitenleiste, [1] Inhaltsbereich. Inhaltsbereich: vertikales Layout, Ränder 0, Abstand 4 px; oben der Panel-Container (Streckfaktor 1), darunter die Funktionsleiste (F-30). Der Panel-Container hat ein horizontales Layout (Ränder 0, Abstand 0) mit dem Panel-Splitter (Streckfaktor 1); Container und Panel-Splitter dehnen sich in beide Richtungen. Drei Panels werden immer erzeugt: „left“, „middle“, „right“ (gemeinsamer Verzeichnis-Cache). Jedes Panel steckt in einer eigenen Hülle („panelWrap“, vertikales Layout, Ränder 2/2/2/2 px, Eigenschaft `activePanel` = False). Anfangs aktives Panel: links. Fundstelle: `ui/mainwindow.py:210`.

- **F-03 Seitenleisten-Splitter** – Ausrichtung horizontal, Objektname „sidebarSplit“, Teile nicht zusammenklappbar, Griffbreite 6 px, Streckfaktor Leiste 0, Inhalt 1. Tooltip des Griffs: „Die Breite passt sich automatisch an die Einträge an“. Griff verschoben → F-113. Doppelklick auf den Griff → F-111 (Breite an Inhalt). Seitenleisten-Signal „Breite wird gebraucht“ → startet Timer F-47 (30 ms). Fundstelle: `ui/mainwindow.py:239`.

- **F-04 Signalverdrahtung Seitenleiste → Fenster** – Ort aktiviert → Ort im aktiven Panel öffnen (Teil B). Lesezeichen abgelegt / entfernt / umsortiert, Auswerfen angefordert → Teil B. Orte umsortiert → `sidebar_places_order` (Standard: []) = Liste der Pfade, sofort gespeichert. Filtertext geändert → `aktivesPanel.set_name_filter(text)`. Filter mit Return bestätigt → F-108. Filter „übernommen“ (committed) → F-106. Datenquellen der Leiste: `bookmarks` (Standard: []), `sidebar_places_order`, `filter_history` (Standard: []). Fundstelle: `ui/mainwindow.py:216`.

- **F-05 Signalverdrahtung je Panel** – Für jedes der drei Panels: aktiviert → F-80; Pfad geändert → F-84 und F-24 (Höhen-Anpassung planen); Datei öffnen → Teil B; Kontextmenü → Teil B; Spaltenbreiten geändert → F-90; Namensfilter geändert → F-107 und F-24; Namensfilter „gemerkt“ → F-106; Drop angefordert (Pfade, Quelle, verschieben?, Zielordner) → Auftrag einreihen mit diesem Panel als Ziel (Teil B). Fundstelle: `ui/mainwindow.py:312`.

- **F-06 Statuszeile nur bei Meldung** – Die Statuszeile ist standardmäßig unsichtbar; sie wird genau dann sichtbar, wenn ihr Meldungstext nicht leer ist, und verschwindet wieder, sobald die Meldung leer wird (Begründung im Code: sonst dauerhaft ca. 22 px unter der Funktionsleiste belegt). Fundstelle: `ui/mainwindow.py:130`.

- **F-07 Fenstergeometrie laden/speichern** – Laden: Ist `window_geometry` (Standard: "") nicht leer, wird die Base64-kodierte Qt-Geometrie wiederhergestellt; sonst Fenstergröße 1280 × 760 px. Speichern: aktuelle Geometrie Base64 nach `window_geometry`, sofort gespeichert; ausgelöst entprellt über Timer F-43 (600 ms) bei jeder Größenänderung und jeder Verschiebung sowie direkt beim Schließen. OFFEN: Das Format ist Qt-intern (saveGeometry); für PureBasic braucht es ein eigenes Format (z. B. x, y, Breite, Höhe, maximiert). Fundstelle: `ui/mainwindow.py:2351`, `ui/mainwindow.py:2368` (Bereich Teil B, hier nur wegen Layout aufgeführt).

- **F-08 Fensterereignisse, die das Layout anstoßen** – Größenänderung: F-26 (Aktions-Abstand) sofort, Geometrie-Timer F-43, Seitenleisten-Timer F-47 und – nur wenn gerade kein Layoutwechsel läuft – Layout-Timer F-44 starten. Verschieben: Geometrie-Timer und Layout-Timer starten. Erstes Anzeigen: einmalig das Signal „Bildschirm gewechselt“ des Fensters abonnieren (→ F-23); Titel neu aufbauen (F-60, weil erst jetzt die Sichtbarkeit der Seitenleiste stimmt); Layout-Timer mit 0 ms starten. Fundstelle: `ui/mainwindow.py:2358`, `ui/mainwindow.py:2372`, `ui/mainwindow.py:2383`.

- **F-09 Keine Menüleiste, keine Tastenkürzel in diesem Bereich** – In `ui/mainwindow.py` Zeilen 1–1311 werden weder Menüleiste noch QAction mit Tastenkürzel noch QShortcut angelegt. Alle Knöpfe der Mittelleiste und Funktionsleiste sind laut Tooltip „nur Mausbedienung“. Tastatur-Bedienung liegt in den Panels (Teil panel.py). Fundstelle: `ui/mainwindow.py:1-1311` (geprüft per Volltext).

### Panelzahl und sichtbare Panels

- **F-10 Wirksame Panelzahl (effective_panel_count)** – `panel_count` (Standard: 2) als Ganzzahl lesen; nicht lesbar oder nicht in {1, 2, 3} → 2. Ist das Ergebnis 3, die aktuelle Anordnung aber nicht „untereinander“ (vertikal) → 2. Sonst Ergebnis. Also: 3 Fenster nur gestapelt; nebeneinander höchstens 2. Fundstelle: `ui/mainwindow.py:422`.

- **F-11 Sichtbare Panels (visible_panels)** – Wirksame Zahl 1 → nur das aktive Panel (falls keines der drei aktiv: links). Zahl 3 → [links, Mitte, rechts] (Anzeige oben, Mitte, unten). Zahl 2 → [links, rechts]; das mittlere Panel ist dann unsichtbar. Fundstelle: `ui/mainwindow.py:438`.

- **F-12 Splitter neu aufbauen (_rebuild_split)** – Sollreihenfolge: sichtbare Panels in obiger Reihenfolge; ist `show_action_bar` (Standard: True) an, steht die Mittelleiste direkt nach dem ersten sichtbaren Panel (Standard: [links, Mittelleiste, rechts]; bei 3: [oben, Mittelleiste, Mitte, unten]; bei 1: [aktives, Mittelleiste]). Ist das aktive Panel nicht sichtbar, wird zuerst das erste sichtbare Panel aktiv gemacht (F-80, mit Speichern). Weicht die Ist-Reihenfolge ab, werden alle Teile ausgehängt/versteckt und in Sollreihenfolge neu eingehängt und gezeigt; unsichtbare Panels sind ausgehängt (nicht nur versteckt). Sichtbarkeit der Hüllen und der Mittelleiste wird immer gesetzt. Streckfaktor: Mittelleiste 0, Panels 1. Während des Umbaus gilt „Layout wird geändert“ (Sperre gegen Rückkopplung). Fundstelle: `ui/mainwindow.py:466`.

- **F-13 Ein-Fenster-Modus: nächstes Panel (_cycle_single_panel)** – Aktiviert F-82 (`_other`). Bei einem sichtbaren Panel ist die Reihenfolge links → Mitte → rechts → links (zyklisch über alle drei, auch das mittlere). Beim Wechsel des aktiven Panels im Ein-Fenster-Modus wird der Splitter neu gebaut, damit das neue aktive Panel angezeigt wird (F-80). Wer F-13 auslöst, steht in Teil B/panel. Fundstelle: `ui/mainwindow.py:1121`.

### Anordnung neben-/untereinander

- **F-20 Grenzwerte für die Anordnung (_layout_width_thresholds)** – Ohne Dateisystem-Zugriff, nur aus den Schriftmetriken der Dateiliste des linken Panels (`m` = Metriken, `adv(t)` = Textbreite in logischen Pixeln):
  `name = adv("MMMMMMMMMMMMMMMMMM")` (18 × M);
  `kind = max(56, adv("DIR") + 18)`, nur wenn `show_column_art` (Standard: True), sonst 0;
  `size = max(92, adv("999,9 GB") + 18)`, nur wenn `show_column_size` (Standard: True), sonst 0;
  `date = max(154, adv("00.00.00, 00:00") + 18)`, nur wenn `show_column_date` (Standard: True), sonst 0;
  `panel = name + kind + size + date + 28`;
  `narrow = 2 × panel + 72`;
  `wide = narrow + max(64, 4 × adv("M"))`.
  Rückgabe (narrow, wide). Fundstelle: `ui/mainwindow.py:505`.

- **F-21 Anordnung bestimmen (_sync_panel_layout)** – Läuft gerade ein Layoutwechsel → nichts tun. Sonst: (a) Gibt es eine manuelle Sitzungs-Anordnung (F-27), gilt diese. (b) Sonst, wenn `auto_fit_portrait_width` (Standard: True; Bedeutung „schmale Fenster stapeln“) aus ist → immer nebeneinander. (c) Sonst Hysterese: ist die aktuelle Anordnung „untereinander“, gilt Schwelle `wide`, sonst `narrow` (F-20); Fensterbreite `< Schwelle` → untereinander, sonst nebeneinander. Danach: Anordnung anwenden (F-22, mit dem übergebenen force), Splitter neu bauen (F-12), Aktions-Abstand (F-26), Höhen-Anpassung (F-25) direkt. Auslöser: Layout-Timer F-44 (Größe, Verschiebung, Bildschirmwechsel, Anzeigen, Ende von F-70), Start (force), Layout-Knopf (force), nach Einstellungen (force). Fundstelle: `ui/mainwindow.py:526`.

- **F-22 Anordnung anwenden (_apply_panel_orientation)** – Nur „nebeneinander“ oder „untereinander“ zulässig. Gleiche Anordnung ohne force → nichts. Wechselt die Anordnung von einer bekannten auf eine andere, werden vorher die aktuellen Splittergrößen gespeichert (F-53). Dann unter Layout-Sperre:
  1. Anordnung merken, Panel-Splitter umstellen, Splitter-Mindestgröße 0 × 0, Höchstgröße unbegrenzt (16 777 215), in beide Richtungen dehnend.
  2. **Nebeneinander:** Fenster-Mindestbreite 320 px. Mittelleiste als senkrechte Spalte (Layout oben→unten), feste Breite `action_extent = Breite des Layout-Knopfs + 8` (groß: 42 + 8 = 50 px, klein: 32 + 8 = 40 px), Höhe frei (0 … unbegrenzt), horizontal fest/vertikal dehnend. Die drei Trennlinien (vor Papierkorb, vor Zahnrad, vor Navigation) werden waagerechte Linien: Höhe fest 1 px, Breite dehnend.
  3. **Untereinander:** Fenster-Mindestbreite 320 px, Splitter-Mindestbreite 0. Mittelleiste als waagerechte Zeile (Layout links→rechts), Breite frei, feste Höhe `action_extent = Höhe des Layout-Knopfs + 6` (groß: 40 + 6 = 46 px, klein: 32 + 6 = 38 px), horizontal dehnend/vertikal fest. Trennlinien werden senkrechte Linien: Breite fest 1 px, Höhe dehnend.
  4. Splitter neu bauen (F-12). Gespeicherte Panelgrößen holen (F-52) für die Zahl sichtbarer Panels. Splittergrößen setzen: Mittelleiste = `action_extent`, Panels der Reihe nach aus der gespeicherten Liste, fehlende Werte = 1.
  5. Layouts neu berechnen; Splitter-Geometrie direkt auf die Innenfläche des Containers ziehen (Qt-Workaround, keine Mindestbreite daraus).
  6. F-26, F-62 (Beschriftungen), F-28 (Layout-Knopf), Orte-Knopf-Tooltip (F-64) aktualisieren.
  Fundstelle: `ui/mainwindow.py:706`.

- **F-23 Bildschirmwechsel** – Wechselt das Fenster auf einen anderen Bildschirm (Signal des nativen Fensters, ab dem ersten Anzeigen abonniert), wird nur der Layout-Timer F-44 (120 ms) gestartet; Entscheidung dann über F-21 anhand der neuen Fensterbreite/Schriftmetrik. Fundstelle: `ui/mainwindow.py:523`.

- **F-27 Layout-Knopf umschalten (_toggle_panel_layout)** – Setzt eine manuelle Anordnung nur für diese Sitzung: aktuell untereinander → nebeneinander, sonst → untereinander. Layout-Timer stoppen, F-21 mit force. Die manuelle Anordnung wird nicht gespeichert; sie gilt bis Programmende oder bis im Einstellungsdialog `auto_fit_portrait_width` geändert wird (F-72). Solange sie gesetzt ist, ändert die Fensterbreite die Anordnung nicht mehr. Fundstelle: `ui/mainwindow.py:623`.

- **F-28 Layout-Knopf Beschriftung (_update_layout_button)** – Aktuell untereinander: Text/Tooltip/Barrierefrei-Name „Nebeneinander anzeigen“, Symbol „layout-horizontal“. Sonst: „Untereinander anzeigen“, Symbol „layout-vertical“. Barrierefreie Beschreibung: „{Text} · manuelle Anordnung für diese Sitzung, nicht gespeichert. Neustart oder Änderung der Breitenautomatik setzt sie zurück.“ Der Knopf zeigt nur das Symbol (kein Text). Objektname „layoutToggleBtn“. Fundstelle: `ui/mainwindow.py:631`.

### Splittergrößen

- **F-50 Schlüssel je Anordnung** – Nebeneinander, 2 Panels: `splitter_sizes_landscape` (Standard: []). Untereinander, 2 Panels: `splitter_sizes_portrait` (Standard: []). 3 Panels (nur untereinander): `splitter_sizes_3_portrait` (Standard: [], Reihenfolge oben, Mitte, unten). Altwert `splitter_sizes` (Standard: [], aus 0.2.x) nur für Migration nebeneinander. Die Mittelleiste ist nie in den gespeicherten Listen. Fundstelle: `ui/mainwindow.py:643`.

- **F-51 Gültigkeitsprüfung** – Gültig ist eine Liste genau der erwarteten Länge (2 bzw. 3), deren Elemente alle Ganzzahlen > 0 sind. Fundstelle: `ui/mainwindow.py:649`.

- **F-52 Gespeicherte Größen holen (_saved_panel_sizes)** – Anzahl 3: `splitter_sizes_3_portrait` wenn gültig, sonst [1, 1, 1]. Anzahl 1 (oder sonst ≠ 2): [1]. Anzahl 2: Schlüssel je Anordnung (F-50) wenn gültig; sonst, nur nebeneinander, Altwert `splitter_sizes` wenn gültig – dann sofort in `splitter_sizes_landscape` kopiert und gespeichert; sonst [1, 1] (gleich große Teile, Qt verteilt proportional). Fundstelle: `ui/mainwindow.py:653`.

- **F-53 Aktuelle Größen speichern (_save_current_splitter_sizes)** – Nicht speichern, wenn: Anordnung noch unbekannt; automatische Höhen (F-25) aktiv sind (das sind keine Nutzerhöhen); weniger als 2 Panels sichtbar; irgendein sichtbares Panel Größe ≤ 0 hat. Sonst die Größen der sichtbaren Panel-Hüllen (ohne Mittelleiste) in Panel-Reihenfolge: bei 3 sichtbaren nach `splitter_sizes_3_portrait`, sonst nach dem Schlüssel der aktuellen Anordnung; sofort gespeichert. Auslöser: Nutzer zieht einen Splittergriff (nur wenn kein Layoutwechsel läuft), vor jedem Anordnungswechsel (F-22), vor dem Neuanwenden bei geänderter Knopfgröße (F-70), beim Schließen. Fundstelle: `ui/mainwindow.py:684`, `ui/mainwindow.py:702`.

- **F-54 Panelgrößen ohne Mittelleiste (_panel_wrap_sizes)** – Ordnet jedem eingehängten Panel seine aktuelle Splittergröße (Breite bzw. Höhe) zu; Mittelleiste wird ausgelassen. Fundstelle: `ui/mainwindow.py:673`.

### Höhen-Anpassung gestapelter Panels (Entwickler-Option)

- **F-24 Höhen-Anpassung planen** – Ist F-25 aktiv, startet ein Pfad- oder Filterwechsel eines Panels den Timer F-45 (250 ms). Aktiv heißt: `auto_fit_panel_heights` (Standard: False) an UND Anordnung untereinander UND mindestens 2 sichtbare Panels. Fundstelle: `ui/mainwindow.py:544`, `ui/mainwindow.py:550`.

- **F-25 Höhen nach Inhalt (_fit_panel_heights)** – Nur wenn aktiv (F-24) und kein Layoutwechsel läuft. Ist eine Maustaste gedrückt oder läuft in einem Panel ein Ziehvorgang → Timer F-45 neu starten und abbrechen (nie mitten im Klick/Doppelklick). Lädt irgendein sichtbares Panel noch → abbrechen (Pfad-geändert-Signal stößt später erneut an). Je sichtbarem Panel: `size` = aktuelle Splitterhöhe der Hülle, `viewport` = Höhe des Listenbereichs; ist eins davon ≤ 0 → abbrechen. `rows` = Zeilenzahl; `rowHeight` = Höhe der Zeile 0, bei leerer Liste die Standard-Zeilenhöhe. Bedarf `need = size − viewport + (max(rows, 1) + 2) × rowHeight` (2 = SPARE_ROWS, Leerzeilen unter dem letzten Eintrag). Basis = gespeicherte Nutzerhöhen untereinander (F-52) für die Zahl sichtbarer Panels; Gesamt = Summe der aktuellen Höhen. Ziel = F-29. Weicht kein Ziel um mehr als 2 px vom Ist ab → nichts tun (kein Zittern). Sonst Splittergrößen setzen (Mittelleiste unverändert) unter Layout-Sperre; dabei wird nicht gespeichert. Fundstelle: `ui/mainwindow.py:554`.

- **F-29 Verteilungsrechnung (fit_panel_heights / scale_sizes)** – Eingaben: Bedarfe `needs`, Basis `base`, Gesamthöhe `total`. Leere Liste, `total ≤ 0` oder Längen verschieden → lauter Nullen. Bedarfe auf min. 1 begrenzen. Skalierung: `base_i = max(1, base_i)`, `s_i = total × base_i ÷ Σbase` (ganzzahlig abgerundet), Rundungsrest `total − Σs` dem letzten Element zuschlagen. Dann `carry = 0`; von oben nach unten: `s_i += carry; carry = 0; wenn s_i > need_i: carry = s_i − need_i; s_i = need_i`. Danach von unten nach oben, solange `carry > 0`: `take = min(carry, max(0, need_i − s_i)); s_i += take; carry −= take`. Restliches `carry` dem untersten Panel zuschlagen. Fundstelle: `ui/heightfit.py:7`, `ui/heightfit.py:10`, `ui/heightfit.py:19`.

### Mindestgrößen und Aktions-Abstand

- **F-26 Aktions-Abstand und Mindestbreite (_fit_action_spacing)** – Ist `show_action_bar` aus: Fenster-Mindestbreite 320 px (nur setzen, wenn abweichend), fertig. Sonst Grund-Abstand der Mittelleiste 5 px. Nur bei Anordnung untereinander:
  `fixed = Σ Breite(3 Hauptknöpfe + 7 Hilfsknöpfe) + 19 + Layoutrand links (3) + rechts (3)` (die 19 = 4 Abstände × 4 px + 3 Trennlinien × 1 px);
  `extra = Mindestbreite der Seitenleiste + Griffbreite (6)`, nur wenn die Seitenleiste sichtbar ist, sonst 0;
  `minimum = max(320, fixed + Wurzelrand links (6) + rechts (6) + extra)` → als Fenster-Mindestbreite setzen (nur wenn abweichend). Beispiel große Knöpfe ohne Leiste: 10 × 42 + 19 + 6 + 12 = 457 px.
  `available` = Innenbreite des Panel-Containers; `spacing = max(0, min(5, (available − fixed) ÷ 11))` (ganzzahlig; 11 = Knopfzahl + 1). Abstand der Mittelleiste = `spacing`. Nebeneinander bleibt er 5 px. Die Knöpfe werden nie verkleinert, nur der Zwischenraum. Auslöser: jede Fenstergrößenänderung, Anordnungswechsel, Seitenleiste verschoben/angepasst, F-21. Fundstelle: `ui/mainwindow.py:600`.

### Mittelleiste (primäre Aktionen)

- **F-30a Mittelleiste Aufbau und Reihenfolge** – Objektname „primaryActionBar“, Box-Layout, Ränder links/oben/rechts/unten = 3/2/3/2 px, Abstand 5 px (F-26). Elemente in Reihenfolge (oben→unten nebeneinander-Modus bzw. links→rechts im Stapelmodus):
  1. Dehnung 1
  2. Stopp-Knopf (F-31)
  3. Hauptknopf „Kopieren“ (Aktion copy)
  4. Hauptknopf „Verschieben“ (Aktion move)
  5. fester Abstand 4 px
  6. Trennlinie „navigationSeparator“ (1 px)
  7. fester Abstand 4 px
  8. Knopf „Zum Anfang der aktiven Dateiseite“ (F-31)
  9. Knopf „Zum Ende der aktiven Dateiseite“ (F-31)
  10. Dehnung 2
  11. Knopf „Lesezeichen / Orte“ (F-31)
  12. Knopf „Aufträge“ (F-31)
  13. Dehnung 2
  14. Trennlinie „primaryTrashSeparator“ (1 px)
  15. Hauptknopf „Papierkorb“ (Aktion trash)
  16. fester Abstand 4 px
  17. Trennlinie „settingsSeparator“ (1 px)
  18. fester Abstand 4 px
  19. Knopf „Einstellungen“ (Zahnrad)
  20. Layout-Knopf (F-28)
  21. Dehnung 1
  Sichtbar nur bei `show_action_bar` (Standard: True). Lage im Splitter: F-12. Fundstelle: `ui/mainwindow.py:333`.

- **F-30b Hauptknöpfe Kopieren/Verschieben/Papierkorb** – Nur Symbol, kein Text (Text leer), Symbolgröße 24 × 24, feste Größe 42 × 40 px (klein: siehe F-70). Objektname „primaryActionBtn“ bzw. für Papierkorb „primaryTrashBtn“; Eigenschaft `actionName` = copy/move/trash. Barrierefreier Name = „Kopieren“, „Verschieben“, „Papierkorb“. Symbole: „copy“, „move“, „trash“. Klick → Aktion copy/move/trash ausführen (Teil B, `_dispatch`). Anfangs-Tooltip „{Name} · Auswahl des aktiven Panels · nur Mausbedienung“, wird aber sofort durch F-62 ersetzt. Fundstelle: `ui/mainwindow.py:342`.

- **F-31 Hilfsknöpfe der Mittelleiste** – Alle nur mit Symbol (Symbolgröße 24 × 24 bzw. klein 20 × 20, feste Größe wie Hauptknöpfe, F-70):
  - Lesezeichen/Orte: Objektname „bookmarksBtn“, barrierefreier Name „Lesezeichen / Orte“, Symbol „bookmarks“, Tooltip aus F-64. Klick → Orte-Menü für das aktive Panel (Teil B).
  - Aufträge: Objektname „tasksBtn“, barrierefreier Name „Aufträge“, Symbol „tasks“, Tooltip „Aufträge und letzte Ergebnisse“ (ergänzt in F-60), Zustandseigenschaft `taskState` (F-60). Klick → Auftragsfenster zeigen (F-63).
  - Einstellungen: Objektname „settingsBtn“, barrierefreier Name und Tooltip „Einstellungen“, Symbol „settings“. Klick → F-72.
  - Layout: F-27/F-28.
  - Stopp: Objektname „cancelTransferBtn“, barrierefreier Name „Übertragung abbrechen“, Tooltip „Kopieren / Verschieben abbrechen · mit Rückfrage“, Symbol „stop“, anfangs deaktiviert, Freigabe nach F-60. Klick → F-65.
  - Zum Anfang / Zum Ende: Objektname je „navigationBtn“, barrierefreier Name und Tooltip „Zum Anfang der aktiven Dateiseite“ bzw. „Zum Ende der aktiven Dateiseite“, Symbole „jump-top“ / „jump-bottom“. Klick → aktives Panel springt an den Anfang bzw. ans Ende (Panel-Funktion `jump_to_edge`, Teil panel).
  Reihenfolge der „Hilfsknöpfe“ für Größenrechnung (F-26, F-70): Lesezeichen, Aufträge, Einstellungen, Layout, Stopp, Anfang, Ende. Fundstelle: `ui/mainwindow.py:272`.

- **F-61 Lagewort eines Panels (_panel_position_adjective)** – Index des Panels unter den sichtbaren (nicht sichtbar → 0). Untereinander: Dativ „oberen“/„mittleren“/„unteren“, Akkusativ „obere“/„mittlere“/„untere“; bei 2 sichtbaren nur erstes und drittes Wort (oberen/unteren bzw. obere/untere). Nebeneinander: Dativ „linken“/„mittleren“/„rechten“, Akkusativ „linke“/„mittlere“/„rechte“; bei 2 sichtbaren linken/rechten bzw. linke/rechte. Index über Listenende → letztes Wort. Fundstelle: `ui/mainwindow.py:819`.

- **F-62 Beschriftung der Hauptknöpfe (_update_primary_action_labels)** – Bei ≤ 1 sichtbarem Panel: Beziehung = „vom aktiven Panel ins andere Panel“. Sonst: „vom aktiven {Lagewort Dativ des aktiven Panels} ins {Lagewort Akkusativ des Zielpanels (F-82)} Panel“ (z. B. „vom aktiven linken ins rechte Panel“, „vom aktiven unteren ins obere Panel“). Beschreibungen: copy „Kopieren · {Beziehung} · nur Mausbedienung“; move „Verschieben · {Beziehung} · nur Mausbedienung“; trash „Papierkorb · Auswahl des aktiven Panels · ohne Rückfrage · nur Mausbedienung“. Text bleibt leer. Tooltip: bei Kopieren/Verschieben nur der barrierefreie Name („Kopieren“ bzw. „Verschieben“), beim Papierkorb die volle Beschreibung. Barrierefreie Beschreibung = jeweilige Beschreibung. Auslöser: jeder Wechsel des aktiven Panels (F-80) und jeder Anordnungswechsel (F-22). Fundstelle: `ui/mainwindow.py:840`.

- **F-64 Tooltip Lesezeichen-Knopf (_update_places_button)** – „Lesezeichen / Orte · aktive Dateiseite {Lage}“, Lage aus Index des aktiven Panels unter den sichtbaren: untereinander „oben“/„Mitte“/„unten“ (bei ≤ 2 sichtbaren nur „oben“/„unten“), nebeneinander „links“/„Mitte“/„rechts“ (bei ≤ 2 sichtbaren „links“/„rechts“). Gleicher Text als barrierefreie Beschreibung. Auslöser: F-80, F-22. Fundstelle: `ui/mainwindow.py:1615`, `ui/mainwindow.py:1625` (Bereich Teil B).

### Untere Funktionsleiste

- **F-32 Funktionsleiste Inhalt** – Objektname „funcBar“, Knöpfe (Objektname „funcBtn“, Eigenschaft `actionName`) in dieser Reihenfolge mit sichtbarem Text / Aktion / barrierefreiem Namen / Tooltip:
  1. „Info“ / info / „Eigenschaften“ / „Eigenschaften · nur Mausbedienung“
  2. „Editor“ / edit / „Editieren“ / „Editieren · nur Mausbedienung“
  3. „Neuer Ordner“ / mkdir / „Neuer Ordner“ / „Neuer Ordner · nur Mausbedienung“
  4. „Neue Datei“ / newfile / „Neue Datei“ / „Neue Datei · nur Mausbedienung“
  5. „Packen“ / pack / „Packen“ / „Packen · nur Mausbedienung“
  6. „Auspacken“ / unpack / „Auspacken“ / „Auspacken · nur Mausbedienung“
  Klick → Aktion ausführen (Teil B, `_dispatch`). Keine Symbole. Fundstelle: `ui/mainwindow.py:51`, `ui/mainwindow.py:400`.

- **F-33 Umbruch-Regel der Funktionsleiste (ButtonBar.reflow)** – Eigene Anordnung ohne Layoutmanager; Leiste horizontal dehnend, vertikal fest. Knopfmaß = größer aus bevorzugter und Mindestgröße. Zeilenbildung von links: ein Knopf kommt in eine neue Zeile, wenn die aktuelle Zeile nicht leer ist und `belegt + 4 + Knopfbreite > Leistenbreite`; sonst `belegt += (4 falls schon Knöpfe in der Zeile) + Knopfbreite`. Je Zeile: `natural = Σ Knopfbreiten + 4 × (n − 1)`; `extra, rest = divmod(max(0, Leistenbreite − natural), n)`; Knopf i erhält Breite `Knopfbreite_i + extra + (1 falls i < rest)`; Zeilenhöhe = höchster Knopf der Zeile; Knöpfe ab x = 0 mit 4 px Abstand. Erste Zeile bei y = 3, jede weitere um Zeilenhöhe + 4 tiefer. Leistenhöhe (fest) = `3 + Σ Zeilenhöhen + 4 × (Zeilen − 1)` (kein Rand unten). Mindestbreite der Leiste = breitester Knopf (leer: 40); bevorzugte Breite = Σ Knopfbreiten + 4 × (n − 1). Neu berechnet bei Größenänderung, Knopf-Hinzufügen und in F-70. Fundstelle: `ui/buttonbar.py:6`.

### Titelleiste und Auftrags-Anzeige

- **F-60 Titel, Stopp-Knopf, Aufträge-Knopf (_update_task_status)** –
  1. Momentaufnahmen aller Aufträge holen; aktiv = Zustand in {„wartet“, „zählt“, „läuft“, „wartet auf Antwort“}.
  2. Menge „Abbruch angefordert“ auf noch aktive Auftrags-IDs eindampfen.
  3. Kurzfassung = F-66. Gibt es angeforderte Abbrüche: „Abbrechen …“ voranstellen, mit „ · “ vor der Kurzfassung, falls diese nicht leer ist.
  4. Frei-Text = F-67.
  5. Seitenleiste: zeigt den Frei-Text nur, wenn er nicht leer ist UND `free_space_location` (Standard: "title"; leer gilt als "title") == "sidebar" UND die Leiste sichtbar ist; sonst Leisten-Frei-Anzeige leer (ausgeblendet).
  6. Titel = „SimpliNC {VERSION}“. Ist der Frei-Text nicht leer und wird er nicht in der sichtbaren Seitenleiste gezeigt → anhängen „ — {Frei-Text}“ (Leerzeichen, Geviertstrich, Leerzeichen). Sonst, wenn `show_path_in_title` (Standard: False) → anhängen „   —   {Pfad des aktiven Panels}“ (je drei Leerzeichen). Kurzfassung nicht leer → anhängen „ · {Kurzfassung}“. Titel nur setzen, wenn er sich ändert.
  7. Stopp-Knopf freigegeben, wenn mindestens ein aktiver Auftrag eine Übertragung ist (Kopieren/Verschieben/Rückgängig-Verschieben) und für ihn noch kein Abbruch angefordert ist.
  8. Aufträge-Knopf Zustand `taskState`: „attention“, wenn irgendein Auftrag (auch erledigter, solange in der Liste) Fehler hat oder im Zustand „wartet auf Antwort“ oder „fehlgeschlagen“ ist; sonst „busy“, wenn aktive Aufträge; sonst „idle“. Bei Zustandswechsel Stil neu anwenden (Farbe kommt aus dem Stylesheet, Teil appearance). Tooltip „Aufträge und letzte Ergebnisse“ plus „ · {Kurzfassung}“, falls nicht leer.
  Auslöser: Auftrag hinzugefügt/Fortschritt/fertig/geändert, F-80, F-84, F-70, Fenster angezeigt, nach Abbruch-Bestätigung. Fundstelle: `ui/mainwindow.py:872`.

- **F-66 Kurzfassung der Aufträge (task_summary)** – Gezählt werden aktive Aufträge, die im Indikator erscheinen sollen ODER Fehler haben ODER im Zustand „wartet auf Antwort“ sind (Datei-Anlegen/Umbenennen/Öffnen-Aufträge erscheinen sonst nicht). Fehlerzahl = Zahl aller Aufträge mit Fehlern oder Zustand „fehlgeschlagen“.
  - Genau 1 solcher aktiver Auftrag: Name nach Titelanfang: beginnt mit „Entpack“ → „Entpacken“; „Pack“ → „Packen“; „Bewege“ → „Verschieben“; „Kopier“ → „Kopieren“; „Lösche“ → „Papierkorb“; sonst „Dateioperation“. Dann: „wartet auf Antwort“ → „Rückfrage“; „wartet“ → „Wartet“; „zählt“ → „Vorbereiten …“; sonst Prozent (F-68) als „{p} %“ falls bekannt, und falls Restzeit bekannt „noch ca. {Restzeit}“ (F-69).
  - Mehrere: „{n} Aufträge“, dann „{a} Rückfrage“ (falls a > 0, a = Zahl „wartet auf Antwort“), dann „{q} wartet“ (falls q > 0, q = Zahl „wartet“).
  - Fehler > 0: „⚠ 1 Auftrag mit Problemen“ bzw. „⚠ {n} Aufträge mit Problemen“.
  Teile mit „ · “ verbunden. Beispiel: „Kopieren · 42 % · noch ca. 3 Min.“. Fundstelle: `ui/taskbar.py:48`.

- **F-67 Frei-Anzeige im Titel (_title_free_space)** – Nur wenn `show_panel_footers` (Standard: True) AUS ist. Letztes Scan-Ergebnis des aktiven Panels; fehlt es oder ist die Datenträger-Gesamtgröße 0 → leer. Sonst „Frei {frei}/{gesamt}“ mit Größenformat: < 1024 → „{n} B“; sonst fortlaufend durch 1024 in KB, MB, GB, TB, PB, bis Wert < 1024 (PB ist Endstufe); unter 100 eine Nachkommastelle, ab 100 keine; Dezimalpunkt → Komma; „{Wert} {Einheit}“ (z. B. „Frei 1,2 GB/500 GB“). Fundstelle: `ui/mainwindow.py:862`, `core/formats.py:23`.

- **F-68 Prozent und Fortschrittsbalken** – Prozent: Zustand „zählt“ → unbekannt; Bytes gesamt > 0 → `min(100, ⌊100 × Bytes fertig ÷ Bytes gesamt⌋)`; sonst Dateien gesamt > 0 → `min(100, ⌊100 × Dateien fertig ÷ Dateien gesamt⌋)`; sonst unbekannt. Balken: Auftrag nicht aktiv → Bereich 0–100, Wert = Prozent oder 0; aktiv und Prozent unbekannt → unbestimmter (laufender) Balken; sonst 0–100 mit Prozent. Fundstelle: `ui/taskbar.py:25`, `ui/taskbar.py:35`.

- **F-69 Restzeit und Geschwindigkeit** – Restzeit: unbekannt → leer; `< 60 s` → „{s}s“; sonst „{⌊s ÷ 60⌋} Min.“. Geschwindigkeit: > 0 → „{Größenformat(⌊B/s⌋)}/s“, sonst leer. Fundstelle: `ui/taskbar.py:15`, `ui/taskbar.py:19`.

### Aktives Panel

- **F-80 Panel aktivieren (_set_active)** – Merkt das vorherige Panel. Bei echtem Wechsel: im vorherigen Panel laufendes Markieren-per-Ziehen abbrechen; dessen Markierungen löschen, außer den Einträgen, die laufende/eingereihte Aufträge als Quelle beanspruchen (F-81) – „ein aktiver Korb“; ist der Filter-Modus „leave“ (F-105): Namensfilter des vorherigen Panels leeren (vorherigen merken); Filterfeld der Seitenleiste auf den Filter des neuen Panels setzen. Immer: allen drei Panels Aktiv-Zustand setzen (nur das neue aktiv). Bei echtem Wechsel im Ein-Fenster-Modus: Splitter neu bauen (F-12). Dann F-62, F-64, Seitenleiste „aktueller Pfad“ = Pfad des neuen Panels, F-60 (Titel ggf. mit Pfad), Tastaturfokus in die Dateiliste des neuen Panels. Mit Speichern (Standard): `active_side` = "left"/"middle"/"right", sofort gespeichert. Fundstelle: `ui/mainwindow.py:1076`.

- **F-81 Von Aufträgen beanspruchte Markierungen (_task_claimed_marks)** – Vereinigung aller Quell-Markierungen der noch nicht fertigen Aufträge, deren Quellpanel dieses Panel ist. Diese Markierungen bleiben beim Panelwechsel sichtbar bis zum Auftragsende. Fundstelle: `ui/mainwindow.py:1068`.

- **F-82 Zielpanel (_other)** – Ist das aktive Panel sichtbar und gibt es > 1 sichtbare: das nächste sichtbare in Reihenfolge, zyklisch (2 Panels: das andere; 3 gestapelt: oben → Mitte → unten → oben). Sonst (Ein-Fenster-Modus): nächstes in [links, Mitte, rechts], zyklisch. Ziel für Kopieren/Verschieben/Auspacken usw. Fundstelle: `ui/mainwindow.py:1111`.

- **F-84 Panelzustand geändert (_panel_state_changed)** – Bei jedem Pfad-geändert-Signal eines Panels: `left_path`, `middle_path`, `right_path` mit den aktuellen Pfaden setzen – jeweils nur, wenn der Wert nicht per Kommandozeile nur für diesen Lauf gesetzt wurde (transient). `sort_left`, `sort_middle`, `sort_right` = F-98. Einmal speichern. Seitenleiste „aktueller Pfad“ = Pfad des aktiven Panels. F-60. Fundstelle: `ui/mainwindow.py:1125`.

### Aufbau eines Panels (Kopf, Liste, Fuß)

- **P-01 Panel-Gesamtaufbau** – Senkrechtes Layout ohne Ränder und ohne Abstand (Margins 0,0,0,0; Spacing 0) mit genau drei Teilen von oben nach unten: Pfadkopf (`#panelHead`), Dateitabelle (Streckfaktor 1, nimmt den ganzen Rest), Fußzeile (`#panelFoot`). Jedes Panel hat eine Seite `side` („left“, „middle“, „right“). Startpfad vor dem ersten Laden ist der Benutzerordner. Das Panel steckt im Hauptfenster in einem Rahmen-Widget `panelWrap` mit 2 px Innenabstand ringsum (Fundstelle Hauptfenster: `ui/mainwindow.py:324-328`). Fundstelle: `ui/panel.py:729-875`.
- **P-02 Pfadkopf-Layout** – Waagerechte Zeile mit Innenrand links 10, oben 6, rechts 6, unten 6 px; enthält nur das Pfadetikett (Streckfaktor 1). Das Etikett hat Mindestbreite 0 und Größenpolitik „Ignored“ (bestimmt nie die Panelbreite), reiner Text (kein HTML). Sichtbarkeit des Kopfes steuert das Hauptfenster über `show_path_headers` (Standard: true) (`ui/mainwindow.py:1007`). Fundstelle: `ui/panel.py:783-796`.
- **P-03 Pfadanzeige-Format** – Angezeigter Text = `_pretty_path(pfad)`: Beginnt der Pfad (reiner Textvergleich `startswith`, ohne Trennzeichenprüfung) mit dem Benutzerordner, wird dieser Anfang durch „~“ ersetzt; danach wird jedes „/“ durch „  ›  “ ersetzt (zwei Leerzeichen, Zeichen U+203A, zwei Leerzeichen). Ausnahme: der Pfad „/“ bleibt „/“. Beispiele: `/Users/x/Projects` → „~  ›  Projects“; Benutzerordner selbst → „~“; `/Volumes/USB` → „  ›  Volumes  ›  USB“ (führendes Trennzeichen bleibt sichtbar). Auffälligkeit aus dem Code: `/Users/x2` würde zu „~2“ (kein Trennzeichen-Check). Tooltip des Etiketts = voller absoluter Pfad. Fundstelle: `ui/panel.py:1184-1185`, `ui/panel.py:1575-1580`.
- **P-04 Pfad-Kürzung** – Das Pfadetikett merkt sich den vollen Text und zeigt ihn in der Mitte gekürzt (Auslassung „…“ in der Mitte, Qt ElideMiddle) auf die aktuelle Etikettbreite (`max(0, breite)`). Neu gekürzt wird bei jedem setText, bei jeder Größenänderung und bei Schriftänderung. Fundstelle: `ui/panel.py:33-53`.
- **P-05 Klick auf den Pfadkopf** – Im Panel-Code gibt es keinen Klick-Handler für das Pfadetikett (kein Kontextmenü, keine Bearbeitung, keine Breadcrumb-Navigation). OFFEN: Ob das Hauptfenster einen Klick auf den Kopf auswertet, ist hier nicht erkennbar (im Panel-Code nicht vorhanden). Fundstelle: `ui/panel.py:783-796`.
- **P-06 Pfadkopf-Farben** – Pfadtext: Farbe `muted`, Schriftgewicht 600; im aktiven Panel Farbe `accent`. Kopf-Hintergrund: aktiv `active_head`, inaktiv `inactive`; Grundwert `surface`. Rahmen `panelWrap`: 2 px Rand in `border`, Eckenradius 4 px; aktiv Randfarbe `accent`. Fundstelle: `ui/appearance.py:138-145`.
- **P-07 Fußzeilen-Layout** – Waagerechte Zeile mit Innenrand links 10, oben 4, rechts 10, unten 4 px. Inhalt von links: Zähler-Text (Streckfaktor 1), Frei-Text, Frei-Balken. Balken: feste Größe 70 × 10 px, ohne Text, Maximum 100, Wert = belegter Anteil in Prozent; Balken-Füllfarbe `success`, Hintergrund `border`, Radius 4 px. Fußzeile sichtbar über `show_panel_footers` (Standard: true) (`ui/mainwindow.py:1008`). Schrift von Zähler- und Frei-Text = Tabellenschrift × 0,82, mindestens 7,0 pt (`ui/mainwindow.py:1020-1023`). Textfarbe beider Texte `info`. Fundstelle: `ui/panel.py:858-875`, `ui/appearance.py:146-147,194-196`.
- **P-08 Info-Etiketten (Zähler/Frei) ohne Mindestbreite** – Beide Fußtexte haben Mindestbreite 0, Mindesthöhe = Schrifthöhe, gewünschte Höhe = Schrifthöhe; sie bestimmen nie die Panelbreite. Beim Zeichnen werden Zeilenumbrüche durch Leerzeichen ersetzt und der Text rechts gekürzt („…“ am Ende, ElideRight) auf die Inhaltsbreite. Der volle Text steht zusätzlich im Tooltip und als Barrierefreiheits-Name. Reiner Text. Fundstelle: `ui/panel.py:56-85`.

### Fußzeile: Zähler und Frei-Anzeige

- **P-73 Zähler-Text** – Grundtext „Ordner: {dirs}, Dateien: {files}, Links: {links}“ (Zahlen aus dem Scan, ungefiltert). Bei aktivem Filter davor „Filter: {sichtbar} von {gesamt}  ·  “. Gibt es Marken: angehängt „  ·  markiert: {anzahl} ({human_size(Summe der gemerkten Größen)})“ (Ordner zählen 0 B); liegt mindestens eine Marke nicht im aktuellen Ordner, zusätzlich „  ·  Auswahlkorb aus anderem Ordner“. Trenner jeweils zwei Leerzeichen, Mittelpunkt U+00B7, zwei Leerzeichen. Während Umschalt-Markierziehen entprellt 150 ms, am Ende sofort. Vor dem ersten Scan-Ergebnis keine Aktualisierung. Fundstelle: `ui/panel.py:1518-1534,763-766`.
- **P-74 Frei-Anzeige** – Nur wenn der Scan eine Gesamtgröße > 0 liefert: Text „Frei {human_size(frei)}/{human_size(gesamt)}“ (z. B. „Frei 120 GB/494 GB“), Balkenwert = ganzzahlig abgeschnitten 100 × (gesamt − frei) / gesamt (belegter Anteil). Liefert der Scan keine Größe, bleiben Text und Balken auf dem alten Stand. Fundstelle: `ui/panel.py:1290-1295`.

## 2. Dateiliste / Panel

### Spalten: Inhalt, Köpfe, Sichtbarkeit

- **P-09 Spalten und Köpfe** – Genau vier Spalten in fester Reihenfolge (Index 0–3): „Name“, „Art“, „Größe“, „Datum“. Spalten sind nicht verschiebbar. Kopfzeile sichtbar über `show_column_headers` (Standard: true) (`ui/mainwindow.py:1009-1010`). Kein senkrechter Zeilenkopf (Zeilennummern unsichtbar). Fundstelle: `ui/filemodel.py:13-14,176-181`, `ui/panel.py:810,834`.
- **P-10 Spaltenkopf-Aussehen** – Kopfzelle: Hintergrund `alternate`, Schrift `muted`, Gewicht 500, Innenabstand 3 px oben/unten und 7 px links/rechts, kein Rahmen außer 1 px rechts und 1 px unten in `border`; Hover-Hintergrund `hover`. Sortierpfeil wird angezeigt (P-27). Fundstelle: `ui/appearance.py:153-157`.
- **P-11 Spalte Name (Anzeige)** – „..“-Zeile: „..“. Sonst: Präfix „✓  “ (Haken U+2713 + zwei Leerzeichen), wenn der Eintrag markiert ist, gefolgt vom Anzeigenamen. Anzeigename = Dateiname; ist er nicht als UTF-8 kodierbar (rohe Bytes), werden ungültige Zeichen durch das Ersatzzeichen „�“ ersetzt. Keine Kürzung im Modell (Qt kürzt beim Zeichnen am rechten Rand mit „…“; Zeilenumbruch aus). Fundstelle: `ui/filemodel.py:210-215`, `core/formats.py:52-58`, `ui/panel.py:806`.
- **P-12 Spalte Art (Anzeige)** – „..“-Zeile: leer. App-Bündel: „App“. Ordner (auch Symlink auf Ordner): „DIR“. Datei: Endung in Kleinbuchstaben ohne Punkt; ohne Endung „Datei“. Endung = Text nach dem LETZTEN Punkt, nur wenn der Punkt weder erstes noch letztes Zeichen ist (`0 < pos < len-1`); „.bashrc“ → „Datei“, „name.“ → „Datei“, „Archiv.TAR.GZ“ → „gz“. Fundstelle: `ui/filemodel.py:216-217`, `core/scanner.py:167-171`.
- **P-13 App-Erkennung** – Ein Eintrag ist eine App genau dann, wenn: Betriebssystem macOS UND Eintrag ist ein Ordner UND Name endet (ohne Groß/Klein) auf „.app“. Unter Linux gibt es keine Apps (dort normale Ordner). Apps zählen in der Anzeige NICHT als Ordner (`is_folder = is_dir und nicht App`), sind also nicht betretbar und werden wie Dateien behandelt. Fundstelle: `core/appbundles.py:14-15`, `core/scanner.py:96-104`.
- **P-14 Spalte Größe (Anzeige)** – „..“: leer. App: „—“ (Geviertstrich U+2014). Ordner: „?“. Datei: `human_size(size)`; ist die Größe unbekannt (stat fehlgeschlagen), leer. Rechtsbündig, senkrecht mittig; alle anderen Spalten linksbündig, senkrecht mittig. Fundstelle: `ui/filemodel.py:218-221,245-248`.
- **P-15 Größenformat** – `human_size(n)`: n fehlt → „“. n < 1024 → „{n} B“ (z. B. „0 B“, „1023 B“). Sonst wird n nacheinander durch 1024 geteilt, Einheiten „KB“, „MB“, „GB“, „TB“, „PB“; die erste Einheit, bei der der Wert < 1024 ist (oder PB), wird genommen. Wert < 100 → eine Nachkommastelle, sonst keine (Rundung des Formatierers); Dezimalpunkt wird Komma; dann Leerzeichen + Einheit. Beispiele: 1536 → „1,5 KB“, 1234567 → „1,2 MB“, 150·1024 → „150 KB“. Randfall: 1023,96 KB wird zu „1024 KB“ (Prüfung vor dem Runden). Basis 1024, aber Einheiten ohne „i“. Fundstelle: `core/formats.py:23-35`.
- **P-16 Spalte Datum (Anzeige) und Datumsformat** – Zeitwert = Erstellungsdatum (btime), falls vorhanden und ≠ 0, sonst Änderungsdatum (mtime). `human_date`: kein Wert oder 0 oder ungültig → „?“. Lokales Datum == heute → „Heute, HH:MM“ (24-h, z. B. „Heute, 11:33“). Sonst „TT.MM.JJ, HH:MM“ (z. B. „06.07.26, 13:07“, zweistelliges Jahr). „..“: leer. Erstellungsdatum: macOS st_birthtime; Windows st_ctime; Linux über statx (STATX_BTIME), sonst nicht vorhanden → mtime. Fundstelle: `ui/filemodel.py:222-223`, `core/formats.py:38-49`, `core/scanner.py:61-78`.
- **P-17 Spaltensichtbarkeit** – Name ist immer sichtbar. Art/Größe/Datum einzeln über `show_column_art`, `show_column_size`, `show_column_date` (Standard je true); vom Hauptfenster auf alle Panels angewandt (`ui/mainwindow.py:1015-1018`). Ablauf `set_column_visibility(art,size,date)`: Für jede Spalte, deren Zustand sich ändert: laufendes Kopf-Ziehen beenden; beim Ausblenden aktuelle Breite merken; Spalte aus-/einblenden; beim Einblenden gemerkte Breite wiederherstellen. Hat sich etwas geändert: Namensspalte an die Ansichtsbreite anpassen OHNE Schrumpf-Automatik (P-24 mit allow_shrink = falsch) und danach Signal `column_widths_changed(panel)`. Während dieses Vorgangs lösen Breitenänderungen kein Breiten-Signal aus. Modell, Cursor und Marken bleiben unberührt. Fundstelle: `ui/panel.py:883-906`.
- **P-18 Ordnersymbol bei ausgeblendeter Art-Spalte** – Ist die Art-Spalte ausgeblendet, wird für Ordner das kräftigere Symbol „folder-strong“ statt „folder“ verwendet (Ersatz für den fehlenden „DIR“-Hinweis). Fundstelle: `ui/panel.py:904`, `ui/filemodel.py:70-77,229`.

### Spaltenbreiten: Standard, Ziehen, Fenster-Resize, Speichern

- **P-19 Standardbreiten und Grenzen** – Startbreiten: Name 286, Art 56, Größe 92, Datum 154 px. Alle Spalten sind „Interactive“ (vom Benutzer ziehbar), letzte Spalte wird NICHT gestreckt, kein kaskadierendes Ziehen. Normale Mindestbreite jeder Spalte 56 px; während der Schrumpf-Automatik (P-25) 44 px. Höchstbreite = Qt-Standard der Kopfzeile. Fundstelle: `ui/panel.py:725-727,829-837`, `ui/panel.py:534`.
- **P-20 Ziehgriff an Spaltengrenzen** – Ziehbar sind nur INNERE Grenzen zwischen zwei benachbarten sichtbaren Spalten (die rechte Außenkante der letzten sichtbaren Spalte ist nicht ziehbar). Trefferzone: |x − Grenze| ≤ 6 px (also 13 px breit, Grenze = linke Kante + Breite der linken Spalte). Bei mehreren Treffern gewinnt die erste Grenze von links. Über einer Trefferzone (Mausbewegung ohne Taste) Mauszeiger „Split horizontal“ (↔), sonst Standardzeiger; beim Verlassen der Kopfzeile (ohne laufendes Ziehen) Standardzeiger. Fundstelle: `ui/panel.py:476-513,590-612`.
- **P-21 Paarweises Ziehen (Formel)** – Linke Maustaste in Trefferzone startet das Ziehen: eine evtl. aktive Schrumpf-Automatik wird verworfen (P-26), Startwerte merken: x0, Breite der linken Spalte L0, Breite der rechten Nachbarspalte R0. Bei jeder Mausbewegung: `d = round(x − x0)` (bei Rechts-nach-links-Layout negiert); `d = max(min − L0, min(d, R0 − min))` mit `min` = aktuelle Mindestbreite (56); linke Spalte = L0 + d, Nachbar = R0 − d. Die Summe beider bleibt konstant, keine andere Spalte ändert sich, die Tabelle wird nicht breiter. Loslassen der linken Taste beendet. Der Druck wird verschluckt, daher löst ein Grenz-Zug NIE ein Sortieren aus. Fundstelle: `ui/panel.py:515-559,561-607`.
- **P-22 Zieh-Ereignisse über den Viewport** – Die Griff-Logik sitzt zusätzlich als Ereignisfilter direkt auf der Maus-Fläche der Kopfzeile (Linux/xcb-Eigenheit); Verhalten identisch zu P-20/P-21. Fundstelle: `ui/panel.py:492-496,561-581`.
- **P-23 Breiten-Signal** – Jede Breitenänderung einer der vier Spalten löst `column_widths_changed(panel)` aus, AUSSER während Wiederherstellen/Sichtbarkeitswechsel (`_restoring_column_widths`) und während programmatischer Automatik-Breiten (`_auto_fitting`). Hinweis: Die Anpassung der Namensspalte beim Fenster-Resize (P-24) läuft nicht unter `_auto_fitting` und löst das Signal daher aus. Fundstelle: `ui/panel.py:944-950`.
- **P-24 Fenster-Resize: Name nimmt den Rest** – Bei jeder Größenänderung der Kopfzeile (`_fit_name_to_viewport(allow_shrink=wahr)`). Abbruch, wenn gerade gezogen wird, keine Spalten existieren, Viewport-Breite `A` ≤ 0, Name ausgeblendet oder die Kopfzeile unsichtbar ist (Auffälligkeit: bei ausgeschalteten Spaltenköpfen findet also keine Anpassung statt). Vor dem Sichtbarkeits-Abbruch wird gemerkt, ob `A` kleiner als beim letzten Aufruf ist (`verkleinert`), und `A` als letzter Wert gespeichert. `floor` = 56 (bzw. 44 während Automatik). `T` = Summe der sichtbaren Spaltenbreiten.
  Fall T ≤ A: Ist eine Automatik aktiv und gilt `Summe(gesicherte Breiten der sichtbaren Nicht-Name-Spalten) + 56 ≤ A`, werden die gesicherten Benutzerbreiten wieder eingesetzt (ohne Signal), Automatik beendet (Minimum wieder 56), T neu berechnet. Dann `Name = max(floor, Name + A − T)`.
  Fall T > A (Überlauf): `Name = max(floor, Name + A − T)`; reicht das (T ≤ A), fertig. Sonst nur wenn `allow_shrink` UND `verkleinert`: weiter mit P-25; sonst bleibt ein Überlauf (waagerechtes Scrollen). Fundstelle: `ui/panel.py:614-700`.
- **P-25 Schrumpf-Automatik (Formel)** – Nur bei echtem Fenster-Verkleinern, wenn Name allein nicht reicht. Ist noch keine Automatik aktiv: aktuelle Breiten aller sichtbaren Nicht-Name-Spalten als Benutzerbreiten sichern, Mindestbreite auf 44 setzen (normales Minimum 56 merken), `floor = 44`. Dann schrittweise: solange Summe > A: unter allen sichtbaren Spalten mit Breite > floor die breiteste wählen (bei Gleichstand die am weitesten links), um 1 px verkleinern; gibt es keine mehr, abbrechen. Die neuen Breiten werden ohne Breiten-Signal gesetzt. Automatik-Breiten werden nie gespeichert (P-28). Fundstelle: `ui/panel.py:679-711,529-534`.
- **P-26 Ende der Automatik** – Die Automatik endet (Sicherung verwerfen, Minimum zurück auf 56) a) automatisch, sobald wieder genug Platz ist (dann werden die Benutzerbreiten zurückgesetzt, P-24), b) wenn der Benutzer eine Grenze zieht (dann bleiben die aktuellen schmalen Breiten, die Sicherung wird verworfen), c) beim Wiederherstellen gespeicherter Breiten. Fundstelle: `ui/panel.py:536-541,519-520,929`.
- **P-27 Breiten wiederherstellen** – `restore_column_widths(liste)`: gültig nur eine Liste mit 3 oder 4 ganzen Zahlen > 0 (sonst nichts tun, Ergebnis falsch). 4 Werte = Name, Art, Größe, Datum; 3 Werte (Altformat) = Art, Größe, Datum. Zuerst Automatik beenden. Jeder Wert wird auf [56, Höchstbreite] begrenzt; bei ausgeblendeter Spalte zusätzlich als gemerkte Breite abgelegt. Keine Breiten-Signale. Fundstelle: `ui/panel.py:908-942`.
- **P-28 Zu speichernde Breiten** – `column_widths()` liefert vier Werte (Name, Art, Größe, Datum); für ausgeblendete Spalten die gemerkte Breite. `persisted_column_widths()` ersetzt darin Spalten, die gerade von der Schrumpf-Automatik verkleinert sind, durch die gesicherten Benutzerbreiten. Fundstelle: `ui/panel.py:877-881,914-923`.
- **P-29 Gemeinsame vs. seitenbezogene Breiten (Hauptfenster)** – Einstellungen: `column_widths_left`, `column_widths_middle`, `column_widths_right` (je 4 Werte inkl. Name; Standard: []) und `column_widths_shared` (nur Art, Größe, Datum; Standard: []). Bei `column_widths_changed` eines Panels: dessen gespeicherte Breiten [Art, Größe, Datum] werden auf alle anderen Panels übertragen (`restore_column_widths` + P-24 ohne Schrumpfen) und in `column_widths_shared` abgelegt (nur wenn sich etwas unterscheidet); Name bleibt je Panel eigene Restbreite. Gespeichert wird entprellt 250 ms später (alle drei Seitenlisten). Start: erst seitenbezogene Listen laden, dann gemeinsame Liste auf alle anwenden; fehlt sie, aus der aktiven Seite (sonst links/mitte/rechts) die letzten drei Werte, sonst Standard (56, 92, 154). Migrationen: Datumsbreite 170 → 154 (einmalig, `date_column_format_version` → 1); Art-Breite 82 → 56 mit Name + 26 (einmalig, `dir_column_format_version` → 1). Fundstelle: `ui/mainwindow.py:1142-1241`, `ui/mainwindow.py:60-62`.

### Spaltenbreiten und Sortierung (fensterseitig)

- **F-90 Spaltenbreite geändert (_column_widths_changed)** – Sind die Spaltenprofile fertig geladen und wird gerade nicht geteilt → F-91 mit diesem Panel. Immer: Speicher-Timer F-40 (250 ms) neu starten. Fundstelle: `ui/mainwindow.py:1142`.

- **F-91 Zusatzspalten teilen (_share_column_widths)** – Nur Art/Größe/Datum werden zwischen den Panels geteilt; die Namensspalte bleibt die lokale Restbreite. `widths` = gespeicherte Breiten des Panels ohne erste (Name). Sind `widths` gleich `column_widths_shared` (Standard: []) und gleich den Zusatzbreiten aller anderen Panels → nichts. Sonst (mit Teilen-Sperre): `column_widths_shared` = widths (ohne Speichern); den beiden anderen Panels diese Breiten zuweisen und ihre Namensspalte an die sichtbare Breite anpassen, ohne sie zu verkleinern. Fundstelle: `ui/mainwindow.py:1147`.

- **F-92 Spaltenbreiten speichern (_save_column_widths)** – Wenn Profile fertig und nicht gerade geteilt wird: F-91 vom aktiven Panel aus. Timer stoppen. `column_widths_left`, `column_widths_middle`, `column_widths_right` (Standard je []) = gespeicherte Breiten des jeweiligen Panels; einmal speichern. Auch beim Schließen des Fensters. Fundstelle: `ui/mainwindow.py:1228`.

- **F-93 Migration Datumsspalte lang → kurz** – Läuft nur, wenn `date_column_format_version` (Standard: 0; nicht lesbar = 0) < 1. Für jeden der drei Seitenschlüssel: ist die Liste gültig (3 oder 4 Ganzzahlen > 0) und ist ihr letzter Wert (Datum) genau 170 → auf 154 setzen. Danach `date_column_format_version` = 1, speichern. Fundstelle: `ui/mainwindow.py:60`, `ui/mainwindow.py:1165`.

- **F-95 Migration Art-Spalte** – Läuft nur, wenn `dir_column_format_version` (Standard: 0) ≠ 1. Für jeden gültigen Seitenschlüssel: Art-Index = 1 bei 4 Werten, 0 bei 3 Werten. Ist der Wert genau 82 → 56; bei 4 Werten zusätzlich Namensbreite + 26. Danach `dir_column_format_version` = 1, speichern. Fundstelle: `ui/mainwindow.py:1211`.

- **F-94 Spaltenbreiten wiederherstellen (_restore_column_widths)** – Profile „nicht fertig“. Jedem Panel seine Seitenliste zuweisen. Gemeinsame Zusatzbreiten: `column_widths_shared`, falls gültig und genau 3 Werte; sonst Altwert aus `column_widths_{active_side}` (ungültige Seite → left); ist dieser ungültig, der erste gültige aus left, middle, right; aus dem gefundenen Altwert die letzten 3 Werte, sonst Standard (56, 92, 154). Diese Zusatzbreiten allen drei Panels zuweisen. `column_widths_shared` = Zusatzbreiten des linken Panels (ohne Speichern). Profile „fertig“. Standard-Spaltenbreiten eines Panels: Name 286, Art 56, Größe 92, Datum 154. Fundstelle: `ui/mainwindow.py:1185`, `ui/panel.py:727`.

- **F-98 Sortierung lesen (_sort_of)** – [Spaltenname, aufsteigend?] mit Spaltennamen 0 → "name", 1 → "art", 2 → "size", 3 → "date" (unbekannt → "name"). Fundstelle: `ui/mainwindow.py:1243`, `ui/panel.py:29`.

- **F-99 Sortierung anwenden (_apply_sort_settings)** – Für links/Mitte/rechts `sort_left`/`sort_middle`/`sort_right` (Standard je ["name", true]; leer → Standard): ersten zwei Werte; Spaltenname → Index (name 0, art 1, size 2, date 3; unbekannt → 0); Richtung als Wahrheitswert; im Modell setzen und Sortierpfeil im Spaltenkopf abgleichen. Fundstelle: `ui/mainwindow.py:1246`.

- **F-100 Startpfad prüfen (_valid_path)** – Text und absoluter Pfad → unverändert übernommen (keine Existenzprüfung, damit hängende Netzlaufwerke die Oberfläche nicht blockieren; der Scanner zeigt Unerreichbares an). Sonst Benutzer-Home. Fundstelle: `ui/mainwindow.py:1254`.

### Sortierung

- **P-30 Sortierschlüssel Name** – Name wird NFC-normalisiert (gleicht macOS-NFD an), dann `casefold` (Groß/Klein egal, ß → ss), dann `locale.strxfrm` mit der Systemsprache (LC_COLLATE aus der Umgebung, z. B. deutsch: Ä neben A). Scheitert das, nur casefold-Vergleich. Keine natürliche Zahlensortierung im Code (der Docstring behauptet „Ziffern natürlich“, umgesetzt ist es nicht: „10“ vor „2“, sofern die Systemsortierung das so liefert). OFFEN: ob für den Nachbau natürliche Sortierung gewünscht ist. Fundstelle: `core/formats.py:8-20`.
- **P-31 Sortierspalten** – Name: Namensschlüssel. Art: (Gruppe, Name) mit Gruppe „app“ für Apps, „“ für Ordner, sonst Endung (Kleinbuchstaben; ohne Endung „“). Größe: (Größe oder 0, Name). Datum: (btime oder mtime oder 0, Name). Absteigend kehrt den GANZEN Schlüssel um (auch die Namens-Nachordnung). Fundstelle: `ui/filemodel.py:150-163`.
- **P-32 Ordner immer zuerst** – Nach der Spaltensortierung wird stabil nach „ist kein Ordner“ sortiert: alle navigierbaren Ordner (`is_folder`, inkl. Symlinks auf Ordner, OHNE Apps) stehen immer oben, unabhängig von Spalte und Richtung; Apps stehen bei den Dateien. Innerhalb beider Gruppen gilt die Spaltensortierung. Fundstelle: `ui/filemodel.py:164`.
- **P-33 „..“-Zeile** – Erste Zeile „..“ existiert genau dann, wenn der aktuelle Pfad nicht „/“ ist; sie wird nie sortiert und nie gefiltert, ist nie markierbar und nie ziehbar, hat kein Symbol und keinen Tooltip. Fundstelle: `ui/filemodel.py:171,189-200`, `ui/panel.py:1269,1287`.
- **P-34 Klick auf Spaltenkopf** – Nach abgeschlossenem Klick (nicht bei Grenz-Zug): Panel wird aktiv (`activated`); Klick auf die aktuelle Sortierspalte kehrt die Richtung um; Klick auf eine andere Spalte sortiert diese aufsteigend. Danach P-35. Fundstelle: `ui/panel.py:838-840,1149-1156`.
- **P-35 Sortierung anwenden** – `set_sort(spalte, aufsteigend)`: aktuellen Cursor-Eintrag merken, Modell neu sortieren (Filter bleibt), Sortierpfeil setzen, Cursor auf denselben Eintragsnamen zurück (P-52; ohne Hochscrollen), dann `path_changed(pfad)` auslösen (damit das Hauptfenster die Sortierung speichert). Ein laufendes Umschalt-Markierziehen wird durch den Modell-Neuaufbau abgebrochen (P-46). Fundstelle: `ui/panel.py:1158-1163,775`.
- **P-36 Sortierpfeil und Speicherung** – Der Sortierpfeil der Kopfzeile steht an der aktiven Sortierspalte, Richtung auf- bzw. absteigend. Einstellungen `sort_left`, `sort_right`, `sort_middle` (Standard je [„name“, true]) mit Spaltenschlüsseln „name“, „art“, „size“, „date“ (→ Spalte 0, 1, 2, 3; unbekannt → 0). Startwert der Modelle vor dem Laden: Name aufsteigend. Gespeichert bei jedem `path_changed`. Zusätzlich Kontextmenü „Sortieren nach“ (Name/Art/Größe/Datum setzt aufsteigend, „Absteigend“) im Hauptfenster. Fundstelle: `ui/panel.py:29-30,1165-1170`, `core/settings.py:18-20`, `ui/mainwindow.py:1125-1136,1243-1251,1940-1955`.

### Farben, Schrift, Symbole, Zeilen

- **P-37 Textfarben je Zeile** – Reihenfolge der Regeln: „..“-Zeile → `text`. Markiert → Markierungsschrift #1a1206 (alle Spalten). Symlink (Datei oder Ordner) → `accent` (alle Spalten). Ordner (is_folder) in Spalte Name und `highlight_folders` an → `folder`. Ordner in anderen Spalten bzw. ohne Hervorhebung → `text`. Dateien und Apps → `file`. Farbwerte je Thema in `ui/appearance.py` (z. B. dunkel: text #e6eaf2, file #c9d2e1, folder #60d4c6, accent #79baff; die Themenwerte `mark`/`mark_text` werden für die Markierung NICHT benutzt, das Modell nimmt feste Werte, P-38). Fundstelle: `ui/filemodel.py:254-264`, `ui/appearance.py:12-49`.
- **P-38 Hintergründe** – Markierte Zeile: Bernstein RGBA(245, 158, 11, Alpha 215) über alle Spalten. Sonst abwechselnde Zeilenfarben (an): aktives Panel `surface`/`alternate`, inaktives Panel `inactive`/`inactive_alt`. Cursor-Zeile (Auswahl): `select`, Schrift weiß. Rasterlinien sichtbar, durchgezogen, Farbe `grid`; Tabelle ohne Rahmen und ohne Fokus-Umriss. Fundstelle: `ui/filemodel.py:18-19,250-252`, `ui/panel.py:804-815`, `ui/appearance.py:148-152`.
- **P-39 Markierte Zeile unter dem Cursor** – Eine markierte Zeile wird auch unter dem Cursor in Bernstein mit dunkler Schrift gezeichnet (Auswahl- und Fokuszustand werden nur beim Zeichnen entfernt; der Cursor bleibt logisch erhalten). Fundstelle: `ui/panel.py:88-96`.
- **P-40 Zeilentrenner** – Zusätzlich zur Rasterlinie wird am unteren Rand jeder sichtbaren Zeile eine Linie von genau einem physischen Pixel (Dicke 1/Gerätepixelverhältnis, also auf Retina 0,5 logische px) über die volle Viewport-Breite in Farbe `row_separator` gezeichnet. Fundstelle: `ui/panel.py:154-171`.
- **P-41 Fettschrift** – Nur Spalte Name: Ordner (is_folder) fett, wenn `bold_folder_names` (Standard: true); Dateien und Apps fett, wenn `bold_file_names` (Standard: false). Fundstelle: `ui/filemodel.py:238-243`, `core/settings.py:52-53`.
- **P-42 Symbole (Spalte Name)** – App: das aus dem Bündel gelesene PNG-Symbol (falls ladbar), sonst Themensymbol „application“. Ordner (is_dir, also auch Symlink auf Ordner): „folder“ (bzw. „folder-strong“, P-18). Datei: „file“. Ist der Ordner KEIN Symlink und `highlight_folders` an (Standard: true), wird das Symbol in der Ordnerfarbe `folder` eingefärbt, bei markierter Zeile in #1a1206; ausgewählter Zustand weiß. Sonst Standardfarbe des Themensymbols (`text`; „folder-strong“ in `accent`). Symbole sind SVG, gerendert in 16–128 px. Fundstelle: `ui/filemodel.py:225-233`, `ui/appearance.py:78-104`.
- **P-43 Zeilenhöhe** – Grundwert beim Aufbau 26 px. Vom Hauptfenster gesetzt: `Höhe = max(Mindest, Schrifthöhe + Zusatz, kleineSymbolgröße + 4)`; Kompakt (`compact_rows`, Standard: false): Zusatz 4, Mindest 20; Normal: Zusatz 7, Mindest 26; Bequem (`comfortable_rows`, Standard: false): Zusatz 14, Mindest 26. Kompakt und Bequem schließen sich im Einstellungsdialog gegenseitig aus; sind beide gesetzt, gilt Kompakt. Absolute Untergrenze der Zeilen 20 px. Fundstelle: `ui/panel.py:811`, `ui/mainwindow.py:1024-1034`, `ui/dialogs.py:169-182`.
- **P-44 Hover-Effekt** – Für Dateizeilen ist kein Hover-Stil definiert (nur Spaltenköpfe `hover`, P-10, und Filter-Hinweis, P-62). OFFEN: ob der Qt-Stil des Systems trotzdem eine Hover-Hervorhebung zeichnet. Fundstelle: `ui/appearance.py:148-157`.
- **P-45 Tooltip für lange Namen** – Nur Spalte Name, nicht „..“: Tooltip erscheint nur, wenn der Text breiter ist als der sichtbare Textbereich der Zelle; Inhalt = Anzeigename, HTML-maskiert, als Absatz mit `white-space: pre-wrap` (Leerzeichen bleiben, lange Namen dürfen umbrechen). Sonst wird ein Tooltip ausgeblendet. Nur bei aktivierter Ansicht. Fundstelle: `ui/panel.py:98-116`, `ui/filemodel.py:235-236`.

### Cursor, Markierung, Auswahlkorb

- **P-46 Cursor vs. Markierung** – Zwei getrennte Dinge: Der blaue Cursor ist eine Einzelzeilen-Auswahl (ganze Zeile, Einzelauswahl, keine Bearbeitung). Markierungen („Korb“) sind davon unabhängig, werden pro Panel als Menge absoluter Pfade mit Größe (Datei-Größe, Ordner 0) gehalten und bleiben über Ordnerwechsel hinweg erhalten. Fundstelle: `ui/panel.py:740,812-814`, `ui/filemodel.py:268-306`.
- **P-47 Markieren mit Umschalt + linker Maus** – NUR Umschalt allein (keine weiteren Modifier) + linke Taste auf einer Eintragszeile: Modus = Gegenteil des Markierzustands dieser Startzeile (markieren oder entmarkieren); Startzeile sofort setzen. Beim Ziehen mit gedrückter Taste werden alle Zeilen zwischen der zuletzt erreichten und der aktuellen Zeile lückenlos (einschließlich) auf den Modus gesetzt („..“ wird übersprungen). Loslassen beendet. Der blaue Cursor bewegt sich dabei NICHT (Ereignisse werden verschluckt). Umschalt-Klick auf „..“ oder leere Fläche: wird verschluckt, ändert nichts. Fundstelle: `ui/panel.py:1037-1065,1083-1092`.
- **P-48 Auto-Scroll beim Markierziehen** – Während Umschalt-Markierziehen läuft ein 60-ms-Takt: liegt der Mauszeiger (global abgefragt) weniger als 24 px unter der Oberkante bzw. mehr als (Höhe − 24) px, rückt die senkrechte Bildlaufleiste um 1 Schritt hoch bzw. runter und die Zeile an der auf [1, Höhe−1] begrenzten Y-Position wird mitmarkiert. Ist die linke Taste global nicht mehr gedrückt (Loslassen außerhalb), endet das Markieren sofort. OFFEN: Größe eines Bildlaufschritts (Qt-Standard: 1 Zeile oder 1 Pixel je nach Scroll-Modus). Fundstelle: `ui/panel.py:768-770,1094-1125`.
- **P-49 Abbruch des Markierziehens** – Wird das Modell neu aufgebaut (Sortierung, Neuladen, Filter) oder springt man an Anfang/Ende, wird der Markier-Zieh-Zustand verworfen (Zeilennummern wären sonst falsch). Fundstelle: `ui/panel.py:775,1127-1132`.
- **P-50 Leertaste und Einfg markieren NICHT** – Einfg und Leertaste werden in der Liste komplett verschluckt (auch mit Modifiern und bei Tastenwiederholung): kein Markieren, kein Scrollen, keine Auswahländerung. Markieren geht ausschließlich mit Umschalt + linker Maus. Fundstelle: `ui/panel.py:1142-1146`.
- **P-51 Markierung und Modell** – Markierte Namen werden gegen die aktuell sichtbaren (gefilterten) Einträge geschnitten; eine markierte Zeile zeigt „✓  “ vor dem Namen, Bernstein-Hintergrund und dunkle Schrift. Beim Neuladen: Marken im aktuellen Ordner, deren Datei nicht mehr existiert, werden aus dem Korb gelöscht (nur bei frischem Scan, nicht bei Cache-Ergebnis). Marken aus anderen Ordnern bleiben im Korb. Fundstelle: `ui/panel.py:1273-1288`, `ui/filemodel.py:80-105`.
- **P-52 Cursor wiederherstellen** – `_restore_cursor(name)`: Zeile des Eintrags mit genau diesem Namen suchen; nicht gefunden oder kein Name → Zeile 0 (das ist „..“, falls vorhanden). Leere Liste → nichts. Aktives Panel: Zeile als Cursor wählen (Qt hält sie dabei sichtbar). Inaktives Panel: Zeile nur merken (kein Blau). Bei `reveal` und gefundenem Namen wird die Zeile an den OBEREN Rand der Liste gescrollt. Fundstelle: `ui/panel.py:1302-1321`.
- **P-53 Aktiv/Inaktiv** – `set_active(wahr)`: Eigenschaft `activePanel` setzen, Beschreibung „Aktive Dateiseite“; hat die Liste keinen Cursor, wird die gemerkte Zeile (begrenzt auf letzte Zeile) gewählt. `set_active(falsch)`: Beschreibung „Inaktive Dateiseite“, aktuelle Cursorzeile merken, Auswahl entfernen (kein Blau im inaktiven Panel). Danach Neu-Stylen von Rahmen, Panel, Kopf, Fuß, Pfadetikett, Liste. Marken bleiben dabei erhalten; das Hauptfenster löscht beim Wechsel aber die Marken des bisher aktiven Panels (außer Pfaden laufender Aufträge) und leert im Modus „leave“ dessen Filter. Nur ein aktives Panel gleichzeitig. Fundstelle: `ui/panel.py:1536-1561`, `ui/mainwindow.py:1076-1112`.
- **P-54 Aktivierung** – Signal `activated(panel)` bei: Fokus auf die Liste, jedem Maustastendruck in der Liste, Kontextmenü, abgeschlossenem Spaltenkopf-Klick. Ein Druck auf die Kopfzeile allein (z. B. Grenz-Zug) aktiviert nicht. Fundstelle: `ui/panel.py:978-986,1079,1152`.
- **P-55 Klick (ohne Modifier)** – Linke Taste auf einer Eintragszeile: Cursor sofort auf diese Zeile (Marken bleiben), Startpunkt für Ziehen merken; danach normale Qt-Verarbeitung. Auf „..“ oder leerer Fläche: kein Zieh-Start, Qt-Standard (Klick auf „..“ setzt Cursor dorthin). OFFEN: Cmd+Klick (macOS, Qt-Strg) folgt dem Qt-Standard der Einzelauswahl – auf die bereits gewählte Zeile hebt er die Auswahl auf; im Code nicht gesondert behandelt. Fundstelle: `ui/panel.py:1000-1013`.
- **P-56 Rechtsklick / Kontextmenü** – Rechtsklick auf Eintragszeile: nur Cursor auf diese Zeile setzen (Marken bleiben). Auf „..“ oder leerer Fläche: Cursor-Auswahl leeren. Dann `activated(panel)` und `context_menu_requested(panel, globale Position, hat_eintrag)`; das Menü baut das Hauptfenster. Fundstelle: `ui/panel.py:1067-1081`.
- **P-57 Aktionsumfang (Auswahl für Befehle)** – `selection_paths()`: gibt es Marken, ALLE markierten Pfade (auch aus anderen Ordnern, Reihenfolge der Markierung); sonst der Cursor-Eintrag (nie „..“); sonst leer. Während des Ladens gibt es keinen Cursor-Eintrag. Fundstelle: `ui/panel.py:1395-1406`.
- **P-58 Marken-Pflege von außen** – `unmark_paths(pfade)`: Pfade aus dem Korb nehmen, Anzeige und Zähler aktualisieren. `replace_mark_path(alt, neu)`: Marke nach Umbenennen umziehen (Größe bleibt). `clear_marks(keep)`: ohne keep alles löschen; mit keep nur die nicht in keep enthaltenen Pfade (Vergleich normalisiert). Fundstelle: `ui/panel.py:1436-1466`.
- **P-59 Anfang/Ende springen** – `jump_to_edge(letzte)`: nicht während des Ladens oder bei leerer Liste. Markierziehen abbrechen, Cursor auf Zeile 0 bzw. letzte Zeile, gemerkte Zeile aktualisieren, ganz nach oben bzw. unten scrollen, Fokus auf die Liste. Ordner und Korb bleiben. Ausgelöst von den Hauptfenster-Knöpfen „Zum Anfang der aktiven Dateiseite“ / „Zum Ende der aktiven Dateiseite“. Fundstelle: `ui/panel.py:1323-1335`, `ui/mainwindow.py:297-305`.

### Tastatur

- **P-60 Tasten im Panel** – Vom Panel selbst verarbeitet (Ereignisfilter auf der Liste): Return und Enter (Ziffernblock) → aktuellen Eintrag öffnen (P-63); Rücktaste (Backspace) → übergeordneter Ordner (P-64); Einfg und Leertaste → verschluckt (P-50). Modifier werden dabei nicht geprüft (z. B. Umschalt+Return wirkt wie Return). Alle anderen Tasten gehen an das Qt-Standardverhalten der Tabelle: Pfeil hoch/runter, Bild hoch/runter, Pos1/Ende bewegen den Cursor; Tab bewegt den aktuellen Zellindex (Qt-Tab-Navigation der Tabelle). Im Programm gibt es sonst keine Tastenkürzel (keine QShortcut/setShortcut). OFFEN: Tippen von Buchstaben löst die Qt-Schnellsuche (Sprung zum Namen) aus – nicht abgeschaltet, Verhalten Qt-Standard; der Schnellfilter wird nicht im Panel eingetippt, sondern im Feld der Seitenleiste. Fundstelle: `ui/panel.py:1134-1147,987-989`.

### Öffnen und Navigation

- **P-61 Doppelklick** – Doppelklick auf eine Zeile = wie Return auf dieser Zeile (P-63). Fundstelle: `ui/panel.py:843`.
- **P-62 Filter-Hinweis im Panel** – Schaltfläche schwebt im Listenbereich, nur sichtbar bei aktivem Filter. Text: „Filter „{muster}“ · {sichtbar} von {gesamt}  ✕“ (gesamt = Einträge ohne „..“ und ohne Filter). Position rechts unten: x = max(4, Viewportbreite − Knopfbreite − 8), y = max(4, Viewporthöhe − Knopfhöhe − 8); Neuplatzierung bei jeder Größenänderung. Kein Fokus, Handzeiger, Tooltip „Klick hebt den Filter auf“; Klick leert den Filter OHNE Verlaufseintrag. Stil: Hintergrund `select`, Schrift weiß, kein Rahmen, Radius 10 px, Innenabstand 3 px/10 px, Gewicht 600; Hover `accent`. Nimmt keine Drops an (Drops fallen auf die Liste). Fundstelle: `ui/panel.py:847-856,1502-1516`, `ui/appearance.py:183-185`.
- **P-63 Eintrag öffnen** – Ungültige Zeile: nichts. „..“ → P-64. Ordner (is_folder, inkl. Symlink auf Ordner) → in diesen Ordner wechseln (Cursor danach Zeile 0). Alles andere (Datei, App, Archiv, Symlink auf Datei) → Signal `open_file_requested(voller Pfad)`; das Hauptfenster öffnet es als Auftrag mit dem System-Standardprogramm (Apps werden gestartet; Archive werden NICHT betreten, sondern ebenfalls extern geöffnet). Fundstelle: `ui/panel.py:1224-1237`, `ui/mainwindow.py:1347-1348`.
- **P-64 Übergeordneter Ordner** – Eltern = Pfad ohne abschließende „/“ abgeschnitten nach dem letzten „/“ (leer → „/“). Ist Eltern ≠ aktueller Pfad: dorthin wechseln mit Rückkehr-Cursor auf den Namen des bisherigen Ordners; dieser wird beim ersten Laden an den oberen Listenrand gescrollt (P-52 reveal). In „/“ passiert nichts. Fundstelle: `ui/panel.py:1218-1222`.
- **P-65 Verlauf zurück/vor** – Im Panel gibt es keinen Navigationsverlauf (kein Zurück/Vor). Nur `navigation_revision` (Zähler, +1 bei jedem Ordnerwechsel) für die Gültigkeitsprüfung von Hintergrundergebnissen. Fundstelle: `ui/panel.py:736,1175`.
- **P-66 Ordner wechseln (set_path)** – Ablauf: Zähler +1; Schnellfilter leeren MIT Verlaufseintrag des bisherigen Filters; Pfad absolut machen; Poller-Basis verwerfen; Zustand „lädt“; gewünschter Cursor-Name merken; Pfadkopf und Tooltip setzen; Zähler-Text „lädt …“ (mit U+2026); außer beim federnden Öffnen: Fokus abgeben und Liste deaktivieren (alte Zeilen bleiben ausgegraut sichtbar, bis der Scan kommt); Scan im Hintergrund anfordern. Option `fresh_only`: ein Cache-Ergebnis für diesen Auftrag wird ignoriert, nur der frische Scan zählt. Fundstelle: `ui/panel.py:1173-1196`.
- **P-67 Scan-Ergebnis verarbeiten** – Ignoriert, wenn Panel geschlossen wird oder Ergebnis-Pfad ≠ aktueller Pfad. Während Aufträge laufen (Aktualisierung pausiert) werden Ergebnisse von vor der Pause zurückgestellt. Sonst: Liste aktivieren; Fokus zurück auf die Liste nur, wenn das Panel aktiv war, gerade geladen wurde, das Fenster aktiv ist und kein anderes Widget, Popup oder modaler Dialog den Fokus hat. Fehler → P-70. Sonst Einträge setzen (Marken wie P-51), Zähler (P-72), Frei-Anzeige (P-73), Ordner beobachten, Cursor wiederherstellen (beim ersten Ergebnis eines Ordnerwechsels mit Hochscrollen), `path_changed(pfad)` auslösen. Bei Cache-Ergebnis bleibt der gewünschte Cursor-Name für das folgende frische Ergebnis erhalten. Fundstelle: `ui/panel.py:1239-1300`.
- **P-68 Hintergrund-Scanner** – Ein Scanner je Panel, immer in eigenem Thread, nur der neueste Auftrag zählt (Generationsnummer; veraltete Ergebnisse verworfen). Zuerst wird, falls vorhanden, ein Cache-Ergebnis geliefert, danach das frische. Versteckte Einträge (Name beginnt mit „.“) nur bei `show_hidden` (Standard: false). Zähler: jeder Ordner (inkl. Apps und Symlinks auf Ordner) zählt in „Ordner“, alles andere in „Dateien“, Symlinks zusätzlich in „Links“. Freier/gesamter Platz über `disk_usage`. Fundstelle: `core/scanner.py:180-313`.
- **P-69 Neuladen (refresh)** – Ist die Aktualisierung pausiert: nur „ausstehend“ merken. Sonst Poller-Basis verwerfen, aktuellen Cursor-Namen merken (bei `keep_cursor`, Standard wahr), Scan anfordern; Liste bleibt dabei bedienbar (kein „lädt …“, keine Deaktivierung). Danach Cursor auf denselben Namen; existiert er nicht mehr, auf Zeile 0. Marken bleiben (verschwundene entfallen). Pause: `set_refresh_suspended(wahr)` stoppt den Entprell-Takt; nach Ende aller Aufträge entpausiert das Hauptfenster und lädt neu (`fresh_only`). Fundstelle: `ui/panel.py:1198-1216`, `ui/mainwindow.py:2220-2290`.
- **P-70 Fehler beim Lesen eines Ordners** – Liefert der Scan einen Fehler: Signal `error_occurred(Fehlerereignis „scan“, Pfad, Fehlertyp, errno)` an das Fehlerprotokoll, Zähler-Text „Fehler: {Systemfehlertext}“ (z. B. „Fehler: Permission denied“; bei unerwartetem Fehler „Fehler: Unerwarteter Fehler: …“), Liste leer bis auf „..“ (außer in „/“), Marken der Anzeige leer. Kein Dialog. Pfadkopf zeigt trotzdem den neuen Pfad. Fundstelle: `ui/panel.py:1263-1270`, `core/scanner.py:198-203,262-265`.
- **P-71 Ordner beobachten und Poller** – Der aktuelle Ordner wird mit einem Dateisystem-Beobachter überwacht (nur ein Ordner gleichzeitig). Änderung → Neuladen entprellt 400 ms (bei Pause: ausstehend). Zusätzlich vergleicht das Hauptfenster alle 2000 ms (App aktiv; im Hintergrund alle 10 s) eine Signatur (Name, ist Ordner, Größe, mtime_ns aller Einträge inkl. versteckter) in einem Thread; erste Signatur nach einem Scan wird nur Basis; Abweichung → Neuladen über den Entprell-Weg, ohne Meldung. Nicht während Laden oder Pause. Fundstelle: `ui/panel.py:755-761,1337-1392`, `ui/mainwindow.py:147,2116-2176`.
- **P-72 Verschwundener Ordner** – Meldet der Poller, dass der Ordner nicht mehr existiert (Datenträger ausgeworfen), und ist das Panel noch im selben Ordner (gleicher Zähler) und nicht im Laden/Pause: Wechsel zum nächsten noch vorhandenen Elternordner; ist das nur „/“ oder ein Einhängeverzeichnis (z. B. /Volumes), zum Benutzerordner. Statusmeldung des Hauptfensters 5 s: „Ordner nicht mehr vorhanden (Laufwerk ausgeworfen?) – zurück zu {ziel}“. Fundstelle: `ui/panel.py:1377-1386`, `core/mounts.py:102-120`, `ui/mainwindow.py:2160-2172`.

### Schnellfilter

- **P-75 Filter-Muster** – Muster wird an den Rändern von Leerraum befreit. Leer → alles sichtbar. Vergleich ohne Groß/Klein (casefold). Enthält das Muster „*“ oder „?“: Platzhalter-Vergleich über den GANZEN Namen (fnmatch, „*“ beliebig viele, „?“ genau ein Zeichen, „[…]“ Zeichenklasse). Sonst: Teilwort irgendwo im Namen. „..“ wird nie gefiltert. Fundstelle: `ui/filemodel.py:23-30,117-121`.
- **P-76 Filter setzen** – Gleiches Muster wie bisher → nichts. Bei `remember_previous` und vorher nicht leerem Filter: `name_filter_remembered(alter Filter)` (Hauptfenster schreibt ihn in `filter_history`). Ausgeblendete Einträge verlieren ihre Marke sofort (auch im Korb) – Löschen/Verschieben erfasst nur Sichtbares. Zähler und Hinweis aktualisieren. Cursor (nicht beim Laden): bleibt auf dem bisherigen Eintrag, wenn er zum Muster passt; sonst (Muster nicht leer und mindestens ein Treffer) auf den ersten Treffer (die Zeile nach „..“); ohne Treffer auf Zeile 0. Danach `name_filter_changed(panel, muster)`. Fundstelle: `ui/panel.py:1472-1500`, `ui/filemodel.py:126-141`.
- **P-77 Filter zurücksetzen** – Automatisch (mit Verlaufseintrag) bei jedem Ordnerwechsel. Bei `filter_reset_mode` = „leave“ (Standard: „folder“) zusätzlich beim Wechsel des aktiven Panels und wenn eine andere App nach vorn kommt. Ohne Verlaufseintrag: Klick auf den Filter-Hinweis (Esc im Filterfeld der Seitenleiste gehört zu Teil Seitenleiste). Beim Neuladen bleibt der Filter bestehen und wird auf die neuen Einträge angewandt. Fundstelle: `ui/panel.py:1177,855`, `ui/mainwindow.py:1088-1089,2126-2132`, `core/settings.py:26-28`.

### Ziehen (Drag) aus dem Panel

- **P-78 Zieh-Start** – Linke Taste auf einer Eintragszeile (nicht „..“, nicht leer, ohne Umschalt) setzt den Cursor dorthin; Bewegung mit gedrückter linker Taste um mindestens die System-Zieh-Distanz (Manhattan-Abstand; Qt-Vorgabe 10 px, OFFEN: genauer Systemwert) startet das Ziehen. Fundstelle: `ui/panel.py:1000-1030`.
- **P-79 Was gezogen wird** – Ist der Cursor-Eintrag markiert: der ganze Korb (alle Marken, auch aus anderen Ordnern). Sonst nur der Cursor-Eintrag. Keine Pfade → kein Ziehen. Fundstelle: `ui/panel.py:1408-1413`.
- **P-80 Zieh-Daten** – Datei-URLs (file://, absolute Pfade) plus einfacher Text = alle Pfade mit Zeilenumbruch getrennt (für Terminals). Fundstelle: `ui/panel.py:178-186`.
- **P-81 Zieh-Vorschau (Karte)** – Bild am Mauszeiger (Griffpunkt 12, 12): bis zu 5 Dateinamen (Basisname), bei mehr eine Zeile „… + {n−5} weitere“. Jede Zeile mittig gekürzt auf max. 220 px. Schrift = Listenschrift, 1 pt kleiner wenn > 9 pt. Innenrand 9 px, Zeilenabstand 2 px. Breite = min(220, breiteste Zeile (ohne Zeilen 70)) + 18; Höhe = 18 + Zeilen × Zeilenhöhe + (Zeilen − 1) × 2. Abgerundetes Rechteck Radius 7 px, Rand 1 px #4d6388, Füllung RGBA(15, 23, 42, 238), Schrift #eef4ff, Kantenglättung an, transparenter Hintergrund. Fundstelle: `ui/panel.py:188-232,240-243`.
- **P-82 Transport nur als Kopie** – Nach außen (andere Programme, Finder) wird ausschließlich „Kopieren“ angeboten; fremde Programme erhalten nie eine Verschiebe-/Löschvollmacht. Interne Verschiebungen werden allein vom empfangenden Panel ausgelöst. Nach Ende des Ziehens: bei allen beteiligten Panels Ziel-Hervorhebung und federndes Öffnen stoppen. Fundstelle: `ui/panel.py:234-263`.

### Ablegen (Drop)

- **P-83 Grundbedingungen für ein Ablegen** – Ziel-Liste aktiviert, Fläche sichtbar und aktiviert, Mausposition innerhalb der Listenfläche, und die Quelle bietet „Kopieren“ an. Alle URLs müssen lokale Dateien sein, nicht leer und ohne Duplikate. Fundstelle: `ui/panel.py:265-271,350-364`.
- **P-84 Kopieren vs. Verschieben (intern)** – Bei Drops zwischen/innerhalb der Panels desselben Fensters: keine Zusatztaste → Verschieben; genau Wahl/Option (macOS) bzw. genau Strg (Linux/Windows) → Kopieren; jede andere Tastenkombination → Ablegen abgelehnt. Fundstelle: `ui/panel.py:273-281`.
- **P-85 Drop zwischen Panels** – Quelle muss eine andere Panel-Liste im selben Fenster sein, die gerade zieht und deren Drop noch nicht angenommen wurde; die gezogenen Pfade müssen exakt mit den Quellpfaden übereinstimmen. Ziel standardmäßig = aktueller Ordner des Ziel-Panels. Ist `drop_into_folders_between_panels` (Standard: false) an und liegt der Mauszeiger über einer Ordnerzeile oder „..“, die nicht einer der gezogenen Einträge ist oder darin liegt: Ziel = dieser Ordner. Fundstelle: `ui/panel.py:303-336`, `ui/mainwindow.py:449-464`.
- **P-86 Drop im selben Panel** – Nur auf einen Ordner: Ordnerzeile (keine App, keine Datei) oder „..“ (= übergeordneter Ordner; nicht in „/“, nicht während des Ladens). Abgelehnt, wenn der Zielordner einer der gezogenen Einträge ist oder darin liegt, oder wenn ALLE gezogenen Einträge schon direkt in diesem Ordner liegen. Leere Fläche/Dateizeile: gilt nur dann als „hier ablegen“, wenn das Panel inzwischen (federnd) in einen anderen Ordner gewechselt hat und dieselben Regeln erfüllt sind; liegt der Zeiger über einem abgelehnten Ordner, wird nicht auf „hier“ ausgewichen. Fundstelle: `ui/panel.py:283-301,953-967`.
- **P-87 Drop von außen (Finder, andere Programme)** – Quelle aus anderem Prozess: immer Kopieren in den aktuellen Ordner des Ziel-Panels (nie in eine Ordnerzeile), nur wenn alle Pfade existieren. Fremde Widgets im selben Prozess werden abgelehnt. Fundstelle: `ui/panel.py:338-348`.
- **P-88 Zieh-Rückmeldung** – Beim Überfahren eines gültigen Ziels zeigt der Mauszeiger eine Karte im Stil P-81 nur mit der Aktion: „Verschieben“ bzw. „Kopieren“, bei Ordnerziel ergänzt um „ nach „{Ordnername}““. Die Zielordnerzeile erhält einen abgerundeten Rahmen (2 px, Farbe `accent`, Radius 4, Rechteck x=1, y=Zeilenoberkante+1, Breite Viewport−2, Höhe Zeile−2). Ungültige Position → Standard-Kopierzeiger, kein Rahmen. Ein eigenes Ziehen wird beim Eintritt immer angenommen, damit Bewegungen weiter gemeldet werden. Verlassen → Rückmeldung weg. Fundstelle: `ui/panel.py:154-176,366-412,441-459`.
- **P-89 Drop ausführen** – Gültiger Drop: Quelle als „angenommen“ markieren; Panel-Signal `drop_requested(pfade, Quellpanel oder None, verschieben ja/nein, Zielordner oder None)`; im selben Panel ohne Zielordner wird nichts gesendet. Das Hauptfenster prüft erneut (alle Quellen existieren, Ziel ist Ordner, nie in sich selbst), reiht einen Kopier-/Verschiebe-Auftrag ein und macht das Ziel-Panel aktiv. Fundstelle: `ui/panel.py:461-473,969-976`, `ui/mainwindow.py:1440-1462`.
- **P-90 Federnde Ordner** – Während eines internen Ziehens (aus einem Panel desselben Fensters, noch nicht abgelegt): verweilt der Zeiger über einer Ordnerzeile oder „..“, die nicht zu den gezogenen Einträgen gehört bzw. nicht darin liegt, öffnet sich dieser Ordner nach 1000 ms (Wechsel des Zeigers auf einen anderen Ordner startet die Zeit neu; Verlassen stoppt). Im selben Panel immer, aus einem anderen Panel nur mit `drop_into_folders_between_panels`. Von außen (Finder) nie. Öffnen = Ordnerwechsel ohne Deaktivierung der Liste (P-66 mit for_drag), Rückmeldung wird vorher gelöscht. Fundstelle: `ui/panel.py:122,136-144,414-439,819`.

### Drop-Einstellungen

- **F-120 Drop in Ordner zwischen Panels (_apply_drop_settings)** – `drop_into_folders_between_panels` (Standard: False) an alle drei Dateilisten weitergeben: erlaubt, beim Ziehen aus einem anderen Panel auf einen Ordner abzulegen bzw. ihn federnd zu öffnen (Federzeit 1000 ms, Teil panel). Auslöser: Aufbau (F-121), nach Einstellungen (F-72). Fundstelle: `ui/mainwindow.py:449`.

- **F-121 Erlaubte Drop-Quellen (_update_drop_peers)** – Zuerst F-120. Jede Dateiliste akzeptiert Drops aus den beiden anderen Dateilisten (Menge). Zusätzlich Altwert „Partner“: links ↔ rechts, Mitte ohne Partner; die Mengenprüfung hat Vorrang. Einmal beim Aufbau. Fundstelle: `ui/mainwindow.py:455`.

### Signale des Panels

- **P-91 Signal-Übersicht** – `activated(panel)` → Hauptfenster macht dieses Panel aktiv (P-53). `path_changed(pfad)` (nach jedem Scan-Ergebnis und nach Sortierwechsel) → Hauptfenster speichert Pfade aller Panels (außer Startpfade per Kommandozeile) und Sortierungen; plant Höhenanpassung. `open_file_requested(pfad)` → Öffnen-Auftrag. `context_menu_requested(panel, globale Position, hat_eintrag)` → Datei-Kontextmenü. `error_occurred(ereignis)` → Fehlerprotokoll. `column_widths_changed(panel)` → Breiten teilen/speichern (P-29). `drop_requested(pfade, quellpanel, verschieben, zielordner)` → Kopier-/Verschiebe-Auftrag (P-89). `name_filter_changed(panel, text)` → Filterfeld der Seitenleiste angleichen (nur aktives Panel), Höhenanpassung. `name_filter_remembered(text)` → Filterverlauf. Fundstelle: `ui/panel.py:714-723`, `ui/mainwindow.py:311-323,1125-1136,1290-1299`.
- **P-92 Herunterfahren** – `shutdown()`: Panel als schließend markieren, alle Takte (Neuladen 400 ms, Zähler 150 ms, Auto-Scroll 60 ms) stoppen, Scanner stoppen (offene Arbeit entwerten) und von den Scan-Signalen trennen; danach werden keine Ergebnisse mehr verarbeitet. Fundstelle: `ui/panel.py:1563-1573`.

## 3. Kontextmenüs

### Vorbemerkungen (gelten für alle Einträge dieses Teils)

- **Statuszeile:** Jede „Statusmeldung“ unten ist `statusBar().showMessage(text, ms)`. Mit Zahl verschwindet sie nach `ms` Millisekunden, ohne Zahl bleibt sie, bis eine neue Meldung oder `clearMessage()` kommt. Die Statuszeile ist nur sichtbar, solange ein Text gesetzt ist (leer → ausgeblendet). Fundstelle: `ui/mainwindow.py:130`.
- **Fensternummern „Fenster n“:** Nummer = Position in `all_panels()` + 1, also links = 1, Mitte = 2, rechts = 3 – unabhängig davon, wie viele Fenster sichtbar sind. Im Zwei-Fenster-Modus (links + rechts) heißt das rechte Fenster daher „Fenster 3“. Fundstelle: `ui/mainwindow.py:420`, `:1988`, `:2017`.
- **„Anderes Fenster“ (`_other()`):** nächstes sichtbares Panel in der Reihenfolge links → Mitte → rechts → links (zyklisch); im Ein-Fenster-Modus das nächste Panel der festen Reihenfolge links/Mitte/rechts (also ein unsichtbares, gemerktes). Fundstelle: `ui/mainwindow.py:1111`.
- **Sichtbare Panels:** 1 Fenster → nur das aktive; 2 → links, rechts; 3 (nur bei gestapelter Anordnung) → links, Mitte, rechts. Fundstelle: `ui/mainwindow.py:438`.
- **Auswahl eines Panels (`selection_paths`)**: markierte Pfade (in Markierreihenfolge); ohne Markierung der Cursor-Eintrag; die „..“-Zeile zählt nie (sie hat keinen Eintrag). `current_entry()` liefert während des Ladens nichts. Fundstelle: `ui/panel.py:1395–1420`.
- **Einstellungen** (aus `core/settings.py`, JSON-Datei `settings.json` im Konfigurationsordner, atomar über `.tmp` + Ersetzen geschrieben) – die in diesem Teil benutzten Schlüssel mit Standard: `bookmarks` (Standard: `[]`, Liste von `[Label, Pfad]`), `show_hidden` (Standard: `False`), `show_action_bar` (Standard: `True`), `show_sidebar` (Standard: `False`), `panel_count` (Standard: `2`), `window_geometry` (Standard: `""`), `terminal_application` (Standard: `"terminal"`, sonst `"iterm2"`), `agent_args_codex` / `agent_args_claude` / `agent_args_muse` (Standard je `""`), `editor_application` (Standard: `""`), `filter_reset_mode` (Standard: `"folder"`, sonst `"leave"`), `gentle_operations` (Standard: `False`), `sidebar_places_order` (Standard: `[]`). Vollständige Standardliste: `core/settings.py:13–71`.

### Datei-Kontextmenü

- **M-01 Kontextmenü auslösen** – Rechtsklick in eine Dateiliste: Liegt unter dem Mauszeiger eine echte Eintragszeile, wird nur diese Zeile zur Cursorzeile (vorhandene Markierungen bleiben unverändert), `has_entry = wahr`. Liegt dort nichts oder die „..“-Zeile, wird die Zeilenauswahl geleert, `has_entry = falsch` (die „..“-Zeile verhält sich also wie leere Fläche). Danach wird das Panel aktiv (`_set_active`), das Menü gebaut (M-04 ff.), als „aktuelles Kontextmenü“ gemerkt (Verweis beim Ausblenden wieder gelöscht) und an der globalen Mausposition geöffnet (M-02). Fundstelle: `ui/panel.py:1067–1081`, `ui/mainwindow.py:1792`.
- **M-02 Menü-Anzeige (_popup)** – Gemeinsame Anzeigefunktion für Kontext- und Orte-Menü: Vor dem Zeigen werden alle früher geöffneten Menüs durchgegangen: bereits zerstörte ignorieren, noch sichtbare behalten, unsichtbare jetzt erst freigeben (nicht schon beim Schließen – sonst wurde eine laufende Menüaktion, die einen modalen Dialog öffnet, mitten im Lauf zerstört). Das neue Menü wird der Liste angehängt und nicht-blockierend an `pos` geöffnet; Qt verschiebt es selbst, wenn es über den Bildschirmrand ragen würde. Fundstelle: `ui/mainwindow.py:1800`.
- **M-03 Menüeintrag anlegen (_menu_action)** – Hilfsfunktion: neue Aktion mit Text, `enabled` (Standard aktiv), optionalem Objektnamen, verbunden mit der Rückruffunktion, ans Menü angehängt. Deaktivierte Einträge sind sichtbar, aber grau. Fundstelle: `ui/mainwindow.py:1776`.
- **M-04 Grundwerte beim Menübau** – Beim Bau werden festgehalten: `clicked_path` = absoluter Pfad des Cursor-Eintrags (nur bei `has_entry`, sonst leer); `current` = dessen Eintrag; `marked` = alle markierten Pfade des Panels; `clicked_only` = [clicked_path] oder leer; `action_sources` = `marked`, falls vorhanden, sonst `clicked_only`; `mixed` = wahr, wenn es Markierungen gibt UND ein angeklickter Eintrag existiert, der NICHT markiert ist. Alle Werte werden beim Öffnen eingefroren (spätere Änderungen wirken nicht auf das offene Menü). Fundstelle: `ui/mainwindow.py:1818–1841`.
- **M-05 „Öffnen“** – Erster Eintrag, aktiv nur mit angeklicktem Eintrag. Ordner (echter Ordner, keine .app) → das Panel wechselt in diesen Ordner; alles andere (Datei, macOS-.app-Paket) → mit dem Standardprogramm öffnen (A-19). Fundstelle: `ui/mainwindow.py:1826`, `:1963`.
- **M-06 „Anzeigen / Eigenschaften“** – Aktiv nur mit angeklicktem Eintrag; öffnet das Eigenschaftenfenster (A-20) für den angeklickten Pfad (nicht für Markierungen). Fundstelle: `ui/mainwindow.py:1829`.
- **M-07 „Bearbeiten“** – Aktiv nur, wenn ein Eintrag angeklickt ist und er kein Verzeichnis ist (`is_dir` falsch; .app-Pakete sind Verzeichnisse → inaktiv). Öffnet den angeklickten Pfad im Editor (A-03). Fundstelle: `ui/mainwindow.py:1832`.
- **M-08 „Umbenennen …“** – Aktiv nur mit angeklicktem Eintrag; startet A-15 (benennt den Cursor-Eintrag des – inzwischen aktiven – Panels um). Fundstelle: `ui/mainwindow.py:1836`.
- **M-09 Trennlinie, dann „Nur …“-Transfer (nur bei `mixed`)** – Nach einer Trennlinie, nur wenn `mixed`: „Nur „{Name}“ kopieren“ und „Nur „{Name}“ verschieben“ ({Name} = Dateiname des angeklickten Eintrags, typografische Anführungszeichen „ “), beide immer aktiv, wirken nur auf den angeklickten Eintrag über M-26; danach eine weitere Trennlinie. Fundstelle: `ui/mainwindow.py:1839–1850`.
- **M-10 Kopieren / Verschieben** – Beschriftung mit Markierungen: „{n} markierte Einträge kopieren“ bzw. „{n} markierte Einträge verschieben“ (n = Anzahl Markierungen, auch bei n = 1 diese Pluralform); ohne Markierungen „Kopieren“ bzw. „Verschieben“. Aktiv, wenn `action_sources` nicht leer. Wirkung: M-26 mit `action_sources` (verschieben mit `move`). Fundstelle: `ui/mainwindow.py:1851–1863`.
- **M-11 Untermenüs „Verschieben nach“ und „Kopieren nach“** – In dieser Reihenfolge (erst Verschieben, dann Kopieren) zwei Untermenüs; beide deaktiviert, wenn `action_sources` leer. Inhalt wird sofort beim Menübau erzeugt (M-24). Fundstelle: `ui/mainwindow.py:1865`.
- **M-12 „Neuer Ordner mit Auswahl …“** – Aktiv, wenn `action_sources` nicht leer; startet A-09 mit `action_sources`. Fundstelle: `ui/mainwindow.py:1869`.
- **M-13 Rückgängig-Eintrag** – Nur vorhanden, wenn eine letzte Verschiebung gemerkt ist (A-11). Text bei n = 1: „Rückgängig: 1 verschobenen Eintrag zurück“, sonst „Rückgängig: {n} verschobene Einträge zurück“ (n = Anzahl gemerkter verschobener Wurzeleinträge). Aktiv nur, wenn kein Auftrag läuft oder wartet. Wirkung: A-10. Fundstelle: `ui/mainwindow.py:1872`.
- **M-14 Löschen-Block** – Trennlinie; bei `mixed` zuerst „Nur „{Name}“ löschen“ (immer aktiv, nur angeklickter Eintrag). Dann Hauptpunkt: mit Markierungen „{n} markierte Einträge löschen“, sonst „Löschen“; aktiv, wenn `action_sources` nicht leer; trägt das System-Papierkorb-Symbol (Qt-Standardsymbol „Trash“). Wirkung jeweils: in den Papierkorb (A-12), ohne Rückfrage vorab. Fundstelle: `ui/mainwindow.py:1877–1891`.
- **M-15 „Pfad kopieren“** – Trennlinie; Eintrag immer aktiv. Kopiert den angeklickten Pfad, bei leerer Fläche den aktuellen Ordner des Panels (A-29). Fundstelle: `ui/mainwindow.py:1892–1897`.
- **M-16 „Terminal mit {Agent} öffnen“** – Trennlinie; dann je installiertem Agenten (Erkennung einmalig beim Programmstart, A-24) in fester Reihenfolge Codex, Claude, Muse ein Eintrag „Terminal mit Codex öffnen“, „Terminal mit Claude öffnen“, „Terminal mit Muse öffnen“; falls mindestens einer vorhanden, folgt eine Trennlinie. Wirkung: A-21 (öffnet im Ordner des aktiven Panels, nicht im angeklickten Unterordner). Fundstelle: `ui/mainwindow.py:1898–1907`.
- **M-17 „Neue Datei …“ und „Neuer Ordner …“** – Immer aktiv; A-14 im (aktiven) Panel. Fundstelle: `ui/mainwindow.py:1908–1911`.
- **M-18 „Paketinhalt zeigen“** – Nur vorhanden, wenn der angeklickte Eintrag ein macOS-App-Paket ist (nur macOS: Verzeichnis, Name endet – ohne Groß/Klein – auf „.app“). Wirkung: Panel wechselt in das Paket hinein (zeigt es als Ordner). Fundstelle: `ui/mainwindow.py:1912`, `core/appbundles.py:14`.
- **M-19 „Symbolischen Link erstellen …“** – Aktiv nur mit angeklicktem Eintrag; A-16. Fundstelle: `ui/mainwindow.py:1916`.
- **M-20 „Nächstes Panel anzeigen“** – Nur wenn effektiv 1 Fenster angezeigt wird: Trennlinie + dieser Eintrag; macht `_other()` (nächstes gemerktes Panel) zum aktiven und damit sichtbaren. Fundstelle: `ui/mainwindow.py:1918`, `:1121`.
- **M-21 Ersatzeinträge ohne Mittelsteg** – Nur wenn `show_action_bar` (Standard: `True`) aus ist, damit alles per Maus erreichbar bleibt: Trennlinie, dann „Seitenleiste anzeigen“ (abhakbar, Haken = `show_sidebar`; Klick setzt `show_sidebar` auf den neuen Hakenzustand und wendet das Erscheinungsbild neu an), „Lesezeichen / Orte …“ (M-28 für das Panel), „Aufträge anzeigen“ (Auftragsfenster sichtbar machen, nach vorn holen, aktivieren), „Anordnung wechseln“ (`_toggle_panel_layout`, Teil A), „Einstellungen …“ (`_open_settings`, Teil A). Fundstelle: `ui/mainwindow.py:1922–1938`, `:1265`, `:956`.
- **M-22 Untermenü „Sortieren nach“** – Trennlinie, dann Untermenü „Sortieren nach“ mit exklusiv abhakbaren Einträgen „Name“, „Art“, „Größe“, „Datum“ (Spalten 0/1/Größe/Datum); Haken an der aktuellen Sortierspalte. Klick sortiert nach dieser Spalte IMMER aufsteigend. Danach Trennlinie und abhakbarer Eintrag „Absteigend“ (Haken, wenn aktuell absteigend); Klick dreht nur die Richtung der aktuellen Spalte um. Das Sortieren behält den Cursor-Eintrag und speichert die Sortierung (über `path_changed` → `sort_left/right/middle`). Fundstelle: `ui/mainwindow.py:1939–1960`, `ui/panel.py:1158`.
- **M-23 Übersicht: Menü je Situation** – Reihenfolge immer: Öffnen · Anzeigen / Eigenschaften · Bearbeiten · Umbenennen … | [Nur „X“ kopieren · Nur „X“ verschieben |] Kopieren · Verschieben · ▸Verschieben nach · ▸Kopieren nach · Neuer Ordner mit Auswahl … · [Rückgängig …] | [Nur „X“ löschen ·] Löschen | Pfad kopieren | [Terminal mit … öffnen … |] Neue Datei … · Neuer Ordner … · [Paketinhalt zeigen ·] Symbolischen Link erstellen … [| Nächstes Panel anzeigen] [| Seitenleiste anzeigen · Lesezeichen / Orte … · Aufträge anzeigen · Anordnung wechseln · Einstellungen …] | ▸Sortieren nach („|“ = Trennlinie, [ ] = nur unter Bedingung).
  - Leere Fläche oder „..“-Zeile ohne Markierungen: Öffnen, Anzeigen, Bearbeiten, Umbenennen, Kopieren, Verschieben, beide Ziel-Untermenüs, Neuer Ordner mit Auswahl, Löschen, Symlink inaktiv; Pfad kopieren nimmt den Panelordner.
  - Leere Fläche mit Markierungen: Transfer/Löschen/Ziel-Untermenüs/Neuer Ordner mit Auswahl aktiv mit „{n} markierte Einträge …“; Öffnen/Anzeigen/Bearbeiten/Umbenennen/Symlink inaktiv.
  - Datei ohne Markierungen: alles aktiv, Beschriftungen „Kopieren“/„Verschieben“/„Löschen“.
  - Ordner: wie Datei, aber „Bearbeiten“ inaktiv; „Öffnen“ navigiert.
  - .app (macOS): wie Ordner, „Öffnen“ startet die App, zusätzlich „Paketinhalt zeigen“.
  - Angeklickter Eintrag ist markiert: keine „Nur …“-Einträge; Aktionen wirken auf alle Markierungen.
  - Angeklickter Eintrag nicht markiert, andere markiert (`mixed`): zusätzlich „Nur „X“ kopieren/verschieben/löschen“.
  - Archive: kein eigener Eintrag (Auspacken nur über die Funktionsleiste, A-18); „Öffnen“ öffnet mit dem Standardprogramm.
  Fundstelle: `ui/mainwindow.py:1818–1961`.

### Ziel-Untermenüs und Transfer über Menü

- **M-24 Ziel-Untermenü füllen (_fill_target_menu)** – Für „Verschieben nach“ und „Kopieren nach“ gleich aufgebaut, in dieser Reihenfolge:
  1. Unterordner des aktuellen Panelordners aus der bereits geladenen, sichtbaren Liste (es wird nichts vom Dateisystem gelesen; ein aktiver Schnellfilter und die Einstellung „versteckte Dateien“ wirken also mit; .app-Pakete zählen nicht als Ordner), sortiert nach Namen ohne Groß/Klein-Unterschied, höchstens die ersten 25. Text = Ordnername.
  2. Gibt es mehr als 25 Unterordner: deaktivierter Eintrag „… {Anzahl−25} weitere (über „Anderer Ordner …“)“ (die Zahl zählt alle Unterordner, auch ausgeblendete Quellen).
  3. Wenn der Panelordner nicht „/“ ist: „.. (übergeordneter Ordner)“ (Elternordner).
  4. Wenn es andere sichtbare Panels gibt: Trennlinie, dann je anderem sichtbarem Panel „Fenster {n}: {Ordnername}“ (Ordnername = letzter Pfadteil, bei „/“ der volle Pfad).
  5. Wenn Lesezeichen existieren: Trennlinie, dann die ersten 15 Lesezeichen als „★ {Label}“ (★ = U+2605).
  6. Trennlinie, „Anderer Ordner …“ (M-25).
  Jedes Ziel aus 1/3/4/5 wird weggelassen, wenn es eine der Quellen selbst ist oder innerhalb einer Quelle liegt (A-07). Klick → A-08 mit dem Zielpfad. Fundstelle: `ui/mainwindow.py:1973`.
- **M-25 „Anderer Ordner …“ (_pick_target)** – Öffnet den System-Ordnerwahldialog mit Titel „Verschieben nach …“ bzw. „Kopieren nach …“, Startordner = Panelordner. Abbruch → nichts; sonst A-08 mit dem gewählten Ordner. Fundstelle: `ui/mainwindow.py:2002`.
- **M-26 Kopieren/Verschieben aus dem Kontextmenü (_transfer_via_menu)** – Leere Quellen → nichts. Kandidaten = sichtbare Panels außer dem Quellpanel.
  - Mindestens 2 Kandidaten (3-Fenster-Modus): modaler Dialog, Titel „SimpliNC — Kopieren nach …“ bzw. „SimpliNC — Verschieben nach …“, Mindestbreite 420, Text „In welches Fenster kopieren? Ziel ist jeweils dessen aktuelles Verzeichnis.“ bzw. „… verschieben? …“, je Kandidat ein Optionsfeld „Fenster {n} — {Pfad}“ (Tooltip = Pfad), erstes vorgewählt, Knöpfe „Abbrechen“ und „Kopieren“ bzw. „Verschieben“ (Standardknopf). Abbrechen → nichts.
  - Genau 1 Kandidat → dieser.
  - Kein Kandidat (1-Fenster-Modus) → `_other()` (nächstes gemerktes, unsichtbares Panel).
  Danach A-05 mit Quellpanel = Panel des Menüs. Fundstelle: `ui/mainwindow.py:2008`, `ui/dialogs.py:613`.

### Lesezeichen / Orte

- **M-27 Orte-Knopf: Tooltip und Lage (_update_places_button)** – Der Knopf im Mittelsteg (Barrierefreiheitsname „Lesezeichen / Orte“) bekommt als Tooltip und Beschreibung „Lesezeichen / Orte · aktive Dateiseite {Lage}“. {Lage} nach Position des aktiven Panels unter den sichtbaren: gestapelt „oben“/„unten“ bzw. bei 3 Fenstern „oben“/„Mitte“/„unten“; nebeneinander „links“/„rechts“ bzw. „links“/„Mitte“/„rechts“ (Panel nicht sichtbar → Index 0). Aktualisiert bei jedem Panelwechsel und Anordnungswechsel. Fundstelle: `ui/mainwindow.py:1615`, `:1625`, Aufrufe `:815`, `:1103`.
- **M-28 Orte-Menü öffnen (_open_places)** – Auslöser: Klick auf den Orte-Knopf (für das aktive Panel) oder Kontextmenü M-21. Läuft bereits eine Orte-Ermittlung: Statusmeldung „Orte werden bereits eingelesen …“ (1500 ms), sonst nichts. Andernfalls: Merker „läuft“ setzen, Lesezeichen aus `bookmarks` lesen, den Orte-Zwischenspeicher verwerfen (das Menü ermittelt also jedes Mal frisch), Orte im Hintergrund-Thread (`sc-places`) sammeln (Fehler → leere Liste), Ergebnis an M-29 zurück in den GUI-Thread. Inhalt der Orte (Standardordner, Cloud, Netzfreigaben, Laufwerke, Lesezeichen) beschreibt der Kern-Teil (`core/mounts.py:381`). Fundstelle: `ui/mainwindow.py:1650`, `:275`.
- **M-29 Orte-Menü aufbauen (_show_places_menu)** – Merker „läuft“ zurücksetzen. Ist das Panel inzwischen nicht mehr aktiv → kein Menü. Sonst Menü (deckender Hintergrund, Deckkraft 1.0):
  1. Alle Orte in gelieferter Reihenfolge, Text = Label des Ortes; zwischen Gruppen unterschiedlicher Art (place, cloud, network, mount, bookmark) eine Trennlinie. Klick → A-25.
  2. Trennlinie.
  3. Wenn Lesezeichen vorhanden: Untermenü „★ Lesezeichen entfernen“ mit je einem Eintrag pro Lesezeichen (Text = reines Label ohne Stern); Klick → M-33 mit dessen Index.
  4. Trennlinie (Qt fasst direkt aufeinanderfolgende Trennlinien standardmäßig zu einer zusammen – OFFEN: im Code nicht ausdrücklich gesetzt, Qt-Standard).
  5. „★ Aktuellen Ordner als Lesezeichen speichern“ → M-32 für dieses Panel.
  6. „Versteckte Dateien anzeigen“ (abhakbar, Haken = `show_hidden`); Klick speichert `show_hidden` und lädt alle drei Panels neu.
  7. „Aktualisieren“ → Panel neu laden (Cursor bleibt).
  Anzeige über M-02 an der Position aus M-30. Fundstelle: `ui/mainwindow.py:1670`, `:1259`.
- **M-30 Position des Orte-Menüs (_places_menu_position)** – Ohne Mittelsteg (`show_action_bar` aus oder Mittelsteg nicht im Teiler): linke obere Ecke des Panelrahmens des Panels, 40 px nach unten versetzt. Mit Mittelsteg: Bezug sind Mittelsteg-Ursprung und Orte-Knopf (globale Koordinaten), Menügröße = Größenvorschlag des Menüs. Gestapelt (vertikal): x = Knopf-x; ist das Panel das erste sichtbare (oben), y = Mittelsteg-oben − Menühöhe − 4, sonst y = Mittelsteg-oben + Mittelsteghöhe + 4. Nebeneinander: y = Knopf-y; erstes sichtbares Panel (links) → x = Mittelsteg-links − Menübreite − 4, sonst x = Mittelsteg-links + Mittelstegbreite + 4. Das Menü öffnet also zur aktiven Seite hin; Qt begrenzt am Bildschirmrand. Fundstelle: `ui/mainwindow.py:1631`.
- **M-31 Laufwerk auswerfen (_eject_place, _eject_finished)** – Auslöser: Seitenleiste „Auswerfen“. Nur wenn der Ort einen Pfad und eine Auswerf-Art („disk“ oder „network“) hat und nicht schon ausgeworfen wird (Pfad in Liste „wird ausgeworfen“). Statusmeldung „„{Name}“ wird ausgeworfen …“ (ohne Zeitlimit; Name = letzter Pfadteil). Auswerfen im Hintergrund-Thread (`sc-eject`; macOS `diskutil eject`/`unmount`, Linux `gio mount -e`/`-u`, Zeitlimit 60 s, nie erzwungen); unerwartete Ausnahme → „„{Name}“ ließ sich nicht auswerfen.“ Ergebnis: Pfad aus der Liste nehmen, Ergebnismeldung zeigen (Erfolg 4000 ms, Fehler 10000 ms). Erfolgstexte „„{Name}“ ausgeworfen.“ (disk) bzw. „„{Name}“ getrennt.“ (network); Fehlertexte aus `core/mounts.py:194–235` (u. a. „„{Name}“ wird noch von {Programm} benutzt – dort schließen und erneut auswerfen.“, „„{Name}“ wird noch benutzt – offene Dateien schließen und erneut auswerfen.“, „„{Name}“ antwortet nicht – Auswerfen abgebrochen.“, „„{Name}“ lässt sich hier nicht auswerfen.“). Bei Erfolg: jedes Panel, dessen Pfad das Laufwerk oder ein Ordner darin ist, wechselt sofort in den nächsten vorhandenen Elternordner (bleibt nur das Mount-Verzeichnis oder „/“: Benutzerordner); Orte-Zwischenspeicher verwerfen; Seitenleiste neu aufbauen. Fundstelle: `ui/mainwindow.py:1741`, `:1762`.
- **M-32 Lesezeichen setzen (_add_bookmark)** – Pfad = aktueller Ordner des Panels (sonst aktives Panel). Label = letzter Pfadteil, bei „/“ der Pfad. Existiert schon ein Lesezeichen mit genau diesem Pfad → still nichts. Sonst `[Label, Pfad]` ans Ende von `bookmarks` hängen, speichern, Seitenleiste neu aufbauen, Statusmeldung „Lesezeichen gesetzt: {Label}“ (3000 ms). Keine Prüfung, ob der Ordner existiert. Fundstelle: `ui/mainwindow.py:2034`.
- **M-33 Lesezeichen entfernen nach Index (_remove_bookmark)** – Aus dem Orte-Untermenü: gültiger Index → Eintrag entfernen, speichern, Seitenleiste neu; keine Statusmeldung. Fundstelle: `ui/mainwindow.py:2046`.
- **M-34 Lesezeichen per Ablegen auf die Seitenleiste (_add_bookmark_path)** – Nur wenn der Pfad ein existierender Ordner ist und noch kein Lesezeichen mit diesem Pfad existiert; Label wie M-32; anhängen, speichern, Seitenleiste neu, „Lesezeichen gesetzt: {Label}“ (3000 ms). Fundstelle: `ui/mainwindow.py:2054`.
- **M-35 Lesezeichen entfernen per Pfad (_remove_bookmark_path)** – Aus dem Seitenleisten-Kontextmenü: alle Lesezeichen mit diesem Pfad entfernen; war keins da → nichts. Sonst speichern, Seitenleiste neu, Statusmeldung „Lesezeichen entfernt: {Label}“ (3000 ms; Label des ersten Treffers). Fundstelle: `ui/mainwindow.py:2068`.
- **M-36 Lesezeichen umordnen (_reorder_bookmarks)** – Die Seitenleiste liefert die neue Pfadreihenfolge. Neue Liste = Lesezeichen in dieser Pfadreihenfolge (unbekannte Pfade ignoriert), danach alle Lesezeichen, deren Pfad in der gelieferten Liste fehlt, in alter Reihenfolge. Nur speichern, wenn sich etwas geändert hat; kein Neuaufbau, keine Meldung. Fundstelle: `ui/mainwindow.py:2081`.

### Seitenleiste – Stern-Menü (Lesezeichen / Orte)

- **S-18 Favoriten-Stern und Ersatz bei ausgeblendetem Mittelsteg** – Im Mittelsteg sitzt der Stern-Knopf (Objektname `bookmarksBtn`, Symbol `bookmarks.svg`, Barrierefreiheitsname „Lesezeichen / Orte“, Tooltip „Lesezeichen / Orte · aktive Dateiseite {Lage}“ mit Lage „links/rechts“ bzw. „oben/unten“, bei 3 Fenstern „links/Mitte/rechts“ bzw. „oben/Mitte/unten“). Ist der Mittelsteg ausgeblendet (`show_action_bar` False), enthält das Rechtsklick-Menü der Dateiliste nach einem Trennstrich: „Seitenleiste anzeigen“ (abhakbar, Zustand = `show_sidebar`, schaltet und speichert), „Lesezeichen / Orte …“ (öffnet das Stern-Menü), „Aufträge anzeigen“, „Anordnung wechseln“, „Einstellungen …“. Die Seitenleiste selbst ist der dauerhafte Ersatz für den Stern. Fundstelle: `ui/mainwindow.py:272-275`, `ui/mainwindow.py:1625-1629`, `ui/mainwindow.py:1921-1937`.
- **S-19 Stern-Menü (Orte-Menü)** – Öffnen: läuft schon ein Einlesen → Statuszeile „Orte werden bereits eingelesen …“ (1500 ms), sonst Thread „sc-places“ mit collect_places (Zwischenspeicher vorher verworfen). Ist inzwischen ein anderes Fenster aktiv, wird das Menü verworfen. Inhalt: alle Orte in Erzeugungsreihenfolge (S-05: Standard, Cloud, Netzwerk, Laufwerke, Favoriten – also NICHT die Gruppenreihenfolge der Leiste und ohne `sidebar_places_order`), Trennstrich bei jedem Wechsel der Art (Cloud nach Standard hat eigenen Trennstrich); Trennstrich; falls Favoriten vorhanden Untermenü „★ Lesezeichen entfernen“ mit je einem Eintrag pro Favorit (Beschriftung ohne Stern, entfernt per Index); Trennstrich; „★ Aktuellen Ordner als Lesezeichen speichern“ (wie S-13, Pfad = Fenster; bereits vorhanden → nichts); „Versteckte Dateien anzeigen“ (abhakbar, `show_hidden`); „Aktualisieren“ (aktualisiert das Fenster, nicht das Menü). Position: Mit Mittelsteg neben dem Steg zur aktiven Seite hin (waagerecht: links vom Steg mit 4 px Abstand für das erste Fenster, sonst rechts davon; gestapelt: über bzw. unter dem Steg, 4 px), ohne Mittelsteg: linke obere Ecke des aktiven Fensters + 40 px nach unten. Fundstelle: `ui/mainwindow.py:1631-1705`, `ui/mainwindow.py:2034-2052`.

## 4. Seitenleiste

### Seitenleiste – Aufbau und Gruppen

- **S-01 Zweck und Grundverhalten** – Schmale Leiste links neben den Dateifenstern. Ein Klick auf einen Eintrag navigiert immer das gerade aktive Dateifenster dorthin (Ersatz für den Favoriten-Stern, wenn der Mittelsteg ausgeblendet ist). Ordner lassen sich von außen auf die Leiste ziehen (werden Favoriten); Einträge der Gruppen „Orte“ und „Favoriten“ lassen sich innerhalb ihrer Gruppe per Ziehen umsortieren. Sichtbarkeit über `show_sidebar` (Standard: False). Fundstelle: `ui/sidebar.py:1-7`, `ui/mainwindow.py:985-1002`.
- **S-02 Aufbau des Widgets** – Senkrechtes Layout, Ränder links 0, oben 2, rechts 0, unten 2 px, Abstand 0. Von oben nach unten: (1) Liste (nimmt allen Restplatz, Stretch 1), (2) Filterfeld, (3) Frei-Anzeige (Label mit Zeilenumbruch, anfangs unsichtbar). Objektnamen für das Stylesheet: Widget `sideBar`, Liste `sideBarList`, Filterfeld `sideBarFilter`, Frei-Anzeige `sideBarFree`. Liste: Einzelauswahl, keine wechselnden Zeilenfarben, Ziehen und Ablegen aktiv (internes Verschieben, Standardaktion Verschieben, Ablage-Indikator sichtbar), eigenes Kontextmenü. Fundstelle: `ui/sidebar.py:147-158`, `ui/sidebar.py:226-265`.
- **S-03 Gruppen und Reihenfolge** – Feste Gruppenreihenfolge (wörtlich): „Laufwerke“, „Orte“, „Netzwerk“, „Favoriten“. Zuordnung nach Art des Ortes: `mount` → „Laufwerke“, `place` → „Orte“, `cloud` → „Orte“, `network` → „Netzwerk“, `bookmark` → „Favoriten“; unbekannte Art → „Orte“. Leere Gruppen werden komplett weggelassen (kein Kopf). Je Gruppe erst ein Kopf-Eintrag mit dem Gruppennamen (nicht anklickbar, nicht wählbar, nicht ziehbar – Darstellung siehe D-Stylesheet: gedämpfte Farbe, Schriftgewicht 600, transparenter Hintergrund), dann die Einträge. Innerhalb von „Laufwerke“, „Netzwerk“ und „Favoriten“ Reihenfolge wie geliefert (Favoriten = Reihenfolge der Liste `bookmarks`), in „Orte“ siehe S-08. Fundstelle: `ui/sidebar.py:21-25`, `ui/sidebar.py:410-442`.
- **S-04 Eintragsbeschriftung und Tooltip** – Text = Beschriftung des Ortes (inkl. Präfixzeichen, siehe S-05). Tooltip: „{Beschriftung}\n{Pfad}“; ist der Pfad leer, wird die URI genommen („{Beschriftung}\n{URI}“); sind beide leer, nur die Beschriftung. Es gibt keine Bild-Symbole in der Leiste, nur die Textpräfixe. Fundstelle: `ui/sidebar.py:430-439`.
- **S-05 Quellen der Einträge (collect_places)** – Reihenfolge der Erzeugung, doppelte Pfade (bzw. bei leerem Pfad doppelte URI) werden verworfen, der erste gewinnt:
  1. Standardorte (Art `place`, ohne Präfix): „Persönlicher Ordner“ (= Benutzerordner), dann je erster existierender Unterordner des Benutzerordners: „Downloads“ (Downloads), „Dokumente“ (Dokumente, sonst Documents), „Bilder“ (Bilder, sonst Pictures), „Musik“ (Musik, sonst Music), „Videos“ (Videos, sonst Filme, sonst Movies), „Schreibtisch“ (Schreibtisch, sonst Desktop). Nur aufgenommen, wenn der Ordner existiert (Prüfung mit Zeitlimit 3 s).
  2. Cloud-/Sync-Ordner (Art `cloud`, Beschriftung Präfix Zeichen U+2601 „Wolke“ + Leerzeichen + Name): Kandidaten in dieser Reihenfolge: „Sync (Syncthing)“ ~/Sync, „Dropbox“ ~/Dropbox, „Google Drive“ ~/GoogleDrive, „Google Drive“ ~/Google Drive, „OneDrive“ ~/OneDrive, „Nextcloud“ ~/Nextcloud, „pCloud“ ~/pCloudDrive; nur macOS zusätzlich jeder Unterordner von ~/Library/CloudStorage (alphabetisch sortiert), Beschriftung = Ordnername, bei dem nur der ERSTE Bindestrich durch „ · “ ersetzt wird (z. B. „GoogleDrive-name@x“ → „GoogleDrive · name@x“). Doppelte Ziele (gleicher realpath, z. B. ~/Dropbox als Symlink auf CloudStorage) nur einmal; bei gleichem Ziel gewinnt der Pfad, der KEIN Symlink ist. Nur existierende aufgenommen (Zeitlimit 3 s).
  3. Netzwerk (Art `network`, nur Linux): SMB-Lesezeichen aus `$XDG_CONFIG_HOME` (sonst ~/.config) `/gtk-3.0/bookmarks` und `/gtk-4.0/bookmarks`; Zeilen „URI Beschriftung“, nur Schema `smb` mit Host; Benutzer/Passwort werden aus der URI entfernt; fehlende Beschriftung → „SMB-Freigabe“. Beschriftung Präfix Zeichen U+1F310 „Globus“ + Leerzeichen. Ist die Freigabe bereits unter gvfs eingehängt: Pfad = gvfs-Pfad. Sonst Pfad leer, URI gesetzt, Beschriftung mit Zusatz „ · nicht verbunden“.
  4. Laufwerke (Art `mount`): Einträge der Mount-Verzeichnisse – macOS: /Volumes; Linux: /media/$USER, /mnt, `$XDG_RUNTIME_DIR` (sonst /run/user/UID) + /gvfs. Alphabetisch sortiert, nur Verzeichnisse (Prüfung mit Zeitlimit 1,5 s). Beschriftung Präfix Zeichen U+26C3 + Leerzeichen + Name, wobei „,share=“ durch „ · “ ersetzt wird (gvfs-SMB). Dazu Auswurf-Art (S-16). Hinweis: Auch das Startvolume unter /Volumes (z. B. „Macintosh HD“) erscheint, aber ohne Auswerfen.
  5. Favoriten (Art `bookmark`): jeder Eintrag [Beschriftung, Pfad] aus `bookmarks`, Beschriftung Präfix Zeichen U+2605 „Stern“ + Leerzeichen; ungültige Einträge (weniger als 2 Elemente) übersprungen; KEINE Existenzprüfung.
  Fundstelle: `core/mounts.py:381-444`, `core/platformpaths.py:381-449`.
- **S-06 Schutz vor hängenden Laufwerken (Quellen)** – Jede Existenzprüfung läuft in eigenem Thread mit hartem Zeitlimit (Standard 3,0 s, Laufwerkseinträge 1,5 s). Reißt das Zeitlimit, gilt der Pfad 60 s lang als „tot“ und wird ohne neuen Thread sofort übersprungen; antwortet er später wieder, wird die Markierung gelöscht. Ergebnis von collect_places wird 15 s zwischengespeichert (Schlüssel = Favoritenliste); die Leiste verwirft diesen Zwischenspeicher aber vor jedem eigenen Einlesen. Fundstelle: `core/mounts.py:22-84`, `core/mounts.py:383-390`.
- **S-07 Einlesen im Hintergrund (refresh)** – Läuft bereits ein Einlesen, wird der Aufruf ignoriert. Sonst: Favoritenliste holen (Fehler → leer), Zwischenspeicher verwerfen, Daemon-Thread „sc-sidebar“ startet collect_places (Fehler → leere Liste) und meldet das Ergebnis an den GUI-Thread, der die Liste neu füllt (S-09). Auslöser: erstes Anzeigen der Leiste (wenn noch keine Orte und kein Einlesen läuft), Kontextmenü „Aktualisieren“, Favorit hinzugefügt/entfernt (per Drop, Stern-Menü oder Kontextmenü), nach erfolgreichem Auswerfen, bei geänderter Laufwerks-Signatur (S-17). Fundstelle: `ui/sidebar.py:366-394`, `ui/mainwindow.py:2042-2078`, `ui/mainwindow.py:2213-2217`.
- **S-08 Reihenfolge der Gruppe „Orte“ (sidebar_places_order)** – Einträge der Gruppe „Orte“ (Standard- und Cloud-Orte) werden nach der gespeicherten Pfadliste `sidebar_places_order` (Standard: []) sortiert: Pfade in der Liste nach ihrem Index; nicht enthaltene Pfade dahinter, untereinander in der ursprünglichen Erzeugungsreihenfolge (stabil). Andere Gruppen werden nicht umsortiert. Fundstelle: `ui/sidebar.py:396-408`.
- **S-09 Neu füllen der Liste** – Merkt den Pfad des aktuell hervorgehobenen Eintrags, leert die Liste, baut Gruppen nach S-03 auf, setzt danach die Hervorhebung wieder auf den gemerkten Pfad (falls vorhanden) und fordert eine Breitenanpassung an (S-21). Einträge in „Laufwerke“ und „Netzwerk“ sind nicht ziehbar. Fundstelle: `ui/sidebar.py:410-442`.

### Seitenleiste – Bedienung

- **S-10 Klick** – Einfacher Klick (Qt itemClicked, löst auch beim Doppelklick aus) auf einen Eintrag (nicht auf Gruppenkopf) aktiviert den Ort im AKTIVEN Dateifenster: Hat der Ort einen Pfad → Fenster wechselt dorthin. Kein Pfad, aber URI (nicht verbundene SMB-Freigabe, nur Linux) → Statuszeile „Netzwerkfreigabe wird verbunden …“, Hintergrund-Thread „sc-network-mount“ verbindet per `gio mount` (Zeitlimit 20 s); Erfolg → Fenster wechselt dorthin, Statuszeile „Netzwerkfreigabe verbunden“ (3000 ms); Fehler → Meldungsfenster Titel „NAS verbinden“, Text „Die Verbindung hat zu lange gedauert.“ (bei Zeitüberschreitung) bzw. „Die Netzwerkfreigabe ist noch nicht verbunden.“, gefolgt von Leerzeile und „Öffne „{Beschriftung}“ bitte einmal im normalen Dateimanager. Danach erscheint der Mount beim nächsten Öffnen des Orte-Menüs automatisch.“ Es gibt kein eigenes Doppelklick-Verhalten in der Liste. Fundstelle: `ui/sidebar.py:475-478`, `ui/mainwindow.py:1707-1739`.
- **S-11 Hervorhebung des aktiven Ortes** – Bei Wechsel des aktiven Fensters und bei Ordnerwechsel des aktiven Fensters wird der Eintrag hervorgehoben (aktuelle Zeile), dessen Pfad EXAKT dem Pfad des aktiven Fensters entspricht (erster Treffer); kein Treffer → keine Zeile hervorgehoben. Keine Präfix-/Elternordner-Suche. Fundstelle: `ui/sidebar.py:485-493`, `ui/mainwindow.py:1104-1105`, `ui/mainwindow.py:1138-1139`.
- **S-12 Umsortieren per Ziehen** – Nur Einträge aus „Orte“ und „Favoriten“ sind ziehbar (internes Verschieben). Nach dem Ablegen wird geprüft, ob jede Gruppe nur eigene Einträge enthält (Zeilen unter einem Kopf müssen alle zu dessen Gruppe gehören). Ist eine Gruppe vermischt (Eintrag in fremde Gruppe gezogen), wird die Liste aus den bekannten Orten neu aufgebaut (Ziehen rückgängig). Sonst werden beide Reihenfolgen gemeldet: Favoriten-Pfadliste → `bookmarks` wird in dieser Reihenfolge neu geordnet (Einträge, die in der Meldung fehlen, hängen hinten an; gespeichert nur bei Änderung); Orte-Pfadliste → `sidebar_places_order` wird mit genau dieser Liste überschrieben. Fundstelle: `ui/sidebar.py:197-201`, `ui/sidebar.py:444-473`, `ui/mainwindow.py:226-229`, `ui/mainwindow.py:2081-2088`.
- **S-13 Favorit per Drop anlegen** – Ziehen von außen (Dateifenster, Finder): akzeptiert nur, wenn die Daten URLs enthalten und mindestens eine davon ein lokales existierendes Verzeichnis ist; sonst abgelehnt. Die Ablage wird immer als KOPIEREN bestätigt (nie als Verschieben, damit die Quelle nie gelöscht werden darf). Jeder abgelegte Ordnerpfad wird einzeln als Favorit angelegt: nur wenn Verzeichnis existiert und der Pfad noch nicht in `bookmarks` steht; Beschriftung = letzter Pfadteil (bei „/“ der Pfad selbst); angehängt ans Ende von `bookmarks` als [Beschriftung, Pfad]; Leiste wird neu eingelesen; Statuszeile „Lesezeichen gesetzt: {Beschriftung}“ (3000 ms). Dateien (keine Ordner) im Drop werden ignoriert. Fundstelle: `ui/sidebar.py:159-208`, `ui/mainwindow.py:2054-2066`.
- **S-14 Kontextmenü der Leiste** – Rechtsklick in die Liste. Einträge in dieser Reihenfolge, je nach angeklicktem Eintrag:
  1. „Auswerfen“ – nur wenn der Eintrag ein Laufwerk (Art `mount`) mit Pfad und nicht-leerer Auswurf-Art ist; danach ein Trennstrich.
  2. „Aktualisieren“ – immer (auch auf Gruppenkopf oder leerer Fläche); liest die Leiste neu ein (S-07).
  3. „Entfernen“ – nur bei Favoriten (Art `bookmark`) mit Pfad; entfernt alle Einträge mit diesem Pfad aus `bookmarks`, Leiste neu einlesen, Statuszeile „Lesezeichen entfernt: {Beschriftung}“ (3000 ms). Keine Sicherheitsabfrage.
  Fundstelle: `ui/sidebar.py:267-288`, `ui/mainwindow.py:2068-2079`.
- **S-15 Auswerfen (Ablauf)** – Nur wenn Pfad und Auswurf-Art gesetzt und dieses Laufwerk nicht schon gerade ausgeworfen wird (Sperrliste je Pfad). Statuszeile „„{Name}“ wird ausgeworfen …“ (Name = letzter Pfadteil). Daemon-Thread „sc-eject“: macOS `/usr/sbin/diskutil eject PFAD` (Art `disk`) bzw. `/usr/sbin/diskutil unmount PFAD` (Art `network`); Linux mit `gio`: `gio mount -e PFAD` bzw. `gio mount -u PFAD`; nie erzwungen; Zeitlimit 60 s. Ergebnistexte (wörtlich): Erfolg „„{Name}“ ausgeworfen.“ (disk) bzw. „„{Name}“ getrennt.“ (network); Zeitlimit „„{Name}“ antwortet nicht – Auswerfen abgebrochen.“; nicht möglich „„{Name}“ lässt sich hier nicht auswerfen.“ bzw. bei ungültiger Art „„{Name}“ lässt sich nicht auswerfen.“; Fehler mit Ausgabe „dissented by PID n (Programm)“ → „„{Name}“ wird noch von {Programm} benutzt – dort schließen und erneut auswerfen.“ (Programm = letzter Pfadteil der Klammerangabe, sonst „Prozess {PID}“); Ausgabe enthält „busy“ oder „in use“ → „„{Name}“ wird noch benutzt – offene Dateien schließen und erneut auswerfen.“; sonst „„{Name}“ ließ sich nicht auswerfen.“ (auch bei unerwarteter Ausnahme). Anzeige in der Statuszeile: Erfolg 4000 ms, Fehler 10000 ms. Bei Erfolg: alle Fenster, deren Pfad gleich dem Laufwerkspfad ist oder darunter liegt, springen sofort auf den Ersatzpfad (nächster existierender Elternordner; ist das nur /Volumes bzw. Mount-Verzeichnis oder „/“, dann Benutzerordner), Zwischenspeicher verwerfen, Leiste neu einlesen. Fundstelle: `ui/mainwindow.py:1741-1774`, `core/mounts.py:191-235`, `core/mounts.py:102-120`.
- **S-16 Auswurf-Art eines Laufwerks** – Wird beim Einlesen im Hintergrund bestimmt: „“ (nicht auswerfbar), `disk` oder `network`. realpath gleich „/“ → „“. macOS: Dateisystemtyp aus `/sbin/mount` (Zeile „GERÄT on MOUNTPUNKT (TYP, …)“, Zeitlimit 3 s, einmal je Einlesen); Mountpunkt unbekannt → „“; Typ in {smbfs, afpfs, nfs, webdav, cifs, ftp} → `network`; sonst `/usr/sbin/diskutil info -plist PFAD` (Zeitlimit 3 s): nur wenn „Internal“ exakt False UND („Ejectable“ oder „RemovableMediaOrExternalDevice“) wahr → `disk`, sonst „“. Linux: Elternordner heißt „gvfs“ → `network`; Elternordner ist /media/$USER und Pfad ist Mountpunkt → `disk`; sonst „“. Jede Ausnahme → „“. Fundstelle: `core/mounts.py:123-188`.
- **S-17 Laufwerke automatisch erkennen** – Ein Zeitgeber alle 2000 ms bildet im Hintergrund-Thread „sc-mounts“ eine Signatur aus den NAMEN in den Mount-Verzeichnissen (sortiert; nicht lesbar → leer markiert; nie in Laufwerke hinein). Ist das Programm nicht im Vordergrund, nur jeden 5. Takt (alle 10 s); bei minimiertem Fenster oder laufender Prüfung gar nicht. Erste Signatur = Basis. Ändert sie sich, Zwischenspeicher verwerfen und Leiste neu einlesen. Fundstelle: `ui/mainwindow.py:153-160`, `ui/mainwindow.py:2180-2217`, `core/mounts.py:87-99`.

### Seitenleiste – Breite, Schrift, Frei-Anzeige

- **S-20 Breitengrenzen** – Mindestbreite 100 px, Höchstbreite 420 px, Ersatzwert 190 px bei ungültigem Wert (clamp_sidebar_width). Der Trenner Leiste|Dateien ist 6 px breit, Leiste nicht einklappbar, Dehnfaktor Leiste 0 / Dateien 1, Tooltip des Trenners „Die Breite passt sich automatisch an die Einträge an“. Fundstelle: `ui/sidebar.py:26-36`, `ui/mainwindow.py:239-249`.
- **S-21 Autobreite (Formel)** – Wunschbreite = größte Textbreite aller Einträge (Gruppenköpfe gemessen in fetter Schrift, Einträge in normaler Schrift der Liste) + 30 px (Eintrags-Innenabstand 2×8 + Rahmen 2 + Luft 12) + Breite der senkrechten Bildlaufleiste, falls sie sichtbar ist und nicht als überblendende (transiente) Leiste gezeichnet wird; dann auf 100–420 begrenzt. Angewendet: verfügbar = max(100, Gesamtbreite des Trenners − Mindestbreite des Dateibereichs (größter Wert aus minimumWidth, minimumSizeHint, 1)); Breite = min(Wunschbreite, verfügbar); Dateibereich = max(Mindestbreite, Gesamt − Breite). Nur wenn Leiste sichtbar und Breite abweicht. Auslöser (über 30-ms-Einmal-Zeitgeber, zusammengefasst): Bildlaufleiste erscheint/verschwindet, Schrift geändert, Liste neu gefüllt, Leiste angezeigt, Trenner von Hand gezogen, Hauptfenster vergrößert/verkleinert, Einstellungen angewendet. Doppelklick (links) auf den Trenner passt sofort an. Folge: Von Hand gezogene Breite springt nach 30 ms auf die Autobreite zurück. `sidebar_width` (Standard: 190) wird nicht mehr gelesen oder geschrieben (Altwert). Fundstelle: `ui/sidebar.py:126-141`, `ui/sidebar.py:340-359`, `ui/mainwindow.py:250-256`, `ui/mainwindow.py:1269-1285`, `ui/mainwindow.py:1307-1309`, `ui/mainwindow.py:2378-2379`.
- **S-22 Einfluss auf Mindestbreite des Hauptfensters** – In gestapelter Anordnung erhöht die sichtbare Leiste die Mindestbreite des Hauptfensters nur um ihre MINDESTbreite (100) + Trennerbreite (6), damit lange Favoriten das Fenster nicht verbreitern. Fundstelle: `ui/mainwindow.py:612-616`.
- **S-23 Schriftgröße der Leiste** – `sidebar_font_size` (Standard: 0). 0 = Programmschrift (Schrift aus `font_family`/`font_size`); sonst Punktgröße auf 8–22 begrenzt, Familie wie Programmschrift. Gilt für Liste, Filterfeld und Frei-Anzeige; wird bei jedem Anwenden der Darstellung explizit gesetzt, danach Breitenanpassung. Fundstelle: `ui/appearance.py:125-131`, `ui/sidebar.py:332-338`, `ui/mainwindow.py:992-996`.
- **S-24 Frei-Anzeige in der Leiste** – Label fest ganz unten (unter dem Filterfeld). Text „Frei {frei}/{gesamt}“ (Größen nach D-30, z. B. „Frei 120,5 GB/494 GB“) des aktiven Fensters. Sichtbar nur, wenn ALLE gelten: Fußzeilen aus (`show_panel_footers` False), `free_space_location` = "sidebar", Leiste sichtbar, Datenträgergröße bekannt (>0). Leerer Text → ausgeblendet. Sonst steht die Frei-Anzeige (bei ausgeblendeten Fußzeilen) im Fenstertitel als „SimpliNC {Version} — Frei …“. Stil: gedämpfte Farbe, Innenabstand 6/8/4/8 px (oben/rechts/unten/links), Linie 1 px oben in Rahmenfarbe, Zeilenumbruch erlaubt. Fundstelle: `ui/sidebar.py:259-263`, `ui/sidebar.py:361-364`, `ui/mainwindow.py:862-893`, `ui/appearance.py:181`.
- **S-25 Leiste ausblenden leert Filter** – Wird die Darstellung mit ausgeblendeter Leiste angewendet, wird der Namensfilter ALLER Fenster geleert (mit „vorherigen merken“), damit nie unsichtbar gefilterte Listen bleiben. Fundstelle: `ui/mainwindow.py:999-1002`.

### Seitenleiste – Schnellfilter

- **S-26 Filterfeld** – Einzeiliges Feld mit Platzhalter „Filter …“ und Löschknopf (x) rechts. Tooltip wörtlich: „Schnellfilter für das aktive Dateifenster: Teil des Namens tippen (Groß/Klein egal) oder Muster wie *.pdf. Grau erscheint ein früherer Filter — Return oder → übernimmt ihn. Esc leert, Enter/↓ springt in die Liste. Ausgeblendete Einträge verlieren ihre Markierung; Ordnerwechsel leert den Filter.“ Jede Textänderung (auch per Löschknopf) setzt sofort den Namensfilter des AKTIVEN Fensters (Filterlogik selbst liegt im Panel). Außenabstand 4 px oben/unten, 6 px links/rechts. Fundstelle: `ui/sidebar.py:245-258`, `ui/mainwindow.py:230-231`, `ui/appearance.py:182`.
- **S-27 Tasten im Filterfeld** – Esc: nur wenn Text nicht leer → Vorschlag und Text löschen, Taste verbraucht (bei leerem Feld läuft Esc normal weiter). Return/Enter: wird ein Vorschlag angezeigt → übernehmen (Text = Vorschlag), in den Verlauf, im Feld bleiben (nächstes Return springt); sonst: Text (ohne Randleerzeichen) nicht leer → in den Verlauf; dann Sprung in die Dateiliste des aktiven Fensters (Fokus; hat sie keine aktuelle Zeile und mindestens eine Zeile, wird Zeile 0 gewählt). Pfeil rechts: nur wenn ein Vorschlag angezeigt wird → übernehmen + in den Verlauf, Taste verbraucht; sonst normale Cursorbewegung. Pfeil runter: Text nicht leer → in den Verlauf; dann Sprung in die Liste wie bei Return. Fundstelle: `ui/sidebar.py:290-317`, `ui/mainwindow.py:1301-1305`.
- **S-28 Vorschlag (Autovervollständigen-Regel)** – Wird nur bei Benutzereingabe (nicht bei programmatischer Textänderung) neu berechnet: Vorschlag leeren; wenn Text nicht leer und Cursor am Textende: erster Eintrag im Verlauf (neueste zuerst), der LÄNGER als der Text ist und (Groß/Klein egal, casefold) mit dem Text beginnt. Sichtbar ist der Rest (Vorschlag ab Textlänge) nur, wenn: Feld hat Fokus, Vorschlag vorhanden, keine Textauswahl, Cursor am Ende, Vorschlag beginnt (casefold) weiterhin mit dem Text. Zeichnung: Restzeichen grau RGB(128,128,128) in derselben Schrift, links bündig ab Cursor-Mitte + 1 px, senkrecht mittig in der Cursorhöhe, beschnitten bis rechter Innenrand minus Feldhöhe (Platz des Löschknopfs) bzw. minus 4 px ohne Löschknopf. Beispiel: Verlauf „simpli“, Eingabe „si“ → grau „mpli“; ein abweichender Buchstabe lässt ihn verschwinden. Übernehmen setzt den vollständigen Verlaufseintrag (mit dessen Groß-/Kleinschreibung) als Text. Fundstelle: `ui/sidebar.py:53-123`.
- **S-29 Filterverlauf** – `filter_history` (Standard: []), höchstens 20 Einträge, neueste zuerst. Aufnehmen: Text ohne Randleerzeichen; leer → nichts hinzu (nur Kürzung auf 20); Groß/Klein-Dubletten (casefold) werden entfernt, neuer Eintrag vorn. Gespeichert nur, wenn sich die Liste ändert. Aufnahme erfolgt bei Return/Enter/↓/→ (S-27) und zusätzlich, wenn das Panel einen Filter als „bewusst benutzt“ meldet (Signal name_filter_remembered des Panels; Bedingung liegt in panel.py). Fundstelle: `ui/sidebar.py:39-50`, `ui/mainwindow.py:319`, `ui/mainwindow.py:1291-1295`.
- **S-30 Filterfeld nachführen** – Bei Wechsel des aktiven Fensters und wenn das aktive Panel seinen Filter ändert (z. B. Ordnerwechsel leert ihn), wird das Feld auf den Filter des Panels gesetzt – nur wenn sich der Text ohne Randleerzeichen unterscheidet; dabei Vorschlag verwerfen und Text ohne Rückmeldung (Signale blockiert) setzen. Fundstelle: `ui/sidebar.py:319-330`, `ui/mainwindow.py:1090-1091`, `ui/mainwindow.py:1297-1299`.
- **S-31 Rücksetz-Modus** – `filter_reset_mode` (Standard: "folder"; jeder andere Wert als "leave" gilt als "folder"). "folder": Filter bleibt beim Wechsel ins andere Fenster oder in eine andere App stehen, erst Ordnerwechsel leert ihn (Hinweis im Fenster zeigt aktiven Filter). "leave": beim Wechsel des aktiven Fensters wird der Filter des verlassenen Fensters geleert; wird das Programm inaktiv (andere App vorn), werden die Filter ALLER Fenster geleert (jeweils mit „vorherigen merken“). Fundstelle: `ui/mainwindow.py:1086-1091`, `ui/mainwindow.py:1287-1289`, `ui/mainwindow.py:2127-2132`.

### Seitenleiste und Filter (fensterseitig)

- **F-101 Versteckte Dateien (_set_hidden)** – `show_hidden` = Wert, sofort speichern; allen drei Panels setzen und neu einlesen. Fundstelle: `ui/mainwindow.py:1259`.

- **F-102 Seitenleiste ein/aus (_set_sidebar_visible)** – `show_sidebar` = Wert, speichern; F-70. Fundstelle: `ui/mainwindow.py:1265`.

- **F-110 Leistenbreite anstoßen (_apply_sidebar_width)** – Startet nur den 30-ms-Timer F-47. Fundstelle: `ui/mainwindow.py:1269`.

- **F-111 Leistenbreite an Inhalt (_fit_sidebar_width)** – Timer stoppen. Leiste unsichtbar → nichts. `total` = Summe der Seitenleisten-Splittergrößen; `needed = max(Mindestbreite Inhaltsbereich, Mindest-Größenhinweis Inhaltsbereich, 1)`; `available = max(100, total − needed)` (100 = SIDEBAR_MIN_WIDTH); `width = min(Wunschbreite der Leiste, available)`. Weicht die aktuelle Leistenbreite ab: Splitter auf [width, max(needed, total − width)] setzen und F-26. Wunschbreite (Teil sidebar): längster Eintrag (Gruppenköpfe fett gemessen) + 16 + 2 + 12, plus Scrollleistenbreite bei sichtbarer, nicht-überlagernder Scrollleiste, begrenzt auf 100 … 420. Die Breite wird nicht gespeichert; `sidebar_width` (Standard: 190) wird hier nicht benutzt (Altwert). Auslöser: Timer F-47 (Leiste meldet Bedarf, Fenstergröße geändert, Griff verschoben, F-70 bei sichtbarer Leiste), Doppelklick auf den Griff. Fundstelle: `ui/mainwindow.py:1272`, `ui/sidebar.py:27`, `ui/sidebar.py:340`.

- **F-113 Seitenleiste verschoben (_sidebar_moved)** – Zieht der Nutzer den Griff: Timer F-47 starten (die Breite springt danach wieder auf die Inhaltsbreite zurück) und F-26. Fundstelle: `ui/mainwindow.py:1307`.

- **F-105 Filter-Rücksetz-Modus (_filter_reset_mode)** – `filter_reset_mode` (Standard: "folder") == "leave" → "leave", alles andere → "folder". „folder“: Filter bleibt bis zum Ordnerwechsel stehen (auch beim Panelwechsel). „leave“: Filter wird zusätzlich geleert beim Verlassen des Panels (F-80) und wenn die App in den Hintergrund geht (alle drei Panels, vorherigen merken). Fundstelle: `ui/mainwindow.py:1287`, `ui/mainwindow.py:2127`.

- **F-106 Filter merken (_remember_filter)** – Neue Liste: Muster trimmen; nur Text-Einträge der alten Liste behalten; leeres Muster → alte Liste auf 20 gekürzt; sonst alle Einträge entfernen, die ohne Beachtung von Groß/Klein (Unicode-Casefold) gleich sind, Muster vorn einfügen, auf 20 Einträge kürzen (neueste zuerst). Nur wenn sich die Liste von `filter_history` unterscheidet: setzen und speichern. Auslöser: Filter in Seitenleiste übernommen; Panel meldet Filter gemerkt. Fundstelle: `ui/mainwindow.py:1291`, `ui/sidebar.py:39`, `ui/sidebar.py:42`.

- **F-107 Panelfilter geändert (_panel_filter_changed)** – Nur wenn das meldende Panel aktiv ist: Filterfeld der Seitenleiste auf diesen Text setzen. Fundstelle: `ui/mainwindow.py:1297`.

- **F-108 Mit Return in die gefilterte Liste (_focus_filtered_list)** – Fokus in die Dateiliste des aktiven Panels; hat diese keinen aktuellen Eintrag, aber Zeilen → Zeile 0 auswählen. Fundstelle: `ui/mainwindow.py:1301`.

- **F-48 Rückkehr in die App** – App verliert den Vordergrund: bei Filter-Modus „leave“ alle drei Panel-Filter leeren (vorherigen merken), sonst nichts. App wird wieder aktiv: läuft der Poll-Timer und ist das Fenster nicht minimiert → sofort alle sichtbaren Panels prüfen (statt bis zu 10 s zu warten). Fundstelle: `ui/mainwindow.py:2127` (Bereich Teil B).

## 5. Dateiaktionen

### Aktionen

- **A-01 Aktionsverteiler (_dispatch)** – Gemeinsamer Einstieg für Mittelsteg und Funktionsleiste. Mittelsteg-Knöpfe (nur Symbol, 42×40 px, Tooltip „{Label} · Auswahl des aktiven Panels · nur Mausbedienung“): „Kopieren“ = `copy`, „Verschieben“ = `move`, „Papierkorb“ = `trash`. Funktionsleiste (Tooltip „{Langname} · nur Mausbedienung“): „Info“ = `info` (Langname „Eigenschaften“), „Editor“ = `edit` (Langname „Editieren“), „Neuer Ordner“ = `mkdir`, „Neue Datei“ = `newfile`, „Packen“ = `pack`, „Auspacken“ = `unpack`. Zusätzlich bekannte Aktionen `link`, `rename`, `quit` (Langname „Beenden“; OFFEN: kein Knopf mit `quit`/`link`/`rename` in den gezeigten Listen `FUNCTIONS`/`PRIMARY_FUNCTIONS`). Quellen = `selection_paths()` des aktiven Panels. Wirkung je Aktion: `info` → A-02; `edit` → A-03; `copy` → A-05 (nur mit Quellen, Ziel `_other()`); `move` → A-05 verschieben (nur mit Quellen); `mkdir` → A-14 Ordner; `newfile` → A-14 Datei; `trash` → A-12 (nur mit Quellen); `link` → A-16; `rename` → A-15; `pack` → A-17; `unpack` → A-18; `quit` → Fenster schließen (H-25/H-26). Keine Tastenkürzel (reine Mausbedienung). Fundstelle: `ui/mainwindow.py:1312`, `:45–58`, `:342–411`.
- **A-02 Info** – Mit Quellen: Eigenschaftenfenster für die ERSTE Quelle (erste Markierung bzw. Cursor-Eintrag), nicht-modal, je Klick ein neues Fenster. Ohne Quellen nichts. Fundstelle: `ui/mainwindow.py:1315`.
- **A-03 Editor (_edit_path)** – Funktionsleiste: Ist der Cursor-Eintrag eine Datei (kein Verzeichnis), diese im Editor öffnen; sonst (kein Eintrag, „..“, Ordner, .app) einen NEUEN leeren Text im Editor starten. Auftrag „Öffnen“ (A-19-Mechanik) mit: Editor-Programm = `editor_application` (Standard: `""` → Systemeditor), `new_document` = kein Pfad, Arbeitsordner = Ordner des aktiven Panels. Auftragstitel „Öffne im Editor: {Name}“ bzw. „Öffne neuen Text im Editor“. Fehlertexte des Auftrags: „Der Ordner für den neuen Text ist nicht verfügbar.“, „Bitte eine vorhandene Datei zum Bearbeiten auswählen.“, sonst Fehlerausgabe des Programms (max. 2000 Byte) oder „Anwendung konnte nicht geöffnet werden (Code {n}).“ – gewartet wird höchstens 0,8 s auf einen frühen Fehler. Fundstelle: `ui/mainwindow.py:1320`, `:1419`, `core/fsops.py:995`.
- **A-04 Kopieren/Verschieben per Knopf** – Ohne Zieldialog, Ziel immer `_other()` (im 3-Fenster-Modus also das nächste Panel zyklisch, nicht frei wählbar). Fundstelle: `ui/mainwindow.py:1323–1328`.
- **A-05 Übertragung einreihen (_queue_transfer)** – Ziel = übergebenes Zielpanel oder `_other()`; Quellpanel = übergebenes oder aktives. Kopier-/Verschiebeauftrag (Titel „Kopiere {Name}“/„Bewege {Name}“, bei mehreren „… {n} Objekte“) in den aktuellen Ordner des Zielpanels über A-13. Nur beim Verschieben und nur wenn der Auftrag angenommen wurde: das Zielpanel wird aktiv. Beim Kopieren bleibt das Quellpanel aktiv. Fundstelle: `ui/mainwindow.py:1430`.
- **A-06 Abgelegtes einreihen (_queue_dropped)** – Für Ziehen-und-Ablegen (aus anderem Panel, anderem Fenster oder Finder). Abbruch ohne Meldung, wenn: Zielpanel nicht zu diesem Fenster gehört; Quellpanel = Zielpanel und kein Ziel-Unterordner angegeben (Ablegen auf freie Fläche im eigenen Panel); Quellpanel angegeben, aber nicht aus diesem Fenster; keine Pfade; irgendein Pfad existiert nicht (auch defekte Links zählen als existent); Ziel-Unterordner angegeben, aber kein Ordner; Ziel liegt in/auf einer Quelle (A-07). Ziel = angegebener Unterordner (absolut) oder aktueller Ordner des Zielpanels. Erst Auftrag einreihen (A-13, Kopie oder Verschieben je nach Ablege-Art), DANN Zielpanel aktiv machen (in dieser Reihenfolge, damit die Quellmarkierungen vor dem Seitenwechsel gesichert sind) – das Aktivieren geschieht auch, wenn der Auftrag abgelehnt wurde. Fundstelle: `ui/mainwindow.py:1440`.
- **A-07 Schutz „nie in sich selbst“ (_inside_any)** – Wahr, wenn das Ziel (absolut) gleich einer Quelle ist oder mit „{Quelle ohne abschließenden Trenner}/“ beginnt. Reiner Textvergleich der absoluten Pfade (keine Auflösung von Links). Der Kopierauftrag prüft im Kern zusätzlich mit aufgelösten Pfaden („Ziel und Quelle sind identisch: {Name}“, „Der Zielordner liegt innerhalb von „{Name}“ — das würde endlos kopieren.“). Fundstelle: `ui/mainwindow.py:1465`, `core/fsops.py:315`.
- **A-08 Übertragen in beliebigen Ordner (_queue_transfer_to)** – Quellen und Ziel absolut machen. Abbruch mit Statusmeldung „Dorthin geht es nicht (Ziel ist die Quelle selbst oder schon ihr Ordner).“ (4000 ms), wenn: keine Quellen, Ziel in/auf einer Quelle, oder ALLE Quellen bereits direkt im Zielordner liegen. Sonst Auftrag über A-13; als Zielpanel gilt das erste Panel (auch unsichtbare), dessen Pfad exakt dem Ziel entspricht, sonst keins (dann kein Cursor-Nachführen). Kein Panelwechsel. Fundstelle: `ui/mainwindow.py:1471`.
- **A-09 Neuer Ordner mit Auswahl (_new_folder_with_selection)** – Leere Quellen → nichts. Namensdialog (A-14-Dialog) mit Text „Name des neuen Ordners für die Auswahl:“. Abbruch oder leerer Name (nach Entfernen von Leerraum am Rand) → nichts. Name „.“, „..“, mit „/“ oder Nullzeichen → Warnung, Titel „Neuer Ordner mit Auswahl“, Text „Bitte nur einen einzelnen Namen eingeben.“. Sonst: Auftrag „Ordner anlegen“ im Panelordner; nach erfolgreichem Anlegen soll der Cursor auf den neuen Ordner (H-13). Erst wenn dieser Auftrag den Zustand „fertig“ erreicht hat, wird (im nächsten Ereignisdurchlauf) ein Verschiebeauftrag aller Quellen in den neuen Ordner eingereiht (Quell- und Zielpanel = dieses Panel). Scheitert das Anlegen (z. B. Name existiert), wird nichts verschoben. Fundstelle: `ui/mainwindow.py:1482`.
- **A-10 Letztes Verschieben rückgängig (_undo_last_move)** – Nur über das Kontextmenü (M-13). Nichts gemerkt → „Nichts zum Rückgängigmachen.“ (3000 ms). Laufen/warten Aufträge → „Rückgängig geht erst, wenn alle Aufträge fertig sind.“ (4000 ms), Merker bleibt. Sonst: gemerkte Einträge nach Ursprungsordner gruppieren, Merker löschen, je Ursprungsordner ein Rückgängig-Auftrag (Titel „Rückgängig: {Name} zurück“ bzw. „Rückgängig: {n} Objekte zurück“). Der Auftrag prüft vor dem Zurückschieben je Eintrag die Identität (Gerät + Inode per lstat); fehlt der Eintrag oder ist es ein anderer, wird er übersprungen (H-10 meldet das). Namenskonflikte am Ursprungsort laufen über den normalen Konfliktdialog. Fundstelle: `ui/mainwindow.py:1506`, `core/fsops.py:878`.
- **A-11 Merken der letzten Verschiebung** – Nach JEDEM beendeten Verschiebeauftrag (nicht Rückgängig-Auftrag), der mindestens einen Wurzeleintrag wirklich verschoben hat (nicht nur kopiert, Ziel per lstat prüfbar), wird der Merker überschrieben mit Liste (Ziel, (Gerät, Inode), Ursprungsordner der Quelle). Ein Verschiebeauftrag ohne wirklich verschobene Wurzel (z. B. nur kopiert aufs andere Laufwerk, abgebrochen) lässt den alten Merker unverändert. Nur die letzte Verschiebung ist rückgängig machbar. Der Merker wird nicht gespeichert (nur Sitzung). Fundstelle: `ui/mainwindow.py:2243`, `core/fsops.py:390`.
- **A-12 In den Papierkorb (_queue_trash, _trash_from_context)** – Leere Liste → nichts. Sonst Papierkorb-Auftrag (Titel „Lösche {Name}“ bzw. „Lösche {n} Objekte“) über A-13 mit aktivem Panel als Quellpanel (für das Entmarkieren). Keine Sicherheitsabfrage vorab; scheitert der Papierkorb, fragt der Konfliktdialog („Verschieben in den Papierkorb fehlgeschlagen.“ / „„{Name}“ endgültig löschen?“ – Details im Dialog-Teil). Fundstelle: `ui/mainwindow.py:1523`, `:1969`.
- **A-13 Auftrag annehmen (_add_task)** – Nimmt der Auftragsverwalter keine Aufträge mehr an (nach „Nach Abschluss beenden“/„Abbrechen und beenden“) → Rückgabe „abgelehnt“, nichts passiert (keine Meldung). Bei Verschiebeauftrag mit Zielpanel: laufende Verschiebe-Nummer +1 und merken (Zielpanel, Zielordner, Navigationsstand des Zielpanels, Nummer) für das Cursor-Nachführen (H-13). Mit Quellpanel und Quellen: nur die Quellen, die im Quellpanel tatsächlich markiert sind, werden für späteres Entmarkieren gemerkt (H-11). Dann an den Verwalter: Warteschlange, höchstens 2 Dateiaufträge gleichzeitig (bei `gentle_operations` nur 1), Öffnen-Aufträge haben einen eigenen Platz (max. 1 gleichzeitig, auch während Kopien). Fundstelle: `ui/mainwindow.py:1526`, `core/fsops.py:1052–1134`.
- **A-14 Neue Datei / Neuer Ordner (_create_entry)** – Namensdialog: Fenstertitel „SimpliNC“, Mindestbreite 420, Text „Neuer Ordnername:“ bzw. „Neuer Dateiname:“, leeres Eingabefeld, Knöpfe „Abbrechen“ und „OK“ (Standard, Eingabetaste bestätigt). Der Dialog selbst lehnt OK ab und zeigt eine rote Zeile unter dem Feld (verschwindet beim Tippen): „Bitte einen Namen eingeben.“ (nur Leerraum) bzw. „Bitte nur einen Dateinamen ohne Pfad eingeben.“ (genau „.“/„..“, „/“ oder Nullzeichen). Nach OK wird Leerraum am Rand entfernt; ist der Rest leer → nichts; ist er „.“/„..“/enthält „/“ oder Nullzeichen → Warnung mit Titel „Neuer Ordner“ bzw. „Neue Datei“ und Text „Bitte nur einen einzelnen Namen eingeben.“. Sonst Auftrag (Titel „Erstelle Ordner: {Name}“/„Erstelle Datei: {Name}“, erscheint nicht in der Fortschrittsanzeige) im Ordner des aktiven Panels: Ordner per mkdir; Datei exklusiv neu mit Rechten 0644 (existiert sie, Fehler – nie überschreiben). Nach Erfolg Cursor auf den neuen Eintrag (H-13). Fundstelle: `ui/mainwindow.py:1543`, `ui/dialogs.py:25–85`, `core/fsops.py:910`.
- **A-15 Umbenennen (_rename)** – Kein Cursor-Eintrag → nichts. Namensdialog mit Text „Neuer Name:“, vorbelegt mit dem alten Namen; markiert ist der Name ohne Endung (bei „a.txt“ nur „a“), sonst alles. Nach OK Leerraum am Rand entfernen; leer, unverändert oder mit „/“ → still nichts. Auftrag „Benenne um: {alter Name}“: existiert der neue Name schon → Fehler „Der Name existiert bereits.“, sonst umbenennen. Bei Erfolg: eine Markierung des alten Pfads wird auf den neuen übertragen; Cursor auf den neuen Namen (H-13). Fundstelle: `ui/mainwindow.py:1559`, `core/fsops.py:942`.
- **A-16 Symbolischen Link (_make_link)** – Kein Cursor-Eintrag → nichts. Auftrag „Erstelle symbolischen Link“: im Ordner von `_other()` wird ein Link mit gleichem Namen erzeugt, der auf den absoluten Quellpfad zeigt; existiert der Name, wird „{Name} (2){.ext}“, „(3)“ … bis 999 gewählt. Kein Dialog. Fundstelle: `ui/mainwindow.py:1574`, `core/fsops.py:969`.
- **A-17 Packen (_pack)** – Keine Quellen → nichts. Vorschlag: bei einer Quelle „{Name}.zip“ (Name ohne abschließenden „/“), bei mehreren „Archiv.zip“. Zielordner = Ordner von `_other()`. Dialog: Titel „SimpliNC — Packen“, Text „ZIP-Archiv erstellen“, darunter „Ziel: {Zielordner}“ (mit der Maus markierbar), Eingabefeld mit Vorschlag (markiert: Teil vor „.zip“), Auswahlliste Kompression „Schnell“ (Stufe 1), „Normal“ (6, vorgewählt), „Klein“ (9), Knöpfe „Abbrechen“ und „Packen“; Namensprüfung wie A-14. Abbruch → nichts. Name: Leerraum am Rand entfernen; endet er nicht (ohne Groß/Klein) auf „.zip“, wird „.zip“ angehängt. Auftrag „Packe {Dateiname}“ mit Quellen (aktives Panel als Quellpanel für Entmarkieren). Fundstelle: `ui/mainwindow.py:1581`, `ui/dialogs.py:596`.
- **A-18 Auspacken (_unpack)** – Kein Cursor-Eintrag oder Verzeichnis → still nichts. Ist der Name kein bekanntes Archiv (Endung, ohne Groß/Klein: .zip, .7z, .rar, .tar, .tar.gz, .tgz, .tar.bz2, .tbz2, .tar.xz, .txz) → Hinweisfenster Titel „Auspacken“, Text „Der Eintrag ist kein bekanntes Archiv.“. Sonst Auftrag „Entpacke {Name}“ in den Ordner von `_other()`, Quellpanel = aktives (Archiv wird nach Erfolg entmarkiert). Wirkt nur auf den Cursor-Eintrag, nicht auf Markierungen. Fundstelle: `ui/mainwindow.py:1602`, `core/archive.py:21–25`.
- **A-19 Öffnen (_open_path, _open_context_entry)** – Doppelklick/Eingabe auf eine Datei im Panel sowie M-05 bei Nicht-Ordnern: Öffnen-Auftrag „Öffne: {Name}“ (nicht in der Fortschrittsanzeige) startet das Standardprogramm; gewartet wird höchstens 0,8 s auf einen frühen Fehler (Fehlertext = Fehlerausgabe, sonst „Anwendung konnte nicht geöffnet werden (Code {n}).“). Fundstelle: `ui/mainwindow.py:1347`, `:1963`, `core/fsops.py:995`.
- **A-20 Eigenschaften (_show_info)** – Nicht-modales Eigenschaftenfenster (Titel „SimpliNC — Eigenschaften“) für den Pfad; Inhalt im Dialog-Teil. Fundstelle: `ui/mainwindow.py:1425`.
- **A-21 Terminal mit Agent öffnen (_open_agent_terminal)** – (1) Programmpfad des Agenten jetzt neu suchen (PATH plus `~/.local/bin`, `~/bin`, `/opt/homebrew/bin`, `/usr/local/bin`, `/opt/local/bin`, alle `~/.nvm/versions/node/*/bin`). Nicht gefunden → Statusmeldung „{Label} ist nicht installiert.“ (4000 ms; Label Codex/Claude/Muse). (2) Terminalprogramm: standardmäßig „Terminal“; nur auf macOS und bei `terminal_application` = `iterm2`: ist iTerm2 installiert (App „iTerm*.app“ in `/Applications` oder `~/Applications` mit Bundle-ID `com.googlecode.iterm2`), dann iTerm2, sonst Statusmeldung „iTerm2 nicht gefunden – Terminal wird verwendet.“ (4000 ms) und weiter mit Terminal. (3) Befehl bauen (A-22) im Ordner des AKTIVEN Panels mit Zusatzparametern aus `agent_args_{agent}` (Standard: `""`). Fehler → Statusmeldung mit dem Fehlertext (4000 ms), z. B. „Agent-Parameter fehlerhaft: Anführungszeichen prüfen.“, „Agent-Parameter fehlerhaft: Text erwartet.“, „Kein Terminal gefunden (gnome-terminal, konsole, xfce4-terminal, x-terminal-emulator oder xterm).“. (4) Starten (A-23). Fundstelle: `ui/mainwindow.py:1350`, `core/platformpaths.py:91–160`.
- **A-22 Befehlsaufbau Terminal + Agent** – Zusatzparameter: leer/nur Leerraum → keine; sonst wie eine POSIX-Shell in Wörter zerlegt (Anführungszeichen beachtet, KEINE Ersetzung von ~, *, $). Programmzeile = Programmpfad + Parameter, jedes Wort shell-sicher gequotet.
  - macOS: Shellbefehl `cd {Ordner gequotet} && {Programmzeile}` (ohne `exec`: nach Ende des Agenten bleibt eine Shell offen). Ausgeführt über `osascript` mit Skriptzeilen als `-e` und dem Shellbefehl als Argument (nie in den Skripttext eingebettet). Terminal-Skript: läuft Terminal schon → `do script` (neues Fenster); sonst aktivieren, bis zu 30×0,1 s auf ein Fenster warten, dann `do script … in window 1` (Startfenster nutzen), ohne Fenster `do script`; zum Schluss aktivieren. iTerm2-Skript: aktivieren; war es nicht gestartet, bis zu 30×0,1 s auf ein Fenster warten; gibt es Fenster → im vorderen (ersatzweise ersten) Fenster neuer Tab mit Standardprofil; sonst neues Fenster mit Standardprofil; in die neue Sitzung den Shellbefehl schreiben.
  - Linux: erstes vorhandene Programm in dieser Reihenfolge: `gnome-terminal --working-directory={Ordner} -- {Programm} {Parameter}`; `konsole --workdir {Ordner} -e {Programm} {Parameter}`; `xfce4-terminal --working-directory={Ordner} -x {Programm} {Parameter}`; `x-terminal-emulator -e sh -c "cd {Ordner} && exec {Programmzeile}"`; `xterm -e sh -c "…"` (wie zuvor). Keines → Fehler (A-21).
  Fundstelle: `core/platformpaths.py:33–88`, `:163–236`.
- **A-23 Terminal starten (_start_terminal)** – Linux: losgelöst starten (überlebt SimpliNC); scheitert der Start → „Terminal konnte nicht gestartet werden ({agent}).“ (4000 ms; {agent} = Befehlsname, z. B. „claude“). macOS: `osascript` als überwachter Prozess (Standardausgabe verworfen). Endet er nicht normal oder mit Code ≠ 0: Fehlerausgabe lesen; enthält sie „-1743“ → „SimpliNC darf {App} nicht steuern – Systemeinstellungen › Datenschutz & Sicherheit › Automation.“, sonst „{App} konnte nicht geöffnet werden ({agent}).“ (je 8000 ms; {App} = „Terminal“ oder „iTerm2“). Startet osascript gar nicht → „{App} konnte nicht gestartet werden ({agent}).“ (4000 ms). Wurde das Fenster inzwischen zerstört, keine Meldung. Fundstelle: `ui/mainwindow.py:1378`.
- **A-24 Agentenliste** – Feste Liste in dieser Reihenfolge: `codex` „Codex“, `claude` „Claude“, `muse` „Muse“. Einmalig beim Programmstart wird geprüft, welche gefunden werden (Suchpfade wie A-21); nur diese erscheinen im Kontextmenü (M-16). Unbekannter Agentname → wie nicht installiert. Terminal-Apps: `terminal` „Terminal“, `iterm2` „iTerm2“. Fundstelle: `core/platformpaths.py:28–30`, `:117`, `ui/mainwindow.py:135`.
- **A-25 Ort aktivieren (_activate_place)** – Aus Orte-Menü (M-29) oder Seitenleiste (dort immer für das aktive Panel). Hat der Ort einen Pfad → Panel wechselt dorthin. Kein Pfad und keine Netzadresse → nichts. Sonst (nicht verbundene SMB-Freigabe): Statusmeldung „Netzwerkfreigabe wird verbunden …“ (ohne Zeitlimit), Verbindung im Hintergrund-Thread (`sc-network-mount`): schon eingehängt → dessen Pfad; nur Linux mit `gio`: `gio mount {URI}` mit 20 s Zeitlimit, danach bis 2 s auf den Mount-Pfad warten; sonst Fehlercode. Fundstelle: `ui/mainwindow.py:1707`, `core/mounts.py:348`.
- **A-26 Netzwerkverbindung fertig (_network_finished)** – Orte-Zwischenspeicher verwerfen. Mit Pfad → Panel wechselt dorthin, Statusmeldung „Netzwerkfreigabe verbunden“ (3000 ms). Sonst Statuszeile leeren und Hinweisfenster, Titel „NAS verbinden“, Text: bei Zeitüberschreitung „Die Verbindung hat zu lange gedauert.“, sonst „Die Netzwerkfreigabe ist noch nicht verbunden.“, gefolgt von Leerzeile und „Öffne „{Label}“ bitte einmal im normalen Dateimanager. Danach erscheint der Mount beim nächsten Öffnen des Orte-Menüs automatisch.“ ({Label} = Label des Ortes, wie im Menü angezeigt, also inklusive Weltkugel-Zeichen U+1F310 und Zusatz „ · nicht verbunden“). Auf macOS endet jeder Versuch mit diesem Hinweis, wenn die Freigabe nicht schon eingehängt ist. Fundstelle: `ui/mainwindow.py:1724`.
- **A-27 Konflikt-Warteschlange (_queue_conflict, _next_conflict)** – Jede Rückfrage eines Auftrags (Namenskonflikt, Fehler, Papierkorb) wird hinten angehängt. Es ist immer höchstens EIN Konfliktdialog offen. Nächster: vordersten Konflikt nehmen; existiert der Auftrag nicht mehr, ist er abgebrochen oder wartet nicht mehr auf Antwort (Zustand ≠ „fragt“) → verwerfen und im nächsten Ereignisdurchlauf den nächsten prüfen. Sonst Konfliktdialog nicht-modal öffnen (zerstört sich beim Schließen selbst), nach vorn holen. Nur der fragende Auftrag wartet; die Oberfläche bleibt bedienbar. Schließen per X oder Escape = „Überspringen“. Fundstelle: `ui/mainwindow.py:2091–2109`, `ui/dialogs.py:815–833`.
- **A-28 Konflikt beantwortet (_conflict_answered)** – Antwort (und „für alle“-Haken) an den Auftrag weitergeben, Dialogverweis löschen, im nächsten Ereignisdurchlauf den nächsten Konflikt zeigen. Fundstelle: `ui/mainwindow.py:2111`.
- **A-29 Pfad in Zwischenablage (_copy_path_to_clipboard)** – Vollständigen Pfad als Text in die System-Zwischenablage, Statusmeldung „Pfad kopiert: {Pfad}“ (4000 ms). Fundstelle: `ui/mainwindow.py:1787`.

### Rückfragen (Konflikte, Fehler) und Antworten

- **K-19 Konflikt-Objekt** – Felder: Auftrags-ID, Art (`exists` = Ziel existiert, `trash_fallback` = Papierkorb gescheitert, `operation_error` = Fehler bei einem Schritt), Quelle, Ziel, „ist Ordner“, Metadaten Quelle, Metadaten Ziel, Detailtext, „wiederholbar“. Metadaten je Pfad (per lstat, Links nicht folgen): Art „Datei“ / „Ordner“ / „Symbolischer Link“, Größe (bei Ordnern leer – nie st_size eines Ordners anzeigen), Änderungszeit ns, Statusänderungszeit ns, Gerät, Inode, Modus. Fundstelle: `core/fsops.py:81-138`.
- **K-20 Antworten (interne Werte wörtlich)** – „overwrite“ (Überschreiben), „skip“ (Überspringen), „rename“ (Umbenennen), „delete“ (endgültig löschen), „cancel“ (Auftrag abbrechen), „retry“ (Wiederholen). Dazu Kennzeichen „für alle“. Fundstelle: `core/fsops.py:142-144`.
- **K-21 Rückfrage-Ablauf (deadlock-frei)** – Ist für die Konfliktart bereits eine „für alle“-Antwort gespeichert und die Frage nicht erzwungen → diese Antwort sofort verwenden, keine Frage. Sonst: Zustand „wartet auf Antwort“, Fortschritt erzwungen, Konflikt-Signal an GUI, dann in Schleife je 0,2 s auf Antwort warten; wird dabei abgebrochen → Antwort „cancel“. Kommt keine Antwort-Daten → „skip“. „Für alle“ wird nur bei overwrite/skip/rename/delete gespeichert (nicht bei retry/cancel), und zwar je Konfliktart (je Auftrag, nicht global). Danach vorheriger Zustand zurück. Fundstelle: `core/fsops.py:224-244`.
- **K-22 Erzwungene Rückfragen** – Fehler-Rückfragen (`operation_error`) und die erneute Zielprüfung unmittelbar vor dem Veröffentlichen (K-34) werden immer erzwungen gestellt, also nie durch „für alle“ beantwortet. Papierkorb-Rückfragen werden in der GUI (interaktive Fehler an) ebenfalls immer gestellt. Fundstelle: `core/fsops.py:273-274,577,847-851`.
- **K-23 Fehlerbehandlung je Schritt** – Bei einem Fehler: Fehlerereignis senden (K-27); Detailtext = vorgegebene Meldung oder „<Basisname>: <Systemfehlertext oder Ausnahme>“. Wenn interaktiv und nicht abgebrochen: erzwungene Rückfrage `operation_error` mit Detail und Kennzeichen „wiederholbar“. Antwort „retry“ zählt nur, wenn wiederholbar und nicht abgebrochen → Schritt wird wiederholt, KEIN Fehler gezählt. Antwort „cancel“ → Auftrag abbrechen. Sonst Detailtext in die Fehlerliste, weiter mit nächstem Objekt („skip“). Fundstelle: `core/fsops.py:268-280`.
- **K-24 Wiederholbarkeit** – Ein Schritt ist nur wiederholbar, wenn die Quelle seit Beginn unverändert ist (gleiche Metadaten inkl. Gerät/Inode/Zeiten) und der Fehler eine echte Systemfehlernummer hat (bzw. Phase ≠ „verify“). Hat sich die Quelle während der Rückfrage verändert → Fehler „Quelle wurde während der Rückfrage verändert“, kein Wiederholen. Bei Wiederholung einer Datei wird bytes_done auf den Stand vor dem Versuch zurückgesetzt. Fundstelle: `core/fsops.py:282-296,479-493`.
- **K-25 Einstellung `confirm_overwrite_default`** – In den Standardwerten mit „ask“ vorhanden, wird aber im gesamten Code (core und ui) nirgends gelesen; es gibt also keine voreingestellte Konfliktantwort, es wird immer gefragt (außer „für alle“ innerhalb eines Auftrags). Fundstelle: `core/settings.py:70`. OFFEN: ob der Nachbau die Einstellung überhaupt anbieten soll.
- **K-26 Schutz paralleler Ziele (Ziel-Sperren)** – 64 feste Sperren; Sperre für einen Zielpfad = Hash(normalisierter absoluter Pfad, Groß/Klein nach OS-Regel) mod 64. Kopieren/Bewegen hält die Sperre für die ganze Übertragung einer Wurzel; Umbenennen, Link, Packen (Archivdatei) und Entpacken (je Mitglied/Ordner) ebenso. Verhindert, dass zwei parallele Aufträge dasselbe Ziel als „frei“ sehen und sich gegenseitig still ersetzen. Fundstelle: `core/fsops.py:36-41`.
- **K-27 Fehlerereignis (für Protokoll)** – Enthält nur: Aktion, Phase, Quelle, Ziel, Fehlerklassenname, errno – nie Rohfehlertexte. Aktion: „delete“ bei Phase delete; sonst „move“ bei Verschieben; „copy“ bei Übertragungen; „trash“ beim Papierkorb-Auftrag; sonst „task“. Fehler, die ohne Rückfrage-Mechanismus direkt an die Fehlerliste gehängt werden (Anlegen, Umbenennen, Packen …), erzeugen ein Ereignis Aktion „task“, Phase „task“, Typ „other“ mit erster Quelle und Zielordner. Phasen: count, copy, directory, symlink, verify, remove_source, trash, delete, preflight, worker. Fundstelle: `core/fsops.py:94-101,254-266`.

### Kopieren / Verschieben (CopyTask)

- **K-28 Vorprüfung Ziel in Quelle** – Vor allem anderen, je Quelle: Ziel = Zielordner + Basisname (Quelle ohne abschließenden Schrägstrich). (a) Ziel und Quelle sind (absolut, normalisiert) derselbe Pfad, oder (b) realpath(Zielordner) == realpath(Quelle) → Meldung „Ziel und Quelle sind identisch: <Basisname>“. (c) Quelle ist echter Ordner (kein Link) und realpath(Zielordner) liegt darin → „Der Zielordner liegt innerhalb von „<Basisname>“ — das würde endlos kopieren.“ (deutsche Anführungszeichen, Geviertstrich). Systemfehler bei der Prüfung → dessen Text. Treffer: Fehler (Phase preflight, nicht wiederholbar, in der GUI als Rückfrage gezeigt), Auftrag endet „fehlgeschlagen“ ohne irgendetwas zu kopieren. Fundstelle: `core/fsops.py:315-333,698-704`.
- **K-29 Zählphase mit Fingerabdruck** – Zustand „zählt“. Je Quelle ein Metadaten-Fingerabdruck des ganzen Baums (BLAKE2b, 16 Byte, Personalisierung „SimpliNC-move-v1“): Tiefensuche mit lstat (Links nie folgen), Kinder je Ordner nach Byte-Namen sortiert; je Eintrag eingerechnet: Länge+relativer Pfad, (Gerät, Inode, Modus, Größe, mtime_ns, ctime_ns), Link-Kennzeichen, bei Links Länge+Linkziel. Dabei Zählung (K-18). Schlägt das Zählen einer Quelle fehl (Fehler, ggf. Wiederholen), wird diese Quelle später NIE übertragen. Abbruch in der Zählphase → „abgebrochen“. Fundstelle: `core/fsops.py:408-474,713-715`.
- **K-30 Gleiches Laufwerk = Umbenennen** – Verschieben gilt nur als „gleiches Laufwerk“, wenn st_dev(lstat Quelle) == st_dev(stat Zielordner); im Zweifel (Fehler) nein. Gleiches Laufwerk und Ziel existiert noch nicht → direktes `rename`; Erfolg = sofort fertig (files_done +1, Quelle abgehakt, Rückgängig-Info K-41). Scheitert rename (z. B. EXDEV) oder existiert das Ziel → normaler Weg Kopieren + Quelle löschen (mit Konfliktdialog). Fundstelle: `core/fsops.py:303-312,718-727,779-789`.
- **K-31 Anderes Laufwerk = nur kopieren** – Verschieben auf ein anderes Laufwerk kopiert NUR, die Quelle wird nie gelöscht (Kennzeichen „herabgestuft“, Titel ggf. „Kopiere …“, K-17). Auch wenn sich das Laufwerk zwischen Prüfung und Löschen ändert, bleibt die Quelle. OFFEN: Wie die GUI dem Nutzer die Herabstufung meldet, steht in ui/. Fundstelle: `core/fsops.py:717-720,743-753`.
- **K-32 Quelle löschen nach Verschieben** – Nur wenn GENAU diese Wurzel ohne neuen Fehler übertragen wurde, nicht abgebrochen und weiterhin gleiches Laufwerk: Fingerabdruck erneut bilden; weicht er vom Zählphasen-Abdruck ab → Fehler „Quelle wurde nach dem Kopieren verändert; nicht entfernt“. Bei Datei/Link zusätzlich Stempelvergleich mit dem beim Kopieren geprüften Stempel (gleiche Meldung). Dann Datei/Link löschen bzw. Ordner rekursiv löschen. Fehler beim Löschen → „Quelle nicht entfernt: <Systemfehlertext>“ (Phase remove_source). Ein Fehler tief im Baum lässt den GANZEN Quellordner stehen. Fundstelle: `core/fsops.py:737-753,791-814`.
- **K-33 Konflikt beim Übertragen (Ziel existiert)** – Existiert das Ziel (lexists, auch kaputte Links): Rückfrage Art `exists` (mit „für alle“-Automatik). „cancel“ → Auftrag abbrechen. „skip“ → Objekt unvollständig (Wurzel gilt nicht als erledigt, wird bei Verschieben nicht gelöscht). „rename“ → neues Ziel mit freiem Namen (K-36). „overwrite“: Sind Quelle und Ziel unterschiedlich Ordner/Nicht-Ordner → Fehler „<Ziel-Art> nicht durch <Quell-Art> ersetzbar“ (Arten „Ordner“/„Datei“, z. B. „Ordner nicht durch Datei ersetzbar“), Objekt übersprungen. Ordner auf Ordner „überschreiben“ = ZUSAMMENFÜHREN: Zielordner bleibt, Inhalte werden einzeln übertragen, jede einzelne Kollision darin wird erneut gefragt (bzw. per „für alle“). Fundstelle: `core/fsops.py:605-632`.
- **K-34 Letzte Zielprüfung vor dem Veröffentlichen** – Jede Datei/jeder Link wird erst in eine Temporärdatei geschrieben; direkt vor dem Umbenennen auf den Zielnamen werden die aktuellen Ziel-Metadaten mit dem bei der Konfliktentscheidung gesehenen Stand verglichen. Gleich → `os.replace` (atomar, überschreibt Datei/Link). Ziel inzwischen verschwunden → einfach veröffentlichen. Ziel neu aufgetaucht oder verändert → erzwungene Rückfrage `exists` (trotz „für alle“): cancel → Abbruch; skip → unvollständig; rename → freier Name, erneut prüfen; overwrite → ist das Ziel ein Ordner: Fehler „<Name>: Ordner nicht durch Datei ersetzbar“, sonst neuen Stand akzeptieren und erneut prüfen. Fundstelle: `core/fsops.py:563-594`.
- **K-35 Einzeldatei kopieren (Puffer, Prüfungen)** – Quelle öffnen, fstat merken; Temporärdatei im Zielordner mit Präfix „.simplinc-“ und Endung „.part“ (zufälliger Mittelteil, exklusiv angelegt). Blockweise lesen/schreiben mit 4 MiB (`CHUNK = 4*1024*1024`); nach jedem Block Abbruchprüfung, bytes_done erhöhen, Fortschritt (gedrosselt). Danach flush + fsync. Prüfungen: geschriebene Bytes == Quellgröße und Größe der Temporärdatei == geschrieben, sonst „geschriebene Dateigröße stimmt nicht“; Stempel (Gerät, Inode, Modus, Größe, mtime_ns, ctime_ns) der offenen Quelle und von stat(Quelle, Links nicht folgen) gleich dem Anfangsstempel, sonst „Quelle wurde während des Kopierens verändert“. Dann Metadaten übertragen (K-37), Temporärdatei erneut fsync, Abbruchprüfung, Stempel noch einmal prüfen (gleiche Meldung), veröffentlichen (K-34). Fundstelle: `core/fsops.py:30,495-553`.
- **K-36 Freier Name bei „Umbenennen“** – Name zerlegt in Basis + letzte Endung (Endung = ab letztem Punkt, außer bei führendem Punkt). Kandidaten „<Basis> (2)<Endung>“, „<Basis> (3)<Endung>“ … bis „(999)“, erster nicht existierender (lexists) gewinnt; sonst „<Basis>.<6 Hex-Zeichen><Endung>“. Beispiele: „bild.jpg“ → „bild (2).jpg“, „Ordner“ → „Ordner (2)“, „a.tar.gz“ → „a.tar (2).gz“, „.bashrc“ → „.bashrc (2)“. Fundstelle: `core/fsops.py:336-342`.
- **K-37 Metadaten** – Nach dem Kopieren: Zugriffs-/Änderungszeit, Rechte und Flags wie `shutil.copystat` (Links nicht folgen); Fehler dabei werden bei Dateien ignoriert, bei Ordnern nur als Protokollereignis gemeldet (kein Fehler in der Liste). Erweiterte Attribute (xattr, ohne Links zu folgen) einzeln übertragen, jeder Fehler still ignoriert (z. B. Ziel-Dateisystem ohne xattr). Ordner-Metadaten werden erst NACH dem Inhalt gesetzt. Besitzer/Gruppe werden nicht übertragen. Fundstelle: `core/fsops.py:345-357,527-531,651-655`.
- **K-38 Ordner rekursiv** – Zielordner anlegen (vorhandener ist ok), Namen der Quelle lesen und sortieren (einfache Codepunkt-Sortierung), jeden Eintrag rekursiv übertragen; Fehler bei Anlegen/Lesen mit Rückfrage/Wiederholen (Phase directory). Abbruch eines Kindes beendet sofort; unvollständige Kinder machen den Ordner unvollständig. Fundstelle: `core/fsops.py:637-658`.
- **K-39 Symlinks** – Links werden NIE aufgelöst, sondern als Link kopiert: Temporärname wie K-35 anlegen, löschen, an seiner Stelle Symlink mit demselben Linkziel-Text erzeugen; Quelle muss unverändert sein („Quelle wurde während des Kopierens verändert“), dann wie K-34 veröffentlichen. Zählt als Datei. Fehler mit Rückfrage (Phase symlink). Ein Link auf einen Ordner wird ebenfalls als Link kopiert (kein Inhalt). Fundstelle: `core/fsops.py:634-635,666-696`.
- **K-40 .app-Bundles beim Kopieren** – Keine Sonderbehandlung in den Dateioperationen: ein .app ist ein Ordner und wird rekursiv (inkl. Links, Rechten, xattrs) kopiert/verschoben. Fundstelle: `core/fsops.py:637-658` (kein .app-Bezug in fsops).
- **K-41 Rückgängig-Information** – Nur wirklich verschobene Wurzeln (per Umbenennen oder Kopieren+Löschen erfolgreich) werden gemerkt: Quelle → (absolutes Ziel, (st_dev, st_ino) per lstat des Ziels, im Auftrags-Thread erhoben). Ist das Ziel nicht prüfbar → kein Rückgängig-Eintrag. Die GUI merkt sich nur das LETZTE Verschieben mit solchen Einträgen als Liste (Ziel, Identität, Ursprungsordner = Elternordner der Quelle). Fundstelle: `core/fsops.py:375-377,389-397`, `ui/mainwindow.py:2243-2245`.
- **K-42 Erledigte Ziele** – Nach Ende abrufbar: tatsächliche Zielpfade (nach evtl. Umbenennen) der vollständig erledigten Wurzeln in Quell-Reihenfolge (genutzt für Fokus auf das neue Objekt). Fundstelle: `core/fsops.py:383-405`.
- **K-43 Abschluss einer Kopie** – Nach erfolgreichem Kopieren einer Wurzel (kein Verschieben): Fingerabdruck erneut bilden; weicht er vom Zählphasen-Abdruck ab → Fehler „Quelle wurde während der Übertragung verändert“ (Phase verify), Wurzel gilt nicht als erledigt; sonst abgehakt. Fundstelle: `core/fsops.py:768-777`.
- **K-44 Abbruch-/Fehler-Aufräumen** – Bei Fehler oder Abbruch während einer Datei wird nur deren „.part“-Temporärdatei gelöscht. Bereits fertig veröffentlichte Dateien, angelegte Ordner und zusammengeführte Inhalte bleiben im Ziel (kein Rückrollen). Beim Verschieben bleibt die Quelle bei Abbruch/Fehler vollständig erhalten. Fundstelle: `core/fsops.py:548-553,596-602,730-733`.

### Papierkorb und endgültiges Löschen

- **K-46 Löschen = immer Papierkorb** – Je Pfad nacheinander: aktueller Name setzen, Fortschritt, Identität merken, in den Papierkorb legen; Erfolg → files_done +1. Fundstelle: `core/fsops.py:817-839`.
- **K-47 Papierkorb gescheitert** – Fehlerereignis (Phase trash); Detail „<Basisname>: <Fehlertext>“. Ist die Quelle verändert/verschwunden (Identität anders) und interaktiv → Fehler „Quelle verändert oder nicht mehr vorhanden“, nächster Pfad. Sonst Rückfrage Art `trash_fallback` mit Detail; „wiederholbar“ nur interaktiv und unverändert. Antworten: „cancel“ → Abbruch; alles außer „retry“/„delete“ (also „skip“) → Detail als Fehler, nächster Pfad. Vor „retry“/„delete“: Identität erneut prüfen, sonst „Quelle wurde während der Rückfrage verändert“. „retry“ → erneuter Papierkorb-Versuch. „delete“ → ENDGÜLTIG löschen (Datei/Link entfernen, Ordner rekursiv), files_done +1; Fehler dabei nie automatisch wiederholbar (rekursives Löschen kann schon Teile entfernt haben). Endgültiges Löschen gibt es nur als diese Ausweichantwort. Fundstelle: `core/fsops.py:840-875`.
- **K-48 macOS-Papierkorb nativ** – Über NSFileManager `trashItemAtURL:resultingItemURL:error:` (Objective-C-Laufzeit, ohne Zusatzbibliothek), Finder-Qualität: Namenskollisionen im Papierkorb löst das System, „Zurücklegen“ funktioniert, Millisekunden je Datei, keine Rechte-Rückfrage. URL per `fileURLWithPath:isDirectory:` (absoluter Pfad, Ordner-Kennzeichen per isdir). Aufrufe global serialisiert (Lock), je Aufruf eigener Autorelease-Pool. Fehlertext = localizedDescription des NSError, sonst „Papierkorb fehlgeschlagen: <absoluter Pfad>“. Fundstelle: `core/trash.py:1-91`.
- **K-49 Papierkorb-Ausweichweg** – Schlägt der macOS-Weg mit IRGENDEINER Ausnahme fehl (auch Ladefehler), wird still `send2trash` versucht (auf macOS langsame alte API, über 2 s je Datei); auf Linux immer `send2trash` (freedesktop-Papierkorb). Dessen Fehler gehen in K-47. OFFEN: genaue Fehlertexte von send2trash (Fremdbibliothek). Fundstelle: `core/trash.py:94-103`.

### Rückgängig (Verschieben)

- **K-50 Rückgängig-Auftrag** – Je Ursprungsordner ein eigener Auftrag (GUI gruppiert). Ist ein Verschieben-Auftrag mit Zieleinträgen; im Auftrags-Thread wird für jeden Eintrag lstat geprüft: (st_dev, st_ino) muss exakt der gemerkten Identität entsprechen, sonst (fehlt/ersetzt/neu angelegt) übersprungen und in „skipped“ gemerkt. Keiner gültig → sofort „fertig“. Sonst normales Verschieben zurück in den Ursprungsordner (Umbenennen, Konflikte über den normalen Dialog). GUI-Texte: „Nichts zum Rückgängigmachen.“ (3 s), „Rückgängig geht erst, wenn alle Aufträge fertig sind.“ (4 s; gesperrt, solange irgendein Auftrag aktiv), nach Ende bei Überspringen „Rückgängig: N Eintrag/Einträge übersprungen (fehlt oder inzwischen geändert).“ (6 s). Die Info wird beim Start des Rückgängig verbraucht (nur einmal). Nur im Kontextmenü, kein Tastenkürzel. Fundstelle: `core/fsops.py:878-907`, `ui/mainwindow.py:1505-1521,2238-2242`.

### Neu, Umbenennen, Link, Ordner mit Auswahl, Öffnen

- **K-51 Datei/Ordner anlegen** – Ordner: mkdir (nur eine Ebene, schlägt fehl, wenn vorhanden). Datei: exklusiv anlegen (O_CREAT|O_EXCL, Rechte 0644 vor umask), leer. Nie überschreiben. Fehler „<Name>: <Systemfehlertext>“, Zustand fehlgeschlagen. Nicht in der Titel-Anzeige (show_in_indicator = nein). Fundstelle: `core/fsops.py:910-939`.
- **K-52 Umbenennen** – Unter Ziel-Sperre: existiert der Zielname (lexists) → Fehler „Der Name existiert bereits.“; sonst `rename`. Fehler: Systemfehlertext. Hinweis: auf Groß/Klein-unempfindlichen Dateisystemen (macOS-Standard) scheitert damit auch eine reine Groß/Klein-Änderung („datei“ → „Datei“) mit „Der Name existiert bereits.“ – sofern die GUI das nicht vorher abfängt (OFFEN, liegt in ui/). Fundstelle: `core/fsops.py:942-966`.
- **K-53 Symbolischen Link anlegen** – Ziel = Zielordner (anderes Panel) + Basisname der Quelle; existiert der Name → freier Name nach K-36; Link-Inhalt = Quellpfad, wie übergeben (GUI übergibt absoluten Pfad). Fehler: Systemfehlertext. Fundstelle: `core/fsops.py:969-992`, `ui/mainwindow.py:1579`.
- **K-54 Neuer Ordner mit Auswahl** – Kein eigener Core-Auftrag: GUI prüft Namen (nicht „.“, „..“, kein „/“, kein NUL; sonst Meldung „Bitte nur einen einzelnen Namen eingeben.“ im Fenster „Neuer Ordner mit Auswahl“), legt den Ordner per K-51 an und startet NUR bei Erfolg ein Verschieben (K-30 ff.) der Auswahl in diesen Ordner. Fundstelle: `ui/mainwindow.py:1490-1503`.
- **K-55 Öffnen / Editor** – Systemprogramm starten (Befehle K-87 und K-88), stdin/stdout ins Leere, stderr in eine anonyme Temporärdatei. Bis 0,8 s auf Prozessende warten; läuft er dann noch → Erfolg (später ohne Beenden einsammeln). Exit-Code ≠ 0 → Fehler = erste 2000 Byte stderr oder „Anwendung konnte nicht geöffnet werden (Code N).“. Neuer Text ohne gültigen Arbeitsordner → „Der Ordner für den neuen Text ist nicht verfügbar.“; Bearbeiten ohne vorhandene Datei → „Bitte eine vorhandene Datei zum Bearbeiten auswählen.“. Neuer Text: Arbeitsverzeichnis des Prozesses = aktueller Ordner. Nicht in der Titel-Anzeige. Fundstelle: `core/fsops.py:995-1048`.

### Archive

- **K-56 Erkannte Archivformate** – Endung (Groß/Klein egal): .zip, .7z, .rar, .tar, .tar.gz, .tgz, .tar.bz2, .tbz2, .tar.xz, .txz. Fundstelle: `core/archive.py:21-25`.
- **K-57 Packen nur als ZIP** – Ziel = Archivpfad (GUI: Zielordner + eingegebener Name). Kompression Deflate, Stufe 1/6/9 (anderer Wert → 6); GUI-Auswahl „Schnell“=1, „Normal“=6 (vorausgewählt), „Klein“=9, Knopf „Packen“, Hinweiszeile „Ziel: <Pfad>“. Jeder Eintrag als ZIP64 erlaubt. Fundstelle: `core/archive.py:70-75,130-154`, `ui/dialogs.py:600-610`.
- **K-58 Packen: Vorprüfungen** – Je Quelle: realpath(Archiv) == realpath(Quelle) oder Archiv liegt in einem Quellordner (kein Link) → „Das Archivziel liegt in einer Quelle.“; existieren beide und sind dieselbe Datei (auch Hardlink) → „Archivziel und Quelle sind identisch.“. Fundstelle: `core/archive.py:99-108`.
- **K-59 Packen: Namen im Archiv** – Je Quelle wird der Baum (Stapel, unsortierte Verzeichnisreihenfolge, Links nicht folgen) durchlaufen; Archivname = Pfad relativ zum ELTERNordner der Quelle mit „/“ (Quellordnername ist also oberste Ebene). Doppelter Name → „Doppelter Name im Archiv: <Name>“. Nur reguläre Dateien, Ordner, Links; sonst „Nicht unterstützte Sonderdatei: <Name>“. Zählphase vor dem Schreiben (Dateien inkl. Ordner, Bytes regulärer Dateien). Fundstelle: `core/archive.py:77-118`.
- **K-60 Packen: Einträge schreiben** – Ordner: leerer Eintrag (Name mit „/“), Zeit/Rechte aus Dateisystem. Datei: Zeit/Rechte aus Datei (Zeiten vor 1980 werden auf 1980 geklemmt), blockweise 4 MiB, bytes_done = unkomprimierte Bytes. Symlink: Eintrag mit Unix-Herkunft (create_system 3), externe Attribute = st_mode << 16, Inhalt = Linkziel (Bytes), unkomprimiert-Typ wie Standard. Vor/nach jeder Datei und am Ende für ALLE Einträge Stempelvergleich, sonst „Quelle wurde verändert: <Name>“. Fundstelle: `core/archive.py:130-174`.
- **K-61 Packen: Ziel und Konflikt** – Unter Ziel-Sperre: existiert die Archivdatei → Rückfrage `exists` (Quell-Meta: Art Datei, Größe = Summe Bytes, Modus 0644). „skip“ → Auftrag sofort „fertig“ ohne Archiv; „rename“ → freier Name (K-36); „cancel“ → abgebrochen; „overwrite“ auf einen Ordner → „Datei und Ordner können einander nicht ersetzen: <Pfad>“. Schreiben in Temporärdatei „.simplinc-archive-XXXX.part“ im Zielordner, fsync, Veröffentlichen per K-34. Fehler (jeder, inkl. defekt) → Text der Ausnahme in Fehlerliste, „fehlgeschlagen“, kein Wiederholen-Dialog. Abbruch → „abgebrochen“. Temporärdatei wird immer entfernt. Fundstelle: `core/archive.py:119-191`.
- **K-62 Entpacken: Ziel** – Mitglieder werden DIREKT in den Zielordner (GUI: Pfad des anderen Panels) an ihren Archivpfaden ausgepackt; es wird kein eigener Unterordner nach dem Archivnamen angelegt. Zustand zuerst „zählt“, dann „läuft“. Fundstelle: `core/archive.py:194-200,327-339`, `ui/mainwindow.py:1611`.
- **K-63 Entpacken: Namensprüfung (Zip-Slip)** – Mitgliedsname unsicher, wenn leer, NUL, Backslash, beginnt mit „/“, enthält Teil „..“ oder erster Teil enthält „:“ → „Unsicherer Archivpfad: '<Name>'“ (Python-repr, also mit einfachen Anführungszeichen); Teile „.“ werden entfernt; leerer Rest → Eintrag ignoriert. Fundstelle: `core/archive.py:33-38,244-248`.
- **K-64 Entpacken: Zielwächter** – Vor jedem Anlegen/Veröffentlichen: realpath(Ziel) muss Zielordner oder darin sein, sonst „Archivziel führt aus dem Zielordner: <Pfad>“; Ziel = Archiv selbst → „Ein Archiv darf sich beim Auspacken nicht selbst ersetzen.“; kein Elternordner zwischen Ziel und Zielordner darf ein Symlink sein → „Symbolischer Link im Zielpfad: <Pfad>“; Wurzel erreicht ohne Zielordner → „Ziel außerhalb des Zielordners.“. Fundstelle: `core/archive.py:203-218`.
- **K-65 Entpacken: Ordner** – Ordner (auch implizite Elternordner, die nicht als Eintrag im Archiv stehen; diese mit Modus 0755, Zeit 0) werden rekursiv vom Elternteil her angelegt. Existiert der Ordner schon → Rückfrage `exists` (mit „für alle“): „skip“ → dieser Ordner UND alles darunter wird übersprungen; „rename“ → freier Name, Inhalt kommt dorthin; „overwrite“ → zusammenführen; Datei vs. Ordner → „Datei und Ordner können einander nicht ersetzen: <Pfad>“. Ziel ist Symlink → „Zielordner ist ein symbolischer Link: <Pfad>“. Rechte/Zeiten der Ordner werden am Ende in umgekehrter Reihenfolge gesetzt. Fundstelle: `core/archive.py:220-242,340-343`.
- **K-66 Entpacken: Dateien** – Konflikt wie K-61/K-33 (skip/rename/overwrite/cancel). Temporärdatei „.simplinc-extract-XXXX.part“ im Elternordner; Strom blockweise 4 MiB; mehr Bytes als angegeben → „Archivgröße stimmt nicht: <Name>“; weniger → „Archivinhalt ist unvollständig: <Name>“; fsync; Rechte = Modus & 0777 (nur wenn Modus ≠ 0, sonst bleiben die Rechte der Temporärdatei, i. d. R. 0600), Zeit = mtime (nur wenn ≠ 0). Dann Wächter, Veröffentlichen (K-34). Fundstelle: `core/archive.py:261-318,320-325`.
- **K-67 Entpacken: Symlinks** – Werden erst NACH allen Dateien angelegt. Linkziel darf nicht absolut sein, kein NUL/Backslash → sonst „Unsicheres Linkziel: <Name>“; aufgelöst (relativ zum Elternordner) muss es im Zielordner liegen → sonst „Linkziel außerhalb des Zielordners: <Name>“. ZIP: Linkziel max. 65 536 Byte, sonst „Linkziel ist zu lang.“. Fundstelle: `core/archive.py:273-283,369-378,396-399,411-412`.
- **K-68 ZIP auspacken** – Typ aus externen Attributen (oberste 16 Bit); nur Datei/Ordner/Link oder Typ 0 erlaubt, sonst „Sonderdatei im Archiv: <Name>“. Zeit aus dem DOS-Datum als lokale Zeit. Bytes gesamt ohne Links. Fundstelle: `core/archive.py:354-378`.
- **K-69 TAR auspacken** – Kompression automatisch erkannt (gz/bz2/xz). Erst alle Mitglieder einlesen (Fortschritt), dann schreiben. Nur Datei/Ordner/Symlink/Hardlink, sonst „Sonderdatei im Archiv: <Name>“. Hardlinks werden als vollständige eigene Datei mit dem Inhalt des verlinkten Mitglieds ausgepackt; Ziel kein reguläres Mitglied → „Ungültiger Hardlink im Archiv: <Name>“. Fundstelle: `core/archive.py:380-412`.
- **K-70 7z/RAR auspacken (externes 7-Zip)** – Programm `7zz`, sonst `7z` aus PATH; fehlt → „Zum sicheren Entpacken von 7z/RAR bitte 7-Zip installieren.“. Liste: `<tool> l -slt -ba -sccUTF-8 -- <Archiv>`, Ausgabe max. 32 MiB (sonst „Die Archivliste ist zu groß.“), streng UTF-8. Blöcke durch Leerzeile getrennt, Zeilen „Schlüssel = Wert“; Zeile ohne „ = “ oder doppelter Schlüssel → „Archivliste ist nicht eindeutig lesbar.“; doppelter Pfad → „Doppelter Name in der Archivliste: <Name>“; `Encrypted = +` → „Passwortgeschützte Archive werden nicht unterstützt.“; Ordner wenn `Folder = +` oder Attributes beginnt mit „D“; `Symbolic Link`/`Hard Link` gesetzt oder „ l“ in Attributes → „Links in externen Archivformaten werden nicht unterstützt.“; Größe aus `Size`; Zeit aus `Modified` (ISO, Nachkommastellen über 6 abgeschnitten); Rechte aus dem letzten Wort von Attributes, falls 10 Zeichen beginnend mit „-“ oder „d“ (rwx-Bits). Danach JE MITGLIED ein eigener Prozess `<tool> x -so -spd -bd -y -mmt2|-mmt1 -- <Archiv> <Name>`, dessen stdout gestreamt wird (Werkzeug schreibt nie selbst ins Ziel). Fundstelle: `core/archive.py:459-511`.
- **K-71 Externer Prozess: Abbruch und Fehler** – stderr in anonyme Temporärdatei. Wächter-Thread prüft alle 0,05 s auf Abbruch → terminate, 1 s warten, sonst kill. Nach dem Lesen wird in 0,1-s-Schritten auf das Ende gewartet; Exit-Code ≠ 0 → „Archivwerkzeug: <erste 1000 Byte stderr>“ bzw. „Archivwerkzeug: Fehler N“. Fundstelle: `core/archive.py:414-457`.
- **K-72 Entpacken: Ergebnis** – Jeder Fehler beendet den GANZEN Auftrag („fehlgeschlagen“, Text der Ausnahme; kein Überspringen/Wiederholen je Mitglied); unbekannte Endung → „Unbekanntes Archivformat“. Bereits ausgepackte Mitglieder bleiben liegen, nur die aktuelle „.part“-Datei wird entfernt. Mit übersprungenen Mitgliedern endet er „fertig“, gilt aber nicht als vollständig erledigt. Abbruch → „abgebrochen“. Fundstelle: `core/archive.py:327-352`.

### Dialoge

- **D-01 Namensprüfung (name_error)** – Ergebnis leer = gültig. Regeln in dieser Reihenfolge: Name nach Entfernen der Randleerzeichen leer → „Bitte einen Namen eingeben.“; Name ist genau „.“ oder „..“ oder enthält „/“ oder ein NUL-Zeichen → „Bitte nur einen Dateinamen ohne Pfad eingeben.“ Sonst gültig (Randleerzeichen werden hier NICHT entfernt; das tun die Aufrufer, z. B. „Neue Datei/Neuer Ordner“, „Packen“). Fundstelle: `ui/dialogs.py:25-30`.
- **D-02 NameInputDialog** – Modal, Titel „SimpliNC“ (Aktion steht nicht im Titel), Mindestbreite 420 px, Ränder 18/16/18/16, Abstand 12. Inhalt: Aufforderung (Label, fett 600), Eingabefeld mit Vorgabetext, Fehlerzeile (anfangs unsichtbar, Farbe `danger`, umbrechend), Knopfzeile rechts „Abbrechen“ und „OK“ (Standardknopf). Vorauswahl: ganzer Text markiert; haben Name UND Endung (Python splitext, letzte Endung; z. B. „bericht.txt“ → „bericht“, „a.tar.gz“ → „a.tar“; „.bashrc“ hat keine Endung) wird nur der Teil vor der Endung markiert. Return im Feld = OK. OK prüft mit D-01: Fehler → Text in Fehlerzeile anzeigen, Dialog bleibt offen; jede Benutzereingabe blendet die Fehlerzeile wieder aus. Rückgabe: (Text unverändert, angenommen ja/nein). Verwendete Aufforderungen: „Neuer Ordnername:“, „Neuer Dateiname:“, „Neuer Name:“ (Umbenennen, Vorgabe = aktueller Name), „Name des neuen Ordners für die Auswahl:“. Fundstelle: `ui/dialogs.py:33-85`, `ui/mainwindow.py:1488`, `ui/mainwindow.py:1543-1546`, `ui/mainwindow.py:1563`.
- **D-03 PackDialog** – Wie D-02, Aufforderung „ZIP-Archiv erstellen“, Titel „SimpliNC — Packen“, OK-Knopf heißt „Packen“. Reihenfolge: Aufforderung, Label „Ziel: {Zielordner}“ (Klartext, umbrechend, markierbar), Namensfeld, Fehlerzeile, Kompressions-Auswahl „Schnell“ (Stufe 1), „Normal“ (6, vorgewählt), „Klein“ (9), Knopfzeile. Vorgabename: bei genau einer Quelle deren letzter Pfadteil + „.zip“, sonst „Archiv.zip“; Ziel = Ordner des ANDEREN Fensters. Nach OK: Name ohne Randleerzeichen; endet er nicht (Groß/Klein egal) auf „.zip“, wird „.zip“ angehängt. Fundstelle: `ui/dialogs.py:596-610`, `ui/mainwindow.py:1580-1600`.
- **D-04 TargetPanelDialog** – Nur bei Kopieren/Verschieben über das Kontextmenü, wenn mindestens 2 andere sichtbare Fenster als Ziel in Frage kommen (Quellfenster nie dabei; bei genau einem direkt dorthin). Modal, Titel „SimpliNC — Kopieren nach …“ bzw. „SimpliNC — Verschieben nach …“, Mindestbreite 420, Ränder 18/16/18/16, Abstand 12. Text: „In welches Fenster kopieren? Ziel ist jeweils dessen aktuelles Verzeichnis.“ bzw. „… verschieben? …“. Je Ziel ein Optionsknopf „Fenster {n} — {Pfad}“ (n = 1 links, 2 Mitte, 3 rechts nach interner Reihenfolge links/Mitte/rechts), Tooltip = Pfad; erster vorgewählt. Knöpfe „Abbrechen“ und „Kopieren“ bzw. „Verschieben“ (Standardknopf). Fundstelle: `ui/dialogs.py:613-660`, `ui/mainwindow.py:2008-2028`, `ui/mainwindow.py:418-420`.
- **D-05 ConflictDialog – Rahmen** – NICHT modal (nur der fragende Auftrag wartet, GUI bleibt bedienbar); löscht sich beim Schließen selbst; immer nur einer gleichzeitig, weitere Konflikte warten in einer Schlange; veraltete Konflikte (Auftrag weg, abgebrochen oder nicht mehr im Zustand „fragt“) werden übersprungen. Titel „SimpliNC — Rückfrage“. Fehlerfall (`is_error`) = Art operation_error ODER Detailtext vorhanden: Mindestbreite 360, sonst 640. Abstand 10. Reihenfolge: Kopfzeile (fett 600, umbrechend), Objektzeile (Akzentfarbe, fett 600, Klartext, umbrechend), ggf. Grund (Detailtext, Klartext, umbrechend, markierbar), ggf. Zusatzzeilen (D-08), ggf. Vergleichstabelle (D-07), Kontrollkästchen „für alle“, Knopfraster. Fundstelle: `ui/dialogs.py:663-716`, `ui/mainwindow.py:2091-2115`.
- **D-06 ConflictDialog – Variante „exists“ (Ziel vorhanden)** – Kopf „Im Ziel ist bereits ein Eintrag mit diesem Namen vorhanden:“; Objekt „„{Zielname}““. Knöpfe in Reihenfolge: „Überspringen“ (skip, Standardknopf), „Beide behalten“ (rename), „Zusammenführen“ wenn Quelle Ordner ist und Ziel ein Ordner ist, sonst „Überschreiben“ (overwrite, Gefahrenstil = Text in `danger`-Farbe), „Aufgabe abbrechen“ (cancel). Fundstelle: `ui/dialogs.py:695-702`.
- **D-07 ConflictDialog – Vergleichstabelle (nur „exists“)** – Raster, Spaltenabstand 14, Zeilenabstand 5. Spaltenköpfe: leer, „Zu übertragen“, „Vorhanden im Ziel“ (Akzentfarbe, fett 600). Zeilen (Beschriftung mit Doppelpunkt): „Name:“ (letzter Pfadteil Quelle/Ziel), „Typ:“ („Datei“, „Ordner“ oder „Symbolischer Link“; fehlen Daten: Quelle „Ordner“ wenn Ordner sonst „Unbekannt“, Ziel „Unbekannt“), „Geändert:“ (Format TT.MM.JJJJ, HH:MM:SS, z. B. „06.07.2026, 13:07:42“; fehlend/ungültig „—“), „Größe:“ (fehlend „—“; Ordner „— (Ordnerinhalt wird einzeln geprüft)“; sonst exakte Bytezahl mit Punkt als Tausendertrenner + „ Byte · “ + D-30, z. B. „1.234.567 Byte · 1,2 MB“). Werte Klartext, umbrechend, markierbar. Hinweis: Es gibt keine Spalten „Art/Größe/Datum“, sondern diese vier Zeilen. Fundstelle: `ui/dialogs.py:729-765`, `ui/dialogs.py:789-813`.
- **D-08 ConflictDialog – Variante „operation_error“** – Titel „SimpliNC — Fehler bei Dateioperation“. Kopf „Der Auftrag wartet auf Ihre Entscheidung.“; Objekt = Quellpfad (falls leer Zielpfad, vollständiger Pfad). Danach Grund (falls vorhanden), „Ziel: {Zielpfad}“ (falls Ziel gesetzt), und wenn nicht wiederholbar: „Wiederholen ist für diesen Schritt nicht sicher möglich. Prüfen Sie Quelle und Ziel vor einem neuen Auftrag.“ Knöpfe: „Wiederholen“ (retry; nur aktiv, wenn wiederholbar), „Überspringen“ (skip, Standardknopf), „Auftrag abbrechen“ (cancel). Fundstelle: `ui/dialogs.py:679-685`, `ui/dialogs.py:717-727`.
- **D-09 ConflictDialog – Variante „trash_fallback“** – Kopf „Verschieben in den Papierkorb fehlgeschlagen.“ (wenn Detailtext vorhanden) bzw. „Auf diesem Laufwerk gibt es keinen Papierkorb.“; Objekt „„{Quellname}“ endgültig löschen?“. Knöpfe: falls wiederholbar zuerst „Papierkorb erneut versuchen“ (retry), dann „Überspringen“ (skip, Standardknopf), „Aufgabe abbrechen“ (cancel), „Endgültig löschen“ (delete, Gefahrenstil). Fundstelle: `ui/dialogs.py:686-694`.
- **D-10 ConflictDialog – „für alle“ und Knopfraster** – Kontrollkästchen „Diese Entscheidung für alle weiteren Konflikte der Aufgabe übernehmen“, nur sichtbar, wenn kein Fehlerfall (D-05). Knopfraster Abstand waagerecht 10, senkrecht 8: Fehlerfall → eine Spalte, Knöpfe untereinander, Mindestbreite 0; sonst zwei Spalten (Knopf i in Zeile i/2, Spalte i mod 2), Mindestbreite je 190 px. Antwort-Codes: overwrite, skip, rename, delete, cancel, retry. Knopf → Antwort senden mit „für alle“ = (Art ≠ operation_error UND kein Detailtext UND Kästchen angehakt), Dialog schließen. Fenster-X ohne vorherige Antwort = „skip“ mit „für alle“ = nein. Esc ohne vorherige Antwort = „skip“ wie ein Knopfdruck (also MIT angehaktem „für alle“, falls angehakt – Unterschied zum X). Jede Antwort wird genau einmal gesendet. Fundstelle: `ui/dialogs.py:767-787`, `ui/dialogs.py:815-833`.
- **D-11 InfoDialog (Eigenschaften)** – Nicht modal, Titel „SimpliNC — Eigenschaften“, Mindestbreite 460, Formular mit Abstand 10. Zeilen: „Name:“, „Ort:“, „Typ:“, „Größe:“, „Erstellt:“, „Geändert:“, „Rechte:“, „Linkziel:“; Werte anfangs „…“ (Klartext, umbrechend, markierbar); Name (letzter Pfadteil) und Ort (Elternordner) sofort gesetzt. Letzte Zeile Knopf „Schließen“. Aufruf mit dem ersten gewählten Eintrag des aktiven Fensters. Fundstelle: `ui/dialogs.py:836-873`, `ui/mainwindow.py:1315-1319`, `ui/mainwindow.py:1425-1428`.
- **D-12 InfoDialog – Laden im Hintergrund** – Daemon-Thread „sc-info“ liest per lstat (Links werden nicht verfolgt): Typ „Symbolischer Link“ / „Ordner“ / „Datei“; Größe: Ordner „Wird berechnet …“, sonst D-30; Erstellt: echte Erstellungszeit (macOS st_birthtime, Linux statx-btime falls verfügbar), Format „TT.MM.JJJJ, HH:MM:SS“, unbekannt „—“; Geändert: mtime, gleiches Format; Rechte: „{ls-Modus} ({Oktal})“, z. B. „-rw-r--r-- (644)“ bzw. „drwxr-xr-x (755)“ (Oktal = Modus UND 07777, ohne führende Null); Linkziel: Linkinhalt (readlink, unverändert) bzw. „—“, bei „—“ wird die Zeile „Linkziel:“ ausgeblendet. Bei Ordnern danach rekursiver Durchlauf ohne Link-Verfolgung: Ordner = Summe aller Unterordner-Einträge, Dateien = alle Nicht-Ordner-Einträge (auch Links), Größe nur regulärer Dateien; nicht lesbare Teile → Zusatz „ · teilweise nicht lesbar“; Ergebnistext „{Größe} ({n} Dateien, {m} Ordner){Zusatz}“, z. B. „1,2 GB (340 Dateien, 12 Ordner)“ (keine Einzahlformen). Fehler beim Lesen → Typ „Nicht verfügbar“, Größe = Fehlertext. Schließen (X, „Schließen“, Esc) setzt ein Stop-Signal; der Durchlauf bricht beim nächsten Eintrag ab; ein 200-ms-Zeitgeber prüft, bis der Thread beendet ist, und gibt dann den Dialog frei. Nach Stop werden keine Werte mehr angezeigt. Fundstelle: `ui/dialogs.py:875-941`, `core/scanner.py:62-76`.

## 6. Aufträge

### Auftrags-Warteschlange (TaskManager)

- **K-01 Warteschlangen-Modell** – Jede Dateioperation ist ein „Auftrag“ (Task-Objekt) und läuft auf einem eigenen Hintergrund-Thread (Daemon, Name `sc-task-<id>`); die Oberfläche blockiert nie. Der Manager hält: Auftragstabelle (id → Task), Warteliste (FIFO), Menge laufender IDs, letzten Fortschritt je Auftrag. Alle Zugriffe auf Warteliste/Laufend unter einem Lock; Signale werden nie unter diesem Lock ausgelöst (sonst Deadlock mit GUI-Slots, die `active_count()` abfragen). Fundstelle: `core/fsops.py:1052-1074`.
- **K-02 Parallelität** – Höchstens 2 Dateioperationen gleichzeitig (`MAX_PARALLEL = 2`); im Schonmodus höchstens 1. „Öffnen“-Aufträge (OpenTask: Datei öffnen/Editor) haben einen eigenen, zusätzlichen Platz: höchstens 1 OpenTask gleichzeitig, unabhängig von den laufenden Dateioperationen (damit man während langer Kopien noch Dateien öffnen kann). Auswahl beim Starten: in der Warteliste wird der ERSTE Auftrag genommen, der in einen freien Platz passt (OpenTask darf also an wartenden Kopien vorbeiziehen und umgekehrt). Das Nachstarten („pump“) erfolgt bei: Hinzufügen, Ende eines Auftrags, Umschalten des Schonmodus. Fundstelle: `core/fsops.py:1063,1118-1134`.
- **K-03 Auftrag hinzufügen** – `add(task)`: Wenn der Manager keine Aufträge mehr annimmt (`accepting_tasks = False`, gesetzt beim Beenden des Programms mit laufenden Aufträgen), Rückgabe „nein“, nichts passiert. Sonst: Fortschritt mit Zustand „wartet“ anlegen, Schonmodus-Schalter und Einstellung „interaktive Fehler“ an den Auftrag weitergeben, Signale verbinden, an Warteliste anhängen, Signal „task_added“, sofort Fortschritt senden, nachstarten. Die GUI setzt `interactive_errors = True` (Fehler werden am Schritt nachgefragt). Fundstelle: `core/fsops.py:1098-1116`, `ui/mainwindow.py:90`.
- **K-04 Auftrags-ID** – 10 Hex-Zeichen aus einer zufälligen UUID4. Fundstelle: `core/fsops.py:171`.
- **K-05 Zustände (Texte wörtlich)** – „wartet“ (QUEUED), „zählt“ (COUNTING), „läuft“ (RUNNING), „wartet auf Antwort“ (ASKING), „fertig“ (DONE), „fehlgeschlagen“ (FAILED), „abgebrochen“ (CANCELLED). Endzustand jeder Operation: abgebrochen, wenn Abbruch angefordert; sonst fehlgeschlagen, wenn mindestens ein Fehler gesammelt wurde; sonst fertig. Fundstelle: `core/fsops.py:44-51,760-765`.
- **K-06 Auftrag ausführen / letzter Fangzaun** – Wurde der Auftrag vor dem Start abgebrochen → Zustand „abgebrochen“ ohne Arbeit. Jede unerwartete Ausnahme in `run()` wird als Fehler (Phase „worker“, ohne Wiederholen) erfasst; Zustand dann „abgebrochen“ bzw. „fehlgeschlagen“. Danach immer: Fortschritt erzwungen senden, Signal „finished“. Fundstelle: `core/fsops.py:1136-1149`.
- **K-07 Auftragsende** – Laufend-Menge bereinigen, Signal „task_finished“, nachstarten; ist danach nichts mehr aktiv (laufend + wartend = 0) → Signal „idle“ (nutzt die GUI für verzögertes Schließen). Fundstelle: `core/fsops.py:1151-1157`.
- **K-08 Abbrechen** – `cancel(id)`: setzt das Abbruch-Ereignis des Auftrags. Wartet der Auftrag noch, wird er sofort aus der Warteliste genommen, auf „abgebrochen“ gesetzt, Fortschritt + „task_finished“ gesendet und ggf. „idle“. Ein laufender Auftrag bemerkt den Abbruch bei seiner nächsten Prüfung (je Block von 4 MiB, je Datei, während Rückfragen alle 0,2 s). `cancel_all()` bricht alle bekannten Aufträge ab. Fundstelle: `core/fsops.py:1170-1191`.
- **K-09 Antwort auf Rückfrage weiterreichen** – `respond(id, antwort, für_alle)` gibt die Antwort an den wartenden Auftrag. Fundstelle: `core/fsops.py:1193-1196`.
- **K-10 Fertige Aufträge aufräumen** – `forget_finished()`: entfernt alle Aufträge im Zustand fertig/fehlgeschlagen/abgebrochen, die weder laufen noch warten (ein Worker, der schon DONE meldet, aber noch aufräumt, bleibt), löst deren Signalverbindungen, sendet „tasks_changed“. Ausgelöst durch einen Aufräumen-Knopf in der Auftragsleiste. Fundstelle: `core/fsops.py:1198-1211`, `ui/taskbar.py:172`.
- **K-11 Signale des Managers** – task_added(Task), task_progress(Progress), task_conflict(Conflict), task_error(ErrorEvent), task_finished(Task), tasks_changed(), idle(). task_error geht direkt an das Fehlerprotokoll (K-105). Fundstelle: `core/fsops.py:1055-1061`, `ui/mainwindow.py:81`.

### Fortschritt

- **K-12 Fortschrittsdaten** – Je Meldung: Auftrags-ID, Titel, Zustandstext, erledigte/gesamte Dateien, erledigte/gesamte Bytes, aktueller Name, Tempo (Bytes/s), Restzeit (ganze Sekunden oder leer), Fehleranzahl, Fehlertexte (Liste), Quelle (Text), Ziel (Text), „in Titel-Anzeige zeigen“ (show_in_indicator, Standard ja; nein bei Anlegen und Öffnen), „ist Übertragung“ (is_transfer; ja bei Kopieren/Bewegen/Packen/Entpacken/Rückgängig). Fundstelle: `core/fsops.py:60-78`.
- **K-13 Drosselung der Meldungen** – Nicht erzwungene Fortschrittsmeldungen höchstens alle 0,15 s (`PROGRESS_INTERVAL`); erzwungene (Zustandswechsel, Ende, Rückfrage) immer. Fundstelle: `core/fsops.py:31,190-193`.
- **K-14 Tempo und Restzeit** – Gleitendes Fenster der letzten 3,0 s aus (Zeit, bytes_done)-Paaren, nur bei gesendeten Meldungen erfasst. Tempo = (Bytes letzter − Bytes erster Punkt) / (Zeitdifferenz); bei weniger als 2 Punkten oder Zeitdifferenz 0 → 0. Restzeit = int((bytes_total − bytes_done) / Tempo), nur wenn Tempo > 0 und noch Bytes offen, sonst leer. Fundstelle: `core/fsops.py:194-205`.
- **K-15 Quelltext der Anzeige** – Einmalig berechnet: die ersten 3 Quellpfade, je Zeile einer (Zeilenumbruch); bei mehr als 3 zusätzlich Zeile „… und N weitere“ (N = Anzahl − 3). Bei Entpacken ist die Quelle der Archivpfad. Ziel = Archivpfad (Packen) bzw. Zielordner. Fundstelle: `core/fsops.py:206-211,221`.
- **K-16 Auftragstitel (wörtlich)** – Kopieren: „Kopiere <Name>“ bzw. „Kopiere N Objekte“ (bei N ≠ 1). Verschieben: „Bewege <Name>“ / „Bewege N Objekte“. Papierkorb: „Lösche <Name>“ / „Lösche N Objekte“. Packen: „Packe <Archivname>“. Entpacken: „Entpacke <Archivname>“. Neu: „Erstelle Ordner: <Name>“ / „Erstelle Datei: <Name>“. Umbenennen: „Benenne um: <alter Name>“. Link: „Erstelle symbolischen Link“. Öffnen: „Öffne: <Name>“, „Öffne im Editor: <Name>“, „Öffne neuen Text im Editor“. Rückgängig: „Rückgängig: <Name> zurück“ / „Rückgängig: N Objekte zurück“. Fallback-Titel „Aufgabe“. <Name> = Basisname des (ersten) Pfades. Fundstelle: `core/fsops.py:166,379-380,824,890,920,948,973,1004-1006`, `core/archive.py:75,198`.
- **K-17 Titelwechsel Bewegen → Kopieren** – Wurde ein Verschieben laufwerksübergreifend zum Kopieren herabgestuft, fand KEIN echtes Verschieben statt, gibt es aber mindestens eine vollständig erledigte Quelle und beginnt der Titel mit „Bewege “, wird „Bewege “ am Ende durch „Kopiere “ ersetzt. Fundstelle: `core/fsops.py:754-757`.
- **K-18 Zählweise** – Kopieren: files_total zählt Dateien und Symlinks (Ordner nicht), bytes_total nur Größen regulärer Dateien; files_done +1 je fertig veröffentlichter Datei/Link bzw. je erfolgreichem Sofort-Umbenennen einer ganzen Wurzel. Papierkorb: files_total = Anzahl Pfade. Packen/Entpacken: files_total zählt auch Ordner-Einträge. Fundstelle: `core/fsops.py:456-470,660-662,785,828`, `core/archive.py:115-117,357-358`.

### Schonmodus

- **K-45 Schonmodus `gentle_operations` (Standard: false)** – Wird beim Start und nach dem Einstellungsdialog an den Manager übergeben. Wirkung: (1) nur 1 statt 2 Dateioperationen parallel (Öffnen-Platz bleibt); (2) bei jeder Abbruchprüfung (je 4-MiB-Block, je Datei, je Baumeintrag beim Zählen): sind seit der letzten Pause mindestens 0,05 s vergangen, wird 0,02 s pausiert (unterbrechbar durch Abbruch); (3) 7-Zip-Entpacken mit `-mmt1` statt `-mmt2` (Threads). Umschalten wirkt sofort auch auf laufende Aufträge (gemeinsamer Schalter). Fundstelle: `core/fsops.py:247-252,1076-1081,1120`, `core/archive.py:507`, `ui/mainwindow.py:82,1060`.

### Auftragsfenster und Abbruch

- **F-63 Auftragsfenster zeigen (_set_tasks_expanded)** – true: Fenster sichtbar machen, nach vorn holen und aktivieren; false: verbergen. Klick auf den Aufträge-Knopf ruft es mit true auf (es gibt keinen Umschalt-Effekt). Beim Schließen des Hauptfensters mit laufenden Aufträgen nach Wahl „Nach Abschluss beenden“ öffnet ein erneuter Schließversuch ebenfalls das Auftragsfenster (Teil B). Fundstelle: `ui/mainwindow.py:956`.

- **F-34 Auftragsfenster Aufbau (TaskPanel)** – Eigenständiges, nicht-modales Dialogfenster, Titel „SimpliNC — Aufträge“, Objektname „taskPanel“, Startgröße 720 × 480 px, Mindestgröße 420 × 250 px. Inhalt von oben: rahmenlose, mitwachsende Scrollfläche („taskScroll“) mit Zeilen untereinander (Dehnung am Ende); Platzhalter „Keine Aufträge“ (zentriert, Streckfaktor 1); unten Knopfzeile: links „Erledigte ausblenden“ (entfernt alle nicht mehr aktiven Aufträge aus der Liste des Managers), Dehnung, rechts „Schließen“ (schließt nur das Fenster, laufende Aufträge unberührt). Bei leerer Auftragsliste: nur Platzhalter sichtbar, Scrollfläche verborgen; sonst umgekehrt. Aktualisierung bei jedem Auftrags-Signal, aber nur wenn das Fenster sichtbar ist, und immer beim Anzeigen. Abbrechen-Klick in einer Zeile → F-65 mit genau dieser Auftrags-ID (gilt für jeden Auftragstyp, nicht nur Übertragungen). Fundstelle: `ui/taskbar.py:141`.

- **F-35 Auftragszeile im Auftragsfenster (_TaskRow)** – Rahmen „taskRow“, Innenränder 12/10/12/10 px. Kopfzeile: Titel (reiner Text, Umbruch, dehnt sich) „{Auftragstitel} · {Zustand}“ mit Zustandstexten „wartet“, „zählt“, „läuft“, „wartet auf Antwort“, „fertig“, „fehlgeschlagen“, „abgebrochen“; rechts Knopf „Abbrechen“, nur sichtbar solange der Auftrag aktiv ist. Darunter Fortschrittsbalken Höhe 9 px ohne Text (F-68). Darunter Detailtext (reiner Text, Umbruch, mit der Maus markierbar), Zeilen mit Zeilenumbruch verbunden:
  - „Quelle: {Quelle}“ (falls vorhanden)
  - „Ziel: {Ziel}“ (falls vorhanden)
  - „{Dateien fertig}/{Dateien gesamt oder ?} Einträge“ + „  ·  “ + „{Größe fertig} von {Größe gesamt}“; nur im Zustand „läuft“ zusätzlich „  ·  {Geschwindigkeit}“ (falls > 0) und „  ·  Rest ca. {Restzeit}“ (falls bekannt). Trenner hier: zwei Leerzeichen, Mittelpunkt, zwei Leerzeichen.
  - „Aktuell: {aktuelle Datei}“ (falls vorhanden und Auftrag aktiv)
  - „Probleme:“ + Zeilenumbruch + Fehlerdetails je Zeile (falls vorhanden)
  Neue Zeilen werden am Ende (vor der Dehnung) in Reihenfolge der Auftragsliste eingefügt; verschwundene Aufträge entfernt. Fundstelle: `ui/taskbar.py:88`.

- **F-65 Übertragungen abbrechen (Stopp-Knopf, _cancel_transfers)** – Sammelt alle aktiven Aufträge, die Übertragungen sind, und ruft F-66a (Bestätigung) damit auf. Fundstelle: `ui/mainwindow.py:916`.

- **F-66a Abbruch bestätigen (_confirm_cancel)** – Ist bereits eine Abbruch-Rückfrage offen → diese nach vorn holen, sonst nichts. Gewünschte IDs = übergebene minus bereits angeforderte; davon nur aktive. Keine übrig → nichts. Meldungsfenster (fensterbezogen, nicht blockierend), Titel „SimpliNC — Abbruch bestätigen“, Fragezeichen-Symbol, reiner Text:
  - genau 1 Auftrag: „Diesen Auftrag abbrechen?“ + Zeilenumbruch + „{Auftragstitel}“ + Leerzeile + „Bereits abgeschlossene Dateiübertragungen bleiben erhalten.“
  - mehrere: „Diese {n} Aufträge abbrechen?“ + Leerzeile + „Bereits abgeschlossene Dateiübertragungen bleiben erhalten.“
  Knöpfe: „Auftrag abbrechen“ bzw. „Aufträge abbrechen“ (destruktiv) und „Weiterlaufen“ (Ablehnen, Standardknopf). Bei „… abbrechen“: nur die beim Öffnen erfassten IDs, die jetzt noch aktiv sind, als „Abbruch angefordert“ markieren und abbrechen (neu eingereihte Aufträge sind nicht betroffen); danach F-60 (Titel zeigt „Abbrechen …“, Stopp-Knopf ggf. deaktiviert). Fundstelle: `ui/mainwindow.py:920`.

## 7. Einstellungsdialog

### Einstellungsdialog – Rahmen

- **E-01 Fenster** – Modaler Dialog, Titel „SimpliNC — Einstellungen“, Mindestbreite 520 px (keine feste Höhe), Ränder 18/16/18/16 px (links/oben/rechts/unten), Abstand 12 px. Inhalt: Reiterleiste, darunter Knopfzeile. Reiter in dieser Reihenfolge: „Darstellung“, „Fenster“, „Seitenleiste“, „Programme“, „Entwickler“. Jeder Reiter: senkrechtes Layout, Ränder 14 px, Abstand 12 px, Gruppen untereinander, unten Dehnraum. Nur „Programme“ ist rollbar (Bildlaufbereich ohne Rahmen, Inhalt mindestens in Wunschgröße). Fundstelle: `ui/dialogs.py:91-104`, `ui/dialogs.py:434-449`.
- **E-02 Gruppen** – Jede Gruppe ist ein Rahmen mit Titel (Stil D-Stylesheet: Rahmen 1 px, Radius 6, Titel in Akzentfarbe, fett 600) und Formularlayout: Ränder 12/10/12/12, Abstand 10, lange Zeilen umbrechen (Beschriftung über Feld, wenn zu schmal), Felder wachsen in der Breite. Fundstelle: `ui/dialogs.py:451-460`.
- **E-03 Auswahllisten-Breite** – Für jede Auswahlliste (Farbschema, Schriftart, Schriftgröße, Dateifenster, Mittlere Knöpfe, Frei-Anzeige, Leisten-Schrift, Verhalten): Feldbreite = max(230, min(Textbreite des aktuellen Eintrags + 56, 420)); Mindesthöhe = max(Qt-Mindesthöhe, Schrifthöhe + 14); Aufklappliste mindestens max(Feldbreite, min(breitester Eintrag + 44, 420)); Feld dehnt sich waagerecht, feste Höhe. Fundstelle: `ui/dialogs.py:462-476`.
- **E-04 Knöpfe** – Unten rechtsbündig „Abbrechen“ (verwirft, auch Esc) und „Speichern“ (Standardknopf, Return). Es gibt keinen „OK“-Knopf. Beim Speichern übernimmt das Hauptfenster alle Werte aus E-30 (einzeln ohne Speichern, dann einmal speichern), stellt schonende Operationen und Drop-Einstellungen um, wendet die Darstellung an und baut Fensterzahl/Mittelsteg sofort neu; hat sich „Bei schmalem Fenster …“ geändert, wird die manuelle Anordnung der Sitzung zurückgesetzt. Fundstelle: `ui/dialogs.py:420-429`, `ui/mainwindow.py:1046-1064`.

### Einstellungsdialog – Reiter „Darstellung“

- **E-05 Gruppe „Farbschema“ – Farbschema** – Zeile „Farbschema“, Auswahlliste (Text → Wert): „System (hell/dunkel automatisch)“ → system, „Hell“ → light, „Dunkel“ → dark, „Gruvbox – warm, für Abend und Halbdunkel“ → gruvbox, „Tokyo Night – tiefes Nachtblau“ → tokyo-night, „Dracula – dunkel mit Lila“ → dracula. Unbekannter Wert → erster Eintrag. Tooltip: „Gruvbox: warme, gedämpfte Farben — angenehm bei Kunstlicht und abends. Tokyo Night: tiefes Nachtblau mit klaren Akzenten. Dracula: dunkel mit Lila und Cyan. Markierungen bleiben in jedem Schema bernsteinfarben.“ Schlüssel `theme` (Standard: "system"). Fundstelle: `ui/dialogs.py:106-118`, `ui/appearance.py:52-59`.
- **E-06 Vorschau** – Zeile „Vorschau“: Label mit Zeilenumbruch, Mindesthöhe 70 px, Breite ignoriert Inhalt. Live-Aktualisierung bei Änderung von Farbschema, Schriftart, Schriftgröße, „Systemschrift verwenden“, „Ordnernamen fett“, „Dateinamen fett“. Schrift = die im Dialog gewählte Programmschrift. Stil: Hintergrund `surface`, Text `text`, Rahmen 1 px `border`, Radius 6, Innenabstand 8 px (Farben aus dem gewählten Schema; „system“ nach aktuellem OS-Modus). Inhalt (3 Zeilen, HTML): Zeile 1: „Ordner“ in Farbe `folder` (fett, wenn Ordnernamen fett) · „Beispiel.txt“ in Farbe `file` (fett, wenn Dateinamen fett) · „12,4 MB“ in Farbe `info`, Trenner „ · “ mit geschützten Leerzeichen. Zeile 2: „ Cursor “ weiß (#ffffff) auf `select`, dann „ markiert “ in #1a1206 auf #f59e0b (fest, nicht vom Schema), dann „Pfad“ in `accent`. Zeile 3: „ÄÖÜ äöü ß  0123456789“ (zwei Leerzeichen vor den Ziffern). Fundstelle: `ui/dialogs.py:119-123`, `ui/dialogs.py:412-418`, `ui/dialogs.py:541-559`.
- **E-07 Gruppe „Schrift“ – Systemschrift verwenden** – Kontrollkästchen „Systemschrift verwenden“; angehakt, wenn `font_family` leer. Angehakt sperrt die Schriftart-Auswahl. Beim Speichern: angehakt → `font_family` = "" , sonst Familienname aus E-08. Fundstelle: `ui/dialogs.py:125-132`.
- **E-08 Schriftart** – Zeile „Schriftart“: Schriftfamilien-Auswahl (alle Systemschriften), Startwert = konfigurierte Schrift (E-07/D-25); gesperrt, solange Systemschrift angehakt. Schlüssel `font_family` (Standard: ""). Fundstelle: `ui/dialogs.py:129-134`.
- **E-09 Schriftgröße** – Zeile „Schriftgröße“, Einträge: „Systemgröße“ (0), „10 pt“, „11 pt“, „12 pt“, „13 pt“, „14 pt“, „15 pt“, „16 pt“, „18 pt“, „20 pt“, „22 pt“. Ein gespeicherter Wert 8–22, der nicht in der Liste steht (8, 9, 17, 19, 21), wird zusätzlich einsortiert (aufsteigend nach „Systemgröße“). Wert außerhalb / ungültig → „Systemgröße“. Schlüssel `font_size` (Standard: 0). Fundstelle: `ui/dialogs.py:135-149`.
- **E-10 Ordnernamen fett / Dateinamen fett** – Kontrollkästchen „Ordnernamen fett“, Tooltip „Nur Ordnernamen in beiden Dateiseiten fett darstellen.“, Schlüssel `bold_folder_names` (Standard: True). Kontrollkästchen „Dateinamen fett“, Tooltip „Nur Dateinamen in beiden Dateiseiten fett darstellen.“, Schlüssel `bold_file_names` (Standard: False). Fundstelle: `ui/dialogs.py:150-157`.
- **E-11 Schrift zurücksetzen** – Knopf „Schrift zurücksetzen“ (Zeile ohne Beschriftung): hakt „Systemschrift verwenden“ an, setzt Schriftgröße auf „Systemgröße“, Schriftart-Auswahl auf die Systemschrift. Fett-Optionen bleiben unverändert. Nichts wird sofort gespeichert. Fundstelle: `ui/dialogs.py:158-160`, `ui/dialogs.py:536-539`.
- **E-12 Gruppe „Dateiliste“** – (1) „Ordner farblich hervorheben“, Tooltip „Ordnersymbol und Name in der Ordnerfarbe des Farbschemas · gilt für alle Dateifenster.“, Schlüssel `highlight_folders` (Standard: True). (2) „Kompakte Ansicht“, Tooltip „Weniger Abstand zwischen Dateizeilen, gleiche Schriftgröße. Ein kleiner Abstand um Text und Symbole bleibt erhalten.“, Schlüssel `compact_rows` (Standard: False). (3) „Komfortabler Zeilenabstand“ (ohne Tooltip), Schlüssel `comfortable_rows` (Standard: False); startet nur angehakt, wenn gespeichert wahr UND Kompakt nicht angehakt. (2) und (3) schließen sich aus: Anhaken des einen hakt das andere ab; beide aus ist erlaubt. Fundstelle: `ui/dialogs.py:162-183`.

### Einstellungsdialog – Reiter „Fenster“

- **E-13 Gruppe „Anordnung“ – Dateifenster** – Zeile „Dateifenster“: „1 Fenster“ (1), „2 Fenster“ (2), „3 Fenster (nur gestapelt)“ (3); ungültiger Wert → 2. Tooltip: „Anzahl der Dateifenster. 3 Fenster gibt es nur gestapelt (oben, Mitte, unten); nebeneinander bleibt es bei 2.“ Schlüssel `panel_count` (Standard: 2). Fundstelle: `ui/dialogs.py:186-204`.
- **E-14 Bei schmalem Fenster untereinander** – Kontrollkästchen, zweizeilige Beschriftung „Bei schmalem Fenster“ / „Dateiseiten untereinander anzeigen“. Tooltip: „Anordnung nach Fensterbreite und Schriftgröße. Aus: nebeneinander. Die äußere Fenstergröße bleibt unverändert; der Ansichtsknopf hat für die Sitzung Vorrang. Ändern dieser Option setzt die manuelle Anordnung zurück.“ Startwert kommt als eigener Konstruktor-Parameter. Schlüssel `auto_fit_portrait_width` (Standard: True). Fundstelle: `ui/dialogs.py:205-214`.
- **E-15 Mittelsteg anzeigen** – Kontrollkästchen „Mittelsteg anzeigen“. Tooltip: „Den Mittelsteg mit Kopieren, Verschieben, Papierkorb und den runden Funktionsknöpfen ein- oder ausblenden. Aus schafft mehr Dateifläche; alle Funktionen bleiben über das Rechtsklick-Menü erreichbar. Über das Zahnrad dort jederzeit wieder einschaltbar.“ Schlüssel `show_action_bar` (Standard: True). Fundstelle: `ui/dialogs.py:215-222`.
- **E-16 Mittlere Knöpfe** – Zeile „Mittlere Knöpfe“: „Klein“ (small), „Groß“ (large); Startwert „Klein“ nur bei gespeichert "small", sonst „Groß“. Schlüssel `action_button_size` (Standard: "large"). Wirkung (Hauptfenster): Knopfgröße 32×32 (klein) bzw. 42×40 (groß). Fundstelle: `ui/dialogs.py:223-229`, `ui/mainwindow.py:969-970`.
- **E-17 Gruppe „Kopf- und Fußzeilen“ – Pfadzeilen** – „Pfadzeilen anzeigen“, Tooltip „Die Pfadzeile über jeder Dateiseite ein- oder ausblenden. Aus schafft mehr Dateifläche; Verzeichnisse bleiben unverändert. Über das Zahnrad jederzeit wieder einschaltbar.“ Schlüssel `show_path_headers` (Standard: True). Wirkung: Pfadzeilen sichtbar nur, wenn dies an UND `show_path_in_title` aus. Fundstelle: `ui/dialogs.py:231-238`, `ui/mainwindow.py:1003-1007`.
- **E-18 Pfad in Titelleiste** – „Pfad des aktiven Fensters in Titelleiste anzeigen“, Tooltip „Der Ordnerpfad des aktiven Dateifensters steht hinter dem Programmnamen in der Titelleiste — aber nur, wenn dort nicht gerade die Frei-Anzeige steht. Schaltet zugleich die Pfadzeilen der Fenster aus (mehr Platz für Dateinamen).“ Schlüssel `show_path_in_title` (Standard: False). Fundstelle: `ui/dialogs.py:239-248`.
- **E-19 Spaltenköpfe** – „Spaltenköpfe anzeigen“, Tooltip „Die Kopfzeile mit Name, Art, Größe und Datum über jeder Dateiliste ein- oder ausblenden. Aus schafft mehr Platz für Dateien; Sortierung und Spaltenbreiten bleiben erhalten.“ Schlüssel `show_column_headers` (Standard: True). Fundstelle: `ui/dialogs.py:249-256`.
- **E-20 Spalten** – Zeile „Spalten“ mit drei Kontrollkästchen nebeneinander (links bündig): „Art“ → `show_column_art`, „Größe“ → `show_column_size`, „Datum“ → `show_column_date` (alle Standard: True). Darunter Hinweis (umbrechend): „Name bleibt immer sichtbar. Gilt für beide Dateiseiten.“ Fundstelle: `ui/dialogs.py:257-268`.
- **E-21 Fußzeilen** – „Fußzeilen anzeigen“, Tooltip „Die Fußzeile unter jeder Dateiliste (Ordner-/Dateienzähler und Frei-Anzeige) für alle Fenster ein- oder ausblenden. Aus schafft mehr Dateifläche; die Frei-Anzeige wandert dann in die Programm-Titelleiste.“ Schlüssel `show_panel_footers` (Standard: True). Fundstelle: `ui/dialogs.py:269-277`.
- **E-22 Frei-Anzeige** – Zeile „Frei-Anzeige“: „Titelleiste“ (title), „Seitenleiste“ (sidebar); ungültig → title. Tooltip: „Wo die Frei-Anzeige des aktiven Panels steht, wenn die Fußzeilen ausgeblendet sind: in der Programm-Titelleiste oder fest verankert unten in der Seitenleiste. Ist die Seitenleiste ausgeblendet, steht sie immer in der Titelleiste.“ Schlüssel `free_space_location` (Standard: "title"). Wirkung S-24. Fundstelle: `ui/dialogs.py:278-292`.

### Einstellungsdialog – Reiter „Seitenleiste“

- **E-23 Gruppe „Seitenleiste“** – (1) „Seitenleiste anzeigen“, Tooltip „Linke Seitenleiste mit Laufwerken und Favoriten. Ein Klick navigiert immer das aktive Dateifenster dorthin — Ersatz für den Favoriten-Stern bei ausgeblendetem Mittelsteg.“ Schlüssel `show_sidebar` (Standard: False). (2) Zeile „Schrift“: „Wie Programmschrift“ (0), dann „10 pt“, „11 pt“, „12 pt“, „13 pt“, „14 pt“, „15 pt“, „16 pt“, „18 pt“, „20 pt“, „22 pt“; gespeicherter Wert 8–22 außerhalb der Liste wird einsortiert; sonst unbekannt → „Wie Programmschrift“. Tooltip „Eigene Schriftgröße für Laufwerke, Orte, Favoriten und den Schnellfilter in der Seitenleiste — unabhängig von der Schrift der Dateifenster.“ Schlüssel `sidebar_font_size` (Standard: 0). Fundstelle: `ui/dialogs.py:296-324`.
- **E-24 Gruppe „Schnellfilter“** – Zeile „Verhalten“: „Bis zum Ordnerwechsel behalten“ (folder), „Beim Verlassen zurücksetzen“ (leave); Startwert „leave“ nur bei gespeichert "leave". Tooltip (drei Zeilen): „Bis zum Ordnerwechsel behalten: Der Schnellfilter bleibt stehen, wenn du kurz ins andere Dateifenster oder in eine andere App wechselst — erst ein anderer Ordner leert ihn.“ / „Beim Verlassen zurücksetzen: Ordnerwechsel, Klick ins andere Dateifenster oder Wechsel in eine andere App leeren ihn.“ / „Ein aktiver Filter steht immer als Hinweis im Dateifenster.“ Darunter Hinweis: „Filterfeld unten in der Seitenleiste: tippen filtert das aktive Fenster, frühere Filter erscheinen grau (Return oder → übernimmt), Esc leert.“ Schlüssel `filter_reset_mode` (Standard: "folder"). Fundstelle: `ui/dialogs.py:325-346`.

### Einstellungsdialog – Reiter „Programme“ (rollbar)

- **E-25 Gruppe „Dateioperationen“** – (1) Kontrollkästchen zweizeilig „Schonende Dateioperationen“ / „Geringe Systemlast“ (ohne Tooltip), Schlüssel `gentle_operations` (Standard: False). (2) zweizeilig „Beim Ziehen zwischen Fenstern auch auf Ordner ablegen“ / „und Ordner nach 1 s Verweilen öffnen“, Schlüssel `drop_into_folders_between_panels` (Standard: False). (3) „Fehlerprotokoll schreiben (maximal 5 Tage)“, Schlüssel `error_logging` (Standard: False). (4) Hinweis (Klartext, mit Maus markierbar, umbrechend): „Standard aus. Nur lokale Fehler, keine Dateiinhalte. Einträge bleiben maximal fünf Tage.“ (5) Zeile „Protokollordner“: schreibgeschütztes Textfeld mit dem Protokollordner (Tooltip = derselbe Pfad). Ordner: Umgebungsvariable SIMPLINC_CONFIG_DIR gesetzt → {dieser}/error-logs; macOS ~/Library/Logs/SimpliNC; Linux `$XDG_STATE_HOME/SimpliNC`, sonst ~/.local/state/SimpliNC. Fundstelle: `ui/dialogs.py:350-371`, `core/platformpaths.py:18-26`, `core/settings.py:79-81`.
- **E-26 Gruppe „Texteditor“** – Zeile „Anwendung“: Textfeld mit gespeichertem Wert, Platzhalter „Automatisch – Systemeditor“. Darunter (Zeile ohne Beschriftung) Knöpfe „Anwendung auswählen …“ (Dateiauswahl, Titel „Texteditor auswählen“, Startordner /Applications auf macOS, sonst /usr/bin, ohne Filter; gewählter Pfad ersetzt den Feldtext, Abbruch ändert nichts) und „Automatisch“ (leert das Feld). Gespeichert ohne Randleerzeichen. Schlüssel `editor_application` (Standard: ""). OFFEN: ob unter macOS im Dateidialog ein .app-Paket als Datei auswählbar ist, hängt vom nativen Dialog ab. Fundstelle: `ui/dialogs.py:372-383`, `ui/dialogs.py:530-534`.
- **E-27 Gruppe „Terminal für Agenten“ (nur macOS)** – Zeile „Terminal“: Optionsknöpfe „Terminal“ und „iTerm2“ nebeneinander. iTerm2 gilt als installiert, wenn in /Applications oder ~/Applications ein Paket „iTerm*.app“ mit CFBundleIdentifier „com.googlecode.iterm2“ liegt. Installiert: Tooltip „Agent-Terminals (Codex/Claude/Muse) in iTerm2 öffnen.“ Nicht installiert: Text „iTerm2 (nicht installiert)“, gesperrt, Tooltip „iTerm2 wurde in /Applications und ~/Applications nicht gefunden. Nach der Installation hier auswählbar.“ iTerm2 ist nur gewählt, wenn installiert und gespeichert "iterm2", sonst „Terminal“. Hinweis darunter: „Öffnet im Ordner des aktiven Dateifensters; der Agent arbeitet dort.“ Unter Linux fehlt die Gruppe ganz, der gespeicherte Wert bleibt erhalten. Schlüssel `terminal_application` (Standard: "terminal"). Fundstelle: `ui/dialogs.py:384-387`, `ui/dialogs.py:478-510`, `core/platformpaths.py:130-160`.
- **E-28 Gruppe „Agent-Parameter“** – Je Agent eine Zeile, Beschriftung „Codex“, „Claude“, „Muse“ (Reihenfolge fest), Textfeld mit Platzhalter „Leer = ohne Parameter“, Tooltip „Zusätzliche Startparameter für „Terminal mit {Agent} öffnen“, z. B. --verbose. Leer lassen für normalen Start; mehrere Parameter mit Leerzeichen trennen.“ Darunter Hinweis: „Werden beim Öffnen über „Terminal mit … öffnen“ angehängt; leere Felder starten normal.“ Gespeichert ohne Randleerzeichen. Schlüssel `agent_args_codex`, `agent_args_claude`, `agent_args_muse` (Standard je: ""). Fundstelle: `ui/dialogs.py:388`, `ui/dialogs.py:512-528`, `core/platformpaths.py:28`.

### Einstellungsdialog – Reiter „Entwickler“

- **E-29 Gruppe „Experimentell“** – Kontrollkästchen „Fensterhöhen dynamisch an den Inhalt anpassen“, Schlüssel `auto_fit_panel_heights` (Standard: False). Hinweis darunter: „Nur untereinander angeordnete Dateifenster: Jedes Fenster ist nur so hoch wie seine Einträge plus zwei Leerzeilen (damit das Listenende sichtbar bleibt). Frei werdender Platz geht zuerst ans Fenster darunter, was unten übrig ist, wandert nach oben. Angepasst wird nach Ordnerwechsel, Filter und Größenänderung — nie beim bloßen Klick ins Fenster. Von Hand gezogene Höhen gelten nur bis zur nächsten Anpassung; aus schaltet die gespeicherten Höhen zurück.“ Fundstelle: `ui/dialogs.py:391-410`.

### Einstellungsdialog – Rückgabe und Speicherung

- **E-30 Rückgabewerte** – Beim Speichern werden genau diese Schlüssel geschrieben: theme, font_family, font_size, bold_folder_names, bold_file_names, comfortable_rows, compact_rows, highlight_folders, show_path_headers, gentle_operations, drop_into_folders_between_panels, error_logging, editor_application, terminal_application, agent_args_codex, agent_args_claude, agent_args_muse, action_button_size, show_action_bar, panel_count, show_column_headers, show_sidebar, sidebar_font_size, filter_reset_mode, auto_fit_panel_heights, show_panel_footers, free_space_location, show_path_in_title, show_column_art, show_column_size, show_column_date, auto_fit_portrait_width. Fundstelle: `ui/dialogs.py:561-593`.
- **E-31 Einstellungsdatei** – JSON-Datei „settings.json“ im Konfigurationsordner: SIMPLINC_CONFIG_DIR (falls gesetzt), sonst macOS ~/Library/Application Support/SimpliNC, Linux `$XDG_CONFIG_HOME/SimpliNC` bzw. ~/.config/SimpliNC (Ordner wird angelegt). Laden: Standardwerte, darüber gespeicherte Werte (nur wenn die Datei ein JSON-Objekt ist; fehlende/kaputte Datei wird ignoriert; unbekannte Schlüssel bleiben erhalten). Speichern: atomar über „settings.tmp“ und Umbenennen, UTF-8, Einrückung 2, Nicht-ASCII-Zeichen unverändert. Lesen: zuerst flüchtige Werte (Kommandozeilen-Pfade links/rechts, nie gespeichert), dann Datei, dann Standard. Setzen entfernt einen flüchtigen Wert und speichert (wenn nicht abgeschaltet). Fundstelle: `core/settings.py:74-118`, `core/platformpaths.py:307-317`, `simplinc.py:49-51`.

### Erscheinungsbild und Einstellungen

- **F-70 Erscheinungsbild anwenden (_apply_appearance)** – Reihenfolge:
  1. Fehlerprotokoll ein/aus nach `error_logging`.
  2. Globales Erscheinungsbild (Stylesheet, Schrift, Farbschema) anwenden – Inhalt Teil appearance; relevante Schlüssel u. a. `theme` (Standard: "system"), `font_family` (Standard: ""), `font_size` (Standard: 0).
  3. Knopfgröße: `action_button_size` (Standard: "large") == "small" → 32 × 32 px, Symbol 20 × 20; sonst 42 × 40 px, Symbol 24 × 24. Gilt für 3 Hauptknöpfe und 7 Hilfsknöpfe. „Größe geändert“ = Layout-Knopf hatte vorher eine andere Größe.
  4. Symbole neu (themenabhängig): copy, move, trash, Layout-Knopf (F-28), tasks, settings, bookmarks, stop, jump-top, jump-bottom.
  5. Seitenleiste (falls vorhanden): sichtbar nach `show_sidebar` (Standard: False), immer ausdrücklich gesetzt. Leisten-Schrift = Programmschrift; ist `sidebar_font_size` (Standard: 0) wirksam ≠ 0, deren Punktgröße. Leiste sichtbar → Breite anpassen (F-110). Leiste aus → in allen drei Panels Namensfilter leeren (vorherigen merken), damit nie unsichtbar gefiltert wird.
  6. Pfadköpfe sichtbar = `show_path_headers` (Standard: True) UND NICHT `show_path_in_title`. Fußzeilen sichtbar = `show_panel_footers`. Spaltenköpfe sichtbar = `show_column_headers` (Standard: True). Ordner hervorheben = `highlight_folders` (Standard: True). Fettschrift: Ordner `bold_folder_names` (Standard: True), Dateien `bold_file_names` (Standard: False). Spalten Art/Größe/Datum = `show_column_art`/`show_column_size`/`show_column_date` (Standard je True).
  7. Schrift der Zähler- und Frei-Anzeige in der Fußzeile: Listenschrift mit Punktgröße `max(7,0; Listenpunktgröße × 0,82)`.
  8. Zeilenhöhe: `compact_rows` (Standard: False) → Zuschlag 4, Minimum 20; sonst `comfortable_rows` (Standard: False) → Zuschlag 14, Minimum 26; sonst Zuschlag 7, Minimum 26 (kompakt hat Vorrang). Standard-Zeilenhöhe = `max(Minimum, Schrifthöhe + Zuschlag, Kleinsymbolgröße + 4)`; Untergrenze jeder Zeile konstant 20 px.
  9. Funktionsleiste neu umbrechen (F-33).
  10. Hat sich die Knopfgröße geändert und ist eine Anordnung bekannt: Splittergrößen speichern (F-53), Anordnung mit force neu anwenden (F-22, damit Mittelleisten-Breite/-Höhe passt).
  11. F-60; Layout-Timer F-44 starten.
  Fundstelle: `ui/mainwindow.py:966`.

- **F-71 Systemfarbschema gewechselt** – Nur wenn `theme` == "system" → F-70. Fundstelle: `ui/mainwindow.py:962`.

- **F-72 Einstellungen öffnen (_open_settings)** – Modaler Einstellungsdialog (Inhalt: Teil dialogs), vorbelegt mit allen Einstellungen und dem aktuellen `auto_fit_portrait_width`. Abbrechen → keine Änderung. Bei OK: Werte-Wörterbuch holen; hat sich `auto_fit_portrait_width` gegenüber vorher geändert → manuelle Sitzungs-Anordnung (F-27) verwerfen. Alle gelieferten Schlüssel ohne Zwischenspeichern setzen, dann einmal speichern. Danach: Schonmodus `gentle_operations` an die Auftragsverwaltung, Drop-Einstellungen (F-120), Erscheinungsbild (F-70), `_sync_panel_layout(force=True)` (F-21; so werden Panelzahl und Mittelleiste sofort umgebaut, auch ohne Anordnungswechsel). Der Dialog wird nach Gebrauch freigegeben. OFFEN: welche Schlüssel genau zurückkommen, steht im Einstellungsdialog (Teil dialogs). Fundstelle: `ui/mainwindow.py:1046`.

### Einstellungsdialog – Alle Schlüssel (core/settings.py DEFAULTS)

| Schlüssel | Standard | Bedeutung | Im Dialog |
|---|---|---|---|
| `left_path` | Benutzerordner | Pfad des linken Fensters | nicht im Dialog |
| `right_path` | Benutzerordner | Pfad des rechten Fensters | nicht im Dialog |
| `middle_path` | Benutzerordner | Pfad des mittleren Fensters | nicht im Dialog |
| `active_side` | "left" | zuletzt aktives Fenster (left/right/middle) | nicht im Dialog |
| `sort_left` | ["name", true] | Sortierspalte und aufsteigend, links | nicht im Dialog |
| `sort_right` | ["name", true] | dto. rechts | nicht im Dialog |
| `sort_middle` | ["name", true] | dto. Mitte | nicht im Dialog |
| `show_action_bar` | true | Mittelsteg ein/aus | Fenster › Anordnung (E-15) |
| `panel_count` | 2 | Anzahl Dateifenster 1/2/3 (3 nur gestapelt) | Fenster › Anordnung (E-13) |
| `show_sidebar` | false | Seitenleiste ein/aus | Seitenleiste (E-23); auch Kontextmenü (S-18) |
| `sidebar_width` | 190 | Altwert, wird nicht mehr benutzt (Autobreite) | nicht im Dialog |
| `sidebar_font_size` | 0 | eigene Punktgröße der Leiste, 0 = wie Programm | Seitenleiste › Schrift (E-23) |
| `filter_reset_mode` | "folder" | Schnellfilter: folder = bis Ordnerwechsel, leave = auch beim Verlassen leeren | Seitenleiste › Schnellfilter (E-24) |
| `filter_history` | [] | zuletzt benutzte Filter, neueste zuerst, max. 20 | nicht im Dialog |
| `auto_fit_panel_heights` | false | gestapelte Fensterhöhen nach Inhalt | Entwickler (E-29) |
| `show_panel_footers` | true | Fußzeilen (Zähler + Frei-Anzeige) | Fenster › Kopf- und Fußzeilen (E-21) |
| `sidebar_places_order` | [] | Reihenfolge der „Orte“ (Pfadliste) | nicht im Dialog (Ziehen, S-12) |
| `free_space_location` | "title" | Frei-Anzeige ohne Fußzeilen: title/sidebar | Fenster › Kopf- und Fußzeilen (E-22) |
| `show_path_in_title` | false | Pfad des aktiven Fensters im Titel | Fenster › Kopf- und Fußzeilen (E-18) |
| `show_hidden` | false | versteckte Dateien anzeigen | nicht im Dialog (Stern-Menü, S-19) |
| `window_geometry` | "" | Fenstergeometrie (Qt saveGeometry, Base64) | nicht im Dialog |
| `splitter_sizes` | [] | alte 0.2.x-Trennerwerte, nur Migration Querformat | nicht im Dialog |
| `splitter_sizes_landscape` | [] | Trennergrößen nebeneinander | nicht im Dialog |
| `splitter_sizes_portrait` | [] | Trennergrößen gestapelt (2 Fenster) | nicht im Dialog |
| `splitter_sizes_3_portrait` | [] | Trennergrößen gestapelt (3 Fenster: oben, Mitte, unten) | nicht im Dialog |
| `column_widths_left` | [] | Spaltenbreiten links (Name, Art, Größe, Datum; alte 3er-Listen gültig) | nicht im Dialog |
| `column_widths_right` | [] | dto. rechts | nicht im Dialog |
| `column_widths_middle` | [] | dto. Mitte | nicht im Dialog |
| `column_widths_shared` | [] | gemeinsame Breiten Art, Größe, Datum für alle Fenster/Ordner | nicht im Dialog |
| `date_column_format_version` | 0 | einmalige Migration Lang- zu Kurzjahr | nicht im Dialog |
| `dir_column_format_version` | 0 | einmalige Verkleinerung der alten Standard-Artbreite (Wert 1 = erledigt) | nicht im Dialog |
| `auto_fit_portrait_width` | true | historischer Name: schmale Fenster automatisch stapeln | Fenster › Anordnung (E-14) |
| `show_column_art` | true | Spalte Art | Fenster › Spalten (E-20) |
| `show_column_size` | true | Spalte Größe | Fenster › Spalten (E-20) |
| `show_column_date` | true | Spalte Datum | Fenster › Spalten (E-20) |
| `show_column_headers` | true | Spaltenköpfe | Fenster › Kopf- und Fußzeilen (E-19) |
| `highlight_folders` | true | Ordner in Ordnerfarbe | Darstellung › Dateiliste (E-12) |
| `bold_folder_names` | true | Ordnernamen fett | Darstellung › Schrift (E-10) |
| `bold_file_names` | false | Dateinamen fett | Darstellung › Schrift (E-10) |
| `action_button_size` | "large" | Größe der Mittelsteg-Knöpfe small/large | Fenster › Anordnung (E-16) |
| `theme` | "system" | Farbschema | Darstellung › Farbschema (E-05) |
| `font_family` | "" | Schriftfamilie, leer = System | Darstellung › Schrift (E-07/E-08) |
| `font_size` | 0 | Punktgröße, 0 = System (wirksam 8–22) | Darstellung › Schrift (E-09) |
| `comfortable_rows` | false | größerer Zeilenabstand | Darstellung › Dateiliste (E-12) |
| `compact_rows` | false | kleinerer Zeilenabstand | Darstellung › Dateiliste (E-12) |
| `show_path_headers` | true | Pfadzeilen über den Fenstern | Fenster › Kopf- und Fußzeilen (E-17) |
| `gentle_operations` | false | schonende Dateioperationen | Programme › Dateioperationen (E-25) |
| `drop_into_folders_between_panels` | false | zwischen Fenstern auf Ordner ablegen, nach 1 s öffnen | Programme › Dateioperationen (E-25) |
| `error_logging` | false | Fehlerprotokoll (max. 5 Tage) | Programme › Dateioperationen (E-25) |
| `editor_application` | "" | Texteditor, leer = automatisch | Programme › Texteditor (E-26) |
| `terminal_application` | "terminal" | macOS: terminal oder iterm2 | Programme › Terminal für Agenten (E-27, nur macOS) |
| `agent_args_codex` | "" | Zusatzparameter für Codex-Terminal | Programme › Agent-Parameter (E-28) |
| `agent_args_claude` | "" | Zusatzparameter für Claude-Terminal | Programme › Agent-Parameter (E-28) |
| `agent_args_muse` | "" | Zusatzparameter für Muse-Terminal | Programme › Agent-Parameter (E-28) |
| `bookmarks` | [] | Favoriten als Liste [Beschriftung, Pfad] | nicht im Dialog (Leiste/Stern-Menü) |
| `confirm_overwrite_default` | "ask" | OFFEN: im Code nirgends gelesen oder geschrieben (nur Standardwert) | nicht im Dialog |

## 8. Hintergrunddienste

### Hintergrund und Lebenszyklus

- **H-01 Panel-Abfrage-Takt** – Zeitgeber alle 2000 ms (startet beim Programmstart) → H-04. Stiller Rückfall, damit Änderungen von außen auch ohne Dateisystem-Benachrichtigung sichtbar werden (Netzlaufwerke, verpasste Ereignisse); nie mit Meldung (außer verschwundener Ordner, H-05). Fundstelle: `ui/mainwindow.py:143–149`.
- **H-02 Fällig? (_poll_due)** – Fenster minimiert → nicht fällig (Zähler bleibt stehen). Sonst Zähler +1; fällig, wenn die App im Vordergrund aktiv ist, sonst nur jeder 5. Takt (also alle 10 s im Hintergrund, damit ein NAS ruhen kann). Fundstelle: `ui/mainwindow.py:2116–2125`.
- **H-03 App-Zustand gewechselt (_application_state_changed)** – App nicht mehr aktiv: steht `filter_reset_mode` auf `leave`, wird in allen drei Panels der Schnellfilter geleert (vorheriger Filter wird in den Verlauf übernommen); sonst nichts. App wieder aktiv: läuft der Abfrage-Zeitgeber und ist das Fenster nicht minimiert → sofort H-04 erzwungen (ohne Fälligkeitsprüfung). Laufwerke werden dabei nicht sofort geprüft. Fundstelle: `ui/mainwindow.py:2127`.
- **H-04 Panels abfragen (_poll_panels)** – Nicht erzwungen und nicht fällig → nichts. Sonst für jedes SICHTBARE Panel, das nicht noch auf ein früheres Ergebnis wartet: als „wartend“ markieren, Navigationsstand merken, im eigenen Hintergrund-Thread (`sc-poll`) die Ordnersignatur bilden (ein einziger scandir-Lauf, sortierte Liste der Einträge). Ordner nicht gefunden / kein Ordner → Sonderwert „Ordner weg“; andere Fehler → „kein Ergebnis“. Ergebnis immer zurückmelden (sonst hinge das Panel ewig als „wartend“). Ein hängendes Netzlaufwerk blockiert so nur sein eigenes Panel. Fundstelle: `ui/mainwindow.py:2137`, `ui/panel.py:1345`.
- **H-05 Abfrage-Ergebnis (_poll_results)** – Panel aus „wartend“ entfernen. „Ordner weg“: nur wenn das Panel noch denselben Navigationsstand hat; dann (außer während Laden oder laufenden Aufträgen) in den nächsten vorhandenen Elternordner wechseln (bleibt nur Mount-Verzeichnis oder „/“ → Benutzerordner) und Statusmeldung „Ordner nicht mehr vorhanden (Laufwerk ausgeworfen?) – zurück zu {Ziel}“ (5000 ms). Sonst Signatur auswerten: kein Ergebnis, Neuladen ausgesetzt oder Panel lädt → ignorieren; erste Signatur nach Laden → nur als Basis merken; gleich → nichts; anders → merken und entprelltes Neuladen anstoßen. Fehler hierbei werden verschluckt. Fundstelle: `ui/mainwindow.py:2162`, `ui/panel.py:1360–1392`.
- **H-06 Laufwerks-Abfrage (_poll_mounts)** – Eigener Zeitgeber alle 2000 ms. Minimiert oder Abfrage läuft noch → nichts (Zähler bleibt stehen). Sonst Zähler +1; im Hintergrund nur jeder 5. Takt (10 s). Hintergrund-Thread (`sc-mounts`) liest nur die NAMEN in den Mount-Verzeichnissen (macOS `/Volumes`; Linux siehe Kern-Teil), nie in ein Laufwerk hinein; nicht lesbares Verzeichnis zählt als „keine Namen“. Ergebnis (bei Ausnahme: kein Ergebnis) zurückmelden. Fundstelle: `ui/mainwindow.py:153–160`, `:2180`, `core/mounts.py:87`.
- **H-07 Laufwerks-Ergebnis (_mounts_result)** – „läuft“ zurücksetzen. Kein Ergebnis → nichts. Erstes Ergebnis → nur als Basis merken. Abweichend → merken, Orte-Zwischenspeicher verwerfen, Seitenleiste neu aufbauen (keine Meldung). Fundstelle: `ui/mainwindow.py:2206`.
- **H-08 Auftrag hinzugefügt (_task_started)** – Bei JEDEM neu eingereihten Auftrag (auch Öffnen/Anlegen): Cache-Pflege anhalten (H-16) und in allen drei Panels das automatische Neuladen aussetzen (Änderungen werden nur vorgemerkt). Fundstelle: `ui/mainwindow.py:2220`, `:195`.
- **H-09 Auftrag beendet – Schritt 1 (Umbenennen, Konfliktdialog, Folgeauftrag)** – (a) War es ein Umbenennen und ist es fertig: Markierung alter Pfad → neuer Pfad übertragen. (b) Ist gerade der Konfliktdialog dieses Auftrags offen: Dialogverweis löschen, Dialog als „beantwortet“ kennzeichnen (sendet beim Schließen KEIN Überspringen) und schließen, im nächsten Ereignisdurchlauf nächsten Konflikt zeigen. (c) Gibt es einen Folgeauftrag (A-09), diesen im nächsten Ereignisdurchlauf mit dem beendeten Auftrag aufrufen. Fundstelle: `ui/mainwindow.py:2225–2237`.
- **H-10 Auftrag beendet – Schritt 2 (Rückgängig-Meldung / Merker)** – Rückgängig-Auftrag mit übersprungenen Einträgen → Statusmeldung „Rückgängig: {n} Eintrag/Einträge übersprungen (fehlt oder inzwischen geändert).“ (6000 ms; wörtlich „Eintrag/Einträge“). Sonst Verschiebeauftrag mit wirklich verschobenen Wurzeln → Merker A-11 setzen. Fundstelle: `ui/mainwindow.py:2238–2245`.
- **H-11 Auftrag beendet – Schritt 3 (Markierungen)** – Gemerkte Quellmarkierungen (A-13) auswerten: Kennt der Auftrag keine Liste „erledigte Quellen“ und ist fertig → alle benutzten Markierungen entfernen. Kennt er sie (Kopieren/Verschieben/Packen/Entpacken) → in JEDEM Endzustand (fertig, fehlgeschlagen, abgebrochen) nur die Markierungen der erfolgreich erledigten Quellen entfernen; der Rest bleibt als sichtbare Restmenge markiert. Fundstelle: `ui/mainwindow.py:2246`, `:2258–2267`.
- **H-12 Auftrag beendet – Schritt 4 (anderes Laufwerk)** – Fertiger Verschiebeauftrag, der wegen eines anderen Laufwerks nur kopiert hat und erledigte Quellen hat → Statusmeldung „Anderes Laufwerk: kopiert statt verschoben.“ (4000 ms). Fundstelle: `ui/mainwindow.py:2268`.
- **H-13 Auftrag beendet – Schritt 5 (Cursor und Neuladen)** – Merken: Bei fertigem Verschiebeauftrag mit Zielpanel, dessen ERSTES erledigtes Ziel direkt im gemerkten Zielordner liegt → Kandidat (Nummer, Zielordner, Name des ersten Ziels, Navigationsstand) für das Zielpanel sammeln. Bei fertigem Anlegen/Umbenennen/Ordner-mit-Auswahl → (Ordner, Name) als Cursorwunsch des Panels (überschreibt früheren). Erst wenn KEIN Auftrag mehr läuft oder wartet: für alle drei Panels Neuladen wieder erlauben; Cursorwunsch nehmen, ersatzweise unter den Verschiebe-Kandidaten (nach Nummer aufsteigend) den ersten, dessen Ordner und Navigationsstand noch zum Panel passen. Steht das Panel noch im Ordner des Wunsches → Ordner neu laden und Cursor auf den Namen setzen; sonst einfach neu laden (Cursor bleibt). Jeweils nur „frisch“ (ohne Zwischenspeicher-Anzeige). Keine Fehlerdialoge an dieser Stelle: Fehler wurden während des Auftrags nicht-modal im Konfliktdialog gefragt und bleiben im Auftragsfenster sichtbar. Fundstelle: `ui/mainwindow.py:2247–2287`.
- **H-14 Auftrag beendet – Schritt 6** – Zum Schluss immer Cache-Pflege einplanen (H-15, 10 s). Daneben (separat verbunden): Fortschrittsanzeige aktualisieren und, wenn der Verwalter leer ist, H-27. Fundstelle: `ui/mainwindow.py:2290`, `:88`, `:164–166`.
- **H-15 Cache-Pflege einplanen (_schedule_cache_maintenance)** – Nur wenn das Fenster minimiert ist, kein Auftrag läuft/wartet und keine Pflege läuft: einmaligen Zeitgeber mit Verzögerung starten (Standard 10000 ms; bei neuem Start ersetzt). Fundstelle: `ui/mainwindow.py:2293`.
- **H-16 Cache-Pflege anhalten (_pause_cache_maintenance)** – Zeitgeber stoppen und Stopp-Signal setzen (eine laufende Pflege bricht ab und speichert nichts). Fundstelle: `ui/mainwindow.py:2298`.
- **H-17 Cache-Pflege starten (_start_cache_maintenance)** – Erneut prüfen: minimiert, keine Aufträge, keine laufende Pflege – sonst nichts. Ältesten im Ordner-Zwischenspeicher (SQLite) gespeicherten Ordner suchen, der seit mindestens 300 s nicht geprüft wurde, innerhalb des Benutzerordners liegt und noch existiert. Keiner → in 30000 ms erneut einplanen. Sonst Stopp-Signal löschen, „läuft“ setzen, im Hintergrund-Thread (`sc-cache-idle`): gespeicherte Fassung laden; wenn vorhanden und nicht gestoppt, Ordner neu einlesen (mit Wiederverwendung bekannter Einträge, abbrechbar); ohne Fehler und nicht gestoppt → Ergebnis speichern („erledigt“). Datei-/Datenbankfehler → „nicht erledigt“. Ergebnis zurückmelden. Fundstelle: `ui/mainwindow.py:2302`, `core/cache.py:297`.
- **H-18 Cache-Pflege fertig (_cache_maintenance_done)** – „läuft“ zurücksetzen; noch minimiert und keine Aufträge → nächsten Durchgang einplanen: nach 1000 ms bei „erledigt“, sonst nach 30000 ms. Fundstelle: `ui/mainwindow.py:2336`.
- **H-19 Fensterzustand geändert (changeEvent)** – Beim Minimieren H-15 (10 s), beim Wiederherstellen/Maximieren usw. H-16. Fundstelle: `ui/mainwindow.py:2341`.
- **H-20 Geometrie wiederherstellen (_restore_geometry)** – Beim Start: ist `window_geometry` (Standard: `""`) gesetzt, Base64 dekodieren und als Qt-Fenstergeometrie (Position, Größe, Zustand, Bildschirm) anwenden; sonst Fenstergröße 1280×760. Fundstelle: `ui/mainwindow.py:2351`, Aufruf `:189`.
- **H-21 Geometrie speichern (_save_geometry)** – Qt-Fenstergeometrie Base64-kodiert in `window_geometry` speichern (sofort in die Datei). Ausgelöst entprellt: einmaliger Zeitgeber 600 ms nach jedem Größen- oder Positionswechsel, außerdem direkt beim Schließen. Fundstelle: `ui/mainwindow.py:2368`, `:174–177`.
- **H-22 Fenster gezeigt (showEvent)** – Beim ersten Zeigen, sobald es ein natives Fenster gibt, einmalig „Bildschirm gewechselt“ mit `_on_screen_changed` (Teil A) verbinden. Bei jedem Zeigen: Auftragsanzeige aktualisieren (erst jetzt ist die Seitenleisten-Sichtbarkeit echt) und Anordnungs-Abgleich sofort (0 ms) anstoßen. Fundstelle: `ui/mainwindow.py:2358`.
- **H-23 Größe geändert (resizeEvent)** – Abstände im Mittelsteg anpassen (`_fit_action_spacing`, Teil A); Geometrie-Zeitgeber (600 ms) neu starten; Seitenleisten-Breiten-Zeitgeber (30 ms → `_fit_sidebar_width`) neu starten; Anordnungs-Zeitgeber (120 ms → `_sync_panel_layout`) neu starten, außer während gerade die Anordnung umgebaut wird. Fundstelle: `ui/mainwindow.py:2372`, `:179–182`, `:252–255`.
- **H-24 Fenster verschoben (moveEvent)** – Geometrie-Zeitgeber (600 ms) und Anordnungs-Zeitgeber (120 ms, ohne Ausnahme) neu starten. Fundstelle: `ui/mainwindow.py:2383`.
- **H-25 Schließen bei laufenden Aufträgen (closeEvent)** – Laufen oder warten Aufträge: Schließen ablehnen. Wurde schon „nach Abschluss beenden“ gewählt → nur das Auftragsfenster zeigen. Ist die Frage schon offen → sie nach vorn holen. Sonst Rückfrage (fenstergebunden, nicht anwendungsweit blockierend): Titel „SimpliNC — Laufende Aufträge“, Text „Es sind noch Dateioperationen aktiv.“, Knöpfe „Weiterarbeiten“ (Standard, Abbruch-Rolle), „Nach Abschluss beenden“ (Bestätigungs-Rolle), „Abbrechen und beenden“ (destruktive Rolle). Antwort: Frage-Verweis löschen; bei „Nach Abschluss beenden“ oder „Abbrechen und beenden“: Merker „nach Leerlauf schließen“ setzen, keine neuen Aufträge mehr annehmen (alle späteren Aktionen, auch Öffnen, werden still verworfen); bei „Abbrechen und beenden“ zusätzlich alle Aufträge abbrechen (wartende sofort, laufende per Abbruch-Signal); dann H-27. „Weiterarbeiten“/Schließen der Frage → nichts. Fundstelle: `ui/mainwindow.py:2390–2417`.
- **H-26 Normales Schließen (closeEvent)** – Ohne aktive Aufträge, in dieser Reihenfolge: Cache-Pflege anhalten; vorgemerkte Zeitgeber stoppen (Geometrie, Spaltenbreiten, Anordnung, Panel-Abfrage, Laufwerks-Abfrage, Seitenleistenbreite), damit nach dem Schließen nichts mehr schreibt oder abfragt; Fehlerprotokoll schließen; alle drei Panels herunterfahren; Spaltenbreiten, Teilerpositionen und Fenstergeometrie direkt speichern; Auftragsfenster schließen; Schließen zulassen. Fundstelle: `ui/mainwindow.py:2418–2439`.
- **H-27 Verzögertes Schließen (_finish_deferred_close)** – Wird aufgerufen, wenn der Auftragsverwalter leer wird (Signal „Leerlauf“) und direkt nach der Beenden-Antwort. Ist „nach Leerlauf schließen“ gesetzt und kein Auftrag mehr aktiv → im nächsten Ereignisdurchlauf erneut schließen (dann H-26). Fundstelle: `ui/mainwindow.py:2441`, `:88`.

### Timer

- **F-40 Spalten-Speicher-Timer** – Einmalig, 250 ms → F-92. Neustart bei jeder Spaltenbreitenänderung; beim Schließen gestoppt. Fundstelle: `ui/mainwindow.py:122`.
- **F-41 Panel-Poll-Timer** – Wiederholend, 2000 ms → Hintergrundprüfung der Ordnersignaturen der sichtbaren Panels (Teil B). Minimiert: nie. App im Hintergrund: nur jeden 5. Takt (= alle 10 s). Ein noch hängendes Panel wird übersprungen. Statuszeilenmeldung bei verschwundenem Ordner: „Ordner nicht mehr vorhanden (Laufwerk ausgeworfen?) – zurück zu {Ziel}“ für 5000 ms. Beim Schließen gestoppt. Fundstelle: `ui/mainwindow.py:146`, `ui/mainwindow.py:2116`.
- **F-42 Laufwerks-Poll-Timer** – Wiederholend, 2000 ms → Laufwerks-Signatur im Neben-Thread (Namen in /Volumes); minimiert nie, im Hintergrund nur jeden 5. Takt, nie zwei gleichzeitig. Erstes Ergebnis = Basis; Änderung → Orte-Cache verwerfen, Seitenleiste neu einlesen. Beim Schließen gestoppt. Fundstelle: `ui/mainwindow.py:157`, `ui/mainwindow.py:2180`.
- **F-43 Geometrie-Timer** – Einmalig, 600 ms → F-07 speichern. Neustart bei Größenänderung/Verschiebung. Fundstelle: `ui/mainwindow.py:174`.
- **F-44 Layout-Timer** – Einmalig, 120 ms → F-21 (ohne force). Neustart bei Größenänderung (nicht während Layoutwechsel), Verschiebung, Bildschirmwechsel, Ende von F-70; beim ersten Anzeigen mit 0 ms. Fundstelle: `ui/mainwindow.py:179`.
- **F-45 Höhen-Timer** – Einmalig, 250 ms → F-25. Fundstelle: `ui/mainwindow.py:184`.
- **F-46 Cache-Leerlauf-Timer** – Einmalig, Intervall je Start: 10 000 ms (Standard nach Minimieren/Auftragsende), 30 000 ms (kein Kandidat oder Pflege nicht abgeschlossen), 1 000 ms (Pflege abgeschlossen, nächster Ordner) → Leerlaufpflege des Verzeichnis-Caches (ältester Ordner, mindestens 300 s alt). Nur bei minimiertem Fenster und ohne aktive Aufträge; Wiederherstellen des Fensters oder Auftragsstart pausiert. Details Teil B. Fundstelle: `ui/mainwindow.py:192`, `ui/mainwindow.py:2293`.
- **F-47 Seitenleisten-Timer** – Einmalig, 30 ms → F-111. Fundstelle: `ui/mainwindow.py:252`.
- **F-49 Start-Aktivierung** – Ein-Schuss 0 ms nach dem Konstruktor: gemerktes Panel aktivieren ohne Speichern (an das Fenster gebunden, entfällt wenn das Fenster vorher gelöscht wird). Fundstelle: `ui/mainwindow.py:207`.

### Verzeichnis-Cache (SQLite)

- **K-73 Zweck und Ablage** – Beschleunigt NUR die Anzeige großer Ordner; Dateioperationen prüfen immer das echte Dateisystem. Datei `file-index.sqlite3` im Cache-Ordner (K-85). Jede Methode öffnet eine kurze eigene Verbindung (threadsicher). Einstellungen: WAL-Journal, journal_size_limit 4 194 304 Byte, Wartezeit 8 s, foreign_keys an, synchronous NORMAL, Größendeckel max_page_count = 100 MiB / Seitengröße (je Verbindung gesetzt). Fundstelle: `core/cache.py:21-86`.
- **K-74 Schema** – Tabelle `directories` (id, path, show_hidden, device, inode, fingerprint, entry_count, dirs, files, links, disk_free, disk_total, checked_ns, accessed_ns; eindeutig (path, show_hidden); Index auf accessed_ns). Tabelle `entries` (directory_id → kaskadierend löschen, name BLOB, is_dir, is_link, size, mtime, btime, ext BLOB, inode, mode, mtime_ns; Schlüssel (directory_id, name)). Je Ordner zwei getrennte Einträge: mit und ohne versteckte Dateien. Fundstelle: `core/cache.py:88-125`.
- **K-75 Laden** – Schlüssel = absoluter Pfad + show_hidden. Gerät/Inode des Ordners (stat, Links folgen) muss dem gespeicherten entsprechen, sonst Cache-Eintrag löschen und nichts liefern. Liefert Einträge, Zähler, Plattenfrei/-gesamt, Kennzeichen „aus Cache“; setzt accessed_ns = jetzt. Fundstelle: `core/cache.py:135-175`.
- **K-76 Speichern** – Nur fehlerfreie Scans. Gespeichert wird, wenn ≥ 200 Einträge (`CACHE_MIN_ENTRIES`) ODER Scan ≥ 100 ms (`CACHE_MIN_SCAN_MS`) ODER der Ordner schon im Cache war. Ordner-Fingerabdruck: BLAKE2b 16 Byte, Personalisierung „SimpliNC-dir-v1“, über alle Einträge nach Byte-Namen sortiert (Länge+Name, Inode, Modus, Größe oder −1, mtime_ns, is_dir, is_link). Gleicher Fingerabdruck → nur Gerät/Inode, Prüfzeit, Zugriffszeit, Plattenwerte aktualisieren. Sonst nur geänderte Einträge einfügen/aktualisieren, verschwundene löschen (eine Schreibtransaktion). Danach Pflege K-77. Fundstelle: `core/cache.py:38-49,191-278`.
- **K-77 Größengrenzen** – Bei jedem Speichern: Ordner, deren letzter Zugriff älter als 60 Tage ist, löschen; dann nach Zugriff absteigend höchstens 256 Ordner behalten und Einträge kumuliert höchstens 300 000 (bzw. 150 000, wenn die Datenbank bereits über 100 MiB belegt); Rest löschen. Fundstelle: `core/cache.py:22-26,280-295`.
- **K-78 Leerlauf-Pflege** – Nur wenn das Hauptfenster MINIMIERT ist und kein Auftrag aktiv: 10 s nach Minimieren bzw. nach Auftragsende Pflege starten. Kandidat = Ordner mit ältester Prüfzeit, mindestens 300 s alt, nur innerhalb des Benutzerordners, der noch existiert. Hintergrund-Thread `sc-cache-idle`: Cache laden, neu scannen (mit Abbruch-Schalter), speichern. Nächster Lauf nach 1 s bei Erfolg, sonst nach 30 s; kein Kandidat → erneut nach 30 s. Abbruch/Pause sofort bei Wiederherstellen des Fensters, beim Start eines Auftrags und beim Schließen. Fundstelle: `core/cache.py:297-313`, `ui/mainwindow.py:2220-2221,2293-2348,2418`.
- **K-79 Cache leeren / Statistik** – Funktionen vorhanden: alles löschen + WAL-Checkpoint (TRUNCATE); Statistik (Anzahl Ordner, Summe Einträge, Dateigröße inkl. -wal/-shm). In der GUI nicht verwendet (kein Aufruf gefunden). Fundstelle: `core/cache.py:315-331`.

### Scanner (Ordner lesen)

- **K-80 Koaleszierender Scanner je Panel** – Ein Scanner pro Panel; jeder Auftrag erhöht eine Generationsnummer; nur der NEUESTE wartende Auftrag wird bearbeitet (ältere werden überschrieben), es läuft höchstens ein Worker-Thread (`sc-scan`) je Scanner. Ergebnisse veralteter Generationen werden verworfen, ein Scan wird beim Lesen jedes Eintrags abgebrochen, sobald eine neuere Generation existiert. `stop()` entwertet alles (nach Fensterschluss nichts mehr ausliefern). Unerwartete Ausnahme → Ergebnis mit Fehler „Unerwarteter Fehler: <Text>“; Worker läuft weiter. Kein Zeitlimit: hängende Netzlaufwerke blockieren nur den Worker-Thread. Fundstelle: `core/scanner.py:226-313`.
- **K-81 Ablauf eines Scans** – (1) Cache laden; Treffer (aktuell) → App-Symbole laden und sofort Signal „cached“ (schnelle Anzeige). (2) Frisch scannen, dabei unveränderte Einträge (Inode, Modus, mtime_ns, Größe, Link, Ordner gleich) übernehmen die Erstellungszeit aus dem Cache. (3) Signal „finished“ (Anzeige wartet nicht auf SQLite). (4) Danach im Cache speichern; Cache-Fehler werden ignoriert. Fundstelle: `core/scanner.py:285-307`.
- **K-82 Einträge lesen** – Verzeichnis-Iteration; Versteckt = Name beginnt mit „.“ (nur dieses Kriterium); ausgeblendet, wenn `show_hidden` (Standard: false) aus. Je Eintrag (lstat): Inode, Modus, mtime, mtime_ns; Ordner = Ordnermodus; Link → Ordner, wenn das Linkziel ein Ordner ist (sonst Datei; kaputter Link = Datei); Größe nur bei Nicht-Ordnern; Erstellungszeit: macOS st_birthtime, Linux statx (STATX_BTIME, Link nicht folgen), sonst leer. stat-Fehler → nur Name/Ordner-Kennzeichen. Art-Spalte (ext): bei Nicht-Ordnern Kleinbuchstaben nach dem letzten Punkt, nur wenn der Punkt weder erstes noch letztes Zeichen ist (sonst leer). Zähler: Links zusätzlich zu Ordner/Datei gezählt. Danach App-Symbole (K-91), Plattenfrei/-gesamt des Ordners. Fehler beim Öffnen → Ergebnis mit Fehlertext = Systemfehlertext, Fehlerklasse, errno. Fundstelle: `core/scanner.py:62-223`.
- **K-83 Signatur für Auto-Aktualisierung** – Im selben Lauf wird über ALLE Einträge (auch versteckte) eine sortierte Liste (Name, ist Ordner ohne Link zu folgen, Größe, mtime_ns aus lstat) gebildet; ist ein Eintrag nicht lesbar → Signatur leer (Poller setzt dann selbst die Basis). Dieselbe Funktion nutzt der Poller in der GUI. Fundstelle: `core/scanner.py:118-130,183-193,215-216`.

### Laufwerke, Netzwerk, Auswerfen (mounts)

- **K-97 Zeitgrenzen** – Existenzprüfung je Ort in eigenem Thread mit 3,0 s Zeitlimit (`CHECK_TIMEOUT_S`; Laufwerkseinträge und GVFS-Kandidaten 1,5 s); Pfade, deren Prüfung das Limit riss, gelten 60 s lang als tot und werden ohne neuen Thread übersprungen (`DEAD_RETRY_S`); erfolgreiche Prüfung löscht die Tot-Markierung. Orte-Liste 15 s gecacht (`CACHE_TTL_S`), Schlüssel = Lesezeichenliste. NAS-Verbinden 20 s, Auswerfen 60 s. Fundstelle: `core/mounts.py:22-27,56-84`.
- **K-98 Laufwerks-Signatur / Erkennen von Ein-/Aushängen** – Signatur = für jeden Suchort (K-92) die sortierte Namensliste (oder „nicht lesbar“); liest nie in ein Laufwerk hinein. Änderung → Orte-Cache verwerfen, Seitenleiste neu (erste Signatur ist nur Basis). Fundstelle: `core/mounts.py:87-99`, `ui/mainwindow.py:2210-2217`.
- **K-99 Orte-Liste zusammenstellen** – Reihenfolge: (1) Standardorte (Typ place), (2) Cloud-Ordner, Beschriftung mit Präfix U+2601 (Wolke) + Leerzeichen (Typ cloud), (3) nur Linux: SMB-Lesezeichen aus GTK-Lesezeichen, Präfix U+1F310 (Globus) + Leerzeichen; verbunden → mit lokalem GVFS-Pfad, sonst ohne Pfad mit Zusatz „ · nicht verbunden“ (Typ network, URI nur im Speicher), (4) Einträge der Laufwerks-Suchorte (sortiert), Präfix U+26C3 + Leerzeichen, „,share=“ im Namen durch „ · “ ersetzt, mit Auswerf-Art (Typ mount), (5) eigene Lesezeichen `bookmarks` (Liste [Label, Pfad], Standard leer), Präfix U+2605 (Stern) + Leerzeichen, OHNE Existenzprüfung (Typ bookmark). Doppelte Pfade (bzw. URIs) werden nur beim ersten Vorkommen aufgenommen – ein Lesezeichen auf z. B. den Home-Ordner erscheint daher nicht separat. Läuft im Hintergrund-Thread. Fundstelle: `core/mounts.py:381-444`.
- **K-100 Ordner verschwunden** – Ist der angezeigte Ordner weg (Stick ausgeworfen): nächsten noch vorhandenen Elternordner nehmen; ist das „/“ oder ein Laufwerks-Suchort (/Volumes, /media/<USER>, /mnt, gvfs) → Benutzerordner. Fundstelle: `core/mounts.py:102-120`.
- **K-101 Auswerf-Art bestimmen** – Pfad, dessen realpath „/“ ist → nicht auswerfbar. macOS: Dateisystemtyp aus `/sbin/mount` (Zeilenformat „<Gerät> on <Mountpunkt> (<typ>, …)“, 3 s Limit); kein Mountpunkt → nicht auswerfbar; Typ in smbfs/afpfs/nfs/webdav/cifs/ftp → „network“ (trennen); sonst `/usr/sbin/diskutil info -plist <Pfad>` (3 s): nur wenn `Internal` == false UND (`Ejectable` oder `RemovableMediaOrExternalDevice`) → „disk“ (Stick, externe Platte, ISO/DMG), sonst nicht. Linux: Elternordner heißt „gvfs“ → „network“; Elternordner `/media/<USER>` und echter Mountpunkt → „disk“. Jede Ausnahme → nicht auswerfbar. Fundstelle: `core/mounts.py:123-188`.
- **K-102 Auswerfen** – Nie erzwungen. macOS: disk → `/usr/sbin/diskutil eject <Pfad>`, network → `/usr/sbin/diskutil unmount <Pfad>`; Linux mit gio: `gio mount -e <Pfad>` bzw. `gio mount -u <Pfad>`; Limit 60 s, stdout+stderr zusammen. Texte (<Name> = letzter Pfadteil): falsche Art → „„<Name>“ lässt sich nicht auswerfen.“; kein Werkzeug/Startfehler → „„<Name>“ lässt sich hier nicht auswerfen.“; Zeitüberschreitung → „„<Name>“ antwortet nicht – Auswerfen abgebrochen.“; Ausgabe enthält „dissented by PID <n> (<Programm>)“ → „„<Name>“ wird noch von <Programmname oder „Prozess <n>“> benutzt – dort schließen und erneut auswerfen.“; enthält „busy“/„in use“ → „„<Name>“ wird noch benutzt – offene Dateien schließen und erneut auswerfen.“; sonst → „„<Name>“ ließ sich nicht auswerfen.“; Erfolg → Orte-Cache verwerfen, „„<Name>“ ausgeworfen.“ (disk) bzw. „„<Name>“ getrennt.“ (network). Läuft im Hintergrund-Thread. Fundstelle: `core/mounts.py:191-235`.
- **K-103 SMB-Lesezeichen (nur Linux)** – Quelle: `$XDG_CONFIG_HOME` bzw. ~/.config, Dateien gtk-3.0/bookmarks und gtk-4.0/bookmarks; Zeile „<URI> <Label>“; nur Schema smb mit Host; Benutzer/Passwort/Query werden entfernt (IPv6-Host in []), Duplikate ausgefiltert; leeres Label → „SMB-Freigabe“. Zuordnung zu GVFS: Einträge „smb-share:server=…,share=…“ bzw. „smb-server:server=…“ (Werte URL-dekodiert), Host/Freigabe ohne Groß/Klein-Unterschied, Unterpfad angehängt. Fundstelle: `core/mounts.py:245-345`.
- **K-104 NAS verbinden** – URI prüfen (smb, Host vorhanden, keine Teile „.“/„..“/„/“/„\“/NUL) sonst Fehlercode „ungueltig“; schon verbunden → Pfad; nicht Linux oder kein gio → „nicht_verfuegbar“; `gio mount <URI>` (ohne Shell, 20 s) → Zeitüberschreitung „zeitueberschreitung“, Startfehler „nicht_verfuegbar“, Exit ≠ 0 „nicht_verbunden“; danach bis 2 s alle 0,1 s nach dem Mount-Pfad suchen, gefunden → Orte-Cache verwerfen, Pfad; sonst „kein_mountpfad“. GUI: Erfolg → Panel öffnet Pfad, Statuszeile „Netzwerkfreigabe verbunden“ (3 s); Fehler → Meldung „NAS verbinden“ mit „Die Verbindung hat zu lange gedauert.“ (bei Zeitüberschreitung) bzw. „Die Netzwerkfreigabe ist noch nicht verbunden.“ + Leerzeile + „Öffne „<Label>“ bitte einmal im normalen Dateimanager. Danach erscheint der Mount beim nächsten Öffnen des Orte-Menüs automatisch.“. Fundstelle: `core/mounts.py:348-378`, `ui/mainwindow.py:1724-1738`.

### Fehlerprotokoll

- **K-105 Fehlerprotokoll `error_logging` (Standard: false)** – Abschaltbar, wirkt sofort nach dem Einstellungsdialog. Im Selbsttest-Modus nie Datei-Ein/Ausgabe. Aufgezeichnet werden Fehlerereignisse der Aufträge (K-27) und Scan-Fehler der Panels (Aktion/Phase „scan“). Schreiben und Bereinigen nur im Hintergrund-Thread `sc-error-log` über eine Warteschlange; Fehler beim Protokollieren werden verschluckt. Fundstelle: `core/errorlog.py:37-86`, `ui/mainwindow.py:78-81,138,967`, `ui/panel.py:1263-1266`.
- **K-106 Format** – Datei `fehler-JJJJ-MM-TT.jsonl` (UTC-Datum) im Protokollordner (K-86), eine JSON-Zeile je Ereignis (ASCII-escaped): `time` (UTC ISO-8601), `version`, `action` (nur copy/move/trash/delete/scan/task, sonst „task“), `phase` (nur count/copy/directory/symlink/verify/remove_source/trash/delete/preflight/worker/scan/task, sonst „task“), `error_type` (nur OSError, PermissionError, FileNotFoundError, FileExistsError, NotADirectoryError, IsADirectoryError, TimeoutError, ValueError, RuntimeError, sonst „other“), optional `source`/`target` (absoluter Pfad, max. 2048 Zeichen; Pfade mit „://“ oder NUL werden weggelassen), optional `errno` (Ganzzahl). Nie Fehlertexte, Inhalte, URIs, Tracebacks. Fundstelle: `core/errorlog.py:20-69,141-147`.
- **K-107 Aufbewahrung max. fünf Tage** – Bereinigung beim Start des Threads, danach höchstens einmal je Minute im Leerlauf und vor jedem Schreiben: in jeder eigenen Protokolldatei (Name passt zum Muster, reguläre Datei, eigener Benutzer, genau 1 Hardlink) nur Zeilen mit gültiger Zeitzone und Zeit ≥ jetzt − 5 Tage behalten; leer → Datei löschen; sonst atomar ersetzen (Temporärdatei .tmp, exklusiv, 0600). Fundstelle: `core/errorlog.py:20,71-133`.
- **K-108 Sicherheitsregeln Protokoll** – Ordner mit Rechten 0700 anlegen/setzen; ist der Ordner ein Symlink → nichts schreiben/bereinigen. Datei öffnen mit Anhängen, Anlegen, ohne Link-Folgen, nicht blockierend, 0600; nur schreiben, wenn eigene reguläre Datei mit 1 Hardlink; Rechte auf 0600 setzen. Beim Beenden bis 0,5 s auf den Thread warten. Fundstelle: `core/errorlog.py:95-98,135-157`.

## 9. Darstellung

### Darstellung

- **D-20 Farbschemata – Auswahl** – Schemata: light, dark, gruvbox, tokyo-night, dracula; „system“ (und jeder unbekannte Wert) folgt dem Hell/Dunkel-Modus des Betriebssystems: dunkel → dark, sonst (auch unbekannt) → light. Bei Wert „system“ wird bei Wechsel des OS-Modus die Darstellung neu angewendet. Fundstelle: `ui/appearance.py:50-71`, `ui/mainwindow.py:962-964`.
- **D-21 Farbwerte je Schema** – Spalten: light | dark | gruvbox | tokyo-night | dracula.

| Schlüssel | light | dark | gruvbox | tokyo-night | dracula | Verwendung |
|---|---|---|---|---|---|---|
| bg | #eef1f5 | #141820 | #282828 | #16161e | #21222c | Fenster-/Dialoghintergrund, Mittelsteg, Funktionsleiste, Aufgabenbereich, Reiter (inaktiv), Statusleiste |
| surface | #ffffff | #1b202b | #32302f | #1a1b26 | #282a36 | Panel-Rahmenfläche, Kopf/Fuß, Tabelle aktiv, Knöpfe, Seitenleiste, Menüs, Reiterseite, Tooltip, Vorschau |
| alternate | #f6f8fb | #1e2430 | #3a3735 | #1f2130 | #2d2f3d | wechselnde Tabellenzeile, Spaltenkopf-Hintergrund |
| field | #ffffff | #151b25 | #282828 | #16161e | #21222c | Eingabefelder, Auswahllisten |
| border | #d3dbe6 | #303949 | #504945 | #292e42 | #44475a | alle Rahmen, Trennlinien, Fortschrittsbalken-Grund, Menütrenner |
| text | #182434 | #e6eaf2 | #ebdbb2 | #c0caf5 | #f8f8f2 | Standardtext, Ordnernamen (ohne Hervorhebung) |
| file | #304156 | #c9d2e1 | #d5c4a1 | #a9b1d6 | #e2e2dc | Dateinamen und Dateizeilen |
| folder | #08766f | #60d4c6 | #8ec07c | #7dcfff | #8be9fd | Ordnername und -symbol bei „Ordner farblich hervorheben“ |
| muted | #52647a | #a3afc2 | #a89984 | #8a91b8 | #8a94c7 | Pfadzeile inaktiv, Spaltenkopftext, gesperrte Knöpfe/Menüs, Gruppenköpfe der Leiste, Frei-Anzeige der Leiste, Statusleiste |
| accent | #155aab | #79baff | #83a598 | #7aa2f7 | #bd93f9 | aktiver Panelrahmen, Pfadzeile aktiv, Hover-Rahmen, Standardknopf-Rahmen, Gruppentitel, gewählter Reiter, Links in der Liste, Dialog-Objektzeile, Drop-Zielrahmen, Icons move/folder-strong |
| select | #2865b5 | #2865b5 | #3f7478 | #3d59a1 | #6272a4 | Auswahl/Cursor (Text weiß), gedrückte Knöpfe, Filter-Hinweisknopf, Fortschrittsbalken |
| hover | #e2edfc | #29374b | #3c3836 | #292e42 | #343746 | Hover von Knöpfen/Einträgen, Mittelsteg-Hauptknöpfe, Füllfarbe in Icons (#17233a ersetzt) |
| danger | #a52835 | #f59696 | #fb4934 | #f7768e | #ff5555 | Gefahrenknöpfe, Papierkorb-Knopf, Fehlertext, Icons trash/stop, Aufgaben-Knopf „Achtung“ |
| success | #137451 | #52c99b | #b8bb26 | #9ece6a | #50fa7b | Füllbalken der Frei-Anzeige (freeBar) |
| mark | #f3bf55 | #f59e0b | #fabd2f | #e0af68 | #ffb86c | OFFEN: im Code nicht verwendet (Markierung ist fest, D-22) |
| mark_text | #241802 | #241802 | #282828 | #1a1b26 | #282a36 | OFFEN: im Code nicht verwendet |
| active_head | #dfedfc | #253c57 | #45403d | #24283b | #343746 | Kopfzeile des aktiven Panels, Aufgaben-Knopf „busy“/„attention“ |
| inactive | #f0f2f5 | #161b24 | #282828 | #16161e | #21222c | Kopf/Fuß und Tabelle des inaktiven Panels |
| inactive_alt | #eceff3 | #19202a | #2e2c2b | #1b1c28 | #262833 | wechselnde Zeile im inaktiven Panel |
| grid | #e2e6ec | #252d3b | #3c3836 | #232433 | #343746 | Gitterlinien der Tabelle |
| row_separator | #cdd5e0 | #465267 | #665c54 | #3b4261 | #44475a | 1 physisches Pixel Trennlinie unter jeder Dateizeile |
| info | #386a70 | #8cbbba | #bdae93 | #73daca | #8be9fd | Zähler und Frei-Anzeige in Fußzeile, Größe in der Vorschau |
| function | #dfe8f3 | #253247 | #3c3836 | #24283b | #343746 | Hintergrund der Funktionsknöpfe (funcBtn) |

  Fundstelle: `ui/appearance.py:12-49`, `ui/filemodel.py:250-264`, `ui/panel.py:158-176`.
- **D-22 Feste Farben (schemaunabhängig)** – Markierte Zeilen: Hintergrund RGBA(245,158,11,215), Text #1a1206; markierter Ordner: Symbol ebenfalls #1a1206. Auswahltext und gedrückte Knöpfe: weiß. Symbol im ausgewählten Zustand: #ffffff. Vorschlagstext im Filterfeld: RGB(128,128,128). Vorschau „markiert“: #f59e0b auf #1a1206. Fundstelle: `ui/filemodel.py:18-19`, `ui/filemodel.py:228-233`, `ui/sidebar.py:118`, `ui/dialogs.py:555-557`.
- **D-23 Programm-Palette** – Zusätzlich zum Stylesheet wird die Qt-Palette gesetzt: Window=bg, Base=surface, AlternateBase=alternate, Text=text, WindowText=text, ButtonText=text, Button=surface, Highlight=select, HighlightedText=weiß. Anwenden nur, wenn Schrift oder Stylesheet sich geändert haben. Fundstelle: `ui/appearance.py:224-247`.
- **D-24 Stylesheet (vollständig, p = Schemafarben)** – Regeln wörtlich in Werten:
  - Alle Widgets: Textfarbe text. Hauptfenster, Dialoge, Meldungsfenster: Hintergrund bg.
  - `#panelWrap`: Hintergrund surface, Rahmen 2 px border, Radius 4; aktiv (`activePanel=true`) Rahmenfarbe accent.
  - `#panelHead`, `#panelFoot`: surface; aktives Panel Kopf active_head; inaktives Panel Kopf und Fuß inactive.
  - Pfadzeile `pathLabel`: muted, fett 600; im aktiven Panel accent.
  - `countsLabel`, `freeLabel`: info; `#taskDetail`: muted.
  - Tabelle: Hintergrund surface, Wechselzeile alternate, kein Rahmen, keine Fokuslinie, Gitter grid, Auswahl select mit weißer Schrift; inaktives Panel: Hintergrund inactive, Wechselzeile inactive_alt.
  - Spaltenkopf: Hintergrund alternate, Text muted, Rahmen nur rechts und unten 1 px border, Innenabstand 3 px oben/unten 7 px seitlich, Schriftgewicht 500; Hover hover. Eckknopf: alternate, ohne Rahmen.
  - Knöpfe (Push/Tool): surface, Rahmen 1 px border, Radius 6, Innenabstand 5/10 px; Hover hover + Rahmen accent; gedrückt select + weiß; gesperrt Text muted; Standardknopf Rahmen accent.
  - `bookmarksBtn`, `settingsBtn`, `tasksBtn`: Innenabstand 4 px; `tasksBtn[taskState=busy]`: active_head + Rahmen accent; `[taskState=attention]`: active_head + Rahmen danger. `cancelTransferBtn`: 4 px, gesperrt bg + Rahmen border.
  - `#primaryActionBar`: bg; `primaryActionBtn`: hover, 4 px; `primaryTrashBtn`: Text danger, 4 px; Trenner `#primaryTrashSeparator`, `#settingsSeparator`, `#navigationSeparator`: border; `navigationBtn`, `layoutToggleBtn`: 4 px.
  - `#sideBar`: surface, Rahmen 1 px border, Radius 4. `#sideBarList`: transparent, ohne Rahmen und Fokuslinie; Eintrag Innenabstand 4 px oben/unten 8 px seitlich, Radius 3; Hover hover; ausgewählt select + weiß; gesperrt (Gruppenkopf) muted, fett 600, transparent. `#sideBarFree`: muted, Innenabstand 6/8/4/8, Linie oben 1 px border. Filterfeld: Außenabstand 4 px / 6 px.
  - `filterBadge`: Hintergrund select, weiß, ohne Rahmen, Radius 10, Innenabstand 3/10, fett 600; Hover accent.
  - `#funcBar`: bg; `funcBtn`: Innenabstand 4/6, Hintergrund function, Hover hover + Rahmen accent, gedrückt select + weiß. `dangerBtn`: Text danger.
  - `#taskPanel`, `#taskScroll`, `#taskViewport`, `#taskPanelInner`: bg, ohne Rahmen; `#taskRow`: surface, Rahmen 1 px border, Radius 8; `taskTitle`: fett 600.
  - Fortschrittsbalken: Grund border, ohne Rahmen, Radius 4; Füllung select, Radius 4; `freeBar`-Füllung success.
  - Menüs: surface, Rahmen 1 px border, Innenabstand 5; Eintrag surface, Innenabstand 6/18; gewählt select + weiß; gesperrt muted; Trenner Höhe 1 px border, Rand 5 px oben/unten 8 px seitlich.
  - Eingabefelder, Auswahllisten, Zahlenfelder, Textfelder: Hintergrund field, Text text, Rahmen 1 px border, Radius 5, Innenabstand 5/7. Aufklappliste: surface, text, Auswahl select + weiß; Listeneintrag Mindesthöhe 24 px, Innenabstand 4/8.
  - `dlgHead`, `namePrompt`: fett 600. `dlgWhat`, `conflictColumnHead`: accent, fett 600. `inputError`: danger.
  - Kontrollkästchen: Abstand Kästchen–Text 8 px.
  - Gruppenrahmen: Rahmen 1 px border, Radius 6, Außenabstand oben 14, Innenabstand oben 8; Titel im Rand, 10 px von links, Innenabstand 0/4, accent, fett 600.
  - Reiter: Seite surface, Rahmen 1 px border, Radius 6; Reiter bg, Innenabstand 8/14; gewählter Reiter surface + Text accent.
  - Statusleiste: bg, Text muted. Bildlaufbereich: ohne Rahmen. Tooltip: surface, text, Rahmen 1 px border.
  Fundstelle: `ui/appearance.py:134-221`.
- **D-25 Programmschrift** – Grundlage ist die allgemeine Systemschrift. `font_family` nicht leer UND auf dem System vorhanden → diese Familie (sonst still Systemschrift). `font_size` ≠ 0 → Punktgröße auf 8–22 begrenzt; ungültig → 0 (Systemgröße). Fundstelle: `ui/appearance.py:107-122`.
- **D-26 Themenabhängige Symbole** – Symbole aus `assets/{name}.svg` (application, bookmarks, copy, file, folder-strong, folder, jump-bottom, jump-top, layout-horizontal, layout-vertical, move, settings, simplinc, stop, tasks, trash). Einfärbung: im SVG-Text werden die Farben #dbeafe, #bae6fd und #fecdd3 durch die Tintenfarbe ersetzt, #17233a durch `hover`. Standard-Tinte: `danger` für trash und stop, `accent` für move und folder-strong, sonst `text`. Optional zweite Tinte für den Zustand „ausgewählt“. Gerendert in 16, 24, 32, 48, 64, 96, 128 px auf transparentem Grund; Zwischenspeicher je (Name, Tinte, Auswahltinte, hover). Fundstelle: `ui/appearance.py:78-104`.
- **D-27 Zeilenhöhen der Dateiliste** – (liegt in mainwindow, nicht in appearance) Zusatz zur Schrifthöhe: kompakt 4 px, komfortabel 14 px, normal 7 px; Mindesthöhe kompakt 20, sonst 26; Zeilenhöhe = max(Mindesthöhe, Schrifthöhe + Zusatz, kleine Symbolgröße + 4); Untergrenze der Zeilenhöhe fest 20. Zähler/Frei-Anzeige in der Fußzeile mit 82 % der Listenschriftgröße (mindestens 7 pt). Fundstelle: `ui/mainwindow.py:1018-1035`.
- **D-30 Größenformat (human_size)** – Leer bei unbekannt. Unter 1024: „{n} B“. Sonst fortlaufend durch 1024 in KB, MB, GB, TB, PB, bis Wert < 1024 (oder PB): unter 100 eine Nachkommastelle, ab 100 ohne; Dezimalkomma; Leerzeichen vor Einheit (z. B. „1,2 MB“, „512 KB“, „120,5 GB“). Hinweis Nachbau: Python rundet mit „Banker's Rounding“ auf Binärwerten (z. B. 100,5 → „100“). Fundstelle: `core/formats.py:23-35`.
- **D-31 Datumsformat Liste (human_date)** – Kein/0-Zeitstempel oder ungültig → „?“. Heute → „Heute, HH:MM“; sonst „TT.MM.JJ, HH:MM“ (z. B. „06.07.26, 13:07“). Lokale Zeit. Fundstelle: `core/formats.py:38-49`.
- **D-32 Sortierschlüssel und Anzeigename** – Sortierung nach Name: Unicode-NFC-normalisiert (gleicht macOS-NFD an), casefold (Groß/Klein egal), dann Locale-Collation des Systems (deutsch: Ä neben A); bei Fehler nur casefold. Anzeigename: nicht als UTF-8 darstellbare Bytes werden durch das Ersatzzeichen U+FFFD ersetzt. Fundstelle: `core/formats.py:1-20`, `core/formats.py:52-58`.

### Formatierung (formats)

- **K-109 Größenanzeige** – Leer bei keinem Wert; < 1024 → „N B“; sonst fortlaufend durch 1024 teilen über KB, MB, GB, TB, PB, bis Wert < 1024 (PB als Ende); unter 100 mit einer Nachkommastelle, sonst ohne; Dezimalkomma. Beispiel 1 234 567 → „1,2 MB“. Fundstelle: `core/formats.py:23-35`.
- **K-110 Datumsanzeige** – Kein/0-Wert oder ungültig → „?“; heute → „Heute, HH:MM“; sonst „TT.MM.JJ, HH:MM“ (lokale Zeit). Fundstelle: `core/formats.py:38-49`.
- **K-111 Sortierschlüssel Namen** – Name NFC-normalisiert, casefold, dann locale-Sortierschlüssel (LC_COLLATE aus Systemlocale, z. B. Ä neben A); Fehler → nur casefold. Achtung: der Kommentar verspricht „Ziffern natürlich“, der Code sortiert Ziffern aber NICHT natürlich (kein Zahlenvergleich). Fundstelle: `core/formats.py:8-20`.
- **K-112 Anzeigename** – Nicht als UTF-8 darstellbare Namen (rohe Bytes) werden mit Ersatzzeichen angezeigt. Fundstelle: `core/formats.py:52-58`.

## 10. Sonstiges

### Pfade je Betriebssystem (platformpaths)

- **K-84 Konfigurationsordner** – Umgebungsvariable `SIMPLINC_CONFIG_DIR` (mit ~-Expansion) hat Vorrang; macOS `~/Library/Application Support/SimpliNC`; Linux `$XDG_CONFIG_HOME/SimpliNC` bzw. `~/.config/SimpliNC`. Wird bei Bedarf angelegt. Einstellungen darin als `settings.json`. Fundstelle: `core/platformpaths.py:307-317`, `core/settings.py:77`.
- **K-85 Cache-Ordner** – `SIMPLINC_CACHE_DIR` hat Vorrang; macOS `~/Library/Caches/SimpliNC`; Linux `$XDG_CACHE_HOME/SimpliNC` bzw. `~/.cache/SimpliNC`. Wird angelegt. Nie Sync- oder Konfigurationsordner. Fundstelle: `core/platformpaths.py:320-331`.
- **K-86 Fehlerprotokoll-Ordner** – Mit `SIMPLINC_CONFIG_DIR`: `<Override>/error-logs`; macOS `~/Library/Logs/SimpliNC`; Linux `$XDG_STATE_HOME/SimpliNC` bzw. `~/.local/state/SimpliNC`. Nur Pfadberechnung, kein Anlegen. Wird eine Einstellungsinstanz mit umgeleitetem Pfad benutzt, liegt das Protokoll in `<Einstellungsordner>/error-logs`. Fundstelle: `core/platformpaths.py:18-26`, `core/settings.py:79-81`.
- **K-87 Öffnen-Befehle** – Standardprogramm: macOS `open <Pfad>`, Linux `xdg-open <Pfad>`. Editor (`editor_application`, Standard leer): ist eine Anwendung eingetragen (~ expandiert) → macOS bei Endung .app `open -a <App> <Pfad>`, sonst `<Anwendung> <Pfad>`; leer → macOS `open -t <Pfad>` (Standard-Texteditor), Linux erster vorhandener aus gnome-text-editor, gedit, kate, mousepad, pluma; keiner → „Kein Texteditor gefunden. Bitte in den Einstellungen eine Anwendung auswählen.“. Nie Terminal-Editoren. Fundstelle: `core/platformpaths.py:334-352`.
- **K-88 Neuer leerer Text** – macOS: ohne Anwendung oder bei .app → `open -a <App oder TextEdit>`; sonst `<Anwendung>`. Linux: Anwendung oder erster vorhandener Editor (Liste wie K-87), keiner → gleiche Meldung. Bei gnome-text-editor: Zieldatei „Neuer Text <12 Hex>.txt“ im Ordner (nicht angelegt, nur als Entwurfsziel), Befehl `<editor> --new-window <Pfad>`; bis 10 Versuche, sonst „Kein freier Name für den neuen Text gefunden.“. Andere Editoren ohne Argument (Arbeitsordner = aktueller Ordner). Fundstelle: `core/platformpaths.py:355-378`.
- **K-89 Terminal mit CLI-Agent** – Erlaubte Agenten nur `codex` („Codex“), `claude` („Claude“), `muse` („Muse“), sonst „Unbekannter Agent: <x>“. Terminal-Einstellung `terminal_application` (Standard: „terminal“; Werte „terminal“ = Terminal, „iterm2“ = iTerm2), sonst „Unbekanntes Terminal: <x>“. Zusatzparameter `agent_args_codex`/`agent_args_claude`/`agent_args_muse` (Standard leer) werden POSIX-shell-artig zerlegt, ohne Expansion; leer/nur Leerzeichen → keine; Nicht-Text → „Agent-Parameter fehlerhaft: Text erwartet.“; Quote-Fehler → „Agent-Parameter fehlerhaft: Anführungszeichen prüfen.“. Programm = gefundener absoluter Pfad oder reiner Name. Suche zusätzlich in ~/.local/bin, ~/bin, /opt/homebrew/bin, /usr/local/bin, /opt/local/bin, ~/.nvm/versions/node/*/bin (Finder-PATH ist arm). Installierte Agenten werden beim Start einmalig ermittelt. Fundstelle: `core/platformpaths.py:28-31,91-127,163-202`.
- **K-90 Terminal-Befehle** – macOS: Shell-Text `cd <Ordner quotiert> && <Programm und Argumente quotiert>` (ohne exec – Shell bleibt nach dem Agenten offen), Aufruf `osascript -e <Zeile> … <Shell-Text>` (Text als argv, nie ins Skript eingebettet). Terminal-Skript: wenn Terminal (Bundle com.apple.Terminal) lief → `do script`; sonst aktivieren, bis 30×0,1 s auf ein Fenster warten, dann im Fenster 1 ausführen (sonst neues), danach aktivieren. iTerm2-Skript (Bundle com.googlecode.iterm2): aktivieren; bei Kaltstart bis 30×0,1 s warten; mit Fenster → neuer Tab mit Standardprofil im aktuellen Fenster (sonst Fenster 1), ohne Fenster → neues Fenster; immer frische Sitzung, dort `write text`. Linux: erster vorhandener aus gnome-terminal (`--working-directory=<Ordner> -- <argv>`), konsole (`--workdir <Ordner> -e <argv>`), xfce4-terminal (`--working-directory=<Ordner> -x <argv>`), x-terminal-emulator (`-e sh -c "cd … && exec …"`), xterm (gleich); keiner → „Kein Terminal gefunden (gnome-terminal, konsole, xfce4-terminal, x-terminal-emulator oder xterm).“. iTerm2 gilt als installiert, wenn in /Applications oder ~/Applications ein `iTerm*.app` mit CFBundleIdentifier com.googlecode.iterm2 liegt (kein Spotlight). Fundstelle: `core/platformpaths.py:33-88,139-160,184-236`.
- **K-91 App-Bundle-Erkennung (.app)** – Nur macOS: Ordner, dessen Name (Groß/Klein egal) auf „.app“ endet, ist eine App: wird als Datei angezeigt (nicht navigierbar), bleibt physisch Ordner. Symbol: Contents/Info.plist (max. 1 MiB, sonst ignoriert) → `CFBundleIconFile`, dann `CFBundleIconName`; nur reine Dateinamen (kein Pfad, nicht „.“/„..“); ohne Endung „.icns“ anhängen; Datei aus Contents/Resources (max. 8 MiB); Bilder über 4096 px verworfen; auf 64×64 (Seitenverhältnis, glatt) skaliert, als PNG-Bytes gespeichert (nur im Speicher, nicht im Cache). Jeder Fehler → kein Symbol, Navigation/Scan unbeeinflusst. Geladen im Scanner-Thread. Fundstelle: `core/appbundles.py:14-75`, `core/scanner.py:95-102,212,293`.
- **K-92 Laufwerks-Suchorte** – macOS `/Volumes`; Linux `/media/<USER>`, `/mnt`, `<XDG_RUNTIME_DIR oder /run/user/<uid>>/gvfs`. Fundstelle: `core/platformpaths.py:381-388`.
- **K-93 Standardorte** – „Persönlicher Ordner“ (Home), dann je erster vorhandener Unterordner: „Downloads“ (Downloads), „Dokumente“ (Dokumente, Documents), „Bilder“ (Bilder, Pictures), „Musik“ (Musik, Music), „Videos“ (Videos, Filme, Movies), „Schreibtisch“ (Schreibtisch, Desktop). Fundstelle: `core/platformpaths.py:433-449`.
- **K-94 Cloud-Ordner** – Kandidaten unter Home: „Sync (Syncthing)“ ~/Sync, „Dropbox“ ~/Dropbox, „Google Drive“ ~/GoogleDrive und ~/Google Drive, „OneDrive“ ~/OneDrive, „Nextcloud“ ~/Nextcloud, „pCloud“ ~/pCloudDrive; macOS zusätzlich jeder Unterordner von ~/Library/CloudStorage (sortiert), Beschriftung = Name mit erstem „-“ ersetzt durch „ · “ (z. B. „GoogleDrive · name@…“). Gleiches realpath-Ziel nur einmal; dabei gewinnt der Nicht-Symlink (kanonischer Pfad). Aufgenommen nur, wenn vorhanden (K-99). Fundstelle: `core/platformpaths.py:391-430`.
- **K-95 Bundle-Umgebung säubern** – Nur im gebündelten Programm: nach dem Qt-Start erst die Qt-Bibliothekspfade festschreiben, dann aus der eigenen Umgebung entfernen: alle `_PYI_*` und `_MEIPASS2`; bei QT_PLUGIN_PATH, QML2_IMPORT_PATH, QML_IMPORT_PATH, QT_QPA_PLATFORM_PLUGIN_PATH, QTWEBENGINEPROCESS_PATH, QTWEBENGINE_RESOURCES_PATH, QTWEBENGINE_LOCALES_PATH, LD_LIBRARY_PATH, LIBPATH, DYLD_LIBRARY_PATH nur die Teile, die ins Bundle zeigen (bei Bibliothekspfaden wird ein gesicherter `<NAME>_ORIG`-Wert zurückgeschrieben); leer → Variable löschen. Grund: gestartete Programme (Terminal, Editor) erbten sonst SimpliNCs Plugin-Pfade. Bundle-Wurzeln: _MEIPASS und, wenn dieser „Frameworks“ heißt, zusätzlich dessen Elternordner (Contents). Für PureBasic vermutlich entbehrlich. Fundstelle: `core/platformpaths.py:239-295`, `simplinc.py:34-38`.
- **K-96 Ressourcenpfad** – Gebündelt: _MEIPASS/<Teile>; sonst Projektordner/<Teile> (z. B. assets/simplinc.svg). Fundstelle: `core/platformpaths.py:298-304`.

### Einstellungen, Version, Start, Bau

- **K-113 Einstellungsdatei** – JSON `settings.json` im Konfigurationsordner (K-84). Laden: gespeicherte Werte über Standardwerte legen (nur wenn Objekt; Fehler/fehlend → Standardwerte). Speichern: sofort bei jedem `set` (außer ausdrücklich ohne Speichern), atomar über `settings.tmp` + Ersetzen, Einrückung 2, Umlaute unescaped. Lesen: zuerst vorübergehender Wert, dann gespeicherter, dann Standard. `set` entfernt einen vorübergehenden Wert. `set_transient` (für CLI-Flags) wird NIE gespeichert. Im Selbsttest wird gar nicht gespeichert. Fundstelle: `core/settings.py:74-118`.
- **K-114 Standardwerte (vollständig)** – left_path/right_path/middle_path: Home; active_side „left“; sort_left/sort_right/sort_middle [„name“, true]; show_action_bar true; panel_count 2; show_sidebar false; sidebar_width 190; sidebar_font_size 0; filter_reset_mode „folder“; filter_history []; auto_fit_panel_heights false; show_panel_footers true; sidebar_places_order []; free_space_location „title“; show_path_in_title false; show_hidden false; window_geometry „“; splitter_sizes []; splitter_sizes_landscape []; splitter_sizes_portrait []; splitter_sizes_3_portrait []; column_widths_left/right/middle []; column_widths_shared []; date_column_format_version 0; dir_column_format_version 0; auto_fit_portrait_width true; show_column_art/size/date true; show_column_headers true; highlight_folders true; bold_folder_names true; bold_file_names false; action_button_size „large“; theme „system“; font_family „“; font_size 0; comfortable_rows false; compact_rows false; show_path_headers true; gentle_operations false; drop_into_folders_between_panels false; error_logging false; editor_application „“; terminal_application „terminal“; agent_args_codex/claude/muse „“; bookmarks []; confirm_overwrite_default „ask“. Fundstelle: `core/settings.py:13-71`.
- **K-115 Version** – Eine zentrale Quelle „0.5.38“ (Fenstertitel, Protokoll, Bundle). Fundstelle: `core/version.py:3`.
- **K-116 Kommandozeile** – `--left <Pfad>` / `--right <Pfad>`: Startpfad des linken/rechten Panels nur für diesen Lauf (set_transient, ungeprüft). `--selftest <PNG>`: Einstellungen nicht speichern, kein Fehlerprotokoll, nach 4500 ms Fensterbild als PNG speichern, „Selftest-Screenshot: <Pfad>“ ausgeben, beenden. `--selftest-marks`: nach 2500 ms linkes Panel aktiv, Zeilen 1, 3, 4, 7 markieren, Cursor auf Zeile 2. `--selftest-copy <SRCDIR>`: nach 500 ms Kopierauftrag SRCDIR → Pfad rechtes Panel, Auftragsleiste aufklappen, Bild schon nach 1600 ms. Kein Flag für die mittlere Seite. Fundstelle: `simplinc.py:22-87`.
- **K-117 Programmstart** – Anwendungsname und Anzeigename „SimpliNC“, Desktop-Dateiname „simplinc“, Version; Fenstersymbol assets/simplinc.svg (falls vorhanden). Gebündelt: Bundle-Umgebung säubern (K-95). Migrationen finden nicht in simplinc.py statt (OFFEN: in ui/mainwindow.py, anderer Teil). Exit-Code = Qt-Ereignisschleife. Fundstelle: `simplinc.py:33-56,87`.
- **K-118 Einzelinstanz** – Kein Einzelinstanz-Mechanismus im Code (kein Lock, kein lokaler Server). Nur das macOS-Bundle setzt `LSMultipleInstancesProhibited` = true (wirkt nur beim Start über LaunchServices/Finder). Fundstelle: `SimpliNC.spec:65`.
- **K-119 Startskript (Entwicklung)** – Bash, strikt. Linux-Wayland-Sitzung mit DISPLAY und ohne eigene `QT_QPA_PLATFORM` → `QT_QPA_PLATFORM=xcb` (Qt-6.11.1-Fehler unter Zorin-Wayland). Ins Projektverzeichnis wechseln; fehlt `.venv/bin/python` → venv anlegen, requirements.txt (PySide6>=6.7, Send2Trash>=1.8) und auf macOS requirements-macos.txt (PySide6==6.11.2) installieren. macOS: Cocoa-Schutzbibliothek bauen, wenn fehlend oder Quelle neuer. Start `simplinc.py` mit allen Argumenten. Fundstelle: `start_simplinc.sh:1-32`.
- **K-120 Cocoa-Schutz (nur Qt-Fehlerumgehung)** – Native dylib (arm64, macOS ≥ 13) gegen Qt-Fehler QTBUG-149612 in der Barrierefreiheit von Tabellen; nur mit Qt 6.11.2 erlaubt (sonst Startfehler „Dieser Mac-Stand benötigt PySide6 6.11.2 (requirements-macos.txt).“), fehlend → „Mac-Kompatibilitätsmodul fehlt. Zuerst '.venv/bin/python tools/build_cocoa_guard.py' ausführen.“. Für einen PureBasic-Nachbau ohne Qt entbehrlich. Fundstelle: `tools/build_cocoa_guard.py`, `ui/cocoa_compat.py:12-37`.
- **K-121 macOS-Bundle bauen** – Nur auf Mac („Fehler: Das macOS-Bundle muss auf einem Mac gebaut werden.“), venv mit python3.13 (sonst python3), natives arm64-Python Pflicht („Fehler: Für den M4-Build wird ein natives arm64-Python benötigt.“); Abhängigkeiten inkl. PyInstaller 6.21.0; Cocoa-Schutz bauen; Icon aus assets/simplinc.svg → .build-assets/SimpliNC.icns; PyInstaller; Bundle-Prüfung; alle xattrs entfernen; Ad-hoc-Signatur (`codesign --force --deep --sign -`) und Prüfung; Ausgabe „Fertig: <Projekt>/dist/SimpliNC.app“. Fundstelle: `build_macos.sh:1-32`.
- **K-122 Bundle-Eigenschaften** – Name „SimpliNC.app“, ausführbare Datei „SimpliNC“, ohne Konsole, arm64, Bundle-ID „de.simplinc.app“, Icon SimpliNC.icns, Version = Versionsquelle; Info.plist: CFBundleDisplayName/CFBundleName „SimpliNC“, CFBundleShortVersionString und CFBundleVersion = Version, LSApplicationCategoryType „public.app-category.utilities“, LSMinimumSystemVersion „13.0“, LSMultipleInstancesProhibited true, NSAppleScriptEnabled false, NSAppleEventsUsageDescription „SimpliNC öffnet Terminal oder iTerm2 im Ordner des aktiven Dateifensters und startet dort den gewählten CLI-Agenten.“, NSHighResolutionCapable true, NSPrincipalClass „NSApplication“. Daten: Ordner assets; Binärdatei native/libsimplinc_cocoa_guard.dylib. Fundstelle: `SimpliNC.spec:1-73`.

### Plattform-Sonderfall

- **F-130 Cocoa-Schutz (nur macOS/Qt)** – Beim Erzeugen der ersten Dateiliste wird unter macOS (Plattform „cocoa“) einmalig eine native Hilfsbibliothek gegen einen Qt-Fehler (QTBUG-149612) geladen. Bedingungen und Fehlertexte: Qt-Version ≠ 6.11.2 → „Dieser Mac-Stand benötigt PySide6 6.11.2 (requirements-macos.txt).“; Bibliothek fehlt → „Mac-Kompatibilitätsmodul fehlt. Zuerst '.venv/bin/python tools/build_cocoa_guard.py' ausführen.“; Installation liefert Fehlercode ≠ 0 → „Mac-Kompatibilitätsprüfung fehlgeschlagen ({Code}).“. Für einen PureBasic-Nachbau ohne Qt entfällt dies (Qt-Workaround, keine Funktion für den Nutzer). Fundstelle: `ui/cocoa_compat.py:12`, `ui/panel.py:128`.


## 11. Abgleich mit der PureBasic-Fassung 0.3.0

Grundlage: Code in `~/Projects/PureBasic-Test` (Commit `f37d25e`, `#VERSION$ = "0.3.0"`) und `UEBERGABE.md` vom 20.12.2026. „vorhanden“ heißt: im PB-Code gefunden. Ob es von Hand erprobt ist, steht in UEBERGABE (dort „gebaut, nicht ausprobiert“: Ablegen bei Drag&Drop, Spalten- und Teilungsziehen, alle Dialoge von Hand, Einstellungsfenster, Stern- und Kontextmenü, Tastatur). Bewusste Abweichungen aus dem Interview (eigener Name, eigene Einstellungsdatei, zusätzliche Navigationstasten, Menüleiste) zählen als vorhanden.

Status: **vorhanden** · **teilweise** (was fehlt oder abweicht, steht dabei) · **fehlt** · **entfällt** (Qt-/PyInstaller-Interna, Migrationen alter Python-Einstellungen, im Original unbenutzter Code) · **offen** (im PB-Code nicht eindeutig belegt; vor dem Weiterbauen nachsehen). Aufwand: S = bis etwa ein halber Tag, M = ein bis zwei Tage, L = mehr. Die Schätzung ist grob.

### Zusammenfassung

- Funktionen insgesamt: **475** (F 84 · P 92 · M 36 · A 29 · H 27 · S 31 · E 31 · D 23 · K 122)
- vorhanden: **140** · teilweise: **158** · fehlt: **141** · entfällt: **20** · offen: **16**
- Von den 299 Lücken (teilweise + fehlt) haben Prio 1: 35, Prio 2: 109, Prio 3: 155.
- Ohne „entfällt“ (455 nachzubauende Funktionen): knapp ein Drittel vorhanden (140), gut ein Drittel teilweise (158), knapp ein Drittel fehlt (141); 16 sind im PB-Code nicht eindeutig belegt (offen).

### Die 15 wichtigsten Lücken (Mike bedient per Maus, markiert nur mit Umschalt + Maus)

1. **Konfliktdialog wie im Original** (D-06, K-33): Der Standardknopf ist im PB „Ersetzen“, im Original „Überspringen“. Ordner werden im PB ohne Frage zusammengeführt, das Original fragt mit „Zusammenführen“. Sicherheitsrelevant. Aufwand S.
2. **Verschieben über Laufwerksgrenzen** (K-31, K-17, H-12): Das Original kopiert nur und meldet „Anderes Laufwerk: kopiert statt verschoben.“, das PB löscht die Quelle. Mike muss entscheiden. Aufwand S.
3. **Erster Klick in die inaktive Seite** (P-54): laut UEBERGABE kaputt, der Klick aktiviert nur. Aufwand S.
4. **Ziehen auf einen Ordner oder „..“ im selben Fenster** = verschieben, mit ⌥ kopieren (P-86). Aufwand M.
5. **Ablegen auf eine Ordnerzeile zwischen den Fenstern samt federnden Ordnern** (1000 ms, Einstellung `drop_into_folders_between_panels`) (P-85, P-90, F-120). Aufwand M.
6. **.app-Pakete** (P-13, P-63, K-91, M-18): Doppelklick startet die App, Art „App“, Symbol aus dem Bundle, „Paketinhalt zeigen“. Im PB wird eine .app wie ein Ordner betreten. Aufwand M.
7. **Datei-Kontextmenü wie im Original** (M-23 mit M-04, M-06, M-07, M-09, M-10, M-14, M-17): Reihenfolge, Ausgrauen je nach Klickziel, „Nur „X“ …“ bei gemischter Auswahl, „{n} markierte Einträge …“, „Bearbeiten“, „Neue Datei …“/„Neuer Ordner …“, Löschen-Block. Aufwand M.
8. **„Verschieben nach“ / „Kopieren nach“** mit Unterordnern, „..“, anderen Fenstern, Lesezeichen und „Anderer Ordner …“ (M-11, M-24, M-25, A-08). Aufwand M.
9. **„Neuer Ordner mit Auswahl …“** (M-12, A-09, K-54). Aufwand S.
10. **Rückgängig der letzten Verschiebung** (M-13, A-10, A-11, K-41, K-50). Aufwand M.
11. **Automatisches Aktualisieren**: Ordner-Beobachter plus 2-s-Abgleich, im Hintergrund alle 10 s (P-71, F-41, H-01, H-04, K-83). Im PB wird nur beim Aktivieren des Fensters neu gelesen. Aufwand M.
12. **Ziel beim Packen und Auspacken** (A-17, A-18, K-62): Das Original nimmt den Ordner des anderen Fensters und packt direkt dort aus. Das PB nimmt den aktiven Ordner und legt beim Auspacken einen Unterordner an. Aufwand S.
13. **Fehler-Rückfrage während eines Auftrags** mit „Wiederholen“, „Überspringen“ und „Auftrag abbrechen“ (D-08, K-23, K-24). Das PB sammelt Fehler nur als „Probleme“. Aufwand M.
14. **Drag-Vorschau und Rückmeldung am Ziel** (P-81, P-88): bis zu fünf Namen und „… + n weitere“, Karte „Verschieben“/„Kopieren nach „X““, Rahmen um den Zielordner. Aufwand M.
15. **Laufwerke live erkennen und auswerfen** (F-42, H-06, S-17, S-14, S-15): USB-Sticks und DMGs erscheinen und verschwinden von selbst. Rechtsklick in der Seitenleiste bietet „Auswerfen“, „Aktualisieren“ und „Entfernen“. Aufwand M.

Danach folgen mit Prio 2 die Statuszeile für Meldungen (F-06), die Autobreite der Seitenleiste (F-111, S-21), Filterverlauf und Vorschlag (F-106, S-27 bis S-29), die Art-, Größen- und Datumsanzeige wie im Original (P-12, P-14, P-16), die Farbwerte und Farbschemata (D-21, D-22, E-05), der Einstellungsdialog mit Reitern (E-01) und Terminal mit Agenten (A-21). Die vollständige, sortierte Liste steht am Ende dieses Abschnitts.

### Abgleich 1. Hauptfenster & Layout

| ID | Funktion | Status | Fehlt / Abweichung | Aufwand | Prio |
|---|---|---|---|---|---|
| F-01 | Startreihenfolge (Konstruktor) | teilweise | Startablauf vorhanden; ohne mittleres Panel, Fehlerprotokoll, Spalten-Migrationen | M | 3 |
| F-02 | Grundaufbau des Fensterinhalts | teilweise | nur 2 Panels, eigene Ränder/Hüllen, kein Seitenleisten-Splitter | M | 3 |
| F-03 | Seitenleisten-Splitter | fehlt | Seitenleistenbreite fest, kein Griff (Python: Griff 6 px, springt auf Autobreite zurück) | S | 3 |
| F-04 | Signalverdrahtung Seitenleiste → Fenster | teilweise | Klick → aktive Seite und Drop → Favorit vorhanden; Umsortieren, Auswerfen, Filterverlauf fehlen | M | 2 |
| F-05 | Signalverdrahtung je Panel | teilweise | ohne Drop-in-Ordner und Filter-Merken | S | 3 |
| F-06 | Statuszeile nur bei Meldung | fehlt | PB hat keine Statuszeile; alle Statusmeldungen von Python (Pfad kopiert, Lesezeichen gesetzt, Auswerfen …) fehlen | M | 2 |
| F-07 | Fenstergeometrie laden/speichern | teilweise | x/y/B/H nur im Normalzustand; Startgröße 1100×700 statt 1280×760 | S | 3 |
| F-08 | Fensterereignisse, die das Layout anstoßen | teilweise | Anordnung bei Größenänderung ja; Entprellung/Bildschirmwechsel fehlen | S | 3 |
| F-09 | Keine Menüleiste, keine Tastenkürzel in diesem Bereich | vorhanden | PB bewusst erweitert: Menüleiste „Ablage“ und Pfeil/Enter/Backspace/Tab (Interview-Entscheidung 2) | – | – |
| F-10 | Wirksame Panelzahl (effective_panel_count) | fehlt | nur 2 Panels; 1 und 3 Fenster fehlen | L | 3 |
| F-11 | Sichtbare Panels (visible_panels) | fehlt | siehe F-10 | L | 3 |
| F-12 | Splitter neu aufbauen (_rebuild_split) | teilweise | Mittelleiste fest zwischen den Seiten; Ein/Aus und 1/3 Panels fehlen | M | 3 |
| F-13 | Ein-Fenster-Modus: nächstes Panel (_cycle_single_panel) | fehlt | siehe F-10 | S | 3 |
| F-20 | Grenzwerte für die Anordnung (_layout_width_thresholds) | teilweise | gleiche Formel, PB rechnet aber die Seitenleistenbreite in die Grenze ein (Python nicht) | S | 3 |
| F-21 | Anordnung bestimmen (_sync_panel_layout) | vorhanden | Hysterese, Automatik-Schalter, manuelle Sitzungswahl | – | – |
| F-22 | Anordnung anwenden (_apply_panel_orientation) | teilweise | quer/hoch vorhanden; Mittelleiste 46 px statt 50/46, Fenster-Mindestbreite 560 statt 320 | M | 2 |
| F-23 | Bildschirmwechsel | fehlt | kein Bildschirmwechsel-Ereignis | S | 3 |
| F-27 | Layout-Knopf umschalten (_toggle_panel_layout) | vorhanden | Knopf ↕/↔, nur für die Sitzung | – | – |
| F-28 | Layout-Knopf Beschriftung (_update_layout_button) | teilweise | Tooltip „Dateiseiten untereinander/nebeneinander anzeigen“ statt „Untereinander/Nebeneinander anzeigen“, Zeichen statt SVG | S | 3 |
| F-50 | Schlüssel je Anordnung | teilweise | Teilung als Anteil 0,15–0,85 (quer/hoch getrennt) statt Pixelgrößen; kein 3er-Wert | S | 3 |
| F-51 | Gültigkeitsprüfung | teilweise | Bereichsprüfung statt „Ganzzahlen > 0“ | S | 3 |
| F-52 | Gespeicherte Größen holen (_saved_panel_sizes) | teilweise | siehe F-50 | S | 3 |
| F-53 | Aktuelle Größen speichern (_save_current_splitter_sizes) | teilweise | gespeichert beim Loslassen, nicht vor Anordnungswechsel | S | 3 |
| F-54 | Panelgrößen ohne Mittelleiste (_panel_wrap_sizes) | entfällt | Hilfsfunktion, in PB durch Teilungsanteil ersetzt | – | – |
| F-24 | Höhen-Anpassung planen | fehlt | Entwickler-Option „Fensterhöhen dynamisch“ fehlt | M | 3 |
| F-25 | Höhen nach Inhalt (_fit_panel_heights) | fehlt | siehe F-24 | M | 3 |
| F-29 | Verteilungsrechnung (fit_panel_heights / scale_sizes) | fehlt | siehe F-24 | S | 3 |
| F-26 | Aktions-Abstand und Mindestbreite (_fit_action_spacing) | teilweise | feste Abstände (6/14 px); kein Zusammenschieben auf 0–5 px, Mindestbreite fest 560 | S | 3 |
| F-30a | Mittelleiste Aufbau und Reihenfolge | teilweise | Reihenfolge stimmt; Trennlinien fehlen, Gruppenabstände statt Dehnung, Ein/Aus fehlt | S | 2 |
| F-30b | Hauptknöpfe Kopieren/Verschieben/Papierkorb | teilweise | Unicode-Zeichen statt SVG-Symbole, 38×34 statt 42×40, Klein/Groß fehlt | M | 2 |
| F-31 | Hilfsknöpfe der Mittelleiste | teilweise | alle Knöpfe da; Zeichen statt SVG; Stopp bricht alle Auftragsarten ab | S | 2 |
| F-61 | Lagewort eines Panels (_panel_position_adjective) | teilweise | Lagewort nur im Sternmenü-Eintrag | S | 3 |
| F-62 | Beschriftung der Hauptknöpfe (_update_primary_action_labels) | teilweise | Papierkorb-Tooltip „In den Papierkorb“ statt „Papierkorb · Auswahl des aktiven Panels · ohne Rückfrage · nur Mausbedienung“ | S | 3 |
| F-64 | Tooltip Lesezeichen-Knopf (_update_places_button) | teilweise | Tooltip ohne „· aktive Dateiseite {Lage}“ | S | 3 |
| F-32 | Funktionsleiste Inhalt | teilweise | Texte gleich, Tooltips abweichend (z. B. „Im Texteditor öffnen (ohne Datei: neuer Text)“ statt „Editieren · nur Mausbedienung“) | S | 3 |
| F-33 | Umbruch-Regel der Funktionsleiste (ButtonBar.reflow) | teilweise | PB: starr 3+3, wenn Knopf < 118 px; Python: Fließumbruch nach Textbreite mit Restverteilung | S | 3 |
| F-60 | Titel, Stopp-Knopf, Aufträge-Knopf (_update_task_status) | teilweise | Fortschritt im Titel ja; Titel zeigt immer den Pfad (Python nur mit `show_path_in_title`), Frei-Anzeige im Titel fehlt, Aufträge-Knopf ohne Zustandsfarbe busy/attention | M | 2 |
| F-66 | Kurzfassung der Aufträge (task_summary) | teilweise | Art, %, Restzeit, Anzahl vorhanden; Texte abweichend („noch x s“ statt „noch ca. …“); „Rückfrage“, „⚠ n Aufträge mit Problemen“ fehlen | S | 2 |
| F-67 | Frei-Anzeige im Titel (_title_free_space) | fehlt | Frei-Anzeige im Titel (bei ausgeblendeten Fußzeilen) fehlt | S | 3 |
| F-68 | Prozent und Fortschrittsbalken | teilweise | Prozent ja, kein Fortschrittsbalken | S | 3 |
| F-69 | Restzeit und Geschwindigkeit | teilweise | Restzeit ja, Tempo fehlt | S | 3 |
| F-80 | Panel aktivieren (_set_active) | teilweise | Korb der verlassenen Seite wird geleert; Ausnahme für Auftragsmarken und Filter-Modus „leave“ fehlen | S | 2 |
| F-81 | Von Aufträgen beanspruchte Markierungen (_task_claimed_marks) | fehlt | PB leert den Korb schon beim Auftragsstart | S | 3 |
| F-82 | Zielpanel (_other) | vorhanden | andere Seite als Ziel | – | – |
| F-84 | Panelzustand geändert (_panel_state_changed) | vorhanden | Pfade und Sortierung gespeichert | – | – |
| P-01 | Panel-Gesamtaufbau | vorhanden | Kopf, Liste, Fuß | – | – |
| P-02 | Pfadkopf-Layout | teilweise | Maße abweichend (selbst gezeichnet) | S | 3 |
| P-03 | Pfadanzeige-Format | teilweise | „~“ ja, aber „/“ statt „  ›  “-Trenner | S | 2 |
| P-04 | Pfad-Kürzung | offen | Kürzungsart im PB nicht belegt (Python: Mitte) | S | 3 |
| P-05 | Klick auf den Pfadkopf | vorhanden | kein Klick in beiden Fassungen | – | – |
| P-06 | Pfadkopf-Farben | teilweise | Rahmen doppelte 1-px-Linie statt 2 px mit Radius 4 | S | 3 |
| P-07 | Fußzeilen-Layout | teilweise | Frei-Text und Balken 70×10 in der Fußzeile fehlen | S | 2 |
| P-08 | Info-Etiketten (Zähler/Frei) ohne Mindestbreite | offen | Kürzung „…“ am Ende im PB nicht belegt | S | 3 |
| P-73 | Zähler-Text | teilweise | Text abweichend („n Ordner, m Datei(en)“); Größensumme der Markierung fehlt | S | 2 |
| P-74 | Frei-Anzeige | teilweise | Frei-Anzeige nur in der Seitenleiste | S | 2 |

### Abgleich 2. Dateiliste / Panel

| ID | Funktion | Status | Fehlt / Abweichung | Aufwand | Prio |
|---|---|---|---|---|---|
| F-90 | Spaltenbreite geändert (_column_widths_changed) | vorhanden | Breiten beim Loslassen gespeichert | – | – |
| F-91 | Zusatzspalten teilen (_share_column_widths) | vorhanden | Art/Größe/Datum gemeinsam, Name = Rest | – | – |
| F-92 | Spaltenbreiten speichern (_save_column_widths) | vorhanden | – | – | – |
| F-93 | Migration Datumsspalte lang → kurz | entfällt | nur für alte Python-Einstellungen nötig | – | – |
| F-95 | Migration Art-Spalte | entfällt | nur für alte Python-Einstellungen nötig | – | – |
| F-94 | Spaltenbreiten wiederherstellen (_restore_column_widths) | vorhanden | – | – | – |
| F-98 | Sortierung lesen (_sort_of) | vorhanden | – | – | – |
| F-99 | Sortierung anwenden (_apply_sort_settings) | vorhanden | – | – | – |
| F-100 | Startpfad prüfen (_valid_path) | vorhanden | kein synchroner Existenztest, Fehlerzeile bei unerreichbarem Ordner | – | – |
| F-120 | Drop in Ordner zwischen Panels (_apply_drop_settings) | fehlt | Einstellung „zwischen Fenstern auch auf Ordner ablegen“ fehlt | M | 1 |
| F-121 | Erlaubte Drop-Quellen (_update_drop_peers) | vorhanden | 2 Panels nehmen gegenseitig an | – | – |
| P-09 | Spalten und Köpfe | teilweise | `show_column_headers` (Spaltenköpfe aus) fehlt | S | 2 |
| P-10 | Spaltenkopf-Aussehen | teilweise | eigene Optik | S | 3 |
| P-11 | Spalte Name (Anzeige) | vorhanden | „✓“ vorn | – | – |
| P-12 | Spalte Art (Anzeige) | teilweise | PB Endung in Großbuchstaben, ohne Endung leer, kein „App“; Python Kleinbuchstaben, „Datei“, „App“ | S | 2 |
| P-13 | App-Erkennung | fehlt | .app wird als Ordner betreten statt als App gestartet | M | 1 |
| P-14 | Spalte Größe (Anzeige) | teilweise | Ordner leer statt „?“, App „—“ fehlt | S | 2 |
| P-15 | Größenformat | vorhanden | – | – | – |
| P-16 | Spalte Datum (Anzeige) und Datumsformat | teilweise | PB Änderungsdatum; Python Erstellungsdatum (btime), sonst mtime | S | 2 |
| P-17 | Spaltensichtbarkeit | vorhanden | – | – | – |
| P-18 | Ordnersymbol bei ausgeblendeter Art-Spalte | fehlt | kräftiges Ordnersymbol bei ausgeblendeter Art fehlt | S | 3 |
| P-19 | Standardbreiten und Grenzen | teilweise | Mindestbreite 36 statt 56 px | S | 3 |
| P-20 | Ziehgriff an Spaltengrenzen | teilweise | Trefferzone 5 statt 6 px; Grenze Name/Art ändert nur Art | S | 3 |
| P-21 | Paarweises Ziehen (Formel) | teilweise | ungeprüft; Name/Art abweichend | S | 2 |
| P-22 | Zieh-Ereignisse über den Viewport | entfällt | Linux/xcb-Eigenheit | – | – |
| P-23 | Breiten-Signal | vorhanden | – | – | – |
| P-24 | Fenster-Resize: Name nimmt den Rest | vorhanden | – | – | – |
| P-25 | Schrumpf-Automatik (Formel) | fehlt | keine Schrumpf-Automatik bis 44 px | M | 2 |
| P-26 | Ende der Automatik | fehlt | siehe P-25 | S | 3 |
| P-27 | Breiten wiederherstellen | vorhanden | – | – | – |
| P-28 | Zu speichernde Breiten | vorhanden | – | – | – |
| P-29 | Gemeinsame vs. seitenbezogene Breiten (Hauptfenster) | vorhanden | – | – | – |
| P-30 | Sortierschlüssel Name | teilweise | PB natürliche Zahlenfolge, Python Locale-Collation ohne natürliche Zahlen (Entscheidung offen) | S | 2 |
| P-31 | Sortierspalten | teilweise | Art-Gruppe „app“ fehlt; Datum nach btime | S | 3 |
| P-32 | Ordner immer zuerst | vorhanden | – | – | – |
| P-33 | „..“-Zeile | vorhanden | – | – | – |
| P-34 | Klick auf Spaltenkopf | vorhanden | – | – | – |
| P-35 | Sortierung anwenden | offen | ob der Cursor beim Umsortieren auf demselben Eintrag bleibt, im PB nicht belegt | S | 3 |
| P-36 | Sortierpfeil und Speicherung | vorhanden | – | – | – |
| P-37 | Textfarben je Zeile | teilweise | Symlinks in Akzentfarbe fehlen | S | 3 |
| P-38 | Hintergründe | teilweise | keine abwechselnden Zeilenfarben, kein Raster | S | 3 |
| P-39 | Markierte Zeile unter dem Cursor | vorhanden | – | – | – |
| P-40 | Zeilentrenner | vorhanden | – | – | – |
| P-41 | Fettschrift | teilweise | Ordner immer fett; Optionen fehlen | S | 3 |
| P-42 | Symbole (Spalte Name) | teilweise | selbst gezeichnet; App-Symbole aus dem Bundle fehlen | M | 2 |
| P-43 | Zeilenhöhe | teilweise | Bequem ja; Kompakt fehlt; Formel +6 statt +7, Minimum 26 fehlt | S | 2 |
| P-44 | Hover-Effekt | vorhanden | kein Zeilen-Hover in beiden | – | – |
| P-45 | Tooltip für lange Namen | fehlt | kein Tooltip für abgeschnittene Namen | S | 2 |
| P-46 | Cursor vs. Markierung | vorhanden | – | – | – |
| P-47 | Markieren mit Umschalt + linker Maus | vorhanden | – | – | – |
| P-48 | Auto-Scroll beim Markierziehen | fehlt | kein Auto-Scroll beim Umschalt-Ziehen am Rand | S | 2 |
| P-49 | Abbruch des Markierziehens | offen | im PB nicht belegt | S | 3 |
| P-50 | Leertaste und Einfg markieren NICHT | vorhanden | – | – | – |
| P-51 | Markierung und Modell | vorhanden | – | – | – |
| P-52 | Cursor wiederherstellen | vorhanden | Rückkehr-Cursor auf verlassenen Ordner | – | – |
| P-53 | Aktiv/Inaktiv | teilweise | inaktive Seite zeigt Umriss-Cursor (Python: keinen) | S | 3 |
| P-54 | Aktivierung | teilweise | laut UEBERGABE kaputt: „erster Klick in das inaktive Fenster aktiviert nur“ | S | 1 |
| P-55 | Klick (ohne Modifier) | vorhanden | – | – | – |
| P-56 | Rechtsklick / Kontextmenü | vorhanden | – | – | – |
| P-57 | Aktionsumfang (Auswahl für Befehle) | teilweise | PB fragt bei unsichtbaren Korbeinträgen nach („Auch nicht sichtbare Einträge?“), Python nicht | S | 3 |
| P-58 | Marken-Pflege von außen | teilweise | Umbenennen zieht Marke mit; Entmarkieren erst nach Auftragsende fehlt | S | 3 |
| P-59 | Anfang/Ende springen | vorhanden | – | – | – |
| P-60 | Tasten im Panel | vorhanden | PB zusätzlich Pfeile, Bild, Pos1/Ende, Tab | – | – |
| P-61 | Doppelklick | vorhanden | – | – | – |
| P-62 | Filter-Hinweis im Panel | teilweise | Filter steht im Pfadkopf, nicht als klickbarer Hinweis „Filter „x“ · n von m  ✕“ | S | 2 |
| P-63 | Eintrag öffnen | teilweise | .app wird betreten statt gestartet (P-13) | S | 1 |
| P-64 | Übergeordneter Ordner | vorhanden | – | – | – |
| P-65 | Verlauf zurück/vor | vorhanden | kein Verlauf in beiden | – | – |
| P-66 | Ordner wechseln (set_path) | vorhanden | – | – | – |
| P-67 | Scan-Ergebnis verarbeiten | vorhanden | – | – | – |
| P-68 | Hintergrund-Scanner | vorhanden | – | – | – |
| P-69 | Neuladen (refresh) | vorhanden | – | – | – |
| P-70 | Fehler beim Lesen eines Ordners | teilweise | eigene Fehlertexte statt „Fehler: {Systemtext}“ | S | 3 |
| P-71 | Ordner beobachten und Poller | fehlt | kein Ordner-Beobachter | M | 1 |
| P-72 | Verschwundener Ordner | fehlt | verschwundener Ordner → Elternordner fehlt | S | 2 |
| P-75 | Filter-Muster | vorhanden | Teilwort oder * ?; Zeichenklasse […] nicht belegt | – | – |
| P-76 | Filter setzen | teilweise | PB behält ausgeblendete Marken (Python entfernt sie) | S | 3 |
| P-77 | Filter zurücksetzen | teilweise | Ordnerwechsel ja; Modus „leave“ und Klick-Hinweis fehlen | S | 2 |
| P-78 | Zieh-Start | vorhanden | – | – | – |
| P-79 | Was gezogen wird | vorhanden | – | – | – |
| P-80 | Zieh-Daten | offen | Klartextpfade für Terminals im PB nicht belegt | S | 3 |
| P-81 | Zieh-Vorschau (Karte) | fehlt | kein Drag-Vorschaubild (UEBERGABE) | M | 2 |
| P-82 | Transport nur als Kopie | vorhanden | – | – | – |
| P-83 | Grundbedingungen für ein Ablegen | vorhanden | ungeprüft | – | – |
| P-84 | Kopieren vs. Verschieben (intern) | vorhanden | ungeprüft | – | – |
| P-85 | Drop zwischen Panels | teilweise | Ziel immer Ordner der Seite; Ablegen auf Ordnerzeile fehlt | M | 1 |
| P-86 | Drop im selben Panel | fehlt | Ziehen auf Ordner/„..“ im selben Fenster fehlt | M | 1 |
| P-87 | Drop von außen (Finder, andere Programme) | vorhanden | ungeprüft | – | – |
| P-88 | Zieh-Rückmeldung | fehlt | Karte „Verschieben/Kopieren nach …“ und Zielrahmen fehlen | S | 2 |
| P-89 | Drop ausführen | vorhanden | – | – | – |
| P-90 | Federnde Ordner | fehlt | federnde Ordner (1000 ms) fehlen | M | 1 |
| P-91 | Signal-Übersicht | entfällt | Qt-Signale | – | – |
| P-92 | Herunterfahren | vorhanden | – | – | – |

### Abgleich 3. Kontextmenüs

| ID | Funktion | Status | Fehlt / Abweichung | Aufwand | Prio |
|---|---|---|---|---|---|
| M-01 | Kontextmenü auslösen | vorhanden | – | – | – |
| M-02 | Menü-Anzeige (_popup) | entfällt | Qt-Menüverwaltung | – | – |
| M-03 | Menüeintrag anlegen (_menu_action) | entfällt | – | – | – |
| M-04 | Grundwerte beim Menübau | fehlt | Unterscheidung angeklickt/markiert („mixed“) fehlt | S | 2 |
| M-05 | „Öffnen“ | vorhanden | – | – | – |
| M-06 | „Anzeigen / Eigenschaften“ | teilweise | heißt „Info …“ statt „Anzeigen / Eigenschaften“ | S | 2 |
| M-07 | „Bearbeiten“ | fehlt | „Bearbeiten“ fehlt | S | 2 |
| M-08 | „Umbenennen …“ | vorhanden | – | – | – |
| M-09 | Trennlinie, dann „Nur …“-Transfer (nur bei `mixed`) | fehlt | „Nur „X“ kopieren/verschieben“ fehlt | S | 2 |
| M-10 | Kopieren / Verschieben | teilweise | „Kopieren → andere Seite“ statt „Kopieren“ bzw. „{n} markierte Einträge kopieren“ | S | 2 |
| M-11 | Untermenüs „Verschieben nach“ und „Kopieren nach“ | fehlt | „Verschieben nach“/„Kopieren nach“ fehlen | M | 1 |
| M-12 | „Neuer Ordner mit Auswahl …“ | fehlt | „Neuer Ordner mit Auswahl …“ fehlt | S | 1 |
| M-13 | Rückgängig-Eintrag | fehlt | Rückgängig-Eintrag fehlt | S | 1 |
| M-14 | Löschen-Block | teilweise | „In den Papierkorb“ am Ende statt Block „Löschen“; „Nur X löschen“ fehlt | S | 2 |
| M-15 | „Pfad kopieren“ | vorhanden | Statusmeldung fehlt (F-06) | – | – |
| M-16 | „Terminal mit {Agent} öffnen“ | fehlt | nur „Terminal hier öffnen“ (Terminal.app) | M | 2 |
| M-17 | „Neue Datei …“ und „Neuer Ordner …“ | fehlt | „Neue Datei …“/„Neuer Ordner …“ nur als Knöpfe | S | 2 |
| M-18 | „Paketinhalt zeigen“ | fehlt | „Paketinhalt zeigen“ fehlt | S | 2 |
| M-19 | „Symbolischen Link erstellen …“ | fehlt | Symlink fehlt | S | 3 |
| M-20 | „Nächstes Panel anzeigen“ | fehlt | setzt 1-Fenster-Modus voraus | S | 3 |
| M-21 | Ersatzeinträge ohne Mittelsteg | fehlt | setzt abschaltbaren Mittelsteg voraus | S | 3 |
| M-22 | Untermenü „Sortieren nach“ | fehlt | „Sortieren nach“ fehlt | S | 3 |
| M-23 | Übersicht: Menü je Situation | teilweise | PB-Menü anders aufgebaut (Öffnen, Im Finder zeigen, Pfad kopieren, Info, Terminal, Kopieren/Verschieben → andere Seite, Packen, Auspacken, Umbenennen, Alles markieren, Markierung aufheben, Aktualisieren, Ordner als Favorit, Papierkorb), nichts bedingt/ausgegraut, doppelte Trennlinie | M | 1 |
| M-24 | Ziel-Untermenü füllen (_fill_target_menu) | fehlt | siehe M-11 | M | 1 |
| M-25 | „Anderer Ordner …“ (_pick_target) | fehlt | „Anderer Ordner …“ fehlt | S | 2 |
| M-26 | Kopieren/Verschieben aus dem Kontextmenü (_transfer_via_menu) | fehlt | Fensterwahl nur bei 3 Panels nötig | S | 3 |
| M-27 | Orte-Knopf: Tooltip und Lage (_update_places_button) | teilweise | siehe F-64 | S | 3 |
| M-28 | Orte-Menü öffnen (_open_places) | teilweise | Sternmenü statisch, ohne Hintergrund-Ermittlung | S | 2 |
| M-29 | Orte-Menü aufbauen (_show_places_menu) | teilweise | PB: nur Favoriten + eigene Texte; Python: alle Orte/Cloud/Laufwerke/Favoriten, „★ Lesezeichen entfernen“, „★ Aktuellen Ordner als Lesezeichen speichern“, „Versteckte Dateien anzeigen“, „Aktualisieren“ | M | 2 |
| M-30 | Position des Orte-Menüs (_places_menu_position) | offen | Menüposition im PB nicht belegt | S | 3 |
| M-31 | Laufwerk auswerfen (_eject_place, _eject_finished) | fehlt | Auswerfen fehlt | M | 2 |
| M-32 | Lesezeichen setzen (_add_bookmark) | teilweise | vorhanden; Statusmeldung fehlt | S | 3 |
| M-33 | Lesezeichen entfernen nach Index (_remove_bookmark) | vorhanden | – | – | – |
| M-34 | Lesezeichen per Ablegen auf die Seitenleiste (_add_bookmark_path) | teilweise | Doppelprüfung fehlt | S | 3 |
| M-35 | Lesezeichen entfernen per Pfad (_remove_bookmark_path) | fehlt | Entfernen per Seitenleisten-Kontextmenü fehlt | S | 2 |
| M-36 | Lesezeichen umordnen (_reorder_bookmarks) | fehlt | Umordnen fehlt | S | 3 |
| S-18 | Favoriten-Stern und Ersatz bei ausgeblendetem Mittelsteg | vorhanden | Stern im Mittelsteg | – | – |
| S-19 | Stern-Menü (Orte-Menü) | teilweise | siehe M-29 | M | 2 |

### Abgleich 4. Seitenleiste

| ID | Funktion | Status | Fehlt / Abweichung | Aufwand | Prio |
|---|---|---|---|---|---|
| F-101 | Versteckte Dateien (_set_hidden) | vorhanden | Sternmenü und Einstellungen | – | – |
| F-102 | Seitenleiste ein/aus (_set_sidebar_visible) | vorhanden | – | – | – |
| F-110 | Leistenbreite anstoßen (_apply_sidebar_width) | fehlt | siehe F-111 | S | 2 |
| F-111 | Leistenbreite an Inhalt (_fit_sidebar_width) | fehlt | keine Autobreite (Python 100–420 px nach längstem Eintrag) | M | 2 |
| F-113 | Seitenleiste verschoben (_sidebar_moved) | fehlt | siehe F-03 | S | 3 |
| F-105 | Filter-Rücksetz-Modus (_filter_reset_mode) | fehlt | nur Verhalten „folder“ | S | 3 |
| F-106 | Filter merken (_remember_filter) | fehlt | kein Filterverlauf (20 Einträge) | S | 2 |
| F-107 | Panelfilter geändert (_panel_filter_changed) | vorhanden | Filterfeld folgt der aktiven Seite | – | – |
| F-108 | Mit Return in die gefilterte Liste (_focus_filtered_list) | fehlt | Return im Filterfeld springt nicht in die Liste | S | 2 |
| F-48 | Rückkehr in die App | teilweise | Neulesen bei App-Aktivierung ja (Python: sofortiger Abgleich); Filter-Modus „leave“ fehlt | S | 3 |
| S-01 | Zweck und Grundverhalten | vorhanden | – | – | – |
| S-02 | Aufbau des Widgets | vorhanden | Liste, Filterfeld, Frei-Anzeige | – | – |
| S-03 | Gruppen und Reihenfolge | teilweise | Gruppe „Netzwerk“ fehlt; Cloud bei Orte | S | 3 |
| S-04 | Eintragsbeschriftung und Tooltip | teilweise | Präfixe ⛁/★ statt U+26C3/U+2605/U+2601; Tooltip mit Pfad fehlt | S | 3 |
| S-05 | Quellen der Einträge (collect_places) | teilweise | Cloud nur Sync/iCloud/Dropbox (Python auch Google Drive, OneDrive, Nextcloud, pCloud, alle ~/Library/CloudStorage); Reihenfolge abweichend | S | 2 |
| S-06 | Schutz vor hängenden Laufwerken (Quellen) | fehlt | kein Zeitlimit gegen hängende Laufwerke | S | 2 |
| S-07 | Einlesen im Hintergrund (refresh) | fehlt | Orte nicht im Hintergrund eingelesen | S | 2 |
| S-08 | Reihenfolge der Gruppe „Orte“ (sidebar_places_order) | fehlt | Orte-Reihenfolge per Ziehen fehlt | S | 3 |
| S-09 | Neu füllen der Liste | vorhanden | – | – | – |
| S-10 | Klick | vorhanden | – | – | – |
| S-11 | Hervorhebung des aktiven Ortes | vorhanden | – | – | – |
| S-12 | Umsortieren per Ziehen | fehlt | Umsortieren fehlt | M | 3 |
| S-13 | Favorit per Drop anlegen | teilweise | Doppelprüfung fehlt | S | 3 |
| S-14 | Kontextmenü der Leiste | fehlt | Seitenleisten-Kontextmenü (Auswerfen, Aktualisieren, Entfernen) fehlt | S | 2 |
| S-15 | Auswerfen (Ablauf) | fehlt | Auswerfen fehlt | M | 2 |
| S-16 | Auswurf-Art eines Laufwerks | fehlt | siehe S-15 | S | 2 |
| S-17 | Laufwerke automatisch erkennen | fehlt | siehe F-42 | S | 2 |
| S-20 | Breitengrenzen | fehlt | siehe F-111 | S | 2 |
| S-21 | Autobreite (Formel) | fehlt | siehe F-111 | M | 2 |
| S-22 | Einfluss auf Mindestbreite des Hauptfensters | teilweise | PB nutzt volle Leistenbreite | S | 3 |
| S-23 | Schriftgröße der Leiste | fehlt | eigene Leisten-Schriftgröße fehlt | S | 3 |
| S-24 | Frei-Anzeige in der Leiste | teilweise | PB immer in der Leiste „Frei x / y“; Python nur bei ausgeblendeten Fußzeilen und Einstellung „Seitenleiste“, Text „Frei x/y“ | S | 3 |
| S-25 | Leiste ausblenden leert Filter | teilweise | Filterfeld verschwindet mit; Leeren der Filter nicht gefunden | S | 3 |
| S-26 | Filterfeld | teilweise | Platzhalter ja; Löschknopf und Tooltip fehlen | S | 3 |
| S-27 | Tasten im Filterfeld | fehlt | Esc/Return/→ im Filterfeld fehlen | S | 2 |
| S-28 | Vorschlag (Autovervollständigen-Regel) | fehlt | grauer Vorschlag fehlt | S | 2 |
| S-29 | Filterverlauf | fehlt | siehe F-106 | S | 2 |
| S-30 | Filterfeld nachführen | vorhanden | – | – | – |
| S-31 | Rücksetz-Modus | fehlt | siehe F-105 | S | 3 |

### Abgleich 5. Dateiaktionen

| ID | Funktion | Status | Fehlt / Abweichung | Aufwand | Prio |
|---|---|---|---|---|---|
| A-01 | Aktionsverteiler (_dispatch) | vorhanden | – | – | – |
| A-02 | Info | teilweise | Cursorzeile statt erste Markierung; siehe D-11 | S | 2 |
| A-03 | Editor (_edit_path) | teilweise | ohne Datei legt PB „Neuer Text.txt“ wirklich an (Python: ungespeicherter neuer Text); Editor-Wahl fehlt | S | 2 |
| A-04 | Kopieren/Verschieben per Knopf | vorhanden | – | – | – |
| A-05 | Übertragung einreihen (_queue_transfer) | vorhanden | – | – | – |
| A-06 | Abgelegtes einreihen (_queue_dropped) | vorhanden | ungeprüft | – | – |
| A-07 | Schutz „nie in sich selbst“ (_inside_any) | vorhanden | – | – | – |
| A-08 | Übertragen in beliebigen Ordner (_queue_transfer_to) | fehlt | Übertragen in beliebigen Ordner fehlt | S | 1 |
| A-09 | Neuer Ordner mit Auswahl (_new_folder_with_selection) | fehlt | siehe M-12 | S | 1 |
| A-10 | Letztes Verschieben rückgängig (_undo_last_move) | fehlt | Rückgängig fehlt | M | 1 |
| A-11 | Merken der letzten Verschiebung | fehlt | siehe A-10 | S | 1 |
| A-12 | In den Papierkorb (_queue_trash, _trash_from_context) | vorhanden | – | – | – |
| A-13 | Auftrag annehmen (_add_task) | teilweise | Korb wird beim Start statt nach Auftragsende geleert | S | 3 |
| A-14 | Neue Datei / Neuer Ordner (_create_entry) | teilweise | Vorgaben „Neuer Ordner“/„Neue Datei.txt“ (Python leer), Titel mit Aktion statt „SimpliNC“ | S | 3 |
| A-15 | Umbenennen (_rename) | vorhanden | ungeprüft; PB kann Groß/Klein über Zwischennamen | – | – |
| A-16 | Symbolischen Link (_make_link) | fehlt | Symlink fehlt | S | 3 |
| A-17 | Packen (_pack) | teilweise | Ziel = aktiver Ordner statt Ordner der anderen Seite; „Stärker“ statt „Klein“ | S | 1 |
| A-18 | Auspacken (_unpack) | teilweise | Ziel = neuer Unterordner im aktiven Ordner statt direkt in den Ordner der anderen Seite | S | 1 |
| A-19 | Öffnen (_open_path, _open_context_entry) | vorhanden | außer .app (P-13) | – | – |
| A-20 | Eigenschaften (_show_info) | teilweise | siehe D-11 | M | 2 |
| A-21 | Terminal mit Agent öffnen (_open_agent_terminal) | fehlt | Terminal mit Codex/Claude/Muse fehlt | M | 2 |
| A-22 | Befehlsaufbau Terminal + Agent | fehlt | siehe A-21 | S | 2 |
| A-23 | Terminal starten (_start_terminal) | fehlt | siehe A-21 (Terminal/iTerm2-Tab) | S | 2 |
| A-24 | Agentenliste | fehlt | siehe A-21 | S | 2 |
| A-25 | Ort aktivieren (_activate_place) | teilweise | Netzwerk-URI-Orte fehlen | S | 3 |
| A-26 | Netzwerkverbindung fertig (_network_finished) | fehlt | nur Linux (gio) | S | 3 |
| A-27 | Konflikt-Warteschlange (_queue_conflict, _next_conflict) | teilweise | PB-Konfliktdialog modal (Python nicht modal) | S | 3 |
| A-28 | Konflikt beantwortet (_conflict_answered) | vorhanden | – | – | – |
| A-29 | Pfad in Zwischenablage (_copy_path_to_clipboard) | teilweise | Statusmeldung „Pfad kopiert: …“ fehlt | S | 3 |
| D-01 | Namensprüfung (name_error) | teilweise | PB strenger (auch „:“, > 255, Randleerzeichen), Texte abweichend | S | 3 |
| D-02 | NameInputDialog | teilweise | Titel mit Aktion statt „SimpliNC“, Vorgaben abweichend | S | 3 |
| D-03 | PackDialog | teilweise | „Stärker“ statt „Klein“, Ziel aktiver Ordner | S | 2 |
| D-04 | TargetPanelDialog | fehlt | siehe M-26 | S | 3 |
| D-05 | ConflictDialog – Rahmen | teilweise | modal; Titel „Ziel existiert bereits“ statt „SimpliNC — Rückfrage“ | S | 2 |
| D-06 | ConflictDialog – Variante „exists“ (Ziel vorhanden) | teilweise | Standardknopf „Ersetzen“ statt „Überspringen“; „Zusammenführen“ fehlt (PB führt Ordner ohne Frage zusammen); Texte abweichend | S | 1 |
| D-07 | ConflictDialog – Vergleichstabelle (nur „exists“) | teilweise | zwei Felder „Neu (Quelle)“/„Vorhanden (Ziel)“ statt Tabelle „Zu übertragen“/„Vorhanden im Ziel“ | S | 3 |
| D-08 | ConflictDialog – Variante „operation_error“ | fehlt | Fehler-Rückfrage „Wiederholen/Überspringen/Auftrag abbrechen“ fehlt (PB sammelt Probleme) | M | 1 |
| D-09 | ConflictDialog – Variante „trash_fallback“ | teilweise | Sammelfrage „Endgültig löschen?“ statt Frage je Eintrag; „Papierkorb erneut versuchen“ fehlt | S | 3 |
| D-10 | ConflictDialog – „für alle“ und Knopfraster | vorhanden | „Für alle weiteren Konflikte dieses Auftrags“ | – | – |
| D-11 | InfoDialog (Eigenschaften) | teilweise | modaler Textdialog „Info“; Felder ähnlich, Format abweichend | M | 2 |
| D-12 | InfoDialog – Laden im Hintergrund | fehlt | Ordnergröße im Hintergrund fehlt (PB blockiert bis 2 s) | S | 2 |
| K-19 | Konflikt-Objekt | vorhanden | – | – | – |
| K-20 | Antworten (interne Werte wörtlich) | teilweise | „retry“ und „delete“ je Eintrag fehlen | S | 2 |
| K-21 | Rückfrage-Ablauf (deadlock-frei) | vorhanden | – | – | – |
| K-22 | Erzwungene Rückfragen | teilweise | Neu-Fragen bei Zieländerung ja; Fehler-Rückfrage fehlt | S | 2 |
| K-23 | Fehlerbehandlung je Schritt | teilweise | Fehler werden als Problem gesammelt, keine Rückfrage | M | 1 |
| K-24 | Wiederholbarkeit | fehlt | siehe D-08 | S | 2 |
| K-25 | Einstellung `confirm_overwrite_default` | entfällt | unbenutzter Schlüssel | – | – |
| K-26 | Schutz paralleler Ziele (Ziel-Sperren) | vorhanden | – | – | – |
| K-27 | Fehlerereignis (für Protokoll) | fehlt | siehe K-105 | S | 3 |
| K-28 | Vorprüfung Ziel in Quelle | vorhanden | – | – | – |
| K-29 | Zählphase mit Fingerabdruck | offen | Baum-Fingerabdruck im PB nicht belegt (Prüfung je Datei vorhanden) | S | 3 |
| K-30 | Gleiches Laufwerk = Umbenennen | vorhanden | – | – | – |
| K-31 | Anderes Laufwerk = nur kopieren | teilweise | abweichend: PB löscht die Quelle auch über Laufwerksgrenzen; Python kopiert nur | S | 1 |
| K-32 | Quelle löschen nach Verschieben | vorhanden | PB zusätzlich CRC-Rücklesevergleich | – | – |
| K-33 | Konflikt beim Übertragen (Ziel existiert) | teilweise | Ordner werden ohne Frage zusammengeführt | S | 1 |
| K-34 | Letzte Zielprüfung vor dem Veröffentlichen | vorhanden | – | – | – |
| K-35 | Einzeldatei kopieren (Puffer, Prüfungen) | vorhanden | 1 MiB-Blöcke, Zwischendatei „.simplinc-pb-tmp-…“ | – | – |
| K-36 | Freier Name bei „Umbenennen“ | vorhanden | – | – | – |
| K-37 | Metadaten | vorhanden | – | – | – |
| K-38 | Ordner rekursiv | vorhanden | – | – | – |
| K-39 | Symlinks | vorhanden | – | – | – |
| K-40 | .app-Bundles beim Kopieren | vorhanden | – | – | – |
| K-41 | Rückgängig-Information | fehlt | siehe A-10 | S | 1 |
| K-42 | Erledigte Ziele | fehlt | siehe H-13 | S | 2 |
| K-43 | Abschluss einer Kopie | offen | siehe K-29 | S | 3 |
| K-44 | Abbruch-/Fehler-Aufräumen | vorhanden | – | – | – |
| K-46 | Löschen = immer Papierkorb | vorhanden | – | – | – |
| K-47 | Papierkorb gescheitert | teilweise | siehe D-09 | S | 3 |
| K-48 | macOS-Papierkorb nativ | vorhanden | – | – | – |
| K-49 | Papierkorb-Ausweichweg | teilweise | PB fragt direkt nach endgültigem Löschen | S | 3 |
| K-50 | Rückgängig-Auftrag | fehlt | siehe A-10 | M | 1 |
| K-51 | Datei/Ordner anlegen | vorhanden | – | – | – |
| K-52 | Umbenennen | vorhanden | – | – | – |
| K-53 | Symbolischen Link anlegen | fehlt | siehe A-16 | S | 3 |
| K-54 | Neuer Ordner mit Auswahl | fehlt | siehe M-12 | S | 1 |
| K-55 | Öffnen / Editor | teilweise | Editor-Einstellung fehlt | S | 3 |
| K-56 | Erkannte Archivformate | vorhanden | – | – | – |
| K-57 | Packen nur als ZIP | teilweise | „Stärker“ statt „Klein“ | S | 3 |
| K-58 | Packen: Vorprüfungen | offen | Vorprüfung „Archivziel in Quelle“ im PB nicht belegt | S | 3 |
| K-59 | Packen: Namen im Archiv | offen | im PB nicht belegt | S | 3 |
| K-60 | Packen: Einträge schreiben | teilweise | Links werden nicht gepackt (Problemmeldung) | S | 3 |
| K-61 | Packen: Ziel und Konflikt | vorhanden | – | – | – |
| K-62 | Entpacken: Ziel | teilweise | siehe A-18 | S | 1 |
| K-63 | Entpacken: Namensprüfung (Zip-Slip) | vorhanden | – | – | – |
| K-64 | Entpacken: Zielwächter | vorhanden | – | – | – |
| K-65 | Entpacken: Ordner | teilweise | Ordnerkonflikt entfällt durch neuen Unterordner | S | 3 |
| K-66 | Entpacken: Dateien | vorhanden | – | – | – |
| K-67 | Entpacken: Symlinks | teilweise | ZIP-Links übersprungen; TAR-Links ungeprüft | S | 3 |
| K-68 | ZIP auspacken | vorhanden | – | – | – |
| K-69 | TAR auspacken | teilweise | ungeprüft mit Links | S | 3 |
| K-70 | 7z/RAR auspacken (externes 7-Zip) | vorhanden | – | – | – |
| K-71 | Externer Prozess: Abbruch und Fehler | offen | im PB nicht belegt | S | 3 |
| K-72 | Entpacken: Ergebnis | offen | ob ein Fehler den ganzen Auftrag beendet, im PB nicht belegt | S | 3 |

### Abgleich 6. Aufträge

| ID | Funktion | Status | Fehlt / Abweichung | Aufwand | Prio |
|---|---|---|---|---|---|
| F-63 | Auftragsfenster zeigen (_set_tasks_expanded) | vorhanden | Aufträge-Knopf öffnet Fenster | – | – |
| F-34 | Auftragsfenster Aufbau (TaskPanel) | teilweise | Tabelle statt Auftragszeilen; „Erledigte ausblenden“, Platzhalter „Keine Aufträge“ fehlen; Titel „Aufträge“ statt „SimpliNC — Aufträge“, 720×440 statt 720×480 | M | 2 |
| F-35 | Auftragszeile im Auftragsfenster (_TaskRow) | teilweise | Quellen/Ziel/Probleme im Textfeld; Abbrechen-Knopf je Zeile, Balken, „Aktuell:“, Tempo fehlen | M | 2 |
| F-65 | Übertragungen abbrechen (Stopp-Knopf, _cancel_transfers) | teilweise | Stopp bricht alle Auftragsarten ab statt nur Kopieren/Verschieben | S | 2 |
| F-66a | Abbruch bestätigen (_confirm_cancel) | teilweise | Texte/Knöpfe abweichend („Abbrechen“/„Weiterlaufen lassen“ statt „Auftrag abbrechen“/„Weiterlaufen“; Titel „Abbrechen?“) | S | 2 |
| K-01 | Warteschlangen-Modell | vorhanden | – | – | – |
| K-02 | Parallelität | vorhanden | 2 parallel, gleiche Zielordner nacheinander | – | – |
| K-03 | Auftrag hinzufügen | vorhanden | – | – | – |
| K-04 | Auftrags-ID | entfällt | – | – | – |
| K-05 | Zustände (Texte wörtlich) | teilweise | „zählt“, „wartet auf Antwort“, „fehlgeschlagen“ fehlen | S | 3 |
| K-06 | Auftrag ausführen / letzter Fangzaun | vorhanden | – | – | – |
| K-07 | Auftragsende | vorhanden | – | – | – |
| K-08 | Abbrechen | vorhanden | – | – | – |
| K-09 | Antwort auf Rückfrage weiterreichen | vorhanden | – | – | – |
| K-10 | Fertige Aufträge aufräumen | fehlt | Erledigte entfernen fehlt (Liste wächst) | S | 3 |
| K-11 | Signale des Managers | entfällt | – | – | – |
| K-12 | Fortschrittsdaten | teilweise | Tempo fehlt | S | 3 |
| K-13 | Drosselung der Meldungen | vorhanden | 100 ms statt 150 ms | – | – |
| K-14 | Tempo und Restzeit | teilweise | Tempo fehlt | S | 3 |
| K-15 | Quelltext der Anzeige | teilweise | alle Quellen im Textfeld statt „… und N weitere“ | S | 3 |
| K-16 | Auftragstitel (wörtlich) | offen | Titeltexte „Kopiere/Bewege/Lösche …“ im PB nicht belegt | S | 3 |
| K-17 | Titelwechsel Bewegen → Kopieren | fehlt | siehe K-31 | S | 1 |
| K-18 | Zählweise | vorhanden | – | – | – |
| K-45 | Schonmodus `gentle_operations` (Standard: false) | teilweise | Motor vorbereitet, nicht einschaltbar | S | 2 |

### Abgleich 7. Einstellungsdialog

| ID | Funktion | Status | Fehlt / Abweichung | Aufwand | Prio |
|---|---|---|---|---|---|
| F-70 | Erscheinungsbild anwenden (_apply_appearance) | teilweise | Thema, Schrift, Bequem, Spalten ja; Knopfgröße, Pfadköpfe, Fußzeilen, Spaltenköpfe, Ordnerfarbe, Fett-Optionen, Fußschrift ×0,82 fehlen | M | 2 |
| F-71 | Systemfarbschema gewechselt | fehlt | kein Live-Wechsel bei System-Hell/Dunkel | S | 2 |
| F-72 | Einstellungen öffnen (_open_settings) | teilweise | PB-Fenster wirkt sofort, ohne Abbrechen/Speichern | S | 3 |
| E-01 | Fenster | teilweise | PB: 380×380, „Einstellungen“, ohne Reiter, wirkt sofort | M | 2 |
| E-02 | Gruppen | fehlt | Gruppenrahmen fehlen | S | 3 |
| E-03 | Auswahllisten-Breite | entfällt | Qt-Auswahllisten | – | – |
| E-04 | Knöpfe | teilweise | nur „Schließen“ | S | 3 |
| E-05 | Gruppe „Farbschema“ – Farbschema | teilweise | Gruvbox, Tokyo Night, Dracula fehlen | S | 2 |
| E-06 | Vorschau | fehlt | Vorschau fehlt | S | 3 |
| E-07 | Gruppe „Schrift“ – Systemschrift verwenden | teilweise | „System“ als Listeneintrag | S | 3 |
| E-08 | Schriftart | teilweise | nur Avenir Next/Menlo/Verdana statt aller Systemschriften | S | 3 |
| E-09 | Schriftgröße | teilweise | Drehfeld 10–22 statt Liste „Systemgröße, 10 pt … 22 pt“ | S | 3 |
| E-10 | Ordnernamen fett / Dateinamen fett | fehlt | Fett-Optionen fehlen | S | 3 |
| E-11 | Schrift zurücksetzen | fehlt | „Schrift zurücksetzen“ fehlt | S | 3 |
| E-12 | Gruppe „Dateiliste“ | teilweise | nur „Bequemer Zeilenabstand“; Ordner hervorheben, Kompakt fehlen | S | 3 |
| E-13 | Gruppe „Anordnung“ – Dateifenster | fehlt | siehe F-10 | L | 3 |
| E-14 | Bei schmalem Fenster untereinander | vorhanden | – | – | – |
| E-15 | Mittelsteg anzeigen | fehlt | Mittelsteg ein/aus fehlt | M | 3 |
| E-16 | Mittlere Knöpfe | fehlt | Knopfgröße fehlt | S | 3 |
| E-17 | Gruppe „Kopf- und Fußzeilen“ – Pfadzeilen | fehlt | Pfadzeilen ein/aus fehlt | S | 3 |
| E-18 | Pfad in Titelleiste | teilweise | Pfad steht immer im Titel | S | 3 |
| E-19 | Spaltenköpfe | fehlt | Spaltenköpfe ein/aus fehlt | S | 3 |
| E-20 | Spalten | vorhanden | – | – | – |
| E-21 | Fußzeilen | fehlt | Fußzeilen ein/aus fehlt | S | 3 |
| E-22 | Frei-Anzeige | fehlt | Frei-Anzeige-Ort fehlt | S | 3 |
| E-23 | Gruppe „Seitenleiste“ | teilweise | „Seitenleiste zeigen“ ja; Leisten-Schrift fehlt | S | 3 |
| E-24 | Gruppe „Schnellfilter“ | fehlt | Schnellfilter-Verhalten fehlt | S | 3 |
| E-25 | Gruppe „Dateioperationen“ | fehlt | Schonmodus (Motor vorbereitet), Drop in Ordner, Fehlerprotokoll nicht einstellbar | S | 2 |
| E-26 | Gruppe „Texteditor“ | fehlt | Editor-Wahl fehlt | S | 3 |
| E-27 | Gruppe „Terminal für Agenten“ (nur macOS) | fehlt | Terminal/iTerm2-Wahl fehlt | S | 3 |
| E-28 | Gruppe „Agent-Parameter“ | fehlt | Agent-Parameter fehlen | S | 3 |
| E-29 | Gruppe „Experimentell“ | fehlt | siehe F-24 | S | 3 |
| E-30 | Rückgabewerte | teilweise | siehe Schlüsseltabelle | S | 3 |
| E-31 | Einstellungsdatei | vorhanden | eigene Datei „SimpliNC PB“ (Entscheidung 5) | – | – |

### Abgleich 8. Hintergrunddienste

| ID | Funktion | Status | Fehlt / Abweichung | Aufwand | Prio |
|---|---|---|---|---|---|
| F-40 | Spalten-Speicher-Timer | vorhanden | – | – | – |
| F-41 | Panel-Poll-Timer | fehlt | kein 2-s-Abgleich (Außenänderungen erst bei Fensteraktivierung) | M | 1 |
| F-42 | Laufwerks-Poll-Timer | fehlt | kein 2-s-Laufwerksabgleich | S | 2 |
| F-43 | Geometrie-Timer | teilweise | Geometrie nur beim Beenden gespeichert | S | 3 |
| F-44 | Layout-Timer | entfällt | Qt-Entprellung | – | – |
| F-45 | Höhen-Timer | fehlt | siehe F-24 | S | 3 |
| F-46 | Cache-Leerlauf-Timer | fehlt | keine Leerlauf-Cachepflege | S | 3 |
| F-47 | Seitenleisten-Timer | fehlt | siehe F-111 | S | 3 |
| F-49 | Start-Aktivierung | vorhanden | – | – | – |
| H-01 | Panel-Abfrage-Takt | fehlt | siehe F-41 | M | 1 |
| H-02 | Fällig? (_poll_due) | fehlt | siehe F-41 | S | 2 |
| H-03 | App-Zustand gewechselt (_application_state_changed) | teilweise | siehe F-48 | S | 3 |
| H-04 | Panels abfragen (_poll_panels) | fehlt | siehe F-41 | S | 1 |
| H-05 | Abfrage-Ergebnis (_poll_results) | fehlt | siehe P-72 | S | 2 |
| H-06 | Laufwerks-Abfrage (_poll_mounts) | fehlt | siehe F-42 | S | 2 |
| H-07 | Laufwerks-Ergebnis (_mounts_result) | fehlt | siehe F-42 | S | 2 |
| H-08 | Auftrag hinzugefügt (_task_started) | vorhanden | kein Neulesen während Aufträgen | – | – |
| H-09 | Auftrag beendet – Schritt 1 (Umbenennen, Konfliktdialog, Folgeauftrag) | teilweise | Umbenennen zieht Marke mit; Rest nicht belegt | S | 3 |
| H-10 | Auftrag beendet – Schritt 2 (Rückgängig-Meldung / Merker) | fehlt | Rückgängig-Meldungen fehlen | S | 2 |
| H-11 | Auftrag beendet – Schritt 3 (Markierungen) | teilweise | PB leert Korb beim Start | S | 3 |
| H-12 | Auftrag beendet – Schritt 4 (anderes Laufwerk) | fehlt | Meldung „Anderes Laufwerk: kopiert statt verschoben.“ fehlt – PB verschiebt laufwerksübergreifend wirklich (K-31) | S | 1 |
| H-13 | Auftrag beendet – Schritt 5 (Cursor und Neuladen) | teilweise | beide Seiten neu gelesen; Cursor auf erste angekommene Datei fehlt | S | 2 |
| H-14 | Auftrag beendet – Schritt 6 | vorhanden | – | – | – |
| H-15 | Cache-Pflege einplanen (_schedule_cache_maintenance) | fehlt | siehe F-46 | S | 3 |
| H-16 | Cache-Pflege anhalten (_pause_cache_maintenance) | fehlt | siehe F-46 | S | 3 |
| H-17 | Cache-Pflege starten (_start_cache_maintenance) | fehlt | siehe F-46 | S | 3 |
| H-18 | Cache-Pflege fertig (_cache_maintenance_done) | fehlt | siehe F-46 | S | 3 |
| H-19 | Fensterzustand geändert (changeEvent) | fehlt | siehe F-46 | S | 3 |
| H-20 | Geometrie wiederherstellen (_restore_geometry) | teilweise | siehe F-07 | S | 3 |
| H-21 | Geometrie speichern (_save_geometry) | teilweise | siehe F-43 | S | 3 |
| H-22 | Fenster gezeigt (showEvent) | entfällt | Qt-Ereignis | – | – |
| H-23 | Größe geändert (resizeEvent) | vorhanden | – | – | – |
| H-24 | Fenster verschoben (moveEvent) | teilweise | siehe F-43 | S | 3 |
| H-25 | Schließen bei laufenden Aufträgen (closeEvent) | teilweise | drei Wahlen vorhanden, Texte abweichend | S | 3 |
| H-26 | Normales Schließen (closeEvent) | vorhanden | – | – | – |
| H-27 | Verzögertes Schließen (_finish_deferred_close) | vorhanden | – | – | – |
| K-73 | Zweck und Ablage | vorhanden | – | – | – |
| K-74 | Schema | entfällt | eigenes Schema | – | – |
| K-75 | Laden | offen | Geräte/Inode-Prüfung im PB nicht belegt | S | 3 |
| K-76 | Speichern | teilweise | 300 ms statt 100 ms | S | 3 |
| K-77 | Größengrenzen | teilweise | 3000 Ordner/100 MiB statt 60 Tage/256 Ordner/300 000 Einträge | S | 3 |
| K-78 | Leerlauf-Pflege | fehlt | siehe F-46 | S | 3 |
| K-79 | Cache leeren / Statistik | entfällt | in Python unbenutzt | – | – |
| K-80 | Koaleszierender Scanner je Panel | vorhanden | – | – | – |
| K-81 | Ablauf eines Scans | offen | inkrementeller Abgleich im PB nicht belegt | S | 3 |
| K-82 | Einträge lesen | vorhanden | – | – | – |
| K-83 | Signatur für Auto-Aktualisierung | fehlt | siehe F-41 | S | 1 |
| K-97 | Zeitgrenzen | fehlt | siehe S-06 | S | 2 |
| K-98 | Laufwerks-Signatur / Erkennen von Ein-/Aushängen | fehlt | siehe F-42 | S | 2 |
| K-99 | Orte-Liste zusammenstellen | teilweise | siehe S-05 | S | 2 |
| K-100 | Ordner verschwunden | fehlt | siehe P-72 | S | 2 |
| K-101 | Auswerf-Art bestimmen | fehlt | siehe S-15 | S | 2 |
| K-102 | Auswerfen | fehlt | siehe S-15 | S | 2 |
| K-103 | SMB-Lesezeichen (nur Linux) | fehlt | nur Linux | S | 3 |
| K-104 | NAS verbinden | fehlt | nur Linux | S | 3 |
| K-105 | Fehlerprotokoll `error_logging` (Standard: false) | fehlt | Fehlerprotokoll fehlt | M | 3 |
| K-106 | Format | fehlt | siehe K-105 | S | 3 |
| K-107 | Aufbewahrung max. fünf Tage | fehlt | siehe K-105 | S | 3 |
| K-108 | Sicherheitsregeln Protokoll | fehlt | siehe K-105 | S | 3 |

### Abgleich 9. Darstellung

| ID | Funktion | Status | Fehlt / Abweichung | Aufwand | Prio |
|---|---|---|---|---|---|
| D-20 | Farbschemata – Auswahl | teilweise | siehe E-05 | S | 2 |
| D-21 | Farbwerte je Schema | teilweise | PB eigene Farbwerte statt Python-Tabelle | S | 2 |
| D-22 | Feste Farben (schemaunabhängig) | teilweise | Markierfarbe abweichend (Python fest RGBA 245,158,11,215, Text #1a1206) | S | 2 |
| D-23 | Programm-Palette | teilweise | teilweise über NSApp-Erscheinung | S | 3 |
| D-24 | Stylesheet (vollständig, p = Schemafarben) | teilweise | selbst gezeichnet, nur teilweise nachgebildet | L | 3 |
| D-25 | Programmschrift | teilweise | „System“ = Helvetica Neue statt Systemschrift | S | 3 |
| D-26 | Themenabhängige Symbole | fehlt | SVG-Symbole durch Unicode-Zeichen ersetzt | M | 2 |
| D-27 | Zeilenhöhen der Dateiliste | teilweise | siehe P-43 | S | 2 |
| D-30 | Größenformat (human_size) | vorhanden | – | – | – |
| D-31 | Datumsformat Liste (human_date) | vorhanden | – | – | – |
| D-32 | Sortierschlüssel und Anzeigename | teilweise | siehe P-30 | S | 2 |
| K-109 | Größenanzeige | vorhanden | – | – | – |
| K-110 | Datumsanzeige | vorhanden | – | – | – |
| K-111 | Sortierschlüssel Namen | teilweise | siehe P-30 | S | 2 |
| K-112 | Anzeigename | offen | Ersatzzeichen für ungültiges UTF-8 im PB nicht belegt | S | 3 |

### Abgleich 10. Sonstiges

| ID | Funktion | Status | Fehlt / Abweichung | Aufwand | Prio |
|---|---|---|---|---|---|
| F-130 | Cocoa-Schutz (nur macOS/Qt) | entfällt | Qt-Fehlerumgehung | – | – |
| K-84 | Konfigurationsordner | vorhanden | eigener Ordner | – | – |
| K-85 | Cache-Ordner | vorhanden | – | – | – |
| K-86 | Fehlerprotokoll-Ordner | fehlt | siehe K-105 | S | 3 |
| K-87 | Öffnen-Befehle | teilweise | Editor-Einstellung fehlt | S | 3 |
| K-88 | Neuer leerer Text | teilweise | siehe A-03 | S | 2 |
| K-89 | Terminal mit CLI-Agent | fehlt | siehe A-21 | S | 2 |
| K-90 | Terminal-Befehle | fehlt | siehe A-21 | S | 2 |
| K-91 | App-Bundle-Erkennung (.app) | fehlt | siehe P-13 | M | 1 |
| K-92 | Laufwerks-Suchorte | vorhanden | macOS | – | – |
| K-93 | Standardorte | teilweise | Reihenfolge abweichend | S | 3 |
| K-94 | Cloud-Ordner | teilweise | siehe S-05 | S | 2 |
| K-95 | Bundle-Umgebung säubern | entfällt | PyInstaller | – | – |
| K-96 | Ressourcenpfad | entfällt | – | – | – |
| K-113 | Einstellungsdatei | vorhanden | – | – | – |
| K-114 | Standardwerte (vollständig) | teilweise | eigene Schlüssel, viele fehlen (Tabelle Abschnitt 7) | S | 3 |
| K-115 | Version | vorhanden | `#VERSION$` | – | – |
| K-116 | Kommandozeile | fehlt | nur `--selbsttest`; `--left`/`--right`/`--selftest` fehlen | S | 3 |
| K-117 | Programmstart | vorhanden | – | – | – |
| K-118 | Einzelinstanz | vorhanden | PB sogar mit flock-Sperre | – | – |
| K-119 | Startskript (Entwicklung) | entfällt | Linux/Qt | – | – |
| K-120 | Cocoa-Schutz (nur Qt-Fehlerumgehung) | entfällt | Qt | – | – |
| K-121 | macOS-Bundle bauen | vorhanden | `./build.sh` | – | – |
| K-122 | Bundle-Eigenschaften | teilweise | bewusst „SimpliNC PB“; App-Icon fehlt | S | 3 |

### Lücken nach Wichtigkeit für den Alltag (fehlt vor teilweise, je Priorität)

Prio 1 = merkt Mike bei normaler Mausbedienung sofort oder betrifft Datensicherheit · Prio 2 = sichtbarer Unterschied im Alltag · Prio 3 = selten, Optik oder Option.

| Prio | ID | Funktion | Status | Fehlt / Abweichung | Aufwand |
|---|---|---|---|---|---|
| 1 | F-120 | Drop in Ordner zwischen Panels (_apply_drop_settings) | fehlt | Einstellung „zwischen Fenstern auch auf Ordner ablegen“ fehlt | M |
| 1 | P-13 | App-Erkennung | fehlt | .app wird als Ordner betreten statt als App gestartet | M |
| 1 | P-71 | Ordner beobachten und Poller | fehlt | kein Ordner-Beobachter | M |
| 1 | P-86 | Drop im selben Panel | fehlt | Ziehen auf Ordner/„..“ im selben Fenster fehlt | M |
| 1 | P-90 | Federnde Ordner | fehlt | federnde Ordner (1000 ms) fehlen | M |
| 1 | M-11 | Untermenüs „Verschieben nach“ und „Kopieren nach“ | fehlt | „Verschieben nach“/„Kopieren nach“ fehlen | M |
| 1 | M-12 | „Neuer Ordner mit Auswahl …“ | fehlt | „Neuer Ordner mit Auswahl …“ fehlt | S |
| 1 | M-13 | Rückgängig-Eintrag | fehlt | Rückgängig-Eintrag fehlt | S |
| 1 | M-24 | Ziel-Untermenü füllen (_fill_target_menu) | fehlt | siehe M-11 | M |
| 1 | A-08 | Übertragen in beliebigen Ordner (_queue_transfer_to) | fehlt | Übertragen in beliebigen Ordner fehlt | S |
| 1 | A-09 | Neuer Ordner mit Auswahl (_new_folder_with_selection) | fehlt | siehe M-12 | S |
| 1 | A-10 | Letztes Verschieben rückgängig (_undo_last_move) | fehlt | Rückgängig fehlt | M |
| 1 | A-11 | Merken der letzten Verschiebung | fehlt | siehe A-10 | S |
| 1 | D-08 | ConflictDialog – Variante „operation_error“ | fehlt | Fehler-Rückfrage „Wiederholen/Überspringen/Auftrag abbrechen“ fehlt (PB sammelt Probleme) | M |
| 1 | K-41 | Rückgängig-Information | fehlt | siehe A-10 | S |
| 1 | K-50 | Rückgängig-Auftrag | fehlt | siehe A-10 | M |
| 1 | K-54 | Neuer Ordner mit Auswahl | fehlt | siehe M-12 | S |
| 1 | K-17 | Titelwechsel Bewegen → Kopieren | fehlt | siehe K-31 | S |
| 1 | F-41 | Panel-Poll-Timer | fehlt | kein 2-s-Abgleich (Außenänderungen erst bei Fensteraktivierung) | M |
| 1 | H-01 | Panel-Abfrage-Takt | fehlt | siehe F-41 | M |
| 1 | H-04 | Panels abfragen (_poll_panels) | fehlt | siehe F-41 | S |
| 1 | H-12 | Auftrag beendet – Schritt 4 (anderes Laufwerk) | fehlt | Meldung „Anderes Laufwerk: kopiert statt verschoben.“ fehlt – PB verschiebt laufwerksübergreifend wirklich (K-31) | S |
| 1 | K-83 | Signatur für Auto-Aktualisierung | fehlt | siehe F-41 | S |
| 1 | K-91 | App-Bundle-Erkennung (.app) | fehlt | siehe P-13 | M |
| 1 | P-54 | Aktivierung | teilweise | laut UEBERGABE kaputt: „erster Klick in das inaktive Fenster aktiviert nur“ | S |
| 1 | P-63 | Eintrag öffnen | teilweise | .app wird betreten statt gestartet (P-13) | S |
| 1 | P-85 | Drop zwischen Panels | teilweise | Ziel immer Ordner der Seite; Ablegen auf Ordnerzeile fehlt | M |
| 1 | M-23 | Übersicht: Menü je Situation | teilweise | PB-Menü anders aufgebaut (Öffnen, Im Finder zeigen, Pfad kopieren, Info, Terminal, Kopieren/Verschieben → andere Seite, Packen, Auspacken, Umbenennen, Alles markieren, Markierung aufheben, Aktualisieren, Ordner als Favorit, Papierkorb), nichts bedingt/ausgegraut, doppelte Trennlinie | M |
| 1 | A-17 | Packen (_pack) | teilweise | Ziel = aktiver Ordner statt Ordner der anderen Seite; „Stärker“ statt „Klein“ | S |
| 1 | A-18 | Auspacken (_unpack) | teilweise | Ziel = neuer Unterordner im aktiven Ordner statt direkt in den Ordner der anderen Seite | S |
| 1 | D-06 | ConflictDialog – Variante „exists“ (Ziel vorhanden) | teilweise | Standardknopf „Ersetzen“ statt „Überspringen“; „Zusammenführen“ fehlt (PB führt Ordner ohne Frage zusammen); Texte abweichend | S |
| 1 | K-23 | Fehlerbehandlung je Schritt | teilweise | Fehler werden als Problem gesammelt, keine Rückfrage | M |
| 1 | K-31 | Anderes Laufwerk = nur kopieren | teilweise | abweichend: PB löscht die Quelle auch über Laufwerksgrenzen; Python kopiert nur | S |
| 1 | K-33 | Konflikt beim Übertragen (Ziel existiert) | teilweise | Ordner werden ohne Frage zusammengeführt | S |
| 1 | K-62 | Entpacken: Ziel | teilweise | siehe A-18 | S |
| 2 | F-06 | Statuszeile nur bei Meldung | fehlt | PB hat keine Statuszeile; alle Statusmeldungen von Python (Pfad kopiert, Lesezeichen gesetzt, Auswerfen …) fehlen | M |
| 2 | P-25 | Schrumpf-Automatik (Formel) | fehlt | keine Schrumpf-Automatik bis 44 px | M |
| 2 | P-45 | Tooltip für lange Namen | fehlt | kein Tooltip für abgeschnittene Namen | S |
| 2 | P-48 | Auto-Scroll beim Markierziehen | fehlt | kein Auto-Scroll beim Umschalt-Ziehen am Rand | S |
| 2 | P-72 | Verschwundener Ordner | fehlt | verschwundener Ordner → Elternordner fehlt | S |
| 2 | P-81 | Zieh-Vorschau (Karte) | fehlt | kein Drag-Vorschaubild (UEBERGABE) | M |
| 2 | P-88 | Zieh-Rückmeldung | fehlt | Karte „Verschieben/Kopieren nach …“ und Zielrahmen fehlen | S |
| 2 | M-04 | Grundwerte beim Menübau | fehlt | Unterscheidung angeklickt/markiert („mixed“) fehlt | S |
| 2 | M-07 | „Bearbeiten“ | fehlt | „Bearbeiten“ fehlt | S |
| 2 | M-09 | Trennlinie, dann „Nur …“-Transfer (nur bei `mixed`) | fehlt | „Nur „X“ kopieren/verschieben“ fehlt | S |
| 2 | M-16 | „Terminal mit {Agent} öffnen“ | fehlt | nur „Terminal hier öffnen“ (Terminal.app) | M |
| 2 | M-17 | „Neue Datei …“ und „Neuer Ordner …“ | fehlt | „Neue Datei …“/„Neuer Ordner …“ nur als Knöpfe | S |
| 2 | M-18 | „Paketinhalt zeigen“ | fehlt | „Paketinhalt zeigen“ fehlt | S |
| 2 | M-25 | „Anderer Ordner …“ (_pick_target) | fehlt | „Anderer Ordner …“ fehlt | S |
| 2 | M-31 | Laufwerk auswerfen (_eject_place, _eject_finished) | fehlt | Auswerfen fehlt | M |
| 2 | M-35 | Lesezeichen entfernen per Pfad (_remove_bookmark_path) | fehlt | Entfernen per Seitenleisten-Kontextmenü fehlt | S |
| 2 | F-110 | Leistenbreite anstoßen (_apply_sidebar_width) | fehlt | siehe F-111 | S |
| 2 | F-111 | Leistenbreite an Inhalt (_fit_sidebar_width) | fehlt | keine Autobreite (Python 100–420 px nach längstem Eintrag) | M |
| 2 | F-106 | Filter merken (_remember_filter) | fehlt | kein Filterverlauf (20 Einträge) | S |
| 2 | F-108 | Mit Return in die gefilterte Liste (_focus_filtered_list) | fehlt | Return im Filterfeld springt nicht in die Liste | S |
| 2 | S-06 | Schutz vor hängenden Laufwerken (Quellen) | fehlt | kein Zeitlimit gegen hängende Laufwerke | S |
| 2 | S-07 | Einlesen im Hintergrund (refresh) | fehlt | Orte nicht im Hintergrund eingelesen | S |
| 2 | S-14 | Kontextmenü der Leiste | fehlt | Seitenleisten-Kontextmenü (Auswerfen, Aktualisieren, Entfernen) fehlt | S |
| 2 | S-15 | Auswerfen (Ablauf) | fehlt | Auswerfen fehlt | M |
| 2 | S-16 | Auswurf-Art eines Laufwerks | fehlt | siehe S-15 | S |
| 2 | S-17 | Laufwerke automatisch erkennen | fehlt | siehe F-42 | S |
| 2 | S-20 | Breitengrenzen | fehlt | siehe F-111 | S |
| 2 | S-21 | Autobreite (Formel) | fehlt | siehe F-111 | M |
| 2 | S-27 | Tasten im Filterfeld | fehlt | Esc/Return/→ im Filterfeld fehlen | S |
| 2 | S-28 | Vorschlag (Autovervollständigen-Regel) | fehlt | grauer Vorschlag fehlt | S |
| 2 | S-29 | Filterverlauf | fehlt | siehe F-106 | S |
| 2 | A-21 | Terminal mit Agent öffnen (_open_agent_terminal) | fehlt | Terminal mit Codex/Claude/Muse fehlt | M |
| 2 | A-22 | Befehlsaufbau Terminal + Agent | fehlt | siehe A-21 | S |
| 2 | A-23 | Terminal starten (_start_terminal) | fehlt | siehe A-21 (Terminal/iTerm2-Tab) | S |
| 2 | A-24 | Agentenliste | fehlt | siehe A-21 | S |
| 2 | D-12 | InfoDialog – Laden im Hintergrund | fehlt | Ordnergröße im Hintergrund fehlt (PB blockiert bis 2 s) | S |
| 2 | K-24 | Wiederholbarkeit | fehlt | siehe D-08 | S |
| 2 | K-42 | Erledigte Ziele | fehlt | siehe H-13 | S |
| 2 | F-71 | Systemfarbschema gewechselt | fehlt | kein Live-Wechsel bei System-Hell/Dunkel | S |
| 2 | E-25 | Gruppe „Dateioperationen“ | fehlt | Schonmodus (Motor vorbereitet), Drop in Ordner, Fehlerprotokoll nicht einstellbar | S |
| 2 | F-42 | Laufwerks-Poll-Timer | fehlt | kein 2-s-Laufwerksabgleich | S |
| 2 | H-02 | Fällig? (_poll_due) | fehlt | siehe F-41 | S |
| 2 | H-05 | Abfrage-Ergebnis (_poll_results) | fehlt | siehe P-72 | S |
| 2 | H-06 | Laufwerks-Abfrage (_poll_mounts) | fehlt | siehe F-42 | S |
| 2 | H-07 | Laufwerks-Ergebnis (_mounts_result) | fehlt | siehe F-42 | S |
| 2 | H-10 | Auftrag beendet – Schritt 2 (Rückgängig-Meldung / Merker) | fehlt | Rückgängig-Meldungen fehlen | S |
| 2 | K-97 | Zeitgrenzen | fehlt | siehe S-06 | S |
| 2 | K-98 | Laufwerks-Signatur / Erkennen von Ein-/Aushängen | fehlt | siehe F-42 | S |
| 2 | K-100 | Ordner verschwunden | fehlt | siehe P-72 | S |
| 2 | K-101 | Auswerf-Art bestimmen | fehlt | siehe S-15 | S |
| 2 | K-102 | Auswerfen | fehlt | siehe S-15 | S |
| 2 | D-26 | Themenabhängige Symbole | fehlt | SVG-Symbole durch Unicode-Zeichen ersetzt | M |
| 2 | K-89 | Terminal mit CLI-Agent | fehlt | siehe A-21 | S |
| 2 | K-90 | Terminal-Befehle | fehlt | siehe A-21 | S |
| 2 | F-04 | Signalverdrahtung Seitenleiste → Fenster | teilweise | Klick → aktive Seite und Drop → Favorit vorhanden; Umsortieren, Auswerfen, Filterverlauf fehlen | M |
| 2 | F-22 | Anordnung anwenden (_apply_panel_orientation) | teilweise | quer/hoch vorhanden; Mittelleiste 46 px statt 50/46, Fenster-Mindestbreite 560 statt 320 | M |
| 2 | F-30a | Mittelleiste Aufbau und Reihenfolge | teilweise | Reihenfolge stimmt; Trennlinien fehlen, Gruppenabstände statt Dehnung, Ein/Aus fehlt | S |
| 2 | F-30b | Hauptknöpfe Kopieren/Verschieben/Papierkorb | teilweise | Unicode-Zeichen statt SVG-Symbole, 38×34 statt 42×40, Klein/Groß fehlt | M |
| 2 | F-31 | Hilfsknöpfe der Mittelleiste | teilweise | alle Knöpfe da; Zeichen statt SVG; Stopp bricht alle Auftragsarten ab | S |
| 2 | F-60 | Titel, Stopp-Knopf, Aufträge-Knopf (_update_task_status) | teilweise | Fortschritt im Titel ja; Titel zeigt immer den Pfad (Python nur mit `show_path_in_title`), Frei-Anzeige im Titel fehlt, Aufträge-Knopf ohne Zustandsfarbe busy/attention | M |
| 2 | F-66 | Kurzfassung der Aufträge (task_summary) | teilweise | Art, %, Restzeit, Anzahl vorhanden; Texte abweichend („noch x s“ statt „noch ca. …“); „Rückfrage“, „⚠ n Aufträge mit Problemen“ fehlen | S |
| 2 | F-80 | Panel aktivieren (_set_active) | teilweise | Korb der verlassenen Seite wird geleert; Ausnahme für Auftragsmarken und Filter-Modus „leave“ fehlen | S |
| 2 | P-03 | Pfadanzeige-Format | teilweise | „~“ ja, aber „/“ statt „  ›  “-Trenner | S |
| 2 | P-07 | Fußzeilen-Layout | teilweise | Frei-Text und Balken 70×10 in der Fußzeile fehlen | S |
| 2 | P-73 | Zähler-Text | teilweise | Text abweichend („n Ordner, m Datei(en)“); Größensumme der Markierung fehlt | S |
| 2 | P-74 | Frei-Anzeige | teilweise | Frei-Anzeige nur in der Seitenleiste | S |
| 2 | P-09 | Spalten und Köpfe | teilweise | `show_column_headers` (Spaltenköpfe aus) fehlt | S |
| 2 | P-12 | Spalte Art (Anzeige) | teilweise | PB Endung in Großbuchstaben, ohne Endung leer, kein „App“; Python Kleinbuchstaben, „Datei“, „App“ | S |
| 2 | P-14 | Spalte Größe (Anzeige) | teilweise | Ordner leer statt „?“, App „—“ fehlt | S |
| 2 | P-16 | Spalte Datum (Anzeige) und Datumsformat | teilweise | PB Änderungsdatum; Python Erstellungsdatum (btime), sonst mtime | S |
| 2 | P-21 | Paarweises Ziehen (Formel) | teilweise | ungeprüft; Name/Art abweichend | S |
| 2 | P-30 | Sortierschlüssel Name | teilweise | PB natürliche Zahlenfolge, Python Locale-Collation ohne natürliche Zahlen (Entscheidung offen) | S |
| 2 | P-42 | Symbole (Spalte Name) | teilweise | selbst gezeichnet; App-Symbole aus dem Bundle fehlen | M |
| 2 | P-43 | Zeilenhöhe | teilweise | Bequem ja; Kompakt fehlt; Formel +6 statt +7, Minimum 26 fehlt | S |
| 2 | P-62 | Filter-Hinweis im Panel | teilweise | Filter steht im Pfadkopf, nicht als klickbarer Hinweis „Filter „x“ · n von m  ✕“ | S |
| 2 | P-77 | Filter zurücksetzen | teilweise | Ordnerwechsel ja; Modus „leave“ und Klick-Hinweis fehlen | S |
| 2 | M-06 | „Anzeigen / Eigenschaften“ | teilweise | heißt „Info …“ statt „Anzeigen / Eigenschaften“ | S |
| 2 | M-10 | Kopieren / Verschieben | teilweise | „Kopieren → andere Seite“ statt „Kopieren“ bzw. „{n} markierte Einträge kopieren“ | S |
| 2 | M-14 | Löschen-Block | teilweise | „In den Papierkorb“ am Ende statt Block „Löschen“; „Nur X löschen“ fehlt | S |
| 2 | M-28 | Orte-Menü öffnen (_open_places) | teilweise | Sternmenü statisch, ohne Hintergrund-Ermittlung | S |
| 2 | M-29 | Orte-Menü aufbauen (_show_places_menu) | teilweise | PB: nur Favoriten + eigene Texte; Python: alle Orte/Cloud/Laufwerke/Favoriten, „★ Lesezeichen entfernen“, „★ Aktuellen Ordner als Lesezeichen speichern“, „Versteckte Dateien anzeigen“, „Aktualisieren“ | M |
| 2 | S-19 | Stern-Menü (Orte-Menü) | teilweise | siehe M-29 | M |
| 2 | S-05 | Quellen der Einträge (collect_places) | teilweise | Cloud nur Sync/iCloud/Dropbox (Python auch Google Drive, OneDrive, Nextcloud, pCloud, alle ~/Library/CloudStorage); Reihenfolge abweichend | S |
| 2 | A-02 | Info | teilweise | Cursorzeile statt erste Markierung; siehe D-11 | S |
| 2 | A-03 | Editor (_edit_path) | teilweise | ohne Datei legt PB „Neuer Text.txt“ wirklich an (Python: ungespeicherter neuer Text); Editor-Wahl fehlt | S |
| 2 | A-20 | Eigenschaften (_show_info) | teilweise | siehe D-11 | M |
| 2 | D-03 | PackDialog | teilweise | „Stärker“ statt „Klein“, Ziel aktiver Ordner | S |
| 2 | D-05 | ConflictDialog – Rahmen | teilweise | modal; Titel „Ziel existiert bereits“ statt „SimpliNC — Rückfrage“ | S |
| 2 | D-11 | InfoDialog (Eigenschaften) | teilweise | modaler Textdialog „Info“; Felder ähnlich, Format abweichend | M |
| 2 | K-20 | Antworten (interne Werte wörtlich) | teilweise | „retry“ und „delete“ je Eintrag fehlen | S |
| 2 | K-22 | Erzwungene Rückfragen | teilweise | Neu-Fragen bei Zieländerung ja; Fehler-Rückfrage fehlt | S |
| 2 | F-34 | Auftragsfenster Aufbau (TaskPanel) | teilweise | Tabelle statt Auftragszeilen; „Erledigte ausblenden“, Platzhalter „Keine Aufträge“ fehlen; Titel „Aufträge“ statt „SimpliNC — Aufträge“, 720×440 statt 720×480 | M |
| 2 | F-35 | Auftragszeile im Auftragsfenster (_TaskRow) | teilweise | Quellen/Ziel/Probleme im Textfeld; Abbrechen-Knopf je Zeile, Balken, „Aktuell:“, Tempo fehlen | M |
| 2 | F-65 | Übertragungen abbrechen (Stopp-Knopf, _cancel_transfers) | teilweise | Stopp bricht alle Auftragsarten ab statt nur Kopieren/Verschieben | S |
| 2 | F-66a | Abbruch bestätigen (_confirm_cancel) | teilweise | Texte/Knöpfe abweichend („Abbrechen“/„Weiterlaufen lassen“ statt „Auftrag abbrechen“/„Weiterlaufen“; Titel „Abbrechen?“) | S |
| 2 | K-45 | Schonmodus `gentle_operations` (Standard: false) | teilweise | Motor vorbereitet, nicht einschaltbar | S |
| 2 | F-70 | Erscheinungsbild anwenden (_apply_appearance) | teilweise | Thema, Schrift, Bequem, Spalten ja; Knopfgröße, Pfadköpfe, Fußzeilen, Spaltenköpfe, Ordnerfarbe, Fett-Optionen, Fußschrift ×0,82 fehlen | M |
| 2 | E-01 | Fenster | teilweise | PB: 380×380, „Einstellungen“, ohne Reiter, wirkt sofort | M |
| 2 | E-05 | Gruppe „Farbschema“ – Farbschema | teilweise | Gruvbox, Tokyo Night, Dracula fehlen | S |
| 2 | H-13 | Auftrag beendet – Schritt 5 (Cursor und Neuladen) | teilweise | beide Seiten neu gelesen; Cursor auf erste angekommene Datei fehlt | S |
| 2 | K-99 | Orte-Liste zusammenstellen | teilweise | siehe S-05 | S |
| 2 | D-20 | Farbschemata – Auswahl | teilweise | siehe E-05 | S |
| 2 | D-21 | Farbwerte je Schema | teilweise | PB eigene Farbwerte statt Python-Tabelle | S |
| 2 | D-22 | Feste Farben (schemaunabhängig) | teilweise | Markierfarbe abweichend (Python fest RGBA 245,158,11,215, Text #1a1206) | S |
| 2 | D-27 | Zeilenhöhen der Dateiliste | teilweise | siehe P-43 | S |
| 2 | D-32 | Sortierschlüssel und Anzeigename | teilweise | siehe P-30 | S |
| 2 | K-111 | Sortierschlüssel Namen | teilweise | siehe P-30 | S |
| 2 | K-88 | Neuer leerer Text | teilweise | siehe A-03 | S |
| 2 | K-94 | Cloud-Ordner | teilweise | siehe S-05 | S |
| 3 | F-03 | Seitenleisten-Splitter | fehlt | Seitenleistenbreite fest, kein Griff (Python: Griff 6 px, springt auf Autobreite zurück) | S |
| 3 | F-10 | Wirksame Panelzahl (effective_panel_count) | fehlt | nur 2 Panels; 1 und 3 Fenster fehlen | L |
| 3 | F-11 | Sichtbare Panels (visible_panels) | fehlt | siehe F-10 | L |
| 3 | F-13 | Ein-Fenster-Modus: nächstes Panel (_cycle_single_panel) | fehlt | siehe F-10 | S |
| 3 | F-23 | Bildschirmwechsel | fehlt | kein Bildschirmwechsel-Ereignis | S |
| 3 | F-24 | Höhen-Anpassung planen | fehlt | Entwickler-Option „Fensterhöhen dynamisch“ fehlt | M |
| 3 | F-25 | Höhen nach Inhalt (_fit_panel_heights) | fehlt | siehe F-24 | M |
| 3 | F-29 | Verteilungsrechnung (fit_panel_heights / scale_sizes) | fehlt | siehe F-24 | S |
| 3 | F-67 | Frei-Anzeige im Titel (_title_free_space) | fehlt | Frei-Anzeige im Titel (bei ausgeblendeten Fußzeilen) fehlt | S |
| 3 | F-81 | Von Aufträgen beanspruchte Markierungen (_task_claimed_marks) | fehlt | PB leert den Korb schon beim Auftragsstart | S |
| 3 | P-18 | Ordnersymbol bei ausgeblendeter Art-Spalte | fehlt | kräftiges Ordnersymbol bei ausgeblendeter Art fehlt | S |
| 3 | P-26 | Ende der Automatik | fehlt | siehe P-25 | S |
| 3 | M-19 | „Symbolischen Link erstellen …“ | fehlt | Symlink fehlt | S |
| 3 | M-20 | „Nächstes Panel anzeigen“ | fehlt | setzt 1-Fenster-Modus voraus | S |
| 3 | M-21 | Ersatzeinträge ohne Mittelsteg | fehlt | setzt abschaltbaren Mittelsteg voraus | S |
| 3 | M-22 | Untermenü „Sortieren nach“ | fehlt | „Sortieren nach“ fehlt | S |
| 3 | M-26 | Kopieren/Verschieben aus dem Kontextmenü (_transfer_via_menu) | fehlt | Fensterwahl nur bei 3 Panels nötig | S |
| 3 | M-36 | Lesezeichen umordnen (_reorder_bookmarks) | fehlt | Umordnen fehlt | S |
| 3 | F-113 | Seitenleiste verschoben (_sidebar_moved) | fehlt | siehe F-03 | S |
| 3 | F-105 | Filter-Rücksetz-Modus (_filter_reset_mode) | fehlt | nur Verhalten „folder“ | S |
| 3 | S-08 | Reihenfolge der Gruppe „Orte“ (sidebar_places_order) | fehlt | Orte-Reihenfolge per Ziehen fehlt | S |
| 3 | S-12 | Umsortieren per Ziehen | fehlt | Umsortieren fehlt | M |
| 3 | S-23 | Schriftgröße der Leiste | fehlt | eigene Leisten-Schriftgröße fehlt | S |
| 3 | S-31 | Rücksetz-Modus | fehlt | siehe F-105 | S |
| 3 | A-16 | Symbolischen Link (_make_link) | fehlt | Symlink fehlt | S |
| 3 | A-26 | Netzwerkverbindung fertig (_network_finished) | fehlt | nur Linux (gio) | S |
| 3 | D-04 | TargetPanelDialog | fehlt | siehe M-26 | S |
| 3 | K-27 | Fehlerereignis (für Protokoll) | fehlt | siehe K-105 | S |
| 3 | K-53 | Symbolischen Link anlegen | fehlt | siehe A-16 | S |
| 3 | K-10 | Fertige Aufträge aufräumen | fehlt | Erledigte entfernen fehlt (Liste wächst) | S |
| 3 | E-02 | Gruppen | fehlt | Gruppenrahmen fehlen | S |
| 3 | E-06 | Vorschau | fehlt | Vorschau fehlt | S |
| 3 | E-10 | Ordnernamen fett / Dateinamen fett | fehlt | Fett-Optionen fehlen | S |
| 3 | E-11 | Schrift zurücksetzen | fehlt | „Schrift zurücksetzen“ fehlt | S |
| 3 | E-13 | Gruppe „Anordnung“ – Dateifenster | fehlt | siehe F-10 | L |
| 3 | E-15 | Mittelsteg anzeigen | fehlt | Mittelsteg ein/aus fehlt | M |
| 3 | E-16 | Mittlere Knöpfe | fehlt | Knopfgröße fehlt | S |
| 3 | E-17 | Gruppe „Kopf- und Fußzeilen“ – Pfadzeilen | fehlt | Pfadzeilen ein/aus fehlt | S |
| 3 | E-19 | Spaltenköpfe | fehlt | Spaltenköpfe ein/aus fehlt | S |
| 3 | E-21 | Fußzeilen | fehlt | Fußzeilen ein/aus fehlt | S |
| 3 | E-22 | Frei-Anzeige | fehlt | Frei-Anzeige-Ort fehlt | S |
| 3 | E-24 | Gruppe „Schnellfilter“ | fehlt | Schnellfilter-Verhalten fehlt | S |
| 3 | E-26 | Gruppe „Texteditor“ | fehlt | Editor-Wahl fehlt | S |
| 3 | E-27 | Gruppe „Terminal für Agenten“ (nur macOS) | fehlt | Terminal/iTerm2-Wahl fehlt | S |
| 3 | E-28 | Gruppe „Agent-Parameter“ | fehlt | Agent-Parameter fehlen | S |
| 3 | E-29 | Gruppe „Experimentell“ | fehlt | siehe F-24 | S |
| 3 | F-45 | Höhen-Timer | fehlt | siehe F-24 | S |
| 3 | F-46 | Cache-Leerlauf-Timer | fehlt | keine Leerlauf-Cachepflege | S |
| 3 | F-47 | Seitenleisten-Timer | fehlt | siehe F-111 | S |
| 3 | H-15 | Cache-Pflege einplanen (_schedule_cache_maintenance) | fehlt | siehe F-46 | S |
| 3 | H-16 | Cache-Pflege anhalten (_pause_cache_maintenance) | fehlt | siehe F-46 | S |
| 3 | H-17 | Cache-Pflege starten (_start_cache_maintenance) | fehlt | siehe F-46 | S |
| 3 | H-18 | Cache-Pflege fertig (_cache_maintenance_done) | fehlt | siehe F-46 | S |
| 3 | H-19 | Fensterzustand geändert (changeEvent) | fehlt | siehe F-46 | S |
| 3 | K-78 | Leerlauf-Pflege | fehlt | siehe F-46 | S |
| 3 | K-103 | SMB-Lesezeichen (nur Linux) | fehlt | nur Linux | S |
| 3 | K-104 | NAS verbinden | fehlt | nur Linux | S |
| 3 | K-105 | Fehlerprotokoll `error_logging` (Standard: false) | fehlt | Fehlerprotokoll fehlt | M |
| 3 | K-106 | Format | fehlt | siehe K-105 | S |
| 3 | K-107 | Aufbewahrung max. fünf Tage | fehlt | siehe K-105 | S |
| 3 | K-108 | Sicherheitsregeln Protokoll | fehlt | siehe K-105 | S |
| 3 | K-86 | Fehlerprotokoll-Ordner | fehlt | siehe K-105 | S |
| 3 | K-116 | Kommandozeile | fehlt | nur `--selbsttest`; `--left`/`--right`/`--selftest` fehlen | S |
| 3 | F-01 | Startreihenfolge (Konstruktor) | teilweise | Startablauf vorhanden; ohne mittleres Panel, Fehlerprotokoll, Spalten-Migrationen | M |
| 3 | F-02 | Grundaufbau des Fensterinhalts | teilweise | nur 2 Panels, eigene Ränder/Hüllen, kein Seitenleisten-Splitter | M |
| 3 | F-05 | Signalverdrahtung je Panel | teilweise | ohne Drop-in-Ordner und Filter-Merken | S |
| 3 | F-07 | Fenstergeometrie laden/speichern | teilweise | x/y/B/H nur im Normalzustand; Startgröße 1100×700 statt 1280×760 | S |
| 3 | F-08 | Fensterereignisse, die das Layout anstoßen | teilweise | Anordnung bei Größenänderung ja; Entprellung/Bildschirmwechsel fehlen | S |
| 3 | F-12 | Splitter neu aufbauen (_rebuild_split) | teilweise | Mittelleiste fest zwischen den Seiten; Ein/Aus und 1/3 Panels fehlen | M |
| 3 | F-20 | Grenzwerte für die Anordnung (_layout_width_thresholds) | teilweise | gleiche Formel, PB rechnet aber die Seitenleistenbreite in die Grenze ein (Python nicht) | S |
| 3 | F-28 | Layout-Knopf Beschriftung (_update_layout_button) | teilweise | Tooltip „Dateiseiten untereinander/nebeneinander anzeigen“ statt „Untereinander/Nebeneinander anzeigen“, Zeichen statt SVG | S |
| 3 | F-50 | Schlüssel je Anordnung | teilweise | Teilung als Anteil 0,15–0,85 (quer/hoch getrennt) statt Pixelgrößen; kein 3er-Wert | S |
| 3 | F-51 | Gültigkeitsprüfung | teilweise | Bereichsprüfung statt „Ganzzahlen > 0“ | S |
| 3 | F-52 | Gespeicherte Größen holen (_saved_panel_sizes) | teilweise | siehe F-50 | S |
| 3 | F-53 | Aktuelle Größen speichern (_save_current_splitter_sizes) | teilweise | gespeichert beim Loslassen, nicht vor Anordnungswechsel | S |
| 3 | F-26 | Aktions-Abstand und Mindestbreite (_fit_action_spacing) | teilweise | feste Abstände (6/14 px); kein Zusammenschieben auf 0–5 px, Mindestbreite fest 560 | S |
| 3 | F-61 | Lagewort eines Panels (_panel_position_adjective) | teilweise | Lagewort nur im Sternmenü-Eintrag | S |
| 3 | F-62 | Beschriftung der Hauptknöpfe (_update_primary_action_labels) | teilweise | Papierkorb-Tooltip „In den Papierkorb“ statt „Papierkorb · Auswahl des aktiven Panels · ohne Rückfrage · nur Mausbedienung“ | S |
| 3 | F-64 | Tooltip Lesezeichen-Knopf (_update_places_button) | teilweise | Tooltip ohne „· aktive Dateiseite {Lage}“ | S |
| 3 | F-32 | Funktionsleiste Inhalt | teilweise | Texte gleich, Tooltips abweichend (z. B. „Im Texteditor öffnen (ohne Datei: neuer Text)“ statt „Editieren · nur Mausbedienung“) | S |
| 3 | F-33 | Umbruch-Regel der Funktionsleiste (ButtonBar.reflow) | teilweise | PB: starr 3+3, wenn Knopf < 118 px; Python: Fließumbruch nach Textbreite mit Restverteilung | S |
| 3 | F-68 | Prozent und Fortschrittsbalken | teilweise | Prozent ja, kein Fortschrittsbalken | S |
| 3 | F-69 | Restzeit und Geschwindigkeit | teilweise | Restzeit ja, Tempo fehlt | S |
| 3 | P-02 | Pfadkopf-Layout | teilweise | Maße abweichend (selbst gezeichnet) | S |
| 3 | P-06 | Pfadkopf-Farben | teilweise | Rahmen doppelte 1-px-Linie statt 2 px mit Radius 4 | S |
| 3 | P-10 | Spaltenkopf-Aussehen | teilweise | eigene Optik | S |
| 3 | P-19 | Standardbreiten und Grenzen | teilweise | Mindestbreite 36 statt 56 px | S |
| 3 | P-20 | Ziehgriff an Spaltengrenzen | teilweise | Trefferzone 5 statt 6 px; Grenze Name/Art ändert nur Art | S |
| 3 | P-31 | Sortierspalten | teilweise | Art-Gruppe „app“ fehlt; Datum nach btime | S |
| 3 | P-37 | Textfarben je Zeile | teilweise | Symlinks in Akzentfarbe fehlen | S |
| 3 | P-38 | Hintergründe | teilweise | keine abwechselnden Zeilenfarben, kein Raster | S |
| 3 | P-41 | Fettschrift | teilweise | Ordner immer fett; Optionen fehlen | S |
| 3 | P-53 | Aktiv/Inaktiv | teilweise | inaktive Seite zeigt Umriss-Cursor (Python: keinen) | S |
| 3 | P-57 | Aktionsumfang (Auswahl für Befehle) | teilweise | PB fragt bei unsichtbaren Korbeinträgen nach („Auch nicht sichtbare Einträge?“), Python nicht | S |
| 3 | P-58 | Marken-Pflege von außen | teilweise | Umbenennen zieht Marke mit; Entmarkieren erst nach Auftragsende fehlt | S |
| 3 | P-70 | Fehler beim Lesen eines Ordners | teilweise | eigene Fehlertexte statt „Fehler: {Systemtext}“ | S |
| 3 | P-76 | Filter setzen | teilweise | PB behält ausgeblendete Marken (Python entfernt sie) | S |
| 3 | M-27 | Orte-Knopf: Tooltip und Lage (_update_places_button) | teilweise | siehe F-64 | S |
| 3 | M-32 | Lesezeichen setzen (_add_bookmark) | teilweise | vorhanden; Statusmeldung fehlt | S |
| 3 | M-34 | Lesezeichen per Ablegen auf die Seitenleiste (_add_bookmark_path) | teilweise | Doppelprüfung fehlt | S |
| 3 | F-48 | Rückkehr in die App | teilweise | Neulesen bei App-Aktivierung ja (Python: sofortiger Abgleich); Filter-Modus „leave“ fehlt | S |
| 3 | S-03 | Gruppen und Reihenfolge | teilweise | Gruppe „Netzwerk“ fehlt; Cloud bei Orte | S |
| 3 | S-04 | Eintragsbeschriftung und Tooltip | teilweise | Präfixe ⛁/★ statt U+26C3/U+2605/U+2601; Tooltip mit Pfad fehlt | S |
| 3 | S-13 | Favorit per Drop anlegen | teilweise | Doppelprüfung fehlt | S |
| 3 | S-22 | Einfluss auf Mindestbreite des Hauptfensters | teilweise | PB nutzt volle Leistenbreite | S |
| 3 | S-24 | Frei-Anzeige in der Leiste | teilweise | PB immer in der Leiste „Frei x / y“; Python nur bei ausgeblendeten Fußzeilen und Einstellung „Seitenleiste“, Text „Frei x/y“ | S |
| 3 | S-25 | Leiste ausblenden leert Filter | teilweise | Filterfeld verschwindet mit; Leeren der Filter nicht gefunden | S |
| 3 | S-26 | Filterfeld | teilweise | Platzhalter ja; Löschknopf und Tooltip fehlen | S |
| 3 | A-13 | Auftrag annehmen (_add_task) | teilweise | Korb wird beim Start statt nach Auftragsende geleert | S |
| 3 | A-14 | Neue Datei / Neuer Ordner (_create_entry) | teilweise | Vorgaben „Neuer Ordner“/„Neue Datei.txt“ (Python leer), Titel mit Aktion statt „SimpliNC“ | S |
| 3 | A-25 | Ort aktivieren (_activate_place) | teilweise | Netzwerk-URI-Orte fehlen | S |
| 3 | A-27 | Konflikt-Warteschlange (_queue_conflict, _next_conflict) | teilweise | PB-Konfliktdialog modal (Python nicht modal) | S |
| 3 | A-29 | Pfad in Zwischenablage (_copy_path_to_clipboard) | teilweise | Statusmeldung „Pfad kopiert: …“ fehlt | S |
| 3 | D-01 | Namensprüfung (name_error) | teilweise | PB strenger (auch „:“, > 255, Randleerzeichen), Texte abweichend | S |
| 3 | D-02 | NameInputDialog | teilweise | Titel mit Aktion statt „SimpliNC“, Vorgaben abweichend | S |
| 3 | D-07 | ConflictDialog – Vergleichstabelle (nur „exists“) | teilweise | zwei Felder „Neu (Quelle)“/„Vorhanden (Ziel)“ statt Tabelle „Zu übertragen“/„Vorhanden im Ziel“ | S |
| 3 | D-09 | ConflictDialog – Variante „trash_fallback“ | teilweise | Sammelfrage „Endgültig löschen?“ statt Frage je Eintrag; „Papierkorb erneut versuchen“ fehlt | S |
| 3 | K-47 | Papierkorb gescheitert | teilweise | siehe D-09 | S |
| 3 | K-49 | Papierkorb-Ausweichweg | teilweise | PB fragt direkt nach endgültigem Löschen | S |
| 3 | K-55 | Öffnen / Editor | teilweise | Editor-Einstellung fehlt | S |
| 3 | K-57 | Packen nur als ZIP | teilweise | „Stärker“ statt „Klein“ | S |
| 3 | K-60 | Packen: Einträge schreiben | teilweise | Links werden nicht gepackt (Problemmeldung) | S |
| 3 | K-65 | Entpacken: Ordner | teilweise | Ordnerkonflikt entfällt durch neuen Unterordner | S |
| 3 | K-67 | Entpacken: Symlinks | teilweise | ZIP-Links übersprungen; TAR-Links ungeprüft | S |
| 3 | K-69 | TAR auspacken | teilweise | ungeprüft mit Links | S |
| 3 | K-05 | Zustände (Texte wörtlich) | teilweise | „zählt“, „wartet auf Antwort“, „fehlgeschlagen“ fehlen | S |
| 3 | K-12 | Fortschrittsdaten | teilweise | Tempo fehlt | S |
| 3 | K-14 | Tempo und Restzeit | teilweise | Tempo fehlt | S |
| 3 | K-15 | Quelltext der Anzeige | teilweise | alle Quellen im Textfeld statt „… und N weitere“ | S |
| 3 | F-72 | Einstellungen öffnen (_open_settings) | teilweise | PB-Fenster wirkt sofort, ohne Abbrechen/Speichern | S |
| 3 | E-04 | Knöpfe | teilweise | nur „Schließen“ | S |
| 3 | E-07 | Gruppe „Schrift“ – Systemschrift verwenden | teilweise | „System“ als Listeneintrag | S |
| 3 | E-08 | Schriftart | teilweise | nur Avenir Next/Menlo/Verdana statt aller Systemschriften | S |
| 3 | E-09 | Schriftgröße | teilweise | Drehfeld 10–22 statt Liste „Systemgröße, 10 pt … 22 pt“ | S |
| 3 | E-12 | Gruppe „Dateiliste“ | teilweise | nur „Bequemer Zeilenabstand“; Ordner hervorheben, Kompakt fehlen | S |
| 3 | E-18 | Pfad in Titelleiste | teilweise | Pfad steht immer im Titel | S |
| 3 | E-23 | Gruppe „Seitenleiste“ | teilweise | „Seitenleiste zeigen“ ja; Leisten-Schrift fehlt | S |
| 3 | E-30 | Rückgabewerte | teilweise | siehe Schlüsseltabelle | S |
| 3 | F-43 | Geometrie-Timer | teilweise | Geometrie nur beim Beenden gespeichert | S |
| 3 | H-03 | App-Zustand gewechselt (_application_state_changed) | teilweise | siehe F-48 | S |
| 3 | H-09 | Auftrag beendet – Schritt 1 (Umbenennen, Konfliktdialog, Folgeauftrag) | teilweise | Umbenennen zieht Marke mit; Rest nicht belegt | S |
| 3 | H-11 | Auftrag beendet – Schritt 3 (Markierungen) | teilweise | PB leert Korb beim Start | S |
| 3 | H-20 | Geometrie wiederherstellen (_restore_geometry) | teilweise | siehe F-07 | S |
| 3 | H-21 | Geometrie speichern (_save_geometry) | teilweise | siehe F-43 | S |
| 3 | H-24 | Fenster verschoben (moveEvent) | teilweise | siehe F-43 | S |
| 3 | H-25 | Schließen bei laufenden Aufträgen (closeEvent) | teilweise | drei Wahlen vorhanden, Texte abweichend | S |
| 3 | K-76 | Speichern | teilweise | 300 ms statt 100 ms | S |
| 3 | K-77 | Größengrenzen | teilweise | 3000 Ordner/100 MiB statt 60 Tage/256 Ordner/300 000 Einträge | S |
| 3 | D-23 | Programm-Palette | teilweise | teilweise über NSApp-Erscheinung | S |
| 3 | D-24 | Stylesheet (vollständig, p = Schemafarben) | teilweise | selbst gezeichnet, nur teilweise nachgebildet | L |
| 3 | D-25 | Programmschrift | teilweise | „System“ = Helvetica Neue statt Systemschrift | S |
| 3 | K-87 | Öffnen-Befehle | teilweise | Editor-Einstellung fehlt | S |
| 3 | K-93 | Standardorte | teilweise | Reihenfolge abweichend | S |
| 3 | K-114 | Standardwerte (vollständig) | teilweise | eigene Schlüssel, viele fehlen (Tabelle Abschnitt 7) | S |
| 3 | K-122 | Bundle-Eigenschaften | teilweise | bewusst „SimpliNC PB“; App-Icon fehlt | S |
