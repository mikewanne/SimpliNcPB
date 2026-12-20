; pfade.pbi – Pfade als reiner Text (SimpliNC PB). Keine Dateizugriffe, kein Auflösen von "." und "..".
; Alle Prozeduren beginnen mit "Pfad". Nur "/" als Trenner (macOS und Linux).
;
;   PfadNormal(p)            "//a///b/" → "/a/b", "/" bleibt "/"
;   PfadEltern(p)            "/a/b" → "/a", "/a" → "/", "/" → "/"; relativ ohne Eltern → ""
;   PfadVerbinden(a, b)      "/a" + "b" → "/a/b"; ist b absolut, gilt b (wie os.path.join)
;   PfadName(p)              "/a/b.txt" → "b.txt", "/" → ""
;   PfadAnzeige(p, home)     "/Users/mike/Doku" → "~/Doku"
;   PfadArg(p)               Pfad als EIN Argument für RunProgram (auch mit Leerzeichen, " und \ im Namen)

EnableExplicit

; Doppelte "/" zu einem, abschließende "/" weg (außer beim Wurzelordner). Leer bleibt leer.
Procedure.s PfadNormal(p.s)
  Protected text.s = p
  If text = "" : ProcedureReturn "" : EndIf
  While FindString(text, "//")
    text = ReplaceString(text, "//", "/")
  Wend
  If Len(text) > 1 And Right(text, 1) = "/"
    text = Left(text, Len(text) - 1)
  EndIf
  ProcedureReturn text
EndProcedure

; Ein Ordner höher. Der Wurzelordner hat keinen höheren und bleibt "/". Ein relativer Name ohne "/" hat keine Eltern: "".
Procedure.s PfadEltern(p.s)
  Protected text.s = PfadNormal(p), i.i, pos.i
  If text = "" Or text = "/" : ProcedureReturn text : EndIf
  For i = Len(text) To 1 Step -1
    If Mid(text, i, 1) = "/"
      pos = i
      Break
    EndIf
  Next
  If pos = 0 : ProcedureReturn "" : EndIf
  If pos = 1 : ProcedureReturn "/" : EndIf
  ProcedureReturn Left(text, pos - 1)
EndProcedure

; Setzt a und b mit genau einem "/" zusammen. Leeres a ergibt b, leeres b ergibt a. Beginnt b mit "/", ersetzt b das a.
Procedure.s PfadVerbinden(a.s, b.s)
  If b <> "" And Left(b, 1) = "/" : ProcedureReturn PfadNormal(b) : EndIf
  If a = "" : ProcedureReturn PfadNormal(b) : EndIf
  If b = "" : ProcedureReturn PfadNormal(a) : EndIf
  ProcedureReturn PfadNormal(a + "/" + b)
EndProcedure

; Letzter Teil des Pfads. Für "/" und "" kommt "" zurück.
Procedure.s PfadName(p.s)
  Protected text.s = PfadNormal(p), i.i
  If text = "" Or text = "/" : ProcedureReturn "" : EndIf
  For i = Len(text) To 1 Step -1
    If Mid(text, i, 1) = "/"
      ProcedureReturn Mid(text, i + 1)
    EndIf
  Next
  ProcedureReturn text
EndProcedure

; Persönlicher Ordner vorn wird "~". Nur ganze Ordnernamen zählen: "/Users/mikey" ist nicht unter "/Users/mike".
; Ist home leer oder "/", bleibt der Pfad unverändert (sonst begänne jeder Pfad mit "~").
Procedure.s PfadAnzeige(p.s, home.s)
  Protected text.s = PfadNormal(p), h.s = PfadNormal(home)
  If h = "" Or h = "/" : ProcedureReturn text : EndIf
  If text = h : ProcedureReturn "~" : EndIf
  If Left(text, Len(h) + 1) = h + "/"
    ProcedureReturn "~" + Mid(text, Len(h) + 1)
  EndIf
  ProcedureReturn text
EndProcedure

; Ein Pfad als genau EIN Argument für RunProgram. PureBasic zerlegt die Parameter wie Windows (gemessen 20.12.2026):
; Text in Anführungszeichen ist ein Argument, \" ist ein Anführungszeichen im Text, und Rückstriche zählen nur
; direkt vor einem Anführungszeichen als Maskierung (dort verdoppeln). Ohne das zerfiel ein Name mit " in zwei Teile.
Procedure.s PfadArg(p.s)
  Protected aus.s = Chr(34), i.i, n.i = Len(p), c.s, rueck.i = 0
  For i = 1 To n
    c = Mid(p, i, 1)
    If c = "\"
      rueck + 1
    ElseIf c = Chr(34)
      aus + RSet("", rueck * 2 + 1, "\") + Chr(34) : rueck = 0
    Else
      aus + RSet("", rueck, "\") + c : rueck = 0
    EndIf
  Next
  ProcedureReturn aus + RSet("", rueck * 2, "\") + Chr(34)
EndProcedure
