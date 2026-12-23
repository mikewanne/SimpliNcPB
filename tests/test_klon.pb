; Tests für die Sofort-Kopie (clonefile) in auftraege.pbi und die zugehörigen Randfälle.
; Nur Wegwerf-Ordner unter GetTemporaryDirectory() mit Präfix simplinc-pb-, nie echte Daten.
; Konfliktfragen beantwortet TestFrage() über AuftragFrageHandler (kein Dialog).
; Nach JEDEM Test prüft ProcedureUnitAfter: keine .simplinc-pb-tmp-* übrig, Journal leer.
; Geschützte Dateien (chflags uchg, ACL, xattr) gibt es nur auf macOS; sie werden dort vor dem Aufräumen gelöst.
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

Global T.s, ShCode.i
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

; xattr über libc (python3), damit es auf macOS und Linux gleich funktioniert
Procedure.s XattrRoh(op.s, pfad.s, name.s, wert.s)
  Protected py.s
  py = "import ctypes, sys" + #LF$
  py + "libc = ctypes.CDLL(None, use_errno=True)" + #LF$
  py + "op = sys.argv[1]; p = sys.argv[2].encode(); n = sys.argv[3].encode()" + #LF$
  py + "if sys.platform == 'darwin':" + #LF$
  py + "    libc.getxattr.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.c_uint32, ctypes.c_int]" + #LF$
  py + "    libc.getxattr.restype = ctypes.c_ssize_t" + #LF$
  py + "    libc.setxattr.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_char_p, ctypes.c_size_t, ctypes.c_uint32, ctypes.c_int]" + #LF$
  py + "    libc.setxattr.restype = ctypes.c_int" + #LF$
  py + "else:" + #LF$
  py + "    libc.getxattr.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_void_p, ctypes.c_size_t]" + #LF$
  py + "    libc.getxattr.restype = ctypes.c_ssize_t" + #LF$
  py + "    libc.setxattr.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_char_p, ctypes.c_size_t, ctypes.c_int]" + #LF$
  py + "    libc.setxattr.restype = ctypes.c_int" + #LF$
  py + "if op == 'set':" + #LF$
  py + "    v = sys.argv[4].encode()" + #LF$
  py + "    r = libc.setxattr(p, n, v, len(v), 0, 0) if sys.platform == 'darwin' else libc.setxattr(p, n, v, len(v), 0)" + #LF$
  py + "    sys.exit(0 if r == 0 else 1)" + #LF$
  py + "buf = ctypes.create_string_buffer(4096)" + #LF$
  py + "l = libc.getxattr(p, n, buf, 4096, 0, 0) if sys.platform == 'darwin' else libc.getxattr(p, n, buf, 4096)" + #LF$
  py + "if l < 0: sys.exit(1)" + #LF$
  py + "sys.stdout.write(buf.raw[:l].decode())" + #LF$
  Datei(T + "xattr.py", py)
  If op = "set"
    ProcedureReturn Sh("python3 " + T + "xattr.py" + " set " + PfadArg(pfad) + " " + PfadArg(name) + " " + PfadArg(wert))
  EndIf
  ProcedureReturn Sh("python3 " + T + "xattr.py" + " get " + PfadArg(pfad) + " " + PfadArg(name))
EndProcedure

Procedure.i XattrSetzen(pfad.s, name.s, wert.s)
  XattrRoh("set", pfad, name, wert)
  ProcedureReturn Bool(ShCode = 0)
EndProcedure

Procedure.s XattrLesen(pfad.s, name.s)
  Protected s.s = XattrRoh("get", pfad, name, "")
  If ShCode <> 0 : ProcedureReturn "" : EndIf
  ProcedureReturn ReplaceString(ReplaceString(s, #LF$, ""), #CR$, "")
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

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Ordner()
  T = GetTemporaryDirectory() + "simplinc-pb-klon-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + "/"
  CreateDirectory(T) : CreateDirectory(T + "q") : CreateDirectory(T + "z")
  AuftragJournalDatei = T + "journal.json"
  ClearMap(JournalOffen())
  AuftragSchonend = #False
  AuftragFenster = -1
  AuftragFrageHandler = @TestFrage()
  AuftragOhneKlon = #False
  FrageAnzahl = 0 : FrageKonflikte = 0
  FrageAntwort = #A_Abbrechen
  ClearStructure(@FrageLetzte, Frage)
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  Assert(ZwischenAnzahl(T) = 0, "keine .simplinc-pb-tmp-* im Testordner übrig")
  Assert(Bool(MapSize(JournalOffen()) = 0), "Journal im Speicher leer, Einträge: " + Str(MapSize(JournalOffen())))
  Assert(Bool(JournalAnzahl() = 0), "Journal-Datei ohne offene Einträge")
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Sh("chflags -R nouchg " + T + " 2>/dev/null; chmod -RN " + PfadArg(T) + " 2>/dev/null")
  CompilerEndIf
  If StartsWith(T, GetTemporaryDirectory() + "simplinc-pb-")
    Sh("chmod -R u+rwx " + T)
    Sh("rm -rf " + T)
    DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

; === Kopieren mit Sofort-Kopie ==========================================================================================
ProcedureUnit Klon_gleiche_Daten_und_getrennte_Aenderung()
  Protected *a.Auftrag, q.SysStat, z.SysStat
  Assert(AuftragOhneKlon = #False, "Voraussetzung: Sofort-Kopie erlaubt")
  Datei(T + "q/orig.txt", "ORIGINAL-INHALT")
  Sh("chmod 640 " + T + "q/orig.txt")
  SetFileDate(T + "q/orig.txt", #PB_Date_Modified, Date(2024, 7, 15, 12, 34, 56))
  Assert(XattrSetzen(T + "q/orig.txt", "user.spbtest", "wert-1"), "xattr gesetzt")
  SysInfo(T + "q/orig.txt", @q)
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/orig.txt")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Status fertig" + Probleme(*a))
  SysInfo(T + "z/orig.txt", @z)
  Assert(Bool(Inhalt(T + "z/orig.txt") = "ORIGINAL-INHALT"), "gleicher Inhalt")
  Assert(Bool(z\MSek = q\MSek), "gleiches Datum: " + Str(z\MSek) + " / " + Str(q\MSek))
  Assert(Bool((z\Mode & $1FF) = (q\Mode & $1FF)), "gleiche Rechte: " + Str(z\Mode & $1FF))
  Assert(XattrLesen(T + "z/orig.txt", "user.spbtest") = "wert-1", "xattr übernommen: " + XattrLesen(T + "z/orig.txt", "user.spbtest"))
  Datei(T + "q/orig.txt", "ORIGINAL-GEAENDERT")
  Assert(Bool(Inhalt(T + "z/orig.txt") = "ORIGINAL-INHALT"), "Original ändern lässt die Kopie unverändert")
  Datei(T + "z/orig.txt", "KOPIE-GEAENDERT")
  Assert(Bool(Inhalt(T + "q/orig.txt") = "ORIGINAL-GEAENDERT"), "Kopie ändern lässt das Original unverändert")
EndProcedureUnit

ProcedureUnit Symlink_bleibt_Symlink()
  Protected *a.Auftrag, st.SysStat
  CreateDirectory(T + "q/ordner")
  Datei(T + "q/ordner/ziel.txt", "ZIEL")
  SysSymlink("ziel.txt", T + "q/ordner/link")
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/ordner")
  AuftragSofort(*a)
  Assert(*a\Status = #St_Fertig, "Status fertig" + Probleme(*a))
  Assert(SysInfo(T + "z/ordner/link", @st) And SysTyp(@st) = #SYS_S_IFLNK, "Link bleibt Link")
  Assert(SysLinkZiel(T + "z/ordner/link") = "ziel.txt", "Linkziel übernommen: " + SysLinkZiel(T + "z/ordner/link"))
  Assert(Bool(Inhalt(T + "z/ordner/ziel.txt") = "ZIEL"), "Datei daneben kopiert")
EndProcedureUnit

ProcedureUnit Vorhandenes_Ziel_Ueberspringen_Ersetzen_Beide()
  Protected *a.Auftrag, fall
  For fall = 1 To 3
    DeleteDirectory(T + "z", "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : CreateDirectory(T + "z")
    Datei(T + "q/a.txt", "QUELLE") : Datei(T + "z/a.txt", "ZIEL")
    FrageKonflikte = 0
    Select fall
      Case 1 : FrageAntwort = #A_Ueberspringen
      Case 2 : FrageAntwort = #A_Ersetzen
      Case 3 : FrageAntwort = #A_Beide
    EndSelect
    *a = Neu1(#Art_Kopieren, T + "z", T + "q/a.txt")
    AuftragSofort(*a)
    Select fall
      Case 1
        Assert(*a\Status = #St_Fertig, "Überspringen: Status fertig" + Probleme(*a))
        Assert(Bool(Inhalt(T + "z/a.txt") = "ZIEL"), "Überspringen: Ziel unverändert")
        Assert(Bool(*a\Uebersprungen = 1), "Überspringen: gezählt")
      Case 2
        Assert(*a\Status = #St_Fertig, "Ersetzen: Status fertig" + Probleme(*a))
        Assert(Bool(Inhalt(T + "z/a.txt") = "QUELLE"), "Ersetzen: Ziel neu")
      Case 3
        Assert(*a\Status = #St_Fertig, "Beide: Status fertig" + Probleme(*a))
        Assert(Bool(Inhalt(T + "z/a.txt") = "ZIEL"), "Beide: Ziel bleibt")
        Assert(Bool(Inhalt(T + "z/a (2).txt") = "QUELLE"), "Beide: Kopie daneben")
    EndSelect
    Assert(Bool(Inhalt(T + "q/a.txt") = "QUELLE"), "Quelle intakt")
    Assert(FrageKonflikte = 1, "genau eine Konfliktfrage")
  Next
EndProcedureUnit

ProcedureUnit AuftragFreierName_fuer_Ordner()
  CreateDirectory(T + "z/Projekt 1.0")
  CreateDirectory(T + "z/X.app")
  Assert(AuftragFreierName(T + "z", "Projekt 1.0", #True) = "Projekt 1.0 (2)", "Projekt 1.0 → " + AuftragFreierName(T + "z", "Projekt 1.0", #True))
  Assert(AuftragFreierName(T + "z", "X.app", #True) = "X (2).app", "X.app → " + AuftragFreierName(T + "z", "X.app", #True))
EndProcedureUnit

ProcedureUnit AuftraegeErledigteEntfernen_laesst_ungemeldeten_fertigen_stehen()
  Protected *a.Auftrag, gefunden
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/egal.txt")
  *a\Status = #St_Fertig : *a\Gemeldet = #False : *a\Thread = 1
  AuftraegeErledigteEntfernen()
  ForEach AuftragListe()
    If AuftragListe() = *a : gefunden = #True : EndIf
  Next
  Assert(gefunden, "fertiger Auftrag mit Gemeldet=#False und Thread<>0 bleibt stehen")
  *a\Gemeldet = #True : *a\Thread = 0
  AuftraegeErledigteEntfernen()
  gefunden = #False
  ForEach AuftragListe()
    If AuftragListe() = *a : gefunden = #True : EndIf
  Next
  Assert(Not gefunden, "nach dem Melden wird er entfernt")
EndProcedureUnit

; === Geschützte Dateien =================================================================================================
CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
ProcedureUnit Geschuetzt_uchg_kopieren_und_ersetzen()
  Protected modus, *a.Auftrag, quelle.s, zielNeu.s, zielAlt.s, ordnerS.s, ordnerZ.s
  For modus = 0 To 1
    AuftragOhneKlon = modus
    ordnerS = T + "q/uchg" + Str(modus) : CreateDirectory(ordnerS)
    ordnerZ = T + "z/uchg" + Str(modus) : CreateDirectory(ordnerZ)
    CreateDirectory(ordnerZ + "/neu") : CreateDirectory(ordnerZ + "/alt")
    quelle = ordnerS + "/datei.txt"
    Datei(quelle, "GESCHUETZT-" + Str(modus))
    Sh("chflags uchg " + quelle)
    Assert(Contains(Sh("ls -lO " + quelle), "uchg"), "Voraussetzung: Quelle trägt uchg")
    ; Kopie an ein neues Ziel
    *a = Neu1(#Art_Kopieren, ordnerZ + "/neu", quelle)
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fertig, "OhneKlon=" + Str(modus) + ": kopiert" + Probleme(*a))
    zielNeu = ordnerZ + "/neu/datei.txt"
    Assert(Bool(Inhalt(zielNeu) = "GESCHUETZT-" + Str(modus)), "OhneKlon=" + Str(modus) + ": Inhalt der Kopie")
    Assert(Contains(Sh("ls -lO " + zielNeu), "uchg"), "OhneKlon=" + Str(modus) + ": Kopie trägt uchg")
    ; Ersetzen eines vorhandenen normalen Ziels
    Datei(ordnerZ + "/alt/datei.txt", "ALT")
    FrageAntwort = #A_Ersetzen : FrageKonflikte = 0
    *a = Neu1(#Art_Kopieren, ordnerZ + "/alt", quelle)
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fertig, "OhneKlon=" + Str(modus) + ": ersetzt" + Probleme(*a))
    zielAlt = ordnerZ + "/alt/datei.txt"
    Assert(Bool(Inhalt(zielAlt) = "GESCHUETZT-" + Str(modus)), "OhneKlon=" + Str(modus) + ": neuer Inhalt")
    Assert(Contains(Sh("ls -lO " + zielAlt), "uchg"), "OhneKlon=" + Str(modus) + ": ersetztes Ziel trägt uchg")
    Assert(ZwischenAnzahl(ordnerZ) = 0, "OhneKlon=" + Str(modus) + ": kein Rest")
  Next
  AuftragOhneKlon = #False
  Sh("chflags -R nouchg " + T)
EndProcedureUnit

ProcedureUnit Geschuetzt_ACL_kopieren_und_ersetzen()
  Protected modus, *a.Auftrag, quelle.s, zielNeu.s, zielAlt.s, ordnerS.s, ordnerZ.s
  For modus = 0 To 1
    AuftragOhneKlon = modus
    ordnerS = T + "q/acl" + Str(modus) : CreateDirectory(ordnerS)
    ordnerZ = T + "z/acl" + Str(modus) : CreateDirectory(ordnerZ)
    CreateDirectory(ordnerZ + "/neu") : CreateDirectory(ordnerZ + "/alt")
    quelle = ordnerS + "/datei.txt"
    Datei(quelle, "ACL-" + Str(modus))
    Sh("chmod +a 'everyone deny delete' " + quelle)
    Assert(Contains(Sh("ls -le " + quelle), "everyone deny delete"), "Voraussetzung: Quelle trägt ACL")
    ; Kopie an ein neues Ziel
    *a = Neu1(#Art_Kopieren, ordnerZ + "/neu", quelle)
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fertig, "OhneKlon=" + Str(modus) + ": kopiert" + Probleme(*a))
    zielNeu = ordnerZ + "/neu/datei.txt"
    Assert(Bool(Inhalt(zielNeu) = "ACL-" + Str(modus)), "OhneKlon=" + Str(modus) + ": Inhalt der Kopie")
    Assert(Contains(Sh("ls -le " + zielNeu), "everyone deny delete"), "OhneKlon=" + Str(modus) + ": Kopie trägt ACL")
    ; Ersetzen eines vorhandenen normalen Ziels
    Datei(ordnerZ + "/alt/datei.txt", "ALT")
    FrageAntwort = #A_Ersetzen : FrageKonflikte = 0
    *a = Neu1(#Art_Kopieren, ordnerZ + "/alt", quelle)
    AuftragSofort(*a)
    Assert(*a\Status = #St_Fertig, "OhneKlon=" + Str(modus) + ": ersetzt" + Probleme(*a))
    zielAlt = ordnerZ + "/alt/datei.txt"
    Assert(Bool(Inhalt(zielAlt) = "ACL-" + Str(modus)), "OhneKlon=" + Str(modus) + ": neuer Inhalt")
    Assert(Contains(Sh("ls -le " + zielAlt), "everyone deny delete"), "OhneKlon=" + Str(modus) + ": ersetztes Ziel trägt ACL")
    Assert(ZwischenAnzahl(ordnerZ) = 0, "OhneKlon=" + Str(modus) + ": kein Rest")
  Next
  AuftragOhneKlon = #False
  Sh("chmod -RN " + T)
EndProcedureUnit
CompilerEndIf
