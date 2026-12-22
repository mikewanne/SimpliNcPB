; pdf.pbi – eine PDF-Seite als PureBasic-Bild (Claude, 22.12.2026; PLAN.md „Vorschau“)
; macOS: CoreGraphics über eine kleine C-Brücke (nichts zu installieren). Sonst: Poppler (pdfinfo/pdftoppm), Ausgabe über
; stdout, keine Zwischendateien. Nur lesend; darf in einem Thread laufen. Braucht pfade.pbi (PfadArg).
;
;   PdfSeite(pfad, seite, breitePx, hoehePx, @seiten, @fehler)   Bild oder 0; seite ab 1, eingepasst in den Rahmen
EnableExplicit

UsePNGImageDecoder()

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  ; Structs (CGRect) gehen per Wert über die Schnittstelle – das kann ImportC nicht, C schon. Eigene Namen mit __asm__, damit
  ; nichts mit Deklarationen des erzeugten C-Codes zusammenstößt.
  HeaderSection
    typedef struct { double x, y, w, h; } sp_rahmen;
    typedef struct { double a, b, c, d, tx, ty; } sp_matrix;
    extern void *sp_cfurl(void *a, const unsigned char *p, long n, unsigned char dir) __asm__("_CFURLCreateFromFileSystemRepresentation");
    extern void sp_cfweg(void *o) __asm__("_CFRelease");
    extern void *sp_pdfauf(void *url) __asm__("_CGPDFDocumentCreateWithURL");
    extern unsigned long sp_pdfseiten(void *d) __asm__("_CGPDFDocumentGetNumberOfPages");
    extern unsigned char sp_pdfoffen(void *d) __asm__("_CGPDFDocumentIsUnlocked");
    extern void *sp_pdfseite(void *d, unsigned long n) __asm__("_CGPDFDocumentGetPage");
    extern sp_rahmen sp_pdfbox(void *s, int art) __asm__("_CGPDFPageGetBoxRect");
    extern int sp_pdfdreh(void *s) __asm__("_CGPDFPageGetRotationAngle");
    extern sp_matrix sp_pdfmatrix(void *s, int art, sp_rahmen r, int dreh, unsigned char seitenverh) __asm__("_CGPDFPageGetDrawingTransform");
    extern void *sp_rgb(void) __asm__("_CGColorSpaceCreateDeviceRGB");
    extern void *sp_bild(void *p, unsigned long w, unsigned long h, unsigned long bits, unsigned long zeile, void *farbe, unsigned int info) __asm__("_CGBitmapContextCreate");
    extern void sp_weiss(void *c, double r, double g, double b, double a) __asm__("_CGContextSetRGBFillColor");
    extern void sp_fuell(void *c, sp_rahmen r) __asm__("_CGContextFillRect");
    extern void sp_skal(void *c, double x, double y) __asm__("_CGContextScaleCTM");
    extern void sp_dreh(void *c, sp_matrix m) __asm__("_CGContextConcatCTM");
    extern void sp_clip(void *c, sp_rahmen r) __asm__("_CGContextClipToRect");
    extern void sp_malen(void *c, void *s) __asm__("_CGContextDrawPDFPage");

    void *sp_pdf_oeffnen(const char *pfad, long laenge, long *seiten, long *offen) {
      void *u = sp_cfurl(0, (const unsigned char *)pfad, laenge, 0), *d;
      *seiten = 0; *offen = 0;
      if (!u) return 0;
      d = sp_pdfauf(u); sp_cfweg(u);
      if (!d) return 0;
      *offen = sp_pdfoffen(d); *seiten = (long)sp_pdfseiten(d);
      return d;
    }
    void sp_pdf_zu(void *d) { if (d) sp_cfweg(d); }
    /* sichtbare Seitengröße (CropBox, gedreht) in Punkten */
    int sp_pdf_mass(void *d, long n, double *w, double *h) {
      void *s = sp_pdfseite(d, n); sp_rahmen r; int dreh;
      if (!s) return 0;
      r = sp_pdfbox(s, 1); dreh = ((sp_pdfdreh(s) % 360) + 360) % 360;
      if (dreh == 90 || dreh == 270) { *w = r.h; *h = r.w; } else { *w = r.w; *h = r.h; }
      return *w > 0 && *h > 0;
    }
    /* zeichnet nach p (w*h*4 Bytes, BGRX, oberste Zeile zuerst) */
    int sp_pdf_malen(void *d, long n, double sw, double sh, long w, long h, void *p) {
      void *s = sp_pdfseite(d, n), *f, *c; sp_rahmen ganz = {0, 0, 0, 0}, seite = {0, 0, 0, 0};
      if (!s) return 0;
      f = sp_rgb();
      c = sp_bild(p, w, h, 8, w * 4, f, 6 | (2 << 12));     /* NoneSkipFirst | ByteOrder32Little */
      sp_cfweg(f);
      if (!c) return 0;
      ganz.w = w; ganz.h = h; seite.w = sw; seite.h = sh;
      sp_weiss(c, 1, 1, 1, 1); sp_fuell(c, ganz);
      sp_skal(c, w / sw, h / sh);                           /* DrawingTransform vergrößert nie: selbst skalieren */
      sp_dreh(c, sp_pdfmatrix(s, 1, seite, 0, 1));
      sp_clip(c, sp_pdfbox(s, 1));
      sp_malen(c, s);
      sp_cfweg(c);
      return 1;
    }
  EndHeaderSection

  ImportC ""
    SpPdfOeffnen.i(*pfad, laenge.i, *seiten, *offen) As "_sp_pdf_oeffnen"
    SpPdfZu(*d) As "_sp_pdf_zu"
    SpPdfMass.l(*d, n.i, *w, *h) As "_sp_pdf_mass"
    SpPdfMalen.l(*d, n.i, sw.d, sh.d, w.i, h.i, *p) As "_sp_pdf_malen"
  EndImport
CompilerEndIf

; Bild aus BGRX-Speicher (oberste Zeile zuerst). Kopiert je nach Speicherformat des Bildes; 0 bei Fehler.
Procedure.i PdfBildAusSpeicher(*p, b.i, h.i)
  Protected bild = CreateImage(#PB_Any, b, h, 32), *ziel, zeile, format, y, x, *q.Long, *z.Long, oben, bgr
  If bild = 0 : ProcedureReturn 0 : EndIf
  If StartDrawing(ImageOutput(bild))
    *ziel = DrawingBuffer() : zeile = DrawingBufferPitch() : format = DrawingBufferPixelFormat()
    oben = Bool(Not (format & #PB_PixelFormat_ReversedY))
    bgr = Bool(format & #PB_PixelFormat_32Bits_BGR)
    For y = 0 To h - 1
      *q = *p + y * b * 4
      *z = *ziel + zeile * IIfI(oben, y, h - 1 - y)
      For x = 1 To b
        If bgr
          *z\l = *q\l | $FF000000
        Else
          *z\l = ((*q\l & $FF) << 16) | (*q\l & $FF00) | ((*q\l >> 16) & $FF) | $FF000000
        EndIf
        *q + 4 : *z + 4
      Next
    Next
    StopDrawing()
  EndIf
  ProcedureReturn bild
EndProcedure

; Größe in Pixeln, die eine Seite (sw × sh) in den Rahmen eingepasst bekommt
Procedure PdfEinpassen(sw.d, sh.d, breitePx.i, hoehePx.i, *b.Integer, *h.Integer)
  Protected f.d = breitePx / sw
  If hoehePx / sh < f : f = hoehePx / sh : EndIf
  *b\i = MaxI(1, Int(sw * f)) : *h\i = MaxI(1, Int(sh * f))
EndProcedure

; Sammelt die Standardausgabe eines Programms (Binärdaten). Rückgabe: Speicher (FreeMemory) oder 0; *laenge\i = Bytes.
; Bricht nach maxMs oder über maxBytes ab, damit ein hängendes oder bösartiges Dokument nicht alles blockiert.
Procedure.i PdfProgramm(programm.s, argumente.s, *laenge.Integer, maxMs.i = 20000, maxBytes.i = 200000000)
  Protected p, *m, groesse = 1 << 20, n = 0, da, ende.q = ElapsedMilliseconds() + maxMs, *neu, ok = #True
  *laenge\i = 0
  p = RunProgram(programm, argumente, "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide)
  If p = 0 : ProcedureReturn 0 : EndIf
  *m = AllocateMemory(groesse, #PB_Memory_NoClear)
  While *m And (ProgramRunning(p) Or AvailableProgramOutput(p))
    da = AvailableProgramOutput(p)
    If da > 0
      If n + da > maxBytes : ok = #False : Break : EndIf
      If n + da > groesse
        groesse = MaxI(groesse * 2, n + da)
        *neu = ReAllocateMemory(*m, groesse, #PB_Memory_NoClear)
        If *neu = 0 : ok = #False : Break : EndIf
        *m = *neu
      EndIf
      n + ReadProgramData(p, *m + n, da)
    ElseIf ElapsedMilliseconds() > ende
      ok = #False : Break
    Else
      Delay(3)
    EndIf
  Wend
  If ProgramRunning(p) : KillProgram(p) : EndIf
  CloseProgram(p)
  If *m And (Not ok Or n = 0) : FreeMemory(*m) : *m = 0 : EndIf
  If *m : *laenge\i = n : EndIf
  ProcedureReturn *m
EndProcedure

; Sucht ein Poppler-Programm; als App gestartet ist PATH auf dem Mac kurz, darum feste Orte.
Procedure.s PdfPopplerPfad(name.s)
  Protected i, p.s
  For i = 1 To 3
    p = StringField("/usr/bin/|/usr/local/bin/|/opt/homebrew/bin/", i, "|") + name
    If FileSize(p) > 0 : ProcedureReturn p : EndIf
  Next
  ProcedureReturn ""
EndProcedure

; Linux-Weg über Poppler (auf dem Mac mit installiertem Poppler testbar)
Procedure.i PdfSeitePoppler(pfad.s, seite.i, breitePx.i, hoehePx.i, *seiten.Integer, *fehler.String)
  Protected info.s = PdfPopplerPfad("pdfinfo"), malen.s = PdfPopplerPfad("pdftoppm"), *m, n, text.s, i, z.s, sw.d, sh.d, dreh, b, h, bild
  *seiten\i = 0
  If info = "" Or malen = "" : *fehler\s = "Für PDF fehlt Poppler (Paket „poppler-utils“)." : ProcedureReturn 0 : EndIf
  *m = PdfProgramm(info, "-f " + Str(seite) + " -l " + Str(seite) + " " + PfadArg(pfad), @n, 10000, 1000000)
  If *m = 0 : *fehler\s = "Das PDF ist nicht lesbar oder mit einem Passwort geschützt." : ProcedureReturn 0 : EndIf
  text = PeekS(*m, n, #PB_UTF8 | #PB_ByteLength) : FreeMemory(*m)
  For i = 1 To CountString(text, #LF$) + 1
    z = StringField(text, i, #LF$)
    If Left(z, 6) = "Pages:" : *seiten\i = Val(Trim(Mid(z, 7))) : EndIf
    If Left(z, 5) = "Page " And FindString(z, " size:")
      z = Trim(Mid(z, FindString(z, " size:") + 6)) : sw = ValD(StringField(z, 1, " ")) : sh = ValD(StringField(z, 3, " "))
    ElseIf Left(z, 5) = "Page " And FindString(z, " rot:")
      dreh = Val(Trim(Mid(z, FindString(z, " rot:") + 5)))
    EndIf
  Next
  If *seiten\i < 1 Or sw <= 0 Or sh <= 0 : *fehler\s = "Das PDF ist nicht lesbar." : ProcedureReturn 0 : EndIf
  If dreh = 90 Or dreh = 270 : Swap sw, sh : EndIf
  PdfEinpassen(sw, sh, breitePx, hoehePx, @b, @h)
  *m = PdfProgramm(malen, "-f " + Str(seite) + " -l " + Str(seite) + " -cropbox -png -scale-to-x " + Str(b) + " -scale-to-y " + Str(h) + " " + PfadArg(pfad), @n)
  If *m : bild = CatchImage(#PB_Any, *m, n) : FreeMemory(*m) : EndIf
  If bild = 0 : *fehler\s = "Die Seite ließ sich nicht darstellen." : EndIf
  ProcedureReturn bild
EndProcedure

Procedure.i PdfSeite(pfad.s, seite.i, breitePx.i, hoehePx.i, *seiten.Integer, *fehler.String)
  *fehler\s = "" : *seiten\i = 0
  breitePx = ClampI(breitePx, 16, 8000) : hoehePx = ClampI(hoehePx, 16, 8000)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected *utf = UTF8(pfad), *d, offen.i, sw.d, sh.d, b, h, *p, bild
    *d = SpPdfOeffnen(*utf, MemorySize(*utf) - 1, *seiten, @offen)
    FreeMemory(*utf)
    If *d = 0 : *fehler\s = "Das PDF ist nicht lesbar." : ProcedureReturn 0 : EndIf
    If offen = 0 : SpPdfZu(*d) : *seiten\i = 0 : *fehler\s = "Das PDF ist mit einem Passwort geschützt." : ProcedureReturn 0 : EndIf
    seite = ClampI(seite, 1, MaxI(1, *seiten\i))
    If SpPdfMass(*d, seite, @sw, @sh)
      PdfEinpassen(sw, sh, breitePx, hoehePx, @b, @h)
      *p = AllocateMemory(b * h * 4)
      If *p
        If SpPdfMalen(*d, seite, sw, sh, b, h, *p) : bild = PdfBildAusSpeicher(*p, b, h) : EndIf
        FreeMemory(*p)
      EndIf
    EndIf
    SpPdfZu(*d)
    If bild = 0 : *fehler\s = "Die Seite ließ sich nicht darstellen." : EndIf
    ProcedureReturn bild
  CompilerElse
    ProcedureReturn PdfSeitePoppler(pfad, MaxI(1, seite), breitePx, hoehePx, *seiten, *fehler)
  CompilerEndIf
EndProcedure
