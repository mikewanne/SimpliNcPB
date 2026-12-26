; film.pbi – einen Film oder ein Musikstück im eigenen Programm abspielen (Claude, 26.12.2026)
; Es gibt immer nur EINEN Film. Alles nur im Hauptthread, außer FpBereit() (darf und soll in den Lade-Thread).
; Der Player des Systems (macOS: AVFoundation · Linux: GStreamer mit gtksink) wird erst beim ersten Film geladen: kein Aufschlag beim
; Programmstart, und unter Linux startet NC auch ohne GStreamer. Die Film-Befehle von PureBasic binden beides fest ein (Mac +65 ms je
; Start, Linux VLC als Pflicht) und kennen bei Musik weder Länge noch Springen; darum hier derselbe Player direkt.
; Linux: Zustandswechsel, Springen und Abfragen macht ein eigener Thread. Hängt ein Laufwerk, hängt nur er, nie das Fenster.
;
;   FpBereit()                             Player laden; #False = geht hier nicht (FpGrund)
;   FpAuf(flaeche, pfad, spielen, laut)    Film in das Gadget legen; das Ergebnis steht nach und nach in FpJetzt
;   FpTakt()                               etwa alle 100 ms rufen: holt den Stand nach FpJetzt
;   FpParken()                             Bild aus dem Fenster nehmen, der Film läuft weiter; danach FpUmhaengen()
;   FpSpielen() · FpPause() · FpSpringen(sek, genau) · FpLaut(0…100) · FpPlatz(b, h) · FpUmhaengen(flaeche)
;   FpWeg()                                sofort still und weg; Reste räumt FpRest() (#True = noch etwas da), am Programmende FpEnde()
;   Klicks aufs Bild: macOS über das CanvasGadget, Linux zählt FpKlicks, FpDoppel und FpRad (hoch = +1) mit.
EnableExplicit

Enumeration
  #Fp_Aus
  #Fp_Laedt
  #Fp_Steht
  #Fp_Spielt
  #Fp_Ende
  #Fp_Fehler
EndEnumeration
Structure FpStand
  Zustand.i
  Zeit.d
  Dauer.d                    ; < 0 = unbekannt
  HatBild.i
  B.i                        ; Bildgröße, 0 = noch unbekannt
  H.i
  OhneTon.i                  ; der Ton hat ein Format, das dem System fehlt
  Fehler.s
EndStructure
Global FpJetzt.FpStand, FpGrund.s, FpMutex.i = CreateMutex(), FpGeladen.i      ; FpGeladen: 0 nie versucht, 1 geht, -1 geht nicht
Global FpKlicks.i, FpDoppel.i, FpRad.i                                  ; nur Linux
FpJetzt\Dauer = -1

Procedure.d FpStaerke(laut.i)                                  ; 0…100 → Verstärkung; das Ohr hört nicht linear
  ProcedureReturn Pow(ClampI(laut, 0, 100) / 100, 2)
EndProcedure

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS

  HeaderSection
    typedef struct { long long wert; int skala; unsigned int art; long long epoche; } fp_zeit;      /* CMTime */
    extern void fp_senden(void) __asm__("_objc_msgSend");
    extern void *fp_name(const char *n) __asm__("_sel_registerName");
    /* -1 = unbekannt oder unendlich */
    double fp_sekunden(void *o, const char *was) {
      fp_zeit t;
      if (!o) return -1;
      t = ((fp_zeit (*)(void *, void *))fp_senden)(o, fp_name(was));
      if (!(t.art & 1) || (t.art & 28) || t.skala <= 0) return -1;
      return (double)t.wert / t.skala;
    }
    void fp_springen(void *player, double s, int genau) {
      fp_zeit z = {(long long)(s * 600), 600, 1, 0}, spiel = {genau ? 0 : 150, 600, 1, 0};
      if (player) ((void (*)(void *, void *, fp_zeit, fp_zeit, fp_zeit))fp_senden)(player, fp_name("seekToTime:toleranceBefore:toleranceAfter:"), z, spiel, spiel);
    }
  EndHeaderSection
  ImportC ""
    FpSekunden.d(*objekt, was.p-ascii) As "_fp_sekunden"
    FpSprung(*player, s.d, genau.l) As "_fp_springen"
  EndImport

  Global FpPlayer.i, FpEbene.i, FpWill.i, FpBekannt.i, FpGesprungen.q, FpZiel.d, FpStockt.q

  Procedure.i FpBereit()
    LockMutex(FpMutex)
    If FpGeladen = 0
      FpGeladen = IIfI(Bool(OpenLibrary(#PB_Any, "/System/Library/Frameworks/AVFoundation.framework/AVFoundation") <> 0), 1, -1)
      If FpGeladen < 0 : FpGrund = "Der Player von macOS lässt sich nicht laden." : EndIf
    EndIf
    UnlockMutex(FpMutex)
    ProcedureReturn Bool(FpGeladen > 0)
  EndProcedure

  Procedure.i FpGehtEine(*spuren)                              ; #True = keine Spur oder mindestens eine lesbare
    Protected i, n = CocoaMessage(0, *spuren, "count")
    For i = 0 To n - 1
      If CocoaMessage(0, CocoaMessage(0, *spuren, "objectAtIndex:", i), "isDecodable") & $FF : ProcedureReturn #True : EndIf
    Next
    ProcedureReturn Bool(n = 0)
  EndProcedure

  Procedure FpPlatz(b.i, h.i)
    Protected r.NSRect
    If FpEbene = 0 : ProcedureReturn : EndIf
    r\size\width = MaxI(1, b) : r\size\height = MaxI(1, h)
    CocoaMessage(0, 0, "CATransaction begin") : CocoaMessage(0, 0, "CATransaction setDisableActions:", #True)
    CocoaMessage(0, FpEbene, "setFrame:@", @r)
    CocoaMessage(0, 0, "CATransaction commit")
  EndProcedure

  Procedure FpUmhaengen(flaeche.i)
    If FpEbene = 0 Or Not IsGadget(flaeche) : ProcedureReturn : EndIf
    CocoaMessage(0, GadgetID(flaeche), "setWantsLayer:", #True)
    CocoaMessage(0, 0, "CATransaction begin") : CocoaMessage(0, 0, "CATransaction setDisableActions:", #True)
    CocoaMessage(0, FpEbene, "removeFromSuperlayer")
    CocoaMessage(0, CocoaMessage(0, GadgetID(flaeche), "layer"), "addSublayer:", FpEbene)
    CocoaMessage(0, 0, "CATransaction commit")
    FpPlatz(GadgetWidth(flaeche), GadgetHeight(flaeche))
  EndProcedure

  Procedure FpParken() : If FpEbene : CocoaMessage(0, FpEbene, "removeFromSuperlayer") : EndIf : EndProcedure

  Procedure FpLaut(laut.i)
    Protected v.f = FpStaerke(laut)
    If FpPlayer : CocoaMessage(0, FpPlayer, "setVolume:@", @v) : EndIf
  EndProcedure

  Procedure FpWeg()
    If FpPlayer
      CocoaMessage(0, FpPlayer, "pause")
      If FpEbene : CocoaMessage(0, FpEbene, "removeFromSuperlayer") : CocoaMessage(0, FpEbene, "setPlayer:", 0) : CocoaMessage(0, FpEbene, "release") : EndIf
      CocoaMessage(0, FpPlayer, "replaceCurrentItemWithPlayerItem:", 0)
      CocoaMessage(0, FpPlayer, "release")
    EndIf
    FpPlayer = 0 : FpEbene = 0 : FpWill = #False : FpBekannt = #False : FpGesprungen = 0 : FpStockt = 0
    ClearStructure(@FpJetzt, FpStand) : InitializeStructure(@FpJetzt, FpStand) : FpJetzt\Dauer = -1
  EndProcedure
  Procedure.i FpRest() : ProcedureReturn #False : EndProcedure
  Procedure FpEnde() : FpWeg() : EndProcedure

  Procedure.i FpAuf(flaeche.i, pfad.s, spielen.i, laut.i)
    Protected topf, url
    FpWeg()
    If FpGeladen < 1 Or Not IsGadget(flaeche) : ProcedureReturn #False : EndIf
    topf = CocoaMessage(0, 0, "NSAutoreleasePool new")
    url = CocoaMessage(0, 0, "NSURL fileURLWithPath:$", @pfad)
    If url : FpPlayer = CocoaMessage(0, CocoaMessage(0, 0, "AVPlayer alloc"), "initWithURL:", url) : EndIf
    If FpPlayer
      FpEbene = CocoaMessage(0, 0, "AVPlayerLayer playerLayerWithPlayer:", FpPlayer)
      If FpEbene : CocoaMessage(0, FpEbene, "retain") : EndIf
      FpLaut(laut) : FpUmhaengen(flaeche)
      FpWill = spielen : FpJetzt\Zustand = #Fp_Laedt
      If spielen : CocoaMessage(0, FpPlayer, "play") : EndIf
    EndIf
    CocoaMessage(0, topf, "drain")
    ProcedureReturn Bool(FpPlayer <> 0)
  EndProcedure

  Procedure FpFehler(t.s)
    CocoaMessage(0, FpPlayer, "pause")
    FpJetzt\Zustand = #Fp_Fehler : FpJetzt\Fehler = t
  EndProcedure

  Procedure FpTakt()
    Protected topf, teil, status, f, werk, spuren, s.NSSize, z.d
    If FpPlayer = 0 Or FpJetzt\Zustand = #Fp_Fehler : ProcedureReturn : EndIf
    topf = CocoaMessage(0, 0, "NSAutoreleasePool new")
    teil = CocoaMessage(0, FpPlayer, "currentItem") : If teil : status = CocoaMessage(0, teil, "status") : EndIf
    If teil = 0 Or status = 2
      If teil : f = CocoaMessage(0, teil, "error") : EndIf
      If f : f = CocoaMessage(0, f, "localizedDescription") : EndIf
      If f : FpFehler(PeekS(CocoaMessage(0, f, "UTF8String"), -1, #PB_UTF8)) : Else : FpFehler("Der Player von macOS kann diese Datei nicht öffnen.") : EndIf
    ElseIf status = 1
      If Not FpBekannt
        FpBekannt = #True
        werk = CocoaMessage(0, teil, "asset")
        spuren = CocoaMessage(0, werk, "tracksWithMediaType:$", @"vide") : FpJetzt\HatBild = Bool(CocoaMessage(0, spuren, "count") > 0)
        If Not CocoaMessage(0, werk, "isPlayable") & $FF Or Not FpGehtEine(spuren)
          FpFehler("macOS fehlt der Decoder für dieses Format.")
        Else
          spuren = CocoaMessage(0, werk, "tracksWithMediaType:$", @"soun") : FpJetzt\OhneTon = Bool(Not FpGehtEine(spuren))
        EndIf
      EndIf
      If FpJetzt\Zustand <> #Fp_Fehler
        If FpJetzt\HatBild And FpJetzt\B = 0
          CocoaMessage(@s, teil, "presentationSize") : FpJetzt\B = Int(s\width) : FpJetzt\H = Int(s\height)
        EndIf
        FpJetzt\Dauer = FpSekunden(teil, "duration")
        z = FpSekunden(teil, "currentTime")
        If FpGesprungen And ElapsedMilliseconds() - FpGesprungen < 250 : z = FpZiel : Else : FpGesprungen = 0 : EndIf      ; der Sprung ist noch unterwegs
        If z >= 0 : FpJetzt\Zeit = z : EndIf
        If CocoaMessage(0, FpPlayer, "timeControlStatus") <> 0
          FpJetzt\Zustand = #Fp_Spielt
        ElseIf FpGesprungen = 0 And FpJetzt\Dauer > 0 And z >= FpJetzt\Dauer - 0.06
          FpJetzt\Zustand = #Fp_Ende : FpJetzt\Zeit = FpJetzt\Dauer : FpWill = #False
        Else
          FpJetzt\Zustand = #Fp_Steht
        EndIf
        ; Soll laufen, steht aber: mitten im Film abgebrochen (defekte Datei, Laufwerk weg). Das meldet macOS sonst nur als Mitteilung.
        If FpWill And FpJetzt\Zustand = #Fp_Steht
          If FpStockt = 0 : FpStockt = ElapsedMilliseconds() : ElseIf ElapsedMilliseconds() - FpStockt > 1500 : FpFehler("Hier geht es nicht weiter: Die Datei ist beschädigt oder das Laufwerk antwortet nicht.") : EndIf
        Else
          FpStockt = 0
        EndIf
      EndIf
    EndIf
    CocoaMessage(0, topf, "drain")
  EndProcedure

  Procedure FpSpringen(sek.d, genau.i)
    If FpPlayer = 0 Or FpJetzt\Zustand < #Fp_Steht Or FpJetzt\Zustand = #Fp_Fehler : ProcedureReturn : EndIf
    FpZiel = MaxD(0, sek) : FpGesprungen = ElapsedMilliseconds() : FpJetzt\Zeit = FpZiel
    FpSprung(FpPlayer, FpZiel, genau)
    If FpJetzt\Zustand = #Fp_Ende : FpJetzt\Zustand = #Fp_Steht : EndIf
  EndProcedure
  Procedure FpSpielen()
    If FpPlayer = 0 Or FpJetzt\Zustand = #Fp_Fehler : ProcedureReturn : EndIf
    If FpJetzt\Zustand = #Fp_Ende : FpSpringen(0, #True) : EndIf
    FpWill = #True : CocoaMessage(0, FpPlayer, "play")
  EndProcedure
  Procedure FpPause()
    If FpPlayer : FpWill = #False : CocoaMessage(0, FpPlayer, "pause") : EndIf
  EndProcedure

CompilerElse

  HeaderSection
    #include <pthread.h>
    #include <dlfcn.h>
    #include <stdlib.h>
    #include <string.h>
    #include <stdio.h>
    #include <time.h>
    #define NCF(erg, name, was) static erg (*nc_##name) was;
    NCF(int, gst_init_check, (int *, char ***, void **))
    NCF(void *, gst_element_factory_find, (const char *))
    NCF(void *, gst_element_factory_make, (const char *, const char *))
    NCF(int, gst_element_set_state, (void *, int))
    NCF(int, gst_element_get_state, (void *, int *, int *, unsigned long long))
    NCF(int, gst_element_query_position, (void *, int, long long *))
    NCF(int, gst_element_query_duration, (void *, int, long long *))
    NCF(int, gst_element_seek_simple, (void *, int, int, long long))
    NCF(void *, gst_element_get_bus, (void *))
    NCF(void *, gst_bus_pop, (void *))
    NCF(void, gst_mini_object_unref, (void *))
    NCF(void, gst_message_parse_error, (void *, void **, char **))
    NCF(const void *, gst_message_get_structure, (void *))
    NCF(char *, gst_structure_to_string, (const void *))
    NCF(int, gst_structure_get_int, (const void *, const char *, int *))
    NCF(void *, gst_pad_get_current_caps, (void *))
    NCF(void *, gst_caps_get_structure, (void *, unsigned int))
    NCF(void, gst_object_unref, (void *))
    NCF(void *, gst_object_ref_sink, (void *))
    NCF(char *, gst_filename_to_uri, (const char *, void **))
    NCF(void, g_object_set, (void *, const char *, ...))
    NCF(void, g_object_get, (void *, const char *, ...))
    NCF(void, g_signal_emit_by_name, (void *, const char *, ...))
    NCF(unsigned long, g_signal_connect_data, (void *, const char *, void *, void *, void *, int))
    NCF(void *, g_object_ref, (void *))
    NCF(void, g_object_unref, (void *))
    NCF(void, g_error_free, (void *))
    NCF(void, g_free, (void *))
    NCF(void, gtk_container_add, (void *, void *))
    NCF(void, gtk_container_remove, (void *, void *))
    NCF(void *, gtk_widget_get_parent, (void *))
    NCF(void, gtk_widget_show, (void *))
    NCF(void, gtk_widget_set_size_request, (void *, int, int))
    NCF(void, gtk_widget_add_events, (void *, int))
    NCF(void, gtk_widget_set_can_focus, (void *, int))
    NCF(void *, gtk_window_new, (int))
    NCF(void *, gtk_layout_new, (void *, void *))
    NCF(void *, gtk_bin_get_child, (void *))
    NCF(int, g_main_context_iteration, (void *, int))
    NCF(int, g_main_context_acquire, (void *))
    NCF(void *, g_bus_get_sync, (int, void *, void **))
    NCF(void *, g_dbus_connection_call_sync, (void *, const char *, const char *, const char *, const char *, void *, void *, int, int, void *, void **))
    NCF(void *, g_variant_new, (const char *, ...))
    NCF(void, g_variant_get, (void *, const char *, ...))
    NCF(void, g_variant_unref, (void *))
    #undef NCF

    typedef struct nc_film {
      pthread_mutex_t m; pthread_cond_t c;
      void *play, *senke, *widget, *bus;
      int zustand, hatbild, b, h, ohneton;          /* 1 lädt, 2 steht, 3 spielt, 4 Ende, 5 Fehler */
      double zeit, dauer; char text[400];
      int will, genau, ende, fertig; double sprung, staerke;
      struct nc_film *naechster;
    } nc_film;
    static nc_film *nc_reste;
    int nc_film_klicks, nc_film_doppel, nc_film_rad;

    /* Bildschirmschoner aus, solange ein Video läuft. Nur mit vorhandenem Sitzungsbus, sonst startet GLib einen eigenen. */
    static void nc_ruhe(unsigned int *keks, int an) {
      void *bus, *a, *w;
      if (!an == !*keks || !getenv("DBUS_SESSION_BUS_ADDRESS") || !nc_g_bus_get_sync || !nc_g_dbus_connection_call_sync || !nc_g_variant_new || !nc_g_variant_get) return;
      if (!(bus = nc_g_bus_get_sync(2, 0, 0))) return;
      w = an ? nc_g_variant_new("(ss)", "SimpliNC PB", "Video") : nc_g_variant_new("(u)", *keks);
      a = nc_g_dbus_connection_call_sync(bus, "org.freedesktop.ScreenSaver", "/org/freedesktop/ScreenSaver", "org.freedesktop.ScreenSaver", an ? "Inhibit" : "UnInhibit", w, 0, 0, 1000, 0, 0);
      if (an) { *keks = 0xFFFFFFFFu; if (a) nc_g_variant_get(a, "(u)", keks); } else *keks = 0;      /* gibt es den Dienst nicht: nur einmal fragen */
      if (a) nc_g_variant_unref(a);
      nc_g_object_unref(bus);
    }

    static void *nc_film_lauf(void *x) {
      nc_film *s = x; void *msg; int st, wo, will = 0, bild, n, bereit = 0, zuEnde = 0, sprungLaeuft = 0, neu = 0; unsigned int keks = 0; double sprung, staerke = -1; long long ns, seit = 0; struct timespec t;
      nc_gst_element_set_state(s->play, 3);
      for (;;) {
        pthread_mutex_lock(&s->m);
        if (!s->ende) {
          clock_gettime(CLOCK_REALTIME, &t); t.tv_nsec += 60000000; if (t.tv_nsec >= 1000000000) { t.tv_nsec -= 1000000000; t.tv_sec++; }
          pthread_cond_timedwait(&s->c, &s->m, &t);
        }
        if (s->ende) { pthread_mutex_unlock(&s->m); break; }
        wo = s->zustand;
        pthread_mutex_unlock(&s->m);
        while ((msg = nc_gst_bus_pop(s->bus))) {
          unsigned int art = *(unsigned int *)((char *)msg + 64);                     /* GstMessage.type hinter GstMiniObject, feste ABI von 1.x */
          if (art == 2) {
            void *f = 0; char *d = 0; nc_gst_message_parse_error(msg, &f, &d);
            pthread_mutex_lock(&s->m);
            if (s->zustand != 5) { s->zustand = 5; snprintf(s->text, sizeof s->text, "%s", f ? *(char **)((char *)f + 8) : "GStreamer kann diese Datei nicht abspielen."); }
            pthread_mutex_unlock(&s->m);
            if (f) nc_g_error_free(f);
            nc_g_free(d); wo = 5;
          } else if (art == 1) zuEnde = 1;
          else if (art == 32768) {
            const void *b = nc_gst_message_get_structure(msg); char *z = b ? nc_gst_structure_to_string(b) : 0;
            if (z && !strncmp(z, "missing-plugin", 14)) {
              pthread_mutex_lock(&s->m);
              if (strstr(z, "video/") || strstr(z, "image/")) { if (s->zustand != 5) { s->zustand = 5; snprintf(s->text, sizeof s->text, "Dem System fehlt der Decoder für dieses Format."); } wo = 5; }
              else s->ohneton = 1;
              pthread_mutex_unlock(&s->m);
            }
            nc_g_free(z);
          }
          nc_gst_mini_object_unref(msg);
        }
        if (wo == 5) { nc_ruhe(&keks, 0); if (will >= 0) { will = -1; nc_gst_element_set_state(s->play, 1); } continue; }

        st = 0; n = nc_gst_element_get_state(s->play, &st, 0, 0);
        if (n == 1 && st >= 3) {           /* angekommen, kein Wechsel unterwegs */
          sprungLaeuft = 0;
          if (!bereit) {
            void *pad = 0, *caps, *k; int b = 0, h = 0;
            bereit = 1; n = 0; nc_g_object_get(s->play, "n-video", &n, NULL);
            if (n > 0) nc_g_signal_emit_by_name(s->play, "get-video-pad", 0, &pad);
            if (pad) { caps = nc_gst_pad_get_current_caps(pad); if (caps) { k = nc_gst_caps_get_structure(caps, 0); if (k) { nc_gst_structure_get_int(k, "width", &b); nc_gst_structure_get_int(k, "height", &h); } nc_gst_mini_object_unref(caps); } nc_gst_object_unref(pad); }
            pthread_mutex_lock(&s->m); s->hatbild = n > 0; s->b = b; s->h = h; if (s->zustand == 1) s->zustand = 2; pthread_mutex_unlock(&s->m);
          }
        }
        if (!bereit) {
          /* decodebin verschluckt manchmal den Fehler einer kaputten Datei (rund 3 % unter Last, GStreamer 1.24), dann käme nie etwas: höchstens
             zweimal von vorn, nach 3 und nach 9 s. Bei einem langsamen Laufwerk schadet das nicht, das Gelesene ist dann schon da. */
          clock_gettime(CLOCK_MONOTONIC, &t);
          if (!seit) seit = t.tv_sec * 1000LL + t.tv_nsec / 1000000 + 1;
          else if (neu < 2 && t.tv_sec * 1000LL + t.tv_nsec / 1000000 - seit > (neu ? 9000 : 3000)) { neu++; nc_gst_element_set_state(s->play, 2); nc_gst_element_set_state(s->play, 3); }
          continue;
        }

        pthread_mutex_lock(&s->m);
        sprung = -1;
        if (s->sprung >= 0 && !sprungLaeuft) { sprung = s->sprung; s->sprung = -1; n = s->genau; }
        if (zuEnde && sprung < 0 && s->sprung < 0) { if (s->zustand != 4) { s->zustand = 4; s->will = 0; } }
        if (sprung >= 0) zuEnde = 0;
        if (s->will && s->zustand == 4 && sprung < 0) { sprung = 0; n = 1; zuEnde = 0; }      /* noch einmal von vorn */
        wo = s->will; bild = s->hatbild;
        if (staerke != s->staerke) { staerke = s->staerke; pthread_mutex_unlock(&s->m); nc_g_object_set(s->play, "volume", staerke, NULL); } else pthread_mutex_unlock(&s->m);

        if (sprung >= 0) { nc_gst_element_seek_simple(s->play, 3, n ? 3 : 5, (long long)(sprung * 1e9)); sprungLaeuft = 1; }      /* TIME; FLUSH mit ACCURATE oder KEY_UNIT */
        if (wo != will) { will = wo; nc_gst_element_set_state(s->play, wo ? 4 : 3); }
        nc_ruhe(&keks, will && bild);

        ns = -1; if (!nc_gst_element_query_duration(s->play, 3, &ns)) ns = -1;
        pthread_mutex_lock(&s->m); if (ns > 0) s->dauer = ns / 1e9; pthread_mutex_unlock(&s->m);
        ns = -1; if (!nc_gst_element_query_position(s->play, 3, &ns)) ns = -1;
        pthread_mutex_lock(&s->m);
        if (s->zustand != 5) {
          if (zuEnde) { if (s->dauer > 0) s->zeit = s->dauer; }
          else {
            if (ns >= 0 && !sprungLaeuft && s->sprung < 0) s->zeit = ns / 1e9;
            s->zustand = will ? 3 : 2;
          }
        }
        pthread_mutex_unlock(&s->m);
      }
      nc_g_object_set(s->play, "mute", 1, NULL);
      nc_ruhe(&keks, 0);
      /* playbin hängt die Senke aus einem eigenen Thread ein. Trifft das genau auf dieses Beenden, bleibt sie an: nachfassen, bis alles steht.
         Nie im Hauptthread: Die Senke wartet beim Starten auf ihn, er würde auf sie warten. */
      for (n = 0; n < 200; n++) {
        int a = 0, b = 0;
        nc_gst_element_set_state(s->play, 1); nc_gst_element_set_state(s->senke, 1);
        nc_gst_element_get_state(s->play, &a, 0, 0); nc_gst_element_get_state(s->senke, &b, 0, 0);
        if (a <= 1 && b <= 1 && n > 0) break;
        t.tv_sec = 0; t.tv_nsec = 5000000; nanosleep(&t, 0);
      }
      nc_gst_object_unref(s->bus); nc_gst_object_unref(s->play); nc_gst_object_unref(s->senke);
      pthread_mutex_lock(&s->m); s->fertig = 1; pthread_mutex_unlock(&s->m);        /* das Widget gibt der Hauptthread frei */
      return 0;
    }

    /* 1 = geht, 0 = kein GStreamer, -1 = der Baustein gtksink oder playbin fehlt */
    int nc_film_bereit(void) {
      void *g = dlopen("libgstreamer-1.0.so.0", RTLD_NOW | RTLD_LOCAL), *f;
      if (!g) return 0;
      #define H(aus, name) if (!(*(void **)&nc_##name = dlsym(aus, #name))) return 0;
      H(g, gst_init_check) H(g, gst_element_factory_find) H(g, gst_element_factory_make) H(g, gst_element_set_state) H(g, gst_element_get_state) H(g, gst_element_query_position)
      H(g, gst_element_query_duration) H(g, gst_element_seek_simple) H(g, gst_element_get_bus) H(g, gst_bus_pop) H(g, gst_mini_object_unref) H(g, gst_message_parse_error)
      H(g, gst_message_get_structure) H(g, gst_structure_to_string) H(g, gst_structure_get_int) H(g, gst_pad_get_current_caps) H(g, gst_caps_get_structure) H(g, gst_object_unref)
      H(g, gst_object_ref_sink) H(g, gst_filename_to_uri)
      H(RTLD_DEFAULT, g_object_set) H(RTLD_DEFAULT, g_object_get) H(RTLD_DEFAULT, g_signal_emit_by_name) H(RTLD_DEFAULT, g_signal_connect_data) H(RTLD_DEFAULT, g_object_ref) H(RTLD_DEFAULT, g_object_unref)
      H(RTLD_DEFAULT, g_error_free) H(RTLD_DEFAULT, g_free) H(RTLD_DEFAULT, gtk_container_add) H(RTLD_DEFAULT, gtk_container_remove) H(RTLD_DEFAULT, gtk_widget_get_parent) H(RTLD_DEFAULT, gtk_widget_show)
      H(RTLD_DEFAULT, gtk_widget_set_size_request) H(RTLD_DEFAULT, gtk_widget_add_events) H(RTLD_DEFAULT, gtk_widget_set_can_focus)
      H(RTLD_DEFAULT, gtk_window_new) H(RTLD_DEFAULT, gtk_layout_new) H(RTLD_DEFAULT, gtk_bin_get_child) H(RTLD_DEFAULT, g_main_context_iteration) H(RTLD_DEFAULT, g_main_context_acquire)
      #undef H
      *(void **)&nc_g_bus_get_sync = dlsym(RTLD_DEFAULT, "g_bus_get_sync"); *(void **)&nc_g_dbus_connection_call_sync = dlsym(RTLD_DEFAULT, "g_dbus_connection_call_sync");
      *(void **)&nc_g_variant_new = dlsym(RTLD_DEFAULT, "g_variant_new"); *(void **)&nc_g_variant_get = dlsym(RTLD_DEFAULT, "g_variant_get"); *(void **)&nc_g_variant_unref = dlsym(RTLD_DEFAULT, "g_variant_unref");
      if (!nc_gst_init_check(0, 0, 0)) return 0;
      if (!(f = nc_gst_element_factory_find("playbin"))) return -1;
      nc_gst_object_unref(f);
      if (!(f = nc_gst_element_factory_find("gtksink"))) return -1;
      nc_gst_object_unref(f);
      return 1;
    }

    static int nc_film_maus(void *w, void *e, void *d) {                             /* GdkEventButton: type vorn; 4 = gedrückt, 5 = Doppelklick */
      int art = *(int *)e; (void)w; (void)d;
      if (art == 4) nc_film_klicks++; else if (art == 5) nc_film_doppel++;
      return 1;
    }
    static int nc_film_dreh_rad(void *w, void *e, void *d) {                         /* GdkEventScroll: direction nach type, window, send_event, time, x, y, state */
      int r = *(int *)((char *)e + 44); (void)w; (void)d;
      if (r == 0) nc_film_rad++; else if (r == 1) nc_film_rad--;
      return 1;
    }

    void *nc_film_auf(const char *pfad, void *behaelter, int b, int h, int spielen, double staerke) {
      /* gtksink lässt seine GTK-Aufrufe über g_main_context_invoke vom Hauptthread erledigen. PureBasic besitzt die Hauptschleife aber nur, während
         sie läuft; dazwischen dürfte ein GStreamer-Thread sie übernehmen und griffe selbst in GTK ein (Hänger, 26.12.2026). Also behalten wir sie. */
      static int unser;
      nc_film *s; pthread_t t; char *uri = nc_gst_filename_to_uri(pfad, 0);
      if (!unser) unser = nc_g_main_context_acquire(0);
      if (!uri) return 0;
      if (!(s = calloc(1, sizeof *s))) { nc_g_free(uri); return 0; }
      pthread_mutex_init(&s->m, 0); pthread_cond_init(&s->c, 0);
      s->play = nc_gst_element_factory_make("playbin", 0); s->senke = nc_gst_element_factory_make("gtksink", 0);
      if (s->play) nc_gst_object_ref_sink(s->play);
      if (s->senke) { nc_gst_object_ref_sink(s->senke); nc_g_object_get(s->senke, "widget", &s->widget, NULL); }
      if (!s->play || !s->widget) {
        if (s->widget) nc_g_object_unref(s->widget);
        if (s->senke) nc_gst_object_unref(s->senke);
        if (s->play) nc_gst_object_unref(s->play);
        nc_g_free(uri); free(s); return 0;
      }
      s->zustand = 1; s->dauer = -1; s->sprung = -1; s->will = spielen; s->staerke = staerke;
      nc_g_object_set(s->play, "uri", uri, "video-sink", s->senke, "volume", staerke, NULL); nc_g_free(uri);
      s->bus = nc_gst_element_get_bus(s->play);
      nc_gtk_widget_set_can_focus(s->widget, 0);
      nc_gtk_widget_add_events(s->widget, (1 << 8) | (1 << 21));                     /* Maustasten, Mausrad */
      nc_g_signal_connect_data(s->widget, "button-press-event", (void *)nc_film_maus, 0, 0, 0);
      nc_g_signal_connect_data(s->widget, "scroll-event", (void *)nc_film_dreh_rad, 0, 0, 0);
      nc_gtk_widget_set_size_request(s->widget, b, h); nc_gtk_container_add(behaelter, s->widget); nc_gtk_widget_show(s->widget);
      if (pthread_create(&t, 0, nc_film_lauf, s)) {
        s->fertig = 1; s->zustand = 5; snprintf(s->text, sizeof s->text, "Interner Fehler: kein Thread");
        nc_gst_object_unref(s->bus); nc_gst_object_unref(s->play); nc_gst_object_unref(s->senke);
      } else pthread_detach(t);
      return s;
    }
    void nc_film_stand(nc_film *s, int *z, double *d, char *text) {                  /* z: Zustand, Bild, b, h, ohne Ton · d: Zeit, Dauer · text: 400 Bytes */
      pthread_mutex_lock(&s->m);
      z[0] = s->zustand; z[1] = s->hatbild; z[2] = s->b; z[3] = s->h; z[4] = s->ohneton; d[0] = s->zeit; d[1] = s->dauer; memcpy(text, s->text, sizeof s->text);
      pthread_mutex_unlock(&s->m);
    }
    void nc_film_will(nc_film *s, int spielen) { pthread_mutex_lock(&s->m); s->will = spielen; pthread_cond_signal(&s->c); pthread_mutex_unlock(&s->m); }
    void nc_film_laut(nc_film *s, double v) { pthread_mutex_lock(&s->m); s->staerke = v; pthread_cond_signal(&s->c); pthread_mutex_unlock(&s->m); }
    void nc_film_sprung(nc_film *s, double sek, int genau) {
      pthread_mutex_lock(&s->m); s->sprung = sek; s->genau = genau; s->zeit = sek; if (s->zustand == 4) s->zustand = 2; pthread_cond_signal(&s->c); pthread_mutex_unlock(&s->m);
    }
    void nc_film_mass(nc_film *s, int b, int h) { nc_gtk_widget_set_size_request(s->widget, b, h); }
    static void nc_film_los(nc_film *s) { void *e = nc_gtk_widget_get_parent(s->widget); if (e) nc_gtk_container_remove(e, s->widget); }
    void nc_film_um(nc_film *s, void *behaelter, int b, int h) { nc_film_los(s); nc_gtk_widget_set_size_request(s->widget, b, h); nc_gtk_container_add(behaelter, s->widget); nc_gtk_widget_show(s->widget); }
    void nc_film_park(nc_film *s) {                                                  /* ohne Fenster darüber macht gtksink beim Starten ein eigenes auf: in ein nie gezeigtes umhängen */
      static void *park;
      if (!park && (park = nc_gtk_window_new(0))) nc_gtk_container_add(park, nc_gtk_layout_new(0, 0));
      nc_film_los(s); if (park) nc_gtk_container_add(nc_gtk_bin_get_child(park), s->widget);
    }
    void nc_film_weg(nc_film *s) {
      nc_film_park(s);
      s->naechster = nc_reste; nc_reste = s;
      pthread_mutex_lock(&s->m); s->ende = 1; pthread_cond_signal(&s->c); pthread_mutex_unlock(&s->m);
    }
    int nc_film_rest(void) {                                                         /* gibt fertige frei; Rückgabe: wie viele noch laufen */
      nc_film **p = &nc_reste, *s; int n = 0, f;
      while ((s = *p)) {
        pthread_mutex_lock(&s->m); f = s->fertig; pthread_mutex_unlock(&s->m);
        if (!f) { n++; p = &s->naechster; continue; }
        *p = s->naechster;
        nc_film_los(s); nc_g_object_unref(s->widget);
        pthread_mutex_destroy(&s->m); pthread_cond_destroy(&s->c); free(s);
      }
      return n;
    }
    void nc_film_dreh(void) { int i; for (i = 0; i < 20 && nc_g_main_context_iteration(0, 0); i++) ; }      /* GTK weiterlaufen lassen: Der Player braucht es zum Beenden */
    int nc_film_zaehler(int was) { int *z = was == 2 ? &nc_film_rad : was ? &nc_film_doppel : &nc_film_klicks, n = *z; *z = 0; return n; }
  EndHeaderSection
  ImportC ""
    NcFilmBereit.l() As "nc_film_bereit"
    NcFilmAuf.i(pfad.p-utf8, *behaelter, b.l, h.l, spielen.l, staerke.d) As "nc_film_auf"
    NcFilmStand(*s, *z, *d, *text) As "nc_film_stand"
    NcFilmWill(*s, spielen.l) As "nc_film_will"
    NcFilmLaut(*s, v.d) As "nc_film_laut"
    NcFilmSprung(*s, sek.d, genau.l) As "nc_film_sprung"
    NcFilmMass(*s, b.l, h.l) As "nc_film_mass"
    NcFilmUm(*s, *behaelter, b.l, h.l) As "nc_film_um"
    NcFilmPark(*s) As "nc_film_park"
    NcFilmWeg(*s) As "nc_film_weg"
    NcFilmRest.l() As "nc_film_rest"
    NcFilmDreh() As "nc_film_dreh"
    NcFilmZaehler.l(was.l) As "nc_film_zaehler"
  EndImport

  Global *FpFilm

  Procedure.i FpBereit()                                       ; das erste Mal liest GStreamer seine Bausteine ein, das kann dauern: gehört in den Lade-Thread
    LockMutex(FpMutex)
    If FpGeladen = 0
      FpGeladen = NcFilmBereit()
      If FpGeladen < 1 : FpGeladen = -1 : FpGrund = "Diesem System fehlt der Player dafür." : EndIf
    EndIf
    UnlockMutex(FpMutex)
    ProcedureReturn Bool(FpGeladen > 0)
  EndProcedure

  Procedure FpPlatz(b.i, h.i) : If *FpFilm : NcFilmMass(*FpFilm, MaxI(1, b), MaxI(1, h)) : EndIf : EndProcedure
  Procedure FpUmhaengen(flaeche.i) : If *FpFilm And IsGadget(flaeche) : NcFilmUm(*FpFilm, GadgetID(flaeche), MaxI(1, GadgetWidth(flaeche)), MaxI(1, GadgetHeight(flaeche))) : EndIf : EndProcedure
  Procedure FpParken() : If *FpFilm : NcFilmPark(*FpFilm) : EndIf : EndProcedure
  Procedure FpLaut(laut.i) : If *FpFilm : NcFilmLaut(*FpFilm, FpStaerke(laut)) : EndIf : EndProcedure
  Procedure FpWeg()
    If *FpFilm : NcFilmWeg(*FpFilm) : EndIf
    *FpFilm = 0 : FpKlicks = 0 : FpDoppel = 0 : FpRad = 0
    ClearStructure(@FpJetzt, FpStand) : InitializeStructure(@FpJetzt, FpStand) : FpJetzt\Dauer = -1
  EndProcedure
  Procedure.i FpRest() : ProcedureReturn Bool(NcFilmRest() > 0) : EndProcedure
  Procedure FpEnde()                                           ; Programmende: kurz warten, ein totes Laufwerk hält uns nicht auf
    Protected bis.q = ElapsedMilliseconds() + 700
    FpWeg()
    While FpRest() And ElapsedMilliseconds() < bis : NcFilmDreh() : Delay(5) : Wend
  EndProcedure

  Procedure.i FpAuf(flaeche.i, pfad.s, spielen.i, laut.i)
    FpWeg()
    If FpGeladen < 1 Or Not IsGadget(flaeche) : ProcedureReturn #False : EndIf
    *FpFilm = NcFilmAuf(pfad, GadgetID(flaeche), MaxI(1, GadgetWidth(flaeche)), MaxI(1, GadgetHeight(flaeche)), spielen, FpStaerke(laut))
    If *FpFilm : FpJetzt\Zustand = #Fp_Laedt : EndIf
    ProcedureReturn Bool(*FpFilm <> 0)
  EndProcedure

  Procedure FpTakt()
    Protected Dim z.l(4), Dim d.d(1), Dim t.a(399)
    If *FpFilm = 0 : ProcedureReturn : EndIf
    NcFilmStand(*FpFilm, @z(), @d(), @t())
    FpJetzt\Zustand = z(0) : FpJetzt\HatBild = z(1) : FpJetzt\B = z(2) : FpJetzt\H = z(3) : FpJetzt\OhneTon = z(4)
    FpJetzt\Zeit = d(0) : FpJetzt\Dauer = d(1) : FpJetzt\Fehler = PeekS(@t(), -1, #PB_UTF8)
    FpKlicks + NcFilmZaehler(0) : FpDoppel + NcFilmZaehler(1) : FpRad + NcFilmZaehler(2)
  EndProcedure

  Procedure FpSpringen(sek.d, genau.i)
    If *FpFilm = 0 Or FpJetzt\Zustand < #Fp_Steht Or FpJetzt\Zustand = #Fp_Fehler : ProcedureReturn : EndIf
    FpJetzt\Zeit = MaxD(0, sek) : NcFilmSprung(*FpFilm, FpJetzt\Zeit, genau)
  EndProcedure
  Procedure FpSpielen() : If *FpFilm : NcFilmWill(*FpFilm, #True) : EndIf : EndProcedure
  Procedure FpPause() : If *FpFilm : NcFilmWill(*FpFilm, #False) : EndIf : EndProcedure

CompilerEndIf
