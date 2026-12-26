; Tests für src/kern/film.pbi sowie BildViertel und GifLaden aus src/plattform/bild.pbi
; – ausführen: pb test tests/test_film.pb
; Testfilme: tests/film/ über #PB_Compiler_FilePath. Eigene Zwischendateien nur im Wegwerf-Ordner
; unter GetTemporaryDirectory() (Präfix simplinc-pb-film-), der am Ende wieder gelöscht wird.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/vorschau.pbi"
XIncludeFile "../src/kern/film.pbi"
XIncludeFile "../src/plattform/pdf.pbi"
XIncludeFile "../src/kern/svg.pbi"
XIncludeFile "../src/plattform/bild.pbi"
PureUnitOptions(ThreadOnly, MainCode)

Global FilmOrdner.s, TestFilme.s = #PB_Compiler_FilePath + "film/"

; --- Helfer ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Vorbereiten()
  FilmOrdner = GetTemporaryDirectory() + "simplinc-pb-film-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(999999)) + "/"
  CreateDirectory(FilmOrdner)
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  If FilmOrdner <> "" And FindString(FilmOrdner, GetTemporaryDirectory() + "simplinc-pb-film-") = 1
    DeleteDirectory(FilmOrdner, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
  FilmOrdner = ""
EndProcedureUnit

Procedure GleichD(ist.d, soll.d, was.s)
  Assert(Bool(Abs(ist - soll) < 0.0001), was + ": ist " + StrD(ist, 4) + ", soll " + StrD(soll, 4))
EndProcedure

Procedure.i SpeicherAusDatei(pfad.s, *laenge.Integer)
  Protected f, *p, n = FileSize(pfad)
  *laenge\i = 0
  If n < 0 : ProcedureReturn 0 : EndIf
  f = ReadFile(#PB_Any, pfad)
  If f = 0 : ProcedureReturn 0 : EndIf
  *p = AllocateMemory(n, #PB_Memory_NoClear)
  If *p And ReadData(f, *p, n) = n
    *laenge\i = n
  Else
    If *p : FreeMemory(*p) : EndIf
    *p = 0
  EndIf
  CloseFile(f)
  ProcedureReturn *p
EndProcedure

Procedure Kuerzen(von.s, nach.s, laenge.i)
  Protected f = ReadFile(#PB_Any, von), *p, ziel
  Assert(Bool(f <> 0), "lesen: " + von)
  *p = AllocateMemory(laenge, #PB_Memory_NoClear)
  Assert(Bool(*p <> 0), "Speicher für die Kopie")
  If f And *p : ReadData(f, *p, laenge) : EndIf
  If f : CloseFile(f) : EndIf
  ziel = CreateFile(#PB_Any, nach)
  Assert(Bool(ziel <> 0), "schreiben: " + nach)
  If ziel And *p : WriteData(ziel, *p, laenge) : EndIf
  If ziel : CloseFile(ziel) : EndIf
  If *p : FreeMemory(*p) : EndIf
EndProcedure

; Sechs verschiedene Farben für die sechs Punkte eines 3x2-Bildes
Procedure.i UrFarbe(x.i, y.i)
  Select y * 3 + x
    Case 0 : ProcedureReturn $E01010
    Case 1 : ProcedureReturn $10E010
    Case 2 : ProcedureReturn $1010E0
    Case 3 : ProcedureReturn $E0E010
    Case 4 : ProcedureReturn $E010E0
    Default : ProcedureReturn $10E0E0
  EndSelect
EndProcedure

; Erwartete Farbe an (x, y) nach viertel × 90° im Uhrzeigersinn (3x2 → 2x3 bei 1 und 3)
Procedure.i SollFarbe(viertel.i, x.i, y.i)
  Protected sx, sy, b.i = 3, h.i = 2
  Select viertel & 3
    Case 1 : sx = y : sy = h - 1 - x
    Case 2 : sx = b - 1 - x : sy = h - 1 - y
    Case 3 : sx = b - 1 - y : sy = x
    Default : sx = x : sy = y
  EndSelect
  ProcedureReturn UrFarbe(sx, sy)
EndProcedure

Procedure.i TestBild(tiefe.i)
  Protected bild = CreateImage(#PB_Any, 3, 2, tiefe), x, y
  Assert(Bool(bild <> 0), "Bild 3x2 mit " + Str(tiefe) + " Bit anlegen")
  If bild And StartDrawing(ImageOutput(bild))
    For y = 0 To 1
      For x = 0 To 2
        Plot(x, y, UrFarbe(x, y))
      Next
    Next
    StopDrawing()
  EndIf
  ProcedureReturn bild
EndProcedure

; --- FilmGeht --------------------------------------------------------------------------------------------------------
ProcedureUnit FilmGeht_Endungen_und_Schalter()
  Assert(FilmGeht("mp4") = #True And FilmGeht("MP4") = #True And FilmGeht("Mp4") = #True, "mp4 groß und klein")
  Assert(FilmGeht("") = #False And FilmGeht("|") = #False, "leere Endung")
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Assert(FilmGeht("mkv") = #False And FilmGeht("webm") = #False, "mkv und webm gehen auf macOS nicht")
  CompilerElse
    Assert(FilmGeht("mkv") = #True And FilmGeht("webm") = #True, "mkv und webm gehen unter Linux")
  CompilerEndIf
  Assert(FilmGeht("mid") = #False And FilmGeht("midi") = #False, "mid nie")
  Assert(FilmGeht("txt") = #False, "txt nie")
  Protected aus.i
  FilmAn = #False
  aus = Bool(FilmGeht("mp4") = #False And FilmGeht("mp3") = #False)
  FilmAn = #True
  Assert(aus, "FilmAn = #False schaltet alles ab")
  Assert(FilmGeht("mp4") = #True, "nach FilmAn = #True wieder an")
EndProcedureUnit

; --- FilmNurTon ------------------------------------------------------------------------------------------------------
ProcedureUnit FilmNurTon_Musik_und_Bild()
  Assert(FilmNurTon("mp3") = #True And FilmNurTon("MP3") = #True, "mp3 groß und klein ist Ton")
  Assert(FilmNurTon("wav") = #True And FilmNurTon("flac") = #True, "wav und flac sind Ton")
  Assert(FilmNurTon("mid") = #True, "mid ist Ton")
  Assert(FilmNurTon("mp4") = #False And FilmNurTon("mkv") = #False, "Video ist kein reiner Ton")
  Assert(FilmNurTon("") = #False And FilmNurTon("|") = #False And FilmNurTon("txt") = #False, "leer und txt kein Ton")
EndProcedureUnit

; --- FilmZeit --------------------------------------------------------------------------------------------------------
ProcedureUnit FilmZeit_Sekunden_und_unbekannt()
  Assert(FilmZeit(0) = "0:00", "0 Sekunden")
  Assert(FilmZeit(7.9) = "0:07", "7,9 Sekunden werden abgeschnitten")
  Assert(FilmZeit(754) = "12:34", "754 Sekunden")
  Assert(FilmZeit(3723) = "1:02:03", "3723 Sekunden")
  Assert(FilmZeit(-1) = "–:––", "negativ ist unbekannt")
  Assert(FilmZeit(Infinity()) = "–:––", "unendlich ist unbekannt")
EndProcedureUnit

; --- FilmZiel --------------------------------------------------------------------------------------------------------
ProcedureUnit FilmZiel_Grenzen_vorn_und_hinten()
  GleichD(FilmZiel(5, 10, 10), 9.8, "vorn kurz vor dem Ende begrenzt")
  GleichD(FilmZiel(0, 10, -5), 0, "hinten nicht vor den Anfang")
  GleichD(FilmZiel(-3, 10, 10), 9.8, "negative Zeit zählt ab null, dann bis vors Ende")
  GleichD(FilmZiel(2, 0, 5), 7, "unbekannte Dauer begrenzt nicht")
  GleichD(FilmZiel(2, -1, 5), 7, "negative Dauer begrenzt nicht")
EndProcedureUnit

; --- FilmStelle ------------------------------------------------------------------------------------------------------
ProcedureUnit FilmStelle_Mauslage_in_Sekunden()
  GleichD(FilmStelle(150, 100, 100, 60), 30, "Mitte der Leiste")
  GleichD(FilmStelle(-20, 0, 100, 60), 0, "links davor bleibt 0")
  GleichD(FilmStelle(150, 0, 100, 60), 60, "rechts daneben bleibt am Ende")
  GleichD(FilmStelle(50, 0, 0, 60), 0, "Breite 0")
  GleichD(FilmStelle(50, 0, 100, 0), 0, "Dauer 0")
EndProcedureUnit

; --- FilmSpieltAb ----------------------------------------------------------------------------------------------------
ProcedureUnit FilmSpieltAb_nach_dem_Ende()
  GleichD(FilmSpieltAb(1.5, 10), 1.5, "mitten im Film")
  GleichD(FilmSpieltAb(9.9, 10), 0, "kurz vor dem Ende wieder von vorn")
  GleichD(FilmSpieltAb(10, 10), 0, "am Ende wieder von vorn")
  GleichD(FilmSpieltAb(-2, 10), 0, "vor dem Anfang bleibt 0")
EndProcedureUnit

; --- GifPasst --------------------------------------------------------------------------------------------------------
ProcedureUnit GifPasst_Grenze_und_ein_Bild()
  Assert(GifPasst(4096, 4096, 4) = #True, "genau 256 MB passen")
  Assert(GifPasst(4097, 4096, 4) = #False, "ein Pixel mehr als 256 MB passt nicht")
  Assert(GifPasst(40, 30, 1) = #False, "ein Bild ist kein bewegtes GIF")
  Assert(GifPasst(40, 30, 2) = #True, "zwei Bilder passen")
EndProcedureUnit

; --- GifBilder -------------------------------------------------------------------------------------------------------
ProcedureUnit GifBilder_zaehlt_bewegt_gif()
  Protected *p, laenge.i, b.i, h.i, n
  *p = SpeicherAusDatei(TestFilme + "bewegt.gif", @laenge)
  Assert(Bool(*p <> 0), "bewegt.gif lesen")
  If *p
    n = GifBilder(*p, laenge, @b, @h)
    Assert(Bool(n = 4), "vier Einzelbilder: " + Str(n))
    Assert(Bool(b = 40 And h = 30), "Masse 40x30: " + Str(b) + "x" + Str(h))
    FreeMemory(*p)
  EndIf
EndProcedureUnit

ProcedureUnit GifBilder_abgeschnitten_fremd_und_Null()
  Protected *p, laenge.i, b.i, h.i, n
  Kuerzen(TestFilme + "bewegt.gif", FilmOrdner + "abgeschnitten.gif", 200)
  *p = SpeicherAusDatei(FilmOrdner + "abgeschnitten.gif", @laenge)
  Assert(Bool(*p <> 0), "abgeschnittene Kopie lesen")
  If *p
    n = GifBilder(*p, laenge, @b, @h)
    Assert(Bool(n >= 0 And n <= 4), "abgeschnittene Kopie: kein Absturz, höchstens 4, hier " + Str(n))
    FreeMemory(*p)
  EndIf
  *p = AllocateMemory(64)
  PokeS(*p, "Das ist kein GIF-Bild, wirklich nicht.", -1, #PB_Ascii)
  Assert(GifBilder(*p, 64, @b, @h) = 0 And b = 0 And h = 0, "fremde Bytes ergeben 0")
  FreeMemory(*p)
  b = -1 : h = -1
  Assert(GifBilder(0, 0, @b, @h) = 0 And b = 0 And h = 0, "Nullzeiger mit Länge 0")
  Assert(GifBilder(0, 1000, @b, @h) = 0, "Nullzeiger mit Länge")
EndProcedureUnit

; --- BildViertel -----------------------------------------------------------------------------------------------------
Procedure BildViertelPruefen(tiefe.i)
  Protected v.i, bild.i, nb.i, nh.i, x.i, y.i, ist.i, soll.i, falsch.i, meldung.s
  For v = 1 To 4
    bild = TestBild(tiefe)
    If bild = 0 : Continue : EndIf
    bild = BildViertel(bild, v)
    Select v
      Case 1, 3 : nb = 2 : nh = 3
      Default : nb = 3 : nh = 2
    EndSelect
    If ImageWidth(bild) <> nb Or ImageHeight(bild) <> nh
      falsch + 1
      If meldung = "" : meldung = Str(v) + " Viertel: " + Str(ImageWidth(bild)) + "x" + Str(ImageHeight(bild)) + " statt " + Str(nb) + "x" + Str(nh) : EndIf
    EndIf
    If StartDrawing(ImageOutput(bild))
      For y = 0 To nh - 1
        For x = 0 To nb - 1
          ist = 0
          If x < ImageWidth(bild) And y < ImageHeight(bild) : ist = Point(x, y) & $FFFFFF : EndIf
          soll = SollFarbe(v, x, y)
          If ist <> soll
            falsch + 1
            If meldung = "" : meldung = Str(v) + " Viertel, Punkt " + Str(x) + "," + Str(y) + ": ist " + Hex(ist) + ", soll " + Hex(soll) : EndIf
          EndIf
        Next
      Next
      StopDrawing()
    EndIf
    FreeImage(bild)
  Next
  Assert(Bool(falsch = 0), "Tiefe " + Str(tiefe) + ": " + Str(falsch) + " Abweichungen, erste: " + meldung)
EndProcedure

ProcedureUnit BildViertel_dreht_24_Bit()
  BildViertelPruefen(24)
EndProcedureUnit

ProcedureUnit BildViertel_dreht_32_Bit()
  BildViertelPruefen(32)
EndProcedureUnit

; --- GifLaden --------------------------------------------------------------------------------------------------------
ProcedureUnit GifLaden_bewegt_Standbild_und_fehlend()
  Protected bild = GifLaden(TestFilme + "bewegt.gif")
  Assert(Bool(bild <> 0), "bewegt.gif laden")
  If bild
    Assert(Bool(ImageFrameCount(bild) = 4), "vier Einzelbilder: " + Str(ImageFrameCount(bild)))
    Assert(Bool(ImageWidth(bild) = 40 And ImageHeight(bild) = 30), "Masse 40x30: " + Str(ImageWidth(bild)) + "x" + Str(ImageHeight(bild)))
    FreeImage(bild)
  EndIf
  Assert(GifLaden(TestFilme + "ecke.png") = 0, "ecke.png ergibt 0")
  Assert(GifLaden(TestFilme + "gibt-es-nicht.gif") = 0, "fehlende Datei ergibt 0")
EndProcedureUnit
