; briefsatz.pbi – setzt Briefe und Notizen auf A4-Seiten: für die Ansicht, das PDF und den Druck derselbe Satz (Claude, 22.12.2026)
; Alle Maße in Millimetern. Brief: Anschriftfeld nach DIN 5008 Form B, passt in den Fensterumschlag (DIN lang).
; Nur im Hauptthread. Braucht brief.pbi.
EnableExplicit

#Bs_B = 210.0
#Bs_H = 297.0
#Bs_Links = 25.0
#Bs_Rechts = 20.0
#Bs_Oben = 20.0
#Bs_Unten = 20.0
#Bs_AnschriftY = 62.7        ; erste Zeile des Empfängers
#Bs_TextY = 98.5             ; ab hier der Brieftext
#Bs_Zeile = 1.2              ; Zeilenabstand als Vielfaches der Schriftgröße

Structure SatzTeil
  Seite.i
  X.d
  Y.d                        ; Oberkante der Zeile
  G.d                        ; Schriftgröße in mm
  Text.s
EndStructure

Global Dim BsSchrift.i(2), BsMassBild.i

Procedure.i BsNr(schrift.s)
  ProcedureReturn IIfI(Bool(schrift = "serif"), 1, IIfI(Bool(schrift = "mono"), 2, 0))
EndProcedure

Procedure.i BsSchriftId(schrift.s)
  Protected i = BsNr(schrift), n.s
  If BsSchrift(i) = 0
    CompilerIf #PB_Compiler_OS = #PB_OS_Linux
      n = StringField("Liberation Sans|Liberation Serif|Liberation Mono", i + 1, "|")        ; gleiche Zeichenbreiten wie auf dem Mac
    CompilerElse
      n = StringField("Arial|Times New Roman|Courier New", i + 1, "|")
    CompilerEndIf
    BsSchrift(i) = LoadFont(#PB_Any, n, 11)
  EndIf
  ProcedureReturn FontID(BsSchrift(i))
EndProcedure

; Stellt die Schrift in echter Größe ein. PureBasic nimmt die Größe unter Linux mal 96/72, darum wird an einer Ziffer nachgemessen
; (sie ist in Arial 0,556, in Times 0,5 und in Courier 0,6 mal so breit wie die Schrift hoch).
Procedure BsSetzeSchrift(schrift.s, mm.d)
  Protected id = BsSchriftId(schrift), soll.d, ist.d
  Static Dim faktor.d(2)
  If faktor(BsNr(schrift)) = 0
    soll = 0.55615 : If schrift = "serif" : soll = 0.5 : ElseIf schrift = "mono" : soll = 0.6001 : EndIf
    VectorFont(id, 10) : ist = VectorTextWidth("0000000000") / 100
    faktor(BsNr(schrift)) = IIfD(Bool(ist > 0), soll / ist, 1)
    If Abs(faktor(BsNr(schrift)) - 1) < 0.02 : faktor(BsNr(schrift)) = 1 : EndIf
  EndIf
  VectorFont(id, mm * faktor(BsNr(schrift)))
EndProcedure

; Setzt eine Zeile des Texts mit Umbruch und Tabs; *y wandert weiter. unten: bis hier darf Text stehen.
Procedure BsAbsatz(List s.SatzTeil(), zeile.s, rechts.i, g.d, tab.d, *y.Double, *seite.Integer, x0.d, breite.d, unten.d)
  Protected h.d = g * #Bs_Zeile, wort.s, i = 1, n = Len(zeile), x.d = 0, w.d, start, c.s, *erstes, k, stueck.s, lauf.s, laufX.d, leer.d = VectorTextWidth("n n") - VectorTextWidth("nn")
  Protected ende.d, NewList r.SatzTeil(), fertig
  Repeat                                                   ; je Durchgang eine gedruckte Zeile
    ClearList(r()) : x = 0 : lauf = "" : laufX = 0 : fertig = #True
    While i <= n
      c = Mid(zeile, i, 1)
      If c = #TAB$
        If lauf <> "" : AddElement(r()) : r()\X = laufX : r()\Text = lauf : lauf = "" : EndIf
        x = (Int(x / tab + 0.0001) + 1) * tab : laufX = x : i + 1
        If x >= breite : fertig = #False : Break : EndIf
        Continue
      EndIf
      start = i
      If c = " "
        While i <= n And Mid(zeile, i, 1) = " " : i + 1 : Wend
        w = leer * (i - start)
        If x + w >= breite And i <= n : x = breite : Else : x + w : EndIf                 ; Leerzeichen am Zeilenende dürfen überstehen
        lauf + Mid(zeile, start, i - start)
        Continue
      EndIf
      While i <= n And Mid(zeile, i, 1) <> " " And Mid(zeile, i, 1) <> #TAB$ : i + 1 : Wend
      wort = Mid(zeile, start, i - start)
      If Trim(lauf) = "" : w = VectorTextWidth(wort) : Else : w = laufX + VectorTextWidth(lauf + wort) - x : EndIf      ; im Zusammenhang messen: Buchstaben rücken auch über Leerzeichen zusammen
      If x + w <= breite + 0.01 : lauf + wort : x + w : Continue : EndIf
      If x > 0 : i = start : fertig = #False : Break : EndIf    ; Wort in die nächste Zeile
      k = Len(wort)                                        ; ein Wort breiter als das Blatt: hart trennen
      While k > 1 And VectorTextWidth(Left(wort, k)) > breite : k - 1 : Wend
      If k > 1 And Asc(Mid(wort, k, 1)) >= $D800 And Asc(Mid(wort, k, 1)) <= $DBFF : k - 1 : EndIf      ; kein halbes Emoji
      lauf = Left(wort, k) : i = start + k : fertig = Bool(i > n) : Break
    Wend
    If lauf <> "" : AddElement(r()) : r()\X = laufX : r()\Text = lauf : EndIf
    If *y\d + h > unten + 0.01 : *seite\i + 1 : *y\d = #Bs_Oben : EndIf
    If rechts And LastElement(r())
      ende = r()\X + VectorTextWidth(RTrim(r()\Text))
      ForEach r() : r()\X + MaxD(0, breite - ende) : Next
    EndIf
    ForEach r()
      If Trim(r()\Text) = "" : Continue : EndIf
      AddElement(s()) : s()\Seite = *seite\i : s()\X = x0 + r()\X : s()\Y = *y\d : s()\G = g : s()\Text = RTrim(r()\Text)
    Next
    *y\d + h
    If Not fertig : While i <= n And Mid(zeile, i, 1) = " " : i + 1 : Wend : EndIf         ; Leerzeichen am Umbruch fallen weg
  Until fertig Or i > n
EndProcedure

; Ergebnis: s() mit allen Textstücken, Rückgabe = Seitenzahl
Procedure.i BsSetzen(text.s, *f.BriefFormat, List s.SatzTeil())
  Protected NewList z.s(), NewMap rechts.i(), g.d = *f\Groesse * 25.4 / 72, y.d, seite = 1, i, absBis, empVon, empBis, rest, ag.d = g, breite.d = #Bs_B - #Bs_Links - #Bs_Rechts, klein.s, unten.d = #Bs_H - #Bs_Unten
  ClearList(s())
  If BsMassBild = 0 : BsMassBild = CreateImage(#PB_Any, 16, 16, 32) : EndIf
  BfZeilen(text, z()) : BfRechtsFinden(*f, text, rechts())
  If Not StartVectorDrawing(ImageVectorOutput(BsMassBild, #PB_Unit_Millimeter)) : ProcedureReturn 0 : EndIf
  If *f\Art = 1
    BfTeile(z(), rechts(), @absBis, @empVon, @empBis, @rest)
    BsSetzeSchrift(*f\Schrift, g)
    Repeat                                                 ; Absender oben; passt er nicht über das Anschriftfeld, wird er kleiner
      y = #Bs_Oben : seite = 1 : klein = "" : ClearList(s()) : BsSetzeSchrift(*f\Schrift, ag)
      ForEach z()
        If ListIndex(z()) > absBis : Break : EndIf
        If Trim(z()) = "" : Continue : EndIf
        If klein <> "" : klein + " · " : EndIf
        klein + Trim(z())
        BsAbsatz(s(), z(), Bool(FindMapElement(rechts(), Str(ListIndex(z()))) <> 0), ag, *f\Tab, @y, @seite, #Bs_Links, breite, unten)
      Next
      ag * 0.92
    Until (y <= #Bs_AnschriftY - 6 And seite = 1) Or ag < 1
    seite = 1 : BsSetzeSchrift(*f\Schrift, g)
    y = #Bs_AnschriftY
    If empVon >= 0
      SelectElement(z(), empVon)
      Repeat
        BsAbsatz(s(), z(), #False, g, *f\Tab, @y, @seite, #Bs_Links, 80, unten)
      Until ListIndex(z()) >= empBis Or NextElement(z()) = 0
      BsSetzeSchrift(*f\Schrift, 7 * 25.4 / 72)            ; Absenderzeile im Fenster, klein über dem Empfänger
      While klein <> "" And VectorTextWidth(klein) > 80 : klein = Left(klein, Len(klein) - 1) : Wend
      If klein <> "" : AddElement(s()) : s()\Seite = 1 : s()\X = #Bs_Links : s()\Y = #Bs_AnschriftY - 5 : s()\G = 7 * 25.4 / 72 : s()\Text = klein : EndIf
      BsSetzeSchrift(*f\Schrift, g)
    EndIf
    y = MaxD(#Bs_TextY, y + g)
  Else
    y = #Bs_Oben : BsSetzeSchrift(*f\Schrift, g)
  EndIf
  ForEach z()
    If ListIndex(z()) >= rest : BsAbsatz(s(), z(), Bool(FindMapElement(rechts(), Str(ListIndex(z()))) <> 0), g, *f\Tab, @y, @seite, #Bs_Links, breite, unten) : EndIf
  Next
  StopVectorDrawing()
  ; Leerzeilen am Ende erzeugen keine leeren Blätter
  seite = 1 : ForEach s() : seite = MaxI(seite, s()\Seite) : Next
  ProcedureReturn seite
EndProcedure

; Zeichnet eine Seite in die laufende Vektorausgabe (Koordinaten in mm; x, y, m = Lage und Maßstab)
Procedure BsZeichnen(List s.SatzTeil(), seite.i, schrift.s, farbe.i, x.d = 0, y.d = 0, m.d = 1)
  Protected g.d = -1
  VectorSourceColor(farbe | $FF000000)
  ForEach s()
    If s()\Seite <> seite : Continue : EndIf
    If s()\G <> g : g = s()\G : BsSetzeSchrift(schrift, g * m) : EndIf
    MovePathCursor(x + s()\X * m, y + s()\Y * m) : DrawVectorText(s()\Text)
  Next
EndProcedure

; Schreibt das PDF an einen Zwischenort im Zielordner. Rückgabe Seitenzahl, 0 = Fehler
Procedure.i BsPdf(datei.s, text.s, *f.BriefFormat)
  Protected NewList s.SatzTeil(), seiten = BsSetzen(text, *f, s()), i
  If seiten = 0 : ProcedureReturn 0 : EndIf
  If Not StartVectorDrawing(PdfVectorOutput(datei, #Bs_B, #Bs_H, #PB_Unit_Millimeter)) : ProcedureReturn 0 : EndIf
  For i = 1 To seiten
    If i > 1 : NewVectorPage() : EndIf
    BsZeichnen(s(), i, *f\Schrift, 0)
  Next
  StopVectorDrawing()
  ProcedureReturn IIfI(Bool(FileSize(datei) > 0), seiten, 0)
EndProcedure
