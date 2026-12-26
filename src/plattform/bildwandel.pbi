; bildwandel.pbi – ein Bild als JPG oder PNG neu schreiben: gedreht, verkleinert, mit Aufnahmedaten und Farbprofil (Claude, 22.12.2026)
; macOS: ImageIO (liest auch HEIC, WebP, AVIF) · Linux: gdk-pixbuf (HEIC und WebP, wenn das System die Leser hat).
; Läuft im Auftrags-Thread. Durchsichtige Stellen werden bei JPG weiß. Bei bewegten Bildern zählt das erste. Braucht bild.pbi und umwandeln.pbi.
EnableExplicit

Procedure.d BwGuete(stufe.i) : ProcedureReturn ValD(StringField("0.92|0.82|0.68", ClampI(stufe, 0, 2) + 1, "|")) : EndProcedure

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  HeaderSection
    extern void *sb_dictm(void *a, long n, const void *d) __asm__("_CFDictionaryCreateMutableCopy");
    extern void sb_setz(void *d, const void *k, const void *v) __asm__("_CFDictionarySetValue");
    extern void sb_ohne(void *d, const void *k) __asm__("_CFDictionaryRemoveValue");
    extern void *sb_dictneu(void *a, long n, const void *kc, const void *vc) __asm__("_CFDictionaryCreateMutable");
    extern void *sb_datenneu(void *a, long n) __asm__("_CFDataCreateMutable");
    extern long sb_datenlang(const void *d) __asm__("_CFDataGetLength");
    extern const void *sb_datenptr(const void *d) __asm__("_CFDataGetBytePtr");
    extern void *sb_zielneu(void *d, const void *typ, unsigned long n, void *o) __asm__("_CGImageDestinationCreateWithData");
    extern void sb_zieldazu(void *z, void *bild, void *e) __asm__("_CGImageDestinationAddImage");
    extern unsigned char sb_zielfertig(void *z) __asm__("_CGImageDestinationFinalize");
    extern void *sb_weiss(double r, double g, double b, double a) __asm__("_CGColorCreateGenericRGB");
    /* CFData mit der fertigen Datei oder 0. max = längste Seite */
    void *sp_bw(void *q, long max, int png, double guete) {
      long b = 0, h = 0; long long eins = 1; void *bild, *alt, *e, *z1, *zg, *w, *d, *ziel, *t; const void *tiff, *exif; int ok = 0;
      bild = sp_bild_klein(q, max, &b, &h);
      if (!bild) return 0;
      alt = sb_eigen(q, 0, 0);
      e = alt ? sb_dictm(0, 0, alt) : sb_dictneu(0, 0, sb_kc, sb_vc);
      z1 = sb_zahl(0, 4, &eins); zg = sb_zahl(0, 13, &guete); w = sb_weiss(1, 1, 1, 1);
      sb_setz(e, SB_STR("Orientation"), z1);                       /* die Drehung steckt jetzt im Bild */
      sb_ohne(e, SB_STR("PixelWidth")); sb_ohne(e, SB_STR("PixelHeight"));
      tiff = sb_wert(e, SB_STR("{TIFF}"));
      if (tiff) { t = sb_dictm(0, 0, tiff); sb_setz(t, SB_STR("Orientation"), z1); sb_setz(e, SB_STR("{TIFF}"), t); sb_weg(t); }
      exif = sb_wert(e, SB_STR("{Exif}"));
      if (exif) { t = sb_dictm(0, 0, exif); sb_ohne(t, SB_STR("PixelXDimension")); sb_ohne(t, SB_STR("PixelYDimension")); sb_setz(e, SB_STR("{Exif}"), t); sb_weg(t); }
      if (!png) { sb_setz(e, SB_STR("kCGImageDestinationLossyCompressionQuality"), zg); sb_setz(e, SB_STR("kCGImageDestinationBackgroundColor"), w); }
      d = sb_datenneu(0, 0);
      ziel = sb_zielneu(d, png ? SB_STR("public.png") : SB_STR("public.jpeg"), 1, 0);
      if (ziel) { sb_zieldazu(ziel, bild, e); ok = sb_zielfertig(ziel); sb_weg(ziel); }
      sb_weg(w); sb_weg(zg); sb_weg(z1); sb_weg(e); if (alt) sb_weg(alt); sb_weg(bild);
      if (!ok || sb_datenlang(d) < 1) { sb_weg(d); return 0; }
      return d;
    }
    long sp_bw_lang(void *d) { return sb_datenlang(d); }
    const void *sp_bw_ptr(void *d) { return sb_datenptr(d); }
  EndHeaderSection
  ImportC ""
    SpBw.i(*q, max.i, png.l, guete.d) As "_sp_bw"
    SpBwLang.i(*d) As "_sp_bw_lang"
    SpBwPtr.i(*d) As "_sp_bw_ptr"
  EndImport

  Procedure.i BildMasse(pfad.s, *b.Integer, *h.Integer)      ; nach der Drehung; liest nur den Dateikopf
    Protected *utf = UTF8(pfad), *q = SpBildAuf(*utf, MemorySize(*utf) - 1, *b, *h)
    FreeMemory(*utf) : If *q : SpBildZu(*q) : EndIf
    ProcedureReturn Bool(*q <> 0 And *b\i > 0 And *h\i > 0)
  EndProcedure

  Procedure.i BildWandeln(quelle.s, format.s, kante.i, guete.i, *laenge.Integer, *fehler.String)
    Protected *utf = UTF8(quelle), *q, b.i, h.i, *d, *p, pool = CocoaMessage(0, 0, "NSAutoreleasePool new")
    *fehler\s = "Das Bild ist nicht lesbar."
    *q = SpBildAuf(*utf, MemorySize(*utf) - 1, @b, @h) : FreeMemory(*utf)
    If *q
      If b < 1 Or h < 1
      ElseIf b * h > #BILD_MAX_PIXEL : *fehler\s = "Das Bild ist zu groß (" + Str(b) + "×" + Str(h) + ")."
      Else
        If kante <= 0 Or kante > MaxI(b, h) : kante = MaxI(b, h) : EndIf
        *d = SpBw(*q, kante, Bool(format = "png"), BwGuete(guete))
        If *d
          *laenge\i = SpBwLang(*d) : *p = AllocateMemory(*laenge\i, #PB_Memory_NoClear)
          If *p : CopyMemory(SpBwPtr(*d), *p, *laenge\i) : *fehler\s = "" : EndIf
          SpBildZu(*d)
        Else
          *fehler\s = "Das Bild ließ sich nicht umwandeln."
        EndIf
      EndIf
      SpBildZu(*q)
    EndIf
    CocoaMessage(0, pool, "drain")
    ProcedureReturn *p
  EndProcedure
CompilerElse
  ImportC "-lgdk_pixbuf-2.0"
    BwInfo.i(pfad.p-utf8, *b, *h) As "gdk_pixbuf_get_file_info"
    BwLaden.i(pfad.p-utf8, *fehler) As "gdk_pixbuf_new_from_file"
    BwLadenGross.i(pfad.p-utf8, b.l, h.l, seiten.l, *fehler) As "gdk_pixbuf_new_from_file_at_scale"
    BwDrehen.i(*bild) As "gdk_pixbuf_apply_embedded_orientation"
    BwOption.i(*bild, name.p-ascii) As "gdk_pixbuf_get_option"
    BwB.l(*bild) As "gdk_pixbuf_get_width"
    BwH.l(*bild) As "gdk_pixbuf_get_height"
    BwKlar.l(*bild) As "gdk_pixbuf_get_has_alpha"
    BwZeile.l(*bild) As "gdk_pixbuf_get_rowstride"
    BwKanaele.l(*bild) As "gdk_pixbuf_get_n_channels"
    BwPunkte.i(*bild) As "gdk_pixbuf_get_pixels"
    BwSkaliert.i(*bild, b.l, h.l, art.l) As "gdk_pixbuf_scale_simple"
    BwAufFarbe.i(*bild, b.l, h.l, art.l, deck.l, karo.l, f1.l, f2.l) As "gdk_pixbuf_composite_color_simple"
    BwSichern.l(*bild, *puffer, *laenge, art.p-ascii, *namen, *werte, *fehler) As "gdk_pixbuf_save_to_bufferv"
  EndImport
  ImportC "-lgobject-2.0"
    BwWeg(*o) As "g_object_unref"
  EndImport
  ImportC "-lglib-2.0"
    BwFrei(*p) As "g_free"
  EndImport

  Procedure.i BildMasse(pfad.s, *b.Integer, *h.Integer)
    Protected b.l, h.l
    If BwInfo(pfad, @b, @h) = 0 : ProcedureReturn #False : EndIf
    If VorExifDrehung(pfad) >= 5 : Swap b, h : EndIf
    *b\i = b : *h\i = h
    ProcedureReturn Bool(b > 0 And h > 0)
  EndProcedure

  ; Zum Ansehen: HEIC, WebP, AVIF und was das System sonst kennt. Wie BildLaden(), auf Karomuster gelegt. 0 = kennt es auch nicht
  ; Ein geladenes Bild in b × h auf das Karomuster legen
  Procedure.i BwAlsBild(*b, b.i, h.i, hell.i, dunkel.i)
    Protected *n, x, y, zeile, kan, *q.Ascii, *z.Long, *p, bild, r, g
    *n = BwAufFarbe(*b, b, h, 2, 255, 16, (Red(hell) << 16) | (Green(hell) << 8) | Blue(hell), (Red(dunkel) << 16) | (Green(dunkel) << 8) | Blue(dunkel))
    If *n
      *p = AllocateMemory(b * h * 4, #PB_Memory_NoClear) : zeile = BwZeile(*n) : kan = BwKanaele(*n)
      If *p
        *z = *p
        For y = 0 To h - 1
          *q = BwPunkte(*n) + y * zeile
          For x = 1 To b
            r = *q\a : *q + 1 : g = *q\a : *q + 1 : *z\l = (r << 16) | (g << 8) | *q\a : *q + kan - 2 : *z + 4
          Next
        Next
        bild = PdfBildAusSpeicher(*p, b, h) : FreeMemory(*p)
      EndIf
      BwWeg(*n)
    EndIf
    ProcedureReturn bild
  EndProcedure

  Procedure.i BildLadenSystem(pfad.s, maxB.i, maxH.i, hell.i, dunkel.i, *origB.Integer, *origH.Integer)
    Protected *b, *n, b.l, h.l, f.d, bild
    If BwInfo(pfad, @b, @h) = 0 Or b < 1 Or h < 1 Or b * h > #BILD_MAX_PIXEL_PB : ProcedureReturn 0 : EndIf
    LockMutex(BildMutex)
    *b = BwLaden(pfad, 0)
    If *b
      *n = BwDrehen(*b) : If *n : BwWeg(*b) : *b = *n : EndIf
      b = BwB(*b) : h = BwH(*b) : *origB\i = b : *origH\i = h
      f = MinD(1, MinD(maxB / b, maxH / h)) : b = MaxI(1, Int(b * f)) : h = MaxI(1, Int(h * f))
      bild = BwAlsBild(*b, b, h, hell, dunkel) : BwWeg(*b)
    EndIf
    UnlockMutex(BildMutex)
    ProcedureReturn bild
  EndProcedure

  Procedure.i BildSvg(pfad.s, maxB.i, maxH.i, hell.i, dunkel.i, *origB.Integer, *origH.Integer)      ; siehe bild.pbi; malt librsvg, wenn das System es hat
    Protected *b, b.l, h.l, bild
    If FileSize(pfad) > #SVG_MAX_DATEI Or SvgZuViel(pfad) Or BwInfo(pfad, @b, @h) = 0 Or b < 1 Or h < 1 Or b >= 1000000 Or h >= 1000000 : ProcedureReturn 0 : EndIf
    *b = BwLadenGross(pfad, maxB, maxH, 1, 0)                  ; ohne BildMutex: Ein aufwendiges SVG soll nicht alle anderen Bilder aufhalten
    If *b
      LockMutex(BildMutex) : *origB\i = b : *origH\i = h : bild = BwAlsBild(*b, BwB(*b), BwH(*b), hell, dunkel) : UnlockMutex(BildMutex) : BwWeg(*b)
    EndIf
    ProcedureReturn bild
  EndProcedure

  Procedure.i BildWandeln(quelle.s, format.s, kante.i, guete.i, *laenge.Integer, *fehler.String)
    Protected *b, *n, b.l, h.l, f.d, icc.s, *roh, *aus, lang.i, *exif, exifLang, Dim namen.i(2), Dim werte.i(2), i, k, ok
    *fehler\s = "Das Bild ist nicht lesbar."
    If BwInfo(quelle, @b, @h) = 0 : *fehler\s = "Dieses Bildformat kann das System nicht lesen." : ProcedureReturn 0 : EndIf
    If b * h > #BILD_MAX_PIXEL_PB * 2 : *fehler\s = "Das Bild ist zu groß (" + Str(b) + "×" + Str(h) + ")." : ProcedureReturn 0 : EndIf
    *b = BwLaden(quelle, 0) : If *b = 0 : ProcedureReturn 0 : EndIf
    i = BwOption(*b, "icc-profile") : If i : icc = PeekS(i, -1, #PB_Ascii) : EndIf
    *n = BwDrehen(*b) : If *n : BwWeg(*b) : *b = *n : EndIf
    b = BwB(*b) : h = BwH(*b)
    If kante > 0 And kante < MaxI(b, h) : f = kante / MaxI(b, h) : b = MaxI(1, Int(b * f + 0.5)) : h = MaxI(1, Int(h * f + 0.5)) : EndIf
    If format = "jpg" And BwKlar(*b)
      *n = BwAufFarbe(*b, b, h, IIfI(Bool(f > 0), 2, 0), 255, 16, $FFFFFF, $FFFFFF)
    ElseIf f > 0
      *n = BwSkaliert(*b, b, h, 2)
    Else
      *n = 0
    EndIf
    If *n : BwWeg(*b) : *b = *n : EndIf
    If format = "jpg" : namen(k) = Ascii("quality") : werte(k) = Ascii(Str(Int(BwGuete(guete) * 100))) : k + 1 : EndIf
    If icc <> "" : namen(k) = Ascii("icc-profile") : werte(k) = Ascii(icc) : k + 1 : EndIf
    ok = BwSichern(*b, @*roh, @lang, IIfS(Bool(format = "jpg"), "jpeg", "png"), @namen(), @werte(), 0)
    For i = 0 To k - 1 : FreeMemory(namen(i)) : FreeMemory(werte(i)) : Next
    BwWeg(*b)
    If ok = 0 Or *roh = 0 : *fehler\s = "Das Bild ließ sich nicht umwandeln." : ProcedureReturn 0 : EndIf
    If format = "jpg" : *exif = UwExifHolen(quelle, @exifLang) : EndIf
    *aus = AllocateMemory(lang + exifLang, #PB_Memory_NoClear)
    If *aus
      If *exif                                               ; Aufnahmedaten direkt hinter den Dateianfang
        CopyMemory(*roh, *aus, 2) : CopyMemory(*exif, *aus + 2, exifLang) : CopyMemory(*roh + 2, *aus + 2 + exifLang, lang - 2)
      Else
        CopyMemory(*roh, *aus, lang)
      EndIf
      *laenge\i = lang + exifLang : *fehler\s = ""
    EndIf
    If *exif : FreeMemory(*exif) : EndIf
    BwFrei(*roh)
    ProcedureReturn *aus
  EndProcedure
CompilerEndIf
UwBildWandeln = @BildWandeln()
