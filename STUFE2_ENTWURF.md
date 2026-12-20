# SimpliNC PB · Entwurf Stufe 2: sichere Dateiaktionen (20.12.2026, Claude)

Vorbild ist SimpliNC 0.5.38 (README „Funktionen und Sicherheit“). Schutzziel: **Keine Datei geht verloren oder wird
still überschrieben**, auch bei Abbruch, vollem Datenträger, Rechtefehlern, Absturz oder Beenden mitten im Auftrag.
Plattform: macOS (APFS, HFS+, exFAT/FAT auf USB, SMB), Linux später. PureBasic 6.50, Threads mit `-t`.

## Aufträge (src/kern/auftraege.pbi)
- Ein Auftrag hat: Art (Kopieren, Verschieben, Papierkorb, Packen, Auspacken), Quellen (Vollpfade, eingefroren beim
  Start) und Zielordner. Dazu Status (wartet/läuft/fertig/abgebrochen/Fehler), Zähler (Dateien/Bytes gesamt und
  erledigt), aktuelle Datei, Startzeit, Problemliste, Abbruch-Merker und Konfliktregel.
- **Warteschlange:** Es laufen höchstens 2 Aufträge gleichzeitig, im Schonmodus 1 mit kurzen abbrechbaren Pausen.
  Aufträge mit demselben Zielpfad werden hintereinander ausgeführt (eine Sperrtabelle der Zielpfade, Mutex).
- Jeder Auftrag läuft in einem eigenen Thread. Der Thread berührt nie die Oberfläche: Fortschritt meldet er per
  `PostEvent` höchstens 10× pro Sekunde, Ergebnis und Probleme ebenso.
- **Vorprüfung:** Quellen rekursiv zählen (Symlinks nicht folgen). Abgewiesen wird:
  - Ziel = Quelle oder Ziel innerhalb des Quellbaums (Vergleich der normalisierten Pfade plus Geräte- und
    Inode-Vergleich über `stat`),
  - eine Quelle, die verschwunden ist.
  Der freie Platz am Ziel wird mit `df` geprüft. Reicht er nicht, folgt eine Warnung mit der Wahl
  „trotzdem/abbrechen“.

## Kopieren einer Datei (sicherer Kern)
1. Sie wird blockweise (1 MiB) in eine Zwischendatei **im Zielordner** geschrieben:
   `.simplinc-pb-tmp-<Auftrag>-<Zähler>`. Vorher wird der Pfad im **Journal** eingetragen
   (`<Konfig>/journal.txt`, eine Zeile je offener Zwischendatei, Datei per `FlushFileBuffers`).
2. Zwischen den Blöcken wird der Abbruch-Merker geprüft. Bei Abbruch oder Schreibfehler (voll, Rechte) wird die
   Zwischendatei gelöscht, die Journalzeile entfernt und das Problem gemeldet.
3. Nach dem letzten Block folgen `FlushFileBuffers`/`CloseFile` und ein Vergleich der Größe mit der Quelle.
4. Metadaten: macOS `copyfile(quelle, zwischen, 0, COPYFILE_METADATA)` über ImportC (Rechte, Zeiten, xattrs,
   ACLs). Linux: Rechte und Änderungszeit über PB/`chmod`/`utimes`.
5. **Konfliktprüfung direkt vor dem Veröffentlichen:** Existiert das Ziel, gilt die Konfliktregel. Ist keine Regel
   gesetzt, fragt der Auftrag den Hauptthread:
   - Der Hauptthread zeigt den Konfliktdialog mit Quelle und Ziel nebeneinander (Typ, Datum, exakte Bytes).
   - Antworten: Ersetzen, Überspringen, Beide behalten (Ziel bekommt „Name (2).ext“), Abbrechen, je mit dem
     Häkchen „für alle weiteren Konflikte dieses Auftrags“.
   - Der Auftrags-Thread wartet auf ein Semaphore und prüft dabei alle 200 ms den Abbruch-Merker.
6. Veröffentlichen mit `rename(zwischen, ziel)`. Das ersetzt in einem Schritt, denn beide liegen im selben Ordner
   und damit im selben Dateisystem. Hat sich das Ziel seit der Frage geändert (Größe/Datum/Inode anders als im
   Dialog gezeigt), wird erneut gefragt. Danach wird die Journalzeile entfernt.
7. Ein Symlink bleibt ein Symlink (`readlink` + `symlink` über ImportC, nie dem Link folgen). Ordner werden angelegt
   oder, wenn schon vorhanden, zusammengeführt. Dateikonflikte darin laufen wie oben. Ordner gegen Datei (oder
   umgekehrt) mit gleichem Namen ist immer ein Konflikt, und „Ersetzen“ ist dabei nicht erlaubt.

## Verschieben
- Gleiches Dateisystem (gleiche Geräte-ID) und Ziel existiert nicht: ein `rename(quelle, ziel)` für das ganze
  Element (atomar, schnell). Schlägt es fehl, gilt der Kopierweg.
- Sonst Kopierweg wie oben. **Die Quelle wird erst gelöscht, wenn ihr Ziel veröffentlicht und geprüft ist**
  (existiert, Größe gleich). Ordner werden nach ihren Kindern gelöscht, und nur wenn sie dann leer sind.
- „Überspringen“ bei einem Konflikt behält die Quelle. Abbruch: Bereits Verschobenes bleibt verschoben, die gerade
  offene Zwischendatei wird gelöscht, die Quelle dieser Datei bleibt unberührt.

## Papierkorb und Löschen
- macOS: `NSFileManager trashItemAtURL:resultingItemURL:error:` per CocoaMessage im Auftrags-Thread.
  Linux: `gio trash`.
- Löst der Papierkorb einen Fehler aus (Netzlaufwerk, FAT ohne .Trashes), kommt eine Rückfrage im Hauptthread:
  „Endgültig löschen?“ mit Anzahl und Liste. Endgültig gelöscht wird nur nach Ja.
- Der Papierkorb-Knopf fragt vorher nicht (wie SimpliNC), das endgültige Löschen immer.

## Weitere Aktionen (Hauptthread, schnell)
- **Umbenennen:** Dialog „Neuer Name:“, die Dateiendung ist nicht mit vorausgewählt. Ungültige Namen (leer,
  „/“, „.“, „..“, NUL) werden im Dialog erklärt. Existiert das Ziel, kommt ein Fehler, nie ein Überschreiben.
  Nur Groß-/Kleinschreibung zu ändern geht über einen Zwischennamen (APFS ist ohne Unterscheidung).
- **Neuer Ordner / Neue Datei:** Anlegen nur, wenn es den Namen noch nicht gibt. Die Datei entsteht mit
  `open(O_CREAT|O_EXCL)` über ImportC, damit kein Rennen zwischen Prüfen und Anlegen bleibt.
- **Info:** Name, Pfad, Typ, Größe (bei Ordnern im Hintergrund gezählt), Erstellt/Geändert, Rechte, Linkziel.
- **Editor:** Datei mit `open -t` (macOS) bzw. `xdg-open` öffnen. Ohne Datei einen neuen leeren Text im aktiven
  Ordner anlegen (Name „Neuer Text.txt“, bei Kollision „Neuer Text (2).txt“) und öffnen.

## Packen / Auspacken (Aufträge)
- **Packen:** ZIP über `UseZipPacker`, Stufe schnell/normal/stark. Das Archiv wird zuerst als Zwischendatei im
  Zielordner geschrieben und dann ohne Überschreiben umbenannt. Ein vorhandener Name löst den Konfliktdialog aus.
- **Auspacken:** ZIP, 7z (Lzma) und TAR(.gz/.bz2/.xz) über den PB-Packer, RAR über `7zz`/`7z`, falls installiert.
  - Jeder Eintrag geht erst in eine Zwischendatei und wird nach der Konfliktprüfung veröffentlicht.
  - Abgewiesen werden **Zip-Slip** (absolute Pfade, „..“-Teile, Pfade, die nach dem Normalisieren außerhalb des
    Zielordners landen) und Symlink-Einträge in Archiven.
  - Ausgepackt wird in einen neuen Ordner „<Archivname>“ im aktiven Ordner. Gibt es den schon, heißt er
    „<Archivname> (2)“.

## Oberfläche
- Kopieren und Verschieben gehen von der aktiven Seite zur anderen. Sie gelten für den Korb oder, wenn der Korb
  leer ist, für die Cursorzeile.
- **Enthält der Korb Einträge, die gerade nicht sichtbar sind**, fragt eine Rückfrage mit Anzahl und Liste.
- Titelleiste: Aktion, Prozent, Restzeit, bei mehreren die Anzahl.
- Auftragsfenster (nicht modal): je Auftrag Quelle, Ziel, aktuelle Datei, Fortschritt, Tempo, Restzeit und
  Probleme, dazu die letzten Ergebnisse.
- Stopp-Knopf: Er gilt nur für die zum Zeitpunkt der Rückfrage erfassten Aufträge.
- Während eigener Aufträge werden die Listen erst nach dem letzten Auftrag einmal neu eingelesen.
- **Beenden mit Aufträgen:** Rückfrage mit „Weiterarbeiten“, „Nach Abschluss schließen“ oder „Abbrechen,
  aufräumen, schließen“. Abgebrochen wird nur an sicheren Punkten.
- **Start:** Das Journal wird gelesen. Noch vorhandene eigene Zwischendateien werden gelöscht, mit einer Meldung,
  wie viele es waren.

## Tests (nur Wegwerf-Ordner unter `GetTemporaryDirectory()`)
- Kopieren und Verschieben von Datei, Ordnerbaum, Symlink und leerem Ordner.
- Alle Konfliktantworten (Konfliktfrage im Test über eine austauschbare Prozedur statt Dialog).
- Abbruch mitten in einer großen Datei (es bleibt keine Zwischendatei, die Quelle ist intakt).
- Ziel im Quellbaum wird abgewiesen.
- Simuliertes volles Ziel über eine Schreibfehler-Spritze in der Kopierroutine.
- Schreibgeschütztes Ziel (chmod 555).
- Verschieben über Dateisystemgrenzen (zweites Volume per `hdiutil` als RAM-Disk).
- Journal-Aufräumen nach simuliertem Absturz.
- Zip-Slip-Archiv wird abgewiesen.
- Packen und Auspacken rundum mit Byte-Vergleich.
