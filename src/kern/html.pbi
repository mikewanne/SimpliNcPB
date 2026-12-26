; html.pbi – Regeln für HTML-Dateien in der Ansicht: Adressen und Links (Claude, 26.12.2026; ohne Oberfläche)
; Die Seite selbst zeigt plattform/htmlansicht.pbi.
;
;   HtmIst(endung)                 ist das eine Seite, die NC selbst zeigt? (auch "|html|"); HtmAn = Einstellung
;   HtmAdresse(pfad, anker)        file://-Adresse, alles außer Buchstaben, Ziffern, - . _ ~ / als %XX
;   HtmPfad(adresse)               zurück zum Pfad, "" = keine Datei auf diesem Rechner
;   HtmZiel(adresse, @pfad, @anker) #HtmZ_…: wohin führt ein angeklickter Link?
;   HtmGleich(a, b)                dieselbe Seite, höchstens eine andere Stelle darin („#…“)
EnableExplicit

#Htm_Endungen$ = "|html|htm|xhtml|"
Enumeration
  #HtmZ_Nie                          ; javascript:, data:, fremde Rechner, unbekannte Schemata
  #HtmZ_Netz                         ; http, https, mailto: Browser oder Mailprogramm
  #HtmZ_Datei
EndEnumeration
Global HtmAn.i = #True               ; auch der Thread des Doppelklicks liest sie

Procedure.i HtmIst(endung.s)
  endung = "|" + LCase(Trim(endung, "|")) + "|"
  ProcedureReturn Bool(HtmAn And endung <> "||" And FindString(#Htm_Endungen$, endung))
EndProcedure

Procedure.s HtmAdresse(pfad.s, anker.s = "")
  Protected *u = UTF8(pfad), *p.Ascii = *u, t.s = "file://"
  While *p\a
    Select *p\a
      Case 'a' To 'z', 'A' To 'Z', '0' To '9', '-', '.', '_', '~', '/' : t + Chr(*p\a)
      Default : t + "%" + RSet(Hex(*p\a), 2, "0")
    EndSelect
    *p + 1
  Wend
  FreeMemory(*u)
  ProcedureReturn t + anker
EndProcedure

Procedure.s HtmPfad(adresse.s)
  Protected t.s = Trim(adresse), i, n, *p, r.s, c
  If LCase(Left(t, 7)) <> "file://" : ProcedureReturn "" : EndIf
  t = StringField(StringField(Mid(t, 8), 1, "#"), 1, "?")
  i = FindString(t, "/") : If i = 0 : ProcedureReturn "" : EndIf
  If i > 1 And LCase(Left(t, i - 1)) <> "localhost" : ProcedureReturn "" : EndIf      ; file://rechner/… gehört nicht hierher
  t = Mid(t, i) : *p = AllocateMemory(StringByteLength(t, #PB_UTF8) + 1) : If *p = 0 : ProcedureReturn "" : EndIf
  i = 1
  While i <= Len(t)                                            ; selbst entschlüsselt: URLDecoder() macht aus „+“ ein Leerzeichen
    c = Asc(Mid(t, i, 1))
    If c = '%' And i + 2 <= Len(t) And FindString("0123456789abcdefABCDEF", Mid(t, i + 1, 1)) And FindString("0123456789abcdefABCDEF", Mid(t, i + 2, 1))
      c = Val("$" + Mid(t, i + 1, 2)) : If c = 0 Or c = '/' : n = 0 : Break : EndIf      ; %00 und %2F gibt es in keinem Namen
      PokeA(*p + n, c) : n + 1 : i + 3
    Else
      n + PokeS(*p + n, Mid(t, i, 1), 1, #PB_UTF8 | #PB_String_NoZero) : i + 1
    EndIf
  Wend
  If n : r = PeekS(*p, n, #PB_UTF8 | #PB_ByteLength) : EndIf
  FreeMemory(*p)
  If FindString(r + "/", "/../") : ProcedureReturn "" : EndIf      ; WebKit löst „..“ selbst auf; was jetzt noch dasteht, soll täuschen
  ProcedureReturn r
EndProcedure

Procedure.i HtmZiel(adresse.s, *pfad.String, *anker.String)
  Protected i, k.s
  *pfad\s = "" : *anker\s = "" : adresse = Trim(adresse) : k = LCase(Left(adresse, 8))
  For i = 1 To Len(adresse) : If Asc(Mid(adresse, i, 1)) < 32 Or Asc(Mid(adresse, i, 1)) = 127 : ProcedureReturn #HtmZ_Nie : EndIf : Next
  If Left(k, 7) = "http://" Or k = "https://" Or Left(k, 7) = "mailto:" : ProcedureReturn #HtmZ_Netz : EndIf
  *pfad\s = HtmPfad(adresse) : If *pfad\s = "" : ProcedureReturn #HtmZ_Nie : EndIf
  If FindString(adresse, "#") : *anker\s = Mid(adresse, FindString(adresse, "#")) : EndIf
  ProcedureReturn #HtmZ_Datei
EndProcedure

Procedure.i HtmGleich(a.s, b.s)
  a = StringField(a, 1, "#") : b = StringField(b, 1, "#")
  If a = "" Or b = "" : ProcedureReturn #False : EndIf
  If a = b : ProcedureReturn #True : EndIf
  a = HtmPfad(a) : ProcedureReturn Bool(a <> "" And a = HtmPfad(b))      ; verschieden geschrieben, dieselbe Datei
EndProcedure
