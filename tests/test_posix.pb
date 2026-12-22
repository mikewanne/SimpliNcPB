; Tests der Systemschicht (nur Wegwerf-Ordner). Prüft besonders: stat-Struktur, O_EXCL, RENAME_EXCL, Symlink.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/plattform/posix.pbi"
PureUnitOptions(ThreadOnly)

Global T.s

ProcedureUnitBefore Ordner()
  T = GetTemporaryDirectory() + "simplinc-pb-posix-" + Str(ElapsedMilliseconds()) + Str(Random(99999)) + "/"
  CreateDirectory(T)
EndProcedureUnit

ProcedureUnitAfter Weg()
  If FindString(T, "simplinc-pb-posix-") : DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : EndIf
EndProcedureUnit

Procedure Datei(pfad.s, inhalt.s)
  If CreateFile(0, pfad) : WriteString(0, inhalt) : CloseFile(0) : EndIf
EndProcedure

ProcedureUnit Stat_Struktur_passt()
  Protected st.SysStat
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Assert(SizeOf(SysStat) = 144, "144 Bytes")
  CompilerEndIf
  Datei(T + "a.txt", "12345")
  Assert(SysInfo(T + "a.txt", @st))
  Assert(st\Groesse = 5, "Größe " + Str(st\Groesse))
  Assert(SysTyp(@st) = #SYS_S_IFREG, "regulär")
  Assert(st\Ino > 0 And st\MSek > 1700000000, "Inode und Änderungszeit plausibel")
  Assert(SysInfo(T, @st) And SysTyp(@st) = #SYS_S_IFDIR, "Ordner")
  Assert(Not SysInfo(T + "fehlt", @st), "fehlt")
EndProcedureUnit

ProcedureUnit Exklusiv_anlegen()
  Protected fd = SysAnlegenExklusiv(T + "neu.bin")
  Assert(fd >= 0, "angelegt")
  Assert(SysAllesSchreiben(fd, @"x", 2))
  SysClose(fd)
  Assert(SysAnlegenExklusiv(T + "neu.bin") = -1 And SysErrno() = #SYS_EEXIST, "zweites Mal: EEXIST")
  Protected st.SysStat
  SysInfo(T + "neu.bin", @st)
  Assert((st\Mode & $1FF) = $1A4 Or (st\Mode & $1FF) = $1A4 & ~$12, "Rechte 0644 (minus umask)")
EndProcedureUnit

ProcedureUnit Exklusiv_folgt_keinem_Symlink()
  Datei(T + "opfer.txt", "bleibt")
  SysSymlink(T + "opfer.txt", T + "falle")
  Assert(SysAnlegenExklusiv(T + "falle") = -1, "nicht über Symlink")
  Assert(FileSize(T + "opfer.txt") = 6, "Opfer unverändert")
EndProcedureUnit

ProcedureUnit Umbenennen_ohne_Ueberschreiben()
  Datei(T + "a", "A") : Datei(T + "b", "BB")
  Assert(SysUmbenennenOhneUeberschreiben(T + "a", T + "b") = #SYS_EEXIST, "Konflikt statt Überschreiben")
  Assert(FileSize(T + "b") = 2 And FileSize(T + "a") = 1, "beide unverändert")
  Assert(SysUmbenennenOhneUeberschreiben(T + "a", T + "c") = 0 And FileSize(T + "c") = 1)
  Assert(SysUmbenennenErsetzen(T + "c", T + "b") = 0 And FileSize(T + "b") = 1, "Ersetzen nur ausdrücklich")
EndProcedureUnit

ProcedureUnit Symlink_lesen()
  SysSymlink("ziel/mit ümlaut.txt", T + "l")
  Protected st.SysStat
  Assert(SysInfo(T + "l", @st) And SysTyp(@st) = #SYS_S_IFLNK, "lstat sieht den Link")
  Assert(SysLinkZiel(T + "l") = "ziel/mit ümlaut.txt", "Linkziel mit Umlaut")
EndProcedureUnit

ProcedureUnit Lesen_und_Metadaten()
  Protected fd, *b = AllocateMemory(16), n, st1.SysStat, st2.SysStat
  Datei(T + "q", "Hallo")
  SetFileDate(T + "q", #PB_Date_Modified, Date(2020, 1, 2, 3, 4, 5))
  fd = SysOeffnenLesen(T + "q")
  Assert(fd >= 0)
  n = SysRead(fd, *b, 16)
  SysClose(fd)
  Assert(n = 5 And PeekS(*b, 5, #PB_Ascii) = "Hallo")
  Datei(T + "z", "Hallo")
  Assert(SysCopyfile(T + "q", T + "z", 0, #SYS_COPYFILE_METADATA) = 0, "copyfile Metadaten")
  SysInfo(T + "q", @st1) : SysInfo(T + "z", @st2)
  Assert(st1\MSek = st2\MSek, "Änderungszeit übernommen")
  FreeMemory(*b)
EndProcedureUnit

ProcedureUnit Zwischenname_eindeutig()
  Protected a.s = SysZwischenName(), b.s = SysZwischenName()
  Assert(a <> b And StartsWith(a, #SYS_TMP_PRAEFIX$))
EndProcedureUnit

ProcedureUnit Papierkorb_in_Wegwerfordner()
  Datei(T + "weg-damit-" + Str(Random(99999)) + ".txt", "x")
  ; nur prüfen, dass der Aufruf funktioniert – die Datei landet im echten Papierkorb (Wegwerfdatei)
  If ExamineDirectory(0, T, "weg-damit-*")
    NextDirectoryEntry(0)
    Protected p.s = T + DirectoryEntryName(0)
    FinishDirectory(0)
    Assert(SysInDenPapierkorb(p), "in den Papierkorb")
    Assert(FileSize(p) = -1, "weg aus dem Ordner")
  EndIf
EndProcedureUnit

ProcedureUnit NFC_Vergleich()
  Protected nfd.s = "A" + Chr($0308) + "pfel"        ; zerlegt wie von macOS geliefert
  Assert(Len(nfd) = 6 And Len(SysNFC(nfd)) = 5, "zusammengesetzt")
  Assert(SysNFC(nfd) = "Äpfel", "gleich dem getippten Wort")
  Assert(SysNFC("") = "" And SysNFC("abc") = "abc")
EndProcedureUnit
