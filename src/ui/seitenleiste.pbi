; seitenleiste.pbi – Seitenleiste auf einem CanvasGadget: Laufwerke, Orte, Favoriten (Claude, 20.12.2026)
; Ein Klick liefert den Pfad; das Hauptprogramm öffnet ihn in der aktiven Seite. Filterfeld und Frei-Anzeige sind
; fertige Gadgets darunter (StringGadget/TextGadget) und gehören dem Hauptprogramm.
EnableExplicit

Global SchriftLeiste.i              ; eigene Schrift der Seitenleiste (0 = wie Programm)

Structure Seitenleiste
  Gadget.i
  List Orte.Ort()
  Oben.i                    ; Rollversatz in Pixeln
  AktuellerPfad.s
  S.d
  MausEinheit.i
  ; Trefferliste der letzten Zeichnung (Pixel-y-Bereiche)
  List TrefferY.i()
  List TrefferPfad.s()
  Inhaltshoehe.i
EndStructure

Procedure LeisteNeu(*b.Seitenleiste, gadget.i)
  *b\Gadget = gadget
  *b\S = 1
  *b\MausEinheit = -1
EndProcedure

Procedure LeisteZeichnen(*b.Seitenleiste)
  Protected S.d, y, h, gruppe, g, titel.s, w, aktiv, zeichen.s
  If Not IsGadget(*b\Gadget) : ProcedureReturn : EndIf
  If Not StartDrawing(CanvasOutput(*b\Gadget)) : ProcedureReturn : EndIf
  w = OutputWidth()
  S = w / MaxD(1, GadgetWidth(*b\Gadget)) : If S < 1 : S = 1 : EndIf
  *b\S = S
  Box(0, 0, w, OutputHeight(), Farbe\Leiste)
  DrawingMode(#PB_2DDrawing_Transparent)
  DrawingFont(FontID(IIfI(Bool(SchriftLeiste <> 0), SchriftLeiste, SchriftNormal)))
  h = TextHeight("Ägy") + Int(10 * S)
  ClearList(*b\TrefferY()) : ClearList(*b\TrefferPfad())
  y = Int(6 * S) - *b\Oben
  For g = #Gruppe_Laufwerke To #Gruppe_Favoriten
    Select g
      Case #Gruppe_Laufwerke : titel = "Laufwerke"
      Case #Gruppe_Orte : titel = "Orte"
      Default : titel = "Favoriten"
    EndSelect
    gruppe = #False
    ForEach *b\Orte()
      If *b\Orte()\Gruppe <> g : Continue : EndIf
      If Not gruppe
        DrawingFont(FontID(IIfI(Bool(SchriftLeiste <> 0), SchriftLeiste, SchriftNormal)))
        DrawText(Int(12 * S), y + Int(6 * S), titel, Farbe\Gruppe)
        y + h
        gruppe = #True
      EndIf
      aktiv = Bool(PfadNormal(*b\Orte()\Pfad) = PfadNormal(*b\AktuellerPfad))
      If aktiv : RoundBox(Int(6 * S), y, w - Int(12 * S), h, Int(5 * S), Int(5 * S), Farbe\Auswahl) : EndIf
      zeichen = ""
      Select g
        Case #Gruppe_Laufwerke : zeichen = "⛁ "
        Case #Gruppe_Favoriten : zeichen = "★ "
      EndSelect
      DrawText(Int(14 * S), y + (h - TextHeight("Ä")) / 2, zeichen + *b\Orte()\Name, Farbe\Text)
      AddElement(*b\TrefferY()) : *b\TrefferY() = y
      AddElement(*b\TrefferPfad()) : *b\TrefferPfad() = *b\Orte()\Pfad
      y + h
    Next
    If gruppe : y + Int(4 * S) : EndIf
  Next
  *b\Inhaltshoehe = y + *b\Oben
  StopDrawing()
EndProcedure

; Ereignis des Canvas. Rückgabe: angeklickter Pfad oder "".
Procedure.s LeisteEreignis(*b.Seitenleiste, fenster.i, typ.i)
  Protected my, h, d, S.d = *b\S
  Select typ
    Case #PB_EventType_LeftClick
      my = GetGadgetAttribute(*b\Gadget, #PB_Canvas_MouseY)
      ; Punkte oder Pixel? (siehe ListeMaus) – hier genügt der Vergleich mit der Fensterposition
      If S > 1.2
        Protected py = WindowMouseY(fenster) - GadgetY(*b\Gadget, #PB_Gadget_WindowCoordinate)
        If *b\MausEinheit = -1 And py > 20
          If Abs(my - py * S) < Abs(my - py) : *b\MausEinheit = 1 : Else : *b\MausEinheit = 0 : EndIf
        EndIf
        If *b\MausEinheit <> 1 : my = Int(my * S) : EndIf
      EndIf
      StartDrawing(CanvasOutput(*b\Gadget))
      DrawingFont(FontID(IIfI(Bool(SchriftLeiste <> 0), SchriftLeiste, SchriftNormal)))
      h = TextHeight("Ägy") + Int(10 * S)
      StopDrawing()
      ResetList(*b\TrefferPfad())
      ForEach *b\TrefferY()
        NextElement(*b\TrefferPfad())
        If my >= *b\TrefferY() And my < *b\TrefferY() + h
          ProcedureReturn *b\TrefferPfad()
        EndIf
      Next
    Case #PB_EventType_MouseWheel
      d = GetGadgetAttribute(*b\Gadget, #PB_Canvas_WheelDelta)
      *b\Oben = ClampI(*b\Oben - d * Int(30 * S), 0, MaxI(0, *b\Inhaltshoehe - Int(GadgetHeight(*b\Gadget) * S)))
      LeisteZeichnen(*b)
  EndSelect
  ProcedureReturn ""
EndProcedure
