; rechner.pbi – einfacher Taschenrechner: Punkt vor Strich, ohne Klammern (Claude, 22.12.2026; ohne Oberfläche)
; Tasten: 0-9 · Komma (auch Punkt) · + - * / = · C alles löschen · < letzte Ziffer löschen · N Vorzeichen · %
; Von außen lesen: Eingabe (gerade getippte Zahl, sonst ""), Zeile, Fehler. Alles andere ist intern.
EnableExplicit

#Rechner_Ziffern = 15          ; höchstens so viele Ziffern je Eingabe
#Rechner_Stellen = 12          ; gültige Stellen der Anzeige

Enumeration
  #Rechner_OK
  #Rechner_DurchNull
  #Rechner_ZuGross
EndEnumeration

Structure Rechner
  Eingabe.s                    ; getippte Zahl mit Komma, ohne Tausenderpunkte
  Zeile.s                      ; kleine Rechenzeile
  Fehler.i                     ; #Rechner_…
  ; intern
  Kette.s                      ; Rechenzeile ohne die noch offene Rechentaste
  Summe.d : Strich.s           ; „Summe +“ bzw. „Summe −“ wartet
  Faktor.d : Punkt.s           ; „Faktor ×“ bzw. „Faktor ÷“ wartet
  Wert.d : Op.s                ; letzter Punktterm und die offene, noch ersetzbare Rechentaste
  X.d : HatX.i                 ; nicht getippter Operand (Ergebnis, Prozent)
  Schau.d                      ; Zwischenergebnis, solange kein Operand da ist
  Fertig.i                     ; zuletzt wurde = gedrückt
  LetzteOp.s : LetzteZahl.d    ; für wiederholtes =
EndStructure

Procedure.s ReZeichen(op.s)
  Select op
    Case "+" : ProcedureReturn "+"
    Case "-" : ProcedureReturn "−"
    Case "*" : ProcedureReturn "×"
    Case "/" : ProcedureReturn "÷"
  EndSelect
  ProcedureReturn ""
EndProcedure

; Setzt Tausenderpunkte in eine reine Ziffernfolge
Procedure.s ReGruppen(ziffern.s)
  Protected t.s
  While Len(ziffern) > 3
    t = "." + Right(ziffern, 3) + t
    ziffern = Left(ziffern, Len(ziffern) - 3)
  Wend
  ProcedureReturn ziffern + t
EndProcedure

; Getippte Zahl mit Tausenderpunkten; Komma und Nullen dahinter bleiben, wie sie getippt wurden
Procedure.s ReGetippt(eingabe.s)
  Protected vz.s, komma.i
  If Left(eingabe, 1) = "-" : vz = "-" : eingabe = Mid(eingabe, 2) : EndIf
  komma = FindString(eingabe, ",")
  If komma : ProcedureReturn vz + ReGruppen(Left(eingabe, komma - 1)) + Mid(eingabe, komma) : EndIf
  ProcedureReturn vz + ReGruppen(eingabe)
EndProcedure

Procedure.s RechnerZahlText(wert.d)
  Protected a.d = Abs(wert), m.q, e.i, k.i, versatz.i, z.s, t.s
  If IsNAN(wert) Or IsInfinity(wert) : ProcedureReturn "Fehler" : EndIf
  If a = 0 : ProcedureReturn "0" : EndIf
  If a < 1e-250 : a * 1e100 : versatz = 100 : EndIf           ; sonst läuft die Zehnerpotenz unten aus dem Bereich
  e = Round(Log10(a), #PB_Round_Down)
  Repeat                                                      ; m = die ersten 12 Stellen, gerundet
    k = e - (#Rechner_Stellen - 1)
    If k < 0
      m = Round(a * Pow(10, -k), #PB_Round_Nearest)
    Else
      m = Round(a / Pow(10, k), #PB_Round_Nearest)
    EndIf
    If m >= 1000000000000
      e + 1
    ElseIf m < 100000000000
      e - 1
    Else
      Break
    EndIf
  ForEver
  e - versatz
  z = RTrim(Str(m), "0")
  If e >= #Rechner_Stellen Or e < -9
    t = Left(z, 1)
    If Len(z) > 1 : t + "," + Mid(z, 2) : EndIf
    t + "e" + Str(e)
  ElseIf e < 0
    t = "0," + RSet("", -e - 1, "0") + z
  ElseIf Len(z) <= e + 1
    t = ReGruppen(z + RSet("", e + 1 - Len(z), "0"))
  Else
    t = ReGruppen(Left(z, e + 1)) + "," + Mid(z, e + 2)
  EndIf
  If wert < 0 : t = "-" + t : EndIf
  ProcedureReturn t
EndProcedure

Procedure RechnerNeu(*r.Rechner)
  ClearStructure(*r, Rechner)
  *r\HatX = #True              ; am Anfang steht die 0 als Operand da
EndProcedure

; Eine Rechnung; setzt bei Bedarf den Fehler
Procedure.d ReRechne(*r.Rechner, a.d, op.s, b.d)
  Protected e.d, d
  Select op
    Case "+", "-"
      If op = "-" : b = -b : EndIf
      e = a + b
      ; Auf 15 Stellen der größeren Zahl runden: Was sich aufhebt, hinterlässt keinen Rest (100,1 − 100 − 0,1 = 0)
      If e <> 0
        d = 14 - Int(Round(Log10(MaxD(Abs(a), Abs(b))), #PB_Round_Down))
        If d >= 0 And d <= 22 And Abs(e) * Pow(10, d) < 4e15 : e = Round(e * Pow(10, d), #PB_Round_Nearest) / Pow(10, d) : EndIf
      EndIf
    Case "*" : e = a * b
    Case "/"
      If b = 0 : *r\Fehler = #Rechner_DurchNull : ProcedureReturn 0 : EndIf
      e = a / b
    Default : e = b
  EndSelect
  If IsNAN(e) Or IsInfinity(e) : *r\Fehler = #Rechner_ZuGross : ProcedureReturn 0 : EndIf
  ProcedureReturn e
EndProcedure

Procedure.d ReOperand(*r.Rechner)
  If *r\Eingabe <> "" : ProcedureReturn ValD(ReplaceString(*r\Eingabe, ",", ".")) : EndIf
  ProcedureReturn *r\X
EndProcedure

Procedure.s ReOperandText(*r.Rechner)
  Protected t.s = *r\Eingabe
  If t = "" : ProcedureReturn RechnerZahlText(*r\X) : EndIf
  If FindString(t, ",") : t = RTrim(RTrim(t, "0"), ",") : EndIf
  If t = "-0" : t = "0" : EndIf
  ProcedureReturn ReGetippt(t)
EndProcedure

; Nimmt die offene Rechentaste in die Kette auf; danach lässt sie sich nicht mehr ersetzen
Procedure ReAnwenden(*r.Rechner)
  Select *r\Op
    Case "" : ProcedureReturn
    Case "*", "/"
      *r\Faktor = *r\Wert : *r\Punkt = *r\Op
    Default
      *r\Summe = ReRechne(*r, *r\Summe, *r\Strich, *r\Wert)      ; ohne Strich ergibt das den Wert selbst
      *r\Strich = *r\Op : *r\Punkt = ""
  EndSelect
  *r\Kette + " " + ReZeichen(*r\Op) + " "
  *r\Op = ""
EndProcedure

; Verwirft die Rechnung, behält aber wert als Operanden (Weiterrechnen nach =)
Procedure ReWeiterMit(*r.Rechner, wert.d)
  RechnerNeu(*r)
  *r\X = wert
EndProcedure

Procedure ReRechentaste(*r.Rechner, op.s)
  Protected wert.d
  If *r\Fertig : ReWeiterMit(*r, *r\X) : EndIf
  If *r\Eingabe <> "" Or *r\HatX
    ReAnwenden(*r)
    wert = ReOperand(*r)
    If *r\Punkt <> "" : wert = ReRechne(*r, *r\Faktor, *r\Punkt, wert) : EndIf
    If *r\Fehler : ProcedureReturn : EndIf
    *r\Kette + ReOperandText(*r)
    *r\Wert = wert : *r\Punkt = ""
    *r\Eingabe = "" : *r\HatX = #False
  EndIf
  *r\Op = op
  *r\Zeile = *r\Kette + " " + ReZeichen(op)
  If op = "+" Or op = "-"
    *r\Schau = ReRechne(*r, *r\Summe, *r\Strich, *r\Wert)
  Else
    *r\Schau = *r\Wert
  EndIf
EndProcedure

Procedure ReGleich(*r.Rechner)
  Protected wert.d, zahl.d, op.s, zeile.s
  If *r\Fertig
    If *r\LetzteOp = "" : ProcedureReturn : EndIf
    zeile = RechnerZahlText(*r\X) + " " + ReZeichen(*r\LetzteOp) + " " + RechnerZahlText(*r\LetzteZahl) + " ="
    wert = ReRechne(*r, *r\X, *r\LetzteOp, *r\LetzteZahl)
  Else
    If *r\Eingabe = "" And Not *r\HatX : *r\X = *r\Wert : *r\HatX = #True : EndIf      ; „12 + =“ rechnet 12 + 12
    op = *r\Op
    ReAnwenden(*r)
    zahl = ReOperand(*r)
    zeile = *r\Kette + ReOperandText(*r) + " ="
    wert = zahl
    If *r\Punkt <> "" : wert = ReRechne(*r, *r\Faktor, *r\Punkt, wert) : EndIf
    wert = ReRechne(*r, *r\Summe, *r\Strich, wert)
    *r\LetzteOp = op : *r\LetzteZahl = zahl
  EndIf
  *r\Zeile = zeile
  If *r\Fehler : ProcedureReturn : EndIf
  *r\X = wert : *r\HatX = #True : *r\Eingabe = ""
  *r\Kette = "" : *r\Op = "" : *r\Strich = "" : *r\Punkt = "" : *r\Summe = 0
  *r\Fertig = #True
EndProcedure

Procedure ReZiffer(*r.Rechner, t.s)
  If *r\Fertig : RechnerNeu(*r) : EndIf
  Select *r\Eingabe
    Case "", "0" : *r\Eingabe = t
    Case "-0"    : *r\Eingabe = "-" + t
    Default
      If Len(RemoveString(RemoveString(*r\Eingabe, "-"), ",")) < #Rechner_Ziffern : *r\Eingabe + t : EndIf
  EndSelect
EndProcedure

Procedure ReKomma(*r.Rechner)
  If *r\Fertig : RechnerNeu(*r) : EndIf
  If *r\Eingabe = ""
    *r\Eingabe = "0,"
  ElseIf Not FindString(*r\Eingabe, ",") And Len(RemoveString(*r\Eingabe, "-")) < #Rechner_Ziffern
    *r\Eingabe + ","
  EndIf
EndProcedure

Procedure ReVorzeichen(*r.Rechner)
  If *r\Eingabe <> ""
    If Left(*r\Eingabe, 1) = "-" : *r\Eingabe = Mid(*r\Eingabe, 2) : Else : *r\Eingabe = "-" + *r\Eingabe : EndIf
  ElseIf *r\HatX And *r\X <> 0
    If *r\Fertig : ReWeiterMit(*r, -*r\X) : Else : *r\X = -*r\X : EndIf
  Else
    If *r\Fertig : RechnerNeu(*r) : EndIf
    *r\Eingabe = "-0"            ; Beginn einer negativen Zahl
  EndIf
EndProcedure

; Bei + und − Prozent vom bisherigen Ergebnis, sonst ein Hundertstel
Procedure ReProzent(*r.Rechner)
  Protected wert.d
  If *r\Eingabe = "" And Not *r\HatX : ProcedureReturn : EndIf
  If *r\Fertig : ReWeiterMit(*r, *r\X) : EndIf
  wert = ReOperand(*r) / 100
  If *r\Op = "+" Or *r\Op = "-" : wert = ReRechne(*r, *r\Schau, "*", wert) : EndIf
  If *r\Fehler : ProcedureReturn : EndIf
  *r\X = wert : *r\HatX = #True : *r\Eingabe = ""
EndProcedure

Procedure RechnerTaste(*r.Rechner, t.s)
  If *r\Fehler
    ; nur C oder eine Ziffer führen aus dem Fehler
    If t <> "C" And Not (Len(t) = 1 And FindString("0123456789", t)) : ProcedureReturn : EndIf
    RechnerNeu(*r)
  EndIf
  Select t
    Case "0", "1", "2", "3", "4", "5", "6", "7", "8", "9" : ReZiffer(*r, t)
    Case ",", "."           : ReKomma(*r)
    Case "+", "-", "*", "/" : ReRechentaste(*r, t)
    Case "="                : ReGleich(*r)
    Case "C"                : RechnerNeu(*r)
    Case "<"                                      ; nur Getipptes, keine Ergebnisse
      If *r\Eingabe <> ""
        *r\Eingabe = Left(*r\Eingabe, Len(*r\Eingabe) - 1)
        If *r\Eingabe = "" Or *r\Eingabe = "-" : *r\Eingabe = "0" : EndIf
      EndIf
    Case "N" : ReVorzeichen(*r)
    Case "%" : ReProzent(*r)
  EndSelect
EndProcedure

Procedure.s RechnerAnzeige(*r.Rechner)
  Select *r\Fehler
    Case #Rechner_DurchNull : ProcedureReturn "Teilen durch 0 nicht möglich"
    Case #Rechner_ZuGross   : ProcedureReturn "Zahl zu groß"
  EndSelect
  If *r\Eingabe <> "" : ProcedureReturn ReGetippt(*r\Eingabe) : EndIf
  If *r\HatX : ProcedureReturn RechnerZahlText(*r\X) : EndIf
  ProcedureReturn RechnerZahlText(*r\Schau)
EndProcedure

Procedure.s RechnerZeile(*r.Rechner)
  ProcedureReturn *r\Zeile
EndProcedure

; Ergebnis zum Kopieren: ohne Tausenderpunkte, bei einem Fehler leer
Procedure.s RechnerRohText(*r.Rechner)
  If *r\Fehler : ProcedureReturn "" : EndIf
  ProcedureReturn RemoveString(RechnerAnzeige(*r), ".")
EndProcedure
