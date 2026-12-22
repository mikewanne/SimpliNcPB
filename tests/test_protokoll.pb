; Tests für protokoll.pbi (Fehlerprotokoll): aus, Tagesdatei, Zeilenumbrüche, Aufräumen nur eigener Dateien.
; Alles liegt in einem Wegwerf-Ordner unter GetTemporaryDirectory() mit Präfix simplinc-pb-.
EnableExplicit
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/protokoll.pbi"
PureUnitOptions(ThreadOnly, MainCode)

Global T.s, P.s

; --- Helfer ----------------------------------------------------------------------------------------------------------
Procedure Datei(pfad.s)
  Protected f = CreateFile(#PB_Any, pfad)
  Assert(Bool(f <> 0), "anlegen: " + pfad)
  WriteStringN(f, "x")
  CloseFile(f)
EndProcedure

; Dateiname des eigenen Protokolls, das „tage“ Tage vor „jetzt“ liegt
Procedure.s LogName(jetzt.q, tage.i)
  ProcedureReturn "fehler-" + FormatDate("%yyyy-%mm-%dd", AddDate(jetzt, #PB_Date_Day, -tage)) + ".log"
EndProcedure

Procedure.i Da(name.s)
  ProcedureReturn Bool(FileSize(P + "/" + name) >= 0)
EndProcedure

; Alle Zeilen der Datei, je mit „|“ abgeschlossen
Procedure.s Inhalt(pfad.s)
  Protected f = ReadFile(#PB_Any, pfad, #PB_UTF8), s.s
  Assert(Bool(f <> 0), "lesen: " + pfad)
  While Not Eof(f) : s + ReadString(f, #PB_UTF8) + "|" : Wend
  CloseFile(f)
  ProcedureReturn s
EndProcedure

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Ordner()
  T = GetTemporaryDirectory() + "simplinc-pb-protokolltest-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + "/"
  CreateDirectory(T)
  P = T + "protokoll"
  ProtokollAn = #False : ProtokollOrdner = ""
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  If StartsWith(T, GetTemporaryDirectory() + "simplinc-pb-")
    DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

; === Schreiben ===========================================================================================================
ProcedureUnit Ausgeschaltet_legt_nichts_an()
  ProtokollSetzen(#False, P)
  Assert(Bool(Not ProtokollFehler("Test", "nichts")), "aus: nicht geschrieben")
  Assert(Bool(FileSize(P) = -1), "aus: kein Ordner")
EndProcedureUnit

ProcedureUnit Leerer_Ordner_oder_Text()
  ProtokollSetzen(#True, "")
  Assert(Bool(Not ProtokollFehler("Test", "x")), "ohne Ordner")
  ProtokollSetzen(#True, P)
  Assert(Bool(Not ProtokollFehler("Test", "")), "ohne Text")
  Assert(Bool(FileSize(P) = -1), "nichts angelegt")
EndProcedureUnit

ProcedureUnit Zeile_landet_in_der_Tagesdatei()
  Protected vorher.s, nachher.s, s.s
  ProtokollSetzen(#True, P + "/")
  vorher = LogName(Date(), 0)
  Assert(ProtokollFehler("Kopieren", "/x/Ärger Öl ü.txt: verweigert"), "erste Zeile")
  Assert(ProtokollFehler("Löschen", "zweite"), "zweite Zeile")
  nachher = LogName(Date(), 0)
  If vorher = nachher                           ; nicht über Mitternacht gelaufen
    s = Inhalt(P + "/" + vorher)
    Assert(Bool(CountString(s, "|") = 2), "zwei Zeilen angehängt: " + s)
    Assert(Bool(Mid(StringField(s, 1, "|"), 9) = "  Kopieren: /x/Ärger Öl ü.txt: verweigert"), "erste: " + s)
    Assert(Bool(Mid(StringField(s, 2, "|"), 9) = "  Löschen: zweite"), "zweite: " + s)
    Assert(Bool(Mid(s, 3, 1) = ":" And Mid(s, 6, 1) = ":"), "Uhrzeit vorn")
  EndIf
EndProcedureUnit

ProcedureUnit Zeilenumbrueche_werden_Leerzeichen()
  Protected name.s, s.s
  ProtokollSetzen(#True, P)
  name = LogName(Date(), 0)
  Assert(ProtokollFehler("Git", "a" + #LF$ + "b" + #CR$ + "c" + #CRLF$ + "d"))
  If name = LogName(Date(), 0)
    s = Inhalt(P + "/" + name)
    Assert(Bool(CountString(s, "|") = 1), "nur eine Zeile: " + s)
    Assert(Bool(Mid(s, 9) = "  Git: a b c  d|"), "Umbrüche ersetzt: " + s)
  EndIf
EndProcedureUnit

ProcedureUnit Volle_Tagesdatei_waechst_nicht()
  Protected f, name.s, groesse.q
  CreateDirectory(P)
  name = LogName(Date(), 0)
  f = CreateFile(#PB_Any, P + "/" + name)
  Assert(Bool(f <> 0))
  WriteString(f, LSet("", #Protokoll_MaxBytes + 1, "x"), #PB_Ascii)
  CloseFile(f)
  ProtokollSetzen(#True, P)
  If name = LogName(Date(), 0)
    Assert(Bool(Not ProtokollFehler("Test", "zu viel")), "über der Grenze: nichts")
    Assert(Bool(FileSize(P + "/" + name) = #Protokoll_MaxBytes + 1), "Größe unverändert")
  EndIf
EndProcedureUnit

; === Aufräumen ===========================================================================================================
ProcedureUnit Sechs_Tage_weg_fuenf_bleiben()
  Protected jetzt.q = Date(2026, 3, 3, 23, 59, 59), i        ; über Monatsgrenze
  CreateDirectory(P)
  For i = 0 To 7 : Datei(P + "/" + LogName(jetzt, i)) : Next
  Datei(P + "/fehler-2025-12-31.log")
  Assert(Bool(ProtokollAufraeumen(P, jetzt) = 3), "drei gelöscht")
  For i = 0 To 5 : Assert(Da(LogName(jetzt, i)), "bleibt: " + Str(i)) : Next
  Assert(Bool(Not Da(LogName(jetzt, 6)) And Not Da(LogName(jetzt, 7))), "6 und 7 Tage weg")
  Assert(Bool(Not Da("fehler-2025-12-31.log")), "Vorjahr weg")
EndProcedureUnit

ProcedureUnit Fremdes_bleibt_immer()
  Protected i, n.s, namen.s = "fehler-notizen.log|fehler-2020-13-45.log|fehler-2020-02-30.log|urlaub.txt|fehler-2020-01-01.log.bak|fehler-2020-01-01.txt|Kopie fehler-2020-01-01.log|fehler-2020-1-1.log|fehler-2020-01-01x.log"
  CreateDirectory(P)
  For i = 1 To CountString(namen, "|") + 1 : Datei(P + "/" + StringField(namen, i, "|")) : Next
  CreateDirectory(P + "/fehler-2020-01-02.log")
  Assert(Bool(ProtokollAufraeumen(P, Date(2026, 12, 22, 12, 0, 0)) = 0), "nichts gelöscht")
  For i = 1 To CountString(namen, "|") + 1
    n = StringField(namen, i, "|")
    Assert(Da(n), "bleibt: " + n)
  Next
  Assert(Bool(FileSize(P + "/fehler-2020-01-02.log") = -2), "Ordner bleibt")
EndProcedureUnit

ProcedureUnit Setzen_raeumt_nur_wenn_an()
  CreateDirectory(P)
  Datei(P + "/" + LogName(Date(), 6)) : Datei(P + "/" + LogName(Date(), 4)) : Datei(P + "/urlaub.txt")
  ProtokollSetzen(#False, P)
  Assert(Da(LogName(Date(), 6)), "aus: nichts gelöscht")
  ProtokollSetzen(#True, P)
  Assert(Bool(Not Da(LogName(Date(), 6))), "an: alt weg")
  Assert(Bool(Da(LogName(Date(), 4)) And Da("urlaub.txt")), "Rest bleibt")
EndProcedureUnit

ProcedureUnit Datum_aus_dem_Namen()
  Assert(Bool(ProtokollDatum("fehler-2026-12-22.log") = Date(2026, 12, 22, 0, 0, 0)), "gültig")
  Assert(Bool(ProtokollDatum("fehler-2020-13-45.log") = 0), "Monat 13")
  Assert(Bool(ProtokollDatum("fehler-notizen.log") = 0), "Notizen")
  Assert(Bool(ProtokollDatum("urlaub.txt") = 0), "fremd")
EndProcedureUnit
