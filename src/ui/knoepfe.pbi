; knoepfe.pbi – selbst gezeichnete, flache Knöpfe im Farbschema (Claude, 22.12.2026)
; Selbst gezeichnet statt ButtonGadget: sieht auf jedem System gleich aus und folgt dem Farbschema.
; Jeder Knopf ist ein CanvasGadget ohne Tastaturfokus. Braucht thema.pbi und symbole.pbi.
;
;   KnopfNeu(g, symbol, text, tipp)      symbol #Sym_… oder #Sym_Keins (dann Text)
;   KnopfPlatz(g, x, y, b, h)            statt ResizeGadget: zeichnet nur, wenn sich die Größe geändert hat
;   KnopfEreignis(g, EventType())        → #True bei einem fertigen Klick; kümmert sich um Hover und Drücken
EnableExplicit

Structure Knopf
  Symbol.i
  Text.s
  Hover.i
  Unten.i
  Gesperrt.i
  Betont.i                   ; Symbol in Akzentfarbe (z. B. Aufträge laufen)
  Werkzeug.i                 ; Symbol vor dem Text, in der Farbe der Werkzeugleiste (Mike, 23.12.2026: „Knopf geht unter“)
  B.i
  H.i
EndStructure
Global NewMap Knoepfe.Knopf()
Global KnopfFenster.i                                       ; Fenster, in dem die Knöpfe liegen (Bildschirmkoordinaten sind unzuverlässig, siehe MacFensterY)

; Farben eines Zustands. Kontrast Symbol/Fläche prüft tests/dialog_probe.pb für alle Schemata.
; „Werkzeuge“: so viel Akzentfarbe untermischen, bis er sich in jedem Schema sichtbar abhebt und die Schrift trotzdem gut lesbar bleibt
Procedure KnopfFarben(*f.Farben, *k.Knopf, *flaeche.Integer, *rand.Integer, *inhalt.Integer)
  Protected i, ziel.d
  *flaeche\i = ThemaMischen(*f\Fenster, *f\Text, 0.11)
  *rand\i = ThemaMischen(*f\Fenster, *f\Text, 0.20)
  *inhalt\i = *f\Text
  If *k\Werkzeug
    ziel = 1.3 : If ThemaKontrast(*f\Fenster, $FFFFFF) > 4.5 : ziel = 1.8 : EndIf      ; auf dunklem Grund darf es mehr sein
    For i = 4 To 16
      *flaeche\i = ThemaMischen(*f\Fenster, *f\Akzent, i / 20.0) : If ThemaKontrast(*flaeche\i, *f\Fenster) >= ziel : Break : EndIf
    Next
    *rand\i = *f\Akzent
  EndIf
  If *k\Gesperrt
    *flaeche\i = ThemaMischen(*f\Fenster, *f\Text, 0.04)
    *rand\i = ThemaMischen(*f\Fenster, *f\Text, 0.09)
    *inhalt\i = ThemaMischen(*f\Fenster, *f\TextGedimmt, 0.45)
  ElseIf *k\Unten And *k\Hover
    *flaeche\i = *f\Cursor : *rand\i = *f\Cursor : *inhalt\i = *f\CursorText
  ElseIf *k\Hover
    *flaeche\i = IIfI(*k\Werkzeug, ThemaMischen(*flaeche\i, *f\Akzent, 0.15), ThemaMischen(*f\Fenster, *f\Text, 0.22))
    *rand\i = *f\Akzent
  EndIf
  If *k\Betont And Not *k\Gesperrt And Not *k\Unten : *inhalt\i = ThemaMischen(*f\Akzent, *f\Text, 0.35) : EndIf
EndProcedure

Procedure KnopfMalen(g.i)
  Protected *k.Knopf = FindMapElement(Knoepfe(), Str(g)), S.d, w, h, gr.d, flaeche, rand, inhalt, tb, dx.d
  If *k = 0 Or Not IsGadget(g) Or GadgetWidth(g) < 4 Or GadgetHeight(g) < 4 : ProcedureReturn : EndIf
  KnopfFarben(@Farbe, *k, @flaeche, @rand, @inhalt)
  If *k\Werkzeug And StartDrawing(CanvasOutput(g)) : DrawingFont(SchriftNormal\Id) : tb = TextWidth(*k\Text) : StopDrawing() : EndIf
  If StartVectorDrawing(CanvasVectorOutput(g, #PB_Unit_Pixel))
    w = VectorOutputWidth() : h = VectorOutputHeight()
    S = w / MaxD(1, GadgetWidth(g)) : If S < 1 : S = 1 : EndIf
    AddPathBox(0, 0, w, h) : VectorSourceColor(SymFarbe(Farbe\Fenster)) : FillPath()
    SymRundPfad(S / 2, S / 2, w - S, h - S, 6 * S)
    VectorSourceColor(SymFarbe(flaeche)) : FillPath(#PB_Path_Preserve)
    VectorSourceColor(SymFarbe(rand)) : StrokePath(S)
    If *k\Werkzeug
      gr = MinD(w, h) * 0.68 : dx = (gr + 7 * S) / 2
      SymbolMalen(#Sym_Werkzeug, (w - tb) / 2 - dx, (h - gr) / 2, gr, inhalt)
    ElseIf *k\Symbol
      gr = MinD(w, h) * 0.56
      SymbolMalen(*k\Symbol, (w - gr) / 2, (h - gr) / 2, gr, inhalt)
    EndIf
    StopVectorDrawing()
  EndIf
  If *k\Symbol = #Sym_Keins And StartDrawing(CanvasOutput(g))          ; Text mit derselben Schrift wie die Listen
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(SchriftNormal\Id)
    tb = TextWidth(*k\Text)
    DrawText((OutputWidth() - tb) / 2 + dx, (OutputHeight() - TextHeight("Ägy")) / 2, *k\Text, inhalt)
    StopDrawing()
  EndIf
  *k\B = GadgetWidth(g) : *k\H = GadgetHeight(g)
EndProcedure

Procedure KnopfNeu(g.i, symbol.i, text.s, tipp.s = "")
  CanvasGadget(g, 0, 0, 10, 10)
  AddMapElement(Knoepfe(), Str(g))
  Knoepfe()\Symbol = symbol : Knoepfe()\Text = text
  If tipp <> "" : GadgetToolTip(g, tipp) : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS                 ; Bildschirmleser (VoiceOver): Knopf mit Namen
    CocoaMessage(0, GadgetID(g), "setAccessibilityElement:", #YES)
    CocoaMessage(0, GadgetID(g), "setAccessibilityRole:$", @"AXButton")
    CocoaMessage(0, GadgetID(g), "setAccessibilityLabel:$", @text)
  CompilerEndIf
EndProcedure

Procedure KnopfPlatz(g.i, x.i, y.i, b.i, h.i)
  Protected *k.Knopf = FindMapElement(Knoepfe(), Str(g))
  ResizeGadget(g, x, y, b, h)
  If *k And (*k\B <> GadgetWidth(g) Or *k\H <> GadgetHeight(g)) : KnopfMalen(g) : EndIf
EndProcedure

Procedure KnopfSperren(g.i, an.i)
  Protected *k.Knopf = FindMapElement(Knoepfe(), Str(g))
  If *k And *k\Gesperrt <> Bool(an)
    *k\Gesperrt = Bool(an)
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
      CocoaMessage(0, GadgetID(g), "setAccessibilityEnabled:", Bool(Not an))
    CompilerEndIf
    KnopfMalen(g)
  EndIf
EndProcedure

Procedure KnopfBetonen(g.i, an.i)
  Protected *k.Knopf = FindMapElement(Knoepfe(), Str(g))
  If *k And *k\Betont <> Bool(an) : *k\Betont = Bool(an) : KnopfMalen(g) : EndIf
EndProcedure

Procedure KnopfSymbol(g.i, symbol.i)
  Protected *k.Knopf = FindMapElement(Knoepfe(), Str(g))
  If *k And *k\Symbol <> symbol : *k\Symbol = symbol : KnopfMalen(g) : EndIf
EndProcedure

Procedure KnoepfeMalen()                                    ; nach Themen- oder Schriftwechsel
  Protected NewList g.i()
  ForEach Knoepfe() : AddElement(g()) : g() = Val(MapKey(Knoepfe())) : Next
  ForEach g() : KnopfMalen(g()) : Next
EndProcedure

; Breite, die ein Textknopf in Punkten braucht
Procedure.i KnopfNatBreite(g.i)
  Protected *k.Knopf = FindMapElement(Knoepfe(), Str(g)), b = 60
  If *k And StartDrawing(CanvasOutput(g))
    DrawingFont(SchriftNormal\Id)
    b = Int(TextWidth(*k\Text) * GadgetWidth(g) / MaxD(1, OutputWidth())) + 26
    StopDrawing()
  EndIf
  ProcedureReturn b
EndProcedure

Procedure.i KnopfHoehe()                                    ; Höhe der Textknöpfe in Punkten, wächst mit der Schrift
  ProcedureReturn MaxI(26, SchriftPunkte + 14)
EndProcedure

; Hover einmal zurücknehmen (nach Menüs und Dialogen: das MouseLeave ging dort verloren)
Procedure KnopfRuhe(g.i)
  Protected *k.Knopf = FindMapElement(Knoepfe(), Str(g))
  If *k And (*k\Hover Or *k\Unten) : *k\Hover = #False : *k\Unten = #False : KnopfMalen(g) : EndIf
EndProcedure

Procedure.i KnopfEreignis(g.i, typ.i)
  Protected *k.Knopf = FindMapElement(Knoepfe(), Str(g)), klick = #False, drin, hover, unten, mx, my
  If *k = 0 : ProcedureReturn #False : EndIf
  hover = *k\Hover : unten = *k\Unten
  Select typ
    Case #PB_EventType_MouseEnter
      *k\Hover = #True
      If Not (GetGadgetAttribute(g, #PB_Canvas_Buttons) & #PB_Canvas_LeftButton) : *k\Unten = #False : EndIf      ; draußen losgelassen
    Case #PB_EventType_MouseLeave : *k\Hover = #False
    Case #PB_EventType_MouseMove, #PB_EventType_LeftButtonDown, #PB_EventType_LeftButtonUp
      ; liegt der Zeiger (auch beim Ziehen mit gedrückter Taste) noch auf dem Knopf?
      mx = WindowMouseX(KnopfFenster) - GadgetX(g, #PB_Gadget_WindowCoordinate) : my = WindowMouseY(KnopfFenster) - GadgetY(g, #PB_Gadget_WindowCoordinate)
      drin = Bool(mx >= 0 And my >= 0 And mx < GadgetWidth(g) And my < GadgetHeight(g))
      *k\Hover = drin
      If typ = #PB_EventType_LeftButtonDown
        *k\Hover = #True : *k\Unten = Bool(Not *k\Gesperrt)
      ElseIf typ = #PB_EventType_LeftButtonUp
        klick = Bool(*k\Unten And drin And Not *k\Gesperrt)
        *k\Unten = #False
      EndIf
  EndSelect
  If hover <> *k\Hover Or unten <> *k\Unten : KnopfMalen(g) : EndIf
  ProcedureReturn klick
EndProcedure
