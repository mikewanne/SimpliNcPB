; ui/briefe.pbi – Briefe und Notizen schreiben: links die Liste, rechts das Textfeld oder die fertige Seite (Claude, 22.12.2026)
; Im Hauptfenster (BrArt = 1) steht die Liste anstelle der Laufwerke in der Seitenleiste, der Text über den Dateifenstern.
; Im eigenen Fenster (2) liegen beide nebeneinander. Logik in kern/brief.pbi, Seiten in plattform/briefsatz.pbi.
; Alles im Hauptthread: Briefe sind klein und liegen lokal. Nichts wird still überschrieben, Ungespeichertes übersteht das Beenden.
EnableExplicit

#Fenster_Briefe = 5
CompilerIf #PB_Compiler_OS = #PB_OS_Linux
  #Br_ListeB = 205               ; darunter steht die Ampel für Prozessor und Arbeitsspeicher
CompilerElse
  #Br_ListeB = 180
CompilerEndIf
#Br_Mm = 3.7795                  ; Bildschirmpunkte je Millimeter bei 100 % (96 dpi): 11 pt wirken so groß wie auf Papier
#Br_MmKlein = 3.2                ; kleiner wird die Schrift nie; darunter schrumpfen erst die Ränder, dann die Zeile
#Br_MmGross = 5.1

Enumeration BrKnopf
  #Br_NeuBrief
  #Br_NeuNotiz
  #Br_Speichern
  #Br_Drucken
  #Br_Pdf
  #Br_Ansehen
  #Br_Schrift
  #Br_Groesse
  #Br_Tab
  #Br_Links
  #Br_Rechts
  #Br_Fenster
  #Br_Zu
  #Br_Knoepfe
EndEnumeration

Structure BrFeld
  X.i
  Y.i
  B.i
  H.i
EndStructure

Global BrArt.i                                                ; 0 zu, 1 im Hauptfenster, 2 eigenes Fenster
Global BrPfad.s, BrStand.SysStat, BrFormat.BriefFormat, BrGeaendert.i, BrLadend.i
Global BrBlatt.i, BrSeiten.i, BrRollY.i, NewList BrSatz.SatzTeil()       ; Seitenansicht
Global NewList BrListe.BriefEintrag(), BrListeY.i, BrHover.i = -1, BrZeileH.i = 28, BrKontext.s
Global Dim BrF.BrFeld(#Br_Knoepfe), BrKnopfHover.i = -1, BrKopfH.i = 40
Global BrX.i, BrY.i, BrB.i, BrH.i, BrLB.i, BrLH.i, BrListeK.i     ; letzte Lage; BrLB > 0: Liste in der Seitenleiste; BrListeK: Höhe ihrer Überschrift
Global BrSchriftBild.i, BrPdfNr.i, BrMass.d = #Br_Mm            ; BrMass: Bildschirmpunkte je Millimeter des Blatts
Global BrAntwort.i, BrAntwortName.s                           ; nur im Selbsttest: Antwort auf die nächste Frage

Declare BrZeichnen()
Declare BrListeZeichnen()
Declare BrBlattZeichnen()
Declare.i BrSchliessen()
Declare BrOeffnen()
Declare.i InImHaupt()
Declare InSchliessen()
Declare TeVerstecken()
Declare BrFormatieren(von.i = -1, bis.i = -1, rechts.i = 0)

Procedure.i BrOffen() : ProcedureReturn Bool(BrArt <> 0) : EndProcedure
Procedure.i BrImHaupt() : ProcedureReturn Bool(BrArt = 1) : EndProcedure
Procedure.i BrFenster() : ProcedureReturn IIfI(Bool(BrArt = 2), #Fenster_Briefe, #Fenster) : EndProcedure
Procedure.s BrEntwurfDatei() : ProcedureReturn EinstOrdner() + "brief-entwurf.json" : EndProcedure

Procedure.s BrOrdner()
  Protected o.s = Einst\BriefOrdner
  If o = "" : o = PfadVerbinden(GetUserDirectory(#PB_Directory_Documents), "Briefe") : EndIf
  ProcedureReturn PfadNormal(o)
EndProcedure

Procedure BrFokus()
  If BrOffen() And Not DialogOffen : SetActiveGadget(IIfI(BrBlatt, #G_BrBlatt, #G_BrText)) : EndIf
EndProcedure

Procedure.i BrFrage(titel.s, text.s, k1.s, k2.s = "", k3.s = "")
  Protected a
  If Selbsttest : a = BrAntwort : BrAntwort = 0 : ProcedureReturn a : EndIf
  DialogOffen = #True : a = DialogWahl(titel, text, k1, k2, k3) : DialogOffen = #False
  ProcedureReturn a
EndProcedure

Procedure.s BrName()
  If BrPfad = "" : ProcedureReturn IIfS(BrFormat\Art, "Neuer Brief", "Neue Notiz") : EndIf
  ProcedureReturn GetFilePart(BrPfad, #PB_FileSystem_NoExtension)
EndProcedure

Procedure BrTitel()
  If BrArt = 2 : SetWindowTitle(#Fenster_Briefe, BrName() + IIfS(BrGeaendert, " (nicht gespeichert)", "")) : EndIf
EndProcedure

; --- Zeichnen ------------------------------------------------------------------------------------------------------------
Procedure.s BrKnopfText(i.i)
  Select i
    Case #Br_Ansehen : ProcedureReturn IIfS(BrBlatt, "Bearbeiten", "Ansehen")
    Case #Br_Schrift : ProcedureReturn IIfS(Bool(BrFormat\Schrift = "serif"), "Times", IIfS(Bool(BrFormat\Schrift = "mono"), "Courier", "Arial")) + " ▾"
    Case #Br_Groesse : ProcedureReturn Str(BrFormat\Groesse) + " pt ▾"
    Case #Br_Tab : ProcedureReturn "Tab " + Str(BrFormat\Tab / 10) + " cm ▾"
    Case #Br_Fenster : ProcedureReturn IIfS(Bool(BrArt = 2), "Einrasten", "Eigenes Fenster")
  EndSelect
  ProcedureReturn StringField("Neuer Brief|Neue Notiz|Speichern|Drucken …|PDF …||||| Links | Rechts ||✕", i + 1, "|")
EndProcedure

Procedure.i BrKnopfAn(i.i)
  Select i
    Case #Br_Speichern : ProcedureReturn Bool(BrGeaendert Or BrPfad = "")
    Case #Br_Links, #Br_Rechts : ProcedureReturn Bool(Not BrBlatt)
  EndSelect
  ProcedureReturn #True
EndProcedure

; Verteilt die Knöpfe auf Reihen (Punkte) und setzt BrKopfH. Links die Aktionen, ganz rechts oben ✕.
Procedure BrKnoepfeLegen(b.i)
  Protected i, x = 8, y = 7, h = MaxI(26, SchriftPunkte + 13), k, zu
  Protected Dim w.i(#Br_Knoepfe)
  If Not StartDrawing(CanvasOutput(#G_BrKopf)) : ProcedureReturn : EndIf
  Protected S.d = MaxD(1, OutputWidth() / MaxD(1, GadgetWidth(#G_BrKopf)))
  DrawingFont(SchriftNormal\Id)
  For i = 0 To #Br_Knoepfe - 1 : w(i) = Int(TextWidth(BrKnopfText(i)) / S) + 16 : Next
  StopDrawing()
  w(#Br_Fenster) + 22                                         ; Platz für das Symbol
  zu = b - 8 - w(#Br_Zu)
  BrF(#Br_Zu)\X = zu : BrF(#Br_Zu)\Y = y : BrF(#Br_Zu)\B = w(#Br_Zu) : BrF(#Br_Zu)\H = h
  zu - 6 - w(#Br_Fenster)                                    ; Abkoppeln/Einrasten steht immer neben ✕, nie in Reihe zwei
  BrF(#Br_Fenster)\X = zu : BrF(#Br_Fenster)\Y = y : BrF(#Br_Fenster)\B = w(#Br_Fenster) : BrF(#Br_Fenster)\H = h
  For i = 0 To #Br_Rechts
    k = w(i)
    If i = #Br_Schrift Or i = #Br_Links : x + 10 : EndIf          ; Gruppen absetzen
    If i = #Br_Links : k + 5 + w(#Br_Rechts) : EndIf          ; Links und Rechts bleiben beim Umbruch zusammen
    If x + k > IIfI(Bool(y = 7), zu - 8, b - 8) And x > 8 : x = 8 : y + h + 6 : EndIf
    k = w(i)
    BrF(i)\X = x : BrF(i)\Y = y : BrF(i)\B = k : BrF(i)\H = h
    x + k + 5
  Next
  BrKopfH = y + h + 7
EndProcedure

Procedure BrKopfZeichnen()
  Protected i, S.d, an, bg, fg, von, bis, NewMap r.i(), rechts = -1
  If Not BrOffen() : ProcedureReturn : EndIf
  TfAuswahlZeilen(#G_BrText, @von, @bis) : TfRechtsLesen(#G_BrText, r()) : rechts = Bool(FindMapElement(r(), Str(von)) <> 0)
  If Not StartDrawing(CanvasOutput(#G_BrKopf)) : ProcedureReturn : EndIf
  S = MaxD(1, OutputWidth() / MaxD(1, GadgetWidth(#G_BrKopf)))
  Box(0, 0, OutputWidth(), OutputHeight(), Farbe\Leiste) : Box(0, OutputHeight() - Int(S), OutputWidth(), Int(S), Farbe\Trenner)
  DrawingMode(#PB_2DDrawing_Transparent) : DrawingFont(SchriftNormal\Id)
  For i = 0 To #Br_Knoepfe - 1
    an = BrKnopfAn(i) : bg = ThemaMischen(Farbe\Leiste, Farbe\Text, 0.10) : fg = IIfI(an, Farbe\Text, ThemaMischen(Farbe\Leiste, Farbe\Text, 0.45))
    If an And (i = #Br_Links And rechts = 0) Or (an And i = #Br_Rechts And rechts = 1) Or (i = #Br_Speichern And BrGeaendert) : bg = Farbe\Cursor : fg = Farbe\CursorText : EndIf
    If an And i = BrKnopfHover : bg = ThemaMischen(bg, Farbe\Text, 0.18) : EndIf
    RoundBox(Int(BrF(i)\X * S), Int(BrF(i)\Y * S), Int(BrF(i)\B * S), Int(BrF(i)\H * S), Int(5 * S), Int(5 * S), bg)
    DrawText(Int(BrF(i)\X * S) + (Int(BrF(i)\B * S) - TextWidth(BrKnopfText(i))) / 2 + Int(10 * S) * Bool(i = #Br_Fenster), Int(BrF(i)\Y * S) + (Int(BrF(i)\H * S) - TextHeight("Ä")) / 2, BrKnopfText(i), fg)
  Next
  StopDrawing()
  If StartVectorDrawing(CanvasVectorOutput(#G_BrKopf, #PB_Unit_Pixel))
    i = #Br_Fenster : SymbolMalen(IIfI(Bool(BrArt = 2), #Sym_Einrasten, #Sym_EigenesFenster), (BrF(i)\X + 8) * S, (BrF(i)\Y + (BrF(i)\H - 16) / 2.0) * S, 16 * S, Farbe\Text, 1.7)
    StopVectorDrawing()
  EndIf
EndProcedure

Procedure BrListeZeichnen()
  Protected S.d, y, h, zh, i, da, fg, neu = Bool(BrPfad = ""), d.s
  If Not BrOffen() : ProcedureReturn : EndIf
  If Not StartDrawing(CanvasOutput(#G_BrListe)) : ProcedureReturn : EndIf
  S = MaxD(1, OutputWidth() / MaxD(1, GadgetWidth(#G_BrListe)))
  Box(0, 0, OutputWidth(), OutputHeight(), Farbe\Werkzeug) : DrawingMode(#PB_2DDrawing_Transparent)
  DrawingFont(SchriftKlein\Id) : i = TextHeight("Ä") : DrawingFont(SchriftNormal\Id)
  BrZeileH = Int((TextHeight("Ä") + i) / S) + 9 : zh = Int(BrZeileH * S)
  BrListeK = IIfI(BrImHaupt(), Int(TextHeight("Ägy") / S) + 16, 0)
  h = BrListeK + (ListSize(BrListe()) + neu) * BrZeileH + 8
  BrListeY = ClampI(BrListeY, 0, MaxI(0, h - GadgetHeight(#G_BrListe)))
  y = Int((BrListeK + 4 - BrListeY) * S) : i = 0
  If neu
    RoundBox(Int(5 * S), y, OutputWidth() - Int(10 * S), zh - Int(2 * S), Int(5 * S), Int(5 * S), Farbe\Cursor)
    DrawingFont(SchriftNormal\Id) : DrawText(Int(12 * S), y + Int(3 * S), BrName(), Farbe\CursorText)
    DrawingFont(SchriftKlein\Id) : DrawText(Int(12 * S), y + zh - TextHeight("Ä") - Int(4 * S), "noch nicht gespeichert", Farbe\CursorText)
    y + zh : i = 1
  EndIf
  ForEach BrListe()
    If y > OutputHeight() : Break : EndIf
    If y + zh > 0
      da = Bool(BrListe()\Pfad = BrPfad) : fg = IIfI(da, Farbe\CursorText, Farbe\Text)
      If da Or i = BrHover : RoundBox(Int(5 * S), y, OutputWidth() - Int(10 * S), zh - Int(2 * S), Int(5 * S), Int(5 * S), IIfI(da, Farbe\Cursor, Farbe\Hover)) : EndIf
      DrawingFont(SchriftNormal\Id) : DrawText(Int(12 * S), y + Int(3 * S), LeisteTextKurz(BrListe()\Name, OutputWidth() - Int(24 * S)), fg)
      DrawingFont(SchriftKlein\Id) : d = BfDatum(BrListe()\Datum) : If da And BrGeaendert : d = "nicht gespeicherte Änderungen" : EndIf
      DrawText(Int(12 * S), y + zh - TextHeight("Ä") - Int(4 * S), LeisteTextKurz(d, OutputWidth() - Int(24 * S)), IIfI(da, fg, Farbe\WerkzeugGruppe))
    EndIf
    y + zh : i + 1
  Next
  If ListSize(BrListe()) = 0 And Not neu : DrawText(Int(12 * S), Int((BrListeK + 12) * S), "Noch keine Briefe", Farbe\WerkzeugGruppe) : EndIf
  If BrListeK                                                 ; Überschrift wie „Laufwerke“, bleibt beim Rollen stehen
    DrawingMode(#PB_2DDrawing_Default) : Box(0, 0, OutputWidth(), Int(BrListeK * S), Farbe\WerkzeugKopf) : Box(0, 0, OutputWidth(), Int(3 * S), Farbe\Akzent) : DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(IIfI(Bool(SchriftLeiste\Id <> 0), SchriftLeiste\Id, SchriftNormal\Id))
    DrawText(Int(12 * S), (Int(BrListeK * S) - TextHeight("Ä")) / 2, "Meine Briefe", Farbe\Text)
  Else
    Box(OutputWidth() - Int(S), 0, Int(S), OutputHeight(), Farbe\Trenner)
  EndIf
  StopDrawing()
EndProcedure

Procedure BrBlattZeichnen()
  Protected b, h, m.d, x.d, y.d, i, sh.d
  If Not BrOffen() Or Not BrBlatt : ProcedureReturn : EndIf
  If Not StartVectorDrawing(CanvasVectorOutput(#G_BrBlatt, #PB_Unit_Pixel)) : ProcedureReturn : EndIf
  b = VectorOutputWidth() : h = VectorOutputHeight()
  m = MinD((b - 40) / #Bs_B, 2.4 * b / MaxI(1, GadgetWidth(#G_BrBlatt)) * 96 / 72) : sh = #Bs_H * m + 20
  BrRollY = ClampI(BrRollY, 0, MaxI(0, Int(BrSeiten * sh + 20 - h)))
  VectorSourceColor(ThemaMischen(Farbe\Liste, Farbe\Text, 0.12) | $FF000000) : FillVectorOutput()
  x = Int((b - #Bs_B * m) / 2)
  For i = 1 To BrSeiten
    y = 20 + (i - 1) * sh - BrRollY
    If y > h Or y + sh < 0 : Continue : EndIf
    AddPathBox(x, y, #Bs_B * m, #Bs_H * m) : VectorSourceColor($FFFFFFFF) : FillPath()
    BsZeichnen(BrSatz(), i, BrFormat\Schrift, 0, x, y, m)
  Next
  StopVectorDrawing()
EndProcedure

Procedure BrZeichnen()
  BrKopfZeichnen() : BrListeZeichnen() : BrBlattZeichnen()
EndProcedure

Procedure.i BrBasis()                                         ; Schrift des Briefs, Größe egal
  Static Dim f.i(2)
  Protected i = BsNr(BrFormat\Schrift)
  If f(i) = 0
    CompilerIf #PB_Compiler_OS = #PB_OS_Linux
      f(i) = LoadFont(#PB_Any, StringField("Liberation Sans|Liberation Serif|Liberation Mono", i + 1, "|"), 12)
    CompilerElse
      f(i) = LoadFont(#PB_Any, StringField("Arial|Times New Roman|Courier New", i + 1, "|"), 12)
    CompilerEndIf
  EndIf
  ProcedureReturn FontID(f(i))
EndProcedure

; Das Textfeld als DIN-A4-Blatt in der Mitte der Fläche: 210 mm breit, Text 165 mm wie im Druck, höchstens 297 mm hoch (dann rollt es).
; Der Maßstab folgt der Fensterbreite; Schriftgröße und Tabs gehen mit, damit die Zeilen an denselben Stellen umbrechen.
Procedure BrBlattLegen(x.i, y.i, b.i, h.i)
  Protected m.d = ClampD((b - 28) / #Bs_B, #Br_MmKlein, #Br_MmGross), blattB, blattH, links, rechts, textB, oben = 14, neu
  m = Int(m * 50) / 50.0                                     ; kleine Stufen: beim Ziehen am Fenster nicht jeden Punkt neu setzen
  neu = Bool(Abs(BrMass - m) > 0.001) : BrMass = m : If neu : BrFormatieren() : EndIf
  m * TfRundung(#G_BrText, BrBasis(), BrFormat\Groesse * 25.4 / 72 * m)
  textB = Round((#Bs_B - #Bs_Links - #Bs_Rechts) * m, #PB_Round_Up)
  blattB = MinI(Int(#Bs_B * m), b - 4)
  If b < #Bs_B * #Br_MmKlein + 28 : oben = 2 : EndIf
  links = Int(#Bs_Links * m) : rechts = blattB - links - textB
  If rechts < Int(#Bs_Rechts * m) : links = (blattB - textB) / 2 : EndIf
  If links < 12 : links = 12 : textB = blattB - 24 : EndIf   ; schmales Fenster: hier bricht es früher um als im Druck
  rechts = MaxI(0, blattB - links - textB)
  blattH = MinI(h - oben - 2, Int(#Bs_H * m))
  ResizeGadget(#G_BrFlaeche, x, y, b, h)
  ResizeGadget(#G_BrRahmen, (b - blattB) / 2 - 1, oben - 1, blattB + 2, blattH + 2)
  ResizeGadget(#G_BrText, 1, 1, blattB, blattH)
  TfBlatt(#G_BrText, links, IIfD(Bool(textB = blattB - 24), textB, (#Bs_B - #Bs_Links - #Bs_Rechts + 0.01) * m), rechts, Int(MinD(#Bs_Oben * m, 0.1 * h)))
EndProcedure

; Legt die Teile in die Fläche x, y, b, h des Fensters. leisteB > 0: Die Liste steht links in der Seitenleiste (Höhe leisteH).
Procedure BrPlatz(x.i, y.i, b.i, h.i, leisteB.i = 0, leisteH.i = 0)
  Protected lb = IIfI(leisteB, 0, IIfI(Bool(b < 520), 140, #Br_ListeB))
  If Not BrOffen() : ProcedureReturn : EndIf
  BrX = x : BrY = y : BrB = b : BrH = h : BrLB = leisteB : BrLH = leisteH
  BrKnoepfeLegen(b)
  ResizeGadget(#G_BrKopf, x, y, b, BrKopfH)
  BrKnoepfeLegen(b)
  If leisteB : ResizeGadget(#G_BrListe, 0, 0, leisteB, MaxI(20, leisteH))
  Else : ResizeGadget(#G_BrListe, x, y + BrKopfH, lb, MaxI(20, h - BrKopfH)) : EndIf
  BrBlattLegen(x + lb, y + BrKopfH, MaxI(60, b - lb), MaxI(60, h - BrKopfH))
  ResizeGadget(#G_BrBlatt, x + lb, y + BrKopfH, MaxI(20, b - lb), MaxI(20, h - BrKopfH))
  BrZeichnen()
EndProcedure

Procedure BrNeuLegen()                                        ; Knopftexte sind breiter oder schmaler geworden
  BrPlatz(BrX, BrY, BrB, BrH, BrLB, BrLH)
EndProcedure

; Schrift, Tabs und Farben ins Textfeld; von/bis: Ausrichtung dieser Zeilen
Procedure BrFormatieren(von.i = -1, bis.i = -1, rechts.i = 0)
  Protected basis = BrBasis(), alt = BrLadend, weg, grad.d = BrFormat\Groesse * 25.4 / 72 * BrMass
  Static groesse.d, zuletzt, schrift, feld
  If basis <> zuletzt Or Abs(groesse - grad) > 0.001
    weg = schrift : schrift = TfSchriftNeu(basis, grad) : feld = 0          ; PureBasic kennt nur ganze Größen, das Blatt braucht genaue
    zuletzt = basis : groesse = grad
  EndIf
  BrLadend = #True
  If feld <> GadgetID(#G_BrText) : SetGadgetFont(#G_BrText, schrift) : feld = GadgetID(#G_BrText) : EndIf
  TfAnwenden(#G_BrText, schrift, BrFormat\Tab * BrMass, Farbe\Text, von, bis, rechts)
  If weg : TfSchriftWeg(weg) : EndIf
  BrLadend = alt
EndProcedure

Procedure BrThema()
  If Not BrOffen() : ProcedureReturn : EndIf
  SetGadgetColor(#G_BrText, #PB_Gadget_BackColor, Farbe\Liste) : SetGadgetColor(#G_BrText, #PB_Gadget_FrontColor, Farbe\Text)
  MacGadgetFaerben(#G_BrKopf, Farbe\Leiste) : MacGadgetFaerben(#G_BrListe, Farbe\Werkzeug) : MacGadgetFaerben(#G_BrBlatt, Farbe\Liste)
  SetGadgetColor(#G_BrFlaeche, #PB_Gadget_BackColor, ThemaMischen(Farbe\Liste, Farbe\Text, 0.12)) : SetGadgetColor(#G_BrRahmen, #PB_Gadget_BackColor, ThemaMischen(Farbe\Liste, Farbe\Text, 0.35))
  If BrArt = 2 : SetWindowColor(#Fenster_Briefe, Farbe\Leiste) : MacFensterFaerben(#Fenster_Briefe, Farbe\Leiste) : EndIf
  BrFormatieren() : BrNeuLegen()
EndProcedure

; --- Zustand -------------------------------------------------------------------------------------------------------------
Procedure.s BrText() : ProcedureReturn BfNorm(GetGadgetText(#G_BrText)) : EndProcedure

Procedure BrFormatHolen()                                     ; Ausrichtung aus dem Textfeld ins Format
  Protected NewMap r.i()
  TfRechtsLesen(#G_BrText, r()) : BfRechtsMerken(@BrFormat, BrText(), r())
EndProcedure

Procedure BrEntwurfWeg() : RemoveWindowTimer(#Fenster, 13) : DeleteFile(BrEntwurfDatei(), #PB_FileSystem_Force) : EndProcedure

Procedure.i BrEntwurfSichern()                                ; Zeitgeber 13: 2 s nach der letzten Änderung, und beim Beenden
  Protected e.BriefEntwurf, ok
  RemoveWindowTimer(#Fenster, 13)
  If Not BrOffen() Or Not BrGeaendert : ProcedureReturn #True : EndIf
  If Trim(ReplaceString(BrText(), #LF$, "")) = "" : DeleteFile(BrEntwurfDatei(), #PB_FileSystem_Force) : ProcedureReturn #True : EndIf
  BrFormatHolen()
  e\Pfad = BrPfad : e\Text = BrText() : e\Stand = BfStandText(@BrStand) : CopyStructure(@BrFormat, @e\Format, BriefFormat)
  ok = BfEntwurfSchreiben(BrEntwurfDatei(), @e)
  If Not ok : MeldungZeigen("Die Zwischensicherung des Briefs ließ sich nicht schreiben.", 6000) : EndIf
  ProcedureReturn ok
EndProcedure

Procedure BrAenderung(an.i)
  Protected vorher = BrGeaendert
  BrGeaendert = an
  If an : AddWindowTimer(#Fenster, 13, 2000) : EndIf
  If vorher <> an : BrTitel() : BrKopfZeichnen() : BrListeZeichnen() : EndIf
EndProcedure

Procedure BrListeNeu()
  BfListe(BrOrdner(), BrListe()) : BrHover = -1 : BrListeZeichnen()
EndProcedure

Procedure BrBlattZeigen(an.i)
  If an
    BrFormatHolen() : BrSeiten = BsSetzen(BrText(), @BrFormat, BrSatz()) : BrRollY = 0
  EndIf
  BrBlatt = an : HideGadget(#G_BrFlaeche, an) : HideGadget(#G_BrBlatt, Bool(Not an))
  BrNeuLegen() : BrFokus()
EndProcedure

Procedure BrTextSetzen(text.s)
  Protected NewMap r.i(), i, n = CountString(text, #LF$)
  BrLadend = #True
  SetGadgetText(#G_BrText, text)
  BfRechtsFinden(@BrFormat, text, r())
  BrFormatieren(0, n, #False)
  ForEach r() : i = Val(MapKey(r())) : BrFormatieren(i, i, #True) : Next
  TfRueckgaengigLeeren(#G_BrText)
  BrLadend = #False
  If BrBlatt : BrBlattZeigen(#False) : EndIf
  BrNeuLegen() : BrTitel()
EndProcedure

Procedure BrFormatNeu(art.i)                                  ; zuletzt benutzte Schrift, Größe und Tabweite
  BfVorgaben(@BrFormat)
  BrFormat\Art = art : BrFormat\Schrift = Einst\BriefSchrift : BrFormat\Groesse = Einst\BriefGroesse : BrFormat\Tab = Einst\BriefTab
  BfPruefen(@BrFormat)
EndProcedure

; --- Speichern -----------------------------------------------------------------------------------------------------------
Procedure.i BrSpeichern()                                     ; #True = steht auf der Platte
  Protected text.s = BrText(), ordner.s = BrOrdner(), name.s, pfad.s, neu.SysStat, fehler.String, e, w, *stand, ersetzen
  BrFormatHolen()
  pfad = BrPfad : If pfad <> "" : *stand = @BrStand : EndIf
  If pfad = ""
    If FileSize(ordner) <> -2 And CreateDirectory(ordner) = 0
      BrFrage("Speichern", "Der Briefordner lässt sich nicht anlegen:" + #LF$ + ordner + #LF$ + "Unter Einstellungen → Werkzeuge kannst du einen anderen wählen.", "OK") : ProcedureReturn #False
    EndIf
    name = BfNamensvorschlag(text, @BrFormat, Date())
    If Selbsttest
      If BrAntwortName <> "" : name = BrAntwortName : EndIf
    Else
      DialogOffen = #True : name = DialogName("Speichern", "Wie soll das Dokument heißen?", name) : DialogOffen = #False
    EndIf
    If LCase(Right(name, 4)) = ".txt" : name = Trim(Left(name, Len(name) - 4)) : EndIf
    name = LTrim(name, ".") : If name = "" : BrFokus() : ProcedureReturn #False : EndIf
    pfad = PfadVerbinden(ordner, name + ".txt")
  EndIf
  Repeat
    e = BfSpeichern(pfad, text, @BrFormat, *stand, @neu, @fehler, ersetzen)
    Select e
      Case #Bf_Ok : Break
      Case #Bf_Gibtsschon
        name = BfFreierName(ordner, GetFilePart(pfad, #PB_FileSystem_NoExtension))
        w = BrFrage("Speichern", "„" + GetFilePart(pfad, #PB_FileSystem_NoExtension) + "“ gibt es schon." + #LF$ + "Beide behalten speichert deinen Text als „" + name + "“." + #LF$ + "Beim Ersetzen kommt die vorhandene Fassung in den Papierkorb.", "Beide behalten", "Ersetzen", "Abbrechen")
        If w = 1 : pfad = PfadVerbinden(ordner, name + ".txt")
        ElseIf w = 2 : ersetzen = #True
        Else : BrFokus() : ProcedureReturn #False : EndIf
        *stand = 0
      Case #Bf_Geaendert
        w = BrFrage("Speichern", "„" + BrName() + "“ wurde inzwischen außerhalb dieses Fensters geändert, umbenannt oder gelöscht." + #LF$ + "Als neue Datei speichern lässt die andere Fassung, wie sie ist." + #LF$ + "Beim Ersetzen kommt sie in den Papierkorb.", "Neue Datei", "Ersetzen", "Abbrechen")
        If w = 1 : ordner = PfadEltern(pfad) : pfad = PfadVerbinden(ordner, BfFreierName(ordner, GetFilePart(pfad, #PB_FileSystem_NoExtension)) + ".txt")
        ElseIf w = 2 : ersetzen = #True
        Else : BrFokus() : ProcedureReturn #False : EndIf
        *stand = 0
      Default
        BrFrage("Speichern", "Nicht gespeichert: " + fehler\s, "OK") : ProtokollFehler("Brief speichern", fehler\s)
        ProcedureReturn #False
    EndSelect
  ForEver
  BrPfad = pfad : CopyStructure(@neu, @BrStand, SysStat)
  BrAenderung(#False) : BrEntwurfWeg() : BrListeNeu() : BrTitel() : BrKopfZeichnen()
  MeldungZeigen("Gespeichert: " + BrPfad) : AlleAktualisieren()
  BrFokus()
  ProcedureReturn #True
EndProcedure

; Vor jedem Wechsel: Ungespeichertes nie still wegwerfen. #True = weiter
Procedure.i BrFragenObWeg()
  If Not BrGeaendert Or Trim(ReplaceString(BrText(), #LF$, "")) = "" : ProcedureReturn #True : EndIf
  Select BrFrage("Briefe", "„" + BrName() + "“ hat Änderungen, die noch nicht gespeichert sind.", "Speichern", "Verwerfen", "Abbrechen")
    Case 1 : ProcedureReturn BrSpeichern()
    Case 2 : ProcedureReturn #True
  EndSelect
  BrFokus() : ProcedureReturn #False
EndProcedure

Procedure BrNeu(brief.i)
  Protected von, laenge, t.s, a
  If Not BrFragenObWeg() : ProcedureReturn : EndIf
  BrEntwurfWeg() : BrPfad = "" : BrGeaendert = #False : ClearStructure(@BrStand, SysStat) : BrFormatNeu(brief)
  If brief : t = BfVorlage(Einst\Absender, Date(), @BrFormat, @von, @laenge) : EndIf
  BrTextSetzen(t) : BrListeZeichnen()
  If brief : a = CountString(Left(t, von), #LF$) : TfZeilenWaehlen(#G_BrText, a, a + 2) : EndIf        ; Empfänger: gleich lostippen
  BrFokus()
EndProcedure

Procedure.i BrLaden(pfad.s, fragen.i = #True)
  Protected st.SysStat, fehler.String, t.s
  If fragen And Not BrFragenObWeg() : ProcedureReturn #False : EndIf
  t = BfTextLesen(pfad, @st, @fehler)
  If fehler\s <> "" : MeldungZeigen("„" + GetFilePart(pfad) + "“: " + fehler\s, 6000) : BrListeNeu() : ProcedureReturn #False : EndIf
  BrEntwurfWeg() : BrPfad = pfad : CopyStructure(@st, @BrStand, SysStat) : BrGeaendert = #False
  BrFormatNeu(#False)                                         ; ohne Formatdatei: Notiz mit den üblichen Vorgaben
  If FileSize(BfFormatPfad(pfad)) > 0 : BfFormatLaden(pfad, @BrFormat) : EndIf
  BrTextSetzen(t) : BrListeZeichnen() : BrFokus()
  ProcedureReturn #True
EndProcedure

; --- Drucken und PDF -------------------------------------------------------------------------------------------------------
Procedure.s BrPdfBauen()                                      ; Zwischen-PDF im Einstellungsordner, "" = Fehler
  Protected p.s
  BrPdfNr + 1 : p = EinstOrdner() + "brief-" + Str(SysGetpid()) + "-" + Str(BrPdfNr) + ".pdf"
  BrFormatHolen()
  If BsPdf(p, BrText(), @BrFormat) = 0 : MeldungZeigen("Das PDF ließ sich nicht erzeugen.", 6000) : DeleteFile(p) : ProcedureReturn "" : EndIf
  ProcedureReturn p
EndProcedure

Procedure BrPdfAufraeumen()                                   ; beim Start und beim Beenden
  Protected d = ExamineDirectory(#PB_Any, EinstOrdner(), "brief-*.pdf")
  If d = 0 : ProcedureReturn : EndIf
  While NextDirectoryEntry(d) : If DirectoryEntryType(d) = #PB_DirectoryEntry_File : DeleteFile(EinstOrdner() + DirectoryEntryName(d)) : EndIf : Wend
  FinishDirectory(d)
EndProcedure

Procedure.i BrFertigGenug(was.s)
  If BrFormat\Art = 0 Or Not BfPlatzhalterDrin(BrText()) : ProcedureReturn #True : EndIf
  ProcedureReturn Bool(BrFrage(was, "Im Brief stehen noch Platzhalter wie „" + #Bf_PlatzAbsender$ + "“, „" + #Bf_PlatzName$ + "“ oder „" + #Bf_PlatzBetreff$ + "“." + #LF$ + "Deinen Absender trägst du einmal unter Einstellungen → Werkzeuge ein.", "Zurück", "Trotzdem") = 2)
EndProcedure

Procedure BrDrucken()
  Protected p.s, f.String
  If Not BrFertigGenug("Drucken") : BrFokus() : ProcedureReturn : EndIf
  CompilerIf #PB_Compiler_OS <> #PB_OS_MacOS
    If BrFrage("Drucken", "„" + BrName() + "“ auf dem Standarddrucker drucken?", "Abbrechen", "Drucken") <> 2 : BrFokus() : ProcedureReturn : EndIf
  CompilerEndIf
  p = BrPdfBauen() : If p = "" Or Selbsttest : ProcedureReturn : EndIf           ; der Selbsttest druckt nie
  DialogOffen = #True : DruckStarten(#Vor_Pdf, p, 0, "", BrName(), @f, "", #True) : DialogOffen = #False
  If f\s <> "" : ProtokollFehler("Drucken", f\s) : MeldungZeigen("Drucken: " + f\s, 6000) : EndIf
  BrFokus()
EndProcedure

Procedure BrPdfSpeichern()
  Protected p.s, ziel.s, da, st.SysStat, f.s, name.s = BrName()
  If Not BrFertigGenug("Als PDF speichern") : BrFokus() : ProcedureReturn : EndIf
  If BrPfad = "" : name = BfNamensvorschlag(BrText(), @BrFormat, Date()) : EndIf
  DialogOffen = #True
  ziel = SaveFileRequester("Als PDF speichern", PfadVerbinden(IIfS(Bool(FileSize(BrOrdner()) = -2), BrOrdner(), GetUserDirectory(#PB_Directory_Documents)), name + ".pdf"), "PDF|*.pdf", 0)
  DialogOffen = #False
  If ziel <> ""
    If LCase(Right(ziel, 4)) <> ".pdf" : ziel + ".pdf" : f = "neu" : EndIf
    da = SysInfo(ziel, @st)
    If da And (f <> "" Or #PB_Compiler_OS <> #PB_OS_MacOS)      ; sonst hat macOS schon gefragt
      If BrFrage("Als PDF speichern", "„" + GetFilePart(ziel) + "“ gibt es dort schon. Ersetzen?", "Abbrechen", "Ersetzen") <> 2 : ziel = "" : EndIf
    EndIf
  EndIf
  If ziel <> "" : p = BrPdfBauen() : EndIf
  If p <> ""
    f = VsKopieStarten(p, ziel, da)
    MeldungZeigen(IIfS(Bool(f = ""), "Speichere „" + GetFilePart(ziel) + "“ …", "Nicht gespeichert: " + f), 6000)
  EndIf
  BrFokus()
EndProcedure

; --- Öffnen und Schließen --------------------------------------------------------------------------------------------------
Procedure BrFensterGroesse()
  If BrArt = 2 : BrPlatz(0, 0, WindowWidth(#Fenster_Briefe), WindowHeight(#Fenster_Briefe)) : MacJetztAnzeigen(#Fenster_Briefe) : EndIf
EndProcedure

Procedure BrFensterMerken()
  If BrArt = 2 : Einst\BriefX = WindowX(#Fenster_Briefe) : Einst\BriefY = MacFensterY(#Fenster_Briefe) : Einst\BriefB = WindowWidth(#Fenster_Briefe) : Einst\BriefH = WindowHeight(#Fenster_Briefe) : EndIf
EndProcedure

Procedure BrGadgets(b.i, h.i)
  CanvasGadget(#G_BrKopf, 0, 0, b, 40)
  CanvasGadget(#G_BrListe, 0, 40, 100, h - 40, #PB_Canvas_Keyboard)
  ContainerGadget(#G_BrFlaeche, 100, 40, b - 100, h - 40)
    ContainerGadget(#G_BrRahmen, 0, 0, b - 100, h - 40)
      EditorGadget(#G_BrText, 1, 1, b - 102, h - 42, #PB_Editor_WordWrap)
    CloseGadgetList()
  CloseGadgetList()
  CanvasGadget(#G_BrBlatt, 100, 40, b - 100, h - 40, #PB_Canvas_Keyboard) : HideGadget(#G_BrBlatt, #True)
  TfEinrichten(#G_BrText)
EndProcedure

Procedure BrFlaecheAuf(eigen.i)                               ; nur die Fläche, noch ohne Inhalt
  Protected alt, x, y, b, h, sicht.AnoRahmen, hoch, taste = #PB_Shortcut_Control
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS : taste = #PB_Shortcut_Command : CompilerEndIf
  If eigen
    b = Einst\BriefB : h = Einst\BriefH : x = Einst\BriefX : y = Einst\BriefY
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
      If b > 0 And Not MacPunktAufSchirm(x + b / 2, y + 12) : b = 0 : EndIf
    CompilerEndIf
    If b < 420 Or h < 300
      b = 1040 : h = ClampI(WindowHeight(#Fenster) - 60, 420, 860) : x = WindowX(#Fenster) + 50 : y = MacFensterY(#Fenster) + 40
      If MacSchirm(#Fenster, @sicht, @hoch) <> "" : b = MinI(b, sicht\B) : h = MinI(h, sicht\H) : x = MaxI(sicht\X, MinI(x, sicht\X + sicht\B - b)) : y = MaxI(sicht\Y, MinI(y, sicht\Y + sicht\H - h)) : EndIf
    EndIf
    If OpenWindow(#Fenster_Briefe, x, y, b, h, "Briefe", #PB_Window_SystemMenu | #PB_Window_SizeGadget | #PB_Window_MaximizeGadget, WindowID(#Fenster)) = 0 : ProcedureReturn : EndIf
    BrArt = 2
    MacFensterSetzen(#Fenster_Briefe, x, y) : FensterInsBild(#Fenster_Briefe)
    WindowBounds(#Fenster_Briefe, 420, 300, #PB_Ignore, #PB_Ignore)
    BrGadgets(b, h)
    BindEvent(#PB_Event_SizeWindow, @BrFensterGroesse(), #Fenster_Briefe)
    CompilerIf #PB_Compiler_OS <> #PB_OS_MacOS                  ; auf dem Mac gelten die Kürzel der Menüleiste in jedem Fenster
      AddKeyboardShortcut(#Fenster_Briefe, taste | #PB_Shortcut_S, #MP_VorSpeichern) : AddKeyboardShortcut(#Fenster_Briefe, taste | #PB_Shortcut_P, #MP_VorDrucken)
    CompilerEndIf
    BrFensterGroesse()
  Else
    If VsOffen() And VsAlle() : VsSchliessen() : EndIf
    If InImHaupt() : InSchliessen() : EndIf
    TeVerstecken()
    BrArt = 1
    alt = UseGadgetList(WindowID(#Fenster)) : BrGadgets(600, 400) : If alt : UseGadgetList(alt) : EndIf
    Anordnen()
  EndIf
EndProcedure

Procedure BrFlaecheZu()
  Protected art = BrArt
  BrFensterMerken() : BrArt = 0 : BrBlatt = #False
  If art = 2
    UnbindEvent(#PB_Event_SizeWindow, @BrFensterGroesse(), #Fenster_Briefe) : CloseWindow(#Fenster_Briefe)
  Else
    FreeGadget(#G_BrKopf) : FreeGadget(#G_BrListe) : FreeGadget(#G_BrFlaeche) : FreeGadget(#G_BrBlatt)
    Anordnen()
  EndIf
EndProcedure

Procedure BrOeffnen()
  Protected e.BriefEntwurf, st.SysStat
  If BrOffen() : If BrArt = 2 : SetActiveWindow(#Fenster_Briefe) : EndIf : BrFokus() : ProcedureReturn : EndIf
  If Not Einst\BriefFenster And Not OpSchliessen() : ProcedureReturn : EndIf
  BrFormatNeu(#False) : BrGeaendert = #False : BrPfad = "" : BrListeY = 0
  BfListe(BrOrdner(), BrListe())
  BrFlaecheAuf(Einst\BriefFenster) : If Not BrOffen() : ProcedureReturn : EndIf
  BrThema()
  If BfEntwurfLesen(BrEntwurfDatei(), @e)                      ; Ungespeichertes vom letzten Mal
    BrPfad = e\Pfad : BfStandLesen(e\Stand, @BrStand) : CopyStructure(@e\Format, @BrFormat, BriefFormat)
    BrTextSetzen(e\Text) : BrGeaendert = #True : BrTitel() : BrZeichnen()
    MeldungZeigen("Nicht gespeicherter Text vom letzten Mal ist wieder da.", 6000)
  ElseIf FirstElement(BrListe()) And BrLaden(BrListe()\Pfad, #False)
  Else
    BrNeu(#True)
  EndIf
  BrFokus()
EndProcedure

Procedure.i BrSchliessen()                                    ; #False = abgebrochen
  If Not BrOffen() : ProcedureReturn #True : EndIf
  If Not BrFragenObWeg() : ProcedureReturn #False : EndIf
  BrEntwurfWeg() : BrGeaendert = #False : BrPfad = ""
  BrFlaecheZu()
  If Not DialogOffen : SetActiveWindow(#Fenster) : FokusListe() : EndIf
  ProcedureReturn #True
EndProcedure

Procedure BrFensterWechseln()                                 ; Text, Format und Stand ziehen mit um
  Protected t.s = BrText(), g = BrGeaendert, neu = Bool(BrArt = 1)
  If Not neu And Not OpSchliessen() : ProcedureReturn : EndIf
  BrFormatHolen() : BrFlaecheZu()
  Einst\BriefFenster = neu
  BrFlaecheAuf(neu) : If Not BrOffen() : BrFlaecheAuf(#False) : EndIf
  BrThema() : BrTextSetzen(t) : BrGeaendert = g : BrTitel() : BrZeichnen()
  If BrArt = 1 : SetActiveWindow(#Fenster) : EndIf
  BrFokus()
EndProcedure

Procedure BrEnde()                                            ; Programmende: nichts fragen, aber nichts verlieren
  BrFensterMerken()
  If BrGeaendert : BrEntwurfSichern() : EndIf
  BrPdfAufraeumen()
EndProcedure

; --- Bedienung -------------------------------------------------------------------------------------------------------------
Procedure BrAusrichten(rechts.i)
  Protected von, bis, NewMap r.i(), i, gleich = #True
  TfAuswahlZeilen(#G_BrText, @von, @bis) : TfRechtsLesen(#G_BrText, r())
  For i = von To bis : If Bool(FindMapElement(r(), Str(i)) <> 0) <> rechts : gleich = #False : EndIf : Next
  If gleich : ProcedureReturn : EndIf
  BrFormatieren(von, bis, rechts)
  BrAenderung(#True) : BrKopfZeichnen() : BrFokus()
EndProcedure

Procedure BrAuswahlMenue(k.i)
  Protected i, w.s
  If IsMenu(#M_Briefe) : FreeMenu(#M_Briefe) : EndIf
  CreatePopupMenu(#M_Briefe)
  Select k
    Case #Br_Schrift
      For i = 0 To 2 : MenuItem(#MP_BrSchrift + i, StringField("Arial|Times New Roman|Courier New", i + 1, "|")) : Next
      SetMenuItemState(#M_Briefe, #MP_BrSchrift + BsNr(BrFormat\Schrift), #True)
    Case #Br_Groesse
      For i = 1 To 4 : w = StringField("10|11|12|14", i, "|") : MenuItem(#MP_BrGroesse + Val(w), w + " pt") : Next
      SetMenuItemState(#M_Briefe, #MP_BrGroesse + BrFormat\Groesse, #True)
    Case #Br_Tab
      For i = 1 To 4 : MenuItem(#MP_BrTab + i * 10, Str(i) + " cm") : Next
      SetMenuItemState(#M_Briefe, #MP_BrTab + BrFormat\Tab, #True)
  EndSelect
  DisplayPopupMenu(#M_Briefe, WindowID(BrFenster()))
EndProcedure

Procedure BrFormatWaehlen(m.i)
  Select m
    Case #MP_BrSchrift To #MP_BrSchrift + 2 : BrFormat\Schrift = StringField("sans|serif|mono", m - #MP_BrSchrift + 1, "|")
    Case #MP_BrGroesse To #MP_BrGroesse + 20 : BrFormat\Groesse = m - #MP_BrGroesse
    Case #MP_BrTab To #MP_BrTab + 40 : BrFormat\Tab = m - #MP_BrTab
  EndSelect
  BfPruefen(@BrFormat)
  Einst\BriefSchrift = BrFormat\Schrift : Einst\BriefGroesse = BrFormat\Groesse : Einst\BriefTab = BrFormat\Tab
  BrFormatieren() : BrAenderung(#True)
  If BrBlatt : BrBlattZeigen(#True) : Else : BrNeuLegen() : EndIf
  BrFokus()
EndProcedure

Procedure BrKnopfDruecken(i.i)
  If i < 0 Or Not BrKnopfAn(i) : ProcedureReturn : EndIf
  Select i
    Case #Br_NeuBrief : BrNeu(#True)
    Case #Br_NeuNotiz : BrNeu(#False)
    Case #Br_Speichern : BrSpeichern()
    Case #Br_Drucken : BrDrucken()
    Case #Br_Pdf : BrPdfSpeichern()
    Case #Br_Ansehen : BrBlattZeigen(Bool(Not BrBlatt))
    Case #Br_Schrift, #Br_Groesse, #Br_Tab : BrAuswahlMenue(i)
    Case #Br_Links : BrAusrichten(#False)
    Case #Br_Rechts : BrAusrichten(#True)
    Case #Br_Fenster : BrFensterWechseln()
    Case #Br_Zu : BrSchliessen()
  EndSelect
EndProcedure

Procedure BrKontextMenue()
  If IsMenu(#M_Briefe) : FreeMenu(#M_Briefe) : EndIf
  CreatePopupMenu(#M_Briefe)
  MenuItem(#MP_BrUmbenennen, "Umbenennen …") : MenuItem(#MP_BrZeigen, "Im Dateifenster zeigen") : MenuBar()
  MenuItem(#MP_BrPapierkorb, "In den Papierkorb")
  DisplayPopupMenu(#M_Briefe, WindowID(BrFenster()))
EndProcedure

Procedure BrUmbenennen()
  Protected alt.s = GetFilePart(BrKontext, #PB_FileSystem_NoExtension), name.s, neu.s, e, offen = Bool(BrKontext = BrPfad)
  If Selbsttest : name = BrAntwortName : Else : DialogOffen = #True : name = DialogName("Umbenennen", "Neuer Name:", alt) : DialogOffen = #False : EndIf
  If LCase(Right(name, 4)) = ".txt" : name = Trim(Left(name, Len(name) - 4)) : EndIf
  name = LTrim(name, ".") : If name = "" Or name = alt : BrFokus() : ProcedureReturn : EndIf
  neu = PfadVerbinden(PfadEltern(BrKontext), name + ".txt")
  e = BfUmbenennen(BrKontext, neu)
  If e : MeldungZeigen("Nicht umbenannt: " + SysFehlerText(e), 6000)
  ElseIf offen : BrPfad = neu : BrTitel() : If BrGeaendert : BrEntwurfSichern() : EndIf : EndIf
  BrListeNeu() : AlleAktualisieren() : BrFokus()
EndProcedure

Procedure BrInPapierkorb()
  Protected offen
  If BrKontext = BrPfad And Not BrFragenObWeg() : ProcedureReturn : EndIf      ; Ungespeichertes nicht still verlieren
  offen = Bool(BrKontext = BrPfad)
  If BrFrage("Papierkorb", "„" + GetFilePart(BrKontext, #PB_FileSystem_NoExtension) + "“ in den Papierkorb legen?", "Abbrechen", "Papierkorb") <> 2 : BrFokus() : ProcedureReturn : EndIf
  If Not SysInDenPapierkorb(BrKontext) : MeldungZeigen("Das ließ sich nicht in den Papierkorb legen.", 6000) : ProcedureReturn : EndIf
  If FileSize(BfFormatPfad(BrKontext)) >= 0 : SysInDenPapierkorb(BfFormatPfad(BrKontext)) : EndIf
  BrListeNeu() : AlleAktualisieren()
  If offen : BrGeaendert = #False : If FirstElement(BrListe()) : BrLaden(BrListe()\Pfad, #False) : Else : BrNeu(#True) : EndIf : EndIf
EndProcedure

Procedure BrMenue(m.i)
  Protected p.s = BrKontext
  If m = #MP_Briefe : BrOeffnen() : ProcedureReturn : EndIf
  If Not BrOffen() : ProcedureReturn : EndIf
  Select m
    Case #MP_BrUmbenennen : BrUmbenennen()
    Case #MP_BrPapierkorb : BrInPapierkorb()
    Case #MP_BrZeigen
      If BrArt = 1 And Not BrSchliessen() : ProcedureReturn : EndIf
      Gehe(Aktiv, PfadEltern(p), GetFilePart(p)) : SetActiveWindow(#Fenster) : FokusListe()
    Default : BrFormatWaehlen(m)
  EndSelect
EndProcedure

; Cmd/Strg+S und +P gehören dem Briefeditor, solange er vorn ist. #True = erledigt
Procedure.i BrKuerzel(m.i)
  If Not BrOffen() Or (BrArt = 2 And GetActiveWindow() <> #Fenster_Briefe) : ProcedureReturn #False : EndIf
  Select m
    Case #MP_VorSpeichern : BrSpeichern()
    Case #MP_VorDrucken : BrDrucken()
    Case #MP_VorOeffnen, #MP_Suchen, #MP_PfadEingabeOeffnen : If BrArt = 2 : ProcedureReturn #False : EndIf : MeldungZeigen("Erst die Briefe schließen (✕).")
    Default : ProcedureReturn #False
  EndSelect
  ProcedureReturn #True
EndProcedure

Procedure.i BrZeileBei()                                      ; Eintrag unter der Maus, -1 = keiner
  Protected y = WindowMouseY(BrFenster()) - GadgetY(#G_BrListe, #PB_Gadget_WindowCoordinate), i
  If y < BrListeK : ProcedureReturn -1 : EndIf
  y + BrListeY - BrListeK - 4 : If y < 0 : ProcedureReturn -1 : EndIf
  i = y / MaxI(1, BrZeileH)
  ProcedureReturn IIfI(Bool(i < ListSize(BrListe()) + Bool(BrPfad = "")), i, -1)
EndProcedure

Procedure.i BrEintragWaehlen(i.i)                             ; stellt BrListe() auf Zeile i, #False = der neue, noch namenlose Brief
  i - Bool(BrPfad = "")
  ProcedureReturn Bool(i >= 0 And SelectElement(BrListe(), i) <> 0)
EndProcedure

Procedure BrEreignis(g.i, typ.i)
  Protected i = -1, x, y, k
  Select g
    Case #G_BrText
      If typ = #PB_EventType_Change And Not BrLadend
        CompilerIf #PB_Compiler_OS = #PB_OS_MacOS : BrFormatieren() : CompilerElse : TfAnwenden(#G_BrText, 0, BrFormat\Tab * BrMass, 0) : CompilerEndIf
        BrAenderung(#True)
      EndIf
    Case #G_BrKopf
      Select typ
        Case #PB_EventType_MouseMove, #PB_EventType_LeftButtonDown, #PB_EventType_LeftButtonUp, #PB_EventType_MouseLeave
          x = WindowMouseX(BrFenster()) - GadgetX(g, #PB_Gadget_WindowCoordinate) : y = WindowMouseY(BrFenster()) - GadgetY(g, #PB_Gadget_WindowCoordinate)
          If typ <> #PB_EventType_MouseLeave
            For k = 0 To #Br_Knoepfe - 1 : If x >= BrF(k)\X And y >= BrF(k)\Y And x < BrF(k)\X + BrF(k)\B And y < BrF(k)\Y + BrF(k)\H : i = k : Break : EndIf : Next
          EndIf
          If i <> BrKnopfHover : BrKnopfHover = i : BrKopfZeichnen() : EndIf
          If typ = #PB_EventType_LeftButtonUp : BrKnopfDruecken(i) : EndIf
      EndSelect
    Case #G_BrListe
      Select typ
        Case #PB_EventType_MouseMove, #PB_EventType_MouseLeave
          If typ = #PB_EventType_MouseMove : i = BrZeileBei() : EndIf
          If i <> BrHover : BrHover = i : BrListeZeichnen() : EndIf
        Case #PB_EventType_LeftClick
          i = BrZeileBei() : If i >= 0 And BrEintragWaehlen(i) And BrListe()\Pfad <> BrPfad : BrLaden(BrListe()\Pfad) : EndIf
        Case #PB_EventType_RightClick
          i = BrZeileBei() : If i >= 0 And BrEintragWaehlen(i) : BrKontext = BrListe()\Pfad : BrKontextMenue() : EndIf
        Case #PB_EventType_MouseWheel
          BrListeY - GetGadgetAttribute(g, #PB_Canvas_WheelDelta) * BrZeileH : BrListeZeichnen()
      EndSelect
    Case #G_BrBlatt
      Select typ
        Case #PB_EventType_MouseWheel : BrRollY - GetGadgetAttribute(g, #PB_Canvas_WheelDelta) * 90 : BrBlattZeichnen()
        Case #PB_EventType_KeyDown
          Select GetGadgetAttribute(g, #PB_Canvas_Key)
            Case #PB_Shortcut_Escape : BrBlattZeigen(#False)
            Case #PB_Shortcut_PageDown, #PB_Shortcut_Space : BrRollY + GadgetHeight(g) : BrBlattZeichnen()
            Case #PB_Shortcut_PageUp : BrRollY - GadgetHeight(g) : BrBlattZeichnen()
            Case #PB_Shortcut_Down : BrRollY + 80 : BrBlattZeichnen()
            Case #PB_Shortcut_Up : BrRollY - 80 : BrBlattZeichnen()
          EndSelect
      EndSelect
  EndSelect
EndProcedure
