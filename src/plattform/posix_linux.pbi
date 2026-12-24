; posix_linux.pbi – Dateisystem-Aufrufe für Linux (Claude, 22.12.2026; Roadmap P9). Übersetzt und getestet auf Zorin OS 18.2
; (x86_64, ext4) mit dem C-Backend (pbcompilerc).
; Wird von posix.pbi eingebunden und stellt dieselben Namen bereit:
;  - lstat/fstat füllen über statx eine eigene Struktur (der Aufbau von struct stat hängt unter Linux vom Prozessor ab).
;    ACHTUNG Ino: ext4 vergibt die Nummer einer gelöschten Datei sofort neu (APFS nie). „Dieselbe Datei?“ (Rückgängig,
;    Journal, Konfliktfreigabe) wäre damit unsicher. Darum mischt sp_kennung die Erstellungszeit hinein: Ino ist hier eine
;    Kennung, nicht die nackte Inode-Nummer. Harte Links bleiben gleich, ohne Erstellungszeit zählt nur die Nummer.
;  - Veröffentlichen ohne Überschreiben: renameat2(RENAME_NOREPLACE).
;  - copyfile(METADATA) gibt es nicht: Rechte, Zeiten und erweiterte Attribute überträgt sp_metadaten.
;  - Papierkorb: g_file_trash (GIO, FreeDesktop-Papierkorb). NFC: g_utf8_normalize (GLib).

#SYS_O_RDONLY = $0000
#SYS_EEXIST = 17
#SYS_EXDEV = 18
#SYS_ENOSPC = 28
#SYS_ENOTSUP = 95
#SYS_ENAMETOOLONG = 36
#SYS_ENOTEMPTY = 39
#SYS_EINVAL = 22
#SYS_ENOENT = 2
#SYS_RENAME_EXCL = 1                    ; RENAME_NOREPLACE
#SYS_COPYFILE_METADATA = 7
#SYS_LOCK_EX = 2
#SYS_LOCK_NB = 4
#SYS_S_IFMT = $F000
#SYS_S_IFDIR = $4000
#SYS_S_IFREG = $8000
#SYS_S_IFLNK = $A000

; Eigener Aufbau, gefüllt von sp_stat_fuellen (alles 64 Bit)
Structure SysStat
  Dev.q
  Mode.q
  NLink.q
  Ino.q
  Uid.q
  Gid.q
  MSek.q
  MNano.q
  BSek.q                                ; Erstellungszeit; kennt das Dateisystem keine: Änderungszeit
  Groesse.q
  Flags.q                               ; immer 0
  CSek.q                                ; letzte Statusänderung
  CNano.q
EndStructure

HeaderSection
  #ifndef _GNU_SOURCE
  #define _GNU_SOURCE
  #endif
  #include <fcntl.h>
  #include <errno.h>
  #include <unistd.h>
  #include <stdlib.h>
  #include <string.h>
  #include <sys/stat.h>
  #include <sys/syscall.h>
  #include <sys/xattr.h>
  #include <sys/sysmacros.h>
  #include <iconv.h>
  #include <dlfcn.h>
  /* PureBasic bindet Systemdateien schon vor diesem Block ein, _GNU_SOURCE kommt zu spät: statx vom Kern, Rest selbst */
  #include <linux/stat.h>
  #ifndef RTLD_NEXT
  #define RTLD_NEXT ((void *)-1l)
  #endif
  #ifndef AT_EMPTY_PATH
  #define AT_EMPTY_PATH 0x1000
  #endif
  static long long sp_kennung(const struct statx *s) {
    unsigned long long k = s->stx_ino, g;
    if (s->stx_mask & STATX_BTIME) {
      g = (unsigned long long)s->stx_btime.tv_sec * 1000000000ULL + s->stx_btime.tv_nsec;
      g = (g ^ (g >> 30)) * 0xbf58476d1ce4e5b9ULL; g = (g ^ (g >> 27)) * 0x94d049bb133111ebULL;
      k ^= g ^ (g >> 31);
    }
    k &= 0x7fffffffffffffffULL;
    return k ? (long long)k : 1;
  }
  static int sp_statx(int fd, const char *p, int flags, long long *z) {
    struct statx s;
    if (syscall(SYS_statx, fd, p, flags, STATX_BASIC_STATS | STATX_BTIME, &s) != 0) return -1;
    z[0] = (long long)makedev(s.stx_dev_major, s.stx_dev_minor); z[1] = s.stx_mode; z[2] = s.stx_nlink; z[3] = sp_kennung(&s);
    z[4] = s.stx_uid; z[5] = s.stx_gid; z[6] = s.stx_mtime.tv_sec; z[7] = s.stx_mtime.tv_nsec;
    z[8] = (s.stx_mask & STATX_BTIME) ? s.stx_btime.tv_sec : s.stx_mtime.tv_sec; z[9] = s.stx_size; z[10] = 0;
    z[11] = s.stx_ctime.tv_sec; z[12] = s.stx_ctime.tv_nsec;
    return 0;
  }
  int sp_lstat(const char *p, long long *z) { return sp_statx(AT_FDCWD, p, AT_SYMLINK_NOFOLLOW, z); }
  int sp_fstat(int fd, long long *z) { return sp_statx(fd, "", AT_EMPTY_PATH, z); }
  /* PureBasic 6.50 für Linux: Der ZIP-Leser (libarchive) rechnet als UTF-8 markierte Namen immer nach ASCII um; beim ersten
     Umlaut endet die Liste ohne Fehler. Das Programm fängt die Umrechnung ab und lässt UTF-8 stehen. Nur für Aufrufe aus dem
     eigenen Programm (dort steckt libarchive fest drin); GTK, GLib und andere Bibliotheken bekommen immer das Original. */
  extern char __executable_start, etext;
  iconv_t iconv_open(const char *nach, const char *von) {
    char *rufer = (char *)__builtin_return_address(0);
    iconv_t (*echt)(const char *, const char *) = (iconv_t (*)(const char *, const char *))dlsym(RTLD_NEXT, "iconv_open");
    if (!echt) { errno = EINVAL; return (iconv_t)-1; }
    if (rufer >= &__executable_start && rufer < &etext && nach && von && !strcmp(nach, "ANSI_X3.4-1968") && !strcmp(von, "UTF-8")) nach = "UTF-8";
    return echt(nach, von);
  }
  int sp_open_excl(const char *p, int modus) { return open(p, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, modus); }
  int sp_open_lesen(const char *p) { return open(p, O_RDONLY | O_NOFOLLOW | O_CLOEXEC); }
  int sp_open_sperre(const char *p) { return open(p, O_RDWR | O_CREAT | O_CLOEXEC, 0600); }
  int sp_quarantaene(const char *von, const char *nach) { return 1; }
  int sp_rechte_zeit(const char *p, int modus, long long sek) {
    struct timespec t[2]; int e = 0, fd = open(p, O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) return -1;
    if (sek) { t[0].tv_sec = 0; t[0].tv_nsec = UTIME_OMIT; t[1].tv_sec = sek; t[1].tv_nsec = 0; if (futimens(fd, t) != 0) e = -1; }
    if (modus && fchmod(fd, modus & 0777) != 0) e = -1;
    close(fd);
    return e;
  }
  int sp_umbenennen(const char *alt, const char *neu, unsigned flags) {
    int e = (int)syscall(SYS_renameat2, AT_FDCWD, alt, AT_FDCWD, neu, flags);
    if (e != 0 && errno == ENOSYS) errno = EOPNOTSUPP;      /* alter Kern: wie ein Dateisystem ohne diese Zusage */
    return e;
  }
  int sp_metadaten(const char *von, const char *nach) {
    struct stat s; struct timespec t[2]; char *namen, *wert, *n; ssize_t l, w; int e = 0;
    if (lstat(von, &s) != 0 || S_ISLNK(s.st_mode)) return -1;
    l = llistxattr(von, NULL, 0);
    if (l > 0 && l < 1048576 && (namen = malloc(l))) {
      l = llistxattr(von, namen, l);
      for (n = namen; l > 0 && n < namen + l; n += strlen(n) + 1) {
        w = lgetxattr(von, n, NULL, 0);
        if (w < 0 || w > 1048576 || !(wert = malloc(w + 1))) continue;
        w = lgetxattr(von, n, wert, w);
        if (w >= 0) lsetxattr(nach, n, wert, w, 0);         /* nicht jedes Ziel kann das */
        free(wert);
      }
      free(namen);
    }
    if (chmod(nach, s.st_mode & 0777) != 0) e = -1;         /* setuid/setgid nie übertragen */
    t[0] = s.st_atim; t[1] = s.st_mtim;
    if (utimensat(AT_FDCWD, nach, t, AT_SYMLINK_NOFOLLOW) != 0) e = -1;
    return e;
  }
EndHeaderSection

ImportC ""
  SysRead.i(fd.l, *puffer, anzahl.i) As "read"
  SysSofortEnde(code.l) As "_exit"
  SysAusgabeLeeren.l(*strom) As "fflush"
  SysWrite.i(fd.l, *puffer, anzahl.i) As "write"
  SysClose.l(fd.l) As "close"
  SysFsync.l(fd.l) As "fsync"
  SysFstat.l(fd.l, *st.SysStat) As "sp_fstat"
  SysLstat.l(pfad.p-utf8, *st.SysStat) As "sp_lstat"
  SysRename.l(alt.p-utf8, neu.p-utf8) As "rename"
  SysRenamex.l(alt.p-utf8, neu.p-utf8, flags.l) As "sp_umbenennen"
  SysUnlink.l(pfad.p-utf8) As "unlink"
  SysRmdir.l(pfad.p-utf8) As "rmdir"
  SysMkdir.l(pfad.p-utf8, modus.l) As "mkdir"
  SysSymlink.l(ziel.p-utf8, pfad.p-utf8) As "symlink"
  SysReadlink.i(pfad.p-utf8, *puffer, groesse.i) As "readlink"
  SysMetadaten.l(von.p-utf8, nach.p-utf8) As "sp_metadaten"
  SysFlock.l(fd.l, op.l) As "flock"
  SysErrnoZeiger.i() As "__errno_location"
  SysGetpid.l() As "getpid"
  SysGetuid.l() As "getuid"
  SysKill.l(pid.l, signal.l) As "kill"
  SysTime.q(*t) As "time"
  SysRealpath.i(pfad.p-utf8, *aus) As "realpath"
EndImport

ImportC "-lgio-2.0"
  SysGDatei.i(pfad.p-utf8) As "g_file_new_for_path"
  SysGPapierkorb.l(*datei, *abbruch, *fehler) As "g_file_trash"
EndImport
ImportC "-lgobject-2.0"
  SysGFrei(*objekt) As "g_object_unref"
EndImport
ImportC "-lglib-2.0"
  SysGNormal.i(text.p-utf8, laenge.i, art.l) As "g_utf8_normalize"
  SysGSpeicherFrei(*p) As "g_free"
  SysGDatenOrdner.i() As "g_get_user_data_dir"
EndImport

Procedure.l SysCopyfile(von.s, nach.s, state.i, flags.l)
  ProcedureReturn SysMetadaten(von, nach)
EndProcedure

; Wohin hat g_file_trash gelegt? Es sagt es nicht. Möglich sind der eigene Papierkorb und die beiden auf dem Laufwerk der Datei
; (.Trash/<uid>, .Trash-<uid>). Gleiche Namen zählt GIO vor dem ersten Punkt hoch: Brief.tar.gz, Brief.2.tar.gz, .rc, .2.rc.
; Gefunden ist es erst, wenn Laufwerk und Inode stimmen. "" = nicht gefunden.
Procedure.s SysKorbOrt(pfad.s, *vorher.SysStat)
  Protected Dim korb.s(2), k, i, name.s = GetFilePart(RTrim(pfad, "/")), kandidat.s, punkt, st.SysStat, *o, oben.s, hoch.s
  *o = SysGDatenOrdner() : If *o : korb(0) = PeekS(*o, -1, #PB_UTF8) + "/Trash" : EndIf
  *o = AllocateMemory(4097)
  If *o
    If SysRealpath(GetPathPart(RTrim(pfad, "/")), *o) : oben = PeekS(*o, -1, #PB_UTF8) : EndIf
    FreeMemory(*o)
  EndIf
  While oben <> "" And oben <> "/"                             ; oberster Ordner desselben Laufwerks
    hoch = RTrim(GetPathPart(oben), "/") : If hoch = "" : hoch = "/" : EndIf
    If SysLstat(hoch, @st) <> 0 Or st\Dev <> *vorher\Dev : Break : EndIf
    oben = hoch
  Wend
  If oben <> ""
    oben = RTrim(oben, "/")
    korb(1) = oben + "/.Trash/" + Str(SysGetuid()) : korb(2) = oben + "/.Trash-" + Str(SysGetuid())
  EndIf
  punkt = FindString(name, ".")
  For k = 0 To 2
    If korb(k) = "" : Continue : EndIf
    For i = 1 To 9999
      kandidat = name
      If i > 1
        If punkt : kandidat = Left(name, punkt - 1) + "." + Str(i) + Mid(name, punkt) : Else : kandidat = name + "." + Str(i) : EndIf
      EndIf
      If SysLstat(korb(k) + "/files/" + kandidat, @st) = 0 And st\Ino = *vorher\Ino And st\Dev = *vorher\Dev
        ProcedureReturn korb(k) + "/files/" + kandidat
      EndIf
      If SysLstat(korb(k) + "/info/" + kandidat + ".trashinfo", @st) <> 0 : Break : EndIf      ; weiter hat GIO nicht gezählt
    Next
  Next
  ProcedureReturn ""
EndProcedure

; Rückgabe #True bei Erfolg. *ort (kann 0 sein) bekommt den Platz im Papierkorb, "" = unbekannt.
Procedure.i SysInKorb(pfad.s, *ort.String)
  Protected *d, ok, vorher.SysStat, da
  If *ort : *ort\s = "" : da = Bool(SysLstat(pfad, @vorher) = 0) : EndIf
  *d = SysGDatei(pfad)
  If *d : ok = SysGPapierkorb(*d, 0, 0) : SysGFrei(*d) : EndIf
  If ok And da : *ort\s = SysKorbOrt(pfad, @vorher) : EndIf
  ProcedureReturn Bool(ok <> 0)
EndProcedure

; Zu jeder Datei in files/ gehört ein Zettel in info/. Bleibt er liegen, zeigt der Papierkorb einen Eintrag, den es nicht gibt.
Procedure SysKorbZettelWeg(ort.s)
  Protected ordner.s = RTrim(GetPathPart(ort), "/")
  If GetFilePart(ordner) = "files" : SysUnlink(GetPathPart(ordner) + "info/" + GetFilePart(ort) + ".trashinfo") : EndIf
EndProcedure

Procedure.s SysNFC(text.s)
  Protected *u, ergebnis.s = text, *z.Character = @text
  If text = "" : ProcedureReturn "" : EndIf
  While *z\c <> 0 And *z\c < 128 : *z + SizeOf(Character) : Wend
  If *z\c = 0 : ProcedureReturn text : EndIf
  *u = SysGNormal(text, -1, 1)                               ; G_NORMALIZE_DEFAULT_COMPOSE
  If *u : ergebnis = PeekS(*u, -1, #PB_UTF8) : SysGSpeicherFrei(*u) : EndIf
  ProcedureReturn ergebnis
EndProcedure
