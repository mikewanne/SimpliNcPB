; Gründliche Tests für auftraege.pbi (Datenverlust-Schutz). Rauchtest: test_auftraege_rauch.pb
; Nur Wegwerf-Ordner unter GetTemporaryDirectory() mit Präfix simplinc-pb-, nie echte Daten.
; Konfliktfragen beantwortet TestFrage() über AuftragFrageHandler (kein Dialog). Zwei Tests legen eine RAM-Disk an
; (hdiutil/diskutil, ~20 MB, Name SPBTEST<Zahl>) und werfen sie im After wieder aus.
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

#Mi = 1048576

Global T.s, RamDev.s, RamPfad.s, RamFehler.s, BaumFehler.s, ShCode.i

; --- Antworten auf Fragen des Auftrags -------------------------------------------------------------------------------
Global FrageAnzahl.i, FrageKonflikte.i, FragePlatzAnz.i, FrageEndgAnz.i
Global FrageAntwort.i, FrageFuerAlle.i, FragePlatzAntwort.i, FrageEndgAntwort.i
Global FrageLetzte.Frage, FragePlatzText.s, FrageEndgText.s
Global FrageAendern.s                    ; wird bei der ersten Konfliktfrage unter dem Auftrag neu angelegt
Global Dim FrageSkript.i(20)             ; FrageSkript(n) <> 0 überschreibt die Antwort auf die n-te Konfliktfrage

; --- Helfer ----------------------------------------------------------------------------------------------------------
Procedure Datei(pfad.s, inhalt.s)
  Protected f = CreateFile(#PB_Any, pfad)
  If f : WriteString(f, inhalt, #PB_UTF8) : CloseFile(f) : EndIf
EndProcedure

; Ganzer Dateiinhalt als Text; Chr(1)+"FEHLT" wenn nicht lesbar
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

; Datei mit pseudozufälligem, blockweise verschiedenem Inhalt (jeder Block anders, kein Muster, das sich selbst gleicht)
Procedure Gross(pfad.s, groesse.q, startwert.i)
  Protected f = CreateFile(#PB_Any, pfad), *m, i, n.q, rest.q = groesse, block.q, x.q = startwert * 2654435761 + 12345
  If f = 0 : ProcedureReturn : EndIf
  *m = AllocateMemory(#Mi)
  For i = 0 To #Mi - 8 Step 8
    x = x * 6364136223846793005 + 1442695040888963407
    PokeQ(*m + i, x)
  Next
  While rest > 0
    n = #Mi
    If rest < n : n = rest : EndIf
    PokeQ(*m, block)
    WriteData(f, *m, n)
    rest - n : block + 1
  Wend
  FreeMemory(*m) : CloseFile(f)
EndProcedure

Procedure.i DateiGleich(a.s, b.s)
  Protected fa = ReadFile(#PB_Any, a), fb = ReadFile(#PB_Any, b), *ma, *mb, n, ok = #True
  If fa = 0 Or fb = 0
    ok = #False
  ElseIf Lof(fa) <> Lof(fb)
    ok = #False
  Else
    *ma = AllocateMemory(#Mi) : *mb = AllocateMemory(#Mi)
    While Not Eof(fa) And ok
      n = ReadData(fa, *ma, #Mi)
      If ReadData(fb, *mb, #Mi) <> n Or CompareMemory(*ma, *mb, n) = 0 : ok = #False : EndIf
    Wend
    FreeMemory(*ma) : FreeMemory(*mb)
  EndIf
  If fa : CloseFile(fa) : EndIf
  If fb : CloseFile(fb) : EndIf
  ProcedureReturn ok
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

; Baum a gleich Baum b? Typ, Linkziel, Bytes, Namen. BaumFehler nennt die erste Abweichung.
Procedure.i BaumGleich(a.s, b.s)
  Protected sa.SysStat, sb.SysStat, ok = #True
  Protected NewList na.s(), NewList nb.s()
  If Not SysInfo(a, @sa) Or Not SysInfo(b, @sb) : BaumFehler = "fehlt: " + a + " oder " + b : ProcedureReturn #False : EndIf
  If SysTyp(@sa) <> SysTyp(@sb) : BaumFehler = "Typ verschieden: " + b : ProcedureReturn #False : EndIf
  Select SysTyp(@sa)
    Case #SYS_S_IFLNK
      If SysLinkZiel(a) <> SysLinkZiel(b) : BaumFehler = "Linkziel verschieden: " + b : ok = #False : EndIf
    Case #SYS_S_IFREG
      If Not DateiGleich(a, b) : BaumFehler = "Bytes verschieden: " + b : ok = #False : EndIf
    Case #SYS_S_IFDIR
      Eintraege(a, na()) : Eintraege(b, nb())
      If ListSize(na()) <> ListSize(nb()) : BaumFehler = "Anzahl Einträge verschieden: " + b : ProcedureReturn #False : EndIf
      ForEach na()
        If Not BaumGleich(a + "/" + na(), b + "/" + na()) : ok = #False : Break : EndIf
      Next
  EndSelect
  ProcedureReturn ok
EndProcedure

; Sortierte Liste "D name", "F name", "L name" (relativ zur Wurzel), je Zeile ein Eintrag. "" bei leerem/fehlendem Ordner.
Procedure.s BaumListe(wurzel.s, rel.s = "")
  Protected NewList namen.s(), s.s, st.SysStat, vollst.s, r.s
  Eintraege(IIfS(Bool(rel = ""), wurzel, wurzel + "/" + rel), namen())
  SortList(namen(), #PB_Sort_Ascending)
  ForEach namen()
    r = IIfS(Bool(rel = ""), namen(), rel + "/" + namen())
    vollst = wurzel + "/" + r
    If SysInfo(vollst, @st)
      Select SysTyp(@st)
        Case #SYS_S_IFDIR : s + "D " + r + #LF$ + BaumListe(wurzel, r)
        Case #SYS_S_IFLNK : s + "L " + r + #LF$
        Default : s + "F " + r + #LF$
      EndSelect
    EndIf
  Next
  ProcedureReturn s
EndProcedure

; Anzahl Zwischendateien (.simplinc-pb-tmp-*) im ganzen Baum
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
  ShCode = -1
  If p = 0 : ProcedureReturn "nicht startbar" : EndIf
  While ProgramRunning(p) Or AvailableProgramOutput(p)
    If AvailableProgramOutput(p) : s + ReadProgramString(p) + #LF$ : Else : Delay(5) : EndIf
  Wend
  ShCode = ProgramExitCode(p)
  CloseProgram(p)
  ProcedureReturn s
EndProcedure

Procedure.s Crc(pfad.s)
  ProcedureReturn FileFingerprint(pfad, #PB_Cipher_CRC32)
EndProcedure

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

Procedure.s Probleme(*a.Auftrag)
  Protected s.s
  ForEach *a\Probleme() : s + " | " + *a\Probleme() : Next
  ProcedureReturn s
EndProcedure

; Zweites Laufwerk: RAM-Disk ~20 MB (APFS). RamPfad = Einhängepunkt. Rückgabe #True wenn bereit.
Procedure.i RamAnlegen()
  Protected aus.s, p, i, c.s, name.s = "SPBTEST" + Str(Random(99999))
  RamFehler = ""
  aus = Sh("hdiutil attach -nomount ram://40960")
  p = FindString(aus, "/dev/disk")
  If p = 0 : RamFehler = "attach: " + aus : ProcedureReturn #False : EndIf
  i = p
  While i <= Len(aus)
    c = Mid(aus, i, 1)
    If FindString("/abcdefghijklmnopqrstuvwxyz0123456789", c) = 0 : Break : EndIf
    RamDev + c : i + 1
  Wend
  aus = Sh("diskutil erasevolume APFS " + name + " " + RamDev)
  If ShCode <> 0 : RamFehler = "erasevolume: " + aus : ProcedureReturn #False : EndIf
  RamPfad = "/Volumes/" + name
  If FileSize(RamPfad) <> -2 : RamFehler = "nicht eingehängt: " + RamPfad : ProcedureReturn #False : EndIf
  ProcedureReturn #True
EndProcedure

Procedure RamWeg()
  Protected i
  If RamDev = "" : ProcedureReturn : EndIf
  For i = 1 To 6
    Sh("hdiutil detach " + RamDev + " -force")
    If ShCode = 0 : Break : EndIf
    Delay(500)
  Next
  RamDev = "" : RamPfad = ""
EndProcedure

; Wie die Oberfläche: Antwort auf eine Frage des Auftrags, aber aus den Test-Globals
Procedure.i TestFrage(*a.Auftrag, *f.Frage)
  Protected antwort.i = #A_Offen
  FrageAnzahl + 1
  Select *f\Art
    Case #F_Konflikt
      FrageKonflikte + 1
      CopyStructure(*f, @FrageLetzte, Frage)
      antwort = FrageAntwort
      If FrageKonflikte <= 20 And FrageSkript(FrageKonflikte) <> 0 : antwort = FrageSkript(FrageKonflikte) : EndIf
      If FrageAendern <> "" And FrageKonflikte = 1
        DeleteFile(FrageAendern) : Datei(FrageAendern, "ZWISCHENDURCH-GEAENDERT")
      EndIf
      *f\FuerAlle = FrageFuerAlle
    Case #F_Platz
      FragePlatzAnz + 1 : FragePlatzText = *f\Text : antwort = FragePlatzAntwort
    Case #F_Endgueltig
      FrageEndgAnz + 1 : FrageEndgText = *f\Text : antwort = FrageEndgAntwort
  EndSelect
  ProcedureReturn antwort
EndProcedure

Procedure NeuerZiel()
  DeleteDirectory(T + "z", "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  CreateDirectory(T + "z")
EndProcedure

; Beispielbaum: Unterordner, leerer Ordner, versteckte Datei, Umlaute+Leerzeichen, 2,5-MB-Datei, relativer Symlink
Procedure BaumAnlegen(w.s)
  CreateDirectory(w) : CreateDirectory(w + "/leer") : CreateDirectory(w + "/unter")
  CreateDirectory(w + "/unter/tief") : CreateDirectory(w + "/unter/tief/noch tiefer")
  Datei(w + "/a.txt", "Hallo Welt")
  Datei(w + "/Größe über Ärger (1).txt", "Umlaute äöü ß")
  Datei(w + "/.versteckt", "geheim")
  Datei(w + "/unter/tief/c.txt", "c")
  Datei(w + "/unter/tief/noch tiefer/d.txt", "d")
  Gross(w + "/unter/b.bin", 2 * #Mi + 500000, 3)
  SysSymlink("b.bin", w + "/unter/link")
EndProcedure

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Ordner()
  T = GetTemporaryDirectory() + "simplinc-pb-auftraege-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + "/"
  CreateDirectory(T) : CreateDirectory(T + "q") : CreateDirectory(T + "z")
  AuftragJournalDatei = T + "journal.json"
  ClearMap(JournalOffen())
  AuftragSchonend = #False
  AuftragFenster = -1
  AuftragFrageHandler = @TestFrage()
  FrageAnzahl = 0 : FrageKonflikte = 0 : FragePlatzAnz = 0 : FrageEndgAnz = 0
  FrageAntwort = #A_Abbrechen : FrageFuerAlle = #False
  FragePlatzAntwort = #A_Nein : FrageEndgAntwort = #A_Nein
  FragePlatzText = "" : FrageEndgText = "" : FrageAendern = ""
  Protected i
  For i = 0 To 20 : FrageSkript(i) = 0 : Next
  ClearStructure(@FrageLetzte, Frage)
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  ; Gilt für jeden Test: keine Zwischendatei bleibt liegen, das Journal ist leer
  Assert(ZwischenAnzahl(T) = 0, "keine .simplinc-pb-tmp-* im Testordner übrig")
  If RamPfad <> "" : Assert(ZwischenAnzahl(RamPfad) = 0, "keine .simplinc-pb-tmp-* auf der RAM-Disk übrig") : EndIf
  Assert(Bool(MapSize(JournalOffen()) = 0), "Journal im Speicher leer, Einträge: " + Str(MapSize(JournalOffen())))
  Assert(Bool(JournalAnzahl() = 0), "Journal-Datei ohne offene Einträge")
  RamWeg()
  If StartsWith(T, GetTemporaryDirectory() + "simplinc-pb-")
    Sh("chmod -R u+rwx " + T)
    DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

