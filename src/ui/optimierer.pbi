; ui/optimierer.pbi – Optimierer: „Aufräumen“ und „Programme“ (deinstallieren), über den Dateifenstern (Claude, 23.12.2026)
; Suche und Ausführung laufen in EINEM Thread, nie zwei zugleich. Nur die großen Entwickler-Ordner werden danach still nachgezählt (OpZaehlt);
; jede Aktion hält diese Zählung zuerst an. Der Hauptthread zeichnet nur aus OpSicht() und der Programmliste.
; Gelöscht wird ausschließlich über kern/aufraeumen.pbi und kern/entfernen.pbi. Nichts geschieht von selbst, jede Aktion fragt vorher.
EnableExplicit

#Ereignis_Optimierer = #PB_Event_FirstCustomValue + 66         ; EventData() = *OpAuftrag
#Op_Zeitgeber = 16

Enumeration OpWas
  #Op_Nichts
  #Op_Suchen
  #Op_Zaehlen               ; Entwickler-Ordner, während die Seite schon bedienbar ist
  #Op_Raeumen
  #Op_Pruefen
  #Op_Entfernen
  #Op_Zurueck
  #Op_InKorb
EndEnumeration

Enumeration OpAktion
  #OpA_Aufraeumen           ; Reiter
  #OpA_Programme            ; Reiter
  #OpA_Zu
  #OpA_Zurueck
  #OpA_Protokoll
  #OpA_Alter
  #OpA_Neu
  #OpA_Los
  #OpA_Halt
  #OpA_RestKorb
  #OpA_RestZurueck
  #OpA_Weg                  ; Programm entfernen, Wert = Nummer
EndEnumeration

Enumeration OpZeilenArt
  #OpZ_Rest                 ; liegen gebliebener Sammelordner
  #OpZ_Gruppe
  #OpZ_Eintrag
  #OpZ_Programm
EndEnumeration

Structure OpAuftrag
  Was.i
  Nr.i
  O.ArOrte
  List E.ArEintrag()
  List P.EnProgramm()
  List Roh.Programm()       ; Linux: Programmliste des Systems, im Hauptthread geholt
  Prog.EnProgramm
  List Weg.s()
  R.ArErgebnis
  List K.EnKorb()
  Korb.s                    ; Linux: Papierkorb-Ordner
  KorbAn.i
  KorbZahl.i
  KorbFehler.s
  Sammel.s
  InKorb.i                  ; der Sammelordner liegt im Papierkorb
  Befehl.s                  ; Linux: fester Text für die Paketverwaltung
  BefehlFehler.s            ; "-" = Kennwortfenster geschlossen
  Fehler.s
  Zusatz.s
  Abbruch.i
EndStructure

Structure OpSicht           ; was der Hauptthread zeigt, gleiche Reihenfolge wie E()
  Gruppe.i
  Name.s
  Pfad.s
  An.i
  Anzahl.i
  Groesse.q                 ; -1 = unbekannt
  Mehr.i
  Art.i
EndStructure
Structure OpZeile
  Art.i
  Nr.i
  Y.i
  H.i
  Bild.i
EndStructure
Structure OpKnopf
  Aktion.i
  Wert.i
  Text.s
  X.i
  Y.i
  B.i
  H.i
  Stark.i                   ; 1 = Hauptknopf, 2 = gewählter Reiter
  Innen.i                   ; steht in der Liste und rollt mit
EndStructure

Global OpDa.i, OpReiter.i, *OpFund.OpAuftrag, OpLaeuft.i, OpMeldung.s, OpFehlerFarbe.i
Global NewList OpSicht.OpSicht(), NewList OpZeile.OpZeile(), NewList OpKnopf.OpKnopf(), NewList OpReste.s()
Global Dim OpAuf.i(#Ar_Gruppen), OpOben.i, OpInhalt.i, OpKopfH.i, OpFussH.i, OpZeilH.i, OpS.d = 1, OpTextH.i
Global OpHoverK.i = -1, OpHoverZ.i = -1, OpCursor.i = -1, OpDruck.i, OpGezaehlt.i, OpWartet.i
Global OpZaehlt.i, OpNr.i                                      ; Zählung läuft noch (löscht der Thread selbst); jeder Start zählt OpNr weiter
Global OpSuchMs.q                                              ; Dauer der letzten Suche, für die Messung
Global OpHeim.s                                                ; Selbsttest: Wegwerf-Ordner statt des echten Benutzerordners
Global OpTestVor.q                                             ; Selbsttest: Sekunden, um die die Uhr vorgeht
Global OpTestAntwort.i, OpTestFrage.s                          ; Selbsttest: beantwortet Rückfragen, ohne ein Fenster zu öffnen

Declare OpMalen()
Declare OpSuchen()

Procedure.s OpOrdner() : ProcedureReturn PfadNormal(EinstOrdner()) : EndProcedure
Procedure.i OpOffen() : ProcedureReturn OpDa : EndProcedure
Procedure.i OpHeikel()                                         ; hier darf man nicht mittendrin aufhören
  ProcedureReturn Bool(OpLaeuft = #Op_Raeumen Or OpLaeuft = #Op_Entfernen Or OpLaeuft = #Op_Zurueck Or OpLaeuft = #Op_InKorb)
EndProcedure

; --- Texte und gemerkte Auswahl -----------------------------------------------------------------------------------------------
Procedure.s OpTitel(g.i)
  ProcedureReturn StringField("Alte Protokolle|Alte Zwischenspeicher|Alte temporäre Dateien|Reste entfernter Programme|Alte Systemaktualisierungen|Papierkorb|Zwischenspeicher von Entwickler-Werkzeugen|Einstellungen entfernter Programme", g + 1, "|")
EndProcedure
Procedure.s OpErklaerung(g.i)
  ProcedureReturn StringField("Mitschriften von Programmen. Die braucht niemand mehr.|Legen Programme bei Bedarf neu an. Browser, Mail und Cloud bleiben unberührt.|Liegen gebliebene Arbeitsdateien.|Zwischenspeicher und Protokolle von Programmen, die nicht mehr da sind.|Geladene Installationsdateien, die schon eingebaut sind.|Leeren ist endgültig. Davor frage ich noch einmal.|pip, Homebrew, npm und andere laden alles neu, wenn sie es brauchen. Das dauert dann.|Nur anhaken, wenn du das Programm nicht wieder installieren willst.", g + 1, "|")
EndProcedure
Procedure.s OpKuerzel(g.i) : ProcedureReturn StringField("protokolle|zwischen|temp|reste|updates|papierkorb|entwickler|daten", g + 1, "|") : EndProcedure
Procedure.i OpTage() : ProcedureReturn IIfI(Bool(Einst\OptimiererTage = 0), 30, ClampI(Einst\OptimiererTage, 7, 365)) : EndProcedure

; Gemerkt werden nur Abweichungen: „+entwickler:pip“, „-zwischen:Spotify“, „-temp:*“. Einstellungen entfernter Programme nie.
Procedure.i OpWahl(g.i, name.s)
  Protected k.s = OpKuerzel(g) + ":", alle = -1
  If g = #Ar_ResteDaten : ProcedureReturn #False : EndIf
  ForEach Einst\OptimiererWahl()
    If Mid(Einst\OptimiererWahl(), 2) = k + name : ProcedureReturn Bool(Left(Einst\OptimiererWahl(), 1) = "+") : EndIf
    If Mid(Einst\OptimiererWahl(), 2) = k + "*" : alle = Bool(Left(Einst\OptimiererWahl(), 1) = "+") : EndIf
  Next
  If alle >= 0 : ProcedureReturn alle : EndIf
  ProcedureReturn Bool(g < #Ar_Entwickler)
EndProcedure
Procedure OpWahlMerken(g.i, name.s, an.i)                      ; name "*" = ganze Gruppe
  Protected k.s = OpKuerzel(g) + ":"
  If g = #Ar_ResteDaten : ProcedureReturn : EndIf
  ForEach Einst\OptimiererWahl()
    If Mid(Einst\OptimiererWahl(), 2) = k + name Or (name = "*" And Mid(Einst\OptimiererWahl(), 2, Len(k)) = k) : DeleteElement(Einst\OptimiererWahl()) : EndIf
  Next
  If OpWahl(g, IIfS(Bool(name = "*"), "", name)) <> Bool(an) And ListSize(Einst\OptimiererWahl()) < 1000
    LastElement(Einst\OptimiererWahl()) : AddElement(Einst\OptimiererWahl()) : Einst\OptimiererWahl() = IIfS(Bool(an), "+", "-") + k + name
  EndIf
EndProcedure

Procedure.i OpSumme(g.i, *an.Integer, *groesse.Quad, *anGroesse.Quad)      ; g = -1: alle. Rückgabe: Zahl der Einträge
  Protected n
  *an\i = 0 : *groesse\q = 0 : *anGroesse\q = 0
  ForEach OpSicht()
    If g >= 0 And OpSicht()\Gruppe <> g : Continue : EndIf
    n + 1 : *groesse\q + MaxI(0, OpSicht()\Groesse) : If OpSicht()\An : *an\i + 1 : *anGroesse\q + MaxI(0, OpSicht()\Groesse) : EndIf
  Next
  ProcedureReturn n
EndProcedure

Procedure OpProtokoll(text.s)
  Protected f, datei.s = OpOrdner() + "/optimierer.log"
  If FileSize(datei) > 1000000 : DeleteFile(datei + ".alt") : RenameFile(datei, datei + ".alt") : EndIf
  f = OpenFile(#PB_Any, datei, #PB_File_Append | #PB_UTF8)
  If f : WriteStringN(f, FormatDate("%dd.%mm.%yyyy %hh:%ii  ", Date()) + ReplaceString(text, #LF$, " "), #PB_UTF8) : CloseFile(f) : EndIf
EndProcedure

Procedure.i OpFragen(titel.s, text.s, k1.s, k2.s, hoehe.i)
  Protected w
  If OpTestAntwort : OpTestFrage + titel + ": " + text + #LF$ : ProcedureReturn OpTestAntwort : EndIf
  DialogOffen = #True : w = DialogWahl(titel, text, k1, k2, "", "", hoehe) : DialogOffen = #False
  ProcedureReturn w
EndProcedure

; --- Orte und Programme ----------------------------------------------------------------------------------------------------------
Procedure OpOrte(*o.ArOrte)
  Protected st.SysStat, t.s
  *o\Mac = Bool(#PB_Compiler_OS = #PB_OS_MacOS)
  *o\Home = SysEchterPfad(PfadNormal(IIfS(Bool(OpHeim <> ""), OpHeim, GetHomeDirectory())))
  *o\Jetzt = SysTime(0) + OpTestVor : *o\Tage = OpTage() : *o\Ablage = OpOrdner() + "/aufgeraeumt"
  If SysInfo(*o\Home, @st) : *o\Uid = st\Uid : EndIf
  If OpHeim <> "" : *o\Temp = *o\Home + "/temp"
  ElseIf *o\Mac
    t = SysEchterPfad(PfadNormal(GetTemporaryDirectory())) : If StartsWith(t, "/private/var/folders/") And EndsWith(t, "/T") : *o\Temp = t : EndIf      ; nur der eigene Ordner
  Else
    *o\Temp = "/tmp" : *o\Temp2 = "/var/tmp"
  EndIf
EndProcedure

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  Procedure.i OpProgrammDa(kennung.s)                          ; LaunchServices: irgendwo ein Programm mit dieser Kennung?
    Protected pool = CocoaMessage(0, 0, "NSAutoreleasePool new"), u
    u = CocoaMessage(0, CocoaMessage(0, 0, "NSWorkspace sharedWorkspace"), "URLForApplicationWithBundleIdentifier:$", @kennung)
    CocoaMessage(0, pool, "drain")
    ProcedureReturn Bool(u <> 0)
  EndProcedure
  Procedure.i OpProgrammLaeuft(kennung.s)
    If kennung = "" : ProcedureReturn #False : EndIf
    ProcedureReturn Bool(CocoaMessage(0, CocoaMessage(0, 0, "NSRunningApplication runningApplicationsWithBundleIdentifier:$", @kennung), "count") > 0)
  EndProcedure
CompilerElse
  Procedure.i OpProgrammLaeuft(kennung.s) : ProcedureReturn #False : EndProcedure
CompilerEndIf

Procedure OpNamenLesen(*o.ArOrte, ordner.s, davor.s, endung.s)
  Protected d = ExamineDirectory(#PB_Any, ordner, "*"), n.s
  If d = 0 : ProcedureReturn : EndIf
  While NextDirectoryEntry(d)
    n = LCase(DirectoryEntryName(d)) : If Left(n, 1) = "." : Continue : EndIf
    If endung <> "" : If Not EndsWith(n, endung) : Continue : EndIf : n = Left(n, Len(n) - Len(endung)) : EndIf
    *o\Programm(davor + n) = 1
  Wend
  FinishDirectory(d) : If davor <> "" Or endung = "" : *o\Programm(IIfS(Bool(davor <> ""), davor, "flatpak:")) = 1 : EndIf
EndProcedure

; Alle Programme und ihre Kennungen, im Thread
Procedure OpProgrammeLesen(*a.OpAuftrag)
  Protected i, l.EnLauf, l2.EnLauf, *o.ArOrte = @*a\O, NewMap symbol.s(), n.s
  ClearMap(*o\Programm())
  If *o\Mac
    If OpHeim = "" : EnAppsLesen(*a\P(), "/Applications", *o\Uid, "") : EndIf
    EnAppsLesen(*a\P(), *o\Home + "/Applications", *o\Uid, "")
    ForEach *a\P() : If *a\P()\Kennung <> "" : *o\Programm(LCase(*a\P()\Kennung)) = 1 : EndIf : Next
    For i = 1 To 3 : OpNamenLesen(*o, StringField(*o\Home + "/Library/LaunchAgents|/Library/LaunchAgents|/Library/LaunchDaemons", i, "|"), "", ".plist") : Next
  Else
    If OpHeim = ""
      OpNamenLesen(*o, "/var/lib/flatpak/app", "", "") : OpNamenLesen(*o, "/snap", "snap:", "")
    EndIf
    OpNamenLesen(*o, *o\Home + "/.local/share/flatpak/app", "", "")
    ForEach *a\Roh()
      If StartsWith(*a\Roh()\Pfad, "/usr/share/applications/")
        AddElement(*a\P()) : *a\P()\Name = *a\Roh()\Name : *a\P()\Pfad = *a\Roh()\Pfad : *a\P()\Art = #En_Apt : *a\P()\Groesse = -1
      Else
        n = PfadName(*a\Roh()\Pfad) : symbol(LCase(Left(n, Len(n) - 8))) = *a\Roh()\Pfad : symbol("snap:" + LCase(StringField(n, 1, "_"))) = *a\Roh()\Pfad
      EndIf
    Next
    EnLaufen("/usr/bin/env", "LC_ALL=C /usr/bin/dpkg-query -S " + PfadArg("/usr/share/applications/*.desktop"), 30000, @l)
    EnLaufen("/usr/bin/env", "LC_ALL=C /usr/bin/dpkg-query -W -f " + PfadArg("${Package}\t${Installed-Size}\n"), 30000, @l2)
    EnAptZuordnen(*a\P(), l\Aus, l2\Aus)
    If FileSize("/usr/bin/flatpak") > 0 : EnLaufen("/usr/bin/env", "LC_ALL=C /usr/bin/flatpak list --app --columns=application,name,size,installation", 30000, @l) : EnFlatpaks(*a\P(), l\Aus) : EndIf
    If FileSize("/usr/bin/snap") > 0 : EnLaufen("/usr/bin/env", "LC_ALL=C /usr/bin/snap list", 15000, @l) : EnSnaps(*a\P(), l\Aus) : EndIf
    ForEach *a\P()
      If *a\P()\Art = #En_Flatpak : *a\P()\Pfad = symbol(LCase(*a\P()\Kennung)) : ElseIf *a\P()\Art = #En_Snap : *a\P()\Pfad = symbol("snap:" + LCase(*a\P()\Kennung)) : EndIf
      If FindString(LCase(*a\P()\Kennung), "simplinc") Or FindString(LCase(*a\P()\Name), "simplinc") : *a\P()\Sperre = "Das ist dieses Programm." : EndIf
    Next
  EndIf
  SortStructuredList(*a\P(), #PB_Sort_Ascending | #PB_Sort_NoCase, OffsetOf(EnProgramm\Name), TypeOf(EnProgramm\Name))
EndProcedure

Procedure OpEintrag(*a.OpAuftrag, gruppe.i, name.s, pfad.s, anzahl.i, groesse.q)       ; etwas, das ein Systembefehl erledigt
  LastElement(*a\E()) : AddElement(*a\E()) : *a\E()\Gruppe = gruppe : *a\E()\Art = #ArA_Befehl : *a\E()\Name = name : *a\E()\Pfad = pfad
  *a\E()\Anzahl = anzahl : *a\E()\Groesse = groesse
EndProcedure

Procedure.s OpMounts()
  Protected f, t.s
  f = ReadFile(#PB_Any, "/proc/self/mountinfo", #PB_UTF8) : If f = 0 : ProcedureReturn "" : EndIf
  While Not Eof(f) : t + ReadString(f) + #LF$ : Wend
  CloseFile(f) : ProcedureReturn t
EndProcedure

; --- Thread ------------------------------------------------------------------------------------------------------------------------
Procedure OpSortieren(*a.OpAuftrag) : SortStructuredList(*a\E(), #PB_Sort_Descending, OffsetOf(ArEintrag\Groesse), TypeOf(ArEintrag\Groesse)) : EndProcedure
Procedure OpThreadSuchen(*a.OpAuftrag)
  Protected g, n, b.q, st.SysStat, *o.ArOrte = @*a\O
  OpProgrammeLesen(*a)
  For g = 0 To #Ar_Gruppen - 1 : If g <> #Ar_Entwickler And (ArHalt Or Not ArSuchen(*o, *a\E(), g)) : Break : EndIf : Next
  If ArHalt : ProcedureReturn : EndIf
  If *o\Mac
    ForEach *a\P()                                             ; geladene macOS-Installationsprogramme
      If StartsWith(LCase(*a\P()\Kennung), "com.apple.installassistant") And SysInfo(*a\P()\Pfad, @st)
        OpEintrag(*a, #Ar_Updates, *a\P()\Name, *a\P()\Pfad, 0, 0) : AddElement(*a\E()\Datei()) : ArMerken(@*a\E()\Datei(), *a\P()\Pfad, @st)
        ArBaum(*o, @*a\E(), *a\P()\Pfad, st\Dev, 0)
      EndIf
    Next
    OpEintrag(*a, #Ar_Papierkorb, "Alles im Papierkorb", "", 0, -1)      ; macOS lässt niemanden hineinsehen
  Else
    If OpHeim = ""
      n = 0 : b = EnSumme("/var/cache/apt/archives", "*.deb", 0, @n) : If b : OpEintrag(*a, #Ar_Updates, "Geladene Pakete", "apt", n, b) : EndIf
      Protected d = ExamineDirectory(#PB_Any, "/var/log/journal", "*")
      If d
        n = 0 : b = 0
        While NextDirectoryEntry(d) : If Left(DirectoryEntryName(d), 1) <> "." : b + EnSumme("/var/log/journal/" + DirectoryEntryName(d), "*@*.journal*", *o\Jetzt - *o\Tage * 86400, @n) : EndIf : Wend
        FinishDirectory(d) : If b : OpEintrag(*a, #Ar_Protokolle, "Mitschriften des Systems", "journal", n, b) : EndIf
      EndIf
    EndIf
    *a\Korb = *o\Home + "/.local/share/Trash" : EnKorbSuchen(*a\Korb, *o\Tage, SysOrtszeit(*o\Jetzt), OpMounts(), *a\K())
    b = 0 : ForEach *a\K() : b + *a\K()\Groesse : Next
    If ListSize(*a\K()) : OpEintrag(*a, #Ar_Papierkorb, "Länger als " + Str(*o\Tage) + " Tage darin", "", ListSize(*a\K()), b) : EndIf
  EndIf
  OpSortieren(*a)
EndProcedure

Procedure OpThreadRaeumen(*a.OpAuftrag)
  Protected l.EnLauf, *o.ArOrte = @*a\O, p.EnProgramm, NewList weg.s(), st.SysStat, t.s
  If *a\KorbAn                                                  ; zuerst, sonst wäre gleich darauf auch das eben Aufgeräumte endgültig weg
    If *o\Mac
      EnLaufen("/usr/bin/osascript", "-e " + PfadArg(~"tell application \"Finder\" to empty trash"), 0, @l)
      If l\Code : *a\KorbFehler = IIfS(Bool(FindString(l\Fehler, "-1743")), "macOS erlaubt es SimpliNC PB nicht (Systemeinstellungen, Datenschutz, Automation)", "der Finder hat abgelehnt") : Else : *a\KorbZahl = 1 : EndIf
    Else
      *a\KorbZahl = EnKorbLeeren(*a\Korb, *o\Tage, SysOrtszeit(*o\Jetzt), OpMounts(), *a\K())
      If *a\KorbZahl < ListSize(*a\K()) : *a\KorbFehler = Str(ListSize(*a\K()) - *a\KorbZahl) + " Einträge ließen sich nicht löschen" : EndIf
    EndIf
  EndIf
  ArAusfuehren(*o, *a\E(), @*a\R)
  If *a\R\Weg And Not *a\R\Stopp And Not ArHalt : *a\InKorb = ArInKorb(*o, *a\R\Sammel) : EndIf
  If *a\R\Sammel <> "" And *a\R\Weg = 0 And Not *a\R\Stopp : ArZuruecklegen(*o, *a\R\Sammel, @*a\R) : EndIf      ; nichts gelungen: leeren Ordner wieder entfernen
  If ArHalt : ProcedureReturn : EndIf
  ForEach *a\E()                                               ; macOS-Installationsprogramme gehen einzeln in den Papierkorb
    If *a\E()\An And *a\E()\Art = #ArA_Befehl And *a\E()\Gruppe = #Ar_Updates And *o\Mac And FirstElement(*a\E()\Datei())
      ClearStructure(@p, EnProgramm) : InitializeStructure(@p, EnProgramm) : p\Art = #En_App : p\Pfad = *a\E()\Pfad : p\Ino = *a\E()\Datei()\Ino
      p\Fremd = Bool(SysInfo(p\Pfad, @st) And st\Uid & $FFFFFFFF <> *o\Uid & $FFFFFFFF)
      ClearList(weg()) : AddElement(weg()) : weg() = p\Pfad
      t = EnEntfernen(@p, weg()) : If t = "" : *a\Zusatz + *a\E()\Name + " liegt im Papierkorb. " : Else : *a\Zusatz + *a\E()\Name + " ist noch da. " : EndIf
    EndIf
  Next
  If *a\Befehl <> ""
    EnLaufen("/usr/bin/pkexec", "/bin/sh -c " + PfadArg(*a\Befehl), 0, @l)
    If l\Code = 126 Or l\Code = 127 : *a\BefehlFehler = "-" : ElseIf l\Code : *a\BefehlFehler = Trim(StringField(l\Fehler, 1, #LF$)) : If *a\BefehlFehler = "" : *a\BefehlFehler = "die Paketverwaltung meldet Fehler " + Str(l\Code) : EndIf : EndIf
  EndIf
EndProcedure

Procedure OpThread(*a.OpAuftrag)
  Select *a\Was
    Case #Op_Suchen : OpThreadSuchen(*a)
    Case #Op_Zaehlen : ArSuchen(@*a\O, *a\E(), #Ar_Entwickler) : OpSortieren(*a)
    Case #Op_Raeumen : OpThreadRaeumen(*a)
    Case #Op_Pruefen : *a\Fehler = EnPruefen(@*a\Prog, *a\Weg())
    Case #Op_Entfernen : *a\Fehler = EnEntfernen(@*a\Prog, *a\Weg())
    Case #Op_Zurueck : ArZuruecklegen(@*a\O, *a\Sammel, @*a\R)
    Case #Op_InKorb : *a\InKorb = ArInKorb(@*a\O, *a\Sammel)
  EndSelect
  *a\Abbruch = ArHalt : If *a\Was = #Op_Zaehlen : OpZaehlt = #False : EndIf
  If LeserHalt : FreeStructure(*a) : Else : PostEvent(#Ereignis_Optimierer, LeserFenster, 0, 0, *a) : EndIf
  LeserZaehlen(-1)
EndProcedure

Procedure.i OpStarten(*a.OpAuftrag, was.i)
  Protected i
  If OpLaeuft : ProcedureReturn #False : EndIf
  If OpZaehlt : ArHalt = #True : While OpZaehlt And i < 600 : Delay(5) : i + 1 : Wend : If OpZaehlt : ProcedureReturn #False : EndIf : EndIf      ; sonst wenige Millisekunden
  OpNr + 1 : *a\Nr = OpNr
  If was = #Op_Suchen : OpSuchMs = ElapsedMilliseconds() : EndIf
  *a\Was = was : ArHalt = #False : ArGezaehlt = 0 : ArWo = ""
  If was = #Op_Zaehlen : OpZaehlt = #True : Else : OpLaeuft = was : EndIf
  LeserZaehlen(1)
  If CreateThread(@OpThread(), *a) = 0 : LeserZaehlen(-1) : OpLaeuft = 0 : OpZaehlt = #False : OpMeldung = "Das ließ sich nicht starten." : ProcedureReturn #False : EndIf
  If OpLaeuft : RemoveWindowTimer(#Fenster, #Op_Zeitgeber) : AddWindowTimer(#Fenster, #Op_Zeitgeber, 200) : EndIf
  ProcedureReturn #True
EndProcedure

Procedure.i OpNeu()
  Protected *a.OpAuftrag = AllocateStructure(OpAuftrag)
  OpOrte(@*a\O)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    ArProgrammDa = @OpProgrammDa()
  CompilerEndIf
  ProcedureReturn *a
EndProcedure

Procedure OpZaehlen()                                          ; Entwickler-Ordner nachreichen
  Protected *a.OpAuftrag
  If OpLaeuft Or OpZaehlt Or *OpFund = 0 Or OpGezaehlt : ProcedureReturn : EndIf
  *a = OpNeu() : CopyMap(*OpFund\O\Programm(), *a\O\Programm())
  If Not OpStarten(*a, #Op_Zaehlen) : FreeStructure(*a) : EndIf
EndProcedure

Procedure OpSuchen()
  Protected *a.OpAuftrag
  If OpLaeuft = #Op_Suchen : OpWartet = #True : ArHalt = #True : ProcedureReturn : EndIf      ; läuft schon: abbrechen und neu
  If OpLaeuft : ProcedureReturn : EndIf
  *a = OpNeu()
  If Not *a\O\Mac And OpHeim = "" : PrgSuchen(*a\Roh()) : EndIf
  ArLiegenGeblieben(@*a\O, OpReste())
  If Not OpStarten(*a, #Op_Suchen) : FreeStructure(*a) : EndIf
  OpMalen()
EndProcedure

; --- Aktionen -------------------------------------------------------------------------------------------------------------------------
Procedure.s OpZahl(n.i, eins.s, viele.s) : ProcedureReturn IIfS(Bool(n = 1), "1 " + eins, FormatNumber(n, 0, ",", ".") + " " + viele) : EndProcedure

Procedure OpRaeumen()
  Protected n, dateien, b.q, t.s, korb, system.s, apt, journal, w, *o.ArOrte, einst.s, hoehe
  If OpLaeuft Or *OpFund = 0 : ProcedureReturn : EndIf
  *o = @*OpFund\O : OpMeldung = ""
  ; Auswahl übertragen; wird ein ganzer Datenordner entfernt, ist sein Zwischenspeicher schon mit dabei
  ResetList(OpSicht())
  ForEach *OpFund\E() : If NextElement(OpSicht()) : *OpFund\E()\An = OpSicht()\An : EndIf : Next
  ForEach OpSicht()
    If OpSicht()\Gruppe = #Ar_ResteDaten And OpSicht()\An
      ForEach *OpFund\E() : If *OpFund\E()\Gruppe = #Ar_Reste And StartsWith(*OpFund\E()\Pfad, OpSicht()\Pfad + "/") : *OpFund\E()\An = #False : EndIf : Next
    EndIf
  Next
  ForEach *OpFund\E()
    If Not *OpFund\E()\An : Continue : EndIf
    If *OpFund\E()\Art <> #ArA_Befehl : n + 1 : dateien + *OpFund\E()\Anzahl : b + *OpFund\E()\Groesse : If *OpFund\E()\Gruppe = #Ar_ResteDaten : einst + ", " + *OpFund\E()\Name : EndIf
    ElseIf *OpFund\E()\Gruppe = #Ar_Papierkorb : korb = #True
    ElseIf *OpFund\E()\Pfad = "apt" : apt = #True
    ElseIf *OpFund\E()\Pfad = "journal" : journal = #True
    Else : system + ", „" + *OpFund\E()\Name + "“" : EndIf
  Next
  If n = 0 And Not korb And Not apt And Not journal And system = "" : OpMeldung = "Es ist nichts angehakt." : OpMalen() : ProcedureReturn : EndIf
  If n : t = OpZahl(dateien, "Datei", "Dateien") + " (" + FmtGroesse(b) + ") kommen zusammen in einem Ordner in den Papierkorb. Der Platz wird frei, wenn du ihn leerst. Bis dahin holst du mit „Zurücklegen“ alles wieder." + #LF$ : EndIf
  If einst <> "" : t + #LF$ + "Darunter Einstellungen und Daten von: " + Mid(einst, 3) + "." + #LF$ : EndIf
  If system <> "" : t + #LF$ + "In den Papierkorb: " + Mid(system, 3) + "." + #LF$ : EndIf
  If apt Or journal
    t + #LF$ + "Endgültig weg, nach deinem Kennwort: " + IIfS(apt, "geladene Pakete", "") + IIfS(Bool(apt And journal), " und ", "") + IIfS(journal, "Mitschriften des Systems, die älter als " + Str(OpTage()) + " Tage sind", "") + "." + #LF$
  EndIf
  If n Or apt Or journal Or system <> ""
    hoehe = 200 + IIfI(Bool(einst <> ""), 40, 0) + IIfI(Bool(apt Or journal Or system <> ""), 40, 0)
    If OpFragen("Aufräumen", t, "Aufräumen", "Abbrechen", hoehe) <> 1 : ProcedureReturn : EndIf
  EndIf
  If korb
    w = OpFragen("Papierkorb leeren", IIfS(*o\Mac, "Alles, was jetzt im Papierkorb liegt, wird endgültig gelöscht. Das lässt sich nicht zurückholen.", OpZahl(ListSize(*OpFund\K()), "Eintrag", "Einträge") + " im Papierkorb, älter als " + Str(OpTage()) + " Tage, werden endgültig gelöscht. Das lässt sich nicht zurückholen."), "Nicht leeren", "Endgültig leeren", 170)
    korb = Bool(w = 2)
    If Not korb And n = 0 And Not apt And Not journal And system = "" : ProcedureReturn : EndIf
  EndIf
  If OpLaeuft Or *OpFund = 0 : ProcedureReturn : EndIf          ; während der Frage hat sich etwas getan
  *OpFund\KorbAn = korb : *OpFund\Befehl = EnSystemBefehl(apt, journal, OpTage())
  OpStarten(*OpFund, #Op_Raeumen) : OpMalen()
EndProcedure

Procedure OpEntfernenFragen(nr.i)                              ; erst prüfen lassen, was alles mitginge
  Protected *a.OpAuftrag
  If OpLaeuft Or *OpFund = 0 Or Not SelectElement(*OpFund\P(), nr) : ProcedureReturn : EndIf
  OpMeldung = ""
  If *OpFund\P()\Sperre <> "" : OpMeldung = *OpFund\P()\Name + ": " + *OpFund\P()\Sperre : OpMalen() : ProcedureReturn : EndIf
  If OpProgrammLaeuft(*OpFund\P()\Kennung) : OpMeldung = *OpFund\P()\Name + " läuft gerade. Bitte zuerst beenden." : OpMalen() : ProcedureReturn : EndIf
  *a = OpNeu() : CopyStructure(@*OpFund\P(), @*a\Prog, EnProgramm)
  If Not OpStarten(*a, #Op_Pruefen) : FreeStructure(*a) : EndIf
  OpMalen()
EndProcedure

Procedure OpEntfernenWirklich(*a.OpAuftrag)                    ; nach der Prüfung
  Protected t.s, n = ListSize(*a\Weg()), *p.EnProgramm = @*a\Prog
  If *a\Fehler <> "" : OpMeldung = *p\Name + ": " + *a\Fehler : FreeStructure(*a) : OpMalen() : ProcedureReturn : EndIf
  Select *p\Art
    Case #En_App
      t = "„" + *p\Name + "“ kommt in den Papierkorb." + IIfS(*p\Fremd, " Der Finder fragt dabei nach deinem Kennwort.", "") + #LF$ + #LF$ + "Einstellungen und Daten bleiben. Installierst du das Programm wieder, findet es sie."
    Case #En_Apt
      ForEach *a\Weg() : t + ", " + *a\Weg() : Next
      t = "Entfernt " + IIfS(Bool(n = 1), "wird das Paket ", "werden " + Str(n) + " Pakete: ") + Mid(t, 3) + "." + #LF$ + #LF$ + "Das macht die Paketverwaltung direkt, nicht über den Papierkorb. Zurück geht es nur mit einer neuen Installation. Deine Einstellungen und Daten bleiben."
    Case #En_Flatpak : t = "„" + *p\Name + "“ wird entfernt, nicht über den Papierkorb. Zurück geht es nur mit einer neuen Installation. Deine Einstellungen und Daten bleiben."
    Case #En_Snap : t = "Achtung: Bei Snap-Programmen gehen auch Einstellungen und Daten von „" + *p\Name + "“ mit. Snap hebt davon meist 31 Tage lang eine Kopie auf."
  EndSelect
  If OpFragen("Programm deinstallieren", t, IIfS(Bool(*p\Art = #En_App), "Deinstallieren", "Abbrechen"), IIfS(Bool(*p\Art = #En_App), "Abbrechen", "Deinstallieren"), 200) <> IIfI(Bool(*p\Art = #En_App), 1, 2) Or Not OpStarten(*a, #Op_Entfernen)
    FreeStructure(*a)
  EndIf
  OpMalen()
EndProcedure

Procedure OpZuruecklegen(sammel.s)
  Protected *a.OpAuftrag
  If OpLaeuft : ProcedureReturn : EndIf
  If sammel = ""
    DialogOffen = #True : sammel = PathRequester("Ordner „" + #Ar_SammelName$ + "…“ wählen (vorher aus dem Papierkorb ziehen)", GetHomeDirectory(), WindowID(#Fenster)) : DialogOffen = #False
    If sammel = "" : ProcedureReturn : EndIf
  EndIf
  *a = OpNeu() : *a\Sammel = PfadNormal(sammel) : OpMeldung = ""
  If Not OpStarten(*a, #Op_Zurueck) : FreeStructure(*a) : EndIf
  OpMalen()
EndProcedure

Procedure OpInKorb(sammel.s)
  Protected *a.OpAuftrag
  If OpLaeuft : ProcedureReturn : EndIf
  *a = OpNeu() : *a\Sammel = sammel : OpMeldung = ""
  If Not OpStarten(*a, #Op_InKorb) : FreeStructure(*a) : EndIf
  OpMalen()
EndProcedure

Procedure OpRaeumenFertig(*a.OpAuftrag)
  Protected t.s
  If *a\KorbAn : t = IIfS(Bool(*a\KorbZahl), "Papierkorb geleert. ", "") + IIfS(Bool(*a\KorbFehler <> ""), "Papierkorb: " + *a\KorbFehler + ". ", "") : EndIf
  If *a\R\Weg
    If *a\InKorb : t + FmtGroesse(*a\R\Groesse) + " liegen im Papierkorb. " : Else : t + FmtGroesse(*a\R\Groesse) + " stehen bereit, siehe oben. " : EndIf
  EndIf
  If *a\R\Gelassen : t + OpZahl(*a\R\Gelassen, "Fund", "Funde") + " ausgelassen (" + *a\R\Grund + "). " : EndIf
  If *a\R\Stopp : t + "Zur Sicherheit angehalten. " : EndIf
  t + *a\Zusatz
  If *a\Befehl <> "" And Not *a\Abbruch
    If *a\BefehlFehler = "" : t + "Systemteil erledigt. " : ElseIf *a\BefehlFehler = "-" : t + "Der Systemteil blieb ohne Kennwort liegen. " : Else : t + "Systemteil: " + *a\BefehlFehler + ". " : EndIf
  EndIf
  If *a\Abbruch : t + "Abgebrochen. " : EndIf
  OpMeldung = Trim(t)
  OpProtokoll("Aufräumen: " + OpMeldung + IIfS(Bool(*a\R\Sammel <> ""), " [" + PfadName(*a\R\Sammel) + "]", ""))
  ForEach *a\E() : If *a\E()\An : OpProtokoll("  " + OpTitel(*a\E()\Gruppe) + ": " + *a\E()\Name + ", " + Str(*a\E()\Anzahl) + " Dateien, " + FmtGroesse(MaxI(0, *a\E()\Groesse)) + "  " + *a\E()\Pfad) : EndIf : Next
EndProcedure

Procedure OpZeigenListe(*a.OpAuftrag)
  ForEach *a\E()
    LastElement(OpSicht())
    AddElement(OpSicht()) : OpSicht()\Gruppe = *a\E()\Gruppe : OpSicht()\Name = *a\E()\Name : OpSicht()\Pfad = *a\E()\Pfad : OpSicht()\Art = *a\E()\Art
    OpSicht()\Anzahl = *a\E()\Anzahl : OpSicht()\Groesse = *a\E()\Groesse : OpSicht()\Mehr = *a\E()\Mehr : OpSicht()\An = OpWahl(*a\E()\Gruppe, *a\E()\Name)
  Next
EndProcedure
Procedure OpZaehlenFertig(*a.OpAuftrag)
  Protected an = Bool(*a\Nr = OpNr And Not *a\Abbruch And OpDa And *OpFund And Not OpLaeuft)
  If an
    OpZeigenListe(*a) : OpGezaehlt = #True
    ForEach *a\E() : LastElement(*OpFund\E()) : AddElement(*OpFund\E()) : CopyStructure(@*a\E(), @*OpFund\E(), ArEintrag) : Next      ; gleiche Reihenfolge wie OpSicht()
  EndIf
  FreeStructure(*a) : If an : OpMalen() : EndIf
EndProcedure

Procedure OpUebernehmen(*a.OpAuftrag)                          ; Fund der Suche anzeigen
  Protected NewList pfade.s()
  OpSuchMs = ElapsedMilliseconds() - OpSuchMs : If GetEnvironmentVariable("SIMPLINC_PB_EREIGNISSE") = "1" : PrintN("Optimierer: Suche " + Str(OpSuchMs) + " ms, " + Str(ArGezaehlt) + " Dateien, " + Str(ListSize(*a\E())) + " Einträge") : EndIf
  If *OpFund : FreeStructure(*OpFund) : EndIf
  *OpFund = *a : OpGezaehlt = #False : ClearList(OpSicht()) : OpZeigenListe(*a)
  If *a\O\Mac : ForEach *a\P() : AddElement(pfade()) : pfade() = *a\P()\Pfad : Next : GroeStarten(pfade()) : EndIf      ; Größen kommen einzeln nach
  If *a\Abbruch And OpMeldung = "" : OpMeldung = "Suche abgebrochen. Du siehst, was bis dahin gefunden wurde." : EndIf
EndProcedure

Procedure OpFertig(*a.OpAuftrag)                               ; #Ereignis_Optimierer
  Protected neu = #True
  If *a\Was = #Op_Zaehlen : OpZaehlenFertig(*a) : ProcedureReturn : EndIf
  OpLaeuft = 0 : RemoveWindowTimer(#Fenster, #Op_Zeitgeber)
  Select *a\Was
    Case #Op_Suchen
      If OpWartet Or Not OpDa : FreeStructure(*a) : neu = OpWartet : OpWartet = #False : Else : OpUebernehmen(*a) : neu = #False : EndIf
    Case #Op_Raeumen
      OpRaeumenFertig(*a) : If *a = *OpFund : *OpFund = 0 : ClearList(OpSicht()) : EndIf : FreeStructure(*a)
    Case #Op_Pruefen
      If *a\Abbruch Or Not OpDa : FreeStructure(*a) : Else : OpEntfernenWirklich(*a) : EndIf
      neu = #False
    Case #Op_Entfernen
      If *a\Fehler = "" : OpMeldung = *a\Prog\Name + " ist entfernt."
      ElseIf *a\Fehler = "-" : OpMeldung = *a\Prog\Name + " bleibt, du hast abgebrochen."
      Else : OpMeldung = *a\Prog\Name + ": " + *a\Fehler : EndIf
      OpProtokoll("Deinstallieren: " + OpMeldung + " [" + IIfS(Bool(*a\Prog\Art = #En_App), *a\Prog\Pfad, *a\Prog\Kennung) + "]") : FreeStructure(*a)
    Case #Op_Zurueck
      OpMeldung = OpZahl(*a\R\Weg, "Eintrag liegt", "Einträge liegen") + " wieder am alten Platz."
      If *a\R\Gelassen Or *a\R\Grund <> "" : OpMeldung = IIfS(Bool(*a\R\Weg), OpMeldung + " ", "") + "Nicht zurückgelegt: " + *a\R\Grund : EndIf
      OpProtokoll("Zurücklegen: " + OpMeldung + " [" + PfadName(*a\Sammel) + "]") : FreeStructure(*a)
    Case #Op_InKorb
      OpMeldung = IIfS(*a\InKorb, "„" + PfadName(*a\Sammel) + "“ liegt im Papierkorb.", "Der Papierkorb nimmt den Ordner nicht an.") : OpProtokoll(OpMeldung) : FreeStructure(*a)
  EndSelect
  If OpDa : If neu : OpSuchen() : Else : OpZaehlen() : EndIf : EndIf
  OpMalen()
EndProcedure

; --- Zeichnen ----------------------------------------------------------------------------------------------------------------------------
Procedure OpKnopfDazu(aktion.i, text.s, x.i, y.i, b.i, h.i, stark.i = 0, innen.i = #False, wert.i = 0)
  AddElement(OpKnopf()) : OpKnopf()\Aktion = aktion : OpKnopf()\Text = text : OpKnopf()\X = x : OpKnopf()\Y = y : OpKnopf()\B = b : OpKnopf()\H = h
  OpKnopf()\Stark = stark : OpKnopf()\Innen = innen : OpKnopf()\Wert = wert
EndProcedure

Procedure OpZeileDazu(art.i, nr.i, *y.Integer, h.i)
  AddElement(OpZeile()) : OpZeile()\Art = art : OpZeile()\Nr = nr : OpZeile()\Y = *y\i : OpZeile()\H = h : *y\i + h
EndProcedure

Procedure.i OpTextB(t.s) : ProcedureReturn Int(TextWidth(t) / OpS) + 1 : EndProcedure

; Verteilt Zeilen und Knöpfe, nur zwischen StartDrawing und StopDrawing rufen. Alles in Punkten, nicht in Pixeln.
Procedure OpLegen(b.i, h.i)
  Protected x, y, kh, g, i, w, t.s, links, fuss.s, zwei
  ClearList(OpKnopf()) : ClearList(OpZeile())
  DrawingFont(SchriftNormal\Id) : OpTextH = Int(TextHeight("Ä") / OpS) + 1 : kh = MaxI(28, OpTextH + 12)
  ; Kopf: Reiter links, rechts die seltenen Knöpfe; passt es nicht, rutschen sie in eine zweite Reihe
  x = 10 : y = 8
  For i = 0 To 1 : t = StringField("Aufräumen|Programme", i + 1, "|") : w = OpTextB(t) + 28 : OpKnopfDazu(#OpA_Aufraeumen + i, t, x, y, w, kh, IIfI(Bool(OpReiter = i), 2, 0)) : x + w + 6 : Next
  links = x : x = b - 10 - kh : OpKnopfDazu(#OpA_Zu, "✕", x, y, kh, kh)
  w = OpTextB("Protokoll") + OpTextB("Zurücklegen …") + 54
  If links + w + 10 > x : y + kh + 6 : x = MinI(b - 10, w + 12) : EndIf
  w = OpTextB("Protokoll") + 24 : x - w - 6 : OpKnopfDazu(#OpA_Protokoll, "Protokoll", x, y, w, kh)
  w = OpTextB("Zurücklegen …") + 24 : x - w - 6 : OpKnopfDazu(#OpA_Zurueck, "Zurücklegen …", x, y, w, kh)
  OpKopfH = y + kh + OpTextH + 14
  ; Fuß: Summe links, Knöpfe rechts
  x = b - 10 : links = 0
  If OpLaeuft
    w = OpTextB("Abbrechen") + 28 : links = w
  Else
    If OpReiter = 0 : links = OpTextB("Aufräumen …") + 34 + OpTextB("Älter als 30 Tage ▾") + 30 : EndIf
    links + OpTextB("Neu suchen") + 30
  EndIf
  zwei = Bool(links + 10 > b)                                  ; sehr schmal: „Älter als“ bekommt eine eigene Reihe
  fuss = "Der Platz wird frei, wenn du den Papierkorb leerst." : i = Bool(OpTextB(fuss) + links + 40 > b)      ; i: Text über den Knöpfen
  OpFussH = IIfI(i, 2 * OpTextH + kh + 22, MaxI(2 * OpTextH + 16, kh + 16))
  If zwei : OpFussH + kh + 6 : EndIf
  y = h - 8 - kh - IIfI(i, 0, (OpFussH - 16 - kh) / 2)
  If OpLaeuft
    x - w : OpKnopfDazu(#OpA_Halt, "Abbrechen", x, y, w, kh)
  Else
    If OpReiter = 0
      w = OpTextB("Aufräumen …") + 28 : x - w : OpKnopfDazu(#OpA_Los, "Aufräumen …", x, y, w, kh, 1) : x - 6
    EndIf
    w = OpTextB("Neu suchen") + 24 : x - w : OpKnopfDazu(#OpA_Neu, "Neu suchen", x, y, w, kh) : x - 6
    If OpReiter = 0 : t = "Älter als " + Str(OpTage()) + " Tage ▾" : w = OpTextB(t) + 24 : x - w : If zwei : x = 10 : y - kh - 6 : EndIf : OpKnopfDazu(#OpA_Alter, t, x, y, w, kh) : EndIf
  EndIf
  ; Inhalt
  y = 6 : OpZeilH = OpTextH + 13
  If OpReiter = 0
    If Not OpLaeuft Or OpLaeuft = #Op_Suchen
      ForEach OpReste()
        i = y : OpZeileDazu(#OpZ_Rest, ListIndex(OpReste()), @y, 2 * OpTextH + kh + 26)
        If Not OpLaeuft
          w = OpTextB("In den Papierkorb") + 24 : OpKnopfDazu(#OpA_RestKorb, "In den Papierkorb", 20, i + 2 * OpTextH + 14, w, kh, 0, #True, ListIndex(OpReste()))
          OpKnopfDazu(#OpA_RestZurueck, "Zurücklegen", 26 + w, i + 2 * OpTextH + 14, OpTextB("Zurücklegen") + 24, kh, 0, #True, ListIndex(OpReste()))
        EndIf
      Next
    EndIf
    If *OpFund And OpLaeuft <> #Op_Raeumen
      For g = 0 To #Ar_Gruppen - 1
        OpZeileDazu(#OpZ_Gruppe, g, @y, 2 * OpTextH + 20)
        If OpAuf(g) : ForEach OpSicht() : If OpSicht()\Gruppe = g : OpZeileDazu(#OpZ_Eintrag, ListIndex(OpSicht()), @y, OpZeilH) : EndIf : Next : EndIf
      Next
    EndIf
  ElseIf *OpFund
    w = OpTextB("Deinstallieren …") + 24
    ForEach *OpFund\P()
      If *OpFund\P()\Sperre = "" And Not OpLaeuft : OpKnopfDazu(#OpA_Weg, "Deinstallieren …", b - w - 16, y + (2 * OpTextH + 16 - kh) / 2, w, kh, 0, #True, ListIndex(*OpFund\P())) : EndIf
      OpZeileDazu(#OpZ_Programm, ListIndex(*OpFund\P()), @y, 2 * OpTextH + 16)
    Next
  EndIf
  OpInhalt = y + 6
  OpOben = ClampI(OpOben, 0, MaxI(0, OpInhalt - (h - OpKopfH - OpFussH)))
EndProcedure

Procedure OpSchreib(x.i, y.i, maxB.i, t.s, farbe.i, rechts.i = #False)      ; in Punkten; rechts: endet bei x
  t = LeisteTextKurz(t, Int(maxB * OpS))
  DrawText(Int(x * OpS) - IIfI(rechts, TextWidth(t), 0), Int(y * OpS), t, farbe)
EndProcedure

Procedure.s OpStand()                                          ; zweite Zeile im Kopf
  Protected n, wo.s
  If OpLaeuft
    LockMutex(ArMutex) : n = ArGezaehlt : wo = ArWo : UnlockMutex(ArMutex)
    Select OpLaeuft
      Case #Op_Suchen : ProcedureReturn IIfS(ArHalt, "Halte an …", IIfS(Bool(n), "Suche … " + FormatNumber(n, 0, ",", ".") + " Dateien angesehen", "Lese die Programme …"))
      Case #Op_Raeumen : ProcedureReturn IIfS(ArHalt, "Halte an …", "Räume auf …")
      Case #Op_Pruefen : ProcedureReturn "Sehe nach, was dabei alles entfernt würde …"
      Case #Op_Entfernen : ProcedureReturn "Entferne das Programm …"
      Default : ProcedureReturn "Einen Moment …"
    EndSelect
  EndIf
  If OpMeldung <> "" : ProcedureReturn OpMeldung : EndIf
  ProcedureReturn IIfS(Bool(OpReiter = 0), "Es wird nichts entfernt, bevor du unten auf „Aufräumen“ klickst.", "Entfernt wird nur das Programm, deine Einstellungen und Daten bleiben.")
EndProcedure

Procedure OpMalen()
  Protected b, h, x, y, i, n, an, s.q, sAn.q, bg, fg, oben, unten, px, mehr, t.s, dx, groB = 96
  If Not OpDa Or Not IsGadget(#G_OpSeite) : ProcedureReturn : EndIf
  b = GadgetWidth(#G_OpSeite) : h = GadgetHeight(#G_OpSeite)
  If b < 50 Or h < 50 Or Not StartDrawing(CanvasOutput(#G_OpSeite)) : ProcedureReturn : EndIf
  OpS = MaxD(1, OutputWidth() / MaxD(1, b)) : OpLegen(b, h) : StopDrawing()
  oben = OpKopfH : unten = h - OpFussH : px = Int(24 * OpS)
  ForEach OpZeile()                                            ; Symbole vor dem Zeichnen holen, nur die sichtbaren
    y = oben + OpZeile()\Y - OpOben
    If OpZeile()\Art = #OpZ_Programm And y + OpZeile()\H > oben And y < unten And SelectElement(*OpFund\P(), OpZeile()\Nr) And *OpFund\P()\Pfad <> "" : OpZeile()\Bild = PrgSymbol(*OpFund\P()\Pfad, px) : EndIf
  Next
  If Not StartDrawing(CanvasOutput(#G_OpSeite)) : ProcedureReturn : EndIf
  Box(0, 0, OutputWidth(), OutputHeight(), Farbe\Liste) : DrawingMode(#PB_2DDrawing_Transparent) : DrawingFont(SchriftNormal\Id)
  ClipOutput(0, Int(oben * OpS), OutputWidth(), Int((unten - oben) * OpS))
  ForEach OpZeile()
    y = oben + OpZeile()\Y - OpOben : If y + OpZeile()\H <= oben Or y >= unten : Continue : EndIf
    If ListIndex(OpZeile()) = OpHoverZ Or (ListIndex(OpZeile()) = OpCursor And GetActiveGadget() = #G_OpSeite) : Box(0, Int(y * OpS), OutputWidth(), Int(OpZeile()\H * OpS), ThemaMischen(Farbe\Liste, Farbe\Text, 0.07)) : EndIf
    If ListIndex(OpZeile()) = OpCursor And GetActiveGadget() = #G_OpSeite : Box(0, Int(y * OpS), Int(3 * OpS), Int(OpZeile()\H * OpS), Farbe\Akzent) : EndIf
    Select OpZeile()\Art
      Case #OpZ_Rest
        SelectElement(OpReste(), OpZeile()\Nr)
        RoundBox(Int(8 * OpS), Int((y + 2) * OpS), Int((b - 16) * OpS), Int((OpZeile()\H - 8) * OpS), Int(6 * OpS), Int(6 * OpS), ThemaMischen(Farbe\Liste, Farbe\Akzent, 0.16))
        OpSchreib(20, y + 7, b - 40, PfadName(OpReste()), Farbe\Text) : OpSchreib(20, y + 8 + OpTextH, b - 40, "Schon herausgenommen, aber noch nicht im Papierkorb.", Farbe\TextGedimmt)
      Case #OpZ_Gruppe
        n = OpSumme(OpZeile()\Nr, @an, @s, @sAn)
        If OpZeile()\Y > 6 : Box(Int(10 * OpS), Int(y * OpS), Int((b - 20) * OpS), Int(OpS), Farbe\Trenner) : EndIf
        DrawingFont(SchriftFett\Id) : OpSchreib(68, y + 8, b - 84 - groB, OpTitel(OpZeile()\Nr), IIfI(Bool(n), Farbe\Text, Farbe\TextGedimmt)) : DrawingFont(SchriftNormal\Id)
        OpSchreib(68, y + 9 + OpTextH, b - 84, IIfS(Bool(n), OpErklaerung(OpZeile()\Nr), IIfS(Bool(OpZeile()\Nr = #Ar_Entwickler And Not OpGezaehlt), "Wird noch gezählt …", "Nichts gefunden.")), Farbe\TextGedimmt)
        If n : OpSchreib(b - 16, y + 8, groB, IIfS(Bool(s = 0 And OpZeile()\Nr = #Ar_Papierkorb), "", FmtGroesse(s)), Farbe\Text, #True) : EndIf
      Case #OpZ_Eintrag
        SelectElement(OpSicht(), OpZeile()\Nr)
        t = OpSicht()\Name : If OpSicht()\Anzahl : t + "   " + IIfS(OpSicht()\Mehr, "mindestens ", "") + OpZahl(OpSicht()\Anzahl, "Datei", "Dateien") : EndIf
        dx = Int(TextWidth(OpSicht()\Name) / OpS)
        OpSchreib(98, y + 7, b - 114 - groB, OpSicht()\Name, Farbe\Text)
        If OpSicht()\Anzahl And 98 + dx + 140 < b - groB : OpSchreib(98 + dx + 12, y + 7, b - 126 - dx - groB, Mid(t, Len(OpSicht()\Name) + 4), Farbe\TextGedimmt) : EndIf
        If OpSicht()\Groesse >= 0 : OpSchreib(b - 16, y + 7, groB, FmtGroesse(OpSicht()\Groesse), Farbe\Text, #True) : EndIf
      Case #OpZ_Programm
        SelectElement(*OpFund\P(), OpZeile()\Nr)
        If OpZeile()\Bild And IsImage(OpZeile()\Bild) : DrawingMode(#PB_2DDrawing_AlphaBlend) : DrawImage(ImageID(OpZeile()\Bild), Int(16 * OpS), Int(y * OpS) + (Int(OpZeile()\H * OpS) - px) / 2, px, px) : DrawingMode(#PB_2DDrawing_Transparent) : EndIf
        s = *OpFund\P()\Groesse : If s < 0 : s = GroeLesen(*OpFund\P()\Pfad, @mehr) : EndIf
        t = IIfS(Bool(s >= 0), FmtGroesse(s), "") : i = *OpFund\P()\Art
        t + IIfS(Bool(t <> "" And i <> #En_App), "  ·  ", "") + IIfS(Bool(i = #En_Apt), "Paket " + *OpFund\P()\Kennung, IIfS(Bool(i = #En_Flatpak), "Flatpak", IIfS(Bool(i = #En_Snap), "Snap", "")))
        If *OpFund\P()\Fremd : t + IIfS(Bool(t <> ""), "  ·  ", "") + "fragt nach dem Kennwort" : EndIf
        If *OpFund\P()\Sperre <> "" : t + IIfS(Bool(t <> ""), "  ·  ", "") + *OpFund\P()\Sperre : EndIf
        i = b - 80 : If *OpFund\P()\Sperre = "" : i - 170 : EndIf
        OpSchreib(52, y + 7, i, *OpFund\P()\Name, IIfI(Bool(*OpFund\P()\Sperre = ""), Farbe\Text, Farbe\TextGedimmt)) : OpSchreib(52, y + 8 + OpTextH, i, t, Farbe\TextGedimmt)
    EndSelect
  Next
  If ListSize(OpZeile()) = 0 And OpLaeuft : OpSchreib(20, oben + 20, b - 40, IIfS(Bool(OpLaeuft = #Op_Suchen), "Die Suche dauert ein paar Sekunden …", "Bitte warten …"), Farbe\TextGedimmt) : EndIf
  UnclipOutput()
  Box(0, 0, OutputWidth(), Int(oben * OpS), Farbe\Leiste) : Box(0, Int(oben * OpS) - Int(OpS), OutputWidth(), Int(OpS), Farbe\Trenner)
  Box(0, Int(unten * OpS), OutputWidth(), OutputHeight() - Int(unten * OpS), Farbe\Leiste) : Box(0, Int(unten * OpS), OutputWidth(), Int(OpS), Farbe\Trenner)
  OpSchreib(12, oben - OpTextH - 7, b - 24, OpStand(), Farbe\Text)
  ; Fuß links
  x = b - 24 : ForEach OpKnopf() : If Not OpKnopf()\Innen And OpKnopf()\Y > unten And unten + 2 * OpTextH + 14 > OpKnopf()\Y : x = MinI(x, OpKnopf()\X - 24) : EndIf : Next
  If OpReiter = 0
    n = OpSumme(-1, @an, @s, @sAn)
    OpSchreib(12, unten + 8, x, IIfS(Bool(*OpFund = 0 Or OpLaeuft = #Op_Raeumen), "", "Ausgewählt: " + FmtGroesse(sAn) + " von " + FmtGroesse(s)), Farbe\Text) : OpSchreib(12, unten + 9 + OpTextH, x, "Der Platz wird frei, wenn du den Papierkorb leerst.", Farbe\TextGedimmt)
  ElseIf *OpFund
    OpSchreib(12, unten + 8, x, OpZahl(ListSize(*OpFund\P()), "Programm", "Programme"), Farbe\Text) : OpSchreib(12, unten + 9 + OpTextH, x, "Buchstabe tippen springt zum Programm.", Farbe\TextGedimmt)
  EndIf
  ForEach OpKnopf()
    y = OpKnopf()\Y : If OpKnopf()\Innen : y + oben - OpOben : If y + OpKnopf()\H <= oben Or y >= unten : Continue : EndIf : EndIf
    bg = ThemaMischen(IIfI(OpKnopf()\Innen, Farbe\Liste, Farbe\Leiste), Farbe\Text, 0.10) : fg = Farbe\Text
    If OpKnopf()\Stark : bg = Farbe\Cursor : fg = Farbe\CursorText : EndIf
    If ListIndex(OpKnopf()) = OpHoverK : bg = ThemaMischen(bg, Farbe\Text, 0.16) : EndIf
    If OpKnopf()\Innen : ClipOutput(0, Int(oben * OpS), OutputWidth(), Int((unten - oben) * OpS)) : EndIf
    RoundBox(Int(OpKnopf()\X * OpS), Int(y * OpS), Int(OpKnopf()\B * OpS), Int(OpKnopf()\H * OpS), Int(5 * OpS), Int(5 * OpS), bg)
    DrawText(Int(OpKnopf()\X * OpS) + (Int(OpKnopf()\B * OpS) - TextWidth(OpKnopf()\Text)) / 2, Int(y * OpS) + (Int(OpKnopf()\H * OpS) - TextHeight("Ä")) / 2, OpKnopf()\Text, fg)
    If OpKnopf()\Innen : UnclipOutput() : EndIf
  Next
  If OpInhalt > unten - oben                                    ; Rollbalken
    n = MaxI(24, (unten - oben) * (unten - oben) / OpInhalt) : y = oben + (unten - oben - n) * OpOben / MaxI(1, OpInhalt - (unten - oben))
    RoundBox(Int((b - 7) * OpS), Int(y * OpS), Int(4 * OpS), Int(n * OpS), Int(2 * OpS), Int(2 * OpS), Farbe\Rollbalken)
  EndIf
  StopDrawing()
  If StartVectorDrawing(CanvasVectorOutput(#G_OpSeite, #PB_Unit_Pixel))      ; Haken, Klapp-Pfeile, Ersatz für fehlende Programmsymbole
    AddPathBox(0, oben * OpS, b * OpS, (unten - oben) * OpS) : ClipPath()
    ForEach OpZeile()
      y = oben + OpZeile()\Y - OpOben : If y + OpZeile()\H <= oben Or y >= unten : Continue : EndIf
      If OpZeile()\Art = #OpZ_Programm
        If OpZeile()\Bild = 0 : SymbolMalen(#Sym_Programm, 17 * OpS, (y + (OpZeile()\H - 22) / 2) * OpS, 22 * OpS, Farbe\TextGedimmt, 1.6) : EndIf
        Continue
      EndIf
      If OpZeile()\Art = #OpZ_Gruppe
        n = OpSumme(OpZeile()\Nr, @an, @s, @sAn) : If n = 0 : Continue : EndIf
        x = 14 : y + 9 + (OpTextH - 18) / 2 : i = IIfI(Bool(an = 0), 0, IIfI(Bool(an = n), 1, 2))
        If OpAuf(OpZeile()\Nr) : MovePathCursor(45 * OpS, (y + 7) * OpS) : AddPathLine(50 * OpS, (y + 12) * OpS) : AddPathLine(55 * OpS, (y + 7) * OpS)
        Else : MovePathCursor(48 * OpS, (y + 4) * OpS) : AddPathLine(53 * OpS, (y + 9) * OpS) : AddPathLine(48 * OpS, (y + 14) * OpS) : EndIf
        VectorSourceColor(Farbe\Text | $FF000000) : StrokePath(1.8 * OpS, #PB_Path_RoundEnd | #PB_Path_RoundCorner)
      ElseIf OpZeile()\Art = #OpZ_Eintrag
        SelectElement(OpSicht(), OpZeile()\Nr) : x = 68 : y + (OpZeile()\H - 18) / 2 : i = Bool(OpSicht()\An)
      Else : Continue : EndIf
      SymRundPfad((x + 0.5) * OpS, (y + 0.5) * OpS, 17 * OpS, 17 * OpS, 4 * OpS)
      If i : VectorSourceColor(Farbe\Akzent | $FF000000) : FillPath() : Else : VectorSourceColor(Farbe\TextGedimmt | $FF000000) : StrokePath(1.5 * OpS) : EndIf
      If i = 1 : MovePathCursor((x + 4.5) * OpS, (y + 9.5) * OpS) : AddPathLine((x + 7.8) * OpS, (y + 12.8) * OpS) : AddPathLine((x + 13.5) * OpS, (y + 5.8) * OpS)
      ElseIf i = 2 : MovePathCursor((x + 5) * OpS, (y + 9) * OpS) : AddPathLine((x + 13) * OpS, (y + 9) * OpS) : EndIf
      If i : VectorSourceColor($FFFFFFFF) : StrokePath(2.2 * OpS, #PB_Path_RoundEnd | #PB_Path_RoundCorner) : EndIf
    Next
    StopVectorDrawing()
  EndIf
EndProcedure

; --- Öffnen, schließen, Platz ---------------------------------------------------------------------------------------------------------------
Procedure OpPlatz(x.i, y.i, b.i, h.i)
  If OpDa : ResizeGadget(#G_OpSeite, x, y, b, h) : OpMalen() : EndIf
EndProcedure
Procedure OpThema()
  If OpDa : MacGadgetFaerben(#G_OpSeite, Farbe\Liste) : OpMalen() : EndIf
EndProcedure
Procedure OpGroesseDa() : If OpDa And OpReiter = 1 : OpMalen() : EndIf : EndProcedure      ; wieder eine Programmgröße gezählt
Procedure OpFokus() : If OpDa And Not DialogOffen : SetActiveGadget(#G_OpSeite) : EndIf : EndProcedure

; Rückgabe #False = bleibt offen, weil gerade etwas entfernt wird
Procedure.i OpSchliessen()
  If Not OpDa : ProcedureReturn #True : EndIf
  If OpHeikel() : OpMeldung = "" : MeldungZeigen("Der Optimierer arbeitet noch. Bitte kurz warten oder dort „Abbrechen“ klicken.") : ProcedureReturn #False : EndIf
  ArHalt = #True                                               ; eine laufende Suche endet, ihr Ergebnis wird verworfen
  OpDa = #False : OpWartet = #False : OpNr + 1 : FreeGadget(#G_OpSeite)
  If *OpFund : FreeStructure(*OpFund) : *OpFund = 0 : EndIf
  ClearList(OpSicht()) : ClearList(OpZeile()) : ClearList(OpKnopf()) : OpMeldung = ""
  Anordnen() : ListenZeichnen()
  If Not DialogOffen : FokusListe() : EndIf
  ProcedureReturn #True
EndProcedure

Procedure OpOeffnen()
  Protected alt
  If OpDa : OpFokus() : ProcedureReturn : EndIf
  If Not InHauptFrei() : ProcedureReturn : EndIf
  If InImHaupt() : InSchliessen() : EndIf
  alt = UseGadgetList(WindowID(#Fenster)) : CanvasGadget(#G_OpSeite, 0, 0, 400, 300, #PB_Canvas_Keyboard) : If alt : UseGadgetList(alt) : EndIf
  OpDa = #True : OpOben = 0 : OpHoverK = -1 : OpHoverZ = -1 : OpCursor = -1 : OpMeldung = "" : OpReiter = 0
  Anordnen() : OpThema() : SetActiveWindow(#Fenster) : OpFokus()
  If OpLaeuft : OpWartet = #True : Else : OpSuchen() : EndIf    ; die Suche von eben hält gerade noch an
EndProcedure

Procedure OpEnde() : ArHalt = #True : EndProcedure
Procedure.i OpBeendenErlaubt()                                 ; mitten im Entfernen das Programm zu beenden, risse die Paketverwaltung mit
  If Not OpHeikel() : ProcedureReturn #True : EndIf
  If OpLaeuft = #Op_Raeumen : ArHalt = #True : EndIf
  MeldungZeigen("Der Optimierer arbeitet noch. Gleich noch einmal beenden.", 6000) : ProcedureReturn #False
EndProcedure

; --- Bedienung ---------------------------------------------------------------------------------------------------------------------------------
Procedure OpUmschalten(z.i)                                    ; Haken einer Zeile
  Protected g, an, n, s.q, sAn.q
  If OpLaeuft Or z < 0 Or Not SelectElement(OpZeile(), z) : ProcedureReturn : EndIf
  If OpZeile()\Art = #OpZ_Eintrag
    SelectElement(OpSicht(), OpZeile()\Nr) : OpSicht()\An = Bool(Not OpSicht()\An) : OpWahlMerken(OpSicht()\Gruppe, OpSicht()\Name, OpSicht()\An)
  ElseIf OpZeile()\Art = #OpZ_Gruppe
    g = OpZeile()\Nr : n = OpSumme(g, @an, @s, @sAn) : If n = 0 : ProcedureReturn : EndIf
    an = Bool(an < n)
    ForEach OpSicht() : If OpSicht()\Gruppe = g : OpSicht()\An = an : EndIf : Next
    OpWahlMerken(g, "*", an)
  Else : ProcedureReturn : EndIf
  OpMeldung = "" : Speichern() : OpMalen()
EndProcedure

Procedure OpKlappen(z.i, wie.i = -1)
  If z >= 0 And SelectElement(OpZeile(), z) And OpZeile()\Art = #OpZ_Gruppe : OpAuf(OpZeile()\Nr) = IIfI(Bool(wie < 0), Bool(Not OpAuf(OpZeile()\Nr)), wie) : OpMalen() : EndIf
EndProcedure

Procedure OpAlterMenue()
  Protected i, t
  If IsMenu(#M_Werkzeuge) : FreeMenu(#M_Werkzeuge) : EndIf
  CreatePopupMenu(#M_Werkzeuge)
  For i = 0 To 3 : t = Val(StringField("7|14|30|90", i + 1, "|")) : MenuItem(#MP_OpTage0 + i, "Älter als " + Str(t) + " Tage") : SetMenuItemState(#M_Werkzeuge, #MP_OpTage0 + i, Bool(OpTage() = t)) : Next
  DisplayPopupMenu(#M_Werkzeuge, WindowID(#Fenster))
EndProcedure

Procedure OpMenue(m.i)
  Select m
    Case #MP_Optimierer : OpOeffnen()
    Case #MP_OpTage0 To #MP_OpTage3 : Einst\OptimiererTage = Val(StringField("7|14|30|90", m - #MP_OpTage0 + 1, "|")) : Speichern() : If OpDa : OpMeldung = "" : OpSuchen() : EndIf
  EndSelect
EndProcedure

Procedure OpDruecken(aktion.i, wert.i = 0)
  Protected datei.s = OpOrdner() + "/optimierer.log"
  Select aktion
    Case #OpA_Aufraeumen, #OpA_Programme : If OpReiter <> aktion - #OpA_Aufraeumen : OpReiter = aktion - #OpA_Aufraeumen : OpMeldung = "" : OpOben = 0 : OpCursor = -1 : OpHoverZ = -1 : EndIf : OpMalen()
    Case #OpA_Zu : OpSchliessen()
    Case #OpA_Zurueck : OpZuruecklegen("")
    Case #OpA_Protokoll
      If FileSize(datei) < 1 : OpMeldung = "Noch nichts aufgeschrieben." : OpMalen() : ProcedureReturn : EndIf
      RunProgram(IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "/usr/bin/open", "xdg-open"), IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "-t ", "") + PfadArg(datei), "")
    Case #OpA_Alter : OpAlterMenue()
    Case #OpA_Neu : OpMeldung = "" : OpSuchen()
    Case #OpA_Los : OpRaeumen()
    Case #OpA_Halt
      If OpLaeuft = #Op_Entfernen : MeldungZeigen("Beim Entfernen eines Programms geht das nicht mittendrin.") : Else : ArHalt = #True : EndIf
      OpMalen()
    Case #OpA_RestKorb : If SelectElement(OpReste(), wert) : OpInKorb(OpReste()) : EndIf
    Case #OpA_RestZurueck : If SelectElement(OpReste(), wert) : OpZuruecklegen(OpReste()) : EndIf
    Case #OpA_Weg : OpEntfernenFragen(wert)
  EndSelect
EndProcedure

Procedure OpAktualisieren() : If OpDa : OpDruecken(#OpA_Neu) : EndIf : EndProcedure
Procedure OpRollen(punkte.d) : OpOben = ClampI(OpOben + Int(Round(punkte, #PB_Round_Nearest)), 0, MaxI(0, OpInhalt - (GadgetHeight(#G_OpSeite) - OpKopfH - OpFussH))) : OpMalen() : EndProcedure

Procedure OpZeigen(z.i)                                        ; Cursorzeile ins Bild holen
  Protected h = GadgetHeight(#G_OpSeite) - OpKopfH - OpFussH
  If Not SelectElement(OpZeile(), z) : ProcedureReturn : EndIf
  OpCursor = z
  If OpZeile()\Y < OpOben : OpOben = OpZeile()\Y - 6 : ElseIf OpZeile()\Y + OpZeile()\H > OpOben + h : OpOben = OpZeile()\Y + OpZeile()\H - h + 6 : EndIf
  OpMalen()
EndProcedure

Procedure OpTaste(k.i)
  Protected h = GadgetHeight(#G_OpSeite) - OpKopfH - OpFussH, n = ListSize(OpZeile())
  Select k
    Case #PB_Shortcut_Escape : OpSchliessen()
    Case #PB_Shortcut_Down : OpZeigen(MinI(n - 1, OpCursor + 1))
    Case #PB_Shortcut_Up : OpZeigen(MaxI(0, OpCursor - 1))
    Case #PB_Shortcut_PageDown : OpRollen(h - 40)
    Case #PB_Shortcut_PageUp : OpRollen(40 - h)
    Case #PB_Shortcut_Home : OpZeigen(0)
    Case #PB_Shortcut_End : OpZeigen(n - 1)
    Case #PB_Shortcut_Right : OpKlappen(OpCursor, 1)
    Case #PB_Shortcut_Left : OpKlappen(OpCursor, 0)
    Case #PB_Shortcut_Space : OpUmschalten(OpCursor)
    Case #PB_Shortcut_Tab : OpDruecken(#OpA_Aufraeumen + 1 - OpReiter)
    Case #PB_Shortcut_Return : If OpCursor >= 0 And SelectElement(OpZeile(), OpCursor) : If OpZeile()\Art = #OpZ_Programm : OpEntfernenFragen(OpZeile()\Nr) : Else : OpKlappen(OpCursor) : EndIf : EndIf
  EndSelect
EndProcedure

Procedure OpBuchstabe(c.s)                                     ; springt reihum zum nächsten Programm mit diesem Anfang
  Protected i, n, z
  If OpReiter <> 1 Or *OpFund = 0 Or c = "" Or c = " " : ProcedureReturn : EndIf
  n = ListSize(OpZeile())
  For i = 1 To n
    z = (OpCursor + i) % n
    If SelectElement(OpZeile(), z) And SelectElement(*OpFund\P(), OpZeile()\Nr) And StartsWith(LCase(*OpFund\P()\Name), LCase(c)) : OpZeigen(z) : ProcedureReturn : EndIf
  Next
EndProcedure

Procedure OpTreffer(x.i, y.i, *k.Integer, *z.Integer)          ; Knopf und Zeile unter einem Punkt, -1 = keiner
  Protected oben = OpKopfH, unten = GadgetHeight(#G_OpSeite) - OpFussH, innen = Bool(y >= oben And y < unten), ky
  *k\i = -1 : *z\i = -1
  ForEach OpKnopf()
    If OpKnopf()\Innen <> innen : Continue : EndIf
    ky = OpKnopf()\Y : If innen : ky + oben - OpOben : EndIf
    If x >= OpKnopf()\X And x < OpKnopf()\X + OpKnopf()\B And y >= ky And y < ky + OpKnopf()\H : *k\i = ListIndex(OpKnopf()) : Break : EndIf
  Next
  If innen : ForEach OpZeile() : ky = oben + OpZeile()\Y - OpOben : If y >= ky And y < ky + OpZeile()\H And OpZeile()\Art <> #OpZ_Rest : *z\i = ListIndex(OpZeile()) : Break : EndIf : Next : EndIf
EndProcedure

Procedure OpKlick(x.i, y.i)
  Protected k, z
  OpTreffer(x, y, @k, @z)
  If k >= 0 : SelectElement(OpKnopf(), k) : OpDruecken(OpKnopf()\Aktion, OpKnopf()\Wert) : ProcedureReturn : EndIf
  If z < 0 : ProcedureReturn : EndIf
  OpCursor = z : SelectElement(OpZeile(), z)
  Select OpZeile()\Art
    Case #OpZ_Gruppe : If x < 40 : OpUmschalten(z) : Else : OpKlappen(z) : EndIf
    Case #OpZ_Eintrag : OpUmschalten(z)
    Case #OpZ_Programm : OpMalen()
  EndSelect
EndProcedure

Procedure OpEreignis(typ.i)
  Protected x, y, k = -1, z = -1, t.s
  If Not OpDa : ProcedureReturn : EndIf
  Select typ
    Case #PB_EventType_MouseMove, #PB_EventType_LeftButtonDown, #PB_EventType_LeftButtonUp, #PB_EventType_MouseLeave
      x = WindowMouseX(#Fenster) - GadgetX(#G_OpSeite) : y = WindowMouseY(#Fenster) - GadgetY(#G_OpSeite)
      If typ <> #PB_EventType_MouseLeave : OpTreffer(x, y, @k, @z) : EndIf
      If k <> OpHoverK Or z <> OpHoverZ
        OpHoverK = k : OpHoverZ = z
        If z >= 0 And SelectElement(OpZeile(), z)
          If OpZeile()\Art = #OpZ_Eintrag And SelectElement(OpSicht(), OpZeile()\Nr) And OpSicht()\Art <> #ArA_Befehl : t = OpSicht()\Pfad
          ElseIf OpZeile()\Art = #OpZ_Gruppe : t = OpErklaerung(OpZeile()\Nr)
          ElseIf OpZeile()\Art = #OpZ_Programm And *OpFund And SelectElement(*OpFund\P(), OpZeile()\Nr) : t = *OpFund\P()\Kennung : EndIf
        EndIf
        GadgetToolTip(#G_OpSeite, t) : SetGadgetAttribute(#G_OpSeite, #PB_Canvas_Cursor, IIfI(Bool(k >= 0 Or (z >= 0 And OpReiter = 0)), #PB_Cursor_Hand, #PB_Cursor_Default))
        OpMalen()
      EndIf
      If typ = #PB_EventType_LeftButtonDown : OpDruck = #True : SetActiveGadget(#G_OpSeite) : EndIf
      If typ = #PB_EventType_LeftButtonUp And OpDruck : OpDruck = #False : OpKlick(x, y) : EndIf
    Case #PB_EventType_MouseWheel : OpRollen(-48 * GetGadgetAttribute(#G_OpSeite, #PB_Canvas_WheelDelta))
    Case #PB_EventType_KeyDown : OpTaste(GetGadgetAttribute(#G_OpSeite, #PB_Canvas_Key))
    Case #PB_EventType_Input : OpBuchstabe(Chr(GetGadgetAttribute(#G_OpSeite, #PB_Canvas_Input)))
    Case #PB_EventType_Focus, #PB_EventType_LostFocus : OpMalen()
  EndSelect
EndProcedure
