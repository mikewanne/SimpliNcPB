; cache.pbi – Verzeichnis-Cache in SQLite (Claude, 20.12.2026; Vorbild SimpliNC „Verzeichnis-Cache“)
; Nur Anzeigehilfe: Große (≥ 200 Einträge) oder langsam gelesene Ordner erscheinen beim nächsten Öffnen sofort, der
; frische Lesevorgang ersetzt den Schnappschuss. Für Dateiaktionen wird der Cache NIE verwendet.
; Ablage: ~/Library/Caches/SimpliNC PB/verzeichnisse.db (jederzeit löschbar), höchstens 100 MiB und 3000 Ordner.
; Nur aus dem Hauptthread benutzen.
EnableExplicit

UseSQLiteDatabase()

Global CacheDb.i
Global CacheDatei.s
#Cache_MinEintraege = 200
#Cache_LangsamMs = 300
#Cache_MaxBytes = 100 * 1024 * 1024
#Cache_MaxOrdner = 3000

Procedure.s CacheSql(text.s)
  ProcedureReturn "'" + ReplaceString(text, "'", "''") + "'"
EndProcedure

Procedure.i CacheOeffnen(ordner.s = "")
  If ordner = ""
    ordner = GetEnvironmentVariable("SIMPLINC_PB_CACHE_DIR")
    If ordner = "" : ordner = GetHomeDirectory() + "Library/Caches/SimpliNC PB/" : EndIf
  EndIf
  If Right(ordner, 1) <> "/" : ordner + "/" : EndIf
  If FileSize(ordner) <> -2 : CreateDirectory(ordner) : EndIf
  CacheDatei = ordner + "verzeichnisse.db"
  If FileSize(CacheDatei) < 0
    If CreateFile(0, CacheDatei) : CloseFile(0) : EndIf
  EndIf
  CacheDb = OpenDatabase(#PB_Any, CacheDatei, "", "", #PB_Database_SQLite)
  If CacheDb = 0 : ProcedureReturn #False : EndIf
  DatabaseUpdate(CacheDb, "CREATE TABLE IF NOT EXISTS ordner (pfad TEXT PRIMARY KEY, zeit INTEGER, daten TEXT)")
  DatabaseUpdate(CacheDb, "PRAGMA journal_mode=WAL")
  DatabaseUpdate(CacheDb, "PRAGMA journal_size_limit=4194304")
  ProcedureReturn #True
EndProcedure

Procedure CacheSchliessen()
  If CacheDb : CloseDatabase(CacheDb) : CacheDb = 0 : EndIf
EndProcedure

; Liest den Schnappschuss eines Ordners. Rückgabe #True, wenn vorhanden und lesbar.
Procedure.i CacheLesen(pfad.s, List e.Eintrag())
  Protected text.s, json, ok = #False
  If CacheDb = 0 : ProcedureReturn #False : EndIf
  If DatabaseQuery(CacheDb, "SELECT daten FROM ordner WHERE pfad = " + CacheSql(pfad))
    If NextDatabaseRow(CacheDb) : text = GetDatabaseString(CacheDb, 0) : EndIf
    FinishDatabaseQuery(CacheDb)
  EndIf
  If text = "" : ProcedureReturn #False : EndIf
  json = ParseJSON(#PB_Any, text)
  If json
    If JSONType(JSONValue(json)) = #PB_JSON_Array
      ClearList(e())
      ExtractJSONList(JSONValue(json), e())
      ok = #True
    EndIf
    FreeJSON(json)
  EndIf
  ProcedureReturn ok
EndProcedure

; Speichert den Ordner, wenn er groß oder langsam war; sonst wird ein alter Eintrag entfernt.
Procedure CacheMerken(pfad.s, List e.Eintrag(), dauerMs.i)
  Protected json, text.s
  If CacheDb = 0 : ProcedureReturn : EndIf
  If ListSize(e()) < #Cache_MinEintraege And dauerMs < #Cache_LangsamMs
    DatabaseUpdate(CacheDb, "DELETE FROM ordner WHERE pfad = " + CacheSql(pfad))
    ProcedureReturn
  EndIf
  json = CreateJSON(#PB_Any)
  InsertJSONList(JSONValue(json), e())
  text = ComposeJSON(json)
  FreeJSON(json)
  DatabaseUpdate(CacheDb, "INSERT OR REPLACE INTO ordner (pfad, zeit, daten) VALUES (" + CacheSql(pfad) + ", " + Str(Date()) + ", " + CacheSql(text) + ")")
  ; Grenzen: Anzahl und Dateigröße – älteste zuerst weg
  DatabaseUpdate(CacheDb, "DELETE FROM ordner WHERE pfad IN (SELECT pfad FROM ordner ORDER BY zeit DESC LIMIT -1 OFFSET " + Str(#Cache_MaxOrdner) + ")")
  If FileSize(CacheDatei) > #Cache_MaxBytes
    DatabaseUpdate(CacheDb, "DELETE FROM ordner WHERE pfad IN (SELECT pfad FROM ordner ORDER BY zeit ASC LIMIT (SELECT COUNT(*) / 4 + 1 FROM ordner))")
    DatabaseUpdate(CacheDb, "VACUUM")
  EndIf
EndProcedure
