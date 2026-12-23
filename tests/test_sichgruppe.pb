; Tests für die Gruppen- und Übersichtsprozeduren in sichern.pbi (SichTeile, SichGruppeStarten, SichGruppeLaeuft,
; SichLaufVon, SichLaufOffen, SichDatumKurz, SichUebersicht) sowie die Sicherungen in den Einstellungen.
; Alles in einem Wegwerf-Ordner unter GetTemporaryDirectory(); äußere Programme nur python3 und unzip über RunProgram.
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

Global W.s                              ; Wegwerf-Ordner ohne "/" am Ende
Global WerkzeugAus.s, WerkzeugCode.i

Procedure Gleich(ist.s, soll.s, was.s) : Assert(Bool(ist = soll), was + ": ist [" + ist + "] soll [" + soll + "]") : EndProcedure
Procedure Zahl(ist.q, soll.q, was.s) : Assert(Bool(ist = soll), was + ": ist " + Str(ist) + " soll " + Str(soll)) : EndProcedure
Procedure Datei(rel.s, inhalt.s = "")
  Protected f = CreateFile(#PB_Any, W + "/" + rel)
  Assert(Bool(f <> 0), "anlegen: " + rel) : WriteString(f, inhalt, #PB_UTF8) : CloseFile(f)
EndProcedure
Procedure.s Eintraege(rel.s = "")                          ; auch versteckte, sortiert: „a|b“
  Protected d = ExamineDirectory(#PB_Any, W + "/" + rel, "*"), aus.s, NewList n.s()
  If d = 0 : ProcedureReturn "<fehlt>" : EndIf
  While NextDirectoryEntry(d) : If DirectoryEntryName(d) <> "." And DirectoryEntryName(d) <> ".." : AddElement(n()) : n() = DirectoryEntryName(d) : EndIf : Wend
  FinishDirectory(d) : SortList(n(), #PB_Sort_Ascending)
  ForEach n() : aus + IIfS(Bool(aus <> ""), "|", "") + n() : Next
  ProcedureReturn aus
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
  CloseFile(f)
EndProcedure

; Sammelt die noch wartenden Aufträge einer Gruppe (frische Aufträge, nicht die erledigten früherer Läufe)
Procedure.i SammleWartend(gruppe.s, List raus.i())
  Protected *a.Auftrag, *d.SichDaten
  ClearList(raus())
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If *a\Art = #Art_Sichern And *a\Daten And *a\Status = #St_Wartet
      *d = *a\Daten
      If *d\Gruppe = gruppe : AddElement(raus()) : raus() = *a : EndIf
    EndIf
  Next
  UnlockMutex(AuftragMutex)
  ProcedureReturn ListSize(raus())
EndProcedure

ProcedureUnitBefore vorher()
  W = PfadNormal(GetTemporaryDirectory()) + "/simplinc-pb-sichgruppe-" + Hex(Random($7FFFFFFF)) + Hex(ElapsedMilliseconds())
  Assert(Bool(CreateDirectory(W) <> 0), "Wegwerf-Ordner") : W = SysEchterPfad(W)
  AuftragJournalDatei = W + "/journal.json"
  SichTestZeit = 0
  ClearMap(JournalOffen()) : ClearMap(JournalAlt())
  PythonSkript()
EndProcedureUnit
ProcedureUnitAfter nachher()
  SetEnvironmentVariable("SIMPLINC_PB_CONFIG_DIR", "")
  AuftraegeErledigteEntfernen()
  ClearMap(JournalOffen()) : ClearMap(JournalAlt())
  SichTestZeit = 0
  If FindString(W, "simplinc-pb-sichgruppe-") : DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : EndIf
EndProcedureUnit

ProcedureUnit Einzelner_Ordner_behaelt_den_Jobnamen()
  Protected j.SicherJob, NewList t.SicherJob()
  JobNeu(j, "Meine Sicherung", W + "/quelle", W + "/ziel", "EINZELID") : j\Zuletzt = 123456
  SichTeile(@j, t())
  Zahl(ListSize(t()), 1, "ein Teil")
  FirstElement(t())
  Gleich(t()\Name, "Meine Sicherung", "Name wie der Job")
  Gleich(t()\Id, "EINZELID", "Id")
  Gleich(t()\Quelle, W + "/quelle", "Quelle")
  Gleich(t()\Ziel, W + "/ziel", "Ziel")
  Zahl(t()\Zuletzt, 123456, "Zuletzt")
EndProcedureUnit

ProcedureUnit Mehrere_Ordner_heissen_Job_und_Job_Ordner()
  Protected j.SicherJob, NewList t.SicherJob()
  JobNeu(j, "Job", W + "/Job", W + "/ziel", "HAUPTID")
  AddElement(j\Weitere()) : j\Weitere()\Id = "BILDID" : j\Weitere()\Quelle = W + "/Bilder"
  SichTeile(@j, t())
  Zahl(ListSize(t()), 2, "zwei Teile")
  FirstElement(t()) : Gleich(t()\Name, "Job", "gleichnamiger Ordner heißt nur wie der Job")
  Gleich(t()\Id, "HAUPTID", "Id des ersten") : Gleich(t()\Ziel, W + "/ziel", "Ziel des ersten")
  NextElement(t()) : Gleich(t()\Name, "Job - Bilder", "anderer Ordner mit Jobnamen davor")
  Gleich(t()\Id, "BILDID", "Id des zweiten") : Gleich(t()\Quelle, W + "/Bilder", "Quelle des zweiten")
  Gleich(t()\Ziel, W + "/ziel", "Ziel des zweiten")
EndProcedureUnit

ProcedureUnit Gleiche_und_ueberlange_Namen_werden_eindeutig_und_kurz()
  Protected j.SicherJob, NewList t.SicherJob(), i, lang.s = StrRepeat("L", 80), n.s, NewMap gesehen.i()
  JobNeu(j, "Sicherung", W + "/x/Projekt", W + "/ziel", "ID1")
  AddElement(j\Weitere()) : j\Weitere()\Id = "ID2" : j\Weitere()\Quelle = W + "/y/Projekt"
  AddElement(j\Weitere()) : j\Weitere()\Id = "ID3" : j\Weitere()\Quelle = W + "/p/" + lang
  AddElement(j\Weitere()) : j\Weitere()\Id = "ID4" : j\Weitere()\Quelle = W + "/q/" + lang
  SichTeile(@j, t())
  Zahl(ListSize(t()), 4, "vier Teile")
  FirstElement(t()) : Gleich(t()\Name, "Sicherung - Projekt", "erster gleicher Name")
  NextElement(t()) : Gleich(t()\Name, "Sicherung - Projekt 2", "zweiter gleicher Name bekommt Zusatz")
  ForEach t()
    n = t()\Name
    Assert(Bool(Len(n) <= 60), "Name höchstens 60 Zeichen: " + Str(Len(n)) + " [" + n + "]")
    Assert(Not gesehen(LCase(n)), "Name nur einmal: [" + n + "]")
    gesehen(LCase(n)) = 1
  Next
  ForEach t() : If Len(t()\Name) > 30 : Assert(Bool(StringByteLength(t()\Name, #PB_UTF8) <= 180), "auch in Bytes kurz") : EndIf : Next
EndProcedureUnit

ProcedureUnit Doppelte_Id_wird_leer()
  Protected j.SicherJob, NewList t.SicherJob()
  JobNeu(j, "Job", W + "/a", W + "/ziel", "DOPPELT")
  AddElement(j\Weitere()) : j\Weitere()\Id = "DOPPELT" : j\Weitere()\Quelle = W + "/b"
  AddElement(j\Weitere()) : j\Weitere()\Id = "ANDERS" : j\Weitere()\Quelle = W + "/c"
  SichTeile(@j, t())
  Zahl(ListSize(t()), 3, "drei Teile")
  FirstElement(t()) : Gleich(t()\Id, "", "doppelte Id: auch der erste darf nie löschen")
  NextElement(t()) : Gleich(t()\Id, "", "doppelte Id wird leer")
  NextElement(t()) : Gleich(t()\Id, "ANDERS", "andere Id bleibt")
EndProcedureUnit

ProcedureUnit Gruppe_aus_zwei_Ordnern_laeuft_als_ein_Lauf()
  Protected j.SicherJob, NewList raus.i(), *a.Auftrag, *d.SichDaten, basis.q = Date(2026, 12, 22, 9, 0, 0), i
  Protected lauf.i = -1, nr1, nr2, *a1.Auftrag, *a2.Auftrag
  CreateDirectory(W + "/ziel") : CreateDirectory(W + "/eins") : CreateDirectory(W + "/zwei")
  Datei("eins/a.txt", "A") : Datei("zwei/b.txt", "B")
  JobNeu(j, "MeinJob", W + "/eins", W + "/ziel", "GRUPPE5")
  AddElement(j\Weitere()) : j\Weitere()\Id = "GRUPPE5B" : j\Weitere()\Quelle = W + "/zwei"
  SichTestZeit = basis
  Zahl(SichGruppeStarten(@j, 1), 2, "zwei Aufträge angelegt")
  Zahl(SammleWartend(j\Id, raus()), 2, "zwei wartende Aufträge")
  ForEach raus()
    *a = raus() : AuftragSofort(*a)
    Assert(*a\Status = #St_Fertig, "fertig: " + Probleme(*a))
    *d = *a\Daten
    If lauf = -1 : lauf = *d\Lauf : EndIf
    Zahl(*d\Lauf, lauf, "gleicher Lauf")
    Zahl(*d\Zahl, 2, "Zahl zwei")
    Gleich(*d\Gruppe, j\Id, "Gruppe")
    If *d\Nr = 1 : nr1 = 1 : *a1 = *a : ElseIf *d\Nr = 2 : nr2 = 1 : *a2 = *a : Else : Assert(#False, "unerwartete Nr: " + Str(*d\Nr)) : EndIf
  Next
  Assert(lauf > 0, "Laufnummer gesetzt")
  Assert(Bool(nr1 And nr2), "Nr 1 und 2 vergeben")
  Gleich(Eintraege("ziel"), "MeinJob - eins 2026-12-22 09-00.zip|MeinJob - zwei 2026-12-22 09-00.zip", "zwei ZIPs")
  Assert(*a1 <> 0 And *a2 <> 0, "beide Aufträge da")
EndProcedureUnit

ProcedureUnit Fehlt_ein_Ordner_wird_der_andere_trotzdem_ganz_gesichert()
  Protected j.SicherJob, NewList raus.i(), *a.Auftrag, *d.SichDaten, *gut.Auftrag, *fehlt.Auftrag, basis.q = Date(2026, 12, 22, 9, 0, 0)
  CreateDirectory(W + "/ziel") : CreateDirectory(W + "/da") : CreateDirectory(W + "/da/unter")
  Datei("da/a.txt", "A") : Datei("da/unter/b.txt", "B")
  JobNeu(j, "Job", W + "/da", W + "/ziel", "GRUPPE6")
  AddElement(j\Weitere()) : j\Weitere()\Id = "GRUPPE6B" : j\Weitere()\Quelle = W + "/gibtsnicht"
  SichTestZeit = basis
  Zahl(SichGruppeStarten(@j, 1), 2, "zwei Aufträge angelegt")
  Zahl(SammleWartend(j\Id, raus()), 2, "zwei wartende Aufträge")
  ForEach raus()
    *a = raus() : AuftragSofort(*a)
    *d = *a\Daten
    If *d\Job\Quelle = W + "/gibtsnicht" : *fehlt = *a : Else : *gut = *a : EndIf
  Next
  Assert(*gut <> 0 And *fehlt <> 0, "beide Aufträge gefunden")
  Assert(*gut\Status = #St_Fertig, "vorhandener Ordner fertig: " + Probleme(*gut))
  Assert(*fehlt\Status = #St_Fehler, "fehlender Ordner meldet Fehler: " + Probleme(*fehlt))
  Assert(FindString(Probleme(*fehlt), "ist nicht da") > 0, "Meldung: " + Probleme(*fehlt))
  *d = *gut\Daten
  Assert(*d\Ergebnis <> "", "Ergebnis gesetzt")
  Gleich(Eintraege("ziel"), "Job - da 2026-12-22 09-00.zip", "genau eine Sicherung")
  Assert(FileSize(*d\Ergebnis) > 0, "ZIP ist da")
  Assert(Python("liste " + PfadArg(*d\Ergebnis)), "python liste: " + WerkzeugAus)
  Assert(FindString(WerkzeugText(), "E da/a.txt") > 0 And FindString(WerkzeugText(), "E da/unter/b.txt") > 0, "beide Dateien im ZIP: " + WerkzeugText())
  Assert(Unzip("-t " + PfadArg(*d\Ergebnis)), "unzip -t: " + WerkzeugAus)
EndProcedureUnit

ProcedureUnit Vier_Laeufe_halten_drei_Staende_je_Ordner_getrennt()
  Protected j.SicherJob, NewList raus.i(), *a.Auftrag, *d.SichDaten, NewList s.SichStand(), i, basis.q = Date(2026, 12, 22, 9, 0, 0)
  Protected lauf.i, fremd.s, erwartet.s, *eins.Auftrag, *zwei.Auftrag
  CreateDirectory(W + "/ziel") : CreateDirectory(W + "/eins") : CreateDirectory(W + "/zwei")
  Datei("eins/a.txt", "A") : Datei("zwei/b.txt", "B")
  fremd = W + "/ziel/Fremd 2020-01-01 10-00.zip"
  Assert(Python("bau " + PfadArg(fremd) + " " + PfadArg("")), "fremdes ZIP anlegen: " + WerkzeugAus)
  JobNeu(j, "Job", W + "/eins", W + "/ziel", "GRUPPE7A")
  AddElement(j\Weitere()) : j\Weitere()\Id = "GRUPPE7B" : j\Weitere()\Quelle = W + "/zwei"
  For i = 0 To 3
    SichTestZeit = basis + i * 60
    Zahl(SichGruppeStarten(@j, 1), 2, "Lauf " + Str(i + 1) + ": zwei Aufträge")
    Zahl(SammleWartend(j\Id, raus()), 2, "Lauf " + Str(i + 1) + ": zwei wartend")
    ForEach raus()
      *a = raus() : AuftragSofort(*a)
      Assert(*a\Status = #St_Fertig, "Lauf " + Str(i + 1) + ": " + Probleme(*a))
      *d = *a\Daten
      If *d\Job\Quelle = W + "/eins" : *eins = *a : Else : *zwei = *a : EndIf
    Next
    Assert(*eins <> 0 And *zwei <> 0, "Lauf " + Str(i + 1) + ": beide Ergebnisse da")
    *d = *eins\Daten : Zahl(*d\Vorhanden, MinI(i + 1, 3), "eins Vorhanden nach Lauf " + Str(i + 1))
    If i = 3 : Zahl(*d\Geloescht, 1, "eins löscht beim vierten die älteste") : EndIf
    *d = *zwei\Daten : Zahl(*d\Vorhanden, MinI(i + 1, 3), "zwei Vorhanden nach Lauf " + Str(i + 1))
    If i = 3 : Zahl(*d\Geloescht, 1, "zwei löscht beim vierten die älteste") : EndIf
    *eins = 0 : *zwei = 0
  Next
  SichStaende(W + "/ziel", "GRUPPE7A", s()) : Zahl(ListSize(s()), 3, "genau drei Stände für eins")
  ForEach s() : Assert(StartsWith(s()\Name, "Job - eins "), "eins-Stand gehört zu eins: " + s()\Name) : Next
  SichStaende(W + "/ziel", "GRUPPE7B", s()) : Zahl(ListSize(s()), 3, "genau drei Stände für zwei")
  ForEach s() : Assert(StartsWith(s()\Name, "Job - zwei "), "zwei-Stand gehört zu zwei: " + s()\Name) : Next
  erwartet = "Fremd 2020-01-01 10-00.zip" + "|" + "Job - eins 2026-12-22 09-01.zip" + "|" + "Job - eins 2026-12-22 09-02.zip" + "|" + "Job - eins 2026-12-22 09-03.zip"
  erwartet + "|" + "Job - zwei 2026-12-22 09-01.zip" + "|" + "Job - zwei 2026-12-22 09-02.zip" + "|" + "Job - zwei 2026-12-22 09-03.zip"
  Gleich(Eintraege("ziel"), erwartet, "drei je Ordner und das fremde ZIP bleibt")
EndProcedureUnit

ProcedureUnit Zweiter_Start_derselben_Gruppe_ist_0_solange_einer_wartet()
  Protected j.SicherJob, NewList raus.i(), *a.Auftrag, basis.q = Date(2026, 12, 22, 9, 0, 0)
  CreateDirectory(W + "/ziel") : CreateDirectory(W + "/eins") : CreateDirectory(W + "/zwei")
  Datei("eins/a.txt", "A") : Datei("zwei/b.txt", "B")
  JobNeu(j, "Job", W + "/eins", W + "/ziel", "GRUPPE8")
  AddElement(j\Weitere()) : j\Weitere()\Id = "GRUPPE8B" : j\Weitere()\Quelle = W + "/zwei"
  SichTestZeit = basis
  Zahl(SichGruppeStarten(@j, 1), 2, "erster Start legt zwei an")
  Assert(SichGruppeLaeuft(j\Id), "Gruppe läuft/wartet")
  Zahl(SichGruppeStarten(@j, 1), 0, "zweiter Start während beide warten")
  Zahl(SammleWartend(j\Id, raus()), 2, "zwei wartende")
  FirstElement(raus()) : *a = raus() : AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "erster fertig: " + Probleme(*a))
  Assert(SichGruppeLaeuft(j\Id), "einer wartet noch")
  Zahl(SichGruppeStarten(@j, 1), 0, "zweiter Start während noch einer wartet")
  NextElement(raus()) : *a = raus() : AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "zweiter fertig: " + Probleme(*a))
  Assert(Not SichGruppeLaeuft(j\Id), "Gruppe ist durch")
  SichTestZeit = basis + 60
  Zahl(SichGruppeStarten(@j, 1), 2, "nach dem Ende beginnt ein neuer Lauf")
  Zahl(SammleWartend(j\Id, raus()), 2, "zwei wartende des neuen Laufs")
  ForEach raus() : *a = raus() : AuftragSofort(*a) : Assert(*a\Status = #St_Fertig, "neuer Lauf fertig: " + Probleme(*a)) : Next
EndProcedureUnit

ProcedureUnit SichLaufOffen_wartend_ist_offen_abgebrochen_ohne_Thread_nicht()
  Protected j.SicherJob, NewList raus.i(), *a.Auftrag, *d.SichDaten, basis.q = Date(2026, 12, 22, 9, 0, 0), lauf.i
  CreateDirectory(W + "/ziel") : CreateDirectory(W + "/quelle") : Datei("quelle/a.txt", "A")
  JobNeu(j, "Job", W + "/quelle", W + "/ziel", "GRUPPE9")
  SichTestZeit = basis
  Zahl(SichGruppeStarten(@j, 1), 1, "ein Auftrag angelegt")
  Zahl(SammleWartend(j\Id, raus()), 1, "einer wartet")
  FirstElement(raus()) : *a = raus() : *d = *a\Daten
  lauf = *d\Lauf
  Assert(lauf > 0, "Laufnummer gesetzt")
  Zahl(SichLaufVon(*a), lauf, "SichLaufVon liefert die Laufnummer")
  Assert(SichLaufOffen(lauf), "wartender Auftrag ist offen")
  Assert(Not SichLaufOffen(lauf, *a), "ohne den wartenden selbst ist nichts offen")
  *a\Status = #St_Abgebrochen : *a\Thread = 0
  Assert(Not SichLaufOffen(lauf), "abgebrochen ohne Thread ist nicht offen")
  *a\Gemeldet = #True
EndProcedureUnit

ProcedureUnit SichDatumKurz_gleiches_und_anderes_Jahr()
  Gleich(SichDatumKurz("2026-12-22 16-30", 2026), "22.12. 16:30", "gleiches Jahr")
  Gleich(SichDatumKurz("2025-12-22 16-30", 2026), "22.12.25 16:30", "anderes Jahr")
  Gleich(SichDatumKurz("2026-01-02 03-04", 2026), "02.01. 03:04", "führende Nullen")
EndProcedureUnit

ProcedureUnit SichUebersicht_einzel_mehrere_leer_und_ohne_Ziel()
  Protected j.SicherJob, *a.Auftrag, NewList raus.i(), basis.q = Date(2026, 12, 22, 16, 0, 0), i
  CreateDirectory(W + "/ziel") : CreateDirectory(W + "/ord1") : CreateDirectory(W + "/ord2")
  Datei("ord1/a.txt", "A") : Datei("ord2/b.txt", "B")
  JobNeu(j, "Einer", W + "/ord1", W + "/ziel", "ID1")
  *a = SicherLauf(j, basis) : Assert(*a <> 0 And *a\Status = #St_Fertig, "erste Sicherung: " + Probleme(*a))
  *a = SicherLauf(j, basis + 60) : Assert(*a <> 0 And *a\Status = #St_Fertig, "zweite Sicherung: " + Probleme(*a))
  Gleich(SichUebersicht(@j, 2026), "✓ 22.12. 16:01" + #LF$ + "✓ 22.12. 16:00", "ein Ordner, neueste zuerst")
  JobNeu(j, "Nie", W + "/ord2", W + "/ziel", "IDNIE")
  Gleich(SichUebersicht(@j, 2026), "noch nicht gesichert", "vorhandenes Ziel, noch nie gesichert")
  JobNeu(j, "Mehr", W + "/ord1", W + "/ziel", "ID1")
  AddElement(j\Weitere()) : j\Weitere()\Id = "MID2" : j\Weitere()\Quelle = W + "/ord2"
  SichTestZeit = basis + 120
  Zahl(SichGruppeStarten(@j, 1), 2, "Gruppe angelegt")
  Zahl(SammleWartend(j\Id, raus()), 2, "zwei wartend")
  ForEach raus() : *a = raus() : AuftragSofort(*a) : Assert(*a\Status = #St_Fertig, "Gruppe fertig: " + Probleme(*a)) : Next
  Gleich(SichUebersicht(@j, 2026), "ord1: ✓ 22.12. 16:02 · 22.12. 16:01 · 22.12. 16:00" + #LF$ + "ord2: ✓ 22.12. 16:02", "mehrere Ordner mit Präfix")
  JobNeu(j, "Fehlt", W + "/ord1", W + "/gibtsnicht", "IDFEHLT")
  Gleich(SichUebersicht(@j, 2026), "noch nie gesichert · Ziel ist gerade nicht da", "fehlendes Ziel ohne Zuletzt")
  j\Zuletzt = Date(2026, 12, 22, 16, 30, 0)
  Gleich(SichUebersicht(@j, 2026), "zuletzt 22.12. 16:30 · Ziel ist gerade nicht da", "fehlendes Ziel mit Zuletzt")
EndProcedureUnit

ProcedureUnit Einstellungen_mit_Weiteren_und_alte_Datei_ohne_Weitere()
  Protected e.Einstellungen, f.Einstellungen
  SetEnvironmentVariable("SIMPLINC_PB_CONFIG_DIR", W + "/konf")
  EinstStandard(@e)
  AddElement(e\Sicherungen())
  e\Sicherungen()\Id = "JOBID" : e\Sicherungen()\Name = "Mein Job" : e\Sicherungen()\Quelle = "/q/eins"
  e\Sicherungen()\Ziel = "/z" : e\Sicherungen()\Zuletzt = 1766411400
  AddElement(e\Sicherungen()\Weitere()) : e\Sicherungen()\Weitere()\Id = "ID2" : e\Sicherungen()\Weitere()\Quelle = "/q/zwei"
  AddElement(e\Sicherungen()\Weitere()) : e\Sicherungen()\Weitere()\Id = "ID3" : e\Sicherungen()\Weitere()\Quelle = "/q/drei"
  Assert(EinstSpeichern(@e), "speichern mit Weiteren")
  Assert(EinstLaden(@f), "laden mit Weiteren")
  Zahl(ListSize(f\Sicherungen()), 1, "ein Job geladen")
  FirstElement(f\Sicherungen())
  Gleich(f\Sicherungen()\Id, "JOBID", "Id") : Gleich(f\Sicherungen()\Name, "Mein Job", "Name")
  Gleich(f\Sicherungen()\Quelle, "/q/eins", "Quelle") : Gleich(f\Sicherungen()\Ziel, "/z", "Ziel")
  Zahl(f\Sicherungen()\Zuletzt, 1766411400, "Zuletzt")
  Zahl(ListSize(f\Sicherungen()\Weitere()), 2, "zwei Weitere geladen")
  FirstElement(f\Sicherungen()\Weitere())
  Gleich(f\Sicherungen()\Weitere()\Id, "ID2", "erste weitere Id") : Gleich(f\Sicherungen()\Weitere()\Quelle, "/q/zwei", "erste weitere Quelle")
  NextElement(f\Sicherungen()\Weitere())
  Gleich(f\Sicherungen()\Weitere()\Id, "ID3", "zweite weitere Id") : Gleich(f\Sicherungen()\Weitere()\Quelle, "/q/drei", "zweite weitere Quelle")
  ; Alte Datei: Der Sicherungsjob hat noch kein Feld „Weitere“
  Datei("konf/settings.json", ~"{\"Sicherungen\":[{\"Id\":\"ALT\",\"Name\":\"Alt\",\"Quelle\":\"/alt/q\",\"Ziel\":\"/alt/z\",\"Zuletzt\":1700000000}]}")
  Assert(EinstLaden(@f), "alte Datei laden")
  Zahl(ListSize(f\Sicherungen()), 1, "alter Job geladen")
  FirstElement(f\Sicherungen())
  Gleich(f\Sicherungen()\Id, "ALT", "alte Id") : Gleich(f\Sicherungen()\Quelle, "/alt/q", "alte Quelle")
  Zahl(ListSize(f\Sicherungen()\Weitere()), 0, "alte Datei ohne Weitere lädt mit leerer Liste")
EndProcedureUnit
