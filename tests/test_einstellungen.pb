; Tests für einstellungen.pbi – nur in Wegwerf-Ordnern, nie echte Einstellungen (SIMPLINC_PB_CONFIG_DIR).
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/einstellungen.pbi"

Global TestOrdner.s

Procedure SchreibeDatei(pfad.s, text.s)
  If CreateFile(0, pfad, #PB_UTF8)
    WriteString(0, text, #PB_UTF8)
    CloseFile(0)
  EndIf
EndProcedure

ProcedureUnitBefore NeuerOrdner()
  TestOrdner = GetTemporaryDirectory() + "simplinc-pb-test-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(999999)) + "/"
  CreateDirectory(TestOrdner)
  SetEnvironmentVariable("SIMPLINC_PB_CONFIG_DIR", TestOrdner + "konf")
  SetEnvironmentVariable("SIMPLINC_PB_ALT_EINSTELLUNGEN", TestOrdner + "alt.json")
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  If StartsWith(TestOrdner, GetTemporaryDirectory()) And FindString(TestOrdner, "simplinc-pb-test-")
    DeleteDirectory(TestOrdner, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

ProcedureUnit Ordner_wird_umgelenkt_und_angelegt()
  Assert(EinstOrdner() = TestOrdner + "konf/", "Testordner statt echter Einstellungen")
  Assert(FileSize(TestOrdner + "konf") = -2, "Ordner angelegt")
EndProcedureUnit

ProcedureUnit Ohne_Datei_Standardwerte()
  Protected e.Einstellungen
  Assert(EinstLaden(@e) = #False)
  Assert(e\Thema = "system" And e\ZeigeArt And e\AutoAnordnung And e\BreiteDatum = 154)
  Assert(e\PfadLinks = GetHomeDirectory())
EndProcedureUnit

ProcedureUnit Speichern_und_Laden_rundum()
  Protected e.Einstellungen, f.Einstellungen
  EinstStandard(@e)
  e\PfadLinks = "/tmp/ä ö ü"          ; Umlaute und Leerzeichen
  e\Thema = "dunkel"
  e\TeilungQuer = 0.375
  AddElement(e\Lesezeichen()) : e\Lesezeichen()\Name = "Projekte" : e\Lesezeichen()\Pfad = "/Users/x/Projects"
  Assert(EinstSpeichern(@e), "speichern")
  Assert(FileSize(EinstDatei() + ".tmp") = -1, "keine Zwischendatei übrig")
  Assert(EinstLaden(@f), "laden")
  Assert(f\PfadLinks = "/tmp/ä ö ü" And f\Thema = "dunkel" And f\TeilungQuer = 0.375)
  Assert(ListSize(f\Lesezeichen()) = 1)
  FirstElement(f\Lesezeichen())
  Assert(f\Lesezeichen()\Pfad = "/Users/x/Projects")
EndProcedureUnit

ProcedureUnit Fehlende_Felder_behalten_Standard()
  Protected e.Einstellungen
  EinstOrdner()
  SchreibeDatei(EinstDatei(), ~"{\"Thema\": \"hell\"}")
  Assert(EinstLaden(@e))
  Assert(e\Thema = "hell" And e\ZeigeDatum = #True And e\BreiteArt = 56, "übrige Werte = Standard")
EndProcedureUnit

ProcedureUnit Kaputte_Datei_wird_beiseitegelegt_nicht_ueberschrieben()
  Protected e.Einstellungen, n = 0
  EinstOrdner()
  SchreibeDatei(EinstDatei(), "{ das ist kein json")
  Assert(EinstLaden(@e) = #False)
  Assert(FileSize(EinstDatei()) = -1, "kaputte Datei weg vom Original-Namen")
  If ExamineDirectory(0, EinstOrdner(), "settings.json.kaputt-*")
    While NextDirectoryEntry(0) : n + 1 : Wend
    FinishDirectory(0)
  EndIf
  Assert(n = 1, "genau eine Sicherung der kaputten Datei")
EndProcedureUnit

ProcedureUnit Lesezeichen_einmalig_uebernehmen_ohne_Doppelte()
  Protected e.Einstellungen
  SchreibeDatei(TestOrdner + "alt.json", ~"{\"bookmarks\": [[\"Projekte\", \"/p\"], [\"Medien\", \"/m\"], [\"kaputt\"], [1, 2], [\"Doppelt\", \"/p\"]], \"theme\": \"dark\"}")
  EinstStandard(@e)
  Assert(EinstLesezeichenUebernehmen(@e) = 2, "2 gültige, Doppelte und Unfug übersprungen")
  Assert(e\LesezeichenUebernommen)
  Assert(EinstLesezeichenUebernehmen(@e) = 0, "nur einmal")
  Assert(ListSize(e\Lesezeichen()) = 2)
  Assert(FileSize(TestOrdner + "alt.json") > 0, "SimpliNC-Datei unverändert vorhanden")
EndProcedureUnit

ProcedureUnit Lesezeichen_ohne_SimpliNC_Datei()
  Protected e.Einstellungen
  EinstStandard(@e)
  Assert(EinstLesezeichenUebernehmen(@e) = 0 And e\LesezeichenUebernommen, "keine Datei: nichts, aber erledigt")
EndProcedureUnit
