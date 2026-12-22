; Tests zu den Vorschau-Inhalten – pb test tests/test_vorschau.pb
; Alle Dateien liegen in Wegwerf-Ordnern unter GetTemporaryDirectory() (Präfix simplinc-pb-vorschau-).
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/vorschau.pbi"
PureUnitOptions(ThreadOnly, MainCode)
UseZipPacker()
UseLzmaPacker()
UseTarPacker()

Global VorOrdner.s, Gekuerzt.Integer, Kodierung.String, Fehler.String

; --- Helfer ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Vorbereiten()
  VorOrdner = GetTemporaryDirectory() + "simplinc-pb-vorschau-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(999999)) + "/"
  CreateDirectory(VorOrdner)
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  If VorOrdner <> "" And FindString(VorOrdner, GetTemporaryDirectory() + "simplinc-pb-vorschau-") = 1
    DeleteDirectory(VorOrdner, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
  VorOrdner = ""
EndProcedureUnit

; Datei aus Text (UTF-8 ohne BOM)
Procedure.s Schreib(name.s, inhalt.s)
  Protected f = CreateFile(#PB_Any, VorOrdner + name)
  Assert(f, "anlegen: " + name)
  If inhalt <> "" : WriteString(f, inhalt, #PB_UTF8) : EndIf
  CloseFile(f)
  ProcedureReturn VorOrdner + name
EndProcedure

; Datei aus Hexbytes, Leerzeichen erlaubt: "FF D8 00"
Procedure.s Bytes(name.s, hex.s)
  Protected f = CreateFile(#PB_Any, VorOrdner + name), i, rein.s = ReplaceString(hex, " ", "")
  Assert(f, "anlegen: " + name)
  For i = 1 To Len(rein) Step 2
    WriteAsciiCharacter(f, Val("$" + Mid(rein, i, 2)))
  Next
  CloseFile(f)
  ProcedureReturn VorOrdner + name
EndProcedure

Procedure.s Lade(pfad.s, max.i = 1048576)
  Gekuerzt\i = -1 : Kodierung\s = "?"
  ProcedureReturn VorTextLaden(pfad, max, @Gekuerzt, @Kodierung)
EndProcedure

Procedure.s Liste(pfad.s, max.i = 5000)
  Fehler\s = "?"
  ProcedureReturn VorArchivListe(pfad, max, @Fehler)
EndProcedure

Procedure Kuerzen(von.s, nach.s, laenge.i)
  Protected f, *p = AllocateMemory(laenge + 1)
  f = ReadFile(#PB_Any, von) : ReadData(f, *p, laenge) : CloseFile(f)
  f = CreateFile(#PB_Any, nach) : WriteData(f, *p, laenge) : CloseFile(f)
  FreeMemory(*p)
EndProcedure

Procedure Shell(befehl.s)
  Protected p = RunProgram("/bin/sh", "-c " + Chr(34) + "cd '" + VorOrdner + "' && " + befehl + Chr(34), "", #PB_Program_Open | #PB_Program_Hide)
  Assert(p, "sh gestartet")
  WaitProgram(p, 8000)
  Assert(ProgramExitCode(p) = 0, "Befehl: " + befehl)
  CloseProgram(p)
EndProcedure

; --- Art erkennen ----------------------------------------------------------------------------------------------------
ProcedureUnit Art_nach_Endung_Ordner_fehlend_Fifo()
  Protected i, name.s, soll, pipe.s
  Assert(VorArtErkennen(VorOrdner) = #Vor_Ordner, "Ordner")
  Assert(VorArtErkennen(VorOrdner + "gibt-es-nicht.png") = #Vor_Nichts And VorArtErkennen("") = #Vor_Nichts, "fehlt")
  For i = 1 To 14
    name = StringField("a.JPG|a.heic|a.webp|a.avif|a.tga|a.pdf|a.zip|a.7z|a.rar|a.tar.gz|a.tgz|a.mp3|a.mov|a.svg", i, "|")
    Select i
      Case 1 To 5 : soll = #Vor_Bild
      Case 6 : soll = #Vor_Pdf
      Case 7 To 11 : soll = #Vor_Archiv
      Case 12, 13 : soll = #Vor_Medien
      Default : soll = #Vor_Text
    EndSelect
    Assert(VorArtErkennen(Schreib(name, "<svg/>")) = soll, name)
  Next
  Shell("mkfifo pipe.txt")
  pipe = VorOrdner + "pipe.txt"
  Assert(VorArtErkennen(pipe) = #Vor_Nichts, "FIFO wird nicht geöffnet")
  Assert(Lade(pipe) = "" And Kodierung\s = "" And VorHexLaden(pipe, 100) = "" And VorExifDrehung(pipe) = 1, "FIFO: leer")
  Assert(Liste(pipe) = "" And Fehler\s <> "", "FIFO als Archiv")
EndProcedureUnit

ProcedureUnit Art_nach_Inhalt()
  Assert(VorArtErkennen(Schreib("Makefile", "all:" + #LF$ + #TAB$ + "cc x.c" + #LF$)) = #Vor_Text, "Makefile")
  Assert(VorArtErkennen(Schreib("ohne", "%PDF-1.7")) = #Vor_Pdf, "PDF ohne Endung")
  Assert(VorArtErkennen(Bytes("bild", "89 50 4E 47 0D 0A 1A 0A 00 00 00 0D")) = #Vor_Bild, "PNG")
  Assert(VorArtErkennen(Bytes("foto.dat", "00 00 00 18 66 74 79 70 68 65 69 63 00 00")) = #Vor_Bild, "HEIC")
  Assert(VorArtErkennen(Bytes("paket.docx", "50 4B 03 04 14 00 00 00")) = #Vor_Archiv, "ZIP-Kennung")
  Assert(VorArtErkennen(Bytes("roh", "41 42 00 43")) = #Vor_Hex, "NUL ohne Endung")
  Assert(VorArtErkennen(Schreib("BMW", "BMW und andere Autos, lange Zeile zum Auffüllen")) = #Vor_Text, "BM allein ist kein Bild")
  Assert(VorArtErkennen(Schreib("notiz.txt", "%PDF ist ein Format")) = #Vor_Text, "Textendung wird nicht umgedeutet")
  Assert(VorArtErkennen(Bytes("nul.txt", "00 00 00 00 41 42")) = #Vor_Hex, ".txt beginnt mit NUL")
  Assert(VorArtErkennen(Schreib("lang.log", RSet("", 2000, "x"))) = #Vor_Text, "Log")
  Shell("printf '\0' >> lang.log")
  Assert(VorArtErkennen(VorOrdner + "lang.log") = #Vor_Text, "ein NUL weit hinten im Log bleibt Text")
  Assert(VorArtErkennen(Bytes("u16.txt", "FF FE 41 00 42 00")) = #Vor_Text, "UTF-16 LE")
  Assert(VorArtErkennen(Bytes("u16be", "FE FF 00 41")) = #Vor_Text, "UTF-16 BE ohne Endung")
  Assert(VorArtErkennen(Schreib("leer", "")) = #Vor_Text, "leere Datei")
EndProcedureUnit

ProcedureUnit Leere_und_nicht_lesbare_Dateien()
  Protected leer.s = Schreib("leer.jpg", ""), weg.s = VorOrdner + "fehlt.txt", zu.s
  Assert(Lade(leer) = "" And Kodierung\s = "UTF-8" And Gekuerzt\i = #False, "leer: lesbar, kein Text")
  Assert(VorHexLaden(leer, 65536) = "" And VorExifDrehung(leer) = 1, "leer: Hex und EXIF")
  Assert(Lade(weg) = "" And Kodierung\s = "" And Gekuerzt\i = #False, "fehlt: keine Kodierung")
  Assert(VorHexLaden(weg, 65536) = "" And VorExifDrehung(weg) = 1, "fehlt: Hex und EXIF")
  zu = Schreib("gesperrt", "geheim")
  Shell("chmod 000 gesperrt")
  Assert(VorArtErkennen(zu) = #Vor_Nichts And Lade(zu) = "" And Kodierung\s = "", "ohne Leserecht")
EndProcedureUnit

; --- Text ------------------------------------------------------------------------------------------------------------
ProcedureUnit Text_Utf8_Zeilenenden_und_Nul()
  Protected t.s
  t = Lade(Bytes("a.txt", "EF BB BF C3 A4 0D 0A 62 0D 63 0A 00 64 F0 9F 98 80 0D"))
  Assert(t = "ä" + #LF$ + "b" + #LF$ + "c" + #LF$ + Chr($FFFD) + "d" + "😀" + #LF$, "BOM, CRLF, CR, NUL, Emoji")
  Assert(Kodierung\s = "UTF-8" And Gekuerzt\i = #False, Kodierung\s)
  t = Lade(Bytes("b.txt", "EF BB BF 41 FF 42"))
  Assert(t = "A" + Chr($FFFD) + "B" And Kodierung\s = "UTF-8", "mit BOM bleibt es UTF-8")
EndProcedureUnit

ProcedureUnit Text_Utf8_am_Schnitt_zerteilt()
  Protected pfad.s = Bytes("s.txt", "61 C3A4 E282AC F09F9880 7A"), n, soll.s, t.s   ; aä€😀z = 1+2+3+4+1 Bytes
  For n = 1 To 11
    t = Lade(pfad, n)
    Select n
      Case 1, 2 : soll = "a"
      Case 3, 4, 5 : soll = "aä"
      Case 6, 7, 8, 9 : soll = "aä€"
      Case 10 : soll = "aä€" + "😀"
      Default : soll = "aä€" + "😀" + "z"
    EndSelect
    Assert(t = soll And Kodierung\s = "UTF-8", "Schnitt bei " + Str(n) + ": " + t + " / " + Kodierung\s)
    Assert(Gekuerzt\i = Bool(n < 11), "gekürzt bei " + Str(n))
  Next
  t = Lade(Bytes("t.txt", "61 C3"))
  Assert(Kodierung\s = "Windows-1252" And t = "aÃ", "halbes Zeichen am echten Dateiende ist kein UTF-8")
EndProcedureUnit

ProcedureUnit Text_Cp1252_mit_Euro()
  Protected t.s = Lade(Bytes("w.txt", "35 20 80 0D 0A 93 E4 94 9F 81"))
  Assert(t = "5 €" + #LF$ + Chr($201C) + "ä" + Chr($201D) + Chr($0178) + Chr($FFFD), t)
  Assert(Kodierung\s = "Windows-1252", Kodierung\s)
  Lade(Bytes("x.txt", "C0 AF"))
  Assert(Kodierung\s = "Windows-1252", "überlange Folge ist kein UTF-8")
  Lade(Bytes("y.txt", "ED A0 80"))
  Assert(Kodierung\s = "Windows-1252", "Surrogat ist kein UTF-8")
EndProcedureUnit

ProcedureUnit Text_Utf16_beide_Richtungen()
  Protected le.s = Bytes("le.txt", "FF FE 41 00 AC 20 0D 00 0A 00 3D D8 00 DE"), t.s
  t = Lade(le)
  Assert(t = "A€" + #LF$ + "😀" And Kodierung\s = "UTF-16 LE", "LE: " + Kodierung\s)
  t = Lade(Bytes("be.txt", "FE FF 00 41 20 AC 00 0D 00 0A D8 3D DE 00"))
  Assert(t = "A€" + #LF$ + "😀" And Kodierung\s = "UTF-16 BE", "BE: " + Kodierung\s)
  t = Lade(le, 13)
  Assert(t = "A€" + #LF$ And Gekuerzt\i, "halbes Surrogatpaar am Schnitt entfällt")
EndProcedureUnit

; --- Hex -------------------------------------------------------------------------------------------------------------
ProcedureUnit Hex_Zeilen()
  Protected pfad.s = Bytes("h.bin", "00 01 41 7E 7F FF 20 30 31 32 33 34 35 36 37 38 39"), t.s, z1.s, z2.s
  z1 = "00000000  00 01 41 7E 7F FF 20 30  31 32 33 34 35 36 37 38  ..A~.. 012345678"
  z2 = "00000010  39 " + Space(46) + " 9"
  t = VorHexLaden(pfad, 65536)
  Assert(t = z1 + #LF$ + z2, t)
  Assert(VorHexLaden(pfad, 16) = z1, "nur maxBytes")
  t = VorHexLaden(Schreib("g.bin", RSet("", 70000, "x")), 65536)
  Assert(CountString(t, #LF$) = 4095 And Left(StringField(t, 4096, #LF$), 8) = "0000FFF0", "64 KB")
EndProcedureUnit

; --- Archive ---------------------------------------------------------------------------------------------------------
ProcedureUnit Archiv_Liste_zip_7z_tar()
  Protected pack, i, t.s, name.s, quelle.s = Schreib("q.txt", RSet("", 1500, "a"))
  For i = 1 To 2
    name = StringField("a.zip|a.7z", i, "|")
    pack = CreatePack(#PB_Any, VorOrdner + name, Val(StringField(Str(#PB_PackerPlugin_Zip) + "|" + Str(#PB_PackerPlugin_Lzma), i, "|")))
    AddPackFile(pack, quelle, "Bär/eins.txt")
    AddPackFile(pack, quelle, "zwei €.txt")
    AddPackFile(pack, quelle, "drei.txt")
    ClosePack(pack)
    t = Liste(VorOrdner + name)
    Assert(Fehler\s = "" And StringField(t, 1, #LF$) = "3 Einträge, 4,4 KB", name + ": " + t + Fehler\s)
    ; aus dem 7z kommt das ä zerlegt (a + U+0308) zurück – gleich in der Anzeige
    Assert(FindString(ReplaceString(t, "a" + Chr($308), "ä"), #LF$ + "   1,5 KB  Bär/eins.txt"), name + " Zeile: " + t)
    Assert(FindString(t, #LF$ + "   1,5 KB  zwei €.txt") And CountString(t, #LF$) = 3, name + " Zeilen: " + t)
    t = Liste(VorOrdner + name, 1)
    Assert(StringField(t, 1, #LF$) = "3 Einträge, 4,4 KB · angezeigt: die ersten 1" And CountString(t, #LF$) = 1, t)
  Next
  Shell("mkdir o && cp q.txt o/ && tar czf b.tar.gz o && tar cf b.tar o && zip -qr ohne-endung.zip o && mv ohne-endung.zip ohne")
  For i = 1 To 3
    name = StringField("b.tar.gz|b.tar|ohne", i, "|")
    t = Liste(VorOrdner + name)
    Assert(t = "2 Einträge, 1,5 KB" + #LF$ + "      DIR  o/" + #LF$ + "   1,5 KB  o/q.txt", name + ": " + t + Fehler\s)
  Next
  pack = CreatePack(#PB_Any, VorOrdner + "leer.zip", #PB_PackerPlugin_Zip) : ClosePack(pack)
  Assert(Liste(VorOrdner + "leer.zip") = "0 Einträge, 0 B" And Fehler\s = "", "leeres ZIP ist kein Fehler: " + Fehler\s)
EndProcedureUnit

ProcedureUnit Archiv_kaputt_und_Rar()
  Protected pack, i, groesse, name.s, quelle.s = Schreib("q.txt", RSet("", 3000, "a"))
  For i = 1 To 2
    name = StringField("a.zip|a.7z", i, "|")
    pack = CreatePack(#PB_Any, VorOrdner + name, Val(StringField(Str(#PB_PackerPlugin_Zip) + "|" + Str(#PB_PackerPlugin_Lzma), i, "|")))
    For groesse = 1 To 20 : AddPackFile(pack, quelle, "datei" + Str(groesse)) : Next
    ClosePack(pack)
    groesse = FileSize(VorOrdner + name)
    Kuerzen(VorOrdner + name, VorOrdner + "kurz-" + name, groesse / 2)
    Assert(Liste(VorOrdner + "kurz-" + name) = "" And Fehler\s <> "", "abgeschnitten: " + name)
  Next
  For i = 1 To 5
    name = StringField("m.zip|m.7z|m.tar|leer.zip|fehlt.zip", i, "|")
    If i <= 3 : Bytes(name, StringField("50 4B 03 04 71 71 71|37 7A BC AF 27 1C 71 71|71 71 71 71", i, "|")) : EndIf
    If i = 4 : Schreib(name, "") : EndIf
    Assert(Liste(VorOrdner + name) = "" And Fehler\s <> "", "kaputt: " + name)
  Next
  Assert(Liste(Bytes("r.rar", "52 61 72 21 1A 07 00")) = "" And Fehler\s = "RAR-Archive lassen sich nicht auflisten", Fehler\s)
  Assert(Liste(Bytes("getarnt.zip", "52 61 72 21 1A 07 00")) = "" And Fehler\s = "RAR-Archive lassen sich nicht auflisten", "RAR als .zip")
EndProcedureUnit

; --- EXIF ------------------------------------------------------------------------------------------------------------
ProcedureUnit Exif_beide_Byteordnungen()
  Protected mm.s, ii.s
  ; SOI · APP0 · APP1 (Exif, TIFF, IFD0 mit zwei Einträgen: Breite, Orientierung) · EOI
  mm = "FFD8 FFE00004AAAA FFE1002E 457869660000 4D4D002A00000008 0002 " +
       "010000030000000100100000 011200030000000100060000 00000000 FFD9"
  Assert(VorExifDrehung(Bytes("mm.jpg", mm)) = 6, "Motorola")
  ii = "FFD8 FFFF FFE10022 457869660000 49492A0008000000 0100 120103000100000008000000 00000000 FFD9"
  Assert(VorExifDrehung(Bytes("ii.jpg", ii)) = 8, "Intel, mit Füllbyte")
  Assert(VorExifDrehung(Bytes("xmp.jpg", "FFD8 FFE10008687474703A2F " + Mid(ii, 6))) = 8, "XMP davor wird übergangen")
  Assert(VorExifDrehung(Bytes("ohne.jpg", "FFD8 FFDA0002 FFD9")) = 1, "kein EXIF")
EndProcedureUnit

ProcedureUnit Exif_kaputt()
  Protected i, hex.s, kopf.s = "FFD8 FFE10022 457869660000 4D4D002A"
  For i = 1 To 10
    Select i
      Case 1 : hex = "FFD8 FFE1FFFF 457869660000 4D4D"                                   ; Länge weit über das Ende
      Case 2 : hex = "FFD8 FFE10000 457869660000"                                        ; Länge 0
      Case 3 : hex = kopf + "FFFFFFF0 0001 011200030000000100060000"                     ; IFD außerhalb
      Case 4 : hex = kopf + "00000008 FFFF"                                              ; Eintragszahl ohne Einträge
      Case 5 : hex = kopf + "00000008 0001 0112000300000001"                             ; mitten im Eintrag zu Ende
      Case 6 : hex = kopf + "00000008 0001 011200030000000100090000 00000000"            ; Wert 9
      Case 7 : hex = "FFD8 FFE10005 457869660000 4D4D002A00000008 0001 011200030000000100060000" ; Segment zu kurz
      Case 8 : hex = "FFD8 FFE1"
      Case 9 : hex = "FFD8 FFFFFFFFFFFFFFFF"
      Default : hex = "89504E47"
    EndSelect
    Assert(VorExifDrehung(Bytes("k" + Str(i) + ".jpg", hex)) = 1, "Fall " + Str(i))
  Next
EndProcedureUnit

; --- Tempo -----------------------------------------------------------------------------------------------------------
ProcedureUnit Tempo_1MB_Text_und_64KB_Hex()
  Protected f, i, start.q, dauer.q, t.s, pfad.s = VorOrdner + "gross.txt"
  f = CreateFile(#PB_Any, pfad)
  For i = 1 To 40000 : WriteString(f, "Zeile äöü€ mit etwas Text" + #CRLF$, #PB_UTF8) : Next
  CloseFile(f)
  dauer = 9999                                             ; bester von fünf Läufen: Nebenan laufen die anderen Suiten
  For i = 1 To 5 : start = ElapsedMilliseconds() : t = Lade(pfad) : start = ElapsedMilliseconds() - start : If start < dauer : dauer = start : EndIf : Next
  Assert(Gekuerzt\i And Kodierung\s = "UTF-8" And Len(t) > 700000, "1 MB gelesen: " + Str(Len(t)))
  Assert(dauer < 30, "Text " + Str(dauer) + " ms")
  dauer = 9999
  For i = 1 To 5 : start = ElapsedMilliseconds() : t = VorHexLaden(pfad, 65536) : start = ElapsedMilliseconds() - start : If start < dauer : dauer = start : EndIf : Next
  Assert(Len(t) = 4096 * 77 - 1, "Hex-Länge " + Str(Len(t)))
  Assert(dauer < 30, "Hex " + Str(dauer) + " ms")
EndProcedureUnit
