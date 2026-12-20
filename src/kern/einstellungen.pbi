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

Structure Einstellungen
  Version.i                 ; Formatversion dieser Datei
  PfadLinks.s
  PfadRechts.s
  AktivRechts.i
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
  AutoAnordnung.i           ; schmales Fenster stapelt die Seiten
  LesezeichenUebernommen.i  ; SimpliNC-Lesezeichen schon einmal gelesen
  List Lesezeichen.Lesezeichen()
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
