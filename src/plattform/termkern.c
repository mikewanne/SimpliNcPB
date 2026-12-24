/* termkern.c – ein Terminal: Prozess an einer PTY, Bildschirm von libvterm 0.3.3 (Claude, 24.12.2026; nur macOS).
 * Unter Linux übernimmt das VTE. Regeln: Die App hat mehrere Threads, darum wird vor forkpty alles vorbereitet; im Kind laufen nur Aufrufe,
 * die dort erlaubt sind. Senden blockiert nie und verliert nichts (eigener Puffer). OSC 52 (Zwischenablage) kommt nicht durch. */
#include "termkern.h"
#include <Carbon/Carbon.h>
#include <errno.h>
#include <fcntl.h>
#include <libproc.h>
#include <signal.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
#include <sys/ioctl.h>
#include <sys/resource.h>
#include <sys/sysctl.h>
#include <sys/wait.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>
#include <util.h>
#include "vterm.h"
#include "vterm_internal.h"

extern char **environ;
typedef struct { int n; Zelle *z; } Alt;

struct Term {
  int fd, zeilen, spalten, neu, czeile, cspalte, csicht, alt, maus, gemeldet;
  pid_t kind;
  uint32_t vorn, hinten;
  char titel[256];
  VTerm *vt;
  VTermScreen *schirm;
  char *aus; size_t ausN, ausPlatz;                     /* noch nicht gesendet */
  Alt *rueck; int rueckMax, rueckKopf, rueckN;          /* Ring, rueckKopf = älteste Zeile */
  char *erst; int erstN; double erstBis;                 /* erste Eingabe, wartet auf die Eingabezeile der Shell */
  UInt32 tot;                                            /* angefangene Tottaste */
};

static uint32_t farbe(uint8_t r, uint8_t g, uint8_t b) { return r | (uint32_t)g << 8 | (uint32_t)b << 16; }

/* ---------- Senden ---------- */
static void spuelen(Term *t) {
  size_t ab = 0;
  while (t->fd >= 0 && ab < t->ausN) {
    ssize_t n = write(t->fd, t->aus + ab, t->ausN - ab);
    if (n > 0) ab += (size_t)n;
    else if (n < 0 && errno == EINTR) continue;
    else break;                                         /* voll: der nächste Takt schreibt weiter */
  }
  if (ab) { memmove(t->aus, t->aus + ab, t->ausN - ab); t->ausN -= ab; }
}

void tk_sende(Term *t, const char *d, int n) {
  if (!t || t->fd < 0 || !d || n <= 0) return;
  if (t->ausN + (size_t)n > t->ausPlatz) {
    size_t p = (t->ausN + (size_t)n) * 2 + 1024; char *m = realloc(t->aus, p);
    if (!m) return;
    t->aus = m; t->ausPlatz = p;
  }
  memcpy(t->aus + t->ausN, d, (size_t)n); t->ausN += (size_t)n;
  spuelen(t);
}
int tk_wartet(Term *t) { return t ? (int)t->ausN : 0; }
static void vomBildschirm(const char *d, size_t n, void *u) { tk_sende(u, d, (int)n); }

/* ---------- Bildschirm ---------- */
/* a + ¨ zu ä: Dateinamen kommen auf dem Mac oft zerlegt */
static uint32_t zusammen(const uint32_t *c) {
  UniChar u[VTERM_MAX_CHARS_PER_CELL * 2]; int n = 0;
  if (!c[0] || c[0] == (uint32_t)-1) return ' ';
  if (!c[1]) return c[0];
  for (int i = 0; i < VTERM_MAX_CHARS_PER_CELL && c[i]; i++) {
    if (c[i] > 0xFFFF) { u[n++] = (UniChar)(0xD800 + ((c[i] - 0x10000) >> 10)); u[n++] = (UniChar)(0xDC00 + ((c[i] - 0x10000) & 0x3FF)); }
    else u[n++] = (UniChar)c[i];
  }
  uint32_t z = c[0]; CFMutableStringRef s = CFStringCreateMutable(NULL, 0);
  if (!s) return z;
  CFStringAppendCharacters(s, u, n); CFStringNormalize(s, kCFStringNormalizationFormC);
  if (CFStringGetLength(s) == 1) z = CFStringGetCharacterAtIndex(s, 0);
  CFRelease(s); return z;
}

/* Farben 16 bis 255 wie bei xterm und den anderen Terminals; libvterm rechnet mit einer eigenen, gleichmäßigen Treppe */
static uint32_t farbeVon(Term *t, VTermColor c) {
  static const int S[] = { 0, 95, 135, 175, 215, 255 };
  if (VTERM_COLOR_IS_INDEXED(&c) && c.indexed.idx >= 16) {
    int i = c.indexed.idx - 16;
    if (i >= 216) return farbe(8 + 10 * (i - 216), 8 + 10 * (i - 216), 8 + 10 * (i - 216));
    return farbe(S[i / 36], S[i / 6 % 6], S[i % 6]);
  }
  vterm_screen_convert_color_to_rgb(t->schirm, &c); return farbe(c.rgb.red, c.rgb.green, c.rgb.blue);
}

static void umsetzen(Term *t, const VTermScreenCell *c, Zelle *z) {
  VTermColor v = c->fg, h = c->bg; int leer = VTERM_COLOR_IS_DEFAULT_BG(&h);
  uint32_t fv = t->vorn, fh = t->hinten;
  if (!VTERM_COLOR_IS_DEFAULT_FG(&v)) fv = farbeVon(t, v);
  if (!leer) fh = farbeVon(t, h);
  if (c->attrs.reverse) { uint32_t x = fv; fv = fh; fh = x; leer = 0; }
  z->zeichen = c->chars[0] == (uint32_t)-1 ? 0 : zusammen(c->chars);
  z->breite = c->chars[0] == (uint32_t)-1 ? 0 : (uint32_t)(c->width > 0 ? c->width : 1);
  z->vorn = c->attrs.conceal ? fh : fv; z->hinten = fh;
  z->art = (c->attrs.bold ? Z_FETT : 0) | (c->attrs.italic ? Z_KURSIV : 0) | (c->attrs.underline ? Z_UNTER : 0) | (c->attrs.strike ? Z_DURCH : 0) | (leer ? Z_LEER : 0);
}

static int beiSchaden(VTermRect r, void *u) { (void)r; ((Term *)u)->neu = 1; return 1; }
static int beiCursor(VTermPos p, VTermPos a, int s, void *u) { Term *t = u; (void)a; (void)s; t->czeile = p.row; t->cspalte = p.col; t->neu = 1; return 1; }
static int beiMerkmal(VTermProp p, VTermValue *v, void *u) {
  Term *t = u;
  if (p == VTERM_PROP_CURSORVISIBLE) t->csicht = v->boolean;
  else if (p == VTERM_PROP_ALTSCREEN) t->alt = v->boolean;
  else if (p == VTERM_PROP_MOUSE) t->maus = v->number;
  else if (p == VTERM_PROP_TITLE) {                     /* kommt auch in Stücken */
    size_t da = v->string.initial ? 0 : strlen(t->titel), n = v->string.len;
    if (n > sizeof t->titel - 1 - da) n = sizeof t->titel - 1 - da;
    memcpy(t->titel + da, v->string.str, n); t->titel[da + n] = 0;
  }
  t->neu = 1; return 1;
}
static int inRuecklauf(int n, const VTermScreenCell *c, void *u) {
  Term *t = u; Alt *a; Zelle z[1024]; int k = 0;
  if (n > 1024) n = 1024;
  for (int i = 0; i < n; i++) { umsetzen(t, &c[i], &z[i]); if (z[i].zeichen != ' ' || !(z[i].art & Z_LEER)) k = i + 1; }  /* leere Zellen am Ende sparen */
  if (t->rueckN == t->rueckMax) { a = &t->rueck[t->rueckKopf]; free(a->z); t->rueckKopf = (t->rueckKopf + 1) % t->rueckMax; }
  else { a = &t->rueck[(t->rueckKopf + t->rueckN) % t->rueckMax]; t->rueckN++; }
  a->n = 0; a->z = k ? malloc(sizeof(Zelle) * (size_t)k) : NULL;
  if (a->z) { memcpy(a->z, z, sizeof(Zelle) * (size_t)k); a->n = k; }
  return 1;
}
static int ausRuecklauf(int n, VTermScreenCell *c, void *u) {
  Term *t = u; Alt *a;
  if (!t->rueckN) return 0;
  a = &t->rueck[(t->rueckKopf + --t->rueckN) % t->rueckMax];
  for (int i = 0; i < n; i++) {
    memset(&c[i], 0, sizeof c[i]); c[i].width = 1;
    if (i < a->n) {
      Zelle *z = &a->z[i];
      c[i].chars[0] = z->breite ? (z->zeichen == ' ' ? 0 : z->zeichen) : (uint32_t)-1; c[i].width = z->breite ? (char)z->breite : 1;
      c[i].attrs.bold = !!(z->art & Z_FETT); c[i].attrs.italic = !!(z->art & Z_KURSIV); c[i].attrs.underline = z->art & Z_UNTER ? 1 : 0; c[i].attrs.strike = !!(z->art & Z_DURCH);
      vterm_color_rgb(&c[i].fg, z->vorn & 255, z->vorn >> 8 & 255, z->vorn >> 16 & 255); vterm_color_rgb(&c[i].bg, z->hinten & 255, z->hinten >> 8 & 255, z->hinten >> 16 & 255);
      if (z->vorn == t->vorn) c[i].fg.type |= VTERM_COLOR_DEFAULT_FG;
      if (z->art & Z_LEER) c[i].bg.type |= VTERM_COLOR_DEFAULT_BG;
    } else {
      vterm_color_rgb(&c[i].fg, t->vorn & 255, t->vorn >> 8 & 255, t->vorn >> 16 & 255); vterm_color_rgb(&c[i].bg, t->hinten & 255, t->hinten >> 8 & 255, t->hinten >> 16 & 255);
      c[i].fg.type |= VTERM_COLOR_DEFAULT_FG; c[i].bg.type |= VTERM_COLOR_DEFAULT_BG;
    }
  }
  free(a->z); a->z = NULL; a->n = 0; return 1;
}
static int ruecklaufLeer(void *u) {
  Term *t = u;
  for (int i = 0; i < t->rueckMax; i++) { free(t->rueck[i].z); t->rueck[i].z = NULL; t->rueck[i].n = 0; }
  t->rueckKopf = t->rueckN = 0; t->neu = 1; return 1;
}
static const VTermScreenCallbacks RUFE = { .damage = beiSchaden, .movecursor = beiCursor, .settermprop = beiMerkmal, .sb_pushline = inRuecklauf, .sb_popline = ausRuecklauf, .sb_clear = ruecklaufLeer };

Term *tk_neu(int zeilen, int spalten, int rueckzeilen) {
  Term *t = calloc(1, sizeof *t);
  if (!t) return NULL;
  t->fd = -1; t->zeilen = zeilen < 2 ? 2 : zeilen; t->spalten = spalten < 4 ? 4 : spalten; t->csicht = 1; t->neu = 1; t->vorn = 0xE6E6E6; t->hinten = 0x1E1E1E;
  t->rueckMax = rueckzeilen < 100 ? 100 : rueckzeilen; t->rueck = calloc((size_t)t->rueckMax, sizeof(Alt));
  t->vt = t->rueck ? vterm_new(t->zeilen, t->spalten) : NULL;
  if (!t->vt) { free(t->rueck); free(t); return NULL; }
  vterm_set_utf8(t->vt, 1); vterm_output_set_callback(t->vt, vomBildschirm, t);
  t->schirm = vterm_obtain_screen(t->vt); vterm_screen_enable_altscreen(t->schirm, 1); vterm_screen_enable_reflow(t->schirm, true);
  vterm_screen_set_callbacks(t->schirm, &RUFE, t); vterm_screen_reset(t->schirm, 1);
  return t;
}

/* ---------- Prozess ---------- */
static char **umgebung(const char *sprache) {            /* eine einzige Zuteilung je Eintrag, wird im Elternprozess wieder frei */
  static const char *weg[] = { "TERM=", "COLORTERM=", "TERM_PROGRAM=", "TERM_PROGRAM_VERSION=", "TERM_SESSION_ID=", "SIMPLINC_PB_", "__CFBundleIdentifier=", "SHLVL=", "OLDPWD=", "PWD=", NULL };
  int n = 0, k = 0, lang = 0; char **e;
  while (environ[n]) n++;
  if (!(e = calloc((size_t)n + 5, sizeof *e))) return NULL;
  for (int i = 0; i < n; i++) {
    int raus = 0;
    for (int j = 0; weg[j]; j++) if (!strncmp(environ[i], weg[j], strlen(weg[j]))) raus = 1;
    if (!strncmp(environ[i], "LANG=", 5) || !strncmp(environ[i], "LC_ALL=", 7) || !strncmp(environ[i], "LC_CTYPE=", 9)) lang = 1;
    if (!raus) e[k++] = strdup(environ[i]);
  }
  e[k++] = strdup("TERM=xterm-256color"); e[k++] = strdup("COLORTERM=truecolor"); e[k++] = strdup("TERM_PROGRAM=SimpliNC_PB");
  if (!lang && sprache && *sprache) { char b[64]; snprintf(b, sizeof b, "LANG=%s", sprache); e[k++] = strdup(b); }   /* aus dem Finder gestartet, fehlt sie */
  return e;
}

int tk_start(Term *t, const char *ordner, const char *shell, const char *befehl, const char *sprache) {
  if (!t || t->fd >= 0 || !shell || shell[0] != '/') return EINVAL;
  if (access(shell, X_OK)) return errno;
  char anmelden[] = "-l", offen[] = "-i", dann[] = "-c", *arg[6]; int a = 0, fd = -1, grenze, fehler;
  arg[a++] = (char *)shell; arg[a++] = anmelden; arg[a++] = offen;
  if (befehl && *befehl) { arg[a++] = dann; arg[a++] = (char *)befehl; }
  arg[a] = NULL;
  char **e = umgebung(sprache);
  if (!e) return ENOMEM;
  struct rlimit rl; grenze = getrlimit(RLIMIT_NOFILE, &rl) || rl.rlim_cur > 65536 ? 65536 : (int)rl.rlim_cur;
  struct winsize ws = { .ws_row = (unsigned short)t->zeilen, .ws_col = (unsigned short)t->spalten };
  struct termios tio; memset(&tio, 0, sizeof tio);       /* sonst fehlt IUTF8 und Rückschritt löscht halbe Umlaute */
  tio.c_iflag = BRKINT | ICRNL | IXON | IMAXBEL | IUTF8; tio.c_oflag = OPOST | ONLCR; tio.c_cflag = CREAD | CS8 | HUPCL;
  tio.c_lflag = ECHO | ICANON | ISIG | IEXTEN | ECHOE | ECHOK | ECHOKE | ECHOCTL;
  for (int i = 0; i < NCCS; i++) tio.c_cc[i] = _POSIX_VDISABLE;
  tio.c_cc[VEOF] = 4; tio.c_cc[VERASE] = 0x7F; tio.c_cc[VWERASE] = 23; tio.c_cc[VKILL] = 21; tio.c_cc[VREPRINT] = 18; tio.c_cc[VINTR] = 3; tio.c_cc[VQUIT] = 28; tio.c_cc[VSUSP] = 26;
  tio.c_cc[VDSUSP] = 25; tio.c_cc[VSTART] = 17; tio.c_cc[VSTOP] = 19; tio.c_cc[VLNEXT] = 22; tio.c_cc[VDISCARD] = 15; tio.c_cc[VSTATUS] = 20; tio.c_cc[VMIN] = 1; tio.c_cc[VTIME] = 0;
  cfsetspeed(&tio, B38400);
  sigset_t keine; sigemptyset(&keine);
  pid_t p = forkpty(&fd, NULL, &tio, &ws);
  if (p == 0) {                                          /* Kind: kein malloc, kein getenv, kein stdio */
    if (!ordner || !*ordner || chdir(ordner)) { if (chdir("/")) _exit(126); }
    for (int s = 1; s < NSIG; s++) signal(s, SIG_DFL);
    sigprocmask(SIG_SETMASK, &keine, NULL);
    for (int i = 3; i < grenze; i++) close(i);
    execve(shell, arg, e);
    _exit(127);
  }
  fehler = p < 0 ? errno : 0;
  for (int i = 0; e[i]; i++) free(e[i]);
  free(e);
  if (p < 0) return fehler;
  fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) | O_NONBLOCK); fcntl(fd, F_SETFD, FD_CLOEXEC);
  t->fd = fd; t->kind = p; t->gemeldet = 0; t->neu = 1;
  return 0;
}

static void einsammeln(Term *t) {                        /* Kind schon weg? Dann vergessen; hat es ein anderer abgeholt (ECHILD), auch */
  int s; pid_t r;
  if (t->kind <= 0) return;
  do r = waitpid(t->kind, &s, WNOHANG); while (r < 0 && errno == EINTR);
  if (r == t->kind || (r < 0 && errno == ECHILD)) t->kind = 0;
}

/* Vor der Eingabezeile getippt, stünde der Befehl zweimal da: einmal vom Kernel, einmal von der Shell. Sie ist so weit, wenn sie das Terminal
 * auf Einzelzeichen ohne Echo umgestellt hat. Eine Shell ohne Zeilenbearbeitung bekommt ihn nach 2 s trotzdem, aber nie ein Programm, das ihre
 * Startdatei gerade ausführt, und nie eine Ja/Nein-Frage darin (Einzelzeichen mit Echo): Dann wartet er. */
static int lage(Term *t) {                               /* 2 = Eingabezeile da, 1 = Shell ohne erkennbare Zeile, 0 = etwas anderes liest gerade */
  struct termios m; pid_t k[64];
  if (t->fd < 0 || t->kind <= 0 || tcgetpgrp(t->fd) != t->kind || tcgetattr(t->fd, &m)) return 0;
  if (!(m.c_lflag & (ICANON | ECHO))) return 2;
  return m.c_lflag & ICANON && proc_listchildpids(t->kind, k, sizeof k) <= 0;
}
static double uhr(void) { struct timespec z; clock_gettime(CLOCK_MONOTONIC, &z); return (double)z.tv_sec + (double)z.tv_nsec / 1e9; }
static void erstSenden(Term *t) { char *e = t->erst; t->erst = NULL; if (e) { tk_sende(t, e, t->erstN); free(e); } }
static void erstVor(Term *t) { if (t && t->erst && lage(t)) erstSenden(t); }      /* vor Getipptem, damit sich beides nicht vermischt */
void tk_erst(Term *t, const char *daten, int n) {
  if (!t || n < 1 || !(t->erst = malloc((size_t)n))) return;
  memcpy(t->erst, daten, (size_t)n); t->erstN = n; t->erstBis = uhr() + 2;
}

int tk_takt(Term *t, int hoechstens) {
  char b[16384]; int n = 0, was = 0, zu = 0;
  if (!t) return 0;
  if (t->erst) { int l = lage(t); if (!l) t->erstBis = uhr() + 2; else if (l == 2 || uhr() > t->erstBis) erstSenden(t); }      /* die Frist zählt erst, wenn niemand sonst liest */
  if (t->fd >= 0) {
    spuelen(t);
    while (n < hoechstens) {
      ssize_t k = read(t->fd, b, sizeof b);
      if (k > 0) { vterm_input_write(t->vt, b, (size_t)k); n += (int)k; }
      else if (k < 0 && errno == EINTR) continue;
      else { zu = k == 0 || (errno != EAGAIN && errno != EWOULDBLOCK); break; }
    }
    if (n) vterm_screen_flush_damage(t->schirm);
  }
  einsammeln(t);                                         /* auch nach dem Ende: Die PTY kann einen Moment vor dem Prozess weg sein */
  if (t->fd >= 0) {
    if (zu || (!t->kind && !n)) { close(t->fd); t->fd = -1; t->ausN = 0; }   /* erst zu, wenn auch die letzte Ausgabe gelesen ist */
  }
  if (t->fd < 0 && !t->gemeldet) { t->gemeldet = 1; was |= T_ENDE; t->neu = 1; }
  if (t->neu) { t->neu = 0; was |= T_NEU; }
  return was;
}
int tk_lebt(Term *t) { return t && t->fd >= 0; }
int tk_pid(Term *t) { return t ? (int)t->kind : 0; }

static pid_t programm(Term *t) {                         /* was in der Shell läuft, 0 = nichts */
  pid_t v, k[64];
  if (!t || t->fd < 0 || t->kind <= 0) return 0;
  v = tcgetpgrp(t->fd);
  if (v > 0 && v != t->kind) return v;
  return proc_listchildpids(t->kind, k, sizeof k) > 0 ? k[0] : 0;      /* Shell vorn: hat sie trotzdem Kinder (angehalten oder im Hintergrund)? */
}
int tk_laeuft(Term *t, char *name, int platz) {
  pid_t v = programm(t);
  if (name && platz > 0) name[0] = 0;
  if (v <= 0) return 0;
  if (name && platz > 1) proc_name(v, name, (uint32_t)platz);
  return 1;
}
/* Die ersten drei Wörter der Startzeile, durch Zeilenenden getrennt. Der Prozessname genügt nicht: Claude heißt dort wie seine Version.
   Dahinter liegt im selben Speicher die Umgebung des Programms (mit Kennwörtern); argc begrenzt, damit davon nie etwas herauskommt. */
int tk_startzeile(Term *t, char *aus, int platz) {
  int mib[3] = { CTL_KERN, KERN_PROCARGS2, (int)programm(t) }, argc = 0, n = 0; size_t g = 0; char *p, *q, *ende;
  if (!aus || platz < 2) return 0;
  aus[0] = 0;
  if (mib[2] <= 0 || sysctl(mib, 3, NULL, &g, NULL, 0) || g <= sizeof argc || !(p = malloc(g))) return 0;
  if (sysctl(mib, 3, p, &g, NULL, 0) || g <= sizeof argc) { free(p); return 0; }
  memcpy(&argc, p, sizeof argc); ende = p + g; q = p + sizeof argc;
  while (q < ende && *q) q++;                            /* Pfad der Programmdatei */
  while (q < ende && !*q) q++;
  for (int i = 0; i < argc && i < 3 && q < ende; i++, q++) {
    if (i && n < platz - 1) aus[n++] = '\n';
    for (; q < ende && *q; q++) if (n < platz - 1) aus[n++] = (unsigned char)*q < 0x20 ? '?' : *q;
  }
  aus[n] = 0; free(p); return n;
}
int tk_ordner(Term *t, char *aus, int platz) {
  struct proc_vnodepathinfo i;
  if (!aus || platz < 2) return 0;
  aus[0] = 0;
  if (!t || t->kind <= 0 || proc_pidinfo(t->kind, PROC_PIDVNODEPATHINFO, 0, &i, sizeof i) <= 0) return 0;
  strlcpy(aus, i.pvi_cdir.vip_path, (size_t)platz); return (int)strlen(aus);
}
int tk_titel(Term *t, char *aus, int platz) { if (!t || !aus || platz < 1) return 0; strlcpy(aus, t->titel, (size_t)platz); return (int)strlen(aus); }

/* Gehört die Gruppe noch zu diesem Terminal? Ihre Nummer kann nach dem Ende des Programms neu vergeben sein, die Sitzung verrät es. */
static int unsere(pid_t gruppe, pid_t sitzung) {
  pid_t k[256]; int n;
  memset(k, 0, sizeof k); n = proc_listpgrppids(gruppe, k, sizeof k);
  for (int i = 0; i < n && i < 256; i++) if (k[i] > 0 && getsid(k[i]) == sitzung) return 1;
  return 0;
}
void tk_ende(Term *t) {
  pid_t v, shell;
  if (!t) return;
  einsammeln(t);
  if (t->kind > 0) {
    v = t->fd >= 0 ? tcgetpgrp(t->fd) : 0; shell = t->kind;
    if (v > 1 && v != shell) { kill(-v, SIGHUP); kill(-v, SIGCONT); } else v = 0;
    kill(-shell, SIGHUP); kill(-shell, SIGCONT);
    for (int i = 0; i < 100 && t->kind > 0; i++) { char b[4096]; while (t->fd >= 0 && read(t->fd, b, sizeof b) > 0) { } einsammeln(t); if (t->kind > 0) usleep(10000); }   /* leer lesen, sonst hängt das Programm beim Schreiben */
    if (t->kind > 0) { int s; kill(-shell, SIGKILL); while (waitpid(shell, &s, 0) < 0 && errno == EINTR) { } t->kind = 0; }   /* erst die Shell, sonst startet sie noch den nächsten Befehl */
    if (v && unsere(v, shell)) kill(-v, SIGKILL);                            /* wer HUP überhört, wird beendet; meist gibt es die Gruppe schon nicht mehr */
  }
  if (t->fd >= 0) { close(t->fd); t->fd = -1; }
  einsammeln(t); t->ausN = 0;
}
void tk_weg(Term *t) { if (!t) return; tk_ende(t); free(t->erst); ruecklaufLeer(t); vterm_free(t->vt); free(t->rueck); free(t->aus); free(t); }

/* ---------- Eingabe ---------- */
int tk_klammer(Term *t) { return t && t->vt->state && t->vt->state->mode.bracketpaste; }
void tk_einfuegen(Term *t, const char *d, int n) {
  char *m; int k = 0;
  if (!t || t->fd < 0 || !d || n <= 0 || !(m = malloc((size_t)n))) return;
  erstVor(t);
  for (int i = 0; i < n; i++) {
    unsigned char c = (unsigned char)d[i];
    if (c == '\n') { if (i && d[i - 1] == '\r') continue; m[k++] = '\r'; }
    else if (c == 0xC2 && i + 1 < n && (unsigned char)d[i + 1] >= 0x80 && (unsigned char)d[i + 1] < 0xA0) i++;   /* C1-Steuerzeichen, auch 0x9B = ESC [ */
    else if ((c >= 32 && c != 127) || c == '\t' || c == '\r') m[k++] = (char)c;
  }
  vterm_keyboard_start_paste(t->vt); tk_sende(t, m, k); vterm_keyboard_end_paste(t->vt); free(m);
}
static VTermModifier zus(int z) { return (z & 1 ? VTERM_MOD_SHIFT : 0) | (z & 2 ? VTERM_MOD_ALT : 0) | (z & 4 ? VTERM_MOD_CTRL : 0); }
void tk_taste(Term *t, int k, int z) { erstVor(t); if (t && t->fd >= 0) vterm_keyboard_key(t->vt, (VTermKey)k, zus(z)); }
void tk_zeichen(Term *t, uint32_t c, int z) { erstVor(t); if (t && t->fd >= 0 && c) vterm_keyboard_unichar(t->vt, c, zus(z)); }
/* Das Canvas von PureBasic meldet Tottasten (^ ´ ` ~) und Tab nicht. Darum hier selbst: Tastenlage → Zeichen nach der Belegung des Systems. */
static int zeichenVon(int code, UInt32 zusatz, UInt32 *tot, UniChar *aus) {
  TISInputSourceRef q = TISCopyCurrentKeyboardLayoutInputSource(); CFDataRef d; UniCharCount n = 0;
  if (!q) return 0;
  d = TISGetInputSourceProperty(q, kTISPropertyUnicodeKeyLayoutData);
  if (d && UCKeyTranslate((const UCKeyboardLayout *)CFDataGetBytePtr(d), (UInt16)code, kUCKeyActionDown, zusatz, LMGetKbdType(), 0, tot, 8, &n, aus)) n = 0;
  CFRelease(q); return (int)n;
}
int tk_druck(Term *t, int code, int z) {
  static const struct { short code, taste; } SONDER[] = { {36, VTERM_KEY_ENTER}, {76, VTERM_KEY_ENTER}, {48, VTERM_KEY_TAB}, {51, VTERM_KEY_BACKSPACE}, {53, VTERM_KEY_ESCAPE}, {117, VTERM_KEY_DEL}, {126, VTERM_KEY_UP},
    {125, VTERM_KEY_DOWN}, {123, VTERM_KEY_LEFT}, {124, VTERM_KEY_RIGHT}, {115, VTERM_KEY_HOME}, {119, VTERM_KEY_END}, {116, VTERM_KEY_PAGEUP}, {121, VTERM_KEY_PAGEDOWN}, {114, VTERM_KEY_INS},
    {122, VTERM_KEY_FUNCTION(1)}, {120, VTERM_KEY_FUNCTION(2)}, {99, VTERM_KEY_FUNCTION(3)}, {118, VTERM_KEY_FUNCTION(4)}, {96, VTERM_KEY_FUNCTION(5)}, {97, VTERM_KEY_FUNCTION(6)}, {98, VTERM_KEY_FUNCTION(7)},
    {100, VTERM_KEY_FUNCTION(8)}, {101, VTERM_KEY_FUNCTION(9)}, {109, VTERM_KEY_FUNCTION(10)}, {103, VTERM_KEY_FUNCTION(11)}, {111, VTERM_KEY_FUNCTION(12)} };
  UniChar u[8]; int n;
  if (!t || t->fd < 0) return D_NICHT;
  if ((code == 116 || code == 121 || code == 115 || code == 119) && (z & 1 || (code != 115 && code != 119 && !tk_laeuft(t, NULL, 0)))) { t->tot = 0; return code == 116 ? D_HOCH : code == 121 ? D_RUNTER : code == 115 ? D_ANFANG : D_ENDE; }
  if (z & 2 && !(z & 4)) {                               /* wortweise, wie im Terminal des Systems */
    const char *w = code == 123 ? "\033b" : code == 124 ? "\033f" : code == 51 ? "\033\177" : NULL;
    if (w) { t->tot = 0; tk_sende(t, w, 2); return D_OK; }
  }
  if (code == 36 && z & 3 && tk_laeuft(t, NULL, 0)) { t->tot = 0; tk_sende(t, "\033\r", 2); return D_OK; }   /* neue Zeile statt Absenden: So verstehen es die KI-Programme */
  for (size_t i = 0; i < sizeof SONDER / sizeof *SONDER; i++) if (SONDER[i].code == code) {
    t->tot = 0; tk_taste(t, SONDER[i].taste, code == 36 || code == 76 || code == 51 || code == 53 ? 0 : z & 7); return D_OK;
  }
  if (z & 4) {                                           /* Strg+Buchstabe: das Zeichen ohne Strg, den Rest macht libvterm */
    UInt32 leer = 0; t->tot = 0; n = zeichenVon(code, (UInt32)(z & 3 ? (z & 1 ? 2 : 0) | (z & 2 ? 8 : 0) : 0), &leer, u);
    if (n < 1 || u[0] < 0x20 || u[0] == 0x7F) return D_NICHT;
    tk_zeichen(t, u[0] >= 'A' && u[0] <= 'Z' ? u[0] + 32u : u[0], 4); return D_OK;
  }
  n = zeichenVon(code, (UInt32)((z & 1 ? 2 : 0) | (z & 16 ? 4 : 0) | (z & 2 ? 8 : 0)), &t->tot, u);
  if (!n) return t->tot ? D_OK : D_NICHT;                /* Tottaste gedrückt: wartet auf den Buchstaben */
  for (int i = 0; i < n; i++) {
    uint32_t c = u[i];
    if (c >= 0xD800 && c < 0xDC00 && i + 1 < n) c = 0x10000 + ((c - 0xD800) << 10) + (u[++i] - 0xDC00u);
    if (c >= 0x20 && c != 0x7F) tk_zeichen(t, c, 0);
  }
  return D_OK;
}
int tk_klick(Term *t, int zeile, int spalte) {
  if (!t || t->fd < 0 || !t->maus) return 0;
  vterm_mouse_move(t->vt, zeile, spalte, 0); vterm_mouse_button(t->vt, 1, true, 0); vterm_mouse_button(t->vt, 1, false, 0); return 1;
}
int tk_rad(Term *t, int schritte, int zeile, int spalte) {
  int n = abs(schritte);
  if (!t || t->fd < 0 || (!t->maus && !t->alt)) return 0;
  if (n > 20) n = 20;
  if (t->maus) { vterm_mouse_move(t->vt, zeile, spalte, 0); while (n--) vterm_mouse_button(t->vt, schritte > 0 ? 4 : 5, true, 0); }
  else while (n--) vterm_keyboard_key(t->vt, schritte > 0 ? VTERM_KEY_UP : VTERM_KEY_DOWN, 0);
  return 1;
}

/* ---------- Ansicht ---------- */
void tk_groesse(Term *t, int z, int s) {
  if (!t) return;
  z = z < 2 ? 2 : z > 500 ? 500 : z; s = s < 4 ? 4 : s > 1000 ? 1000 : s;
  if (z == t->zeilen && s == t->spalten) return;
  t->zeilen = z; t->spalten = s; vterm_set_size(t->vt, z, s); vterm_screen_flush_damage(t->schirm); t->neu = 1;
  struct winsize w = { .ws_row = (unsigned short)z, .ws_col = (unsigned short)s };
  if (t->fd >= 0) ioctl(t->fd, TIOCSWINSZ, &w);
}
void tk_farben(Term *t, uint32_t v, uint32_t h, const uint32_t *a) {
  VTermColor fv, fh, f; VTermState *st;
  if (!t) return;
  st = vterm_obtain_state(t->vt); t->vorn = v; t->hinten = h;
  vterm_color_rgb(&fv, v & 255, v >> 8 & 255, v >> 16 & 255); vterm_color_rgb(&fh, h & 255, h >> 8 & 255, h >> 16 & 255);
  vterm_screen_set_default_colors(t->schirm, &fv, &fh);
  for (int i = 0; a && i < 16; i++) { vterm_color_rgb(&f, a[i] & 255, a[i] >> 8 & 255, a[i] >> 16 & 255); vterm_state_set_palette_color(st, i, &f); }
  t->neu = 1;
}
int tk_rueck(Term *t) { return t && !t->alt ? t->rueckN : 0; }
void tk_cursor(Term *t, int *z, int *s, int *sicht) { if (!t) return; *z = t->czeile; *s = t->cspalte; *sicht = t->csicht && t->fd >= 0; }

static int holen(Term *t, int abs, Zelle *aus, int max) {  /* abs: 0 = älteste Rücklaufzeile, danach der Bildschirm */
  int n = t->spalten < max ? t->spalten : max, r = tk_rueck(t), i = 0;
  if (abs < 0 || abs >= r + t->zeilen) return 0;
  if (abs < r) { Alt *a = &t->rueck[(t->rueckKopf + abs) % t->rueckMax]; for (; i < n && i < a->n; i++) aus[i] = a->z[i]; }
  else for (; i < n; i++) { VTermScreenCell c; VTermPos p = { .row = abs - r, .col = i }; if (!vterm_screen_get_cell(t->schirm, p, &c)) break; umsetzen(t, &c, &aus[i]); }
  for (; i < n; i++) aus[i] = (Zelle){ ' ', t->vorn, t->hinten, Z_LEER, 1 };
  return n;
}
int tk_zeile(Term *t, int zeile, int versatz, Zelle *aus, int max) { return t && aus && max > 0 ? holen(t, tk_rueck(t) - versatz + zeile, aus, max) : 0; }

int tk_text(Term *t, int z1, int s1, int z2, int s2, char *aus, int platz) {
  int n = 0; Zelle *z;
  if (!t || !aus || platz < 8 || !(z = malloc(sizeof(Zelle) * (size_t)t->spalten))) return 0;
  if (z1 < 0) { z1 = 0; s1 = 0; }
  for (int r = z1; r <= z2 && n < platz - 8; r++) {
    int k = holen(t, r, z, t->spalten), ab = r == z1 ? s1 : 0, bis = r == z2 ? s2 : k - 1, ende = n;
    if (!k) break;
    for (int i = ab < 0 ? 0 : ab; i <= bis && i < k && n < platz - 8; i++) {
      uint32_t c = z[i].zeichen;
      if (!z[i].breite) continue;
      if (c < 0x80) aus[n++] = (char)c;
      else if (c < 0x800) { aus[n++] = (char)(0xC0 | c >> 6); aus[n++] = (char)(0x80 | (c & 63)); }
      else if (c < 0x10000) { aus[n++] = (char)(0xE0 | c >> 12); aus[n++] = (char)(0x80 | (c >> 6 & 63)); aus[n++] = (char)(0x80 | (c & 63)); }
      else { aus[n++] = (char)(0xF0 | c >> 18); aus[n++] = (char)(0x80 | (c >> 12 & 63)); aus[n++] = (char)(0x80 | (c >> 6 & 63)); aus[n++] = (char)(0x80 | (c & 63)); }
      if (c != ' ') ende = n;
    }
    n = ende;                                            /* Leerzeichen am Zeilenende gehören nicht zum Text */
    if (r < z2) aus[n++] = '\n';
  }
  free(z); aus[n] = 0; return n;
}
