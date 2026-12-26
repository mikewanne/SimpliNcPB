; svg.pbi – schätzt vor dem Malen, wie viel Arbeit in einem SVG steckt (Claude, 26.12.2026)
; Warum: Ein <use> kann auf eine Gruppe zeigen, in der wieder zehn <use> stehen, und so weiter. Neun Ebenen in 1 KB Text sind eine Milliarde
; Rechtecke; auf dem Mac malte NSImage daran ohne Ende (librsvg bricht selbst ab). Gezählt werden alle Elemente, verwiesene so oft, wie sie
; vorkommen. Verweise im Kreis und Entitys, die Elemente verstecken, gelten als zu viel. Nicht erkannt: Verweise in <style>-Regeln.
;   SvgAufwand(*p, n)      Zahl der Elemente, höchstens #Svg_Grenze + 1 (= zu viel). Jeder Thread; kein Bild, keine Datei
;   SvgZuViel(pfad)        #True = nicht malen
EnableExplicit

#Svg_Grenze = 1000000
#Svg_Verweiser$ = "|use|pattern|feimage|textpath|mask|clippath|filter|marker|lineargradient|radialgradient|"

Structure SvgKnoten                  ; ein Element mit id, samt allem darin, was keine eigene id hat
  Kosten.q
  Offen.i                            ; Verweise, deren Ziel noch nicht gezählt ist
  Rein.i                             ; erste Kante, die hierher zeigt (0 = keine)
EndStructure
Structure SvgKante
  Von.i
  Weiter.i
EndStructure

Procedure.i SvgAufwand(*p, n.i)
  Protected Dim K.SvgKnoten(1023), Dim E.SvgKante(1023), Dim Stapel.i(255), Dim Schlange.i(0)
  Protected NewMap Nr.i()
  Protected kn = 1, en, tief, *a.Ascii = *p, *ende = *p + n, *m, *w, q, zu, tag.s, name.s, wert.s, id.s, von, ziel, i, j, x, fertig, kopf, c
  Protected NewList Ziele.s()
  If *p = 0 Or n <= 0 : ProcedureReturn 0 : EndIf
  If n >= 2 And ((PeekA(*p) = $FF And PeekA(*p + 1) = $FE) Or (PeekA(*p) = $FE And PeekA(*p + 1) = $FF)) : ProcedureReturn #Svg_Grenze + 1 : EndIf      ; UTF-16
  ; Knoten 1 = das ganze Bild
  While *a < *ende
    If *a\a <> '<' : *a + 1 : Continue : EndIf
    *m = *a + 1 : If *m >= *ende : Break : EndIf
    c = PeekA(*m)
    If c = '!' Or c = '?'
      If c = '?' : wert = "?>" : ElseIf *ende - *a >= 4 And PeekA(*a + 2) = '-' And PeekA(*a + 3) = '-' : wert = "-->" : ElseIf *ende - *a >= 9 And PeekA(*a + 2) = '[' : wert = "]]>" : Else : wert = "" : EndIf
      If wert <> ""
        x = Len(wert) : *a + 2
        While *a + x <= *ende : If PeekA(*a) = Asc(wert) And PeekS(*a, x, #PB_Ascii) = wert : Break : EndIf : *a + 1 : Wend
        *a + x : Continue
      EndIf
      ; <!DOCTYPE … [ <!ENTITY …> ]>: harmlos sind nur Texte ohne Elemente, Verweise und weitere Entitys (Adobe kürzt so Namensräume ab)
      *w = *a : tief = 0 : q = 0
      While *a < *ende
        c = *a\a
        If q
          If c = q : q = 0 : ElseIf c = '<' Or c = '&' Or c = '%' Or (c = '#' And PeekA(*a - 1) = q) : ProcedureReturn #Svg_Grenze + 1 : EndIf
        ElseIf c = 34 Or c = 39 : q = c : ElseIf c = '[' : tief + 1 : ElseIf c = ']' : tief - 1 : ElseIf c = '>' And tief <= 0 : *a + 1 : Break : EndIf
        *a + 1
      Wend
      tief = 0 : Continue
    EndIf
    If c = '/'
      If tief > 0 : tief - 1 : EndIf
      While *a < *ende And *a\a <> '>' : *a + 1 : Wend
      *a + 1 : Continue
    EndIf
    ; Element: Name, dann Eigenschaften
    *a = *m : While *a < *ende And *a\a > 32 And *a\a <> '>' And *a\a <> '/' : *a + 1 : Wend
    If *a - *m > 60 Or *a = *m : Continue : EndIf
    tag = LCase(PeekS(*m, *a - *m, #PB_UTF8 | #PB_ByteLength)) : If FindString(tag, ":") : tag = StringField(tag, 2, ":") : EndIf
    zu = #False : id = "" : ClearList(Ziele())
    While *a < *ende And *a\a <> '>'
      If *a\a <= 32 : *a + 1 : Continue : EndIf
      If *a\a = '/' : zu = #True : *a + 1 : Continue : EndIf
      zu = #False : *m = *a
      While *a < *ende And *a\a <> '=' And *a\a <> '>' And *a\a > 32 : *a + 1 : Wend
      name = "" : If *a - *m < 40 : name = LCase(PeekS(*m, *a - *m, #PB_UTF8 | #PB_ByteLength)) : EndIf
      While *a < *ende And *a\a <= 32 : *a + 1 : Wend
      If *a >= *ende Or *a\a <> '=' : Continue : EndIf
      *a + 1 : While *a < *ende And *a\a <= 32 : *a + 1 : Wend
      If *a >= *ende Or (*a\a <> 34 And *a\a <> 39) : Continue : EndIf
      q = *a\a : *a + 1 : *m = *a
      While *a < *ende And *a\a <> q : *a + 1 : Wend
      x = *a - *m : *a + 1
      Select name
        Case "id", "xml:id" : If x > 0 And x < 2000 : id = PeekS(*m, x, #PB_UTF8 | #PB_ByteLength) : EndIf
        Case "href", "xlink:href"
          If x > 0 And x < 2000 And FindString(#Svg_Verweiser$, "|" + tag + "|")
            wert = Trim(PeekS(*m, x, #PB_UTF8 | #PB_ByteLength))
            If Asc(wert) = '&' : ProcedureReturn #Svg_Grenze + 1 : EndIf                 ; „&#35;a“ ist auch „#a“
            If Asc(wert) = '#' : AddElement(Ziele()) : Ziele() = Mid(wert, 2) : EndIf
          EndIf
        Default                                                 ; fill="url(#a)", style="clip-path:url('#b')"
          *w = *m
          While *w + 5 < *m + x
            If (PeekA(*w) | 32) = 'u' And PeekA(*w + 3) = '(' And (PeekA(*w + 1) | 32) = 'r' And (PeekA(*w + 2) | 32) = 'l'
              *w + 4 : While *w < *m + x And (PeekA(*w) <= 39) And PeekA(*w) <> '#' And PeekA(*w) <> '&' : *w + 1 : Wend
              If *w < *m + x And PeekA(*w) = '&' And PeekA(*w + 1) = '#' : ProcedureReturn #Svg_Grenze + 1 : EndIf
              If *w < *m + x And PeekA(*w) = '&' : While *w < *m + x And PeekA(*w) <> '#' And PeekA(*w) <> ')' : *w + 1 : Wend : EndIf      ; url(&quot;#a&quot;)
              If *w < *m + x And PeekA(*w) = '#'
                i = *w + 1 : *w = i : While *w < *m + x And PeekA(*w) <> ')' And PeekA(*w) <> 34 And PeekA(*w) <> 39 And PeekA(*w) <> '&' : *w + 1 : Wend
                If *w > i And *w - i < 2000 : AddElement(Ziele()) : Ziele() = Trim(PeekS(i, *w - i, #PB_UTF8 | #PB_ByteLength)) : EndIf
              EndIf
            Else : *w + 1 : EndIf
          Wend
      EndSelect
    Wend
    *a + 1
    von = 1 : If tief > 0 : von = Stapel(tief) : EndIf
    x = von
    If id <> ""
      If FindMapElement(Nr(), id) : x = Nr() : Else : kn + 1 : x = kn : Nr(id) = x : If kn > ArraySize(K()) : ReDim K(kn * 2) : EndIf : EndIf
      If x <> von : AddElement(Ziele()) : Ziele() = Chr(1) + Str(x) : EndIf      ; steht darin
    EndIf
    K(x)\Kosten + 1
    ForEach Ziele()
      If Asc(Ziele()) = 1 : i = von : ziel = Val(Mid(Ziele(), 2))
      Else
        i = x
        If FindMapElement(Nr(), Ziele()) : ziel = Nr() : Else : kn + 1 : ziel = kn : Nr(Ziele()) = ziel : If kn > ArraySize(K()) : ReDim K(kn * 2) : EndIf : EndIf
      EndIf
      en + 1 : If en > ArraySize(E()) : ReDim E(en * 2) : EndIf
      E(en)\Von = i : E(en)\Weiter = K(ziel)\Rein : K(ziel)\Rein = en : K(i)\Offen + 1
    Next
    If Not zu : tief + 1 : If tief > ArraySize(Stapel()) : ReDim Stapel(tief * 2) : EndIf : Stapel(tief) = x : EndIf
  Wend
  ; Von innen nach außen zusammenzählen. Bleibt etwas übrig, drehen sich Verweise im Kreis
  ReDim Schlange(kn) : j = 0
  For i = 1 To kn : If K(i)\Offen = 0 : Schlange(j) = i : j + 1 : EndIf : Next
  While kopf < j
    x = Schlange(kopf) : kopf + 1 : fertig + 1 : i = K(x)\Rein
    While i
      von = E(i)\Von : K(von)\Kosten = MinI(#Svg_Grenze + 1, K(von)\Kosten + K(x)\Kosten) : K(von)\Offen - 1
      If K(von)\Offen = 0 : Schlange(j) = von : j + 1 : EndIf
      i = E(i)\Weiter
    Wend
  Wend
  If fertig < kn : ProcedureReturn #Svg_Grenze + 1 : EndIf
  ProcedureReturn MinI(#Svg_Grenze + 1, K(1)\Kosten)
EndProcedure

Procedure.i SvgZuViel(pfad.s)
  Protected f = ReadFile(#PB_Any, pfad), n, *p, viel = #True
  If f = 0 : ProcedureReturn #True : EndIf
  n = Lof(f)
  If n > 0 : *p = AllocateMemory(n + 8) : EndIf
  If *p : viel = Bool(ReadData(f, *p, n) <> n Or SvgAufwand(*p, n) > #Svg_Grenze) : FreeMemory(*p) : EndIf
  CloseFile(f) : ProcedureReturn viel
EndProcedure
