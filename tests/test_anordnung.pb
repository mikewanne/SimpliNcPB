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
