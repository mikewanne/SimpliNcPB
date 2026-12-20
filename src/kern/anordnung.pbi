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
