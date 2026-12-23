; Tests für sichern.pbi und die Journal-Reste in auftraege.pbi (Claude, 22.12.2026): Sicherung als ZIP, höchstens drei
; Stände, Vorprüfungen ohne Löschen, Abbruch, Namen, derselbe Job und Reste auf Wechsellaufwerken.
; Alles in einem Wegwerf-Ordner unter GetTemporaryDirectory(); äußere Programme nur unzip und python3 über RunProgram.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/verknuepfung.pbi"
XIncludeFile "../src/kern/einstellungen.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/auftraege.pbi"
XIncludeFile "../src/kern/sichern.pbi"
UseCRC32Fingerprint()
UseZipPacker()
PureUnitOptions(ThreadOnly, MainCode)

#Mi = 1048576
Global W.s                              ; Wegwerf-Ordner ohne "/" am Ende
Global WerkzeugAus.s, WerkzeugCode.i
Global AbbruchUm.q

Procedure Gleich(ist.s, soll.s, was.s) : Assert(Bool(ist = soll), was + ": ist [" + ist + "] soll [" + soll + "]") : EndProcedure
Procedure Zahl(ist.q, soll.q, was.s) : Assert(Bool(ist = soll), was + ": ist " + Str(ist) + " soll " + Str(soll)) : EndProcedure
Procedure Datei(rel.s, inhalt.s = "")
  Protected f = CreateFile(#PB_Any, W + "/" + rel)
  Assert(Bool(f <> 0), "anlegen: " + rel) : WriteString(f, inhalt, #PB_UTF8) : CloseFile(f)
EndProcedure
Procedure.s Inhalt(rel.s)
  Protected f = ReadFile(#PB_Any, W + "/" + rel), t.s
  If f = 0 : ProcedureReturn "<fehlt>" : EndIf
  t = ReadString(f, #PB_UTF8 | #PB_File_IgnoreEOL) : CloseFile(f) : ProcedureReturn t
EndProcedure
Procedure.s Eintraege(rel.s = "")                          ; auch versteckte, sortiert: „a|b“
  Protected d = ExamineDirectory(#PB_Any, W + "/" + rel, "*"), aus.s, NewList n.s()
  If d = 0 : ProcedureReturn "<fehlt>" : EndIf
  While NextDirectoryEntry(d) : If DirectoryEntryName(d) <> "." And DirectoryEntryName(d) <> ".." : AddElement(n()) : n() = DirectoryEntryName(d) : EndIf : Wend
  FinishDirectory(d) : SortList(n(), #PB_Sort_Ascending)
  ForEach n() : aus + IIfS(Bool(aus <> ""), "|", "") + n() : Next
  ProcedureReturn aus
EndProcedure

; Zählt unsere Zwischendateien im ganzen Wegwerf-Ordner
Procedure.i ZwischenAnzahl(pfad.s)
  Protected d = ExamineDirectory(#PB_Any, pfad, "*"), n, name.s
  If d = 0 : ProcedureReturn 0 : EndIf
  While NextDirectoryEntry(d)
    name = DirectoryEntryName(d)
    If name <> "." And name <> ".."
      If StartsWith(name, #SYS_TMP_PRAEFIX$) : n + 1
      ElseIf DirectoryEntryType(d) = #PB_DirectoryEntry_Directory : n + ZwischenAnzahl(pfad + "/" + name)
      EndIf
    EndIf
  Wend
  FinishDirectory(d)
  ProcedureReturn n
EndProcedure

Procedure.s Probleme(*a.Auftrag)
  Protected t.s
  If *a = 0 : ProcedureReturn "<kein Auftrag>" : EndIf
  ForEach *a\Probleme() : t + *a\Probleme() + " // " : Next
  ProcedureReturn t
EndProcedure

Procedure JobNeu(*j.SicherJob, name.s, quelle.s, ziel.s, id.s)
  *j\Id = id : *j\Name = name : *j\Quelle = quelle : *j\Ziel = ziel : *j\Zuletzt = 0
EndProcedure

Procedure.i SicherLauf(*j.SicherJob, zeit.q)
  Protected *a.Auftrag
  SichTestZeit = zeit
  *a = SichStarten(*j, 1)
  If *a = 0 : ProcedureReturn 0 : EndIf
  AuftragSofort(*a)
  ProcedureReturn *a
EndProcedure

Procedure DreiStaende(*j.SicherJob, basis.q)
  Protected i, *a.Auftrag
  For i = 0 To 2
    *a = SicherLauf(*j, basis + i * 60)
    If *a = 0 : Assert(#False, "Stand " + Str(i + 1) + " nicht gestartet") : Continue : EndIf
    Assert(*a\Status = #St_Fertig, "Stand " + Str(i + 1) + ": " + Probleme(*a))
  Next
EndProcedure

Procedure.i WerkzeugLauf(programm.s, argumente.s)
  Protected p, z.s, leer, aus.s, fehler.s, weich, ruhe
  WerkzeugAus = "" : WerkzeugCode = -1
  For weich = 0 To 1
    If weich = 0 : p = RunProgram(programm, argumente, "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Error | #PB_Program_Hide | #PB_Program_UTF8)
    Else : p = RunProgram("/usr/bin/" + programm, argumente, "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Error | #PB_Program_Hide | #PB_Program_UTF8)
    EndIf
    If p <> 0 : Break : EndIf
  Next
  If p = 0 : ProcedureReturn #False : EndIf
  Repeat
    ruhe = #True
    While AvailableProgramOutput(p)
      z = ReadProgramString(p, #PB_UTF8) : aus + z + #LF$ : ruhe = #False
    Wend
    z = ReadProgramError(p, #PB_UTF8)
    If z <> "" : fehler + z + #LF$ : ruhe = #False : EndIf
    If ruhe
      If Not ProgramRunning(p) And AvailableProgramOutput(p) = 0
        leer = 0
        Repeat
          z = ReadProgramError(p, #PB_UTF8)
          If z <> "" : fehler + z + #LF$ : leer = 0 : Else : leer + 1 : EndIf
        Until leer > 30
        Break
      EndIf
      Delay(2)
    EndIf
  ForEver
  WerkzeugCode = ProgramExitCode(p) : CloseProgram(p)
  WerkzeugAus = aus + fehler
  ProcedureReturn Bool(WerkzeugCode = 0)
EndProcedure
Procedure.i Python(args.s)
  ProcedureReturn WerkzeugLauf("python3", PfadArg(W + "/werkzeug.py") + " " + args)
EndProcedure
Procedure.i Unzip(args.s)
  ProcedureReturn WerkzeugLauf("unzip", args)
EndProcedure
Procedure.s WerkzeugText()
  Protected t.s = WerkzeugAus
  t = ReplaceString(t, #CR$, "")
  While Right(t, 1) = #LF$ : t = Left(t, Len(t) - 1) : Wend
  ProcedureReturn t
EndProcedure
Procedure PythonSkript()
  Protected f = CreateFile(#PB_Any, W + "/werkzeug.py")
  Assert(Bool(f <> 0), "Python-Skript anlegen")
  WriteStringN(f, "import sys, zipfile", #PB_UTF8)
  WriteStringN(f, "b = sys.argv", #PB_UTF8)
  WriteStringN(f, "if b[1] == 'bau':", #PB_UTF8)
  WriteStringN(f, "    z = zipfile.ZipFile(b[2], 'w')", #PB_UTF8)
  WriteStringN(f, "    z.writestr('fremd.txt', 'fremd')", #PB_UTF8)
  WriteStringN(f, "    z.comment = b[3].encode('utf-8') if len(b) > 3 else b''", #PB_UTF8)
  WriteStringN(f, "    z.close()", #PB_UTF8)
  WriteStringN(f, "elif b[1] == 'liste':", #PB_UTF8)
  WriteStringN(f, "    z = zipfile.ZipFile(b[2])", #PB_UTF8)
  WriteStringN(f, "    print('TEST', z.testzip())", #PB_UTF8)
  WriteStringN(f, "    print('KOMMENTAR', z.comment.decode('utf-8'))", #PB_UTF8)
  WriteStringN(f, "    for n in sorted(z.namelist()): print('E', n)", #PB_UTF8)
  WriteStringN(f, "elif b[1] == 'inhalt':", #PB_UTF8)
  WriteStringN(f, "    sys.stdout.write(zipfile.ZipFile(b[2]).read(b[3]).decode('utf-8'))", #PB_UTF8)
  CloseFile(f)
EndProcedure

Procedure Gross(pfad.s, groesse.q)
  Protected f = CreateFile(#PB_Any, pfad), *m, i, n.q, rest.q = groesse, x.q = 12345, block.q
  If f = 0 : ProcedureReturn : EndIf
  *m = AllocateMemory(#Mi)
  For i = 0 To #Mi - 8 Step 8
    x = x * 6364136223846793005 + 1442695040888963407
    PokeQ(*m + i, x)
  Next
  While rest > 0
    n = #Mi : If rest < n : n = rest : EndIf
    PokeQ(*m, block) : WriteData(f, *m, n)
    rest - n : block + 1
  Wend
  FreeMemory(*m) : CloseFile(f)
EndProcedure

Procedure Abbrecher(*a.Auftrag)                             ; erst abbrechen, wenn wirklich gepackt wird
  Protected ende.q = ElapsedMilliseconds() + 10000
  While *a\BytesFertig <= 0 And ElapsedMilliseconds() < ende : Delay(1) : Wend
  AbbruchUm = ElapsedMilliseconds() : *a\Abbrechen = #True
EndProcedure

ProcedureUnitBefore vorher()
  W = PfadNormal(GetTemporaryDirectory()) + "/simplinc-pb-sich-" + Hex(Random($7FFFFFFF)) + Hex(ElapsedMilliseconds())
  Assert(Bool(CreateDirectory(W) <> 0), "Wegwerf-Ordner") : W = SysEchterPfad(W)
  AuftragJournalDatei = W + "/journal.json"
  SichTestZeit = 0
  ClearMap(JournalOffen()) : ClearMap(JournalAlt())
  PythonSkript()
EndProcedureUnit
ProcedureUnitAfter nachher()
  ClearMap(JournalOffen()) : ClearMap(JournalAlt())
  SichTestZeit = 0
  If FindString(W, "simplinc-pb-sich-") : DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : EndIf
EndProcedureUnit

ProcedureUnit Erste_Sicherung_und_Inhalt()
  Protected j.SicherJob, *a.Auftrag, *d.SichDaten, basis.q = Date(2026, 12, 22, 8, 0, 0), mtime.q
  CreateDirectory(W + "/ziel") : CreateDirectory(W + "/quelle") : CreateDirectory(W + "/quelle/unter")
  Datei("quelle/a.txt", "Hallo Welt") : Datei("quelle/unter/b.txt", "Zweite")
  SetFileDate(W + "/quelle/a.txt", #PB_Date_Modified, Date(2020, 1, 2, 3, 4, 5))
  mtime = GetFileDate(W + "/quelle/a.txt", #PB_Date_Modified)
  JobNeu(j, "Sicherung", W + "/quelle", W + "/ziel", "JOBERSTER")
  *a = SicherLauf(j, basis)
  Assert(*a <> 0, "Start") : Assert(*a\Status = #St_Fertig, "fertig: " + Probleme(*a))
  Assert(ListSize(*a\Probleme()) = 0, "keine Probleme: " + Probleme(*a))
  *d = *a\Daten : Assert(*d <> 0, "Daten")
  Gleich(PfadName(*d\Ergebnis), "Sicherung " + FormatDate("%yyyy-%mm-%dd %hh-%ii", basis) + ".zip", "Name")
  Assert(FileSize(*d\Ergebnis) > 0, "ZIP ist da")
  Zahl(*d\Dateien, 2, "zwei Dateien") : Zahl(*d\Summe, 16, "Summe der Bytes")
  Zahl(ListSize(*d\E()), 0, "Dateiliste nach dem Sichern freigegeben")
  Zahl(*d\Vorhanden, 1, "ein Stand") : Zahl(*d\Geloescht, 0, "nichts gelöscht")
  Gleich(ZipKommentar(*d\Ergebnis), #Sich_Kommentar$ + j\Id, "Kommentar")
  Assert(Python("liste " + PfadArg(*d\Ergebnis)), "python liste: " + WerkzeugAus)
  Gleich(WerkzeugText(), "TEST None" + #LF$ + "KOMMENTAR " + #Sich_Kommentar$ + j\Id + #LF$ + "E quelle/" + #LF$ + "E quelle/a.txt" + #LF$ + "E quelle/unter/" + #LF$ + "E quelle/unter/b.txt", "Einträge")
  Assert(Python("inhalt " + PfadArg(*d\Ergebnis) + " " + PfadArg("quelle/a.txt")), "python inhalt: " + WerkzeugAus)
  Gleich(WerkzeugText(), "Hallo Welt", "Inhalt a.txt")
  Assert(Unzip("-t " + PfadArg(*d\Ergebnis)), "unzip -t: " + WerkzeugAus)
  Assert(Unzip("-p " + PfadArg(*d\Ergebnis) + " " + PfadArg("quelle/a.txt")), "unzip -p: " + WerkzeugAus)
  Gleich(WerkzeugText(), "Hallo Welt", "unzip Inhalt")
  Gleich(Inhalt("quelle/a.txt"), "Hallo Welt", "Quelle unverändert")
  Zahl(GetFileDate(W + "/quelle/a.txt", #PB_Date_Modified), mtime, "Datum der Quelle bleibt")
  Zahl(ZwischenAnzahl(W), 0, "keine Zwischendatei") : Zahl(MapSize(JournalOffen()), 0, "Journal leer")
EndProcedureUnit

ProcedureUnit Vier_Laeufe_lassen_genau_drei_Staende()
  Protected j.SicherJob, *a.Auftrag, *d.SichDaten, basis.q = Date(2026, 12, 22, 9, 0, 0), i
  CreateDirectory(W + "/ziel") : CreateDirectory(W + "/quelle") : Datei("quelle/a.txt", "A")
  JobNeu(j, "Sicherung", W + "/quelle", W + "/ziel", "JOBVIER")
  For i = 0 To 3
    *a = SicherLauf(j, basis + i * 60)
    If *a = 0 : Assert(#False, "Lauf " + Str(i + 1) + " nicht gestartet") : Continue : EndIf
    Assert(*a\Status = #St_Fertig, "Lauf " + Str(i + 1) + ": " + Probleme(*a))
    *d = *a\Daten : Zahl(*d\Vorhanden, MinI(i + 1, 3), "Stände nach Lauf " + Str(i + 1))
    If i = 3 : Zahl(*d\Geloescht, 1, "beim vierten genau die älteste gelöscht") : EndIf
  Next
  Gleich(Eintraege("ziel"), "Sicherung 2026-12-22 09-01.zip|Sicherung 2026-12-22 09-02.zip|Sicherung 2026-12-22 09-03.zip", "genau drei")
  Assert(FileSize(W + "/ziel/Sicherung 2026-12-22 09-00.zip") = -1, "älteste ist weg")
  Zahl(ZwischenAnzahl(W), 0, "keine Zwischendatei") : Zahl(MapSize(JournalOffen()), 0, "Journal leer")
EndProcedureUnit

ProcedureUnit Fremde_andere_und_umbenannte_bleiben()
  Protected j.SicherJob, *a.Auftrag, basis.q = Date(2026, 12, 22, 10, 0, 0), i, ziel.s = W + "/ziel", umbenannt.s, fremd.s, anderer.s
  CreateDirectory(ziel) : CreateDirectory(W + "/quelle") : Datei("quelle/a.txt", "A")
  JobNeu(j, "Sicherung", W + "/quelle", ziel, "MEINJOB")
  *a = SicherLauf(j, basis)
  Assert(*a <> 0 And *a\Status = #St_Fertig, "erste eigene: " + Probleme(*a))
  umbenannt = ziel + "/Meine Sicherung.zip"
  Assert(SysRename(ziel + "/Sicherung 2026-12-22 10-00.zip", umbenannt) = 0, "eigene umbenennen")
  fremd = ziel + "/Sicherung 2020-01-01 10-00.zip"
  Assert(Python("bau " + PfadArg(fremd) + " " + PfadArg("")), "fremdes ZIP: " + WerkzeugAus)
  anderer = ziel + "/Sicherung 2020-01-02 10-00.zip"
  Assert(Python("bau " + PfadArg(anderer) + " " + PfadArg(#Sich_Kommentar$ + "ANDERERJOB")), "ZIP eines anderen Jobs: " + WerkzeugAus)
  For i = 1 To 4
    *a = SicherLauf(j, basis + i * 60)
    If *a = 0 : Assert(#False, "Lauf " + Str(i) + " nicht gestartet") : Continue : EndIf
    Assert(*a\Status = #St_Fertig, "Lauf " + Str(i) + ": " + Probleme(*a))
    Assert(FileSize(fremd) > 0 And FileSize(anderer) > 0 And FileSize(umbenannt) > 0, "fremde und umbenannte bleiben nach Lauf " + Str(i))
  Next
  Gleich(Eintraege("ziel"), "Meine Sicherung.zip|Sicherung 2020-01-01 10-00.zip|Sicherung 2020-01-02 10-00.zip|Sicherung 2026-12-22 10-02.zip|Sicherung 2026-12-22 10-03.zip|Sicherung 2026-12-22 10-04.zip", "drei eigene und drei fremde")
  Zahl(ZwischenAnzahl(W), 0, "keine Zwischendatei")
EndProcedureUnit

ProcedureUnit Vorpruefung_Quelle_fehlt()
  Protected j.SicherJob, *a.Auftrag, basis.q = Date(2026, 12, 22, 11, 0, 0), vorher.s
  CreateDirectory(W + "/ziel") : CreateDirectory(W + "/quelle") : Datei("quelle/a.txt", "A")
  JobNeu(j, "Sicherung", W + "/quelle", W + "/ziel", "JOBQUELLEFEHLT")
  DreiStaende(j, basis) : vorher = Eintraege("ziel")
  DeleteDirectory(W + "/quelle", "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  *a = SicherLauf(j, basis + 120)
  Assert(*a <> 0 And *a\Status = #St_Fehler, "Fehler: " + Probleme(*a))
  Assert(FindString(Probleme(*a), "ist nicht da") > 0, "Meldung: " + Probleme(*a))
  Gleich(Eintraege("ziel"), vorher, "nichts gelöscht")
  Zahl(ZwischenAnzahl(W), 0, "keine Zwischendatei") : Zahl(MapSize(JournalOffen()), 0, "Journal leer")
EndProcedureUnit

ProcedureUnit Vorpruefung_Quelle_leer()
  Protected j.SicherJob, *a.Auftrag, basis.q = Date(2026, 12, 22, 11, 0, 0), vorher.s
  CreateDirectory(W + "/ziel") : CreateDirectory(W + "/quelle") : Datei("quelle/a.txt", "A")
  JobNeu(j, "Sicherung", W + "/quelle", W + "/ziel", "JOBQUELLELEER")
  DreiStaende(j, basis) : vorher = Eintraege("ziel")
  DeleteFile(W + "/quelle/a.txt")
  *a = SicherLauf(j, basis + 120)
  Assert(*a <> 0 And *a\Status = #St_Fehler, "Fehler: " + Probleme(*a))
  Assert(FindString(Probleme(*a), "ist leer") > 0, "Meldung: " + Probleme(*a))
  Gleich(Eintraege("ziel"), vorher, "nichts gelöscht")
  Zahl(ZwischenAnzahl(W), 0, "keine Zwischendatei") : Zahl(MapSize(JournalOffen()), 0, "Journal leer")
EndProcedureUnit

ProcedureUnit Vorpruefung_Ziel_fehlt()
  Protected j.SicherJob, *a.Auftrag, basis.q = Date(2026, 12, 22, 11, 0, 0)
  CreateDirectory(W + "/quelle") : Datei("quelle/a.txt", "A")
  JobNeu(j, "Sicherung", W + "/quelle", W + "/gibtsnicht", "JOBZIELFEHLT")
  *a = SicherLauf(j, basis)
  Assert(*a <> 0 And *a\Status = #St_Fehler, "Fehler: " + Probleme(*a))
  Assert(FindString(Probleme(*a), "Ziel") > 0 And FindString(Probleme(*a), "nicht da") > 0, "Meldung: " + Probleme(*a))
  Gleich(Inhalt("quelle/a.txt"), "A", "Quelle unverändert")
  Zahl(ZwischenAnzahl(W), 0, "keine Zwischendatei") : Zahl(MapSize(JournalOffen()), 0, "Journal leer")
EndProcedureUnit

ProcedureUnit Vorpruefung_Ziel_in_der_Quelle()
  Protected j.SicherJob, *a.Auftrag, basis.q = Date(2026, 12, 22, 11, 0, 0), i, zp.s, vorher.s
  CreateDirectory(W + "/quelle") : CreateDirectory(W + "/quelle/ziel") : Datei("quelle/a.txt", "A")
  JobNeu(j, "Sicherung", W + "/quelle", W + "/quelle/ziel", "JOBZIELINQUELLE")
  For i = 0 To 2
    zp = W + "/quelle/ziel/Sicherung " + FormatDate("%yyyy-%mm-%dd %hh-%ii", basis + i * 60) + ".zip"
    Assert(Python("bau " + PfadArg(zp) + " " + PfadArg(#Sich_Kommentar$ + j\Id)), "ZIP anlegen: " + WerkzeugAus)
  Next
  vorher = Eintraege("quelle/ziel")
  *a = SicherLauf(j, basis + 120)
  Assert(*a <> 0 And *a\Status = #St_Fehler, "Fehler: " + Probleme(*a))
  Assert(FindString(Probleme(*a), "Ziel liegt im Ordner") > 0, "Meldung: " + Probleme(*a))
  Gleich(Eintraege("quelle/ziel"), vorher, "nichts gelöscht")
  Gleich(Inhalt("quelle/a.txt"), "A", "Quelle unverändert")
  Zahl(ZwischenAnzahl(W), 0, "keine Zwischendatei") : Zahl(MapSize(JournalOffen()), 0, "Journal leer")
EndProcedureUnit

ProcedureUnit Vorpruefung_unlesbare_Datei()
  Protected j.SicherJob, *a.Auftrag, basis.q = Date(2026, 12, 22, 11, 0, 0), vorher.s, zu.s, fd, rechte.i
  rechte = #PB_FileSystem_ReadUser | #PB_FileSystem_WriteUser | #PB_FileSystem_ReadGroup | #PB_FileSystem_ReadAll
  CreateDirectory(W + "/ziel") : CreateDirectory(W + "/quelle") : Datei("quelle/a.txt", "A") : Datei("quelle/zu.txt", "GEHEIM")
  JobNeu(j, "Sicherung", W + "/quelle", W + "/ziel", "JOBUNLESBAR")
  DreiStaende(j, basis) : vorher = Eintraege("ziel")
  zu = W + "/quelle/zu.txt" : SetFileAttributes(zu, 0)
  fd = SysOeffnenLesen(zu)
  If fd >= 0
    SysClose(fd) : SetFileAttributes(zu, rechte) : ProcedureReturn   ; als root ist chmod 000 wirkungslos
  EndIf
  *a = SicherLauf(j, basis + 120)
  SetFileAttributes(zu, rechte)
  Assert(*a <> 0 And *a\Status = #St_Fehler, "Fehler: " + Probleme(*a))
  Assert(FindString(Probleme(*a), "Nicht lesbar") > 0 And FindString(Probleme(*a), "zu.txt") > 0, "Meldung: " + Probleme(*a))
  Gleich(Eintraege("ziel"), vorher, "nichts gelöscht")
  Zahl(ZwischenAnzahl(W), 0, "keine Zwischendatei") : Zahl(MapSize(JournalOffen()), 0, "Journal leer")
EndProcedureUnit

ProcedureUnit Vorpruefung_Grenze_ueberschritten()
  Protected j.SicherJob, *a.Auftrag, *d.SichDaten, basis.q = Date(2026, 12, 22, 11, 0, 0), vorher.s
  CreateDirectory(W + "/ziel") : CreateDirectory(W + "/quelle")
  Datei("quelle/gross.txt", StrRepeat("G", 5000)) : Datei("quelle/klein.txt", "K")
  JobNeu(j, "Sicherung", W + "/quelle", W + "/ziel", "JOBGRENZE")
  DreiStaende(j, basis) : vorher = Eintraege("ziel")
  SichTestZeit = basis + 120
  *a = SichStarten(j, 1)
  Assert(*a <> 0, "Start")
  *d = *a\Daten : *d\Grenze = 1000
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fehler, "Fehler: " + Probleme(*a))
  Assert(FindString(Probleme(*a), "Am größten: gross.txt") > 0, "größter Eintrag in der Meldung: " + Probleme(*a))
  Assert(FindString(Probleme(*a), "gibt es schon") = 0, "Grenze kommt vor der Namensprüfung")
  Zahl(*d\Dateien, 2, "auch über der Grenze zu Ende gezählt") : Zahl(ListSize(*d\E()), 0, "Dateiliste nach dem Fehler freigegeben")
  Protected NewList staende.SichStand(), zeit.q                 ; noch einmal nur die Prüfung: Über der Grenze wird gar nicht erst gesammelt
  *d\Summe = 0 : *d\Dateien = 0
  Assert(FindString(SichVorpruefen(*a, *d, staende(), @zeit), "erlaubt sind") > 0, "Grund ist die Größe, nicht „leer“")
  Zahl(ListSize(*d\E()), 0, "keine Einträge im Speicher") : Zahl(*d\Dateien, 2, "beide gezählt")
  Gleich(Eintraege("ziel"), vorher, "nichts gelöscht")
  Zahl(ZwischenAnzahl(W), 0, "keine Zwischendatei") : Zahl(MapSize(JournalOffen()), 0, "Journal leer")
EndProcedureUnit

ProcedureUnit Vorpruefung_gleiche_Minute()
  Protected j.SicherJob, *a.Auftrag, basis.q = Date(2026, 12, 22, 11, 0, 0), vorher.s
  CreateDirectory(W + "/ziel") : CreateDirectory(W + "/quelle") : Datei("quelle/a.txt", "A")
  JobNeu(j, "Sicherung", W + "/quelle", W + "/ziel", "JOBMINUTE")
  DreiStaende(j, basis) : vorher = Eintraege("ziel")
  *a = SicherLauf(j, basis + 120)
  Assert(*a <> 0 And *a\Status = #St_Fehler, "Fehler: " + Probleme(*a))
  Assert(FindString(Probleme(*a), "gibt es schon") > 0, "Meldung: " + Probleme(*a))
  Gleich(Eintraege("ziel"), vorher, "nichts gelöscht")
  Zahl(ZwischenAnzahl(W), 0, "keine Zwischendatei") : Zahl(MapSize(JournalOffen()), 0, "Journal leer")
EndProcedureUnit

ProcedureUnit Abbruch_waehrend_des_Packens()
  Protected j.SicherJob, *a.Auftrag, basis.q = Date(2026, 12, 22, 12, 0, 0), th
  CreateDirectory(W + "/ziel") : CreateDirectory(W + "/quelle")
  Gross(W + "/quelle/gross.bin", 64 * #Mi)
  JobNeu(j, "Sicherung", W + "/quelle", W + "/ziel", "JOBABBRUCH")
  SichTestZeit = basis
  *a = SichStarten(j, 1)
  Assert(*a <> 0, "Start")
  th = CreateThread(@Abbrecher(), *a)
  AuftragSofort(*a)
  WaitThread(th)
  Assert(*a\Status = #St_Abgebrochen, "abgebrochen, ist " + Str(*a\Status) + ": " + Probleme(*a))
  Assert(*a\BytesFertig > 0, "Packen lief schon")
  Gleich(Eintraege("ziel"), "", "nichts im Ziel")
  Zahl(ZwischenAnzahl(W), 0, "keine Zwischendatei") : Zahl(MapSize(JournalOffen()), 0, "Journal leer")
  Zahl(FileSize(W + "/quelle/gross.bin"), 64 * #Mi, "Quelle unverändert")
EndProcedureUnit

ProcedureUnit Datum_aus_Name_und_SichSauber()
  Gleich(SichDatumAusName("Sicherung 2026-12-22 16-30.zip"), "2026-12-22 16-30", "normal")
  Gleich(SichDatumAusName("x 2024-01-02 03-04.zip"), "2024-01-02 03-04", "kürzester Name")
  Gleich(SichDatumAusName("a b 2024-01-02 03-04.zip"), "2024-01-02 03-04", "Leerzeichen im Anfang")
  Gleich(SichDatumAusName("Sicherung 2026-12-22 16-30.ZIP"), "", "Groß geschrieben")
  Gleich(SichDatumAusName("Sicherung 2026-12-22 16-30"), "", "ohne Endung")
  Gleich(SichDatumAusName("Sicherung 2026-12-22 16:30.zip"), "", "Doppelpunkt statt Strich")
  Gleich(SichDatumAusName("Sicherung 2026_12_22 16-30.zip"), "", "Unterstrich")
  Gleich(SichDatumAusName("Sicherung 2026-12-22 16-30.zip.bak"), "", "Anhängsel")
  Gleich(SichDatumAusName(" 2026-12-22 16-30.zip"), "", "zu kurz")
  Gleich(SichDatumAusName("xx2026-12-22 16-30.zip"), "", "kein Leerzeichen vor dem Datum")
  Gleich(SichDatumAusName("Sicherung 2026-12-22 16-3x.zip"), "", "Buchstabe in der Uhrzeit")
  Gleich(SichDatumAusName(""), "", "leer")
  Gleich(SichSauber("Ordner"), "Ordner", "normal")
  Gleich(SichSauber("a/b\c:d*e?f|g<h>i" + Chr(34)), "a-b-c-d-e-f-g-h-i-", "Sonderzeichen")
  Gleich(SichSauber("a" + Chr(1) + Chr(9) + Chr(31) + "b"), "ab", "Steuerzeichen")
  Gleich(SichSauber("  Name  "), "Name", "Leerzeichen außen")
  Gleich(SichSauber(".versteckt"), "_versteckt", "führender Punkt")
  Gleich(SichSauber("."), "_", "nur Punkt")
  Gleich(SichSauber("..a"), "_.a", "zwei Punkte")
  Gleich(SichSauber(""), "Sicherung", "leer")
  Gleich(SichSauber("   "), "Sicherung", "nur Leerzeichen")
  Gleich(SichSauber(Chr(1) + Chr(2)), "Sicherung", "nur Steuerzeichen")
  Gleich(SichSauber(StrRepeat("abcdefghij", 10)), StrRepeat("abcdefghij", 6), "auf 60 gekürzt")
  Gleich(SichSauber(".a/b"), "_a-b", "Punkt und Schrägstrich")
EndProcedureUnit

ProcedureUnit Derselbe_Job_startet_nicht_zweimal()
  Protected j.SicherJob, *a1.Auftrag, *a2.Auftrag, basis.q = Date(2026, 12, 22, 13, 0, 0)
  CreateDirectory(W + "/ziel") : CreateDirectory(W + "/quelle") : Datei("quelle/a.txt", "A")
  JobNeu(j, "Sicherung", W + "/quelle", W + "/ziel", "JOBDOPPELT")
  SichTestZeit = basis
  *a1 = SichStarten(j, 1)
  Assert(*a1 <> 0, "erster Start")
  Assert(SichStarten(j, 1) = 0, "derselbe Job wartet schon")
  AuftragSofort(*a1)
  Assert(*a1\Status = #St_Fertig, "erster fertig: " + Probleme(*a1))
  SichTestZeit = basis + 60
  *a2 = SichStarten(j, 1)
  Assert(*a2 <> 0, "nach dem Ende geht es wieder")
  If *a2 : AuftragSofort(*a2) : Assert(*a2\Status = #St_Fertig, "zweiter fertig: " + Probleme(*a2)) : EndIf
  Gleich(Eintraege("ziel"), "Sicherung 2026-12-22 13-00.zip|Sicherung 2026-12-22 13-01.zip", "zwei Stände")
EndProcedureUnit

Procedure.s JournalMit(pfad.s, id.s)
  Protected f = CreateFile(#PB_Any, W + "/journal.json")
  Assert(Bool(f <> 0), "Journal anlegen")
  WriteString(f, ~"{\"Dateien\":[{\"Pfad\":\"" + pfad + ~"\",\"Id\":\"" + id + ~"\"}]}", #PB_UTF8)
  CloseFile(f) : ProcedureReturn W + "/journal.json"
EndProcedure

ProcedureUnit Journal_andere_Geraetenummer_und_Inode()
  Protected rest.s, opfer.s, st.SysStat, jd.s, n, dev.s
  ; gleiche Inode, andere Gerätenummer: Rest wird gelöscht
  rest = W + "/" + #SYS_TMP_PRAEFIX$ + "rest1"
  Datei(#SYS_TMP_PRAEFIX$ + "rest1", "REST") : Assert(SysInfo(rest, @st), "Rest da")
  dev = Str(st\Dev + 987654)
  jd = JournalMit(rest, dev + ":" + Str(st\Ino))
  JournalLaden(jd)
  Zahl(MapSize(JournalAlt()), 1, "Eintrag geladen")
  n = JournalNachholen()
  Zahl(n, 1, "Rest mit anderer Gerätenummer gelöscht")
  Assert(FileSize(rest) = -1, "Rest ist weg")
  Zahl(MapSize(JournalAlt()), 0, "Eintrag ausgetragen")
  ; andere Inode: Datei bleibt liegen
  opfer = W + "/" + #SYS_TMP_PRAEFIX$ + "rest2"
  Datei(#SYS_TMP_PRAEFIX$ + "rest2", "OPFER") : Assert(SysInfo(opfer, @st), "Opfer da")
  jd = JournalMit(opfer, dev + ":" + Str(st\Ino + 1))
  JournalLaden(jd)
  Zahl(MapSize(JournalAlt()), 1, "Eintrag geladen")
  n = JournalNachholen()
  Zahl(n, 0, "andere Inode wird nicht gelöscht")
  Gleich(Inhalt(#SYS_TMP_PRAEFIX$ + "rest2"), "OPFER", "Datei bleibt liegen")
  DeleteFile(opfer)
EndProcedureUnit

ProcedureUnit Journal_Eintrag_mit_fehlendem_Ordner()
  Protected ordner.s = W + "/spaeter", weg.s = W + "/spaeter-weg", rest.s, st.SysStat, jd.s, n
  CreateDirectory(ordner) : rest = ordner + "/" + #SYS_TMP_PRAEFIX$ + "rest"
  Datei("spaeter/" + #SYS_TMP_PRAEFIX$ + "rest", "REST") : Assert(SysInfo(rest, @st), "Rest da")
  jd = JournalMit(rest, Str(st\Dev + 987654) + ":" + Str(st\Ino))
  Assert(SysRename(ordner, weg) = 0, "Ordner vorübergehend weg")
  JournalLaden(jd)
  n = JournalNachholen()
  Zahl(n, 0, "bei fehlendem Ordner wird nichts gelöscht")
  Zahl(MapSize(JournalAlt()), 1, "Eintrag bleibt stehen")
  Assert(FileSize(weg + "/" + #SYS_TMP_PRAEFIX$ + "rest") > 0, "Rest liegt noch da")
  Assert(SysRename(weg, ordner) = 0, "Ordner wieder da")
  n = JournalNachholen()
  Zahl(n, 1, "sobald der Ordner da ist, wird der Rest gelöscht")
  Assert(FileSize(rest) = -1, "Rest ist weg")
  Zahl(MapSize(JournalAlt()), 0, "Eintrag ausgetragen")
EndProcedureUnit

ProcedureUnit Journal_leerer_Einhaengeordner_und_Frist()
  Protected rest.s = W + "/" + #SYS_TMP_PRAEFIX$ + "ab", st.SysStat, eigen.s, fremd.s
  SysInfo(W, @st) : eigen = Str(st\Dev) : fremd = Str(st\Dev + 987654)
  JournalLaden(JournalMit(rest, fremd + ":77")) : Zahl(JournalNachholen(), 0, "nichts da")
  Zahl(MapSize(JournalAlt()), 1, "nur der leere Einhängeordner ist da: Eintrag bleibt")
  JournalLaden(W + "/journal.json") : Zahl(MapSize(JournalAlt()), 1, "auch nach einem Neustart")
  JournalLaden(JournalMit(rest, eigen + ":77")) : JournalNachholen()
  Zahl(MapSize(JournalAlt()), 0, "dasselbe Laufwerk, Datei weg: erledigt")
  JournalLaden(JournalMit(rest, fremd + ":77:" + Str(Date() - #Journal_Frist - 10))) : JournalNachholen()
  Zahl(MapSize(JournalAlt()), 0, "nach einem halben Jahr gibt er auf")
EndProcedureUnit

ProcedureUnit Journal_Wegwerfen_merkt_sich_was_nicht_ging()
  Protected ordner.s = W + "/ab", weg.s = W + "/ab-weg", rest.s, fd
  CreateDirectory(ordner) : rest = ordner + "/" + #SYS_TMP_PRAEFIX$ + "x" : fd = SysAnlegenExklusiv(rest)
  JournalEintragen(rest, fd) : SysClose(fd)
  SysRename(ordner, weg) : JournalWegwerfen(rest)                       ; „Laufwerk“ ab
  Zahl(MapSize(JournalOffen()), 0, "nicht mehr offen") : Zahl(MapSize(JournalAlt()), 1, "aber vorgemerkt")
  SysRename(weg, ordner) : Zahl(JournalNachholen(), 1, "wieder da: Rest gelöscht")
  Zahl(FileSize(rest), -1, "Datei weg") : Zahl(MapSize(JournalAlt()), 0, "erledigt")
  fd = SysAnlegenExklusiv(rest) : JournalEintragen(rest, fd) : SysClose(fd) : JournalWegwerfen(rest)
  Zahl(FileSize(rest), -1, "Normalfall: gelöscht") : Zahl(MapSize(JournalOffen()) + MapSize(JournalAlt()), 0, "und ausgetragen")
EndProcedureUnit

ProcedureUnit Langer_Name_und_Link_als_Stand()
  Protected i, n.s, j.SicherJob, *a.Auftrag, NewList s.SichStand(), alt.s
  n = "a" : For i = 1 To 60 : n + "😀" : Next
  n = SichSauber(n) : Assert(Bool(StringByteLength(n, #PB_UTF8) <= 180 And StringByteLength(n, #PB_UTF8) > 100), "langer Name gekürzt: " + Str(StringByteLength(n, #PB_UTF8)))
  Assert(Bool(Asc(Right(n, 1)) >= $DC00), "kein halbes Emoji am Ende")
  CreateDirectory(W + "/lq") : CreateDirectory(W + "/lz") : Datei("lq/a.txt", "A") : SysSymlink("a.txt", W + "/lq/link")
  j\Id = "LANG" : j\Name = RSet("", 60, "ü€") : j\Quelle = W + "/lq" : j\Ziel = W + "/lz"
  For i = 1 To 2 : SichTestZeit = Date(2026, 1, 1, 10, i, 0) : *a = SichStarten(@j, 1) : AuftragSofort(*a) : Assert(*a\Status = #St_Fertig, "Stand " + Str(i) + Probleme(*a)) : Next
  SichStaende(j\Ziel, j\Id, s()) : Zahl(ListSize(s()), 2, "zwei Stände") : FirstElement(s()) : alt = s()\Name
  SysSymlink(alt, W + "/lz/x 2026-05-05 10-00.zip")
  SichStaende(j\Ziel, j\Id, s()) : Zahl(ListSize(s()), 2, "der Link zählt nicht als Stand")
  SichTestZeit = Date(2026, 1, 1, 10, 3, 0) : *a = SichStarten(@j, 1) : AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "dritter" + Probleme(*a)) : Assert(FileSize(W + "/lz/" + alt) > 0, "die älteste echte bleibt")
EndProcedureUnit

ProcedureUnit Journal_Wegwerfen_fasst_Fremdes_nicht_an()
  Protected rest.s = W + "/" + #SYS_TMP_PRAEFIX$ + "fremd", fd = SysAnlegenExklusiv(rest)
  JournalEintragen(rest, fd) : SysRename(rest, W + "/eigene") : Datei(#SYS_TMP_PRAEFIX$ + "fremd", "FREMD")      ; jemand hat sie ersetzt
  SysClose(fd) : JournalWegwerfen(rest)
  Gleich(Inhalt(#SYS_TMP_PRAEFIX$ + "fremd"), "FREMD", "ersetzte Datei bleibt liegen")
  DeleteFile(rest) : ClearMap(JournalAlt())
EndProcedureUnit
