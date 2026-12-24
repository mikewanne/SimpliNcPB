; programme.pbi – installierte Programme finden, starten und ihr Symbol holen (Claude, 22.12.2026)
; macOS: .app-Pakete, Linux: .desktop-Dateien über GIO (kennt auch Flatpak und Snap) oder eine ausführbare Datei.
; Braucht verknuepfung, dateisymbole (DsBild) und PfadArg. Nur im Hauptthread, außer PrgDa().
EnableExplicit

Structure Programm
  Name.s
  Pfad.s
EndStructure

CompilerIf #PB_Compiler_OS = #PB_OS_Linux
  UsePNGImageDecoder()
  Structure PrgKette
    *daten
    *weiter.PrgKette
  EndStructure
  ImportC "-lgio-2.0"
    PrgAlle.i() As "g_app_info_get_all"
    PrgInfoNeu.i(pfad.p-utf8) As "g_desktop_app_info_new_from_filename"
    PrgInfoDatei.i(*info) As "g_desktop_app_info_get_filename"
    PrgInfoName.i(*info) As "g_app_info_get_display_name"
    PrgInfoZeigen.l(*info) As "g_app_info_should_show"
    PrgInfoSymbol.i(*info) As "g_app_info_get_icon"
    PrgInfoStart.l(*info, *dateien, *kontext, *fehler) As "g_app_info_launch"
  EndImport
  ImportC "-lgtk-3"
    PrgThema.i() As "gtk_icon_theme_get_default"
    PrgSymbolSuchen.i(*thema, *symbol, groesse.l, art.l) As "gtk_icon_theme_lookup_by_gicon"
    PrgSymbolLaden.i(*fund, *fehler) As "gtk_icon_info_load_icon"
  EndImport
  ImportC "-lgdk_pixbuf-2.0"
    PrgBildSkaliert.i(*bild, b.l, h.l, art.l) As "gdk_pixbuf_scale_simple"
    PrgBildPng.l(*bild, *puffer, *laenge, art.p-ascii, *namen, *werte, *fehler) As "gdk_pixbuf_save_to_bufferv"
  EndImport
  ImportC "-lglib-2.0"
    PrgKetteFrei(*kette) As "g_list_free"
  EndImport
CompilerEndIf

; Gibt es das Programm noch? (auch aus Threads)
Procedure.i PrgDa(pfad.s)
  ProcedureReturn Bool(FileSize(pfad) <> -1)
EndProcedure

Procedure PrgDazu(List p.Programm(), name.s, pfad.s, Map da.i())
  If name = "" Or FindMapElement(da(), pfad) : ProcedureReturn : EndIf
  da(pfad) = 1 : AddElement(p()) : p()\Name = name : p()\Pfad = pfad
EndProcedure

Procedure PrgSuchen(List p.Programm())
  Protected NewMap da.i(), i, o.s, d, n.s, name.s
  ClearList(p())
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected pool = CocoaMessage(0, 0, "NSAutoreleasePool new"), fm = CocoaMessage(0, 0, "NSFileManager defaultManager"), s, voll.s
    For i = 1 To 6
      o = StringField("/Applications/|/Applications/Utilities/|/System/Applications/|/System/Applications/Utilities/|/System/Library/CoreServices/Applications/|~", i, "|")
      If o = "~" : o = GetHomeDirectory() + "Applications/" : EndIf
      d = ExamineDirectory(#PB_Any, o, "*")
      If d = 0 : Continue : EndIf
      While NextDirectoryEntry(d)
        n = DirectoryEntryName(d)
        If LCase(Right(n, 4)) <> ".app" Or Left(n, 1) = "." : Continue : EndIf
        voll = o + n
        name = VkName(voll)
        s = CocoaMessage(0, fm, "displayNameAtPath:$", @voll)          ; „Rechner“ statt „Calculator“
        If s : name = VkName(PeekS(CocoaMessage(0, s, "UTF8String"), -1, #PB_UTF8)) : EndIf
        PrgDazu(p(), name, voll, da())
      Wend
      FinishDirectory(d)
    Next
    CocoaMessage(0, pool, "drain")
  CompilerElse
    Protected *kette = PrgAlle(), *k.PrgKette = *kette, *t
    While *k
      If PrgInfoZeigen(*k\daten)
        *t = PrgInfoDatei(*k\daten)
        If *t
          n = PeekS(*t, -1, #PB_UTF8) : *t = PrgInfoName(*k\daten)
          If *t : PrgDazu(p(), PeekS(*t, -1, #PB_UTF8), n, da()) : EndIf
        EndIf
      EndIf
      SysGFrei(*k\daten)
      *k = *k\weiter
    Wend
    If *kette : PrgKetteFrei(*kette) : EndIf
  CompilerEndIf
  SortStructuredList(p(), #PB_Sort_Ascending | #PB_Sort_NoCase, OffsetOf(Programm\Name), TypeOf(Programm\Name))
EndProcedure

; Anzeigename eines selbst gewählten Programms
Procedure.s PrgName(pfad.s)
  Protected name.s
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    Protected *i, *t
    If LCase(Right(pfad, 8)) = ".desktop"
      *i = PrgInfoNeu(pfad)
      If *i : *t = PrgInfoName(*i) : If *t : name = PeekS(*t, -1, #PB_UTF8) : EndIf : SysGFrei(*i) : EndIf
    EndIf
  CompilerEndIf
  ProcedureReturn IIfS(Bool(name = ""), VkName(pfad), name)
EndProcedure

; Lässt sich das starten?
Procedure.i PrgBrauchbar(pfad.s)
  Protected st.SysStat
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If LCase(Right(pfad, 4)) = ".app" : ProcedureReturn Bool(FileSize(pfad) = -2) : EndIf
  CompilerElse
    Protected *i
    If LCase(Right(pfad, 8)) = ".desktop"
      *i = PrgInfoNeu(pfad) : If *i : SysGFrei(*i) : EndIf
      ProcedureReturn Bool(*i <> 0)
    EndIf
  CompilerEndIf
  pfad = SysEchterPfad(pfad)
  ProcedureReturn Bool(pfad <> "" And SysInfo(pfad, @st) And SysTyp(@st) = #SYS_S_IFREG And st\Mode & $49)       ; $49 = 0111, ausführbar
EndProcedure

; Prüfskripte (SIMPLINC_PB_STARTPROBE) schreiben nur auf, was gestartet würde. #True = erledigt, nichts starten
Procedure.i PrgProbe(text.s)
  Protected datei.s = GetEnvironmentVariable("SIMPLINC_PB_STARTPROBE"), f
  If datei = "" : ProcedureReturn #False : EndIf
  f = OpenFile(#PB_Any, datei, #PB_File_Append)
  If f : WriteStringN(f, text, #PB_UTF8) : CloseFile(f) : EndIf
  ProcedureReturn #True
EndProcedure

Procedure.i PrgStarten(pfad.s)
  If PrgProbe(pfad) : ProcedureReturn #True : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If LCase(Right(pfad, 4)) = ".app"
      ProcedureReturn Bool(RunProgram("/usr/bin/open", PfadArg(pfad), "") <> 0)
    EndIf
  CompilerElse
    Protected *i, ok
    If LCase(Right(pfad, 8)) = ".desktop"
      *i = PrgInfoNeu(pfad)
      If *i : ok = PrgInfoStart(*i, 0, 0, 0) : SysGFrei(*i) : EndIf
      ProcedureReturn Bool(ok <> 0)
    EndIf
  CompilerEndIf
  ProcedureReturn Bool(RunProgram(pfad, "", GetHomeDirectory()) <> 0)
EndProcedure

; Symbol in px Pixeln oder 0. Nie zwischen StartDrawing und StopDrawing rufen (unter Linux wird hier das Bild erzeugt).
Global NewMap PrgBilder.i()
Procedure.i PrgSymbol(pfad.s, px.i)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    ProcedureReturn DsBild(PfadName(pfad), #True, pfad, px)
  CompilerElse
    Protected k.s = Str(px) + pfad, *i, *g, *f, *b, *k, *png, laenge.i, bild
    If FindMapElement(PrgBilder(), k) : ProcedureReturn PrgBilder() : EndIf
    If LCase(Right(pfad, 8)) = ".desktop"
      *i = PrgInfoNeu(pfad)
      If *i
        *g = PrgInfoSymbol(*i)
        If *g : *f = PrgSymbolSuchen(PrgThema(), *g, px, 0) : EndIf
        If *f : *b = PrgSymbolLaden(*f, 0) : SysGFrei(*f) : EndIf
        If *b
          *k = PrgBildSkaliert(*b, px, px, 2)
          If *k And PrgBildPng(*k, @*png, @laenge, "png", 0, 0, 0) : bild = CatchImage(#PB_Any, *png, laenge) : SysGSpeicherFrei(*png) : EndIf
          If *k : SysGFrei(*k) : EndIf
          SysGFrei(*b)
        EndIf
        SysGFrei(*i)
      EndIf
    EndIf
    PrgBilder(k) = bild
    ProcedureReturn bild
  CompilerEndIf
EndProcedure
