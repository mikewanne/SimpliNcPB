; umwandeln.pbi – Bilder und Videos umwandeln: Auswahl, Zielmaße, ffmpeg-Zeilen, Tonmischung, Ablauf als Auftrag (Claude, 22.12.2026)
; Videos: MP4 mit H.264 und AAC, abspielbar auf jedem Apple TV, Fernseher und Handy. Ton immer Stereo; bei Mehrkanal wird die Sprache
; je Film gemessen und angehoben. Bilder: plattform/bildwandel.pbi. Das Original wird nie angefasst, vorhandene Dateien nie überschrieben.
; Braucht auftraege, vorschau (VorZahl …), posix, pfade; bildwandel wird über UwBildWandeln eingehängt.
EnableExplicit

#Uw_BildGewicht = 1500             ; ein Bild zählt im Fortschritt wie 1,5 s Film
#Uw_LautZiel = -18.0               ; LUFS für Mehrkanalfilme
#Uw_StufenDb = 6                   ; Sprache höchstens so weit anheben

Enumeration UwArt
  #Uw_Nichts
  #Uw_Bild
  #Uw_Film
EndEnumeration

Structure UwOptionen
  Was.i                            ; 0 beides, 1 nur Bilder, 2 nur Filme
  BildFormat.s                     ; "jpg" | "png"
  BildKante.i                      ; längste Seite in Pixeln, 0 = Original
  BildGuete.i                      ; 0 hoch, 1 mittel, 2 klein
  FilmHoehe.i                      ; 1080 | 720 | 480
  FilmGuete.i                      ; 0 hoch, 1 mittel, 2 klein
  FilmUmpacken.i                   ; passendes Bild unverändert übernehmen
EndStructure

Structure UwTon
  Index.i
  Codec.s
  Profil.s
  Kanaele.i
  Layout.s
  Sprache.s
  Titel.s
  Standard.i
EndStructure

Structure UwFilm
  Dauer.d
  Index.i                          ; Videospur, -1 = keine
  Codec.s
  Profil.s
  Level.i
  Pix.s
  B.i                              ; so breit und hoch, wie der Film gezeigt wird (gedreht, Pixel quadratisch)
  H.i
  Quadratisch.i
  Halb.i                           ; Halbbilder (altes Fernsehen, DVD)
  Fps.d
  Hdr.i
  List Ton.UwTon()
EndStructure

Prototype.i UwBildProto(quelle.s, format.s, kante.i, guete.i, *laenge.Integer, *fehler.String)
Global UwBildWandeln.UwBildProto   ; liefert einen Puffer (AllocateMemory) mit der fertigen Datei
Global UwHdrFilter.s = "?"         ; "" = dieses ffmpeg kann HDR nicht umrechnen

Procedure UwVorgaben(*o.UwOptionen)
  *o\Was = 0 : *o\BildFormat = "jpg" : *o\BildKante = 0 : *o\BildGuete = 0 : *o\FilmHoehe = 1080 : *o\FilmGuete = 1 : *o\FilmUmpacken = #True
EndProcedure

Procedure UwPruefen(*o.UwOptionen)
  *o\Was = ClampI(*o\Was, 0, 2) : *o\BildGuete = ClampI(*o\BildGuete, 0, 2) : *o\FilmGuete = ClampI(*o\FilmGuete, 0, 2)
  If *o\BildFormat <> "png" : *o\BildFormat = "jpg" : EndIf
  If *o\BildKante <> 0 : *o\BildKante = ClampI(*o\BildKante, 16, 20000) : EndIf
  If *o\FilmHoehe <> 720 And *o\FilmHoehe <> 480 : *o\FilmHoehe = 1080 : EndIf
EndProcedure

Procedure.s UwOptionenText(*o.UwOptionen)
  Protected j = CreateJSON(#PB_Any), t.s
  If j : InsertJSONStructure(JSONValue(j), *o, UwOptionen) : t = ComposeJSON(j) : FreeJSON(j) : EndIf
  ProcedureReturn t
EndProcedure

Procedure UwOptionenLesen(t.s, *o.UwOptionen)
  Protected j
  UwVorgaben(*o) : If t <> "" : j = ParseJSON(#PB_Any, t) : EndIf
  If j : If JSONType(JSONValue(j)) = #PB_JSON_Object : ExtractJSONStructure(JSONValue(j), *o, UwOptionen, #PB_JSON_NoClear) : EndIf : FreeJSON(j) : EndIf
  UwPruefen(*o)
EndProcedure

Procedure.i UwArtVon(pfad.s)
  Protected e.s = "," + LCase(GetExtensionPart(pfad)) + ","
  If e = ",," Or Left(GetFilePart(pfad), 2) = "._" : ProcedureReturn #Uw_Nichts : EndIf
  If FindString(",jpg,jpeg,png,heic,heif,webp,avif,tif,tiff,bmp,gif,", e) : ProcedureReturn #Uw_Bild : EndIf
  If FindString(",mp4,m4v,mov,mkv,avi,wmv,asf,flv,webm,mpg,mpeg,ts,m2ts,mts,3gp,vob,ogv,divx,", e) : ProcedureReturn #Uw_Film : EndIf
  ProcedureReturn #Uw_Nichts
EndProcedure

Procedure.s UwProgramm(name.s)                             ; "ffmpeg" oder "ffprobe"; "" = nicht installiert
  Protected i, p.s, o.s = GetEnvironmentVariable("SIMPLINC_PB_FFMPEG_ORDNER")
  If o <> "" : p = PfadVerbinden(o, name) : If FileSize(p) > 0 : ProcedureReturn p : EndIf : ProcedureReturn "" : EndIf      ; Tests
  For i = 1 To 5                                           ; Programme aus dem Dock sehen den Suchpfad des Terminals nicht
    p = StringField("/opt/homebrew/bin/|/usr/local/bin/|/opt/local/bin/|/usr/bin/|/snap/bin/", i, "|") + name
    If FileSize(p) > 0 : ProcedureReturn p : EndIf
  Next
  ProcedureReturn ""
EndProcedure

Procedure.i UwFilmBereit() : ProcedureReturn Bool(UwProgramm("ffmpeg") <> "" And UwProgramm("ffprobe") <> "") : EndProcedure

; --- ffprobe auswerten -------------------------------------------------------------------------------------------------------
Procedure.s UwJ(obj.i, name.s)                             ; Wert als Text, "" = fehlt
  Protected v
  If obj = 0 Or JSONType(obj) <> #PB_JSON_Object : ProcedureReturn "" : EndIf
  v = GetJSONMember(obj, name) : If v = 0 : ProcedureReturn "" : EndIf
  Select JSONType(v)
    Case #PB_JSON_String : ProcedureReturn GetJSONString(v)
    Case #PB_JSON_Number : ProcedureReturn StrD(GetJSONDouble(v), 6)
  EndSelect
  ProcedureReturn ""
EndProcedure

Procedure.d UwBruch(t.s, trenner.s)                        ; "30000/1001", "64:45"; 0 = unbekannt
  Protected a.d = ValD(StringField(t, 1, trenner)), b.d = ValD(StringField(t, 2, trenner))
  If b = 0 : ProcedureReturn 0 : EndIf
  ProcedureReturn a / b
EndProcedure

Procedure.d UwZeit(t.s)                                    ; "01:32:10.5" oder Sekunden
  If FindString(t, ":") : ProcedureReturn Val(StringField(t, 1, ":")) * 3600 + Val(StringField(t, 2, ":")) * 60 + ValD(StringField(t, 3, ":")) : EndIf
  ProcedureReturn ValD(t)
EndProcedure

Procedure.i UwFilmLesen(json.s, *f.UwFilm)                 ; #True = eine Videospur gefunden
  Protected j = ParseJSON(#PB_Any, json), arr, i, k, s, tags, disp, b.d, h.d, sar.d, dreh.d, sd, dv.d, art.s, t.s, da.d
  ClearStructure(*f, UwFilm) : InitializeStructure(*f, UwFilm) : *f\Index = -1
  If j = 0 : ProcedureReturn #False : EndIf
  If JSONType(JSONValue(j)) = #PB_JSON_Object
    s = GetJSONMember(JSONValue(j), "format") : *f\Dauer = UwZeit(UwJ(s, "duration"))
    arr = GetJSONMember(JSONValue(j), "streams")
    If arr And JSONType(arr) = #PB_JSON_Array
      For i = 0 To JSONArraySize(arr) - 1
        s = GetJSONElement(arr, i) : art = UwJ(s, "codec_type")
        tags = GetJSONMember(s, "tags") : disp = GetJSONMember(s, "disposition")
        If art = "video" And *f\Index < 0 And Val(UwJ(disp, "attached_pic")) = 0          ; kein Titelbild
          *f\Index = Val(UwJ(s, "index")) : *f\Codec = UwJ(s, "codec_name") : *f\Profil = UwJ(s, "profile") : *f\Level = Val(UwJ(s, "level")) : *f\Pix = UwJ(s, "pix_fmt")
          b = ValD(UwJ(s, "width")) : h = ValD(UwJ(s, "height"))
          sar = UwBruch(UwJ(s, "sample_aspect_ratio"), ":") : If sar <= 0 : sar = 1 : EndIf
          *f\Quadratisch = Bool(Abs(sar - 1) < 0.01)
          t = UwJ(s, "field_order") : *f\Halb = Bool(t <> "" And t <> "progressive" And t <> "unknown")
          *f\Fps = UwBruch(UwJ(s, "avg_frame_rate"), "/")
          t = UwJ(s, "color_transfer") : *f\Hdr = Bool(t = "smpte2084" Or t = "arib-std-b67")
          dreh = ValD(UwJ(tags, "rotate"))
          sd = GetJSONMember(s, "side_data_list")
          If sd And JSONType(sd) = #PB_JSON_Array
            For k = 0 To JSONArraySize(sd) - 1 : If UwJ(GetJSONElement(sd, k), "rotation") <> "" : dreh = ValD(UwJ(GetJSONElement(sd, k), "rotation")) : EndIf : Next
          EndIf
          b * sar : If Abs(Abs(dreh) - 90) < 1 Or Abs(Abs(dreh) - 270) < 1 : Swap b, h : EndIf
          *f\B = Int(b + 0.5) : *f\H = Int(h + 0.5)
          da = UwZeit(UwJ(s, "duration")) : If da <= 0 : da = UwZeit(UwJ(tags, "DURATION")) : EndIf
          If da > 0 : dv = da : EndIf
        ElseIf art = "audio"
          AddElement(*f\Ton()) : *f\Ton()\Index = Val(UwJ(s, "index")) : *f\Ton()\Codec = UwJ(s, "codec_name") : *f\Ton()\Profil = UwJ(s, "profile")
          *f\Ton()\Kanaele = Val(UwJ(s, "channels")) : *f\Ton()\Layout = UwJ(s, "channel_layout")
          *f\Ton()\Sprache = LCase(UwJ(tags, "language")) : *f\Ton()\Titel = UwJ(tags, "title") : *f\Ton()\Standard = Val(UwJ(disp, "default"))
        EndIf
      Next
    EndIf
  EndIf
  FreeJSON(j)
  If dv > 0 : *f\Dauer = dv : EndIf                        ; ein Untertitel kann länger laufen als das Bild
  ProcedureReturn Bool(*f\Index >= 0 And *f\B > 0 And *f\H > 0)
EndProcedure

; Deutsche Spur vor der Standardspur vor der ersten; Kommentare und Hörfilm-Fassungen nur, wenn es nichts anderes gibt.
Procedure.i UwTonWaehlen(*f.UwFilm)                        ; stellt Ton() ein, #False = kein Ton
  Protected punkte, beste = -1, wo = -1, t.s
  ForEach *f\Ton()
    If *f\Ton()\Kanaele < 1 : Continue : EndIf
    punkte = 100 - MinI(ListIndex(*f\Ton()), 50) + *f\Ton()\Standard * 100
    Select *f\Ton()\Sprache : Case "deu", "ger", "de", "de-de" : punkte + 1000 : EndSelect
    t = LCase(*f\Ton()\Titel) : If FindString(t, "komment") Or FindString(t, "comment") Or FindString(t, "descri") Or FindString(t, "hörfilm") : punkte - 5000 : EndIf
    If wo < 0 Or punkte > beste : beste = punkte : wo = ListIndex(*f\Ton()) : EndIf
  Next
  If wo < 0 : ProcedureReturn #False : EndIf
  SelectElement(*f\Ton(), wo)
  ProcedureReturn #True
EndProcedure

; --- Zielmaße und ffmpeg-Zeilen -------------------------------------------------------------------------------------------------
; Einpassen in die Stufe (16:9, hochkant gedreht), nie vergrößern, gerade Zahlen
Procedure UwFilmMasse(b.i, h.i, stufe.i, *zb.Integer, *zh.Integer)
  Protected mb = IIfI(Bool(stufe = 480), 854, stufe * 16 / 9), mh = stufe, f.d = 1
  If h > b : Swap mb, mh : EndIf
  If b > 0 And h > 0 : f = MinD(1, MinD(mb / b, mh / h)) : EndIf
  *zb\i = MaxI(2, Int(b * f / 2 + 0.5) * 2) : *zh\i = MaxI(2, Int(h * f / 2 + 0.5) * 2)
  If *zb\i > mb : *zb\i = mb & ~1 : EndIf
  If *zh\i > mh : *zh\i = mh & ~1 : EndIf
EndProcedure

Procedure.i UwFilmPasst(*f.UwFilm, stufe.i)                ; das Bild kann bleiben, wie es ist
  Protected b, h
  UwFilmMasse(*f\B, *f\H, stufe, @b, @h)
  ProcedureReturn Bool(*f\Codec = "h264" And *f\Pix = "yuv420p" And *f\Level > 0 And *f\Level <= 42 And *f\Quadratisch And Not *f\Halb And Not *f\Hdr And *f\Fps > 0 And *f\Fps <= 60.01 And Abs(b - *f\B) < 2 And Abs(h - *f\H) < 2 And FindString(",Baseline,Constrained Baseline,Main,High,", "," + *f\Profil + ","))
EndProcedure

Procedure.s UwBildZeile(*f.UwFilm, *o.UwOptionen, hdrFilter.s)
  Protected b, h, v.s
  If *o\FilmUmpacken And UwFilmPasst(*f, *o\FilmHoehe) : ProcedureReturn "-c:v copy" : EndIf
  UwFilmMasse(*f\B, *f\H, *o\FilmHoehe, @b, @h)
  If *f\Halb : v + "bwdif=mode=send_frame," : EndIf
  If *f\Hdr And hdrFilter <> "" : v + hdrFilter + "," : EndIf
  v + "scale=" + Str(b) + ":" + Str(h) + ":flags=lanczos,setsar=1"
  If *f\Fps > 60.01 : v + ",fps=60" : EndIf
  v + ",format=yuv420p"
  h = *o\FilmHoehe
  ProcedureReturn "-vf " + v + " -c:v libx264 -preset fast -profile:v high -level:v 4.2 -crf " + StringField("19|22|26", *o\FilmGuete + 1, "|") + " -maxrate " + IIfS(Bool(h = 1080), "16M -bufsize 24M", IIfS(Bool(h = 720), "8M -bufsize 12M", "4M -bufsize 6M")) + IIfS(*f\Hdr, " -color_primaries bt709 -color_trc bt709 -colorspace bt709", "")
EndProcedure

; Mischung aus 5.1: Mitte (Sprache) in beide Lautsprecher, db = zusätzliche Anhebung. Der Basskanal entfällt wie üblich.
Procedure.s UwMischung(db.d)
  Protected m.s = StrD(0.70711 * Pow(10, db / 20), 4)
  ProcedureReturn "aformat=channel_layouts=5.1,pan=stereo|c0=FL+" + m + "*FC+0.7071*BL|c1=FR+" + m + "*FC+0.7071*BR"
EndProcedure

; Ein Durchgang misst alles: Sprache allein, Rest allein und die fertige Mischung für jede Anhebung von 0 bis 6 dB.
Procedure.s UwMessZeile(index.i)
  Protected i, t.s, n = #Uw_StufenDb + 3, a.s
  t = "[0:" + Str(index) + "]aresample=48000,aformat=channel_layouts=5.1,asplit=" + Str(n)
  For i = 0 To n - 1 : t + "[a" + Str(i) + "]" : Next
  t + ";[a0]pan=stereo|c0=0.7071*FC|c1=0.7071*FC,ebur128@mitte=framelog=quiet[o0]"
  t + ";[a1]pan=stereo|c0=FL+0.7071*BL|c1=FR+0.7071*BR,ebur128@rest=framelog=quiet[o1]"
  For i = 0 To #Uw_StufenDb
    t + ";[a" + Str(i + 2) + "]" + UwMischung(i) + ",ebur128@mix" + Str(i) + "=framelog=quiet[o" + Str(i + 2) + "]"
  Next
  For i = 0 To n - 1 : a + " -map [o" + Str(i) + "] -f null -" : Next
  ProcedureReturn "-filter_complex " + PfadArg(t) + a
EndProcedure

; Liest „[ebur128@mitte @ 0x…] Summary: … I: -29.0 LUFS“
Procedure UwMessLesen(text.s, Map laut.d())
  Protected i, n = CountString(text, #LF$) + 1, z.s, wer.s, p
  ClearMap(laut())
  For i = 1 To n
    z = Trim(StringField(text, i, #LF$))
    p = FindString(z, "ebur128@") : If p And FindString(z, "Summary") : wer = StringField(StringField(Mid(z, p + 8), 1, " "), 1, "]") : EndIf
    If wer <> "" And Left(z, 2) = "I:" And FindString(z, "LUFS") : laut(wer) = ValD(Trim(Mid(z, 3))) : wer = "" : EndIf
  Next
EndProcedure

; Sprache soll 3 LU über dem Rest liegen, höchstens 6 dB angehoben; danach alles auf -18 LUFS. #False = nicht messbar (kurz oder stumm)
Procedure.i UwMischRechnen(Map laut.d(), *stufe.Integer, *gesamt.Double)
  Protected d.d
  *stufe\i = 0 : *gesamt\d = 0
  If Not FindMapElement(laut(), "mitte") Or Not FindMapElement(laut(), "rest") Or Not FindMapElement(laut(), "mix0") Or laut("mix0") < -60 : ProcedureReturn #False : EndIf
  If laut("mitte") > -60                                   ; ohne Mitte (z. B. Quadrofonie) nichts anheben
    d = laut("rest") + 3 - laut("mitte") : If laut("rest") <= -60 : d = 0 : EndIf
    *stufe\i = ClampI(Int(d + 0.5), 0, #Uw_StufenDb)
  EndIf
  If Not FindMapElement(laut(), "mix" + Str(*stufe\i)) : *stufe\i = 0 : EndIf
  *gesamt\d = ClampD(#Uw_LautZiel - laut("mix" + Str(*stufe\i)), -30, 20)
  ProcedureReturn #True
EndProcedure

Procedure.s UwTonZeile(*t.UwTon, stufe.i, gesamt.d)        ; Ton() muss gewählt sein; stufe/gesamt nur bei Mehrkanal
  If *t\Kanaele <= 2
    If *t\Codec = "aac" And *t\Profil = "LC" : ProcedureReturn "-c:a copy" : EndIf
    ProcedureReturn "-c:a aac -b:a 192k -ar 48000 -ac " + Str(*t\Kanaele)                 ; Lautstärke bleibt
  EndIf
  ProcedureReturn "-af " + PfadArg("aresample=48000," + UwMischung(stufe) + ",volume=" + StrD(gesamt, 2) + "dB,alimiter=limit=0.8414:level=disabled") + " -c:a aac -b:a 192k -ar 48000"
EndProcedure

Procedure.s UwTonText(*t.UwTon)
  Protected c.s = *t\Codec, k.s
  Select c : Case "ac3", "eac3" : c = "Dolby Digital" : Case "truehd" : c = "Dolby TrueHD" : Case "dts" : c = "DTS" : Default : c = UCase(c) : EndSelect
  Select *t\Kanaele : Case 1 : k = "Mono" : Case 2 : k = "Stereo" : Case 6 : k = "5.1" : Case 8 : k = "7.1" : Default : k = Str(*t\Kanaele) + " Kanäle" : EndSelect
  ProcedureReturn c + " " + k
EndProcedure

Procedure.s UwFilmText(*f.UwFilm)                          ; „3840×2160 HDR · HEVC · 1:32:10 · DTS 5.1“
  Protected t.s, d = Int(*f\Dauer + 0.5), c.s = UCase(*f\Codec)
  If c = "H264" : c = "H.264" : EndIf
  t = Str(*f\B) + "×" + Str(*f\H) + IIfS(*f\Hdr, " HDR", "") + " · " + c + " · "
  If d >= 3600 : t + Str(d / 3600) + ":" + RSet(Str((d / 60) % 60), 2, "0") : Else : t + Str(d / 60) : EndIf
  t + ":" + RSet(Str(d % 60), 2, "0")
  If UwTonWaehlen(*f) : t + " · " + UwTonText(*f\Ton()) : Else : t + " · ohne Ton" : EndIf
  ProcedureReturn t
EndProcedure

; --- Aufnahmedaten eines JPG ------------------------------------------------------------------------------------------------------
; Der EXIF-Block samt Kennung (FF E1 …) als Kopie, die Drehung darin auf „aufrecht“ gesetzt. 0 = keiner da
Procedure.i UwExifHolen(pfad.s, *laenge.Integer)
  Protected *p, n.i, gr.q, pos = 2, marke, l, *e, t, gross, ifd, k, i
  *laenge\i = 0
  *p = VorLesen(pfad, #Vor_ExifProbe, @n, @gr) : If *p = 0 : ProcedureReturn 0 : EndIf
  If n > 4 And PeekA(*p) = $FF And PeekA(*p + 1) = $D8
    While pos + 4 <= n And PeekA(*p + pos) = $FF
      marke = PeekA(*p + pos + 1)
      If marke = $FF : pos + 1 : Continue : EndIf
      If marke = $D9 Or marke = $DA : Break : EndIf
      l = VorZahl(*p + pos + 2, 2, #True) : If l < 2 Or pos + 2 + l > n : Break : EndIf
      If marke = $E1 And l > 20 And PeekL(*p + pos + 4) = $66697845 And PeekU(*p + pos + 8) = 0      ; "Exif", 0, 0
        *e = AllocateMemory(l + 2) : CopyMemory(*p + pos, *e, l + 2) : *laenge\i = l + 2
        t = 10 : gross = Bool(PeekA(*e + t) = 'M') : ifd = VorZahl(*e + t + 4, 4, gross)
        If ifd >= 8 And t + ifd + 2 <= l + 2
          k = VorZahl(*e + t + ifd, 2, gross)
          For i = 0 To k - 1
            If t + ifd + 2 + i * 12 + 12 > l + 2 : Break : EndIf
            If VorZahl(*e + t + ifd + 2 + i * 12, 2, gross) = $112 : PokeA(*e + t + ifd + 10 + i * 12, IIfI(gross, 0, 1)) : PokeA(*e + t + ifd + 11 + i * 12, IIfI(gross, 1, 0)) : EndIf
          Next
        EndIf
        Break
      EndIf
      pos + 2 + l
    Wend
  EndIf
  FreeMemory(*p)
  ProcedureReturn *e
EndProcedure

; --- ffmpeg starten ---------------------------------------------------------------------------------------------------------------
; Läuft bis zum Ende. *a (darf 0 sein): Abbruch beendet das Programm; der Fortschritt geht von basis bis basis + anteil (ms).
; Rückgabe: Ende-Code, -1 = nicht gestartet, -2 = abgebrochen. *aus: Ausgabe (nur ohne *a), *fehler: Meldungen
Procedure.i UwLaufen(programm.s, args.s, *a.Auftrag, dauer.d, basis.q, anteil.q, *aus.String, *fehler.String, maxMs.i = 0, *halt.Integer = 0)
  Protected prog, z.s, ruhe, code, ende.q = ElapsedMilliseconds() + maxMs, p.d, name.s, leer
  *aus\s = "" : *fehler\s = ""
  If *a : name = AuftragAktuellLesen(*a) : EndIf
  prog = RunProgram(programm, args, "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Error | #PB_Program_Hide | #PB_Program_UTF8)
  If prog = 0 : *fehler\s = "ffmpeg ließ sich nicht starten" : ProcedureReturn -1 : EndIf
  Repeat
    ruhe = #True
    While AvailableProgramOutput(prog)
      z = ReadProgramString(prog, #PB_UTF8) : ruhe = #False
      If *a = 0 : *aus\s + z + #LF$
      ElseIf Left(z, 12) = "out_time_us=" And dauer > 0
        p = ClampD(ValD(Mid(z, 13)) / 1000000 / dauer, 0, 1)
        *a\BytesFertig = basis + anteil * p
        AuftragAktuell(*a, name + " · " + Str(Int((*a\BytesFertig - *a\StueckVon) * 100 / MaxI(1, *a\StueckLang))) + " %")
        AuftragMelden(*a)
      EndIf
      If *a And *a\Abbrechen : Break : EndIf
    Wend
    z = ReadProgramError(prog, #PB_UTF8)
    If z <> "" : ruhe = #False : *fehler\s + z + #LF$ : If Len(*fehler\s) > 20000 : *fehler\s = Right(*fehler\s, 15000) : EndIf : EndIf
    If (*a And *a\Abbrechen) Or (maxMs And ElapsedMilliseconds() > ende) Or (*halt And *halt\i)
      KillProgram(prog) : WaitProgram(prog, 3000) : CloseProgram(prog)
      If *a : AuftragAktuell(*a, name) : EndIf
      ProcedureReturn -2
    EndIf
    If ruhe
      If Not ProgramRunning(prog) And AvailableProgramOutput(prog) = 0
        leer = 0                                             ; "" heißt „nichts da“ oder „Leerzeile“: erst nach vielen ist wirklich Schluss
        Repeat : z = ReadProgramError(prog, #PB_UTF8) : If z <> "" : *fehler\s + z + #LF$ : leer = 0 : Else : leer + 1 : EndIf : Until leer > 60
        Break
      EndIf
      Delay(20)
    EndIf
  ForEver
  code = ProgramExitCode(prog) : CloseProgram(prog)
  If *a : AuftragAktuell(*a, name) : EndIf
  ProcedureReturn code
EndProcedure

Procedure.i UwFilmPruefen(pfad.s, *f.UwFilm, *halt.Integer = 0)               ; ffprobe; #False = kein lesbarer Film
  Protected aus.String, fehler.String
  If UwLaufen(UwProgramm("ffprobe"), "-v error -of json -show_format -show_streams " + PfadArg(pfad), 0, 0, 0, 0, @aus, @fehler, 30000, *halt) <> 0 : ProcedureReturn #False : EndIf
  ProcedureReturn UwFilmLesen(aus\s, *f)
EndProcedure

; Wie rechnet dieses ffmpeg HDR um? Der neue Skalierer kann es allein, ältere brauchen zscale. Einmal je Programmlauf ausprobiert.
Procedure.s UwHdrSuchen()
  Protected i, f.s, aus.String, fehler.String
  Static mutex : If mutex = 0 : mutex = CreateMutex() : EndIf
  If UwHdrFilter <> "?" : ProcedureReturn UwHdrFilter : EndIf
  For i = 1 To 2
    If i = 1 : f = "scale=out_transfer=bt709:out_primaries=bt709:out_color_matrix=bt709:out_range=tv:intent=perceptual"
    Else : f = "zscale=t=linear:npl=100,format=gbrpf32le,zscale=p=bt709,tonemap=tonemap=hable:desat=0,zscale=t=bt709:m=bt709:r=tv" : EndIf
    If UwLaufen(UwProgramm("ffmpeg"), "-nostdin -v error -f lavfi -i color=white:s=64x64:d=0.1 -vf format=yuv420p10le,setparams=color_primaries=bt2020:color_trc=smpte2084:colorspace=bt2020nc:range=tv," + f + ",format=yuv420p -f null -", 0, 0, 0, 0, @aus, @fehler, 15000) = 0
      UwHdrFilter = f : ProcedureReturn f
    EndIf
  Next
  UwHdrFilter = "" : ProcedureReturn ""
EndProcedure

; --- Ein Stück umwandeln (im Auftrags-Thread) -----------------------------------------------------------------------------------------
Procedure.i UwVeroeffentlichen(*a.Auftrag, tmp.s, name.s, quelle.s)
  Protected e, i, ziel.s, st.SysStat
  If SysInfo(quelle, @st) : SetFileDate(tmp, #PB_Date_Modified, SysOrtszeit(st\MSek)) : EndIf       ; Fotos bleiben nach Datum sortiert
  For i = 1 To 50
    ziel = AuftragVerbinden(*a\ZielOrdner, name)
    e = SysUmbenennenOhneUeberschreiben(tmp, ziel)
    If e <> #SYS_EEXIST : Break : EndIf
    name = AuftragFreierName(*a\ZielOrdner, name)
  Next
  If e : JournalWegwerfen(tmp) : Else : JournalAustragen(tmp) : EndIf
  If e : AuftragProblem(*a, SysFehlerText(e) + ": " + ziel) : ProcedureReturn #False : EndIf
  ProcedureReturn #True
EndProcedure

Procedure.s UwZwischen(*a.Auftrag, *fd.Integer)            ; leere Zwischendatei im Ziel, im Journal vermerkt; "" = geht nicht
  Protected tmp.s = AuftragVerbinden(*a\ZielOrdner, SysZwischenName()), fd = SysAnlegenExklusiv(tmp)
  If fd < 0 : AuftragProblem(*a, "Ziel nicht beschreibbar (" + SysFehlerText(SysErrno()) + "): " + *a\ZielOrdner) : ProcedureReturn "" : EndIf
  JournalEintragen(tmp, fd) : *fd\i = fd
  ProcedureReturn tmp
EndProcedure

Procedure UwWegwerfen(tmp.s) : JournalWegwerfen(tmp) : EndProcedure

Procedure.i UwBild(*a.Auftrag, quelle.s, *o.UwOptionen)
  Protected *p, n, fehler.String, tmp.s, fd, e
  If UwBildWandeln = 0 : ProcedureReturn #False : EndIf
  *p = UwBildWandeln(quelle, *o\BildFormat, *o\BildKante, *o\BildGuete, @n, @fehler)
  If *p = 0 : AuftragProblem(*a, PfadName(quelle) + ": " + fehler\s) : ProcedureReturn #False : EndIf
  tmp = UwZwischen(*a, @fd) : If tmp = "" : FreeMemory(*p) : ProcedureReturn #False : EndIf
  If Not SysAllesSchreiben(fd, *p, n) Or SysFsync(fd) <> 0 : e = MaxI(1, SysErrno()) : EndIf
  SysClose(fd) : FreeMemory(*p)
  If e : UwWegwerfen(tmp) : AuftragProblem(*a, PfadName(quelle) + ": " + SysFehlerText(e)) : ProcedureReturn #False : EndIf
  ProcedureReturn UwVeroeffentlichen(*a, tmp, GetFilePart(quelle, #PB_FileSystem_NoExtension) + "." + *o\BildFormat, quelle)
EndProcedure

Procedure.s UwLetzteZeile(t.s)                             ; ffmpeg meldet auf Englisch: das Wichtigste übersetzt
  Protected i
  If FindString(t, "No space left") : ProcedureReturn "Am Ziel ist kein Platz mehr." : EndIf
  If FindString(t, "Unknown encoder") : ProcedureReturn "Diesem ffmpeg fehlt der Kodierer für H.264 (libx264) oder AAC." : EndIf
  For i = CountString(t, #LF$) + 1 To 1 Step -1 : If Trim(StringField(t, i, #LF$)) <> "" : ProcedureReturn Trim(StringField(t, i, #LF$)) : EndIf : Next
  ProcedureReturn "unbekannter Fehler"
EndProcedure

Procedure.i UwFilm(*a.Auftrag, quelle.s, *f.UwFilm, *o.UwOptionen)
  Protected args.s, tmp.s, fd, code, aus.String, fehler.String, neu.UwFilm, ton, stufe, gesamt.d, messen.q, NewMap laut.d(), hdr.s, von.q = *a\StueckVon, lang.q = *a\StueckLang
  Protected ffmpeg.s = UwProgramm("ffmpeg"), q1.SysStat, q2.SysStat
  If *f\Hdr : hdr = UwHdrSuchen() : If hdr = "" : AuftragProblem(*a, PfadName(quelle) + ": Das ist ein HDR-Film, und dieses ffmpeg kann HDR nicht umrechnen.") : ProcedureReturn #False : EndIf : EndIf
  SysInfo(quelle, @q1)
  ton = UwTonWaehlen(*f)
  If ton And *f\Ton()\Kanaele > 2
    messen = lang / 10
    code = UwLaufen(ffmpeg, "-nostdin -hide_banner -nostats -progress pipe:1 -i " + PfadArg(quelle) + " " + UwMessZeile(*f\Ton()\Index), *a, *f\Dauer, von, messen, @aus, @fehler)
    If code = -2 : ProcedureReturn #False : EndIf
    UwMessLesen(fehler\s, laut()) : UwMischRechnen(laut(), @stufe, @gesamt)          ; nicht messbar: übliche Mischung, Lautstärke bleibt
  EndIf
  tmp = UwZwischen(*a, @fd) : If tmp = "" : ProcedureReturn #False : EndIf
  SysClose(fd)
  args = "-nostdin -v error -nostats -progress pipe:1 -y -i " + PfadArg(quelle) + " -map 0:" + Str(*f\Index)
  If ton : args + " -map 0:" + Str(*f\Ton()\Index) : EndIf
  args + " -map_metadata 0 " + UwBildZeile(*f, *o, hdr)
  If FindString(UwBildZeile(*f, *o, hdr), "-c:v copy") = 0 And AuftragSchonend : args + " -threads 2" : EndIf
  If ton : args + " " + UwTonZeile(*f\Ton(), stufe, gesamt) + IIfS(Bool(*f\Ton()\Sprache <> "" And *f\Ton()\Sprache <> "und"), " -metadata:s:a:0 language=" + PfadArg(*f\Ton()\Sprache), "") : EndIf
  args + " -tag:v avc1 -movflags +faststart -f mp4 " + PfadArg(tmp)
  code = UwLaufen(ffmpeg, args, *a, *f\Dauer, von + messen, lang - messen, @aus, @fehler)
  If code <> 0 Or *a\Abbrechen
    UwWegwerfen(tmp) : If code <> -2 And Not *a\Abbrechen : AuftragProblem(*a, PfadName(quelle) + ": " + UwLetzteZeile(fehler\s)) : EndIf
    ProcedureReturn #False
  EndIf
  ; Erst prüfen, dann den richtigen Namen geben
  If Not UwFilmPruefen(tmp, @neu) Or neu\Codec <> "h264" Or Bool(ListSize(neu\Ton()) > 0) <> ton
    UwWegwerfen(tmp) : AuftragProblem(*a, PfadName(quelle) + ": Das Ergebnis ist nicht in Ordnung und wurde verworfen.") : ProcedureReturn #False
  EndIf
  If *f\Dauer > 0 And Abs(neu\Dauer - *f\Dauer) > 2
    UwWegwerfen(tmp) : AuftragProblem(*a, PfadName(quelle) + ": Das Ergebnis dauert " + Str(neu\Dauer) + " statt " + Str(*f\Dauer) + " Sekunden und wurde verworfen. Ist das Original beschädigt?") : ProcedureReturn #False
  EndIf
  If Not SysInfo(quelle, @q2) Or q1\Groesse <> q2\Groesse Or q1\MSek <> q2\MSek Or q1\MNano <> q2\MNano Or q1\Ino <> q2\Ino Or q1\Dev <> q2\Dev
    UwWegwerfen(tmp) : AuftragProblem(*a, "Das Original hat sich beim Umwandeln geändert – nicht übernommen: " + quelle) : ProcedureReturn #False
  EndIf
  fd = SysOeffnenLesen(tmp) : If fd >= 0 : SysFsync(fd) : SysClose(fd) : EndIf
  ProcedureReturn UwVeroeffentlichen(*a, tmp, GetFilePart(quelle, #PB_FileSystem_NoExtension) + ".mp4", quelle)
EndProcedure

; Der ganze Auftrag. Fortschritt läuft in Millisekunden Spielzeit statt in Bytes (*a\Zeit = #True).
Procedure UwAuftrag(*a.Auftrag)
  Protected o.UwOptionen, art, wach, ok, NewMap film.UwFilm(), nr
  UwOptionenLesen(*a\Optionen, @o)
  *a\Zeit = #True
  If FileSize(*a\ZielOrdner) <> -2 And SysMkdir(*a\ZielOrdner, $1ED) <> 0 : AuftragProblem(*a, "Der Zielordner lässt sich nicht anlegen: " + *a\ZielOrdner) : ProcedureReturn : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS                 ; der Mac darf währenddessen nicht einschlafen; endet spätestens mit dem Programm
    wach = RunProgram("/usr/bin/caffeinate", "-i -w " + Str(SysGetpid()), "", #PB_Program_Open | #PB_Program_Hide)
  CompilerEndIf
  ForEach *a\Quellen()                                      ; vorher alles ansehen: Dauer für den Fortschritt
    If *a\Abbrechen : Break : EndIf
    art = UwArtVon(*a\Quellen())
    If art = #Uw_Nichts Or (o\Was = 1 And art <> #Uw_Bild) Or (o\Was = 2 And art <> #Uw_Film) : DeleteElement(*a\Quellen()) : Continue : EndIf
    *a\DateienGesamt + 1
    If art = #Uw_Bild : *a\BytesGesamt + #Uw_BildGewicht : Continue : EndIf
    If Not UwFilmPruefen(*a\Quellen(), @film(*a\Quellen())) : DeleteMapElement(film(), *a\Quellen()) : AuftragProblem(*a, "Kein lesbarer Film: " + PfadName(*a\Quellen())) : DeleteElement(*a\Quellen()) : *a\DateienGesamt - 1 : Continue : EndIf
    *a\BytesGesamt + MaxI(1000, Int(film(*a\Quellen())\Dauer * 1000))
  Next
  ForEach *a\Quellen()
    If *a\Abbrechen : Break : EndIf
    nr + 1 : *a\Nummer = nr
    AuftragAktuell(*a, *a\Quellen()) : *a\StueckVon = *a\BytesFertig
    If UwArtVon(*a\Quellen()) = #Uw_Bild
      *a\StueckLang = #Uw_BildGewicht : ok = UwBild(*a, *a\Quellen(), @o)
    Else
      *a\StueckLang = MaxI(1000, Int(film(*a\Quellen())\Dauer * 1000)) : ok = UwFilm(*a, *a\Quellen(), @film(*a\Quellen()), @o)
    EndIf
    If *a\Abbrechen : Break : EndIf
    If ok : *a\DateienFertig + 1 : EndIf
    *a\BytesFertig = *a\StueckVon + *a\StueckLang
    AuftragMelden(*a, #True)
  Next
  If wach : KillProgram(wach) : CloseProgram(wach) : EndIf
EndProcedure
AuftragUmwandeln = @UwAuftrag()
