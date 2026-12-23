; anordnung.pbi – Seiten nebeneinander oder untereinander, mit Hysterese (SimpliNC PB)
; Vorbild: ui/mainwindow.py _sync_panel_layout. Die Grenzen (Pixel) kommen vom Aufrufer, etwa aus der Schriftgröße.
; Alle Prozeduren beginnen mit "Ano".
;
;   Stehen die Seiten untereinander, wechselt erst eine Breite ab breitGrenze zu nebeneinander.
;   Stehen sie nebeneinander, wechselt erst eine Breite unter schmalGrenze zu untereinander.
;   Dazwischen bleibt es, wie es war. Das verhindert Flackern an der Grenze.

EnableExplicit

Enumeration Anordnung
  #Anordnung_Neben
  #Anordnung_Unter
EndEnumeration

; Liefert #Anordnung_Neben oder #Anordnung_Unter. Jeder andere Wert in "bisher" gilt als "nebeneinander".
Procedure.i AnoBestimmen(fensterBreite.i, schmalGrenze.i, breitGrenze.i, bisher.i)
  Protected grenze.i
  If bisher = #Anordnung_Unter
    grenze = breitGrenze
  Else
    grenze = schmalGrenze
  EndIf
  If fensterBreite < grenze
    ProcedureReturn #Anordnung_Unter
  EndIf
  ProcedureReturn #Anordnung_Neben
EndProcedure

; Spaltenbreiten der Dateiliste in den Platz einpassen (nach Original P-24/P-25, ui/panel.py). Alle Werte in Punkten.
; art/gr/dat kommen mit den Benutzerbreiten herein (0 = Spalte ausgeblendet) und gehen mit den wirksamen Breiten
; hinaus; name bekommt den Rest. Wird der Name zu schmal, greift die Schrumpf-Automatik: Die jeweils breiteste
; sichtbare Spalte über 44 (bei Gleichstand die linke) gibt 1 ab, bis die Summe passt. Stehen alle bei 44, gibt der
; Name bis 44 nach; ein Rest läuft rechts über (wird abgeschnitten). Rückgabe #True, wenn die Automatik gebraucht wurde.
; ABWEICHUNG vom Original (bewusst, Mikes Bild 20.12.2026): Dort darf der Name bis 56 schrumpfen, bevor die anderen
; nachgeben – dann sieht man in schmalen Listen nur noch Symbole. Hier behält der Name die halbe Breite, höchstens 140.
#Ano_SpalteMin = 56
#Ano_SpalteMinAuto = 44
#Ano_NameSoll = 140
Procedure.i AnoSpaltenPassen(platz.i, *name.Integer, *art.Integer, *gr.Integer, *dat.Integer)
  Protected Dim b.i(3), i.i, beste.i, summe.i, nameMin.i
  b(1) = *art\i : b(2) = *gr\i : b(3) = *dat\i
  For i = 1 To 3 : If b(i) < 0 : b(i) = 0 : EndIf : Next
  nameMin = platz / 2
  If nameMin > #Ano_NameSoll : nameMin = #Ano_NameSoll : EndIf
  If nameMin < #Ano_SpalteMin : nameMin = #Ano_SpalteMin : EndIf
  b(0) = platz - b(1) - b(2) - b(3)
  If b(0) >= nameMin
    *name\i = b(0)
    ProcedureReturn #False
  EndIf
  b(0) = nameMin
  summe = b(0) + b(1) + b(2) + b(3)
  While summe > platz
    beste = -1
    For i = 1 To 3
      If b(i) > #Ano_SpalteMinAuto
        If beste = -1 : beste = i : ElseIf b(i) > b(beste) : beste = i : EndIf
      EndIf
    Next
    If beste = -1
      If b(0) <= #Ano_SpalteMinAuto : Break : EndIf       ; alles am Boden: Überlauf bleibt
      beste = 0
    EndIf
    b(beste) - 1 : summe - 1
  Wend
  *name\i = b(0) : *art\i = b(1) : *gr\i = b(2) : *dat\i = b(3)
  ProcedureReturn #True
EndProcedure

; Untere Funktionsleiste: textbreiter Umbruch wie im Original (F-33 / ui/buttonbar.py).
; Eingabe: k(0..anzahl-1)\NatBreite (natürliche Breite jedes Knopfs), leistenBreite, knopfH, luecke.
; Ausgabe: k()\X, k()\Y (ab 0 in der Leiste), k()\Breite. Rückgabe: Gesamthöhe der Leiste.
Structure AnoKnopf
  NatBreite.i
  X.i
  Y.i
  Breite.i
EndStructure

Procedure.i AnoKnopfleiste(Array k.AnoKnopf(1), anzahl.i, leistenBreite.i, knopfH.i, luecke.i = 4)
  Protected i.i, j.i, zeileStart.i = 0, belegt.i = 0, y.i = 0, x.i
  Protected n.i, natSumme.i, frei.i, extra.i, rest.i, b.i, abschliessen.i
  If anzahl <= 0 Or ArraySize(k()) < anzahl - 1 : ProcedureReturn 0 : EndIf
  For i = 0 To anzahl
    abschliessen = #False
    If i = anzahl
      abschliessen = Bool(i > zeileStart)
    Else
      b = k(i)\NatBreite : If b < 1 : b = 1 : EndIf
      If i > zeileStart And belegt + luecke + b > leistenBreite
        abschliessen = #True
      EndIf
    EndIf
    If abschliessen
      n = i - zeileStart
      natSumme = 0
      For j = zeileStart To i - 1
        b = k(j)\NatBreite : If b < 1 : b = 1 : EndIf
        natSumme + b
      Next
      natSumme + (n - 1) * luecke
      frei = leistenBreite - natSumme
      If frei < 0 : frei = 0 : EndIf
      extra = frei / n
      rest = frei % n
      x = 0
      For j = zeileStart To i - 1
        b = k(j)\NatBreite : If b < 1 : b = 1 : EndIf
        k(j)\X = x
        k(j)\Y = y
        k(j)\Breite = b + extra + Bool((j - zeileStart) < rest)
        x + k(j)\Breite + luecke
      Next
      y + knopfH + luecke
      zeileStart = i
      belegt = 0
    EndIf
    If i < anzahl
      b = k(i)\NatBreite : If b < 1 : b = 1 : EndIf
      If i > zeileStart : belegt + luecke : EndIf
      belegt + b
    EndIf
  Next
  If y > 0 : ProcedureReturn y - luecke : EndIf
  ProcedureReturn 0
EndProcedure

; Dynamische Fensterhöhen im gestapelten Modus (nach Original F-29 / ui/heightfit.py).
; Wer weniger braucht als seine anteilige Nutzerhöhe, gibt den Überschuss erst nach unten, dann nach oben weiter.
Procedure AnoHoehenPassen(gesamt.i, basisOben.i, basisUnten.i, bedarfOben.i, bedarfUnten.i, minH.i, *oben.Integer, *unten.Integer)
  Protected s0.i, s1.i, b0.i, b1.i, n0.i, n1.i, summe.i, rest.i, nimm.i
  If gesamt <= 0
    *oben\i = 0 : *unten\i = 0 : ProcedureReturn
  EndIf
  If minH < 1 : minH = 1 : EndIf
  If minH * 2 > gesamt : minH = gesamt / 2 : EndIf
  b0 = basisOben : If b0 < 1 : b0 = 1 : EndIf
  b1 = basisUnten : If b1 < 1 : b1 = 1 : EndIf
  n0 = bedarfOben : If n0 < minH : n0 = minH : EndIf
  n1 = bedarfUnten : If n1 < minH : n1 = minH : EndIf
  summe = b0 + b1
  s0 = (gesamt * b0) / summe
  s1 = gesamt - s0
  rest = 0
  If s0 > n0
    rest = s0 - n0 : s0 = n0
  EndIf
  s1 + rest : rest = 0
  If s1 > n1
    rest = s1 - n1 : s1 = n1
  EndIf
  If rest > 0 And n1 > s1
    nimm = n1 - s1 : If nimm > rest : nimm = rest : EndIf
    s1 + nimm : rest - nimm
  EndIf
  If rest > 0 And n0 > s0
    nimm = n0 - s0 : If nimm > rest : nimm = rest : EndIf
    s0 + nimm : rest - nimm
  EndIf
  s1 + rest
  If s0 < minH : s0 = minH : s1 = gesamt - s0 : EndIf
  If s1 < minH : s1 = minH : s0 = gesamt - s1 : EndIf
  *oben\i = s0 : *unten\i = s1
EndProcedure

; --- Drei gestapelte Fenster (22.12.2026, Original F-29) --------------------------------------------------------------
; Verteilt die Höhe auf n Fenster (Felder 0 … n-1 von oben nach unten): erst im Verhältnis der Nutzerhöhen, dann gibt, wer
; weniger braucht, den Überschuss nach unten und danach nach oben weiter; ein Rest geht ans unterste. Keines unter minH.
Procedure AnoHoehenVerteilen(n.i, gesamt.i, minH.i, Array basis.i(1), Array bedarf.i(1), Array ziel.i(1))
  Protected i.i, j.i, summe.i, rest.i, nimm.i
  If n < 1 : ProcedureReturn : EndIf
  If gesamt <= 0
    For i = 0 To n - 1 : ziel(i) = 0 : Next
    ProcedureReturn
  EndIf
  If minH < 1 : minH = 1 : EndIf
  If minH * n > gesamt : minH = gesamt / n : EndIf
  For i = 0 To n - 1
    If basis(i) < 1 : basis(i) = 1 : EndIf
    If bedarf(i) < minH : bedarf(i) = minH : EndIf
    summe + basis(i)
  Next
  rest = gesamt
  For i = 0 To n - 1
    ziel(i) = (gesamt * basis(i)) / summe : rest - ziel(i)
  Next
  ziel(n - 1) + rest : rest = 0
  For i = 0 To n - 1
    ziel(i) + rest : rest = 0
    If ziel(i) > bedarf(i) : rest = ziel(i) - bedarf(i) : ziel(i) = bedarf(i) : EndIf
  Next
  For i = n - 1 To 0 Step -1
    nimm = bedarf(i) - ziel(i)
    If nimm > rest : nimm = rest : EndIf
    If nimm > 0 : ziel(i) + nimm : rest - nimm : EndIf
  Next
  ziel(n - 1) + rest
  ; Mindesthöhe: beim jeweils größten Fenster holen
  For i = 0 To n - 1
    While ziel(i) < minH
      summe = 0
      For j = 1 To n - 1 : If ziel(j) > ziel(summe) : summe = j : EndIf : Next
      nimm = minH - ziel(i)
      If ziel(summe) - nimm < minH : nimm = ziel(summe) - minH : EndIf
      If nimm <= 0 : Break : EndIf
      ziel(summe) - nimm : ziel(i) + nimm
    Wend
  Next
EndProcedure

; Anteile oben/mitte (unten = Rest) gültig machen: jedes Fenster behält mindestens 6 %; Unsinn (≤ 0) → Drittel.
#ANO_MIN_ANTEIL = 0.06
Procedure AnoAnteileDrei(*oben.Double, *mitte.Double)
  Protected zuviel.d
  If *oben\d <= 0 Or *mitte\d <= 0 Or *oben\d >= 1 Or *mitte\d >= 1
    *oben\d = 1.0 / 3 : *mitte\d = 1.0 / 3
    ProcedureReturn
  EndIf
  If *oben\d < #ANO_MIN_ANTEIL : *oben\d = #ANO_MIN_ANTEIL : EndIf
  If *mitte\d < #ANO_MIN_ANTEIL : *mitte\d = #ANO_MIN_ANTEIL : EndIf
  zuviel = *oben\d + *mitte\d - (1.0 - #ANO_MIN_ANTEIL)
  If zuviel > 0
    If *oben\d > *mitte\d : *oben\d - zuviel : Else : *mitte\d - zuviel : EndIf
  EndIf
  If *oben\d < #ANO_MIN_ANTEIL Or *mitte\d < #ANO_MIN_ANTEIL : *oben\d = 1.0 / 3 : *mitte\d = 1.0 / 3 : EndIf      ; beschädigte Einstellungen
EndProcedure

; Teiler bei drei Fenstern ziehen.
; griff 0 = zwischen oben und Mitte (unten bleibt), 1 = zwischen Mitte und unten (oben bleibt).
; pos = Lage des Teilers als Anteil der Listenhöhe (ohne Mittelsteg und Griffe).
Procedure AnoTeilungDrei(griff.i, pos.d, *oben.Double, *mitte.Double)
  Protected summe.d
  AnoAnteileDrei(*oben, *mitte)
  summe = *oben\d + *mitte\d
  If griff = 0
    If pos < #ANO_MIN_ANTEIL : pos = #ANO_MIN_ANTEIL : EndIf
    If pos > summe - #ANO_MIN_ANTEIL : pos = summe - #ANO_MIN_ANTEIL : EndIf
    *oben\d = pos : *mitte\d = summe - pos
  Else
    If pos < *oben\d + #ANO_MIN_ANTEIL : pos = *oben\d + #ANO_MIN_ANTEIL : EndIf
    If pos > 1.0 - #ANO_MIN_ANTEIL : pos = 1.0 - #ANO_MIN_ANTEIL : EndIf
    *mitte\d = pos - *oben\d
  EndIf
EndProcedure

; --- Weiches Rollen (22.12.2026) ------------------------------------------------------------------------------------
; Rollstand = erste Zeile (oben) + Versatz in Pixeln innerhalb dieser Zeile (0 … zeileH-1).
; Höhe, bei der unten keine Zeile angeschnitten ist: die Unterkante aus kanten(), die soll am nächsten liegt, höchstens hoechstens.
; Passt alles hinein (soll >= inhalt) oder gibt es keine passende Kante, bleibt es bei soll.
Procedure.i AnoEinrasten(soll.i, hoechstens.i, inhalt.i, List kanten.i())
  Protected beste.i = -1
  If soll >= inhalt : ProcedureReturn soll : EndIf
  ForEach kanten()
    If kanten() > 0 And kanten() <= hoechstens And (beste < 0 Or Abs(kanten() - soll) < Abs(beste - soll)) : beste = kanten() : EndIf
  Next
  If beste < 0 : ProcedureReturn soll : EndIf
  ProcedureReturn beste
EndProcedure

; Setzt den Rollstand auf pos (Pixel ab Listenanfang) und hält ihn im gültigen Bereich. hoehe = sichtbare Zeilenfläche.
; Steht die Liste schon tiefer (Taste „Ende“ rastet auf ganze Zeilen ein), gilt dieser Stand als Grenze: kein Rucken.
Procedure AnoRollenAuf(pos.i, zeileH.i, anzahl.i, hoehe.i, *oben.Integer, *versatz.Integer)
  Protected grenze.i, jetzt.i
  If zeileH <= 0 : ProcedureReturn : EndIf
  jetzt = *oben\i * zeileH + *versatz\i
  grenze = anzahl * zeileH - hoehe
  If grenze < 0 : grenze = 0 : EndIf
  If jetzt > grenze And pos > grenze And anzahl * zeileH > hoehe
    If pos > jetzt : pos = jetzt : EndIf
  ElseIf pos > grenze
    pos = grenze
  EndIf
  If pos < 0 : pos = 0 : EndIf
  *oben\i = pos / zeileH
  *versatz\i = pos % zeileH
EndProcedure

; --- Wechsel zwischen Quer- und Hochkant-Monitor (Mike 22.12.2026) ---------------------------------------------------
; Hochkant: Fenster links anlegen und bis zum rechten Rand. Zurück auf Querformat: vorherige Größe wieder herstellen.
; Alle Maße in Punkten; sicht* = nutzbare Fläche des neuen Bildschirms (ohne Menüleiste und Dock), y nach unten.
; querB/querH merken die Größe vom Querformat (0 = unbekannt). Rückgabe #True, wenn das Fenster geändert werden soll.
Structure AnoRahmen
  X.i
  Y.i
  B.i
  H.i
EndStructure

Procedure.i AnoSchirmWechsel(warHoch.i, istHoch.i, *sicht.AnoRahmen, *f.AnoRahmen, *querB.Integer, *querH.Integer)
  If istHoch
    If Not warHoch
      *querB\i = *f\B : *querH\i = *f\H
    EndIf
    *f\X = *sicht\X
    *f\B = *sicht\B
    ProcedureReturn #True
  EndIf
  If warHoch And *querB\i > 0 And *querH\i > 0
    *f\B = *querB\i : *f\H = *querH\i
    If *f\B > *sicht\B : *f\B = *sicht\B : EndIf
    If *f\H > *sicht\H : *f\H = *sicht\H : EndIf
    If *f\X + *f\B > *sicht\X + *sicht\B : *f\X = *sicht\X + *sicht\B - *f\B : EndIf
    If *f\X < *sicht\X : *f\X = *sicht\X : EndIf
    If *f\Y + *f\H > *sicht\Y + *sicht\H : *f\Y = *sicht\Y + *sicht\H - *f\H : EndIf
    If *f\Y < *sicht\Y : *f\Y = *sicht\Y : EndIf
    ProcedureReturn #True
  EndIf
  ProcedureReturn #False
EndProcedure

; Legt *f mittig über *haupt und schiebt es ganz in die nutzbare Fläche *sicht (Innenmaße, wie MacSchirm sie liefert).
; Ist *f höher als die Fläche, wird die Höhe gekürzt; oben und links haben Vorrang, damit Titelleiste und Anfang sichtbar sind.
Procedure AnoInsBild(*sicht.AnoRahmen, *haupt.AnoRahmen, *f.AnoRahmen)
  If *f\H > *sicht\H : *f\H = *sicht\H : EndIf
  *f\X = *haupt\X + (*haupt\B - *f\B) / 2
  *f\Y = *haupt\Y + (*haupt\H - *f\H) / 2
  *f\X = MaxI(*sicht\X, MinI(*f\X, *sicht\X + *sicht\B - *f\B))
  *f\Y = MaxI(*sicht\Y, MinI(*f\Y, *sicht\Y + *sicht\H - *f\H))
EndProcedure
