; Tests für suche.pbi: Namen, Joker, versteckte Dateien, Verknüpfungen, Text in Dateien, Auslassen, Treffer auffrischen.
; Alles liegt in einem Wegwerf-Ordner unter GetTemporaryDirectory() mit Präfix simplinc-pb-.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/eintraege.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/kern/leser.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/suche.pbi"
PureUnitOptions(ThreadOnly, MainCode)

Global T.s                  ; Wegwerf-Ordner ohne "/" am Ende
Global Gesperrte, Gross, Ordnerzahl

; --- Helfer ----------------------------------------------------------------------------------------------------------
Procedure Gleich(ist.s, soll.s, was.s)
  Assert(Bool(ist = soll), was + ": ist [" + ist + "] soll [" + soll + "]")
EndProcedure

Procedure Sh(befehl.s)
  Protected p = RunProgram("/bin/sh", "-c " + Chr(34) + befehl + Chr(34), "", #PB_Program_Open | #PB_Program_Hide), code = -1
  If p : WaitProgram(p) : code = ProgramExitCode(p) : CloseProgram(p) : EndIf
  Assert(Bool(code = 0), "sh: " + befehl)
EndProcedure

Procedure Ordner(rel.s)
  Assert(Bool(CreateDirectory(T + "/" + rel) <> 0), "Ordner anlegen: " + rel)
EndProcedure

Procedure Datei(rel.s, inhalt.s = "", format.i = #PB_UTF8)
  Protected f = CreateFile(#PB_Any, T + "/" + rel), i
  Assert(Bool(f <> 0), "anlegen: " + rel)
  If format = #PB_Unicode : WriteStringFormat(f, #PB_Unicode) : EndIf
  If format = #PB_Ascii                               ; Latin-1: Byte für Byte, unabhängig von der Locale
    For i = 1 To Len(inhalt) : WriteAsciiCharacter(f, Asc(Mid(inhalt, i, 1))) : Next
  Else
    WriteString(f, inhalt, format)
  EndIf
  CloseFile(f)
EndProcedure

; „davor“ Bytes Füllung, dann das Wort (UTF-8), dann noch etwas Text
Procedure Grenzdatei(rel.s, davor.i, wort.s)
  Protected f = CreateFile(#PB_Any, T + "/" + rel), *m = AllocateMemory(davor)
  Assert(Bool(f <> 0 And *m <> 0), "anlegen: " + rel)
  FillMemory(*m, davor, 'x')
  WriteData(f, *m, davor)
  WriteString(f, wort + " und noch etwas danach" + #LF$, #PB_UTF8)
  CloseFile(f)
  FreeMemory(*m)
EndProcedure

; Treffer als sortierte Liste relativer Pfade (NFC) „a|b/c“
Procedure.s Ergebnis(*s.Suchlauf)
  Protected NewList n.s(), aus.s
  ForEach *s\Neu()
    AddElement(n()) : n() = SysNFC(Mid(*s\Neu()\VollPfad, Len(T) + 2))
  Next
  SortList(n(), #PB_Sort_Ascending)
  ForEach n()
    If aus <> "" : aus + "|" : EndIf
    aus + n()
  Next
  ProcedureReturn aus
EndProcedure

Procedure.s Suchen(muster.s, imText.i = #False, versteckte.i = #False, home.s = "")
  Protected *s.Suchlauf = SucheNeu(T, muster, imText, versteckte, home), aus.s
  SucheLaufen(*s)
  aus = Ergebnis(*s)
  Gesperrte = *s\Gesperrt : Gross = *s\Gross : Ordnerzahl = *s\Ordnerzahl
  Assert(Bool(*s\Treffer = ListSize(*s\Neu())), "Treffer zählt die Liste")
  Assert(SucheFrei(*s), "SucheFrei")
  ProcedureReturn aus
EndProcedure

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Anlegen()
  T = PfadNormal(GetTemporaryDirectory() + "simplinc-pb-suchtest-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)))
  CreateDirectory(T)
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  If StartsWith(T, PfadNormal(GetTemporaryDirectory()) + "/simplinc-pb-")
    Sh("chmod -R u+rwx '" + T + "'")
    DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

; === Namen ===============================================================================================================
ProcedureUnit Woerter_in_beliebiger_Reihenfolge()
  Ordner("Sub")
  Datei("Rechnung Strom 2024.pdf") : Datei("Sub/2024_strom_rechnung.txt") : Datei("Rechnung Gas 2024.pdf")
  Gleich(Suchen("2024 STROM rechn"), "Rechnung Strom 2024.pdf|Sub/2024_strom_rechnung.txt", "alle Wörter, Groß/klein egal")
  Gleich(Suchen("  strom    gas  "), "", "beide Wörter nötig")
  Gleich(Suchen("sub"), "Sub", "Ordnername trifft, der Inhalt nicht")
  Gleich(Suchen(""), "", "leere Eingabe")
  Gleich(Suchen("   "), "", "nur Leerzeichen")
EndProcedureUnit

ProcedureUnit Umlaute_NFC_und_NFD()
  Protected nfd.s = "a" + Chr($308), nfdU.s = "U" + Chr($308)
  Datei("B" + nfd + "cker.txt") : Datei(Chr($DC) + "bersicht.txt")
  Gleich(Suchen("b" + Chr($E4) + "cker"), "B" + Chr($E4) + "cker.txt", "NFC sucht NFD-Namen")
  Gleich(Suchen(nfdU + "BERSICHT"), Chr($DC) + "bersicht.txt", "NFD sucht NFC-Namen")
  Gleich(Suchen(Chr($FC) + "bersicht"), Chr($DC) + "bersicht.txt", "ü findet Ü")
EndProcedureUnit

ProcedureUnit Joker_ueber_den_ganzen_Namen()
  Datei("bild1.jpg") : Datei("bild12.JPG") : Datei("mein bild1.jpg") : Datei("bild1.jpg.bak")
  Gleich(Suchen("*.jpg"), "bild1.jpg|bild12.JPG|mein bild1.jpg", "* am Anfang")
  Gleich(Suchen("bild?.jpg"), "bild1.jpg", "? ist genau ein Zeichen")
  Gleich(Suchen("mein *1.jpg"), "mein bild1.jpg", "Leerzeichen gehört zum Muster")
EndProcedureUnit

ProcedureUnit Versteckte_an_und_aus()
  Protected *s.Suchlauf
  Ordner(".h") : Datei(".h/ziel drin") : Datei(".ziel") : Datei("ziel")
  Gleich(Suchen("ziel"), "ziel", "aus")
  Gleich(Suchen("ziel", #False, #True), ".h/ziel drin|.ziel|ziel", "an")
  *s = SucheNeu(T, ".ziel", #False, #True, "") : SucheLaufen(*s)
  Assert(Bool(FirstElement(*s\Neu()) And *s\Neu()\Versteckt), "als versteckt markiert")
  SucheFrei(*s)
EndProcedureUnit

ProcedureUnit VollPfad_Ort_Typ_und_Groesse()
  Protected *s.Suchlauf
  Ordner("a") : Ordner("a/2024") : Datei("a/2024/tief.txt", "12345") : Datei("oben tief.txt", "1")
  *s = SucheNeu(T + "/", "tief", #False, #False, "") : SucheLaufen(*s)
  Gleich(Str(ListSize(*s\Neu())), "2", "zwei Treffer")
  FirstElement(*s\Neu())                             ; nahe Ordner zuerst
  Gleich(*s\Neu()\VollPfad, T + "/oben tief.txt", "VollPfad oben")
  Gleich(*s\Neu()\Ort, "", "Ort direkt im Start")
  NextElement(*s\Neu())
  Gleich(*s\Neu()\VollPfad, T + "/a/2024/tief.txt", "VollPfad unten")
  Gleich(*s\Neu()\Ort, "a/2024", "Ort unten")
  Gleich(*s\Neu()\Name, "tief.txt", "Name")
  Assert(Bool(*s\Neu()\Typ = #Typ_Datei And *s\Neu()\Groesse = 5 And *s\Neu()\Datum > 0), "Typ, Größe, Datum")
  SucheFrei(*s)
  Gleich(SucheOrt("/x/y", "/"), "x", "Start ist die Wurzel")
EndProcedureUnit

ProcedureUnit Verknuepfung_wird_nicht_verfolgt()
  Protected *s.Suchlauf
  Ordner("start") : Ordner("draussen") : Datei("draussen/schatz.txt", "Goldwort")
  Sh("cd '" + T + "/start' && ln -s ../draussen verweis && ln -s ../draussen/schatz.txt zeiger && ln -s . selbst")
  *s = SucheNeu(T + "/start", "schatz", #True, #False, "") : SucheLaufen(*s)
  Gleich(Ergebnis(*s), "", "nichts hinter der Verknüpfung")
  Gleich(Str(*s\Ordnerzahl), "1", "nur der Startordner")
  SucheFrei(*s)
  *s = SucheNeu(T + "/start", "Goldwort", #True, #False, "") : SucheLaufen(*s)
  Gleich(Ergebnis(*s), "", "Verknüpfung auf Datei wird nicht geöffnet")
  SucheFrei(*s)
  *s = SucheNeu(T + "/start", "verweis", #False, #False, "") : SucheLaufen(*s)
  Gleich(Ergebnis(*s), "start/verweis", "die Verknüpfung selbst ist ein Treffer")
  Assert(Bool(FirstElement(*s\Neu()) And *s\Neu()\Typ = #Typ_Ordner), "öffnet sich wie ein Ordner")
  SucheFrei(*s)
EndProcedureUnit

ProcedureUnit Abbruch_Merker()
  Protected *s.Suchlauf
  Datei("treffer")
  *s = SucheNeu(T, "treffer", #False, #False, "")
  *s\Abbruch = #True
  SucheLaufen(*s)
  Assert(Bool(*s\Treffer = 0 And ListSize(*s\Neu()) = 0 And *s\Ordnerzahl = 0), "abgebrochen: nichts gelesen")
  SucheFrei(*s)
  Gleich(Suchen("treffer"), "treffer", "ohne Merker")
EndProcedureUnit

; === Text ================================================================================================================
ProcedureUnit Text_in_drei_Kodierungen()
  Protected inhalt.s = "Erste Zeile" + #LF$ + "Die " + Chr($DC) + "berweisung an M" + Chr($FC) + "ller ist da." + #LF$
  Datei("utf8.txt", inhalt, #PB_UTF8) : Datei("latin1.txt", inhalt, #PB_Ascii) : Datei("utf16.txt", inhalt, #PB_Unicode)
  Datei("nfd.txt", "Mu" + Chr($308) + "ller")
  Gleich(Suchen("ERSTE zeile", #True), "latin1.txt|utf16.txt|utf8.txt", "ASCII, ganze Wortfolge")
  Gleich(Suchen(Chr($FC) + "berweisung", #True), "latin1.txt|utf16.txt|utf8.txt", "Umlaut-Wort")
  Gleich(Suchen("M" + Chr($FC) + "ller", #True), "latin1.txt|nfd.txt|utf16.txt|utf8.txt", "auch zerlegter Umlaut im Text")
  Gleich(Suchen("Zeile Erste", #True), "", "im Text zählt die Wortfolge")
  Gleich(Suchen("Erste Zeile", #False), "", "ohne „auch im Text“")
EndProcedureUnit

ProcedureUnit Text_ueber_der_Blockgrenze()
  Protected u.s = Chr($DC) + "bergr" + Chr($F6) + Chr($DF) + "e"
  Grenzdatei("ascii.txt", #SUCHE_BLOCK - 5, "Nadelspitze")
  Grenzdatei("umlaut_im_zeichen.txt", #SUCHE_BLOCK - 1, u)          ; Grenze mitten im Ü
  Grenzdatei("umlaut_im_wort.txt", #SUCHE_BLOCK - 7, u)             ; Grenze mitten im ö
  Gleich(Suchen("nadelspitze", #True), "ascii.txt", "ASCII über 1 MB")
  Gleich(Suchen(LCase(u), #True), "umlaut_im_wort.txt|umlaut_im_zeichen.txt", "Umlaut über 1 MB")
EndProcedureUnit

ProcedureUnit Binaer_und_zu_gross()
  Protected f
  f = CreateFile(#PB_Any, T + "/bin.dat")
  WriteString(f, "Suchwort", #PB_Ascii) : WriteByte(f, 0) : WriteString(f, "Suchwort", #PB_Ascii)
  CloseFile(f)
  Datei("text.txt", "Suchwort")
  Sh("printf Suchwort > '" + T + "/riesig' && dd if=/dev/zero of='" + T + "/riesig' bs=1 count=1 seek=" + Str(#SUCHE_TEXT_MAX) + " 2>/dev/null")
  Gleich(Suchen("suchwort", #True), "text.txt", "Nullbyte zählt nicht")
  Gleich(Str(Gross), "1", "zu große Datei gezählt")
EndProcedureUnit

ProcedureUnit FIFO_blockiert_nicht()
  Protected *s.Suchlauf, fertig
  Sh("mkfifo '" + T + "/rohr'")
  Datei("text.txt", "Suchwort")
  *s = SucheNeu(T, "suchwort", #True, #False, "")
  Assert(SucheLos(*s), "Thread gestartet")              ; mit Frist, damit ein Fehler den Lauf nicht anhält
  fertig = WaitThread(*s\Thread, 5000)
  If Not fertig
    *s\Abbruch = #True
    Sh(": <> '" + T + "/rohr'")
    WaitThread(*s\Thread, 2000)
  EndIf
  Assert(fertig, "Suche hängt am FIFO")
  Gleich(Ergebnis(*s), "text.txt", "Treffer trotz FIFO")
  Assert(Bool(*s\Fertig), "Fertig gesetzt")
  Assert(SucheFrei(*s), "frei nach Thread-Ende")
EndProcedureUnit

; === Auslassen und Auffrischen ===========================================================================================
ProcedureUnit Auslassen()
  Assert(SucheAuslassen("/Volumes", "/", "/Users/t"), "/Volumes von oben")
  Assert(SucheAuslassen("/proc/", "/", ""), "/proc mit Schrägstrich")
  Assert(SucheAuslassen("/Users/t/Library/Containers", "/Users/t", "/Users/t"), "Container")
  Assert(Bool(Not SucheAuslassen("/Volumes", "/Volumes", "")), "Start selbst")
  Assert(Bool(Not SucheAuslassen("/Volumes", "/Volumes/Stick", "")), "Start darunter")
  Assert(SucheAuslassen("/Volumes", "/VolumesAlt", ""), "nur ganze Namen")
  Assert(Bool(Not SucheAuslassen("/Volumes/Stick", "/", "")), "nur der Ordner selbst")
  Assert(Bool(Not SucheAuslassen("/Library/Containers", "/", "")), "ohne home keine ~-Regel")
  Ordner("Library") : Ordner("Library/Containers") : Datei("Library/Containers/geheim")
  Gleich(Suchen("geheim", #False, #False, T), "", "im Durchlauf ausgelassen")
  Gleich(Suchen("containers", #False, #False, T), "Library/Containers", "der Ordner selbst bleibt Treffer")
EndProcedureUnit

ProcedureUnit Pruefen_wirft_Geloeschte_hinaus()
  Protected *a.LeseAuftrag = AllocateStructure(LeseAuftrag), *s.Suchlauf, aus.s
  Ordner("treffer ordner") : Datei("treffer bleibt", "1") : Datei("treffer weg", "1")
  *s = SucheNeu(T, "treffer", #False, #False, "") : SucheLaufen(*s)
  CopyList(*s\Neu(), *a\Eintraege())
  SucheFrei(*s)
  Gleich(Str(ListSize(*a\Eintraege())), "3", "vorher")
  DeleteFile(T + "/treffer weg")
  Datei("treffer bleibt", "1234567")
  SuchePruefen(*a)
  Gleich(Str(ListSize(*a\Eintraege())), "2", "gelöschter Treffer fällt heraus")
  ForEach *a\Eintraege()
    If *a\Eintraege()\Name = "treffer bleibt" : aus = Str(*a\Eintraege()\Groesse) : EndIf
  Next
  Gleich(aus, "7", "Größe erneuert")
  FreeStructure(*a)
EndProcedureUnit

ProcedureUnit Pfade_bereinigen()
  NewList q.s()
  Protected aus.s
  AddElement(q()) : q() = "/a/b/c"
  AddElement(q()) : q() = "/a/b/"
  AddElement(q()) : q() = "/a/bc"
  AddElement(q()) : q() = "/a/b/d/e"
  AddElement(q()) : q() = "/x"
  SuchePfadeBereinigen(q())
  ForEach q() : aus + q() + " " : Next
  Gleich(aus, "/a/b/ /a/bc /x ", "nur der Ordner zählt")
EndProcedureUnit

; Latin-1 ohne Zeilenende: das letzte Byte sieht wie der Anfang eines UTF-8-Zeichens aus
ProcedureUnit Latin1_Umlaut_am_Dateiende()
  Datei("ende.txt", "Gruss an Andr" + Chr($E4), #PB_Ascii)
  Gleich(Suchen("andr" + Chr($E4), #True), "ende.txt", "Wort am Ende einer Latin-1-Datei")
EndProcedureUnit

; UTF-16 Big Endian mit BOM, Fund genau über der Blockgrenze (die Bytes werden blockweise umgedreht)
ProcedureUnit Utf16_Big_Endian()
  Protected f = CreateFile(#PB_Any, T + "/be.txt"), i, w.s = "Straßenbahn", n = 524288 - 6, *m.SucheBytes = AllocateMemory(2 * n)
  Assert(Bool(f <> 0 And *m <> 0), "anlegen")
  WriteAsciiCharacter(f, $FE) : WriteAsciiCharacter(f, $FF)
  For i = 0 To n - 1 : *m\b[2 * i + 1] = 'x' : Next
  WriteData(f, *m, 2 * n) : FreeMemory(*m)
  For i = 1 To Len(w) : WriteAsciiCharacter(f, Asc(Mid(w, i, 1)) >> 8) : WriteAsciiCharacter(f, Asc(Mid(w, i, 1)) & $FF) : Next
  CloseFile(f)
  Gleich(Suchen("STRASSENBAHN", #True), "", "ss ist nicht ß")
  Gleich(Suchen("straßenbahn", #True), "be.txt", "über der Blockgrenze")
EndProcedureUnit
