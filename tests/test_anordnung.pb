; PureUnit-Tests für src/kern/anordnung.pbi – ausführen: pb test tests/test_anordnung.pb
; Beispielgrenzen: schmal = 1000, breit = 1100 (Hysterese von 100 Pixeln).
XIncludeFile "../src/werkzeugkasten.pbi"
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

; --- Untere Funktionsleiste (ButtonBar.reflow, F-33) & dynamische Stapelhöhen (F-29) · 21.12.2026 ---------------------
ProcedureUnit Knopfleiste_einzeilig_wenn_natuerliche_Breiten_passen()
  ; Mikes 6 Knöpfe bei Fensterbreite 697: passen locker in 1 Zeile (vorher 2 Zeilen wegen fixer 118 px je Knopf)
  Protected Dim k.AnoKnopf(5), h.i
  k(0)\NatBreite = 55 : k(1)\NatBreite = 68 : k(2)\NatBreite = 115
  k(3)\NatBreite = 99 : k(4)\NatBreite = 76 : k(5)\NatBreite = 98
  h = AnoKnopfleiste(k(), 6, 697, 26, 4)
  Assert(h = 26, "eine Zeile hoch 26 px: " + Str(h))
  Assert(k(0)\Y = 0 And k(5)\Y = 0, "alle Knöpfe in Zeile 0")
  Assert(k(5)\X + k(5)\Breite = 697, "Zeile füllt Breite exakt aus: " + Str(k(5)\X + k(5)\Breite))
  Assert(k(2)\Breite > k(0)\Breite, "langer Text bleibt breiter als kurzer")
EndProcedureUnit

ProcedureUnit Knopfleiste_bricht_bei_schmaler_Breite_sauber_um()
  Protected Dim k.AnoKnopf(5), h.i
  k(0)\NatBreite = 55 : k(1)\NatBreite = 68 : k(2)\NatBreite = 115
  k(3)\NatBreite = 99 : k(4)\NatBreite = 76 : k(5)\NatBreite = 98
  h = AnoKnopfleiste(k(), 6, 400, 26, 4)
  Assert(h = 56, "zwei Zeilen: 26 + 4 + 26 = 56, ist " + Str(h))
  Assert(k(0)\Y = 0 And k(3)\Y = 0, "erste 4 Knöpfe in Zeile 0")
  Assert(k(4)\Y = 30 And k(5)\Y = 30, "letzte 2 Knöpfe in Zeile 1")
  Assert(k(3)\X + k(3)\Breite = 400, "Zeile 0 füllt 400 exakt")
  Assert(k(5)\X + k(5)\Breite = 400, "Zeile 1 füllt 400 exakt")
EndProcedureUnit

ProcedureUnit Stapelhoehen_reichen_Ueberschuss_weiter()
  Protected o.i, u.i
  ; Unten kurz (150), oben voll (600), Gesamt 500, Basis 50/50 → unten 150, oben bekommt 350
  AnoHoehenPassen(500, 250, 250, 600, 150, 60, @o, @u)
  Assert(o = 350 And u = 150, "Überschuss von unten wandert nach oben: " + Str(o) + "/" + Str(u))
  ; Oben kurz (120), unten voll (600) → oben 120, unten 380
  AnoHoehenPassen(500, 250, 250, 120, 600, 60, @o, @u)
  Assert(o = 120 And u = 380, "Überschuss von oben wandert nach unten: " + Str(o) + "/" + Str(u))
  ; Beide kurz (100, 100) → oben 100, Rest ans untere Fenster (400)
  AnoHoehenPassen(500, 250, 250, 100, 100, 60, @o, @u)
  Assert(o = 100 And u = 400, "beide satt: Rest nach unten: " + Str(o) + "/" + Str(u))
  ; Beide voll → Basis-Verhältnis bleibt erhalten
  AnoHoehenPassen(500, 300, 200, 800, 800, 60, @o, @u)
  Assert(o = 300 And u = 200, "beide voll: Basis bleibt: " + Str(o) + "/" + Str(u))
  ; Mindestgröße wird nie unterschritten
  AnoHoehenPassen(500, 250, 250, 10, 800, 60, @o, @u)
  Assert(o = 60 And u = 440, "Mindesthöhe 60 eingehalten: " + Str(o) + "/" + Str(u))
EndProcedureUnit

ProcedureUnit Drei_Fenster_Hoehen()
  Protected Dim b.i(2), Dim n.i(2), Dim z.i(2), i.i, lauf.i, gesamt.i, m.i
  b(0) = 200 : b(1) = 200 : b(2) = 200 : n(0) = 900 : n(1) = 900 : n(2) = 900
  AnoHoehenVerteilen(3, 601, 50, b(), n(), z())
  Assert(z(0) = 200 And z(1) = 200 And z(2) = 201, "alle voll: Nutzerhöhen, Rest unten")
  n(1) = 80
  AnoHoehenVerteilen(3, 600, 50, b(), n(), z())
  Assert(z(0) = 200 And z(1) = 80 And z(2) = 320, "kurze Mitte gibt nach unten ab")
  n(0) = 900 : n(1) = 80 : n(2) = 100
  AnoHoehenVerteilen(3, 600, 50, b(), n(), z())
  Assert(z(0) = 420 And z(1) = 80 And z(2) = 100, "Mitte und unten kurz: oben bekommt alles")
  n(0) = 60 : n(1) = 60 : n(2) = 60
  AnoHoehenVerteilen(3, 600, 50, b(), n(), z())
  Assert(z(0) = 60 And z(1) = 60 And z(2) = 480, "alle satt: Rest unten")
  ; Zufall: Summe stimmt immer, keines unter der Mindesthöhe
  RandomSeed(7)
  For lauf = 1 To 3000
    gesamt = Random(1500, 1)
    For i = 0 To 2 : b(i) = Random(1000) : n(i) = Random(3000) : Next
    m = 60 : If m * 3 > gesamt : m = gesamt / 3 : EndIf
    AnoHoehenVerteilen(3, gesamt, 60, b(), n(), z())
    If z(0) + z(1) + z(2) <> gesamt Or z(0) < m Or z(1) < m Or z(2) < m
      Assert(#False, "Lauf " + Str(lauf) + ": " + Str(gesamt) + " → " + Str(z(0)) + "/" + Str(z(1)) + "/" + Str(z(2)))
    EndIf
  Next
EndProcedureUnit

ProcedureUnit Drei_Fenster_Teiler()
  Protected o.d = 0.3, m.d = 0.3
  AnoTeilungDrei(0, 0.4, @o, @m)
  Assert(Abs(o - 0.4) < 0.0001 And Abs(m - 0.2) < 0.0001, "oberer Teiler: unten bleibt")
  AnoTeilungDrei(1, 0.8, @o, @m)
  Assert(Abs(o - 0.4) < 0.0001 And Abs(m - 0.4) < 0.0001, "unterer Teiler: oben bleibt")
  AnoTeilungDrei(0, 5, @o, @m)
  Assert(Abs(m - #ANO_MIN_ANTEIL) < 0.0001 And Abs(o + m - 0.8) < 0.0001, "Mitte behält ihr Minimum")
  AnoTeilungDrei(1, 5, @o, @m)
  Assert(Abs(o + m - (1 - #ANO_MIN_ANTEIL)) < 0.0001, "unten behält sein Minimum")
  o = 0 : m = 0
  AnoTeilungDrei(0, 0.4, @o, @m)
  Assert(Abs(o - 0.4) < 0.0001 And Abs(o + m - 2.0 / 3) < 0.0001, "ungültige Werte: neu mit Dritteln")
  o = 0.5 : m = 0.49
  AnoAnteileDrei(@o, @m)
  Assert(Abs(o - 0.45) < 0.0001 And Abs(m - 0.49) < 0.0001, "zu wenig für unten: das größte gibt ab")
EndProcedureUnit

ProcedureUnit Fensterhoehe_rastet_auf_ganze_Zeilen()
  Protected NewList k.i()
  AddElement(k()) : k() = 30 : AddElement(k()) : k() = 57 : AddElement(k()) : k() = 84 : AddElement(k()) : k() = 115
  Assert(AnoEinrasten(60, 999, 115, k()) = 57, "knapp darüber: zurück auf die Zeile")
  Assert(AnoEinrasten(80, 999, 115, k()) = 84, "knapp darunter: noch die ganze Zeile")
  Assert(AnoEinrasten(80, 82, 115, k()) = 57, "kein Platz zum Wachsen: die Zeile davor")
  Assert(AnoEinrasten(57, 999, 115, k()) = 57, "passt schon")
  Assert(AnoEinrasten(300, 999, 115, k()) = 300, "alles sichtbar: Höhe bleibt frei")
  Assert(AnoEinrasten(20, 25, 115, k()) = 20, "keine Kante erreichbar: nichts tun")
  ClearList(k()) : Assert(AnoEinrasten(80, 999, 115, k()) = 80, "leere Liste: nichts tun")
EndProcedureUnit
