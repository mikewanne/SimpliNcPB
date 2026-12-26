; film.pbi – Videos und Musik in der Ansicht: Bildfläche, Bedienleiste, Tasten (Claude, 26.12.2026; PLAN.md „Betrachter in NC“)
; Gehört zu vorschau.pbi (Fläche, Laden, Vollbild). Der Player steckt in plattform/film.pbi, die Regeln in kern/film.pbi. Nur Hauptthread.
; Zwei Gadgets liegen über der Ansicht: #G_VFilm (Bild; macOS Canvas mit Ebene, Linux Behälter für das Widget des Players) und
; #G_VLeiste (Bedienleiste, selbst gemalt). Im Vollbild liegt die Leiste über dem Bild und verschwindet ohne Mausbewegung.
EnableExplicit

#Fi_LeisteH = 46
Enumeration
  #Fi_Zurueck                        ; −10 s
  #Fi_Start
  #Fi_Vor
  #Fi_Zeit
  #Fi_Balken
  #Fi_Dauer
  #Fi_Ton                            ; stumm an/aus
  #Fi_Laut
  #Fi_Voll
EndEnumeration

Global FiPfad.s                      ; Datei im Player, "" = keine (dann ist auch FiAktiv() falsch)
; FiStart, FiRueckfall und FiZieh stehen in vorschau.pbi. FiStart: diese Datei spielt sofort los (frisch geöffnet); beim Weiterblättern steht nur das erste Bild
Global FiWarOffen.i                  ; FiRueckfall: per Doppelklick geöffnet: schafft der Player sie nicht, übernimmt das Programm des Systems
Global FiStumm.i, FiSeit.q, FiGemalt.s, FiHover.i = -1, FiUnten.i = -1, FiZiehZeit.d, FiSprungUm.q
Global Dim FiX.i(#Fi_Voll), Dim FiB.i(#Fi_Voll)               ; Lage in der Leiste in Punkten, B = 0: gerade nicht da

Declare StaProgramm(pfad.s)

Procedure.i FiAktiv() : ProcedureReturn Bool(FiPfad <> "") : EndProcedure
Procedure.i FiMitBild() : ProcedureReturn Bool(FiPfad <> "" And FpJetzt\HatBild And FpJetzt\Zustand <> #Fp_Fehler) : EndProcedure
Procedure.i FiLautJetzt() : ProcedureReturn IIfI(Bool(FiStumm Or Selbsttest), 0, ClampI(Einst\FilmLaut, 0, 100)) : EndProcedure

; Was statt eines Bildes in der Mitte steht
Procedure.s FiMitte()
  If FpJetzt\Zustand = #Fp_Fehler : ProcedureReturn "Das lässt sich hier nicht abspielen." + #LF$ + ReplaceString(FpJetzt\Fehler, #LF$, " ") + #LF$ + "„Öffnen“ startet das Programm des Systems." : EndIf
  If FpJetzt\Zustand = #Fp_Laedt : ProcedureReturn IIfS(Bool(ElapsedMilliseconds() - FiSeit > 15000), "Das Laufwerk antwortet nicht.", "lädt …") : EndIf
  ProcedureReturn GetFilePart(VsName, #PB_FileSystem_NoExtension) + IIfS(FpJetzt\OhneTon, #LF$ + "Der Ton hat ein Format, das dem System fehlt.", "")
EndProcedure

; --- Gadgets ---------------------------------------------------------------------------------------------------------
Declare FiLeisteMaus()
Procedure FiGadgetsNeu()                                      ; in das Fenster der Ansicht, oben auf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    CanvasGadget(#G_VFilm, 0, 0, 10, 10)
  CompilerElse
    ContainerGadget(#G_VFilm, 0, 0, 10, 10, #PB_Container_BorderLess) : CloseGadgetList()
  CompilerEndIf
  SetGadgetColor(#G_VFilm, #PB_Gadget_BackColor, 0) : MacGadgetFaerben(#G_VFilm, 0)
  CanvasGadget(#G_VLeiste, 0, 0, 10, #Fi_LeisteH)
  HideGadget(#G_VFilm, #True) : HideGadget(#G_VLeiste, #True)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If StartDrawing(CanvasOutput(#G_VFilm)) : Box(0, 0, OutputWidth(), OutputHeight(), 0) : StopDrawing() : EndIf
  CompilerEndIf
  BindGadgetEvent(#G_VLeiste, @FiLeisteMaus(), #PB_EventType_MouseMove)
  FiHover = -1 : FiUnten = -1 : FiZieh = 0 : FiGemalt = ""
EndProcedure

Procedure FiGadgetsWeg()
  If FiAktiv() : FpParken() : EndIf
  If IsGadget(#G_VLeiste) : UnbindGadgetEvent(#G_VLeiste, @FiLeisteMaus(), #PB_EventType_MouseMove) : FreeGadget(#G_VLeiste) : EndIf
  If IsGadget(#G_VFilm) : FreeGadget(#G_VFilm) : EndIf
EndProcedure

Procedure FiWeg()                                             ; Film zu, sofort still
  FpWeg() : FiPfad = "" : FiZieh = 0 : FiGemalt = ""
  If IsGadget(#G_VFilm) : HideGadget(#G_VFilm, #True) : HideGadget(#G_VLeiste, #True) : EndIf
EndProcedure

Procedure.i FiAuf(pfad.s)                                     ; #False = der Player ließ sich nicht starten
  FiWeg() : FpRest()
  If Not FpAuf(#G_VFilm, pfad, Bool(FiStart <> "" And FiStart = VsPfad), FiLautJetzt()) : ProcedureReturn #False : EndIf
  FiPfad = pfad : FiStart = "" : FiSeit = ElapsedMilliseconds()
  ProcedureReturn #True
EndProcedure

; --- Leiste ----------------------------------------------------------------------------------------------------------
Procedure FiLeisteLegen(b.i, zeitB.i)
  Protected x = 10, r = b - 10, i
  For i = 0 To #Fi_Voll : FiB(i) = 0 : Next
  FiB(#Fi_Start) = 40 : If b >= 400 : FiB(#Fi_Zurueck) = 40 : FiB(#Fi_Vor) = 40 : EndIf
  FiB(#Fi_Zeit) = zeitB : If b >= 300 : FiB(#Fi_Dauer) = zeitB : EndIf
  FiB(#Fi_Ton) = 32 : If b >= 520 : FiB(#Fi_Laut) = 80 : EndIf
  If FiMitBild() : FiB(#Fi_Voll) = 32 : EndIf
  For i = #Fi_Zurueck To #Fi_Zeit : FiX(i) = x : If FiB(i) : x + FiB(i) + 6 : EndIf : Next
  For i = #Fi_Voll To #Fi_Dauer Step -1 : If FiB(i) : r - FiB(i) : FiX(i) = r : r - IIfI(Bool(i = #Fi_Laut), 4, 6) : EndIf : Next
  FiX(#Fi_Balken) = x + 6 : FiB(#Fi_Balken) = MaxI(20, r - x - 12)
EndProcedure

Procedure.d FiZeitJetzt() : ProcedureReturn IIfD(Bool(FiZieh = #Fi_Balken), FiZiehZeit, FpJetzt\Zeit) : EndProcedure

Procedure FiLeisteZeichnen()
  Protected w, h, s.d, i, th, t.s, y.d, x.d, b.d, teil.d, f, an = Bool(FpJetzt\Zustand >= #Fp_Steht And FpJetzt\Zustand <= #Fp_Ende), laeuft = Bool(FpJetzt\Zustand = #Fp_Spielt)
  If Not FiAktiv() Or Not IsGadget(#G_VLeiste) : ProcedureReturn : EndIf
  If Not StartDrawing(CanvasOutput(#G_VLeiste)) : ProcedureReturn : EndIf
  w = OutputWidth() : h = OutputHeight() : s = MaxD(1, w / MaxD(1, GadgetWidth(#G_VLeiste)))
  Box(0, 0, w, h, Farbe\Kopf) : Box(0, 0, w, MaxI(1, Int(s)), Farbe\Linie)
  DrawingMode(#PB_2DDrawing_Transparent) : DrawingFont(SchriftKlein\Id) : th = TextHeight("0")
  FiLeisteLegen(GadgetWidth(#G_VLeiste), Int(TextWidth(IIfS(Bool(FpJetzt\Dauer >= 3600), "0:00:00", "00:00")) / s) + 6)
  For i = #Fi_Zurueck To #Fi_Vor Step 2
    If FiB(i)
      RoundBox(Int(FiX(i) * s), Int(9 * s), Int(FiB(i) * s), h - Int(18 * s), Int(6 * s), Int(6 * s), ThemaMischen(Farbe\Kopf, Farbe\Text, IIfD(Bool(FiHover = i), 0.26, 0.12)))
      t = IIfS(Bool(i = #Fi_Vor), "+", "−") + Str(#Film_Sprung) : DrawText(Int((FiX(i) + FiB(i) / 2) * s) - TextWidth(t) / 2, (h - th) / 2, t, IIfI(an, Farbe\Text, Farbe\TextGedimmt))
    EndIf
  Next
  RoundBox(Int(FiX(#Fi_Start) * s), Int(5 * s), Int(FiB(#Fi_Start) * s), h - Int(10 * s), Int(8 * s), Int(8 * s), IIfI(Bool(FiHover = #Fi_Start), ThemaMischen(Farbe\Cursor, Farbe\Text, 0.2), Farbe\Cursor))
  t = FilmZeit(FiZeitJetzt()) : DrawText(Int((FiX(#Fi_Zeit) + FiB(#Fi_Zeit)) * s) - TextWidth(t), (h - th) / 2, t, Farbe\Text)
  If FiB(#Fi_Dauer) : t = FilmZeit(FpJetzt\Dauer) : DrawText(Int(FiX(#Fi_Dauer) * s), (h - th) / 2, t, Farbe\TextGedimmt) : EndIf
  StopDrawing()
  If StartVectorDrawing(CanvasVectorOutput(#G_VLeiste, #PB_Unit_Pixel))
    SymbolMalen(IIfI(laeuft, #Sym_Pause, #Sym_Abspielen), (FiX(#Fi_Start) + FiB(#Fi_Start) / 2 - 11) * s, h / 2 - 11 * s, 22 * s, Farbe\CursorText, 1.2, #True)
    For i = #Fi_Balken To #Fi_Laut Step 3                     ; Zeitleiste und Lautstärke sehen gleich aus
      If FiB(i) = 0 : Continue : EndIf
      x = FiX(i) * s : b = FiB(i) * s : y = h / 2
      If i = #Fi_Laut : teil = IIfD(FiStumm, 0, ClampI(Einst\FilmLaut, 0, 100) / 100) : Else : teil = IIfD(Bool(FpJetzt\Dauer > 0), ClampD(FiZeitJetzt() / MaxD(0.001, FpJetzt\Dauer), 0, 1), 0) : EndIf
      SymRundPfad(x, y - 2.5 * s, b, 5 * s, 2.5 * s) : VectorSourceColor(SymFarbe(ThemaMischen(Farbe\Kopf, Farbe\Text, 0.25))) : FillPath()
      If teil * b > 5 * s : SymRundPfad(x, y - 2.5 * s, teil * b, 5 * s, 2.5 * s) : VectorSourceColor(SymFarbe(Farbe\Cursor)) : FillPath() : EndIf
      If i = #Fi_Laut Or FpJetzt\Dauer > 0 : AddPathCircle(x + teil * b, y, IIfD(Bool(FiHover = i Or FiZieh = i), 8, 6.5) * s) : VectorSourceColor(SymFarbe(Farbe\Text)) : FillPath() : EndIf
    Next
    f = IIfI(Bool(FiHover = #Fi_Ton), Farbe\Text, ThemaMischen(Farbe\Kopf, Farbe\Text, 0.8))
    If FpJetzt\OhneTon : f = Farbe\TextGedimmt : EndIf
    SymbolMalen(IIfI(Bool(FiStumm Or Einst\FilmLaut <= 0 Or FpJetzt\OhneTon), #Sym_TonAus, #Sym_Ton), (FiX(#Fi_Ton) + 5) * s, h / 2 - 11 * s, 22 * s, f, 1.7)
    If FiB(#Fi_Voll) : SymbolMalen(IIfI(VsVoll, #Sym_VollbildAus, #Sym_Vollbild), (FiX(#Fi_Voll) + 6) * s, h / 2 - 10 * s, 20 * s, IIfI(Bool(FiHover = #Fi_Voll), Farbe\Text, ThemaMischen(Farbe\Kopf, Farbe\Text, 0.8)), 2.0) : EndIf
    StopVectorDrawing()
  EndIf
EndProcedure

Procedure.s FiStandText()                                     ; ändert er sich, muss die Leiste neu gemalt werden
  ProcedureReturn Str(FpJetzt\Zustand) + "|" + Str(FpJetzt\HatBild) + "|" + Str(FpJetzt\OhneTon) + "|" + FilmZeit(FpJetzt\Dauer) + "|" + FilmZeit(FpJetzt\Zeit) + "|" + Str(Int(FpJetzt\Zeit / MaxD(0.1, FpJetzt\Dauer) * MaxI(1, FiB(#Fi_Balken))))
EndProcedure

; Von VsZeichnen: oben und unten in Punkten = belegter Platz der Ansicht (Kopf, Fuß)
Procedure FiPlatz(oben.i, unten.i, rand.i)
  Protected x = GadgetX(#G_VCanvas) + rand, y = GadgetY(#G_VCanvas), b = GadgetWidth(#G_VCanvas) - 2 * rand, h = GadgetHeight(#G_VCanvas), leiste = Bool(Not VsVoll Or VsVollLeiste), fh
  If Not FiAktiv() Or Not IsGadget(#G_VFilm) : ProcedureReturn : EndIf
  fh = MaxI(1, h - oben - unten - IIfI(VsVoll, 0, #Fi_LeisteH)) : b = MaxI(1, b)
  If FiMitBild()
    If GadgetX(#G_VFilm) <> x Or GadgetY(#G_VFilm) <> y + oben Or GadgetWidth(#G_VFilm) <> b Or GadgetHeight(#G_VFilm) <> fh
      ResizeGadget(#G_VFilm, x, y + oben, b, fh) : FpPlatz(b, fh)
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        If StartDrawing(CanvasOutput(#G_VFilm)) : Box(0, 0, OutputWidth(), OutputHeight(), 0) : StopDrawing() : EndIf
      CompilerEndIf
    EndIf
  EndIf
  HideGadget(#G_VFilm, Bool(Not FiMitBild()))
  ResizeGadget(#G_VLeiste, x, y + h - unten - #Fi_LeisteH, b, #Fi_LeisteH) : HideGadget(#G_VLeiste, Bool(Not leiste))
  If leiste : FiGemalt = FiStandText() : FiLeisteZeichnen() : EndIf
EndProcedure

; --- Bedienung -------------------------------------------------------------------------------------------------------
Procedure FiUmschalten()                                      ; Start ↔ Pause
  If FpJetzt\Zustand = #Fp_Spielt : FpPause() : Else : FpSpielen() : EndIf
EndProcedure

Procedure FiSprung(sekunden.d)
  FpSpringen(FilmZiel(FpJetzt\Zeit, FpJetzt\Dauer, sekunden), #True) : FiLeisteZeichnen()
EndProcedure

Procedure FiLautSetzen(laut.i)
  Einst\FilmLaut = ClampI(laut, 0, 100) : FiStumm = #False
  FpLaut(FiLautJetzt()) : FiLeisteZeichnen()
EndProcedure

Procedure FiRad(schritt.d) : If FiAktiv() And Not DialogOffen : FiLautSetzen(Einst\FilmLaut + Int(Round(schritt * 5, #PB_Round_Nearest))) : EndIf : EndProcedure

Procedure.i FiBei(x.i)                                        ; Teil der Leiste unter der Maus, -1 = keiner
  Protected i
  For i = 0 To #Fi_Voll
    If FiB(i) And x >= FiX(i) - IIfI(Bool(i = #Fi_Balken Or i = #Fi_Laut), 6, 0) And x < FiX(i) + FiB(i) + IIfI(Bool(i = #Fi_Balken Or i = #Fi_Laut), 6, 0) : ProcedureReturn i : EndIf
  Next
  ProcedureReturn -1
EndProcedure

Procedure FiZiehen(x.i, fertig.i)
  If FiZieh = #Fi_Laut
    FiLautSetzen(Int(ClampD((x - FiX(#Fi_Laut)) / MaxD(1, FiB(#Fi_Laut)), 0, 1) * 100 + 0.5))
  ElseIf FiZieh = #Fi_Balken And FpJetzt\Dauer > 0
    FiZiehZeit = MinD(FilmStelle(x, FiX(#Fi_Balken), FiB(#Fi_Balken), FpJetzt\Dauer), FpJetzt\Dauer - 0.05)
    If fertig Or ElapsedMilliseconds() - FiSprungUm > 80 : FiSprungUm = ElapsedMilliseconds() : FpSpringen(FiZiehZeit, fertig) : EndIf      ; beim Ziehen nur ungefähr, das geht schneller
    FiLeisteZeichnen()
  EndIf
EndProcedure

Procedure FiLeisteMaus()                                      ; gebunden: beim Ziehen steht die Ereignisschleife
  Protected x = WindowMouseX(VsFenster()) - GadgetX(#G_VLeiste), i
  If FiZieh
    If WindowMouseX(VsFenster()) >= 0 : FiZiehen(x, #False) : MacJetztAnzeigen(VsFenster()) : EndIf
    ProcedureReturn
  EndIf
  i = FiBei(x)
  If i <> FiHover
    FiHover = i : FiLeisteZeichnen()
    If i >= 0 : GadgetToolTip(#G_VLeiste, StringField("10 Sekunden zurück|Start / Pause (Leertaste)|10 Sekunden vor||Stelle im Film||Ton an / aus|Lautstärke|Vollbild (F11, Doppelklick)", i + 1, "|")) : Else : GadgetToolTip(#G_VLeiste, "") : EndIf
  EndIf
EndProcedure

Procedure FiLeisteEreignis(typ.i)
  Protected x = GetGadgetAttribute(#G_VLeiste, #PB_Canvas_MouseX) / MaxD(1, VsS), i
  Select typ
    Case #PB_EventType_LeftButtonDown
      FiUnten = FiBei(x)
      If FiUnten = #Fi_Balken Or FiUnten = #Fi_Laut : FiZieh = FiUnten : FiZiehZeit = FpJetzt\Zeit : FiSprungUm = 0 : FiZiehen(x, #False) : EndIf
    Case #PB_EventType_LeftButtonUp
      i = FiUnten : FiUnten = -1
      If FiZieh
        FiZiehen(x, #True) : i = FiZieh : FiZieh = 0 : FiLeisteZeichnen()
        If i = #Fi_Laut : Speichern() : EndIf
        ProcedureReturn
      EndIf
      If i < 0 Or FiBei(x) <> i : ProcedureReturn : EndIf
      Select i
        Case #Fi_Zurueck : FiSprung(-#Film_Sprung)
        Case #Fi_Vor : FiSprung(#Film_Sprung)
        Case #Fi_Start : FiUmschalten()
        Case #Fi_Ton : FiStumm = Bool(Not FiStumm) : FpLaut(FiLautJetzt()) : FiLeisteZeichnen()
        Case #Fi_Voll : VsVollbild(Bool(Not VsVoll))
      EndSelect
    Case #PB_EventType_LostFocus : If FiZieh = 0 : FiUnten = -1 : EndIf
    Case #PB_EventType_MouseLeave : If FiHover >= 0 : FiHover = -1 : FiLeisteZeichnen() : EndIf
    Case #PB_EventType_MouseWheel : FiRad(GetGadgetAttribute(#G_VLeiste, #PB_Canvas_WheelDelta))
  EndSelect
EndProcedure

Procedure FiBildEreignis(typ.i)                               ; macOS: Klicks aufs Bild. Ein Doppelklick schaltet zweimal um, also gar nicht
  Select typ
    Case #PB_EventType_LeftButtonDown : FiUmschalten()
    Case #PB_EventType_LeftDoubleClick : VsVollbild(Bool(Not VsVoll))
  EndSelect
EndProcedure

; --- Takt (100 ms, von VsTakt) ---------------------------------------------------------------------------------------
Procedure FiUebergeben(warum.s)                               ; per Doppelklick geöffnet, aber NC kann es nicht: das Programm des Systems übernimmt
  Protected p.s = FiRueckfall
  FiRueckfall = "" : If Not FiWarOffen : VsSchliessen() : EndIf
  MeldungZeigen("„" + PfadName(p) + "“ " + warum + " – das Programm des Systems übernimmt.", 6000) : AktionTitel()
  StaProgramm(p)
EndProcedure

Procedure FiTakt()
  Protected z = FpJetzt\Zustand, bild = FpJetzt\HatBild
  If FiAktiv()
    FpTakt()
    If FpKlicks & 1 : FiUmschalten() : EndIf                  ; Linux: Klicks aufs Bild
    If FpRad : FiRad(FpRad) : EndIf
    z = Bool(z <> FpJetzt\Zustand Or bild <> FpJetzt\HatBild Or (FpJetzt\Zustand = #Fp_Laedt And ElapsedMilliseconds() - FiSeit > 15000 And ElapsedMilliseconds() - FiSeit < 15200))
    bild = Bool(FpDoppel > 0) : FpKlicks = 0 : FpDoppel = 0 : FpRad = 0
    If FpJetzt\Zustand >= #Fp_Steht And FpJetzt\Zustand <= #Fp_Ende : FiRueckfall = "" : EndIf
    If z And VsVoll And FpJetzt\Zustand >= #Fp_Steht And Not FiMitBild() : VsVollbild(#False)      ; Musik oder Fehler: gehört nicht ins Vollbild
    ElseIf z : VsZeichnen()
    ElseIf FiZieh = 0 And (Not VsVoll Or VsVollLeiste) And FiGemalt <> FiStandText() : FiGemalt = FiStandText() : FiLeisteZeichnen() : EndIf
    If bild : VsVollbild(Bool(Not VsVoll)) : EndIf
  EndIf
  If FiRueckfall <> "" And (FiRueckfall <> VsPfad Or (VsFertig And VsArt <> #Vor_Medien And VsArt <> #Vor_Modell And Not VsHtml)) : FiRueckfall = "" : EndIf      ; weitergeblättert oder gar kein Film
  If FiRueckfall <> "" And VsFertig And VsArt = #Vor_Medien And Not DialogOffen And (Not FiAktiv() Or (FiPfad = VsEcht And FpJetzt\Zustand = #Fp_Fehler))
    FiUebergeben("spielt NC nicht ab")
  EndIf
EndProcedure
