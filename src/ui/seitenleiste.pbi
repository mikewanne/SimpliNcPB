; seitenleiste.pbi – Seitenleiste auf einem CanvasGadget: Laufwerke, Orte, Favoriten (Claude, 20.12.2026)
; Linksklick öffnet in der aktiven Seite (#LSA_Oeffnen) oder klappt eine Gruppe (#LSA_Klappen), Rechtsklick meldet den getroffenen Eintrag (#LSA_Kontext),
; ein Klick auf das Auswurf-Symbol rechts neben einem Laufwerk #LSA_Auswerfen.
; Filterfeld und Frei-Anzeige sind fertige Gadgets darunter (StringGadget/TextGadget) und gehören dem Hauptprogramm.
EnableExplicit

Enumeration LeisteAktion
  #LSA_Nichts
  #LSA_Oeffnen
  #LSA_Kontext
  #LSA_Klappen
  #LSA_Ziehen
  #LSA_Auswerfen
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
  List TrefferRaus.i()      ; Laufwerk mit Auswurf-Symbol
  HoverRaus.i               ; Maus steht auf dem Auswurf-Symbol
  Inhaltshoehe.i
  List KopfY.i()            ; Gruppenköpfe der letzten Zeichnung
  List KopfGruppe.i()
  Zu.i                      ; eingeklappte Gruppen (Bit = #Gruppe_*)
  OrteWeg.i                 ; so viele Orte sind ausgeblendet (dann bleibt der Kopf „Orte“ immer stehen)
  KontextKopf.i             ; Rechtsklick traf einen Gruppenkopf
  KlickGruppe.i
  Grenze.i                  ; ab hier (Pixel) wird nichts mehr gezeigt, weil die Zeile nicht ganz hineinpasst; -1 = alles zu sehen
  List Kanten.i()           ; Unterkanten (Punkte ab Inhaltsanfang), an denen unten keine Zeile angeschnitten ist
  HoverKopf.i               ; -1 = keiner, sonst #Gruppe_*
  ZiehPfad.s                ; "" = es wird nichts gezogen
  ZiehGruppe.i
  ZiehVor.i                 ; Einfügestelle: vor diesem Treffer (0-basiert); -1 = ungültig
  DruckY.i                  ; hier wurde die Maustaste gedrückt, -1 = nicht gedrückt
  ZiehEnde.q                ; Zeitpunkt des letzten Loslassens (der folgende Klick gilt nicht)
EndStructure

Procedure LeisteNeu(*b.Seitenleiste, gadget.i)
  *b\Gadget = gadget
  *b\S = 1
  *b\MausEinheit = -1
  *b\HoverIndex = -1
  *b\KontextGruppe = -1
  *b\HoverKopf = -1
  *b\ZiehVor = -1
  *b\DruckY = -1
EndProcedure

; Breiteste sichtbare Zeile in Punkten (für die automatische Breite); 0 = nicht messbar
Procedure.i LeisteWunschBreite(*b.Seitenleiste)
  Protected S.d, m, t
  If Not IsGadget(*b\Gadget) : ProcedureReturn 0 : EndIf
  If Not StartDrawing(CanvasOutput(*b\Gadget)) : ProcedureReturn 0 : EndIf
  S = OutputWidth() / MaxD(1, GadgetWidth(*b\Gadget)) : If S < 1 : S = 1 : EndIf
  DrawingFont(IIfI(Bool(SchriftLeiste\Id <> 0), SchriftLeiste\Id, SchriftNormal\Id))
  m = TextWidth("Laufwerke") + Int(48 * S)
  ForEach *b\Orte()
    If *b\Zu & (1 << *b\Orte()\Gruppe) : Continue : EndIf
    t = TextWidth(*b\Orte()\Name) + Int((47 + 24 * *b\Orte()\Auswerfbar) * S)      ; Symbol links, Rand rechts (siehe LeisteZeichnen)
    If t > m : m = t : EndIf
  Next
  StopDrawing()
  ProcedureReturn Int(m / S) + 2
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
  Raus.i                    ; 0 kein Auswurf-Symbol, 1 ja, 2 Maus steht darauf
EndStructure

Structure LeisteDreieck
  Y.i
  Zu.i
  Farbe.i
EndStructure

Procedure LeisteZeichnen(*b.Seitenleiste)
  Protected S.d, y, h, gruppe, g, titel.s, w, aktiv, idx, anzeige.s, ruhig, gr
  Protected NewList z.LeisteZeichen(), NewList d.LeisteDreieck(), linie = -1, letztY, hoehe, offen, balken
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
  ClearList(*b\TrefferY()) : ClearList(*b\TrefferPfad()) : ClearList(*b\TrefferName()) : ClearList(*b\TrefferGruppe()) : ClearList(*b\TrefferRaus()) : ClearList(*b\KopfY()) : ClearList(*b\KopfGruppe())
  y = Int(6 * S) - *b\Oben : hoehe = OutputHeight() : *b\Grenze = -1 : ClearList(*b\Kanten())
  ruhig = ThemaMischen(Farbe\TextGedimmt, Farbe\Akzent, 0.55)
  idx = 0
  For g = #Gruppe_Laufwerke To #Gruppe_Favoriten
    Select g
      Case #Gruppe_Laufwerke : titel = "Laufwerke"
      Case #Gruppe_Orte : titel = "Orte"
      Default : titel = "Favoriten"
    EndSelect
    gruppe = Bool(g = #Gruppe_Orte And *b\OrteWeg > 0)
    offen = #False
    ForEach *b\Orte()
      If *b\Orte()\Gruppe = g : gruppe = #True : offen = Bool(Not *b\Zu & (1 << g)) : Break : EndIf
    Next
    If Not gruppe : Continue : EndIf
    ; Ungerollt steht unten nur, was ganz hineinpasst, eine Überschrift nur mit ihrer ersten Zeile (Mike, 23.12.2026)
    If *b\Oben = 0 And *b\Grenze < 0 And y + h * (1 + offen) > hoehe : *b\Grenze = y : EndIf
    AddElement(*b\KopfY()) : *b\KopfY() = y : AddElement(*b\KopfGruppe()) : *b\KopfGruppe() = g
    If Not offen : AddElement(*b\Kanten()) : *b\Kanten() = Round((y + h + *b\Oben) / S, #PB_Round_Up) : EndIf
    If *b\Grenze < 0
      If *b\HoverKopf = g : RoundBox(Int(6 * S), y, w - Int(12 * S), h, Int(5 * S), Int(5 * S), Farbe\Hover) : EndIf
      DrawText(Int(12 * S), y + (h - TextHeight("Ä")) / 2, LeisteTextKurz(titel, w - Int(40 * S)), Farbe\Gruppe)
      AddElement(d()) : d()\Y = y : d()\Zu = Bool(*b\Zu & (1 << g)) : d()\Farbe = Farbe\Gruppe
    EndIf
    y + h
    ForEach *b\Orte()
      If *b\Orte()\Gruppe <> g Or *b\Zu & (1 << g) : Continue : EndIf
      If *b\Oben = 0 And *b\Grenze < 0 And y + h > hoehe : *b\Grenze = y : EndIf
      AddElement(*b\Kanten()) : *b\Kanten() = Round((y + h + *b\Oben) / S, #PB_Round_Up)
      If *b\Grenze < 0
        aktiv = Bool(PfadNormal(*b\Orte()\Pfad) = PfadNormal(*b\AktuellerPfad))
        If aktiv
          RoundBox(Int(6 * S), y, w - Int(12 * S), h, Int(5 * S), Int(5 * S), Farbe\Auswahl)
        ElseIf idx = *b\HoverIndex
          RoundBox(Int(6 * S), y, w - Int(12 * S), h, Int(5 * S), Int(5 * S), Farbe\Hover)
        EndIf
        anzeige = LeisteTextKurz(*b\Orte()\Name, w - Int((46 + 24 * *b\Orte()\Auswerfbar) * S))
        DrawText(Int(37 * S), y + (h - TextHeight("Ä")) / 2, anzeige, IIfI(aktiv, Farbe\CursorText, Farbe\Text))
        If y + h > 0 And y < OutputHeight()
          AddElement(z())
          z()\Nr = LeisteSymbol(g, *b\Orte()\Name, *b\Orte()\Pfad) : z()\Y = y : z()\Farbe = IIfI(aktiv, Farbe\CursorText, ruhig)
          If *b\Orte()\Auswerfbar
            z()\Raus = 1 + Bool(idx = *b\HoverIndex And *b\HoverRaus)
            If z()\Raus = 2 : RoundBox(w - Int(34 * S), y + Int(3 * S), Int(26 * S), h - Int(6 * S), Int(5 * S), Int(5 * S), ThemaMischen(Farbe\Cursor, Farbe\CursorText, 0.25)) : EndIf      ; auch auf der blauen Zeile zu sehen
          EndIf
        EndIf
      EndIf
      If *b\ZiehPfad <> "" And g = *b\ZiehGruppe
        If idx = *b\ZiehVor : linie = y : EndIf
        letztY = y + h : If idx + 1 = *b\ZiehVor : linie = letztY : EndIf
      EndIf
      AddElement(*b\TrefferY()) : *b\TrefferY() = y
      AddElement(*b\TrefferPfad()) : *b\TrefferPfad() = *b\Orte()\Pfad
      AddElement(*b\TrefferName()) : *b\TrefferName() = *b\Orte()\Name
      AddElement(*b\TrefferGruppe()) : *b\TrefferGruppe() = g
      AddElement(*b\TrefferRaus()) : *b\TrefferRaus() = *b\Orte()\Auswerfbar
      idx + 1
      y + h
    Next
    y + Int(4 * S)
  Next
  If linie >= 0 : RoundBox(Int(8 * S), linie - Int(1 * S), w - Int(16 * S), MaxI(2, Int(3 * S)), Int(1 * S), Int(1 * S), Farbe\Akzent) : EndIf
  *b\Inhaltshoehe = y + *b\Oben
  y = *b\Inhaltshoehe - Int(4 * S)                            ; ohne den Rand am Ende
  If y > hoehe                                               ; es gibt noch mehr: schmaler Balken rechts, sonst sähe die Leiste vollständig aus
    balken = MaxI(Int(24 * S), hoehe * hoehe / y)
    RoundBox(w - Int(4 * S), (hoehe - balken) * MinD(1.0, *b\Oben / MaxD(1.0, *b\Inhaltshoehe - hoehe)), Int(3 * S), balken, Int(1.5 * S), Int(1.5 * S), ThemaMischen(Farbe\Leiste, Farbe\TextGedimmt, 0.45))
  EndIf
  StopDrawing()
  gr = Int(17 * S)
  If (ListSize(z()) Or ListSize(d())) And StartVectorDrawing(CanvasVectorOutput(*b\Gadget, #PB_Unit_Pixel))
    ForEach z()
      SymbolMalen(z()\Nr, Int(13 * S), z()\Y + (h - gr) / 2, gr, z()\Farbe, 1.6, Bool(z()\Nr = #Sym_Stern))
      If z()\Raus : SymbolMalen(#Sym_Auswerfen, w - Int(31 * S), z()\Y + (h - Int(20 * S)) / 2, Int(20 * S), IIfI(Bool(z()\Raus = 2), Farbe\CursorText, z()\Farbe), 1.8) : EndIf
    Next
    ForEach d()                                              ; Klappdreieck rechts im Gruppenkopf: › zu, ⌄ offen
      If d()\Zu
        MovePathCursor(w - 20 * S, d()\Y + h / 2 - 4 * S) : AddPathLine(w - 16 * S, d()\Y + h / 2) : AddPathLine(w - 20 * S, d()\Y + h / 2 + 4 * S)
      Else
        MovePathCursor(w - 22 * S, d()\Y + h / 2 - 2 * S) : AddPathLine(w - 18 * S, d()\Y + h / 2 + 2 * S) : AddPathLine(w - 14 * S, d()\Y + h / 2 - 2 * S)
      EndIf
      VectorSourceColor(d()\Farbe | $FF000000) : StrokePath(1.6 * S, #PB_Path_RoundEnd | #PB_Path_RoundCorner)
    Next
    StopVectorDrawing()
  EndIf
EndProcedure

; Nächste Höhe des Canvas (Punkte), bei der unten keine Zeile angeschnitten ist. Gilt nur ungerollt.
Procedure.i LeistePassHoehe(*b.Seitenleiste, soll.i, hoechstens.i)
  If *b\Oben <> 0 Or *b\S < 1 : ProcedureReturn soll : EndIf
  ProcedureReturn AnoEinrasten(soll, hoechstens, Round(*b\Inhaltshoehe / *b\S, #PB_Round_Up) - 4, *b\Kanten())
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
  If h <= 0 Or (*b\Grenze >= 0 And my >= *b\Grenze) : ProcedureReturn -1 : EndIf
  ForEach *b\TrefferY()
    If my >= *b\TrefferY() And my < *b\TrefferY() + h
      ProcedureReturn idx
    EndIf
    idx + 1
  Next
  ProcedureReturn -1
EndProcedure

; Steht die Maus auf dem Auswurf-Symbol des Eintrags idx?
Procedure.i LeisteRausBei(*b.Seitenleiste, fenster.i, idx.i)
  If idx < 0 Or SelectElement(*b\TrefferRaus(), idx) = 0 Or *b\TrefferRaus() = 0 : ProcedureReturn #False : EndIf
  ProcedureReturn Bool(WindowMouseX(fenster) - GadgetX(*b\Gadget, #PB_Gadget_WindowCoordinate) >= GadgetWidth(*b\Gadget) - 34)
EndProcedure

; Gruppe des getroffenen Gruppenkopfs oder -1
Procedure.i LeisteKopfBei(*b.Seitenleiste, my.i)
  If *b\Grenze >= 0 And my >= *b\Grenze : ProcedureReturn -1 : EndIf
  ForEach *b\KopfY()
    If my >= *b\KopfY() And my < *b\KopfY() + *b\ZeileH
      SelectElement(*b\KopfGruppe(), ListIndex(*b\KopfY())) : ProcedureReturn *b\KopfGruppe()
    EndIf
  Next
  ProcedureReturn -1
EndProcedure

; Beginnt das Umsortieren mit dem Eintrag unter my (nur Orte und Favoriten). Rückgabe: #True = es wird gezogen.
Procedure.i LeisteZiehStart(*b.Seitenleiste, my.i)
  Protected idx = LeisteTrefferBei(*b, my)
  *b\ZiehPfad = "" : *b\ZiehVor = -1
  If idx < 0 : ProcedureReturn #False : EndIf
  SelectElement(*b\TrefferPfad(), idx) : SelectElement(*b\TrefferGruppe(), idx)
  If *b\TrefferGruppe() = #Gruppe_Laufwerke : ProcedureReturn #False : EndIf
  *b\ZiehPfad = *b\TrefferPfad() : *b\ZiehGruppe = *b\TrefferGruppe()
  ProcedureReturn #True
EndProcedure

; Einfügestelle beim Ziehen aus my bestimmen: Grenze in der Gruppe, die am nächsten liegt; weit daneben = ungültig
Procedure LeisteZiehen(*b.Seitenleiste, my.i, innerhalb.i)
  Protected idx, vor = -1, erster = -1, letzter = -1, yErster, yLetzter, h = *b\ZeileH
  If *b\ZiehPfad = "" : ProcedureReturn : EndIf
  ForEach *b\TrefferY()
    idx = ListIndex(*b\TrefferY()) : SelectElement(*b\TrefferGruppe(), idx)
    If *b\TrefferGruppe() <> *b\ZiehGruppe : Continue : EndIf
    If erster < 0 : erster = idx : yErster = *b\TrefferY() : EndIf
    letzter = idx : yLetzter = *b\TrefferY()
    If vor < 0 And my < *b\TrefferY() + h / 2 : vor = idx : EndIf
  Next
  If erster >= 0 And vor < 0 : vor = letzter + 1 : EndIf
  If Not innerhalb Or erster < 0 Or my < yErster - h Or my > yLetzter + 2 * h : vor = -1 : EndIf
  If vor <> *b\ZiehVor : *b\ZiehVor = vor : LeisteZeichnen(*b) : EndIf
EndProcedure

; Beendet das Ziehen. Rückgabe #True: *b\KlickPfad soll vor *vor\s ("" = ans Ende) der Gruppe *b\ZiehGruppe.
Procedure.i LeisteZiehEnde(*b.Seitenleiste, *vor.String)
  Protected ok = #False
  *vor\s = ""
  If *b\ZiehPfad <> "" And *b\ZiehVor >= 0
    ok = #True : *b\KlickPfad = *b\ZiehPfad
    If SelectElement(*b\TrefferGruppe(), *b\ZiehVor) And *b\TrefferGruppe() = *b\ZiehGruppe
      SelectElement(*b\TrefferPfad(), *b\ZiehVor) : *vor\s = *b\TrefferPfad()
    EndIf
  EndIf
  If *b\ZiehPfad <> "" : *b\ZiehEnde = ElapsedMilliseconds() : EndIf
  *b\ZiehPfad = "" : *b\ZiehVor = -1
  LeisteZeichnen(*b)
  ProcedureReturn ok
EndProcedure

; Ereignis des Canvas. Rückgabe: #LSA_*
Procedure.i LeisteEreignis(*b.Seitenleiste, fenster.i, typ.i)
  Protected my, idx, d, kopf, raus, S.d = *b\S
  Select typ
    Case #PB_EventType_LeftButtonDown : *b\DruckY = LeisteMausY(*b, fenster)
    Case #PB_EventType_LeftButtonUp : *b\DruckY = -1
    Case #PB_EventType_LeftClick
      *b\DruckY = -1
      If *b\ZiehPfad <> "" Or (*b\ZiehEnde And ElapsedMilliseconds() - *b\ZiehEnde < 300) : ProcedureReturn #LSA_Nichts : EndIf   ; gehört zum Ziehen
      my = LeisteMausY(*b, fenster)
      *b\KlickGruppe = LeisteKopfBei(*b, my)
      If *b\KlickGruppe >= 0 : ProcedureReturn #LSA_Klappen : EndIf
      idx = LeisteTrefferBei(*b, my)
      If idx >= 0 And SelectElement(*b\TrefferPfad(), idx)
        *b\KlickPfad = *b\TrefferPfad()
        If LeisteRausBei(*b, fenster, idx) : ProcedureReturn #LSA_Auswerfen : EndIf
        ProcedureReturn #LSA_Oeffnen
      EndIf
    Case #MenueKlick
      my = LeisteMausY(*b, fenster)
      idx = LeisteTrefferBei(*b, my)
      If idx >= 0 And SelectElement(*b\TrefferPfad(), idx) And SelectElement(*b\TrefferName(), idx) And SelectElement(*b\TrefferGruppe(), idx)
        *b\KontextPfad = *b\TrefferPfad()
        *b\KontextName = *b\TrefferName()
        *b\KontextGruppe = *b\TrefferGruppe()
        *b\KontextKopf = #False
      Else
        *b\KontextPfad = ""
        *b\KontextName = ""
        *b\KontextGruppe = LeisteKopfBei(*b, my)
        *b\KontextKopf = Bool(*b\KontextGruppe >= 0)
      EndIf
      ProcedureReturn #LSA_Kontext
    Case #PB_EventType_MouseMove
      my = LeisteMausY(*b, fenster)
      idx = LeisteTrefferBei(*b, my)
      If *b\ZiehPfad <> "" : ProcedureReturn #LSA_Nichts : EndIf
      If *b\DruckY >= 0 And Abs(my - *b\DruckY) > 6 * S : ProcedureReturn #LSA_Ziehen : EndIf      ; Linux meldet auf dem Canvas kein DragStart
      kopf = LeisteKopfBei(*b, my)
      SetGadgetAttribute(*b\Gadget, #PB_Canvas_Cursor, IIfI(Bool(idx >= 0 Or kopf >= 0), #PB_Cursor_Hand, #PB_Cursor_Default))
      raus = LeisteRausBei(*b, fenster, idx)
      If raus <> *b\HoverRaus
        If raus : SelectElement(*b\TrefferName(), idx) : GadgetToolTip(*b\Gadget, "„" + *b\TrefferName() + "“ auswerfen") : Else : GadgetToolTip(*b\Gadget, "") : EndIf
      EndIf
      If idx <> *b\HoverIndex Or kopf <> *b\HoverKopf Or raus <> *b\HoverRaus
        *b\HoverIndex = idx : *b\HoverKopf = kopf : *b\HoverRaus = raus
        LeisteZeichnen(*b)
      EndIf
    Case #PB_EventType_MouseLeave
      If *b\HoverRaus : GadgetToolTip(*b\Gadget, "") : EndIf
      If *b\HoverIndex <> -1 Or *b\HoverKopf <> -1
        *b\HoverIndex = -1 : *b\HoverKopf = -1 : *b\HoverRaus = #False
        LeisteZeichnen(*b)
      EndIf
    Case #PB_EventType_MouseWheel
      d = GetGadgetAttribute(*b\Gadget, #PB_Canvas_WheelDelta)
      *b\Oben = ClampI(*b\Oben - d * Int(30 * S), 0, MaxI(0, *b\Inhaltshoehe - Int(GadgetHeight(*b\Gadget) * S)))
      LeisteZeichnen(*b)
  EndSelect
  ProcedureReturn #LSA_Nichts
EndProcedure
