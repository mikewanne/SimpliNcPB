; Tests für stille Fehler: Packen und Kopieren ohne Leserecht, Vergleich (Grund tauschen, neue Wurzel, VglFrei)
; und Briefe (zu langer Text). Nur Wegwerf-Ordner unter GetTemporaryDirectory() mit Präfix simplinc-pb-still-.
; Rechte der gesperrten Ordner werden vor jedem Aufräumen wieder auf 700 gesetzt.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/auftraege.pbi"
XIncludeFile "../src/kern/vergleich.pbi"
XIncludeFile "../src/kern/vorschau.pbi"
XIncludeFile "../src/kern/brief.pbi"
PureUnitOptions(ThreadOnly, MainCode)
UseZipPacker()

Global T.s, ShCode.i, FrageAnzahl.i, FrageAntwort.i

; --- Helfer ----------------------------------------------------------------------------------------------------------
Procedure Gleich(ist.s, soll.s, was.s)
  Assert(Bool(ist = soll), was + ": ist [" + ist + "] soll [" + soll + "]")
EndProcedure

Procedure Datei(pfad.s, inhalt.s)
  Protected f = CreateFile(#PB_Any, pfad)
  If f : WriteString(f, inhalt, #PB_UTF8) : CloseFile(f) : EndIf
EndProcedure

Procedure.s Inhalt(pfad.s)
  Protected f = ReadFile(#PB_Any, pfad), n, *m, t.s
  If f = 0 : ProcedureReturn Chr(1) + "FEHLT" : EndIf
  n = Lof(f)
  *m = AllocateMemory(n + 1)
  If n > 0 : ReadData(f, *m, n) : EndIf
  t = PeekS(*m, n, #PB_UTF8 | #PB_ByteLength)
  FreeMemory(*m) : CloseFile(f)
  ProcedureReturn t
EndProcedure

Procedure.s Sh(befehl.s)
  Protected p = RunProgram("/bin/sh", "-c " + Chr(34) + befehl + " 2>&1" + Chr(34), "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide), s.s
  ShCode = -1
  If p = 0 : ProcedureReturn "nicht startbar" : EndIf
  While ProgramRunning(p) Or AvailableProgramOutput(p)
    If AvailableProgramOutput(p) : s + ReadProgramString(p) + #LF$ : Else : Delay(5) : EndIf
  Wend
  ShCode = ProgramExitCode(p)
  CloseProgram(p)
  ProcedureReturn s
EndProcedure

Procedure.s Eintraege(ordner.s)
  Protected d = ExamineDirectory(#PB_Any, ordner, "*"), aus.s, NewList n.s()
  If d = 0 : ProcedureReturn "<fehlt>" : EndIf
  While NextDirectoryEntry(d)
    If DirectoryEntryName(d) <> "." And DirectoryEntryName(d) <> ".." : AddElement(n()) : n() = DirectoryEntryName(d) : EndIf
  Wend
  FinishDirectory(d)
  SortList(n(), #PB_Sort_Ascending)
  ForEach n() : aus + IIfS(Bool(aus <> ""), "|", "") + n() : Next
  ProcedureReturn aus
EndProcedure

Procedure.i Neu1(art.i, ziel.s, q1.s)
  NewList q.s()
  AddElement(q()) : q() = q1
  ProcedureReturn AuftragNeu(art, ziel, q())
EndProcedure

Procedure.s Probleme(*a.Auftrag)
  Protected s.s
  ForEach *a\Probleme() : s + " | " + *a\Probleme() : Next
  ProcedureReturn s
EndProcedure

Procedure.i TestFrage(*a.Auftrag, *f.Frage)
  FrageAnzahl + 1
  ProcedureReturn FrageAntwort
EndProcedure

; Namen aller Einträge eines ZIP, je Zeile einer; Dateien (ohne Ordner) zählt der Rückgabewert in *dateien
Procedure.s PackListe(pfad.s, *dateien.Integer)
  Protected p = OpenPack(#PB_Any, pfad, #PB_PackerPlugin_Zip), s.s
  *dateien\i = 0
  If p = 0 : ProcedureReturn Chr(1) + "NICHT LESBAR" : EndIf
  If ExaminePack(p)
    While NextPackEntry(p)
      s + PackEntryName(p) + #LF$
      If PackEntryType(p) <> #PB_Packer_Directory : *dateien\i + 1 : EndIf
    Wend
  EndIf
  ClosePack(p)
  ProcedureReturn s
EndProcedure

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Ordner()
  T = PfadNormal(GetTemporaryDirectory()) + "/simplinc-pb-still-" + Hex(Random($7FFFFFFF)) + Hex(ElapsedMilliseconds())
  Assert(Bool(CreateDirectory(T) <> 0), "Wegwerf-Ordner")
  T = SysEchterPfad(T)
  AuftragJournalDatei = T + "/journal.json"
  ClearMap(JournalOffen())
  AuftragSchonend = #False
  AuftragFenster = -1
  AuftragFrageHandler = @TestFrage()
  AuftragOhneKlon = #False
  FrageAnzahl = 0 : FrageAntwort = #A_Abbrechen
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  If FindString(T, "simplinc-pb-still-")
    Sh("chmod -R u+rwx " + PfadArg(T))
    DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
  DeleteFile(AuftragJournalDatei)
  AuftragFrageHandler = 0
EndProcedureUnit

; === Packen ohne Leserecht ================================================================================================
ProcedureUnit Packen_mit_unlesbarem_Unterordner()
  Protected *a.Auftrag, liste.s, dateien.Integer
  If Trim(Sh("id -u")) = "0" : Assert(#True, "als root übersprungen") : ProcedureReturn : EndIf
  CreateDirectory(T + "/z")
  CreateDirectory(T + "/q") : CreateDirectory(T + "/q/paket") : CreateDirectory(T + "/q/paket/zu")
  Datei(T + "/q/paket/a.txt", "AAA")
  Datei(T + "/q/paket/offen.txt", "OFFEN")
  Datei(T + "/q/paket/zu/geheim.txt", "GEHEIM")
  Sh("chmod 000 " + PfadArg(T + "/q/paket/zu"))
  *a = Neu1(#Art_Packen, T + "/z", T + "/q/paket")
  *a\ZielName = "paket.zip"
  AuftragSofort(*a)
  Sh("chmod 700 " + PfadArg(T + "/q/paket/zu"))
  Assert(*a\Status = #St_Fehler, "Status Fehler, ist " + Str(*a\Status) + Probleme(*a))
  Assert(Contains(Probleme(*a), "nicht lesbar"), "Problem nennt nicht lesbar: " + Probleme(*a))
  liste = PackListe(T + "/z/paket.zip", @dateien)
  Assert(Bool(Left(liste, 1) <> Chr(1)), "Archiv lesbar: " + liste)
  Assert(Contains(liste, "paket/a.txt" + #LF$), "a.txt im Archiv: " + liste)
  Assert(Contains(liste, "paket/offen.txt" + #LF$), "offen.txt im Archiv: " + liste)
EndProcedureUnit

; === Kopieren ohne Leserecht ==============================================================================================
ProcedureUnit Kopieren_ohne_Leserecht_kein_leerer_Ordner()
  Protected *a.Auftrag, st.SysStat
  If Trim(Sh("id -u")) = "0" : Assert(#True, "als root übersprungen") : ProcedureReturn : EndIf
  CreateDirectory(T + "/q") : CreateDirectory(T + "/z")
  CreateDirectory(T + "/q/gesperrt")
  Datei(T + "/q/gesperrt/drin.txt", "D")
  Sh("chmod 000 " + PfadArg(T + "/q/gesperrt"))
  *a = Neu1(#Art_Kopieren, T + "/z", T + "/q/gesperrt")
  AuftragSofort(*a)
  Sh("chmod 700 " + PfadArg(T + "/q/gesperrt"))
  Assert(*a\Status = #St_Fehler, "Status Fehler, ist " + Str(*a\Status) + Probleme(*a))
  Assert(Contains(Probleme(*a), "nicht lesbar"), "Problem nennt nicht lesbar: " + Probleme(*a))
  Assert(Bool(Not SysInfo(T + "/z/gesperrt", @st)), "am Ziel entsteht kein leerer Ordner")
  Gleich(Eintraege(T + "/z"), "", "Zielordner bleibt leer")
EndProcedureUnit

; Während der Quellordner gelesen wird, taucht am Ziel ein Link auf einen fremden Ordner auf (Claude, nach DeepSeek-Befund 22.12.2026)
Procedure LinkUnterschieben(ziel.s)
  AuftragTestVorAnlegen = 0
  SysSymlink(T + "/fremd", ziel)
EndProcedure
ProcedureUnit Untergeschobener_Link_statt_Zielordner()
  Protected *a.Auftrag
  CreateDirectory(T + "/q") : CreateDirectory(T + "/q/ordner") : CreateDirectory(T + "/z") : CreateDirectory(T + "/fremd")
  Datei(T + "/q/ordner/drin.txt", "D")
  AuftragTestVorAnlegen = @LinkUnterschieben() : FrageAntwort = #A_Ueberspringen
  *a = Neu1(#Art_Kopieren, T + "/z", T + "/q/ordner")
  AuftragSofort(*a)
  Assert(Bool(FrageAnzahl = 1), "neu aufgetauchtes Ziel wird erfragt, Fragen: " + Str(FrageAnzahl))
  Gleich(Eintraege(T + "/fremd"), "", "nichts im fremden Ordner gelandet")
EndProcedureUnit

; === Vergleich ============================================================================================================
ProcedureUnit VglTauschen_dreht_hier_und_drueben()
  Protected *v.Vergleich, vor1.s, vor2.s, nach1.s, nach2.s
  CreateDirectory(T + "/a") : CreateDirectory(T + "/b")
  Datei(T + "/a/typ1", "x") : CreateDirectory(T + "/b/typ1")
  CreateDirectory(T + "/a/typ2") : Datei(T + "/b/typ2", "y")
  *v = VglNeu(T + "/a", T + "/b", #False)
  VglThread(*v)
  ForEach *v\P()
    If *v\P()\Rel = "typ1" : vor1 = *v\P()\Grund : EndIf
    If *v\P()\Rel = "typ2" : vor2 = *v\P()\Grund : EndIf
  Next
  Gleich(vor1, "hier eine Datei, drüben ein Ordner", "Grund vor dem Tauschen 1")
  Gleich(vor2, "hier ein Ordner, drüben eine Datei", "Grund vor dem Tauschen 2")
  VglTauschen(*v)
  ForEach *v\P()
    If *v\P()\Rel = "typ1" : nach1 = *v\P()\Grund : EndIf
    If *v\P()\Rel = "typ2" : nach2 = *v\P()\Grund : EndIf
  Next
  Gleich(nach1, "drüben eine Datei, hier ein Ordner", "Grund nach dem Tauschen 1")
  Gleich(nach2, "drüben ein Ordner, hier eine Datei", "Grund nach dem Tauschen 2")
  VglFrei(*v)
EndProcedureUnit

ProcedureUnit Abgleich_nach_neuer_rechter_Wurzel()
  Protected *v.Vergleich, *a.Auftrag
  CreateDirectory(T + "/a") : CreateDirectory(T + "/b")
  Datei(T + "/a/neu.txt", "NEU")
  *v = VglNeu(T + "/a", T + "/b", #False)
  VglThread(*v)
  *a = VglAuftrag(*v)
  Assert(*a <> 0, "Auftrag angelegt")
  VglFrei(*v)
  Assert(SysUmbenennenOhneUeberschreiben(T + "/b", T + "/b-alt") = 0, "rechte Wurzel umbenannt")
  Assert(Bool(CreateDirectory(T + "/b") <> 0), "rechte Wurzel neu angelegt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fehler, "Status Fehler, ist " + Str(*a\Status))
  Assert(ListSize(*a\Probleme()) >= 1, "Problem gemeldet")
  Assert(Contains(Probleme(*a), "nicht mehr derselbe"), "Problem nennt die neue Wurzel: " + Probleme(*a))
  Assert(Bool(FileSize(T + "/b/neu.txt") = -1), "nichts in die neue Wurzel kopiert")
  Gleich(Eintraege(T + "/b"), "", "neue rechte Wurzel leer")
  Gleich(Eintraege(T + "/b-alt"), "", "alte rechte Wurzel unverändert leer")
EndProcedureUnit

ProcedureUnit VglFrei_kehrt_nach_Start_schnell_zurueck()
  Protected *v.Vergleich, i, th, start.q, dauer.q
  CreateDirectory(T + "/a") : CreateDirectory(T + "/b")
  For i = 1 To 200 : Datei(T + "/a/d" + Str(i) + ".txt", Str(i)) : Next
  *v = VglNeu(T + "/a", T + "/b", #False)
  start = ElapsedMilliseconds()
  th = CreateThread(@VglThread(), *v)
  *v\Thread = th
  Assert(th <> 0, "Thread gestartet")
  VglFrei(*v)
  dauer = ElapsedMilliseconds() - start
  Assert(dauer < 2000, "VglFrei kehrt in unter 2 s zurück: " + Str(dauer) + " ms")
  Delay(100)                                          ; einem noch laufenden Thread Zeit lassen, bevor aufgeräumt wird
EndProcedureUnit

; Ein Brief mit Löschverbot lässt sich nicht ersetzen. Die Zwischendatei erbt das Verbot und darf trotzdem nicht liegen bleiben.
CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
ProcedureUnit Brief_mit_Loeschverbot_laesst_keinen_Rest()
  Protected f.BriefFormat, st.SysStat, neu.SysStat, fehler.String, res
  BfVorgaben(@f)
  Datei(T + "/fest.txt", "alt")
  Sh("chmod +a 'everyone deny delete' " + PfadArg(T + "/fest.txt"))
  BfTextLesen(T + "/fest.txt", @st, @fehler)
  res = BfSpeichern(T + "/fest.txt", "neu", @f, @st, @neu, @fehler)
  Assert(Bool(FindString(Eintraege(T), ".simplinc-pb-tmp-") = 0), "kein Rest: " + Eintraege(T))
  Assert(Bool(res = #Bf_Ok Or fehler\s <> ""), "gespeichert oder Grund genannt: " + Str(res) + " " + fehler\s)
  Gleich(Inhalt(T + "/fest.txt"), IIfS(Bool(res = #Bf_Ok), "neu", "alt"), "Inhalt passt zur Rückmeldung")
  Sh("chmod -N " + PfadArg(T + "/fest.txt"))
EndProcedureUnit
CompilerEndIf

; === Briefe ==============================================================================================================
ProcedureUnit BfSpeichern_lehnt_zu_langen_Text_ab()
  Protected f.BriefFormat, st.SysStat, neu.SysStat, fehler.String, zuLang.s, text.s, res.i
  BfVorgaben(@f)
  zuLang = Space(#Bf_MaxBytes + 1)
  Assert(Bool(StringByteLength(zuLang, #PB_UTF8) = #Bf_MaxBytes + 1), "Voraussetzung: Text einen Byte zu lang")
  res = BfSpeichern(T + "/neu.txt", zuLang, @f, 0, @neu, @fehler)
  Assert(res = #Bf_Fehler, "zu lang abgelehnt: " + Str(res))
  Assert(fehler\s <> "", "Fehlertext gesetzt: " + fehler\s)
  Assert(Bool(FileSize(T + "/neu.txt") = -1), "keine neue Datei angelegt")
  Assert(Bool(FileSize(T + "/.neu.txt.format") = -1), "keine Formatdatei angelegt")
  Datei(T + "/alt.txt", "alt")
  text = BfTextLesen(T + "/alt.txt", @st, @fehler)
  Assert(Bool(fehler\s = "" And text = "alt"), "Voraussetzung: vorhandene Datei lesbar")
  fehler\s = ""
  res = BfSpeichern(T + "/alt.txt", zuLang, @f, @st, @neu, @fehler)
  Assert(res = #Bf_Fehler, "zu langer Text auch bei vorhandener Datei abgelehnt: " + Str(res))
  Assert(fehler\s <> "", "Fehlertext gesetzt: " + fehler\s)
  Gleich(Inhalt(T + "/alt.txt"), "alt", "vorhandene Datei unverändert")
  Assert(Bool(FileSize(T + "/.alt.txt.format") = -1), "keine Formatdatei angelegt")
  Gleich(Eintraege(T), "alt.txt", "keine Zwischendatei und nichts Neues im Ordner")
EndProcedureUnit
