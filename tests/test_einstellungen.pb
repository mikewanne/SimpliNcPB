; Tests für einstellungen.pbi – nur in Wegwerf-Ordnern, nie echte Einstellungen (SIMPLINC_PB_CONFIG_DIR).
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/verknuepfung.pbi"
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

ProcedureUnit Alte_Datei_ohne_Fenster_abheben_schaltet_es_ein()
  Protected e.Einstellungen
  SchreibeDatei(EinstDatei(), "{" + Chr(34) + "Thema" + Chr(34) + ":" + Chr(34) + "dracula" + Chr(34) + "}")
  EinstLaden(@e)
  Assert(e\Thema = "dracula" And e\FensterDeutlich = #True)
  e\FensterDeutlich = #False : EinstSpeichern(@e)
  Protected f.Einstellungen
  EinstLaden(@f)
  Assert(f\FensterDeutlich = #False)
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

ProcedureUnit Alles_aus_SimpliNC_uebernehmen()
  Protected e.Einstellungen
  SchreibeDatei(TestOrdner + "alt.json", ~"{\"left_path\": \"/l\", \"right_path\": \"/r\", \"active_side\": \"right\", \"theme\": \"dark\", \"show_column_size\": false, \"sort_right\": [\"size\", false], \"column_widths_shared\": [60, 100, 160], \"terminal_application\": \"iterm2\", \"filter_history\": [\"*.py\", \"neu\"], \"font_size\": 15}")
  EinstStandard(@e)
  Assert(EinstAllesUebernehmen(@e) And e\AllesUebernommen)
  Assert(e\PfadLinks = "/l" And e\PfadRechts = "/r" And e\AktivRechts = 1, "Pfade/aktive Seite")
  Assert(e\Thema = "dark" And e\ZeigeGroesse = #False And e\SchriftGroesse = 15, "Darstellung")
  Assert(e\SortRechtsSpalte = 2 And e\SortRechtsAuf = #False And e\SortLinksAuf = #True, "Sortierung")
  Assert(e\BreiteArt = 60 And e\BreiteGroesse = 100 And e\BreiteDatum = 160, "Spaltenbreiten")
  Assert(e\Terminal = "iterm2" And Not e\TerminalInnen And ListSize(e\FilterVerlauf()) = 2, "Programme/Filter")
  Assert(Not EinstAllesUebernehmen(@e), "nur einmal")
EndProcedureUnit

ProcedureUnit Terminal_alte_Wahl_bleibt_sonst_eingebaut()
  Protected e.Einstellungen, konf.s = EinstOrdner() + "settings.json"
  EinstStandard(@e) : Assert(e\TerminalInnen And e\TerminalStart = 0 And e\TerminalSchrift = 14, "Vorgabe: eingebaut, Shell")
  SchreibeDatei(konf, ~"{\"Terminal\": \"terminal\"}")
  Assert(EinstLaden(@e) And e\TerminalInnen, "nie etwas gewählt: eingebaut")
  SchreibeDatei(konf, ~"{\"Terminal\": \"iterm2\"}")
  Assert(EinstLaden(@e) And Not e\TerminalInnen, "iTerm2 vor 1.5.0 gewählt: bleibt außerhalb")
  e\TerminalInnen = #True : e\TerminalStart = 2 : e\TerminalSchrift = 18
  Assert(EinstSpeichern(@e) And EinstLaden(@e))
  Assert(e\Terminal = "iterm2" And e\TerminalInnen And e\TerminalStart = 2 And e\TerminalSchrift = 18, "danach neu gewählt: gilt")
EndProcedureUnit
