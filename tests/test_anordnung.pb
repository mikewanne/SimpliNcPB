; PureUnit-Tests für src/kern/anordnung.pbi – ausführen: pb test tests/test_anordnung.pb
; Beispielgrenzen: schmal = 1000, breit = 1100 (Hysterese von 100 Pixeln).
XIncludeFile "../src/kern/anordnung.pbi"

ProcedureUnit Konstanten_sind_verschieden()
  Assert(#Anordnung_Neben <> #Anordnung_Unter, "zwei Zustände")
EndProcedureUnit

ProcedureUnit Bisher_Neben_bleibt_ab_schmalGrenze()
  Assert(AnoBestimmen(1400, 1000, 1100, #Anordnung_Neben) = #Anordnung_Neben, "breit")
  Assert(AnoBestimmen(1000, 1000, 1100, #Anordnung_Neben) = #Anordnung_Neben, "genau auf der Grenze bleibt Neben")
  Assert(AnoBestimmen(1050, 1000, 1100, #Anordnung_Neben) = #Anordnung_Neben, "zwischen den Grenzen bleibt Neben")
EndProcedureUnit

ProcedureUnit Bisher_Neben_wechselt_unter_schmalGrenze()
  Assert(AnoBestimmen(999, 1000, 1100, #Anordnung_Neben) = #Anordnung_Unter, "ein Pixel darunter")
  Assert(AnoBestimmen(300, 1000, 1100, #Anordnung_Neben) = #Anordnung_Unter, "sehr schmal")
EndProcedureUnit

ProcedureUnit Bisher_Unter_wechselt_erst_ab_breitGrenze()
  Assert(AnoBestimmen(1100, 1000, 1100, #Anordnung_Unter) = #Anordnung_Neben, "genau auf der Grenze wechselt")
  Assert(AnoBestimmen(1099, 1000, 1100, #Anordnung_Unter) = #Anordnung_Unter, "ein Pixel darunter bleibt Unter")
  Assert(AnoBestimmen(1050, 1000, 1100, #Anordnung_Unter) = #Anordnung_Unter, "zwischen den Grenzen bleibt Unter")
  Assert(AnoBestimmen(800, 1000, 1100, #Anordnung_Unter) = #Anordnung_Unter, "schmal")
  Assert(AnoBestimmen(2000, 1000, 1100, #Anordnung_Unter) = #Anordnung_Neben, "breit")
EndProcedureUnit

ProcedureUnit Hysterese_beim_Ziehen_des_Fensters()
  Protected zustand.i = #Anordnung_Neben, breite.i, wechsel.i
  For breite = 1300 To 900 Step -10            ; Fenster wird schmaler
    If AnoBestimmen(breite, 1000, 1100, zustand) <> zustand
      zustand = 1 - zustand : wechsel + 1
    EndIf
  Next
  Assert(zustand = #Anordnung_Unter And wechsel = 1, "genau ein Wechsel nach Unter")
  For breite = 900 To 1300 Step 10             ; Fenster wird wieder breiter
    If AnoBestimmen(breite, 1000, 1100, zustand) <> zustand
      zustand = 1 - zustand : wechsel + 1
    EndIf
  Next
  Assert(zustand = #Anordnung_Neben And wechsel = 2, "genau ein Wechsel zurück")
  ; Pendeln im Grenzbereich: kein Flackern
  zustand = #Anordnung_Neben
  For breite = 1000 To 1099 : zustand = AnoBestimmen(breite, 1000, 1100, zustand) : Next
  Assert(zustand = #Anordnung_Neben, "im Zwischenbereich bleibt alles beim Alten")
EndProcedureUnit

ProcedureUnit Gleiche_Grenzen_und_Sonderwerte()
  Assert(AnoBestimmen(500, 500, 500, #Anordnung_Neben) = #Anordnung_Neben, "ohne Hysterese: Neben bei = Grenze")
  Assert(AnoBestimmen(499, 500, 500, #Anordnung_Neben) = #Anordnung_Unter, "ohne Hysterese: Unter darunter")
  Assert(AnoBestimmen(500, 500, 500, #Anordnung_Unter) = #Anordnung_Neben, "ohne Hysterese zurück")
  Assert(AnoBestimmen(0, 1000, 1100, #Anordnung_Neben) = #Anordnung_Unter, "Breite 0")
  Assert(AnoBestimmen(1050, 1000, 1100, 99) = #Anordnung_Neben, "unbekanntes bisher gilt als Neben")
EndProcedureUnit

; --- Spalten einpassen (nach Original P-24/P-25, Name behält die halbe Breite bis 140) · Claude 20.12.2026 ----------------
ProcedureUnit Spalten_genug_Platz_Name_nimmt_den_Rest()
  Protected n, a = 56, g = 92, d = 154
  Assert(AnoSpaltenPassen(600, @n, @a, @g, @d) = #False, "keine Automatik")
  Assert(n = 298 And a = 56 And g = 92 And d = 154, "Name = Rest, Spalten unverändert: " + Str(n))
  a = 56 : g = 92 : d = 154
  Assert(AnoSpaltenPassen(442, @n, @a, @g, @d) = #False, "genau an der Grenze (Name 140): noch keine Automatik")
  Assert(n = 140 And d = 154, "Name 140, nichts geschrumpft")
EndProcedureUnit

ProcedureUnit Spalten_zu_schmal_breiteste_gibt_ab()
  ; Mikes Bild: Art aus, Größe 92, Datum 154, Platz 259 → Name behält die Hälfte (129), Datum und Größe teilen sich 130
  Protected n, a = 0, g = 92, d = 154
  Assert(AnoSpaltenPassen(259, @n, @a, @g, @d) = #True, "Automatik greift")
  Assert(n + a + g + d = 259, "Summe passt genau: " + Str(n + a + g + d))
  Assert(n = 129 And a = 0 And g = 65 And d = 65, "Name 129, Größe 65, Datum 65: " + Str(n) + "/" + Str(g) + "/" + Str(d))
  ; erst gibt nur die breiteste ab: Platz 400 → Name 140, Datum 154 → 112, Art und Größe bleiben
  a = 56 : g = 92 : d = 154
  AnoSpaltenPassen(400, @n, @a, @g, @d)
  Assert(n = 140 And a = 56 And g = 92 And d = 112, "nur Datum gibt ab: " + Str(n) + "/" + Str(a) + "/" + Str(g) + "/" + Str(d))
EndProcedureUnit

ProcedureUnit Spalten_Gleichstand_die_linke_zuerst_und_Boden_44()
  Protected n, a = 56, g = 92, d = 154
  AnoSpaltenPassen(358, @n, @a, @g, @d)
  ; 218 für die drei: Datum bis 92 (62 ab), dann Größe und Datum abwechselnd je 11 (links zuerst)
  Assert(n = 140 And a = 56 And g = 81 And d = 81, "gleichmäßig von oben: " + Str(n) + "/" + Str(a) + "/" + Str(g) + "/" + Str(d))
  a = 56 : g = 92 : d = 153
  AnoSpaltenPassen(357, @n, @a, @g, @d)
  Assert(g = 80 And d = 81, "ungerader Rest: bei Gleichstand gibt die linke zuerst ab: " + Str(g) + "/" + Str(d))
  a = 56 : g = 92 : d = 154
  AnoSpaltenPassen(230, @n, @a, @g, @d)
  Assert(a = 44 And g = 44 And d = 44 And n = 98, "alle drei am Boden, dann gibt der Name nach: " + Str(n))
  a = 56 : g = 92 : d = 154
  Assert(AnoSpaltenPassen(100, @n, @a, @g, @d) = #True, "viel zu schmal")
  Assert(n = 44 And a = 44 And g = 44 And d = 44, "alle am Boden 44, Überlauf bleibt: " + Str(n) + "/" + Str(a) + "/" + Str(g) + "/" + Str(d))
EndProcedureUnit

ProcedureUnit Spalten_ausgeblendete_bleiben_0()
  Protected n, a = 0, g = 0, d = 0
  Assert(AnoSpaltenPassen(30, @n, @a, @g, @d) = #True, "nur Name, zu schmal")
  Assert(n = 44 And a = 0 And g = 0 And d = 0, "Name am Boden, Rest 0: " + Str(n))
  a = 0 : g = 0 : d = 154
  AnoSpaltenPassen(150, @n, @a, @g, @d)
  Assert(a = 0 And g = 0 And n = 75 And d = 75, "ausgeblendete Spalten bleiben 0: " + Str(n) + "/" + Str(d))
EndProcedureUnit
