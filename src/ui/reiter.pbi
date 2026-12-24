; reiter.pbi – selbst gezeichnete Reiterleiste in mehreren Reihen (Claude, 23.12.2026)
; Der Systemreiter kann nur eine Reihe: Ab neun Reitern kürzte macOS die Namen („Ausseh…“, Mike 23.12.2026), Linux versteckte die
; letzten hinter Pfeilen. Hier bekommt jeder Name ein gleich breites Feld. Die Seiten selbst bleiben ein PanelGadget ohne eigene Leiste.
; Braucht thema.pbi und symbole.pbi.
;
;   RlNeu(g, x, y, b, "Eins|Zwei|Drei", spalten)     legt die Leiste an, Rückgabe: ihre Höhe
;   RlEreignis(g, fenster)                           → neu gewählter Reiter oder -1; kümmert sich um Hover und Pfeiltasten
;   RlSetzen(nr)                                     Reiter von außen wählen
EnableExplicit

#Rl_Zeile = 30                 ; Höhe eines Feldes
#Rl_Luft = 4                   ; Rand der Leiste und Abstand der Felder

Structure ReiterLeiste
  Gadget.i
  Namen.s
  Anzahl.i
  Spalten.i
  Wahl.i
  Hover.i                      ; Feld unter der Maus oder -1
  Tasten.i                     ; mit der Tastatur bedient: Rahmen um das gewählte Feld
  Schrift.Schrift
  SchriftFett.Schrift
EndStructure
Structure ReiterFarben
  Flaeche.i
  Rand.i
  Feld.i
  Hover.i
  Text.i
  Wahl.i
  WahlText.i
EndStructure
Structure ReiterRgba           ; GdkRGBA
  r.d : g.d : b.d : a.d
EndStructure
Global Rl.ReiterLeiste

CompilerIf #PB_Compiler_OS = #PB_OS_Linux
  ImportC "-lgtk-3"
    RlGtkStil.i(*teil) As "gtk_widget_get_style_context"
    RlGtkFarbe.l(*stil, name.p-utf8, *farbe) As "gtk_style_context_lookup_color"
  EndImport
CompilerEndIf

; Kontrast der Schrift prüft tests/dialog_probe.pb für alle Schemata
Procedure RlFarben(*f.Farben, *r.ReiterFarben)
  *r\Flaeche = ThemaMischen(*f\Fenster, *f\Text, 0.05)
  *r\Rand = ThemaMischen(*f\Fenster, *f\Text, 0.35)
  *r\Feld = ThemaMischen(*f\Fenster, *f\Text, 0.14)
  *r\Hover = ThemaMischen(*f\Fenster, *f\Text, 0.25)
  *r\Text = *f\Text
  *r\Wahl = *f\Cursor
  *r\WahlText = *f\CursorText
EndProcedure

; Lage eines Feldes in Punkten
Procedure RlFeld(nr.i, *f.AnoRahmen)
  *f\B = (GadgetWidth(Rl\Gadget) - 2 * #Rl_Luft - (Rl\Spalten - 1) * #Rl_Luft) / Rl\Spalten
  *f\H = #Rl_Zeile
  *f\X = #Rl_Luft + (nr % Rl\Spalten) * (*f\B + #Rl_Luft)
  *f\Y = #Rl_Luft + (nr / Rl\Spalten) * (*f\H + #Rl_Luft)
EndProcedure

Procedure.i RlTreffer(x.i, y.i)                               ; Feld unter einem Punkt oder -1
  Protected i, f.AnoRahmen
  For i = 0 To Rl\Anzahl - 1
    RlFeld(i, @f) : If x >= f\X And y >= f\Y And x < f\X + f\B And y < f\Y + f\H : ProcedureReturn i : EndIf
  Next
  ProcedureReturn -1
EndProcedure

Procedure RlMalen()
  Protected S.d, i, w, h, t.s, c.ReiterFarben, f.AnoRahmen, grund
  If Not IsGadget(Rl\Gadget) : ProcedureReturn : EndIf
  RlFarben(@Farbe, @c)
  grund = c\Flaeche                                           ; auf dem Mac schneidet die Ebene die Ecken rund aus
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    Protected g.ReiterRgba
    grund = Farbe\Fenster
    If RlGtkFarbe(RlGtkStil(GadgetID(Rl\Gadget)), "theme_bg_color", @g) : grund = RGB(Int(g\r * 255), Int(g\g * 255), Int(g\b * 255)) : EndIf
  CompilerEndIf
  If StartVectorDrawing(CanvasVectorOutput(Rl\Gadget, #PB_Unit_Pixel))
    w = VectorOutputWidth() : h = VectorOutputHeight()
    S = MaxD(1, w / MaxD(1, GadgetWidth(Rl\Gadget)))
    AddPathBox(0, 0, w, h) : VectorSourceColor(SymFarbe(grund)) : FillPath()
    SymRundPfad(S / 2, S / 2, w - S, h - S, 9 * S)
    VectorSourceColor(SymFarbe(c\Flaeche)) : FillPath(#PB_Path_Preserve)
    VectorSourceColor(SymFarbe(c\Rand)) : StrokePath(S)
    For i = 0 To Rl\Anzahl - 1
      RlFeld(i, @f)
      SymRundPfad((f\X + 0.5) * S, (f\Y + 0.5) * S, (f\B - 1) * S, (f\H - 1) * S, 6 * S)
      If i = Rl\Wahl : VectorSourceColor(SymFarbe(c\Wahl)) : ElseIf i = Rl\Hover : VectorSourceColor(SymFarbe(c\Hover)) : Else : VectorSourceColor(SymFarbe(c\Feld)) : EndIf
      FillPath(#PB_Path_Preserve) : VectorSourceColor(SymFarbe(IIfI(Bool(i = Rl\Wahl), c\Wahl, c\Rand))) : StrokePath(S)
      If i = Rl\Wahl And Rl\Tasten
        SymRundPfad((f\X + 2) * S, (f\Y + 2) * S, (f\B - 4) * S, (f\H - 4) * S, 4 * S) : VectorSourceColor(SymFarbe(c\WahlText)) : StrokePath(1.5 * S)
      EndIf
    Next
    StopVectorDrawing()
  EndIf
  If StartDrawing(CanvasOutput(Rl\Gadget))
    DrawingMode(#PB_2DDrawing_Transparent)
    For i = 0 To Rl\Anzahl - 1
      RlFeld(i, @f) : t = StringField(Rl\Namen, i + 1, "|")
      DrawingFont(IIfI(Bool(i = Rl\Wahl), Rl\SchriftFett\Id, Rl\Schrift\Id))
      DrawText((f\X + f\B / 2) * S - TextWidth(t) / 2, (f\Y + f\H / 2) * S - TextHeight("Ägy") / 2, t, IIfI(Bool(i = Rl\Wahl), c\WahlText, c\Text))
    Next
    StopDrawing()
  EndIf
EndProcedure

; Breitester Name im Verhältnis zu seinem Feld (Prüfung: höchstens 1, sonst wäre er abgeschnitten)
Procedure.d RlFuellung()
  Protected i, m.d, f.AnoRahmen
  RlFeld(0, @f)
  If StartDrawing(CanvasOutput(Rl\Gadget))
    DrawingFont(Rl\SchriftFett\Id)
    For i = 1 To Rl\Anzahl : m = MaxD(m, TextWidth(StringField(Rl\Namen, i, "|")) / (f\B * OutputWidth() / GadgetWidth(Rl\Gadget))) : Next
    StopDrawing()
  EndIf
  ProcedureReturn m
EndProcedure

Procedure RlSetzen(nr.i)
  If nr < 0 Or nr >= Rl\Anzahl : ProcedureReturn : EndIf
  Rl\Wahl = nr
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS                   ; Bildschirmleser (VoiceOver)
    Protected t.s = "Reiter " + StringField(Rl\Namen, nr + 1, "|") + ", " + Str(nr + 1) + " von " + Str(Rl\Anzahl)
    CocoaMessage(0, GadgetID(Rl\Gadget), "setAccessibilityLabel:$", @t)
  CompilerEndIf
  RlMalen()
EndProcedure

Procedure.i RlNeu(g.i, x.i, y.i, b.i, namen.s, spalten.i)
  Protected zeilen, hoehe, punkte = 14
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux : punkte = 11 : CompilerEndIf
  Rl\Gadget = g : Rl\Namen = namen : Rl\Spalten = spalten : Rl\Anzahl = CountString(namen, "|") + 1
  Rl\Wahl = 0 : Rl\Hover = -1 : Rl\Tasten = #False
  zeilen = (Rl\Anzahl + spalten - 1) / spalten : hoehe = 2 * #Rl_Luft + zeilen * #Rl_Zeile + (zeilen - 1) * #Rl_Luft
  If Rl\Schrift\Id = 0 : SchriftLaden(@Rl\Schrift, "", punkte) : SchriftLaden(@Rl\SchriftFett, "", punkte, #True) : EndIf
  CanvasGadget(g, x, y, b, hoehe, #PB_Canvas_Keyboard)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected radius.CGFloat = 9, ebene
    CocoaMessage(0, GadgetID(g), "setWantsLayer:", #YES)
    ebene = CocoaMessage(0, GadgetID(g), "layer")
    If ebene : CocoaMessage(0, ebene, "setCornerRadius:@", @radius) : CocoaMessage(0, ebene, "setMasksToBounds:", #YES) : EndIf
    CocoaMessage(0, GadgetID(g), "setAccessibilityElement:", #YES)
    CocoaMessage(0, GadgetID(g), "setAccessibilityRole:$", @"AXTabGroup")
  CompilerEndIf
  RlSetzen(0)
  ProcedureReturn hoehe
EndProcedure

Procedure.i RlEreignis(g.i, fenster.i)
  Protected neu = -1, hover = Rl\Hover, tasten = Rl\Tasten, n
  Select EventType()
    Case #PB_EventType_MouseMove, #PB_EventType_LeftButtonDown
      n = RlTreffer(WindowMouseX(fenster) - GadgetX(g, #PB_Gadget_WindowCoordinate), WindowMouseY(fenster) - GadgetY(g, #PB_Gadget_WindowCoordinate))    ; Punkte
      Rl\Hover = n
      If EventType() = #PB_EventType_LeftButtonDown : Rl\Tasten = #False : If n >= 0 And n <> Rl\Wahl : neu = n : EndIf : EndIf
    Case #PB_EventType_MouseLeave : Rl\Hover = -1
    Case #PB_EventType_LostFocus : Rl\Tasten = #False
    Case #PB_EventType_KeyDown
      Rl\Tasten = #True : n = Rl\Wahl
      Select GetGadgetAttribute(g, #PB_Canvas_Key)
        Case #PB_Shortcut_Right : n + 1
        Case #PB_Shortcut_Left : n - 1
        Case #PB_Shortcut_Down : n + Rl\Spalten
        Case #PB_Shortcut_Up : n - Rl\Spalten
        Case #PB_Shortcut_Home : n = 0
        Case #PB_Shortcut_End : n = Rl\Anzahl - 1
      EndSelect
      If n >= 0 And n < Rl\Anzahl And n <> Rl\Wahl : neu = n : EndIf
  EndSelect
  If neu < 0 And (hover <> Rl\Hover Or tasten <> Rl\Tasten) : RlMalen() : EndIf
  ProcedureReturn neu
EndProcedure
