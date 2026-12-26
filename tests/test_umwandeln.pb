; Tests für umwandeln.pbi und bildwandel.pbi (Claude, 22.12.2026): Auswertung von ffprobe, Zielmaße, Tonmischung, echte Bilder und Filme.
; Filme werden mit ffmpeg erzeugt; fehlt es, laufen nur die übrigen Prüfungen. Alles in einem Wegwerf-Ordner.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/auftraege.pbi"
XIncludeFile "../src/kern/vorschau.pbi"
XIncludeFile "../src/kern/film.pbi"
XIncludeFile "../src/kern/html.pbi"
XIncludeFile "../src/plattform/pdf.pbi"
XIncludeFile "../src/kern/svg.pbi"
XIncludeFile "../src/plattform/bild.pbi"
XIncludeFile "../src/kern/umwandeln.pbi"
XIncludeFile "../src/plattform/bildwandel.pbi"
UseJPEGImageEncoder() : UsePNGImageEncoder() : UseJPEGImageDecoder() : UsePNGImageDecoder()
PureUnitOptions(ThreadOnly, MainCode)

Global W.s                  ; Wegwerf-Ordner ohne "/" am Ende

Procedure Gleich(ist.s, soll.s, was.s) : Assert(Bool(ist = soll), was + ": ist [" + ist + "] soll [" + soll + "]") : EndProcedure
Procedure Zahl(ist.q, soll.q, was.s) : Assert(Bool(ist = soll), was + ": ist " + Str(ist) + " soll " + Str(soll)) : EndProcedure
Procedure Datei(rel.s, inhalt.s = "")
  Protected f = CreateFile(#PB_Any, W + "/" + rel)
  Assert(Bool(f <> 0), "anlegen: " + rel) : WriteString(f, inhalt, #PB_UTF8) : CloseFile(f)
EndProcedure
Procedure.s Inhalt(rel.s)
  Protected f = ReadFile(#PB_Any, W + "/" + rel), t.s
  If f = 0 : ProcedureReturn "<fehlt>" : EndIf
  t = ReadString(f, #PB_UTF8 | #PB_File_IgnoreEOL) : CloseFile(f) : ProcedureReturn t
EndProcedure
Procedure.s Eintraege(rel.s = "")                          ; auch versteckte, sortiert: „a|b“
  Protected d = ExamineDirectory(#PB_Any, W + "/" + rel, "*"), aus.s, NewList n.s()
  If d = 0 : ProcedureReturn "<fehlt>" : EndIf
  While NextDirectoryEntry(d) : If DirectoryEntryName(d) <> "." And DirectoryEntryName(d) <> ".." : AddElement(n()) : n() = DirectoryEntryName(d) : EndIf : Wend
  FinishDirectory(d) : SortList(n(), #PB_Sort_Ascending)
  ForEach n() : aus + IIfS(Bool(aus <> ""), "|", "") + n() : Next
  ProcedureReturn aus
EndProcedure
Procedure.s Probleme(*a.Auftrag)
  Protected t.s
  ForEach *a\Probleme() : t + *a\Probleme() + " // " : Next : ProcedureReturn t
EndProcedure

ProcedureUnitBefore vorher()
  W = PfadNormal(GetTemporaryDirectory()) + "/simplinc-pb-uw-" + Hex(Random($7FFFFFFF)) + Hex(ElapsedMilliseconds())
  Assert(Bool(CreateDirectory(W) <> 0), "Wegwerf-Ordner") : W = SysEchterPfad(W)
  AuftragJournalDatei = W + "/../simplinc-pb-uw-journal.json"
EndProcedureUnit
ProcedureUnitAfter nachher()
  If FindString(W, "simplinc-pb-uw-") : DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : EndIf
  DeleteFile(AuftragJournalDatei) : AuftragFrageHandler = 0
EndProcedureUnit

Procedure.i Wandeln(quellen.s, *o.UwOptionen, ziel.s = "aus")      ; „a.png|b.mkv“, Rückgabe: fertiger Auftrag
  Protected *a.Auftrag, NewList q.s(), i
  For i = 1 To CountString(quellen, "|") + 1 : AddElement(q()) : q() = W + "/" + StringField(quellen, i, "|") : Next
  *a = AuftragNeu(#Art_Umwandeln, W + "/" + ziel, q()) : *a\Optionen = UwOptionenText(*o)
  AuftragSofort(*a)
  ProcedureReturn *a
EndProcedure

Procedure.s FF(args.s)                                     ; ffmpeg im Wegwerf-Ordner, liefert die Meldungen
  Protected aus.String, fehler.String
  UwLaufen(UwProgramm("ffmpeg"), "-nostdin -hide_banner -y " + ReplaceString(args, "§", W + "/"), 0, 0, 0, 0, @aus, @fehler, 40000)
  ProcedureReturn fehler\s
EndProcedure

Procedure.s Probe(streams.s, dauer.s = "10.0") : ProcedureReturn ReplaceString("{'format':{'duration':'" + dauer + "'},'streams':[" + streams + "]}", "'", Chr(34)) : EndProcedure
#Bild$ = "{'index':0,'codec_type':'video','codec_name':'h264','profile':'High','level':41,'pix_fmt':'yuv420p','width':1920,'height':1080,'avg_frame_rate':'25/1'}"

ProcedureUnit Uhrzeiten()                                  ; Sommer- und Winterdateien zeigen zu jeder Jahreszeit die richtige Stunde
  Protected st.SysStat, m
  Datei("z.txt")
  For m = 1 To 12 : SetFileDate(W + "/z.txt", #PB_Date_Modified, Date(2024, m, 5, 12, 0, 0)) : SysInfo(W + "/z.txt", @st) : Zahl(SysOrtszeit(st\MSek), Date(2024, m, 5, 12, 0, 0), "Monat " + Str(m)) : Next
EndProcedureUnit

ProcedureUnit Endungen()
  Zahl(UwArtVon("/x/Foto.HEIC"), #Uw_Bild, "HEIC") : Zahl(UwArtVon("a.jpeg"), #Uw_Bild, "jpeg") : Zahl(UwArtVon("a.b.MKV"), #Uw_Film, "mkv")
  Zahl(UwArtVon("a.txt"), 0, "txt") : Zahl(UwArtVon("jpg"), 0, "ohne Endung") : Zahl(UwArtVon("._foto.jpg"), 0, "Mac-Beidatei") : Zahl(UwArtVon("a.jp"), 0, "Teil einer Endung")
EndProcedureUnit

ProcedureUnit Optionen()
  Protected a.UwOptionen, b.UwOptionen
  UwVorgaben(@a) : a\BildFormat = "png" : a\BildKante = 777 : a\FilmHoehe = 480 : a\FilmGuete = 2 : a\FilmUmpacken = 0
  UwOptionenLesen(UwOptionenText(@a), @b)
  Assert(Bool(b\BildFormat = "png" And b\BildKante = 777 And b\FilmHoehe = 480 And b\FilmGuete = 2 And b\FilmUmpacken = 0), "hin und zurück")
  UwOptionenLesen("{kaputt", @b) : Zahl(b\FilmHoehe, 1080, "kaputt = Vorgaben") : UwOptionenLesen("[1]", @b) : Gleich(b\BildFormat, "jpg", "falsche Art")
  UwOptionenLesen(ReplaceString("{'FilmHoehe':99,'BildFormat':'exe','BildGuete':-4,'BildKante':3}", "'", Chr(34)), @b)
  Assert(Bool(b\FilmHoehe = 1080 And b\BildFormat = "jpg" And b\BildGuete = 0 And b\BildKante = 16), "unsinnige Werte werden gerade gerückt")
EndProcedureUnit

ProcedureUnit FfprobeLesen()
  Protected f.UwFilm
  Assert(UwFilmLesen(Probe(#Bild$), @f), "einfach") : Assert(Bool(f\B = 1920 And f\H = 1080 And f\Dauer = 10 And Not f\Hdr And Not f\Halb), "Werte")
  Assert(UwFilmLesen(Probe(ReplaceString(#Bild$, "}", ",'side_data_list':[{'rotation':-90}]}")), @f), "gedreht") : Assert(Bool(f\B = 1080 And f\H = 1920), "Hochkant-Handyfilm")
  Assert(UwFilmLesen(Probe("{'index':0,'codec_type':'video','codec_name':'mpeg2video','width':720,'height':576,'sample_aspect_ratio':'64:45','field_order':'tt'}"), @f), "DVD")
  Assert(Bool(f\B = 1024 And f\H = 576 And f\Halb And Not f\Quadratisch), "DVD: 1024 breit gezeigt, Halbbilder")
  Assert(UwFilmLesen(Probe(ReplaceString(#Bild$, "}", ",'color_transfer':'smpte2084'}")), @f), "HDR") : Assert(f\Hdr, "HDR erkannt")
  Assert(UwFilmLesen(Probe("{'index':0,'codec_type':'video','codec_name':'mjpeg','width':600,'height':600,'disposition':{'attached_pic':1}}," + ReplaceString(#Bild$, "'index':0", "'index':1")), @f), "Titelbild davor") : Zahl(f\Index, 1, "Titelbild ist nicht der Film")
  Assert(Bool(Not UwFilmLesen(Probe("{'index':0,'codec_type':'audio','channels':2}"), @f)), "nur Ton ist kein Film") : Assert(Bool(Not UwFilmLesen("Unsinn", @f)), "kein JSON")
  UwFilmLesen(Probe(ReplaceString(#Bild$, "}", ",'tags':{'DURATION':'00:01:05.5'}}"), "99"), @f) : Assert(Bool(Abs(f\Dauer - 65.5) < 0.01), "Dauer des Bildes schlägt die der Datei")
EndProcedureUnit

ProcedureUnit TonspurWahl()
  Protected f.UwFilm, eng.s = "{'index':1,'codec_type':'audio','channels':6,'disposition':{'default':1},'tags':{'language':'eng'}}"
  UwFilmLesen(Probe(#Bild$ + "," + eng + ",{'index':2,'codec_type':'audio','channels':2,'tags':{'language':'ger'}}"), @f) : UwTonWaehlen(@f) : Zahl(f\Ton()\Index, 2, "Deutsch vor Standard")
  UwFilmLesen(Probe(#Bild$ + ",{'index':1,'codec_type':'audio','channels':2,'tags':{'language':'fre'}}," + ReplaceString(eng, "'index':1", "'index':2")), @f) : UwTonWaehlen(@f) : Zahl(f\Ton()\Index, 2, "Standard vor erster")
  UwFilmLesen(Probe(#Bild$ + ",{'index':1,'codec_type':'audio','channels':2,'tags':{'language':'ger','title':'Audiokommentar'}}," + ReplaceString(eng, "'index':1", "'index':2")), @f) : UwTonWaehlen(@f) : Zahl(f\Ton()\Index, 2, "Kommentar zuletzt")
  UwFilmLesen(Probe(#Bild$), @f) : Assert(Bool(Not UwTonWaehlen(@f)), "ohne Ton")
EndProcedureUnit

Procedure.s Masse(b, h, stufe) : Protected x, y : UwFilmMasse(b, h, stufe, @x, @y) : ProcedureReturn Str(x) + "x" + Str(y) : EndProcedure
ProcedureUnit ZielMasse()
  Gleich(Masse(3840, 2160, 1080), "1920x1080", "4K") : Gleich(Masse(1920, 800, 720), "1280x534", "Kinoformat") : Gleich(Masse(640, 360, 1080), "640x360", "nie vergrößern")
  Gleich(Masse(2160, 3840, 1080), "1080x1920", "hochkant") : Gleich(Masse(1921, 1081, 1080), "1920x1080", "ungerade") : Gleich(Masse(1920, 1080, 480), "854x480", "480") : Gleich(Masse(641, 361, 720), "642x362", "gerade Zahlen")
EndProcedureUnit

ProcedureUnit PasstSchon()
  Protected f.UwFilm, o.UwOptionen
  UwVorgaben(@o) : UwFilmLesen(Probe(#Bild$), @f)
  Assert(UwFilmPasst(@f, 1080), "passt") : Assert(Bool(Not UwFilmPasst(@f, 720)), "zu groß für 720") : Gleich(UwBildZeile(@f, @o, ""), "-c:v copy", "unverändert")
  o\FilmUmpacken = 0 : Assert(Bool(FindString(UwBildZeile(@f, @o, ""), "libx264") > 0), "abgeschaltet: neu rechnen")
  UwFilmLesen(Probe(ReplaceString(#Bild$, "yuv420p", "yuv420p10le")), @f) : Assert(Bool(Not UwFilmPasst(@f, 1080)), "10 Bit geht auf Apple TV nicht")
  UwFilmLesen(Probe(ReplaceString(#Bild$, "25/1", "120/1")), @f) : Assert(Bool(Not UwFilmPasst(@f, 1080) And FindString(UwBildZeile(@f, @o, ""), "fps=60")), "120 Bilder/s werden 60")
EndProcedureUnit

ProcedureUnit TonRechnung()
  Protected NewMap l.d(), stufe, g.d, t.UwTon
  UwMessLesen("[ebur128@mitte @ 0x1] Summary:" + #LF$ + #LF$ + "  Integrated loudness:" + #LF$ + "    I:         -29.0 LUFS" + #LF$ + "    Threshold: -39 LUFS" + #LF$ + #LF$ + "[ebur128@rest @ 0x2] Summary:" + #LF$ + #LF$ + "    I:  -27.0 LUFS" + #LF$ + "[ebur128@mix0 @ 0x3] Summary:" + #LF$ + "    I: -25.0 LUFS" + #LF$ + "[ebur128@mix5 @ 0x3] Summary:" + #LF$ + "    I: -22.0 LUFS", l())
  Zahl(MapSize(l()), 4, "vier Werte trotz Leerzeilen") : Assert(UwMischRechnen(l(), @stufe, @g), "rechenbar") : Zahl(stufe, 5, "Sprache 3 über dem Rest") : Assert(Bool(Abs(g - 4) < 0.01), "auf -18 LUFS: " + StrD(g))
  l("rest") = -5 : UwMischRechnen(l(), @stufe, @g) : Zahl(stufe, 0, "ohne Messwert für die Stufe keine Anhebung") : l("mix6") = -20 : UwMischRechnen(l(), @stufe, @g) : Zahl(stufe, 6, "höchstens 6 dB")
  l("mitte") = -10 : l("rest") = -30 : UwMischRechnen(l(), @stufe, @g) : Zahl(stufe, 0, "laute Sprache bleibt") : l("mix0") = -70 : Assert(Bool(Not UwMischRechnen(l(), @stufe, @g)), "stumm")
  t\Kanaele = 2 : t\Codec = "aac" : t\Profil = "LC" : Gleich(UwTonZeile(@t, 0, 0), "-c:a copy", "passender Ton bleibt")
  t\Codec = "mp3" : Assert(Bool(FindString(UwTonZeile(@t, 3, 9), "volume") = 0), "Stereo behält die Lautstärke") : t\Kanaele = 6 : Assert(Bool(FindString(UwTonZeile(@t, 6, -3), "1.4109*FC") And FindString(UwTonZeile(@t, 6, -3), "volume=-3.00dB")), "5.1: " + UwTonZeile(@t, 6, -3))
EndProcedureUnit

ProcedureUnit BildGedreht()
  Protected i = CreateImage(#PB_Any, 600, 400, 24, RGB(255, 255, 255)), *b, n, f, o.UwOptionen, *a.Auftrag, x, y, vorher.s, d
  StartDrawing(ImageOutput(i)) : Box(0, 0, 300, 200, RGB(220, 20, 20)) : StopDrawing()               ; rote Ecke oben links
  *b = EncodeImage(i, #PB_ImagePlugin_JPEG, 9) : n = MemorySize(*b)
  f = CreateFile(#PB_Any, W + "/hoch.jpg") : WriteData(f, *b, 2) : WriteData(f, ?Exif, ?ExifEnde - ?Exif) : WriteData(f, *b + 2, n - 2) : CloseFile(f)
  SetFileDate(W + "/hoch.jpg", #PB_Date_Modified, Date(2020, 7, 2, 3, 4, 5)) : vorher = FileFingerprint(W + "/hoch.jpg", #PB_Cipher_CRC32)
  f = UwExifHolen(W + "/hoch.jpg", @d) : Assert(Bool(f And d = 36 And PeekA(f + 28) = 0 And PeekA(f + 29) = 1), "EXIF-Block mit Drehung 1 (braucht Linux)")
  Assert(BildMasse(W + "/hoch.jpg", @x, @y), "Maße") : Gleich(Str(x) + "x" + Str(y), "400x600", "Maße nach der Drehung")
  UwVorgaben(@o) : o\BildKante = 300 : *a = Wandeln("hoch.jpg", @o) : Gleich(Probleme(*a), "", "ohne Problem") : Zahl(*a\Status, #St_Fertig, "fertig")
  i = LoadImage(#PB_Any, W + "/aus/hoch.jpg") : Assert(Bool(i <> 0), "lesbar") : Gleich(Str(ImageWidth(i)) + "x" + Str(ImageHeight(i)), "200x300", "aufrecht und verkleinert")
  StartDrawing(ImageOutput(i)) : x = Point(190, 10) : y = Point(10, 10) : StopDrawing()
  Assert(Bool(Red(x) > 180 And Green(x) < 70 And Green(y) > 200), "rote Ecke liegt nach der Drehung oben rechts") : Zahl(VorExifDrehung(W + "/aus/hoch.jpg"), 1, "Drehung steht auf aufrecht")
  Assert(Bool(UwExifHolen(W + "/aus/hoch.jpg", @d) <> 0), "Aufnahmedaten noch da") : Zahl(GetFileDate(W + "/aus/hoch.jpg", #PB_Date_Modified), GetFileDate(W + "/hoch.jpg", #PB_Date_Modified), "Datum bleibt")
  Gleich(FileFingerprint(W + "/hoch.jpg", #PB_Cipher_CRC32), vorher, "Original bytegleich")
EndProcedureUnit

ProcedureUnit BildDurchsichtigUndNamen()
  Protected i = CreateImage(#PB_Any, 100, 60, 32, #PB_Image_Transparent), o.UwOptionen, *a.Auftrag, p
  SaveImage(i, W + "/klar.png", #PB_ImagePlugin_PNG) : UwVorgaben(@o) : o\BildKante = 5000
  *a = Wandeln("klar.png", @o) : Gleich(Probleme(*a), "", "ohne Problem")
  i = LoadImage(#PB_Any, W + "/aus/klar.jpg") : Zahl(ImageWidth(i), 100, "nie vergrößert") : StartDrawing(ImageOutput(i)) : p = Point(50, 30) : StopDrawing() : Assert(Bool(Red(p) > 250 And Blue(p) > 250), "Durchsichtiges wird weiß")
  Datei("aus/klar.jpg", "fremd") : *a = Wandeln("klar.png", @o) : *a = Wandeln("klar.png", @o)
  Gleich(Inhalt("aus/klar.jpg"), "fremd", "Vorhandenes bleibt") : Gleich(Eintraege("aus"), "klar (2).jpg|klar (3).jpg|klar.jpg", "durchnummeriert")
  o\BildFormat = "png" : *a = Wandeln("klar.png", @o, "") : Gleich(Eintraege(), "aus|klar (2).png|klar.png", "im selben Ordner")
EndProcedureUnit

ProcedureUnit KaputtesUndFremdes()
  Protected i = CreateImage(#PB_Any, 20, 20), o.UwOptionen, *a.Auftrag
  SaveImage(i, W + "/gut.png", #PB_ImagePlugin_PNG) : Datei("kaputt.jpg", "kein Bild") : Datei("text.txt", "x") : UwVorgaben(@o) : o\Was = 1
  *a = Wandeln("kaputt.jpg|text.txt|gut.png", @o) : Zahl(*a\Status, #St_Fehler, "mit Problemen") : Zahl(ListSize(*a\Probleme()), 1, "eine Meldung: " + Probleme(*a))
  Gleich(Eintraege("aus"), "gut.jpg", "der Rest ist fertig, keine Zwischendatei") : Zahl(MapSize(JournalOffen()), 0, "Journal leer")
  Zahl(*a\DateienGesamt, 2, "Fremdes zählt nicht mit") : Zahl(*a\BytesFertig, *a\BytesGesamt, "Fortschritt am Ende voll")
EndProcedureUnit

ProcedureUnit FilmMitDolby()
  Protected o.UwOptionen, *a.Auftrag, f.UwFilm, t.s, p
  If Not UwFilmBereit() : ProcedureReturn : EndIf
  FF("-v error -f lavfi -i testsrc2=s=1280x720:r=25:d=5 -f lavfi -i " + PfadArg("aevalsrc=0.25*sin(440*2*PI*t)|0.25*sin(550*2*PI*t)|0.04*sin(1000*2*PI*t)|0.3*sin(50*2*PI*t)|0.1*sin(330*2*PI*t)|0.1*sin(350*2*PI*t):c=5.1:s=48000:d=5") + " -c:v libx264 -preset ultrafast -pix_fmt yuv420p -c:a ac3 §film.mkv")
  UwVorgaben(@o) : o\FilmHoehe = 480 : *a = Wandeln("film.mkv", @o) : Gleich(Probleme(*a), "", "ohne Problem")
  Assert(UwFilmPruefen(W + "/aus/film.mp4", @f), "lesbar") : UwTonWaehlen(@f)
  Gleich(f\Codec + " " + Str(f\B) + "x" + Str(f\H) + " " + f\Pix + " " + f\Ton()\Codec + " " + Str(f\Ton()\Kanaele), "h264 854x480 yuv420p aac 2", "Format") : Assert(Bool(Abs(f\Dauer - 5) < 0.2), "Dauer")
  t = FF("-nostats -i §aus/film.mp4 -af ebur128=framelog=quiet -f null -") : p = FindString(t, "I:") : Assert(Bool(Abs(ValD(Trim(Mid(t, p + 2, 12))) + 18) < 1), "-18 LUFS: " + Mid(t, p, 25))
  Gleich(Eintraege("aus"), "film.mp4", "keine Zwischendatei") : Zahl(*a\Nummer, 1, "Stückzähler")
EndProcedureUnit

ProcedureUnit FilmPassendUndDoppelt()
  Protected o.UwOptionen, *a.Auftrag, f.UwFilm, g.UwFilm
  If Not UwFilmBereit() : ProcedureReturn : EndIf
  FF("-v error -f lavfi -i testsrc2=s=640x360:r=25:d=2 -f lavfi -i sine=d=2 -c:v libx264 -preset ultrafast -pix_fmt yuv420p -ac 2 -c:a aac " + Chr(34) + "§mit 'Strich' & ü.mov" + Chr(34))
  UwVorgaben(@o) : *a = Wandeln("mit 'Strich' & ü.mov", @o) : Gleich(Probleme(*a), "", "ohne Problem")
  UwFilmPruefen(W + "/mit 'Strich' & ü.mov", @f) : Assert(UwFilmPruefen(W + "/aus/mit 'Strich' & ü.mp4", @g), "Sonderzeichen im Namen") : Gleich(g\Profil, f\Profil, "Bild nicht neu gerechnet") : Zahl(ListSize(g\Ton()), 1, "mit Ton")
EndProcedureUnit

Global AbbruchUm.q
Procedure Abbrecher(*a.Auftrag)                             ; erst abbrechen, wenn es wirklich läuft
  Protected ende.q = ElapsedMilliseconds() + 15000
  While *a\BytesFertig <= 0 And ElapsedMilliseconds() < ende : Delay(20) : Wend
  AbbruchUm = ElapsedMilliseconds() : *a\Abbrechen = #True
EndProcedure
ProcedureUnit FilmAbbruch()
  Protected o.UwOptionen, *a.Auftrag, NewList q.s(), t.q, th
  If Not UwFilmBereit() : ProcedureReturn : EndIf
  FF("-v error -f lavfi -i testsrc2=s=1920x1080:r=30:d=90 -c:v libx264 -preset ultrafast §lang.mkv")
  UwVorgaben(@o) : o\FilmUmpacken = 0 : AddElement(q()) : q() = W + "/lang.mkv" : *a = AuftragNeu(#Art_Umwandeln, W + "/aus", q()) : *a\Optionen = UwOptionenText(@o)
  th = CreateThread(@Abbrecher(), *a)  : AuftragSofort(*a) : t = ElapsedMilliseconds() - AbbruchUm : WaitThread(th)
  Zahl(*a\Status, #St_Abgebrochen, "abgebrochen") : Assert(Bool(t < 5000), "zügig: " + Str(t) + " ms") : Gleich(Eintraege("aus"), "", "nichts bleibt liegen") : Zahl(MapSize(JournalOffen()), 0, "Journal leer") : Assert(Bool(*a\BytesFertig > 0), "Fortschritt lief")
EndProcedureUnit

DataSection
  Exif: ; Drehung 6, Motorola-Reihenfolge
  Data.a $FF, $E1, 0, $22, 'E', 'x', 'i', 'f', 0, 0, 'M', 'M', 0, $2A, 0, 0, 0, 8, 0, 1, 1, $12, 0, 3, 0, 0, 0, 1, 0, 6, 0, 0, 0, 0, 0, 0
  ExifEnde:
EndDataSection
