; posix.pbi – sichere Dateisystem-Aufrufe für macOS (Claude, 20.12.2026)
; Grundlage für Stufe 2 (STUFE2_ENTWURF.md + DeepSeek-Befunde):
;  - Zwischendateien exklusiv anlegen: open(O_CREAT|O_EXCL|O_NOFOLLOW) – über eine C-Hilfsfunktion, weil open()
;    variadisch ist und variadische Argumente auf Apple Silicon anders übergeben werden (ImportC wäre falsch).
;  - Veröffentlichen ohne Überschreiben: renamex_np(RENAME_EXCL) → EEXIST ist ein Konflikt, nie ein Überschreiben.
;  - lstat für Geräte-/Inode-/Größen-/Zeitvergleich (Struktur für arm64 macOS, mit Test geprüft).
;  - copyfile(COPYFILE_METADATA) für Rechte, Zeiten, xattrs, ACLs.
EnableExplicit

CompilerIf #PB_Compiler_OS <> #PB_OS_MacOS
  XIncludeFile "posix_linux.pbi"            ; gleiche Namen, andere Systemaufrufe
CompilerElse
#SYS_O_RDONLY = $0000
#SYS_EEXIST = 17
#SYS_EXDEV = 18
#SYS_ENOSPC = 28
#SYS_ENOTSUP = 45
#SYS_ENAMETOOLONG = 63
#SYS_ENOTEMPTY = 66
#SYS_EINVAL = 22
#SYS_ENOENT = 2
#SYS_RENAME_EXCL = $4
#SYS_COPYFILE_METADATA = 7
#SYS_LOCK_EX = 2
#SYS_LOCK_NB = 4
#SYS_S_IFMT = $F000
#SYS_S_IFDIR = $4000
#SYS_S_IFREG = $8000
#SYS_S_IFLNK = $A000

; struct stat (64-Bit-Inode, arm64 macOS), 144 Bytes
Structure SysStat
  Dev.l
  Mode.w
  NLink.w
  Ino.q
  Uid.l
  Gid.l
  RDev.l
  Pad.l
  ASek.q : ANano.q
  MSek.q : MNano.q
  CSek.q : CNano.q
  BSek.q : BNano.q
  Groesse.q
  Bloecke.q
  BlockGr.l
  Flags.l
  Gen.l
  LSpare.l
  QSpare1.q
  QSpare2.q
EndStructure

HeaderSection
  #include <fcntl.h>
  #include <sys/xattr.h>
  /* Kennzeichen „aus dem Internet geladen“ übernehmen, damit macOS ausgepackte Dateien genauso prüft */
  int sp_quarantaene(const char *von, const char *nach) {
    char p[1024]; ssize_t n = getxattr(von, "com.apple.quarantine", p, sizeof p, 0, 0);
    return n > 0 ? setxattr(nach, "com.apple.quarantine", p, n, 0, 0) : 1;
  }
  /* PureBasic 6.50: Der ZIP-Leser (libarchive, steckt fest im Programm) rechnet als UTF-8 markierte Namen nach ASCII um; beim ersten
     Umlaut endet die Liste ohne Fehler. Betrifft ZIPs von Windows und Python (gefunden 22.12.2026, auf Linux schon in posix_linux.pbi
     behoben). Dieses iconv_open gilt nur im eigenen Programm, Systembibliotheken benutzen weiter ihr eigenes. */
  #include <dlfcn.h>
  #include <string.h>
  void *sp_iconv_open(const char *nach, const char *von) __asm("_iconv_open");
  void *sp_iconv_open(const char *nach, const char *von) {
    static void *(*echt)(const char *, const char *);
    if (!echt) echt = (void *(*)(const char *, const char *))dlsym(RTLD_NEXT, "iconv_open");
    if (!echt) return (void *)-1;
    if (von && !strcmp(von, "UTF-8")) nach = "UTF-8";
    return echt(nach, von);
  }
  int sp_open_excl(const char *p, int modus) { return open(p, 0x0001 | 0x0200 | 0x0800 | 0x0100 | 0x01000000, modus); }
  int sp_open_lesen(const char *p) { return open(p, 0x0000 | 0x0100 | 0x01000000); }
  int sp_open_sperre(const char *p) { return open(p, 0x0002 | 0x0200 | 0x01000000, 0600); }
  /* Rechte und Änderungszeit einer eigenen Datei oder eines eigenen Ordners, nie über einen Link. modus/sek 0 = lassen */
  #include <sys/stat.h>
  #include <unistd.h>
  int sp_rechte_zeit(const char *p, int modus, long long sek) {
    struct timespec t[2]; int e = 0, fd = open(p, O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) return -1;
    if (sek) { t[0].tv_sec = 0; t[0].tv_nsec = UTIME_OMIT; t[1].tv_sec = sek; t[1].tv_nsec = 0; if (futimens(fd, t) != 0) e = -1; }
    if (modus && fchmod(fd, modus & 0777) != 0) e = -1;
    close(fd);
    return e;
  }
EndHeaderSection

ImportC ""
  SysRead.i(fd.l, *puffer, anzahl.i) As "_read"
  SysSofortEnde(code.l) As "__exit"
  SysAusgabeLeeren.l(*strom) As "_fflush"
  SysWrite.i(fd.l, *puffer, anzahl.i) As "_write"
  SysClose.l(fd.l) As "_close"
  SysFsync.l(fd.l) As "_fsync"
  SysFstat.l(fd.l, *st.SysStat) As "_fstat"
  SysLstat.l(pfad.p-utf8, *st.SysStat) As "_lstat"
  SysRename.l(alt.p-utf8, neu.p-utf8) As "_rename"
  SysRenamex.l(alt.p-utf8, neu.p-utf8, flags.l) As "_renamex_np"
  SysUnlink.l(pfad.p-utf8) As "_unlink"
  SysRmdir.l(pfad.p-utf8) As "_rmdir"
  SysAclNeu.i(anzahl.l) As "_acl_init"
  SysAclSetzen.l(pfad.p-utf8, art.l, *liste) As "_acl_set_file"
  SysAclFrei.l(*liste) As "_acl_free"
  SysMkdir.l(pfad.p-utf8, modus.u) As "_mkdir"
  SysSymlink.l(ziel.p-utf8, pfad.p-utf8) As "_symlink"
  SysReadlink.i(pfad.p-utf8, *puffer, groesse.i) As "_readlink"
  SysCopyfile.l(von.p-utf8, nach.p-utf8, state.i, flags.l) As "_copyfile"
  SysClonefile.l(von.p-utf8, nach.p-utf8, flags.l) As "_clonefile"
  SysLchflags.l(pfad.p-utf8, flags.l) As "_lchflags"
  SysFlock.l(fd.l, op.l) As "_flock"
  SysErrnoZeiger.i() As "___error"
  SysGetpid.l() As "_getpid"
  SysKill.l(pid.l, signal.l) As "_kill"
  SysTime.q(*t) As "_time"
  SysRealpath.i(pfad.p-utf8, *aus) As "_realpath"
EndImport
CompilerEndIf

; lstat liefert UTC-Sekunden, PureBasic-Datumsbefehle (Date, FormatDate, DirectoryEntryDate) rechnen in Ortszeit.
; Umrechnung über den aktuellen Abstand (Sommerzeit-genau genug für Anzeigen; geprüft 20.12.2026).
Procedure.q SysOrtszeit(utc.q)
  ProcedureReturn ConvertDate(utc, #PB_Date_LocalTime)      ; mit der Sommerzeit des jeweiligen Tages, nicht der von heute
EndProcedure

Procedure.i SysQuarantaeneUebernehmen(von.s, nach.s)
  Protected *a = UTF8(von), *b = UTF8(nach), e.l
  ! v_e = sp_quarantaene((const char*)p_a, (const char*)p_b);
  FreeMemory(*a) : FreeMemory(*b)
  ProcedureReturn Bool(e = 0)
EndProcedure

Procedure.i SysRechteZeit(pfad.s, modus.i, sek.q)
  Protected *u = UTF8(pfad), e.l, m.l = modus, s.q = sek
  ! v_e = sp_rechte_zeit((const char*)p_u, (int)v_m, (long long)v_s);
  FreeMemory(*u)
  ProcedureReturn Bool(e = 0)
EndProcedure

Procedure.i SysErrno()
  Protected *e.Long = SysErrnoZeiger()
  If *e : ProcedureReturn *e\l : EndIf
  ProcedureReturn 0
EndProcedure

; Legt pfad exklusiv an (nie über einen Symlink, nie über eine vorhandene Datei). Rückgabe: fd ≥ 0 oder -1.
Procedure.i SysAnlegenExklusiv(pfad.s, modus.i = $1A4)   ; 0644
  Protected *u = UTF8(pfad), fd.l, m.l = modus
  ! v_fd = sp_open_excl((const char*)p_u, (int)v_m);
  FreeMemory(*u)
  ProcedureReturn fd
EndProcedure

Procedure.i SysOeffnenLesen(pfad.s)
  Protected *u = UTF8(pfad), fd.l
  ! v_fd = sp_open_lesen((const char*)p_u);
  FreeMemory(*u)
  ProcedureReturn fd
EndProcedure

Procedure.i SysOeffnenSperrdatei(pfad.s)
  Protected *u = UTF8(pfad), fd.l
  ! v_fd = sp_open_sperre((const char*)p_u);
  FreeMemory(*u)
  ProcedureReturn fd
EndProcedure

; Schreibt alles (write kann kürzer schreiben). Rückgabe #True oder #False (errno gesetzt).
Procedure.i SysAllesSchreiben(fd.i, *puffer, anzahl.i)
  Protected n, weg = 0
  While weg < anzahl
    n = SysWrite(fd, *puffer + weg, anzahl - weg)
    If n <= 0 : ProcedureReturn #False : EndIf
    weg + n
  Wend
  ProcedureReturn #True
EndProcedure

Procedure.i SysTyp(*st.SysStat)
  ProcedureReturn (*st\Mode & $FFFF) & #SYS_S_IFMT
EndProcedure

; lstat-Hülle: #True wenn vorhanden.
Procedure.i SysInfo(pfad.s, *st.SysStat)
  ProcedureReturn Bool(SysLstat(pfad, *st) = 0)
EndProcedure

; Ziel eines Symlinks lesen ("" bei Fehler).
Procedure.s SysLinkZiel(pfad.s)
  Protected *p = AllocateMemory(4097), n, ziel.s
  n = SysReadlink(pfad, *p, 4096)
  If n > 0 : ziel = PeekS(*p, n, #PB_UTF8 | #PB_ByteLength) : EndIf
  FreeMemory(*p)
  ProcedureReturn ziel
EndProcedure

; Echter, aufgelöster Pfad (Symlinks verfolgt). "" wenn nicht vorhanden.
Procedure.s SysEchterPfad(pfad.s)
  Protected *p = AllocateMemory(4096), ergebnis.s
  If SysRealpath(pfad, *p) : ergebnis = PeekS(*p, -1, #PB_UTF8) : EndIf
  FreeMemory(*p)
  ProcedureReturn ergebnis
EndProcedure

; Veröffentlichen ohne Überschreiben. Rückgabe 0 ok, sonst errno (EEXIST = Konflikt).
; Kann das Dateisystem RENAME_EXCL nicht (ENOTSUP/EINVAL, z. B. manche Netzlaufwerke), wird nur umbenannt,
; wenn das Ziel nicht existiert – dann ohne Atomaritätszusage (dokumentiert, DeepSeek-Befund 1).
Procedure.i SysUmbenennenOhneUeberschreiben(alt.s, neu.s)
  Protected st.SysStat, e
  If SysRenamex(alt, neu, #SYS_RENAME_EXCL) = 0 : ProcedureReturn 0 : EndIf
  e = SysErrno()
  If e = #SYS_ENOTSUP Or e = #SYS_EINVAL
    If SysInfo(neu, @st) : ProcedureReturn #SYS_EEXIST : EndIf
    If SysRename(alt, neu) = 0 : ProcedureReturn 0 : EndIf
    ProcedureReturn SysErrno()
  EndIf
  ProcedureReturn e
EndProcedure

; Ersetzen (nur nach ausdrücklicher Zustimmung). Rückgabe 0 ok, sonst errno.
Procedure.i SysUmbenennenErsetzen(alt.s, neu.s)
  If SysRename(alt, neu) = 0 : ProcedureReturn 0 : EndIf
  ProcedureReturn SysErrno()
EndProcedure

; Sofort-Kopie (APFS): Die Kopie teilt sich die Daten mit dem Original, bis eines von beiden geändert wird. Alles oder nichts, nie über
; eine vorhandene Datei, samt Rechten, Zeiten und Attributen. #False = geht hier nicht (anderes Laufwerk oder Dateisystem, Ziel da …).
; Nur in der Cloud liegende Dateien (SF_DATALESS) nicht: Die sollen beim Kopieren wirklich geladen werden.
Procedure.i SysKlonen(von.s, nach.s, *st.SysStat, mitAcl.i)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If *st\Flags & $40000000 : ProcedureReturn #False : EndIf
    ProcedureReturn Bool(SysClonefile(von, nach, 1 | IIfI(mitAcl, 4, 0)) = 0)             ; CLONE_NOFOLLOW, CLONE_ACL
  CompilerElse
    ProcedureReturn #False                                                               ; ext4 kann es nicht
  CompilerEndIf
EndProcedure

; Metadaten auf eine Zwischendatei übertragen, die danach noch umbenannt wird. „Geschützt“ (Finder) und Löschverbote in der Rechteliste
; würden genau das verhindern (gefunden 22.12.2026: Kopie scheiterte, ein unlöschbarer Rest blieb). Die kommen mit SysSchutzNachziehen
; erst dann dazu, wenn die Datei ihren richtigen Namen hat.
#SYS_SCHUTZ = $00060006                   ; UF_IMMUTABLE, UF_APPEND, SF_IMMUTABLE, SF_APPEND
Procedure SysSchutzLoesen(pfad.s, *st.SysStat)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    SysLchflags(pfad, *st\Flags & ~#SYS_SCHUTZ)
  CompilerEndIf
EndProcedure

; Eigene Zwischendatei löschen, auch wenn sie „Geschützt“ oder ein Löschverbot mitbekommen hat (vom Original oder vom Ordner geerbt)
Procedure SysZwischenWeg(pfad.s)
  Protected st.SysStat, *leer
  If SysUnlink(pfad) = 0 Or Not SysInfo(pfad, @st) : ProcedureReturn : EndIf
  SysSchutzLoesen(pfad, @st)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    *leer = SysAclNeu(0) : If *leer : SysAclSetzen(pfad, $100, *leer) : SysAclFrei(*leer) : EndIf      ; ACL_TYPE_EXTENDED, leere Liste
  CompilerEndIf
  SysUnlink(pfad)
EndProcedure

Procedure SysMetadatenVorab(von.s, nach.s, *st.SysStat)
  Protected ok
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    ok = Bool(SysCopyfile(von, nach, 0, #SYS_COPYFILE_METADATA & ~1) = 0)                 ; ohne COPYFILE_ACL
    If *st\Flags & #SYS_SCHUTZ : SysSchutzLoesen(nach, *st) : EndIf
  CompilerElse
    ok = Bool(SysCopyfile(von, nach, 0, #SYS_COPYFILE_METADATA) = 0)
  CompilerEndIf
  ; Manche Netzlaufwerke nehmen nicht alles an und brechen dann mittendrin ab: Rechte und Datum wenigstens einzeln versuchen
  If Not ok And SysTyp(*st) = #SYS_S_IFREG : SysRechteZeit(nach, (*st\Mode & $1FF) | $180, *st\MSek) : EndIf
EndProcedure

Procedure SysSchutzNachziehen(von.s, nach.s, *st.SysStat)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If SysCopyfile(von, nach, 0, (1 << 16) | 1) = 1 : SysCopyfile(von, nach, 0, 1) : EndIf      ; COPYFILE_CHECK: gibt es eine Rechteliste?
    If *st\Flags & #SYS_SCHUTZ : SysLchflags(nach, *st\Flags) : EndIf
  CompilerEndIf
EndProcedure

Procedure.s SysFehlerText(e.i)
  Select e
    Case 0 : ProcedureReturn ""
    Case #SYS_ENOSPC : ProcedureReturn "Kein Platz mehr auf dem Ziel"
    Case 13, 1 : ProcedureReturn "Keine Berechtigung"
    Case #SYS_ENOENT : ProcedureReturn "Nicht gefunden"
    Case #SYS_EEXIST : ProcedureReturn "Ziel existiert bereits"
    Case #SYS_EXDEV : ProcedureReturn "Anderes Laufwerk"
    Case 30 : ProcedureReturn "Nur lesbares Laufwerk"
    Case #SYS_ENAMETOOLONG : ProcedureReturn "Name zu lang"
    Case #SYS_ENOTEMPTY : ProcedureReturn "Ordner ist nicht leer"
    Case 5 : ProcedureReturn "Ein-/Ausgabefehler"
  EndSelect
  ProcedureReturn "Systemfehler " + Str(e)
EndProcedure

; Zufälliger Zwischenname mit festem Merkmal (Startbereinigung erkennt nur diese)
#SYS_TMP_PRAEFIX$ = ".simplinc-pb-tmp-"
Procedure.s SysZwischenName()
  ProcedureReturn #SYS_TMP_PRAEFIX$ + Str(SysGetpid()) + "-" + Hex(Random($7FFFFFFF)) + Hex(Random($7FFFFFFF))
EndProcedure

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS       ; Linux: posix_linux.pbi
; macOS-Papierkorb (NSFileManager), threadfest mit eigenem Autorelease-Pool. Rückgabe #True bei Erfolg.
; *ort (kann 0 sein) bekommt den Platz im Papierkorb, "" = unbekannt. Den Papierkorb auflisten darf die App nicht, die eigene Datei
; über diesen Pfad ansehen und zurückholen schon (geprüft 24.12.2026 mit einer App ohne Festplattenvollzugriff).
Procedure.i SysInKorb(pfad.s, *ort.String)
  Protected pool, fm, url, ok, neu.i, *u
  If *ort : *ort\s = "" : EndIf
  pool = CocoaMessage(0, 0, "NSAutoreleasePool new")
  fm = CocoaMessage(0, 0, "NSFileManager defaultManager")
  url = CocoaMessage(0, 0, "NSURL fileURLWithPath:$", @pfad)
  If fm And url
    ok = CocoaMessage(0, fm, "trashItemAtURL:", url, "resultingItemURL:", @neu, "error:", 0)
    If ok And neu And *ort
      neu = CocoaMessage(0, neu, "path") : If neu : *u = CocoaMessage(0, neu, "UTF8String") : EndIf
      If *u : *ort\s = PeekS(*u, -1, #PB_UTF8) : EndIf
    EndIf
  EndIf
  CocoaMessage(0, pool, "drain")
  ProcedureReturn Bool(ok <> 0)
EndProcedure

Procedure SysKorbZettelWeg(ort.s) : EndProcedure              ; nur Linux führt neben der Datei einen Zettel

; Unicode-Normalform NFC (macOS liefert Dateinamen oft zerlegt als NFD: „a“ + „¨“). Nur zum VERGLEICHEN verwenden
; (Filter), nie für Dateipfade – der echte Name bleibt unverändert. Geprüft 20.12.2026.
Procedure.s SysNFC(text.s)
  Protected pool, ns, nfc, *u, ergebnis.s = text, *z.Character = @text
  If text = "" : ProcedureReturn "" : EndIf
  While *z\c <> 0 And *z\c < 128 : *z + SizeOf(Character) : Wend
  If *z\c = 0 : ProcedureReturn text : EndIf          ; reines ASCII ist schon NFC (Tempo beim Filtern, 22.12.2026)
  pool = CocoaMessage(0, 0, "NSAutoreleasePool new")
  ns = CocoaMessage(0, 0, "NSString stringWithString:$", @text)
  If ns
    nfc = CocoaMessage(0, ns, "precomposedStringWithCanonicalMapping")
    If nfc
      *u = CocoaMessage(0, nfc, "UTF8String")
      If *u : ergebnis = PeekS(*u, -1, #PB_UTF8) : EndIf
    EndIf
  EndIf
  CocoaMessage(0, pool, "drain")
  ProcedureReturn ergebnis
EndProcedure
CompilerEndIf

Procedure.i SysInDenPapierkorb(pfad.s)
  ProcedureReturn SysInKorb(pfad, 0)
EndProcedure

; Aus dem Papierkorb zurück an den alten Platz, überschreibt nie. Rückgabe 0 ok, sonst errno.
Procedure.i SysAusKorb(ort.s, nach.s)
  Protected e = SysUmbenennenOhneUeberschreiben(ort, nach)
  If e = 0 : SysKorbZettelWeg(ort) : EndIf
  ProcedureReturn e
EndProcedure

; Stand eines Programmbündels (.app): ändert sich mit jedem Update und mit einem eigenen Symbol. "" = kein Bündel. Nur im Thread rufen.
Procedure.s SysBuendelMarke(pfad.s)
  Protected st.SysStat, m.s, echt.s = pfad
  If LCase(Right(pfad, 4)) <> ".app" Or Not SysInfo(pfad, @st) : ProcedureReturn "" : EndIf
  If SysTyp(@st) = #SYS_S_IFLNK : echt = SysEchterPfad(pfad) : If echt = "" Or Not SysInfo(echt, @st) : ProcedureReturn "" : EndIf : EndIf
  If SysTyp(@st) <> #SYS_S_IFDIR : ProcedureReturn "" : EndIf
  m = Str(st\Ino) + "." + Str(st\MSek) + "." + Str(st\MNano)
  If SysInfo(echt + "/Contents/Info.plist", @st) : m + "." + Str(st\Ino) + "." + Str(st\MSek) + "." + Str(st\Groesse) : EndIf
  ProcedureReturn m
EndProcedure
