; Tests für aufraeumen.pbi (Claude, 23.12.2026): Sperrnamen, verwaiste Reste, Pfadprüfung, Suche nur alter eigener Dateien,
; Wegräumen mit gespiegeltem Pfad, Schutz vor Änderung/Link/Neubelegung, Zurücklegen, Abbruch und Entwickler-Ordner.
; Alles liegt in einem eigenen Wegwerf-Ordner unter GetTemporaryDirectory() mit Präfix simplinc-pb-aufraeumen-.
; ArOrte wird immer selbst gefüllt; Papierkorb und Programmliste sind Testhaken. Kein echter Ordner wird angefasst.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/aufraeumen.pbi"
PureUnitOptions(ThreadOnly, MainCode)

Global W.s, O.ArOrte
Global ProgrammDaAntwort.i, DaAnzahl.i, DaLetzte.s
Global KorbAntwort.i, KorbAnzahl.i, KorbPfad.s
Global VorherArt.i
Global NewMap FundPfad.i()
Global NewMap FundEintrag.i()

; --- Testhaken -------------------------------------------------------------------------------------------------------
Procedure.i TestProgrammDa(kennung.s)
  DaAnzahl + 1 : DaLetzte = kennung
  ProcedureReturn ProgrammDaAntwort
EndProcedure

Procedure.i TestKorb(sammel.s)
  KorbAnzahl + 1 : KorbPfad = sammel
  ProcedureReturn KorbAntwort
EndProcedure

; 1 = anhängen, 2 = durch neue Datei ersetzen, 3 = zusätzliche Datei im Ordner anlegen, 4 = ArHalt setzen
Procedure.i TestVorher(pfad.s)
  Protected f
  Select VorherArt
    Case 1
      f = OpenFile(#PB_Any, pfad)
      If f : FileSeek(f, Lof(f)) : WriteString(f, "-NEU", #PB_UTF8) : CloseFile(f) : EndIf
    Case 2
      DeleteFile(pfad)
      f = CreateFile(#PB_Any, pfad)
      If f : WriteString(f, "NEU", #PB_UTF8) : CloseFile(f) : EndIf
    Case 3
      f = CreateFile(#PB_Any, PfadEltern(pfad) + "/zusaetzlich.txt")
      If f : WriteString(f, "ZUSATZ", #PB_UTF8) : CloseFile(f) : EndIf
    Case 4
      ArHalt = #True
  EndSelect
  ProcedureReturn 0
EndProcedure

; --- Helfer ----------------------------------------------------------------------------------------------------------
Procedure.i OrdnerBaum(pfad.s)
  Protected st.SysStat, p.s = PfadNormal(pfad), i
  If p = "" Or p = "/" : ProcedureReturn #False : EndIf
  For i = 2 To Len(p)
    If Mid(p, i, 1) = "/"
      If SysMkdir(Left(p, i - 1), $1C0) <> 0
        If Not SysInfo(Left(p, i - 1), @st) Or SysTyp(@st) <> #SYS_S_IFDIR : ProcedureReturn #False : EndIf
      EndIf
    EndIf
  Next
  If SysMkdir(p, $1C0) <> 0
    If Not SysInfo(p, @st) Or SysTyp(@st) <> #SYS_S_IFDIR : ProcedureReturn #False : EndIf
  EndIf
  ProcedureReturn #True
EndProcedure

Procedure Datei(pfad.s, inhalt.s = "")
  Protected f
  OrdnerBaum(PfadEltern(pfad))
  f = CreateFile(#PB_Any, pfad)
  Assert(Bool(f <> 0), "Datei anlegen: " + pfad)
  If f : WriteString(f, inhalt, #PB_UTF8) : CloseFile(f) : EndIf
EndProcedure

Procedure.s Inhalt(pfad.s)
  Protected f = ReadFile(#PB_Any, pfad), t.s
  If f = 0 : ProcedureReturn "<fehlt>" : EndIf
  t = ReadString(f, #PB_UTF8 | #PB_File_IgnoreEOL)
  CloseFile(f)
  ProcedureReturn t
EndProcedure

Procedure.s Liste(ordner.s)
  Protected d = ExamineDirectory(#PB_Any, ordner, "*"), aus.s, NewList n.s()
  If d = 0 : ProcedureReturn "<fehlt>" : EndIf
  While NextDirectoryEntry(d)
    If DirectoryEntryName(d) <> "." And DirectoryEntryName(d) <> ".." : AddElement(n()) : n() = DirectoryEntryName(d) : EndIf
  Wend
  FinishDirectory(d)
  SortList(n(), #PB_Sort_Ascending)
  ForEach n() : aus + IIfS(Bool(aus <> ""), "|", "") + n() : Next
  ProcedureReturn aus
EndProcedure

Procedure AltZeit(pfad.s)
  Assert(SysRechteZeit(pfad, 0, O\Jetzt - 60 * 86400), "alte Änderungszeit setzen: " + PfadName(pfad))
EndProcedure

Procedure FrischZeit(pfad.s)
  Assert(SysRechteZeit(pfad, 0, O\Jetzt - 3600), "frische Änderungszeit setzen: " + PfadName(pfad))
EndProcedure

Procedure.i Hartlink(von.s, nach.s)
  Protected p = RunProgram("/bin/ln", PfadArg(von) + " " + PfadArg(nach), "", #PB_Program_Open | #PB_Program_Wait | #PB_Program_Hide), ok
  If p : ok = Bool(ProgramExitCode(p) = 0) : CloseProgram(p) : EndIf
  ProcedureReturn ok
EndProcedure

Procedure Merken(List e.ArEintrag())
  ClearMap(FundPfad()) : ClearMap(FundEintrag())
  ForEach e()
    If Not FindMapElement(FundEintrag(), e()\Pfad) : AddMapElement(FundEintrag(), e()\Pfad) : EndIf
    FundEintrag() = 1
    ForEach e()\Datei()
      If Not FindMapElement(FundPfad(), e()\Datei()\Pfad) : AddMapElement(FundPfad(), e()\Datei()\Pfad) : EndIf
      FundPfad() = 1
    Next
  Next
EndProcedure

Procedure.i Gefunden(pfad.s)
  ProcedureReturn Bool(FindMapElement(FundPfad(), pfad))
EndProcedure

Procedure.i EintragDa(pfad.s)
  ProcedureReturn Bool(FindMapElement(FundEintrag(), pfad))
EndProcedure

Procedure AnAlle(List e.ArEintrag())
  ForEach e() : e()\An = 1 : Next
EndProcedure

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Rahmen()
  Protected st.SysStat
  W = PfadNormal(GetTemporaryDirectory()) + "/simplinc-pb-aufraeumen-" + Hex(Random($7FFFFFFF)) + Hex(ElapsedMilliseconds())
  Assert(Bool(CreateDirectory(W) <> 0), "Wegwerf-Ordner anlegen")
  W = SysEchterPfad(W)
  Assert(Bool(W <> "" And FindString(W, "simplinc-pb-aufraeumen-") > 0), "Wegwerf-Ordner aufgelöst: " + W)
  O\Home = W + "/home" : O\Temp = W + "/temp" : O\Temp2 = "" : O\Ablage = O\Home + "/ablage"
  Assert(SysInfo(W, @st), "SysInfo des Wegwerf-Ordners")
  O\Uid = st\Uid
  O\Jetzt = SysTime(0) + 40 * 86400
  O\Tage = 30 : O\Mac = #True
  ClearMap(O\Programm())
  Assert(OrdnerBaum(O\Home) And OrdnerBaum(O\Temp), "Home und Temp angelegt")
  ArTestKorb = 0 : ArTestVorher = 0 : ArProgrammDa = 0 : ArHalt = 0 : ArGezaehlt = 0
  ProgrammDaAntwort = 0 : DaAnzahl = 0 : DaLetzte = ""
  KorbAntwort = #False : KorbAnzahl = 0 : KorbPfad = ""
  VorherArt = 0
  ClearMap(FundPfad()) : ClearMap(FundEintrag())
EndProcedureUnit

ProcedureUnitAfter Weg()
  ArTestKorb = 0 : ArTestVorher = 0 : ArProgrammDa = 0 : ArHalt = 0
  If FindString(W, "simplinc-pb-aufraeumen-") > 0
    DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

; === (1) ArIstGesperrt ================================================================================================
ProcedureUnit Gesperrt_Namen()
  Assert(Bool(ArIstGesperrt("Google")), "Google gesperrt")
  Assert(Bool(ArIstGesperrt("com.brave.Browser")), "com.brave.Browser gesperrt")
  Assert(Bool(ArIstGesperrt("com.apple.x")), "com.apple.x gesperrt")
  Assert(Bool(ArIstGesperrt("group.com.apple.mail")), "group.com.apple.mail gesperrt")
  Assert(Bool(ArIstGesperrt("Dropbox")), "Dropbox gesperrt")
  Assert(Bool(ArIstGesperrt("JetBrains")), "JetBrains gesperrt")
  Assert(Bool(ArIstGesperrt("SimpliNC PB")), "SimpliNC PB gesperrt")
  Assert(Bool(ArIstGesperrt("arc")), "arc gesperrt")
  Assert(Not ArIstGesperrt("archivar"), "archivar nicht gesperrt")
  Assert(Not ArIstGesperrt("zenith"), "zenith nicht gesperrt")
EndProcedureUnit

; === (2) ArVerwaist ===================================================================================================
ProcedureUnit Verwaist_Regeln()
  ClearMap(O\Programm()) : ArProgrammDa = 0
  Assert(Not ArVerwaist(@O, "de.firma.alt"), "leere Programmliste: nie raten")
  AddMapElement(O\Programm(), "de.firma.neu") : O\Programm() = 1
  Assert(Not ArVerwaist(@O, "de.firma.alt"), "gleicher Hersteller installiert")
  ClearMap(O\Programm()) : AddMapElement(O\Programm(), "org.andere.etwas") : O\Programm() = 1
  ProgrammDaAntwort = #True : ArProgrammDa = @TestProgrammDa()
  Assert(Not ArVerwaist(@O, "de.firma.alt"), "ArProgrammDa sagt ja")
  Assert(Bool(DaAnzahl = 1 And DaLetzte = "de.firma.alt"), "ArProgrammDa gefragt: " + Str(DaAnzahl) + " " + DaLetzte)
  ArProgrammDa = 0 : ProgrammDaAntwort = #False
  Assert(Bool(ArVerwaist(@O, "de.firma.alt")), "sonst verwaist")
  Assert(Not ArVerwaist(@O, "ohne.punkt"), "keine Kennung: nein")
  O\Mac = #False
  Assert(Not ArVerwaist(@O, "de.firma.alt"), "Linux ohne flatpak-Liste: nein")
  AddMapElement(O\Programm(), "flatpak:") : O\Programm() = 1
  Assert(Bool(ArVerwaist(@O, "de.firma.alt")), "Linux mit gelesener flatpak-Liste: ja")
  O\Mac = #True
EndProcedureUnit

; === (3) ArErlaubt ====================================================================================================
ProcedureUnit Erlaubt_Pfad_und_Art()
  Protected wz.s = O\Home + "/Library/Logs"
  Assert(Bool(ArErlaubt(@O, #Ar_Protokolle, #ArA_Dateien, wz + "/app/alt.log")), "gültiger Pfad erlaubt")
  Assert(Not ArErlaubt(@O, #Ar_Protokolle, #ArA_Dateien, wz + "/../x.log"), "/../ am Ende abgelehnt")
  Assert(Not ArErlaubt(@O, #Ar_Protokolle, #ArA_Dateien, wz + "/app/../alt.log"), "/../ mitten im Pfad abgelehnt")
  Assert(Not ArErlaubt(@O, #Ar_Protokolle, #ArA_Dateien, wz + "//alt.log"), "doppelter Schrägstrich abgelehnt")
  Assert(Not ArErlaubt(@O, #Ar_Protokolle, #ArA_Dateien, O\Home + "/anderes/alt.log"), "anderer Ordner abgelehnt")
  Assert(Not ArErlaubt(@O, #Ar_Protokolle, #ArA_Dateien, "/etc/hosts"), "fremder Pfad abgelehnt")
  Assert(Not ArErlaubt(@O, #Ar_Protokolle, #ArA_Dateien, wz + "/Dropbox/alt.log"), "gesperrter Name abgelehnt")
  Assert(Not ArErlaubt(@O, #Ar_Protokolle, #ArA_Dateien, wz + "/app/alt.lock"), ".lock abgelehnt")
  Assert(Not ArErlaubt(@O, #Ar_Protokolle, #ArA_Ganz, wz + "/app"), "Art Ganz bei Protokollen abgelehnt")
  Assert(Not ArErlaubt(@O, #Ar_Zwischen, #ArA_Dateien, O\Home + "/Library/Caches/pip/x.dat"), "Entwickler-Ordner in Zwischen abgelehnt")
  Assert(Bool(ArErlaubt(@O, #Ar_Entwickler, #ArA_Ganz, O\Home + "/Library/Caches/pip")), "Entwickler-Ordner ganz erlaubt")
  Assert(Not ArErlaubt(@O, #Ar_Entwickler, #ArA_Dateien, O\Home + "/Library/Caches/pip"), "Entwickler-Ordner nicht als Datei")
  Assert(Not ArErlaubt(@O, #Ar_Entwickler, #ArA_Ganz, O\Home + "/Library/Caches/pip/unter"), "Entwickler nur direkt unter der Wurzel")
EndProcedureUnit

; === (4) Suche: alte eigene Dateien, Datenbankordner, Links, Hardlinks, Sperrendungen ================================
ProcedureUnit Suche_nur_alte_eigene_Dateien()
  Protected NewList e.ArEintrag(), wz.s = O\Home + "/Library/Logs"
  Assert(OrdnerBaum(wz), "Wurzel angelegt")
  Datei(wz + "/app/alt.log", "ALT") : AltZeit(wz + "/app/alt.log")
  Datei(wz + "/app/frisch.log", "FRISCH") : FrischZeit(wz + "/app/frisch.log")
  Datei(wz + "/app/hart_ziel.log", "HART") : AltZeit(wz + "/app/hart_ziel.log")
  Assert(Hartlink(wz + "/app/hart_ziel.log", wz + "/app/hart.log"), "Hardlink angelegt")
  SysSymlink(wz + "/app/alt.log", wz + "/app/link.log")
  Datei(wz + "/app/x.lock", "LOCK") : AltZeit(wz + "/app/x.lock")
  Datei(wz + "/app/y.plist", "PLIST") : AltZeit(wz + "/app/y.plist")
  Datei(wz + "/dbordner/cache.db", "DB") : AltZeit(wz + "/dbordner/cache.db")
  Datei(wz + "/dbordner/unter/tief.log", "TIEF") : AltZeit(wz + "/dbordner/unter/tief.log")
  Datei(wz + "/wurzel_alt.log", "WURZEL") : AltZeit(wz + "/wurzel_alt.log")
  Datei(W + "/draussen/aussen.log", "AUSSEN") : AltZeit(W + "/draussen/aussen.log")
  SysSymlink(W + "/draussen", wz + "/linkordner")
  Assert(Bool(ArSuchen(@O, e(), #Ar_Protokolle)), "Suche läuft durch")
  Merken(e())
  Assert(Gefunden(wz + "/app/alt.log"), "alte Datei gefunden")
  Assert(Not Gefunden(wz + "/app/frisch.log"), "frische Datei nicht gefunden")
  Assert(Not Gefunden(wz + "/app/hart_ziel.log") And Not Gefunden(wz + "/app/hart.log"), "Hardlink-Paar nicht gefunden")
  Assert(Not Gefunden(wz + "/app/link.log"), "Link nicht gefunden")
  Assert(Not Gefunden(wz + "/app/x.lock") And Not Gefunden(wz + "/app/y.plist"), ".lock und .plist nicht gefunden")
  Assert(Not Gefunden(wz + "/dbordner/cache.db") And Not Gefunden(wz + "/dbordner/unter/tief.log"), "Datenbankordner ganz ausgelassen")
  Assert(Not EintragDa(wz + "/dbordner"), "kein Eintrag für den Datenbankordner")
  Assert(Gefunden(wz + "/wurzel_alt.log"), "lose alte Datei direkt unter der Wurzel gefunden")
  Assert(Not Gefunden(W + "/draussen/aussen.log"), "Link-Ordner nicht verfolgt")
  Assert(Bool(MapSize(FundPfad()) = 2), "genau zwei alte Dateien gefunden: " + Str(MapSize(FundPfad())))
EndProcedureUnit

; === (5) Wurzel ist ein Link nach draußen =============================================================================
ProcedureUnit Wurzel_als_Link_nichts_gefunden()
  Protected NewList e.ArEintrag(), wz.s = O\Home + "/Library/Logs"
  Assert(OrdnerBaum(O\Home + "/Library"), "Library angelegt")
  Datei(W + "/draussen/alt.log", "ALT") : AltZeit(W + "/draussen/alt.log")
  Assert(SysSymlink(W + "/draussen", wz) = 0, "Wurzel als Link angelegt")
  Assert(Bool(ArSuchen(@O, e(), #Ar_Protokolle)), "Suche läuft durch")
  Assert(Bool(ListSize(e()) = 0), "nichts gefunden, Einträge: " + Str(ListSize(e())))
EndProcedureUnit

; === (6) Wegräumen spiegelt den Pfad, Umlaute und Leerzeichen bleiben ================================================
ProcedureUnit Wegraeumen_spiegelt_Pfad()
  Protected NewList e.ArEintrag(), wz.s = O\Home + "/Library/Logs", alt.s, ziel.s, inhalt.s, r.ArErgebnis
  inhalt = "Inhalt mit Ümlaut äöü"
  alt = wz + "/Mein Programm/Unterordner/alter Bericht äöü.txt"
  Datei(alt, inhalt) : AltZeit(alt)
  Assert(Bool(ArSuchen(@O, e(), #Ar_Protokolle)), "Suche")
  Merken(e())
  Assert(Gefunden(alt), "alte Datei mit Umlauten und Leerzeichen gefunden")
  AnAlle(e())
  ArAusfuehren(@O, e(), @r)
  Assert(Bool(r\Stopp = 0), "kein Stopp")
  Assert(Bool(r\Weg = 1 And r\Gelassen = 0), "eine Datei weggeräumt, nichts gelassen: " + Str(r\Weg) + "/" + Str(r\Gelassen) + " " + r\Grund)
  Assert(Bool(r\Sammel <> "") And Bool(ArIstSammel(@O, r\Sammel)), "eigener Sammelordner angelegt: " + r\Sammel)
  Assert(Bool(PfadEltern(r\Sammel) = O\Ablage), "Sammelordner in der Ablage")
  Assert(Bool(Left(r\Sammel, Len(O\Ablage + "/" + #Ar_SammelName$)) = O\Ablage + "/" + #Ar_SammelName$), "Sammelname: " + r\Sammel)
  ziel = r\Sammel + alt
  Assert(Bool(FileSize(ziel) > 0), "gespiegelter Pfad im Sammelordner: " + ziel)
  Assert(Bool(Inhalt(ziel) = inhalt), "Inhalt gleich: " + Inhalt(ziel))
  Assert(FileSize(alt) = -1, "Datei am alten Platz weg")
  Assert(Bool(r\Groesse = StringByteLength(inhalt, #PB_UTF8)), "Größe gezählt: " + Str(r\Groesse))
EndProcedureUnit

; === (7) Datei nach der Suche geändert, ersetzt oder gelöscht ========================================================
ProcedureUnit Nach_Suche_geaendert_ersetzt_geloescht()
  Protected NewList e.ArEintrag(), wz.s = O\Home + "/Library/Logs", r.ArErgebnis, p1.s, p2.s, p3.s, f
  p1 = wz + "/app/geaendert.log" : p2 = wz + "/app/ersetzt.log" : p3 = wz + "/app/geloescht.log"
  Datei(p1, "ALT1") : Datei(p2, "ERSETZT_ALT") : Datei(p3, "WEG")
  AltZeit(p1) : AltZeit(p2) : AltZeit(p3)
  Assert(Bool(ArSuchen(@O, e(), #Ar_Protokolle)), "Suche")
  Merken(e())
  Assert(Bool(Gefunden(p1) And Gefunden(p2) And Gefunden(p3)), "alle drei gefunden")
  f = OpenFile(#PB_Any, p1)
  If f : FileSeek(f, Lof(f)) : WriteString(f, "+NEU", #PB_UTF8) : CloseFile(f) : EndIf
  DeleteFile(p2) : Datei(p2, "NEU")
  DeleteFile(p3)
  AnAlle(e())
  ArAusfuehren(@O, e(), @r)
  Assert(Bool(r\Weg = 0), "nichts weggeräumt: " + Str(r\Weg))
  Assert(Bool(r\Gelassen = 3), "drei gelassen: " + Str(r\Gelassen) + " " + r\Grund)
  Assert(Bool(r\Sammel = ""), "kein Sammelordner angelegt")
  Assert(Bool(r\Grund <> ""), "Grund genannt: " + r\Grund)
  Assert(Bool(Inhalt(p1) = "ALT1+NEU"), "geänderte Datei bleibt mit neuem Inhalt: " + Inhalt(p1))
  Assert(Bool(Inhalt(p2) = "NEU"), "ersetzte Datei bleibt: " + Inhalt(p2))
  Assert(FileSize(p3) = -1, "gelöschte Datei bleibt gelöscht")
  Assert(Bool(Liste(O\Ablage) = "<fehlt>"), "Ablage nicht angelegt: " + Liste(O\Ablage))
EndProcedureUnit

; === (8) Elternordner nach der Suche durch einen Link ersetzt =======================================================
ProcedureUnit Elternordner_als_Link_nichts_bewegt()
  Protected NewList e.ArEintrag(), wz.s = O\Home + "/Library/Logs", alt.s, echt.s, r.ArErgebnis
  alt = wz + "/App/alt.log" : echt = wz + "/App_echt"
  Datei(alt, "ALT") : AltZeit(alt)
  Assert(Bool(ArSuchen(@O, e(), #Ar_Protokolle)), "Suche")
  Merken(e()) : Assert(Gefunden(alt), "Datei gefunden")
  Assert(SysRename(wz + "/App", echt) = 0, "Ordner umbenannt")
  Assert(SysSymlink(echt, wz + "/App") = 0, "Link statt Ordner")
  AnAlle(e())
  ArAusfuehren(@O, e(), @r)
  Assert(Bool(r\Weg = 0 And r\Gelassen = 1), "nichts bewegt, eins gelassen: " + Str(r\Weg) + "/" + Str(r\Gelassen) + " " + r\Grund)
  Assert(Bool(r\Sammel = ""), "kein Sammelordner angelegt")
  Assert(Bool(Inhalt(echt + "/alt.log") = "ALT"), "Datei unverändert im echten Ordner: " + Inhalt(echt + "/alt.log"))
  Assert(Bool(Contains(r\Grund, "der Ordner hat sich geändert")), "Grund: " + r\Grund)
EndProcedureUnit

; === (9) ArTestVorher ändert, ersetzt oder legt zusätzlich etwas an ===============================================
ProcedureUnit TestVorher_Greift_ein()
  Protected NewList e.ArEintrag(), wz.s = O\Home + "/Library/Logs", alt.s, r.ArErgebnis
  ArTestVorher = @TestVorher()
  ; a) ändern
  alt = wz + "/A/a.log"
  Datei(alt, "ALT") : AltZeit(alt)
  Assert(Bool(ArSuchen(@O, e(), #Ar_Protokolle)), "Suche a")
  AnAlle(e()) : VorherArt = 1
  ArAusfuehren(@O, e(), @r)
  Assert(Bool(r\Weg = 0 And r\Gelassen = 1), "geänderte nicht weggeräumt: " + Str(r\Weg) + "/" + Str(r\Gelassen) + " " + r\Grund)
  Assert(Bool(Inhalt(alt) = "ALT-NEU"), "liegt wieder am alten Platz mit neuem Inhalt: " + Inhalt(alt))
  Assert(Bool(Contains(r\Grund, "wurde gerade geändert")), "Grund: " + r\Grund)
  Assert(Bool(r\Sammel <> "" And FileSize(r\Sammel + alt) = -1), "nichts im Sammelordner")
  DeleteFile(alt)
  ; b) ersetzen (neue Datei gleichen Namens, anderer Inode und Inhalt)
  r\Sammel = "" : r\Weg = 0 : r\Groesse = 0 : r\Gelassen = 0 : r\Grund = "" : r\Stopp = 0
  alt = wz + "/B/b.log"
  Datei(alt, "ORIGINAL") : AltZeit(alt)
  VorherArt = 2
  ClearList(e())
  Assert(Bool(ArSuchen(@O, e(), #Ar_Protokolle)), "Suche b")
  AnAlle(e())
  ArAusfuehren(@O, e(), @r)
  Assert(Bool(r\Weg = 0 And r\Gelassen = 1), "ersetzte nicht weggeräumt: " + Str(r\Weg) + "/" + Str(r\Gelassen) + " " + r\Grund)
  Assert(Bool(Inhalt(alt) = "NEU"), "ersetzte Datei liegt am alten Platz: " + Inhalt(alt))
  DeleteFile(alt)
  ; c) zusätzlich eine Datei im Ordner anlegen
  r\Sammel = "" : r\Weg = 0 : r\Groesse = 0 : r\Gelassen = 0 : r\Grund = "" : r\Stopp = 0
  alt = wz + "/C/c.log"
  Datei(alt, "CALT") : AltZeit(alt)
  VorherArt = 3
  ClearList(e())
  Assert(Bool(ArSuchen(@O, e(), #Ar_Protokolle)), "Suche c")
  AnAlle(e())
  ArAusfuehren(@O, e(), @r)
  Assert(Bool(r\Weg = 1 And r\Gelassen = 0), "unveränderte Datei wandert: " + Str(r\Weg) + "/" + Str(r\Gelassen) + " " + r\Grund)
  Assert(FileSize(alt) = -1, "Original weg")
  Assert(Bool(Inhalt(wz + "/C/zusaetzlich.txt") = "ZUSATZ"), "zusätzlich angelegte Datei bleibt am alten Platz")
  Assert(Bool(Inhalt(r\Sammel + alt) = "CALT"), "Original liegt im Sammelordner")
EndProcedureUnit

; === (10) Zwei Läufe in derselben Sekunde ============================================================================
ProcedureUnit Zwei_Laeufe_derselben_Sekunde()
  Protected NewList e.ArEintrag(), wz.s = O\Home + "/Library/Logs", r1.ArErgebnis, r2.ArErgebnis, p1.s, p2.s
  p1 = wz + "/A/a.log" : p2 = wz + "/A/b.log"
  Datei(p1, "A") : AltZeit(p1)
  Assert(Bool(ArSuchen(@O, e(), #Ar_Protokolle)), "Suche 1")
  AnAlle(e())
  ArAusfuehren(@O, e(), @r1)
  Assert(Bool(r1\Weg = 1 And r1\Sammel <> ""), "Lauf 1: " + Str(r1\Weg) + " " + r1\Grund)
  Datei(p2, "B") : AltZeit(p2)
  ClearList(e())
  Assert(Bool(ArSuchen(@O, e(), #Ar_Protokolle)), "Suche 2")
  AnAlle(e())
  ArAusfuehren(@O, e(), @r2)
  Assert(Bool(r2\Weg = 1 And r2\Sammel <> ""), "Lauf 2: " + Str(r2\Weg) + " " + r2\Grund)
  Assert(Bool(r2\Sammel <> r1\Sammel), "verschiedene Sammelordner: " + r1\Sammel + " / " + r2\Sammel)
  Assert(Bool(Left(r2\Sammel, Len(r1\Sammel)) = r1\Sammel And Contains(r2\Sammel, " (2)")), "zweiter mit Zusatz (2): " + r2\Sammel)
  Assert(Bool(FileSize(r1\Sammel + p1) > 0 And FileSize(r2\Sammel + p2) > 0), "beide Dateien in ihrem Sammelordner")
EndProcedureUnit

; === (11) ArInKorb nur für eigene Sammelordner in der Ablage ========================================================
ProcedureUnit InKorb_nur_eigene_in_der_Ablage()
  Protected sammel.s, fremd.s, ohne.s, unter.s
  Assert(OrdnerBaum(O\Ablage), "Ablage angelegt")
  sammel = O\Ablage + "/eigen"
  Assert(Bool(SysMkdir(sammel, $1C0) = 0), "eigener Sammelordner")
  Assert(ArMarke(sammel), "Marke geschrieben")
  KorbAntwort = #True : ArTestKorb = @TestKorb()
  Assert(Bool(ArInKorb(@O, sammel)), "eigener Sammelordner aus der Ablage geht in den Korb")
  Assert(Bool(KorbAnzahl = 1 And KorbPfad = sammel), "Papierkorb-Haken mit dem Ordner gerufen")
  KorbAntwort = #False : KorbAnzahl = 0 : KorbPfad = ""
  Assert(Not ArInKorb(@O, sammel), "Rückgabe des Papierkorbs gilt")
  Assert(Bool(KorbAnzahl = 1), "Haken erneut gerufen")
  fremd = W + "/fremd"
  Assert(OrdnerBaum(fremd), "Ordner außerhalb angelegt")
  Assert(ArMarke(fremd), "Marke im fremden Ordner")
  KorbAnzahl = 0
  Assert(Not ArInKorb(@O, fremd) And Bool(KorbAnzahl = 0), "Ordner außerhalb der Ablage abgelehnt")
  ohne = O\Ablage + "/ohne"
  Assert(Bool(SysMkdir(ohne, $1C0) = 0), "Ordner ohne Marke")
  Assert(Not ArInKorb(@O, ohne) And Bool(KorbAnzahl = 0), "Ordner ohne Marke abgelehnt")
  unter = sammel + "/unter"
  Assert(Bool(SysMkdir(unter, $1C0) = 0), "Unterordner angelegt")
  Assert(ArMarke(unter), "Marke im Unterordner")
  Assert(Not ArInKorb(@O, unter) And Bool(KorbAnzahl = 0), "Unterordner der Ablage abgelehnt")
EndProcedureUnit

; === (12) Zurücklegen ================================================================================================
ProcedureUnit Zuruecklegen_legt_alles_zurueck()
  Protected NewList e.ArEintrag(), wz.s = O\Home + "/Library/Logs", p1.s, p2.s, r.ArErgebnis, r2.ArErgebnis, st.SysStat
  p1 = wz + "/A/a.log" : p2 = wz + "/B/b.log"
  Datei(p1, "INHALT A") : Datei(p2, "INHALT B") : AltZeit(p1) : AltZeit(p2)
  Assert(Bool(ArSuchen(@O, e(), #Ar_Protokolle)), "Suche")
  AnAlle(e()) : ArAusfuehren(@O, e(), @r)
  Assert(Bool(r\Weg = 2 And r\Sammel <> ""), "beide weggeräumt: " + Str(r\Weg) + " " + r\Grund)
  Assert(FileSize(p1) = -1 And FileSize(p2) = -1, "alte Plätze leer")
  Assert(Bool(ArZuruecklegen(@O, r\Sammel, @r2)), "alles zurückgelegt, Grund: " + r2\Grund)
  Assert(Bool(r2\Weg = 2 And r2\Gelassen = 0), "zwei zurück, nichts gelassen: " + Str(r2\Weg) + "/" + Str(r2\Gelassen) + " " + r2\Grund)
  Assert(Bool(Inhalt(p1) = "INHALT A" And Inhalt(p2) = "INHALT B"), "Inhalte wieder am alten Platz")
  Assert(Not SysInfo(r\Sammel, @st), "Sammelordner entfernt")
EndProcedureUnit

ProcedureUnit Zuruecklegen_Platz_neu_belegt()
  Protected NewList e.ArEintrag(), wz.s = O\Home + "/Library/Logs", p.s, r.ArErgebnis, r2.ArErgebnis, st.SysStat
  p = wz + "/App/alt.log"
  Datei(p, "ALT") : AltZeit(p)
  Assert(Bool(ArSuchen(@O, e(), #Ar_Protokolle)), "Suche")
  AnAlle(e()) : ArAusfuehren(@O, e(), @r)
  Assert(Bool(r\Weg = 1 And SysInfo(r\Sammel + p, @st)), "Datei im Sammelordner")
  Datei(p, "NEU")
  Assert(Not ArZuruecklegen(@O, r\Sammel, @r2), "Zurücklegen meldet den neu belegten Platz")
  Assert(Bool(r2\Weg = 0 And r2\Gelassen = 1), "eins gelassen: " + Str(r2\Weg) + "/" + Str(r2\Gelassen) + " " + r2\Grund)
  Assert(Bool(Contains(r2\Grund, "dort liegt schon etwas Neues")), "Grund: " + r2\Grund)
  Assert(Bool(Inhalt(p) = "NEU"), "das Neue bleibt unverändert: " + Inhalt(p))
  Assert(Bool(SysInfo(r\Sammel, @st)), "Sammelordner bleibt erhalten")
  Assert(Bool(Inhalt(r\Sammel + p) = "ALT"), "alte Datei bleibt im Sammelordner: " + Inhalt(r\Sammel + p))
EndProcedureUnit

ProcedureUnit Zuruecklegen_fremd_und_untergeschoben()
  Protected r.ArErgebnis, r2.ArErgebnis, r3.ArErgebnis, sammel.s, fremd.s, aussen.s, alt.s, st.SysStat
  OrdnerBaum(O\Ablage)
  fremd = O\Ablage + "/Fremd"
  Assert(Bool(SysMkdir(fremd, $1C0) = 0), "fremder Ordner angelegt")
  Assert(Not ArZuruecklegen(@O, fremd, @r), "Ordner ohne Marke abgelehnt")
  Assert(Bool(Contains(r\Grund, "kein Ordner vom Aufräumen")), "Grund: " + r\Grund)
  Assert(Bool(SysInfo(fremd, @st)), "fremder Ordner bleibt")
  sammel = O\Ablage + "/SimpliNC aufgeräumt 2026-01-01 00.00.00"
  Assert(Bool(SysMkdir(sammel, $1C0) = 0), "Sammelordner angelegt")
  Assert(ArMarke(sammel), "Marke geschrieben")
  aussen = W + "/aussen"
  alt = aussen + "/boese.txt"
  Assert(OrdnerBaum(sammel + aussen), "untergeschobene Ordner angelegt")
  Datei(sammel + alt, "BOESE")
  Assert(Not ArZuruecklegen(@O, sammel, @r2), "untergeschobener Pfad abgelehnt")
  Assert(Bool(r2\Gelassen >= 1), "etwas gelassen: " + r2\Grund)
  Assert(Bool(Contains(r2\Grund, "gehört nicht hierher")), "Grund: " + r2\Grund)
  Assert(FileSize(alt) = -1 And Not SysInfo(aussen, @st), "außerhalb der Wurzeln nichts angelegt")
  Assert(Bool(SysInfo(sammel, @st)), "Sammelordner bleibt")
EndProcedureUnit

; === (13) ArHalt bricht ab ===========================================================================================
ProcedureUnit ArHalt_bricht_ab()
  Protected NewList e.ArEintrag(), wz.s = O\Home + "/Library/Logs", p1.s, p2.s, r.ArErgebnis
  p1 = wz + "/A/a.log" : p2 = wz + "/A/b.log"
  Datei(p1, "A") : Datei(p2, "B") : AltZeit(p1) : AltZeit(p2)
  ArHalt = #True
  Assert(Not ArSuchen(@O, e(), #Ar_Protokolle), "Suche bricht ab")
  Assert(Bool(ListSize(e()) = 0), "nichts gesammelt, Einträge: " + Str(ListSize(e())))
  ArHalt = #False
  ClearList(e())
  Assert(Bool(ArSuchen(@O, e(), #Ar_Protokolle)), "Suche ohne Halt")
  AnAlle(e())
  VorherArt = 4
  ArTestVorher = @TestVorher()
  ArAusfuehren(@O, e(), @r)
  ArTestVorher = 0
  Assert(Bool(r\Weg = 1), "genau eine Datei noch weggeräumt: " + Str(r\Weg) + " " + r\Grund)
  Assert(Bool(r\Gelassen = 0), "nichts als gelassen gezählt: " + Str(r\Gelassen))
  Assert(Bool(FileSize(p1) = -1 Or FileSize(p2) = -1), "eine Datei ist weg")
  Assert(Bool(FileSize(p1) >= 0 Or FileSize(p2) >= 0), "eine Datei bleibt liegen")
EndProcedureUnit

; === (14) Entwickler-Ordner „pip“ als Ganzes ========================================================================
ProcedureUnit Entwickler_pip_ganz_und_frisch()
  Protected NewList e.ArEintrag(), wz.s = O\Home + "/Library/Caches", pip.s, uv.s, frisch.s, r.ArErgebnis, gefunden
  pip = wz + "/pip"
  Datei(pip + "/wheel.whl", "W1") : Datei(pip + "/unter/cache.txt", "C1")
  AltZeit(pip + "/wheel.whl") : AltZeit(pip + "/unter/cache.txt")
  Assert(Bool(ArSuchen(@O, e(), #Ar_Entwickler)), "Suche Entwickler")
  Merken(e())
  Assert(EintragDa(pip), "pip als Ganzes angeboten")
  ForEach e()
    If e()\Pfad = pip
      gefunden = 1
      Assert(Bool(e()\Art = #ArA_Ganz And e()\Name = "pip"), "Art ganz, Name pip")
      Assert(Bool(e()\Anzahl = 2), "zwei Dateien gezählt: " + Str(e()\Anzahl))
      Assert(Bool(ListSize(e()\Datei()) = 1), "ein Eintrag: der Ordner selbst")
    EndIf
  Next
  Assert(Bool(gefunden = 1), "Eintrag für pip gefunden")
  AnAlle(e())
  ArAusfuehren(@O, e(), @r)
  Assert(Bool(r\Weg = 1 And r\Gelassen = 0), "pip als Ganzes weggeräumt: " + Str(r\Weg) + "/" + Str(r\Gelassen) + " " + r\Grund)
  Assert(FileSize(pip) = -1, "pip am alten Platz weg")
  Assert(Bool(Inhalt(r\Sammel + pip + "/wheel.whl") = "W1" And Inhalt(r\Sammel + pip + "/unter/cache.txt") = "C1"), "Inhalt mitgespiegelt")
  ; derselbe Ordner mit einer frischen Datei darin wird nicht mehr angeboten
  Datei(pip + "/alt.bin", "ALT") : AltZeit(pip + "/alt.bin")
  frisch = pip + "/neu.bin"
  Datei(frisch, "FRISCH")
  Assert(SysRechteZeit(frisch, 0, O\Jetzt - 100), "frische Zeit innerhalb von zehn Minuten")
  uv = wz + "/uv"
  Datei(uv + "/x", "ALT") : AltZeit(uv + "/x")
  ClearList(e())
  Assert(Bool(ArSuchen(@O, e(), #Ar_Entwickler)), "Suche Entwickler 2")
  Merken(e())
  Assert(Not EintragDa(pip), "pip mit frischer Datei nicht angeboten")
  Assert(Bool(EintragDa(uv)), "uv daneben weiter angeboten")
EndProcedureUnit

; Echte Fehltreffer vom 23.12.2026: Druckereinstellung des Systems, eigene Kopien, Einstellungen von Skripten, leere Ordner
ProcedureUnit Reste_ohne_Fehltreffer()
  Protected NewList e.ArEintrag(), t.s, p.s = O\Home + "/Library/"
  O\Mac = #True : ClearMap(O\Programm()) : O\Programm("de.probe.da") = 1 : ProgrammDaAntwort = #False : ArProgrammDa = @TestProgrammDa() : O\Jetzt = SysTime(0) + 40 * 86400
  Datei(p + "Preferences/org.cups.PrintingPrefs.plist", "x") : Datei(p + "Preferences/WSJT-X.ini.alt-20260804", "x") : Datei(p + "Preferences/com.skript.Nur.plist", "x")
  Datei(p + "Preferences/com.weg.Programm.plist", "x") : Datei(p + "HTTPStorages/com.weg.Programm/a", "x") : OrdnerBaum(p + "Caches/com.leer.Programm")
  Datei(p + "Application Support/de.probe.Helfer/a", "x")
  Assert(ArSuchen(@O, e(), #Ar_ResteDaten)) : Assert(ArSuchen(@O, e(), #Ar_Reste))
  SortStructuredList(e(), #PB_Sort_Ascending, OffsetOf(ArEintrag\Pfad), #PB_String)
  ForEach e() : t + ReplaceString(e()\Pfad, p, "") + "|" : Next
  AssertString(t, "HTTPStorages/com.weg.Programm|Preferences/com.weg.Programm.plist|")
  Assert(Not ArErlaubt(@O, #Ar_ResteDaten, #ArA_Ganz, p + "Preferences/com.weg.Programm.alt"))
EndProcedureUnit

; Ganze Ordner: Kommt nach der Suche etwas dazu, bleibt alles liegen
ProcedureUnit Ganzer_Ordner_veraendert_bleibt()
  Protected NewList e.ArEintrag(), pip.s = O\Home + "/Library/Caches/pip", r.ArErgebnis
  Datei(pip + "/unter/a", "A") : AltZeit(pip + "/unter/a")
  Assert(ArSuchen(@O, e(), #Ar_Entwickler)) : Merken(e()) : Assert(EintragDa(pip), "pip angeboten")
  Datei(pip + "/unter/neu", "") : AnAlle(e()) : ArAusfuehren(@O, e(), @r)
  Assert(Bool(r\Weg = 0 And r\Gelassen = 1 And r\Sammel = ""), "nichts bewegt: " + Str(r\Weg) + "/" + Str(r\Gelassen) + " " + r\Grund)
  Assert(Bool(Inhalt(pip + "/unter/a") = "A" And FileSize(pip + "/unter/neu") = 0), "beide Dateien noch da")
EndProcedureUnit

; Ordner, die einem anderen Benutzer gehören: weder suchen noch wegräumen noch dorthin zurücklegen
ProcedureUnit Fremder_Ordner_unangetastet()
  Protected NewList e.ArEintrag(), alt.s = O\Home + "/Library/Logs/App/alt.log", r.ArErgebnis, z.ArErgebnis
  Datei(alt, "ALT") : AltZeit(alt)
  Assert(ArSuchen(@O, e(), #Ar_Protokolle)) : Merken(e()) : Assert(Gefunden(alt)) : AnAlle(e())
  O\Uid + 1 : ArAusfuehren(@O, e(), @r)
  Assert(Bool(r\Weg = 0 And r\Gelassen = 1 And FileSize(alt) = 3), "nichts bewegt: " + r\Grund)
  O\Uid - 1 : ClearStructure(@r, ArErgebnis) : InitializeStructure(@r, ArErgebnis) : ArAusfuehren(@O, e(), @r)
  Assert(Bool(r\Weg = 1 And FileSize(alt) = -1), "mit eigenem Ordner geht es")
  O\Uid + 1 : ArZuruecklegen(@O, r\Sammel, @z)
  Assert(Bool(FileSize(alt) = -1 And FileSize(r\Sammel + alt) = 3), "nicht in den fremden Ordner zurückgelegt")
EndProcedureUnit

ProcedureUnit Gesperrt_Cloud_Mega()
  Assert(Bool(ArIstGesperrt("MEGAsync") And ArIstGesperrt("Mega Limited") And ArIstGesperrt("megacmd") And ArIstGesperrt("com.megasync.MEGAsync") And ArIstGesperrt("nz.co.mega.x")))
  Assert(Not ArIstGesperrt("megabau"), "kein Cloud-Dienst")
EndProcedureUnit
