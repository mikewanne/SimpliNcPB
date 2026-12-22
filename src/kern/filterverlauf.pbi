; filterverlauf.pbi – zuletzt benutzte Schnellfilter und der graue Vorschlag (Original F-106, S-28, S-29) · Claude, 22.12.2026
EnableExplicit

#FilterVerlauf_Max = 20

; Merkt ein Muster (neueste zuerst, ohne Groß/Klein-Dubletten, höchstens 20). Rückgabe #True = Liste geändert.
Procedure.i FilterMerken(List v.s(), muster.s)
  Protected geaendert = #False
  muster = Trim(muster)
  If muster <> ""
    If FirstElement(v()) And v() = muster
      ; steht schon vorn
    Else
      ForEach v()
        If LCase(v()) = LCase(muster) : DeleteElement(v()) : EndIf
      Next
      ResetList(v()) : AddElement(v()) : v() = muster
      geaendert = #True
    EndIf
  EndIf
  While ListSize(v()) > #FilterVerlauf_Max
    LastElement(v()) : DeleteElement(v()) : geaendert = #True
  Wend
  ProcedureReturn geaendert
EndProcedure

; Neuester Eintrag, der länger als text ist und (Groß/Klein egal) damit beginnt; "" = keiner
Procedure.s FilterVorschlag(List v.s(), text.s)
  If text = "" : ProcedureReturn "" : EndIf
  ForEach v()
    If Len(v()) > Len(text) And LCase(Left(v(), Len(text))) = LCase(text) : ProcedureReturn v() : EndIf
  Next
  ProcedureReturn ""
EndProcedure
