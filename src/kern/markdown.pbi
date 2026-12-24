; markdown.pbi – Markdown in Blöcke und Auszeichnungen zerlegen (Claude, 23.12.2026; ohne Oberfläche, ohne globalen Zustand)
; Läuft im Thread der Vorschau. Gezeichnet wird in src/ui/markdown.pbi. Kein HTML, kein Browser: Es wird nie etwas geladen oder ausgeführt.
;
;   MdLesen(text, *d.MdDokument)              Text mit LF → *d\Bloecke()
;   MdZielArt(ziel) / MdZielPfad(ziel, ordner)   wohin ein Link führt
;   MdAnker(titel)                            Sprungmarke einer Überschrift wie auf GitHub
;
; Kann: Überschriften, fett, kursiv, durchgestrichen, Code, Links (auch [text][marke] und nackte Adressen), Listen und Aufgaben,
; Zitate mit Hinweis-Kästen, Tabellen, Code-Blöcke, Trennlinien, das übliche HTML in READMEs (Tags fallen weg, <br>, <b>, <a>, <img> zählen).
; Bilder erscheinen als Link „Bild: …“. Fußnoten bleiben Text.
EnableExplicit

Enumeration
  #Md_Absatz
  #Md_Titel
  #Md_Code
  #Md_Linie
  #Md_Tabelle
EndEnumeration
#MdS_Fett = 1
#MdS_Kursiv = 2
#MdS_Code = 4
#MdS_Durch = 8
#MdS_Link = 16
#MdS_Weg = 128                     ; nur intern: verbrauchtes Sternchen
#Md_MaxTiefe = 12
Enumeration
  #MdZ_Nichts                      ; unbekanntes Schema (file:, javascript:, eigene): wird nie geöffnet
  #MdZ_Netz
  #MdZ_Marke
  #MdZ_Datei
EndEnumeration

Structure MdStil
  Start.i
  Laenge.i
  Bits.i
  Ziel.s
EndStructure
Structure MdZelle
  Text.s                           ; ohne Markdown-Zeichen; LF = harter Umbruch
  List Stile.MdStil()              ; nur ausgezeichnete Stellen, aufsteigend, ohne Überlappung
EndStructure
Structure MdBlock
  Art.i
  Ebene.i                          ; Überschrift 1–6
  Tiefe.i                          ; Listentiefe, 0 = keine Liste
  Zitat.i                          ; Zitattiefe
  ZitatBasis.i                     ; Listentiefe, in der das Zitat steht
  Marke.s                          ; „•“, „3.“, „☐“, „☑“ – nur beim ersten Block eines Punkts
  Spalten.i
  Ausrichtung.s                    ; je Spalte l, c oder r
  List Zellen.MdZelle()            ; Text: genau eine; Tabelle: Zeile für Zeile, Kopf zuerst
EndStructure
Structure MdDokument
  List Bloecke.MdBlock()
EndStructure
Structure MdTrenner
  Zeichen.i
  Stelle.i
  Anzahl.i
  Auf.i
  Zu.i
  Vorn.i                           ; vorn bzw. hinten schon verbraucht
  Hinten.i
EndStructure
Structure MdLauf
  *D.MdDokument
  Tiefe.i
  Zitat.i
  Basis.i
  Marke.s
  *P                               ; offener Absatz (Unicode)
  PLen.i
  PLetzte.i                        ; Beginn seiner letzten Zeile
  Array Inhalt.i(#Md_MaxTiefe + 1)
  Array Nummer.i(#Md_MaxTiefe + 1) ; letzte Nummer je Tiefe, -1 = dort läuft keine nummerierte Liste
  Map Refs.s()
EndStructure

#Md_Tags$ = "|a|b|strong|i|em|code|kbd|tt|samp|var|s|del|strike|ins|u|sub|sup|br|hr|p|div|span|img|h1|h2|h3|h4|h5|h6|ul|ol|li|dl|dt|dd|table|thead|tbody|tfoot|tr|td|th|caption|colgroup|col|details|summary|center|font|small|big|mark|pre|blockquote|picture|source|video|audio|iframe|figure|figcaption|section|article|header|footer|nav|main|abbr|q|cite|"

; --- Zeichen ---------------------------------------------------------------------------------------------------------
Procedure.i MdLeer(c.i)
  ProcedureReturn Bool(c = 0 Or c = 32 Or c = 10 Or c = 160)
EndProcedure
Procedure.i MdAscSatz(c.i)
  ProcedureReturn Bool((c >= 33 And c <= 47) Or (c >= 58 And c <= 64) Or (c >= 91 And c <= 96) Or (c >= 123 And c <= 126))
EndProcedure
Procedure.i MdSatz(c.i)
  ProcedureReturn Bool(MdAscSatz(c) Or (c >= $A1 And c <= $BF) Or (c >= $2010 And c <= $205E) Or (c >= $3001 And c <= $3003))
EndProcedure
Procedure.i MdWort(c.i)
  ProcedureReturn Bool((c >= '0' And c <= '9') Or (c >= 'a' And c <= 'z') Or (c >= 'A' And c <= 'Z') Or (c > 191 And Not MdSatz(c)))
EndProcedure
Procedure.i MdBuchstabe(c.i)
  ProcedureReturn Bool((c >= 'a' And c <= 'z') Or (c >= 'A' And c <= 'Z'))
EndProcedure
Procedure.i MdLauflaenge(*q, i.i, n.i, c.i)                       ; wie oft steht c ab i hintereinander?
  Protected k
  While i + k < n And PeekU(*q + (i + k) * 2) = c : k + 1 : Wend
  ProcedureReturn k
EndProcedure

; „&amp;“ ab i. Rückgabe: Zeichen (0 = keins), *nach = Stelle dahinter
Procedure.i MdEntitaet(*q, i.i, n.i, *nach.Integer)
  Protected j = i + 1, name.s, c
  While j < n And j - i < 12 And PeekU(*q + j * 2) <> ';' : j + 1 : Wend
  If j >= n Or PeekU(*q + j * 2) <> ';' : ProcedureReturn 0 : EndIf
  name = PeekS(*q + (i + 1) * 2, j - i - 1) : *nach\i = j + 1
  If Left(name, 1) = "#"
    If LCase(Mid(name, 2, 1)) = "x" : c = Val("$" + Mid(name, 3)) : Else : c = Val(Mid(name, 2)) : EndIf
    If c < 32 Or c > $FFFF Or (c >= $D800 And c <= $DFFF) : ProcedureReturn 0 : EndIf
    ProcedureReturn c
  EndIf
  Select name
    Case "amp" : ProcedureReturn '&'
    Case "lt" : ProcedureReturn '<'
    Case "gt" : ProcedureReturn '>'
    Case "quot" : ProcedureReturn 34
    Case "apos" : ProcedureReturn 39
    Case "nbsp" : ProcedureReturn 160
    Case "copy" : ProcedureReturn 169
    Case "reg" : ProcedureReturn 174
    Case "trade" : ProcedureReturn $2122
    Case "mdash" : ProcedureReturn $2014
    Case "ndash" : ProcedureReturn $2013
    Case "hellip" : ProcedureReturn $2026
    Case "middot" : ProcedureReturn 183
    Case "bull" : ProcedureReturn $2022
    Case "rarr" : ProcedureReturn $2192
    Case "larr" : ProcedureReturn $2190
    Case "times" : ProcedureReturn 215
    Case "euro" : ProcedureReturn $20AC
    Case "auml" : ProcedureReturn 'ä'
    Case "ouml" : ProcedureReturn 'ö'
    Case "uuml" : ProcedureReturn 'ü'
    Case "Auml" : ProcedureReturn 'Ä'
    Case "Ouml" : ProcedureReturn 'Ö'
    Case "Uuml" : ProcedureReturn 'Ü'
    Case "szlig" : ProcedureReturn 'ß'
  EndSelect
  ProcedureReturn 0
EndProcedure

; --- Links und Tags --------------------------------------------------------------------------------------------------
Procedure.s MdOhneRueckstrich(t.s)
  Protected i, aus.s
  If FindString(t, "\") = 0 : ProcedureReturn t : EndIf
  For i = 1 To Len(t)
    If Mid(t, i, 1) = "\" And MdAscSatz(Asc(Mid(t, i + 1, 1))) : i + 1 : EndIf
    aus + Mid(t, i, 1)
  Next
  ProcedureReturn aus
EndProcedure

; Link ab „[“ an Stelle i. *ende = „]“ des Textes, *nach = erste Stelle hinter dem Link. *budget begrenzt die Sucharbeit je Absatz.
Procedure.i MdLink(*q, i.i, n.i, Map refs.s(), *ende.Integer, *nach.Integer, *ziel.String, *budget.Integer)
  Protected tiefe = 1, j = i + 1, c, k, p, start, klammer, t.s, m
  While j < n And *budget\i > 0
    *budget\i - 1
    c = PeekU(*q + j * 2)
    If c = '\' : j + 2 : Continue : EndIf
    If c = '`'                                                    ; Klammern in Code zählen nicht
      k = MdLauflaenge(*q, j, n, '`') : m = j + k
      While m < n And *budget\i > 0
        If PeekU(*q + m * 2) = '`'
          p = MdLauflaenge(*q, m, n, '`') : If p = k : Break : EndIf
          m + p
        Else
          m + 1
        EndIf
        *budget\i - 1
      Wend
      If m < n And p = k : j = m + k : Else : j + k : EndIf
      p = 0 : Continue
    EndIf
    If c = '[' : tiefe + 1 : ElseIf c = ']' : tiefe - 1 : If tiefe = 0 : Break : EndIf : EndIf
    j + 1
  Wend
  If tiefe Or j >= n : ProcedureReturn #False : EndIf
  *ende\i = j
  c = 0 : If j + 1 < n : c = PeekU(*q + (j + 1) * 2) : EndIf
  If c = '('
    p = j + 2
    While p < n And MdLeer(PeekU(*q + p * 2)) : p + 1 : Wend
    If p < n And PeekU(*q + p * 2) = '<'
      start = p + 1 : p + 1
      While p < n And PeekU(*q + p * 2) <> '>' And PeekU(*q + p * 2) <> 10 : p + 1 : Wend
      t = PeekS(*q + start * 2, p - start) : If p < n : p + 1 : EndIf
    Else
      start = p
      While p < n
        c = PeekU(*q + p * 2)
        If MdLeer(c) : Break : EndIf
        If c = '\' And p + 1 < n : p + 2 : Continue : EndIf
        If c = '(' : klammer + 1 : ElseIf c = ')' : If klammer = 0 : Break : EndIf : klammer - 1 : EndIf
        p + 1
      Wend
      If p > n : p = n : EndIf
      t = PeekS(*q + start * 2, p - start)
    EndIf
    While p < n And MdLeer(PeekU(*q + p * 2)) : p + 1 : Wend
    If p < n
      c = PeekU(*q + p * 2)
      If c = 34 Or c = 39 Or c = '('                              ; Titel überlesen
        If c = '(' : c = ')' : EndIf
        p + 1 : While p < n And PeekU(*q + p * 2) <> c : p + 1 : Wend
        p + 1 : While p < n And MdLeer(PeekU(*q + p * 2)) : p + 1 : Wend
      EndIf
    EndIf
    If p < n
      If PeekU(*q + p * 2) = ')' : *nach\i = p + 1 : *ziel\s = MdOhneRueckstrich(t) : ProcedureReturn #True : EndIf
    EndIf
  EndIf
  t = PeekS(*q + (i + 1) * 2, j - i - 1) : *nach\i = j + 1
  If c = '[' And PeekU(*q + (j + 1) * 2) = '['
    p = j + 2 : While p < n And PeekU(*q + p * 2) <> ']' : p + 1 : Wend
    If p >= n : ProcedureReturn #False : EndIf
    If p > j + 2 : t = PeekS(*q + (j + 2) * 2, p - j - 2) : EndIf
    *nach\i = p + 1
  EndIf
  If Len(t) > 300 : ProcedureReturn #False : EndIf
  If FindMapElement(refs(), LCase(Trim(t))) : *ziel\s = refs() : ProcedureReturn #True : EndIf
  ProcedureReturn #False
EndProcedure

; Bekanntes HTML-Tag ab „<“. Rückgabe: Name klein, mit „/“ davor beim Schließen; "" = keins (dann ist es Text, etwa „List<String>“).
Procedure.s MdTag(*q, i.i, n.i, *nach.Integer, *attr.String)
  Protected j = i + 1, zu.s, start, name.s, c, zitat
  If j < n And PeekU(*q + j * 2) = '/' : zu = "/" : j + 1 : EndIf
  start = j
  While j < n And (MdBuchstabe(PeekU(*q + j * 2)) Or (j > start And PeekU(*q + j * 2) >= '0' And PeekU(*q + j * 2) <= '9')) : j + 1 : Wend
  If j = start Or j - start > 12 Or j >= n : ProcedureReturn "" : EndIf
  c = PeekU(*q + j * 2) : If c <> '>' And c <> '/' And Not MdLeer(c) : ProcedureReturn "" : EndIf
  name = LCase(PeekS(*q + start * 2, j - start))
  If FindString(#Md_Tags$, "|" + name + "|") = 0 : ProcedureReturn "" : EndIf
  start = j
  While j < n And j - i < 4000
    c = PeekU(*q + j * 2)
    If zitat : If c = zitat : zitat = 0 : EndIf
    ElseIf c = 34 Or c = 39 : zitat = c
    ElseIf c = '>' : *nach\i = j + 1 : *attr\s = PeekS(*q + start * 2, j - start) : ProcedureReturn zu + name : EndIf
    j + 1
  Wend
  ProcedureReturn ""
EndProcedure

Procedure.s MdAttribut(attr.s, name.s)
  Protected p = FindString(attr, name + "=", 1, #PB_String_NoCase), c.s, e
  While p > 1 And MdWort(Asc(Mid(attr, p - 1, 1))) : p = FindString(attr, name + "=", p + 1, #PB_String_NoCase) : Wend      ; „data-src=“ ist nicht „src=“ mit Wortzeichen davor
  If p = 0 : ProcedureReturn "" : EndIf
  p + Len(name) + 1 : c = Mid(attr, p, 1)
  If c = Chr(34) Or c = "'" : e = FindString(attr, c, p + 1) : If e = 0 : e = Len(attr) + 1 : EndIf : ProcedureReturn Mid(attr, p + 1, e - p - 1) : EndIf
  ProcedureReturn StringField(Mid(attr, p), 1, " ")
EndProcedure

; --- Auszeichnungen im Text ------------------------------------------------------------------------------------------
; Jedes Zeichen geht hier durch: Die Schranke steht darum nur hier, was nicht mehr passt, fällt weg
Macro MdAus(c)
  If m < platz : PokeU(*aus + m * 2, c) : PokeA(*bit + m, bits) : PokeL(*zl + m * 4, akt) : m + 1 : EndIf
EndMacro
Macro MdAusText(t)
  tx = t : For tj = 1 To Len(tx) : MdAus(Asc(Mid(tx, tj, 1))) : Next
EndMacro

Procedure.s MdBildName(alt.s, quelle.s)
  alt = Trim(ReplaceString(alt, #LF$, " "))
  If alt = "" : alt = GetFilePart(StringField(quelle, 1, "?")) : EndIf
  ProcedureReturn alt
EndProcedure

Procedure MdInline(roh.s, *z.MdZelle, Map refs.s())
  Protected n = Len(roh), *q = @roh, *aus, *bit, *zl, m, i, j, k, c, d, bits, akt, linkEnde = -1, linkNach, nach, ende, ziel.String, attr.String
  Protected tx.s, tj, t.s, budget = 6 * n + 2000, vorher, links, rechts, tz, x, y, nimm, o, von, bis, start, letzteBits, letztesZiel, platz = n * 3 + 1400
  Protected Dim keinEnde.b(32), NewList ziele.s(), Dim tr.MdTrenner(15)
  ClearList(*z\Stile()) : *z\Text = ""
  If n = 0 : ProcedureReturn : EndIf
  *aus = AllocateMemory(platz * 2 + 2) : *bit = AllocateMemory(platz + 2) : *zl = AllocateMemory(platz * 4 + 4)
  If *aus And *bit And *zl
    While i < n And m < platz - 600
      If i = linkEnde : i = linkNach : linkEnde = -1 : akt = 0 : bits & ~#MdS_Link : Continue : EndIf
      c = PeekU(*q + i * 2)
      Select c
        Case '\'
          d = 0 : If i + 1 < n : d = PeekU(*q + (i + 1) * 2) : EndIf
          If d = 10
            MdAus(10) : i + 2 : While i < n And PeekU(*q + i * 2) = 32 : i + 1 : Wend
          ElseIf MdAscSatz(d) : MdAus(d) : i + 2
          Else : MdAus(c) : i + 1 : EndIf
          Continue
        Case '`'
          k = MdLauflaenge(*q, i, n, '`') : j = i + k : ende = -1
          If k <= 32 And keinEnde(MinI(k, 32)) = 0
            While j < n
              If PeekU(*q + j * 2) = '`'
                d = MdLauflaenge(*q, j, n, '`') : If d = k : ende = j : Break : EndIf
                j + d
              Else
                j + 1
              EndIf
            Wend
            If ende < 0 : keinEnde(k) = 1 : EndIf
          EndIf
          If ende < 0
            For j = 1 To k : MdAus(c) : Next : i + k
          Else
            t = ReplaceString(PeekS(*q + (i + k) * 2, ende - i - k), #LF$, " ")
            If Len(t) > 2 And Left(t, 1) = " " And Right(t, 1) = " " And Trim(t) <> "" : t = Mid(t, 2, Len(t) - 2) : EndIf
            x = bits : bits | #MdS_Code
            If m + Len(t) < platz : For j = 0 To Len(t) - 1 : d = PeekU(@t + j * 2) : MdAus(d) : Next : EndIf
            bits = x : i = ende + k
          EndIf
          Continue
        Case '*', '_', '~'
          k = MdLauflaenge(*q, i, n, c)
          vorher = 32 : If i > 0 : vorher = PeekU(*q + (i - 1) * 2) : EndIf
          d = 32 : If i + k < n : d = PeekU(*q + (i + k) * 2) : EndIf
          links = Bool(Not MdLeer(d) And (Not MdSatz(d) Or MdLeer(vorher) Or MdSatz(vorher)))
          rechts = Bool(Not MdLeer(vorher) And (Not MdSatz(vorher) Or MdLeer(d) Or MdSatz(d)))
          If tz > ArraySize(tr()) : ReDim tr(tz * 2) : EndIf
          tr(tz)\Zeichen = c : tr(tz)\Stelle = m : tr(tz)\Anzahl = k : tr(tz)\Vorn = 0 : tr(tz)\Hinten = 0
          If c = '_'
            tr(tz)\Auf = Bool(links And (Not rechts Or MdSatz(vorher))) : tr(tz)\Zu = Bool(rechts And (Not links Or MdSatz(d)))
          Else
            tr(tz)\Auf = links : tr(tz)\Zu = rechts
          EndIf
          If c = '~' And k > 2 : tr(tz)\Auf = 0 : tr(tz)\Zu = 0 : EndIf
          If k < 200 And (tr(tz)\Auf Or tr(tz)\Zu) : tz + 1 : EndIf
          For j = 1 To k : If m < platz - 600 : MdAus(c) : EndIf : Next
          i + k : Continue
        Case '!'
          If i + 1 < n And PeekU(*q + (i + 1) * 2) = '['
            If MdLink(*q, i + 1, n, refs(), @ende, @nach, @ziel, @budget)
              t = MdBildName(MdOhneRueckstrich(PeekS(*q + (i + 2) * 2, ende - i - 2)), ziel\s)
              If Len(t) > 200 : t = Left(t, 200) + "…" : EndIf
              If akt = 0 And t <> ""
                AddElement(ziele()) : ziele() = ziel\s : akt = ListSize(ziele()) : bits | #MdS_Link
                MdAusText("Bild: " + t) : akt = 0 : bits & ~#MdS_Link
              Else
                MdAusText(t)
              EndIf
              i = nach : Continue
            EndIf
          EndIf
        Case '['
          If linkEnde < 0 And akt = 0
            If MdLink(*q, i, n, refs(), @ende, @nach, @ziel, @budget)
              AddElement(ziele()) : ziele() = ziel\s : akt = ListSize(ziele()) : bits | #MdS_Link
              linkEnde = ende : linkNach = nach : i + 1 : Continue
            EndIf
          EndIf
        Case '<'
          If PeekS(*q + i * 2, MinI(4, n - i)) = "<!--"
            j = FindString(roh, "-->", i + 5) : If j : i = j + 2 : Else : i = n : EndIf
            Continue
          EndIf
          t = MdTag(*q, i, n, @nach, @attr)
          If t <> ""
            Select t
              Case "br", "/tr", "/li", "/p", "/div", "/summary", "hr" : If m And PeekU(*aus + (m - 1) * 2) <> 10 : MdAus(10) : EndIf
              Case "/td", "/th" : MdAusText("   ")
              Case "li" : MdAusText("• ")
              Case "b", "strong", "th", "summary", "h1", "h2", "h3", "h4", "h5", "h6" : bits | #MdS_Fett
              Case "/b", "/strong", "/h1", "/h2", "/h3", "/h4", "/h5", "/h6" : bits & ~#MdS_Fett
              Case "i", "em", "cite", "var" : bits | #MdS_Kursiv
              Case "/i", "/em", "/cite", "/var" : bits & ~#MdS_Kursiv
              Case "code", "kbd", "tt", "samp" : bits | #MdS_Code
              Case "/code", "/kbd", "/tt", "/samp" : bits & ~#MdS_Code
              Case "s", "del", "strike" : bits | #MdS_Durch
              Case "/s", "/del", "/strike" : bits & ~#MdS_Durch
              Case "a"
                If linkEnde < 0 And MdAttribut(attr\s, "href") <> ""
                  AddElement(ziele()) : ziele() = MdAttribut(attr\s, "href") : akt = ListSize(ziele()) : bits | #MdS_Link
                EndIf
              Case "/a" : If linkEnde < 0 : akt = 0 : bits & ~#MdS_Link : EndIf
              Case "img"
                tx = MdAttribut(attr\s, "src") : t = Left(MdBildName(MdAttribut(attr\s, "alt"), tx), 200)
                If t <> ""
                  If m And Not MdLeer(PeekU(*aus + (m - 1) * 2)) : MdAus(32) : EndIf
                  If akt : MdAusText(t)
                  Else
                    AddElement(ziele()) : ziele() = tx : akt = ListSize(ziele()) : bits | #MdS_Link
                    MdAusText("Bild: " + t) : akt = 0 : bits & ~#MdS_Link
                  EndIf
                EndIf
            EndSelect
            If t = "/th" Or t = "/summary" : bits & ~#MdS_Fett : EndIf
            i = nach : Continue
          EndIf
          j = i + 1                                               ; <https://…> oder <name@ort.de>
          While j < n And j - i < 2000 And PeekU(*q + j * 2) <> '>' And Not MdLeer(PeekU(*q + j * 2)) And PeekU(*q + j * 2) <> '<' : j + 1 : Wend
          If j < n And PeekU(*q + j * 2) = '>' And akt = 0 And j - i < 500
            t = PeekS(*q + (i + 1) * 2, j - i - 1)
            If FindString(t, "://") > 1 Or (FindString(t, "@") > 1 And FindString(t, ".", FindString(t, "@")))
              AddElement(ziele()) : ziele() = t : If FindString(t, "://") = 0 And LCase(Left(t, 7)) <> "mailto:" : ziele() = "mailto:" + t : EndIf
              akt = ListSize(ziele()) : bits | #MdS_Link : MdAusText(t) : akt = 0 : bits & ~#MdS_Link
              i = j + 1 : Continue
            EndIf
          EndIf
        Case '&'
          d = MdEntitaet(*q, i, n, @nach)
          If d : MdAus(d) : i = nach : Continue : EndIf
        Case 10
          k = 0 : While m And PeekU(*aus + (m - 1) * 2) = 32 And PeekA(*bit + m - 1) & #MdS_Code = 0 : m - 1 : k + 1 : Wend
          If k >= 2 : MdAus(10) : ElseIf m And PeekU(*aus + (m - 1) * 2) <> 10 : MdAus(32) : EndIf
          i + 1 : While i < n And PeekU(*q + i * 2) = 32 : i + 1 : Wend
          Continue
        Case 'h', 'H', 'w'                                        ; nackte Adresse
          If akt = 0 And linkEnde < 0
            vorher = 32 : If i > 0 : vorher = PeekU(*q + (i - 1) * 2) : EndIf
            If Not MdWort(vorher)
              t = LCase(PeekS(*q + i * 2, MinI(8, n - i)))
              If Left(t, 7) = "http://" Or t = "https://" Or Left(t, 4) = "www."
                j = i : k = 0
                While j < n And j - i < 2000
                  d = PeekU(*q + j * 2) : If MdLeer(d) Or d = '<' Or d = '`' Or d = 34 : Break : EndIf
                  If d = '(' : k + 1 : ElseIf d = ')' : k - 1 : EndIf
                  j + 1
                Wend
                While j > i + 4
                  d = PeekU(*q + (j - 1) * 2)
                  If d = ')' And k < 0 : k + 1 : j - 1 : ElseIf d <> ')' And d <> '/' And d <> '#' And d <> '=' And d <> '-' And d <> '&' And MdSatz(d) : j - 1 : Else : Break : EndIf
                Wend
                If j - i > 9 Or (Left(t, 4) = "www." And j - i > 6)
                  t = PeekS(*q + i * 2, j - i)
                  If m + Len(t) < platz - 600
                    AddElement(ziele()) : ziele() = t : If LCase(Left(t, 4)) = "www." : ziele() = "https://" + t : EndIf
                    akt = ListSize(ziele()) : bits | #MdS_Link : MdAusText(t) : akt = 0 : bits & ~#MdS_Link
                    i = j : Continue
                  EndIf
                EndIf
              EndIf
            EndIf
          EndIf
      EndSelect
      MdAus(c) : i + 1
    Wend

    ; Paare suchen: jeder schließende Lauf nimmt den nächsten passenden öffnenden davor
    For x = 0 To tz - 1
      If Not tr(x)\Zu : Continue : EndIf
      While tr(x)\Anzahl - tr(x)\Vorn - tr(x)\Hinten > 0
        o = -1
        For y = x - 1 To MaxI(0, x - 400) Step -1
          If tr(y)\Zeichen = tr(x)\Zeichen And tr(y)\Auf And tr(y)\Anzahl - tr(y)\Vorn - tr(y)\Hinten > 0
            If tr(x)\Zeichen = '~' And tr(y)\Anzahl <> tr(x)\Anzahl : Continue : EndIf
            If tr(x)\Zeichen <> '~' And (tr(x)\Auf Or tr(y)\Zu) And (tr(x)\Anzahl + tr(y)\Anzahl) % 3 = 0 And (tr(x)\Anzahl % 3 Or tr(y)\Anzahl % 3) : Continue : EndIf
            o = y : Break
          EndIf
        Next
        If o < 0 : Break : EndIf
        nimm = 1
        If tr(o)\Anzahl - tr(o)\Vorn - tr(o)\Hinten >= 2 And tr(x)\Anzahl - tr(x)\Vorn - tr(x)\Hinten >= 2 : nimm = 2 : EndIf
        von = tr(o)\Stelle + tr(o)\Anzahl - tr(o)\Hinten : bis = tr(x)\Stelle + tr(x)\Vorn - 1
        d = #MdS_Kursiv : If tr(x)\Zeichen = '~' : d = #MdS_Durch : ElseIf nimm = 2 : d = #MdS_Fett : EndIf
        For j = von To bis : PokeA(*bit + j, PeekA(*bit + j) | d) : Next
        For j = 1 To nimm
          PokeA(*bit + von - j, #MdS_Weg) : PokeA(*bit + bis + j, #MdS_Weg)
        Next
        tr(o)\Hinten + nimm : tr(x)\Vorn + nimm
        For y = o + 1 To x - 1 : tr(y)\Auf = #False : tr(y)\Zu = #False : Next      ; was dazwischen offen blieb, ist Text
      Wend
    Next

    ; Verbrauchtes herausnehmen, gleiche Nachbarn zusammenfassen
    k = 0 : While m And MdLeer(PeekU(*aus + (m - 1) * 2)) And PeekA(*bit + m - 1) & #MdS_Code = 0 : m - 1 : Wend
    letzteBits = 0 : letztesZiel = 0 : start = 0
    For j = 0 To m
      If j < m
        d = PeekA(*bit + j) : If d & #MdS_Weg : Continue : EndIf
        If k = 0 And (PeekU(*aus + j * 2) = 32 Or PeekU(*aus + j * 2) = 10) And d & #MdS_Code = 0 : Continue : EndIf
        x = PeekL(*zl + j * 4)
      Else
        d = -1 : x = -1
      EndIf
      If d <> letzteBits Or x <> letztesZiel
        If letzteBits And k > start
          LastElement(*z\Stile()) : AddElement(*z\Stile())
          *z\Stile()\Start = start : *z\Stile()\Laenge = k - start : *z\Stile()\Bits = letzteBits
          If letztesZiel : SelectElement(ziele(), letztesZiel - 1) : *z\Stile()\Ziel = ziele() : EndIf
        EndIf
        start = k : letzteBits = d : letztesZiel = x
      EndIf
      If j < m : PokeU(*aus + k * 2, PeekU(*aus + j * 2)) : k + 1 : EndIf
    Next
    If k : *z\Text = PeekS(*aus, k, #PB_Unicode) : EndIf
  EndIf
  If *aus : FreeMemory(*aus) : EndIf
  If *bit : FreeMemory(*bit) : EndIf
  If *zl : FreeMemory(*zl) : EndIf
EndProcedure

; --- Blöcke ----------------------------------------------------------------------------------------------------------
Procedure.i MdBlockNeu(*l.MdLauf, art.i)
  Protected *b.MdBlock
  LastElement(*l\D\Bloecke()) : *b = AddElement(*l\D\Bloecke())
  *b\Art = art : *b\Tiefe = *l\Tiefe : *b\Zitat = *l\Zitat : *b\ZitatBasis = *l\Basis : *b\Marke = *l\Marke : *l\Marke = ""
  ProcedureReturn *b
EndProcedure

Procedure MdTextBlock(*l.MdLauf, art.i, text.s, ebene.i = 0, code.i = #False)
  Protected *b.MdBlock = MdBlockNeu(*l, art)
  *b\Ebene = ebene : AddElement(*b\Zellen())
  If code : *b\Zellen()\Text = text : Else : MdInline(text, @*b\Zellen(), *l\Refs()) : EndIf
  If *b\Zellen()\Text = "" And Not code : *l\Marke = *b\Marke : DeleteElement(*l\D\Bloecke()) : EndIf      ; nur Tags oder Kommentar
EndProcedure

Procedure MdAbsatzZu(*l.MdLauf, ebene.i = 0)                       ; offenen Absatz abschließen; ebene > 0: er war eine Überschrift
  Protected t.s, h
  If *l\PLen = 0 : ProcedureReturn : EndIf
  t = PeekS(*l\P, *l\PLen, #PB_Unicode) : *l\PLen = 0
  If ebene = 0 And LCase(Left(t, 2)) = "<h" : h = Val(Mid(t, 3, 1)) : If h >= 1 And h <= 6 : ebene = h : EndIf : EndIf
  MdTextBlock(*l, IIfI(ebene, #Md_Titel, #Md_Absatz), t, ebene)
EndProcedure

Procedure MdAbsatzDazu(*l.MdLauf, s.s)
  If *l\PLen : PokeU(*l\P + *l\PLen * 2, 10) : *l\PLen + 1 : EndIf
  *l\PLetzte = *l\PLen
  PokeS(*l\P + *l\PLen * 2, s, -1, #PB_Unicode) : *l\PLen + Len(s)
EndProcedure

Procedure MdMarkeZu(*l.MdLauf)                                     ; leerer Listenpunkt
  Protected *b.MdBlock
  If *l\Marke <> "" : *b = MdBlockNeu(*l, #Md_Absatz) : AddElement(*b\Zellen()) : EndIf
EndProcedure

Procedure.s MdVerbinden(List z.s())                                ; ohne quadratischen Aufwand
  Protected n, *p, pos, t.s
  ForEach z() : n + Len(z()) + 1 : Next
  If n = 0 : ProcedureReturn "" : EndIf
  *p = AllocateMemory(n * 2 + 4) : If *p = 0 : ProcedureReturn "" : EndIf
  ForEach z()
    If ListIndex(z()) : PokeU(*p + pos * 2, 10) : pos + 1 : EndIf
    PokeS(*p + pos * 2, z(), -1, #PB_Unicode) : pos + Len(z())
  Next
  t = PeekS(*p, pos, #PB_Unicode) : FreeMemory(*p)
  ProcedureReturn t
EndProcedure

Procedure.i MdEinzug(s.s)
  Protected n, *p.Unicode = @s
  If *p : While *p\u = 32 : n + 1 : *p + 2 : Wend : EndIf
  ProcedureReturn n
EndProcedure

Procedure.i MdNur(s.s, c.s)                                        ; besteht s nur aus c (Leerzeichen erlaubt)? Rückgabe: wie viele
  Protected i, n, *p.Unicode = @s
  If *p = 0 : ProcedureReturn 0 : EndIf
  While *p\u
    If *p\u = Asc(c) : n + 1 : ElseIf *p\u <> 32 : ProcedureReturn 0 : EndIf
    *p + 2
  Wend
  ProcedureReturn n
EndProcedure

Procedure.i MdTrennlinie(s.s)
  Protected c.s = Left(s, 1)
  ProcedureReturn Bool((c = "-" Or c = "*" Or c = "_") And MdNur(s, c) >= 3)
EndProcedure

Procedure.i MdZaun(s.s)                                            ; Länge des ``` oder ~~~, 0 = keiner
  Protected c.s = Left(s, 1), k
  If c <> "`" And c <> "~" : ProcedureReturn 0 : EndIf
  k = MdLauflaenge(@s, 0, Len(s), Asc(c))
  If k < 3 Or (c = "`" And FindString(s, "`", k + 1)) : ProcedureReturn 0 : EndIf
  ProcedureReturn k
EndProcedure

Procedure.i MdTitelEbene(s.s)
  Protected k = MdLauflaenge(@s, 0, Len(s), '#')
  If k < 1 Or k > 6 Or (Len(s) > k And Mid(s, k + 1, 1) <> " ") : ProcedureReturn 0 : EndIf
  ProcedureReturn k
EndProcedure

; Listenpunkt? Rückgabe: Breite bis zum Inhalt (0 = keiner), *nummer = -1 bei Aufzählungen
Procedure.i MdPunkt(s.s, *nummer.Integer)
  Protected k, c.s = Left(s, 1), leer
  *nummer\i = -1
  If c = "-" Or c = "*" Or c = "+"
    k = 1
  Else
    While k < 10 And Mid(s, k + 1, 1) >= "0" And Mid(s, k + 1, 1) <= "9" And Mid(s, k + 1, 1) <> "" : k + 1 : Wend
    If k = 0 Or k > 9 : ProcedureReturn 0 : EndIf
    c = Mid(s, k + 1, 1) : If c <> "." And c <> ")" : ProcedureReturn 0 : EndIf
    *nummer\i = Val(Left(s, k)) : k + 1
  EndIf
  If Len(s) = k : ProcedureReturn k + 1 : EndIf
  leer = MdEinzug(Mid(s, k + 1))
  If leer = 0 : ProcedureReturn 0 : EndIf
  If leer > 4 : leer = 1 : EndIf                                   ; dahinter beginnt eingerückter Code
  ProcedureReturn k + leer
EndProcedure

Procedure.i MdBeginnt(s.s, inListe.i)                              ; fängt hier etwas Neues an, das einen Absatz beendet?
  Protected nr, k
  If MdZaun(s) Or MdTitelEbene(s) Or MdTrennlinie(s) : ProcedureReturn #True : EndIf
  k = MdPunkt(s, @nr)
  ProcedureReturn Bool(k And (inListe Or ((nr = -1 Or nr = 1) And Len(s) >= k)))
EndProcedure

; --- Tabellen --------------------------------------------------------------------------------------------------------
Procedure MdZellen(s.s, List z.s())
  Protected i, start = 1, n
  ClearList(z())
  s = Trim(s)
  If Left(s, 1) = "|" : s = Mid(s, 2) : EndIf
  If Right(s, 1) = "|" And Right(s, 2) <> "\|" : s = Left(s, Len(s) - 1) : EndIf
  n = Len(s)
  For i = 1 To n + 1
    If i <= n And Mid(s, i, 1) = "\" : i + 1 : Continue : EndIf
    If i > n Or Mid(s, i, 1) = "|"
      AddElement(z()) : z() = ReplaceString(Trim(Mid(s, start, i - start)), "\|", "|") : start = i + 1
      If ListSize(z()) >= 60 : Break : EndIf
    EndIf
  Next
  If ListSize(z()) = 0 Or start <= n : AddElement(z()) : z() = ReplaceString(Trim(Mid(s, start)), "\|", "|") : EndIf
EndProcedure

Procedure.s MdAusrichtung(s.s)                                     ; Trennzeile „|:--|--:|“ → „lr“, sonst ""
  Protected NewList z.s(), t.s, l, r
  If FindString(s, "-") = 0 Or FindString(s, "|") + FindString(s, ":") = 0 : ProcedureReturn "" : EndIf
  MdZellen(s, z())
  ForEach z()
    l = Bool(Left(z(), 1) = ":") : r = Bool(Right(z(), 1) = ":" And Len(z()) > 1)
    If MdNur(Mid(z(), 1 + l, Len(z()) - l - r), "-") = 0 Or FindString(z(), " ") : ProcedureReturn "" : EndIf
    If l And r : t + "c" : ElseIf r : t + "r" : Else : t + "l" : EndIf
  Next
  ProcedureReturn t
EndProcedure

Procedure MdReihe(*l.MdLauf, *b.MdBlock, s.s)
  Protected NewList z.s(), i
  MdZellen(s, z()) : ResetList(z())
  For i = 1 To *b\Spalten
    LastElement(*b\Zellen()) : AddElement(*b\Zellen())
    If NextElement(z()) : MdInline(z(), @*b\Zellen(), *l\Refs()) : EndIf
  Next
EndProcedure

; --- Dokument --------------------------------------------------------------------------------------------------------
Procedure.s MdHinweis(s.s)                                         ; > [!NOTE] usw. wie auf GitHub
  Select UCase(Trim(s))
    Case "[!NOTE]" : ProcedureReturn "Hinweis"
    Case "[!TIP]" : ProcedureReturn "Tipp"
    Case "[!IMPORTANT]" : ProcedureReturn "Wichtig"
    Case "[!WARNING]" : ProcedureReturn "Warnung"
    Case "[!CAUTION]" : ProcedureReturn "Achtung"
  EndSelect
  ProcedureReturn ""
EndProcedure

; „[marke]: ziel“ – Rückgabe #True, wenn es eine ist
Procedure.i MdVerweis(s.s, *marke.String, *ziel.String)
  Protected p
  If Left(s, 1) <> "[" Or Mid(s, 2, 1) = "^" : ProcedureReturn #False : EndIf
  p = FindString(s, "]:") : If p < 3 Or p > 300 : ProcedureReturn #False : EndIf
  *marke\s = LCase(Trim(Mid(s, 2, p - 2))) : *ziel\s = StringField(Trim(Mid(s, p + 2)), 1, " ")
  If Left(*ziel\s, 1) = "<" : *ziel\s = Trim(Trim(*ziel\s, "<"), ">") : EndIf
  ProcedureReturn Bool(*ziel\s <> "")
EndProcedure

Procedure MdLesen(text.s, *d.MdDokument)
  Protected l.MdLauf, i, n, e, q, p, k, r.s, s.s, z.s, t.s, nr, c.s, rel, gezogen, zitatE, *tab.MdBlock, marke.String, ziel.String, kommentar, leer
  Protected zaun, zaunC.s, zaunE, leerCode, pre, faul, *a.Unicode, *b.Unicode, NewList code.s(), NewList kopf.s(), Dim zeilen.s(0), basisE
  ClearList(*d\Bloecke())
  text = ReplaceString(text, Chr(9), "    ")
  If text = "" : ProcedureReturn : EndIf
  l\D = *d : l\P = AllocateMemory(Len(text) * 2 + 16) : If l\P = 0 : ProcedureReturn : EndIf
  For i = 0 To #Md_MaxTiefe + 1 : l\Nummer(i) = -1 : Next
  n = CountString(text, #LF$) + 1 : ReDim zeilen(n - 1)
  *a = @text : *b = *a : i = 0
  Repeat
    If *b\u = 10 Or *b\u = 0
      If *b > *a : zeilen(i) = PeekS(*a, (*b - *a) / 2, #PB_Unicode) : EndIf
      i + 1 : If *b\u = 0 : Break : EndIf
      *a = *b + 2
    EndIf
    *b + 2
  ForEver
  n = i
  ; Verweise stehen oft ganz unten: vorher einsammeln
  For i = 0 To n - 1
    s = LTrim(zeilen(i))
    If zaun : If Left(s, 3) = zaunC : zaun = 0 : EndIf : Continue : EndIf
    If MdZaun(s) : zaun = 1 : zaunC = Left(s, 3) : Continue : EndIf
    If Left(s, 1) = "[" : If MdVerweis(s, @marke, @ziel) And Not FindMapElement(l\Refs(), marke\s) : l\Refs(marke\s) = ziel\s : EndIf : EndIf
  Next
  zaun = 0 : i = 0
  ; Kopfdaten (YAML) am Anfang
  If n > 2 And RTrim(zeilen(0)) = "---" And FindString(zeilen(1), ":")
    For k = 1 To MinI(n - 1, 200)
      If RTrim(zeilen(k)) = "---" Or RTrim(zeilen(k)) = "..."
        For p = 1 To k - 1 : AddElement(code()) : code() = zeilen(p) : Next
        MdTextBlock(@l, #Md_Code, MdVerbinden(code()), 0, #True) : ClearList(code()) : i = k + 1 : Break
      EndIf
    Next
  EndIf

  While i < n
    z = zeilen(i) : i + 1
    ; --- Zitatzeichen abnehmen
    p = 1 : q = 0 : zitatE = 0
    Repeat
      e = MdEinzug(Mid(z, p))
      If (zaun And q >= l\Zitat) Or Mid(z, p + e, 1) <> ">" Or (e > 3 And (q Or l\Tiefe = 0)) : Break : EndIf
      If q = 0 : zitatE = e : EndIf
      q + 1 : p + e + 1 : If Mid(z, p, 1) = " " : p + 1 : EndIf
    ForEver
    r = Mid(z, p) : leer = Bool(Trim(r) = "") : e = MdEinzug(r) : s = Mid(r, e + 1)

    ; --- im Code-Block
    If zaun
      If q < l\Zitat : zaun = 0
      ElseIf e - zaunE < 4 And Left(s, zaun) = RSet("", zaun, zaunC) And MdNur(RTrim(s), zaunC) >= zaun : zaun = 0 : MdTextBlock(@l, #Md_Code, MdVerbinden(code()), 0, #True) : ClearList(code()) : Continue
      Else : AddElement(code()) : code() = Mid(r, MinI(e, zaunE) + 1) : Continue : EndIf
      MdTextBlock(@l, #Md_Code, MdVerbinden(code()), 0, #True) : ClearList(code())
    EndIf
    If pre
      k = FindString(r, "</pre>", 1, #PB_String_NoCase)
      If k = 0 : AddElement(code()) : code() = r : Continue : EndIf
      If k > 1 : AddElement(code()) : code() = Left(r, k - 1) : EndIf
      MdTextBlock(@l, #Md_Code, MdVerbinden(code()), 0, #True) : ClearList(code()) : pre = #False : Continue
    EndIf
    If kommentar : If FindString(r, "-->") : kommentar = #False : EndIf : Continue : EndIf

    ; --- eingerückter Code
    basisE = 0 : If l\Tiefe > l\Basis : basisE = l\Inhalt(l\Tiefe) : EndIf
    If ListSize(code())
      If leer And q = l\Zitat : leerCode + 1 : Continue : EndIf
      If q = l\Zitat And e - basisE >= 4
        While leerCode : AddElement(code()) : code() = "" : leerCode - 1 : Wend
        AddElement(code()) : code() = Mid(r, basisE + 5) : Continue
      EndIf
      MdTextBlock(@l, #Md_Code, MdVerbinden(code()), 0, #True) : ClearList(code()) : leerCode = 0
    EndIf

    ; --- Zitat beginnt, endet oder wechselt die Tiefe
    If q <> l\Zitat
      If q < l\Zitat And l\PLen And Not leer And Not MdBeginnt(s, #False) : MdAbsatzDazu(@l, s) : Continue : EndIf      ; Text läuft weiter
      MdAbsatzZu(@l) : MdMarkeZu(@l) : *tab = 0
      If l\Zitat = 0
        While l\Tiefe > 0 And zitatE < l\Inhalt(l\Tiefe) : l\Tiefe - 1 : Wend
        l\Basis = l\Tiefe
      Else
        l\Tiefe = l\Basis : If q = 0 : l\Basis = 0 : EndIf
      EndIf
      l\Zitat = q
    EndIf
    If leer : MdAbsatzZu(@l) : *tab = 0 : Continue : EndIf

    ; --- Listenebenen schließen
    faul = Bool(l\PLen And Not MdBeginnt(s, #True))                ; Absatz läuft ohne Einrückung weiter
    k = l\Tiefe
    If Not faul
      While l\Tiefe > l\Basis And e < l\Inhalt(l\Tiefe) : MdAbsatzZu(@l) : MdMarkeZu(@l) : l\Tiefe - 1 : Wend
      If l\Tiefe < k : *tab = 0 : EndIf
    EndIf
    basisE = 0 : If l\Tiefe > l\Basis : basisE = l\Inhalt(l\Tiefe) : EndIf
    rel = e - basisE
    If *tab
      If FindString(s, "|") And rel < 4 : MdReihe(@l, *tab, s) : Continue : EndIf
      *tab = 0
    EndIf
    If rel >= 4 And l\PLen = 0 : AddElement(code()) : code() = Mid(r, basisE + 5) : leerCode = 0 : Continue : EndIf

    ; --- Was beginnt hier?
    Repeat
      s = RTrim(s) + Space(MinI(2, Len(s) - Len(RTrim(s)))) : t = RTrim(s)
      k = MdZaun(t)
      If k
        MdAbsatzZu(@l) : zaun = k : zaunC = Left(t, 1) : zaunE = e : Break
      EndIf
      If l\PLen And Not (faul And e < basisE) And (MdNur(t, "=") >= 2 Or MdNur(t, "-") >= 2) And FindString(t, " ") = 0 : MdAbsatzZu(@l, IIfI(Bool(Left(t, 1) = "="), 1, 2)) : Break : EndIf
      If MdTrennlinie(t) : MdAbsatzZu(@l) : MdBlockNeu(@l, #Md_Linie) : For k = l\Tiefe + 1 To #Md_MaxTiefe : l\Nummer(k) = -1 : Next : Break : EndIf
      k = MdTitelEbene(t)
      If k
        MdAbsatzZu(@l) : t = Trim(Mid(t, k + 1))
        p = Len(RTrim(t, "#")) : If p = 0 : t = "" : ElseIf p < Len(t) And Mid(t, p, 1) = " " : t = RTrim(Left(t, p)) : EndIf
        MdTextBlock(@l, #Md_Titel, t, k) : For k = l\Tiefe + 1 To #Md_MaxTiefe : l\Nummer(k) = -1 : Next
        Break
      EndIf
      k = MdPunkt(t, @nr)
      If k And l\PLen And l\Tiefe = l\Basis And ((nr <> -1 And nr <> 1) Or Len(t) < k) : k = 0 : EndIf      ; „2023. war …“ mitten im Absatz
      If k And l\Tiefe < #Md_MaxTiefe
        MdAbsatzZu(@l) : MdMarkeZu(@l)
        l\Tiefe + 1 : l\Inhalt(l\Tiefe) = e + k
        For p = l\Tiefe + 1 To #Md_MaxTiefe : l\Nummer(p) = -1 : Next
        If nr < 0
          l\Marke = "•" : l\Nummer(l\Tiefe) = -1
        Else
          If l\Nummer(l\Tiefe) >= 0 : nr = l\Nummer(l\Tiefe) + 1 : EndIf
          l\Nummer(l\Tiefe) = nr : l\Marke = Str(nr) + "."
        EndIf
        s = Mid(s, k + 1) : c = LCase(Left(s, 4))
        If c = "[ ] " : l\Marke = "☐" : s = Mid(s, 5) : ElseIf c = "[x] " : l\Marke = "☑" : s = Mid(s, 5) : EndIf
        e = l\Inhalt(l\Tiefe) : p = MdEinzug(s)
        If p >= 4 : AddElement(code()) : code() = Mid(s, 5) : leerCode = 0 : Break : EndIf
        s = LTrim(s) : faul = #False : basisE = e
        If s = "" : Break : EndIf
        Continue
      EndIf
      If l\PLen = 0 And Left(t, 1) = "[" : If MdVerweis(t, @marke, @ziel) : Break : EndIf : EndIf
      If l\Zitat And l\PLen = 0 And MdHinweis(t) <> "" : MdTextBlock(@l, #Md_Absatz, "**" + MdHinweis(t) + "**") : Break : EndIf
      If l\PLen = 0 And Left(t, 4) = "<!--" : If FindString(t, "-->") = 0 : kommentar = #True : Break : EndIf : EndIf
      If l\PLen = 0 And LCase(Left(t, 4)) = "<pre" And FindString(t, ">") And FindString(t, "</pre>", 1, #PB_String_NoCase) = 0
        t = Mid(t, FindString(t, ">") + 1) : pre = #True : If Trim(t) <> "" : AddElement(code()) : code() = t : EndIf
        Break
      EndIf
      If l\PLen And FindString(t, "-")                              ; Trennzeile einer Tabelle: die letzte Absatzzeile ist ihr Kopf
        c = MdAusrichtung(t)
        If c <> ""
          z = PeekS(l\P + l\PLetzte * 2, l\PLen - l\PLetzte, #PB_Unicode) : MdZellen(z, kopf())
          If ListSize(kopf()) = Len(c) And (Len(c) > 1 Or FindString(z, "|"))
            l\PLen = MaxI(0, l\PLetzte - 1) : MdAbsatzZu(@l)
            *tab = MdBlockNeu(@l, #Md_Tabelle) : *tab\Spalten = Len(c) : *tab\Ausrichtung = c
            MdReihe(@l, *tab, z) : Break
          EndIf
        EndIf
      EndIf
      If l\PLen = 0 : For k = l\Tiefe + 1 To #Md_MaxTiefe : l\Nummer(k) = -1 : Next : EndIf
      MdAbsatzDazu(@l, s)
      Break
    ForEver
  Wend
  MdAbsatzZu(@l)
  If zaun Or pre Or ListSize(code()) : MdTextBlock(@l, #Md_Code, MdVerbinden(code()), 0, #True) : EndIf
  MdMarkeZu(@l)
  FreeMemory(l\P)
EndProcedure

; --- Ziele von Links -------------------------------------------------------------------------------------------------
Procedure.i MdZielArt(ziel.s)
  Protected k.s = LCase(Trim(ziel)), p = FindString(k, ":"), i
  If k = "" : ProcedureReturn #MdZ_Nichts : EndIf
  For i = 1 To Len(k) : If Asc(Mid(k, i, 1)) < 32 Or Asc(Mid(k, i, 1)) = 127 : ProcedureReturn #MdZ_Nichts : EndIf : Next
  If Left(k, 1) = "#" : ProcedureReturn #MdZ_Marke : EndIf
  If Left(k, 7) = "http://" Or Left(k, 8) = "https://" Or Left(k, 7) = "mailto:" : ProcedureReturn #MdZ_Netz : EndIf
  If Left(k, 2) = "//" Or (p And (FindString(k, "/") = 0 Or p < FindString(k, "/"))) : ProcedureReturn #MdZ_Nichts : EndIf      ; anderes Schema
  ProcedureReturn #MdZ_Datei
EndProcedure

Procedure.s MdZielPfad(ziel.s, ordner.s)                           ; Datei relativ zum Dokument, ohne „#stelle“ und „?…“, „..“ aufgelöst
  Protected i, t.s, NewList teile.s()
  ziel = StringField(StringField(Trim(ziel), 1, "#"), 1, "?")
  ziel = URLDecoder(ziel, #PB_UTF8)
  If ziel = "" : ProcedureReturn "" : EndIf
  If Left(ziel, 1) <> "/" : ziel = PfadVerbinden(ordner, ziel) : EndIf
  For i = 1 To CountString(ziel, "/") + 1
    t = StringField(ziel, i, "/")
    If t = "" Or t = "." : Continue : EndIf
    If t = ".." : If LastElement(teile()) : DeleteElement(teile()) : EndIf : Else : LastElement(teile()) : AddElement(teile()) : teile() = t : EndIf
  Next
  t = "" : ForEach teile() : t + "/" + teile() : Next
  ProcedureReturn IIfS(Bool(t = ""), "/", t)
EndProcedure

Procedure.s MdAnker(titel.s)
  Protected i, c, t.s
  titel = LCase(Trim(titel))
  For i = 1 To Len(titel)
    c = Asc(Mid(titel, i, 1))
    If c = 32 : t + "-" : ElseIf c = '-' Or c = '_' Or MdWort(c) : t + Chr(c) : EndIf
  Next
  ProcedureReturn t
EndProcedure
