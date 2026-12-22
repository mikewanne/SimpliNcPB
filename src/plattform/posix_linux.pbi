; posix_linux.pbi – Dateisystem-Aufrufe für Linux (Claude, 22.12.2026; Roadmap P9). NOCH NIE AUF LINUX ÜBERSETZT:
; Auf dem Mac ist nur die PureBasic-Syntax geprüft. Vor dem ersten Einsatz dort tests/test_posix.pb und
; tests/test_auftraege.pb laufen lassen.
; Wird von posix.pbi eingebunden und stellt dieselben Namen bereit:
;  - lstat/fstat füllen über C eine eigene Struktur (der Aufbau von struct stat hängt unter Linux vom Prozessor ab).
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
  BSek.q                                ; Linux kennt über lstat keine Erstellungszeit: Änderungszeit
  Groesse.q
  Flags.q                               ; immer 0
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
  static void sp_stat_fuellen(const struct stat *s, long long *z) {
    z[0] = s->st_dev; z[1] = s->st_mode; z[2] = s->st_nlink; z[3] = s->st_ino; z[4] = s->st_uid; z[5] = s->st_gid;
    z[6] = s->st_mtim.tv_sec; z[7] = s->st_mtim.tv_nsec; z[8] = s->st_mtim.tv_sec; z[9] = s->st_size; z[10] = 0;
  }
  int sp_lstat(const char *p, long long *z) { struct stat s; int e = lstat(p, &s); if (e == 0) sp_stat_fuellen(&s, z); return e; }
  int sp_fstat(int fd, long long *z) { struct stat s; int e = fstat(fd, &s); if (e == 0) sp_stat_fuellen(&s, z); return e; }
  int sp_open_excl(const char *p, int modus) { return open(p, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, modus); }
  int sp_open_lesen(const char *p) { return open(p, O_RDONLY | O_NOFOLLOW | O_CLOEXEC); }
  int sp_open_sperre(const char *p) { return open(p, O_RDWR | O_CREAT | O_CLOEXEC, 0600); }
  int sp_quarantaene(const char *von, const char *nach) { return 1; }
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
EndImport

Procedure.l SysCopyfile(von.s, nach.s, state.i, flags.l)
  ProcedureReturn SysMetadaten(von, nach)
EndProcedure

Procedure.i SysInDenPapierkorb(pfad.s)
  Protected *d = SysGDatei(pfad), ok
  If *d : ok = SysGPapierkorb(*d, 0, 0) : SysGFrei(*d) : EndIf
  ProcedureReturn Bool(ok <> 0)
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
