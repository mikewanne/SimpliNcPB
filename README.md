<p align="center">
  <img src="docs/screenshots/icon.png" alt="SimpliNC PB Icon" width="128" height="128">
</p>

<h1 align="center">SimpliNC PB</h1>

<p align="center">
  <strong>Kleiner, schnell startender Zweispalten-Dateimanager in PureBasic 6.50 (C-Backend)</strong><br>
  <em>Zwei oder drei Dateifenster · Vorschau mit PDF-Zoom · Suche · Briefe · Umwandeln · Ordner vergleichen und sichern · Aufräumen · 4,9 MB groß</em>
</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/macOS-arm64%20(Apple%20Silicon)-0ea5e9">
  <img alt="Linux" src="https://img.shields.io/badge/Linux-erste%20Fassung-94a3b8">
  <img alt="Language" src="https://img.shields.io/badge/PureBasic-6.50%20C--Backend-2563eb">
  <img alt="Bundle Size" src="https://img.shields.io/badge/App-4.0%20MB-22c55e">
  <img alt="Collaboration" src="https://img.shields.io/badge/Entstehung-Mensch%20%2B%20KI-8b5cf6">
  <img alt="License" src="https://img.shields.io/badge/Lizenz-MIT-f59e0b">
</p>

> **Hinweis zur Entstehung:** Dieses Projekt ist in enger **Zusammenarbeit mit KI-Assistenten** entstanden (Idee, Anforderungen, Bedienung, Praxistests und Abnahme durch **mikewanne** · Quelltext, PureBasic-/macOS-Umsetzung, Tests und Reviews mithilfe von KI). Transparenz ist mir wichtig – ich möchte mich nicht mit Code schmücken, den ich nicht alleine geschrieben habe.

## Das Wichtigste auf einen Blick

- 👀 **Vorschau mit Leertaste oder Doppelklick:** Bilder, PDF, Text, formatiertes Markdown, Hex, Archive und Ordner – mit Zoom, Drucken und auf Wunsch im eigenen Fenster.
- ▶️ **Videos und Musik abspielen:** mit dem Player, den das System schon hat, samt Zeitleiste, Lautstärke und Vollbild. Es wird nichts installiert.
- 🌐 **HTML-Dateien ansehen:** als fertige Seite, ab Werk ohne Internet und ohne Skripte. SVG erscheint als Bild.
- 🧊 **3D-Modelle (STL) ansehen:** mit der Maus drehen und zoomen, die Maße stehen oben. Ohne Zusatzprogramm und ohne besondere Grafikkarte.
- ⌨️ **Alles mit der Tastatur:** Tippen springt zur Datei, `F2` umbenennen, `F5` kopieren, `F6` verschieben, `F7` neuer Ordner, `F8` in den Papierkorb (mit Rückfrage). `F1` zeigt alle Tasten.
- 🤖 **KI-Programme per Rechtsklick:** Codex, Claude Code, Antigravity, OpenCode und Pi öffnen im Terminal, auf Wunsch mit den Namen der markierten Dateien. Im Menü steht nur, was installiert ist; die App selbst schickt nichts ins Netz und braucht keine Schlüssel.
- 💻 **Eingebautes Terminal, genau eins:** öffnet im aktuellen Ordner über den Dateifenstern oder als eigenes Fenster. Es beginnt auf Wunsch gleich mit Codex oder Claude. Für kurze Arbeiten gedacht, kein Ersatz für ein volles Terminal-Programm.
- 📦 **Archive wie Ordner öffnen:** `Enter` auf ZIP, 7z oder TAR, hineinschauen, einzelne Dateien herauskopieren.
- 🪟 **Zwei Dateifenster nebeneinander oder bis zu drei untereinander**; passt sich Hochkant-Monitoren an.
- 🛡️ **Sicher kopieren:** nichts wird still überschrieben, beim Verschieben auf ein anderes Laufwerk wird zurückgelesen und verglichen.
- 🔎 **Eigene Suche** in allen Unterordnern, nach Namen und auf Wunsch im Text; ohne Spotlight und ohne Suchdienst im Hintergrund.
- 🧰 **Werkzeugleiste** mit Taschenrechner, bis zu drei eigenen Internetseiten, einem **Optimierer** zum Aufräumen und Deinstallieren und deinen eigenen Programmen, auf Wunsch dazu eine kleine Ampel für Prozessor und Arbeitsspeicher.
- ✉️ **Briefe und Notizen:** kleiner Schreibbereich mit Vorlage für den Fensterumschlag, gespeichert als einfache TXT, dazu PDF und Drucken.
- 🎬 **Bilder und Videos umwandeln:** markieren, Größe wählen, fertig. Videos werden Apple-TV-taugliches MP4 (braucht `ffmpeg`, die App hilft beim Installieren).
- 🔁 **Zwei Ordner vergleichen und angleichen**, mit Vorschau jeder einzelnen Änderung; Ersetztes landet im Papierkorb.
- 💾 **Ordner sichern:** ein Job packt einen oder mehrere Ordner als ZIP mit Datum an einen anderen Ort, höchstens drei Stände je Ordner. Kein Ersatz für ein Backup.
- 🌿 **Git-Stand** in der Fußzeile, 🎨 **fünf Farbschemata** plus System-Automatik, eigene Knöpfe und Symbole.
- 🚀 **Schneller Start:** Das Fenster ist im Mittel nach 0,25 s da, bei der Python-Version nach 0,49 s.
- 🪶 **4,8 MB auf der Platte, keine mitgelieferte Laufzeitumgebung.** Einzige fremde Bibliothek ist `libvterm` für das Terminal (nur macOS, fest eingebaut). Der Arbeitsspeicher ist nicht kleiner als bei der Python-Version (siehe unten).

> **Stand 1.6.2:** läuft auf macOS mit Apple Silicon. Unter Linux gibt es eine erste Fassung: Sie übersetzt auf Zorin OS 18.2 (x86_64) und besteht dort alle Tests, ist im Alltag aber noch wenig erprobt. Das fertige Linux-Paket unter [Releases](https://github.com/mikewanne/SimpliNcPB/releases) ist noch **Version 0.5.7**; die Werkzeuge ab 0.6 gibt es bisher nur im Quelltext.

---

## Vergleich mit der Python-Version

**SimpliNC PB** ist der native Nachbau des in Python/PySide6 geschriebenen Dateimanagers **SimpliNC**. Beide Apps wurden am 22.12.2026 auf demselben Mac gemessen (Apple Silicon, macOS 27; SimpliNC PB 0.5.2 gegen SimpliNC 0.5.38; App-Größe: 1.4.2):

| | PureBasic (`SimpliNC PB`) | Python / PySide6 (`SimpliNC`) | Ergebnis |
|---|---:|---:|---|
| **Start bis sichtbares Fenster** (Median aus 9 Starts) | **0,25 s** (0,22–0,41) | 0,49 s (0,48–0,57) | **etwa doppelt so schnell** |
| **Größe der App** | **4,6 MB** | 101,5 MB | **rund 22× kleiner** |
| **Dateien in der App** | **4** | 251 | weniger |
| **Arbeitsspeicher nach gut 20 s** (4 Starts) | 115–126 MB | 118–150 MB | **etwa gleich** |
| **Arbeitsspeicher, Spitze kurz nach dem Start** | rund 250 MB | 119–151 MB | **Python ist besser** |

**Was die Zahlen nicht sagen:**

- **Klein heißt hier: klein auf der Platte.** Schon ein leeres PureBasic-Fenster dieser Größe belegt auf demselben Mac 63 MB Arbeitsspeicher, mit einer fenstergroßen Zeichenfläche 107 MB. Ein Terminal-Programm wie der Midnight Commander kommt mit wenigen MB aus.
- **Mehr Funktionen, gleiches Tempo:** 0.5.7 und 1.4.3 am 24.12.2026 abwechselnd gemessen (`./tests/tempo_start.sh`, Median aus 9 Starts): Start 163 gegen 155 ms, Arbeitsspeicher in Ruhe 80 gegen 79 MB, App 3,6 gegen 4,6 MB. 1.6.0 mit eingebautem Player am 26.12.2026 unter Last: Start 243 gegen 216 ms, Speicher 124 gegen 127 MB, App 4,9 MB; 1.6.1 mit HTML und SVG am selben Tag: Start 211 gegen 198 ms, Speicher 125 gegen 127 MB, App 4,9 MB. Bei offenem Brief, großer Suche oder beim Umwandeln ist der Speicherbedarf höher; das ist nicht gemessen.
- **Eine offene Internetseite kostet so viel wie in jedem Browser:** große Nachrichtenseiten 300 bis 450 MB (macOS), fast alles in eigenen Prozessen von WebKit. Schließt man die Seite, sind nach gut einer Sekunde alle diese Prozesse beendet, auf beiden Systemen nachgezählt. Frühere Seiten bleiben nicht im Speicher, „Zurück“ lädt neu. Wer keine Seite öffnet, zahlt nichts.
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
- **Eigenes Fenster:** ein Klick auf den gleichnamigen Knopf, zurück mit „Einrasten“. Dieselbe Wahl steht unter *Einstellungen → Fenster → Dateivorschau*.
- **Öffnen, als Kopie speichern, drucken** direkt aus der Vorschau.
- **Markdown formatiert:** Überschriften, Listen, Tabellen, Code und anklickbare Links; der Knopf „Quelltext“ schaltet um. Bilder in der Datei erscheinen als Link, nicht als Bild.
- **Doppelklick:** Text, Markdown, Bilder, PDF, HTML und 3D-Modelle öffnen hier, Programme starten, Videos und Musik spielen hier, Word und Ähnliches geht an sein Programm. Skripte werden immer nur angezeigt. Abschaltbar unter *Einstellungen → Fenster*.

### Videos, Musik und Bilder

- **Abspielen:** Ein Doppelklick startet sofort, mit der Leertaste steht zuerst nur das erste Bild. Unter dem Bild liegen 10 Sekunden zurück/vor, Start/Pause, Zeitleiste, Lautstärke und Vollbild.
- **Tasten:** `Leertaste` Start/Pause, `←`/`→` 10 Sekunden, `↑`/`↓` andere Datei, `F11` oder Doppelklick aufs Bild Vollbild, `Esc` zurück.
- **Was geht, hängt vom System ab:** Der Mac (AVFoundation) spielte im Test MP4, MOV (H.264, HEVC), MPG, MP3, M4A und FLAC, aber nicht MKV, WebM, AVI und WMV. Zorin OS (GStreamer) spielte MP4, MOV, HEVC, MKV, WebM, AVI, WMV, MP3 und FLAC, aber nicht MPG. Was nicht geht, öffnet der Doppelklick im Programm des Systems.
- **Bilder:** drehen (nur in der Ansicht und beim Drucken, die Datei bleibt), mit `←`/`→` blättern, Vollbild, bewegte GIFs.
- Abschaltbar unter *Einstellungen → Fenster → Videos und Musik hier abspielen*.

### HTML und SVG

- **HTML-Dateien** zeigt die Vorschau als Seite, mit dem WebKit des Systems. Ab Werk gibt es dabei **kein Internet und keine Skripte**: Bilder, Schriften und Zählpixel aus dem Netz werden nicht geladen. Bilder und Stile aus dem Ordner der Datei schon.
- **„Netz erlauben“** gibt beides für diese eine Datei frei, bis eine andere gezeigt oder die Ansicht geschlossen wird. **„Quelltext“** schaltet auf den Text um.
- **Links:** Eine Datei daneben öffnet sich in der Vorschau, mit „Zurück“. Adressen im Internet gehen an den Browser, erst nach dem Klick.
- **SVG** ist ein Bild wie jedes andere: vergrößern ohne Treppen, drehen, drucken. Unter Linux braucht es dafür librsvg, das die meisten Arbeitsumgebungen mitbringen; sonst steht der Text da. Dasselbe gilt für absichtlich aufgeblähte SVG, die den Rechner lahmlegen würden.
- Fehlt unter Linux WebKitGTK oder darf es seine Seiten nicht abschotten (`bubblewrap`), öffnet der Doppelklick den Browser.
- Abschaltbar unter *Einstellungen → Fenster → HTML-Dateien hier als Seite anzeigen*.

### 3D-Modelle (STL)

- **Drehen** mit gedrückter Maustaste, **verschieben** mit `Umschalt` oder der rechten Taste, **zoomen** mit dem Mausrad. `←`/`→` drehen in Schritten, „Einpassen“ stellt den Blick zurück.
- **Oben stehen** Breite × Tiefe × Höhe und die Zahl der Dreiecke. STL kennt keine Einheit; angezeigt wird mm, wie beim 3D-Druck üblich.
- **Beide Fassungen:** binär und Text. SimpliNC PB rechnet und malt selbst, darum läuft es überall gleich. Während der Bewegung ist das Bild gröber, danach wird es glatt.
- **Große Modelle:** 1 Million Dreiecke brauchen beim Drehen rund 0,1 Sekunden je Bild. Über 6 Millionen übernimmt das Programm des Systems, ebenso bei beschädigten Dateien. Drucken geht hier nicht.
- Abschaltbar unter *Einstellungen → Fenster → 3D-Modelle (STL) hier anzeigen*.

![SimpliNC PB Vorschau eines PDF](docs/screenshots/simplinc-pb-vorschau.png)

---

## Werkzeuge: Rechner, Briefe, Ordner vergleichen und sichern, Optimierer

Der Knopf **Werkzeuge** blendet anstelle der Laufwerke eine Leiste ein. Unter „Ordner sichern“ öffnet ein Klick auf den Job sein Menü (Jetzt sichern, Sicherungen zeigen, Ändern, Entfernen); fährt man mit der Maus darüber, steht da, wann zuletzt gesichert wurde:

![SimpliNC PB Werkzeugleiste mit Ordner sichern](docs/screenshots/simplinc-pb-werkzeuge.png)

**Briefe** werden auf einem Blatt in den Maßen von DIN A4 geschrieben, links steht die Liste der vorhandenen Briefe (Beispieldaten):

![SimpliNC PB Brief auf A4-Blatt](docs/screenshots/simplinc-pb-briefe.png)

Der **Optimierer** räumt auf und deinstalliert Programme, auf macOS und Linux. Er zeigt erst alles mit Größe, angehakt ist nur Unproblematisches, und Dateien wandern in den Papierkorb (Beispieldaten; auf einem gepflegten Mac ist es oft viel weniger):

![SimpliNC PB Optimierer, Seite Aufräumen](docs/screenshots/simplinc-pb-optimierer.png)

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

**SimpliNC PB** ist dafür in Schichten getrennt. **Stand 1.6.2: erste Linux-Fassung.** Sie übersetzt auf Zorin OS 18.2 (x86_64, GTK 3) und besteht dort alle Tests und den GUI-Selbsttest auf einem unsichtbaren Bildschirm. Im Alltag ist sie noch wenig erprobt; gedruckt wurde unter Linux noch nie, und die Zwei-Finger-Gesten sind nur für den Mac gebaut. Einrichten: fertiges Paket aus den [Releases](https://github.com/mikewanne/SimpliNcPB/releases) entpacken und `./linux_installieren.sh` starten (ab Ubuntu 24.04 / Zorin OS 18). Aus dem Quelltext geht es mit demselben Skript und PureBasic 6.50. Zu Windows gibt es keine Vorbereitung.

| Schicht | Ordner | Stand |
|---|---|---|
| **Kern & Logik** | `src/kern/*.pbi`, `src/werkzeugkasten.pbi` | Sortierung, Filter, Layout-Rechnung, Einstellungen, SQLite-Cache, Hintergrund-Leser, Warteschlange, Kopiermotor, Archive, Git, Ordnergrößen, Suche, Briefe, Umwandeln, Vergleichen – weitgehend plattformunabhängig |
| **Gezeichnete Oberfläche** | `src/ui/*.pbi` | selbst gezeichnete Listen, Seitenleiste, Knöpfe und Symbole, Themes, Dialoge, Auftragsfenster |
| **Plattform-Brücke** | `src/plattform/` | macOS: `posix.pbi`, `mac.pbi`. Linux: `posix_linux.pbi` (Systemaufrufe, FreeDesktop-Papierkorb) und `linux.pbi` |

---

## Funktionsumfang im Überblick

- **Sicherer Kopiermotor (`src/kern/auftraege.pbi`):** Exklusives Anlegen von Zwischendateien (`O_EXCL`), `RENAME_EXCL` (`renamex_np`), CRC32-Rückleseprüfung beim Verschieben auf ein anderes Laufwerk, Absturz-Journal, Konflikt- und Fehlerdialoge – keine Datei wird still überschrieben.
- **Eingebaute Vorschau (`Leertaste`/`F3`):** Bilder, PDF, Text/Code, Hex, Archiv- und Ordnerinhalt im Farbschema der App; folgt mit `↑`/`↓` dem Cursor, `←`/`→` blättert im PDF, Zoom per Knopf, Trackpad, Mausrad oder Taste. Erscheint über allen Dateifenstern, an der Stelle eines Dateifensters oder als eigenes Fenster und kann Dateien öffnen, als Kopie speichern und drucken.
- **Bis zu drei Dateifenster untereinander**, Höhe auf Wunsch nach Dateianzahl; von Hand gezogene Höhen gelten bis zum nächsten Ordnerwechsel.
- **Natives macOS Drag & Drop:** Eigene `NSDraggingSession` direkt aus dem `CanvasGadget` mit Dateinamen-Vorschaukarte – zwischen den Fenstern (Verschieben, mit `Option` Kopieren), in Ordner/`..`, in die Seitenleiste oder nach außen in den Finder (nur Kopieren). Beim Ziehen zeigen ein Zielrahmen und „Verschieben/Kopieren nach …“, wohin abgelegt wird; nach 1 s Verweilen springt der Ordner auf (Einstellung). Dateien aus Archiven lassen sich nur innerhalb der App ziehen.
- **Archive:** Packen (ZIP) und Auspacken (ZIP mit Zip-Slip- und Symlink-Schutz, 7z, TAR, RAR nur mit zusätzlich installiertem `7zz`). ZIP, 7z, TAR, tar.gz und tar.bz2 lassen sich mit `Enter` wie ein Ordner öffnen – nur lesend: ansehen, öffnen, herauskopieren (abschaltbar). Reicht der Platz beim Packen nicht, bleibt kein kaputtes ZIP zurück.
- **Git-Stand in der Fußzeile:** Zweig und offene Änderungen, Menü für `fetch`, `pull --ff-only` und `stash` (abschaltbar).
- **Ordnergrößen:** auf Wunsch im Hintergrund gezählt (ab Werk aus).
- **Eigene Optik:** selbst gezeichnete Knöpfe und Vektorsymbole in den Farben des Schemas; echte Datei- und Programmsymbole vom System (abschaltbar).
- **Suche (`Cmd+F` / `Strg+F`):** ab dem aktuellen Ordner durch alle Unterordner. Treffer stehen als normale Dateiliste im Fenster und lassen sich kopieren, verschieben, ansehen und löschen. Ohne Index: Auf großen Laufwerken dauert sie entsprechend. Die Textsuche liest nur Textdateien bis 20 MB, keine PDF- und Office-Dateien. Abschaltbar.
- **Werkzeuge:** Ein Knopf in der Seitenleiste (oder das Menü) blendet statt der Orte eine Werkzeugleiste ein, `✕` oder `Esc` bringt sie zurück. Einfacher Taschenrechner (Punkt vor Strich, Prozent, keine Klammern), auch als eigenes Fenster und mit „Einrasten“ wieder zurück; Klick auf das Ergebnis kopiert es. Eigene Programme lassen sich mit Symbol ablegen, für macOS und Linux getrennt; nicht mehr installierte werden ausgeblendet. Abschaltbar.
- **Optimierer** (neu, im Alltag noch kaum erprobt), zwei Seiten:
  - **Aufräumen:** zeigt alte Protokolle, Zwischenspeicher, temporäre Dateien, geladene Systemaktualisierungen, Reste entfernter Programme und den Papierkorb mit Größe. Angehakt ist ab Werk nur Unproblematisches, älter als 30 Tage (einstellbar); die Auswahl merkt sich die App. Nichts läuft von selbst. Dateien wandern gesammelt in den Papierkorb und lassen sich mit „Zurücklegen“ wieder an ihren Platz bringen; frei wird der Platz erst mit dem Leeren. **Endgültig** sind nur das Leeren des Papierkorbs und, unter Linux, Paket-Zwischenspeicher und Systemprotokoll; davor wird extra gefragt. Browser, Cloud-Ordner, Mail, Kennwörter und Downloads fasst er nicht an. Auf einem gepflegten Mac findet er oft wenig; das meiste liegt in den Zwischenspeichern von Entwickler-Werkzeugen, und die sind nicht angehakt.
  - **Programme:** deinstalliert nur das Programm, Einstellungen und Daten bleiben. macOS: in den Papierkorb. Linux: apt, Flatpak, Snap; vorher steht da, was sonst noch mitginge. Snap löscht die Daten mit, davor wird gewarnt.
- **Terminal** (neu, im Alltag noch kaum erprobt): ein Fenster in der Werkzeugleiste, im Ordner des aktiven Dateifensters.
  - **Beginn und Ort** stehen in den Einstellungen (Reiter „Programme“): Eingabezeile, Codex oder Claude; Terminal.app, iTerm2 oder das Terminal des Linux-Systems bleiben wählbar. Ist ein KI-Programm nicht installiert, ist es grau.
  - **Verstecken statt beenden:** Ein Klick auf Laufwerke, Briefe oder eine Internetseite blendet es nur aus, das Programm darin läuft weiter. Läuft beim Schließen oder Beenden noch etwas, fragt die App.
  - **Rechtsklick-Befehle** („Claude mit dieser Datei öffnen“, „Im Terminal ausführen“) landen im selben Fenster, aber nie in einem Programm, das dort gerade läuft.
  - **Einfügen:** Steuerzeichen werden entfernt, bei mehreren Zeilen fragt die App nach, wenn die Shell Eingefügtes nicht selbst erkennt (macOS).
  - **Technik:** macOS mit eigenem Kern und [libvterm](https://www.leonerd.org.uk/code/libvterm/), Linux mit dem `libvte-2.91` des Systems. Fehlt es dort, öffnet sich das Terminal des Systems. Keine Tabs, keine geteilten Ansichten, keine Suche im Rücklauf.
- **Skripte ausführbar machen:** Rechtsklick → „Ausführbar“ (auch für mehrere Dateien), danach „Im Terminal ausführen“.
- **Rechtsklick-Menü nach Wunsch:** Einträge abwählen und in eine eigene Reihenfolge ziehen (Einstellungen, Reiter „Rechtsklick“).
- **Internet-Schnellwahl:** bis zu drei Seiten, Name und Adresse stellst du selbst ein (Einstellungen, Reiter „Internet“). Die Seite steht über den Dateifenstern oder in einem eigenen Fenster; beim Wechsel lädt sie nicht neu. Zurück, Vor, Neu laden, „Im Browser“. Bewusst kein Browser: keine Tabs, keine Adresszeile, kein Herunterladen oder Hochladen, kein Drucken, keine Kamera, kein Mikrofon, keine gespeicherten Kennwörter. Cookies bleiben und lassen sich löschen. Auf Wunsch (ab Werk aus) klickt die App Cookie-Hinweise selbst weg, und zwar auf „Akzeptieren“: Damit stimmt man auch Werbung und Tracking zu. Am 23.12.2026 klappte das auf sechs von sechs ausprobierten Nachrichtenseiten; überall klappt es sicher nicht. Solange eine Seite die Dateien verdeckt, sind alle Dateiaktionen gesperrt. Unter Linux braucht es die Pakete `libwebkit2gtk-4.1-0` und `bubblewrap`; ohne Abschottung bleibt die Seite zu, der Rest der App läuft normal.
- **Briefe:** Beim Schreiben steht die Liste der Briefe anstelle der Laufwerke in der Seitenleiste; der ganze Bereich lässt sich als eigenes Fenster abkoppeln und wieder einrasten. Drei Schriften, vier Größen, links- oder rechtsbündig, Tabulatoren, Zwischensicherung. Die TXT-Datei bleibt reiner Text, das Aussehen steht in einer kleinen Datei daneben. Kein Ersatz für eine Textverarbeitung: keine Bilder, keine Tabellen, kein Fettdruck. Unter Linux gibt es im Textfeld kein „Rückgängig“. Geschrieben wird auf einem Blatt in den Maßen von DIN A4 mit den Rändern des Ausdrucks; auf dem Mac bricht der Text an denselben Stellen um wie im Druck, unter Linux kann ein Wort an der Kante verrutschen. Absender und Anschrift setzt erst „Ansehen“ an ihren Platz.
- **Umwandeln:** Bilder zu JPG oder PNG (Drehung und Aufnahmedaten bleiben), Videos zu MP4 mit H.264 und Stereoton bis Full HD, nie vergrößert. Bei Mehrkanalton wird die Lautstärke von Sprache und Rest je Film gemessen und angeglichen. Ein Auftrag für viele Dateien mit Fortschritt („3 von 10 · 45 % · noch 12 min“), das Kopieren läuft daneben weiter. Originale bleiben immer unverändert.
- **Ordner vergleichen:** nach Name, Größe und Datum, auf Wunsch Byte für Byte. Was drüben neuer ist, wird nie überschrieben; was es nur drüben gibt, bleibt ohne ausdrückliche Wahl unangetastet. Direkt vor jeder Änderung wird geprüft, ob die Datei noch so ist wie beim Vergleich. Das ist ein Abgleich auf Knopfdruck, keine laufende Synchronisation.
- **Ordner sichern:** In der Werkzeugleiste einmal Name, Ordner und Ziel festlegen, danach „Jetzt sichern“. Es entsteht `Name 2026-12-22 16-30.zip`; der Ordner selbst wird nur gelesen. Ein Job kann mehrere Ordner haben: Jeder bekommt ein eigenes ZIP und eigene drei Stände. Fehlt einer, weil sein Laufwerk nicht steckt, werden die anderen trotzdem ganz gesichert, und die App meldet, was fehlt. Vor der vierten Sicherung wird die älteste gelöscht, und zwar **vor** dem Packen. Deshalb wird vorher geprüft, ob das Ziel da ist, alles lesbar ist, der Platz reicht und die Grenze (15 GB, einstellbar bis 25) eingehalten ist; sonst bleibt alles, wie es war. Das ZIP bekommt seinen Namen erst, nachdem es vollständig zurückgelesen und geprüft wurde. Geht nach dem Löschen etwas schief, fehlt also die älteste Sicherung, die übrigen bleiben. Kein Zeitplan, kein Zurückspielen auf Knopfdruck: ZIP mit `Enter` öffnen und herauskopieren (Links legt SimpliNC PB dabei nicht an, `unzip` schon).
- **Prozessor und Arbeitsspeicher als Ampel** (ab Werk aus): auf dem Mac rechts in der Titelleiste, unter Linux unten in der Seitenleiste. Die Farbe beim Speicher richtet sich nach dem Speicherdruck des Systems, nicht nach dem freien Rest.
- **Seitenleiste & Filter:** Laufwerke (`/Volumes`), Orte, Favoriten, Speicherplatz-Anzeige; Auswurf-Symbol rechts neben externen und Netzlaufwerken (nicht bei Bereichen der Startplatte); Gruppen klappen ein und aus, Orte lassen sich ausblenden und mit der Maus umsortieren, die Breite folgt auf Wunsch dem längsten Namen; NFC-normalisierter Live-Filter (findet Umlaute zuverlässig auf APFS) mit Verlauf und grauem Vorschlag, das Feld lässt sich ausblenden. Unten steht nie eine angeschnittene Zeile; auf dem Mac rastet die Fensterhöhe nach dem Ziehen auf ganze Zeilen der Seitenleiste ein.
- **Bedienung:** Maus (Umschalt+Klick/Ziehen-Markierungskorb, erster Klick in inaktives Fenster wirkt sofort), Tastatur (Pfeile, `Enter`, `Rücktaste`, `Tab`, Tippen springt zur Datei, `F1` bis `F8`; auf Apple-Tastaturen mit `fn`), Kontextmenü, Symlink, Paketinhalt und Terminal-/iTerm2-Start.
- **Rückgängig:** `Cmd+Z` / `Strg+Z` in der Dateiliste, der Knopf „Rückgängig“ in der Fußzeile oder das Kontextmenü holen Gelöschtes aus dem Papierkorb an den alten Platz zurück und machen Verschieben ungeschehen, bis zu 20 Schritte. Überschrieben wird nie. Das gilt bis zum Beenden der App; danach liegt Gelöschtes weiter im Papierkorb. Endgültig Gelöschtes (Laufwerke ohne Papierkorb) kommt nicht zurück.
- **Getestet:** **553 PureUnit-Tests** (macOS; unter Linux einige weniger) + automatischer **GUI-Selbsttest** (`./tests/selbsttest.sh`).

---

## Bauen & Testen (macOS)

Voraussetzung: **PureBasic 6.50** (`/Applications/PureBasic.app`) und Xcode Command Line Tools.

```bash
# Einmalig, freiwillig: feste Unterschrift anlegen, sonst fragt macOS nach jedem Bau neu nach den Ordnern
./signatur_einrichten.sh

# Fertige App bauen (inkl. Retina -da, Icon, Info.plist & Signatur)
./build.sh

# Starten
open "./SimpliNC PB.app"

# Alle 553 PureUnit-Tests ausführen (laufen isoliert in Wegwerf-Ordnern)
for f in tests/test_*.pb; do pb test "$f"; done

# Vollständiger GUI-Selbsttest (467 Prüfungen)
./tests/selbsttest.sh
```

> **Direkt mit `pbcompiler`:** auf dem Mac zuerst einmal `./src/plattform/termkern_bauen.sh` (Terminal-Kern in C), dann `pbcompiler -t -da -o "build/SimpliNC PB.app" simplinc_pb.pb` (UTF-8-BOM der Quelldateien beibehalten).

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
  fremd/                        libvterm 0.3.3 (MIT), Quelltext unverändert
  ui/                           Themes, Knöpfe, Symbole, Dateiliste, Seitenleiste, Dialoge, Auftragsfenster, Kontextmenü
tests/                          553 PureUnit-Tests + GUI-Selbsttest
```

## Entstehung & Zusammenarbeit mit KI

**SimpliNC PB** wurde nicht „im Alleingang von Hand“ programmiert, sondern gezielt als **Mensch-KI-Projekt** umgesetzt:

- **Mensch (`mikewanne`):** Idee, Anforderungen aus dem eigenen Alltag, Design- und Bedienentscheidungen, echtes Durchtesten auf macOS, Fehlerberichte mit Screenshots und die finale Abnahme jeder Version.
- **KI-Assistenten:** Umsetzung des PureBasic-6.50-Quelltexts, macOS/Cocoa- und POSIX-Anbindung, automatisierte PureUnit- und GUI-Selbsttests sowie Architektur- und Sicherheits-Reviews (u. a. mit Claude, Gemini und DeepSeek als Zweitmeinung).

## Lizenz

Freie Open-Source-Software unter der **[MIT-Lizenz](LICENSE)** – © 2026 **mikewanne** (entwickelt in Zusammenarbeit mit KI-Assistenten).

Das eingebaute Terminal nutzt unter macOS **libvterm 0.3.3** von Paul Evans (MIT-Lizenz, Quelltext und Lizenztext in `src/fremd/libvterm-0.3.3/`).
