; ui/terminal.pbi – ein eingebautes Terminal, über den Dateifenstern oder im eigenen Fenster (Claude, 24.12.2026)
; Gedacht für Zwischendurch: eine KI im Ordner starten, ein Skript laufen lassen, etwas nachsehen. Genau eins, keine Reiter.
; Nur ✕, „exit“ und das Ende der App schließen es. Alles andere (Brief, Internetseite, Klick auf ein Laufwerk) versteckt es bloß,
; darin läuft es weiter. Fläche und Prozess: src/plattform/terminal.pbi, Entscheidungen: src/kern/terminalwahl.pbi.
EnableExplicit

#Fenster_Terminal = 7
#Te_Zeitgeber = 17

Enumeration TeKnopf
  #Te_Neu
  #Te_Fenster
  #Te_Zu
  #Te_Knoepfe
EndEnumeration

Global TeArt.i, TeVersteckt.i                                 ; 0 zu, 1 im Hauptfenster, 2 eigenes Fenster
Global Dim TeF.InFeld(#Te_Knoepfe), TeHover.i = -1, TeKopfH.i = 40, TeKurz.i
Global TeX.i, TeY.i, TeB.i, TeH.i
Global TeName.s, TeOrt.s, TeMeldung.s                         ; laufendes Programm, Ordner der Shell, Hinweis statt beidem
Global TeTaktMs.i, TeSchnellBis.q, TeSchauAb.q, TeStartZeit.q, TeZuEnde.i
Global TeProbeShell.s, TeAntwort.i                            ; Selbsttest: Shell-Attrappe und Antwort auf die Fragen

Procedure.i TeOffen() : ProcedureReturn Bool(TeArt <> 0) : EndProcedure
Procedure.i TeImHaupt() : ProcedureReturn Bool(TeArt = 1 And Not TeVersteckt) : EndProcedure
Procedure.i TeFenster() : ProcedureReturn IIfI(Bool(TeArt = 2), #Fenster_Terminal, #Fenster) : EndProcedure
Procedure TeKuerzel() : CompilerIf #PB_Compiler_OS = #PB_OS_MacOS : FKuerzel(Bool(Not TmHatFokus())) : CompilerEndIf : EndProcedure      ; Linux: siehe TmTasteRunter()
Procedure TeFokus() : If TeOffen() And Not TeVersteckt And Not DialogOffen : TmFokus() : TeKuerzel() : EndIf : EndProcedure
Procedure.s TeOrtKurz(p.s)                                    ; persönlicher Ordner als ~
  Protected heim.s = PfadNormal(GetHomeDirectory())
  If p = heim Or Left(p, Len(heim) + 1) = heim + "/" : ProcedureReturn "~" + Mid(p, Len(heim) + 1) : EndIf
  ProcedureReturn p
EndProcedure
Procedure.s TeStandText()                                     ; rechts neben „Terminal“ in der Werkzeugleiste
  If Not TeOffen() : ProcedureReturn "" : EndIf
  ProcedureReturn IIfS(Bool(TeName <> ""), TeName + " läuft", "offen")
EndProcedure
Procedure.i TeFrage(titel.s, text.s, k1.s, k2.s, k3.s = "")
  If Selbsttest : ProcedureReturn TeAntwort : EndIf
  ProcedureReturn DialogWahl(titel, text, k1, k2, k3)
EndProcedure

; --- Kopfzeile ---------------------------------------------------------------------------------------------------------------
Procedure.s TeKnopfText(i.i)
  Select i
    Case #Te_Neu : ProcedureReturn "Neu starten"
    Case #Te_Fenster : ProcedureReturn IIfS(Bool(TeArt = 2), "Einrasten", "Eigenes Fenster")
  EndSelect
  ProcedureReturn "✕"
EndProcedure
Procedure.s TeKnopfTipp(i.i)
  Select i
    Case #Te_Neu : ProcedureReturn "Neu starten im Ordner des aktiven Dateifensters"
    Case #Te_Fenster : ProcedureReturn IIfS(Bool(TeArt = 2), "Wieder über den Dateifenstern anzeigen", "In einem eigenen Fenster anzeigen")
    Case #Te_Zu : ProcedureReturn "Terminal schließen, zurück zu den Dateien"
  EndSelect
  ProcedureReturn ""
EndProcedure

Procedure TeKnoepfeLegen(b.i)
  Protected i, zu = b - 8, h = MaxI(26, SchriftPunkte + 13), S.d, Dim w.i(#Te_Knoepfe)
  If Not StartDrawing(CanvasOutput(#G_TeKopf)) : ProcedureReturn : EndIf
  S = MaxD(1, OutputWidth() / MaxD(1, GadgetWidth(#G_TeKopf))) : DrawingFont(SchriftNormal\Id)
  For i = 0 To #Te_Knoepfe - 1 : w(i) = Int(TextWidth(TeKnopfText(i)) / S) + IIfI(Bool(i = #Te_Zu), 18, 40) : Next
  StopDrawing()
  TeKurz = Bool(w(#Te_Neu) + w(#Te_Fenster) + w(#Te_Zu) + 200 > b)      ; der Ordner soll lesbar bleiben
  If TeKurz : w(#Te_Neu) = h + 6 : w(#Te_Fenster) = h + 6 : EndIf
  For i = #Te_Zu To #Te_Neu Step -1 : zu - w(i) : TeF(i)\X = zu : TeF(i)\Y = 7 : TeF(i)\B = w(i) : TeF(i)\H = h : zu - 6 : Next
  TeKopfH = h + 14
EndProcedure

Procedure TeKopfZeichnen()
  Protected i, S.d, th, x, t.s, bg, platz
  If Not TeOffen() Or Not IsGadget(#G_TeKopf) : ProcedureReturn : EndIf
  If Not StartDrawing(CanvasOutput(#G_TeKopf)) : ProcedureReturn : EndIf
  S = MaxD(1, OutputWidth() / MaxD(1, GadgetWidth(#G_TeKopf)))
  Box(0, 0, OutputWidth(), OutputHeight(), Farbe\Leiste) : Box(0, OutputHeight() - Int(S), OutputWidth(), Int(S), Farbe\Trenner)
  DrawingMode(#PB_2DDrawing_Transparent) : DrawingFont(SchriftNormal\Id) : th = TextHeight("Ä")
  For i = 0 To #Te_Knoepfe - 1
    bg = ThemaMischen(Farbe\Leiste, Farbe\Text, IIfD(Bool(i = TeHover), 0.24, 0.10))
    RoundBox(Int(TeF(i)\X * S), Int(TeF(i)\Y * S), Int(TeF(i)\B * S), Int(TeF(i)\H * S), Int(5 * S), Int(5 * S), bg)
    t = TeKnopfText(i) : If TeKurz And i <> #Te_Zu : Continue : EndIf
    DrawText(Int((TeF(i)\X + IIfI(Bool(i = #Te_Zu), 0, 10)) * S) + (Int(TeF(i)\B * S) - TextWidth(t)) / 2, Int(TeF(i)\Y * S) + (Int(TeF(i)\H * S) - th) / 2, t, Farbe\Text)
  Next
  platz = Int((TeF(#Te_Neu)\X - 10) * S) : x = Int(12 * S) : i = Int(TeF(0)\Y * S) + (Int(TeF(0)\H * S) - th) / 2
  If TeMeldung <> "" : DrawText(x, i, LeisteTextKurz(TeMeldung, platz - x), Farbe\Text)
  Else
    DrawingFont(SchriftFett\Id) : t = LeisteTextKurz(IIfS(Bool(TeName <> ""), TeName, "Terminal"), platz - x) : DrawText(x, i, t, Farbe\Text) : x + TextWidth(t)
    DrawingFont(SchriftNormal\Id) : If platz - x > 40 * S : DrawText(x, i, LeisteTextKurz("   " + TeOrt, platz - x), Farbe\TextGedimmt) : EndIf
  EndIf
  StopDrawing()
  If StartVectorDrawing(CanvasVectorOutput(#G_TeKopf, #PB_Unit_Pixel))
    For i = #Te_Neu To #Te_Fenster
      x = TeF(i)\X + IIfI(TeKurz, (TeF(i)\B - 16) / 2, 8)
      SymbolMalen(IIfI(Bool(i = #Te_Neu), #Sym_Abgleich, IIfI(Bool(TeArt = 2), #Sym_Einrasten, #Sym_EigenesFenster)), x * S, (TeF(i)\Y + (TeF(i)\H - 16) / 2.0) * S, 16 * S, Farbe\Text, 1.7)
    Next
    StopVectorDrawing()
  EndIf
EndProcedure

Procedure TePlatz(x.i, y.i, b.i, h.i)
  If Not TeOffen() : ProcedureReturn : EndIf
  TeX = x : TeY = y : TeB = b : TeH = h
  ResizeGadget(#G_TeKopf, x, y, b, TeKopfH) : TeKnoepfeLegen(b) : ResizeGadget(#G_TeKopf, x, y, b, TeKopfH)
  ResizeGadget(#G_TeFlaeche, x, y + TeKopfH, b, MaxI(20, h - TeKopfH)) : TmPlatz(b, MaxI(20, h - TeKopfH))
  TeKopfZeichnen()
EndProcedure

Procedure TeThema()                                           ; Farben oder Schrift der App haben sich geändert
  If Not TeOffen() : ProcedureReturn : EndIf
  MacGadgetFaerben(#G_TeKopf, Farbe\Leiste)
  If TeArt = 2 : SetWindowColor(#Fenster_Terminal, Farbe\Leiste) : MacFensterFaerben(#Fenster_Terminal, Farbe\Leiste) : EndIf
  TePlatz(TeX, TeY, TeB, TeH)
EndProcedure

; --- Öffnen, umhängen, verstecken, schließen -----------------------------------------------------------------------------------
Procedure TeFensterGroesse()
  If TeArt = 2 : TePlatz(0, 0, WindowWidth(#Fenster_Terminal), WindowHeight(#Fenster_Terminal)) : MacJetztAnzeigen(#Fenster_Terminal) : EndIf
EndProcedure
Procedure TeFensterMerken()
  If TeArt = 2 : Einst\TerminalX = WindowX(#Fenster_Terminal) : Einst\TerminalY = MacFensterY(#Fenster_Terminal) : Einst\TerminalB = WindowWidth(#Fenster_Terminal) : Einst\TerminalH = WindowHeight(#Fenster_Terminal) : EndIf
EndProcedure
Procedure.i TeFensterNeu()
  Protected x = Einst\TerminalX, y = Einst\TerminalY, b = Einst\TerminalB, h = Einst\TerminalH, sicht.AnoRahmen, hoch
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If b > 0 And Not MacPunktAufSchirm(x + b / 2, y + 12) : b = 0 : EndIf
  CompilerEndIf
  If b < 360 Or h < 200
    b = 860 : h = 560 : x = WindowX(#Fenster) + 60 : y = MacFensterY(#Fenster) + 60
    If MacSchirm(#Fenster, @sicht, @hoch) <> "" : b = MinI(b, sicht\B) : h = MinI(h, sicht\H) : x = MaxI(sicht\X, MinI(x, sicht\X + sicht\B - b)) : y = MaxI(sicht\Y, MinI(y, sicht\Y + sicht\H - h)) : EndIf
  EndIf
  If OpenWindow(#Fenster_Terminal, x, y, b, h, "Terminal", #PB_Window_SystemMenu | #PB_Window_SizeGadget | #PB_Window_MaximizeGadget) = 0 : ProcedureReturn #False : EndIf
  MacFensterSetzen(#Fenster_Terminal, x, y) : FensterInsBild(#Fenster_Terminal)
  WindowBounds(#Fenster_Terminal, 360, 200, #PB_Ignore, #PB_Ignore)
  BindEvent(#PB_Event_SizeWindow, @TeFensterGroesse(), #Fenster_Terminal) : TmFenster(#Fenster_Terminal)
  ProcedureReturn #True
EndProcedure
Procedure TeFensterZu()
  TeFensterMerken() : UnbindEvent(#PB_Event_SizeWindow, @TeFensterGroesse(), #Fenster_Terminal) : CloseWindow(#Fenster_Terminal)
EndProcedure

Procedure TeGadgetsNeu() : CanvasGadget(#G_TeKopf, 0, 0, 300, TeKopfH) : TmFlaecheNeu(#G_TeFlaeche) : TeHover = -1 : EndProcedure
Procedure TeGadgetsWeg() : TmFlaecheWeg(#G_TeFlaeche) : FreeGadget(#G_TeKopf) : EndProcedure
Procedure TeTaktgeber(ms.i)
  If ms = TeTaktMs : ProcedureReturn : EndIf
  If TeTaktMs : RemoveWindowTimer(#Fenster, #Te_Zeitgeber) : EndIf
  TeTaktMs = ms : If ms : AddWindowTimer(#Fenster, #Te_Zeitgeber, ms) : EndIf
EndProcedure
Procedure.i TeRaum()                                          ; Platz im Hauptfenster schaffen, #False = Brief soll offen bleiben
  If InImHaupt() : InSchliessen() : EndIf
  ProcedureReturn InHauptFrei()
EndProcedure
Procedure TeTitel() : If TeArt = 2 : SetWindowTitle(#Fenster_Terminal, IIfS(Bool(TeName <> ""), TeName, "Terminal") + IIfS(Bool(TeOrt <> ""), " – " + TeOrt, "")) : EndIf : EndProcedure
Procedure TeLegen()                                           ; an den Platz, Schrift neu messen (der andere Bildschirm kann anders auflösen)
  TmSchrift(Einst\TerminalSchrift)
  If TeArt = 2 : TeFensterGroesse() : Else : Anordnen() : EndIf
  TeThema() : TeTitel()
EndProcedure

Procedure TeVerstecken()
  If Not TeImHaupt() : ProcedureReturn : EndIf
  TeVersteckt = #True : HideGadget(#G_TeKopf, #True) : HideGadget(#G_TeFlaeche, #True) : FKuerzel(#True) : Anordnen() : WzZeichnen()
EndProcedure

Procedure.i TeZeigen()                                        ; #False = ging nicht
  If TeArt = 0
    If Einst\TerminalFenster And TeFensterNeu() : TeArt = 2 : TeGadgetsNeu()
    Else
      If Not TeRaum() : ProcedureReturn #False : EndIf
      Protected alt = UseGadgetList(WindowID(#Fenster)) : TeGadgetsNeu() : If alt : UseGadgetList(alt) : EndIf
      TeArt = 1
    EndIf
    TeVersteckt = #False : TeLegen()
  ElseIf TeVersteckt
    If Not TeRaum() : ProcedureReturn #False : EndIf
    TeVersteckt = #False : HideGadget(#G_TeKopf, #False) : HideGadget(#G_TeFlaeche, #False) : Anordnen()
  EndIf
  TeTaktgeber(30) : SetActiveWindow(TeFenster()) : TeFokus() : ProcedureReturn #True
EndProcedure

Procedure TeWeg()
  Protected art = TeArt, eigen = Bool(GetActiveWindow() = #Fenster_Terminal), sichtbar = TeImHaupt()
  If art = 0 : ProcedureReturn : EndIf
  TmWeg() : TeGadgetsWeg() : If art = 2 : TeFensterZu() : EndIf
  FKuerzel(#True) : TeArt = 0 : TeVersteckt = #False : TeName = "" : TeOrt = "" : TeMeldung = "" : TeZuEnde = #False : TeTaktgeber(0)
  If art = 1 : Anordnen() : EndIf
  WzZeichnen() : Speichern()
  If Not DialogOffen And (sichtbar Or eigen) : SetActiveWindow(#Fenster) : FokusListe() : EndIf
EndProcedure

Procedure TeSchliessen()                                      ; ✕ oder Fenster zu
  Protected name.s = TmLaeuft(), wahl
  If Not TeOffen() : ProcedureReturn : EndIf
  If name <> ""
    wahl = TeFrage("Terminal schließen", "Im Terminal läuft noch „" + name + "“." + #LF$ + "Beim Schließen wird es beendet.", "Abbrechen", "Beenden", IIfS(Bool(TeArt = 1), "Im Hintergrund lassen", ""))
    If wahl = 3 : TeVerstecken() : FokusListe() : EndIf
    If wahl <> 2 : If wahl <> 3 : TeFokus() : EndIf : ProcedureReturn : EndIf
  EndIf
  TeWeg()
EndProcedure
Procedure TeEnde() : TeFensterMerken() : TmWeg() : EndProcedure      ; Ende der App
Procedure.i TeDarfEnden()
  Protected name.s = TmLaeuft() : If name = "" : ProcedureReturn #True : EndIf
  ProcedureReturn Bool(TeFrage("SimpliNC PB beenden", "Im Terminal läuft noch „" + name + "“." + #LF$ + "Es wird mit beendet.", "Abbrechen", "Beenden") = 2)
EndProcedure

Procedure.s TeStartEingabe(ordner.s)                          ; womit ein neues Terminal beginnt, "" = nur die Shell
  Protected p = Einst\TerminalStart, nr, exe.s
  If p <> #Tw_Shell : p = TwStart(p, Bool(AgentPfad("codex") <> ""), Bool(AgentPfad("claude") <> "")) : EndIf
  If p = #Tw_Shell : ProcedureReturn "" : EndIf
  nr = KiNummer(IIfS(Bool(p = #Tw_Codex), "codex", "claude")) : exe = AgentPfad(KiSchluessel(nr))
  ProcedureReturn TwBefehl(KiZeile(nr, exe, ordner, KiArgumente(nr)))
EndProcedure

Procedure TeStarten(ordner.s, eingabe.s)
  Protected shell.s = TwShell(GetEnvironmentVariable("SHELL"), "", IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "/bin/zsh", "/bin/bash")), fehler.s
  If TeProbeShell <> "" : shell = TeProbeShell : EndIf
  If FileSize(ordner) <> -2 : ordner = GetHomeDirectory() : EndIf
  fehler = TmStarten(ordner, shell, eingabe)
  TeMeldung = StringField(fehler, 1, #LF$) : TeZuEnde = #False : TeStartZeit = ElapsedMilliseconds() : TeSchauAb = 0 : TeName = "" : TeOrt = TeOrtKurz(ordner)
  TeKopfZeichnen() : WzZeichnen() : TeFokus()
EndProcedure
Procedure.s TeHier() : ProcedureReturn ArcEchterOrdner(Seite(Aktiv)\Pfad) : EndProcedure

; befehl "" = Knopf „Terminal“: zeigen, wie es ist, oder neu im aktuellen Ordner. #False = hier nicht möglich, bitte außerhalb öffnen
Procedure.i TeOeffnen(befehl.s, ordner.s)
  Protected name.s, eingabe.s, schritt
  If Not TmBereit() : If befehl = "" : MeldungZeigen(TmGrund, 9000) : EndIf : ProcedureReturn #False : EndIf
  If befehl <> "" : eingabe = TwBefehl(befehl) : If eingabe = "" : ProcedureReturn #False : EndIf : EndIf
  name = TmLaeuft() : schritt = TwSchritt(TmLebt(), Bool(name <> ""), befehl)
  If schritt = #Tw_Fragen
    Select TeFrage("Im Terminal läuft noch etwas", "Dort läuft gerade „" + name + "“. SimpliNC hat nur ein Terminal." + #LF$ + #LF$ + "„Außerhalb öffnen“ nimmt das Terminal des Systems, dann läuft beides.", "Außerhalb öffnen", "„" + name + "“ beenden", "Abbrechen")
      Case 1 : ProcedureReturn #False
      Case 2
      Default : ProcedureReturn #True
    EndSelect
  EndIf
  If Not TeZeigen() : ProcedureReturn #True : EndIf
  If schritt <> #Tw_Zeigen : TeStarten(ordner, IIfS(Bool(befehl <> ""), eingabe, TeStartEingabe(ordner))) : EndIf
  WzZeichnen() : ProcedureReturn #True
EndProcedure

Procedure TeNeu()
  Protected name.s = TmLaeuft(), hier.s = TeHier()
  If name <> "" And TeFrage("Terminal neu starten", "Im Terminal läuft noch „" + name + "“. Es wird beendet.", "Abbrechen", "Neu starten") <> 2 : TeFokus() : ProcedureReturn : EndIf
  TeStarten(hier, TeStartEingabe(hier))
EndProcedure

Procedure TeFensterWechseln()
  If TeArt = 1
    If Not TeFensterNeu() : ProcedureReturn : EndIf
    TeGadgetsWeg() : UseGadgetList(WindowID(#Fenster_Terminal)) : TeGadgetsNeu() : TeArt = 2 : TeVersteckt = #False : UseGadgetList(WindowID(#Fenster)) : Anordnen()
  Else
    If Not TeRaum() : ProcedureReturn : EndIf
    TeGadgetsWeg() : TeFensterZu() : UseGadgetList(WindowID(#Fenster)) : TeGadgetsNeu() : TeArt = 1 : TeVersteckt = #False
  EndIf
  Einst\TerminalFenster = Bool(TeArt = 2) : Speichern()
  TeLegen() : SetActiveWindow(TeFenster()) : TeFokus()
EndProcedure

; --- Bedienung ---------------------------------------------------------------------------------------------------------------
Procedure TeEinfuegen()
  Protected t.s = TmAblage()
  If t = "" Or Not TmLebt() : ProcedureReturn : EndIf
  If TwEinfuegenFragen(t, TmKlammer())
    If TeFrage("Mehrere Zeilen einfügen", "Das Terminal führt jede Zeile sofort aus:" + #LF$ + #LF$ + Left(t, 600), "Abbrechen", "Einfügen") <> 2 : TeFokus() : ProcedureReturn : EndIf
  EndIf
  TmEinfuegen(t) : TeFokus()
EndProcedure
Procedure TeSchriftSetzen(punkte.i)
  Einst\TerminalSchrift = ClampI(punkte, 9, 32) : TmSchrift(Einst\TerminalSchrift) : TeThema() : Speichern()
EndProcedure

Procedure TeKontextMenue()
  If IsMenu(#M_Werkzeuge) : FreeMenu(#M_Werkzeuge) : EndIf
  CreatePopupMenu(#M_Werkzeuge)
  MenuItem(#MP_TeKopieren, "Kopieren") : DisableMenuItem(#M_Werkzeuge, #MP_TeKopieren, Bool(Not TmHatWahl()))
  MenuItem(#MP_TeEinfuegen, "Einfügen") : DisableMenuItem(#M_Werkzeuge, #MP_TeEinfuegen, Bool(TmAblage() = ""))
  MenuBar() : MenuItem(#MP_TeGroesser, "Schrift größer") : MenuItem(#MP_TeKleiner, "Schrift kleiner")
  MenuBar() : MenuItem(#MP_TeNeu, "Neu starten")
  DisplayPopupMenu(#M_Werkzeuge, WindowID(TeFenster()))
EndProcedure

Procedure TeMenue(m.i)
  If m = #MP_TeOeffnen : TeOeffnen("", TeHier()) : ProcedureReturn : EndIf
  If Not TeOffen() : ProcedureReturn : EndIf
  Select m
    Case #MP_TeKopieren : TmKopieren() : TeFokus()
    Case #MP_TeEinfuegen : TeEinfuegen()
    Case #MP_TeGroesser : TeSchriftSetzen(TmPunkte + 1)
    Case #MP_TeKleiner : TeSchriftSetzen(TmPunkte - 1)
    Case #MP_TeNeu : TeNeu()
  EndSelect
EndProcedure

Procedure TeKnopfDruecken(i.i)
  Select i
    Case #Te_Neu : TeNeu()
    Case #Te_Fenster : TeFensterWechseln()
    Case #Te_Zu : TeSchliessen()
  EndSelect
EndProcedure

Procedure TeEreignis(g.i, typ.i)
  Protected i = -1, k, x, y
  If Not TeOffen() Or Not IsGadget(g) : ProcedureReturn : EndIf
  x = WindowMouseX(TeFenster()) - GadgetX(g, #PB_Gadget_WindowCoordinate) : y = WindowMouseY(TeFenster()) - GadgetY(g, #PB_Gadget_WindowCoordinate)
  If typ = #PB_EventType_Focus Or typ = #PB_EventType_LostFocus : TeKuerzel() : EndIf
  If g = #G_TeFlaeche : If TmMaus(typ, x, y) : TeKontextMenue() : EndIf : ProcedureReturn : EndIf
  Select typ
    Case #PB_EventType_MouseMove, #PB_EventType_LeftButtonDown, #PB_EventType_LeftButtonUp, #PB_EventType_MouseLeave
      If typ <> #PB_EventType_MouseLeave
        For k = 0 To #Te_Knoepfe - 1 : If x >= TeF(k)\X And y >= TeF(k)\Y And x < TeF(k)\X + TeF(k)\B And y < TeF(k)\Y + TeF(k)\H : i = k : Break : EndIf : Next
      EndIf
      If i <> TeHover
        TeHover = i : TeKopfZeichnen() : GadgetToolTip(g, TeKnopfTipp(i)) : SetGadgetAttribute(g, #PB_Canvas_Cursor, IIfI(Bool(i >= 0), #PB_Cursor_Hand, #PB_Cursor_Default))
      EndIf
      If typ = #PB_EventType_LeftButtonUp : If i >= 0 : TeKnopfDruecken(i) : Else : TeFokus() : EndIf : EndIf
  EndSelect
EndProcedure

; Zeitgeber, nur solange ein Terminal offen ist. Liest die Ausgabe und erledigt, was die Tasten sich gewünscht haben.
Procedure TeTakt()
  Protected was, jetzt.q = ElapsedMilliseconds(), wunsch, t.s, o.s, ms = 100
  If Not TeOffen() : TeTaktgeber(0) : ProcedureReturn : EndIf
  TeKuerzel() : was = TmTakt() : If was & #Tm_Zuende : TeZuEnde = #True : EndIf
  wunsch = TmWunsch : TmWunsch = #Tm_Nichts
  If DialogOffen : ProcedureReturn : EndIf
  If TeZuEnde
    TeZuEnde = #False
    If jetzt - TeStartZeit > 2000 : TeWeg() : ProcedureReturn : EndIf      ; „exit“ schließt; endet sie sofort, soll man sehen, warum
    TmBeenden() : TeMeldung = "Die Shell ist gleich wieder zu Ende gegangen. Return startet sie neu." : TeKopfZeichnen()
  EndIf
  Select wunsch
    Case #Tm_Einfuegen : TeEinfuegen()
    Case #Tm_Groesser : TeSchriftSetzen(TmPunkte + 1)
    Case #Tm_Kleiner : TeSchriftSetzen(TmPunkte - 1)
    Case #Tm_Normal : TeSchriftSetzen(14)
    Case #Tm_Neustart : TeNeu()
    Case #Tm_Menue : TeKontextMenue()
  EndSelect
  If Not TeOffen() : ProcedureReturn : EndIf
  If jetzt >= TeSchauAb And TmLebt()                          ; Name und Ordner in der Kopfzeile
    TeSchauAb = jetzt + 400 : t = TmLaeuft() : o = TeOrtKurz(TmOrdner())
    If t <> TeName Or o <> TeOrt
      wunsch = Bool(t <> TeName) : TeName = t : TeOrt = o : TeKopfZeichnen() : If wunsch : WzZeichnen() : EndIf
      TeTitel()
    EndIf
  EndIf
  If was & #Tm_Neu : TeSchnellBis = jetzt + 400 : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If TeVersteckt : ms = 250 : ElseIf jetzt < TeSchnellBis : ms = 15 : ElseIf TmHatFokus() : ms = 30 : EndIf
  CompilerEndIf
  TeTaktgeber(ms)
EndProcedure
