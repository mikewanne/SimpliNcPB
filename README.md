<p align="center">
  <img src="docs/screenshots/icon.png" alt="SimpliNC PB Icon" width="128" height="128">
</p>

<h1 align="center">SimpliNC PB</h1>

<p align="center">
  <strong>Ultraleichter, nativer Zweispalten-Dateimanager in PureBasic 6.50 (C-Backend)</strong><br>
  <em>Zwei oder drei Dateifenster · eingebaute Vorschau mit PDF-Zoom · Archive wie Ordner · Git-Stand · nur 3,8 MB, 0 externe Bibliotheken</em>
</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/macOS-arm64%20(Apple%20Silicon)-0ea5e9">
  <img alt="Linux" src="https://img.shields.io/badge/Linux-vorbereitet%2C%20ungetestet-94a3b8">
  <img alt="Language" src="https://img.shields.io/badge/PureBasic-6.50%20C--Backend-2563eb">
  <img alt="Bundle Size" src="https://img.shields.io/badge/App-3.8%20MB-22c55e">
  <img alt="Collaboration" src="https://img.shields.io/badge/Entstehung-Mensch%20%2B%20KI-8b5cf6">
  <img alt="License" src="https://img.shields.io/badge/Lizenz-MIT-f59e0b">
</p>

> **Hinweis zur Entstehung:** Dieses Projekt ist in enger **Zusammenarbeit mit KI-Assistenten** entstanden (Idee, Anforderungen, Bedienung, Praxistests und Abnahme durch **mikewanne** · Quelltext, PureBasic-/macOS-Umsetzung, Tests und Reviews mithilfe von KI). Transparenz ist mir wichtig – ich möchte mich nicht mit Code schmücken, den ich nicht alleine geschrieben habe.

## Das Wichtigste auf einen Blick

- 👀 **Vorschau mit der Leertaste:** Bilder, PDF, Text, Hex, Archive und Ordner – mit Zoom, Drucken und auf Wunsch im eigenen Fenster.
- 📦 **Archive wie Ordner öffnen:** `Enter` auf ZIP, 7z oder TAR, hineinschauen, einzelne Dateien herauskopieren.
- 🪟 **Zwei Dateifenster nebeneinander oder bis zu drei untereinander**; passt sich Hochkant-Monitoren an.
- 🛡️ **Sicher kopieren:** nichts wird still überschrieben, beim Verschieben wird zurückgelesen und verglichen.
- 🌿 **Git-Stand** in der Fußzeile, 🎨 **fünf Farbschemata** plus System-Automatik, eigene Knöpfe und Symbole.
- 🪶 **3,8 MB, 4 Dateien, keine fremden Bibliotheken.**

> **Stand 0.5.2:** läuft auf macOS mit Apple Silicon. Linux ist vorbereitet, aber noch nie dort übersetzt.

---

## Warum PureBasic statt Python / Qt oder Electron?

**SimpliNC PB** ist der direkte native Nachbau des ursprünglich in Python/PySide6 geschriebenen Dateimanagers **SimpliNC** – mit identischem Funktionskonzept, gemessen auf demselben Apple-Silicon-Mac (macOS 27 arm64). Größe, Speicher, Start, Build und Zeichnen sind am 22.12.2026 mit 0.5.2 gemessen, der Kopierdurchsatz am 21.12.2026 mit 0.4.11:

| Messwert (echte Messung auf Apple Silicon) | PureBasic 6.50 (`SimpliNC PB`) | Python / PySide6 (`SimpliNC`) | Vorteil |
|---|---:|---:|---|
| **Fertige App (.app-Bundle)** | **3,8 MB** (Binary 3,4 MB + Icon) | 101,5 MB (PyInstaller + Qt6) | **rund 27× kleiner** |
| **Dateien im App-Bundle** | **4 Dateien** (0 fremde Libs) | 251 Dateien | **63× weniger Dateien** |
| **Entwicklungsumgebung** | PureBasic.app (~85 MB) | `.venv` **1,2 GB** | **14× schlanker** |
| **Speicherverbrauch (Physical Footprint, nach gut 20 s)** | 115–126 MB | 118–150 MB | etwa gleich |
| **Start bis sichtbares Fenster** | **0,22 – 0,25 s** | 0,48 – 0,57 s | **rund 2× schneller** |
| **Komplett-Build (.app signiert)** | **unter 1 s** | ~15 – 45 s (PyInstaller) | **deutlich schneller** |
| **Dateiliste zeichnen (1.000 Einträge)** | **4,4 ms** (Retina) | Qt `QTableView` | nicht verglichen |
| **Kopierdurchsatz (NVMe/SSD)** | **252 – 366 MB/s** (POSIX, kein GIL) | ~200 – 320 MB/s | **volle Disk-Speed** |

> Je vier Starts im Wechsel, gleiche Ordner und gleiche Fenstergröße (1280 × 792), wiederholte Starts ohne Neustart des Macs. Gleich nach dem Start belegt die PureBasic-App für einige Sekunden rund 250 MB, weil macOS dann Grafikspeicher vorhält.

> 📄 **Ausführlicher 3-seitiger Praxisvergleich (Programmieren, Größe, Geschwindigkeit, Portabilität) als PDF (Stand 0.4.11, Speicher- und Startwerte dort überholt):**  
> **[docs/Vergleich-PureBasic-vs-Python.pdf](docs/Vergleich-PureBasic-vs-Python.pdf)**

---

## Ansichten: Querformat & Hochformat

### Querformat (Nebeneinander) – mit klickbarer Fortschritts-Pille in der Titelleiste
Zwei Dateifenster nebeneinander, Seitenleiste mit Laufwerken/Favoriten/Schnellfilter, Mittelsteg mit Direktaktionen und eine **klickbare Fortschritts-Pille rechts in der Fenstertitelleiste**, sobald Hintergrundaufträge laufen:

![SimpliNC PB Querformat mit Titelleisten-Pille](docs/screenshots/simplinc-pb-nebeneinander.png)

### Hochformat (Untereinander, automatische Umschaltung)
Wird das Fenster schmaler (z. B. halber Bildschirm oder Hochkant-Monitor), schaltet **SimpliNC PB** auf Wunsch automatisch auf gestapelte Dateifenster um – abschaltbar in den Einstellungen (*Einstellungen → Fenster*). Untereinander sind auch **drei Dateifenster** möglich. Mit **dynamischen Fensterhöhen** gibt ein kürzerer Ordner überschüssigen Platz automatisch an das volle Fenster ab, und die untere Knopfleiste bleibt kompakt einzeilig:

![SimpliNC PB Hochformat gestapelt](docs/screenshots/simplinc-pb-untereinander.png)

---

## Vorschau mit Zoom

Die **Leertaste** (oder `F3`) zeigt die Datei unter dem Cursor: Bilder, PDF, Text und Code, Hex, Archiv- und Ordnerinhalt. Mit `↑`/`↓` geht es zur nächsten Datei, mit `←`/`→` durch die Seiten eines PDF.

- **Vergrößern:** Knöpfe `−` / `+`, `Einpassen` und `Breite`, zwei Finger auf dem Trackpad spreizen, `Cmd` + Mausrad oder die Tasten `+` `−` `0`. PDF-Seiten werden dabei neu und scharf gezeichnet.
- **Eigenes Fenster:** ein Klick auf den gleichnamigen Knopf, zurück mit „Ins Hauptfenster“. Dieselbe Wahl steht unter *Einstellungen → Fenster → Dateivorschau*.
- **Öffnen, als Kopie speichern, drucken** direkt aus der Vorschau.

![SimpliNC PB Vorschau eines PDF](docs/screenshots/simplinc-pb-vorschau.png)

---

## Kopieren im Hintergrund & Warteschlange

Alle Dateiaktionen (**Kopieren, Verschieben, Packen, Auspacken**) laufen **standardmäßig immer im Hintergrund** – kein modales Fenster blockiert deine Arbeit.

- Oben rechts in der **Titelleiste** zeigt die klickbare Pille live Prozent, `MB/s`, Restzeit und wartende Aufträge (`Kopieren 64 % · 279 MB/s · noch 15 s · +1 ▾`).
- **Ein Klick auf die Pille** öffnet das kompakte, nichtmodale **Aufträge & Fortschritt**-Fenster mit automatischer Höhenanpassung:
- Weitere Kopier- oder Verschiebeaufträge lassen sich jederzeit per Drag & Drop oder Knopfdruck **anhängen** – sie reihen sich sauber als **„Wartet in Warteschlange“** ein und starten automatisch nacheinander.
- Ein Klick auf **„Im Hintergrund“** blendet den Dialog wieder aus – zurück bleibt nur die aktive Anzeige in der Titelleiste.

<p align="center">
  <img src="docs/screenshots/simplinc-pb-kopieren.png" alt="SimpliNC PB Kopier- und Warteschlangendialog" width="660">
</p>

---

## 5 Farbschemata (Themes) + System-Automatik

Neben **Dunkel** (oben) und **System (hell/dunkel automatisch)** bringt SimpliNC PB vier weitere, kontrastreiche Themes mit:

| Hell (`light`) | Gruvbox (`gruvbox`) |
|---|---|
| ![Hell](docs/screenshots/simplinc-pb-theme-light.png) | ![Gruvbox](docs/screenshots/simplinc-pb-theme-gruvbox.png) |
| **Tokyo Night (`tokyo-night`)** | **Dracula (`dracula`)** |
| ![Tokyo Night](docs/screenshots/simplinc-pb-theme-tokyonight.png) | ![Dracula](docs/screenshots/simplinc-pb-theme-dracula.png) |

---

## Portierbarkeit auf Linux (und Windows)

PureBasic 6.50 übersetzt denselben Quelltext nativ für **macOS (arm64/x64)**, **Linux (x64/arm64, GTK3/Qt)** und **Windows (x64/x86)** – jeweils in eine einzelne, kleine, abhängigkeitsfreie Binärdatei (~3 MB).

**SimpliNC PB** ist dafür in Schichten getrennt. **Stand 0.5.2: Linux ist vorbereitet, aber ungetestet** – der Linux-Teil wurde noch nie unter Linux übersetzt, geprüft ist nur die PureBasic-Syntax auf dem Mac. Eine Linux-App gibt es also noch nicht; zu Windows gibt es keine Vorbereitung.

| Schicht | Ordner | Stand |
|---|---|---|
| **Kern & Logik** | `src/kern/*.pbi`, `src/werkzeugkasten.pbi` | Sortierung, Filter, Layout-Rechnung, Einstellungen, SQLite-Cache, Hintergrund-Leser, Warteschlange, Kopiermotor, Archive, Git, Ordnergrößen – weitgehend plattformunabhängig |
| **Gezeichnete Oberfläche** | `src/ui/*.pbi` | selbst gezeichnete Listen, Seitenleiste, Knöpfe und Symbole, Themes, Dialoge, Auftragsfenster |
| **Plattform-Brücke** | `src/plattform/` | macOS: `posix.pbi`, `mac.pbi`. Für Linux vorbereitet: `posix_linux.pbi` (Systemaufrufe, FreeDesktop-Papierkorb) und `linux.pbi` |

---

## Funktionsumfang im Überblick

- **Sicherer Kopiermotor (`src/kern/auftraege.pbi`):** Exklusives Anlegen von Zwischendateien (`O_EXCL`), `RENAME_EXCL` (`renamex_np`), CRC32-Rückleseprüfung beim Verschieben, Absturz-Journal, Konflikt- und Fehlerdialoge – keine Datei wird still überschrieben.
- **Eingebaute Vorschau (`Leertaste`/`F3`):** Bilder, PDF, Text/Code, Hex, Archiv- und Ordnerinhalt im Farbschema der App; folgt mit `↑`/`↓` dem Cursor, `←`/`→` blättert im PDF, Zoom per Knopf, Trackpad, Mausrad oder Taste. Erscheint über allen Dateifenstern, an der Stelle eines Dateifensters oder als eigenes Fenster und kann Dateien öffnen, als Kopie speichern und drucken.
- **Bis zu drei Dateifenster untereinander**, Höhe auf Wunsch nach Dateianzahl; von Hand gezogene Höhen gelten bis zum nächsten Ordnerwechsel.
- **Natives macOS Drag & Drop:** Eigene `NSDraggingSession` direkt aus dem `CanvasGadget` mit Dateinamen-Vorschaukarte – zwischen den Fenstern (Verschieben, mit `Option` Kopieren), in Ordner/`..`, in die Seitenleiste oder nach außen in den Finder (nur Kopieren). Beim Ziehen zeigen ein Zielrahmen und „Verschieben/Kopieren nach …“, wohin abgelegt wird; nach 1 s Verweilen springt der Ordner auf (Einstellung). Dateien aus Archiven lassen sich nur innerhalb der App ziehen.
- **Archive:** Packen (ZIP) und Auspacken (ZIP mit Zip-Slip- und Symlink-Schutz, 7z, TAR, RAR mit `7zz`). ZIP, 7z, TAR, tar.gz und tar.bz2 lassen sich mit `Enter` wie ein Ordner öffnen – nur lesend: ansehen, öffnen, herauskopieren (abschaltbar).
- **Git-Stand in der Fußzeile:** Zweig und offene Änderungen, Menü für `fetch`, `pull --ff-only` und `stash` (abschaltbar).
- **Ordnergrößen:** auf Wunsch im Hintergrund gezählt (ab Werk aus).
- **Eigene Optik:** selbst gezeichnete Knöpfe und Vektorsymbole in den Farben des Schemas; echte Datei- und Programmsymbole vom System (abschaltbar).
- **Seitenleiste & Filter:** Laufwerke (`/Volumes`), Orte, Favoriten, Speicherplatz-Anzeige, NFC-normalisierter Live-Filter (findet Umlaute zuverlässig auf APFS).
- **Bedienung:** Maus (Umschalt+Klick/Ziehen-Markierungskorb, erster Klick in inaktives Fenster wirkt sofort), Tastatur (Pfeile, `Enter`, `Rücktaste`, `Tab`), Kontextmenü inkl. „Rückgängig“ für die letzte Verschiebung, Symlink, Paketinhalt und Terminal-/iTerm2-Start.
- **Getestet:** **204 PureUnit-Unit-Tests** + automatischer **GUI-Selbsttest** (`./tests/selbsttest.sh`).

---

## Bauen & Testen (macOS)

Voraussetzung: **PureBasic 6.50** (`/Applications/PureBasic.app`) und Xcode Command Line Tools.

```bash
# Fertige App bauen (inkl. Retina -da, Icon, Info.plist & ad-hoc Signatur, unter 1 s)
./build.sh

# Starten
open "./SimpliNC PB.app"

# Alle 204 PureUnit-Tests ausführen (laufen isoliert in Wegwerf-Ordnern)
for f in tests/test_*.pb; do pb test "$f"; done

# Vollständiger GUI-Selbsttest (158 Prüfungen)
./tests/selbsttest.sh
```

> **Direkt mit `pbcompiler`:** `pbcompiler -t -da -o "build/SimpliNC PB.app" simplinc_pb.pb` (UTF-8-BOM der Quelldateien beibehalten).

---

## Projektstruktur

```text
simplinc_pb.pb                  Hauptprogramm: Fenster, Layout, Ereignisse, Drag&Drop, Selbsttest
simplinc_pb.info.plist          macOS Info.plist (App-Icon & Ordner-Zugriffstexte)
build.sh                        Build-Skript (Compile, Icon, Info.plist, Signatur)
assets/                         Vektor-Icon (SVG) und macOS-App-Icon (.icns)
docs/                           Screenshots & 3-seitiger PDF-Vergleich PureBasic vs. Python
src/
  werkzeugkasten.pbi            Grundfunktionen (Min/Max/Clamp, Split/Join, StartsWith …)
  kern/                         Einträge, Sortierung, Filter, Layout-Rechnung, Einstellungen,
                                SQLite-Cache, Hintergrund-Leser, sicherer Kopiermotor,
                                Archive, Git, Ordnergrößen
  plattform/                    POSIX-Systemschicht & macOS/Cocoa-Brücke; Linux vorbereitet, ungetestet
  ui/                           Themes, Knöpfe, Symbole, Dateiliste, Seitenleiste, Dialoge, Auftragsfenster, Kontextmenü
tests/                          204 PureUnit-Tests + GUI-Selbsttest
```

## Entstehung & Zusammenarbeit mit KI

**SimpliNC PB** wurde nicht „im Alleingang von Hand“ programmiert, sondern gezielt als **Mensch-KI-Projekt** umgesetzt:

- **Mensch (`mikewanne`):** Idee, Anforderungen aus dem eigenen Alltag, Design- und Bedienentscheidungen, echtes Durchtesten auf macOS, Fehlerberichte mit Screenshots und die finale Abnahme jeder Version.
- **KI-Assistenten:** Umsetzung des PureBasic-6.50-Quelltexts, macOS/Cocoa- und POSIX-Anbindung, automatisierte PureUnit- und GUI-Selbsttests sowie Architektur- und Sicherheits-Reviews (u. a. mit Claude, Gemini und DeepSeek als Zweitmeinung).

Gerade das zeigt, was heute mit moderner KI-Unterstützung und einer kompakten, nativen Sprache wie **PureBasic** möglich ist: ein schneller, ressourcenschonender 3,8-MB-Dateimanager statt eines 100-MB-Skriptpakets.

## Lizenz

Freie Open-Source-Software unter der **[MIT-Lizenz](LICENSE)** – © 2026 **mikewanne** (entwickelt in Zusammenarbeit mit KI-Assistenten).
