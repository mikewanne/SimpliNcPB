; Tests für filterverlauf.pbi (zuletzt benutzte Schnellfilter und grauer Vorschlag)
EnableExplicit
XIncludeFile "../src/kern/filterverlauf.pbi"

; Liste als „a|b|c“
Procedure.s Alle(List v.s())
  Protected s.s
  ForEach v()
    If ListIndex(v()) > 0 : s + "|" : EndIf
    s + v()
  Next
  ProcedureReturn s
EndProcedure

ProcedureUnit Neueste_zuerst()
  NewList v.s()
  Assert(FilterMerken(v(), "a"), "erster")
  Assert(FilterMerken(v(), "b"), "zweiter")
  Assert(FilterMerken(v(), "c"), "dritter")
  Assert(Bool(Alle(v()) = "c|b|a"), Alle(v()))
  Assert(FilterMerken(v(), "a"), "alter rückt vor")
  Assert(Bool(Alle(v()) = "a|c|b"), Alle(v()))
EndProcedureUnit

ProcedureUnit Schon_vorn_aendert_nichts()
  NewList v.s()
  FilterMerken(v(), "x") : FilterMerken(v(), "*.pb")
  Assert(Bool(Not FilterMerken(v(), "*.pb")), "unverändert")
  Assert(Bool(Not FilterMerken(v(), "  *.pb ")), "mit Rand-Leerzeichen")
  Assert(Bool(Alle(v()) = "*.pb|x"), Alle(v()))
EndProcedureUnit

ProcedureUnit Dubletten_ohne_Gross_Klein()
  NewList v.s()
  FilterMerken(v(), "Bild") : FilterMerken(v(), "x") : FilterMerken(v(), "BILD")
  Assert(Bool(Alle(v()) = "BILD|x"), Alle(v()))
  Assert(FilterMerken(v(), "bild"), "neue Schreibweise vorn ist eine Änderung")
  Assert(Bool(Alle(v()) = "bild|x"), Alle(v()))
EndProcedureUnit

ProcedureUnit Umlaute()
  NewList v.s()
  FilterMerken(v(), "Ärger") : FilterMerken(v(), "Öl") : FilterMerken(v(), "äRGER")
  Assert(Bool(Alle(v()) = "äRGER|Öl"), "Dublette mit Umlaut: " + Alle(v()))
  Assert(Bool(FilterVorschlag(v(), "öl") = ""), "gleich lang")
  Assert(Bool(FilterVorschlag(v(), "ö") = "Öl"), "klein findet groß")
  Assert(Bool(FilterVorschlag(v(), "Är") = "äRGER"), "groß findet klein")
EndProcedureUnit

ProcedureUnit Hoechstens_zwanzig()
  NewList v.s()
  Protected i
  For i = 1 To 25 : FilterMerken(v(), "m" + Str(i)) : Next
  Assert(Bool(ListSize(v()) = 20), "Größe " + Str(ListSize(v())))
  FirstElement(v()) : Assert(Bool(v() = "m25"), "neuester vorn")
  LastElement(v()) : Assert(Bool(v() = "m6"), "ältester hinten")
EndProcedureUnit

ProcedureUnit Zu_lange_Liste_wird_gekuerzt()
  NewList v.s()
  Protected i
  For i = 1 To 25 : AddElement(v()) : v() = "m" + Str(i) : Next
  Assert(FilterMerken(v(), ""), "gekürzt ist eine Änderung")
  Assert(Bool(ListSize(v()) = 20))
  FirstElement(v()) : Assert(Bool(v() = "m1"), "vorn bleibt")
EndProcedureUnit

ProcedureUnit Leeres_Muster()
  NewList v.s()
  Assert(Bool(Not FilterMerken(v(), "")), "leer")
  Assert(Bool(Not FilterMerken(v(), "   ")), "nur Leerzeichen")
  Assert(Bool(ListSize(v()) = 0))
  FilterMerken(v(), "a")
  Assert(Bool(Not FilterMerken(v(), "") And Alle(v()) = "a"), "Liste bleibt")
EndProcedureUnit

ProcedureUnit Vorschlag_nur_bei_laengerem_Eintrag()
  NewList v.s()
  FilterMerken(v(), "abcde") : FilterMerken(v(), "abc") : FilterMerken(v(), "xabc")
  Assert(Bool(FilterVorschlag(v(), "ab") = "abc"), "neuester passende")
  Assert(Bool(FilterVorschlag(v(), "abc") = "abcde"), "gleich langer übersprungen")
  Assert(Bool(FilterVorschlag(v(), "ABC") = "abcde"), "Groß/Klein egal")
  Assert(Bool(FilterVorschlag(v(), "abcde") = ""), "nichts Längeres")
  Assert(Bool(FilterVorschlag(v(), "bc") = ""), "nur vom Anfang")
  Assert(Bool(FilterVorschlag(v(), "") = ""), "leerer Text")
EndProcedureUnit
