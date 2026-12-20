; Rauchtest für auftraege.pbi (gründliche Tests: test_auftraege.pb)
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/auftraege.pbi"
PureUnitOptions(ThreadOnly, MainCode)
UseZipPacker()
UseCRC32Fingerprint()

Global T.s
ProcedureUnitBefore Ordner()
  T = GetTemporaryDirectory() + "simplinc-pb-auftrag-" + Str(ElapsedMilliseconds()) + Str(Random(99999)) + "/"
  CreateDirectory(T) : CreateDirectory(T + "q") : CreateDirectory(T + "z") : CreateDirectory(T + "q/unter")
  If CreateFile(0, T + "q/a.txt") : WriteString(0, "Hallo Welt") : CloseFile(0) : EndIf
  If CreateFile(0, T + "q/unter/b.bin") : WriteString(0, Space(3000000)) : CloseFile(0) : EndIf
  AuftragJournalDatei = T + "journal.json"
EndProcedureUnit
ProcedureUnitAfter Weg()
  If FindString(T, "simplinc-pb-auftrag-") : DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : EndIf
EndProcedureUnit

ProcedureUnit Kopieren_und_Verschieben_rundum()
  NewList q.s()
  AddElement(q()) : q() = T + "q/a.txt"
  AddElement(q()) : q() = T + "q/unter"
  Protected *a.Auftrag = AuftragNeu(#Art_Kopieren, T + "z", q())
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "fertig")
  Assert(FileSize(T + "z/a.txt") = 10 And FileSize(T + "z/unter/b.bin") = 3000000, "kopiert")
  Assert(FileSize(T + "q/a.txt") = 10, "Quelle bleibt")
  Protected *b.Auftrag = AuftragNeu(#Art_Verschieben, T, q())
  ; Ziel T enthält q bereits → a.txt/unter liegen in T/q, verschieben nach T (anderer Ordner)
  AuftragSofort(*b)
  Assert(*b\Status = #St_Fertig, "verschoben")
  Assert(FileSize(T + "a.txt") = 10 And FileSize(T + "q/a.txt") = -1, "Quelle weg, Ziel da")
EndProcedureUnit
