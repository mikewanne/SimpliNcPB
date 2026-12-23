; cache.pbi – Verzeichnis-Cache in SQLite (Claude, 20.12.2026; Vorbild SimpliNC „Verzeichnis-Cache“)
; Nur Anzeigehilfe: Große (≥ 200 Einträge) oder langsam gelesene Ordner erscheinen beim nächsten Öffnen sofort, der
; frische Lesevorgang ersetzt den Schnappschuss. Für Dateiaktionen wird der Cache NIE verwendet.
; Ablage: ~/Library/Caches/SimpliNC PB/verzeichnisse.db (jederzeit löschbar), höchstens 100 MiB und 3000 Ordner.
; Schreiben darf aus Threads kommen (Lese-Thread), Lesen aus dem Hauptthread. CacheMutex schützt die Verbindung. Wird
; gerade geschrieben, liefert CacheLesen „nichts da“, statt die Oberfläche warten zu lassen.
EnableExplicit

UseSQLiteDatabase()

Global CacheDb.i
Global CacheDatei.s
Global CacheMutex.i = CreateMutex()
#Cache_MinEintraege = 200
#Cache_LangsamMs = 300
#Cache_MaxBytes = 100 * 1024 * 1024
#Cache_MaxOrdner = 3000
#Cache_MaxSymbole = 1000
#Cache_MaxGroessen = 20000

Structure CacheGroesse
  Pfad.s
  Marke.s                 ; Stand des Programmbündels beim Zählen, "" bei Ordnern
  Bytes.q
  Mehr.i
  Alter.q                 ; Sekunden seit dem Zählen
EndStructure

Procedure.s CacheSql(text.s)
  ProcedureReturn "'" + ReplaceString(text, "'", "''") + "'"
EndProcedure

Procedure.i CacheOeffnen(ordner.s = "")
  If ordner = ""
    ordner = GetEnvironmentVariable("SIMPLINC_PB_CACHE_DIR")
    If ordner = ""
      CompilerIf #PB_Compiler_OS = #PB_OS_Linux
        ordner = GetEnvironmentVariable("XDG_CACHE_HOME") : If Left(ordner, 1) <> "/" : ordner = GetHomeDirectory() + ".cache" : EndIf
        If FileSize(ordner) <> -2 : CreateDirectory(ordner) : EndIf
        ordner + "/simplinc-pb/"
      CompilerElse
        ordner = GetHomeDirectory() + "Library/Caches/SimpliNC PB/"
      CompilerEndIf
    EndIf
  EndIf
  If Right(ordner, 1) <> "/" : ordner + "/" : EndIf
  If FileSize(ordner) <> -2 : CreateDirectory(ordner) : EndIf
  CacheDatei = ordner + "verzeichnisse.db"
  If FileSize(CacheDatei) < 0
    If CreateFile(0, CacheDatei) : CloseFile(0) : EndIf
  EndIf
  CacheDb = OpenDatabase(#PB_Any, CacheDatei, "", "", #PB_Database_SQLite)
  If CacheDb = 0 : ProcedureReturn #False : EndIf
  DatabaseUpdate(CacheDb, "PRAGMA journal_mode=WAL")
  DatabaseUpdate(CacheDb, "PRAGMA journal_size_limit=4194304")
  DatabaseUpdate(CacheDb, "PRAGMA synchronous=NORMAL")          ; mit WAL sicher gegen Schäden; nach Stromausfall fehlt höchstens der letzte Eintrag, und der wird neu gelesen
  DatabaseUpdate(CacheDb, "CREATE TABLE IF NOT EXISTS ordner (pfad TEXT PRIMARY KEY, zeit INTEGER, daten TEXT)")
  DatabaseUpdate(CacheDb, "CREATE TABLE IF NOT EXISTS symbole (schluessel TEXT PRIMARY KEY, marke TEXT, zeit INTEGER, daten BLOB)")
  DatabaseUpdate(CacheDb, "CREATE TABLE IF NOT EXISTS groessen (pfad TEXT PRIMARY KEY, eltern TEXT, marke TEXT, zeit INTEGER, bytes INTEGER, mehr INTEGER)")
  DatabaseUpdate(CacheDb, "CREATE INDEX IF NOT EXISTS groessen_eltern ON groessen (eltern)")
  ProcedureReturn #True
EndProcedure

Procedure CacheSchliessen()
  LockMutex(CacheMutex)
  If CacheDb : CloseDatabase(CacheDb) : CacheDb = 0 : EndIf
  UnlockMutex(CacheMutex)
EndProcedure

; Liest den Schnappschuss eines Ordners. Rückgabe #True, wenn vorhanden und lesbar.
Procedure.i CacheLesen(pfad.s, List e.Eintrag())
  Protected text.s, json, ok = #False
  If TryLockMutex(CacheMutex) = 0 : ProcedureReturn #False : EndIf
  If CacheDb = 0 : UnlockMutex(CacheMutex) : ProcedureReturn #False : EndIf
  If DatabaseQuery(CacheDb, "SELECT daten FROM ordner WHERE pfad = " + CacheSql(pfad))
    If NextDatabaseRow(CacheDb) : text = GetDatabaseString(CacheDb, 0) : EndIf
    FinishDatabaseQuery(CacheDb)
  EndIf
  UnlockMutex(CacheMutex)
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

; Text für den Cache: "" = nicht merken (klein und schnell gelesen). Fasst die Datenbank nicht an.
Procedure.s CacheText(List e.Eintrag(), dauerMs.i)
  Protected json, text.s
  If ListSize(e()) < #Cache_MinEintraege And dauerMs < #Cache_LangsamMs : ProcedureReturn "" : EndIf
  json = CreateJSON(#PB_Any)
  If json
    InsertJSONList(JSONValue(json), e())
    text = ComposeJSON(json)
    FreeJSON(json)
  EndIf
  ProcedureReturn text
EndProcedure

; Schreibt den Text eines Ordners; "" entfernt einen alten Eintrag. Aus jedem Thread erlaubt.
Procedure CacheSchreiben(pfad.s, text.s)
  LockMutex(CacheMutex)
  If CacheDb
    If text = ""
      DatabaseUpdate(CacheDb, "DELETE FROM ordner WHERE pfad = " + CacheSql(pfad))
    Else
      DatabaseUpdate(CacheDb, "INSERT OR REPLACE INTO ordner (pfad, zeit, daten) VALUES (" + CacheSql(pfad) + ", " + Str(Date()) + ", " + CacheSql(text) + ")")
      ; Grenzen: Anzahl und Dateigröße – älteste zuerst weg
      DatabaseUpdate(CacheDb, "DELETE FROM ordner WHERE pfad IN (SELECT pfad FROM ordner ORDER BY zeit DESC LIMIT -1 OFFSET " + Str(#Cache_MaxOrdner) + ")")
      If FileSize(CacheDatei) > #Cache_MaxBytes
        DatabaseUpdate(CacheDb, "DELETE FROM ordner WHERE pfad IN (SELECT pfad FROM ordner ORDER BY zeit ASC LIMIT (SELECT COUNT(*) / 4 + 1 FROM ordner))")
        DatabaseUpdate(CacheDb, "VACUUM")
      EndIf
    EndIf
  EndIf
  UnlockMutex(CacheMutex)
EndProcedure

; Speichert den Ordner, wenn er groß oder langsam war; sonst wird ein alter Eintrag entfernt.
Procedure CacheMerken(pfad.s, List e.Eintrag(), dauerMs.i)
  CacheSchreiben(pfad, CacheText(e(), dauerMs))
EndProcedure

; --- Programmsymbole (dateisymbole.pbi): fertige Pixel, damit sie beim nächsten Start sofort da sind -----------------------
; Rückgabe: Speicher mit genau „bytes“ Bytes (gehört dem Aufrufer) oder 0. Wartet nie.
Procedure.i CacheSymbolLesen(schluessel.s, bytes.i, *marke.String)
  Protected *p = 0
  If bytes <= 0 Or TryLockMutex(CacheMutex) = 0 : ProcedureReturn 0 : EndIf
  If CacheDb
    If DatabaseQuery(CacheDb, "SELECT marke, daten FROM symbole WHERE schluessel = " + CacheSql(schluessel))
      If NextDatabaseRow(CacheDb)
        *marke\s = GetDatabaseString(CacheDb, 0)
        If DatabaseColumnSize(CacheDb, 1) = bytes
          *p = AllocateMemory(bytes)
          If *p And GetDatabaseBlob(CacheDb, 1, *p, bytes) = 0 : FreeMemory(*p) : *p = 0 : EndIf
        EndIf
      EndIf
      FinishDatabaseQuery(CacheDb)
    EndIf
  EndIf
  UnlockMutex(CacheMutex)
  ProcedureReturn *p
EndProcedure

Procedure CacheSymbolSchreiben(schluessel.s, marke.s, *daten, bytes.i)
  LockMutex(CacheMutex)
  If CacheDb And *daten And bytes > 0
    SetDatabaseBlob(CacheDb, 0, *daten, bytes)
    DatabaseUpdate(CacheDb, "INSERT OR REPLACE INTO symbole (schluessel, marke, zeit, daten) VALUES (" + CacheSql(schluessel) + ", " + CacheSql(marke) + ", " + Str(Date()) + ", ?)")
    DatabaseUpdate(CacheDb, "DELETE FROM symbole WHERE schluessel IN (SELECT schluessel FROM symbole ORDER BY zeit DESC LIMIT -1 OFFSET " + Str(#Cache_MaxSymbole) + ")")
  EndIf
  UnlockMutex(CacheMutex)
EndProcedure

; --- Größen von Ordnern und Programmen (groessen.pbi) --------------------------------------------------------------------
Procedure CacheGroesseSchreiben(pfad.s, marke.s, bytes.q, mehr.i)
  LockMutex(CacheMutex)
  If CacheDb
    DatabaseUpdate(CacheDb, "INSERT OR REPLACE INTO groessen (pfad, eltern, marke, zeit, bytes, mehr) VALUES (" + CacheSql(pfad) + ", " + CacheSql(PfadEltern(pfad)) + ", " + CacheSql(marke) + ", " + Str(Date()) + ", " + Str(bytes) + ", " + Str(Bool(mehr)) + ")")
    DatabaseUpdate(CacheDb, "DELETE FROM groessen WHERE pfad IN (SELECT pfad FROM groessen ORDER BY zeit DESC LIMIT -1 OFFSET " + Str(#Cache_MaxGroessen) + ")")
  EndIf
  UnlockMutex(CacheMutex)
EndProcedure

; Alle gemerkten Größen direkt unter „eltern“ (oder nur die von „pfad“). warten = #False: nie auf einen Schreiber warten (Hauptthread)
Procedure.i CacheGroessenLesen(eltern.s, List g.CacheGroesse(), warten.i = #False, pfad.s = "")
  Protected jetzt.q = Date(), bed.s = "eltern = " + CacheSql(eltern)
  ClearList(g())
  If pfad <> "" : bed = "pfad = " + CacheSql(pfad) : EndIf
  If warten : LockMutex(CacheMutex) : ElseIf TryLockMutex(CacheMutex) = 0 : ProcedureReturn #False : EndIf
  If CacheDb
    If DatabaseQuery(CacheDb, "SELECT pfad, marke, bytes, mehr, zeit FROM groessen WHERE " + bed)
      While NextDatabaseRow(CacheDb)
        AddElement(g())
        g()\Pfad = GetDatabaseString(CacheDb, 0) : g()\Marke = GetDatabaseString(CacheDb, 1)
        g()\Bytes = GetDatabaseQuad(CacheDb, 2) : g()\Mehr = GetDatabaseLong(CacheDb, 3) : g()\Alter = jetzt - GetDatabaseQuad(CacheDb, 4)
        If g()\Alter < 0 : g()\Alter = 1 << 30 : EndIf          ; Uhr wurde zurückgestellt: als alt behandeln
      Wend
      FinishDatabaseQuery(CacheDb)
    EndIf
  EndIf
  UnlockMutex(CacheMutex)
  ProcedureReturn Bool(ListSize(g()) > 0)
EndProcedure

; „Aktualisieren“: alles unter diesem Ordner vergessen
Procedure CacheGroessenWeg(ordner.s)
  Protected k.s = PfadNormal(ordner)
  If k <> "/" : k + "/" : EndIf
  LockMutex(CacheMutex)
  If CacheDb : DatabaseUpdate(CacheDb, "DELETE FROM groessen WHERE pfad >= " + CacheSql(k) + " AND pfad < " + CacheSql(Left(k, Len(k) - 1) + "0")) : EndIf    ; „0“ folgt auf „/“
  UnlockMutex(CacheMutex)
EndProcedure
