; Tests für src/kern/tippen.pbi (Tipp-Pause, TippFinden, Tempo) – pb test tests/test_tippen.pb
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/eintraege.pbi"
XIncludeFile "../src/kern/tippen.pbi"
PureUnitOptions(ThreadOnly)

Procedure Setze(Array z.Eintrag(1), pos.i, name.s, typ.i = #Typ_Datei)
  z(pos)\Name = name
  z(pos)\Typ = typ
EndProcedure

; --- TippLaeuft / TippZeichen ----------------------------------------------------------------------------------------
ProcedureUnit TippZeichen_klein_und_Umlaut()
  Protected t.TippStand
  AssertString(TippZeichen(t, "A", 1000), "a", "Groß wird klein")
  Assert(t\Zeit = 1000, "Zeit gesetzt")
  AssertString(TippZeichen(t, "B", 1100), "ab", "Großschreibung anhängen")
  Protected u.TippStand
  AssertString(TippZeichen(u, "Ä", 1000), "ä", "Umlaut klein und NFC")
EndProcedureUnit

ProcedureUnit TippLaeuft_Pause_genau_1200_ms()
  Protected t.TippStand
  Assert(Not TippLaeuft(t, 0), "leer tippt nicht")
  AssertString(TippZeichen(t, "a", 1000), "a")
  Assert(TippLaeuft(t, 1900), "900 ms: läuft")
  Assert(TippLaeuft(t, 2199), "1199 ms: läuft noch")
  Assert(Not TippLaeuft(t, 2200), "genau 1200 ms: vorbei")
  AssertString(TippZeichen(t, "b", 2200), "b", "nach Pause beginnt neues Wort")
  AssertString(TippZeichen(t, "c", 3399), "bc", "kurz vor Pause hängt an")
EndProcedureUnit

; --- TippFinden ------------------------------------------------------------------------------------------------------
ProcedureUnit TippFinden_erster_Treffer_und_blaettern_rundherum()
  Protected Dim z.Eintrag(4)
  Setze(z(), 0, "..", #Typ_Hoch)
  Setze(z(), 1, "anna")
  Setze(z(), 2, "bernd")
  Setze(z(), 3, "berta")
  Setze(z(), 4, "clara")
  Assert(TippFinden(z(), 5, -1, ".") = -1, ".. zählt nie")
  Assert(TippFinden(z(), 5, -1, "b") = 2, "erster b-Treffer von oben")
  Assert(TippFinden(z(), 5, 2, "b") = 3, "gleicher Buchstabe blättert weiter")
  Assert(TippFinden(z(), 5, 3, "b") = 2, "blättert rundherum")
  Assert(TippFinden(z(), 5, -1, "a") = 1, "a findet anna, nicht ..")
EndProcedureUnit

ProcedureUnit TippFinden_Wort_aus_mehreren_Zeichen()
  Protected Dim z.Eintrag(3)
  Setze(z(), 0, "anna")
  Setze(z(), 1, "bernd")
  Setze(z(), 2, "berlin")
  Setze(z(), 3, "berta")
  Assert(TippFinden(z(), 4, -1, "be") = 1, "Wort von oben")
  Assert(TippFinden(z(), 4, 1, "be") = 1, "Cursor bleibt, wenn er passt")
  Assert(TippFinden(z(), 4, 2, "be") = 2, "Cursor bleibt auch bei berlin")
  Assert(TippFinden(z(), 4, 2, "bert") = 3, "Cursor passt nicht, erster Treffer von oben")
  Assert(TippFinden(z(), 4, 1, "berlin") = 2, "längeres Wort")
EndProcedureUnit

ProcedureUnit TippFinden_aaa_blaettert_durch_a()
  Protected Dim z.Eintrag(2)
  Setze(z(), 0, "anna")
  Setze(z(), 1, "anton")
  Setze(z(), 2, "alma")
  Assert(TippFinden(z(), 3, -1, "aaa") = 0, "aaa von oben")
  Assert(TippFinden(z(), 3, 0, "aaa") = 1, "aaa blättert weiter")
  Assert(TippFinden(z(), 3, 1, "aaa") = 2, "aaa blättert noch weiter")
  Assert(TippFinden(z(), 3, 2, "aaa") = 0, "aaa rundherum")
EndProcedureUnit

ProcedureUnit TippFinden_nichts_und_leer()
  Protected Dim leer.Eintrag(0)
  Assert(TippFinden(leer(), 0, 0, "a") = -1, "leere Liste")
  Assert(TippFinden(leer(), 0, -1, "aaa") = -1, "leere Liste, langes Muster")
  Protected Dim z.Eintrag(1)
  Setze(z(), 0, "anna")
  Setze(z(), 1, "bernd")
  Assert(TippFinden(z(), 2, 0, "z") = -1, "nichts gefunden")
  Assert(TippFinden(z(), 2, 0, "") = -1, "leeres Muster")
EndProcedureUnit

ProcedureUnit TippFinden_Name_in_zerlegter_Umlautform_NFD()
  Protected Dim z.Eintrag(1)
  Setze(z(), 0, "A" + Chr($308) + "pfel")
  Setze(z(), 1, "Zebra")
  Protected t.TippStand
  Protected muster.s = TippZeichen(t, "Ä", 1000)
  AssertString(muster, "ä", "Muster ist klein und NFC")
  Assert(TippFinden(z(), 2, -1, muster) = 0, "ä findet NFD-Äpfel")
  Assert(TippFinden(z(), 2, -1, muster + "p") = 0, "Wort mit NFD-Namen")
EndProcedureUnit

ProcedureUnit TippFinden_20000_Eintraege_schnell()
  Protected Dim z.Eintrag(19999), i, t0, dauer, k
  For i = 0 To 19999
    z(i)\Name = "datei" + Str(i) + ".txt"
    z(i)\Typ = #Typ_Datei
  Next
  t0 = ElapsedMilliseconds()
  k = TippFinden(z(), 20000, 12345, "aaa")
  dauer = ElapsedMilliseconds() - t0
  Assert(k = -1, "nichts gefunden")
  Assert(dauer < 200, "schlechtester Fall unter 200 ms: " + Str(dauer) + " ms")
EndProcedureUnit
