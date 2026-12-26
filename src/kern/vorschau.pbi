; vorschau.pbi – Inhalte für das Vorschaufenster: Art erkennen, Text, Hex, Archivliste, EXIF-Drehung (SimpliNC PB)
; Ohne GUI, liest nur. Alle Prozeduren beginnen mit "Vor", sind ohne globalen Zustand und dürfen in einem Thread laufen.
; Braucht format.pbi (FmtGroesse). Use…Packer() ruft der Einbinder auf.
;
;   VorArtErkennen(pfad)                            #Vor_… (Endung, sonst Inhalt); fehlt/FIFO/Gerät/unlesbar → #Vor_Nichts
;   VorTextLaden(pfad, maxBytes, *gekuerzt, *kod)   Text mit LF; kod = "UTF-8", "UTF-16 LE", "UTF-16 BE" oder
;                                                   "Windows-1252"; kod = "" heißt: nicht lesbar
;   VorHexLaden(pfad, maxBytes)                     "00000000  48 61 …  …  Ha…", Zeilen mit LF
;   VorArchivListe(pfad, maxEintraege, *fehler)     Kopfzeile, dann je Eintrag Größe und Name; Fehler → ""
;   VorExifDrehung(pfad)                            JPEG-Orientierung 1–8, 1 = keine oder unlesbar
;
; Gelesen werden nur normale Dateien (stat, folgt Links): Ein FIFO oder Gerät zu öffnen könnte den Thread festhalten.

EnableExplicit

Enumeration
  #Vor_Nichts
  #Vor_Ordner
  #Vor_Bild
  #Vor_Pdf
  #Vor_Text
  #Vor_Hex
  #Vor_Archiv
  #Vor_Medien
  #Vor_Cloud                       ; liegt nur in der Cloud (iCloud/Dropbox); Lesen würde sie herunterladen
  #Vor_Modell                      ; STL
EndEnumeration

#Vor_Probe = 65536                 ; so viele Bytes entscheiden über Text oder Hex
#Vor_ExifProbe = 1048576           ; EXIF steht vorn; weiter hinten wird nicht gesucht

; Endungen (mit "|" umschlossen gesucht)
#Vor_EndBild$   = "|jpg|jpeg|jpe|jfif|png|gif|bmp|dib|tif|tiff|tga|jp2|j2k|jpx|heic|heif|webp|avif|"
#Vor_EndArchiv$ = "|zip|7z|rar|tar|tgz|tbz|tbz2|txz|"
#Vor_EndMedien$ = "|mp3|m4a|m4b|aac|wav|flac|ogg|oga|opus|aif|aiff|wma|mid|midi|caf|mp4|m4v|mov|avi|mkv|webm|wmv|flv|mpg|mpeg|3gp|"
; Bei diesen Endungen wird nichts an einer Kennung umgedeutet, und vereinzelte NUL-Zeichen (Logs) sind erlaubt.
; "ts" (auch MPEG-Video) und "plist" (auch binär) fehlen absichtlich: dort entscheidet der Inhalt streng.
#Vor_EndText$ = "|txt|text|md|markdown|rst|adoc|log|csv|tsv|json|jsonl|xml|yaml|yml|toml|ini|cfg|conf|config|properties|env|" +
                "svg|html|htm|css|scss|less|js|mjs|cjs|jsx|tsx|vue|svelte|php|py|pyw|rb|pl|pm|lua|sh|bash|zsh|fish|bat|cmd|ps1|" +
                "c|h|cc|cpp|cxx|hpp|hh|m|mm|cs|java|kt|kts|scala|swift|go|rs|zig|dart|r|jl|sql|pb|pbi|pbf|pbp|asm|s|vb|vbs|" +
                "pas|f|f90|tex|bib|srt|vtt|diff|patch|cmake|mk|gradle|lock|desktop|service|gitignore|gitattributes|" +
                "editorconfig|nfo|strings|ics|vcf|gpx|kml|"

HeaderSection
  #include <sys/types.h>
  #include <sys/stat.h>
  #include <fcntl.h>
  #include <unistd.h>
  static int vor_stat_art(const char *p) {
    struct stat s;
    if (stat(p, &s) != 0) return 0;
    if (S_ISDIR(s.st_mode)) return 1;
#ifdef __APPLE__
    if (s.st_flags & 0x40000000) return 4;                 /* SF_DATALESS: Inhalt noch nicht geladen */
#endif
    return S_ISREG(s.st_mode) ? 2 : 3;
  }
  /* Liest höchstens max Bytes nach p. Öffnet ohne zu warten und prüft erst am offenen Deskriptor, ob es eine normale
     Datei ist (zwischen stat und open könnte ein FIFO stehen). Rückgabe: gelesene Bytes oder -1. */
  static long long vor_oeffnen(const char *p, int *fd) {
    struct stat s;
    int f = open(p, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
    *fd = -1;
    if (f < 0) return -1;
    if (fstat(f, &s) != 0 || !S_ISREG(s.st_mode)) { close(f); return -1; }
    *fd = f;
    return (long long)s.st_size;
  }
  static long long vor_lesen(int fd, char *p, long long max) {
    long long n = 0; ssize_t k;
    while (n < max) {
      k = read(fd, p + n, (size_t)(max - n));
      if (k < 0) { n = -1; break; }
      if (k == 0) break;
      n += k;
    }
    close(fd);
    return n;
  }
EndHeaderSection

; --- Lesen -----------------------------------------------------------------------------------------------------------
; 0 = fehlt, 1 = Ordner, 2 = normale Datei, 3 = FIFO, Gerät, Socket, 4 = nur in der Cloud
Procedure.i VorDateiTyp(pfad.s)
  Protected *u, art.l
  If pfad = "" : ProcedureReturn 0 : EndIf
  *u = UTF8(pfad)
  ! v_art = vor_stat_art((const char*)p_u);
  FreeMemory(*u)
  ProcedureReturn art
EndProcedure

; Die ersten höchstens maxBytes einer normalen Datei. Rückgabe: Puffer (der Aufrufer gibt ihn frei) oder 0 bei jedem
; Fehler. *anzahl = gelesene Bytes (0 bei leerer Datei), *groesse = Dateigröße.
Procedure.i VorLesen(pfad.s, maxBytes.i, *anzahl.Integer, *groesse.Quad)
  Protected *u, fd.l = -1, g.q, n.q, gelesen.q, *p
  *anzahl\i = 0 : *groesse\q = 0
  If VorDateiTyp(pfad) <> 2 : ProcedureReturn 0 : EndIf
  *u = UTF8(pfad)
  ! v_g = vor_oeffnen((const char*)p_u, &v_fd);
  FreeMemory(*u)
  If fd < 0 : ProcedureReturn 0 : EndIf
  *groesse\q = g
  n = g
  If n > maxBytes : n = maxBytes : EndIf
  If n < 0 : n = 0 : EndIf
  *p = AllocateMemory(n + 4)
  If *p = 0 : n = 0 : EndIf
  ! v_gelesen = vor_lesen(v_fd, (char*)p_p, v_n);
  If *p And (gelesen < 0 Or (n > 0 And gelesen = 0)) : FreeMemory(*p) : *p = 0 : EndIf
  If *p : *anzahl\i = gelesen : EndIf
  ProcedureReturn *p
EndProcedure

; #True, wenn ab versatz genau die Zeichen aus muster stehen (jedes Zeichen ein Byte, 1–255)
Procedure.i VorBytes(*p, anzahl.i, versatz.i, muster.s)
  Protected i, n = Len(muster)
  If versatz < 0 Or versatz + n > anzahl : ProcedureReturn #False : EndIf
  For i = 0 To n - 1
    If PeekA(*p + versatz + i) <> Asc(Mid(muster, i + 1, 1)) : ProcedureReturn #False : EndIf
  Next
  ProcedureReturn #True
EndProcedure

; --- Art erkennen ----------------------------------------------------------------------------------------------------
; Kennung am Dateianfang. Rückgabe #Vor_Bild, #Vor_Pdf, #Vor_Archiv, #Vor_Hex oder #Vor_Nichts (keine bekannte).
Procedure.i VorKennung(*p, n.i)
  Protected marke.s, i
  If VorBytes(*p, n, 0, "%PDF") : ProcedureReturn #Vor_Pdf : EndIf
  If VorBytes(*p, n, 0, Chr($89) + "PNG") Or VorBytes(*p, n, 0, Chr($FF) + Chr($D8) + Chr($FF)) Or
     VorBytes(*p, n, 0, "GIF87a") Or VorBytes(*p, n, 0, "GIF89a") Or VorBytes(*p, n, 4, "jP  ")
    ProcedureReturn #Vor_Bild
  EndIf
  If n >= 26 And VorBytes(*p, n, 0, "BM")
    If PeekL(*p + 6) = 0 : ProcedureReturn #Vor_Bild : EndIf      ; reservierte Felder, sonst ist es nur Text „BM…“
  EndIf
  If n >= 8
    If PeekL(*p) = $002A4949 Or PeekL(*p) = $2A004D4D : ProcedureReturn #Vor_Bild : EndIf      ; TIFF
  EndIf
  If VorBytes(*p, n, 0, "RIFF") And VorBytes(*p, n, 8, "WEBP") : ProcedureReturn #Vor_Bild : EndIf
  If VorBytes(*p, n, 4, "ftyp")
    For i = 1 To 9
      marke = StringField("heic|heix|heim|heis|hevc|mif1|msf1|avif|avis", i, "|")
      If VorBytes(*p, n, 8, marke) : ProcedureReturn #Vor_Bild : EndIf
    Next
  EndIf
  If VorBytes(*p, n, 0, "PK" + Chr(3) + Chr(4)) Or VorBytes(*p, n, 0, "PK" + Chr(5) + Chr(6)) Or
     VorBytes(*p, n, 0, "7z" + Chr($BC) + Chr($AF) + Chr($27) + Chr($1C)) Or
     VorBytes(*p, n, 0, "Rar!" + Chr($1A) + Chr(7)) Or VorBytes(*p, n, 257, "ustar")
    ProcedureReturn #Vor_Archiv
  EndIf
  If VorBytes(*p, n, 0, Chr($1F) + Chr($8B)) Or VorBytes(*p, n, 0, "bplist0") : ProcedureReturn #Vor_Hex : EndIf
  ProcedureReturn #Vor_Nichts
EndProcedure

; Endung entscheidet bei Bild, PDF, Archiv und Medien. Alles andere nach Inhalt: Text ohne NUL-Byte → Text, sonst Hex.
; Bekannte Textendungen: Hex nur, wenn ein NUL-Byte in den ersten 512 Bytes steht oder über 1 % NUL-Bytes sind.
Procedure.i VorArtErkennen(pfad.s)
  Protected typ, endung.s, name.s, *p, n.i, groesse.q, art, textEndung, i, nullen, erste = -1
  typ = VorDateiTyp(pfad)
  If typ = 1 : ProcedureReturn #Vor_Ordner : EndIf
  If typ = 4 : ProcedureReturn #Vor_Cloud : EndIf
  If typ <> 2 : ProcedureReturn #Vor_Nichts : EndIf
  name = LCase(GetFilePart(pfad))
  endung = "|" + LCase(GetExtensionPart(pfad)) + "|"
  If FindString(#Vor_EndBild$, endung) : ProcedureReturn #Vor_Bild : EndIf
  If endung = "|pdf|" : ProcedureReturn #Vor_Pdf : EndIf
  If endung = "|stl|" : ProcedureReturn #Vor_Modell : EndIf
  If FindString(#Vor_EndArchiv$, endung) Or Right(name, 7) = ".tar.gz" Or Right(name, 8) = ".tar.bz2" Or Right(name, 7) = ".tar.xz"
    ProcedureReturn #Vor_Archiv
  EndIf
  If FindString(#Vor_EndMedien$, endung) : ProcedureReturn #Vor_Medien : EndIf

  *p = VorLesen(pfad, #Vor_Probe, @n, @groesse)
  If *p = 0 : ProcedureReturn #Vor_Nichts : EndIf
  art = #Vor_Text
  ; UTF-16 mit BOM enthält NUL-Bytes und ist trotzdem Text (FF FE 00 00 wäre UTF-32 → Hex)
  If n >= 2
    If (PeekU(*p) = $FEFF And (n < 4 Or PeekU(*p + 2) <> 0)) Or PeekU(*p) = $FFFE
      FreeMemory(*p)
      ProcedureReturn #Vor_Text
    EndIf
  EndIf
  textEndung = Bool(FindString(#Vor_EndText$, endung) > 0)
  If Not textEndung
    i = VorKennung(*p, n)
    If i <> #Vor_Nichts : art = i : EndIf
  EndIf
  If art = #Vor_Text
    For i = 0 To n - 1
      If PeekA(*p + i) = 0
        nullen + 1
        If erste < 0 : erste = i : EndIf
      EndIf
    Next
    If textEndung
      If (erste >= 0 And erste < 512) Or nullen * 100 > n : art = #Vor_Hex : EndIf
    ElseIf nullen > 0
      art = #Vor_Hex
    EndIf
  EndIf
  FreeMemory(*p)
  ProcedureReturn art
EndProcedure

; --- Text ------------------------------------------------------------------------------------------------------------
; UTF-8 nach UTF-16 in den Puffer *z (mindestens n Zeichen). Rückgabe: Anzahl Zeichen, -1 = ungültig (nur ohne
; ersetzen; mit ersetzen wird jedes falsche Byte zu U+FFFD). gekuerzt: ein am Ende angeschnittenes Zeichen entfällt.
Procedure.i VorAusUtf8(*q.Ascii, n.i, *z.Unicode, gekuerzt.i, ersetzen.i)
  Protected *ende = *q + n, *anfang = *z, b.i, c.i, zeichen.i, rest.i, i.i, gut.i, unten.i, oben.i
  While *q < *ende
    b = *q\a
    If b < $80
      *z\u = b : *z + 2 : *q + 1
      Continue
    EndIf
    unten = $80 : oben = $BF
    If b >= $C2 And b <= $DF
      rest = 1 : zeichen = b & $1F
    ElseIf b >= $E0 And b <= $EF
      rest = 2 : zeichen = b & $0F
      If b = $E0 : unten = $A0 : EndIf                  ; überlang
      If b = $ED : oben = $9F : EndIf                   ; Surrogate
    ElseIf b >= $F0 And b <= $F4
      rest = 3 : zeichen = b & $07
      If b = $F0 : unten = $90 : EndIf
      If b = $F4 : oben = $8F : EndIf                   ; über U+10FFFF
    Else
      rest = 0
    EndIf
    gut = Bool(rest > 0)
    i = 1
    While gut And i <= rest
      If *q + i >= *ende
        If gekuerzt : ProcedureReturn (*z - *anfang) / 2 : EndIf
        gut = #False
      Else
        c = PeekA(*q + i)
        If c < unten Or c > oben
          gut = #False
        Else
          zeichen = (zeichen << 6) | (c & $3F)
          unten = $80 : oben = $BF
          i + 1
        EndIf
      EndIf
    Wend
    If gut
      If zeichen > $FFFF
        zeichen - $10000
        *z\u = $D800 | (zeichen >> 10) : *z + 2
        *z\u = $DC00 | (zeichen & $3FF) : *z + 2
      Else
        *z\u = zeichen : *z + 2
      EndIf
      *q + rest + 1
    ElseIf ersetzen
      *z\u = $FFFD : *z + 2 : *q + 1
    Else
      ProcedureReturn -1
    EndIf
  Wend
  ProcedureReturn (*z - *anfang) / 2
EndProcedure

DataSection
  VorCp1252:                        ; die Bytes $80–$9F; unbelegte werden U+FFFD
  Data.u $20AC, $FFFD, $201A, $0192, $201E, $2026, $2020, $2021, $02C6, $2030, $0160, $2039, $0152, $FFFD, $017D, $FFFD
  Data.u $FFFD, $2018, $2019, $201C, $201D, $2022, $2013, $2014, $02DC, $2122, $0161, $203A, $0153, $FFFD, $017E, $0178
EndDataSection

Procedure.i VorAus1252(*q.Ascii, n.i, *z.Unicode)
  Protected i, b.i
  For i = 1 To n
    b = *q\a
    If b >= $80 And b <= $9F : b = PeekU(?VorCp1252 + (b - $80) * 2) : EndIf
    *z\u = b
    *z + 2 : *q + 1
  Next
  ProcedureReturn n
EndProcedure

Procedure.i VorAusUtf16(*q.Unicode, n.i, *z.Unicode, grossEndian.i, gekuerzt.i)
  Protected i, c.i, anzahl = n / 2
  For i = 1 To anzahl
    c = *q\u
    If grossEndian : c = ((c & $FF) << 8) | (c >> 8) : EndIf
    *z\u = c
    *z + 2 : *q + 2
  Next
  If gekuerzt And anzahl > 0
    If c >= $D800 And c <= $DBFF : anzahl - 1 : EndIf      ; halbes Surrogatpaar am Schnitt
  EndIf
  ProcedureReturn anzahl
EndProcedure

; CRLF und CR → LF, NUL → U+FFFD, im selben Puffer. Rückgabe: neue Anzahl Zeichen.
Procedure.i VorSaeubern(*p, anzahl.i)
  Protected *q.Unicode = *p, *z.Unicode = *p, *ende = *p + anzahl * 2, c.i
  While *q < *ende
    c = *q\u : *q + 2
    If c = 13
      c = 10
      If *q < *ende
        If *q\u = 10 : *q + 2 : EndIf
      EndIf
    ElseIf c = 0
      c = $FFFD
    EndIf
    *z\u = c : *z + 2
  Wend
  ProcedureReturn (*z - *p) / 2
EndProcedure

Procedure.s VorTextLaden(pfad.s, maxBytes.i, *gekuerzt.Integer, *kodierung.String)
  Protected *p, *aus, n.i, groesse.q, anzahl.i, schnitt.i, kodierung.s, text.s
  *gekuerzt\i = #False : *kodierung\s = ""
  *p = VorLesen(pfad, maxBytes, @n, @groesse)
  If *p = 0 : ProcedureReturn "" : EndIf
  schnitt = Bool(groesse > n)
  *aus = AllocateMemory(n * 2 + 4)                      ; nie mehr Zeichen als Bytes
  If *aus = 0
    FreeMemory(*p)
    ProcedureReturn ""
  EndIf
  kodierung = "UTF-8"
  If n >= 3 And VorBytes(*p, n, 0, Chr($EF) + Chr($BB) + Chr($BF))
    anzahl = VorAusUtf8(*p + 3, n - 3, *aus, schnitt, #True)
  ElseIf n >= 2 And PeekU(*p) = $FEFF
    kodierung = "UTF-16 LE"
    anzahl = VorAusUtf16(*p + 2, n - 2, *aus, #False, schnitt)
  ElseIf n >= 2 And PeekU(*p) = $FFFE
    kodierung = "UTF-16 BE"
    anzahl = VorAusUtf16(*p + 2, n - 2, *aus, #True, schnitt)
  Else
    anzahl = VorAusUtf8(*p, n, *aus, schnitt, #False)
    If anzahl < 0
      kodierung = "Windows-1252"
      anzahl = VorAus1252(*p, n, *aus)
    EndIf
  EndIf
  anzahl = VorSaeubern(*aus, anzahl)
  If anzahl > 0 : text = PeekS(*aus, anzahl, #PB_Unicode) : EndIf
  FreeMemory(*aus)
  FreeMemory(*p)
  *gekuerzt\i = schnitt
  *kodierung\s = kodierung
  ProcedureReturn text
EndProcedure

; --- Hex -------------------------------------------------------------------------------------------------------------
Macro VorSetz(zeichen)
  *z\u = zeichen : *z + 2
EndMacro

Macro VorZiffer(wert)
  ziffer = (wert)
  If ziffer > 9 : ziffer + 7 : EndIf
  VorSetz('0' + ziffer)
EndMacro

; Je Zeile: Versatz (8 Stellen), 2 Leerzeichen, 16 Bytes in zwei Achtergruppen, Klartext (nur ASCII, sonst ".")
Procedure.s VorHexLaden(pfad.s, maxBytes.i)
  Protected *p, *aus, *z.Unicode, n.i, groesse.q, zeilen.i, versatz.i, i.i, b.i, ziffer.i, text.s
  *p = VorLesen(pfad, maxBytes, @n, @groesse)
  If *p = 0 : ProcedureReturn "" : EndIf
  zeilen = (n + 15) / 16
  *aus = AllocateMemory(zeilen * 77 * 2 + 4)            ; volle Zeile: 76 Zeichen + LF
  If n > 0 And *aus
    *z = *aus
    While versatz < n
      If versatz > 0 : VorSetz(10) : EndIf
      For i = 28 To 0 Step -4
        VorZiffer((versatz >> i) & $F)
      Next
      VorSetz(' ')
      VorSetz(' ')
      For i = 0 To 15
        If versatz + i < n
          b = PeekA(*p + versatz + i)
          VorZiffer(b >> 4)
          VorZiffer(b & $F)
        Else
          VorSetz(' ')
          VorSetz(' ')
        EndIf
        VorSetz(' ')
        If i = 7 : VorSetz(' ') : EndIf
      Next
      VorSetz(' ')
      For i = 0 To 15
        If versatz + i >= n : Break : EndIf
        b = PeekA(*p + versatz + i)
        If b < 32 Or b > 126 : b = '.' : EndIf
        VorSetz(b)
      Next
      versatz + 16
    Wend
    text = PeekS(*aus, (*z - *aus) / 2, #PB_Unicode)
  EndIf
  If *aus : FreeMemory(*aus) : EndIf
  FreeMemory(*p)
  ProcedureReturn text
EndProcedure

; --- Archive ---------------------------------------------------------------------------------------------------------
; Anzahl der Einträge laut Schlussverzeichnis eines ZIP; -1, wenn es fehlt (abgeschnittene Datei). Ohne diese Prüfung
; listet der Packer ein halbes ZIP ohne Meldung mit 0-B-Einträgen auf. 65535 heißt: ZIP64, Anzahl steht anderswo.
Procedure.i VorZipAnzahl(pfad.s)
  Protected f, groesse.q, n.i, i.i, *p, anzahl.i = -1
  If VorDateiTyp(pfad) <> 2 : ProcedureReturn -1 : EndIf
  f = ReadFile(#PB_Any, pfad)
  If f = 0 : ProcedureReturn -1 : EndIf
  groesse = Lof(f)
  n = 65557                                             ; 22 Bytes Schlussblock + höchstens 65535 Bytes Kommentar
  If n > groesse : n = groesse : EndIf
  If n >= 22
    *p = AllocateMemory(n)
    If *p
      FileSeek(f, groesse - n)
      If ReadData(f, *p, n) = n
        For i = n - 22 To 0 Step -1
          If PeekL(*p + i) = $06054B50
            anzahl = PeekU(*p + i + 10)
            Break
          EndIf
        Next
      EndIf
      FreeMemory(*p)
    EndIf
  EndIf
  CloseFile(f)
  ProcedureReturn anzahl
EndProcedure

; Ein 7z trägt sein Verzeichnis am Ende; der Anfang nennt Lage und Länge. Abgeschnitten listet der Packer sonst ohne
; Meldung „0 Einträge“. *p sind die ersten n Bytes der Datei.
Procedure.i VorSiebenZipGanz(*p, n.i, groesse.q)
  Protected lage.q, laenge.q
  If n < 32 : ProcedureReturn #False : EndIf
  lage = PeekQ(*p + 12) : laenge = PeekQ(*p + 20)
  If lage < 0 Or laenge < 0 Or lage > groesse - 32 : ProcedureReturn #False : EndIf
  ProcedureReturn Bool(laenge <= groesse - 32 - lage)
EndProcedure

; Kopfzeile "3 Einträge, 1,2 KB" (Anzahl und Summe über alle), darunter höchstens maxEintraege Zeilen:
; Größe rechtsbündig (Ordner "DIR"), zwei Leerzeichen, Name. Fehler → "" und *fehler gefüllt.
; Welcher Packer passt? Prüft die Kennung am Anfang und bei ZIP das Verzeichnis am Ende. Rückgabe 0 = geht nicht (*fehler).
; *soll: Zahl der Einträge laut ZIP-Verzeichnis (0 = unbekannt)
Procedure.i VorArchivPlugin(pfad.s, *soll.Integer, *fehler.String)
  Protected *p, n.i, groesse.q, plugin, klein.s, endung.s, soll.i
  *soll\i = 0
  *fehler\s = ""
  *p = VorLesen(pfad, 512, @n, @groesse)
  If *p = 0
    *fehler\s = "Archiv lässt sich nicht lesen"
    ProcedureReturn 0
  EndIf
  klein = LCase(GetFilePart(pfad))
  endung = LCase(GetExtensionPart(pfad))
  If endung = "rar" Or VorBytes(*p, n, 0, "Rar!" + Chr($1A) + Chr(7))
    *fehler\s = "RAR-Archive lassen sich nicht auflisten"
  ElseIf endung = "txz" Or Right(klein, 7) = ".tar.xz"
    *fehler\s = "tar.xz-Archive lassen sich nicht auflisten"
  ElseIf VorBytes(*p, n, 0, "PK" + Chr(3) + Chr(4)) Or VorBytes(*p, n, 0, "PK" + Chr(5) + Chr(6)) Or VorBytes(*p, n, 0, "PK" + Chr(7) + Chr(8))      ; ein TAR beginnt mit dem Dateinamen, etwa „PK-Bericht.txt“
    plugin = #PB_PackerPlugin_Zip
  ElseIf VorBytes(*p, n, 0, "7z" + Chr($BC) + Chr($AF))
    If VorSiebenZipGanz(*p, n, groesse)
      plugin = #PB_PackerPlugin_Lzma
    Else
      *fehler\s = "Archiv nicht lesbar (beschädigt oder unvollständig)"
    EndIf
  ElseIf VorBytes(*p, n, 257, "ustar") Or VorBytes(*p, n, 0, Chr($1F) + Chr($8B)) Or VorBytes(*p, n, 0, "BZh")
    plugin = #PB_PackerPlugin_Tar
  Else
    Select endung                                       ; ohne Kennung: der Packer soll selbst urteilen
      Case "zip" : plugin = #PB_PackerPlugin_Zip
      Case "7z" : plugin = #PB_PackerPlugin_Lzma
      Case "tar" : plugin = #PB_PackerPlugin_Tar
      Default : *fehler\s = "Unbekanntes Archivformat"
    EndSelect
  EndIf
  FreeMemory(*p)
  If plugin = 0 : ProcedureReturn 0 : EndIf
  If plugin = #PB_PackerPlugin_Zip
    soll = VorZipAnzahl(pfad)
    If soll < 0
      *fehler\s = "Archiv nicht lesbar (beschädigt oder unvollständig)"
      ProcedureReturn 0
    EndIf
    If soll = $FFFF : soll = 0 : EndIf
  EndIf
  *soll\i = soll
  ProcedureReturn plugin
EndProcedure

Procedure.s VorArchivListe(pfad.s, maxEintraege.i, *fehler.String)
  Protected plugin, pack, name.s, zeile.s, spalte.s, kopf.s, text.s
  Protected *puffer, *neu, platz.i, belegt.i, anzahl.i, summe.q, gross.q, ordner.i, voll.i, soll.i
  plugin = VorArchivPlugin(pfad, @soll, *fehler)
  If plugin = 0 : ProcedureReturn "" : EndIf

  pack = OpenPack(#PB_Any, pfad, plugin)
  If pack = 0
    *fehler\s = "Archiv nicht lesbar (beschädigt oder verschlüsselt?)"
    ProcedureReturn ""
  EndIf
  platz = 65536
  *puffer = AllocateMemory(platz)
  If *puffer And ExaminePack(pack)
    While NextPackEntry(pack)
      anzahl + 1
      ordner = Bool(PackEntryType(pack) = #PB_Packer_Directory)
      gross = 0
      If Not ordner
        gross = PackEntrySize(pack)
        If gross < 0 : gross = 0 : EndIf
        summe + gross
      EndIf
      If anzahl > maxEintraege : Continue : EndIf
      name = ReplaceString(ReplaceString(PackEntryName(pack), #CR$, "?"), #LF$, "?")
      If ordner
        spalte = "DIR"
        If Right(name, 1) <> "/" : name + "/" : EndIf
      Else
        spalte = FmtGroesse(gross)
      EndIf
      zeile = #LF$ + RSet(spalte, 9) + "  " + name
      If belegt + (Len(zeile) + 1) * 2 > platz
        While belegt + (Len(zeile) + 1) * 2 > platz : platz * 2 : Wend
        *neu = ReAllocateMemory(*puffer, platz)
        If *neu = 0 : voll = #True : Break : EndIf
        *puffer = *neu
      EndIf
      PokeS(*puffer + belegt, zeile, -1, #PB_Unicode)
      belegt + Len(zeile) * 2
    Wend
    ; Ein beschädigtes ZIP endet ohne Meldung: Das Verzeichnis nennt dann mehr Einträge, als ankommen.
    If anzahl < soll
      *fehler\s = "Archiv nicht lesbar (beschädigt oder unvollständig)"
    ElseIf voll
      *fehler\s = "Zu wenig Speicher für die Archivliste"
    Else
      If anzahl = 1 : kopf = "1 Eintrag, " : Else : kopf = Str(anzahl) + " Einträge, " : EndIf
      kopf + FmtGroesse(summe)
      If anzahl > maxEintraege : kopf + " · angezeigt: die ersten " + Str(maxEintraege) : EndIf
      If belegt > 0
        text = kopf + PeekS(*puffer, belegt / 2, #PB_Unicode)
      Else
        text = kopf
      EndIf
    EndIf
  Else
    *fehler\s = "Archiv nicht lesbar (beschädigt oder verschlüsselt?)"
  EndIf
  If *puffer : FreeMemory(*puffer) : EndIf
  ClosePack(pack)
  ProcedureReturn text
EndProcedure

; --- EXIF ------------------------------------------------------------------------------------------------------------
; breite 2 oder 4 Bytes, ohne Vorzeichen; der Aufrufer hat die Grenzen geprüft
Procedure.q VorZahl(*p, breite.i, grossEndian.i)
  Protected i, wert.q
  For i = 0 To breite - 1
    If grossEndian
      wert = (wert << 8) | PeekA(*p + i)
    Else
      wert = wert | (PeekA(*p + i) << (8 * i))
    EndIf
  Next
  ProcedureReturn wert
EndProcedure

; Orientierung aus dem TIFF-Block eines EXIF-Segments (laenge Bytes ab *t). 1 bei allem Unklaren.
Procedure.i VorTiffDrehung(*t, laenge.i)
  Protected gross, ifd.q, anzahl.i, i.i, e.q, art.i, wert.q
  If laenge < 8 : ProcedureReturn 1 : EndIf
  Select PeekU(*t)
    Case $4949 : gross = #False
    Case $4D4D : gross = #True
    Default : ProcedureReturn 1
  EndSelect
  If VorZahl(*t + 2, 2, gross) <> 42 : ProcedureReturn 1 : EndIf
  ifd = VorZahl(*t + 4, 4, gross)
  If ifd < 8 Or ifd + 2 > laenge : ProcedureReturn 1 : EndIf
  anzahl = VorZahl(*t + ifd, 2, gross)
  For i = 0 To anzahl - 1
    e = ifd + 2 + i * 12
    If e + 12 > laenge : Break : EndIf
    If VorZahl(*t + e, 2, gross) = $0112
      art = VorZahl(*t + e + 2, 2, gross)
      If art = 3
        wert = VorZahl(*t + e + 8, 2, gross)
      ElseIf art = 4
        wert = VorZahl(*t + e + 8, 4, gross)
      EndIf
      If wert >= 1 And wert <= 8 : ProcedureReturn wert : EndIf
      Break
    EndIf
  Next
  ProcedureReturn 1
EndProcedure

Procedure.i VorExifDrehung(pfad.s)
  Protected *p, n.i, groesse.q, pos.i, marke.i, laenge.i, ende.i, drehung = 1
  *p = VorLesen(pfad, #Vor_ExifProbe, @n, @groesse)
  If *p = 0 : ProcedureReturn 1 : EndIf
  If n >= 4 And VorBytes(*p, n, 0, Chr($FF) + Chr($D8))
    pos = 2
    While pos + 4 <= n
      If PeekA(*p + pos) <> $FF : Break : EndIf
      marke = PeekA(*p + pos + 1)
      If marke = $FF : pos + 1 : Continue : EndIf                                       ; Füllbyte
      If marke = $01 Or (marke >= $D0 And marke <= $D8) : pos + 2 : Continue : EndIf    ; ohne Länge
      If marke = $D9 Or marke = $DA : Break : EndIf                                     ; Bilddaten: kein EXIF mehr
      laenge = VorZahl(*p + pos + 2, 2, #True)
      If laenge < 2 : Break : EndIf
      ende = pos + 2 + laenge
      If ende > n : ende = n : EndIf                                                    ; Länge größer als die Datei
      If marke = $E1 And pos + 10 <= ende And VorBytes(*p, n, pos + 4, "Exif")
        If PeekU(*p + pos + 8) = 0
          drehung = VorTiffDrehung(*p + pos + 10, ende - (pos + 10))
          Break
        EndIf
      EndIf
      pos + 2 + laenge
    Wend
  EndIf
  FreeMemory(*p)
  ProcedureReturn drehung
EndProcedure

; --- Bildmaße --------------------------------------------------------------------------------------------------------
; Breite und Höhe aus dem Dateikopf (PNG, JPEG, GIF, BMP), ohne zu dekodieren: So lässt sich ein Riesenbild ablehnen,
; bevor es den Speicher füllt. Rückgabe #False = Format unbekannt oder unlesbar.
Procedure.i VorBildMasse(pfad.s, *b.Integer, *h.Integer)
  Protected *p, n.i, groesse.q, pos.i, marke.i, laenge.i, ok = #False
  *b\i = 0 : *h\i = 0
  *p = VorLesen(pfad, #Vor_ExifProbe, @n, @groesse)
  If *p = 0 : ProcedureReturn #False : EndIf
  If n >= 24 And VorBytes(*p, n, 0, Chr($89) + "PNG")
    *b\i = VorZahl(*p + 16, 4, #True) : *h\i = VorZahl(*p + 20, 4, #True)
  ElseIf n >= 10 And VorBytes(*p, n, 0, "GIF8")
    *b\i = VorZahl(*p + 6, 2, #False) : *h\i = VorZahl(*p + 8, 2, #False)
  ElseIf n >= 26 And VorBytes(*p, n, 0, "BM")
    *b\i = Abs(PeekL(*p + 18)) : *h\i = Abs(PeekL(*p + 22))
  ElseIf n >= 4 And VorBytes(*p, n, 0, Chr($FF) + Chr($D8))
    pos = 2
    While pos + 9 <= n
      If PeekA(*p + pos) <> $FF : Break : EndIf
      marke = PeekA(*p + pos + 1)
      If marke = $FF : pos + 1 : Continue : EndIf
      If marke = $01 Or (marke >= $D0 And marke <= $D8) : pos + 2 : Continue : EndIf
      If marke >= $C0 And marke <= $CF And marke <> $C4 And marke <> $C8 And marke <> $CC
        *h\i = VorZahl(*p + pos + 5, 2, #True) : *b\i = VorZahl(*p + pos + 7, 2, #True)
        Break
      EndIf
      laenge = VorZahl(*p + pos + 2, 2, #True)
      If marke = $D9 Or marke = $DA Or laenge < 2 : Break : EndIf
      pos + 2 + laenge
    Wend
  EndIf
  FreeMemory(*p)
  ok = Bool(*b\i > 0 And *h\i > 0)
  ProcedureReturn ok
EndProcedure
