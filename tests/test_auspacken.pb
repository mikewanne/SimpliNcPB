; Tests für das Auspacken in auftraege.pbi: Rechte, genaue Zeiten, Hardlinks, Links, Pipes,
; unsichere Namen, Ordnerzeiten, abgeschnittene Archive und Quarantäne.
; Nur Wegwerf-Ordner unter GetTemporaryDirectory() mit Präfix simplinc-pb-, nie echte Daten.
; Archive entstehen mit den Systemwerkzeugen zip und tar; 7z mit 7zz, falls vorhanden (sonst bleibt der 7z-Teil außen vor).
; Archive mit "../" baut python3 (tarfile); setuid-Metadaten baut python3/bsdtar nur dort, wo das Dateisystem das Bit entfernt.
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

Global T.s, ShCode.i, SiebenPfad.s, SetuidAmFs.i
Global FrageAnzahl.i, FrageKonflikte.i, FrageAntwort.i
Global FrageLetzte.Frage

; --- Antworten auf Fragen des Auftrags -------------------------------------------------------------------------------
Procedure.i TestFrage(*a.Auftrag, *f.Frage)
  Protected antwort.i = #A_Abbrechen
  FrageAnzahl + 1
  If *f\Art = #F_Konflikt
    FrageKonflikte + 1
    CopyStructure(*f, @FrageLetzte, Frage)
    antwort = FrageAntwort
  EndIf
  ProcedureReturn antwort
EndProcedure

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

; Datei mit unkomprimierbarem, blockweise verschiedenem Inhalt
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

Procedure.s Probleme(*a.Auftrag)
  Protected s.s
  ForEach *a\Probleme() : s + " | " + *a\Probleme() : Next
  ProcedureReturn s
EndProcedure

Procedure.s SiebenFinden()
  Protected i, p.s
  For i = 1 To 6
    p = StringField("/opt/homebrew/bin/7zz|/opt/homebrew/bin/7z|/usr/local/bin/7zz|/usr/local/bin/7z|/usr/bin/7zz|/usr/bin/7z", i, "|")
    If FileSize(p) > 0 : ProcedureReturn p : EndIf
  Next
  p = Trim(Sh("command -v 7zz 2>/dev/null || command -v 7z 2>/dev/null"))
  ProcedureReturn ReplaceString(ReplaceString(p, #LF$, ""), #CR$, "")
EndProcedure

Procedure Formate(List arten.s())
  ClearList(arten())
  AddElement(arten()) : arten() = "zip"
  AddElement(arten()) : arten() = "tar"
  AddElement(arten()) : arten() = "tar.gz"
  If SiebenPfad <> "" : AddElement(arten()) : arten() = "7z" : EndIf
EndProcedure

Procedure.s QuelleNeu(name.s)
  Protected p.s = T + "src_" + name
  DeleteDirectory(p, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  CreateDirectory(p)
  ProcedureReturn p
EndProcedure

Procedure.s ZielNeu(name.s)
  Protected p.s = T + "z_" + name
  DeleteDirectory(p, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  CreateDirectory(p)
  ProcedureReturn p
EndProcedure

Procedure.i ArchivBauen(art.s, quelle.s, ziel.s)
  Protected aus.s
  Select art
    Case "zip"
      aus = Sh("cd " + quelle + " && /usr/bin/zip -q -r -y -X " + ziel + " .")
    Case "tar"
      aus = Sh("cd " + quelle + " && COPYFILE_DISABLE=1 /usr/bin/tar -cf " + ziel + " .")
    Case "tar.gz"
      aus = Sh("cd " + quelle + " && COPYFILE_DISABLE=1 /usr/bin/tar -czf " + ziel + " .")
    Case "7z"
      If SiebenPfad = "" : ProcedureReturn #False : EndIf
      aus = Sh("cd " + quelle + " && " + SiebenPfad + " a -bd -snl " + ziel + " .")
  EndSelect
  ProcedureReturn Bool(ShCode = 0 And FileSize(ziel) > 0)
EndProcedure

Procedure.i Neu1(art.i, ziel.s, q1.s)
  NewList q.s()
  AddElement(q()) : q() = q1
  ProcedureReturn AuftragNeu(art, ziel, q())
EndProcedure

Procedure.i NeuAuspacken(archiv.s, ziel.s, wahl.s = "")
  Protected *a.Auftrag
  NewList q.s()
  AddElement(q()) : q() = archiv
  *a = AuftragNeu(#Art_Auspacken, ziel, q())
  If wahl <> "" : *a\Auswahl(wahl) = 1 : EndIf
  ProcedureReturn *a
EndProcedure

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Ordner()
  T = GetTemporaryDirectory() + "simplinc-pb-auspacken-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + "/"
  CreateDirectory(T)
  AuftragJournalDatei = T + "journal.json"
  ClearMap(JournalOffen())
  AuftragSchonend = #False
  AuftragFenster = -1
  AuftragFrageHandler = @TestFrage()
  SiebenPfad = SiebenFinden()
  FrageAnzahl = 0 : FrageKonflikte = 0 : FrageAntwort = #A_Abbrechen
  ClearStructure(@FrageLetzte, Frage)
  ; Kann das Dateisystem ein setuid-Bit am Dateisystem halten?
  Datei(T + "setuid_probe", "x")
  Sh("chmod 4755 " + T + "setuid_probe")
  Protected st.SysStat
  SysInfo(T + "setuid_probe", @st)
  SetuidAmFs = Bool((st\Mode & $800) <> 0)
  DeleteFile(T + "setuid_probe")
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  Assert(ZwischenAnzahl(T) = 0, "keine .simplinc-pb-tmp-* im Testordner übrig")
  Assert(Bool(MapSize(JournalOffen()) = 0), "Journal im Speicher leer, Einträge: " + Str(MapSize(JournalOffen())))
  Assert(Bool(JournalAnzahl() = 0), "Journal-Datei ohne offene Einträge")
  If StartsWith(T, GetTemporaryDirectory() + "simplinc-pb-")
    Sh("chmod -R u+rwx " + T)
    Sh("rm -rf " + T)
    DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

; === Rechte und setuid ==================================================================================================
ProcedureUnit Rechte_755_und_600_je_Format()
  Protected NewList arten.s(), art.s, q.s, z.s, a.s, *a.Auftrag, st.SysStat
  Formate(arten())
  ForEach arten()
    art = arten()
    q = QuelleNeu("rechte_" + art)
    Datei(q + "/exec.sh", "#!/bin/sh" + #LF$ + "echo hallo" + #LF$)
    Datei(q + "/secret.txt", "geheim")
    Sh("chmod 755 " + q + "/exec.sh && chmod 600 " + q + "/secret.txt")
    a = T + "rechte." + art
    Assert(ArchivBauen(art, q, a), art + ": Archiv gebaut")
    z = ZielNeu("rechte_" + art)
    *a = NeuAuspacken(a, z)
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fertig, art + ": Status fertig" + Probleme(*a))
    SysInfo(z + "/exec.sh", @st)
    Assert(Bool((st\Mode & $1FF) = $1ED), art + ": 755 bleibt, ist " + Str(st\Mode & $1FF))
    SysInfo(z + "/secret.txt", @st)
    Assert(Bool((st\Mode & $1FF) = $180), art + ": 600 bleibt 600, ist " + Str(st\Mode & $1FF))
    Assert(Bool(Inhalt(z + "/exec.sh") = "#!/bin/sh" + #LF$ + "echo hallo" + #LF$), art + ": Inhalt exec")
    Assert(Bool(Inhalt(z + "/secret.txt") = "geheim"), art + ": Inhalt secret")
  Next
EndProcedureUnit

ProcedureUnit Setuid_kommt_nie_an_je_Format()
  Protected NewList arten.s(), art.s, q.s, z.s, a.s, meta.s, *a.Auftrag, st.SysStat, py.s
  Formate(arten())
  If Not SetuidAmFs
    ; macOS nimmt das setuid-Bit am Dateisystem weg: Metadaten-TAR per tarfile, zip/7z per bsdtar daraus
    meta = T + "setuid_meta.tar"
    py = "import tarfile, io" + #LF$
    py + "t = tarfile.open('" + meta + "', 'w')" + #LF$
    py + "i = tarfile.TarInfo('suid.bin'); d = b'setuid' + bytes([10]); i.size = len(d); i.mode = 0o4755" + #LF$
    py + "t.addfile(i, io.BytesIO(d)); t.close()" + #LF$
    Datei(T + "setuid_bau.py", py)
    Sh("python3 " + T + "setuid_bau.py")
    Assert(Bool(ShCode = 0 And FileSize(meta) > 0), "Metadaten-TAR mit setuid gebaut")
  EndIf
  ForEach arten()
    art = arten()
    a = T + "setuid." + art
    If SetuidAmFs
      q = QuelleNeu("setuid_" + art)
      Datei(q + "/suid.bin", "setuid" + #LF$)
      Sh("chmod 4755 " + q + "/suid.bin")
      Assert(ArchivBauen(art, q, a), art + ": setuid-Archiv gebaut")
    Else
      Select art
        Case "tar" : Sh("cp " + meta + " " + a)
        Case "tar.gz" : Sh("/usr/bin/gzip -c " + meta + " > " + a)
        Case "zip" : Sh("/usr/bin/bsdtar --format zip -cf " + a + " @" + meta)
        Case "7z" : Sh("/usr/bin/bsdtar --format 7zip -cf " + a + " @" + meta)
      EndSelect
      Assert(Bool(ShCode = 0 And FileSize(a) > 0), art + ": setuid-Archiv gebaut")
    EndIf
    z = ZielNeu("setuid_" + art)
    *a = NeuAuspacken(a, z)
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fertig, art + ": Status fertig" + Probleme(*a))
    SysInfo(z + "/suid.bin", @st)
    Assert(Bool((st\Mode & $C00) = 0), art + ": setuid/setgid kommt nie an, Rechte " + Str(st\Mode & $1FF))
    Assert(Bool((st\Mode & $1FF) = $1ED), art + ": Rechte danach 755, sind " + Str(st\Mode & $1FF))
    Assert(Bool(Inhalt(z + "/suid.bin") = "setuid" + #LF$), art + ": Inhalt")
  Next
EndProcedureUnit

; === Zeiten und Ordner ==================================================================================================
ProcedureUnit Zeiten_Sommer_und_Winter_je_Format()
  Protected NewList arten.s(), art.s, q.s, z.s, a.s, *a.Auftrag, qs.SysStat, qw.SysStat, zs.SysStat, zw.SysStat
  Formate(arten())
  ForEach arten()
    art = arten()
    q = QuelleNeu("zeiten_" + art)
    Datei(q + "/sommer.txt", "SOMMER")
    Datei(q + "/winter.txt", "WINTER")
    Sh("touch -t 202407151234.56 " + q + "/sommer.txt && touch -t 202501151234.56 " + q + "/winter.txt")
    SysInfo(q + "/sommer.txt", @qs)
    SysInfo(q + "/winter.txt", @qw)
    a = T + "zeiten." + art
    Assert(ArchivBauen(art, q, a), art + ": Archiv gebaut")
    z = ZielNeu("zeiten_" + art)
    *a = NeuAuspacken(a, z)
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fertig, art + ": Status fertig" + Probleme(*a))
    SysInfo(z + "/sommer.txt", @zs)
    SysInfo(z + "/winter.txt", @zw)
    Assert(Bool(zs\MSek = qs\MSek), art + ": Sommerzeit sekundengenau, ist " + Str(zs\MSek) + " soll " + Str(qs\MSek))
    Assert(Bool(zw\MSek = qw\MSek), art + ": Winterzeit sekundengenau, ist " + Str(zw\MSek) + " soll " + Str(qw\MSek))
  Next
EndProcedureUnit

ProcedureUnit Ordnerzeit_neu_und_vorhandener_Ordner_je_Format()
  Protected NewList arten.s(), art.s, q.s, z.s, a.s, sn.SysStat, za.SysStat, zielAlt.SysStat, *a.Auftrag
  Formate(arten())
  ForEach arten()
    art = arten()
    q = QuelleNeu("ordner_" + art)
    CreateDirectory(q + "/neu") : CreateDirectory(q + "/alt")
    Datei(q + "/neu/drin.txt", "drin")
    Sh("chmod 755 " + q + "/neu && chmod 755 " + q + "/alt && touch -t 202305060708.08 " + q + "/neu && touch -t 202206050607.06 " + q + "/alt")
    SysInfo(q + "/neu", @sn)
    a = T + "ordner." + art
    Assert(ArchivBauen(art, q, a), art + ": Archiv gebaut")
    z = ZielNeu("ordner_" + art)
    CreateDirectory(z + "/alt")
    Sh("chmod 700 " + z + "/alt && touch -t 201803040506.06 " + z + "/alt")
    SysInfo(z + "/alt", @zielAlt)
    *a = NeuAuspacken(a, z)
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fertig, art + ": Status fertig" + Probleme(*a))
    SysInfo(z + "/neu", @sn)
    SysInfo(q + "/neu", @za)
    Assert(Bool(sn\MSek = za\MSek), art + ": neuer Ordner hat die Archivzeit, ist " + Str(sn\MSek) + " soll " + Str(za\MSek))
    SysInfo(z + "/alt", @za)
    Assert(Bool((za\Mode & $1FF) = (zielAlt\Mode & $1FF)), art + ": vorhandener Ordner behält Rechte, ist " + Str(za\Mode & $1FF))
    Assert(Bool(za\MSek = zielAlt\MSek), art + ": vorhandener Ordner behält Zeit, ist " + Str(za\MSek) + " soll " + Str(zielAlt\MSek))
    Assert(Bool(Inhalt(z + "/neu/drin.txt") = "drin"), art + ": Datei im neuen Ordner")
  Next
EndProcedureUnit

; === Links, Hardlinks, Pipes ============================================================================================
ProcedureUnit Symlink_wird_nie_angelegt_und_gemeldet_je_Format()
  Protected NewList arten.s(), art.s, q.s, z.s, a.s, *a.Auftrag, st.SysStat
  Formate(arten())
  ForEach arten()
    art = arten()
    q = QuelleNeu("link_" + art)
    Datei(q + "/echt.txt", "echt")
    SysSymlink("echt.txt", q + "/link")
    a = T + "link." + art
    Assert(ArchivBauen(art, q, a), art + ": Archiv gebaut")
    z = ZielNeu("link_" + art)
    *a = NeuAuspacken(a, z)
    AuftragSofort(*a)
    Assert(Bool(*a\Status = #St_Fehler), art + ": Status Fehler wegen Link, ist " + Str(*a\Status))
    Assert(SysInfo(z + "/link", @st) = #False, art + ": Link nicht angelegt")
    Assert(Bool(Inhalt(z + "/echt.txt") = "echt"), art + ": echte Datei ausgepackt")
    Assert(Bool(Contains(Probleme(*a), "Link") And Contains(Probleme(*a), "link")), art + ": Link gemeldet: " + Probleme(*a))
  Next
EndProcedureUnit

ProcedureUnit Hardlink_im_TAR_voller_Inhalt_mit_Auswahl()
  Protected q.s, a.s, z.s, *a.Auftrag
  q = QuelleNeu("hart")
  Datei(q + "/voll.txt", "VOLLER-INHALT-1234567890")
  Sh("ln " + q + "/voll.txt " + q + "/hart.txt")
  a = T + "hart.tar"
  Sh("cd " + q + " && COPYFILE_DISABLE=1 /usr/bin/tar -cf " + a + " voll.txt hart.txt")
  Assert(Bool(ShCode = 0 And FileSize(a) > 0), "TAR mit Hardlink gebaut")
  Assert(Contains(Sh("LC_ALL=C /usr/bin/tar -tvf " + a), "link to"), "Voraussetzung: Eintrag ist ein Hardlink")
  z = ZielNeu("hart")
  *a = NeuAuspacken(a, z, "hart.txt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Status fertig" + Probleme(*a))
  Assert(Bool(Inhalt(z + "/hart.txt") = "VOLLER-INHALT-1234567890"), "Hardlink hat vollen Inhalt: [" + Inhalt(z + "/hart.txt") + "]")
  Assert(Bool(FileSize(z + "/voll.txt") = -1), "nur der gewählte Hardlink wurde ausgepackt")
EndProcedureUnit

ProcedureUnit Pipe_im_TAR_wird_gemeldet_und_nicht_angelegt()
  Protected art, q.s, z.s, a.s, *a.Auftrag, st.SysStat
  For art = 1 To 2
    q = QuelleNeu("pipe" + Str(art))
    Datei(q + "/ok.txt", "ok")
    Sh("mkfifo " + q + "/pipe")
    Assert(Bool(ShCode = 0), "Voraussetzung: Pipe angelegt")
    If art = 1 : a = T + "pipe.tar" : Assert(ArchivBauen("tar", q, a), "TAR gebaut")
    Else : a = T + "pipe.tar.gz" : Assert(ArchivBauen("tar.gz", q, a), "TAR.GZ gebaut") : EndIf
    z = ZielNeu("pipe" + Str(art))
    *a = NeuAuspacken(a, z)
    AuftragSofort(*a)
    Assert(Bool(*a\Status = #St_Fehler), "Art " + Str(art) + ": Status Fehler wegen Pipe, ist " + Str(*a\Status))
    Assert(SysInfo(z + "/pipe", @st) = #False, "Art " + Str(art) + ": Pipe nicht angelegt")
    Assert(Bool(Inhalt(z + "/ok.txt") = "ok"), "Art " + Str(art) + ": normale Datei ausgepackt")
    Assert(Bool(Contains(Probleme(*a), "Sonderdatei") And Contains(Probleme(*a), "pipe")), "Art " + Str(art) + ": Pipe gemeldet: " + Probleme(*a))
  Next
EndProcedureUnit

; === Einträge und unsichere Namen =======================================================================================
ProcedureUnit PunktSlash_erzeugt_keine_Meldung()
  Protected art, q.s, z.s, a.s, *a.Auftrag
  For art = 1 To 2
    q = QuelleNeu("punkt" + Str(art))
    Datei(q + "/a.txt", "A")
    If art = 1 : a = T + "punkt.tar" : Assert(ArchivBauen("tar", q, a), "TAR gebaut")
    Else : a = T + "punkt.tar.gz" : Assert(ArchivBauen("tar.gz", q, a), "TAR.GZ gebaut") : EndIf
    z = ZielNeu("punkt" + Str(art))
    *a = NeuAuspacken(a, z)
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fertig, "Art " + Str(art) + ": Status fertig, Meldung: " + Probleme(*a))
    Assert(Bool(ListSize(*a\Probleme()) = 0), "Art " + Str(art) + ": ./ erzeugt keine Meldung: " + Probleme(*a))
    Assert(Bool(Inhalt(z + "/a.txt") = "A"), "Art " + Str(art) + ": Datei ausgepackt")
  Next
EndProcedureUnit

ProcedureUnit Unsichere_Pfade_werden_nicht_angelegt_und_gemeldet()
  Protected abs.s, py.s, art, a.s, z.s, *a.Auftrag
  abs = "/tmp/simplinc-pb-abs-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + ".txt"
  py = "import tarfile, io, sys" + #LF$
  py + "absn = sys.argv[1]" + #LF$
  py + "for name, modus in [('boese.tar', 'w'), ('boese.tar.gz', 'w:gz')]:" + #LF$
  py + "    t = tarfile.open(name, modus)" + #LF$
  py + "    for n, d in [('ok/gut.txt', b'gut'), ('../boese.txt', b'boese'), (absn, b'abs'), ('a/../../boese2.txt', b'boese2')]:" + #LF$
  py + "        i = tarfile.TarInfo(n); i.size = len(d); i.mode = 0o644" + #LF$
  py + "        t.addfile(i, io.BytesIO(d))" + #LF$
  py + "    t.close()" + #LF$
  Datei(T + "boese.py", py)
  Sh("cd " + T + " && python3 boese.py " + abs)
  Assert(Bool(ShCode = 0 And FileSize(T + "boese.tar") > 0 And FileSize(T + "boese.tar.gz") > 0), "Python hat die Test-Archive gebaut")
  For art = 1 To 2
    If art = 1 : a = T + "boese.tar" : Else : a = T + "boese.tar.gz" : EndIf
    z = ZielNeu("boese" + Str(art))
    *a = NeuAuspacken(a, z)
    AuftragSofort(*a)
    Assert(Bool(Inhalt(z + "/ok/gut.txt") = "gut"), "Art " + Str(art) + ": harmloser Eintrag ausgepackt")
    Assert(Bool(FileSize(abs) = -1), "Art " + Str(art) + ": absoluter Pfad nicht angelegt")
    If FileSize(abs) <> -1 : DeleteFile(abs) : EndIf
    Assert(Bool(FileSize(T + "boese.txt") = -1 And Bool(FileSize(z + "/boese.txt") = -1)), "Art " + Str(art) + ": ../boese.txt nicht angelegt")
    Assert(Bool(FileSize(T + "boese2.txt") = -1 And Bool(FileSize(z + "/boese2.txt") = -1)), "Art " + Str(art) + ": a/../../boese2.txt nicht angelegt")
    Assert(Bool(*a\Status = #St_Fehler And ListSize(*a\Probleme()) >= 2), "Art " + Str(art) + ": unsichere Einträge gemeldet: " + Probleme(*a))
    Assert(Bool(Contains(Probleme(*a), "Unsicherer Eintrag") And Contains(Probleme(*a), "../boese.txt")), "Art " + Str(art) + ": Meldung nennt den Eintrag: " + Probleme(*a))
  Next
EndProcedureUnit

ProcedureUnit Abgeschnittenes_TarGz_und_Tar_melden_Problem()
  Protected q.s, art, a.s, kurz.s, z.s, n, *a.Auftrag
  q = QuelleNeu("kurz")
  Gross(q + "/gross.bin", 200 * 1024, 7)
  For art = 1 To 2
    If art = 1 : a = T + "ganz.tar" : Assert(ArchivBauen("tar", q, a), "TAR gebaut")
    Else : a = T + "ganz.tar.gz" : Assert(ArchivBauen("tar.gz", q, a), "TAR.GZ gebaut") : EndIf
    n = FileSize(a) / 2
    Assert(Bool(n > 100), "Voraussetzung: halbes Archiv lang genug, " + Str(n))
    If art = 1 : kurz = T + "kurz.tar" : Else : kurz = T + "kurz.tar.gz" : EndIf
    Sh("head -c " + Str(n) + " " + a + " > " + kurz)
    z = ZielNeu("kurz" + Str(art))
    *a = NeuAuspacken(kurz, z)
    AuftragSofort(*a)
    Assert(Bool(*a\Status = #St_Fehler), "Art " + Str(art) + ": Problem gemeldet, Status " + Str(*a\Status))
    Assert(Bool(ListSize(*a\Probleme()) >= 1), "Art " + Str(art) + ": Problemtext vorhanden: " + Probleme(*a))
    Assert(Bool(FileSize(z + "/gross.bin") = -1), "Art " + Str(art) + ": keine halbe Datei")
    Assert(Bool(BaumListe(z) = ""), "Art " + Str(art) + ": Ziel leer: " + BaumListe(z))
    Assert(ZwischenAnzahl(z) = 0, "Art " + Str(art) + ": keine Zwischendatei")
  Next
EndProcedureUnit

; === Quarantäne (nur macOS) =============================================================================================
CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
Procedure.s XattrQuarantaene(pfad.s)
  Protected s.s = Sh("/usr/bin/xattr -p com.apple.quarantine " + pfad)
  If ShCode <> 0 : ProcedureReturn "" : EndIf
  ProcedureReturn ReplaceString(ReplaceString(s, #LF$, ""), #CR$, "")
EndProcedure

ProcedureUnit Quarantaene_wandert_auf_Dateien_und_neue_Ordner()
  Protected NewList arten.s(), art.s, q.s, z.s, a.s, *a.Auftrag, wert.s = "0081;00000000;Tests;"
  Formate(arten())
  ForEach arten()
    art = arten()
    q = QuelleNeu("quar_" + art)
    CreateDirectory(q + "/neu")
    Datei(q + "/datei.txt", "datei")
    Datei(q + "/neu/in.txt", "innen")
    a = T + "quarantaene." + art
    Assert(ArchivBauen(art, q, a), art + ": Archiv gebaut")
    Sh("/usr/bin/xattr -w com.apple.quarantine '" + wert + "' " + a)
    Assert(Bool(ShCode = 0), art + ": Quarantäne am Archiv gesetzt")
    z = ZielNeu("quar_" + art)
    *a = NeuAuspacken(a, z)
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fertig, art + ": Status fertig" + Probleme(*a))
    Assert(XattrQuarantaene(z + "/datei.txt") = wert, art + ": Datei trägt Quarantäne: " + XattrQuarantaene(z + "/datei.txt"))
    Assert(XattrQuarantaene(z + "/neu") = wert, art + ": neuer Ordner trägt Quarantäne: " + XattrQuarantaene(z + "/neu"))
    Assert(XattrQuarantaene(z + "/neu/in.txt") = wert, art + ": Datei im Ordner trägt Quarantäne: " + XattrQuarantaene(z + "/neu/in.txt"))
  Next
EndProcedureUnit
CompilerEndIf
