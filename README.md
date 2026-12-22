<p align="center">
  <img src="docs/screenshots/icon.png" alt="SimpliNC PB Icon" width="128" height="128">
</p>

<h1 align="center">SimpliNC PB</h1>

<p align="center">
  <strong>Ultraleichter, nativer Zweispalten-Dateimanager in PureBasic 6.50 (C-Backend)</strong><br>
  <em>Nur 3,3 MB kompiliert · 4 Dateien im App-Bundle · 0 externe Bibliotheken · 366 MB/s Kopierdurchsatz · Portierbar auf Linux</em>
</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/macOS-arm64%20(Apple%20Silicon)-0ea5e9">
  <img alt="Linux" src="https://img.shields.io/badge/Linux-GTK3%2FQt%20portierbar-10b981">
  <img alt="Language" src="https://img.shields.io/badge/PureBasic-6.50%20C--Backend-2563eb">
  <img alt="Bundle Size" src="https://img.shields.io/badge/Kompiliert-3.32%20MB-22c55e">
  <img alt="Collaboration" src="https://img.shields.io/badge/Entstehung-Mensch%20%2B%20KI-8b5cf6">
  <img alt="License" src="https://img.shields.io/badge/Lizenz-MIT-f59e0b">
</p>

> **Hinweis zur Entstehung:** Dieses Projekt ist in enger **Zusammenarbeit mit KI-Assistenten** entstanden (Idee, Anforderungen, Bedienung, Praxistests und Abnahme durch **mikewanne** · Quelltext, PureBasic-/macOS-Umsetzung, Tests und Reviews mithilfe von KI). Transparenz ist mir wichtig – ich möchte mich nicht mit Code schmücken, den ich nicht alleine geschrieben habe.

---

## Warum PureBasic statt Python / Qt oder Electron?

**SimpliNC PB** ist der direkte native Nachbau des ursprünglich in Python/PySide6 geschriebenen Dateimanagers **SimpliNC** – mit identischem Funktionskonzept, gemessen auf demselben Apple-Silicon-Mac (macOS 27 arm64). Der Unterschied ist im Alltag sofort spürbar:

| Messwert (echte Messung auf Apple Silicon) | PureBasic 6.50 (`SimpliNC PB`) | Python / PySide6 (`SimpliNC`) | Vorteil |
|---|---:|---:|---|
| **Fertige App (.app-Bundle)** | **3,32 MB** (Binary 3,0 MB + Icon) | 96,78 MB (PyInstaller + Qt6) | **29× kleiner** |
| **Dateien im App-Bundle** | **4 Dateien** (0 fremde Libs) | 316 Dateien | **79× weniger Dateien** |
| **Entwicklungsumgebung** | PureBasic.app (~85 MB) | `.venv` **1,2 GB** | **14× schlanker** |
| **Speicherverbrauch (Physical Footprint)** | **99,3 MB** | 164,1 MB | **−40 % RAM** |
| **Kaltstart bis sichtbares Fenster** | **0,05 – 0,24 s** | 0,45 – 0,59 s | **~3–5× schneller** |
| **Komplett-Build (.app signiert)** | **0,59 s** (`pb check` < 0,3 s) | ~15 – 45 s (PyInstaller) | **bis 50× schneller** |
| **Dateiliste zeichnen (1.000 Einträge)** | **3,3 ms** (~300 FPS, Retina) | Qt `QTableView` | **butterweich** |
| **Kopierdurchsatz (NVMe/SSD)** | **252 – 366 MB/s** (POSIX, kein GIL) | ~200 – 320 MB/s | **volle Disk-Speed** |

> 📄 **Ausführlicher 3-seitiger Praxisvergleich (Programmieren, Größe, Geschwindigkeit, Portabilität) als PDF:**  
> **[docs/Vergleich-PureBasic-vs-Python.pdf](docs/Vergleich-PureBasic-vs-Python.pdf)**

---

## Ansichten: Querformat & Hochformat

### Querformat (Nebeneinander) – mit klickbarer Fortschritts-Pille in der Titelleiste
Zwei Dateifenster nebeneinander, Seitenleiste mit Laufwerken/Favoriten/Schnellfilter, Mittelsteg mit Direktaktionen und eine **klickbare Fortschritts-Pille rechts in der Fenstertitelleiste**, sobald Hintergrundaufträge laufen:

![SimpliNC PB Querformat mit Titelleisten-Pille](docs/screenshots/simplinc-pb-nebeneinander.png)

### Hochformat (Untereinander, automatische Umschaltung)
Wird das Fenster schmaler (z. B. halber Bildschirm oder Hochkant-Monitor), schaltet **SimpliNC PB** auf Wunsch automatisch auf gestapelte Dateifenster um – abschaltbar in den Einstellungen (*Einstellungen → Fenster*). Mit **dynamischen Fensterhöhen** gibt ein kürzerer Ordner überschüssigen Platz automatisch an das volle Fenster ab, und die untere Knopfleiste bleibt kompakt einzeilig:

![SimpliNC PB Hochformat gestapelt](docs/screenshots/simplinc-pb-untereinander.png)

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

**SimpliNC PB** ist dafür von Anfang an sauber in Schichten getrennt:

| Schicht | Ordner | Portabilität |
|---|---|---|
| **Kern & Logik** | `src/kern/*.pbi`, `src/werkzeugkasten.pbi` | **100 % plattformunabhängig** – Sortierung, Filter, Layout-Rechnung, JSON-Einstellungen, SQLite-Cache, Hintergrund-Leser, Warteschlange, sicherer Kopiermotor |
| **Gezeichnete Oberfläche** | `src/ui/*.pbi` | **~95 % plattformunabhängig** – selbst gezeichnete `CanvasGadget`-Listen, Seitenleiste, Themes, Dialoge, Auftragsfenster |
| **Plattform-Brücke** | `src/plattform/posix.pbi`, `src/plattform/mac.pbi` | **Einzige OS-Schicht** – für Linux sind lediglich 4 gezielte Stellen anzupassen: `struct stat` (Linux-Layout), `renamex_np` → `renameat2(RENAME_NOREPLACE)`, macOS-Papierkorb (`NSFileManager`) → FreeDesktop-Trash (`~/.local/share/Trash`), sowie `CocoaMessage`-Extras per `CompilerIf #PB_Compiler_OS` |

Damit lässt sich der gesamte Commander mit überschaubarem Aufwand direkt als **native Linux-App** (z. B. für Ubuntu, Debian, Zorin OS, Mint oder Fedora) kompilieren – ganz ohne Python-Pakete, Qt-Abhängigkeiten oder 100-MB-AppImage.

---

## Funktionsumfang im Überblick

- **Sicherer Kopiermotor (`src/kern/auftraege.pbi`):** Exklusives Anlegen von Zwischendateien (`O_EXCL`), `RENAME_EXCL` (`renamex_np`), CRC32-Rückleseprüfung beim Verschieben, Absturz-Journal, Konflikt- und Fehlerdialoge – keine Datei wird still überschrieben.
- **Eingebaute Vorschau (`Leertaste`/`F3`):** Bilder, PDF, Text/Code, Hex, Archiv- und Ordnerinhalt im Farbschema der App; folgt mit `↑`/`↓` dem Cursor, `←`/`→` blättert im PDF, `+`/`−`/`0` zoomt. Erscheint über allen Dateifenstern, an der Stelle eines Dateifensters oder als eigenes Fenster (Einstellungen) und kann Dateien öffnen, als Kopie speichern und drucken.
- **Bis zu drei Dateifenster untereinander**, Höhe auf Wunsch nach Dateianzahl; von Hand gezogene Höhen gelten bis zum nächsten Ordnerwechsel.
- **Natives macOS Drag & Drop:** Eigene `NSDraggingSession` direkt aus dem `CanvasGadget` mit Dateinamen-Vorschaukarte – zwischen den Fenstern (Verschieben, mit `Option` Kopieren), in Ordner/`..`, in die Seitenleiste oder nach außen in den Finder (nur Kopieren).
- **Archive:** Packen (ZIP) und Auspacken (ZIP mit Zip-Slip- und Symlink-Schutz, 7z, TAR, RAR mit `7zz`).
- **Seitenleiste & Filter:** Laufwerke (`/Volumes`), Orte, Favoriten, Speicherplatz-Anzeige, NFC-normalisierter Live-Filter (findet Umlaute zuverlässig auf APFS).
- **Bedienung:** Maus (Umschalt+Klick/Ziehen-Markierungskorb, erster Klick in inaktives Fenster wirkt sofort), Tastatur (Pfeile, `Enter`, `Rücktaste`, `Tab`), Kontextmenü inkl. „Rückgängig“ für die letzte Verschiebung, Symlink, Paketinhalt und Terminal-/iTerm2-Start.
- **Getestet:** **161 PureUnit-Unit-Tests** + automatischer **GUI-Selbsttest** (`./tests/selbsttest.sh`).

---

## Bauen & Testen (macOS)

Voraussetzung: **PureBasic 6.50** (`/Applications/PureBasic.app`) und Xcode Command Line Tools.

```bash
# Fertige App bauen (inkl. Retina -da, Icon, Info.plist & ad-hoc Signatur → 0,59 s)
./build.sh

# Starten
open "./SimpliNC PB.app"

# Alle 161 PureUnit-Tests ausführen (laufen isoliert in Wegwerf-Ordnern)
for f in tests/test_*.pb; do pb test "$f"; done

# Vollständiger GUI-Selbsttest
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
                                SQLite-Cache, Hintergrund-Leser, sicherer Kopiermotor
  plattform/                    POSIX-Systemschicht (posix.pbi) & macOS/Cocoa-Brücke (mac.pbi)
  ui/                           Themes, Dateiliste, Seitenleiste, Dialoge, Auftragsfenster, Kontextmenü
tests/                          161 PureUnit-Tests + GUI-Selbsttest
```

## Entstehung & Zusammenarbeit mit KI

**SimpliNC PB** wurde nicht „im Alleingang von Hand“ programmiert, sondern gezielt als **Mensch-KI-Projekt** umgesetzt:

- **Mensch (`mikewanne`):** Idee, Anforderungen aus dem eigenen Alltag, Design- und Bedienentscheidungen, echtes Durchtesten auf macOS, Fehlerberichte mit Screenshots und die finale Abnahme jeder Version.
- **KI-Assistenten:** Umsetzung des PureBasic-6.50-Quelltexts, macOS/Cocoa- und POSIX-Anbindung, automatisierte PureUnit- und GUI-Selbsttests sowie Architektur- und Sicherheits-Reviews (u. a. mit Claude, Gemini und DeepSeek als Zweitmeinung).

Gerade das zeigt, was heute mit moderner KI-Unterstützung und einer kompakten, nativen Sprache wie **PureBasic** möglich ist: ein schneller, ressourcenschonender 3,3-MB-Dateimanager statt eines 100-MB-Skriptpakets.

## Lizenz

Freie Open-Source-Software unter der **[MIT-Lizenz](LICENSE)** – © 2026 **mikewanne** (entwickelt in Zusammenarbeit mit KI-Assistenten).
