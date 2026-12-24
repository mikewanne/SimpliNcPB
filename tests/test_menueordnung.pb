; Tests für menueordnung.pbi (reine Listen)
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/menueordnung.pbi"

Procedure Fuellen(List l.s(), werte.s)
  Protected i
  ClearList(l())
  If werte = "" : ProcedureReturn : EndIf
  For i = 1 To CountString(werte, "|") + 1 : AddElement(l()) : l() = StringField(werte, i, "|") : Next
EndProcedure
Procedure.s Text(List l.s())
  Protected t.s
  ForEach l() : t + l() + "|" : Next
  ProcedureReturn t
EndProcedure
Procedure.s Zeilen(List z.MoZeile(), nurAn.i = #False)
  Protected t.s
  ForEach z()
    If nurAn And Not z()\An : Continue : EndIf
    t + z()\Schluessel + "|"
  Next
  ProcedureReturn t
EndProcedure
Procedure Gleich(ist.s, soll.s, was.s = "")
  Assert(Bool(ist = soll), was + ": " + ist + " statt " + soll)
EndProcedure

ProcedureUnit Standard_ist_vollstaendig()
  Protected NewList f.s(), NewList a.s(), NewList z.MoZeile(), NewList s.MoZeile(), NewMap da.i()
  MoAufbauen(f(), a(), z()) : MoStandard(s())
  Gleich(Zeilen(z()), Zeilen(s()), "leer = ab Werk")
  Assert(ListSize(z()) >= 30)
  ForEach z()
    Assert(z()\An)
    Assert(Not FindMapElement(da(), z()\Schluessel), "doppelt: " + z()\Schluessel) : da(z()\Schluessel) = 1
    Assert(MoTitel(z()\Schluessel) <> "", "ohne Titel: " + z()\Schluessel)
  Next
  Gleich(MoTitel("gibtsnicht"), "", "unbekannter Schlüssel")
EndProcedureUnit

ProcedureUnit Hin_und_zurueck()
  Protected NewList f.s(), NewList a.s(), NewList z.MoZeile(), NewList y.MoZeile(), vorher.s
  MoAufbauen(f(), a(), z())
  Assert(MoVerschieben(z(), MoStelle(z(), "loeschen"), 0) = 0)
  MoStelle(z(), "codex") : z()\An = #False
  vorher = Zeilen(z())
  MoAblegen(z(), f(), a())
  Gleich(Text(a()), "codex|", "ausgeblendet")
  FirstElement(f()) : Gleich(f(), "loeschen", "steht vorn")
  MoAufbauen(f(), a(), y())
  Gleich(Zeilen(y()), vorher, "gleiche Folge")
  Gleich(Zeilen(y(), #True), ReplaceString(vorher, "codex|", ""), "nur codex fehlt")
EndProcedureUnit

ProcedureUnit Wie_ab_Werk_wird_nicht_gespeichert()
  Protected NewList f.s(), NewList a.s(), NewList z.MoZeile()
  MoStandard(z()) : MoAblegen(z(), f(), a())
  Assert(ListSize(f()) = 0 And ListSize(a()) = 0)
  MoStelle(z(), "pfad") : z()\An = #False : MoAblegen(z(), f(), a())
  Assert(ListSize(f()) = 0, "nur ausgeblendet, Folge bleibt ab Werk") : Gleich(Text(a()), "pfad|")
EndProcedureUnit

ProcedureUnit Neue_Punkte_an_ihren_Platz()
  Protected NewList f.s(), NewList a.s(), NewList z.MoZeile(), t.s
  Fuellen(f(), "loeschen|-1|umbenennen|quatsch|loeschen|oeffnen") : Fuellen(a(), "loeschen|quatsch|-1")
  MoAufbauen(f(), a(), z()) : t = Zeilen(z())
  Assert(Bool(FindString(t, "quatsch") = 0 And CountString(t, "loeschen|") = 1), "Unbekanntes und Doppeltes fällt weg: " + t)
  Assert(Bool(FindString(t, "oeffnen|vorschau|info|bearbeiten|") > 0), "Fehlendes hinter seinem Nachbarn: " + t)
  Assert(Bool(FindString(t, "umbenennen|ausfuehrbar|imterminal|kopieren|verschieben|") > 0), "nach Umbenennen: " + t)
  Assert(MoStelle(z(), "loeschen") = 0 And Not z()\An)
  Assert(MoStelle(z(), "-1") >= 0 And z()\An, "ein Trennstrich lässt sich nicht ausblenden, nur entfernen")
  Fuellen(f(), "sortieren") : ClearList(a()) : MoAufbauen(f(), a(), z())
  Assert(MoStelle(z(), "oeffnen") = 0, "ohne Vorgänger ganz nach oben")
EndProcedureUnit

ProcedureUnit Verschieben_und_Grenzen()
  Protected NewList z.MoZeile(), n
  MoStandard(z()) : n = ListSize(z())
  Assert(MoVerschieben(z(), 0, 2) = 2) : Assert(MoStelle(z(), "oeffnen") = 2 And MoStelle(z(), "vorschau") = 0)
  Assert(MoVerschieben(z(), 2, 0) = 0) : Assert(MoStelle(z(), "oeffnen") = 0 And MoStelle(z(), "vorschau") = 1)
  Assert(MoVerschieben(z(), 0, n - 1) = n - 1) : Assert(MoStelle(z(), "oeffnen") = n - 1)
  Assert(MoVerschieben(z(), 0, 0) = -1 And MoVerschieben(z(), -1, 0) = -1 And MoVerschieben(z(), 0, n) = -1 And MoVerschieben(z(), n, 0) = -1)
  Assert(ListSize(z()) = n)
EndProcedureUnit

ProcedureUnit Trennstriche()
  Protected NewList f.s(), NewList a.s(), NewList z.MoZeile(), n
  MoStandard(z()) : n = ListSize(z())
  Assert(MoStrichNeu(z(), 0) = 1) : SelectElement(z(), 1) : Gleich(z()\Schluessel, "-9", "nächste freie Nummer")
  Assert(MoStrichNeu(z(), -1) = 0 And ListSize(z()) = n + 2)
  z()\An = #False : MoAblegen(z(), f(), a())
  Assert(ListSize(f()) = n + 1 And ListSize(a()) = 0, "abgewählter Strich ist weg, nicht ausgeblendet")
EndProcedureUnit
