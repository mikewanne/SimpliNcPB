; seitenleiste.pbi – Seitenleiste auf einem CanvasGadget: Laufwerke, Orte, Favoriten (Claude, 20.12.2026)
; Linksklick öffnet in der aktiven Seite (#LSA_Oeffnen), Rechtsklick meldet den getroffenen Eintrag (#LSA_Kontext).
; Filterfeld und Frei-Anzeige sind fertige Gadgets darunter (StringGadget/TextGadget) und gehören dem Hauptprogramm.
EnableExplicit

Enumeration LeisteAktion
  #LSA_Nichts
  #LSA_Oeffnen
  #LSA_Kontext
EndEnumeration

Global SchriftLeiste.Schrift              ; eigene Schrift der Seitenleiste (0 = wie Programm)

Structure Seitenleiste
  Gadget.i
  List Orte.Ort()
  Oben.i                    ; Rollversatz in Pixeln
  AktuellerPfad.s
  S.d
  MausEinheit.i
  ZeileH.i                  ; zuletzt gezeichnete Zeilenhöhe (Pixel)
  HoverIndex.i              ; -1 = keiner, sonst 0-basierter Index in Treffer*()
  KlickPfad.s
  KontextPfad.s
  KontextName.s
  KontextGruppe.i           ; -1 = freie Fläche, sonst #Gruppe_*
  ; Trefferliste der letzten Zeichnung (Pixel-y-Bereiche)
  List TrefferY.i()
  List TrefferPfad.s()
  List TrefferName.s()
  List TrefferGruppe.i()
  Inhaltshoehe.i
EndStructure

Procedure LeisteNeu(*b.Seitenleiste, gadget.i)
  *b\Gadget = gadget
  *b\S = 1
  *b\MausEinheit = -1
  *b\HoverIndex = -1
  *b\KontextGruppe = -1
EndProcedure

Procedure.s LeisteTextKurz(text.s, maxB.i)
  Protected unten.i, oben.i, mitte.i
  If maxB <= 0 : ProcedureReturn "" : EndIf
  If TextWidth(text) <= maxB : ProcedureReturn text : EndIf
  If TextWidth("…") > maxB : ProcedureReturn "" : EndIf
  unten = 1 : oben = Len(text) - 1
  While unten < oben
    mitte = (unten + oben + 1) / 2
    If TextWidth(Left(text, mitte) + "…") <= maxB : unten = mitte : Else : oben = mitte - 1 : EndIf
  Wend
  ProcedureReturn Left(text, unten) + "…"
EndProcedure

; Symbol eines Eintrags: Gruppe und Name (die festen Orte heißen immer gleich, siehe OrtStandard)
Procedure.i LeisteSymbol(gruppe.i, name.s, pfad.s)
  Select gruppe
    Case #Gruppe_Favoriten : ProcedureReturn #Sym_Stern
    Case #Gruppe_Laufwerke : ProcedureReturn #Sym_Laufwerk
  EndSelect
  Select name
    Case "Wurzelverzeichnis" : ProcedureReturn #Sym_Wurzel
    Case "Persönlicher Ordner" : ProcedureReturn #Sym_Haus
    Case "Dokumente" : ProcedureReturn #Sym_Dokument
    Case "Bilder" : ProcedureReturn #Sym_Bild
    Case "Musik" : ProcedureReturn #Sym_Musik
    Case "Videos" : ProcedureReturn #Sym_Film
    Case "Schreibtisch" : ProcedureReturn #Sym_Schreibtisch
    Case "Downloads" : ProcedureReturn #Sym_Laden
    Case "Sync (Syncthing)" : ProcedureReturn #Sym_Abgleich
  EndSelect
  ProcedureReturn #Sym_Wolke                                 ; alle übrigen Orte sind Cloud-Ordner
EndProcedure

Structure LeisteZeichen
  Nr.i
  Y.i
  Farbe.i
EndStructure

Procedure LeisteZeichnen(*b.Seitenleiste)
  Protected S.d, y, h, gruppe, g, titel.s, w, aktiv, idx, anzeige.s, ruhig, gr
  Protected NewList z.LeisteZeichen()
  If Not IsGadget(*b\Gadget) : ProcedureReturn : EndIf
  If Not StartDrawing(CanvasOutput(*b\Gadget)) : ProcedureReturn : EndIf
  w = OutputWidth()
  S = w / MaxD(1, GadgetWidth(*b\Gadget)) : If S < 1 : S = 1 : EndIf
  *b\S = S
  Box(0, 0, w, OutputHeight(), Farbe\Leiste)
  DrawingMode(#PB_2DDrawing_Transparent)
  DrawingFont(IIfI(Bool(SchriftLeiste\Id <> 0), SchriftLeiste\Id, SchriftNormal\Id))
  h = TextHeight("Ägy") + Int(10 * S)
  *b\ZeileH = h
  ClearList(*b\TrefferY()) : ClearList(*b\TrefferPfad()) : ClearList(*b\TrefferName()) : ClearList(*b\TrefferGruppe())
  y = Int(6 * S) - *b\Oben
  ruhig = ThemaMischen(Farbe\TextGedimmt, Farbe\Akzent, 0.55)
  idx = 0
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
        DrawingFont(IIfI(Bool(SchriftLeiste\Id <> 0), SchriftLeiste\Id, SchriftNormal\Id))
        DrawText(Int(12 * S), y + Int(6 * S), LeisteTextKurz(titel, w - Int(20 * S)), Farbe\Gruppe)
        y + h
        gruppe = #True
      EndIf
      aktiv = Bool(PfadNormal(*b\Orte()\Pfad) = PfadNormal(*b\AktuellerPfad))
      If aktiv
        RoundBox(Int(6 * S), y, w - Int(12 * S), h, Int(5 * S), Int(5 * S), Farbe\Auswahl)
      ElseIf idx = *b\HoverIndex
        RoundBox(Int(6 * S), y, w - Int(12 * S), h, Int(5 * S), Int(5 * S), Farbe\Hover)
      EndIf
      anzeige = LeisteTextKurz(*b\Orte()\Name, w - Int(46 * S))
      DrawText(Int(37 * S), y + (h - TextHeight("Ä")) / 2, anzeige, IIfI(aktiv, Farbe\CursorText, Farbe\Text))
      If y + h > 0 And y < OutputHeight()
        AddElement(z())
        z()\Nr = LeisteSymbol(g, *b\Orte()\Name, *b\Orte()\Pfad) : z()\Y = y : z()\Farbe = IIfI(aktiv, Farbe\CursorText, ruhig)
      EndIf
      AddElement(*b\TrefferY()) : *b\TrefferY() = y
      AddElement(*b\TrefferPfad()) : *b\TrefferPfad() = *b\Orte()\Pfad
      AddElement(*b\TrefferName()) : *b\TrefferName() = *b\Orte()\Name
      AddElement(*b\TrefferGruppe()) : *b\TrefferGruppe() = g
      idx + 1
      y + h
    Next
    If gruppe : y + Int(4 * S) : EndIf
  Next
  *b\Inhaltshoehe = y + *b\Oben
  StopDrawing()
  gr = Int(17 * S)
  If ListSize(z()) And StartVectorDrawing(CanvasVectorOutput(*b\Gadget, #PB_Unit_Pixel))
    ForEach z()
      SymbolMalen(z()\Nr, Int(13 * S), z()\Y + (h - gr) / 2, gr, z()\Farbe, 1.6, Bool(z()\Nr = #Sym_Stern))
    Next
    StopVectorDrawing()
  EndIf
EndProcedure

Procedure.i LeisteMausY(*b.Seitenleiste, fenster.i)
  Protected my = GetGadgetAttribute(*b\Gadget, #PB_Canvas_MouseY), S.d = *b\S
  If S > 1.2
    Protected py = WindowMouseY(fenster) - GadgetY(*b\Gadget, #PB_Gadget_WindowCoordinate)
    If *b\MausEinheit = -1 And py > 20
      If Abs(my - py * S) < Abs(my - py) : *b\MausEinheit = 1 : Else : *b\MausEinheit = 0 : EndIf
    EndIf
    If *b\MausEinheit <> 1 : my = Int(my * S) : EndIf
  EndIf
  ProcedureReturn my
EndProcedure

; Liefert den 0-basierten Index des getroffenen Eintrags oder -1.
Procedure.i LeisteTrefferBei(*b.Seitenleiste, my.i)
  Protected h = *b\ZeileH, idx = 0
  If h <= 0 : ProcedureReturn -1 : EndIf
  ForEach *b\TrefferY()
    If my >= *b\TrefferY() And my < *b\TrefferY() + h
      ProcedureReturn idx
    EndIf
    idx + 1
  Next
  ProcedureReturn -1
EndProcedure

; Ereignis des Canvas. Rückgabe: #LSA_*
Procedure.i LeisteEreignis(*b.Seitenleiste, fenster.i, typ.i)
  Protected my, idx, d, S.d = *b\S
  Select typ
    Case #PB_EventType_LeftClick
      my = LeisteMausY(*b, fenster)
      idx = LeisteTrefferBei(*b, my)
      If idx >= 0 And SelectElement(*b\TrefferPfad(), idx)
        *b\KlickPfad = *b\TrefferPfad()
        ProcedureReturn #LSA_Oeffnen
      EndIf
    Case #PB_EventType_RightButtonDown
      my = LeisteMausY(*b, fenster)
      idx = LeisteTrefferBei(*b, my)
      If idx >= 0 And SelectElement(*b\TrefferPfad(), idx) And SelectElement(*b\TrefferName(), idx) And SelectElement(*b\TrefferGruppe(), idx)
        *b\KontextPfad = *b\TrefferPfad()
        *b\KontextName = *b\TrefferName()
        *b\KontextGruppe = *b\TrefferGruppe()
      Else
        *b\KontextPfad = ""
        *b\KontextName = ""
        *b\KontextGruppe = -1
      EndIf
      ProcedureReturn #LSA_Kontext
    Case #PB_EventType_MouseMove
      my = LeisteMausY(*b, fenster)
      idx = LeisteTrefferBei(*b, my)
      SetGadgetAttribute(*b\Gadget, #PB_Canvas_Cursor, IIfI(Bool(idx >= 0), #PB_Cursor_Hand, #PB_Cursor_Default))
      If idx <> *b\HoverIndex
        *b\HoverIndex = idx
        LeisteZeichnen(*b)
      EndIf
    Case #PB_EventType_MouseLeave
      If *b\HoverIndex <> -1
        *b\HoverIndex = -1
        LeisteZeichnen(*b)
      EndIf
    Case #PB_EventType_MouseWheel
      d = GetGadgetAttribute(*b\Gadget, #PB_Canvas_WheelDelta)
      *b\Oben = ClampI(*b\Oben - d * Int(30 * S), 0, MaxI(0, *b\Inhaltshoehe - Int(GadgetHeight(*b\Gadget) * S)))
      LeisteZeichnen(*b)
  EndSelect
  ProcedureReturn #LSA_Nichts
EndProcedure
