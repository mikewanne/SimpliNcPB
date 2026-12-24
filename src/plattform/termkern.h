/* termkern.h – ein Terminal: Prozess an einer PTY, Bildschirm von libvterm (Claude, 24.12.2026; nur macOS). Alles im Hauptthread rufen. */
#ifndef TERMKERN_H
#define TERMKERN_H
#include <stdint.h>

typedef struct Term Term;
/* 20 Bytes, Farben wie in PureBasic (0x00BBGGRR) */
typedef struct { uint32_t zeichen, vorn, hinten, art, breite; } Zelle;
enum { Z_FETT = 1, Z_KURSIV = 2, Z_UNTER = 4, Z_DURCH = 8, Z_LEER = 16 /* Hintergrund ist der normale */ };
enum { D_NICHT = 0, D_OK = 1, D_HOCH = 2, D_RUNTER = 3, D_ANFANG = 4, D_ENDE = 5 };   /* tk_druck: 2 bis 5 = die Ansicht soll rollen */
enum { T_NEU = 1, T_ENDE = 2 };                         /* tk_takt */

Term *tk_neu(int zeilen, int spalten, int rueckzeilen);
int   tk_start(Term *t, const char *ordner, const char *shell, const char *befehl, const char *sprache); /* 0 ok, sonst errno */
int   tk_takt(Term *t, int hoechstens);                 /* lesen, senden, Ende bemerken: T_NEU | T_ENDE */
int   tk_lebt(Term *t);
int   tk_pid(Term *t);
int   tk_laeuft(Term *t, char *name, int platz);        /* 1 = in der Shell läuft noch ein Programm */
int   tk_startzeile(Term *t, char *aus, int platz);     /* seine Startzeile, höchstens drei Wörter, je eine Zeile */
int   tk_ordner(Term *t, char *aus, int platz);
int   tk_titel(Term *t, char *aus, int platz);
void  tk_ende(Term *t);                                 /* Prozesse beenden, höchstens rund 1 s */
void  tk_weg(Term *t);                                  /* tk_ende und Speicher frei */

void  tk_sende(Term *t, const char *daten, int n);
void  tk_erst(Term *t, const char *daten, int n);       /* gleich nach tk_start: geht hinaus, sobald die Shell ihre Eingabezeile zeigt */
int   tk_wartet(Term *t);                               /* noch nicht angenommene Bytes */
void  tk_einfuegen(Term *t, const char *daten, int n);  /* Steuerzeichen fliegen raus, Zeilenende wird zu Return */
int   tk_klammer(Term *t);                              /* 1 = das Programm erkennt Eingefügtes selbst (bracketed paste) */
void  tk_taste(Term *t, int vtermTaste, int zusatz);    /* zusatz: 1 Umschalt, 2 Alt, 4 Strg */
void  tk_zeichen(Term *t, uint32_t zeichen, int zusatz);
int   tk_druck(Term *t, int code, int zusatz);          /* Tastendruck nach Lage der Taste; zusatz: 1 Umschalt, 2 Wahl, 4 Strg, 16 Feststell. D_* */
int   tk_klick(Term *t, int zeile, int spalte);         /* linke Taste, nur wenn das Programm die Maus haben will */
int   tk_rad(Term *t, int schritte, int zeile, int spalte);  /* 1 = ging ans Programm, 0 = die Ansicht soll rollen */

void  tk_groesse(Term *t, int zeilen, int spalten);
void  tk_farben(Term *t, uint32_t vorn, uint32_t hinten, const uint32_t *ansi16);
int   tk_rueck(Term *t);                                /* Zeilen im Rücklauf */
void  tk_cursor(Term *t, int *zeile, int *spalte, int *sichtbar);
int   tk_zeile(Term *t, int zeile, int versatz, Zelle *aus, int max);
int   tk_text(Term *t, int z1, int s1, int z2, int s2, char *aus, int platz); /* z zählt ab ältester Rücklaufzeile */
#endif
