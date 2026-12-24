/* termkern_probe.c – prüft src/plattform/termkern.c mit einer echten Shell (nur macOS). Aufruf über tests/termkern_pruefen.sh:
 * Wegwerf-Ordner als HOME, beendet nur selbst gestartete Prozesse. Während einer Wartezeit immer weiterlesen (lies): zsh wartet, bis seine
 * Ausgabe abgeholt ist, und Strg+Z oder Strg+C gehen solange als gewöhnliches Zeichen verloren. */
#include "termkern.h"
#include <Carbon/Carbon.h>
#define ok pruefe                                      /* Carbon kennt schon ein ok */
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <unistd.h>
#include <signal.h>
#include <time.h>
static double jetzt(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec/1e9;}
static char txt[400000], n[128], b[4096];
static char *alles(Term*t){int k=tk_text(t,0,0,tk_rueck(t)+100,9999,txt,sizeof txt);txt[k]=0;return txt;}
static int warte(Term*t,const char*s,double max){double e=jetzt()+max;while(jetzt()<e){tk_takt(t,262144);if(strstr(alles(t),s))return 1;usleep(5000);}return 0;}
static void lies(Term*t,double s){double e=jetzt()+s;while(jetzt()<e){tk_takt(t,262144);usleep(5000);}}
static int laeuft(Term*t,int soll,const char*name,double max){double e=jetzt()+max;while(jetzt()<e){tk_takt(t,262144);int l=tk_laeuft(t,n,sizeof n);if(l==soll&&(!name||!strcmp(n,name)))return 1;usleep(10000);}return 0;}
static int warteEnde(Term*t,double max){double e=jetzt()+max;while(jetzt()<e){if(tk_takt(t,262144)&T_ENDE)return 1;usleep(5000);}return 0;}
static void sag(Term*t,const char*s){tk_sende(t,s,(int)strlen(s));}
static void ok(int w,const char*s){printf("  %s %s\n",w?"ok  ":"FEHL",s);fflush(stdout);}
int main(int c,char**v){(void)c;const char*sh=v[1],*D=v[2];printf("== %s\n",sh);
 dup2(1,50);Term*t=tk_neu(24,80,3000);ok(tk_start(t,D,sh,"","de_DE.UTF-8")==0,"startet");
 sag(t,"echo A$((40+2))B; pwd\r");ok(warte(t,"A42B",8),"erste Eingabe sofort nach dem Start wird ausgeführt");ok(warte(t,strrchr(D,'/'),3),"im richtigen Ordner");
 ok(laeuft(t,0,NULL,3),"Shell wartet: nichts läuft");
 sag(t,"echo gr\xc3\xbc\xc3\x9f" "e; ls\r");ok(warte(t,"\ngr\xc3\xbc\xc3\x9f" "e",3),"Umlaute");ok(warte(t,"\xc3\x84pfel",3),"zerlegter Dateiname wird zusammengesetzt");
 sag(t,"echo FD=$(ls /dev/fd/ | tr '\\n' ,)=\r");ok(warte(t,"\nFD=0,1,2,",3)&&!strstr(alles(t),",50,"),"offene Dateien der App werden nicht vererbt");
 sag(t,"echo T=$TERM L=$LANG P=${SIMPLINC_PB_PROBE:-leer}\r");ok(warte(t,"\nT=xterm-256color",3)&&strstr(alles(t),"P=leer"),"Umgebung: TERM gesetzt, eigene Variablen entfernt");
 sag(t,"sleep 30\r");ok(laeuft(t,1,"sleep",3),"Programm läuft, Name stimmt");tk_zeichen(t,'c',4);ok(laeuft(t,0,NULL,3),"Strg+C beendet es");
 sag(t,"sleep 31\r");laeuft(t,1,"sleep",3);lies(t,.2);tk_zeichen(t,'z',4);lies(t,.4);ok(laeuft(t,1,NULL,1),"Strg+Z: angehalten zählt als laufend");sag(t,"fg\r");lies(t,.5);tk_zeichen(t,'c',4);ok(laeuft(t,0,NULL,3),"… fg holt es zurück, Strg+C beendet es");
 {FILE*q;char z[2000];snprintf(b,sizeof b,"%s/v.c",D);q=fopen(b,"w");fputs("#include <unistd.h>\nint main(void){sleep(60);}",q);fclose(q);
  snprintf(b,sizeof b,"cd '%s' && cc v.c -o 2.1.354 && ln -s 2.1.354 claude",D);system(b);sag(t,"GEHEIM=kennwort ./claude eins 'zwei drei' vier fuenf\r");int l=laeuft(t,1,"2.1.354",4);tk_startzeile(t,z,sizeof z);
  ok(l&&!strcmp(z,"./claude\neins\nzwei drei"),"Startzeile: „claude“ statt der Versionsnummer, höchstens drei Wörter, nie die Umgebung");tk_startzeile(t,z,6);ok(!strcmp(z,"./cla"),"… Puffer zu klein: abgeschnitten");
  tk_zeichen(t,'c',4);laeuft(t,0,NULL,3);tk_startzeile(t,z,sizeof z);ok(!z[0],"… nichts läuft: leer");}
 ok(!tk_klick(t,2,3),"Klick ohne Mausmodus bleibt bei der Ansicht");sag(t,"printf '\\033[?1000h\\033[?1006h'; cat -v\r");laeuft(t,1,"cat",3);lies(t,.2);ok(tk_klick(t,2,3),"Klick geht ans Programm, wenn es die Maus will");tk_zeichen(t,13,0);
 ok(warte(t,"^[[<0;4;3M^[[<0;4;3m",3),"… als Drücken und Loslassen an der richtigen Stelle");tk_zeichen(t,'c',4);laeuft(t,0,NULL,3);sag(t,"printf '\\033[?1000l\\033[?1006l'\r");lies(t,.2);
 sag(t,"cat -vt\r");laeuft(t,1,"cat",3);
 { static const int L[][2]={{96,0},{120,0},{48,0},{48,1},{123,0},{123,2},{123,4},{53,0}};for(int i=0;i<8;i++)tk_druck(t,L[i][0],L[i][1]);tk_druck(t,36,0);
   ok(warte(t,"\n^[[15~^[OQ^I^[[Z^[[D^[b^[[1;5D^[",3),"F5, F2, Pfeile, Wortsprung, Esc kommen richtig an"); }
 { char id[200]="";TISInputSourceRef q=TISCopyCurrentKeyboardLayoutInputSource();CFStringGetCString(TISGetInputSourceProperty(q,kTISPropertyInputSourceID),id,200,kCFStringEncodingUTF8);CFRelease(q);
   int de=strstr(id,"German")||strstr(id,"QWERTZ"),abc=strstr(id,"ABC")||strstr(id,"US");
   if(de||abc){static const int G[]={10,0,49,0,24,0,14,0,45,2,49,0,37,2,41,0,-1},A[]={32,2,0,0,14,2,14,0,22,1,19,1,-1};const int*L=de?G:A;int f=0;for(;*L>=0;L+=2)f|=tk_druck(t,L[0],L[1])!=D_OK;tk_druck(t,36,0);
     int da=!f&&(warte(t,de?"\n^\xc3\xa9~@\xc3\xb6":"\n\xc3\xa4\xc3\xa9^@",2)||warte(t,de?"\n^M-CM-)~@M-CM-6":"\nM-CM-$M-CM-)^@",1));      /* je nach Sprache zeigt cat -v Umlaute aus */
     if(!da)printf("       f=%d Bildschirm: %s\n",f,strstr(alles(t),"cat -vt"));ok(da,de?"Tottasten und Wahl-Zeichen: ^ é ~ @ ö":"Tottasten: Wahl+U a = ä, Wahl+E e = é, dazu ^ @");}
   else printf("       übersprungen: Tottasten (Belegung %s)\n",id); }
 tk_zeichen(t,'c',4);laeuft(t,0,NULL,3);
 tk_groesse(t,40,120);sag(t,"stty size\r");ok(warte(t,"40 120",3),"neue Größe kommt an");
 sag(t,"seq 1 5000\r");ok(warte(t,"\n5000",5)&&tk_rueck(t)==3000,"5000 Zeilen: Rücklauf auf 3000 begrenzt");
 tk_groesse(t,10,30);tk_groesse(t,60,200);tk_groesse(t,24,80);ok(tk_lebt(t),"Größe hin und her");double z=jetzt();tk_ende(t);printf("       Beenden %.2f s\n",jetzt()-z);tk_weg(t);
 t=tk_neu(24,80,3000);tk_start(t,D,sh,"","");tk_erst(t,"echo EINMAL\r",12);ok(warte(t,"\nEINMAL",8),"erste Eingabe wartet auf die Eingabezeile");{char*q=strstr(alles(t),"echo EINMAL");ok(q&&!strstr(q+5,"echo EINMAL"),"… und steht nur einmal da");}tk_weg(t);
 {static const char*N[]={".zshrc",".bashrc",".bash_profile",".profile"};char z[300];                      /* Startdatei fragt etwas: erst ein Programm, dann eine einzelne Taste */
  for(int i=0;i<4;i++){if(i==1||i==3)continue;snprintf(z,sizeof z,"%s/%s",D,N[i]);FILE*q=fopen(z,"w");fprintf(q,"cd '%s'; head -n 1 > frage.txt; echo FRAGE; read -%s taste; echo \"=$taste=\"\n",D,strstr(sh,"zsh")?"k1":"n1");fclose(q);}
  t=tk_neu(24,80,3000);tk_start(t,D,sh,"","");tk_erst(t,"echo BEFEHL\r",12);lies(t,2.6);ok(!strstr(alles(t),"BEFEHL"),"Startdatei liest noch: Der Befehl wartet, auch über 2 s");
  sag(t,"antwort\r");ok(warte(t,"\nFRAGE",3),"… das Programm bekommt nur, was getippt wurde");lies(t,2.2);ok(!strstr(alles(t),"BEFEHL"),"… eine einzelne Ja/Nein-Taste bekommt ihn auch nicht");
  tk_zeichen(t,'j',0);ok(warte(t,"=j=",3)&&warte(t,"\nBEFEHL",5),"… danach läuft er in der Shell");
  snprintf(z,sizeof z,"grep -qx antwort '%s/frage.txt'",D);ok(system(z)==0,"… und die Antwort kam heil an");tk_weg(t);for(int i=0;i<4;i++){snprintf(z,sizeof z,"%s/%s",D,N[i]);unlink(z);}}
 t=tk_neu(24,80,3000);tk_start(t,D,sh,"","");snprintf(b,sizeof b,"cat > '%s/gross.txt'\r",D);sag(t,b);laeuft(t,1,"cat",8);
 int G=200000;char*g=malloc(G+1);for(int i=0;i<G;i++)g[i]=i%80==79?'\n':'a'+i%26;z=jetzt();tk_einfuegen(t,g,G);double block=jetzt()-z;while(tk_wartet(t)&&jetzt()-z<20){tk_takt(t,262144);usleep(1000);}double fertig=jetzt()-z;usleep(300000);tk_takt(t,1<<20);tk_zeichen(t,'d',4);laeuft(t,0,NULL,3);
 snprintf(b,sizeof b,"%s/gross.txt",D);FILE*f=fopen(b,"rb");char*r=calloc(1,G+10);int k=f?(int)fread(r,1,G+9,f):-1;if(f)fclose(f);printf("       %d von %d Zeichen, %.1f s, Aufruf blockiert %.3f s\n",k,G,fertig,block);ok(k==G&&!memcmp(g,r,G),"200.000 Zeichen eingefügt, nichts verloren");free(g);free(r);
 sag(t,"cat -v\r");laeuft(t,1,"cat",3);tk_einfuegen(t,"X\x1b[201~Y\x07Z\xc2\x9bW",13);sag(t,"\r");ok(warte(t,"X[201~YZW",3)&&!strstr(alles(t),"^["),"Steuerzeichen fliegen beim Einfügen raus");tk_weg(t);
 int nr=strstr(sh,"zsh")?771:881;char taub[200];snprintf(taub,sizeof taub,"trap '' HUP TERM; echo TAUB; sleep %d; sleep %d",nr,nr+1);t=tk_neu(24,80,3000);tk_start(t,D,sh,taub,"");ok(warte(t,"TAUB",8),"mitgegebener Befehl läuft");usleep(300000);int pid=tk_pid(t);z=jetzt();tk_ende(t);printf("       Beenden %.2f s\n",jetzt()-z);usleep(200000);ok(kill(pid,0)!=0,"taubes Programm ist wirklich weg");snprintf(b,sizeof b,"pgrep -x sleep | xargs -n1 ps -o args= -p | grep -qE 'sleep (%d|%d)'",nr,nr+1);ok(system(b)!=0,"… und seine Kinder auch");tk_weg(t);
 t=tk_neu(24,80,3000);tk_start(t,D,sh,"","");sag(t,"exit\r");ok(warteEnde(t,8),"exit wird gemeldet");lies(t,.3);ok(!tk_lebt(t)&&!tk_pid(t),"… und ist zu Ende");tk_weg(t);
 snprintf(b,sizeof b,"ps -axo ppid=,stat= | awk '$1==%d && $2 ~ /Z/' | wc -l | tr -d ' ' | grep -qx 0",getpid());ok(system(b)==0,"keine Zombies");
 t=tk_neu(24,80,100);ok(tk_start(t,"/tmp","/gibt/es/nicht","","")!=0,"falsche Shell: Fehler statt Absturz");tk_weg(t);return 0;}
