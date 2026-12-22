<p align="center">
  <img src="docs/screenshots/icon.png" alt="SimpliNC PB Icon" width="128" height="128">
</p>

<h1 align="center">SimpliNC PB</h1>

<p align="center">
  <strong>Kleiner, schnell startender Zweispalten-Dateimanager in PureBasic 6.50 (C-Backend)</strong><br>
  <em>Zwei oder drei Dateifenster · eingebaute Vorschau mit PDF-Zoom · Archive wie Ordner · Git-Stand · 3,8 MB groß</em>
</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/macOS-arm64%20(Apple%20Silicon)-0ea5e9">
  <img alt="Linux" src="https://img.shields.io/badge/Linux-erste%20Fassung-94a3b8">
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
- 🛡️ **Sicher kopieren:** nichts wird still überschrieben, beim Verschieben auf ein anderes Laufwerk wird zurückgelesen und verglichen.
- 🌿 **Git-Stand** in der Fußzeile, 🎨 **fünf Farbschemata** plus System-Automatik, eigene Knöpfe und Symbole.
- 🚀 **Schneller Start:** Das Fenster ist im Mittel nach 0,25 s da, bei der Python-Version nach 0,49 s.
- 🪶 **3,8 MB auf der Platte, 4 Dateien, keine mitgelieferten Bibliotheken.** Der Arbeitsspeicher ist nicht kleiner als bei der Python-Version (siehe unten).

> **Stand 0.5.7:** läuft auf macOS mit Apple Silicon. Unter Linux gibt es eine erste Fassung: Sie übersetzt auf Zorin OS 18.2 (x86_64) und besteht dort alle Tests, ist im Alltag aber noch wenig erprobt. Das fertige Linux-Paket liegt unter [Releases](https://github.com/mikewanne/SimpliNcPB/releases).

---

## Vergleich mit der Python-Version

**SimpliNC PB** ist der native Nachbau des in Python/PySide6 geschriebenen Dateimanagers **SimpliNC**. Beide Apps wurden am 22.12.2026 auf demselben Mac gemessen (Apple Silicon, macOS 27; SimpliNC PB 0.5.2 gegen SimpliNC 0.5.38):

| | PureBasic (`SimpliNC PB`) | Python / PySide6 (`SimpliNC`) | Ergebnis |
|---|---:|---:|---|
| **Start bis sichtbares Fenster** (Median aus 9 Starts) | **0,25 s** (0,22–0,41) | 0,49 s (0,48–0,57) | **etwa doppelt so schnell** |
| **Größe der App** | **3,8 MB** | 101,5 MB | **rund 27× kleiner** |
| **Dateien in der App** | **4** | 251 | weniger |
| **Arbeitsspeicher nach gut 20 s** (4 Starts) | 115–126 MB | 118–150 MB | **etwa gleich** |
| **Arbeitsspeicher, Spitze kurz nach dem Start** | rund 250 MB | 119–151 MB | **Python ist besser** |

**Was die Zahlen nicht sagen:**

- **Klein heißt hier: klein auf der Platte.** Schon ein leeres PureBasic-Fenster dieser Größe belegt auf demselben Mac 63 MB Arbeitsspeicher, mit einer fenstergroßen Zeichenfläche 107 MB. Ein Terminal-Programm wie der Midnight Commander kommt mit wenigen MB aus.
- **Beim Benutzen schwankt der Arbeitsspeicher:** Zeichnet die App ihr Fenster neu, steigt er für einige Sekunden auf 200 MB und mehr und fällt dann wieder auf den Ruhewert.
- **Gemessen wurden wiederholte Starts** mit gleichen Ordnern und gleicher Fenstergröße (1280 × 792). Der erste Start nach einem Neustart des Macs dauert länger und wurde nicht gemessen.
- **Kopiertempo und Zeichnen der Liste** sind nicht unter gleichen Bedingungen gegen die Python-Version gemessen. Deshalb steht hier kein Vergleich.
- **Python/Qt hat eigene Stärken:** Derselbe Quelltext läuft auch unter Linux und Windows. Diese App muss dafür je System angepasst werden; die Linux-Fassung ist neu und kaum erprobt.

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

Alle Dateiaktionen (**Kopieren, Verschieben, Packen, Auspacken**) laufen **standardmäßig immer im Hintergrund** – du kannst währenddessen weiterarbeiten. Nur bei Rückfragen (Datei schon vorhanden, Fehler) hält ein Dialog an, bis du antwortest.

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

PureBasic gibt es für macOS, Linux und Windows. Von selbst läuft diese App dort aber nicht: Vieles ist direkt für macOS geschrieben und muss je System ersetzt werden.

**SimpliNC PB** ist dafür in Schichten getrennt. **Stand 0.5.7: erste Linux-Fassung.** Sie übersetzt auf Zorin OS 18.2 (x86_64, GTK 3) und besteht dort alle 245 Tests und den GUI-Selbsttest auf einem unsichtbaren Bildschirm. Im Alltag ist sie noch wenig erprobt; gedruckt wurde unter Linux noch nie, und die Zwei-Finger-Gesten sind nur für den Mac gebaut. Einrichten: fertiges Paket aus den [Releases](https://github.com/mikewanne/SimpliNcPB/releases) entpacken und `./linux_installieren.sh` starten (ab Ubuntu 24.04 / Zorin OS 18). Aus dem Quelltext geht es mit demselben Skript und PureBasic 6.50. Zu Windows gibt es keine Vorbereitung.

| Schicht | Ordner | Stand |
|---|---|---|
| **Kern & Logik** | `src/kern/*.pbi`, `src/werkzeugkasten.pbi` | Sortierung, Filter, Layout-Rechnung, Einstellungen, SQLite-Cache, Hintergrund-Leser, Warteschlange, Kopiermotor, Archive, Git, Ordnergrößen – weitgehend plattformunabhängig |
| **Gezeichnete Oberfläche** | `src/ui/*.pbi` | selbst gezeichnete Listen, Seitenleiste, Knöpfe und Symbole, Themes, Dialoge, Auftragsfenster |
| **Plattform-Brücke** | `src/plattform/` | macOS: `posix.pbi`, `mac.pbi`. Linux: `posix_linux.pbi` (Systemaufrufe, FreeDesktop-Papierkorb) und `linux.pbi` |

---

## Funktionsumfang im Überblick

- **Sicherer Kopiermotor (`src/kern/auftraege.pbi`):** Exklusives Anlegen von Zwischendateien (`O_EXCL`), `RENAME_EXCL` (`renamex_np`), CRC32-Rückleseprüfung beim Verschieben auf ein anderes Laufwerk, Absturz-Journal, Konflikt- und Fehlerdialoge – keine Datei wird still überschrieben.
- **Eingebaute Vorschau (`Leertaste`/`F3`):** Bilder, PDF, Text/Code, Hex, Archiv- und Ordnerinhalt im Farbschema der App; folgt mit `↑`/`↓` dem Cursor, `←`/`→` blättert im PDF, Zoom per Knopf, Trackpad, Mausrad oder Taste. Erscheint über allen Dateifenstern, an der Stelle eines Dateifensters oder als eigenes Fenster und kann Dateien öffnen, als Kopie speichern und drucken.
- **Bis zu drei Dateifenster untereinander**, Höhe auf Wunsch nach Dateianzahl; von Hand gezogene Höhen gelten bis zum nächsten Ordnerwechsel.
- **Natives macOS Drag & Drop:** Eigene `NSDraggingSession` direkt aus dem `CanvasGadget` mit Dateinamen-Vorschaukarte – zwischen den Fenstern (Verschieben, mit `Option` Kopieren), in Ordner/`..`, in die Seitenleiste oder nach außen in den Finder (nur Kopieren). Beim Ziehen zeigen ein Zielrahmen und „Verschieben/Kopieren nach …“, wohin abgelegt wird; nach 1 s Verweilen springt der Ordner auf (Einstellung). Dateien aus Archiven lassen sich nur innerhalb der App ziehen.
- **Archive:** Packen (ZIP) und Auspacken (ZIP mit Zip-Slip- und Symlink-Schutz, 7z, TAR, RAR nur mit zusätzlich installiertem `7zz`). ZIP, 7z, TAR, tar.gz und tar.bz2 lassen sich mit `Enter` wie ein Ordner öffnen – nur lesend: ansehen, öffnen, herauskopieren (abschaltbar).
- **Git-Stand in der Fußzeile:** Zweig und offene Änderungen, Menü für `fetch`, `pull --ff-only` und `stash` (abschaltbar).
- **Ordnergrößen:** auf Wunsch im Hintergrund gezählt (ab Werk aus).
- **Eigene Optik:** selbst gezeichnete Knöpfe und Vektorsymbole in den Farben des Schemas; echte Datei- und Programmsymbole vom System (abschaltbar).
- **Seitenleiste & Filter:** Laufwerke (`/Volumes`), Orte, Favoriten, Speicherplatz-Anzeige; Gruppen klappen ein und aus, Orte lassen sich ausblenden und mit der Maus umsortieren, die Breite folgt auf Wunsch dem längsten Namen; NFC-normalisierter Live-Filter (findet Umlaute zuverlässig auf APFS) mit Verlauf und grauem Vorschlag.
- **Bedienung:** Maus (Umschalt+Klick/Ziehen-Markierungskorb, erster Klick in inaktives Fenster wirkt sofort), Tastatur (Pfeile, `Enter`, `Rücktaste`, `Tab`), Kontextmenü inkl. „Rückgängig“ für die letzte Verschiebung, Symlink, Paketinhalt und Terminal-/iTerm2-Start.
- **Getestet:** **245 PureUnit-Unit-Tests** + automatischer **GUI-Selbsttest** (`./tests/selbsttest.sh`).

---

## Bauen & Testen (macOS)

Voraussetzung: **PureBasic 6.50** (`/Applications/PureBasic.app`) und Xcode Command Line Tools.

```bash
# Fertige App bauen (inkl. Retina -da, Icon, Info.plist & ad-hoc Signatur, unter 1 s)
./build.sh

# Starten
open "./SimpliNC PB.app"

# Alle 245 PureUnit-Tests ausführen (laufen isoliert in Wegwerf-Ordnern)
for f in tests/test_*.pb; do pb test "$f"; done

# Vollständiger GUI-Selbsttest (196 Prüfungen)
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
docs/                           Screenshots
src/
  werkzeugkasten.pbi            Grundfunktionen (Min/Max/Clamp, Split/Join, StartsWith …)
  kern/                         Einträge, Sortierung, Filter, Layout-Rechnung, Einstellungen,
                                SQLite-Cache, Hintergrund-Leser, sicherer Kopiermotor,
                                Archive, Git, Ordnergrößen
  plattform/                    POSIX-Systemschicht & macOS/Cocoa-Brücke, Linux/GTK-Gegenstücke
  ui/                           Themes, Knöpfe, Symbole, Dateiliste, Seitenleiste, Dialoge, Auftragsfenster, Kontextmenü
tests/                          245 PureUnit-Tests + GUI-Selbsttest
```

## Entstehung & Zusammenarbeit mit KI

**SimpliNC PB** wurde nicht „im Alleingang von Hand“ programmiert, sondern gezielt als **Mensch-KI-Projekt** umgesetzt:

- **Mensch (`mikewanne`):** Idee, Anforderungen aus dem eigenen Alltag, Design- und Bedienentscheidungen, echtes Durchtesten auf macOS, Fehlerberichte mit Screenshots und die finale Abnahme jeder Version.
- **KI-Assistenten:** Umsetzung des PureBasic-6.50-Quelltexts, macOS/Cocoa- und POSIX-Anbindung, automatisierte PureUnit- und GUI-Selbsttests sowie Architektur- und Sicherheits-Reviews (u. a. mit Claude, Gemini und DeepSeek als Zweitmeinung).

## Lizenz

Freie Open-Source-Software unter der **[MIT-Lizenz](LICENSE)** – © 2026 **mikewanne** (entwickelt in Zusammenarbeit mit KI-Assistenten).
