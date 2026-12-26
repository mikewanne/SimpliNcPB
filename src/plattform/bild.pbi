; bild.pbi – ein Bild verkleinert und richtig gedreht laden (Claude, 22.12.2026; PLAN.md „Vorschau“)
; macOS: ImageIO über eine C-Brücke (auch HEIC, WebP, AVIF; verkleinert schon beim Dekodieren). Sonst: PureBasic-Decoder;
; Riesenbilder werden vorher am Dateikopf erkannt. Nur lesend, darf in einem Thread laufen.
; Braucht kern/vorschau.pbi (VorBildMasse, VorExifDrehung) und pdf.pbi (PdfBildAusSpeicher).
;
;   BildLaden(pfad, maxB, maxH, hell, dunkel, @origB, @origH, @fehler)
;       Bild in höchstens maxB × maxH (nie vergrößert) oder 0. origB/origH = Maße nach der Drehung.
;       hell/dunkel = Farben des Karomusters hinter durchsichtigen Bildern.
;   BildSvg(…)                   dasselbe für SVG, eingepasst in maxB × maxH (auch vergrößert); lädt nichts nach. Linux: bildwandel.pbi
;   BildViertel(bild, viertel)   um viertel × 90° nach rechts drehen; neues Bild, das alte wird freigegeben
;   GifLaden(pfad)               bewegtes GIF mit allen Einzelbildern (SetImageFrame) oder 0: nur ein Bild, zu groß, kein GIF
EnableExplicit

#BILD_MAX_PIXEL = 120000000          ; ImageIO
#BILD_MAX_PIXEL_PB = 50000000        ; PB dekodiert immer ganz: 4 Bytes je Pixel
#BILD_MAX_DATEI_PB = 60000000        ; Formate ohne bekannte Maße (TIFF, TGA, JPEG 2000)

UseGIFImageDecoder()                 ; auch auf dem Mac: ImageIO liefert nur ein Standbild
#GIF_MAX_DATEI = 104857600
CompilerIf #PB_Compiler_OS <> #PB_OS_MacOS Or Defined(BILD_PB_TESTEN, #PB_Constant)
  UseJPEGImageDecoder() : UseJPEG2000ImageDecoder() : UsePNGImageDecoder()
  UseTIFFImageDecoder() : UseTGAImageDecoder()
  Global BildMutex = CreateMutex()   ; immer nur ein volles Bild im Speicher
CompilerEndIf

; Karomuster nach *p (BGRX, b × h). Karo = 8 Punkte bei Retina. Farben als RGB().
Procedure BildKaro(*p, b.i, h.i, hell.i, dunkel.i)
  Protected x, y, *z.Long = *p, f1, f2
  f1 = (Red(hell) << 16) | (Green(hell) << 8) | Blue(hell) : f2 = (Red(dunkel) << 16) | (Green(dunkel) << 8) | Blue(dunkel)
  For y = 0 To h - 1
    For x = 0 To b - 1
      If ((x >> 4) + (y >> 4)) & 1 : *z\l = f2 : Else : *z\l = f1 : EndIf
      *z + 4
    Next
  Next
EndProcedure

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  HeaderSection
    typedef struct { double x, y, w, h; } sb_rahmen;
    #define SB_STR(s) ((const void*)__builtin___CFStringMakeConstantString(s))
    extern void *sb_url(void *a, const unsigned char *p, long n, unsigned char dir) __asm__("_CFURLCreateFromFileSystemRepresentation");
    extern void sb_weg(const void *o) __asm__("_CFRelease");
    extern void *sb_dict(void *a, const void **k, const void **v, long n, const void *kc, const void *vc) __asm__("_CFDictionaryCreate");
    extern const void *sb_wert(const void *d, const void *k) __asm__("_CFDictionaryGetValue");
    extern void *sb_zahl(void *a, long art, const void *p) __asm__("_CFNumberCreate");
    extern unsigned char sb_zahlwert(const void *z, long art, void *p) __asm__("_CFNumberGetValue");
    extern const void *sb_wahr __asm__("_kCFBooleanTrue");
    extern const char sb_kc[] __asm__("_kCFTypeDictionaryKeyCallBacks");
    extern const char sb_vc[] __asm__("_kCFTypeDictionaryValueCallBacks");
    extern void *sb_quelle(void *url, void *opt) __asm__("_CGImageSourceCreateWithURL");
    extern void *sb_eigen(void *q, unsigned long i, void *opt) __asm__("_CGImageSourceCopyPropertiesAtIndex");
    extern void *sb_klein(void *q, unsigned long i, void *opt) __asm__("_CGImageSourceCreateThumbnailAtIndex");
    extern unsigned long sb_b(void *i) __asm__("_CGImageGetWidth");
    extern unsigned long sb_h(void *i) __asm__("_CGImageGetHeight");
    extern void *sb_rgb(void) __asm__("_CGColorSpaceCreateDeviceRGB");
    extern void *sb_bild(void *p, unsigned long w, unsigned long h, unsigned long bits, unsigned long zeile, void *farbe, unsigned int info) __asm__("_CGBitmapContextCreate");
    extern void sb_malen(void *c, sb_rahmen r, void *i) __asm__("_CGContextDrawImage");

    static long sb_eigenschaft(void *d, const void *k) {
      const void *z = sb_wert(d, k); long long n = 0;
      if (z) sb_zahlwert(z, 4, &n);                         /* kCFNumberSInt64Type */
      return (long)n;
    }
    /* Quelle öffnen, Maße nach der Drehung melden */
    void *sp_bild_auf(const char *pfad, long laenge, long *b, long *h) {
      void *u = sb_url(0, (const unsigned char *)pfad, laenge, 0), *q, *d; long o;
      *b = 0; *h = 0;
      if (!u) return 0;
      q = sb_quelle(u, 0); sb_weg(u);
      if (!q) return 0;
      d = sb_eigen(q, 0, 0);
      if (d) {
        *b = sb_eigenschaft(d, SB_STR("PixelWidth")); *h = sb_eigenschaft(d, SB_STR("PixelHeight"));
        o = sb_eigenschaft(d, SB_STR("Orientation"));
        if (o >= 5 && o <= 8) { long t = *b; *b = *h; *h = t; }
        sb_weg(d);
      }
      return q;
    }
    void sp_bild_zu(void *o) { if (o) sb_weg(o); }
    /* verkleinert und gedreht dekodieren; längste Seite höchstens max */
    void *sp_bild_klein(void *q, long max, long *b, long *h) {
      const void *k[4], *v[4]; void *z, *opt, *i; long long m = max;
      z = sb_zahl(0, 4, &m);
      k[0] = SB_STR("kCGImageSourceCreateThumbnailFromImageAlways"); v[0] = sb_wahr;
      k[1] = SB_STR("kCGImageSourceCreateThumbnailWithTransform");   v[1] = sb_wahr;
      k[2] = SB_STR("kCGImageSourceShouldCacheImmediately");         v[2] = sb_wahr;
      k[3] = SB_STR("kCGImageSourceThumbnailMaxPixelSize");          v[3] = z;
      opt = sb_dict(0, k, v, 4, sb_kc, sb_vc);
      i = sb_klein(q, 0, opt);
      sb_weg(opt); sb_weg(z);
      if (i) { *b = (long)sb_b(i); *h = (long)sb_h(i); }
      return i;
    }
    int sp_bild_malen(void *i, long b, long h, void *p) {
      sb_rahmen r = {0, 0, 0, 0}; void *f = sb_rgb(), *c;
      c = sb_bild(p, b, h, 8, b * 4, f, 6 | (2 << 12));     /* NoneSkipFirst | ByteOrder32Little */
      sb_weg(f);
      if (!c) return 0;
      r.w = b; r.h = h;
      sb_malen(c, r, i);
      sb_weg(c);
      return 1;
    }
    /* mit Durchsicht (vormultipliziert, BGRA) – für Dateisymbole */
    int sp_bild_malen_klar(void *i, long b, long h, void *p) {
      sb_rahmen r = {0, 0, 0, 0}; void *f = sb_rgb(), *c;
      c = sb_bild(p, b, h, 8, b * 4, f, 2 | (2 << 12));     /* PremultipliedFirst | ByteOrder32Little */
      sb_weg(f);
      if (!c) return 0;
      r.w = b; r.h = h;
      sb_malen(c, r, i);
      sb_weg(c);
      return 1;
    }
  EndHeaderSection

  ImportC "-framework ImageIO"
    SpBildMalenKlar.l(*i, b.i, h.i, *p) As "_sp_bild_malen_klar"
    SpBildAuf.i(*pfad, laenge.i, *b, *h) As "_sp_bild_auf"
    SpBildZu(*o) As "_sp_bild_zu"
    SpBildKlein.i(*q, max.i, *b, *h) As "_sp_bild_klein"
    SpBildMalen.l(*i, b.i, h.i, *p) As "_sp_bild_malen"
  EndImport

  Procedure.i BildLadenMac(pfad.s, maxB.i, maxH.i, hell.i, dunkel.i, *origB.Integer, *origH.Integer, *fehler.String)
    Protected *utf = UTF8(pfad), *q, *i, b.i, h.i, f.d, *p, bild
    *q = SpBildAuf(*utf, MemorySize(*utf) - 1, *origB, *origH)
    FreeMemory(*utf)
    If *q = 0 Or *origB\i < 1 Or *origH\i < 1
      If *q : SpBildZu(*q) : EndIf
      *fehler\s = "Das Bild ist nicht lesbar." : ProcedureReturn 0
    EndIf
    If *origB\i * *origH\i > #BILD_MAX_PIXEL
      SpBildZu(*q) : *fehler\s = "Das Bild ist für die Vorschau zu groß (" + Str(*origB\i) + " × " + Str(*origH\i) + ")." : ProcedureReturn 0
    EndIf
    f = maxB / *origB\i
    If maxH / *origH\i < f : f = maxH / *origH\i : EndIf
    If f > 1 : f = 1 : EndIf
    *i = SpBildKlein(*q, MaxI(1, Int(Round(MaxI(*origB\i, *origH\i) * f, #PB_Round_Nearest))), @b, @h)
    SpBildZu(*q)
    If *i
      *p = AllocateMemory(b * h * 4, #PB_Memory_NoClear)
      If *p
        BildKaro(*p, b, h, hell, dunkel)
        If SpBildMalen(*i, b, h, *p) : bild = PdfBildAusSpeicher(*p, b, h) : EndIf
        FreeMemory(*p)
      EndIf
      SpBildZu(*i)
    EndIf
    If bild = 0 : *fehler\s = "Das Bild ließ sich nicht darstellen." : EndIf
    ProcedureReturn bild
  EndProcedure
CompilerEndIf

#SVG_MAX_DATEI = 33554432
CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  Procedure.i BildSvg(pfad.s, maxB.i, maxH.i, hell.i, dunkel.i, *origB.Integer, *origH.Integer)      ; NSImage malt SVG seit macOS 11 selbst
    Protected topf, bild, mass.NSSize, ziel.NSRect, f.d, b, h, *p, farbe, leinwand, malen, neu
    If FileSize(pfad) > #SVG_MAX_DATEI Or SvgZuViel(pfad) : ProcedureReturn 0 : EndIf
    topf = CocoaMessage(0, 0, "NSAutoreleasePool new") : bild = CocoaMessage(0, CocoaMessage(0, 0, "NSImage alloc"), "initWithContentsOfFile:$", @pfad)
    If bild : CocoaMessage(@mass, bild, "size") : EndIf
    If mass\width >= 1 And mass\height >= 1 And mass\width < 1000000 And mass\height < 1000000
      *origB\i = Round(mass\width, #PB_Round_Nearest) : *origH\i = Round(mass\height, #PB_Round_Nearest)
      f = MinD(maxB / mass\width, maxH / mass\height) : b = MaxI(1, Int(mass\width * f + 0.5)) : h = MaxI(1, Int(mass\height * f + 0.5))
      *p = AllocateMemory(b * h * 4, #PB_Memory_NoClear)
      If *p
        BildKaro(*p, b, h, hell, dunkel)
        ! v_farbe = (integer)sb_rgb(); v_leinwand = (integer)sb_bild((void*)p_p, v_b, v_h, 8, v_b * 4, (void*)v_farbe, 6 | (2 << 12)); sb_weg((void*)v_farbe);
        If leinwand
          malen = CocoaMessage(0, 0, "NSGraphicsContext graphicsContextWithCGContext:", leinwand, "flipped:", #NO)
          CocoaMessage(0, 0, "NSGraphicsContext saveGraphicsState") : CocoaMessage(0, 0, "NSGraphicsContext setCurrentContext:", malen)
          ziel\size\width = b : ziel\size\height = h : CocoaMessage(0, bild, "drawInRect:@", @ziel)
          CocoaMessage(0, 0, "NSGraphicsContext restoreGraphicsState")
          ! sb_weg((void*)v_leinwand);
          neu = PdfBildAusSpeicher(*p, b, h)
        EndIf
        FreeMemory(*p)
      EndIf
    EndIf
    If bild : CocoaMessage(0, bild, "release") : EndIf
    CocoaMessage(0, topf, "drain") : ProcedureReturn neu
  EndProcedure
CompilerEndIf

CompilerIf #PB_Compiler_OS <> #PB_OS_MacOS Or Defined(BILD_PB_TESTEN, #PB_Constant)
  ; Bild nach EXIF-Orientierung 2–8 drehen/spiegeln. Rückgabe: neues Bild (das alte wird freigegeben).
  Procedure.i BildDrehen(bild.i, o.i)
    Protected b = ImageWidth(bild), h = ImageHeight(bild), nb = b, nh = h, neu, x, y, qx, qy, Dim px.l(0)
    If o < 2 Or o > 8 : ProcedureReturn bild : EndIf
    If o >= 5 : nb = h : nh = b : EndIf
    ReDim px(b * h)
    If StartDrawing(ImageOutput(bild))
      For y = 0 To h - 1 : For x = 0 To b - 1 : px(y * b + x) = Point(x, y) : Next : Next
      StopDrawing()
    EndIf
    neu = CreateImage(#PB_Any, nb, nh, 24)
    If neu = 0 : ProcedureReturn bild : EndIf
    If StartDrawing(ImageOutput(neu))
      For y = 0 To nh - 1
        For x = 0 To nb - 1
          Select o
            Case 2 : qx = b - 1 - x : qy = y
            Case 3 : qx = b - 1 - x : qy = h - 1 - y
            Case 4 : qx = x : qy = h - 1 - y
            Case 5 : qx = y : qy = x
            Case 6 : qx = y : qy = h - 1 - x
            Case 7 : qx = b - 1 - y : qy = h - 1 - x
            Default : qx = b - 1 - y : qy = x
          EndSelect
          Plot(x, y, px(qy * b + qx) & $FFFFFF)
        Next
      Next
      StopDrawing()
    EndIf
    FreeImage(bild)
    ProcedureReturn neu
  EndProcedure

  Procedure.i BildLadenPB(pfad.s, maxB.i, maxH.i, hell.i, dunkel.i, *origB.Integer, *origH.Integer, *fehler.String)
    Protected bild, ziel, b.i, h.i, f.d, o.i, x, y, k
    If VorBildMasse(pfad, @b, @h)
      If b * h > #BILD_MAX_PIXEL_PB
        *fehler\s = "Das Bild ist für die Vorschau zu groß (" + Str(b) + " × " + Str(h) + ")." : ProcedureReturn 0
      EndIf
    ElseIf FileSize(pfad) > #BILD_MAX_DATEI_PB
      *fehler\s = "Das Bild ist für die Vorschau zu groß." : ProcedureReturn 0
    EndIf
    LockMutex(BildMutex)
    bild = LoadImage(#PB_Any, pfad)
    If bild
      o = VorExifDrehung(pfad)
      b = ImageWidth(bild) : h = ImageHeight(bild)
      *origB\i = IIfI(Bool(o >= 5), h, b) : *origH\i = IIfI(Bool(o >= 5), b, h)
      f = maxB / *origB\i
      If maxH / *origH\i < f : f = maxH / *origH\i : EndIf
      If f < 1 : ResizeImage(bild, MaxI(1, Int(b * f)), MaxI(1, Int(h * f)), #PB_Image_Smooth) : EndIf
      If ImageDepth(bild, #PB_Image_OriginalDepth) = 32
        b = ImageWidth(bild) : h = ImageHeight(bild)
        ziel = CreateImage(#PB_Any, b, h, 24)
        If ziel And StartDrawing(ImageOutput(ziel))
          Box(0, 0, b, h, hell)
          For y = 0 To h / 16
            For x = 0 To b / 16
              If (x + y) & 1 : Box(x * 16, y * 16, 16, 16, dunkel) : EndIf
            Next
          Next
          DrawAlphaImage(ImageID(bild), 0, 0)
          StopDrawing()
          FreeImage(bild) : bild = ziel
        EndIf
      EndIf
      bild = BildDrehen(bild, o)
    EndIf
    UnlockMutex(BildMutex)
    If bild = 0 : *fehler\s = "Dieses Bildformat lässt sich hier nicht anzeigen." : EndIf
    ProcedureReturn bild
  EndProcedure
CompilerEndIf

Procedure.i BildLaden(pfad.s, maxB.i, maxH.i, hell.i, dunkel.i, *origB.Integer, *origH.Integer, *fehler.String)
  *origB\i = 0 : *origH\i = 0 : *fehler\s = ""
  maxB = ClampI(maxB, 16, 8000) : maxH = ClampI(maxH, 16, 8000)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    ProcedureReturn BildLadenMac(pfad, maxB, maxH, hell, dunkel, *origB, *origH, *fehler)
  CompilerElse
    ProcedureReturn BildLadenPB(pfad, maxB, maxH, hell, dunkel, *origB, *origH, *fehler)
  CompilerEndIf
EndProcedure

Procedure.i BildViertel(bild.i, viertel.i)
  Protected b, h, nb, nh, neu, x, y, tiefe, px, *t, *von, zeile, *q, *z.Long, *za.Ascii, *qa.Ascii, *ql.Long, art, schritt, ok
  viertel & 3
  If viertel = 0 Or Not IsImage(bild) : ProcedureReturn bild : EndIf
  b = ImageWidth(bild) : h = ImageHeight(bild) : nb = b : nh = h : If viertel & 1 : nb = h : nh = b : EndIf
  tiefe = ImageDepth(bild, #PB_Image_OriginalDepth) : neu = CreateImage(#PB_Any, nb, nh, tiefe) : If neu = 0 : ProcedureReturn bild : EndIf
  If StartDrawing(ImageOutput(bild))                                  ; dicht gepackt und immer von oben nach unten in den Zwischenspeicher
    art = DrawingBufferPixelFormat() : px = IIfI(Bool(art & (#PB_PixelFormat_32Bits_RGB | #PB_PixelFormat_32Bits_BGR)), 4, 3)
    zeile = DrawingBufferPitch() : *t = AllocateMemory(b * h * px, #PB_Memory_NoClear)
    If *t : For y = 0 To h - 1 : CopyMemory(DrawingBuffer() + zeile * IIfI(Bool(art & #PB_PixelFormat_ReversedY), h - 1 - y, y), *t + y * b * px, b * px) : Next : EndIf
    StopDrawing()
  EndIf
  If *t And StartDrawing(ImageOutput(neu))
    If (DrawingBufferPixelFormat() ! art) & ~(#PB_PixelFormat_ReversedY | #PB_PixelFormat_NoAlpha) = 0      ; gleiche Anordnung der Farben
      art = DrawingBufferPixelFormat() : zeile = DrawingBufferPitch() : ok = #True
      For y = 0 To nh - 1
        *z = DrawingBuffer() + zeile * IIfI(Bool(art & #PB_PixelFormat_ReversedY), nh - 1 - y, y)
        Select viertel
          Case 1 : *q = *t + ((h - 1) * b + y) * px : schritt = -b * px
          Case 2 : *q = *t + ((h - 1 - y) * b + b - 1) * px : schritt = -px
          Default : *q = *t + (b - 1 - y) * px : schritt = b * px
        EndSelect
        If px = 4
          For x = 1 To nb : *ql = *q : *z\l = *ql\l : *z + 4 : *q + schritt : Next
        Else
          *za = *z
          For x = 1 To nb
            *qa = *q : *za\a = *qa\a : *qa + 1 : *za + 1 : *za\a = *qa\a : *qa + 1 : *za + 1 : *za\a = *qa\a : *za + 1 : *q + schritt
          Next
        EndIf
      Next
    EndIf
    StopDrawing()
  EndIf
  If *t : FreeMemory(*t) : EndIf
  If ok : FreeImage(bild) : ProcedureReturn neu : EndIf
  FreeImage(neu) : ProcedureReturn bild
EndProcedure

Procedure.i GifLaden(pfad.s)
  Protected f, *p, laenge.q = FileSize(pfad), b, h, n, bild
  If LCase(GetExtensionPart(pfad)) <> "gif" Or laenge < 13 Or laenge > #GIF_MAX_DATEI : ProcedureReturn 0 : EndIf
  f = ReadFile(#PB_Any, pfad, #PB_File_SharedRead | #PB_File_SharedWrite) : If f = 0 : ProcedureReturn 0 : EndIf
  *p = AllocateMemory(laenge, #PB_Memory_NoClear)
  If *p And ReadData(f, *p, laenge) = laenge : n = GifBilder(*p, laenge, @b, @h) : EndIf
  CloseFile(f)
  If GifPasst(b, h, n) : bild = CatchImage(#PB_Any, *p, laenge) : EndIf      ; aus genau den Bytes, die gezählt wurden
  If *p : FreeMemory(*p) : EndIf
  If bild : If ImageFrameCount(bild) < 2 : FreeImage(bild) : bild = 0 : EndIf : EndIf
  ProcedureReturn bild
EndProcedure
