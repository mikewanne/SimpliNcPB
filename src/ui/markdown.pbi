; markdown.pbi – zerlegtes Markdown (kern/markdown.pbi) umbrechen und zeichnen (Claude, 23.12.2026)
; Nur Hauptthread. MzSatz() und MzMalen() laufen zwischen StartDrawing und StopDrawing, MzSchriftenLaden() davor.
; Der Satz rechnet mit Zeichenbreiten aus einer Tabelle (schnell, auch bei 1 MB Text); gezeichnet wird nur, was zu sehen ist.
;
;   MzSchriftenLaden() / MzSchriftenWeg()     Schriften nach Thema und Größe, erst beim ersten Markdown
;   MzSatz(*d, breite, s)                     umbrechen, Rückgabe: Höhe in Pixeln
;   MzMalen(x, y, oben, unten)                y = Lage des Dokumentanfangs, darf negativ sein
;   MzLinkBei(mx, my), MzLinkZiel(i)          Link unter der Maus (Canvas-Pixel)
;   MzMarkeY(anker)                           Höhe einer Überschrift im Dokument, -1 = gibt es nicht
EnableExplicit

Enumeration
  #MzF_Normal
  #MzF_Fett
  #MzF_Kursiv
  #MzF_FettKursiv
  #MzF_Fest
  #MzF_Titel1
  #MzF_Titel2
  #MzF_Titel3
  #MzF_Titel4
EndEnumeration
Enumeration
  #MzA_Text
  #MzA_Kasten                      ; Hintergrund eines Code-Blocks
  #MzA_Linie                       ; Trennlinie
  #MzA_Balken                      ; links neben Zitaten
  #MzA_Marke                       ; Punkt, Nummer oder Kästchen
  #MzA_Kopf                        ; Kopfzeile einer Tabelle
  #MzA_Gitter
EndEnumeration
#Mz_Tab = 592                      ; Zeichen mit fester Tabelle (Latein), der Rest über eine Map

Structure MzStueck
  Art.i
  X.i
  Y.i
  B.i
  H.i
  *Z.MdZelle
  *Block.MdBlock
  Start.i
  Laenge.i
  Grund.i                          ; Grundschrift #MzF_*
EndStructure
Structure MzLink
  X.i
  Y.i
  B.i
  H.i
  Ziel.s
EndStructure
Structure MzUmbruch
  Start.i
  Laenge.i
  B.i
EndStructure

Global Dim MzFont.Schrift(#MzF_Titel4), Dim MzFuss.d(#MzF_Titel4), MzGeladen.i       ; MzFuss: Anteil der Grundlinie an der Texthöhe
Global Dim MzBreiten.f(#MzF_Titel4, #Mz_Tab), NewMap MzBreitenRest.f(), MzBreitenS.d
Global Dim MzStuecke.MzStueck(63), MzZahl.i
Global Dim MzUm.MzUmbruch(63), MzUmZahl.i
Global Dim MzHoehe.i(#MzF_Titel4), MzS.d = 1.0
Global NewList MzLinks.MzLink()
#Mz_Luft = 3                       ; Punkte links und rechts im Kästchen um Code mitten im Text
Global *MzDok.MdDokument, MzDokB.i = -1, MzDokH.i           ; wofür zuletzt umbrochen wurde

Procedure MzVergessen()                                     ; Dokument ist weg oder neu
  *MzDok = 0 : MzDokB = -1 : MzZahl = 0 : ClearList(MzLinks())
  If ArraySize(MzStuecke()) > 4096 : ReDim MzStuecke(63) : EndIf
EndProcedure

Procedure MzSchriftenWeg()
  Protected i
  For i = 0 To #MzF_Titel4 : SchriftFreigeben(@MzFont(i)) : Next
  MzGeladen = #False : MzDokB = -1
EndProcedure

Procedure MzBreitenWeg()
  Protected i, k
  For i = 0 To #MzF_Titel4 : For k = 0 To #Mz_Tab : MzBreiten(i, k) = -1 : Next : Next
  ClearMap(MzBreitenRest())
EndProcedure

Procedure MzSchriftenLaden()
  Protected i, b, x, y, h, name.s = Einst\SchriftName, fest.s = "Monospace", p = SchriftPunkte + 1, unten
  If MzGeladen : ProcedureReturn : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS : fest = "Menlo" : CompilerEndIf
  SchriftLaden(@MzFont(#MzF_Normal), name, p) : SchriftLaden(@MzFont(#MzF_Fett), name, p, #True)
  SchriftLaden(@MzFont(#MzF_Kursiv), name, p, #False, #True) : SchriftLaden(@MzFont(#MzF_FettKursiv), name, p, #True, #True)
  SchriftLaden(@MzFont(#MzF_Fest), fest, p - 1)
  SchriftLaden(@MzFont(#MzF_Titel1), name, p * 17 / 10, #True) : SchriftLaden(@MzFont(#MzF_Titel2), name, p * 14 / 10, #True)
  SchriftLaden(@MzFont(#MzF_Titel3), name, p * 12 / 10, #True) : SchriftLaden(@MzFont(#MzF_Titel4), name, p, #True)
  For i = 0 To #MzF_Titel4                                  ; Grundlinie nachmessen: unterste Bildzeile eines „H“
    MzFuss(i) = 0.8 : b = CreateImage(#PB_Any, 120, 120, 24, RGB(255, 255, 255))
    If b
      If StartDrawing(ImageOutput(b))
        DrawingFont(MzFont(i)\Id) : h = TextHeight("H") : DrawingMode(#PB_2DDrawing_Transparent) : DrawText(4, 0, "H", RGB(0, 0, 0)) : unten = -1
        For y = MinI(119, h) To 0 Step -1
          For x = 0 To 60 : If Red(Point(x, y)) < 128 : unten = y + 1 : Break : EndIf : Next
          If unten >= 0 : Break : EndIf
        Next
        If unten > 0 And h > 0 : MzFuss(i) = unten / h : EndIf
        StopDrawing()
      EndIf
      FreeImage(b)
    EndIf
  Next
  MzBreitenWeg() : MzGeladen = #True : MzDokB = -1
EndProcedure

; --- Messen ----------------------------------------------------------------------------------------------------------
Procedure.i MzSchriftFuer(grund.i, bits.i)
  If grund >= #MzF_Fest : ProcedureReturn grund : EndIf
  If bits & #MdS_Code : ProcedureReturn #MzF_Fest : EndIf
  If grund = #MzF_Fett : bits | #MdS_Fett : EndIf
  If bits & #MdS_Fett And bits & #MdS_Kursiv : ProcedureReturn #MzF_FettKursiv : EndIf
  If bits & #MdS_Fett : ProcedureReturn #MzF_Fett : EndIf
  If bits & #MdS_Kursiv : ProcedureReturn #MzF_Kursiv : EndIf
  ProcedureReturn #MzF_Normal
EndProcedure

Procedure.f MzZeichenB(f.i, c.i)
  Protected k.s, b.f
  If c < #Mz_Tab
    b = MzBreiten(f, c) : If b >= 0 : ProcedureReturn b : EndIf
    DrawingFont(MzFont(f)\Id) : b = TextWidth(LSet("", 20, Chr(c))) / 20
    MzBreiten(f, c) = b : ProcedureReturn b
  EndIf
  If (c >= $DC00 And c <= $DFFF) Or (c >= $200B And c <= $200F) Or (c >= $FE00 And c <= $FE0F) : ProcedureReturn 0 : EndIf
  If c >= $D800 And c <= $DBFF : c = $D800 : EndIf
  k = Str(f * 65536 + c)
  If FindMapElement(MzBreitenRest(), k) : ProcedureReturn MzBreitenRest() : EndIf
  DrawingFont(MzFont(f)\Id)
  If c = $D800 : b = TextWidth("😀") : Else : b = TextWidth(LSet("", 10, Chr(c))) / 10 : EndIf
  MzBreitenRest(k) = b
  ProcedureReturn b
EndProcedure

Procedure MzUmAn(start.i, laenge.i, b.f)
  If MzUmZahl > ArraySize(MzUm()) : ReDim MzUm(MzUmZahl * 2 + 64) : EndIf
  MzUm(MzUmZahl)\Start = start : MzUm(MzUmZahl)\Laenge = laenge : MzUm(MzUmZahl)\B = Round(b, #PB_Round_Up) : MzUmZahl + 1
EndProcedure

; Zerlegt den Text einer Zelle in Zeilen (MzUm). Bevorzugt an Leerzeichen, sonst hinter / - _ . , und zuletzt mitten im Wort.
Procedure MzUmbrechen(*z.MdZelle, grund.i, breite.i)
  Protected *p.Unicode = @*z\Text, i, c, start, leer = -1, weich = -1, x.f, w.f, vorLeer.f, nachLeer.f, vorWeich.f, f, stilAb = -1, stilBis = -1, da
  MzUmZahl = 0
  If *p = 0 : MzUmAn(0, 0, 0) : ProcedureReturn : EndIf
  ResetList(*z\Stile()) : da = NextElement(*z\Stile()) : f = MzSchriftFuer(grund, 0)
  If da : stilAb = *z\Stile()\Start : stilBis = stilAb + *z\Stile()\Laenge : EndIf
  Repeat
    c = *p\u
    If c = 0 : MzUmAn(start, i - start, x) : Break : EndIf
    If i = stilBis
      f = MzSchriftFuer(grund, 0) : da = NextElement(*z\Stile()) : stilAb = -1 : stilBis = -1
      If da : stilAb = *z\Stile()\Start : stilBis = stilAb + *z\Stile()\Laenge : EndIf
    EndIf
    If i = stilAb : f = MzSchriftFuer(grund, *z\Stile()\Bits) : EndIf
    If c = 10
      MzUmAn(start, i - start, x) : start = i + 1 : x = 0 : leer = -1 : weich = -1
    Else
      w = MzZeichenB(f, c)
      If da : If *z\Stile()\Bits & #MdS_Code And i >= stilAb And stilAb >= 0 : w + (Bool(i = stilAb) + Bool(i = stilBis - 1)) * Int(#Mz_Luft * MzS) : EndIf : EndIf
      If x + w > breite And i > start And c <> 32 And w > 0
        If leer > start
          MzUmAn(start, leer - start, vorLeer) : start = leer + 1 : x - nachLeer : vorWeich - nachLeer
          If weich <= start : weich = -1 : EndIf
        ElseIf weich > start
          MzUmAn(start, weich - start, vorWeich) : start = weich : x - vorWeich : weich = -1
        Else
          MzUmAn(start, i - start, x) : start = i : x = 0 : weich = -1
        EndIf
        leer = -1
      EndIf
      If c = 32
        leer = i : vorLeer = x : x + w : nachLeer = x
      Else
        x + w
        If c = '/' Or c = '-' Or c = '_' Or c = '.' Or c = ',' : weich = i + 1 : vorWeich = x : EndIf
      EndIf
    EndIf
    i + 1 : *p + 2
  ForEver
EndProcedure

Procedure.i MzNatur(*z.MdZelle, grund.i)                      ; Breite ohne Umbruch
  Protected i, b
  MzUmbrechen(*z, grund, 1000000000)
  For i = 0 To MzUmZahl - 1 : b = MaxI(b, MzUm(i)\B) : Next
  ProcedureReturn b
EndProcedure

; --- Satz ------------------------------------------------------------------------------------------------------------
Procedure.i MzNeu(art.i, *b.MdBlock, x.i, y.i, b.i, h.i)
  If MzZahl > ArraySize(MzStuecke()) : ReDim MzStuecke(MzZahl * 2 + 64) : EndIf
  With MzStuecke(MzZahl)
    \Art = art : \Block = *b : \X = x : \Y = y : \B = b : \H = h : \Z = 0 : \Start = 0 : \Laenge = 0 : \Grund = #MzF_Normal
  EndWith
  MzZahl + 1
  ProcedureReturn MzZahl - 1
EndProcedure

; Die Zeilen aus MzUm als Textstücke, Rückgabe: Höhe
Procedure.i MzZeilen(*b.MdBlock, *z.MdZelle, grund.i, x.i, y.i, b.i, zeileH.i, richtung.s = "l")
  Protected i, n, xx
  For i = 0 To MzUmZahl - 1
    xx = x
    If richtung = "r" : xx = x + b - MzUm(i)\B : ElseIf richtung = "c" : xx = x + (b - MzUm(i)\B) / 2 : EndIf
    If MzUm(i)\Laenge
      n = MzNeu(#MzA_Text, *b, MaxI(x, xx), y, MzUm(i)\B, zeileH)
      MzStuecke(n)\Z = *z : MzStuecke(n)\Start = MzUm(i)\Start : MzStuecke(n)\Laenge = MzUm(i)\Laenge : MzStuecke(n)\Grund = grund
    EndIf
    y + zeileH
  Next
  ProcedureReturn MzUmZahl * zeileH
EndProcedure

Procedure.i MzTabelle(*b.MdBlock, x.i, y.i, spalte.i, platz.i, mitte.i)
  Protected n = *b\Spalten, s, r, gesamt, rest, offen, teil, geaendert, hoehe, hz, oben, xx, zeileH = MzHoehe(#MzF_Normal) * 5 / 4, rand = Int(9 * MzS), luft = Int(5 * MzS), kopf, g
  Protected Dim natur.i(n), Dim breite.i(n), i
  If n < 1 : ProcedureReturn 0 : EndIf
  ForEach *b\Zellen()
    natur(s) = MaxI(natur(s), MzNatur(@*b\Zellen(), IIfI(Bool(r = 0), #MzF_Fett, #MzF_Normal)) + 2 * rand + 1)
    s + 1 : If s = n : s = 0 : r + 1 : EndIf
  Next
  For s = 0 To n - 1 : gesamt + natur(s) : Next
  rest = MinI(platz, MaxI(spalte, spalte * 3 / 2))
  If gesamt <= rest
    For s = 0 To n - 1 : breite(s) = natur(s) : Next
  Else                                                        ; schmale Spalten behalten ihre Breite, die übrigen teilen sich den Rest
    gesamt = rest : offen = n
    Repeat
      geaendert = #False : teil = rest / MaxI(1, offen)
      For s = 0 To n - 1
        If breite(s) = 0 And natur(s) <= teil : breite(s) = natur(s) : rest - natur(s) : offen - 1 : geaendert = #True : EndIf
      Next
    Until Not geaendert
    For s = 0 To n - 1 : If breite(s) = 0 : breite(s) = MaxI(2 * rand + Int(12 * MzS), rest / MaxI(1, offen)) : EndIf : Next
    gesamt = 0 : For s = 0 To n - 1 : gesamt + breite(s) : Next
  EndIf
  If mitte And gesamt > spalte : x = MaxI(0, (platz - gesamt) / 2) : EndIf
  oben = y : kopf = MzNeu(#MzA_Kopf, *b, x, y, gesamt, 0) : MzNeu(#MzA_Gitter, *b, x, y, gesamt, 1)
  s = 0 : r = 0 : xx = x
  ForEach *b\Zellen()
    MzUmbrechen(@*b\Zellen(), IIfI(Bool(r = 0), #MzF_Fett, #MzF_Normal), breite(s) - 2 * rand)
    hz = MzZeilen(*b, @*b\Zellen(), IIfI(Bool(r = 0), #MzF_Fett, #MzF_Normal), xx + rand, y + luft, breite(s) - 2 * rand, zeileH, Mid(*b\Ausrichtung, s + 1, 1))
    hoehe = MaxI(hoehe, hz + 2 * luft)
    xx + breite(s) : s + 1
    If s = n
      If r = 0 : MzStuecke(kopf)\H = hoehe : EndIf
      y + hoehe : MzNeu(#MzA_Gitter, *b, x, y, gesamt, 1) : s = 0 : r + 1 : xx = x : hoehe = 0
    EndIf
  Next
  xx = x
  For s = 0 To n : MzNeu(#MzA_Gitter, *b, xx, oben, 1, y - oben + 1) : If s < n : xx + breite(s) : EndIf : Next
  ProcedureReturn y - oben
EndProcedure

Procedure.i MzSatz(*d.MdDokument, breite.i, s.d)
  Protected spalte, links, x, y, b, k, i, n, grund, zeileH, stufe, *b.MdBlock, vorArt = -1, vorTiefe, vorZitat, luft, zitatAb, mitte, zitatStufe, em, oben, xz
  If *d = *MzDok And breite = MzDokB And s = MzS And s = MzBreitenS : ProcedureReturn MzDokH : EndIf
  MzS = s : If s <> MzBreitenS : MzBreitenWeg() : MzBreitenS = s : EndIf
  For i = 0 To #MzF_Titel4 : DrawingFont(MzFont(i)\Id) : MzHoehe(i) = TextHeight("Äg") : Next
  MzZahl = 0 : em = MzHoehe(#MzF_Normal) : stufe = em * 3 / 2 : zitatStufe = em
  spalte = MinI(breite, Int(MzZeichenB(#MzF_Normal, 'n') * 96))            ; längere Zeilen liest das Auge schlecht
  links = (breite - spalte) / 2
  ForEach *d\Bloecke()
    *b = @*d\Bloecke()
    x = links + *b\Tiefe * stufe + *b\Zitat * zitatStufe : b = MaxI(em * 4, spalte - (x - links))
    mitte = Bool(*b\Tiefe = 0 And *b\Zitat = 0)
    grund = #MzF_Normal : zeileH = em * 13 / 10
    ; Abstand nach oben
    luft = em * 3 / 4
    If *b\Marke <> "" And vorTiefe And vorArt = #Md_Absatz : luft = em / 6 : EndIf
    If *b\Art = #Md_Titel
      grund = IIfI(Bool(*b\Ebene <= 3), #MzF_Titel1 + *b\Ebene - 1, #MzF_Titel4) : zeileH = MzHoehe(grund) * 6 / 5
      luft = em * IIfI(Bool(*b\Ebene <= 2), 7, 5) / 4
    ElseIf vorArt = #Md_Titel : luft = em / 2 : EndIf
    If vorArt = -1 : luft = 0 : EndIf
    ; Zitatbalken laufen durch, solange das Zitat weitergeht
    y + luft
    oben = y
    Select *b\Art
      Case #Md_Absatz, #Md_Titel
        FirstElement(*b\Zellen())
        MzUmbrechen(@*b\Zellen(), grund, b) : y + MzZeilen(*b, @*b\Zellen(), grund, x, y, b, zeileH)
        If *b\Art = #Md_Titel And *b\Ebene <= 2 And mitte : y + em / 5 : MzNeu(#MzA_Linie, *b, x, y, b, MaxI(1, Int(s))) : y + MaxI(1, Int(s)) : EndIf
      Case #Md_Code
        FirstElement(*b\Zellen()) : k = Int(10 * s)
        i = MzNatur(@*b\Zellen(), #MzF_Fest) + 2 * k
        If i > b
          If mitte : b = MinI(breite, i) : x = MinI(links, (breite - b) / 2) : Else : b = MinI(breite - x, i) : EndIf
        EndIf
        n = MzNeu(#MzA_Kasten, *b, x, y, b, 0)
        MzUmbrechen(@*b\Zellen(), #MzF_Fest, b - 2 * k)
        y + k + MzZeilen(*b, @*b\Zellen(), #MzF_Fest, x + k, y + k, b, MzHoehe(#MzF_Fest) * 6 / 5) + k
        MzStuecke(n)\H = y - MzStuecke(n)\Y
      Case #Md_Linie
        MzNeu(#MzA_Linie, *b, x, y + em / 4, b, MaxI(1, Int(2 * s))) : y + em / 2
      Case #Md_Tabelle
        y + MzTabelle(*b, x, y, b, IIfI(mitte, breite, breite - x), mitte)
    EndSelect
    If *b\Marke <> "" : MzNeu(#MzA_Marke, *b, x - stufe, oben, stufe, zeileH) : EndIf
    xz = links + *b\ZitatBasis * stufe
    For i = 0 To *b\Zitat - 1
      zitatAb = oben : If i < vorZitat : zitatAb - luft : EndIf
      MzNeu(#MzA_Balken, *b, xz + i * zitatStufe, zitatAb, MaxI(2, Int(3 * s)), y - zitatAb)
    Next
    vorArt = *b\Art : vorTiefe = *b\Tiefe : vorZitat = *b\Zitat
  Next
  *MzDok = *d : MzDokB = breite : MzDokH = y + em
  ProcedureReturn MzDokH
EndProcedure

; --- Zeichnen --------------------------------------------------------------------------------------------------------
Procedure MzLaufMalen(t.s, f.i, bits.i, ziel.s, *x.Integer, y.i, zeileH.i, grundlinie.i, ton.i)
  Protected b, luft, h = MzHoehe(f), oben = grundlinie - Int(h * MzFuss(f)), dick = MaxI(1, Int(MzS)), u
  DrawingFont(MzFont(f)\Id) : b = TextWidth(t)
  If bits & #MdS_Code
    luft = Int(#Mz_Luft * MzS)
    RoundBox(*x\i, y + Int(MzS), b + 2 * luft, zeileH - Int(2 * MzS), Int(4 * MzS), Int(4 * MzS), ThemaMischen(Farbe\Liste, Farbe\Text, 0.13))
    *x\i + luft
  EndIf
  If bits & #MdS_Link : ton = Farbe\Akzent : EndIf
  DrawText(*x\i, oben, t, ton)
  If bits & #MdS_Link
    Box(*x\i, grundlinie + Int(2 * MzS), b, dick, ThemaMischen(Farbe\Liste, ton, 0.6))
    LastElement(MzLinks()) : AddElement(MzLinks())
    MzLinks()\X = *x\i : MzLinks()\Y = y : MzLinks()\B = b : MzLinks()\H = zeileH : MzLinks()\Ziel = ziel
  EndIf
  If bits & #MdS_Durch : u = grundlinie - Int(h * 0.22) : Box(*x\i, u, b, dick, ton) : EndIf
  *x\i + b + luft
EndProcedure

Procedure MzTextMalen(*s.MzStueck, x.i, y.i, ton.i)
  Protected *z.MdZelle = *s\Z, pos = *s\Start, ende = *s\Start + *s\Laenge, ab, bis, grundlinie, *t = @*z\Text
  grundlinie = y + (*s\H - MzHoehe(*s\Grund)) / 2 + Int(MzHoehe(*s\Grund) * MzFuss(*s\Grund))
  ForEach *z\Stile()
    ab = *z\Stile()\Start : bis = ab + *z\Stile()\Laenge
    If bis <= pos : Continue : EndIf
    If ab >= ende : Break : EndIf
    ab = MaxI(ab, pos) : bis = MinI(bis, ende)
    If ab > pos : MzLaufMalen(PeekS(*t + pos * 2, ab - pos), MzSchriftFuer(*s\Grund, 0), 0, "", @x, y, *s\H, grundlinie, ton) : EndIf
    MzLaufMalen(PeekS(*t + ab * 2, bis - ab), MzSchriftFuer(*s\Grund, *z\Stile()\Bits), *z\Stile()\Bits, *z\Stile()\Ziel, @x, y, *s\H, grundlinie, ton)
    pos = bis
  Next
  If pos < ende : MzLaufMalen(PeekS(*t + pos * 2, ende - pos), MzSchriftFuer(*s\Grund, 0), 0, "", @x, y, *s\H, grundlinie, ton) : EndIf
EndProcedure

Procedure MzMarkeMalen(*s.MzStueck, x.i, y.i)
  Protected g, m.s = *s\Block\Marke, r, k, dick, rechts = x + *s\B - Int(8 * MzS), a, b
  Select m
    Case "•"
      r = MaxI(2, Int(2.6 * MzS)) : If *s\Block\Tiefe % 2 = 0 : DrawingMode(#PB_2DDrawing_Outlined) : EndIf
      Circle(rechts - r, y + *s\H / 2, r, Farbe\Akzent) : DrawingMode(#PB_2DDrawing_Transparent)
    Case "☐", "☑"
      k = MzHoehe(#MzF_Normal) * 7 / 10 : dick = MaxI(1, Int(1.5 * MzS)) : a = rechts - k + Int(2 * MzS) : b = y + (*s\H - k) / 2
      RoundBox(a, b, k, k, Int(3 * MzS), Int(3 * MzS), IIfI(Bool(m = "☑"), Farbe\Akzent, Farbe\TextGedimmt))
      If m = "☑"
        For g = 0 To dick
          LineXY(a + k * 22 / 100, b + k / 2 + g, a + k * 42 / 100, b + k * 70 / 100 + g, Farbe\Liste)
          LineXY(a + k * 42 / 100, b + k * 70 / 100 + g, a + k * 78 / 100, b + k * 26 / 100 + g, Farbe\Liste)
        Next
      Else
        RoundBox(a + dick, b + dick, k - 2 * dick, k - 2 * dick, Int(2 * MzS), Int(2 * MzS), Farbe\Liste)
      EndIf
    Default
      DrawingFont(MzFont(#MzF_Normal)\Id)
      DrawText(rechts + Int(2 * MzS) - TextWidth(m), y + (*s\H - MzHoehe(#MzF_Normal)) / 2, m, Farbe\Akzent)
  EndSelect
EndProcedure

Procedure MzMalen(x.i, y.i, oben.i, unten.i)
  Protected i, yy, *s.MzStueck, linie = ThemaMischen(Farbe\Liste, Farbe\TextGedimmt, 0.45), kasten = ThemaMischen(Farbe\Liste, Farbe\Text, 0.08), f
  ClearList(MzLinks())
  For i = 0 To MzZahl - 1
    *s = @MzStuecke(i) : yy = y + *s\Y
    If yy > unten Or yy + *s\H < oben : Continue : EndIf
    Select *s\Art
      Case #MzA_Text
        f = Farbe\Datei : If *s\Grund >= #MzF_Titel1 Or *s\Grund = #MzF_Fett : f = Farbe\Text : ElseIf *s\Block\Zitat : f = ThemaMischen(Farbe\Datei, Farbe\TextGedimmt, 0.5) : EndIf
        MzTextMalen(*s, x + *s\X, yy, f)
      Case #MzA_Kasten : RoundBox(x + *s\X, yy, *s\B, *s\H, Int(6 * MzS), Int(6 * MzS), kasten)
      Case #MzA_Kopf : Box(x + *s\X, yy, *s\B, *s\H, ThemaMischen(Farbe\Liste, Farbe\Text, 0.13))
      Case #MzA_Linie : Box(x + *s\X, yy, *s\B, *s\H, linie)
      Case #MzA_Gitter : Box(x + *s\X, yy, MaxI(*s\B, Int(MzS)), MaxI(*s\H, Int(MzS)), linie)
      Case #MzA_Balken : Box(x + *s\X, yy, *s\B, *s\H, Farbe\Akzent)
      Case #MzA_Marke : MzMarkeMalen(*s, x + *s\X, yy)
    EndSelect
  Next
EndProcedure

; --- Links -----------------------------------------------------------------------------------------------------------
Procedure.i MzLinkBei(mx.i, my.i)
  ForEach MzLinks()
    If mx >= MzLinks()\X And mx < MzLinks()\X + MzLinks()\B And my >= MzLinks()\Y And my < MzLinks()\Y + MzLinks()\H : ProcedureReturn ListIndex(MzLinks()) : EndIf
  Next
  ProcedureReturn -1
EndProcedure

Procedure.s MzLinkZiel(i.i)
  If i < 0 Or i >= ListSize(MzLinks()) : ProcedureReturn "" : EndIf
  SelectElement(MzLinks(), i)
  ProcedureReturn MzLinks()\Ziel
EndProcedure

Procedure.i MzMarkeY(anker.s)
  Protected i, NewMap zahl.i(), a.s, *vor
  anker = LCase(URLDecoder(LTrim(anker, "#"), #PB_UTF8))
  For i = 0 To MzZahl - 1
    If MzStuecke(i)\Art = #MzA_Text And MzStuecke(i)\Block\Art = #Md_Titel And MzStuecke(i)\Block <> *vor
      *vor = MzStuecke(i)\Block : a = MdAnker(MzStuecke(i)\Z\Text)
      If FindMapElement(zahl(), a) : zahl() + 1 : a + "-" + Str(zahl()) : Else : zahl(a) = 0 : EndIf      ; gleiche Überschriften zählt GitHub durch
      If a = anker : ProcedureReturn MzStuecke(i)\Y : EndIf
    EndIf
  Next
  ProcedureReturn -1
EndProcedure
