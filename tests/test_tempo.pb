; Tests zu weichem Rollen, Schirmwechsel, Signatur-Pause, Verzeichnis-Cache und statfs – pb test tests/test_tempo.pb
; Der Cache liegt nur in Wegwerf-Ordnern unter GetTemporaryDirectory() (Präfix simplinc-pb-tempo-), nie in ~/Library.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/eintraege.pbi"
XIncludeFile "../src/kern/anordnung.pbi"
XIncludeFile "../src/kern/verknuepfung.pbi"
XIncludeFile "../src/kern/einstellungen.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/kern/leser.pbi"
XIncludeFile "../src/kern/cache.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/auftraege.pbi"
XIncludeFile "../src/kern/beobachter.pbi"
PureUnitOptions(ThreadOnly, MainCode)
UseZipPacker()
UseLzmaPacker()
UseTarPacker()
UseCRC32Fingerprint()

#Schreiber = 6
#JeSchreiber = 25

Global TempoOrdner.s, HalterDa.i = CreateSemaphore(), HalterLos.i = CreateSemaphore()

; --- Helfer ----------------------------------------------------------------------------------------------------------
Procedure CacheNeu()
  TempoOrdner = GetTemporaryDirectory() + "simplinc-pb-tempo-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(999999)) + "/"
  CreateDirectory(TempoOrdner)
  Assert(CacheOeffnen(TempoOrdner + "Müller's Cache"), "Cache im Wegwerf-Ordner geöffnet")   ; bewusst ohne "/" am Ende
EndProcedure

ProcedureUnitAfter Aufraeumen()
  CacheSchliessen()
  If TempoOrdner <> "" And FindString(TempoOrdner, GetTemporaryDirectory() + "simplinc-pb-tempo-") = 1
    DeleteDirectory(TempoOrdner, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
  TempoOrdner = ""
EndProcedureUnit

Procedure Fuellen(List e.Eintrag(), anzahl.i, marke.s)
  Protected i
  ClearList(e())
  For i = 1 To anzahl
    AddElement(e())
    e()\Name = marke + " Öl's " + Str(i)
    e()\Groesse = 5000000000 + i
    e()\Datum = 1700000000 + i
    e()\VollPfad = "/tmp/Ärger's/" + Str(i)
  Next
EndProcedure

; #True, wenn der Ordner mit "anzahl" Einträgen und der Marke aus dem Cache kommt
Procedure.i Gemerkt(pfad.s, anzahl.i, marke.s)
  Protected NewList e.Eintrag()
  If Not CacheLesen(pfad, e()) Or ListSize(e()) <> anzahl : ProcedureReturn #False : EndIf
  LastElement(e())
  ProcedureReturn Bool(e()\Name = marke + " Öl's " + Str(anzahl) And e()\Groesse = 5000000000 + anzahl And e()\VollPfad = "/tmp/Ärger's/" + Str(anzahl))
EndProcedure

; WaitSemaphore kennt keine Zeitgrenze, darum in kleinen Schritten
Procedure.i Warten(sem.i, maxMs.i)
  Protected ende.q = ElapsedMilliseconds() + maxMs
  While ElapsedMilliseconds() < ende
    If TrySemaphore(sem) : ProcedureReturn #True : EndIf
    Delay(5)
  Wend
  ProcedureReturn #False
EndProcedure

Procedure MutexHalter(unbenutzt.i)
  LockMutex(CacheMutex)
  SignalSemaphore(HalterDa)
  Warten(HalterLos, 3000)               ; Notausgang, falls CacheLesen doch wartet
  UnlockMutex(CacheMutex)
EndProcedure

Procedure Schreiber(nr.i)
  Protected i, NewList e.Eintrag()
  For i = 1 To #JeSchreiber
    Fuellen(e(), 3, "T" + Str(nr) + "-" + Str(i))
    CacheMerken("/Thread's " + Str(nr) + "/Ordner " + Str(i), e(), 500)
  Next
EndProcedure

Procedure.i DfWerte(pfad.s, *frei.Quad, *gesamt.Quad)
  Protected p, ausgabe.s
  p = RunProgram("/bin/df", "-Pk " + PfadArg(pfad), "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide)
  If p = 0 : ProcedureReturn #False : EndIf
  While ProgramRunning(p) Or AvailableProgramOutput(p)
    If AvailableProgramOutput(p) : ausgabe + ReadProgramString(p) + #LF$ : Else : Delay(5) : EndIf
  Wend
  CloseProgram(p)
  ProcedureReturn OrtDfAuswerten(ausgabe, *frei, *gesamt)
EndProcedure

; --- Weiches Rollen ---------------------------------------------------------------------------------------------------
ProcedureUnit Rollen_Grenzen_oben_und_unten()
  Protected o.i, v.i
  AnoRollenAuf(45, 20, 100, 210, @o, @v)
  Assert(o = 2 And v = 5, "mitten in der Liste: " + Str(o) + "/" + Str(v))
  AnoRollenAuf(-30, 20, 100, 210, @o, @v)
  Assert(o = 0 And v = 0, "oben begrenzt: " + Str(o) + "/" + Str(v))
  AnoRollenAuf(999999, 20, 100, 210, @o, @v)
  Assert(o = 89 And v = 10, "unten bei 2000-210 = 1790: " + Str(o) + "/" + Str(v))
  AnoRollenAuf(50, 0, 100, 210, @o, @v)
  Assert(o = 89 And v = 10, "Zeilenhöhe 0: nichts ändern")
EndProcedureUnit

ProcedureUnit Rollen_kurze_Liste_und_Stand_hinter_der_Grenze()
  Protected o.i, v.i
  AnoRollenAuf(50, 20, 5, 210, @o, @v)
  Assert(o = 0 And v = 0, "Liste kürzer als Fläche bleibt oben")
  o = 3 : v = 7
  AnoRollenAuf(80, 20, 5, 210, @o, @v)
  Assert(o = 0 And v = 0, "geschrumpfte Liste springt nach oben: " + Str(o) + "/" + Str(v))
  o = 90 : v = 0                                        ; Taste „Ende“: 1800, Grenze 1790
  AnoRollenAuf(1900, 20, 100, 210, @o, @v)
  Assert(o = 90 And v = 0, "weiter nach unten ruckt nicht: " + Str(o) + "/" + Str(v))
  AnoRollenAuf(1795, 20, 100, 210, @o, @v)
  Assert(o = 89 And v = 15, "zurück nach oben geht pixelweise: " + Str(o) + "/" + Str(v))
  o = 90 : v = 0
  AnoRollenAuf(1700, 20, 100, 210, @o, @v)
  Assert(o = 85 And v = 0, "normal hinauf: " + Str(o) + "/" + Str(v))
EndProcedureUnit

; --- Schirmwechsel ---------------------------------------------------------------------------------------------------
ProcedureUnit Schirm_quer_hochkant_quer()
  Protected quer.AnoRahmen, hoch.AnoRahmen, f.AnoRahmen, qb.i, qh.i
  quer\X = 0 : quer\Y = 25 : quer\B = 1440 : quer\H = 800
  hoch\X = 1440 : hoch\Y = 0 : hoch\B = 1080 : hoch\H = 1890
  f\X = 1600 : f\Y = 1500 : f\B = 900 : f\H = 600
  Assert(AnoSchirmWechsel(#False, #True, @hoch, @f, @qb, @qh), "nach Hochkant wird geändert")
  Assert(f\X = 1440 And f\B = 1080 And f\Y = 1500 And f\H = 600, "links anlegen, volle Breite")
  Assert(qb = 900 And qh = 600, "Querformat gemerkt")
  f\H = 1200
  Assert(AnoSchirmWechsel(#True, #False, @quer, @f, @qb, @qh), "zurück wird geändert")
  Assert(f\B = 900 And f\H = 600, "Größe wieder da: " + Str(f\B) + "x" + Str(f\H))
  Assert(f\X = 540 And f\Y = 225, "auf den Schirm geschoben: " + Str(f\X) + "/" + Str(f\Y))
  f\X = -500 : f\Y = -40 : qb = 3000 : qh = 2000
  AnoSchirmWechsel(#True, #False, @quer, @f, @qb, @qh)
  Assert(f\X = 0 And f\Y = 25 And f\B = 1440 And f\H = 800, "zu groß/links oben draußen: auf Sichtfläche begrenzt")
EndProcedureUnit

ProcedureUnit Schirm_hoch_hoch_und_quer_quer()
  Protected s.AnoRahmen, f.AnoRahmen, qb.i = 900, qh.i = 600
  s\X = 0 : s\Y = 0 : s\B = 1200 : s\H = 1890
  f\X = 30 : f\Y = 40 : f\B = 1080 : f\H = 1500
  Assert(AnoSchirmWechsel(#True, #True, @s, @f, @qb, @qh), "Hochkant → Hochkant passt an")
  Assert(qb = 900 And qh = 600, "querB/querH bleiben")
  Assert(f\X = 0 And f\B = 1200 And f\H = 1500, "neue Breite")
  f\X = 30 : f\B = 700
  Assert(AnoSchirmWechsel(#False, #False, @s, @f, @qb, @qh) = #False, "Quer → Quer: nein")
  Assert(f\X = 30 And f\Y = 40 And f\B = 700 And f\H = 1500 And qb = 900 And qh = 600, "nichts geändert")
  qb = 0 : qh = 0
  Assert(AnoSchirmWechsel(#True, #False, @s, @f, @qb, @qh) = #False And f\B = 700, "ohne gemerkte Größe nichts")
EndProcedureUnit

; --- Signatur-Pause --------------------------------------------------------------------------------------------------
ProcedureUnit Signatur_Pause()
  Assert(SigPause(0) = 0 And SigPause(40) = 0, "bis 40 ms normaler Takt")
  Assert(SigPause(41) = 2050, "das 50-Fache")
  Assert(SigPause(599) = 29950 And SigPause(600) = 30000, "an der Obergrenze")
  Assert(SigPause(100000000) = 30000, "höchstens 30 s")
EndProcedureUnit

ProcedureUnit Signatur_Einplanen()
  Protected vor.q, nach.q
  vor = ElapsedMilliseconds()
  SigEinplanen(0, "/links", 100)
  SigEinplanen(1, "/rechts's Ü", 10)
  nach = ElapsedMilliseconds()
  Assert(SigPfad(0) = "/links" And SigPfad(1) = "/rechts's Ü", "Pfad je Seite")
  Assert(SigNaechste(0) >= vor + 5000 And SigNaechste(0) <= nach + 5000, "links in 5 s")
  Assert(SigNaechste(1) >= vor And SigNaechste(1) <= nach, "rechts sofort wieder")
EndProcedureUnit

; --- Verzeichnis-Cache -----------------------------------------------------------------------------------------------
ProcedureUnit Cache_Hin_und_Rueckweg_mit_Sonderzeichen()
  Protected NewList e.Eintrag()
  CacheNeu()
  Assert(FileSize(TempoOrdner + "Müller's Cache/verzeichnisse.db") > 0, "Datenbank im angegebenen Ordner")
  Fuellen(e(), 200, "groß")
  CacheMerken("/Users/x/Bär's Ordner", e(), 0)
  Assert(Gemerkt("/Users/x/Bär's Ordner", 200, "groß"), "200 Einträge kommen vollständig zurück")
  Fuellen(e(), 2, "vorher")
  Assert(Not CacheLesen("/nicht da", e()) And ListSize(e()) = 2, "Unbekanntes lässt die Liste stehen")
  CacheSchliessen()
  Assert(CacheOeffnen(TempoOrdner + "Müller's Cache/"), "wieder geöffnet")
  Assert(Gemerkt("/Users/x/Bär's Ordner", 200, "groß"), "bleibt über das Schließen erhalten")
EndProcedureUnit

ProcedureUnit Cache_kleiner_Ordner_loescht_alten_Eintrag()
  Protected NewList e.Eintrag()
  CacheNeu()
  Fuellen(e(), 199, "klein")
  Assert(CacheText(e(), 299) = "", "199 Einträge und 299 ms: nicht merken")
  Assert(CacheText(e(), 300) <> "", "langsam: merken")
  CacheMerken("/a'b", e(), 300)
  CacheMerken("/bleibt", e(), 300)
  Assert(Gemerkt("/a'b", 199, "klein"), "langsamer Ordner gemerkt")
  CacheMerken("/a'b", e(), 0)
  Assert(Not CacheLesen("/a'b", e()), "alter Eintrag gelöscht")
  Assert(Gemerkt("/bleibt", 199, "klein"), "andere bleiben")
EndProcedureUnit

ProcedureUnit Cache_Lesen_wartet_nicht_auf_fremden_Mutex()
  Protected NewList e.Eintrag(), t, start.q, dauer.q, ok
  CacheNeu()
  Fuellen(e(), 2, "da")
  CacheMerken("/m", e(), 500)
  t = CreateThread(@MutexHalter(), 0)
  Assert(t And Warten(HalterDa, 2000), "Halter hat den Mutex")
  Fuellen(e(), 1, "alt")
  start = ElapsedMilliseconds()
  ok = CacheLesen("/m", e())
  dauer = ElapsedMilliseconds() - start
  SignalSemaphore(HalterLos)
  WaitThread(t, 5000)
  Assert(ok = #False And ListSize(e()) = 1, "nichts da, Liste unverändert")
  Assert(dauer < 500, "sofort zurück: " + Str(dauer) + " ms")
  Assert(Gemerkt("/m", 2, "da"), "danach wieder lesbar")
EndProcedureUnit

ProcedureUnit Cache_mehrere_Threads_schreiben()
  Protected Dim t.i(#Schreiber - 1), n, i, fehlt
  CacheNeu()
  For n = 0 To #Schreiber - 1
    t(n) = CreateThread(@Schreiber(), n)
    Assert(t(n), "Thread gestartet")
  Next
  For n = 0 To #Schreiber - 1
    Assert(WaitThread(t(n), 8000), "Thread fertig")
  Next
  For n = 0 To #Schreiber - 1
    For i = 1 To #JeSchreiber
      If Not Gemerkt("/Thread's " + Str(n) + "/Ordner " + Str(i), 3, "T" + Str(n) + "-" + Str(i)) : fehlt + 1 : EndIf
    Next
  Next
  Assert(fehlt = 0, "fehlende oder vermischte Einträge: " + Str(fehlt))
EndProcedureUnit

ProcedureUnit Cache_Schreiben_nach_Schliessen()
  Protected NewList e.Eintrag(), t
  CacheNeu()
  Fuellen(e(), 2, "vor")
  CacheMerken("/vor", e(), 500)
  CacheSchliessen()
  CacheSchliessen()
  CacheMerken("/nach", e(), 500)
  CacheSchreiben("/vor", "")
  t = CreateThread(@Schreiber(), 0)
  Assert(t And WaitThread(t, 5000), "Nachzügler-Thread läuft durch")
  Assert(Not CacheLesen("/vor", e()), "geschlossen: nichts da")
  Assert(CacheOeffnen(TempoOrdner + "Müller's Cache"), "wieder geöffnet")
  Assert(Gemerkt("/vor", 2, "vor"), "Löschen nach dem Schließen blieb wirkungslos")
  Assert(Not CacheLesen("/nach", e()), "nichts nachträglich geschrieben")
EndProcedureUnit

; --- Freier Speicher -------------------------------------------------------------------------------------------------
ProcedureUnit Statfs_wie_df()
  Protected i, pfad.s, frei.q, gesamt.q, dfFrei.q, dfGesamt.q
  For i = 1 To 3
    Select i
      Case 1 : pfad = "/"
      Case 2 : pfad = GetTemporaryDirectory()
      Case 3
        CacheNeu()
        pfad = TempoOrdner + "Müller's Cache/"
    EndSelect
    Assert(DfWerte(pfad, @dfFrei, @dfGesamt), "df: " + pfad)
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
      Assert(OrtFreiSystem(pfad, @frei, @gesamt), "statfs: " + pfad)
    CompilerElse                                              ; Linux: über df
      Assert(OrtFreiErmitteln(pfad, @frei, @gesamt), "frei: " + pfad)
    CompilerEndIf
    Assert(gesamt = dfGesamt, "Gesamt " + Str(gesamt) + " / df " + Str(dfGesamt))
    Assert(frei - dfFrei <= 200 * 1048576 And dfFrei - frei <= 200 * 1048576, "Frei " + Str(frei) + " / df " + Str(dfFrei))
  Next
EndProcedureUnit

ProcedureUnit Statfs_fehlender_Pfad()
  Protected frei.q, gesamt.q
  Assert(OrtFreiSystem(GetTemporaryDirectory() + "simplinc-pb-gibt-es-nicht/x", @frei, @gesamt) = #False)
EndProcedureUnit
