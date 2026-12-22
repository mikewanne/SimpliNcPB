; umwandeln.pbi – Knopf und Fenster „Umwandeln“ (Claude, 22.12.2026). Die Arbeit macht kern/umwandeln.pbi als Auftrag.
; Das Fenster zeigt je Datei, was sie jetzt ist und was daraus wird; die Dateien liest ein Hintergrundfaden, das Fenster bleibt bedienbar.
; Braucht dialoge, aktionen, kontext und die Prozeduren des Hauptprogramms (Seite, SeiteSichtbar, FensterName).
EnableExplicit

Enumeration UwGadgets 850
  #UG_Was
  #UG_RahmenBild
  #UG_RahmenFilm
  #UG_BildFormat
  #UG_BildGroesse
  #UG_BildKante
  #UG_BildPixel
  #UG_BildGuete
  #UG_FilmHoehe
  #UG_FilmGuete
  #UG_FilmPasst
  #UG_FilmText
  #UG_Installieren
  #UG_Pruefen
  #UG_Liste
  #UG_Ziel
  #UG_T1
  #UG_T2
  #UG_T3
  #UG_T4
  #UG_T5
  #UG_T6
EndEnumeration

Structure UwZeile
  Pfad.s
  Art.i
  Fertig.i
  Ok.i
  B.i
  H.i
  Text.s
  F.UwFilm
EndStructure

Structure UwInfo                     ; gehört dem Faden; das Fenster setzt am Ende nur Halt
  N.i
  Array Z.UwZeile(0)
  Mutex.i
  Halt.i
  FilmeAb.i                          ; #True = ffprobe ist da, Filme lesen
EndStructure

Global UwAntwort.s                   ; Selbsttest: "start" oder "nein" statt Fenster
Global UwZielFest.s                  ; Selbsttest: Zielordner
Global UwStandAktiv = -1, UwStandCursor, UwStandZahl, UwStandPfad.s

Procedure UwInfoFaden(*i.UwInfo)
  Protected n, was, pfad.s, b.i, h.i, ok, f.UwFilm, text.s, offen
  Repeat
    offen = 0
    For n = 0 To *i\N - 1
      If *i\Halt : Break : EndIf
      LockMutex(*i\Mutex) : was = *i\Z(n)\Art : pfad = *i\Z(n)\Pfad : ok = *i\Z(n)\Fertig : UnlockMutex(*i\Mutex)
      If ok : Continue : EndIf
      If was = #Uw_Film And Not *i\FilmeAb : offen + 1 : Continue : EndIf
      If was = #Uw_Bild
        ok = BildMasse(pfad, @b, @h) : text = IIfS(ok, Str(b) + "×" + Str(h) + " · " + UCase(GetExtensionPart(pfad)), "nicht lesbar")
      Else
        ok = UwFilmPruefen(pfad, @f) : text = IIfS(ok, UwFilmText(@f), "nicht lesbar") : b = f\B : h = f\H
      EndIf
      LockMutex(*i\Mutex)
      *i\Z(n)\Ok = ok : *i\Z(n)\B = b : *i\Z(n)\H = h : *i\Z(n)\Text = text : If was = #Uw_Film : CopyStructure(@f, @*i\Z(n)\F, UwFilm) : EndIf
      *i\Z(n)\Fertig = #True
      UnlockMutex(*i\Mutex)
    Next
    Delay(60)
  Until *i\Halt
  FreeMutex(*i\Mutex) : FreeStructure(*i)
EndProcedure

Procedure.s UwDanach(*z.UwZeile, *o.UwOptionen, bereit.i)
  Protected b, h, f.d = 1, t.s
  If (*o\Was = 1 And *z\Art <> #Uw_Bild) Or (*o\Was = 2 And *z\Art <> #Uw_Film) : ProcedureReturn "bleibt, wie es ist" : EndIf
  If *z\Art = #Uw_Film And Not bereit : ProcedureReturn "braucht ffmpeg" : EndIf
  If Not *z\Fertig : ProcedureReturn "…" : EndIf
  If Not *z\Ok : ProcedureReturn "wird übersprungen" : EndIf
  If *z\Art = #Uw_Bild
    b = *z\B : h = *z\H : If *o\BildKante And *o\BildKante < MaxI(b, h) : f = *o\BildKante / MaxI(b, h) : EndIf
    ProcedureReturn Str(MaxI(1, Int(b * f + 0.5))) + "×" + Str(MaxI(1, Int(h * f + 0.5))) + " · " + UCase(*o\BildFormat)
  EndIf
  UwFilmMasse(*z\B, *z\H, *o\FilmHoehe, @b, @h)
  If *o\FilmUmpacken And UwFilmPasst(@*z\F, *o\FilmHoehe) : t = "Bild bleibt, Ton " : Else : t = Str(b) + "×" + Str(h) + " · " : EndIf
  ProcedureReturn t + IIfS(Bool(ListSize(*z\F\Ton()) > 0), "Stereo", "ohne Ton")
EndProcedure

Procedure.s UwZaehlText(bilder.i, filme.i)
  Protected t.s
  If bilder : t = Str(bilder) + IIfS(Bool(bilder = 1), " Bild", " Bilder") : EndIf
  If filme : t + IIfS(Bool(bilder > 0), " und ", "") + Str(filme) + IIfS(Bool(filme = 1), " Video", " Videos") : EndIf
  ProcedureReturn t
EndProcedure

; --- ffmpeg nachrüsten: der Befehl läuft sichtbar im Terminal, nie unsichtbar -------------------------------------------------------------
Procedure.s UwInstallBefehl()
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If FileSize("/opt/homebrew/bin/brew") > 0 : ProcedureReturn "/opt/homebrew/bin/brew install ffmpeg" : EndIf
    If FileSize("/usr/local/bin/brew") > 0 : ProcedureReturn "/usr/local/bin/brew install ffmpeg" : EndIf
  CompilerElse
    If FileSize("/usr/bin/apt") > 0 : ProcedureReturn "sudo apt install ffmpeg" : EndIf
    If FileSize("/usr/bin/dnf") > 0 : ProcedureReturn "sudo dnf install ffmpeg" : EndIf
    If FileSize("/usr/bin/pacman") > 0 : ProcedureReturn "sudo pacman -S ffmpeg" : EndIf
    If FileSize("/usr/bin/zypper") > 0 : ProcedureReturn "sudo zypper install ffmpeg" : EndIf
  CompilerEndIf
  ProcedureReturn ""
EndProcedure

Procedure UwInstallieren()
  Protected b.s = UwInstallBefehl(), f, p.s = GetTemporaryDirectory() + "simplinc-pb-ffmpeg-" + Hex(Random($7FFFFFFF)) + ".command", i, t.s
  If b = ""
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
      ; MessageRequester statt DialogWahl: Das Fenster „Umwandeln“ belegt #D_Fenster schon
      If MessageRequester("ffmpeg installieren", "Auf dem Mac kommt ffmpeg am einfachsten über Homebrew, und das fehlt hier noch. Auf brew.sh steht der eine Befehl dafür. Danach hier noch einmal auf „ffmpeg installieren“ klicken." + #LF$ + #LF$ + "Seite brew.sh jetzt öffnen?", #PB_MessageRequester_YesNo) = #PB_MessageRequester_Yes : RunProgram("/usr/bin/open", "https://brew.sh", "") : EndIf
    CompilerElse
      MessageRequester("ffmpeg installieren", "Bitte das Paket „ffmpeg“ über die Softwareverwaltung deines Systems installieren und danach „Erneut prüfen“ wählen.")
    CompilerEndIf
    ProcedureReturn
  EndIf
  f = CreateFile(#PB_Any, p) : If f = 0 : ProcedureReturn : EndIf
  WriteString(f, ~"#!/bin/bash\nrm -f \"$0\"\necho \"SimpliNC installiert ffmpeg mit diesem Befehl:\"\necho \"  " + b + ~"\"\necho\n" + b + ~"\necho\necho \"Fertig? Dann in SimpliNC auf „Erneut prüfen“ klicken.\"\nread -r -p \"Eingabetaste schließt dieses Fenster. \"\n", #PB_UTF8)
  CloseFile(f)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    f = RunProgram("/bin/chmod", "700 " + PfadArg(p), "", #PB_Program_Open) : If f : WaitProgram(f, 2000) : CloseProgram(f) : EndIf
    RunProgram("/usr/bin/open", "-a Terminal " + PfadArg(p), "")
  CompilerElse
    For i = 1 To 5
      t = StringField("gnome-terminal --|konsole -e|xfce4-terminal -x|x-terminal-emulator -e|xterm -e", i, "|")
      If FileSize("/usr/bin/" + StringField(t, 1, " ")) > 0 : RunProgram("/usr/bin/" + StringField(t, 1, " "), StringField(t, 2, " ") + " bash " + PfadArg(p), "") : Break : EndIf
    Next
  CompilerEndIf
EndProcedure

; --- Fenster --------------------------------------------------------------------------------------------------------------------------------
Procedure UwWahlLesen(*o.UwOptionen)
  *o\Was = GetGadgetState(#UG_Was)
  *o\BildFormat = IIfS(Bool(GetGadgetState(#UG_BildFormat) = 1), "png", "jpg")
  Select GetGadgetState(#UG_BildGroesse) : Case 0 : *o\BildKante = 0 : Case 1 : *o\BildKante = 1920 : Case 2 : *o\BildKante = 1280 : Default : *o\BildKante = Val(GetGadgetText(#UG_BildKante)) : EndSelect
  *o\BildGuete = GetGadgetState(#UG_BildGuete)
  *o\FilmHoehe = Val(StringField("1080|720|480", GetGadgetState(#UG_FilmHoehe) + 1, "|"))
  *o\FilmGuete = GetGadgetState(#UG_FilmGuete) : *o\FilmUmpacken = Bool(GetGadgetState(#UG_FilmPasst) <> 0)
  UwPruefen(*o)
EndProcedure

Procedure UwText(g.i, x.i, y.i, t.s) : TextGadget(g, x, y + IIfI(Bool(#PB_Compiler_OS = #PB_OS_MacOS), 4, 6), 78, 20, t) : EndProcedure

; Zeigt das Fenster. *o wird gelesen und geändert, ziel() sind die Vorschläge, *ziel\s das Ergebnis. #True = umwandeln
Procedure.i UwFenster(List q.s(), *o.UwOptionen, List ziel.s(), List zielText.s(), *ziel.String)
  Protected *i.UwInfo = AllocateStructure(UwInfo), g, n, bilder, filme, ok = #False, bereit = UwFilmBereit(), neu = #True, i, t.s, m, wahlZiel, x, breite = 700, offen, zeigen, dran
  *i\N = ListSize(q()) : ReDim *i\Z(*i\N) : *i\Mutex = CreateMutex() : *i\FilmeAb = bereit
  ForEach q()
    *i\Z(n)\Pfad = q() : *i\Z(n)\Art = UwArtVon(q()) : *i\Z(n)\F\Index = -1 : If *i\Z(n)\Art = #Uw_Bild : bilder + 1 : Else : filme + 1 : EndIf
    n + 1
  Next
  CreateThread(@UwInfoFaden(), *i)
  DialogOeffnen("Umwandeln", breite, 560)
  TextGadget(#D_Text, 16, 17, 330, 20, UwZaehlText(bilder, filme) + " markiert")
  ComboBoxGadget(#UG_Was, breite - 236, 12, 220, 28)
  AddGadgetItem(#UG_Was, -1, "Bilder und Videos") : AddGadgetItem(#UG_Was, -1, "Nur Bilder") : AddGadgetItem(#UG_Was, -1, "Nur Videos")
  If bilder = 0 : *o\Was = 2 : ElseIf filme = 0 : *o\Was = 1 : EndIf
  SetGadgetState(#UG_Was, *o\Was) : DisableGadget(#UG_Was, Bool(bilder = 0 Or filme = 0))

  FrameGadget(#UG_RahmenBild, 16, 48, 326, 168, "Bilder")
  UwText(#UG_T1, 28, 74, "Format") : ComboBoxGadget(#UG_BildFormat, 106, 72, 224, 28)
  AddGadgetItem(#UG_BildFormat, -1, "JPG – für Fotos") : AddGadgetItem(#UG_BildFormat, -1, "PNG – ohne Verlust, größer") : SetGadgetState(#UG_BildFormat, Bool(*o\BildFormat = "png"))
  UwText(#UG_T2, 28, 108, "Größe") : ComboBoxGadget(#UG_BildGroesse, 106, 106, 224, 28)
  AddGadgetItem(#UG_BildGroesse, -1, "Original") : AddGadgetItem(#UG_BildGroesse, -1, "Full HD (1920 Pixel)") : AddGadgetItem(#UG_BildGroesse, -1, "Klein (1280 Pixel)") : AddGadgetItem(#UG_BildGroesse, -1, "Eigene längste Seite")
  Select *o\BildKante : Case 0 : i = 0 : Case 1920 : i = 1 : Case 1280 : i = 2 : Default : i = 3 : EndSelect
  SetGadgetState(#UG_BildGroesse, i)
  StringGadget(#UG_BildKante, 106, 140, 70, 24, Str(IIfI(Bool(*o\BildKante > 0), *o\BildKante, 2560)), #PB_String_Numeric) : TextGadget(#UG_BildPixel, 182, 144, 140, 20, "Pixel")
  UwText(#UG_T3, 28, 174, "Qualität") : ComboBoxGadget(#UG_BildGuete, 106, 172, 224, 28)
  AddGadgetItem(#UG_BildGuete, -1, "Hoch") : AddGadgetItem(#UG_BildGuete, -1, "Mittel") : AddGadgetItem(#UG_BildGuete, -1, "Kleine Datei") : SetGadgetState(#UG_BildGuete, *o\BildGuete)

  x = 358
  FrameGadget(#UG_RahmenFilm, x, 48, 326, 168, "Videos – MP4 für Apple TV und Handy")
  UwText(#UG_T4, x + 12, 74, "Größe") : ComboBoxGadget(#UG_FilmHoehe, x + 90, 72, 224, 28)
  AddGadgetItem(#UG_FilmHoehe, -1, "Groß – Full HD (1080p)") : AddGadgetItem(#UG_FilmHoehe, -1, "Mittel – HD (720p)") : AddGadgetItem(#UG_FilmHoehe, -1, "Klein (480p)")
  SetGadgetState(#UG_FilmHoehe, IIfI(Bool(*o\FilmHoehe = 1080), 0, IIfI(Bool(*o\FilmHoehe = 720), 1, 2)))
  UwText(#UG_T5, x + 12, 108, "Qualität") : ComboBoxGadget(#UG_FilmGuete, x + 90, 106, 224, 28)
  AddGadgetItem(#UG_FilmGuete, -1, "Hoch") : AddGadgetItem(#UG_FilmGuete, -1, "Mittel") : AddGadgetItem(#UG_FilmGuete, -1, "Kleine Datei") : SetGadgetState(#UG_FilmGuete, *o\FilmGuete)
  CheckBoxGadget(#UG_FilmPasst, x + 12, 140, 304, 22, "Passende Videos nicht neu rechnen") : SetGadgetState(#UG_FilmPasst, *o\FilmUmpacken)
  GadgetToolTip(#UG_FilmPasst, EinstUmbruch("Passt das Bild schon, wird es unverändert übernommen: geht in Sekunden und ohne Verlust."))
  TextGadget(#UG_FilmText, x + 12, 168, 304, 40, "Ton immer Stereo. Bei Dolby und DTS wird die Sprache automatisch angehoben.")
  ButtonGadget(#UG_Installieren, x + 12, 176, 160, 28, "ffmpeg installieren …") : ButtonGadget(#UG_Pruefen, x + 180, 176, 134, 28, "Erneut prüfen")

  ListIconGadget(#UG_Liste, 16, 228, breite - 32, 222, "Datei", 196, #PB_ListIcon_FullRowSelect)
  AddGadgetColumn(#UG_Liste, 1, "Jetzt", 306) : AddGadgetColumn(#UG_Liste, 2, "Danach", 142)
  For n = 0 To *i\N - 1 : AddGadgetItem(#UG_Liste, -1, PfadName(*i\Z(n)\Pfad)) : Next
  UwText(#UG_T6, 16, 462, "Ziel") : ComboBoxGadget(#UG_Ziel, 66, 460, breite - 82, 28)
  ForEach zielText() : AddGadgetItem(#UG_Ziel, -1, zielText()) : Next : AddGadgetItem(#UG_Ziel, -1, "Anderen Ordner wählen …") : SetGadgetState(#UG_Ziel, 0)
  TextGadget(#D_Hinweis, 16, 498, breite - 32, 18, "Die Originale bleiben unverändert. Gibt es den Namen schon, wird durchnummeriert.")
  ButtonGadget(#D_Abbrechen, breite - 256, 522, 110, 28, "Abbrechen") : ButtonGadget(#D_Ok, breite - 136, 522, 120, 28, "Umwandeln", #PB_Button_Default)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Return, 1) : AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Escape, 2)
  AddWindowTimer(#D_Fenster, 1, 150)
  Dim gezeigt.i(*i\N)
  Repeat
    If neu
      UwWahlLesen(*o)
      m = Bool(*o\Was <> 2 And bilder > 0)
      DisableGadget(#UG_BildFormat, Bool(Not m)) : DisableGadget(#UG_BildGroesse, Bool(Not m)) : DisableGadget(#UG_BildGuete, Bool(Not m Or *o\BildFormat = "png")) : DisableGadget(#UG_BildKante, Bool(Not m))
      HideGadget(#UG_BildKante, Bool(GetGadgetState(#UG_BildGroesse) <> 3)) : HideGadget(#UG_BildPixel, Bool(GetGadgetState(#UG_BildGroesse) <> 3))
      m = Bool(*o\Was <> 1 And filme > 0)
      DisableGadget(#UG_FilmHoehe, Bool(Not m Or Not bereit)) : DisableGadget(#UG_FilmGuete, Bool(Not m Or Not bereit)) : DisableGadget(#UG_FilmPasst, Bool(Not m Or Not bereit))
      HideGadget(#UG_Installieren, Bool(bereit Or filme = 0)) : HideGadget(#UG_Pruefen, Bool(bereit Or filme = 0)) : HideGadget(#UG_FilmText, Bool(Not bereit And filme > 0))
      SetGadgetText(#D_Hinweis, IIfS(Bool(Not bereit And filme > 0), "Für Videos fehlt auf diesem Rechner das kostenlose Programm ffmpeg.", "Die Originale bleiben unverändert. Gibt es den Namen schon, wird durchnummeriert."))
      dran = IIfI(Bool(*o\Was <> 2), bilder, 0) + IIfI(Bool(*o\Was <> 1 And bereit), filme, 0)
      DisableGadget(#D_Ok, Bool(dran = 0))
      For n = 0 To *i\N - 1 : gezeigt(n) = #False : Next
    EndIf
    For n = 0 To *i\N - 1
      If gezeigt(n) = 2 : Continue : EndIf
      LockMutex(*i\Mutex)
      zeigen = IIfI(*i\Z(n)\Fertig, 2, 1)
      If gezeigt(n) <> zeigen
        gezeigt(n) = zeigen : SetGadgetItemText(#UG_Liste, n, *i\Z(n)\Text, 1) : SetGadgetItemText(#UG_Liste, n, UwDanach(@*i\Z(n), *o, bereit), 2)
      EndIf
      UnlockMutex(*i\Mutex)
    Next
    neu = #False
    g = DialogWarten()
    Select g
      Case -1, #D_Abbrechen : Break
      Case #UG_Was, #UG_BildFormat, #UG_BildGroesse, #UG_BildKante, #UG_BildGuete, #UG_FilmHoehe, #UG_FilmGuete, #UG_FilmPasst
        If g <> #UG_BildKante Or EventType() = #PB_EventType_Change : neu = #True : EndIf
      Case #UG_Installieren : UwInstallieren()
      Case #UG_Pruefen : bereit = UwFilmBereit() : *i\FilmeAb = bereit : UwHdrFilter = "?" : neu = #True
        If Not bereit : SetGadgetText(#D_Hinweis, "ffmpeg ist noch nicht da.") : EndIf
      Case #UG_Ziel
        If GetGadgetState(#UG_Ziel) = ListSize(ziel())
          t = PathRequester("Wohin mit den umgewandelten Dateien?", *ziel\s)
          If t <> "" And FileSize(t) = -2
            LastElement(ziel()) : AddElement(ziel()) : ziel() = PfadNormal(t) : AddGadgetItem(#UG_Ziel, ListSize(ziel()) - 1, PfadAnzeige(PfadNormal(t), GetHomeDirectory())) : wahlZiel = ListSize(ziel()) - 1
          EndIf
          SetGadgetState(#UG_Ziel, wahlZiel)
        EndIf
        wahlZiel = GetGadgetState(#UG_Ziel)
      Case #D_Ok
        If dran > 0 : ok = #True : Break : EndIf
    EndSelect
  ForEver
  If ok : UwWahlLesen(*o) : If Not bereit : *o\Was = 1 : EndIf : SelectElement(ziel(), wahlZiel) : *ziel\s = ziel() : EndIf
  RemoveWindowTimer(#D_Fenster, 1)
  *i\Halt = #True                                          ; der Faden räumt selbst auf
  DialogSchliessen()
  ProcedureReturn ok
EndProcedure

; Markierte Einträge umwandeln (Knopf, Menü, Rechtsklick)
Procedure UwStarten(List alle.s())
  Protected NewList q.s(), NewList ziel.s(), NewList text.s(), o.UwOptionen, z.String, ordner, archiv, i, eltern.s, *a.Auftrag, ok
  ForEach alle()
    If ArcIst(alle()) : archiv + 1 : Continue : EndIf
    If FileSize(alle()) = -2 : ordner + 1 : Continue : EndIf
    If UwArtVon(alle()) : AddElement(q()) : q() = alle() : EndIf
  Next
  If ListSize(q()) = 0
    MeldungZeigen(IIfS(Bool(archiv > 0), "Aus einem Archiv bitte erst herauskopieren, dann umwandeln.", IIfS(Bool(ordner > 0), "Bitte die Bilder und Videos selbst markieren, nicht ihren Ordner.", "Zum Umwandeln erst Bilder oder Videos markieren.")), 5000) : AktionTitel()
    ProcedureReturn
  EndIf
  FirstElement(q()) : eltern = PfadNormal(PfadEltern(q()))
  For i = 0 To 2
    If i <> Aktiv And SeiteSichtbar(i) And Not ArcIst(Seite(i)\Pfad) And PfadNormal(Seite(i)\Pfad) <> eltern And FileSize(Seite(i)\Pfad) = -2
      AddElement(ziel()) : ziel() = PfadNormal(Seite(i)\Pfad) : AddElement(text()) : text() = FensterName(i) + ": " + PfadAnzeige(ziel(), GetHomeDirectory())
      If i = ZielSeite(Aktiv) : MoveElement(ziel(), #PB_List_First) : MoveElement(text(), #PB_List_First) : LastElement(ziel()) : LastElement(text()) : EndIf
    EndIf
  Next
  LastElement(ziel()) : LastElement(text())
  AddElement(ziel()) : ziel() = PfadVerbinden(eltern, "Umgewandelt") : AddElement(text()) : text() = "Ordner „Umgewandelt“ neben den Originalen"
  UwOptionenLesen(Einst\UwWahl, @o)
  FirstElement(ziel()) : z\s = ziel()
  If UwAntwort <> "" : ok = Bool(UwAntwort = "start") : If UwZielFest <> "" : z\s = UwZielFest : EndIf
  Else : DialogOffen = #True : ok = UwFenster(q(), @o, ziel(), text(), @z) : DialogOffen = #False : EndIf
  If Not ok : ProcedureReturn : EndIf
  Einst\UwWahl = UwOptionenText(@o) : Speichern()
  *a = AuftragNeu(#Art_Umwandeln, z\s, q())
  *a\Optionen = Einst\UwWahl
  ClearMap(Seite(Aktiv)\Korb()) : ListeZeichnen(@Seite(Aktiv))
  AuftraegeStarten()
EndProcedure

Procedure AktionUmwandeln()
  Protected NewList q.s()
  If AktionAuswahl(q()) = 0 : MeldungZeigen("Zum Umwandeln erst Bilder oder Videos markieren.", 4000) : AktionTitel() : ProcedureReturn : EndIf
  UwStarten(q())
EndProcedure

; Knopf nur aktiv, wenn etwas Passendes markiert ist (sonst: unter dem Cursor steht). Läuft nach jedem Ereignis, rechnet nur bei Änderungen.
Procedure UwKnopfPflegen()
  Protected *l.Liste = @Seite(Aktiv), da = #False
  If Not Einst\UwKnopf Or (UwStandAktiv = Aktiv And UwStandCursor = *l\Cursor And UwStandZahl = MapSize(*l\Korb()) + *l\Anzahl * 100000 And UwStandPfad = *l\Pfad) : ProcedureReturn : EndIf
  UwStandAktiv = Aktiv : UwStandCursor = *l\Cursor : UwStandZahl = MapSize(*l\Korb()) + *l\Anzahl * 100000 : UwStandPfad = *l\Pfad
  If MapSize(*l\Korb())
    ForEach *l\Korb() : If UwArtVon(MapKey(*l\Korb())) : da = #True : Break : EndIf : Next
  ElseIf *l\Cursor >= 0 And *l\Cursor < *l\Anzahl And *l\Zeile(*l\Cursor)\Typ <> #Typ_Ordner And *l\Zeile(*l\Cursor)\Typ <> #Typ_Hoch
    da = Bool(UwArtVon(*l\Zeile(*l\Cursor)\Name) <> 0)
  EndIf
  KnopfSperren(#G_Umwandeln, Bool(Not da))
EndProcedure
