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
