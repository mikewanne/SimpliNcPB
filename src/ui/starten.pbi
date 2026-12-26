; starten.pbi – Doppelklick und Ausführrecht, Teil der Oberfläche (Claude, 23.12.2026)
; Der Thread entscheidet mit kern/starten.pbi (ein Netzlaufwerk darf das Fenster nicht anhalten), der Hauptthread zeigt oder startet.
; Enter und der Menüpunkt „Öffnen“ bleiben beim zugehörigen Programm: Oeffnen() im Hauptprogramm.
EnableExplicit

#Ereignis_Doppelklick = #PB_Event_FirstCustomValue + 67             ; EventData() = *StaAuftrag
#Ereignis_Ausfuehrbar = #PB_Event_FirstCustomValue + 68             ; EventData() = *StaRechte
Structure StaAuftrag
  Pfad.s
  ImArchiv.i
  Programm.i                       ; nicht mehr entscheiden: gleich ans Programm des Systems (der Player in NC kann die Datei nicht)
  NurPruefen.i                     ; Selbsttest: entscheiden, nichts starten
  Art.i
  Kein.i                           ; das System kennt kein Programm dafür
  Fehler.s
EndStructure
Structure StaRechte
  An.i
  List Pfade.s()
  Gut.i
  Fehler.s
EndStructure
Global StaLaufend.i, StaLetzte.i = -1

; Mit dem Programm des Systems öffnen und kurz abwarten, ob es eins gibt. #False = keins gefunden
Procedure.i StaUebergeben(pfad.s)
  Protected p, ok = #True, ende.q = ElapsedMilliseconds() + 10000
  If PrgProbe("programm " + pfad) : ProcedureReturn #True : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    p = RunProgram("/usr/bin/open", PfadArg(pfad), "", #PB_Program_Open)
  CompilerElse
    p = RunProgram("xdg-open", PfadArg(pfad), "", #PB_Program_Open)
  CompilerEndIf
  If p = 0 : ProcedureReturn #False : EndIf
  Repeat
    If Not ProgramRunning(p) : ok = Bool(ProgramExitCode(p) = 0) : Break : EndIf
    If LeserHalt : Break : EndIf
    Delay(20)
  Until ElapsedMilliseconds() > ende                                ; xdg-open läuft manchmal so lange wie das Programm: dann hat es geklappt
  CloseProgram(p)
  ProcedureReturn ok
EndProcedure

Procedure StaThread(*a.StaAuftrag)
  Protected f.String, echt.s
  If *a\ImArchiv
    echt = ArcDatei(*a\Pfad, 0, @f) : *a\Fehler = f\s
    If echt <> "" : *a\Art = StaWas(echt, #True) : If *a\Programm : *a\Art = #Sta_Programm : EndIf : EndIf
  Else
    If *a\Programm : *a\Art = #Sta_Programm : Else : *a\Art = StaWas(*a\Pfad) : EndIf
    If *a\Art = #Sta_Programm And Not *a\NurPruefen And Not LeserHalt : *a\Kein = Bool(Not StaUebergeben(*a\Pfad)) : EndIf
  EndIf
  If LeserHalt : FreeStructure(*a) : Else : PostEvent(#Ereignis_Doppelklick, LeserFenster, 0, 0, *a) : EndIf
  LeserZaehlen(-1)
EndProcedure

; In der Vorschau; folgt danach weiter der Liste. rueckfall: Kann der Player die Datei nicht, übernimmt das Programm des Systems.
Procedure StaZeigen(pfad.s, rueckfall.i = #False)
  FiWarOffen = VsOffen()
  If Not VsOffen() : VsOeffnen() : EndIf
  If VsOffen() And VsPfad <> pfad : FiStart = pfad : VsDateiZeigen(pfad)
  ElseIf FiWarOffen And FiAktiv() And FpJetzt\Zustand <> #Fp_Fehler : FpSpielen() : EndIf      ; stand schon da: der Doppelklick startet
  If rueckfall : FiRueckfall = pfad : EndIf
EndProcedure

Procedure StaFertig(*a.StaAuftrag)
  Protected name.s, hier, ok = #True
  If *a = 0 : ProcedureReturn : EndIf
  StaLaufend - 1 : StaLetzte = *a\Art : name = "„" + PfadName(*a\Pfad) + "“"
  hier = Bool(VsListenSchluessel() = *a\Pfad)                       ; inzwischen woanders? Dann nichts mehr aufklappen
  If *a\Fehler <> ""
    MeldungZeigen(name + ": " + ReplaceString(*a\Fehler, #LF$, " "), 6000)
  Else
    Select *a\Art
      Case #Sta_Zeigen : If hier : StaZeigen(*a\Pfad, #True) : EndIf
      Case #Sta_Programm
        If *a\ImArchiv
          If Not *a\NurPruefen : ArchivDateiOeffnen(*a\Pfad) : EndIf
        ElseIf *a\Kein And hier
          MeldungZeigen("Für " + name + " ist kein Programm eingerichtet. Hier ist der Inhalt.", 6000) : StaZeigen(*a\Pfad)
        EndIf
      Case #Sta_Starten, #Sta_Verknuepfung
        If Not *a\NurPruefen
          If *a\Art = #Sta_Verknuepfung : ok = PrgStarten(*a\Pfad)
          ElseIf Not PrgProbe("starten " + *a\Pfad) : ok = Bool(RunProgram(*a\Pfad, "", PfadEltern(*a\Pfad)) <> 0) : EndIf
          MeldungZeigen(IIfS(ok, "Starte " + name + " …", name + " ließ sich nicht starten."))
        EndIf
      Case #Sta_OhneRecht : MeldungZeigen("Startet noch nicht: Rechtsklick → „Ausführbar“ (" + PfadName(*a\Pfad) + ")", 8000)      ; das Wichtige zuerst, schmale Fenster schneiden ab
    EndSelect
  EndIf
  AktionTitel()
  FreeStructure(*a)
EndProcedure

Procedure StaAuf(pfad.s, imArchiv.i, programm.i)
  Protected *a.StaAuftrag = AllocateStructure(StaAuftrag)
  FilmAn = Bool(Einst\FilmInNC <> 0) : HtmAn = Bool(Einst\HtmlInNC <> 0) : StlAn = Bool(Einst\ModellInNC <> 0)
  *a\Pfad = pfad : *a\ImArchiv = imArchiv : *a\Programm = programm : *a\NurPruefen = Selbsttest
  StaLaufend + 1 : LeserZaehlen(1)
  If CreateThread(@StaThread(), *a) = 0 : LeserZaehlen(-1) : StaLaufend - 1 : FreeStructure(*a) : EndIf
EndProcedure
Procedure StaProgramm(pfad.s) : StaAuf(pfad, ArcIst(PfadEltern(pfad)), #True) : EndProcedure

Procedure DoppelklickOeffnen(s.i)
  Protected *l.Liste = @Seite(s), p.s, imArchiv
  If *l\Cursor < 0 Or *l\Cursor >= *l\Anzahl : ProcedureReturn : EndIf
  p = ListeEintragPfad(*l, @*l\Zeile(*l\Cursor)) : imArchiv = ArcIst(PfadEltern(p))
  If Not Einst\DoppelklickZeigen Or *l\Zeile(*l\Cursor)\Typ = #Typ_Hoch Or *l\Zeile(*l\Cursor)\Typ = #Typ_Ordner : Oeffnen(s) : ProcedureReturn : EndIf
  If ArcEndung(p) And (imArchiv Or Einst\ArchivWieOrdner) : Oeffnen(s) : ProcedureReturn : EndIf
  StaAuf(p, imArchiv, #False)
EndProcedure

; --- Ausführrecht ----------------------------------------------------------------------------------------------------
Procedure StaRechteThread(*r.StaRechte)
  Protected e
  ForEach *r\Pfade()
    If LeserHalt : Break : EndIf
    e = StaRecht(*r\Pfade(), *r\An)
    If e = 0 : *r\Gut + 1 : ElseIf *r\Fehler = "" : *r\Fehler = "„" + PfadName(*r\Pfade()) + "“: " + StaRechtText(e) : EndIf
  Next
  If LeserHalt : FreeStructure(*r) : Else : PostEvent(#Ereignis_Ausfuehrbar, LeserFenster, 0, 0, *r) : EndIf
  LeserZaehlen(-1)
EndProcedure

Procedure StaRechteSetzen(List pfade.s(), an.i)
  Protected *r.StaRechte = AllocateStructure(StaRechte)
  *r\An = an : CopyList(pfade(), *r\Pfade())
  StaLaufend + 1 : LeserZaehlen(1)
  If CreateThread(@StaRechteThread(), *r) = 0 : LeserZaehlen(-1) : StaLaufend - 1 : FreeStructure(*r) : EndIf
EndProcedure

Procedure StaRechteFertig(*r.StaRechte)
  Protected t.s, n
  If *r = 0 : ProcedureReturn : EndIf
  StaLaufend - 1 : n = ListSize(*r\Pfade())
  If *r\Fehler <> ""
    t = "Nicht geändert – " + *r\Fehler
    If n > 1 : t = Str(*r\Gut) + " von " + Str(n) + " geändert. " + *r\Fehler : EndIf
    ProtokollFehler("Ausführbar", t)
  ElseIf n = 1
    FirstElement(*r\Pfade()) : t = "„" + PfadName(*r\Pfade()) + "“ ist jetzt " + IIfS(*r\An, "ausführbar.", "nicht mehr ausführbar.")
  Else
    t = Str(n) + " Dateien sind jetzt " + IIfS(*r\An, "ausführbar.", "nicht mehr ausführbar.")
  EndIf
  MeldungZeigen(t, IIfI(Bool(*r\Fehler <> ""), 8000, 4000)) : AktionTitel()
  FreeStructure(*r)
EndProcedure
