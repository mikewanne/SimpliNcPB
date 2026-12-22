; Tests für rechner.pbi (reine Rechnung, keine Oberfläche)
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/rechner.pbi"

; Drückt jedes Zeichen als eine Taste und liefert „Zeile | Anzeige“
Procedure.s Tippe(*r.Rechner, tasten.s)
  Protected i
  For i = 1 To Len(tasten)
    RechnerTaste(*r, Mid(tasten, i, 1))
  Next
  ProcedureReturn RechnerZeile(*r) + " | " + RechnerAnzeige(*r)
EndProcedure

Procedure Pruefe(tasten.s, soll.s)          ; immer mit frischem Rechner
  Protected r.Rechner, ist.s
  RechnerNeu(@r)
  ist = Tippe(@r, tasten)
  Assert(ist = soll, tasten + " → „" + ist + "“ statt „" + soll + "“")
EndProcedure

ProcedureUnit Zahltext()
  Assert(RechnerZahlText(0) = "0")
  Assert(RechnerZahlText(1234567.5) = "1.234.567,5", RechnerZahlText(1234567.5))
  Assert(RechnerZahlText(-1000) = "-1.000")
  Assert(RechnerZahlText(0.1 + 0.2) = "0,3", RechnerZahlText(0.1 + 0.2))
  Assert(RechnerZahlText(2.0 / 3) = "0,666666666667", RechnerZahlText(2.0 / 3))
  Assert(RechnerZahlText(999999999999.0) = "999.999.999.999")
  Assert(RechnerZahlText(999999999999.9) = "1e12", "Runden über die Grenze")
  Assert(RechnerZahlText(1.5e20) = "1,5e20", RechnerZahlText(1.5e20))
  Assert(RechnerZahlText(-2.5e-12) = "-2,5e-12", RechnerZahlText(-2.5e-12))
  Assert(RechnerZahlText(0.000000001) = "0,000000001", RechnerZahlText(0.000000001))
  Assert(RechnerZahlText(1e-300) = "1e-300", RechnerZahlText(1e-300))
EndProcedureUnit

ProcedureUnit Eingabe_Komma_und_Null()
  Pruefe("", " | 0")
  Pruefe("007", " | 7")
  Pruefe("1234567", " | 1.234.567")
  Pruefe(",50", " | 0,50")
  Pruefe("1.2,3", " | 1,23")
  Pruefe("12,", " | 12,")
EndProcedureUnit

ProcedureUnit Eingabe_hoechstens_15_Ziffern()
  Pruefe("1234567890123456789", " | 123.456.789.012.345")
  Pruefe("N1234567,89012345678", " | -1.234.567,89012345")   ; Vorzeichen und Komma zählen nicht mit
EndProcedureUnit

ProcedureUnit Punkt_vor_Strich()
  Pruefe("12+3*4=", "12 + 3 × 4 = | 24")
  Pruefe("2*3+4*5=", "2 × 3 + 4 × 5 = | 26")
  Pruefe("20-12/4/3=", "20 − 12 ÷ 4 ÷ 3 = | 19")
  Pruefe("10-2-3=", "10 − 2 − 3 = | 5")
  Pruefe("2+3*", "2 + 3 × | 3")
  Pruefe("2+3*4+", "2 + 3 × 4 + | 14")
  Pruefe(",1+,2=", "0,1 + 0,2 = | 0,3")
  Pruefe(",1+,2-,3=", "0,1 + 0,2 − 0,3 = | 0")
EndProcedureUnit

ProcedureUnit Zweite_Rechentaste_ersetzt()
  Pruefe("5+-3=", "5 − 3 = | 2")
  Pruefe("2+3*-", "2 + 3 − | 5")
  Pruefe("2+3+*4=", "2 + 3 × 4 = | 14")
  Pruefe("+5=", "0 + 5 = | 5")
  Pruefe("12+=", "12 + 12 = | 24")
EndProcedureUnit

ProcedureUnit Nach_Gleich()
  Pruefe("2+3=7", " | 7")
  Pruefe("2+3=,5", " | 0,5")
  Pruefe("2+3=*4=", "5 × 4 = | 20")
  Pruefe("2+3==", "5 + 3 = | 8")
  Pruefe("2+3===", "8 + 3 = | 11")
  Pruefe("2+3*4==", "14 × 4 = | 56")
  Pruefe("7==", "7 = | 7")
EndProcedureUnit

ProcedureUnit Prozent()
  Pruefe("200+10%=", "200 + 20 = | 220")
  Pruefe("200-10%=", "200 − 20 = | 180")
  Pruefe("200*10%=", "200 × 0,1 = | 20")
  Pruefe("50%", " | 0,5")
  Pruefe("100+100+10%=", "100 + 100 + 20 = | 220")
  Pruefe("200+%", "200 + | 200")
  Pruefe("40+10=%", " | 0,5")
  Pruefe("50%7", " | 7")
EndProcedureUnit

ProcedureUnit Vorzeichen()
  Pruefe("5N", " | -5")
  Pruefe("5NN", " | 5")
  Pruefe("N5", " | -5")
  Pruefe("8+N3=", "8 + -3 = | 5")
  Pruefe("2+3=N", " | -5")
  Pruefe("2+3=N*2=", "-5 × 2 = | -10")
EndProcedureUnit

ProcedureUnit Ziffer_loeschen()
  Pruefe("123<", " | 12")
  Pruefe("5<", " | 0")
  Pruefe("5N<", " | 0")
  Pruefe("1,5<<", " | 1")
  Pruefe("2+3=<", "2 + 3 = | 5")
  Pruefe("12+<3=", "12 + 3 = | 15")
EndProcedureUnit

ProcedureUnit Alles_loeschen()
  Pruefe("12+3C", " | 0")
  Pruefe("2+3=C=", "0 = | 0")
EndProcedureUnit

ProcedureUnit Teilen_durch_null()
  Protected r.Rechner
  Pruefe("5/0=", "5 ÷ 0 = | Teilen durch 0 nicht möglich")
  Pruefe("5/0+", "5 ÷ | Teilen durch 0 nicht möglich")
  Pruefe("5/0=C", " | 0")
  Pruefe("5/0=7", " | 7")
  RechnerNeu(@r)
  Tippe(@r, "5/0=")
  Assert(r\Fehler)
  Tippe(@r, "+-*/=,<N%")
  Assert(r\Fehler, "nur C oder Ziffer löschen den Fehler")
  Assert(RechnerRohText(@r) = "")
  Tippe(@r, "3")
  Assert(Not r\Fehler)
EndProcedureUnit

ProcedureUnit Zu_gross()
  Protected r.Rechner, i
  RechnerNeu(@r)
  Tippe(@r, "999999999999999*999999999999999=")
  For i = 1 To 30
    Tippe(@r, "=")
  Next
  Assert(r\Fehler)
  Assert(RechnerAnzeige(@r) = "Zahl zu groß", RechnerAnzeige(@r))
EndProcedureUnit

ProcedureUnit RohText_ohne_Tausenderpunkte()
  Protected r.Rechner
  RechnerNeu(@r)
  Tippe(@r, "1234*1000,5=")
  Assert(RechnerAnzeige(@r) = "1.234.617", RechnerAnzeige(@r))
  Assert(RechnerRohText(@r) = "1234617", RechnerRohText(@r))
EndProcedureUnit

ProcedureUnit Unbekannte_Taste_aendert_nichts()
  Protected r.Rechner, vorher.s, nachher.s, i, k
  For i = 1 To 5
    RechnerNeu(@r)
    Tippe(@r, StringField("|12+3|12+3*|2+3=|5/0=", i, "|"))
    vorher = r\Eingabe + "#" + r\Zeile + "#" + Str(r\Fehler) + "#" + RechnerAnzeige(@r)
    For k = 1 To 9
      RechnerTaste(@r, StringField("x|c|n|(| ||12|++|^", k, "|"))
    Next
    nachher = r\Eingabe + "#" + r\Zeile + "#" + Str(r\Fehler) + "#" + RechnerAnzeige(@r)
    Assert(nachher = vorher, vorher + " → " + nachher)
  Next
EndProcedureUnit

ProcedureUnit Aufheben_ohne_Rest()
  Protected r.Rechner, i, t.s
  For i = 1 To 5
    t = StringField("100,1-100-0,1=|0,1+0,2-0,3=|1000000,01-1000000=|0,3-0,1=|999999999999999+1-999999999999999=", i, "|")
    RechnerNeu(@r) : Tippe(@r, t)
    Assert(RechnerAnzeige(@r) = StringField("0|0|0,01|0,2|1", i, "|"), t + " " + RechnerAnzeige(@r))
  Next
EndProcedureUnit
