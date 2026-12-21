<p align="center">
  <img src="docs/screenshots/icon.png" alt="SimpliNC PB Icon" width="128" height="128">
</p>

<h1 align="center">SimpliNC PB</h1>

<p align="center">
  <strong>Schneller, ressourcenschonender Zweispalten-Dateimanager für macOS (Apple Silicon) – nativ in PureBasic 6.50</strong>
</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/macOS-arm64%20(Apple%20Silicon)-0ea5e9">
  <img alt="Language" src="https://img.shields.io/badge/PureBasic-6.50%20C--Backend-2563eb">
  <img alt="Bundle Size" src="https://img.shields.io/badge/App--Bundle-3.3%20MB-10b981">
  <img alt="License" src="https://img.shields.io/badge/License-MIT-f59e0b">
</p>

---

**SimpliNC PB** ist ein nativer Zweispalten-Dateimanager im Geiste klassischer Commander – komplett ohne Electron, ohne Python-Runtime und ohne schweres GUI-Framework. Das fertige macOS-App-Bundle ist nur **3,3 MB** groß, startet in **~0,1 s**, zeichnet 1.000 Dateien auf Retina-Displays in **3,3 ms** und kopiert große Dateien im Hintergrund mit über **350 MB/s** direkt über POSIX-Systemaufrufe.

## Screenshots

### Nebeneinander-Ansicht (Breitbild, Dunkelmodus)
![SimpliNC PB Nebeneinander](docs/screenshots/simplinc-pb-nebeneinander.png)

### Gestapelte Ansicht (automatisch bei schmalem Fenster, dynamische Fensterhöhen)
![SimpliNC PB Untereinander](docs/screenshots/simplinc-pb-untereinander.png)

## Funktionen

- **Zweispalten-Oberfläche (Retina-scharf):** Selbst gezeichnete Dateilisten auf `CanvasGadget` mit 5 Farbschemata (`System`, `Hell`, `Dunkel`, `Gruvbox`, `Tokyo Night`, `Dracula`), natürlicher Sortierung (`datei2` vor `datei10`), einstellbaren Spaltenbreiten und automatischem Wechsel zwischen **nebeneinander** und **untereinander** (abschaltbar in den Einstellungen).
- **Sicherer Hintergrund-Kopiermotor:**
  - Kopieren, Verschieben, Papierkorb (`NSFileManager`), Packen (ZIP) und Auspacken (ZIP, 7z, TAR, RAR mit `7zz`).
  - **Datensicherheit:** Exklusives Anlegen von Zwischendateien (`O_EXCL`), `RENAME_EXCL` (`renamex_np`), CRC32-Rückleseprüfung beim Verschieben, Absturz-Journal, Konflikt- und Fehlerdialoge – nichts wird still überschrieben.
  - **Immer im Hintergrund + Warteschlange:** Laufende Übertragungen erscheinen als **klickbare Fortschritts-Pille rechts in der macOS-Titelleiste** (`NSTitlebarAccessoryViewController`). Ein Klick öffnet das nichtmodale Auftrags- & Warteschlangenfenster (Fortschrittsbalken, MB/s, Restzeit, Abbrechen je Auftrag); weitere Kopieraufträge lassen sich jederzeit anhängen.
- **Natives macOS Drag & Drop:** Eigene `NSDraggingSession` direkt aus dem `CanvasGadget` mit Dateinamen-Vorschaukarte – Ziehen zwischen den Fenstern (Verschieben, mit `Option`-Taste Kopieren), in Ordner/`..`, in die Seitenleiste oder in den Finder (nach außen nur Kopieren).
- **Seitenleiste & Schnellfilter:** Laufwerke (`/Volumes`), Standardorte, Favoriten, Speicherplatz-Anzeige und NFC-normalisierter Echtzeit-Filter (findet Umlaute zuverlässig auf APFS).
- **Kontextmenü & Tastatur:** Pfeiltasten, `Enter`, `Rücktaste`, `Tab`, `Umschalt`+Maus-Markierungskorb, „Rückgängig“ für letzte Verschiebung, Symlink, Paketinhalt und direktes Öffnen im Terminal / iTerm2.

## PureBasic vs. Python (PySide6) – Vergleich

Der ausführliche Praxisvergleich mit echten Messwerten (Größe, RAM, Startzeit, Geschwindigkeit, Programmieren und Portabilität) liegt als PDF im Repository: **[docs/Vergleich-PureBasic-vs-Python.pdf](docs/Vergleich-PureBasic-vs-Python.pdf)**.

| Messwert (Apple Silicon, macOS) | PureBasic 6.50 (`SimpliNC PB`) | Python / PySide6 (`SimpliNC`) |
|---|---:|---:|
| **App-Bundle (.app)** | **3,32 MB** (4 Dateien) | 96,78 MB (316 Dateien) |
| **Speicher (Physical Footprint)** | **99,3 MB** | 164,1 MB |
| **Kaltstart bis Fenster** | **0,05 – 0,24 s** | 0,45 – 0,59 s |
| **Komplett-Build (.app signiert)** | **0,59 s** | ~15 – 45 s (PyInstaller) |
| **Liste zeichnen (1.000 Dateien)** | **3,3 ms** (~300 FPS) | Qt `QTableView` |

## Bauen & Testen (macOS)

Voraussetzung: **PureBasic 6.50** (`/Applications/PureBasic.app`) und Xcode Command Line Tools.

```bash
# App-Bundle bauen (erzeugt build/SimpliNC PB.app und aktualisiert ./SimpliNC PB.app)
./build.sh

# Starten
open "./SimpliNC PB.app"

# PureUnit-Tests (131 Tests in Wegwerf-Ordnern)
for f in tests/test_*.pb; do pb test "$f"; done

# Vollständiger GUI-Selbsttest
./tests/selbsttest.sh
```

> **Hinweis ohne `pb`-Wrapper:** Direkt mit `pbcompiler -t -da -o "build/SimpliNC PB.app" simplinc_pb.pb` übersetzbar (UTF-8-BOM der Quelldateien beibehalten).

## Projektstruktur

```text
simplinc_pb.pb                  Hauptprogramm: Fenster, Layout, Ereignisse, Drag&Drop, Selbsttest
simplinc_pb.info.plist          macOS Info.plist (Bundle-Icon & Zugriffsbeschreibungen)
build.sh                        Build-Skript (Compile, Icon, Info.plist, ad-hoc Codesign)
assets/                         Vektor-Icon (SVG) und macOS-App-Icon (.icns)
docs/                           Screenshots & PDF-Vergleich PureBasic vs. Python
src/
  werkzeugkasten.pbi            Grundfunktionen (Min/Max/Clamp, Split/Join, StartsWith …)
  kern/                         Dateilisten, Sortierung, Filter, Layout-Rechnung, Einstellungen,
                                Verzeichnis-Cache, Hintergrund-Leser, sicherer Kopiermotor
  plattform/                    POSIX-Systemschicht (posix.pbi) & macOS/Cocoa-Brücke (mac.pbi)
  ui/                           Themes, Dateiliste, Seitenleiste, Dialoge, Auftragsfenster, Kontextmenü
tests/                          131 PureUnit-Tests + GUI-Selbsttest (selbsttest.sh)
```

## Lizenz

Freie Software unter der **[MIT-Lizenz](LICENSE)** – © 2026 **mikewanne**.
