; tippen.pbi – in der Dateiliste tippen und zur passenden Datei springen (Claude, 24.12.2026; ohne Oberfläche)
; Braucht eintraege.pbi (Eintrag) und SysNFC. Wer kurz wartet (#Tipp_Pause), fängt ein neues Wort an.
;   TippLaeuft(*t, jetzt)                   wird gerade ein Wort getippt?
;   TippZeichen(*t, zeichen.s, jetzt)       hängt an; Rückgabe: bisher Getipptes (klein, NFC)
;   TippFinden(zeilen(), anzahl, cursor, muster.s)   Zeile oder -1
EnableExplicit

#Tipp_Pause = 1200          ; ms

Structure TippStand
  Text.s
  Zeit.q
EndStructure

Procedure.i TippLaeuft(*t.TippStand, jetzt.q)
  ProcedureReturn Bool(*t\Text <> "" And jetzt - *t\Zeit < #Tipp_Pause)
EndProcedure

Procedure.s TippZeichen(*t.TippStand, zeichen.s, jetzt.q)
  If Not TippLaeuft(*t, jetzt) : *t\Text = "" : EndIf
  *t\Text = LCase(SysNFC(*t\Text + zeichen)) : *t\Zeit = jetzt
  ProcedureReturn *t\Text
EndProcedure

; Erste Zeile ab „ab“ (rundherum), deren Name so anfängt; „..“ zählt nie
Procedure.i TippSuchen(Array z.Eintrag(1), anzahl.i, ab.i, muster.s)
  Protected i, k, n = Len(muster)
  If ab < 0 Or ab >= anzahl : ab = 0 : EndIf
  For i = 0 To anzahl - 1
    k = ab + i : If k >= anzahl : k - anzahl : EndIf
    If z(k)\Typ = #Typ_Hoch : Continue : EndIf
    If Left(LCase(SysNFC(z(k)\Name)), n) = muster : ProcedureReturn k : EndIf
  Next
  ProcedureReturn -1
EndProcedure

; Ein Buchstabe: von oben, steht der Cursor schon auf so einem Namen, der nächste. Mehrere: der erste Name, der so anfängt, dabei
; bleibt der Cursor stehen, solange er noch passt. „aaa“ blättert durch alle mit a, wenn nichts mit „aaa“ anfängt.
Procedure.i TippFinden(Array z.Eintrag(1), anzahl.i, cursor.i, muster.s)
  Protected k, c.s = Left(muster, 1), hier
  If muster = "" Or anzahl <= 0 : ProcedureReturn -1 : EndIf
  If cursor >= 0 And cursor < anzahl : hier = Bool(z(cursor)\Typ <> #Typ_Hoch And Left(LCase(SysNFC(z(cursor)\Name)), 1) = c) : EndIf
  If Len(muster) > 1
    If hier And Left(LCase(SysNFC(z(cursor)\Name)), Len(muster)) = muster : ProcedureReturn cursor : EndIf
    k = TippSuchen(z(), anzahl, 0, muster)
    If k >= 0 Or ReplaceString(muster, c, "") <> "" : ProcedureReturn k : EndIf
  EndIf
  If hier : ProcedureReturn TippSuchen(z(), anzahl, cursor + 1, c) : EndIf
  ProcedureReturn TippSuchen(z(), anzahl, 0, c)
EndProcedure
