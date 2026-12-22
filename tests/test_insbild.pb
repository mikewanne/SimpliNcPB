; Tests für AnoInsBild (anordnung.pbi): Dialog mittig über dem Hauptfenster und ganz im Bild.
EnableExplicit
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/anordnung.pbi"

; Fläche, Hauptfenster, Fenstergröße → „X Y B H“
Procedure.s InsBild(sx, sy, sb, sh, hx, hy, hb, hh, b, h)
  Protected s.AnoRahmen, hp.AnoRahmen, f.AnoRahmen
  s\X = sx : s\Y = sy : s\B = sb : s\H = sh
  hp\X = hx : hp\Y = hy : hp\B = hb : hp\H = hh
  f\X = -9999 : f\Y = -9999 : f\B = b : f\H = h
  AnoInsBild(@s, @hp, @f)
  ProcedureReturn Str(f\X) + " " + Str(f\Y) + " " + Str(f\B) + " " + Str(f\H)
EndProcedure

Procedure Gleich(ist.s, soll.s)
  Assert(Bool(ist = soll), "ist [" + ist + "] soll [" + soll + "]")
EndProcedure

ProcedureUnit Normal_mittig()
  Gleich(InsBild(0, 25, 1440, 850, 200, 100, 1000, 700, 400, 300), "500 300 400 300")
EndProcedureUnit

ProcedureUnit Unten_ausserhalb()
  Gleich(InsBild(0, 25, 1440, 850, 200, 700, 1000, 600, 400, 300), "500 575 400 300")
EndProcedureUnit

ProcedureUnit Oben_ausserhalb()
  Gleich(InsBild(0, 25, 1440, 850, 200, -400, 1000, 600, 400, 300), "500 25 400 300")
EndProcedureUnit

ProcedureUnit Rechts_ausserhalb()
  Gleich(InsBild(0, 25, 1440, 850, 1300, 100, 600, 700, 400, 300), "1040 300 400 300")
EndProcedureUnit

ProcedureUnit Links_ausserhalb()
  Gleich(InsBild(0, 25, 1440, 850, -500, 100, 600, 700, 400, 300), "0 300 400 300")
EndProcedureUnit

ProcedureUnit Hochkant_negatives_y_bleibt()
  Gleich(InsBild(1600, -95, 900, 1568, 1600, -95, 900, 400, 500, 300), "1800 -45 500 300")
EndProcedureUnit

ProcedureUnit Hochkant_Raender()
  Gleich(InsBild(1600, -95, 900, 1568, 1000, -600, 600, 400, 500, 300), "1600 -95 500 300")
  Gleich(InsBild(1600, -95, 900, 1568, 2400, 1400, 600, 400, 500, 300), "2000 1173 500 300")
EndProcedureUnit

ProcedureUnit Zu_hoch_wird_gekuerzt()
  Gleich(InsBild(1600, -95, 900, 1568, 1700, 200, 700, 500, 500, 2000), "1800 -95 500 1568")
EndProcedureUnit

ProcedureUnit Zu_breit_links_hat_Vorrang()
  Gleich(InsBild(0, 25, 1440, 850, 200, 100, 1000, 700, 1600, 300), "0 300 1600 300")
EndProcedureUnit
