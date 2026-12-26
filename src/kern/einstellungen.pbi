; einstellungen.pbi – Einstellungen laden/speichern (JSON, atomar) und Lesezeichen-Übernahme aus SimpliNC
; Claude, 20.12.2026. Datensicherheit:
;  - Speichern schreibt erst <datei>.tmp und benennt dann um (RenameFile ersetzt auf macOS in einem Schritt, geprüft).
;  - Eine kaputte settings.json wird NICHT überschrieben, sondern als settings.json.kaputt-<Datum> beiseitegelegt.
;  - SimpliNC wird nur gelesen (ReadFile), nie geschrieben.
;  - Tests: SIMPLINC_PB_CONFIG_DIR lenkt den Ordner um, SIMPLINC_PB_ALT_EINSTELLUNGEN die SimpliNC-Datei.
EnableExplicit

Structure Lesezeichen
  Name.s
  Pfad.s
EndStructure

#Sich_GrenzeGB = 15
#Sich_HoechstGB = 25
Structure SicherOrdner
  Id.s
  Quelle.s
EndStructure

Structure SicherJob
  Id.s                      ; zufällig, steht im Kommentar jeder Sicherung dieses Ordners; zugleich Kennung des Jobs
  Name.s
  Quelle.s
  Ziel.s
  Zuletzt.q                 ; Ortszeit der letzten vollständigen Sicherung, 0 = noch nie
  List Weitere.SicherOrdner() ; ab dem zweiten Ordner: jeder mit eigener Id, damit seine Stände für sich zählen
EndStructure

Structure WebSeite
  Name.s
  Adresse.s
EndStructure

Structure Einstellungen
  Version.i                 ; Formatversion dieser Datei
  PfadLinks.s
  PfadRechts.s
  AktivRechts.i             ; aktive Seite: 0 links/oben, 1 rechts/unten, 2 Mitte
  SortLinksSpalte.i
  SortLinksAuf.i
  SortRechtsSpalte.i
  SortRechtsAuf.i
  FensterX.i
  FensterY.i
  FensterB.i
  FensterH.i
  TeilungQuer.d             ; Anteil der linken Seite 0..1
  TeilungHoch.d             ; Anteil der oberen Seite 0..1
  SeitenleisteBreite.i
  BreiteArt.i
  BreiteGroesse.i
  BreiteDatum.i
  ZeigeArt.i
  ZeigeGroesse.i
  ZeigeDatum.i
  ZeigeVersteckte.i
  ZeigeSeitenleiste.i
  Thema.s                   ; "system" | "hell" | "dunkel"
  SchriftName.s             ; "" = Systemschrift
  SchriftGroesse.i          ; 0 = Systemgröße
  Bequem.i                  ; komfortabler Zeilenabstand
  AutoAnordnung.i           ; 0 = immer nebeneinander, 1 = automatisch nach Fensterbreite, 2 = immer untereinander
  LesezeichenUebernommen.i  ; SimpliNC-Lesezeichen schon einmal gelesen
  List Lesezeichen.Lesezeichen()
  ; --- wie im Original (FUNKTIONSLISTE Abschnitt 7), Schlüssel des Originals in Klammern ---
  AllesUebernommen.i        ; übrige SimpliNC-Einstellungen einmalig gelesen
  ZeigeMittelsteg.i         ; show_action_bar (true)
  FensterAnzahl.i           ; panel_count (2)
  SeitenleisteSchrift.i     ; sidebar_font_size (0 = wie Programm)
  FilterModus.s             ; filter_reset_mode ("folder" | "leave")
  List FilterVerlauf.s()    ; filter_history (max. 20, neueste zuerst)
  HoehenAnpassen.i          ; auto_fit_panel_heights (false)
  ZeigeFusszeilen.i         ; show_panel_footers (true)
  List OrteReihenfolge.s()  ; sidebar_places_order
  FreiAnzeige.s             ; free_space_location ("title" | "sidebar")
  PfadImTitel.i             ; show_path_in_title (false)
  ZeigeSpaltenkoepfe.i      ; show_column_headers (true)
  OrdnerHervorheben.i       ; highlight_folders (true)
  OrdnerFett.i              ; bold_folder_names (true)
  DateienFett.i             ; bold_file_names (false)
  KnopfGroesse.s            ; action_button_size ("large" | "small"), hier auch "auto" (nach Fensterhöhe)
  Kompakt.i                 ; compact_rows (false)
  ZeigePfadzeilen.i         ; show_path_headers (true)
  Schonend.i                ; gentle_operations (false)
  AufOrdnerAblegen.i        ; drop_into_folders_between_panels (false)
  Fehlerprotokoll.i         ; error_logging (false)
  Editor.s                  ; editor_application ("" = automatisch)
  Terminal.s                ; Terminal außerhalb, terminal_application ("terminal" | "iterm2")
  TerminalInnen.i           ; KI-Programme und Skripte laufen im eingebauten Terminal statt außerhalb
  TerminalStart.i           ; womit das eingebaute Terminal beginnt, siehe TwProgramm: 0 Shell, 1 Codex, 2 Claude
  TerminalSchrift.i         ; Schriftgröße darin
  TerminalFenster.i         ; im eigenen Fenster statt über den Dateifenstern
  TerminalX.i
  TerminalY.i
  TerminalB.i
  TerminalH.i
  ArgsCodex.s               ; agent_args_codex
  ArgsClaude.s              ; agent_args_claude
  ArgsAgy.s
  ArgsOpencode.s
  ArgsPi.s
  KiDateien.i               ; markierte Dateien der KI beim Öffnen nennen
  BreiteNameLinks.i         ; Name-Spalte je Seite (0 = Restbreite)
  BreiteNameRechts.i
  PfadMitte.s               ; middle_path
  SortMitteSpalte.i
  SortMitteAuf.i
  FensterQuerB.i            ; Fenstergröße vor dem Wechsel auf einen Hochkant-Monitor (0 = unbekannt)
  FensterQuerH.i
  TeilungDreiOben.d         ; drei Fenster untereinander: Anteil oben und Mitte (Rest unten)
  TeilungDreiMitte.d
  PfadBeiDrei.i             ; Pfadzeile bei drei Fenstern auch dann zeigen, wenn Pfadzeilen sonst aus sind
  HoehenHandHalten.i        ; von Hand gezogene Höhe gilt bis zum nächsten Ordnerwechsel (bei HoehenAnpassen)
  VorschauX.i               ; Vorschaufenster (B = 0: noch nie geöffnet)
  VorschauY.i
  VorschauB.i
  VorschauH.i
  VorschauFenster.i         ; 0 = über alle Dateifenster, 1 = eigenes Fenster, 2 = an der Stelle eines Dateifensters
  DoppelklickZeigen.i       ; Doppelklick zeigt Texte, Bilder und PDF in der Vorschau, statt sie im Standardprogramm zu öffnen
  FilmInNC.i                ; Videos und Musik in der Vorschau abspielen, sonst gleich im Programm des Systems
  FilmLaut.i                ; Lautstärke 0–100
  HtmlInNC.i                ; HTML-Dateien in der Vorschau als Seite zeigen, sonst Quelltext und beim Doppelklick der Browser
  ModellInNC.i              ; 3D-Modelle (STL) in der Vorschau zeigen, sonst gleich im Programm des Systems
  MarkdownRoh.i             ; Vorschau zeigt Markdown als Quelltext statt formatiert
  ArchivWieOrdner.i         ; Enter auf ZIP, 7z, TAR zeigt den Inhalt wie einen Ordner
  GitAnzeige.i              ; Git-Stand in der Fußzeile
  OrdnerGroessen.i          ; Ordnergrößen im Hintergrund zählen
  EchteSymbole.i            ; Dateien und Programme mit dem Symbol des Systems (macOS), sonst selbst gezeichnet
  LeisteZu.i                ; eingeklappte Gruppen der Seitenleiste, Bit = #Gruppe_*
  List OrteAus.s()          ; ausgeblendete Orte (Pfade)
  Suche.i                   ; Suche anbieten (Knopf, Menü, Cmd/Strg+F)
  SucheImText.i             ; letzter Stand des Hakens „auch im Text“
  Werkzeuge.i               ; Knopf „Werkzeuge“ in der Seitenleiste
  WerkzeugeZu.i             ; zugeklappte Gruppen der Werkzeugleiste, Bit = #WzG_*
  WerkzeugeAus.i            ; ausgeblendete eingebaute Werkzeuge, Bit = Nummer in der Leiste
  List Sicherungen.SicherJob()     ; Werkzeug „Ordner sichern“
  SicherGrenze.i            ; größter Ordner in GB (1 … 25)
  SicherHinweis.s           ; Name des zuletzt gesicherten Ordners, bis der Hinweis angeklickt ist ("" = bestätigt)
  SicherHinweisZeit.q       ; Ortszeit dazu
  SicherHinweisTeil.s       ; „1 von 2“, wenn nicht alle Ordner des Jobs gesichert sind, sonst ""
  List Programme.Verknuepfung()    ; eigene Programme in der Werkzeugleiste
  LastAnzeige.i             ; Ampel für Prozessor und Arbeitsspeicher
  BriefOrdner.s             ; "" = Dokumente/Briefe
  Absender.s                ; für neue Briefe, mehrere Zeilen
  BriefFenster.i            ; Briefe im eigenen Fenster statt über den Dateifenstern
  BriefX.i
  BriefY.i
  BriefB.i
  BriefH.i
  BriefSchrift.s            ; zuletzt benutzt: "sans" | "serif" | "mono"
  BriefGroesse.i
  BriefTab.i
  List Webseiten.WebSeite() ; Internet-Schnellwahl, höchstens 3
  InternetCookies.i         ; Cookie-Hinweise der Seiten automatisch annehmen (cookies.js), ab Werk aus
  InternetFenster.i         ; Seiten im eigenen Fenster statt über den Dateifenstern
  InternetX.i
  InternetY.i
  InternetB.i
  InternetH.i
  UwKnopf.i                 ; Knopf „Umwandeln“ in der Mittelleiste
  UwWahl.s                  ; letzte Wahl im Fenster „Umwandeln“ (UwOptionen als JSON)
  List KontextFolge.s()     ; Rechtsklick-Menü: Reihenfolge der Punkte (menueordnung.pbi), leer = ab Werk
  List KontextAus.s()       ; Rechtsklick-Menü: ausgeblendete Punkte
  List OptimiererWahl.s()   ; Optimierer: Haken, die von der Vorgabe abweichen („-zwischen:Name“, „+entwickler:pip“)
  OptimiererTage.i          ; Optimierer: ab welchem Alter Dateien angeboten werden, 0 = 30
  FilterFeld.i              ; Schnellfilter unten in der Seitenleiste anzeigen
  LeisteAuto.i              ; Breite der Seitenleiste folgt dem längsten Namen; Ziehen am Rand schaltet es aus
  FensterDeutlich.i         ; Barrierefreiheit: Dateifenster deutlich voneinander abheben (Karten, kräftige Kopfzeile, mehr Abstand)
EndStructure

#Einst_Version = 1

Procedure EinstStandard(*e.Einstellungen)
  ClearStructure(*e, Einstellungen)
  InitializeStructure(*e, Einstellungen)
  *e\Version = #Einst_Version
  *e\PfadLinks = GetHomeDirectory()
  *e\PfadRechts = GetHomeDirectory()
  *e\SortLinksAuf = #True
  *e\SortRechtsAuf = #True
  *e\FensterB = 1100
  *e\FensterH = 700
  *e\FensterX = -1          ; -1 = zentrieren
  *e\FensterY = -1
  *e\TeilungQuer = 0.5
  *e\TeilungHoch = 0.5
  *e\SeitenleisteBreite = 190
  *e\BreiteArt = 56
  *e\BreiteGroesse = 92
  *e\BreiteDatum = 154
  *e\ZeigeArt = #True
  *e\ZeigeGroesse = #True
  *e\ZeigeDatum = #True
  *e\ZeigeSeitenleiste = #True
  *e\Thema = "system"
  *e\AutoAnordnung = #True
  *e\ZeigeMittelsteg = #True
  *e\FensterAnzahl = 2
  *e\FilterModus = "folder"
  *e\ZeigeFusszeilen = #True
  *e\FreiAnzeige = "title"
  *e\ZeigeSpaltenkoepfe = #True
  *e\OrdnerHervorheben = #True
  *e\OrdnerFett = #True
  *e\KnopfGroesse = "large"
  *e\UwKnopf = #True
  *e\ZeigePfadzeilen = #True
  *e\Terminal = "terminal" : *e\TerminalInnen = #True : *e\TerminalSchrift = 14
  *e\PfadMitte = GetHomeDirectory()
  *e\SortMitteAuf = #True
  *e\TeilungDreiOben = 1.0 / 3
  *e\TeilungDreiMitte = 1.0 / 3
  *e\PfadBeiDrei = #True
  *e\HoehenHandHalten = #True
  *e\FensterDeutlich = #True
  *e\EchteSymbole = #True
  *e\GitAnzeige = #True
  *e\LeisteAuto = #True
  *e\FilterFeld = #True
  *e\Suche = #True
  *e\Werkzeuge = #True
  *e\SicherGrenze = #Sich_GrenzeGB
  *e\BriefSchrift = "sans" : *e\BriefGroesse = 11 : *e\BriefTab = 20
  *e\OrdnerGroessen = #False
  *e\ArchivWieOrdner = #True
  *e\DoppelklickZeigen = #True
  *e\HtmlInNC = #True : *e\ModellInNC = #True : *e\FilmInNC = #True : *e\FilmLaut = 80
  *e\KiDateien = #True
EndProcedure

; Ordner der Einstellungen (mit abschließendem /), wird bei Bedarf angelegt.
Procedure.s EinstOrdner()
  Protected ordner.s = GetEnvironmentVariable("SIMPLINC_PB_CONFIG_DIR")
  If ordner = ""
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
      ordner = GetHomeDirectory() + "Library/Application Support/SimpliNC PB/"
    CompilerElse
      ordner = GetEnvironmentVariable("XDG_CONFIG_HOME")
      If ordner = "" : ordner = GetHomeDirectory() + ".config" : EndIf
      ordner + "/SimpliNC PB/"
    CompilerEndIf
  EndIf
  If Right(ordner, 1) <> "/" : ordner + "/" : EndIf
  If FileSize(ordner) <> -2
    CreateDirectory(ordner)   ; Elternordner existieren (Application Support/.config bzw. Testordner)
  EndIf
  ProcedureReturn ordner
EndProcedure

Procedure.s EinstDatei()
  ProcedureReturn EinstOrdner() + "settings.json"
EndProcedure

; Lädt die Einstellungen. Fehlende Felder behalten ihre Standardwerte. Rückgabe: #True geladen,
; #False Standardwerte (keine Datei oder kaputt – kaputte Datei wird beiseitegelegt, nie überschrieben).
Procedure.i EinstLaden(*e.Einstellungen)
  Protected datei.s = EinstDatei(), json, ok = #False
  EinstStandard(*e)
  If FileSize(datei) < 0
    ProcedureReturn #False
  EndIf
  json = LoadJSON(#PB_Any, datei)
  If json And JSONType(JSONValue(json)) = #PB_JSON_Object
    ExtractJSONStructure(JSONValue(json), *e, Einstellungen, #PB_JSON_NoClear)
    If *e\Terminal = "iterm2" And GetJSONMember(JSONValue(json), "TerminalInnen") = 0 : *e\TerminalInnen = #False : EndIf      ; vor 1.5.0 bewusst gewählt: bleibt so
    ok = #True
  Else
    RenameFile(datei, datei + ".kaputt-" + FormatDate("%yyyy%mm%dd-%hh%ii%ss", Date()))
  EndIf
  If json : FreeJSON(json) : EndIf
  *e\Version = #Einst_Version
  ProcedureReturn ok
EndProcedure

; Speichert atomar. Rückgabe #True bei Erfolg.
Procedure.i EinstSpeichern(*e.Einstellungen)
  Protected datei.s = EinstDatei(), tmp.s = datei + ".tmp", json, ok = #False
  json = CreateJSON(#PB_Any)
  If json = 0 : ProcedureReturn #False : EndIf
  InsertJSONStructure(JSONValue(json), *e, Einstellungen)
  If SaveJSON(json, tmp, #PB_JSON_PrettyPrint)
    ok = RenameFile(tmp, datei)
  EndIf
  FreeJSON(json)
  If Not ok And FileSize(tmp) >= 0
    DeleteFile(tmp)
  EndIf
  ProcedureReturn ok
EndProcedure

; Pfad der SimpliNC-Einstellungen (nur lesen).
Procedure.s EinstSimpliNCDatei()
  Protected p.s = GetEnvironmentVariable("SIMPLINC_PB_ALT_EINSTELLUNGEN")
  If p <> "" : ProcedureReturn p : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    ProcedureReturn GetHomeDirectory() + "Library/Application Support/SimpliNC/settings.json"
  CompilerElse
    p = GetEnvironmentVariable("XDG_CONFIG_HOME")
    If p = "" : p = GetHomeDirectory() + ".config" : EndIf
    ProcedureReturn p + "/SimpliNC/settings.json"
  CompilerEndIf
EndProcedure

; Übernimmt einmalig die SimpliNC-Lesezeichen ([[Name, Pfad], …]); doppelte Pfade werden übersprungen.
; Rückgabe: Anzahl neu übernommener Lesezeichen. Setzt LesezeichenUebernommen auch, wenn es nichts zu holen gab.
Procedure.i EinstLesezeichenUebernehmen(*e.Einstellungen)
  Protected json, liste, eintrag, i, n = 0, name.s, pfad.s, doppelt
  If *e\LesezeichenUebernommen : ProcedureReturn 0 : EndIf
  *e\LesezeichenUebernommen = #True
  json = LoadJSON(#PB_Any, EinstSimpliNCDatei(), #PB_JSON_NoCase)
  If json = 0 : ProcedureReturn 0 : EndIf
  If JSONType(JSONValue(json)) = #PB_JSON_Object
    liste = GetJSONMember(JSONValue(json), "bookmarks")
    If liste And JSONType(liste) = #PB_JSON_Array
      For i = 0 To JSONArraySize(liste) - 1
        eintrag = GetJSONElement(liste, i)
        If JSONType(eintrag) = #PB_JSON_Array And JSONArraySize(eintrag) >= 2
          If JSONType(GetJSONElement(eintrag, 0)) = #PB_JSON_String And JSONType(GetJSONElement(eintrag, 1)) = #PB_JSON_String
            name = GetJSONString(GetJSONElement(eintrag, 0))
            pfad = GetJSONString(GetJSONElement(eintrag, 1))
            doppelt = #False
            ForEach *e\Lesezeichen()
              If *e\Lesezeichen()\Pfad = pfad : doppelt = #True : Break : EndIf
            Next
            If pfad <> "" And Not doppelt
              AddElement(*e\Lesezeichen())
              *e\Lesezeichen()\Name = name
              *e\Lesezeichen()\Pfad = pfad
              n + 1
            EndIf
          EndIf
        EndIf
      Next
    EndIf
  EndIf
  FreeJSON(json)
  ProcedureReturn n
EndProcedure

; Übernimmt einmalig (nur lesend) die Einstellungen der Python-Fassung – SimpliNC PB soll ein Ersatz sein
; (Mike 20.12.2026). Pfade, Sortierung, Darstellung, Spalten, Programme. Rückgabe #True, wenn etwas gelesen wurde.
Procedure.i EinstAllesUebernehmen(*e.Einstellungen)
  Protected json, o, v, i, a.s, n
  If *e\AllesUebernommen : ProcedureReturn #False : EndIf
  *e\AllesUebernommen = #True
  json = LoadJSON(#PB_Any, EinstSimpliNCDatei())
  If json = 0 : ProcedureReturn #False : EndIf
  o = JSONValue(json)
  If JSONType(o) <> #PB_JSON_Object : FreeJSON(json) : ProcedureReturn #False : EndIf
  Macro _Text(schluessel, feld)
    v = GetJSONMember(o, schluessel) : If v And JSONType(v) = #PB_JSON_String : feld = GetJSONString(v) : EndIf
  EndMacro
  Macro _Wahr(schluessel, feld)
    v = GetJSONMember(o, schluessel) : If v And JSONType(v) = #PB_JSON_Boolean : feld = GetJSONBoolean(v) : EndIf
  EndMacro
  Macro _Zahl(schluessel, feld)
    v = GetJSONMember(o, schluessel) : If v And JSONType(v) = #PB_JSON_Number : feld = GetJSONInteger(v) : EndIf
  EndMacro
  _Text("left_path", *e\PfadLinks) : _Text("right_path", *e\PfadRechts) : _Text("middle_path", *e\PfadMitte)
  v = GetJSONMember(o, "active_side") : If v And JSONType(v) = #PB_JSON_String : *e\AktivRechts = Bool(GetJSONString(v) = "right") + 2 * Bool(GetJSONString(v) = "middle") : EndIf
  _Wahr("show_action_bar", *e\ZeigeMittelsteg) : _Zahl("panel_count", *e\FensterAnzahl)
  _Wahr("show_sidebar", *e\ZeigeSeitenleiste) : _Zahl("sidebar_font_size", *e\SeitenleisteSchrift)
  _Text("filter_reset_mode", *e\FilterModus) : _Wahr("auto_fit_panel_heights", *e\HoehenAnpassen)
  _Wahr("show_panel_footers", *e\ZeigeFusszeilen) : _Text("free_space_location", *e\FreiAnzeige)
  _Wahr("show_path_in_title", *e\PfadImTitel) : _Wahr("show_hidden", *e\ZeigeVersteckte)
  _Wahr("auto_fit_portrait_width", *e\AutoAnordnung)
  _Wahr("show_column_art", *e\ZeigeArt) : _Wahr("show_column_size", *e\ZeigeGroesse) : _Wahr("show_column_date", *e\ZeigeDatum)
  _Wahr("show_column_headers", *e\ZeigeSpaltenkoepfe) : _Wahr("highlight_folders", *e\OrdnerHervorheben)
  _Wahr("bold_folder_names", *e\OrdnerFett) : _Wahr("bold_file_names", *e\DateienFett)
  _Text("action_button_size", *e\KnopfGroesse) : _Text("theme", *e\Thema)
  _Text("font_family", *e\SchriftName) : _Zahl("font_size", *e\SchriftGroesse)
  _Wahr("comfortable_rows", *e\Bequem) : _Wahr("compact_rows", *e\Kompakt) : _Wahr("show_path_headers", *e\ZeigePfadzeilen)
  _Wahr("gentle_operations", *e\Schonend) : _Wahr("drop_into_folders_between_panels", *e\AufOrdnerAblegen)
  _Wahr("error_logging", *e\Fehlerprotokoll) : _Text("editor_application", *e\Editor) : _Text("terminal_application", *e\Terminal)
  If *e\Terminal = "iterm2" : *e\TerminalInnen = #False : EndIf      ; wie beim Laden: eine bewusste Wahl bleibt
  _Text("agent_args_codex", *e\ArgsCodex) : _Text("agent_args_claude", *e\ArgsClaude)
  ; Sortierung ["name"|"art"|"size"|"date", aufsteigend]
  Restore SortSchluessel
  For i = 0 To 2
    Read.s a
    v = GetJSONMember(o, a)
    If v And JSONType(v) = #PB_JSON_Array And JSONArraySize(v) = 2 And JSONType(GetJSONElement(v, 0)) = #PB_JSON_String
      Select GetJSONString(GetJSONElement(v, 0))
        Case "art" : n = 1
        Case "size" : n = 2
        Case "date" : n = 3
        Default : n = 0
      EndSelect
      Select i
        Case 0 : *e\SortLinksSpalte = n : *e\SortLinksAuf = Bool(JSONType(GetJSONElement(v, 1)) = #PB_JSON_Boolean And GetJSONBoolean(GetJSONElement(v, 1)))
        Case 1 : *e\SortRechtsSpalte = n : *e\SortRechtsAuf = Bool(JSONType(GetJSONElement(v, 1)) = #PB_JSON_Boolean And GetJSONBoolean(GetJSONElement(v, 1)))
        Case 2 : *e\SortMitteSpalte = n : *e\SortMitteAuf = Bool(JSONType(GetJSONElement(v, 1)) = #PB_JSON_Boolean And GetJSONBoolean(GetJSONElement(v, 1)))
      EndSelect
    EndIf
  Next
  ; gemeinsame Spaltenbreiten Art/Größe/Datum
  v = GetJSONMember(o, "column_widths_shared")
  If v And JSONType(v) = #PB_JSON_Array And JSONArraySize(v) = 3
    If JSONType(GetJSONElement(v, 0)) = #PB_JSON_Number : *e\BreiteArt = GetJSONInteger(GetJSONElement(v, 0)) : EndIf
    If JSONType(GetJSONElement(v, 1)) = #PB_JSON_Number : *e\BreiteGroesse = GetJSONInteger(GetJSONElement(v, 1)) : EndIf
    If JSONType(GetJSONElement(v, 2)) = #PB_JSON_Number : *e\BreiteDatum = GetJSONInteger(GetJSONElement(v, 2)) : EndIf
  EndIf
  v = GetJSONMember(o, "filter_history")
  If v And JSONType(v) = #PB_JSON_Array
    For i = 0 To MinI(19, JSONArraySize(v) - 1)
      If JSONType(GetJSONElement(v, i)) = #PB_JSON_String : AddElement(*e\FilterVerlauf()) : *e\FilterVerlauf() = GetJSONString(GetJSONElement(v, i)) : EndIf
    Next
  EndIf
  v = GetJSONMember(o, "sidebar_places_order")
  If v And JSONType(v) = #PB_JSON_Array
    For i = 0 To JSONArraySize(v) - 1
      If JSONType(GetJSONElement(v, i)) = #PB_JSON_String : AddElement(*e\OrteReihenfolge()) : *e\OrteReihenfolge() = GetJSONString(GetJSONElement(v, i)) : EndIf
    Next
  EndIf
  UndefineMacro _Text : UndefineMacro _Wahr : UndefineMacro _Zahl
  FreeJSON(json)
  ProcedureReturn #True
EndProcedure

DataSection
  SortSchluessel:
  Data.s "sort_left", "sort_right", "sort_middle"
EndDataSection
