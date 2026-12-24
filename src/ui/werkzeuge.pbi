; ui/werkzeuge.pbi – Werkzeugleiste über der Seitenleiste: eingebaute Werkzeuge und eigene Programme (Claude, 22.12.2026)
; Eine Zeichenprozedur für zwei Flächen: WzHaupt liegt in der Seitenleiste, WzRechner im eigenen Fenster. Der Rechenstand ist
; gemeinsam. Eigene Werkzeuge kommen als weiterer Modus dazu. Mauslagen in Punkten wie in knoepfe.pbi.
EnableExplicit

#Fenster_Rechner = 4
#Ereignis_Werkzeuge = #PB_Event_FirstCustomValue + 64       ; EventData() = *WzPruefung

Enumeration WzModus
  #Wz_Aus
  #Wz_Liste
  #Wz_Rechner
EndEnumeration

Enumeration WzAktion 1
  #WzA_Schliessen
  #WzA_Zurueck
  #WzA_EigenesFenster
  #WzA_Rechner
  #WzA_Programm
  #WzA_Hinzufuegen
  #WzA_Taste
  #WzA_Kopieren
  #WzA_Briefe
  #WzA_Vergleichen
  #WzA_Optimierer
  #WzA_Sichern
  #WzA_SichernNeu
  #WzA_Klappen
  #WzA_Seite
  #WzA_Seiten
  #WzA_Terminal
EndEnumeration

Enumeration WzGruppe
  #WzG_Eingebaut
  #WzG_Sichern
  #WzG_Programme
  #WzG_Internet             ; steht unter „Eingebaut“, die Nummer ist ein Bit in WerkzeugeZu
EndEnumeration
#WzSym_Offen = -1            ; Klappdreieck, im Vektor-Durchgang
#WzSym_Zu = -2
#WzEingebaut$ = "Taschenrechner|Briefe|Ordner vergleichen|Optimierer|Terminal"
#WzEingebaute = 5

Structure WzFeld
  X.i
  Y.i
  B.i
  H.i
  Aktion.i
  Wert.s
  Symbol.i                  ; für den Vektor-Durchgang, 0 = keins
  SymbolX.i
  Farbe.i
  Punkte.i                  ; „⋯“ am rechten Rand: Hier öffnet ein Klick ein Menü
EndStructure

Structure WzFlaeche
  Gadget.i
  Fenster.i
  Modus.i
  List Feld.WzFeld()
  Hover.i
  Druck.i
  Tipp.s                    ; gerade gesetzter Hinweis
  Oben.i                    ; Rollversatz der Liste in Punkten
  Inhalt.i
EndStructure

Structure WzPruefung
  List Pfad.s()
  Map Fehlt.i()
EndStructure

Global WzHaupt.WzFlaeche, WzRechner.WzFlaeche, WzRechnen.Rechner
Global NewMap WzFehlt.i(), WzPrueft.i, WzKontext.s
Global SchriftRechner.Schrift

Declare OpOeffnen()
Declare.i TeOeffnen(befehl.s, ordner.s)
Declare.s TeHier()
Declare.s TeStandText()
Declare Anordnen()
Declare BrOeffnen()
Declare InOeffnen(nr.i)
Declare InEinstellen()
Declare InKontextMenue(nr.i)
Declare.i InZahl()
Declare.s InSeiteName(nr.i)
Declare SiKontextMenue(id.s)
Declare SiSchauen()
Declare.s SiTipp(id.s)
Declare SiKontextMenue(id.s)
Declare.s SiStandText(*j.SicherJob)
Declare WzMalen(*f.WzFlaeche, nochmal.i = #False)

Procedure WzNeu()
  WzHaupt\Gadget = #G_Werkzeuge : WzHaupt\Fenster = #Fenster : WzHaupt\Hover = -1 : WzHaupt\Druck = -1
  WzRechner\Gadget = #G_RechnerFenster : WzRechner\Fenster = #Fenster_Rechner : WzRechner\Modus = #Wz_Rechner : WzRechner\Hover = -1 : WzRechner\Druck = -1
  RechnerNeu(@WzRechnen)
EndProcedure

Procedure WzZeichnen()
  If WzHaupt\Modus : WzMalen(@WzHaupt) : EndIf
  If IsWindow(#Fenster_Rechner) : WzMalen(@WzRechner) : EndIf
EndProcedure

Procedure WzThema()                                          ; nach Themen- oder Schriftwechsel
  SchriftLaden(@SchriftRechner, Einst\SchriftName, SchriftPunkte + 11)
  MacGadgetFaerben(#G_Werkzeuge, Farbe\Werkzeug)
  If IsWindow(#Fenster_Rechner) : MacFensterFaerben(#Fenster_Rechner, Farbe\Werkzeug) : MacGadgetFaerben(#G_RechnerFenster, Farbe\Werkzeug) : EndIf
  WzZeichnen()
EndProcedure

; --- Zeichnen ----------------------------------------------------------------------------------------------------------
Procedure WzFeldNeu(*f.WzFlaeche, x.i, y.i, b.i, h.i, aktion.i, wert.s = "", symbol.i = 0, symbolX.i = 0, farbe.i = 0)
  AddElement(*f\Feld())
  *f\Feld()\X = x : *f\Feld()\Y = y : *f\Feld()\B = b : *f\Feld()\H = h : *f\Feld()\Aktion = aktion : *f\Feld()\Wert = wert
  *f\Feld()\Symbol = symbol : *f\Feld()\SymbolX = symbolX : *f\Feld()\Farbe = farbe
EndProcedure

; Zeile der Liste; zeichnet Hintergrund und Text. Innerhalb von StartDrawing().
Procedure WzZeile(*f.WzFlaeche, y.i, b.i, h.i, S.d, text.s, aktion.i, wert.s, symbol.i, bild.i, rechts.s = "", punkte.i = #False)
  Protected px, rb
  If ListSize(*f\Feld()) = *f\Hover : RoundBox(Int(6 * S), Int(y * S), Int((b - 12) * S), Int(h * S), Int(5 * S), Int(5 * S), Farbe\Hover) : EndIf
  If bild
    px = ImageHeight(bild)
    DrawAlphaImage(ImageID(bild), Int(12 * S), Int(y * S) + (Int(h * S) - px) / 2)
  EndIf
  If rechts <> ""                                           ; kleiner Zusatz rechts, z. B. der letzte Lauf
    DrawingFont(SchriftKlein\Id) : rb = TextWidth(rechts)
    DrawText(Int((b - 14) * S) - rb, Int(y * S) + (Int(h * S) - TextHeight("Ä")) / 2, rechts, Farbe\WerkzeugGruppe) : rb + Int(8 * S)
    DrawingFont(IIfI(Bool(SchriftLeiste\Id <> 0), SchriftLeiste\Id, SchriftNormal\Id))
  ElseIf punkte                                             ; Knopf „⋯“, die Punkte malt der Vektor-Durchgang
    rb = Int(30 * S) : RoundBox(Int((b - 40) * S), Int((y + (h - 20) / 2.0) * S), Int(28 * S), Int(20 * S), Int(5 * S), Int(5 * S), ThemaMischen(Farbe\Werkzeug, Farbe\Text, 0.14))
  EndIf
  DrawText(Int(38 * S), Int(y * S) + (Int(h * S) - TextHeight("Ä")) / 2, LeisteTextKurz(text, Int((b - 46) * S) - rb), Farbe\Text)
  WzFeldNeu(*f, 6, y, b - 12, h, aktion, wert, IIfI(Bool(bild = 0), symbol, 0), 13, ThemaMischen(Farbe\TextGedimmt, Farbe\Akzent, 0.55))
  *f\Feld()\Punkte = Bool(punkte And rechts = "")
EndProcedure

; Aktion am Ende einer Gruppe („Neuer Job …“): umrandeter Knopf, damit man sie nicht für einen Eintrag hält (Mike, 23.12.2026)
#WzKnopfAb = 4                                                ; Abstand zum letzten Eintrag
Procedure WzKnopfZeile(*f.WzFlaeche, y.i, b.i, h.i, S.d, text.s, aktion.i, symbol.i)
  Protected x = Int(6 * S), oben = Int((y + 1) * S), w = Int((b - 12) * S), hh = Int((h - 2) * S), d = MaxI(1, Int(S)), r = Int(6 * S), grund = Farbe\Werkzeug
  If ListSize(*f\Feld()) = *f\Hover : grund = Farbe\Hover : EndIf
  RoundBox(x, oben, w, hh, r, r, ThemaMischen(Farbe\Werkzeug, Farbe\Text, 0.38))
  RoundBox(x + d, oben + d, w - 2 * d, hh - 2 * d, r - d, r - d, grund)
  DrawText(Int(38 * S), Int(y * S) + (Int(h * S) - TextHeight("Ä")) / 2, LeisteTextKurz(text, Int((b - 48) * S)), Farbe\WerkzeugGruppe)
  WzFeldNeu(*f, 6, y, b - 12, h, aktion, "", symbol, 13, Farbe\WerkzeugGruppe)
EndProcedure

; Feiner Strich zwischen den Gruppen (Mike, 23.12.2026). Rückgabe: wo die nächste Gruppe beginnt
#WzTrennH = 15
Procedure.i WzTrenner(y.i, b.i, S.d)
  Box(Int(12 * S), Int((y + #WzTrennH / 2) * S), Int((b - 24) * S), MaxI(1, Int(S)), ThemaMischen(Farbe\Werkzeug, Farbe\Text, 0.30))
  ProcedureReturn y + #WzTrennH
EndProcedure

; Gruppentitel wie in der Seitenleiste: Klick klappt. #True = offen
Procedure.i WzGruppe(*f.WzFlaeche, y.i, b.i, h.i, S.d, titel.s, g.i)
  Protected zu = Bool(Einst\WerkzeugeZu & (1 << g))
  If ListSize(*f\Feld()) = *f\Hover : RoundBox(Int(6 * S), Int(y * S), Int((b - 12) * S), Int(h * S), Int(5 * S), Int(5 * S), Farbe\Hover) : EndIf
  DrawText(Int(12 * S), Int(y * S) + (Int(h * S) - TextHeight("Ä")) / 2, LeisteTextKurz(titel, Int((b - 40) * S)), Farbe\WerkzeugGruppe)
  WzFeldNeu(*f, 6, y, b - 12, h, #WzA_Klappen, Str(g), IIfI(zu, #WzSym_Zu, #WzSym_Offen), b - 26, Farbe\WerkzeugGruppe)
  ProcedureReturn Bool(Not zu)
EndProcedure

Procedure WzKopf(*f.WzFlaeche, b.i, S.d, titel.s, zurueck.i, fenster.i)
  Protected x = 12, i, a, sy, n
  Box(0, 0, Int(b * S), Int(36 * S), Farbe\WerkzeugKopf) : Box(0, 0, Int(b * S), Int(3 * S), Farbe\Akzent)
  If zurueck
    x = 34 : If ListSize(*f\Feld()) = *f\Hover : RoundBox(Int(6 * S), Int(5 * S), Int(26 * S), Int(26 * S), Int(5 * S), Int(5 * S), Farbe\Hover) : EndIf
    WzFeldNeu(*f, 6, 5, 26, 26, #WzA_Zurueck, "", #Sym_Zurueck, 5, Farbe\Text)
  EndIf
  DrawText(Int(x * S), (Int(36 * S) - TextHeight("Ä")) / 2, LeisteTextKurz(titel, Int((b - x - 36 - 28 * fenster) * S)), Farbe\Text)
  For i = 0 To fenster
    n = b - 32 - i * 28 : a = IIfI(Bool(i = 0), #WzA_Schliessen, #WzA_EigenesFenster) : sy = IIfI(Bool(i = 0), #Sym_Stopp, #Sym_EigenesFenster)
    If ListSize(*f\Feld()) = *f\Hover : RoundBox(Int(n * S), Int(5 * S), Int(26 * S), Int(26 * S), Int(5 * S), Int(5 * S), Farbe\Hover) : EndIf
    WzFeldNeu(*f, n, 5, 26, 26, a, "", sy, 5, Farbe\TextGedimmt)
  Next
EndProcedure

Procedure WzRechnerMalen(*f.WzFlaeche, y.i, b.i, h.i, S.d)
  Protected i, z, sp, t.s, a.s, tb.d, th, x, ky, bg, fg, kh, r = 8, bed
  ; Anzeige: Rechenzeile klein, Ergebnis groß, rechtsbündig. Klick kopiert.
  bg = IIfI(Bool(ListSize(*f\Feld()) = *f\Hover), Farbe\Hover, Farbe\Feld)
  RoundBox(Int(r * S), Int(y * S), Int((b - 2 * r) * S), Int(66 * S), Int(6 * S), Int(6 * S), bg)
  DrawingFont(SchriftKlein\Id) : t = RechnerZeile(@WzRechnen)
  While t <> "" And TextWidth(t) > Int((b - 2 * r - 16) * S) : t = Mid(t, 2) : Wend      ; lange Rechnung: das Ende zählt
  DrawText(Int((b - r - 8) * S) - TextWidth(t), Int((y + 6) * S), t, Farbe\WerkzeugGruppe)
  a = RechnerAnzeige(@WzRechnen)
  DrawingFont(SchriftRechner\Id) : If TextWidth(a) > Int((b - 2 * r - 16) * S) : DrawingFont(SchriftNormal\Id) : EndIf
  a = LeisteTextKurz(a, Int((b - 2 * r - 12) * S))
  DrawText(Int((b - r - 8) * S) - TextWidth(a), Int((y + 44) * S) - TextHeight("0") / 2, a, IIfI(WzRechnen\Fehler, Farbe\Fehler, Farbe\Text))
  WzFeldNeu(*f, r, y, b - 2 * r, 66, #WzA_Kopieren)
  y + 74
  tb = (b - 2 * r - 3 * 6) / 4.0 : kh = ClampI((h - y - r) / 5 - 6, 26, 52)
  DrawingFont(SchriftNormal\Id) : th = TextHeight("0")
  For z = 0 To 4
    For sp = 0 To 3
      t = StringField(StringField("C<%/ 789* 456- 123+ N0,=", z + 1, " "), 1, "") : t = Mid(t, sp + 1, 1)
      x = r + Int(sp * (tb + 6)) : ky = y + z * (kh + 6)
      bed = Bool(sp = 3 Or z = 0)
      bg = ThemaMischen(Farbe\Werkzeug, Farbe\Text, IIfI(bed, 17, 9) / 100.0) : fg = Farbe\Text
      If t = "=" : bg = Farbe\Cursor : fg = Farbe\CursorText : EndIf
      If ListSize(*f\Feld()) = *f\Hover : bg = ThemaMischen(bg, Farbe\Text, IIfI(Bool(*f\Druck = *f\Hover), 25, 12) / 100.0) : EndIf
      RoundBox(Int(x * S), Int(ky * S), Int(tb * S), Int(kh * S), Int(6 * S), Int(6 * S), bg)
      Select t
        Case "<" : a = "⌫" : Case "/" : a = "÷" : Case "*" : a = "×" : Case "-" : a = "−" : Case "N" : a = "±" : Default : a = t
      EndSelect
      DrawText(Int(x * S) + (Int(tb * S) - TextWidth(a)) / 2, Int(ky * S) + (Int(kh * S) - th) / 2, a, fg)
      WzFeldNeu(*f, x, ky, Int(tb), kh, #WzA_Taste, t)
    Next
  Next
  *f\Inhalt = y + 5 * (kh + 6)
EndProcedure

Procedure WzMalen(*f.WzFlaeche, nochmal.i = #False)
  Protected S.d, b, h, zh, y, px, i, kopf, sx.d, sy.d, NewList bild.i()
  If Not IsGadget(*f\Gadget) Or GadgetWidth(*f\Gadget) < 40 Or GadgetHeight(*f\Gadget) < 40 : ProcedureReturn : EndIf
  b = GadgetWidth(*f\Gadget) : h = GadgetHeight(*f\Gadget)
  If Not StartDrawing(CanvasOutput(*f\Gadget)) : ProcedureReturn : EndIf
  S = OutputWidth() / MaxD(1, b) : If S < 1 : S = 1 : EndIf
  DrawingFont(IIfI(Bool(SchriftLeiste\Id <> 0), SchriftLeiste\Id, SchriftNormal\Id)) : zh = Int(TextHeight("Ägy") / S) + 10
  StopDrawing()
  If *f\Modus = #Wz_Liste And Not Einst\WerkzeugeZu & (1 << #WzG_Programme)      ; Bilder vorher holen, nicht mitten im Zeichnen
    px = Int(18 * S)
    ForEach Einst\Programme()
      If Einst\Programme()\System = #VK_SYSTEM$ And Not FindMapElement(WzFehlt(), Einst\Programme()\Pfad) : AddElement(bild()) : bild() = PrgSymbol(Einst\Programme()\Pfad, px) : EndIf
    Next
    ResetList(bild())
  EndIf
  If Not StartDrawing(CanvasOutput(*f\Gadget)) : ProcedureReturn : EndIf
  ClearList(*f\Feld())
  Box(0, 0, OutputWidth(), OutputHeight(), Farbe\Werkzeug)
  DrawingMode(#PB_2DDrawing_Transparent)
  DrawingFont(IIfI(Bool(SchriftLeiste\Id <> 0), SchriftLeiste\Id, SchriftNormal\Id))
  If *f\Fenster = #Fenster : kopf = 36 : WzKopf(*f, b, S, IIfS(Bool(*f\Modus = #Wz_Rechner), "Rechner", "Werkzeuge"), Bool(*f\Modus = #Wz_Rechner), Bool(*f\Modus = #Wz_Rechner)) : EndIf
  If *f\Fenster = #Fenster_Rechner And Einst\Werkzeuge     ; zurück in die Seitenleiste
    kopf = 30 : i = Int(TextWidth("Einrasten") / S) + 38
    RoundBox(Int((b - i - 8) * S), Int(6 * S), Int(i * S), Int(26 * S), Int(5 * S), Int(5 * S), ThemaMischen(Farbe\Werkzeug, Farbe\Text, IIfI(Bool(*f\Hover = 0), 22, 12) / 100.0))
    DrawText(Int((b - i + 22) * S), Int(6 * S) + (Int(26 * S) - TextHeight("Ä")) / 2, "Einrasten", Farbe\Text)
    WzFeldNeu(*f, b - i - 8, 6, i, 26, #WzA_EigenesFenster, "", #Sym_Einrasten, 8, Farbe\Text)
  EndIf
  If *f\Modus = #Wz_Rechner
    WzRechnerMalen(*f, kopf + 8, b, h, S)
  Else
    y = kopf + 4 - *f\Oben
    ClipOutput(0, Int(kopf * S), OutputWidth(), OutputHeight() - Int(kopf * S))
    If WzGruppe(*f, y, b, zh, S, "Eingebaut", #WzG_Eingebaut)
      For i = 0 To #WzEingebaute - 1
        If Einst\WerkzeugeAus & (1 << i) : Continue : EndIf
        y + zh
        Select i
          Case 0 : WzZeile(*f, y, b, zh, S, "Taschenrechner", #WzA_Rechner, "", #Sym_Rechner, 0)
          Case 1 : WzZeile(*f, y, b, zh, S, "Briefe", #WzA_Briefe, "", #Sym_Brief, 0)
          Case 2 : WzZeile(*f, y, b, zh, S, "Ordner vergleichen", #WzA_Vergleichen, "", #Sym_Vergleich, 0)
          Case 3 : WzZeile(*f, y, b, zh, S, "Optimierer", #WzA_Optimierer, "", #Sym_Besen, 0)
          Case 4 : WzZeile(*f, y, b, zh, S, "Terminal", #WzA_Terminal, "", #Sym_Terminal, 0, TeStandText())
        EndSelect
      Next
    EndIf
    y = WzTrenner(y + zh, b, S)
    If WzGruppe(*f, y, b, zh, S, "Internet", #WzG_Internet)
      For i = 0 To InZahl() - 1 : y + zh : WzZeile(*f, y, b, zh, S, InSeiteName(i), #WzA_Seite, Str(i), #Sym_Netz, 0) : Next
      y + zh + #WzKnopfAb : WzKnopfZeile(*f, y, b, zh, S, IIfS(Bool(InZahl()), "Seiten einstellen …", "Seite hinzufügen …"), #WzA_Seiten, IIfI(Bool(InZahl()), #Sym_Zahnrad, #Sym_Plus))
    EndIf
    y = WzTrenner(y + zh, b, S)
    If WzGruppe(*f, y, b, zh, S, "Ordner sichern", #WzG_Sichern)
      ForEach Einst\Sicherungen()
        y + zh : WzZeile(*f, y, b, zh, S, Einst\Sicherungen()\Name, #WzA_Sichern, Einst\Sicherungen()\Id, #Sym_Sichern, 0, SiStandText(@Einst\Sicherungen()), #True)
      Next
      y + zh + #WzKnopfAb : WzKnopfZeile(*f, y, b, zh, S, "Neuer Job …", #WzA_SichernNeu, #Sym_Plus)
    EndIf
    y = WzTrenner(y + zh, b, S)
    If WzGruppe(*f, y, b, zh, S, "Programme", #WzG_Programme)
      ForEach Einst\Programme()
        If Einst\Programme()\System <> #VK_SYSTEM$ Or FindMapElement(WzFehlt(), Einst\Programme()\Pfad) : Continue : EndIf
        NextElement(bild())
        y + zh : WzZeile(*f, y, b, zh, S, Einst\Programme()\Name, #WzA_Programm, Einst\Programme()\Pfad, #Sym_Programm, bild())
      Next
      y + zh + #WzKnopfAb : WzKnopfZeile(*f, y, b, zh, S, "Hinzufügen …", #WzA_Hinzufuegen, #Sym_Plus)
    EndIf
    y + zh
    *f\Inhalt = y + *f\Oben + 6
    UnclipOutput()
  EndIf
  StopDrawing()
  If StartVectorDrawing(CanvasVectorOutput(*f\Gadget, #PB_Unit_Pixel))
    ForEach *f\Feld()
      If *f\Feld()\Punkte And *f\Feld()\Y >= kopf
        sx = (b - 26) * S : sy = (*f\Feld()\Y + *f\Feld()\H / 2.0) * S
        For i = -1 To 1 : AddPathCircle(sx + i * 6.5 * S, sy, 1.7 * S) : Next
        VectorSourceColor(Farbe\Text | $FF000000) : FillPath()
      EndIf
      If *f\Feld()\Symbol < 0
        If *f\Feld()\Y < kopf : Continue : EndIf
        sx = (*f\Feld()\SymbolX + 6) * S : sy = (*f\Feld()\Y + *f\Feld()\H / 2.0) * S       ; › zu, ⌄ offen, wie in der Seitenleiste
        If *f\Feld()\Symbol = #WzSym_Zu
          MovePathCursor(sx - 2 * S, sy - 4 * S) : AddPathLine(sx + 2 * S, sy) : AddPathLine(sx - 2 * S, sy + 4 * S)
        Else
          MovePathCursor(sx - 4 * S, sy - 2 * S) : AddPathLine(sx, sy + 2 * S) : AddPathLine(sx + 4 * S, sy - 2 * S)
        EndIf
        VectorSourceColor(*f\Feld()\Farbe | $FF000000) : StrokePath(1.6 * S, #PB_Path_RoundEnd | #PB_Path_RoundCorner)
      ElseIf *f\Feld()\Symbol And (*f\Feld()\Y >= kopf Or *f\Feld()\Aktion <= #WzA_EigenesFenster)
        i = IIfI(Bool(*f\Feld()\Aktion <= #WzA_EigenesFenster), 16, 17)
        SymbolMalen(*f\Feld()\Symbol, (IIfI(Bool(i = 16), *f\Feld()\X + *f\Feld()\SymbolX, *f\Feld()\SymbolX)) * S, (*f\Feld()\Y + (*f\Feld()\H - i) / 2.0) * S, i * S, *f\Feld()\Farbe, 1.6)
      EndIf
    Next
    StopVectorDrawing()
  EndIf
  If Not nochmal And *f\Modus = #Wz_Liste And DsNachholen() : WzMalen(*f, #True) : EndIf
EndProcedure

; --- Eigene Programme: Gibt es sie noch? Ein Thread prüft, denn ein hängendes Netzlaufwerk darf das Fenster nicht anhalten. ---
Procedure WzPruefThread(*p.WzPruefung)
  ForEach *p\Pfad()
    If LeserHalt : Break : EndIf
    If Not PrgDa(*p\Pfad()) : *p\Fehlt(*p\Pfad()) = 1 : EndIf
  Next
  If LeserHalt : FreeStructure(*p) : Else : PostEvent(#Ereignis_Werkzeuge, LeserFenster, 0, 0, *p) : EndIf
  LeserZaehlen(-1)
EndProcedure

Procedure WzPruefen()
  Protected *p.WzPruefung
  If WzPrueft : ProcedureReturn : EndIf                      ; der vorige läuft (oder hängt) noch: Anzeige bleibt, wie sie ist
  *p = AllocateStructure(WzPruefung)
  ForEach Einst\Programme()
    If Einst\Programme()\System = #VK_SYSTEM$ : AddElement(*p\Pfad()) : *p\Pfad() = Einst\Programme()\Pfad : EndIf
  Next
  If ListSize(*p\Pfad()) = 0 : FreeStructure(*p) : ProcedureReturn : EndIf
  WzPrueft = #True : LeserZaehlen(1)
  If CreateThread(@WzPruefThread(), *p) = 0 : WzPrueft = #False : LeserZaehlen(-1) : FreeStructure(*p) : EndIf
EndProcedure

Procedure WzGeprueft(*p.WzPruefung)
  Protected t.s, neu
  WzPrueft = #False
  CopyMap(*p\Fehlt(), WzFehlt()) : FreeStructure(*p)
  t = VkGeprueft(Einst\Programme(), #VK_SYSTEM$, WzFehlt(), @neu)
  If neu : Speichern() : EndIf
  If t <> "" : MeldungZeigen("Nicht mehr installiert und darum ausgeblendet: " + t, 7000) : EndIf
  WzZeichnen()
EndProcedure

; --- Öffnen und Schließen ------------------------------------------------------------------------------------------------
Procedure WzOeffnen(modus.i)
  If Not Einst\Werkzeuge : MeldungZeigen("Die Werkzeuge sind ausgeschaltet (Einstellungen → Seitenleiste).", 5000) : ProcedureReturn : EndIf
  WzHaupt\Modus = modus : WzHaupt\Hover = -1 : WzHaupt\Druck = -1 : WzHaupt\Oben = 0
  Anordnen()
  WzMalen(@WzHaupt)
  SetActiveGadget(#G_Werkzeuge)
  If modus = #Wz_Liste : WzPruefen() : SiSchauen() : EndIf
EndProcedure

Procedure WzSchliessen()
  If WzHaupt\Modus = #Wz_Aus : ProcedureReturn : EndIf
  WzHaupt\Modus = #Wz_Aus
  Anordnen() : LeisteZeichnen(@Leiste)
  FokusListe()
EndProcedure

Procedure WzRechnerSchliessen()
  If IsWindow(#Fenster_Rechner) : CloseWindow(#Fenster_Rechner) : EndIf
  SetActiveWindow(#Fenster) : FokusListe()
EndProcedure

Procedure WzRechnerFenster()
  Protected x, y, sicht.AnoRahmen, hoch
  If IsWindow(#Fenster_Rechner) : SetActiveWindow(#Fenster_Rechner) : SetActiveGadget(#G_RechnerFenster) : ProcedureReturn : EndIf
  x = WindowX(#Fenster) + 60 : y = MacFensterY(#Fenster) + 80
  If MacSchirm(#Fenster, @sicht, @hoch) <> "" : x = MaxI(sicht\X, MinI(x, sicht\X + sicht\B - 236)) : y = MaxI(sicht\Y, MinI(y, sicht\Y + sicht\H - 380)) : EndIf
  If OpenWindow(#Fenster_Rechner, x, y, 236, 370, "Taschenrechner", #PB_Window_SystemMenu | #PB_Window_SizeGadget, WindowID(#Fenster)) = 0 : ProcedureReturn : EndIf
  MacFensterSetzen(#Fenster_Rechner, x, y) : FensterInsBild(#Fenster_Rechner)
  WindowBounds(#Fenster_Rechner, 190, 290, 420, 490)
  CanvasGadget(#G_RechnerFenster, 0, 0, 236, 370, #PB_Canvas_Keyboard)
  GadgetToolTip(#G_RechnerFenster, "Klick auf das Ergebnis kopiert es")
  WzRechner\Hover = -1 : WzRechner\Druck = -1
  WzThema()
  SetActiveGadget(#G_RechnerFenster)
EndProcedure

Procedure WzRechnerGroesse()
  ResizeGadget(#G_RechnerFenster, 0, 0, WindowWidth(#Fenster_Rechner), WindowHeight(#Fenster_Rechner)) : WzMalen(@WzRechner)
EndProcedure

; --- Aktionen ------------------------------------------------------------------------------------------------------------
Procedure WzHinzufuegen()
  Protected NewList p.Programm(), NewList namen.s(), i, pfad.s, name.s
  PrgSuchen(p())
  ForEach p() : AddElement(namen()) : namen() = p()\Name : Next
  DialogOffen = #True
  i = DialogListe("Programm hinzufügen", "Welches Programm soll in die Werkzeugleiste?", namen(), "Hinzufügen", "Andere …")
  If i = -2
    pfad = OpenFileRequester("Programm wählen", IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "/Applications/", "/usr/bin/"), "Alle Dateien|*", 0)
    If pfad <> "" : pfad = PfadNormal(pfad) : name = PrgName(pfad) : EndIf
  ElseIf i >= 0 And SelectElement(p(), i)
    pfad = p()\Pfad : name = p()\Name
  EndIf
  DialogOffen = #False
  If pfad <> ""
    If Not PrgBrauchbar(pfad)
      MeldungZeigen("„" + PfadName(pfad) + "“ lässt sich nicht als Programm starten.", 5000)
    ElseIf Not VkDazu(Einst\Programme(), #VK_SYSTEM$, name, pfad)
      MeldungZeigen("„" + name + "“ steht schon in der Werkzeugleiste.")
    Else
      Speichern()
    EndIf
  EndIf
  WzZeichnen() : If WzHaupt\Modus : SetActiveGadget(#G_Werkzeuge) : EndIf
EndProcedure

Procedure WzTaste(t.s)
  RechnerTaste(@WzRechnen, t) : WzZeichnen()
EndProcedure

Procedure WzKopieren()
  SetClipboardText(RechnerRohText(@WzRechnen)) : MeldungZeigen("Ergebnis kopiert: " + RechnerRohText(@WzRechnen), 2500)
EndProcedure

Procedure WzAktionAusfuehren(*f.WzFlaeche, aktion.i, wert.s)
  If EreignisProtokoll : PrintN("Werkzeug " + Str(aktion) + " „" + wert + "“ Anzeige " + RechnerAnzeige(@WzRechnen)) : EndIf
  Select aktion
    Case #WzA_Schliessen : WzSchliessen()
    Case #WzA_Zurueck : WzOeffnen(#Wz_Liste)
    Case #WzA_EigenesFenster                                ; Knopf in beiden Flächen: abkoppeln oder einrasten
      If *f\Fenster = #Fenster_Rechner : WzRechnerSchliessen() : WzOeffnen(#Wz_Rechner) : Else : WzSchliessen() : WzRechnerFenster() : EndIf
    Case #WzA_Rechner : WzOeffnen(#Wz_Rechner)
    Case #WzA_Programm
      If Not PrgStarten(wert) : MeldungZeigen("„" + VkName(wert) + "“ ließ sich nicht starten.", 5000) : EndIf
    Case #WzA_Hinzufuegen : WzHinzufuegen()
    Case #WzA_Taste : WzTaste(wert)
    Case #WzA_Kopieren : WzKopieren()
    Case #WzA_Briefe : WzSchliessen() : BrOeffnen()
    Case #WzA_Seite : InOeffnen(Val(wert))
    Case #WzA_Optimierer : OpOeffnen()
    Case #WzA_Terminal : TeOeffnen("", TeHier())
    Case #WzA_Seiten : InEinstellen()
    Case #WzA_Sichern : SiKontextMenue(wert)
    Case #WzA_Klappen : Einst\WerkzeugeZu ! (1 << Val(wert)) : WzHaupt\Oben = 0 : Speichern() : WzZeichnen()
    Case #WzA_SichernNeu : PostEvent(#PB_Event_Menu, #Fenster, #MP_SiNeu)
    Case #WzA_Vergleichen : WzSchliessen() : PostEvent(#PB_Event_Menu, #Fenster, #MP_Vergleichen)     ; erst nach diesem Klick, sonst hängt die Maustaste
  EndSelect
EndProcedure

Procedure WzKontextMenue()
  If IsMenu(#M_Werkzeuge) : FreeMenu(#M_Werkzeuge) : EndIf
  If Not VkFinden(Einst\Programme(), #VK_SYSTEM$, WzKontext) : ProcedureReturn : EndIf
  CreatePopupMenu(#M_Werkzeuge)
  MenuItem(#MP_WzStarten, "Starten") : MenuBar()
  MenuItem(#MP_WzHoch, "Nach oben") : MenuItem(#MP_WzRunter, "Nach unten") : MenuBar()
  MenuItem(#MP_WzWeg, "„" + ReplaceString(Einst\Programme()\Name, "&", "&&") + "“ aus der Leiste entfernen")
  DisplayPopupMenu(#M_Werkzeuge, WindowID(#Fenster))
EndProcedure

; Rechtsklick auf „Eingebaut“ oder eines der eingebauten Werkzeuge: einzeln ein- und ausblenden
Procedure WzEingebautMenue()
  Protected i
  If IsMenu(#M_Werkzeuge) : FreeMenu(#M_Werkzeuge) : EndIf
  CreatePopupMenu(#M_Werkzeuge)
  For i = 0 To #WzEingebaute - 1
    MenuItem(#MP_WzTeil1 + i, StringField(#WzEingebaut$, i + 1, "|")) : SetMenuItemState(#M_Werkzeuge, #MP_WzTeil1 + i, Bool(Not Einst\WerkzeugeAus & (1 << i)))
  Next
  MenuBar() : MenuItem(#MP_WzTeilAlle, "Alle anzeigen") : DisableMenuItem(#M_Werkzeuge, #MP_WzTeilAlle, Bool(Einst\WerkzeugeAus = 0))
  DisplayPopupMenu(#M_Werkzeuge, WindowID(#Fenster))
EndProcedure

Procedure WzMenue(punkt.i)
  Select punkt
    Case #MP_Werkzeuge : If WzHaupt\Modus : WzSchliessen() : Else : WzOeffnen(#Wz_Liste) : EndIf
    Case #MP_Rechner : WzRechnerFenster()
    Case #MP_WzStarten : WzAktionAusfuehren(@WzHaupt, #WzA_Programm, WzKontext)
    Case #MP_WzHoch, #MP_WzRunter
      If VkSchieben(Einst\Programme(), #VK_SYSTEM$, WzKontext, IIfI(Bool(punkt = #MP_WzHoch), -1, 1), WzFehlt()) : Speichern() : EndIf
    Case #MP_WzTeil1 To #MP_WzTeil5 : Einst\WerkzeugeAus ! (1 << (punkt - #MP_WzTeil1)) : Speichern()
    Case #MP_WzTeilAlle : Einst\WerkzeugeAus = 0 : Speichern()
    Case #MP_WzWeg : If VkWeg(Einst\Programme(), #VK_SYSTEM$, WzKontext) : Speichern() : EndIf
  EndSelect
  If punkt >= #MP_WzStarten : WzZeichnen() : EndIf
EndProcedure

; Hinweis beim Darüberfahren: bei einem Sicherungsjob die vorhandenen Stände
Procedure WzTippZeigen(*f.WzFlaeche)
  Protected t.s
  If Not IsGadget(*f\Gadget) Or *f\Fenster <> #Fenster : ProcedureReturn : EndIf
  If *f\Modus = #Wz_Liste And *f\Hover >= 0 And SelectElement(*f\Feld(), *f\Hover) And *f\Feld()\Aktion = #WzA_Sichern : t = SiTipp(*f\Feld()\Wert) : EndIf
  If t <> *f\Tipp : *f\Tipp = t : GadgetToolTip(*f\Gadget, t) : EndIf
EndProcedure

Procedure WzEreignis(*f.WzFlaeche, typ.i)
  Protected mx, my, i = -1, aktion, wert.s, alt = *f\Hover, altD = *f\Druck, k, t.s, m
  If Not IsGadget(*f\Gadget) : ProcedureReturn : EndIf
  Select typ
    Case #PB_EventType_MouseMove, #PB_EventType_MouseEnter, #PB_EventType_LeftButtonDown, #PB_EventType_LeftButtonUp, #MenueKlick
      mx = WindowMouseX(*f\Fenster) - GadgetX(*f\Gadget, #PB_Gadget_WindowCoordinate) : my = WindowMouseY(*f\Fenster) - GadgetY(*f\Gadget, #PB_Gadget_WindowCoordinate)
      ForEach *f\Feld()
        If mx >= *f\Feld()\X And my >= *f\Feld()\Y And mx < *f\Feld()\X + *f\Feld()\B And my < *f\Feld()\Y + *f\Feld()\H
          If *f\Fenster = #Fenster And my < 36 And *f\Feld()\Aktion > #WzA_EigenesFenster : Continue : EndIf       ; unter den Kopf gerollt
          i = ListIndex(*f\Feld()) : aktion = *f\Feld()\Aktion : wert = *f\Feld()\Wert : Break
        EndIf
      Next
      *f\Hover = i
      SetGadgetAttribute(*f\Gadget, #PB_Canvas_Cursor, IIfI(Bool(i >= 0), #PB_Cursor_Hand, #PB_Cursor_Default))
      If typ = #PB_EventType_LeftButtonDown
        *f\Druck = i : SetActiveGadget(*f\Gadget)
      ElseIf typ = #PB_EventType_LeftButtonUp
        *f\Druck = -1
        If i >= 0 And i = altD : WzAktionAusfuehren(*f, aktion, wert) : EndIf
      ElseIf typ = #MenueKlick And aktion = #WzA_Programm
        WzKontext = wert : WzKontextMenue()
      ElseIf typ = #MenueKlick And aktion = #WzA_Sichern
        SiKontextMenue(wert)
      ElseIf typ = #MenueKlick And aktion = #WzA_Seite
        InKontextMenue(Val(wert))
      ElseIf typ = #MenueKlick And (aktion = #WzA_Rechner Or aktion = #WzA_Briefe Or aktion = #WzA_Vergleichen Or aktion = #WzA_Optimierer Or (aktion = #WzA_Klappen And Val(wert) = #WzG_Eingebaut))
        WzEingebautMenue()
      EndIf
    Case #PB_EventType_MouseLeave : *f\Hover = -1
    Case #PB_EventType_MouseWheel
      If *f\Modus = #Wz_Liste
        *f\Oben = ClampI(*f\Oben - 30 * GetGadgetAttribute(*f\Gadget, #PB_Canvas_WheelDelta), 0, MaxI(0, *f\Inhalt - GadgetHeight(*f\Gadget))) : alt = -2
      EndIf
    Case #PB_EventType_Input
      If *f\Modus = #Wz_Rechner
        t = UCase(Chr(GetGadgetAttribute(*f\Gadget, #PB_Canvas_Input)))
        If t = "X" : t = "*" : ElseIf t = ":" : t = "/" : EndIf
        If FindString("0123456789,.+-*/=%C", t) : WzTaste(t) : EndIf
      EndIf
    Case #PB_EventType_KeyDown
      k = GetGadgetAttribute(*f\Gadget, #PB_Canvas_Key) : m = GetGadgetAttribute(*f\Gadget, #PB_Canvas_Modifiers)
      Select k
        Case #PB_Shortcut_Escape : If *f\Fenster = #Fenster_Rechner : WzRechnerSchliessen() : Else : WzSchliessen() : EndIf
        Case #PB_Shortcut_Return : If *f\Modus = #Wz_Rechner : WzTaste("=") : EndIf
        Case #PB_Shortcut_Back : If *f\Modus = #Wz_Rechner : WzTaste("<") : EndIf
        Case #PB_Shortcut_Delete : If *f\Modus = #Wz_Rechner : WzTaste("C") : EndIf
        Case #PB_Shortcut_C : If *f\Modus = #Wz_Rechner And m & (#PB_Canvas_Command | #PB_Canvas_Control) : WzKopieren() : EndIf
      EndSelect
  EndSelect
  If (alt <> *f\Hover Or altD <> *f\Druck) And IsGadget(*f\Gadget) And *f\Modus : WzMalen(*f) : EndIf
  If alt <> *f\Hover : WzTippZeigen(*f) : EndIf
EndProcedure
