; werkzeugkasten.pbi – Funktionen, die PureBasic 6.50 NICHT eingebaut hat (Claude, 20.12.2026)
; Mike: „manche Funktionen wie Min/Max müssen nachgebaut werden – Sachen, wo wir später drüber stolpern“.
; Getestet mit PureUnit: pb test ~/Projects/Wissen/programmieren/purebasic/bausteine/tests/test_werkzeugkasten.pb
;
; Benutzen: in das Projekt KOPIEREN (Projekte sollen ohne den Wissensordner bauen) und
;   XIncludeFile "werkzeugkasten.pbi"
; Namen gegen eingebaute Befehle geprüft (grep in handbuch/INDEX.md). SplitList/JoinList GIBT es schon – als
; Listen-Befehle (Liste teilen/zusammenfügen), nicht für Text! Darum hier StringSplit/StringJoin.
; Meldet ein künftiges PureBasic „… is already declared“ oder „Invalid name: same as a command“, gibt es die Funktion inzwischen eingebaut:
; dann hier löschen und die eingebaute nehmen (vorher deren Verhalten mit `pb hilfe` prüfen).
;
; Zahlen:   MinI MaxI ClampI (Integer) · MinD MaxD ClampD (Double)
; Auswahl:  IIfI IIfD IIfS  (beide Werte werden IMMER ausgewertet – kein Kurzschluss wie bei ?: in C)
; Text:     StartsWith EndsWith Contains (Groß/klein beachten; NoCase-Varianten mit …NC)
;           StringSplit (Trenner → Liste, leere Felder bleiben erhalten) · StringJoin · StrRepeat · IsInteger

EnableExplicit

; --- Zahlen -----------------------------------------------------------------------------------------------------------
Procedure.i MinI(a.i, b.i)
  If a < b : ProcedureReturn a : EndIf
  ProcedureReturn b
EndProcedure

Procedure.i MaxI(a.i, b.i)
  If a > b : ProcedureReturn a : EndIf
  ProcedureReturn b
EndProcedure

Procedure.i ClampI(wert.i, unten.i, oben.i)
  If wert < unten : ProcedureReturn unten : EndIf
  If wert > oben  : ProcedureReturn oben  : EndIf
  ProcedureReturn wert
EndProcedure

Procedure.d MinD(a.d, b.d)
  If a < b : ProcedureReturn a : EndIf
  ProcedureReturn b
EndProcedure

Procedure.d MaxD(a.d, b.d)
  If a > b : ProcedureReturn a : EndIf
  ProcedureReturn b
EndProcedure

Procedure.d ClampD(wert.d, unten.d, oben.d)
  If wert < unten : ProcedureReturn unten : EndIf
  If wert > oben  : ProcedureReturn oben  : EndIf
  ProcedureReturn wert
EndProcedure

; --- Auswahl (Ersatz für bedingung ? a : b) ---------------------------------------------------------------------------
Procedure.i IIfI(bedingung.i, ja.i, nein.i)
  If bedingung : ProcedureReturn ja : EndIf
  ProcedureReturn nein
EndProcedure

Procedure.d IIfD(bedingung.i, ja.d, nein.d)
  If bedingung : ProcedureReturn ja : EndIf
  ProcedureReturn nein
EndProcedure

Procedure.s IIfS(bedingung.i, ja.s, nein.s)
  If bedingung : ProcedureReturn ja : EndIf
  ProcedureReturn nein
EndProcedure

; --- Text -------------------------------------------------------------------------------------------------------------
Procedure.i StartsWith(text.s, anfang.s)
  ProcedureReturn Bool(Left(text, Len(anfang)) = anfang)
EndProcedure

Procedure.i EndsWith(text.s, ende.s)
  ProcedureReturn Bool(Right(text, Len(ende)) = ende)
EndProcedure

Procedure.i Contains(text.s, teil.s)
  If teil = "" : ProcedureReturn #True : EndIf
  ProcedureReturn Bool(FindString(text, teil) > 0)
EndProcedure

Procedure.i StartsWithNC(text.s, anfang.s)
  ProcedureReturn StartsWith(LCase(text), LCase(anfang))
EndProcedure

Procedure.i EndsWithNC(text.s, ende.s)
  ProcedureReturn EndsWith(LCase(text), LCase(ende))
EndProcedure

Procedure.i ContainsNC(text.s, teil.s)
  ProcedureReturn Contains(LCase(text), LCase(teil))
EndProcedure

; Zerlegt text an jedem Vorkommen von trenner in die Liste ziel() (wird vorher geleert).
; "a,,b" → "a", "", "b" · "" → ein leeres Feld · Trenner darf mehrere Zeichen lang sein. Rückgabe: Anzahl Felder.
Procedure.i StringSplit(text.s, trenner.s, List ziel.s())
  Protected start = 1, pos
  ClearList(ziel())
  If trenner = ""
    AddElement(ziel()) : ziel() = text
    ProcedureReturn 1
  EndIf
  Repeat
    pos = FindString(text, trenner, start)
    AddElement(ziel())
    If pos = 0
      ziel() = Mid(text, start)
      Break
    EndIf
    ziel() = Mid(text, start, pos - start)
    start = pos + Len(trenner)
  ForEver
  ProcedureReturn ListSize(ziel())
EndProcedure

Procedure.s StringJoin(List quelle.s(), trenner.s)
  Protected ergebnis.s, erstes = #True
  PushListPosition(quelle())
  ForEach quelle()
    If Not erstes : ergebnis + trenner : EndIf
    ergebnis + quelle()
    erstes = #False
  Next
  PopListPosition(quelle())
  ProcedureReturn ergebnis
EndProcedure

Procedure.s StrRepeat(text.s, anzahl.i)
  Protected ergebnis.s, i
  For i = 1 To anzahl
    ergebnis + text
  Next
  ProcedureReturn ergebnis
EndProcedure

; #True, wenn text eine ganze Zahl ist (optional mit + oder -, keine Leerzeichen). Val("12abc") wäre sonst 12!
Procedure.i IsInteger(text.s)
  Protected i, c.s, start = 1
  If text = "" : ProcedureReturn #False : EndIf
  If Left(text, 1) = "-" Or Left(text, 1) = "+"
    If Len(text) = 1 : ProcedureReturn #False : EndIf
    start = 2
  EndIf
  For i = start To Len(text)
    c = Mid(text, i, 1)
    If c < "0" Or c > "9" : ProcedureReturn #False : EndIf
  Next
  ProcedureReturn #True
EndProcedure
