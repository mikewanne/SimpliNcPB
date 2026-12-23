; webseiten.pbi – Adressen der Internet-Schnellwahl prüfen und ergänzen, ohne Oberfläche (Claude, 23.12.2026)
; SeAdresse(roh)      „tagesschau.de“ → „https://tagesschau.de/“; "" = keine gültige Internetadresse
; SeRechner(adresse)  „https://www.tagesschau.de/x“ → „tagesschau.de“
; SeName(name, adresse) · SeOffen(adresse) = unverschlüsselt ins Internet
EnableExplicit

#Se_Zahl = 3                                                  ; so viele Seiten gibt es

Procedure.i SeNurZiffern(t.s)
  Protected i
  If t = "" : ProcedureReturn #False : EndIf
  For i = 1 To Len(t) : If Mid(t, i, 1) < "0" Or Mid(t, i, 1) > "9" : ProcedureReturn #False : EndIf : Next
  ProcedureReturn #True
EndProcedure

; Zerlegt eine Adresse mit Schema. #False, wenn Rechner oder Anschluss (Port) nicht stimmen
Procedure.i SeTeilen(adresse.s, *schema.String, *rechner.String, *port.String, *rest.String)
  Protected p = FindString(adresse, "://"), t.s, i, c, r.s, n, teil.s, letzter.s
  If p < 2 : ProcedureReturn #False : EndIf
  *schema\s = LCase(Left(adresse, p - 1)) : t = Mid(adresse, p + 3)
  For i = 1 To Len(t) : c = Asc(Mid(t, i, 1)) : If c = '/' Or c = '?' Or c = '#' Or c = '\' : Break : EndIf : Next
  r = Left(t, i - 1) : *rest\s = Mid(t, i) : *port\s = ""
  If FindString(r, "@") Or FindString(t, "\") : ProcedureReturn #False : EndIf      ; Zugangsdaten gehören nicht in die Einstellungen, „\“ täuscht einen anderen Rechner vor
  If Left(r, 1) = "["                                       ; IPv6
    p = FindString(r, "]") : If p < 4 : ProcedureReturn #False : EndIf
    For i = 2 To p - 1 : If Not FindString("0123456789abcdefABCDEF:.", Mid(r, i, 1)) : ProcedureReturn #False : EndIf : Next
    If Len(r) > p : If Mid(r, p + 1, 1) <> ":" : ProcedureReturn #False : EndIf : *port\s = Mid(r, p + 2) : If *port\s = "" : ProcedureReturn #False : EndIf : EndIf
    *rechner\s = LCase(Left(r, p))
  Else
    p = FindString(r, ":")
    If p : *port\s = Mid(r, p + 1) : r = Left(r, p - 1) : If *port\s = "" : ProcedureReturn #False : EndIf : EndIf
    r = LCase(r) : If r = "" Or Len(r) > 253 : ProcedureReturn #False : EndIf
    n = CountString(r, ".") + 1
    For i = 1 To n
      teil = StringField(r, i, ".")
      If teil = "" Or Len(teil) > 63 Or Left(teil, 1) = "-" Or Right(teil, 1) = "-" : ProcedureReturn #False : EndIf
      For p = 1 To Len(teil)
        c = Asc(Mid(teil, p, 1))
        If c < 128 And Not ((c >= 'a' And c <= 'z') Or (c >= '0' And c <= '9') Or c = '-' Or c = '_') : ProcedureReturn #False : EndIf
      Next
    Next
    letzter = StringField(r, n, ".")
    If SeNurZiffern(letzter)                                 ; dann muss es eine IP-Adresse sein
      If n <> 4 : ProcedureReturn #False : EndIf
      For i = 1 To 4 : teil = StringField(r, i, ".") : If Not SeNurZiffern(teil) Or Len(teil) > 3 Or Val(teil) > 255 : ProcedureReturn #False : EndIf : Next
    EndIf
    *rechner\s = r
  EndIf
  If *port\s <> "" And (Not SeNurZiffern(*port\s) Or Len(*port\s) > 5 Or Val(*port\s) < 1 Or Val(*port\s) > 65535) : ProcedureReturn #False : EndIf
  ProcedureReturn #True
EndProcedure

Procedure.i SeHeimnetz(rechner.s)                            ; eigener Rechner oder eigenes Netz: dort gibt es selten https
  Protected r.s = LCase(rechner), zwei = Val(StringField(r, 2, "."))
  If r = "localhost" Or r = "[::1]" Or Right(r, 6) = ".local" Or Right(r, 4) = ".lan" Or Right(r, 10) = ".fritz.box" Or r = "fritz.box" : ProcedureReturn #True : EndIf
  If CountString(r, ".") <> 3 Or Not SeNurZiffern(RemoveString(r, ".")) : ProcedureReturn #False : EndIf
  Select Val(StringField(r, 1, "."))
    Case 10, 127 : ProcedureReturn #True
    Case 192 : ProcedureReturn Bool(zwei = 168)
    Case 172 : ProcedureReturn Bool(zwei >= 16 And zwei <= 31)
    Case 169 : ProcedureReturn Bool(zwei = 254)
  EndSelect
  ProcedureReturn #False
EndProcedure

Procedure.s SeAdresse(roh.s)
  Protected a.s = Trim(Trim(Trim(roh), #TAB$)), i, c, p, q, ohne, schema.String, rechner.String, port.String, rest.String, aus.s, *u, n
  If a = "" Or Len(a) > 2000 : ProcedureReturn "" : EndIf
  For i = 1 To Len(a)
    c = Asc(Mid(a, i, 1))
    If c <= 32 Or c = 127 Or c = 34 Or c = '<' Or c = '>' Or c = '`' Or c = $A0 Or (c >= $2000 And c <= $200F) Or (c >= $2028 And c <= $202F) Or (c >= $2060 And c <= $206F) Or c = $FEFF : ProcedureReturn "" : EndIf
  Next
  If FindString(a, "://") = 0 Or (FindString(a, "/") And FindString(a, "/") < FindString(a, "://"))      ; ohne Schema; „a.de/?u=http://b“ zählt auch als ohne
    ohne = #True
    p = FindString(a, ":") : q = FindString(a, "/") : If q = 0 : q = Len(a) + 1 : EndIf
    If p And p < q And Left(a, 1) <> "[" And Not SeNurZiffern(StringField(StringField(Mid(a, p + 1, q - p - 1), 1, "?"), 1, "#")) : ProcedureReturn "" : EndIf      ; „mailto:…“, „javascript:…“
    a = "https://" + a
  EndIf
  If Not SeTeilen(a, @schema, @rechner, @port, @rest) : ProcedureReturn "" : EndIf
  If schema\s <> "http" And schema\s <> "https" : ProcedureReturn "" : EndIf
  If ohne
    If SeHeimnetz(rechner\s) : schema\s = "http"
    ElseIf FindString(rechner\s, ".") = 0 And Left(rechner\s, 1) <> "[" : ProcedureReturn "" : EndIf      ; „google“ ist keine Adresse
  EndIf
  If Left(rest\s, 1) <> "/" : rest\s = "/" + rest\s : EndIf
  *u = UTF8(rest\s)                                         ; Umlaute hinter dem Rechnernamen als %C3%BC
  For n = 0 To MemorySize(*u) - 2 : c = PeekA(*u + n) : If c < 128 : aus + Chr(c) : Else : aus + "%" + RSet(Hex(c), 2, "0") : EndIf : Next
  FreeMemory(*u)
  ProcedureReturn schema\s + "://" + rechner\s + IIfS(Bool(port\s <> ""), ":" + port\s, "") + aus
EndProcedure

Procedure.s SeRechner(adresse.s)
  Protected schema.String, rechner.String, port.String, rest.String
  If Not SeTeilen(adresse, @schema, @rechner, @port, @rest) : ProcedureReturn "" : EndIf
  If Left(rechner\s, 4) = "www." And CountString(rechner\s, ".") > 1 : rechner\s = Mid(rechner\s, 5) : EndIf
  ProcedureReturn rechner\s
EndProcedure

Procedure.i SeOffen(adresse.s)
  Protected schema.String, rechner.String, port.String, rest.String
  If Not SeTeilen(adresse, @schema, @rechner, @port, @rest) : ProcedureReturn #False : EndIf
  ProcedureReturn Bool(schema\s = "http" And Not SeHeimnetz(rechner\s))
EndProcedure

Procedure.s SeName(name.s, adresse.s)                        ; Beschriftung: eigener Name, sonst der Rechner
  name = Trim(ReplaceString(ReplaceString(name, #LF$, " "), #CR$, " "))
  If name = "" : name = SeRechner(adresse) : EndIf
  ProcedureReturn Left(name, 40)
EndProcedure
