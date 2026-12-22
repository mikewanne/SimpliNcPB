; Tests für leistenordnung.pbi (reine Listen, keine Dateizugriffe)
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/kern/leistenordnung.pbi"

Procedure Ort_dazu(List o.Ort(), pfad.s, gruppe.i = #Gruppe_Orte)
  LastElement(o())
  AddElement(o())
  o()\Name = "N " + pfad
  o()\Pfad = pfad
  o()\Gruppe = gruppe
EndProcedure

; Laufwerk, Orte /a/ /b, Favorit, Ort /c – die Gruppen liegen absichtlich verschränkt
Procedure Beispiel(List o.Ort())
  Ort_dazu(o(), "/lw", #Gruppe_Laufwerke)
  Ort_dazu(o(), "/a/")
  Ort_dazu(o(), "/b")
  Ort_dazu(o(), "/fav", #Gruppe_Favoriten)
  Ort_dazu(o(), "/c")
EndProcedure

Procedure Fuellen(List l.s(), werte.s)          ; durch | getrennt
  Protected i
  ClearList(l())
  If werte = "" : ProcedureReturn : EndIf
  For i = 1 To CountString(werte, "|") + 1
    AddElement(l()) : l() = StringField(werte, i, "|")
  Next
EndProcedure

Procedure.s Text(List l.s())
  Protected t.s
  ForEach l()
    t + l() + "|"
  Next
  ProcedureReturn t
EndProcedure

Procedure.s Pfade(List o.Ort())                 ; prüft nebenbei, dass Name und Gruppe mitwandern
  Protected t.s
  ForEach o()
    If o()\Name <> "N " + o()\Pfad : t + "FALSCHER NAME " : EndIf
    t + Str(o()\Gruppe) + ":" + o()\Pfad + "|"
  Next
  ProcedureReturn t
EndProcedure

ProcedureUnit Enthaelt_mit_und_ohne_Schraegstrich()
  NewList l.s()
  Assert(Not LoEnthaelt(l(), "/a"), "leere Liste")
  Fuellen(l(), "/a/|/b|/")
  Assert(LoEnthaelt(l(), "/a"))
  Assert(LoEnthaelt(l(), "/b/"))
  Assert(LoEnthaelt(l(), "/"))
  Assert(Not LoEnthaelt(l(), "/c"))
  Assert(Not LoEnthaelt(l(), ""))
EndProcedureUnit

ProcedureUnit Ordnen_andere_Gruppen_bleiben()
  NewList o.Ort()
  NewList f.s()
  Beispiel(o())
  Fuellen(f(), "/c|/fav|/a|/lw|/b/")
  LoOrdnen(o(), f())
  Assert(Pfade(o()) = "0:/lw|1:/c|1:/a/|2:/fav|1:/b|", Pfade(o()))
EndProcedureUnit

ProcedureUnit Ordnen_Unbekannte_ans_Ende()
  NewList o.Ort()
  NewList f.s()
  Beispiel(o())
  Fuellen(f(), "/weg|/c")                       ; /weg fehlt gerade, /a und /b sind unbekannt
  LoOrdnen(o(), f())
  Assert(Pfade(o()) = "0:/lw|1:/c|1:/a/|2:/fav|1:/b|", Pfade(o()))
  Assert(Text(f()) = "/weg|/c|", "Folge bleibt unverändert")
EndProcedureUnit

ProcedureUnit Ordnen_doppelte_Eintraege_in_der_Folge()
  NewList o.Ort()
  NewList f.s()
  Beispiel(o())
  Fuellen(f(), "/c|/c/|/b|/c|/a")
  LoOrdnen(o(), f())
  Assert(Pfade(o()) = "0:/lw|1:/c|1:/b|2:/fav|1:/a/|", Pfade(o()))
EndProcedureUnit

ProcedureUnit Ordnen_gleicher_Pfad_zweimal()
  NewList o.Ort()
  NewList f.s()
  Ort_dazu(o(), "/a") : Ort_dazu(o(), "/a/") : Ort_dazu(o(), "/b")
  Fuellen(f(), "/b|/a")
  LoOrdnen(o(), f())
  Assert(Pfade(o()) = "1:/b|1:/a|1:/a/|", Pfade(o()))
EndProcedureUnit

ProcedureUnit Ordnen_leere_Listen()
  NewList o.Ort()
  NewList f.s()
  LoOrdnen(o(), f())
  Fuellen(f(), "/a|/b")
  LoOrdnen(o(), f())
  Assert(ListSize(o()) = 0)
  Beispiel(o())
  ClearList(f())
  LoOrdnen(o(), f())
  Assert(Pfade(o()) = "0:/lw|1:/a/|1:/b|2:/fav|1:/c|", Pfade(o()))
EndProcedureUnit

ProcedureUnit Verschieben_vor_Ort_und_ans_Ende()
  NewList o.Ort()
  NewList f.s()
  Beispiel(o())
  Assert(LoVerschieben(o(), f(), "/c/", "/a"))
  Assert(Text(f()) = "/c|/a|/b|", Text(f()))     ; nur Orte, ohne Schrägstrich am Ende
  Assert(LoVerschieben(o(), f(), "/c", ""))
  Assert(Text(f()) = "/a|/b|/c|", Text(f()))
EndProcedureUnit

ProcedureUnit Verschieben_vor_sich_selbst()
  NewList o.Ort()
  NewList f.s()
  Beispiel(o())
  Fuellen(f(), "/a|/b|/c")
  Assert(Not LoVerschieben(o(), f(), "/b", "/b"))
  Assert(Not LoVerschieben(o(), f(), "/a", "/a/"), "Schrägstrich ist derselbe Ort")
  Assert(Text(f()) = "/a|/b|/c|", Text(f()))
EndProcedureUnit

ProcedureUnit Verschieben_Unbekanntes_wird_abgelehnt()
  NewList o.Ort()
  NewList f.s()
  Beispiel(o())
  Fuellen(f(), "/a|/b|/c")
  Assert(Not LoVerschieben(o(), f(), "/a", "/gibtsnicht"), "unbekanntes Ziel")
  Assert(Not LoVerschieben(o(), f(), "/gibtsnicht", "/a"), "unbekannter Ort")
  Assert(Not LoVerschieben(o(), f(), "/fav", "/a"), "Favorit ist kein Ort")
  Assert(Text(f()) = "/a|/b|/c|", Text(f()))
EndProcedureUnit

ProcedureUnit Verschieben_fehlende_behalten_Platz()
  NewList o.Ort()
  NewList f.s()
  Beispiel(o())
  Fuellen(f(), "/a|/cloud|/b|/c")
  Assert(LoVerschieben(o(), f(), "/c", "/b"))
  Assert(Text(f()) = "/a|/cloud|/c|/b|", Text(f()))
  Assert(LoVerschieben(o(), f(), "/a", "/cloud"), "vor gemerkten, gerade fehlenden Ort")
  Assert(Text(f()) = "/a|/cloud|/c|/b|", Text(f()))
  Assert(LoVerschieben(o(), f(), "/b", "/a"))
  Assert(Text(f()) = "/b|/a|/cloud|/c|", Text(f()))
EndProcedureUnit

ProcedureUnit Verschieben_doppelte_Eintraege()
  NewList o.Ort()
  NewList f.s()
  Beispiel(o())
  Fuellen(f(), "/c/|/a|/c|/b")
  Assert(LoVerschieben(o(), f(), "/c", "/b"))
  Assert(Text(f()) = "/a|/c|/b|", Text(f()))
EndProcedureUnit

ProcedureUnit Zeigen_aus_und_ein()
  NewList aus.s()
  LoZeigen(aus(), "/a", #True)
  Assert(ListSize(aus()) = 0, "Einblenden bei leerer Liste")
  LoZeigen(aus(), "/a/", #False)
  LoZeigen(aus(), "/b", #False)
  LoZeigen(aus(), "/a", #False)
  Assert(Text(aus()) = "/b|/a|", Text(aus()))
  LoZeigen(aus(), "/b/", #True)
  Assert(Text(aus()) = "/a|", Text(aus()))
  Fuellen(aus(), "/x/|/y|/x")
  LoZeigen(aus(), "/x", #True)
  Assert(Text(aus()) = "/y|", "alle Doppelten entfernt")
EndProcedureUnit

ProcedureUnit Ausblenden_nur_Gruppe_Orte()
  NewList o.Ort()
  NewList aus.s()
  Beispiel(o())
  Assert(LoAusblenden(o(), aus()) = 0, "nichts ausgeblendet")
  Fuellen(aus(), "/a|/c/|/lw|/fav|/weg|/a/")
  Assert(LoAusblenden(o(), aus()) = 2)
  Assert(Pfade(o()) = "0:/lw|1:/b|2:/fav|", Pfade(o()))
  ClearList(o())
  Assert(LoAusblenden(o(), aus()) = 0, "keine Orte")
EndProcedureUnit

ProcedureUnit Breite_Grenzen()
  Assert(LoBreite(250, 1200) = 250)
  Assert(LoBreite(0, 1200) = 120, "Mindestbreite")
  Assert(LoBreite(900, 1200) = 420, "Höchstbreite")
  Assert(LoBreite(900, 600) = 260, "Fenster minus 340")
  Assert(LoBreite(900, 200) = 160, "sehr schmales Fenster")
  Assert(LoBreite(900, 0) = 160)
  Assert(LoBreite(50, 200) = 120)
EndProcedureUnit

ProcedureUnit Knopfgroesse_Grenzen()
  Assert(LoKnopfGroesse(0) = 32)
  Assert(LoKnopfGroesse(576) = 32)
  Assert(LoKnopfGroesse(720) = 40)
  Assert(LoKnopfGroesse(864) = 48)
  Assert(LoKnopfGroesse(3000) = 48)
EndProcedureUnit
