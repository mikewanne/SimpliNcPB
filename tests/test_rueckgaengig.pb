; Tests für das Zurückholen aus dem Papierkorb in src/kern/auftraege.pbi.
; Nur Wegwerf-Ordner unter GetTemporaryDirectory() mit Präfix simplinc-pb-, nie echte Daten.
; Der Papierkorb ist bis auf einen einzigen Test (Echter_Papierkorb_mit_SysInKorb) der Ordner "korb" im Wegwerf-Ordner.
; Nach JEDEM Test prüft ProcedureUnitAfter: keine .simplinc-pb-tmp-* übrig, Journal leer.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/auftraege.pbi"
PureUnitOptions(ThreadOnly, MainCode)
UseZipPacker()
UseLzmaPacker()
UseTarPacker()
UseCRC32Fingerprint()

Global T.s, KorbOrdner.s, KorbAn.i, KorbOrtVergessen.i
Global FrageEndgAnz.i, FrageEndgAntwort.i, FrageEndgText.s

; --- Helfer ----------------------------------------------------------------------------------------------------------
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

Procedure Eintraege(ordner.s, List namen.s())
  Protected v = ExamineDirectory(#PB_Any, ordner, "*"), n.s
  ClearList(namen())
  If v
    While NextDirectoryEntry(v)
      n = DirectoryEntryName(v)
      If n <> "." And n <> ".." : AddElement(namen()) : namen() = n : EndIf
    Wend
    FinishDirectory(v)
  EndIf
EndProcedure

Procedure.i NameVorhanden(ordner.s, name.s)
  Protected NewList namen.s()
  Eintraege(ordner, namen())
  ForEach namen()
    If namen() = name : ProcedureReturn #True : EndIf
  Next
  ProcedureReturn #False
EndProcedure

Procedure.i ZwischenAnzahl(wurzel.s)
  Protected NewList namen.s(), n = 0, st.SysStat
  Eintraege(wurzel, namen())
  ForEach namen()
    If StartsWith(namen(), #SYS_TMP_PRAEFIX$) : n + 1 : EndIf
    If SysInfo(wurzel + "/" + namen(), @st) And SysTyp(@st) = #SYS_S_IFDIR : n + ZwischenAnzahl(wurzel + "/" + namen()) : EndIf
  Next
  ProcedureReturn n
EndProcedure

Procedure.i JournalAnzahl()
  Protected json = LoadJSON(#PB_Any, AuftragJournalDatei), n = 0, arr
  If json
    arr = GetJSONMember(JSONValue(json), "Dateien")
    If arr : n = JSONArraySize(arr) : EndIf
    FreeJSON(json)
  EndIf
  ProcedureReturn n
EndProcedure

Procedure.s Sh(befehl.s)
  Protected p = RunProgram("/bin/sh", "-c " + Chr(34) + befehl + " 2>&1" + Chr(34), "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide), s.s
  If p = 0 : ProcedureReturn "nicht startbar" : EndIf
  While ProgramRunning(p) Or AvailableProgramOutput(p)
    If AvailableProgramOutput(p) : s + ReadProgramString(p) + #LF$ : Else : Delay(5) : EndIf
  Wend
  CloseProgram(p)
  ProcedureReturn s
EndProcedure

Procedure.s Probleme(*a.Auftrag)
  Protected s.s
  ForEach *a\Probleme() : s + " | " + *a\Probleme() : Next
  ProcedureReturn s
EndProcedure

; --- Papierkorb-Ersatz im Wegwerf-Ordner -----------------------------------------------------------------------------
Procedure.s KorbName(name.s, n.i)                          ; gleicher Name belegt: Nummer vor die Endung
  Protected p = FindString(ReverseString(name), "."), basis.s = name, endung.s = ""
  If p > 0 And p < Len(name)
    basis = Left(name, Len(name) - p) : endung = Right(name, p)
  EndIf
  ProcedureReturn basis + " (" + Str(n) + ")" + endung
EndProcedure

Procedure.i TestKorb(pfad.s)
  Protected name.s = PfadName(pfad), ziel.s, n = 1, st.SysStat
  If Not KorbAn : ProcedureReturn #False : EndIf
  ziel = KorbOrdner + name
  While SysInfo(ziel, @st)
    n + 1
    ziel = KorbOrdner + KorbName(name, n)
  Wend
  If SysUmbenennenOhneUeberschreiben(pfad, ziel) <> 0 : ProcedureReturn #False : EndIf
  If KorbOrtVergessen : AuftragTestOrt = "" : Else : AuftragTestOrt = ziel : EndIf
  ProcedureReturn #True
EndProcedure

Procedure.i TestFrage(*a.Auftrag, *f.Frage)
  Select *f\Art
    Case #F_Endgueltig
      FrageEndgAnz + 1 : FrageEndgText = *f\Text : ProcedureReturn FrageEndgAntwort
  EndSelect
  ProcedureReturn #A_Nein
EndProcedure

; --- Auftrags-Helfer -------------------------------------------------------------------------------------------------
Procedure.i Neu1(art.i, ziel.s, q1.s)
  NewList q.s()
  AddElement(q()) : q() = q1
  ProcedureReturn AuftragNeu(art, ziel, q())
EndProcedure

Procedure.i Neu2(art.i, ziel.s, q1.s, q2.s)
  NewList q.s()
  AddElement(q()) : q() = q1
  AddElement(q()) : q() = q2
  ProcedureReturn AuftragNeu(art, ziel, q())
EndProcedure

Procedure.i Neu3(art.i, ziel.s, q1.s, q2.s, q3.s)
  NewList q.s()
  AddElement(q()) : q() = q1
  AddElement(q()) : q() = q2
  AddElement(q()) : q() = q3
  ProcedureReturn AuftragNeu(art, ziel, q())
EndProcedure

Procedure.i AusKorbAuftrag(*a.Auftrag)                    ; wie die Oberfläche: Stücke mit CopyList übergeben
  Protected NewList q.s(), ziel.s, *u.Auftrag
  ForEach *a\Korb()
    AddElement(q()) : q() = *a\Korb()\Von
  Next
  If FirstElement(q()) : ziel = PfadEltern(q()) : EndIf
  *u = AuftragNeu(#Art_AusKorb, ziel, q())
  CopyList(*a\Korb(), *u\Korb())
  ProcedureReturn *u
EndProcedure

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Ordner()
  T = GetTemporaryDirectory() + "simplinc-pb-rueckgaengig-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + "/"
  CreateDirectory(T) : CreateDirectory(T + "q") : CreateDirectory(T + "z")
  CreateDirectory(T + "korb") : KorbOrdner = T + "korb/"
  AuftragJournalDatei = T + "journal.json"
  ClearMap(JournalOffen())
  AuftragSchonend = #False
  AuftragFenster = -1
  AuftragTestKorb = @TestKorb() : AuftragTestOrt = ""
  KorbAn = #True : KorbOrtVergessen = #False
  AuftragFrageHandler = @TestFrage()
  FrageEndgAnz = 0 : FrageEndgAntwort = #A_Nein : FrageEndgText = ""
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  Assert(ZwischenAnzahl(T) = 0, "keine .simplinc-pb-tmp-* im Testordner übrig")
  Assert(Bool(MapSize(JournalOffen()) = 0), "Journal im Speicher leer, Einträge: " + Str(MapSize(JournalOffen())))
  Assert(Bool(JournalAnzahl() = 0), "Journal-Datei ohne offene Einträge")
  AuftragTestKorb = 0 : AuftragFrageHandler = 0 : AuftragTestOrt = ""
  If StartsWith(T, GetTemporaryDirectory() + "simplinc-pb-")
    Sh("chmod -R u+rwx " + PfadArg(T))
    Sh("rm -rf " + PfadArg(T))
    DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

; === Tests ===========================================================================================================
ProcedureUnit Papierkorb_fuellt_Korb_und_Kennung()
  Protected *a.Auftrag, vor.SysStat, st.SysStat
  Datei(T + "q/a.txt", "Hallo Korb")
  Assert(SysInfo(T + "q/a.txt", @vor), "Quelle da")
  *a = Neu1(#Art_Papierkorb, "", T + "q/a.txt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Status fertig" + Probleme(*a))
  Assert(*a\DateienFertig = 1 And ListSize(*a\Probleme()) = 0, "ein Eintrag erledigt, keine Probleme")
  Assert(Bool(Not SysInfo(T + "q/a.txt", @st)), "Quelle ist weg")
  Assert(ListSize(*a\Korb()) = 1, "ein Korb-Stück gemerkt: " + Str(ListSize(*a\Korb())))
  FirstElement(*a\Korb())
  Assert(*a\Korb()\Von = T + "q/a.txt", "Von ist der alte Platz: " + *a\Korb()\Von)
  Assert(*a\Korb()\Ort = KorbOrdner + "a.txt", "Ort im Test-Korb: " + *a\Korb()\Ort)
  Assert(*a\Korb()\Ort = AuftragTestOrt, "Ort = AuftragTestOrt")
  Assert(Bool(SysInfo(*a\Korb()\Ort, @st)), "Eintrag liegt im Korb")
  Assert(*a\Korb()\Kennung = KorbKennung(@st), "Kennung ist KorbKennung des Eintrags")
  Assert(StartsWith(*a\Korb()\Kennung, Str(st\Dev) + ":" + Str(st\Ino) + ":" + Str(SysTyp(@st))), "Kennung nennt Gerät, Inode, Typ: " + *a\Korb()\Kennung)
  Assert(Bool(st\Ino = vor\Ino And st\Dev = vor\Dev), "im Korb liegt dasselbe Inode")
EndProcedureUnit

ProcedureUnit KorbKennung_und_AuftragKorbMerken()
  Protected *a.Auftrag, s1.SysStat, s2.SysStat, vor.SysStat
  Protected NewList q.s()
  CreateDirectory(T + "q/ordner")
  Datei(T + "q/merken.txt", "1234")
  SetFileDate(T + "q/merken.txt", #PB_Date_Modified, Date(2023, 1, 2, 3, 4, 5))
  Assert(SysInfo(T + "q/merken.txt", @vor), "Datei da")
  ; KorbKennung: bei Dateien zählen Größe und Änderungszeit mit, bei Ordnern nicht
  CopyStructure(@vor, @s2, SysStat) : s2\Groesse + 1
  Assert(KorbKennung(@vor) <> KorbKennung(@s2), "Datei-Kennung ändert sich mit der Größe")
  CopyStructure(@vor, @s2, SysStat) : s2\MSek + 1
  Assert(KorbKennung(@vor) <> KorbKennung(@s2), "Datei-Kennung ändert sich mit der Änderungszeit")
  CopyStructure(@vor, @s2, SysStat) : s2\Ino + 1
  Assert(KorbKennung(@vor) <> KorbKennung(@s2), "Kennung ändert sich mit dem Inode")
  Assert(SysInfo(T + "q/ordner", @s1), "Ordner da")
  CopyStructure(@s1, @s2, SysStat) : s2\Groesse + 100 : s2\MSek + 100
  Assert(KorbKennung(@s1) = KorbKennung(@s2), "Ordner-Kennung ohne Größe und Zeit")
  s2\BSek + 1
  Assert(KorbKennung(@s1) <> KorbKennung(@s2), "anderer Ordner mit derselben Nummer: die Erstellungszeit verrät ihn")
  ; AuftragKorbMerken nimmt nur einen passenden Eintrag auf
  *a = AuftragNeu(#Art_AusKorb, "", q())
  AuftragKorbMerken(*a, T + "q/merken.txt", "", @vor)
  Assert(ListSize(*a\Korb()) = 0, "ohne Ort nichts gemerkt")
  AuftragKorbMerken(*a, T + "q/merken.txt", T + "q/gibtsnicht", @vor)
  Assert(ListSize(*a\Korb()) = 0, "fehlender Ort wird nicht gemerkt")
  AuftragKorbMerken(*a, T + "q/merken.txt", T + "q/ordner", @vor)
  Assert(ListSize(*a\Korb()) = 0, "anderer Typ wird nicht gemerkt")
  Datei(T + "q/groesser.txt", "12345")
  SetFileDate(T + "q/groesser.txt", #PB_Date_Modified, vor\MSek)
  SysInfo(T + "q/groesser.txt", @s1)
  AuftragKorbMerken(*a, T + "q/merken.txt", T + "q/groesser.txt", @vor)
  Assert(ListSize(*a\Korb()) = 0, "andere Größe wird nicht gemerkt")
  Datei(T + "q/spaeter.txt", "1234")
  SetFileDate(T + "q/spaeter.txt", #PB_Date_Modified, vor\MSek + 100)
  SysInfo(T + "q/spaeter.txt", @s1)
  AuftragKorbMerken(*a, T + "q/merken.txt", T + "q/spaeter.txt", @vor)
  Assert(ListSize(*a\Korb()) = 0, "andere Änderungszeit wird nicht gemerkt")
  AuftragKorbMerken(*a, T + "q/von.txt", T + "q/merken.txt", @vor)
  Assert(ListSize(*a\Korb()) = 1, "passender Eintrag wird gemerkt")
  FirstElement(*a\Korb())
  Assert(*a\Korb()\Ort = T + "q/merken.txt" And *a\Korb()\Von = T + "q/von.txt", "Ort und Von gesetzt")
  Assert(*a\Korb()\Kennung = KorbKennung(@vor), "gemerkte Kennung stimmt")
EndProcedureUnit

ProcedureUnit Datei_und_Ordner_mit_Inhalt_unveraendert_zurueck()
  Protected *a.Auftrag, *u.Auftrag, sd.SysStat, so.SysStat, si.SysStat, st.SysStat
  Protected NewList q.s()
  Datei(T + "q/datei.txt", "Inhalt der Datei äöü")
  SetFileDate(T + "q/datei.txt", #PB_Date_Modified, Date(2021, 3, 4, 5, 6, 7))
  CreateDirectory(T + "q/ordner") : CreateDirectory(T + "q/ordner/unter")
  Datei(T + "q/ordner/a.txt", "eins") : Datei(T + "q/ordner/unter/b.txt", "zwei")
  SetFileDate(T + "q/ordner/a.txt", #PB_Date_Modified, Date(2022, 2, 2, 2, 2, 2))
  SetFileDate(T + "q/ordner/unter/b.txt", #PB_Date_Modified, Date(2020, 1, 2, 3, 4, 5))
  SetFileDate(T + "q/ordner", #PB_Date_Modified, Date(2019, 9, 9, 9, 9, 9))
  Assert(SysInfo(T + "q/datei.txt", @sd) And SysInfo(T + "q/ordner", @so) And SysInfo(T + "q/ordner/unter/b.txt", @si), "alles da")
  *a = Neu2(#Art_Papierkorb, "", T + "q/datei.txt", T + "q/ordner")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig And ListSize(*a\Korb()) = 2, "beides im Korb" + Probleme(*a))
  Assert(Bool(Not SysInfo(T + "q/datei.txt", @st) And Not SysInfo(T + "q/ordner", @st)), "beides aus q weg")
  *u = AusKorbAuftrag(*a)
  AuftragSofort(*u)
  Assert(*u\Status = #St_Fertig, "Rückholen fertig" + Probleme(*u))
  Assert(*u\DateienGesamt = 2 And *u\DateienFertig = 2 And ListSize(*u\Probleme()) = 0, "zwei zurückgeholt")
  Assert(Inhalt(T + "q/datei.txt") = "Inhalt der Datei äöü", "Datei-Inhalt gleich: " + Inhalt(T + "q/datei.txt"))
  Assert(Inhalt(T + "q/ordner/a.txt") = "eins" And Inhalt(T + "q/ordner/unter/b.txt") = "zwei", "Ordner-Inhalt gleich")
  Assert(Bool(SysInfo(T + "q/datei.txt", @st) And st\MSek = sd\MSek), "Änderungszeit der Datei gleich")
  Assert(Bool(SysInfo(T + "q/ordner", @st) And st\MSek = so\MSek), "Änderungszeit des Ordners gleich")
  Assert(Bool(SysInfo(T + "q/ordner/unter/b.txt", @st) And st\MSek = si\MSek), "Änderungszeit der inneren Datei gleich")
  ForEach *a\Korb() : Assert(Bool(Not SysInfo(*a\Korb()\Ort, @st)), "Korb-Ort leer: " + *a\Korb()\Ort) : Next
EndProcedureUnit

ProcedureUnit Datei_mit_Korbnamen_bekommt_alten_Namen()
  Protected *a1.Auftrag, *a2.Auftrag, *u.Auftrag, ort1.s, ort2.s
  CreateDirectory(T + "q/a") : CreateDirectory(T + "q/b")
  Datei(T + "q/a/bericht.txt", "ALT")
  Datei(T + "q/b/bericht.txt", "NEU")
  *a1 = Neu1(#Art_Papierkorb, "", T + "q/a/bericht.txt") : AuftragSofort(*a1)
  Assert(*a1\Status = #St_Fertig, "erster im Korb" + Probleme(*a1))
  FirstElement(*a1\Korb()) : ort1 = *a1\Korb()\Ort
  Assert(ort1 = KorbOrdner + "bericht.txt", "erster behält den Namen: " + ort1)
  *a2 = Neu1(#Art_Papierkorb, "", T + "q/b/bericht.txt") : AuftragSofort(*a2)
  Assert(*a2\Status = #St_Fertig, "zweiter im Korb" + Probleme(*a2))
  FirstElement(*a2\Korb()) : ort2 = *a2\Korb()\Ort
  Assert(ort2 <> ort1 And StartsWith(PfadName(ort2), "bericht ("), "zweiter bekam eine Nummer: " + ort2)
  *u = AusKorbAuftrag(*a2)
  AuftragSofort(*u)
  Assert(*u\Status = #St_Fertig And ListSize(*u\Probleme()) = 0, "zurückgeholt" + Probleme(*u))
  Assert(Inhalt(T + "q/b/bericht.txt") = "NEU", "liegt wieder unter altem Namen")
  Assert(FileSize(ort2) = -1, "der Korbname ist leer")
  Assert(Inhalt(ort1) = "ALT", "der andere Korb-Eintrag bleibt")
  Assert(FileSize(T + "q/a/bericht.txt") = -1, "der erste bleibt gelöscht")
EndProcedureUnit

ProcedureUnit Alter_Platz_belegt_nichts_ueberschrieben()
  Protected *a.Auftrag, *u.Auftrag, ort.s
  Datei(T + "q/streit.txt", "ALT")
  *a = Neu1(#Art_Papierkorb, "", T + "q/streit.txt") : AuftragSofort(*a)
  FirstElement(*a\Korb()) : ort = *a\Korb()\Ort
  Datei(T + "q/streit.txt", "NEU")                      ; am alten Platz liegt inzwischen etwas anderes
  *u = AusKorbAuftrag(*a)
  AuftragSofort(*u)
  Assert(*u\Status = #St_Fehler, "Status Fehler, ist " + Str(*u\Status))
  Assert(ListSize(*u\Probleme()) = 1, "genau eine Meldung" + Probleme(*u))
  Assert(*u\DateienFertig = 0 And *u\DateienGesamt = 1, "nichts zurückgeholt")
  Assert(Inhalt(T + "q/streit.txt") = "NEU", "alte Platz-Inhalt nicht überschrieben")
  Assert(Inhalt(ort) = "ALT", "Korb-Eintrag bleibt unangetastet")
EndProcedureUnit

ProcedureUnit Korb_eintrag_geloescht_oder_ersetzt()
  Protected *a.Auftrag, *u.Auftrag, ort1.s, ort2.s, i, st.SysStat, ersatz.SysStat
  Datei(T + "q/w1.txt", "eins") : Datei(T + "q/w2.txt", "zwei")
  *a = Neu2(#Art_Papierkorb, "", T + "q/w1.txt", T + "q/w2.txt") : AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig And ListSize(*a\Korb()) = 2, "beide im Korb" + Probleme(*a))
  ForEach *a\Korb()
    If PfadName(*a\Korb()\Von) = "w1.txt" : ort1 = *a\Korb()\Ort : Else : ort2 = *a\Korb()\Ort : EndIf
  Next
  DeleteFile(ort1)                                        ; Eintrag im Korb gelöscht
  DeleteFile(ort2) : Datei(ort2, "ersatz-neu")             ; durch einen anderen gleichen Namens ersetzt
  SetFileDate(ort2, #PB_Date_Modified, Date(2018, 1, 1, 1, 1, 1))
  Assert(SysInfo(ort2, @ersatz), "Ersatz da")
  *u = AusKorbAuftrag(*a)
  AuftragSofort(*u)
  Assert(*u\Status = #St_Fehler, "Status Fehler, ist " + Str(*u\Status))
  Assert(ListSize(*u\Probleme()) = 2, "zwei Meldungen" + Probleme(*u))
  Assert(*u\DateienFertig = 0, "nichts zurückgeholt")
  Assert(FileSize(T + "q/w1.txt") = -1 And FileSize(T + "q/w2.txt") = -1, "alte Plätze bleiben leer")
  Assert(Inhalt(ort2) = "ersatz-neu", "Ersatz im Korb bleibt unangetastet")
  Assert(Bool(SysInfo(ort2, @st) And st\Ino = ersatz\Ino And st\Groesse = ersatz\Groesse And st\MSek = ersatz\MSek), "Ersatz unverändert")
EndProcedureUnit

ProcedureUnit Ordner_am_alten_Platz_fehlt_bleibt_im_Korb()
  Protected *a.Auftrag, *u.Auftrag, ort.s
  CreateDirectory(T + "q/eltern") : CreateDirectory(T + "q/eltern/kind")
  Datei(T + "q/eltern/kind/in.txt", "bleibt")
  *a = Neu1(#Art_Papierkorb, "", T + "q/eltern/kind") : AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig And ListSize(*a\Korb()) = 1, "Ordner im Korb" + Probleme(*a))
  FirstElement(*a\Korb()) : ort = *a\Korb()\Ort
  DeleteDirectory(T + "q/eltern", "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  *u = AusKorbAuftrag(*a)
  AuftragSofort(*u)
  Assert(*u\Status = #St_Fehler, "Status Fehler, ist " + Str(*u\Status))
  Assert(ListSize(*u\Probleme()) = 1 And Contains(Probleme(*u), "Den Ordner gibt es nicht mehr"), "Meldung nennt fehlenden Ordner" + Probleme(*u))
  Assert(Inhalt(ort + "/in.txt") = "bleibt", "bleibt im Korb mit Inhalt")
  Assert(FileSize(T + "q/eltern") = -1, "am alten Platz nichts angelegt")
  Assert(*u\DateienFertig = 0, "nichts zurückgeholt")
EndProcedureUnit

ProcedureUnit Datei_und_dann_Ordner_zurueck()
  Protected *a.Auftrag, *u.Auftrag, ortDatei.s, ortOrdner.s
  CreateDirectory(T + "q/baum")
  Datei(T + "q/baum/drin.txt", "INHALT")
  *a = Neu2(#Art_Papierkorb, "", T + "q/baum/drin.txt", T + "q/baum")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig And ListSize(*a\Korb()) = 2, "beides im Korb" + Probleme(*a))
  FirstElement(*a\Korb())
  ortDatei = *a\Korb()\Ort
  NextElement(*a\Korb()) : ortOrdner = *a\Korb()\Ort
  Assert(FileSize(T + "q/baum/drin.txt") = -1 And FileSize(T + "q/baum") = -1, "Datei und Ordner weg")
  *u = AusKorbAuftrag(*a)
  AuftragSofort(*u)
  Assert(*u\Status = #St_Fertig And ListSize(*u\Probleme()) = 0, "beides zurück" + Probleme(*u))
  Assert(*u\DateienFertig = 2 And *u\DateienGesamt = 2, "zwei Einträge erledigt")
  Assert(Inhalt(T + "q/baum/drin.txt") = "INHALT", "Datei liegt wieder im Ordner")
  Assert(FileSize(T + "q/baum") = -2, "Ordner wieder da")
  Assert(FileSize(ortDatei) = -1 And FileSize(ortOrdner) = -1, "Korb ist leer")
EndProcedureUnit

ProcedureUnit Sondernamen_bleiben_erhalten()
  Protected *a.Auftrag, *u.Auftrag, i
  Protected Dim namen.s(3)
  namen(0) = "tab" + Chr(9) + "und.txt"
  namen(1) = "zeile" + Chr(10) + "neu.txt"
  namen(2) = "Mu" + Chr($308) + "ll.txt"                  ; Umlaut in zerlegter Form (NFD)
  namen(3) = ".versteckt"
  For i = 0 To 3 : Datei(T + "q/" + namen(i), "Inhalt " + Str(i)) : Next
  Protected NewList q.s()
  For i = 0 To 3 : AddElement(q()) : q() = T + "q/" + namen(i) : Next
  *a = AuftragNeu(#Art_Papierkorb, "", q())
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig And ListSize(*a\Korb()) = 4, "vier Sondernamen im Korb" + Probleme(*a))
  *u = AusKorbAuftrag(*a)
  AuftragSofort(*u)
  Assert(*u\Status = #St_Fertig And ListSize(*u\Probleme()) = 0, "alle vier zurück" + Probleme(*u))
  Assert(*u\DateienFertig = 4 And *u\DateienGesamt = 4, "vier erledigt")
  For i = 0 To 3
    Assert(NameVorhanden(T + "q", namen(i)), "Name exakt erhalten: " + namen(i))
    Assert(Inhalt(T + "q/" + namen(i)) = "Inhalt " + Str(i), "Inhalt erhalten: " + namen(i))
  Next
EndProcedureUnit

ProcedureUnit Symlink_kommt_als_Link_zurueck()
  Protected *a.Auftrag, *u.Auftrag, zielVor.SysStat, zielNach.SysStat, linkSt.SysStat, ort.s
  Datei(T + "q/ziel.txt", "ZIEL")
  SetFileDate(T + "q/ziel.txt", #PB_Date_Modified, Date(2020, 6, 7, 8, 9, 10))
  Assert(SysInfo(T + "q/ziel.txt", @zielVor), "Ziel da")
  Assert(SysSymlink("ziel.txt", T + "q/link") = 0, "Link angelegt")
  *a = Neu1(#Art_Papierkorb, "", T + "q/link") : AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig And ListSize(*a\Korb()) = 1, "Link im Korb" + Probleme(*a))
  FirstElement(*a\Korb()) : ort = *a\Korb()\Ort
  Assert(Inhalt(T + "q/ziel.txt") = "ZIEL", "Ziel bleibt beim Löschen unangetastet")
  *u = AusKorbAuftrag(*a)
  AuftragSofort(*u)
  Assert(*u\Status = #St_Fertig And ListSize(*u\Probleme()) = 0, "Link zurück" + Probleme(*u))
  Assert(SysInfo(T + "q/link", @linkSt), "Link wieder da")
  Assert(SysTyp(@linkSt) = #SYS_S_IFLNK, "wieder ein symbolischer Link, nicht die Zieldatei")
  Assert(SysLinkZiel(T + "q/link") = "ziel.txt", "Linkziel gleich: " + SysLinkZiel(T + "q/link"))
  Assert(FileSize(ort) = -1, "Korb-Ort leer")
  Assert(SysInfo(T + "q/ziel.txt", @zielNach), "Ziel ist noch da")
  Assert(Bool(zielNach\Ino = zielVor\Ino And zielNach\Groesse = zielVor\Groesse And zielNach\MSek = zielVor\MSek), "Ziel wurde nicht angefasst")
  Assert(Inhalt(T + "q/ziel.txt") = "ZIEL", "Zielinhalt gleich")
EndProcedureUnit

ProcedureUnit Korb_ohne_Ort_geloescht_ohne_KorbEintrag()
  Protected *a.Auftrag, st.SysStat
  Datei(T + "q/ohneort.txt", "WEG")
  KorbOrtVergessen = #True
  *a = Neu1(#Art_Papierkorb, "", T + "q/ohneort.txt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig And ListSize(*a\Probleme()) = 0, "ohne Problem fertig" + Probleme(*a))
  Assert(*a\DateienFertig = 1, "als gelöscht gezählt")
  Assert(Bool(Not SysInfo(T + "q/ohneort.txt", @st)), "Datei ist aus q weg")
  Assert(ListSize(*a\Korb()) = 0, "Korb-Liste bleibt leer, Einträge: " + Str(ListSize(*a\Korb())))
  Assert(AuftragTestOrt = "", "Korb meldete keinen Ort")
  Assert(Bool(SysInfo(KorbOrdner + "ohneort.txt", @st)), "im Test-Korb liegt sie")
EndProcedureUnit

ProcedureUnit Korb_scheitert_endgueltig_bestaetigt()
  Protected *a.Auftrag, st.SysStat
  Datei(T + "q/weg.txt", "WEG")
  KorbAn = #False : FrageEndgAntwort = #A_Ja
  *a = Neu1(#Art_Papierkorb, "", T + "q/weg.txt")
  AuftragSofort(*a)
  Assert(FrageEndgAnz = 1, "Rückfrage endgültig löschen gestellt")
  Assert(Contains(FrageEndgText, "weg.txt") And Contains(FrageEndgText, "Endgültig löschen?"), "Frage nennt die Datei: " + FrageEndgText)
  Assert(Bool(Not SysInfo(T + "q/weg.txt", @st)), "Datei endgültig gelöscht")
  Assert(ListSize(*a\Korb()) = 0, "kein Korb-Eintrag: " + Str(ListSize(*a\Korb())))
  Assert(*a\DateienFertig = 1 And ListSize(*a\Probleme()) = 0 And *a\Status = #St_Fertig, "als gelöscht fertig" + Probleme(*a))
  Assert(Bool(Not SysInfo(KorbOrdner + "weg.txt", @st)), "nichts in den Test-Korb gelegt")
EndProcedureUnit

ProcedureUnit Teilerfolg_bei_drei_Eintraegen()
  Protected *a.Auftrag, *u.Auftrag, ort3.s
  Datei(T + "q/t1.txt", "EINS") : Datei(T + "q/t2.txt", "ZWEI") : Datei(T + "q/t3.txt", "DREI")
  *a = Neu3(#Art_Papierkorb, "", T + "q/t1.txt", T + "q/t2.txt", T + "q/t3.txt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig And ListSize(*a\Korb()) = 3, "drei im Korb" + Probleme(*a))
  ForEach *a\Korb()
    If PfadName(*a\Korb()\Von) = "t3.txt" : ort3 = *a\Korb()\Ort : EndIf
  Next
  DeleteFile(ort3)                                        ; der dritte ist inzwischen aus dem Korb verschwunden
  *u = AusKorbAuftrag(*a)
  AuftragSofort(*u)
  Assert(*u\Status = #St_Fehler, "Status Fehler bei Teilerfolg, ist " + Str(*u\Status))
  Assert(*u\DateienGesamt = 3 And *u\DateienFertig = 2, "zwei von drei zurückgeholt")
  Assert(ListSize(*u\Probleme()) = 1, "genau eine Meldung" + Probleme(*u))
  Assert(Inhalt(T + "q/t1.txt") = "EINS" And Inhalt(T + "q/t2.txt") = "ZWEI", "die zwei anderen sind zurück")
  Assert(FileSize(T + "q/t3.txt") = -1, "der fehlende dritte wurde nicht zurückgeholt")
EndProcedureUnit

ProcedureUnit Abbrechen_bewegt_nichts()
  Protected *a.Auftrag, *u.Auftrag, ort.s
  Datei(T + "q/stopp.txt", "STOPP")
  *a = Neu1(#Art_Papierkorb, "", T + "q/stopp.txt") : AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig And ListSize(*a\Korb()) = 1, "im Korb" + Probleme(*a))
  FirstElement(*a\Korb()) : ort = *a\Korb()\Ort
  *u = AusKorbAuftrag(*a)
  *u\Abbrechen = #True
  AuftragSofort(*u)
  Assert(*u\Status = #St_Abgebrochen, "Status abgebrochen, ist " + Str(*u\Status))
  Assert(*u\DateienFertig = 0 And *u\DateienGesamt = 1 And ListSize(*u\Probleme()) = 0, "nichts bewegt, keine Meldung" + Probleme(*u))
  Assert(FileSize(T + "q/stopp.txt") = -1, "nichts am alten Platz")
  Assert(Inhalt(ort) = "STOPP", "Eintrag liegt unverändert im Korb")
EndProcedureUnit

ProcedureUnit Echter_Papierkorb_mit_SysInKorb()
  Protected ort.String, pfad.s, inhalt.s = "wegwerf echter korb", st.SysStat, name.s, e, ordner.s, zettel.s
  name = "simplinc-pb-rueckgaengig-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + ".txt"
  pfad = T + name
  Datei(pfad, inhalt)
  Assert(SysInKorb(pfad, @ort), "SysInKorb ging")
  Assert(ort\s <> "", "Ort im echten Papierkorb gemeldet: " + ort\s)
  Assert(Bool(Not SysInfo(pfad, @st)), "Datei ist aus dem Ordner weg")
  Assert(Bool(SysInfo(ort\s, @st)), "Datei liegt im echten Papierkorb")
  e = SysAusKorb(ort\s, pfad)
  Assert(e = 0, "SysAusKorb ging, Fehler " + Str(e))
  Assert(Inhalt(pfad) = inhalt, "Inhalt unverändert zurück: " + Inhalt(pfad))
  Assert(Bool(Not SysInfo(ort\s, @st)), "am Korb-Ort liegt nichts mehr: " + ort\s)
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    ordner = RTrim(GetPathPart(ort\s), "/")
    zettel = PfadEltern(ordner) + "/info/" + PfadName(ort\s) + ".trashinfo"
    Assert(Bool(Not SysInfo(zettel, @st)), "kein .trashinfo-Zettel übrig: " + zettel)
  CompilerEndIf
EndProcedureUnit

; Gleicher Name zweimal: Der Papierkorb benennt den zweiten um (Linux: Name.2.tar.gz). Beide müssen wiedergefunden werden.
ProcedureUnit Echter_Papierkorb_gleicher_Name_zweimal()
  Protected o1.String, o2.String, o3.String, st.SysStat
  Protected name.s = "simplinc-pb-doppelt-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + ".tar.gz"
  Datei(T + "q/" + name, "eins") : Datei(T + "z/" + name, "zwei") : Datei(T + name, "drei")
  Assert(Bool(SysInKorb(T + "q/" + name, @o1) And SysInKorb(T + "z/" + name, @o2) And SysInKorb(T + name, @o3)), "alle drei im Papierkorb")
  Assert(Bool(o1\s <> "" And o2\s <> "" And o3\s <> "" And o1\s <> o2\s And o2\s <> o3\s), "drei Orte: " + PfadName(o1\s) + " | " + PfadName(o2\s) + " | " + PfadName(o3\s))
  Assert(Bool(SysAusKorb(o3\s, T + name) = 0 And SysAusKorb(o2\s, T + "z/" + name) = 0 And SysAusKorb(o1\s, T + "q/" + name) = 0), "alle drei zurück")
  Assert(Bool(Inhalt(T + "q/" + name) = "eins" And Inhalt(T + "z/" + name) = "zwei" And Inhalt(T + name) = "drei"), "jede an ihrem Platz")
  Assert(Bool(Not SysInfo(o1\s, @st) And Not SysInfo(o2\s, @st) And Not SysInfo(o3\s, @st)), "nichts bleibt im Papierkorb")
EndProcedureUnit
