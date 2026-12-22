; protokoll.pbi – Fehlerprotokoll (Einstellung „Fehlerprotokoll schreiben“, ab Werk aus) · Claude, 22.12.2026
; Eine Textdatei je Tag, nur Fehlermeldungen mit Pfad, keine Dateiinhalte. Dateien älter als 5 Tage werden gelöscht –
; ausschließlich solche, die genau so heißen wie unsere eigenen. Nur aus dem Hauptthread aufrufen.
EnableExplicit

#Protokoll_Tage = 5
#Protokoll_MaxBytes = 2000000             ; je Tag; danach wird an diesem Tag nichts mehr geschrieben
Global ProtokollAn.i, ProtokollOrdner.s

; „fehler-2026-12-22.log“ → Datum (Mitternacht), alles andere → 0
Procedure.q ProtokollDatum(name.s)
  Protected d.q
  If Len(name) <> 21 Or Left(name, 7) <> "fehler-" Or Right(name, 4) <> ".log" : ProcedureReturn 0 : EndIf
  d = ParseDate("%yyyy-%mm-%dd", Mid(name, 8, 10))
  If d <= 0 Or FormatDate("%yyyy-%mm-%dd", d) <> Mid(name, 8, 10) : ProcedureReturn 0 : EndIf
  ProcedureReturn d
EndProcedure

; Löscht eigene Protokolle, die älter als #Protokoll_Tage sind. Rückgabe: Anzahl gelöschter Dateien.
Procedure.i ProtokollAufraeumen(ordner.s, jetzt.q)
  Protected d, n, datum.q, grenze.q, NewList weg.s()
  ordner = RTrim(ordner, "/") + "/"
  If ordner = "/" : ProcedureReturn 0 : EndIf
  grenze = AddDate(Date(Year(jetzt), Month(jetzt), Day(jetzt), 0, 0, 0), #PB_Date_Day, -#Protokoll_Tage)
  d = ExamineDirectory(#PB_Any, ordner, "fehler-*.log")
  If d = 0 : ProcedureReturn 0 : EndIf
  While NextDirectoryEntry(d)
    If DirectoryEntryType(d) = #PB_DirectoryEntry_File
      datum = ProtokollDatum(DirectoryEntryName(d))
      If datum > 0 And datum < grenze : AddElement(weg()) : weg() = DirectoryEntryName(d) : EndIf
    EndIf
  Wend
  FinishDirectory(d)
  ForEach weg()
    If DeleteFile(ordner + weg()) : n + 1 : EndIf
  Next
  ProcedureReturn n
EndProcedure

Procedure ProtokollSetzen(an.i, ordner.s)
  ProtokollAn = Bool(an) : ProtokollOrdner = RTrim(ordner, "/")
  If ProtokollAn And ProtokollOrdner <> "" : ProtokollAufraeumen(ProtokollOrdner, Date()) : EndIf
EndProcedure

; Hängt eine Zeile an. Rückgabe #True = geschrieben. Ein Fehler beim Protokollieren stört nie den Betrieb.
Procedure.i ProtokollFehler(bereich.s, text.s)
  Protected f, datei.s, jetzt.q = Date()
  Static letzterTag.s
  If Not ProtokollAn Or ProtokollOrdner = "" Or text = "" : ProcedureReturn #False : EndIf
  If FileSize(ProtokollOrdner) <> -2
    CreateDirectory(GetPathPart(ProtokollOrdner)) : CreateDirectory(ProtokollOrdner)
    If FileSize(ProtokollOrdner) <> -2 : ProcedureReturn #False : EndIf
  EndIf
  datei = ProtokollOrdner + "/fehler-" + FormatDate("%yyyy-%mm-%dd", jetzt) + ".log"
  If letzterTag <> datei : letzterTag = datei : ProtokollAufraeumen(ProtokollOrdner, jetzt) : EndIf
  If FileSize(datei) > #Protokoll_MaxBytes : ProcedureReturn #False : EndIf
  f = OpenFile(#PB_Any, datei, #PB_File_Append | #PB_UTF8)
  If f = 0 : ProcedureReturn #False : EndIf
  text = ReplaceString(ReplaceString(text, #CR$, " "), #LF$, " ")
  WriteStringN(f, FormatDate("%hh:%ii:%ss", jetzt) + "  " + bereich + ": " + text, #PB_UTF8)
  CloseFile(f)
  ProcedureReturn #True
EndProcedure
