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
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux                ; 20 MB tmpfs; einhängen darf nur root (sudo ohne Passwort nötig)
    RamPfad = GetTemporaryDirectory() + name
    aus = Sh("mkdir " + RamPfad + " && sudo -n mount -t tmpfs -o size=20m,mode=0777 simplinc-test " + RamPfad)
    If ShCode <> 0 : RamFehler = "tmpfs: " + aus : ProcedureReturn #False : EndIf
    RamDev = RamPfad
    ProcedureReturn #True
  CompilerEndIf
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

Procedure.s PapierkorbOrdner()
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    ProcedureReturn GetHomeDirectory() + ".local/share/Trash/files/"
  CompilerElse
    ProcedureReturn GetHomeDirectory() + ".Trash/"
  CompilerEndIf
EndProcedure

Procedure RamWeg()
  Protected i
  If RamDev = "" : ProcedureReturn : EndIf
  For i = 1 To 6
    CompilerIf #PB_Compiler_OS = #PB_OS_Linux
      Sh("sudo -n umount " + RamPfad + " && rmdir " + RamPfad)
    CompilerElse
      Sh("hdiutil detach " + RamDev + " -force")
    CompilerEndIf
    If ShCode = 0 : Break : EndIf
    Delay(500)
  Next
  RamDev = "" : RamPfad = ""
EndProcedure

; Wie die Oberfläche: Antwort auf eine Frage des Auftrags, aber aus den Test-Globals
Global FrageFuerAlleAb.i = 1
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
      *f\FuerAlle = Bool(FrageFuerAlle And FrageKonflikte >= FrageFuerAlleAb)
    Case #F_Platz
      FragePlatzAnz + 1 : FragePlatzText = *f\Text : antwort = FragePlatzAntwort
    Case #F_Endgueltig
      FrageEndgAnz + 1 : FrageEndgText = *f\Text : antwort = FrageEndgAntwort
      If FrageAendern <> "" : DeleteFile(FrageAendern) : Datei(FrageAendern, "ZWISCHENDURCH-GEAENDERT") : EndIf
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
  FrageFuerAlleAb = 1
  T = GetTemporaryDirectory() + "simplinc-pb-auftraege-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + "/"
  CreateDirectory(T) : CreateDirectory(T + "q") : CreateDirectory(T + "z")
  AuftragJournalDatei = T + "journal.json"
  AuftragOhneKlon = Bool(GetEnvironmentVariable("SPB_TEST_KLON") = "")      ; hier geht es um den Weg Block für Block; Sofort-Kopie: test_klon.pb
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
    Sh("rm -rf " + T)                         ; rm kommt auch mit sehr langen Pfaden zurecht
    DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

; === Kopieren ============================================================================================================
ProcedureUnit Datei_kopieren_byte_gleich()
  Protected *a.Auftrag, q.SysStat, z.SysStat, gr.q = 3 * #Mi + 12345, crc.s
  Gross(T + "q/gross.bin", gr, 1)
  SetFileDate(T + "q/gross.bin", #PB_Date_Modified, Date(2020, 1, 2, 3, 4, 5))
  Sh("chmod 750 " + T + "q/gross.bin")
  crc = Crc(T + "q/gross.bin")
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/gross.bin")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Status fertig, ist " + Str(*a\Status) + Probleme(*a))
  Assert(ListSize(*a\Probleme()) = 0, "keine Probleme" + Probleme(*a))
  Assert(DateiGleich(T + "q/gross.bin", T + "z/gross.bin"), "Ziel byte-gleich")
  Assert(Bool(Crc(T + "q/gross.bin") = crc), "Quelle unverändert")
  Assert(*a\DateienGesamt = 1 And *a\DateienFertig = 1 And *a\BytesGesamt = gr And *a\BytesFertig = gr, "Zähler")
  Assert(FrageAnzahl = 0, "ohne Konflikt keine Frage")
  Assert(SysInfo(T + "q/gross.bin", @q) And SysInfo(T + "z/gross.bin", @z), "beide da")
  Assert(Bool((z\Mode & $FFF) = (q\Mode & $FFF)) And Bool((q\Mode & $FFF) = $1E8), "Rechte übernommen (750)")
  Assert(Bool(z\MSek = q\MSek), "Änderungszeit übernommen")
  Assert(BaumListe(T + "z") = "F gross.bin" + #LF$, "im Ziel nur die Datei")
EndProcedureUnit

ProcedureUnit Randgroessen_byte_gleich()
  Protected *a.Auftrag, i, n, name.s
  NewList q.s()
  Protected Dim g.q(5)
  g(0) = 0 : g(1) = 1 : g(2) = #Mi - 1 : g(3) = #Mi : g(4) = #Mi + 1 : g(5) = 2 * #Mi
  For i = 0 To 5
    Gross(T + "q/r" + Str(i) + ".bin", g(i), 10 + i)
    AddElement(q()) : q() = T + "q/r" + Str(i) + ".bin"
  Next
  *a = AuftragNeu(#Art_Kopieren, T + "z", q())
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Status fertig" + Probleme(*a))
  For i = 0 To 5
    name = "r" + Str(i) + ".bin"
    Assert(Bool(FileSize(T + "z/" + name) = g(i)), name + ": Größe " + Str(FileSize(T + "z/" + name)) + " statt " + Str(g(i)))
    Assert(DateiGleich(T + "q/" + name, T + "z/" + name), name + " byte-gleich")
  Next
EndProcedureUnit

ProcedureUnit Ordnerbaum_kopieren()
  Protected *a.Auftrag
  BaumAnlegen(T + "q/baum")
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/baum")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Status fertig" + Probleme(*a))
  Assert(BaumGleich(T + "q/baum", T + "z/baum"), "Baum gleich: " + BaumFehler)
  Assert(*a\DateienGesamt = 7 And *a\DateienFertig = 7, "7 Dateien (inkl. Link), Zähler " + Str(*a\DateienFertig) + "/" + Str(*a\DateienGesamt))
  Assert(Bool(*a\BytesFertig = *a\BytesGesamt) And Bool(*a\BytesGesamt > 2 * #Mi), "Bytezähler")
  Assert(Bool(FileSize(T + "z/baum/leer") = -2), "leerer Ordner da")
  Assert(Bool(FileSize(T + "z/baum/.versteckt") = 6), "versteckte Datei da")
  Assert(Bool(FileSize(T + "z/baum/Größe über Ärger (1).txt") > 0), "Umlaute im Namen")
  Assert(Bool(FileSize(T + "q/baum/unter/b.bin") = 2 * #Mi + 500000), "Quelle bleibt")
EndProcedureUnit

ProcedureUnit Leerer_Ordner_kopieren()
  Protected *a.Auftrag, st.SysStat
  CreateDirectory(T + "q/leer")
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/leer")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Status fertig" + Probleme(*a))
  Assert(SysInfo(T + "z/leer", @st) And SysTyp(@st) = #SYS_S_IFDIR, "leerer Ordner angelegt")
  Protected NewList n.s()
  Eintraege(T + "z/leer", n())
  Assert(ListSize(n()) = 0, "und leer")
  Assert(Bool(FileSize(T + "q/leer") = -2), "Quelle bleibt")
EndProcedureUnit

ProcedureUnit Symlink_bleibt_Link()
  Protected *a.Auftrag, st.SysStat
  CreateDirectory(T + "q/zielordner") : Datei(T + "q/zielordner/in.txt", "drin")
  Datei(T + "q/ziel.txt", "Ziel")
  SysSymlink("ziel.txt", T + "q/rel")
  SysSymlink(T + "q/zielordner", T + "q/dirlink")
  SysSymlink("gibt-es-nicht", T + "q/kaputt")
  *a = Neu3(#Art_Kopieren, T + "z", T + "q/rel", T + "q/dirlink", T + "q/kaputt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Status fertig" + Probleme(*a))
  Assert(SysInfo(T + "z/rel", @st) And SysTyp(@st) = #SYS_S_IFLNK, "rel ist ein Link")
  Assert(Bool(SysLinkZiel(T + "z/rel") = "ziel.txt"), "rel zeigt auf ziel.txt")
  Assert(SysInfo(T + "z/dirlink", @st) And SysTyp(@st) = #SYS_S_IFLNK, "Link auf Ordner bleibt Link (nicht aufgelöst)")
  Assert(Bool(SysLinkZiel(T + "z/dirlink") = T + "q/zielordner"), "dirlink zeigt auf denselben Ordner")
  Assert(SysInfo(T + "z/kaputt", @st) And SysTyp(@st) = #SYS_S_IFLNK, "hängender Link bleibt Link")
  Assert(Bool(SysLinkZiel(T + "z/kaputt") = "gibt-es-nicht"), "kaputt zeigt ins Leere")
  Assert(BaumListe(T + "z") = "L dirlink" + #LF$ + "L kaputt" + #LF$ + "L rel" + #LF$, "nur Links, kein Inhalt des Ordners: " + BaumListe(T + "z"))
  Assert(SysInfo(T + "q/rel", @st) And SysTyp(@st) = #SYS_S_IFLNK, "Quelle bleibt Link")
EndProcedureUnit

; === Konflikte ===========================================================================================================
ProcedureUnit Konflikt_Ersetzen()
  Protected *a.Auftrag
  Datei(T + "q/a.txt", "NEU-QUELLE-LANGER") : Datei(T + "z/a.txt", "alt")
  FrageAntwort = #A_Ersetzen
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/a.txt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Status fertig" + Probleme(*a))
  Assert(Bool(Inhalt(T + "z/a.txt") = "NEU-QUELLE-LANGER"), "Ziel ersetzt: " + Inhalt(T + "z/a.txt"))
  Assert(Bool(Inhalt(T + "q/a.txt") = "NEU-QUELLE-LANGER"), "Quelle bleibt")
  Assert(FrageKonflikte = 1, "genau eine Frage")
  Assert(Bool(FrageLetzte\Quelle = PfadNormal(T + "q/a.txt")) And Bool(FrageLetzte\Ziel = PfadNormal(T + "z/a.txt")), "Frage nennt Quelle und Ziel")
  Assert(FrageLetzte\QGroesse = 17 And FrageLetzte\ZGroesse = 3, "Frage zeigt Bytes " + Str(FrageLetzte\QGroesse) + "/" + Str(FrageLetzte\ZGroesse))
  Assert(FrageLetzte\ErsetzenErlaubt And Not FrageLetzte\QOrdner And Not FrageLetzte\ZOrdner, "Datei gegen Datei: Ersetzen erlaubt")
  Assert(BaumListe(T + "z") = "F a.txt" + #LF$, "keine Nebenprodukte")
EndProcedureUnit

ProcedureUnit Konflikt_Ueberspringen_beim_Kopieren()
  Protected *a.Auftrag
  Datei(T + "q/a.txt", "QUELLE") : Datei(T + "z/a.txt", "ZIEL-ORIGINAL")
  FrageAntwort = #A_Ueberspringen
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/a.txt")
  AuftragSofort(*a)
  Assert(Bool(Inhalt(T + "z/a.txt") = "ZIEL-ORIGINAL"), "Ziel unverändert")
  Assert(Bool(Inhalt(T + "q/a.txt") = "QUELLE"), "Quelle bleibt")
  Assert(*a\Uebersprungen = 1 And FrageKonflikte = 1, "als übersprungen gezählt")
  Assert(Bool(*a\Status <> #St_Abgebrochen), "Überspringen ist kein Abbruch")
  Assert(BaumListe(T + "z") = "F a.txt" + #LF$, "keine Nebenprodukte")
EndProcedureUnit

ProcedureUnit Konflikt_Ueberspringen_beim_Verschieben_behaelt_Quelle()
  Protected *a.Auftrag
  Datei(T + "q/a.txt", "QUELLE-A") : Datei(T + "q/b.txt", "QUELLE-B") : Datei(T + "z/a.txt", "ZIEL-A")
  FrageAntwort = #A_Ueberspringen
  *a = Neu2(#Art_Verschieben, T + "z", T + "q/a.txt", T + "q/b.txt")
  AuftragSofort(*a)
  Assert(Bool(Inhalt(T + "z/a.txt") = "ZIEL-A"), "Ziel a unverändert")
  Assert(Bool(Inhalt(T + "q/a.txt") = "QUELLE-A"), "übersprungene Quelle bleibt erhalten")
  Assert(Bool(Inhalt(T + "z/b.txt") = "QUELLE-B") And Bool(FileSize(T + "q/b.txt") = -1), "b ohne Konflikt verschoben")
  Assert(*a\Uebersprungen = 1 And FrageKonflikte = 1, "eine Frage, eine übersprungen")
EndProcedureUnit

ProcedureUnit Verschieben_Zusammenfuehren_behaelt_Uebersprungenes()
  Protected *a.Auftrag
  CreateDirectory(T + "q/baum") : CreateDirectory(T + "z/baum")
  Datei(T + "q/baum/a.txt", "QUELLE-A") : Datei(T + "q/baum/b.txt", "QUELLE-B") : Datei(T + "z/baum/a.txt", "ZIEL-A")
  FrageAntwort = #A_Ueberspringen
  FrageSkript(1) = #A_Ersetzen                 ; Ordner „baum“ existiert: wie Original fragen → Zusammenführen
  *a = Neu1(#Art_Verschieben, T + "z", T + "q/baum")
  AuftragSofort(*a)
  Assert(Bool(Inhalt(T + "z/baum/a.txt") = "ZIEL-A"), "Ziel a unverändert")
  Assert(Bool(Inhalt(T + "q/baum/a.txt") = "QUELLE-A"), "übersprungene Datei bleibt in der Quelle")
  Assert(Bool(Inhalt(T + "z/baum/b.txt") = "QUELLE-B") And Bool(FileSize(T + "q/baum/b.txt") = -1), "b zusammengeführt")
  Assert(Bool(FileSize(T + "q/baum") = -2), "Quellordner bleibt, weil nicht leer (nichts verloren)")
  Assert(BaumListe(T + "z") = "D baum" + #LF$ + "F baum/a.txt" + #LF$ + "F baum/b.txt" + #LF$, "Ziel: " + BaumListe(T + "z"))
EndProcedureUnit

ProcedureUnit Konflikt_Beide_behalten()
  Protected *a.Auftrag
  Datei(T + "q/a.txt", "QUELLE-1") : Datei(T + "z/a.txt", "ZIEL-ORIGINAL")
  Datei(T + "q/README", "QUELLE-R") : Datei(T + "z/README", "ZIEL-R")
  FrageAntwort = #A_Beide
  *a = Neu2(#Art_Kopieren, T + "z", T + "q/a.txt", T + "q/README")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Status fertig" + Probleme(*a))
  Assert(Bool(Inhalt(T + "z/a.txt") = "ZIEL-ORIGINAL") And Bool(Inhalt(T + "z/README") = "ZIEL-R"), "Originale unverändert")
  Assert(Bool(Inhalt(T + "z/a (2).txt") = "QUELLE-1"), "a (2).txt mit Quellinhalt")
  Assert(Bool(Inhalt(T + "z/README (2)") = "QUELLE-R"), "ohne Endung: README (2)")
  ; zweites Mal: nächster freier Name
  Datei(T + "q/a.txt", "QUELLE-2")
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/a.txt")
  AuftragSofort(*a)
  Assert(Bool(Inhalt(T + "z/a (3).txt") = "QUELLE-2") And Bool(Inhalt(T + "z/a (2).txt") = "QUELLE-1"), "a (3).txt, a (2).txt nicht überschrieben")
  ; Verschieben (gleiches Laufwerk): Quelle weg, unter freiem Namen im Ziel
  *a = Neu1(#Art_Verschieben, T + "z", T + "q/a.txt")
  AuftragSofort(*a)
  Assert(Bool(Inhalt(T + "z/a (4).txt") = "QUELLE-2") And Bool(FileSize(T + "q/a.txt") = -1), "Verschieben + Beide: a (4).txt, Quelle weg")
  Assert(Bool(Inhalt(T + "z/a.txt") = "ZIEL-ORIGINAL"), "Original weiter unverändert")
EndProcedureUnit

ProcedureUnit Konflikt_Abbrechen()
  Protected *a.Auftrag
  Datei(T + "q/a.txt", "QUELLE-A") : Datei(T + "q/b.txt", "QUELLE-B") : Datei(T + "z/a.txt", "ZIEL-A")
  FrageAntwort = #A_Abbrechen
  *a = Neu2(#Art_Kopieren, T + "z", T + "q/a.txt", T + "q/b.txt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Abgebrochen, "Status abgebrochen, ist " + Str(*a\Status))
  Assert(Bool(Inhalt(T + "z/a.txt") = "ZIEL-A"), "Ziel unverändert")
  Assert(Bool(FileSize(T + "z/b.txt") = -1), "danach wird nichts mehr kopiert")
  Assert(Bool(Inhalt(T + "q/a.txt") = "QUELLE-A") And Bool(Inhalt(T + "q/b.txt") = "QUELLE-B"), "Quellen intakt")
  Assert(FrageKonflikte = 1, "nur eine Frage")
  ; Abbrechen beim Verschieben: nichts geht verloren
  *a = Neu2(#Art_Verschieben, T + "z", T + "q/a.txt", T + "q/b.txt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Abgebrochen, "Verschieben: abgebrochen")
  Assert(Bool(Inhalt(T + "q/a.txt") = "QUELLE-A") And Bool(Inhalt(T + "q/b.txt") = "QUELLE-B") And Bool(FileSize(T + "z/b.txt") = -1), "Verschieben: alles noch an Ort und Stelle")
EndProcedureUnit

ProcedureUnit Konflikt_FuerAlle_Regel()
  Protected *a.Auftrag, i, n.s
  ; --- Überspringen für alle
  CreateDirectory(T + "q/baum") : CreateDirectory(T + "z/baum")
  For i = 1 To 3
    n = Chr(96 + i) + ".txt"
    Datei(T + "q/baum/" + n, "QUELLE-" + n) : Datei(T + "z/baum/" + n, "ZIEL-ALT")
  Next
  FrageAntwort = #A_Ueberspringen : FrageFuerAlle = #True : FrageFuerAlleAb = 2
  FrageSkript(1) = #A_Ersetzen                 ; Ordnerfrage: Zusammenführen (ohne „für alle“)
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/baum")
  AuftragSofort(*a)
  Assert(FrageKonflikte = 2, "Ordnerfrage + eine Dateifrage (Für alle), waren " + Str(FrageKonflikte))
  Assert(*a\Uebersprungen = 3, "drei übersprungen: " + Str(*a\Uebersprungen))
  For i = 1 To 3 : Assert(Bool(Inhalt(T + "z/baum/" + Chr(96 + i) + ".txt") = "ZIEL-ALT"), "Ziel " + Str(i) + " unverändert") : Next
  ; --- Ersetzen für alle
  FrageKonflikte = 0
  FrageAntwort = #A_Ersetzen
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/baum")
  AuftragSofort(*a)
  Assert(FrageKonflikte = 2, "Ordnerfrage + eine Dateifrage (Für alle), waren " + Str(FrageKonflikte))
  For i = 1 To 3 : Assert(Bool(Inhalt(T + "z/baum/" + Chr(96 + i) + ".txt") = "QUELLE-" + Chr(96 + i) + ".txt"), "Ziel " + Str(i) + " ersetzt") : Next
  ; --- Beide für alle
  NeuerZiel() : CreateDirectory(T + "z/baum")
  For i = 1 To 3 : Datei(T + "z/baum/" + Chr(96 + i) + ".txt", "ZIEL-ALT") : Next
  FrageKonflikte = 0
  FrageAntwort = #A_Beide
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/baum")
  AuftragSofort(*a)
  Assert(FrageKonflikte = 2, "Ordnerfrage + eine Dateifrage (Beide, Für alle), waren " + Str(FrageKonflikte))
  Assert(BaumListe(T + "z") = "D baum" + #LF$ + "F baum/a (2).txt" + #LF$ + "F baum/a.txt" + #LF$ + "F baum/b (2).txt" + #LF$ + "F baum/b.txt" + #LF$ + "F baum/c (2).txt" + #LF$ + "F baum/c.txt" + #LF$, "sechs Dateien: " + BaumListe(T + "z"))
  Assert(Bool(Inhalt(T + "z/baum/b.txt") = "ZIEL-ALT") And Bool(Inhalt(T + "z/baum/b (2).txt") = "QUELLE-b.txt"), "Originale heil, Kopien daneben")
EndProcedureUnit

ProcedureUnit Regel_Ersetzen_gilt_nicht_fuer_Ordner_gegen_Datei()
  Protected *a.Auftrag
  CreateDirectory(T + "q/baum") : CreateDirectory(T + "q/baum/x") : CreateDirectory(T + "z/baum")
  Datei(T + "q/baum/x/in.txt", "drin") : Datei(T + "z/baum/x", "ICH-BIN-EINE-DATEI")
  Datei(T + "q/baum/a.txt", "NEU") : Datei(T + "z/baum/a.txt", "alt")
  FrageAntwort = #A_Ueberspringen
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/baum")
  *a\Regel = #A_Ersetzen                    ; wie nach „Ersetzen, für alle“
  AuftragSofort(*a)
  Assert(Bool(Inhalt(T + "z/baum/a.txt") = "NEU"), "Datei-Konflikt gemäß Regel ersetzt")
  Assert(FrageKonflikte = 1 And Not FrageLetzte\ErsetzenErlaubt And FrageLetzte\QOrdner, "Ordner gegen Datei wird trotz Regel gefragt, Ersetzen nicht erlaubt")
  Assert(Bool(Inhalt(T + "z/baum/x") = "ICH-BIN-EINE-DATEI"), "Datei x nicht durch den Ordner ersetzt")
EndProcedureUnit

ProcedureUnit Ordner_gegen_Datei_Ersetzen_nicht_erlaubt()
  Protected *a.Auftrag, art
  For art = #Art_Kopieren To #Art_Verschieben
    NeuerZiel() : DeleteDirectory(T + "q", "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : CreateDirectory(T + "q")
    FrageKonflikte = 0
    ; a) Quelle Ordner, Ziel gleichnamige Datei
    CreateDirectory(T + "q/x") : Datei(T + "q/x/in.txt", "drin") : Datei(T + "z/x", "ICH-BIN-EINE-DATEI")
    FrageAntwort = #A_Ersetzen
    *a = Neu1(art, T + "z", T + "q/x")
    AuftragSofort(*a)
    Assert(FrageKonflikte = 1 And Not FrageLetzte\ErsetzenErlaubt And FrageLetzte\QOrdner And Not FrageLetzte\ZOrdner, "Art " + Str(art) + ": Ersetzen nicht erlaubt gemeldet")
    Assert(Bool(Inhalt(T + "z/x") = "ICH-BIN-EINE-DATEI"), "Art " + Str(art) + ": Zieldatei bleibt, Ordner ersetzt sie nicht")
    Assert(Bool(Inhalt(T + "q/x/in.txt") = "drin"), "Art " + Str(art) + ": Quellordner intakt")
    Assert(Bool(ListSize(*a\Probleme()) > 0 Or *a\Status = #St_Fehler), "Art " + Str(art) + ": verweigertes Ersetzen wird gemeldet (Problem/Fehler), Status " + Str(*a\Status))
    ; b) Beide behalten geht: Ordner wird "x (2)"
    FrageAntwort = #A_Beide
    *a = Neu1(art, T + "z", T + "q/x")
    AuftragSofort(*a)
    Assert(Bool(Inhalt(T + "z/x (2)/in.txt") = "drin") And Bool(Inhalt(T + "z/x") = "ICH-BIN-EINE-DATEI"), "Art " + Str(art) + ": Beide → x (2)")
    ; c) Quelle Datei, Ziel gleichnamiger Ordner mit Inhalt
    Datei(T + "q/y", "NEUE-DATEI") : CreateDirectory(T + "z/y") : Datei(T + "z/y/wichtig.txt", "wichtig")
    FrageAntwort = #A_Ersetzen : FrageKonflikte = 0
    *a = Neu1(art, T + "z", T + "q/y")
    AuftragSofort(*a)
    Assert(FrageKonflikte >= 1 And Not FrageLetzte\ErsetzenErlaubt And FrageLetzte\ZOrdner, "Art " + Str(art) + ": Datei gegen Ordner: Ersetzen nicht erlaubt")
    Assert(Bool(Inhalt(T + "z/y/wichtig.txt") = "wichtig"), "Art " + Str(art) + ": Zielordner samt Inhalt intakt")
    Assert(Bool(Inhalt(T + "q/y") = "NEUE-DATEI"), "Art " + Str(art) + ": Quelldatei intakt")
    Assert(Bool(ListSize(*a\Probleme()) > 0 Or *a\Status = #St_Fehler), "Art " + Str(art) + ": verweigertes Ersetzen wird gemeldet, Status " + Str(*a\Status))
  Next
EndProcedureUnit

ProcedureUnit Ziel_hat_sich_seit_der_Frage_geaendert_fragt_erneut()
  Protected *a.Auftrag
  Datei(T + "q/a.txt", "QUELLE") : Datei(T + "z/a.txt", "alt")
  FrageAendern = T + "z/a.txt"             ; im Handler: Ziel wird während der ersten Frage durch etwas Neues ersetzt
  FrageAntwort = #A_Ersetzen
  FrageSkript(2) = #A_Ueberspringen        ; zweite Frage: überspringen
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/a.txt")
  AuftragSofort(*a)
  Assert(FrageKonflikte = 2, "Konflikt wird erneut gefragt, Fragen: " + Str(FrageKonflikte))
  Assert(Bool(Inhalt(T + "z/a.txt") = "ZWISCHENDURCH-GEAENDERT"), "das neue Ziel wurde NICHT still überschrieben: " + Inhalt(T + "z/a.txt"))
  Assert(FrageLetzte\ZGroesse = Len("ZWISCHENDURCH-GEAENDERT"), "zweite Frage zeigt das neue Ziel")
  Assert(BaumListe(T + "z") = "F a.txt" + #LF$, "keine Nebenprodukte")
EndProcedureUnit

; Dieselbe Regel an den übrigen Stellen: Verschieben im selben Laufwerk, Auspacken, Ziel taucht während des Kopierens auf, endgültiges Löschen
ProcedureUnit Verschieben_und_Auspacken_fragen_bei_neuer_Fassung_erneut()
  Protected *a.Auftrag, art, NewList q.s()
  For art = 0 To 1
    FrageAnzahl = 0 : FrageKonflikte = 0
    Datei(T + "q/a.txt", "QUELLE") : Datei(T + "z/a.txt", "alt")
    If art : Sh("cd " + T + "q && rm -f p.zip && zip -q p.zip a.txt") : *a = Neu1(#Art_Auspacken, T + "z", T + "q/p.zip") : Else : *a = Neu1(#Art_Verschieben, T + "z", T + "q/a.txt") : EndIf
    FrageAendern = T + "z/a.txt" : FrageAntwort = #A_Ersetzen : FrageSkript(2) = #A_Ueberspringen
    AuftragSofort(*a)
    Assert(Bool(FrageKonflikte = 2), Str(art) + ": erneut gefragt, Fragen: " + Str(FrageKonflikte) + Probleme(*a))
    Assert(Bool(Inhalt(T + "z/a.txt") = "ZWISCHENDURCH-GEAENDERT"), Str(art) + ": neue Fassung bleibt: " + Inhalt(T + "z/a.txt"))
    Assert(Bool(Inhalt(T + "q/a.txt") = "QUELLE"), Str(art) + ": Quelle bleibt")
  Next
EndProcedureUnit

Procedure ZielTauchtAuf(*x) : Delay(60) : Datei(T + "z/gross.bin", "fremd") : EndProcedure
ProcedureUnit Ziel_taucht_waehrend_des_Kopierens_auf_und_aendert_sich_in_der_Frage()
  Protected *a.Auftrag, th
  Gross(T + "q/gross.bin", 120 * #Mi, 5) : AuftragSchonend = #True
  FrageAendern = T + "z/gross.bin" : FrageAntwort = #A_Ersetzen : FrageSkript(2) = #A_Ueberspringen
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/gross.bin") : th = CreateThread(@ZielTauchtAuf(), 0)
  AuftragSofort(*a) : WaitThread(th) : AuftragSchonend = #False
  Assert(Bool(FrageKonflikte = 2), "erneut gefragt, Fragen: " + Str(FrageKonflikte) + Probleme(*a))
  Assert(Bool(Inhalt(T + "z/gross.bin") = "ZWISCHENDURCH-GEAENDERT"), "neue Fassung bleibt")
  Assert(Bool(BaumListe(T + "z") = "F gross.bin" + #LF$), "keine Zwischendatei: " + BaumListe(T + "z"))
EndProcedureUnit

Procedure.i KeinKorb(pfad.s) : ProcedureReturn #False : EndProcedure
ProcedureUnit Endgueltig_loeschen_gilt_nur_fuer_die_gezeigte_Fassung()
  Protected *a.Auftrag
  Datei(T + "z/a.txt", "alt") : Datei(T + "z/b.txt", "alt") : FrageAendern = T + "z/a.txt" : FrageEndgAntwort = #A_Ja
  AuftragTestKorb = @KeinKorb() : *a = Neu2(#Art_Papierkorb, "", T + "z/a.txt", T + "z/b.txt") : AuftragSofort(*a) : AuftragTestKorb = 0
  Assert(Bool(Inhalt(T + "z/a.txt") = "ZWISCHENDURCH-GEAENDERT"), "neue Fassung bleibt") : Assert(Bool(FileSize(T + "z/b.txt") = -1 And ListSize(*a\Probleme()) = 1), "die andere ist gelöscht, eine Meldung")
EndProcedureUnit

; === Abweisungen =========================================================================================================
ProcedureUnit Ziel_in_Quelle_abgewiesen()
  Protected *a.Auftrag, vorher.s, art
  BaumAnlegen(T + "q/baum")
  vorher = BaumListe(T + "q")
  For art = #Art_Kopieren To #Art_Verschieben
    ; Ziel liegt in der Quelle (existiert)
    *a = Neu1(art, T + "q/baum/unter", T + "q/baum")
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fehler And ListSize(*a\Probleme()) = 1, "Art " + Str(art) + ": Ziel in Quelle gemeldet, Status " + Str(*a\Status))
    ; Ziel = Quelle selbst
    *a = Neu1(art, T + "q/baum", T + "q/baum")
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fehler, "Art " + Str(art) + ": Ziel = Quelle gemeldet")
    ; Ziel im Quellbaum, aber noch nicht vorhanden
    *a = Neu1(art, T + "q/baum/gibts/noch/nicht", T + "q/baum")
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fehler, "Art " + Str(art) + ": künftiges Ziel im Quellbaum gemeldet")
    ; Ziel über ".." zurück in die Quelle
    *a = Neu1(art, T + "z/../q/baum/unter", T + "q/baum")
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fehler, "Art " + Str(art) + ": Ziel über '..' (Pfadtext zeigt nicht in die Quelle) gemeldet")
  Next
  Assert(Bool(BaumListe(T + "q") = vorher), "Quellbaum nach allen Versuchen unverändert")
  Assert(BaumListe(T + "z") = "", "im Ziel z nichts angelegt")
EndProcedureUnit

ProcedureUnit Ziel_ueber_Symlink_in_die_Quelle_abgewiesen()
  Protected *a.Auftrag, vorher.s, art
  BaumAnlegen(T + "q/baum")
  SysSymlink(T + "q/baum/unter", T + "lnk")        ; Umweg über einen Link auf einen Unterordner der Quelle
  vorher = BaumListe(T + "q")
  For art = #Art_Kopieren To #Art_Verschieben
    *a = Neu1(art, T + "lnk", T + "q/baum")
    AuftragSofort(*a)
    Assert(Bool(BaumListe(T + "q") = vorher), "Art " + Str(art) + ": Quellbaum unverändert (kein baum/unter/baum/unter/… angelegt)")
    Assert(*a\Status = #St_Fehler And Contains(Probleme(*a), "Ziel liegt in der Quelle"), "Art " + Str(art) + ": als Ziel-in-Quelle gemeldet, nicht als Folgefehler: " + Left(Probleme(*a), 120))
    Sh("rm -rf " + T + "q/baum/unter/baum")        ; Aufräumen, falls doch angelegt
  Next
EndProcedureUnit

ProcedureUnit Quelle_ist_Zielordner_abgewiesen()
  Protected *a.Auftrag, vorher.s, art
  Datei(T + "q/a.txt", "A")
  vorher = BaumListe(T + "q")
  FrageAntwort = #A_Beide                    ; würde sonst "a (2).txt" erzeugen
  For art = #Art_Kopieren To #Art_Verschieben
    *a = Neu1(art, T + "q", T + "q/a.txt")
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fehler And ListSize(*a\Probleme()) = 1, "Art " + Str(art) + ": derselbe Ordner gemeldet" + Probleme(*a))
    *a = Neu1(art, T + "q/", T + "q/a.txt")  ; mit Schrägstrich am Ende
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fehler, "Art " + Str(art) + ": auch mit abschließendem /")
  Next
  Assert(Bool(BaumListe(T + "q") = vorher) And Bool(Inhalt(T + "q/a.txt") = "A"), "nichts angelegt, Quelle intakt: " + BaumListe(T + "q"))
  Assert(FrageAnzahl = 0, "keine Frage")
EndProcedureUnit

ProcedureUnit Quelle_verschwunden_wird_gemeldet()
  Protected *a.Auftrag
  Datei(T + "q/da.txt", "da")
  *a = Neu2(#Art_Kopieren, T + "z", T + "q/weg.txt", T + "q/da.txt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fehler And ListSize(*a\Probleme()) = 1, "Problem gemeldet: " + Probleme(*a))
  Assert(Bool(Inhalt(T + "z/da.txt") = "da"), "die übrige Quelle wird trotzdem kopiert")
  Assert(Bool(FileSize(T + "z/weg.txt") = -1), "nichts erfunden")
EndProcedureUnit

; === Verschieben =========================================================================================================
ProcedureUnit Verschieben_gleiches_Laufwerk_per_rename()
  Protected *a.Auftrag, ino.q, st.SysStat, st2.SysStat, geraet.l
  BaumAnlegen(T + "q/baum")
  Datei(T + "q/datei.txt", "Inhalt der Einzeldatei")
  Assert(Bool(Sh("cp -Rp " + T + "q/baum " + T + "ref") = "") And Bool(ShCode = 0), "Referenzkopie per cp")
  SysInfo(T + "q/baum", @st) : ino = st\Ino : geraet = st\Dev
  SysInfo(T + "z", @st2)
  Assert(Bool(st2\Dev = geraet), "Voraussetzung: gleiches Laufwerk")
  SysInfo(T + "q/datei.txt", @st) : Protected ino2.q = st\Ino
  *a = Neu2(#Art_Verschieben, T + "z", T + "q/baum", T + "q/datei.txt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Status fertig" + Probleme(*a))
  Assert(Bool(FileSize(T + "q/baum") = -1) And Bool(FileSize(T + "q/datei.txt") = -1), "Quellen weg")
  Assert(BaumGleich(T + "ref", T + "z/baum"), "Baum im Ziel gleich dem Original: " + BaumFehler)
  Assert(Bool(Inhalt(T + "z/datei.txt") = "Inhalt der Einzeldatei"), "Datei verschoben")
  SysInfo(T + "z/baum", @st)
  Assert(Bool(st\Ino = ino), "derselbe Inode: es war ein rename, keine Kopie")
  SysInfo(T + "z/datei.txt", @st)
  Assert(Bool(st\Ino = ino2), "Datei: derselbe Inode")
  Assert(*a\DateienFertig = 8 And Bool(*a\BytesFertig = *a\BytesGesamt), "Zähler " + Str(*a\DateienFertig) + " von " + Str(*a\DateienGesamt))
  Assert(FrageAnzahl = 0, "keine Frage")
EndProcedureUnit

ProcedureUnit Verschieben_ueber_Laufwerksgrenze()
  Protected *a.Auftrag, st.SysStat, st2.SysStat
  Assert(RamAnlegen(), "RAM-Disk anlegen: " + RamFehler)
  If RamPfad = "" : ProcedureReturn : EndIf
  CreateDirectory(RamPfad + "/z")
  BaumAnlegen(T + "q/baum")
  Sh("cp -Rp " + T + "q/baum " + T + "ref")
  SysInfo(T + "q", @st) : SysInfo(RamPfad + "/z", @st2)
  Assert(Bool(st\Dev <> st2\Dev), "Voraussetzung: anderes Laufwerk")
  *a = Neu1(#Art_Verschieben, RamPfad + "/z", T + "q/baum")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Status fertig" + Probleme(*a))
  Assert(BaumGleich(T + "ref", RamPfad + "/z/baum"), "Baum auf der RAM-Disk byte-gleich: " + BaumFehler)
  Assert(BaumGleich(T + "ref", T + "q/baum"), "anderes Laufwerk: wie Original nur kopiert, Quelle bleibt: " + BaumFehler)
  Assert(*a\KopiertStattVerschoben, "Meldung „kopiert statt verschoben“ vorgemerkt")
  Assert(*a\DateienFertig = 7 And Bool(*a\BytesFertig = *a\BytesGesamt), "Zähler")
  Assert(ZwischenAnzahl(RamPfad) = 0, "keine Zwischendatei im Ziel")
EndProcedureUnit

ProcedureUnit Verschieben_ueber_Laufwerksgrenze_mit_Konflikten()
  Protected *a.Auftrag, crcDup.s
  Assert(RamAnlegen(), "RAM-Disk anlegen: " + RamFehler)
  If RamPfad = "" : ProcedureReturn : EndIf
  CreateDirectory(RamPfad + "/z")
  Datei(T + "q/erste.txt", "ERSTE") : Datei(T + "q/dup.txt", "QUELLE-DUP") : Datei(T + "q/dritte.txt", "DRITTE")
  Datei(RamPfad + "/z/dup.txt", "ZIEL-DUP")
  ; a) Überspringen: Quelle der übersprungenen Datei bleibt, die anderen werden verschoben
  FrageAntwort = #A_Ueberspringen
  *a = Neu3(#Art_Verschieben, RamPfad + "/z", T + "q/erste.txt", T + "q/dup.txt", T + "q/dritte.txt")
  AuftragSofort(*a)
  Assert(Bool(Inhalt(RamPfad + "/z/dup.txt") = "ZIEL-DUP") And Bool(Inhalt(T + "q/dup.txt") = "QUELLE-DUP"), "Überspringen: Ziel unverändert, Quelle bleibt")
  Assert(Bool(Inhalt(RamPfad + "/z/erste.txt") = "ERSTE") And Bool(Inhalt(T + "q/erste.txt") = "ERSTE"), "erste kopiert, Quelle bleibt (anderes Laufwerk)")
  Assert(Bool(Inhalt(RamPfad + "/z/dritte.txt") = "DRITTE") And Bool(Inhalt(T + "q/dritte.txt") = "DRITTE"), "dritte kopiert, Quelle bleibt")
  ; b) Ersetzen: Ziel bekommt den Quellinhalt, Quelle erst dann weg
  FrageAntwort = #A_Ersetzen
  *a = Neu1(#Art_Verschieben, RamPfad + "/z", T + "q/dup.txt")
  AuftragSofort(*a)
  Assert(Bool(Inhalt(RamPfad + "/z/dup.txt") = "QUELLE-DUP") And Bool(Inhalt(T + "q/dup.txt") = "QUELLE-DUP"), "Ersetzen: Ziel neu, Quelle bleibt (anderes Laufwerk)")
  ; c) Abbrechen mitten in der Liste: Verschobenes bleibt verschoben, der Rest unberührt
  Datei(T + "q/a1.txt", "A1") : Datei(T + "q/a2.txt", "A2") : Datei(T + "q/a3.txt", "A3")
  Datei(RamPfad + "/z/a2.txt", "ZIEL-A2")
  FrageAntwort = #A_Abbrechen
  *a = Neu3(#Art_Verschieben, RamPfad + "/z", T + "q/a1.txt", T + "q/a2.txt", T + "q/a3.txt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Abgebrochen, "abgebrochen")
  Assert(Bool(Inhalt(RamPfad + "/z/a1.txt") = "A1") And Bool(Inhalt(T + "q/a1.txt") = "A1"), "a1 kopiert, Quelle bleibt")
  Assert(Bool(Inhalt(T + "q/a2.txt") = "A2") And Bool(Inhalt(RamPfad + "/z/a2.txt") = "ZIEL-A2"), "a2 (Konflikt) unberührt")
  Assert(Bool(Inhalt(T + "q/a3.txt") = "A3") And Bool(FileSize(RamPfad + "/z/a3.txt") = -1), "a3 unberührt in der Quelle")
EndProcedureUnit

; === Volles / geschütztes Ziel ===========================================================================================
ProcedureUnit Volles_Ziel_ENOSPC_Quelle_bleibt_intakt()
  Protected *a.Auftrag, frei0.q, frei1.q, gesamt.q, gr.q = 30 * #Mi, crc.s, art
  Assert(RamAnlegen(), "RAM-Disk anlegen: " + RamFehler)
  If RamPfad = "" : ProcedureReturn : EndIf
  CreateDirectory(RamPfad + "/z")
  Gross(T + "q/riesig.bin", gr, 9)
  crc = Crc(T + "q/riesig.bin")
  OrtFreiErmitteln(RamPfad, @frei0, @gesamt)
  Assert(Bool(frei0 > 0 And frei0 < gr), "Voraussetzung: RAM-Disk kleiner als die Datei, frei " + Str(frei0))
  FragePlatzAntwort = #A_Ja                  ; „trotzdem versuchen“, damit der Schreibfehler wirklich eintritt
  For art = #Art_Kopieren To #Art_Verschieben
    *a = Neu1(art, RamPfad + "/z", T + "q/riesig.bin")
    AuftragSofort(*a)
    Assert(FragePlatzAnz = art + 1, "Art " + Str(art) + ": Platzwarnung gestellt")
    Assert(*a\Status = #St_Fehler And ListSize(*a\Probleme()) >= 1, "Art " + Str(art) + ": Fehler gemeldet, Status " + Str(*a\Status))
    Assert(Contains(Probleme(*a), "Kein Platz"), "Art " + Str(art) + ": Ursache genannt: " + Probleme(*a))
    Assert(BaumListe(RamPfad + "/z") = "", "Art " + Str(art) + ": im Ziel bleibt nichts liegen (keine halbe Datei): " + BaumListe(RamPfad + "/z"))
    Assert(Bool(FileSize(T + "q/riesig.bin") = gr) And Bool(Crc(T + "q/riesig.bin") = crc), "Art " + Str(art) + ": Quelle intakt (Größe und Prüfsumme)")
  Next
  OrtFreiErmitteln(RamPfad, @frei1, @gesamt)
  Assert(Bool(frei1 >= frei0 - #Mi), "der Platz wurde wieder freigegeben, vorher " + Str(frei0) + ", nachher " + Str(frei1))
EndProcedureUnit

ProcedureUnit Volles_Ziel_Ersetzen_laesst_altes_Ziel_heil()
  Protected *a.Auftrag, gr.q = 30 * #Mi, frei0.q, gesamt.q
  Assert(RamAnlegen(), "RAM-Disk anlegen: " + RamFehler)
  If RamPfad = "" : ProcedureReturn : EndIf
  CreateDirectory(RamPfad + "/z")
  Gross(T + "q/riesig.bin", gr, 4)
  Datei(RamPfad + "/z/riesig.bin", "ALTER-INHALT")
  ; a) Platzwarnung mit „Nein“: nichts wird versucht
  FragePlatzAntwort = #A_Nein
  *a = Neu1(#Art_Kopieren, RamPfad + "/z", T + "q/riesig.bin")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Abgebrochen And FragePlatzAnz = 1, "Nein: abgebrochen")
  Assert(Bool(*a\BytesFertig = 0) And FrageKonflikte = 0, "nichts geschrieben, keine Konfliktfrage")
  Assert(Bool(Inhalt(RamPfad + "/z/riesig.bin") = "ALTER-INHALT"), "Ziel unverändert")
  ; b) trotzdem + Ersetzen, aber der Platz reicht nicht: das alte Ziel darf nicht verloren gehen
  FragePlatzAntwort = #A_Ja : FrageAntwort = #A_Ersetzen
  *a = Neu1(#Art_Kopieren, RamPfad + "/z", T + "q/riesig.bin")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fehler, "Fehler gemeldet, Status " + Str(*a\Status))
  Assert(Bool(Inhalt(RamPfad + "/z/riesig.bin") = "ALTER-INHALT"), "altes Ziel nach gescheitertem Ersetzen unverändert")
  Assert(Bool(FileSize(T + "q/riesig.bin") = gr), "Quelle intakt")
  Assert(BaumListe(RamPfad + "/z") = "F riesig.bin" + #LF$, "im Ziel nur das alte Original")
EndProcedureUnit

ProcedureUnit Schreibgeschuetztes_Ziel_Datei()
  Protected *a.Auftrag, art
  If Trim(Sh("id -u")) = "0" : ProcedureReturn : EndIf     ; als root wirkt chmod nicht
  Datei(T + "q/a.txt", "QUELLE-A")
  Sh("chmod 555 " + T + "z")
  For art = #Art_Kopieren To #Art_Verschieben
    *a = Neu1(art, T + "z", T + "q/a.txt")
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fehler And ListSize(*a\Probleme()) >= 1, "Art " + Str(art) + ": Fehler gemeldet, Status " + Str(*a\Status))
    Assert(Contains(Probleme(*a), "Berechtigung"), "Art " + Str(art) + ": Ursache Berechtigung: " + Probleme(*a))
    Assert(Bool(Inhalt(T + "q/a.txt") = "QUELLE-A"), "Art " + Str(art) + ": Quelle intakt")
  Next
  Assert(BaumListe(T + "z") = "", "im geschützten Ziel entstand nichts")
  Sh("chmod 755 " + T + "z")
  ; danach (Rechte zurück) klappt es
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/a.txt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig And Bool(Inhalt(T + "z/a.txt") = "QUELLE-A"), "nach chmod 755 geht es")
EndProcedureUnit

ProcedureUnit Schreibgeschuetztes_Ziel_Ordner()
  Protected *a.Auftrag, art
  If Trim(Sh("id -u")) = "0" : ProcedureReturn : EndIf
  BaumAnlegen(T + "q/baum")
  Sh("chmod 555 " + T + "z")
  ; a) Ordner kann im geschützten Ziel nicht angelegt werden
  For art = #Art_Kopieren To #Art_Verschieben
    *a = Neu1(art, T + "z", T + "q/baum")
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fehler And ListSize(*a\Probleme()) >= 1, "Art " + Str(art) + ": Ordner anlegen scheitert gemeldet, Status " + Str(*a\Status))
    Assert(Bool(FileSize(T + "q/baum/a.txt") = 10) And Bool(FileSize(T + "q/baum/unter/b.bin") = 2 * #Mi + 500000), "Art " + Str(art) + ": Quelle intakt")
  Next
  Assert(BaumListe(T + "z") = "", "im geschützten Ziel entstand nichts")
  ; b) vorhandener Zielordner ist geschützt: bestehende Dateien bleiben, Neues wird gemeldet
  Sh("chmod 755 " + T + "z")
  CreateDirectory(T + "z/baum") : Datei(T + "z/baum/a.txt", "ZIEL-ORIGINAL")
  Sh("chmod 555 " + T + "z/baum")
  FrageAntwort = #A_Ersetzen
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/baum")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fehler, "geschützter Zielordner: Fehler gemeldet, Status " + Str(*a\Status))
  Assert(Bool(Inhalt(T + "z/baum/a.txt") = "ZIEL-ORIGINAL"), "bestehende Zieldatei unverändert (Ersetzen scheitert, Original bleibt)")
  Assert(Bool(Inhalt(T + "q/baum/a.txt") = "Hallo Welt"), "Quelle intakt")
EndProcedureUnit

ProcedureUnit Unlesbare_Quelle_laesst_Ziel_heil()
  Protected *a.Auftrag
  If Trim(Sh("id -u")) = "0" : ProcedureReturn : EndIf
  Datei(T + "q/a.txt", "QUELLE") : Datei(T + "z/a.txt", "ZIEL-ORIGINAL")
  Sh("chmod 000 " + T + "q/a.txt")
  FrageAntwort = #A_Ersetzen
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/a.txt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fehler And ListSize(*a\Probleme()) >= 1, "Fehler gemeldet, Status " + Str(*a\Status))
  Assert(Bool(Inhalt(T + "z/a.txt") = "ZIEL-ORIGINAL"), "Ziel nicht angetastet, obwohl Ersetzen bestätigt war")
  Sh("chmod 644 " + T + "q/a.txt")
  Assert(Bool(Inhalt(T + "q/a.txt") = "QUELLE"), "Quelle intakt")
  Assert(BaumListe(T + "z") = "F a.txt" + #LF$, "keine Nebenprodukte")
EndProcedureUnit

; === Abbruch =============================================================================================================
ProcedureUnit Abbruch_mitten_in_grosser_Datei()
  Protected *a.Auftrag, th, t0.q, crcVor.s, gr.q = 120 * #Mi, imGange, noch
  Gross(T + "q/riesig.bin", gr, 5)
  crcVor = Crc(T + "q/riesig.bin")
  AuftragSchonend = #True                    ; kurze Pausen je Block, damit der Abbruch sicher mitten in der Datei trifft
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/riesig.bin")
  *a\Status = #St_Laeuft
  th = CreateThread(@AuftragThread(), *a)
  t0 = ElapsedMilliseconds()
  While Bool(*a\BytesFertig < 2 * #Mi) And Bool(ElapsedMilliseconds() - t0 < 20000) : Delay(1) : Wend
  Assert(Bool(*a\BytesFertig >= 2 * #Mi), "Kopie läuft, Bytes " + Str(*a\BytesFertig))
  ; mitten in der Datei: Zwischendatei liegt im Ziel und steht im Journal (auf der Platte)
  Assert(ZwischenAnzahl(T + "z") = 1, "während des Kopierens genau eine Zwischendatei")
  LockMutex(JournalMutex) : imGange = MapSize(JournalOffen()) : UnlockMutex(JournalMutex)
  Assert(imGange = 1 And Bool(JournalAnzahl() = 1), "Journal führt die offene Zwischendatei (Speicher " + Str(imGange) + ", Datei " + Str(JournalAnzahl()) + ")")
  *a\Abbrechen = #True
  WaitThread(th, 30000)
  If IsThread(th) : KillThread(th) : noch = #True : EndIf
  Assert(Bool(noch = #False), "Thread beendet sich nach dem Abbruch")
  Assert(*a\Status = #St_Abgebrochen, "Status abgebrochen, ist " + Str(*a\Status))
  Assert(Bool(*a\BytesFertig < gr), "nicht fertig kopiert, Bytes " + Str(*a\BytesFertig))
  Assert(ZwischenAnzahl(T + "z") = 0, "keine .simplinc-pb-tmp-* übrig")
  Assert(BaumListe(T + "z") = "", "im Ziel liegt auch keine halbe Datei: " + BaumListe(T + "z"))
  Assert(Bool(FileSize(T + "q/riesig.bin") = gr) And Bool(Crc(T + "q/riesig.bin") = crcVor), "Quelle intakt (Größe und Prüfsumme)")
  Assert(Bool(JournalAnzahl() = 0), "Journal nach Abbruch leer")
EndProcedureUnit

ProcedureUnit Ziel_entsteht_waehrend_des_Kopierens_wird_nicht_ueberschrieben()
  Protected *a.Auftrag, th, t0.q, gr.q = 100 * #Mi, noch
  Gross(T + "q/riesig.bin", gr, 6)
  AuftragSchonend = #True                    ; gedehnte Kopie, damit das Ziel sicher mitten im Kopieren auftaucht
  FrageAntwort = #A_Ueberspringen
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/riesig.bin")
  *a\Status = #St_Laeuft
  th = CreateThread(@AuftragThread(), *a)
  t0 = ElapsedMilliseconds()
  While Bool(*a\BytesFertig < 2 * #Mi) And Bool(ElapsedMilliseconds() - t0 < 20000) : Delay(1) : Wend
  Datei(T + "z/riesig.bin", "NEU-DAZWISCHEN-ENTSTANDEN")     ; Ziel gab es beim Start nicht
  WaitThread(th, 60000)
  If IsThread(th) : KillThread(th) : noch = #True : EndIf
  Assert(Bool(noch = #False), "Thread beendet")
  Assert(Bool(*a\BytesFertig = gr), "Kopie lief bis zum Ende (Voraussetzung des Tests), Bytes " + Str(*a\BytesFertig))
  Assert(FrageKonflikte = 1, "beim Veröffentlichen wurde der Konflikt bemerkt und gefragt, Fragen: " + Str(FrageKonflikte))
  Assert(Bool(Inhalt(T + "z/riesig.bin") = "NEU-DAZWISCHEN-ENTSTANDEN"), "die inzwischen entstandene Datei wurde nicht still überschrieben")
  Assert(BaumListe(T + "z") = "F riesig.bin" + #LF$, "Zwischendatei aufgeräumt: " + BaumListe(T + "z"))
  Assert(Bool(FileSize(T + "q/riesig.bin") = gr), "Quelle intakt")
EndProcedureUnit

ProcedureUnit Abbruch_vor_dem_Start_tut_nichts()
  Protected *a.Auftrag
  Datei(T + "q/a.txt", "A")
  *a = Neu1(#Art_Verschieben, T + "z", T + "q/a.txt")
  *a\Abbrechen = #True
  AuftragSofort(*a)
  Assert(*a\Status = #St_Abgebrochen, "abgebrochen")
  Assert(Bool(Inhalt(T + "q/a.txt") = "A") And BaumListe(T + "z") = "", "nichts bewegt")
EndProcedureUnit

; === Zwischendateien und Journal =========================================================================================
ProcedureUnit Zwischensuche_findet_Reste_im_ganzen_Baum()
  CreateDirectory(T + "z/sub")
  Datei(T + "z/.simplinc-pb-tmp-1-A", "x") : Datei(T + "z/sub/.simplinc-pb-tmp-2-B", "y") : Datei(T + "z/normal.txt", "n")
  Assert(ZwischenAnzahl(T + "z") = 2, "Suche findet auch versteckte und verschachtelte Reste: " + Str(ZwischenAnzahl(T + "z")))
  DeleteFile(T + "z/.simplinc-pb-tmp-1-A") : DeleteFile(T + "z/sub/.simplinc-pb-tmp-2-B")
  Assert(ZwischenAnzahl(T + "z") = 0, "danach 0")
EndProcedureUnit

Procedure JournalOhneFd(pfad.s)
  Protected st.SysStat
  If SysInfo(pfad, @st)
    LockMutex(JournalMutex) : JournalOffen(pfad) = Str(st\Dev) + ":" + Str(st\Ino) : UnlockMutex(JournalMutex)
  EndIf
EndProcedure

ProcedureUnit Journal_Aufraeumen_loescht_nur_eigene_Reste()
  Protected fd, z.s = T + "z/", n, st.SysStat
  Protected eigene.s = z + ".simplinc-pb-tmp-111-AAAA", fremdId.s = z + ".simplinc-pb-tmp-222-BBBB"
  Protected ersetzt.s = z + ".simplinc-pb-tmp-333-CCCC", link.s = z + ".simplinc-pb-tmp-444-DDDD"
  Protected ordner.s = z + ".simplinc-pb-tmp-555-EEEE", fehlt.s = z + ".simplinc-pb-tmp-666-FFFF"
  Protected wichtig.s = z + "wichtig.txt", opfer.s = z + "opfer.txt"
  ; 1. echter Rest eines Absturzes: Zwischendatei, mit der Identität aus fstat im Journal
  fd = SysAnlegenExklusiv(eigene) : SysAllesSchreiben(fd, @"halb", 4) : JournalEintragen(eigene, fd) : SysClose(fd)
  ; 2. fremde Datei mit unserem Namensmuster, aber anderer Identität
  Datei(fremdId, "FREMD-1")
  LockMutex(JournalMutex) : JournalOffen(fremdId) = "1:2" : UnlockMutex(JournalMutex)
  ; 3. Name stimmt, Datei wurde seit dem Eintrag durch eine neue (anderer Inode) ersetzt
  fd = SysAnlegenExklusiv(ersetzt) : JournalEintragen(ersetzt, fd) : SysClose(fd)
  DeleteFile(ersetzt) : Datei(ersetzt, "FREMD-2-NEU")
  ; 4. Identität passt, aber der Name hat nicht unser Muster
  Datei(wichtig, "WICHTIG") : JournalOhneFd(wichtig)
  ; 5. Symlink im Muster, der auf eine fremde Datei zeigt; sein eigener lstat-Id steht im Journal
  Datei(opfer, "OPFER") : SysSymlink(opfer, link) : JournalOhneFd(link)
  ; 6. Ordner im Muster mit passender Identität
  CreateDirectory(ordner) : Datei(ordner + "/innen.txt", "INNEN") : JournalOhneFd(ordner)
  ; 7. Eintrag zu einer Datei, die es nicht mehr gibt
  LockMutex(JournalMutex) : SysInfo(T, @st) : JournalOffen(fehlt) = Str(st\Dev) + ":9" : JournalSchreiben() : UnlockMutex(JournalMutex)
  Assert(Bool(JournalAnzahl() = 7), "sieben Einträge im Journal, sind " + Str(JournalAnzahl()))
  ; Neustart simulieren: Speicher weg, nur die Journal-Datei bleibt
  LockMutex(JournalMutex) : ClearMap(JournalOffen()) : UnlockMutex(JournalMutex)
  n = JournalAufraeumen(T + "journal.json")
  Assert(Bool(n = 1), "genau ein eigener Rest gelöscht, gemeldet: " + Str(n))
  Assert(Bool(FileSize(eigene) = -1), "eigener Rest ist weg")
  Assert(Bool(Inhalt(fremdId) = "FREMD-1"), "fremde Datei (andere Identität) bleibt")
  Assert(Bool(Inhalt(ersetzt) = "FREMD-2-NEU"), "ersetzte Datei (neuer Inode) bleibt")
  Assert(Bool(Inhalt(wichtig) = "WICHTIG"), "Datei ohne unser Namensmuster bleibt")
  Assert(SysInfo(link, @st) And SysTyp(@st) = #SYS_S_IFLNK And Bool(Inhalt(opfer) = "OPFER"), "Symlink und sein Ziel bleiben")
  Assert(Bool(Inhalt(ordner + "/innen.txt") = "INNEN"), "Ordner im Namensmuster bleibt")
  Assert(Bool(JournalAnzahl() = 0) And Bool(MapSize(JournalOffen()) = 0), "Journal danach leer")
  Assert(Bool(JournalAufraeumen(T + "journal.json") = 0), "zweiter Lauf löscht nichts mehr")
  ; Aufräumen der absichtlichen Reste (der Rahmen prüft danach auf Zwischendateien)
  DeleteFile(fremdId) : DeleteFile(ersetzt) : SysUnlink(link) : DeleteDirectory(ordner, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
EndProcedureUnit

ProcedureUnit Journal_kaputt_oder_fehlt_stoert_nicht()
  Datei(T + "j1.json", "{{{ kein json")
  Datei(T + "j2.json", "[1,2,3]")
  Datei(T + "j3.json", ~"{\"Dateien\": 5}")
  Datei(T + "j4.json", ~"{\"Dateien\": [1, \"x\", {\"Pfad\": 3}, {\"Pfad\": \"/nirgends\"}, {}]}")
  Datei(T + "opfer.txt", "OPFER")
  Datei(T + "j5.json", ~"{\"Dateien\": [{\"Pfad\": \"" + T + ~"opfer.txt\", \"Id\": \"0:0\"}]}")
  Assert(Bool(JournalAufraeumen(T + "j1.json") = 0), "kein JSON")
  Assert(Bool(JournalAufraeumen(T + "j2.json") = 0), "Array statt Objekt")
  Assert(Bool(JournalAufraeumen(T + "j3.json") = 0), "Dateien kein Array")
  Assert(Bool(JournalAufraeumen(T + "j4.json") = 0), "kaputte Elemente")
  Assert(Bool(JournalAufraeumen(T + "gibtsnicht.json") = 0), "Journal fehlt")
  Assert(Bool(JournalAufraeumen(T + "j5.json") = 0), "Eintrag ohne unser Namensmuster")
  Assert(Bool(Inhalt(T + "opfer.txt") = "OPFER"), "fremde Datei bleibt")
EndProcedureUnit

; === Papierkorb ==========================================================================================================
ProcedureUnit Papierkorb_nur_mit_Wegwerfdatei()
  Protected *a.Auftrag, name.s = "simplinc-pb-papierkorb-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)), korb.s
  korb = PapierkorbOrdner()
  Datei(T + name + ".txt", "wegwerf")
  CreateDirectory(T + name + "-ordner") : Datei(T + name + "-ordner/in.txt", "wegwerf")
  *a = Neu2(#Art_Papierkorb, "", T + name + ".txt", T + name + "-ordner")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Status fertig" + Probleme(*a))
  Assert(Bool(FileSize(T + name + ".txt") = -1) And Bool(FileSize(T + name + "-ordner") = -1), "aus dem Ordner verschwunden")
  Assert(*a\DateienFertig = 2 And FrageAnzahl = 0, "zwei erledigt, keine Rückfrage")
  Assert(Bool(FileSize(korb + name + ".txt") = 7), "liegt im Papierkorb (eigene Wegwerfdatei)")
  ; nur die eigenen Wegwerfsachen wieder aus dem Papierkorb nehmen
  If FileSize(korb + name + ".txt") >= 0 : DeleteFile(korb + name + ".txt") : EndIf
  If FileSize(korb + name + "-ordner") = -2 : Sh("rm -rf " + korb + name + "-ordner") : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    DeleteFile(GetHomeDirectory() + ".local/share/Trash/info/" + name + ".txt.trashinfo")
    DeleteFile(GetHomeDirectory() + ".local/share/Trash/info/" + name + "-ordner.trashinfo")
  CompilerEndIf
EndProcedureUnit

ProcedureUnit Papierkorb_Fehler_fragt_vor_endgueltigem_Loeschen()
  Protected *a.Auftrag, name.s = "simplinc-pb-gesperrt-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + ".txt", korb.s
  If Trim(Sh("id -u")) = "0" : ProcedureReturn : EndIf
  korb = PapierkorbOrdner()
  CreateDirectory(T + "gesperrt") : Datei(T + "gesperrt/" + name, "bleibt")
  Sh("chmod 555 " + T + "gesperrt")           ; aus einem schreibgeschützten Ordner kann nichts in den Papierkorb wandern
  FrageEndgAntwort = #A_Nein
  *a = Neu1(#Art_Papierkorb, "", T + "gesperrt/" + name)
  AuftragSofort(*a)
  Assert(FrageEndgAnz = 1, "Rückfrage „Endgültig löschen?“ gestellt, Fragen: " + Str(FrageEndgAnz) + Probleme(*a))
  Assert(Contains(FrageEndgText, name) And Contains(FrageEndgText, "Endgültig löschen?"), "Frage nennt die Datei: " + FrageEndgText)
  Assert(Bool(Inhalt(T + "gesperrt/" + name) = "bleibt"), "bei Nein bleibt die Datei")
  Assert(*a\Status = #St_Fehler And ListSize(*a\Probleme()) = 1, "Nein wird als Problem gemeldet, Status " + Str(*a\Status))
  FrageEndgAntwort = #A_Ja
  *a = Neu1(#Art_Papierkorb, "", T + "gesperrt/" + name)
  AuftragSofort(*a)
  Assert(Bool(Inhalt(T + "gesperrt/" + name) = "bleibt"), "Ja, aber nicht löschbar: Datei bleibt, wird gemeldet")
  Assert(*a\Status = #St_Fehler, "Fehler gemeldet, Status " + Str(*a\Status))
  Sh("chmod 755 " + T + "gesperrt")
  If FileSize(korb + name) >= 0 : DeleteFile(korb + name) : EndIf
EndProcedureUnit

ProcedureUnit Konflikt_Ersetzen_beim_Verschieben_gleiches_Laufwerk()
  Protected *a.Auftrag
  Datei(T + "q/a.txt", "NEU-QUELLE") : Datei(T + "z/a.txt", "alt")
  FrageAntwort = #A_Ersetzen
  *a = Neu1(#Art_Verschieben, T + "z", T + "q/a.txt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Status fertig" + Probleme(*a))
  Assert(Bool(Inhalt(T + "z/a.txt") = "NEU-QUELLE") And Bool(FileSize(T + "q/a.txt") = -1), "Ziel ersetzt, Quelle weg")
  Assert(FrageKonflikte = 1 And Bool(FrageLetzte\ZGroesse = 3), "eine Frage, Ziel war 3 Bytes")
  Assert(BaumListe(T + "z") = "F a.txt" + #LF$, "keine Nebenprodukte")
EndProcedureUnit

; === Packen und Auspacken ================================================================================================
Procedure.s Archivliste(zip.s)
  Datei(T + "liste.py", "import zipfile,sys" + #LF$ + "z=zipfile.ZipFile(sys.argv[1])" + #LF$ + "print('TESTZIP', z.testzip())" + #LF$ + "print('\n'.join(sorted(z.namelist())))" + #LF$)
  ProcedureReturn Sh("/usr/bin/python3 " + T + "liste.py " + zip)
EndProcedure

ProcedureUnit Packen_und_Auspacken_ZIP_rundum()
  Protected *a.Auftrag, liste.s
  BaumAnlegen(T + "q/paket")
  Sh("rm " + T + "q/paket/unter/link")        ; Links werden nicht gepackt (eigener Test), hier nur Dateien und Ordner
  CreateDirectory(T + "out")
  *a = Neu1(#Art_Packen, T + "z", T + "q/paket")
  *a\ZielName = "paket.zip"
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Packen fertig" + Probleme(*a))
  Assert(Bool(FileSize(T + "z/paket.zip") > 1000), "Archiv da, Größe " + Str(FileSize(T + "z/paket.zip")))
  Assert(BaumListe(T + "z") = "F paket.zip" + #LF$, "im Ziel nur das Archiv: " + BaumListe(T + "z"))
  liste = Archivliste(T + "z/paket.zip")
  Assert(Contains(liste, "TESTZIP None"), "Python prüft das Archiv als heil: " + liste)
  Assert(Contains(liste, "paket/unter/b.bin") And Contains(liste, "paket/a.txt") And Contains(liste, "paket/leer/"), "Einträge im Archiv, auch der leere Ordner: " + liste)
  ; Auspacken
  *a = Neu1(#Art_Auspacken, T + "out", T + "z/paket.zip")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Auspacken fertig" + Probleme(*a))
  Assert(BaumGleich(T + "q/paket", T + "out/paket"), "wie Original direkt in den Zielordner, byte-gleich: " + BaumFehler)
  Assert(Bool(FileSize(T + "out/paket/leer") = -2), "leerer Ordner zurück")
  ; zweites Auspacken: vorhandene Dateien → Konfliktfrage; „Überspringen“ lässt die geänderte Datei unangetastet
  Datei(T + "out/paket/a.txt", "VOM-NUTZER-GEAENDERT")
  FrageAntwort = #A_Ueberspringen : FrageKonflikte = 0
  *a = Neu1(#Art_Auspacken, T + "out", T + "z/paket.zip")
  AuftragSofort(*a)
  Assert(Bool(Inhalt(T + "out/paket/a.txt") = "VOM-NUTZER-GEAENDERT"), "nichts überschrieben")
  Assert(FrageKonflikte > 0, "Konflikte wurden gefragt: " + Str(FrageKonflikte))
  Assert(ZwischenAnzahl(T + "out") = 0, "keine Zwischendateien")
EndProcedureUnit

ProcedureUnit Packen_folgt_keinem_Link_und_meldet_ihn()
  Protected *a.Auftrag, liste.s
  CreateDirectory(T + "q/paket") : Datei(T + "q/paket/ok.txt", "ok")
  Datei(T + "q/geheim.txt", "GEHEIMER-INHALT-AUSSERHALB")
  SysSymlink(T + "q/geheim.txt", T + "q/paket/verweis")
  *a = Neu1(#Art_Packen, T + "z", T + "q/paket")
  *a\ZielName = "p.zip"
  AuftragSofort(*a)
  liste = Archivliste(T + "z/p.zip")
  Assert(Contains(liste, "paket/ok.txt") And Not Contains(liste, "verweis"), "Link nicht im Archiv: " + liste)
  Assert(ListSize(*a\Probleme()) = 1 And Contains(Probleme(*a), "verweis"), "Link wird gemeldet: " + Probleme(*a))
  Assert(Bool(FileSize(T + "z/p.zip") < 1000), "Inhalt des Link-Ziels nicht mitgepackt")
EndProcedureUnit

ProcedureUnit Packen_Konflikt_Ersetzen_Beide_Ueberspringen()
  Protected *a.Auftrag, crc.s
  Datei(T + "q/a.txt", "AAAA")
  ; Erstes Archiv
  *a = Neu1(#Art_Packen, T + "z", T + "q/a.txt") : *a\ZielName = "x.zip"
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "erstes Archiv" + Probleme(*a))
  crc = Crc(T + "z/x.zip")
  Datei(T + "q/a.txt", "AAAA-VERAENDERT-UND-LAENGER")
  ; Überspringen: vorhandenes Archiv bleibt
  FrageAntwort = #A_Ueberspringen
  *a = Neu1(#Art_Packen, T + "z", T + "q/a.txt") : *a\ZielName = "x.zip"
  AuftragSofort(*a)
  Assert(Bool(Crc(T + "z/x.zip") = crc) And BaumListe(T + "z") = "F x.zip" + #LF$, "Überspringen: Archiv unverändert, kein Rest: " + BaumListe(T + "z"))
  ; Beide: neues Archiv „x (2).zip“
  FrageAntwort = #A_Beide
  *a = Neu1(#Art_Packen, T + "z", T + "q/a.txt") : *a\ZielName = "x.zip"
  AuftragSofort(*a)
  Assert(Bool(Crc(T + "z/x.zip") = crc) And Bool(FileSize(T + "z/x (2).zip") > 0), "Beide: x.zip unverändert, x (2).zip neu")
  ; Abbrechen: nichts passiert
  FrageAntwort = #A_Abbrechen
  *a = Neu1(#Art_Packen, T + "z", T + "q/a.txt") : *a\ZielName = "x.zip"
  AuftragSofort(*a)
  Assert(Bool(Crc(T + "z/x.zip") = crc) And BaumListe(T + "z") = "F x (2).zip" + #LF$ + "F x.zip" + #LF$, "Abbrechen: unverändert, kein Rest: " + BaumListe(T + "z"))
  ; Ersetzen: x.zip ist danach das neue Archiv
  FrageAntwort = #A_Ersetzen
  *a = Neu1(#Art_Packen, T + "z", T + "q/a.txt") : *a\ZielName = "x.zip"
  AuftragSofort(*a)
  Assert(Bool(Crc(T + "z/x.zip") <> crc) And BaumListe(T + "z") = "F x (2).zip" + #LF$ + "F x.zip" + #LF$, "Ersetzen: x.zip neu, kein Rest")
  Assert(Contains(Archivliste(T + "z/x.zip"), "TESTZIP None"), "ersetztes Archiv ist heil")
EndProcedureUnit

ProcedureUnit ZipSlip_Archiv_wird_abgewiesen()
  Protected *a.Auftrag, abs.s = "/tmp/simplinc-pb-abs-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + ".txt", st.SysStat
  Protected py.s
  py = "import zipfile, stat, sys" + #LF$
  py + "z = zipfile.ZipFile(sys.argv[1], 'w')" + #LF$
  py + "z.writestr('ok/gut.txt', 'gut')" + #LF$
  py + "z.writestr('../boese.txt', 'boese')" + #LF$
  py + "z.writestr('" + abs + "', 'absolut')" + #LF$
  py + "z.writestr('a/../../boese2.txt', 'boese2')" + #LF$
  py + "z.writestr('..\\win.txt', 'win')" + #LF$
  py + "z.writestr('ok/../../boese3.txt', 'boese3')" + #LF$
  py + "i = zipfile.ZipInfo('lnk')" + #LF$
  py + "i.external_attr = (stat.S_IFLNK | 0o777) << 16" + #LF$
  py + "z.writestr(i, '../../../../../../etc/hosts')" + #LF$
  py + "z.close()" + #LF$
  Datei(T + "slip.py", py)
  CreateDirectory(T + "out")
  Sh("/usr/bin/python3 " + T + "slip.py " + T + "slip.zip")
  Assert(Bool(FileSize(T + "slip.zip") > 0), "Python hat das Test-Archiv erzeugt")
  Assert(Contains(Archivliste(T + "slip.zip"), "../boese.txt") And Contains(Archivliste(T + "slip.zip"), abs), "Test-Archiv enthält die bösen Namen")
  *a = Neu1(#Art_Auspacken, T + "out", T + "slip.zip")
  AuftragSofort(*a)
  Assert(Bool(FileSize(abs) = -1), "absoluter Pfad nicht angelegt")
  If FileSize(abs) <> -1 : DeleteFile(abs) : EndIf
  Assert(Bool(FileSize(T + "out/boese.txt") = -1) And Bool(FileSize(T + "out/boese2.txt") = -1) And Bool(FileSize(T + "out/boese3.txt") = -1), "nichts außerhalb des Zielordners (Ausgangsordner out/)")
  Assert(Bool(FileSize(T + "boese.txt") = -1) And Bool(FileSize(T + "boese2.txt") = -1) And Bool(FileSize(T + "boese3.txt") = -1), "nichts zwei Ebenen höher")
  Assert(Bool(FileSize(T + "win.txt") = -1) And Bool(FileSize(T + "out/win.txt") = -1), "Backslash-Variante nicht außerhalb")
  Assert(Bool(Inhalt(T + "out/ok/gut.txt") = "gut"), "der harmlose Eintrag wird ausgepackt")
  Assert(ListSize(*a\Probleme()) >= 5 And *a\Status = #St_Fehler, "unsichere Einträge gemeldet (" + Str(ListSize(*a\Probleme())) + "): " + Probleme(*a))
  Assert(SysInfo(T + "out/lnk", @st) = #False, "Symlink-Eintrag wird abgewiesen, nicht als Datei oder Link angelegt")
  Assert(BaumListe(T + "out") = "D ok" + #LF$ + "F ok/gut.txt" + #LF$, "im Ausgabeordner liegt nur das Harmlose: " + BaumListe(T + "out"))
EndProcedureUnit

ProcedureUnit Auspacken_Symlink_Eintrag_wird_abgewiesen_und_der_Rest_ausgepackt()
  Protected *a.Auftrag, st.SysStat, py.s
  py = "import zipfile, stat" + #LF$
  py + "z = zipfile.ZipFile('" + T + "lnk.zip', 'w')" + #LF$
  py + "z.writestr('ok/eins.txt', 'eins')" + #LF$
  py + "i = zipfile.ZipInfo('lnk')" + #LF$
  py + "i.external_attr = (stat.S_IFLNK | 0o777) << 16" + #LF$
  py + "z.writestr(i, '../../../../../../etc/hosts')" + #LF$
  py + "z.writestr('ok/zwei.txt', 'zwei')" + #LF$
  py + "z.writestr('drei.txt', 'drei')" + #LF$
  py + "z.close()" + #LF$
  Datei(T + "lnk.py", py)
  CreateDirectory(T + "out")
  Sh("/usr/bin/python3 " + T + "lnk.py")
  *a = Neu1(#Art_Auspacken, T + "out", T + "lnk.zip")
  AuftragSofort(*a)
  Assert(Bool(Inhalt(T + "out/ok/eins.txt") = "eins"), "Eintrag vor dem Link wird ausgepackt")
  Assert(Bool(SysInfo(T + "out/lnk", @st) = #False), "der Symlink-Eintrag selbst wird nicht angelegt")
  Assert(Contains(Probleme(*a), "lnk") And *a\Status = #St_Fehler, "Abweisung wird gemeldet, Status " + Str(*a\Status) + ": " + Probleme(*a))
  Assert(Bool(Inhalt(T + "out/ok/zwei.txt") = "zwei") And Bool(Inhalt(T + "out/drei.txt") = "drei"), "Einträge NACH dem Link werden trotzdem ausgepackt: " + BaumListe(T + "out"))
EndProcedureUnit

ProcedureUnit EintragSicher_Faelle()
  ; sicher (bereinigt)
  Assert(AuftragEintragSicher("a.txt") = "a.txt", "einfach")
  Assert(AuftragEintragSicher("a/b/c.txt") = "a/b/c.txt", "tief")
  Assert(AuftragEintragSicher("a/") = "a", "Ordner mit / am Ende")
  Assert(AuftragEintragSicher("a//b") = "a/b", "doppeltes /")
  Assert(AuftragEintragSicher("./a/./b") = "a/b", "./ wird entfernt")
  Assert(AuftragEintragSicher("a/..b") = "a/..b", "..b ist ein gültiger Name")
  Assert(AuftragEintragSicher("a/b..") = "a/b..", "b.. ist ein gültiger Name")
  Assert(AuftragEintragSicher("...") = "...", "drei Punkte sind ein gültiger Name")
  Assert(AuftragEintragSicher("~/x") = "~/x", "Tilde bleibt Text")
  Assert(AuftragEintragSicher("Größe/ü.txt") = "Größe/ü.txt", "Umlaute")
  ; unsicher → ""
  Assert(AuftragEintragSicher("") = "", "leer")
  Assert(AuftragEintragSicher("/") = "", "nur /")
  Assert(AuftragEintragSicher(".") = "", "nur .")
  Assert(AuftragEintragSicher("./") = "", "nur ./")
  Assert(AuftragEintragSicher("..") = "", "..")
  Assert(AuftragEintragSicher("../x") = "", "../x")
  Assert(AuftragEintragSicher("/etc/passwd") = "", "absolut")
  Assert(AuftragEintragSicher("//etc/passwd") = "", "absolut mit //")
  Assert(AuftragEintragSicher("a/../b") = "", "a/../b")
  Assert(AuftragEintragSicher("a/b/../../../c") = "", "tief hinaus")
  Assert(AuftragEintragSicher("a/b/..") = "", "endet auf ..")
  Assert(AuftragEintragSicher("..\x") = "", "Backslash ..\x")
  Assert(AuftragEintragSicher("a\..\..\x") = "", "Backslash a\..\..\x")
  Assert(AuftragEintragSicher("\etc\passwd") = "", "absolut mit Backslash")
  Assert(AuftragEintragSicher("a\b.txt") = "a/b.txt", "Backslash wird zu /")
EndProcedureUnit

ProcedureUnit FreierName_zaehlt_hoch()
  Datei(T + "z/x.txt", "") : Datei(T + "z/x (2).txt", "") : Datei(T + "z/README", "") : Datei(T + "z/.rc", "") : Datei(T + "z/a.tar.gz", "")
  Assert(AuftragFreierName(T + "z", "x.txt") = "x (3).txt", "x (3).txt: " + AuftragFreierName(T + "z", "x.txt"))
  Assert(AuftragFreierName(T + "z", "README") = "README (2)", "ohne Endung")
  Assert(AuftragFreierName(T + "z", ".rc") = ".rc (2)", "versteckte Datei: Punkt vorn ist keine Endung: " + AuftragFreierName(T + "z", ".rc"))
  Assert(AuftragFreierName(T + "z", "a.tar.gz") = "a.tar (2).gz", "letzte Endung")
  Assert(AuftragFreierName(T + "z", "neu.txt") = "neu (2).txt", "ohne Vorgänger")
EndProcedureUnit

ProcedureUnit Rueckgaengig_nach_Verschieben()
  Protected *a.Auftrag, *u.Auftrag, NewList r.s()
  Datei(T + "q/eins.txt", "EINS") : Datei(T + "q/zwei.txt", "ZWEI")
  *a = Neu2(#Art_Verschieben, T + "z", T + "q/eins.txt", T + "q/zwei.txt")
  AuftragSofort(*a)
  Assert(ListSize(*a\Rueck()) = 2, "zwei Einträge für Rückgängig gemerkt: " + Str(ListSize(*a\Rueck())))
  ; zwei.txt wird danach verändert (anderer Inode) → darf NICHT zurückgeschoben werden
  DeleteFile(T + "z/zwei.txt") : Datei(T + "z/zwei.txt", "NEU")
  ForEach *a\Rueck() : AddElement(r()) : r() = *a\Rueck() : Next
  *u = AuftragNeu(#Art_Rueckgaengig, "", r())
  AuftragSofort(*u)
  Assert(Bool(Inhalt(T + "q/eins.txt") = "EINS") And Bool(FileSize(T + "z/eins.txt") = -1), "eins zurück am Ursprung")
  Assert(Bool(Inhalt(T + "z/zwei.txt") = "NEU") And Bool(FileSize(T + "q/zwei.txt") = -1), "veränderte zwei bleibt, nichts überschrieben")
  Assert(*u\Status = #St_Fehler And ListSize(*u\Probleme()) = 1, "eine Meldung für zwei")
EndProcedureUnit

; Bis 0.7.0 verstellte die Anzeige den Lesezeiger der Dateiliste: Bei offenem Auftragsfenster wurde immer wieder von vorn kopiert.
Global NebenherLief.i, NebenherDrin.i, NebenherZwei.i
Procedure NebenherUmwandeln(*a.Auftrag) : NebenherDrin + 1 : If NebenherDrin > 1 : NebenherZwei = 1 : EndIf : Delay(250) : NebenherLief + 1 : NebenherDrin - 1 : EndProcedure
ProcedureUnit Anzeige_waehrend_des_Laufs_und_Umwandeln_nebenher()
  Protected *a.Auftrag, *u.Auftrag, *u2.Auftrag, NewList q.s(), i, ende.q = ElapsedMilliseconds() + 20000, beide, gelesen, alt = AuftragUmwandeln
  For i = 1 To 60 : Datei(T + "q/n" + Str(i) + ".txt", "x" + Str(i)) : AddElement(q()) : q() = T + "q/n" + Str(i) + ".txt" : Next
  AuftragUmwandeln = @NebenherUmwandeln() : AuftragWarteschlange = #True
  *u = AuftragNeu(#Art_Umwandeln, T + "z", q()) : *u2 = AuftragNeu(#Art_Umwandeln, T + "z", q()) : *a = AuftragNeu(#Art_Kopieren, T + "z", q())
  AuftraegePlanen()
  Repeat
    If *a\Status = #St_Laeuft And *u\Status = #St_Laeuft : beide = #True : EndIf
    If *a\Quelle1 = T + "q/n1.txt" And *a\QuellenZahl = 60 : gelesen + 1 : EndIf
    Delay(1) : AuftraegePlanen()
  Until (*a\Status > #St_Laeuft And *u\Status > #St_Laeuft And *u2\Status > #St_Laeuft) Or ElapsedMilliseconds() > ende
  WaitThread(*a\Thread) : WaitThread(*u\Thread) : WaitThread(*u2\Thread) : AuftragUmwandeln = alt
  Assert(Bool(*a\DateienFertig = 60 And *a\Status = #St_Fertig And ListSize(*a\Probleme()) = 0), "jede Datei genau einmal: " + Str(*a\DateienFertig) + " " + Probleme(*a))
  Assert(Bool(gelesen > 0 And NebenherLief = 2), "Anzeige liest nur Kopien") : Assert(Bool(NebenherZwei = 0), "nie zwei Umwandlungen gleichzeitig") : Assert(Bool(beide), "Umwandeln hält das Kopieren nicht auf")
EndProcedureUnit
