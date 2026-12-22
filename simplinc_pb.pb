; SimpliNC PB – Zweispalten-Dateimanager in PureBasic (Claude, 20.12.2026)
; Vorbild: SimpliNC 0.5.38 (Python/Qt). Plan: PLAN.md, Stand: UEBERGABE.md. Bauen: ./build.sh
; Ziel: genauer Ersatz für SimpliNC (nur macOS). Dateiaktionen laufen im Hintergrund (src/kern/auftraege.pbi).
EnableExplicit

#VERSION$ = "0.4.16"
#APPNAME$ = "SimpliNC PB"

XIncludeFile "src/werkzeugkasten.pbi"
XIncludeFile "src/kern/pfade.pbi"
XIncludeFile "src/kern/format.pbi"
XIncludeFile "src/kern/eintraege.pbi"
XIncludeFile "src/kern/anordnung.pbi"
XIncludeFile "src/kern/einstellungen.pbi"
XIncludeFile "src/kern/orte.pbi"
XIncludeFile "src/kern/leser.pbi"
XIncludeFile "src/kern/cache.pbi"
XIncludeFile "src/plattform/posix.pbi"
XIncludeFile "src/kern/auftraege.pbi"
XIncludeFile "src/kern/beobachter.pbi"
XIncludeFile "src/plattform/mac.pbi"
XIncludeFile "src/ui/thema.pbi"
XIncludeFile "src/ui/liste.pbi"
XIncludeFile "src/ui/seitenleiste.pbi"
XIncludeFile "src/ui/dialoge.pbi"
XIncludeFile "src/ui/einstellungen_dialog.pbi"

UseZipPacker()
UseLzmaPacker()
UseTarPacker()
UseCRC32Fingerprint()
UsePNGImageEncoder()

Enumeration Fenster
  #Fenster
  #Fenster_Einst
EndEnumeration

Enumeration Gadgets
  #G_Leiste
  #G_Filter
  #G_Frei
  #G_ListeL
  #G_ListeR
  #G_Griff
  #G_Stop
  #G_Kopieren
  #G_Verschieben
  #G_Anfang
  #G_Ende
  #G_Stern
  #G_Auftraege
  #G_Papierkorb
  #G_Zahnrad
  #G_Ansicht
  #G_Info
  #G_Editor
  #G_NeuOrdner
  #G_NeuDatei
  #G_Packen
  #G_Auspacken
  #G_TitelFortschritt
  #G_PfadEingabe
  #G_LeisteGriff
  ; Einstellungsfenster
  #E_Thema
  #E_SchriftName
  #E_SchriftGroesse
  #E_Bequem
  #E_Art
  #E_Groesse
  #E_Datum
  #E_Versteckte
  #E_Leiste
  #E_Auto
  #E_Schliessen
  #E_Hinweis
EndEnumeration

Enumeration Menues
  #M_Haupt
  #M_Kontext
  #M_Sterne
  #M_PfadKontext
  #M_LeisteKontext
EndEnumeration

Enumeration MenuePunkte 100
  #MP_Oeffnen
  #MP_ImFinder
  #MP_PfadKopieren
  #MP_AllesMarkieren
  #MP_MarkAufheben
  #MP_Aktualisieren
  #MP_Versteckte
  #MP_FavoritHinzu
  #MP_Einstellungen
  #MP_Ueber
  #MP_Umbenennen
  #MP_Papierkorb
  #MP_Info
  #MP_Kopieren
  #MP_Verschieben
  #MP_Packen
  #MP_Auspacken
  #MP_Auftraege
  #MP_Terminal
  #MP_PfadEingabeOeffnen
  #MP_PfadDirektKopieren
  #MP_PfadEingabeOk
  #MP_PfadEingabeAbbruch
  #MP_LeisteAktiv
  #MP_LeisteAndere
  #MP_LeisteFinder
  #MP_LeisteAuswerfen
  #MP_LeisteFavUmbenennen
  #MP_LeisteFavWeg
  #MP_LeisteFavHinzu
  #MP_LeisteAktualisieren
  #MP_ServerVerbinden
EndEnumeration
#MP_Favorit = 1000          ; + Index
#MP_FavoritWeg = 2000       ; + Index

Global Einst.Einstellungen
Global Dim Seite.Liste(1)
Global Leiste.Seitenleiste
Global Aktiv.i                    ; 0 links/oben, 1 rechts/unten
Global Anordnung.i = #Anordnung_Neben
Global ManuellAnordnung.i = -1    ; -1 = Automatik, sonst #Anordnung_* (nur für diese Sitzung)
Global Dim Ausstehend.s(1)        ; Cursorname nach dem nächsten Einlesen
#Ereignis_Ausgeworfen = #PB_Event_FirstCustomValue + 40

Structure AuswerfenErgebnis
  Pfad.s
  Name.s
  Ok.i
  Fehler.s
EndStructure

Global GriffZiehen.i, LeisteGriffZiehen.i
Global LetzteLaufwerkSig.s
Global Selbsttest.i, SelbsttestOrdner.s, SelbsttestSchritt.i, SelbsttestFehler.i
Global Beenden.i
Global MitteB.i = 50                  ; Breite des Mittelstegs (Original: groß 50, klein 46; aus = 0)
Global PfadEingabeSeite.i = -1        ; -1 = aus, 0/1 = direkte Pfadeingabe aktiv auf dieser Seite
Global PfadKontextSeite.i = 0         ; Seite des letzten Rechtsklicks auf die Pfadzeile
Global EreignisProtokoll.i = Bool(GetEnvironmentVariable("SIMPLINC_PB_EREIGNISSE") = "1")

#LeisteFilterH = 26
#LeisteFreiH = 22
#UntenKnopfH = 26
#UntenLuecke = 4
MitteB = 46
#GriffB = 7
#LeisteGriffB = 5

; --- Hilfen ----------------------------------------------------------------------------------------------------------
Global FreiText.s
Procedure Titel()
  Protected t.s = #APPNAME$ + " " + #VERSION$
  If Einst\PfadImTitel : t + "  —  " + Seite(Aktiv)\Pfad : EndIf
  If Not Einst\ZeigeFusszeilen And Einst\FreiAnzeige = "title" And FreiText <> "" : t + "  ·  " + FreiText : EndIf
  SetWindowTitle(#Fenster, t)
EndProcedure

Procedure ListenZeichnen()
  ListeZeichnen(@Seite(0))
  ListeZeichnen(@Seite(1))
EndProcedure

Procedure EinstUebernehmenListe()
  LBreiteArt = Einst\BreiteArt : LBreiteGroesse = Einst\BreiteGroesse : LBreiteDatum = Einst\BreiteDatum
  LZeigeArt = Einst\ZeigeArt : LZeigeGroesse = Einst\ZeigeGroesse : LZeigeDatum = Einst\ZeigeDatum
  LBequem = Einst\Bequem : LKompakt = Einst\Kompakt
  LOrdnerHervorheben = Einst\OrdnerHervorheben : LOrdnerFett = Einst\OrdnerFett : LDateienFett = Einst\DateienFett
  LKoepfe = Einst\ZeigeSpaltenkoepfe : LPfadzeile = Einst\ZeigePfadzeilen : LFusszeile = Einst\ZeigeFusszeilen
  AuftragSchonend = Einst\Schonend
  If SchriftLeiste : FreeFont(SchriftLeiste) : SchriftLeiste = 0 : EndIf
  If Einst\SeitenleisteSchrift > 0
    SchriftLeiste = LoadFont(#PB_Any, IIfS(Bool(Einst\SchriftName = ""), "Helvetica Neue", Einst\SchriftName), Einst\SeitenleisteSchrift)
  EndIf
EndProcedure

Procedure EinstAusListe()
  Einst\BreiteArt = LBreiteArt : Einst\BreiteGroesse = LBreiteGroesse : Einst\BreiteDatum = LBreiteDatum
  Einst\PfadLinks = Seite(0)\Pfad : Einst\PfadRechts = Seite(1)\Pfad
  Einst\AktivRechts = Aktiv
  Einst\SortLinksSpalte = Seite(0)\SortSpalte : Einst\SortLinksAuf = Seite(0)\SortAuf
  Einst\SortRechtsSpalte = Seite(1)\SortSpalte : Einst\SortRechtsAuf = Seite(1)\SortAuf
EndProcedure

Procedure Speichern()
  EinstAusListe()
  If GetWindowState(#Fenster) = #PB_Window_Normal
    Einst\FensterX = WindowX(#Fenster) : Einst\FensterY = WindowY(#Fenster)
    Einst\FensterB = WindowWidth(#Fenster) : Einst\FensterH = WindowHeight(#Fenster)
  EndIf
  EinstSpeichern(@Einst)
EndProcedure

Procedure OrteNeu()
  ClearList(Leiste\Orte())
  OrtLaufwerke(Leiste\Orte())
  OrtStandard(Leiste\Orte())
  ForEach Einst\Lesezeichen()
    AddElement(Leiste\Orte())
    Leiste\Orte()\Name = Einst\Lesezeichen()\Name
    Leiste\Orte()\Pfad = Einst\Lesezeichen()\Pfad
    Leiste\Orte()\Gruppe = #Gruppe_Favoriten
  Next
  Leiste\AktuellerPfad = Seite(Aktiv)\Pfad
  LetzteLaufwerkSig = OrtLaufwerkeSignatur()
  LeisteZeichnen(@Leiste)
EndProcedure

; --- Navigation ------------------------------------------------------------------------------------------------------
Global Dim CursorZeigen.i(1)
; zeigen: Die Zeile cursorName nach dem Laden ins Bild holen (neu angelegt, umbenannt). Das automatische Aktualisieren
; ruft mit #False – dort bleibt die Rollposition stehen.
Procedure Gehe(s.i, pfad.s, cursorName.s = "", zeigen.i = #True)
  Protected still.i
  pfad = PfadNormal(pfad)
  If pfad = "" : pfad = "/" : EndIf
  If PfadNormal(Seite(s)\Pfad) <> pfad
    Seite(s)\Filter = ""
    If s = Aktiv : SetGadgetText(#G_Filter, "") : EndIf
    Seite(s)\Oben = 0
    CursorZeigen(s) = #True                        ; neuer Ordner: nach dem Laden Cursorzeile ins Bild holen
  Else
    ; derselbe Ordner, der schon ohne Fehler angezeigt wird: still neu laden (kein „lädt …“, kein Schnappschuss)
    still = Bool(Seite(s)\Fehler = "" And Seite(s)\Pfad <> "")
    If cursorName <> "" And zeigen : CursorZeigen(s) = #True : EndIf
  EndIf
  Seite(s)\Pfad = pfad
  Seite(s)\Laedt = #True
  Seite(s)\LaedtStill = still
  Seite(s)\LaedtSeit = ElapsedMilliseconds()
  Ausstehend(s) = cursorName
  LeserStarten(s, pfad, Einst\ZeigeVersteckte)
  ; Großer/langsamer Ordner bekannt? Schnappschuss sofort zeigen, frisches Lesen ersetzt ihn (nur Anzeige).
  ; Nicht beim stillen Neuladen: Dort steht derselbe Stand schon da, das Übernehmen kostete nur Zeit.
  Protected schnapp.LeseAuftrag
  If Not still And CacheLesen(pfad, schnapp\Eintraege())
    If Not Einst\ZeigeVersteckte
      ForEach schnapp\Eintraege()
        If schnapp\Eintraege()\Versteckt : DeleteElement(schnapp\Eintraege()) : EndIf
      Next
    EndIf
    schnapp\Seite = s : schnapp\Pfad = pfad : schnapp\Nummer = LeserNummer(s)
    ListeUebernehmen(@Seite(s), @schnapp, cursorName)
    If CursorZeigen(s) : ListeCursorZeigen(@Seite(s)) : EndIf
    Seite(s)\Laedt = #True
  EndIf
  If s = Aktiv
    If Not still
      Titel()
      Leiste\AktuellerPfad = pfad
      LeisteZeichnen(@Leiste)
    EndIf
    FreiStarten(pfad)
  EndIf
  If Not still : ListeZeichnen(@Seite(s)) : EndIf
EndProcedure

Procedure Aktualisieren(s.i)
  Protected name.s
  If Seite(s)\Cursor >= 0 And Seite(s)\Cursor < Seite(s)\Anzahl : name = Seite(s)\Zeile(Seite(s)\Cursor)\Name : EndIf
  Gehe(s, Seite(s)\Pfad, name, #False)
EndProcedure

Procedure Hoch(s.i)
  If ListeIstWurzel(@Seite(s)) : ProcedureReturn : EndIf
  Gehe(s, PfadEltern(Seite(s)\Pfad), PfadName(Seite(s)\Pfad))
EndProcedure

Procedure MitStandardprogrammOeffnen(pfad.s)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    RunProgram("/usr/bin/open", PfadArg(pfad), "")
  CompilerElse
    RunProgram("xdg-open", PfadArg(pfad), "")
  CompilerEndIf
EndProcedure

Procedure Oeffnen(s.i)
  Protected *l.Liste = @Seite(s)
  If *l\Cursor < 0 Or *l\Cursor >= *l\Anzahl : ProcedureReturn : EndIf
  Select *l\Zeile(*l\Cursor)\Typ
    Case #Typ_Hoch : Hoch(s)
    Case #Typ_Ordner : Gehe(s, ListeEintragPfad(*l, @*l\Zeile(*l\Cursor)))
    Default
      If Not Selbsttest : MitStandardprogrammOeffnen(ListeEintragPfad(*l, @*l\Zeile(*l\Cursor))) : EndIf
  EndSelect
EndProcedure

Procedure SeiteAktivieren(s.i)
  If s = Aktiv : ProcedureReturn : EndIf
  ClearMap(Seite(Aktiv)\Korb())          ; wie SimpliNC: Korb der verlassenen Seite leeren
  Seite(Aktiv)\Aktiv = #False
  Aktiv = s
  Seite(Aktiv)\Aktiv = #True
  SetGadgetText(#G_Filter, Seite(Aktiv)\Filter)
  SetActiveGadget(Seite(Aktiv)\Gadget)
  Titel()
  Leiste\AktuellerPfad = Seite(Aktiv)\Pfad
  LeisteZeichnen(@Leiste)
  FreiStarten(Seite(Aktiv)\Pfad)
  ListenZeichnen()
EndProcedure

XIncludeFile "src/ui/aktionen.pbi"

; --- Anordnung -------------------------------------------------------------------------------------------------------
Global GrenzSchrift.i, GrenzName.i, GrenzM.i          ; Textbreiten je Schrift gemerkt (nicht bei jedem Ziehen messen)
Procedure.i AnordnungGrenzen(*schmal.Integer, *breit.Integer)
  Protected name, art, gr, dat, panel, leiste, mm
  If GrenzSchrift <> SchriftNormal Or GrenzName = 0
    If StartDrawing(CanvasOutput(#G_ListeL))
      DrawingFont(FontID(SchriftNormal))
      GrenzName = TextWidth("MMMMMMMMMMMMMMMMMM") : GrenzM = TextWidth("M")
      StopDrawing()
      GrenzSchrift = SchriftNormal
    EndIf
  EndIf
  name = Int(GrenzName / Seite(0)\S) : mm = Int(GrenzM / Seite(0)\S)
  art = IIfI(LZeigeArt, LBreiteArt, 0) : gr = IIfI(LZeigeGroesse, LBreiteGroesse, 0) : dat = IIfI(LZeigeDatum, LBreiteDatum, 0)
  panel = name + art + gr + dat + 28
  leiste = IIfI(Einst\ZeigeSeitenleiste, Einst\SeitenleisteBreite, 0)
  *schmal\i = 2 * panel + 72 + leiste
  *breit\i = *schmal\i + MaxI(64, 4 * mm)
EndProcedure

Procedure MitteKnoepfe(x.i, y.i, senkrecht.i, laenge.i)
  ; Reihenfolge wie SimpliNC: Stop · Kopieren · Verschieben | Anfang · Ende | Stern · Aufträge | Papierkorb | Zahnrad · Ansicht
  ; Bei schmalem/niedrigem Fenster schrumpfen erst Abstände, dann Knopfgröße, damit Zahnrad & Ansicht nie abgeschnitten werden.
  Protected Dim g.i(9), i, p, b = 42, h = 40, luecke = 6, abs = 14, rand = 8, dimHaupt, bedarf, rest
  If Einst\KnopfGroesse = "small" : b = 32 : h = 32 : EndIf
  dimHaupt = IIfI(senkrecht, h, b)
  bedarf = 2 * rand + 10 * dimHaupt + 9 * luecke + 4 * abs
  If laenge > 0 And bedarf > laenge
    rand = 4 : luecke = 3 : abs = 6
    bedarf = 2 * rand + 10 * dimHaupt + 9 * luecke + 4 * abs
    If bedarf > laenge
      rand = 2 : luecke = 2 : abs = 4
      rest = laenge - (2 * rand + 9 * luecke + 4 * abs)
      dimHaupt = ClampI(rest / 10, 24, dimHaupt)
      If senkrecht : h = dimHaupt : Else : b = dimHaupt : EndIf
    EndIf
  EndIf
  g(0) = #G_Stop : g(1) = #G_Kopieren : g(2) = #G_Verschieben : g(3) = #G_Anfang : g(4) = #G_Ende
  g(5) = #G_Stern : g(6) = #G_Auftraege : g(7) = #G_Papierkorb : g(8) = #G_Zahnrad : g(9) = #G_Ansicht
  p = rand
  For i = 0 To 9
    If i = 3 Or i = 5 Or i = 7 Or i = 8 : p + abs : EndIf
    HideGadget(g(i), Bool(MitteB = 0))
    If senkrecht
      ResizeGadget(g(i), x + (MitteB - b) / 2, y + p, b, h)
    Else
      ResizeGadget(g(i), x + p, y + (MitteB - h) / 2, b, h)
    EndIf
    p + IIfI(senkrecht, h, b) + luecke
  Next
EndProcedure

Procedure.i StapelObenHoehe(nutzH.i)
  Protected th = Int(nutzH * ClampD(Einst\TeilungHoch, 0.15, 0.85)), bh = nutzH - th
  Protected zH0, zH1, kf0, kf1, bedarfO, bedarfU, minH
  If Einst\HoehenAnpassen And Not GriffZiehen And Not Seite(0)\Laedt And Not Seite(1)\Laedt And Seite(0)\ZeileH > 0 And Seite(1)\ZeileH > 0
    zH0 = MaxI(16, Int(Seite(0)\ZeileH / MaxD(1.0, Seite(0)\S)))
    zH1 = MaxI(16, Int(Seite(1)\ZeileH / MaxD(1.0, Seite(1)\S)))
    kf0 = Int((Seite(0)\PfadH + Seite(0)\KopfH + Seite(0)\FussH) / MaxD(1.0, Seite(0)\S))
    kf1 = Int((Seite(1)\PfadH + Seite(1)\KopfH + Seite(1)\FussH) / MaxD(1.0, Seite(1)\S))
    bedarfO = kf0 + (MaxI(Seite(0)\Anzahl, 1) + 2) * zH0
    bedarfU = kf1 + (MaxI(Seite(1)\Anzahl, 1) + 2) * zH1
    minH = MaxI(48, MaxI(kf0 + zH0 * 2, kf1 + zH1 * 2))
    AnoHoehenPassen(nutzH, MaxI(1, th), MaxI(1, bh), bedarfO, bedarfU, minH, @th, @bh)
  EndIf
  ProcedureReturn th
EndProcedure

Procedure PfadEingabeSchliessen()
  If PfadEingabeSeite < 0 : ProcedureReturn : EndIf
  PfadEingabeSeite = -1
  If IsGadget(#G_PfadEingabe) : HideGadget(#G_PfadEingabe, #True) : EndIf
  RemoveKeyboardShortcut(#Fenster, #PB_Shortcut_Return)
  RemoveKeyboardShortcut(#Fenster, #PB_Shortcut_Escape)
  SetActiveGadget(Seite(Aktiv)\Gadget)
EndProcedure

Procedure PfadEingabeOeffnen(s.i)
  Protected g.i, x.i, y.i, b.i, h.i, *l.Liste, p.s
  If s < 0 Or s > 1 : s = Aktiv : EndIf
  SeiteAktivieren(s)
  *l = @Seite(s)
  g = *l\Gadget
  x = GadgetX(g, #PB_Gadget_WindowCoordinate) + 2
  y = GadgetY(g, #PB_Gadget_WindowCoordinate) + 1
  b = MaxI(80, GadgetWidth(g) - 4)
  h = MaxI(22, Int(*l\PfadH / MaxD(1.0, *l\S)))
  p = PfadAnzeige(*l\Pfad, GetHomeDirectory())
  PfadEingabeSeite = s
  ResizeGadget(#G_PfadEingabe, x, y, b, h)
  SetGadgetText(#G_PfadEingabe, p)
  HideGadget(#G_PfadEingabe, #False)
  AddKeyboardShortcut(#Fenster, #PB_Shortcut_Return, #MP_PfadEingabeOk)
  AddKeyboardShortcut(#Fenster, #PB_Shortcut_Escape, #MP_PfadEingabeAbbruch)
  SetActiveGadget(#G_PfadEingabe)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    CocoaMessage(0, GadgetID(#G_PfadEingabe), "selectText:", 0)
  CompilerEndIf
EndProcedure

Procedure PfadEingabeBestaetigen()
  Protected s = PfadEingabeSeite, roh.s, ziel.s
  If s < 0 : ProcedureReturn : EndIf
  roh = Trim(GetGadgetText(#G_PfadEingabe))
  PfadEingabeSchliessen()
  If roh = "" : ProcedureReturn : EndIf
  If roh = "~"
    ziel = GetHomeDirectory()
  ElseIf Left(roh, 2) = "~/"
    ziel = GetHomeDirectory() + Mid(roh, 3)
  Else
    ziel = roh
  EndIf
  ziel = PfadNormal(ziel)
  If FileSize(ziel) = -2
    Gehe(s, ziel)
  Else
    MeldungZeigen("Ordner nicht gefunden: " + ziel, 4000)
  EndIf
EndProcedure

Procedure PfadKontextMenue(s.i)
  PfadKontextSeite = s
  If IsMenu(#M_PfadKontext) : FreeMenu(#M_PfadKontext) : EndIf
  CreatePopupMenu(#M_PfadKontext)
  MenuItem(#MP_PfadDirektKopieren, "Pfad kopieren")
  MenuItem(#MP_PfadEingabeOeffnen, "Pfad eingeben …")
  DisplayPopupMenu(#M_PfadKontext, WindowID(#Fenster))
EndProcedure

Procedure AnordnenInnen()
  If PfadEingabeSeite >= 0 : PfadEingabeSchliessen() : EndIf
  MitteB = IIfI(Einst\ZeigeMittelsteg, IIfI(Bool(Einst\KnopfGroesse = "small"), 46, 50), 0)
  Protected fb = WindowWidth(#Fenster), fh = WindowHeight(#Fenster), lb, x0, w, h, lw, th, nutzH, schmal, breit, gewollt
  Protected Dim u.i(5), Dim uk.AnoKnopf(5), i, untenH, knopfH
  lb = IIfI(Einst\ZeigeSeitenleiste, ClampI(Einst\SeitenleisteBreite, 120, 420), 0)
  HideGadget(#G_Leiste, Bool(lb = 0)) : HideGadget(#G_Filter, Bool(lb = 0)) : HideGadget(#G_Frei, Bool(lb = 0)) : HideGadget(#G_LeisteGriff, Bool(lb = 0))
  If lb
    ResizeGadget(#G_Leiste, 0, 0, lb, fh - #LeisteFilterH - #LeisteFreiH - 12)
    ResizeGadget(#G_Filter, 8, fh - #LeisteFilterH - #LeisteFreiH - 8, lb - 16, #LeisteFilterH)
    ResizeGadget(#G_Frei, 10, fh - #LeisteFreiH - 4, lb - 16, #LeisteFreiH)
    ResizeGadget(#G_LeisteGriff, lb, 0, #LeisteGriffB, fh)
  EndIf
  ; Anordnung bestimmen
  If ManuellAnordnung >= 0
    gewollt = ManuellAnordnung
  ElseIf Not Einst\AutoAnordnung
    gewollt = #Anordnung_Neben
  Else
    AnordnungGrenzen(@schmal, @breit)
    gewollt = AnoBestimmen(fb, schmal, breit, Anordnung)
  EndIf
  Anordnung = gewollt
  SetGadgetText(#G_Ansicht, IIfS(Bool(Anordnung = #Anordnung_Neben), "↕", "↔"))
  GadgetToolTip(#G_Ansicht, IIfS(Bool(Anordnung = #Anordnung_Neben), "Dateiseiten untereinander anzeigen", "Dateiseiten nebeneinander anzeigen"))
  x0 = lb + IIfI(lb, #LeisteGriffB, 0)
  w = fb - x0 - 4
  ; untere Funktionsleiste: textbreiter Umbruch wie im Original (F-33 / ButtonBar.reflow) statt fixer 118 px je Knopf
  u(0) = #G_Info : u(1) = #G_Editor : u(2) = #G_NeuOrdner : u(3) = #G_NeuDatei : u(4) = #G_Packen : u(5) = #G_Auspacken
  knopfH = MaxI(#UntenKnopfH, GadgetHeight(#G_Info, #PB_Gadget_RequiredSize) + 4)
  For i = 0 To 5
    uk(i)\NatBreite = GadgetWidth(u(i), #PB_Gadget_RequiredSize) + 8
  Next
  untenH = AnoKnopfleiste(uk(), 6, w, knopfH, #UntenLuecke)
  h = fh - untenH - 12
  If Anordnung = #Anordnung_Neben
    lw = Int((w - MitteB - #GriffB) * ClampD(Einst\TeilungQuer, 0.15, 0.85))
    ResizeGadget(#G_ListeL, x0, 4, lw, h)
    ResizeGadget(#G_Griff, x0 + lw, 4, #GriffB, h)
    MitteKnoepfe(x0 + lw + #GriffB, 4, #True, h)
    ResizeGadget(#G_ListeR, x0 + lw + #GriffB + MitteB, 4, w - lw - #GriffB - MitteB, h)
  Else
    nutzH = MaxI(2, h - MitteB - #GriffB)
    th = StapelObenHoehe(nutzH)
    ResizeGadget(#G_ListeL, x0, 4, w, th)
    ResizeGadget(#G_Griff, x0, 4 + th, w, #GriffB)
    MitteKnoepfe(x0, 4 + th + #GriffB, #False, w)
    ResizeGadget(#G_ListeR, x0, 4 + th + #GriffB + MitteB, w, MaxI(1, nutzH - th))
  EndIf
  For i = 0 To 5
    ResizeGadget(u(i), x0 + uk(i)\X, fh - untenH - 4 + uk(i)\Y, uk(i)\Breite, knopfH)
  Next
  ; Griff und Seitenleiste nur neu zeichnen, wenn sich ihre Größe geändert hat (spart Zeit beim Ziehen)
  Static griffB, griffH, leisteH, leisteB, leisteThema
  If griffB <> GadgetWidth(#G_Griff) Or griffH <> GadgetHeight(#G_Griff) Or leisteThema <> Farbe\Fenster
    griffB = GadgetWidth(#G_Griff) : griffH = GadgetHeight(#G_Griff)
    If StartDrawing(CanvasOutput(#G_Griff))
      Box(0, 0, OutputWidth(), OutputHeight(), Farbe\Fenster)
      Circle(OutputWidth() / 2, OutputHeight() / 2, 2 * Seite(0)\S, Farbe\Gruppe)
      StopDrawing()
    EndIf
  EndIf
  ListenZeichnen()
  If leisteH <> GadgetHeight(#G_Leiste) Or leisteB <> GadgetWidth(#G_Leiste) Or leisteThema <> Farbe\Fenster
    leisteH = GadgetHeight(#G_Leiste) : leisteB = GadgetWidth(#G_Leiste) : leisteThema = Farbe\Fenster
    LeisteZeichnen(@Leiste)
    If lb > 0 And StartDrawing(CanvasOutput(#G_LeisteGriff))
      Box(0, 0, OutputWidth(), OutputHeight(), Farbe\Fenster)
      Line(OutputWidth() / 2, 0, 1, OutputHeight(), Farbe\Trenner)
      StopDrawing()
    EndIf
  EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If MacTitelSichtbar = #True : TitelPilleZeichnen(#True) : EndIf
  CompilerEndIf
EndProcedure

; Der ganze Umbau (Größen ändern + neu zeichnen) geht als EIN Schritt an macOS. Sonst zeigt macOS Zwischenstände:
; Gadgets schon verschoben, Listen noch nicht neu gezeichnet → weiße Streifen beim Ziehen (Mikes Video 20.12.2026;
; per Video gemessen: ohne 38–44 Streifenbilder von 180, mit 0).
Procedure Anordnen()
  CocoaMessage(0, 0, "CATransaction begin")
  AnordnenInnen()
  CocoaMessage(0, 0, "CATransaction commit")
EndProcedure

Procedure StapelhoehenNachziehen()
  If Not (Einst\HoehenAnpassen And Anordnung = #Anordnung_Unter And Not GriffZiehen And Not Seite(0)\Laedt And Not Seite(1)\Laedt)
    ProcedureReturn
  EndIf
  Protected nutzH = GadgetHeight(#G_ListeL) + GadgetHeight(#G_ListeR)
  If nutzH <= 2 : ProcedureReturn : EndIf
  If Abs(StapelObenHoehe(nutzH) - GadgetHeight(#G_ListeL)) > 2
    Anordnen()
  EndIf
EndProcedure

Procedure GroesseGeaendert()
  Anordnen()
EndProcedure

; --- Thema / Einstellungen -------------------------------------------------------------------------------------------
Procedure ThemaAnwenden()
  ThemaSetzen(Einst\Thema)
  ThemaSchriften(Einst\SchriftName, Einst\SchriftGroesse)
  GrenzSchrift = 0
  SetWindowColor(#Fenster, Farbe\Fenster)
  MacFensterFaerben(#Fenster, Farbe\Fenster)
  MacGadgetFaerben(#G_ListeL, Farbe\Liste) : MacGadgetFaerben(#G_ListeR, Farbe\Liste)
  MacGadgetFaerben(#G_Leiste, Farbe\Leiste) : MacGadgetFaerben(#G_LeisteGriff, Farbe\Fenster) : MacGadgetFaerben(#G_Griff, Farbe\Fenster)
  MacGadgetFaerben(#G_TitelFortschritt, Farbe\KopfAktiv)
  SetGadgetColor(#G_Frei, #PB_Gadget_FrontColor, Farbe\TextGedimmt)
  SetGadgetColor(#G_Frei, #PB_Gadget_BackColor, Farbe\Leiste)
  EinstUebernehmenListe()
  AuftraegeFensterThema()
  TitelPilleZeichnen(#True)
EndProcedure

Procedure EinstLiveAnwenden(*neu.Einstellungen)
  Protected altAuto = Einst\AutoAnordnung
  EinstDialogUebernehmen(*neu, @Einst)
  If altAuto <> Einst\AutoAnordnung : ManuellAnordnung = -1 : EndIf
  ThemaAnwenden()
  Anordnen()
  LeisteZeichnen(@Leiste)
  Titel()
  SetGadgetText(#G_Frei, IIfS(Bool(Not Einst\ZeigeFusszeilen And Einst\FreiAnzeige = "sidebar"), FreiText, ""))
  MacJetztAnzeigen(#Fenster)
EndProcedure

Procedure EinstFensterOeffnen()
  ; Einstellungsdialog (5 Reiter, Live-Vorschau, Rückfrage bei ungespeicherten Änderungen) – src/ui/einstellungen_dialog.pbi
  Protected orig.Einstellungen, origManuell = ManuellAnordnung, origAnordnung = Anordnung
  Protected altAuto = Einst\AutoAnordnung, altVersteckt = Einst\ZeigeVersteckte
  CopyStructure(@Einst, @orig, Einstellungen)
  EinstLiveHandler = @EinstLiveAnwenden()
  DialogOffen = #True
  If EinstDialog(@Einst)
    EinstLiveHandler = 0
    If altAuto <> Einst\AutoAnordnung : ManuellAnordnung = -1 : EndIf
    ThemaAnwenden()
    Anordnen()
    OrteNeu()
    Titel()
    SetGadgetText(#G_Frei, IIfS(Bool(Not Einst\ZeigeFusszeilen And Einst\FreiAnzeige = "sidebar"), FreiText, ""))
    If altVersteckt <> Einst\ZeigeVersteckte : Aktualisieren(0) : Aktualisieren(1) : EndIf
    FreiStarten(Seite(Aktiv)\Pfad)
    Speichern()
  Else
    EinstLiveHandler = 0
    EinstDialogUebernehmen(@orig, @Einst)
    ManuellAnordnung = origManuell
    Anordnung = origAnordnung
    ThemaAnwenden()
    Anordnen()
    LeisteZeichnen(@Leiste)
    Titel()
    SetGadgetText(#G_Frei, IIfS(Bool(Not Einst\ZeigeFusszeilen And Einst\FreiAnzeige = "sidebar"), FreiText, ""))
    MacJetztAnzeigen(#Fenster)
  EndIf
  DialogOffen = #False
EndProcedure

; --- Menüs -----------------------------------------------------------------------------------------------------------
Procedure AuswerfenThread(*e.AuswerfenErgebnis)
  Protected f.String
  *e\Ok = OrtAuswerfen(*e\Pfad, @f)
  *e\Fehler = f\s
  PostEvent(#Ereignis_Ausgeworfen, #Fenster, 0, 0, *e)
EndProcedure

Procedure AuswerfenStarten(pfad.s, name.s)
  Protected p.s = PfadNormal(pfad), s, *e.AuswerfenErgebnis
  If p = "" Or p = "/" : ProcedureReturn : EndIf
  ; Seiten, die im auszuwerfenden Laufwerk stehen, zuerst ins Home-Verzeichnis holen (sonst „Resource busy“)
  For s = 0 To 1
    If PfadNormal(Seite(s)\Pfad) = p Or StartsWith(PfadNormal(Seite(s)\Pfad), p + "/")
      Gehe(s, GetHomeDirectory())
    EndIf
  Next
  MeldungZeigen("Werfe „" + name + "“ aus …", 5000)
  *e = AllocateStructure(AuswerfenErgebnis)
  *e\Pfad = p : *e\Name = name
  CreateThread(@AuswerfenThread(), *e)
EndProcedure

Procedure ServerVerbindenDialog()
  Protected url.s
  DialogOffen = #True
  url = Trim(DialogEingabe("Mit Server verbinden", "Server-Adresse (z. B. smb://nas/daten oder smb://192.168.1.10):", "smb://"))
  DialogOffen = #False
  If url = "" Or url = "smb://" : ProcedureReturn : EndIf
  If FindString(url, "://") = 0 : url = "smb://" + url : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    RunProgram("/usr/bin/open", PfadArg(url), "")
  CompilerElse
    RunProgram("gio", "mount " + PfadArg(url), "")
  CompilerEndIf
  MeldungZeigen("Verbinde mit " + url + " (erscheint nach dem Einhängen automatisch links)", 5000)
EndProcedure

Procedure LeisteKontextMenue()
  If IsMenu(#M_LeisteKontext) : FreeMenu(#M_LeisteKontext) : EndIf
  CreatePopupMenu(#M_LeisteKontext)
  If Leiste\KontextPfad <> ""
    MenuItem(#MP_LeisteAktiv, "Im aktiven Fenster öffnen")
    MenuItem(#MP_LeisteAndere, "Im anderen Fenster öffnen")
    MenuItem(#MP_LeisteFinder, IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "Im Finder zeigen", "Im Dateimanager zeigen"))
    If Leiste\KontextGruppe = #Gruppe_Laufwerke And PfadNormal(Leiste\KontextPfad) <> "/"
      MenuBar()
      MenuItem(#MP_LeisteAuswerfen, "„" + Leiste\KontextName + "“ auswerfen")
    ElseIf Leiste\KontextGruppe = #Gruppe_Favoriten
      MenuBar()
      MenuItem(#MP_LeisteFavUmbenennen, "Favorit umbenennen …")
      MenuItem(#MP_LeisteFavWeg, "Aus Favoriten entfernen")
    Else
      MenuBar()
      MenuItem(#MP_LeisteFavHinzu, "Als Favorit merken")
    EndIf
    MenuBar()
  EndIf
  MenuItem(#MP_LeisteAktualisieren, "Laufwerke aktualisieren")
  MenuItem(#MP_ServerVerbinden, "Mit Server verbinden …")
  DisplayPopupMenu(#M_LeisteKontext, WindowID(#Fenster))
EndProcedure

Procedure SterneMenue()
  Protected i = 0
  If IsMenu(#M_Sterne) : FreeMenu(#M_Sterne) : EndIf
  CreatePopupMenu(#M_Sterne)
  ForEach Einst\Lesezeichen()
    MenuItem(#MP_Favorit + i, Einst\Lesezeichen()\Name + "   " + PfadAnzeige(Einst\Lesezeichen()\Pfad, GetHomeDirectory()))
    i + 1
  Next
  If i = 0 : MenuItem(#MP_Favorit + 999, "(noch keine Favoriten)") : DisableMenuItem(#M_Sterne, #MP_Favorit + 999, #True) : EndIf
  MenuBar()
  MenuItem(#MP_FavoritHinzu, "Aktuellen Ordner als Favorit (" + IIfS(Bool(Aktiv = 0), IIfS(Bool(Anordnung = #Anordnung_Neben), "links", "oben"), IIfS(Bool(Anordnung = #Anordnung_Neben), "rechts", "unten")) + ")")
  If i > 0
    OpenSubMenu("Favorit entfernen")
    i = 0
    ForEach Einst\Lesezeichen()
      MenuItem(#MP_FavoritWeg + i, Einst\Lesezeichen()\Name)
      i + 1
    Next
    CloseSubMenu()
  EndIf
  MenuBar()
  MenuItem(#MP_Aktualisieren, "Aktualisieren")
  MenuItem(#MP_Versteckte, "Versteckte Dateien zeigen")
  SetMenuItemState(#M_Sterne, #MP_Versteckte, Einst\ZeigeVersteckte)
  DisplayPopupMenu(#M_Sterne, WindowID(#Fenster))
EndProcedure

Procedure KontextMenue()
  If IsMenu(#M_Kontext) : FreeMenu(#M_Kontext) : EndIf
  CreatePopupMenu(#M_Kontext)
  MenuItem(#MP_Oeffnen, "Öffnen")
  MenuItem(#MP_ImFinder, IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "Im Finder zeigen", "Im Dateimanager zeigen"))
  MenuItem(#MP_PfadKopieren, "Pfad kopieren")
  MenuItem(#MP_Info, "Info …")
  MenuItem(#MP_Terminal, "Terminal hier öffnen")
  MenuBar()
  MenuItem(#MP_Kopieren, "Kopieren " + IIfS(Bool(Aktiv = 0), "→", "←") + " andere Seite")
  MenuItem(#MP_Verschieben, "Verschieben " + IIfS(Bool(Aktiv = 0), "→", "←") + " andere Seite")
  MenuItem(#MP_Packen, "Packen …")
  MenuItem(#MP_Auspacken, "Auspacken")
  MenuBar()
  MenuItem(#MP_Umbenennen, "Umbenennen …")
  MenuItem(#MP_AllesMarkieren, "Alles markieren")
  MenuItem(#MP_MarkAufheben, "Markierung aufheben")
  MenuBar()
  MenuItem(#MP_Aktualisieren, "Aktualisieren")
  MenuItem(#MP_FavoritHinzu, "Ordner als Favorit")
  MenuBar() : MenuBar()
  MenuItem(#MP_Papierkorb, "In den Papierkorb")
  DisplayPopupMenu(#M_Kontext, WindowID(#Fenster))
EndProcedure

XIncludeFile "src/ui/kontext.pbi"

Procedure MenueEreignis(m.i)
  Protected *l.Liste = @Seite(Aktiv), p.s, i
  Select m
    Case #MP_Oeffnen : Oeffnen(Aktiv)
    Case #MP_ImFinder
      If *l\Cursor >= 0 And *l\Cursor < *l\Anzahl And *l\Zeile(*l\Cursor)\Typ <> #Typ_Hoch
        p = ListeEintragPfad(*l, @*l\Zeile(*l\Cursor))
      Else
        p = *l\Pfad
      EndIf
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        RunProgram("/usr/bin/open", "-R " + PfadArg(p), "")
      CompilerElse
        RunProgram("xdg-open", PfadArg(GetPathPart(p)), "")
      CompilerEndIf
    Case #MP_PfadKopieren
      If *l\Cursor >= 0 And *l\Cursor < *l\Anzahl And *l\Zeile(*l\Cursor)\Typ <> #Typ_Hoch
        SetClipboardText(ListeEintragPfad(*l, @*l\Zeile(*l\Cursor)))
      Else
        SetClipboardText(*l\Pfad)
      EndIf
    Case #MP_AllesMarkieren
      For i = 0 To *l\Anzahl - 1 : ListeMarkSetzen(*l, i, #True) : Next
      ListeZeichnen(*l)
    Case #MP_MarkAufheben : ClearMap(*l\Korb()) : ListeZeichnen(*l)
    Case #MP_Aktualisieren : Aktualisieren(0) : Aktualisieren(1) : OrteNeu()
    Case #MP_Versteckte
      Einst\ZeigeVersteckte = Bool(Not Einst\ZeigeVersteckte)
      Aktualisieren(0) : Aktualisieren(1) : Speichern()
    Case #MP_FavoritHinzu
      p = *l\Pfad
      ForEach Einst\Lesezeichen()
        If Einst\Lesezeichen()\Pfad = p : ProcedureReturn : EndIf
      Next
      AddElement(Einst\Lesezeichen())
      Einst\Lesezeichen()\Pfad = p
      Einst\Lesezeichen()\Name = IIfS(Bool(PfadName(p) = ""), p, PfadName(p))
      Speichern() : OrteNeu()
    Case #MP_Umbenennen : AktionUmbenennen()
    Case #MP_Papierkorb : AktionAuftrag(#Art_Papierkorb)
    Case #MP_Info : AktionInfo()
    Case #MP_Kopieren : AktionAuftrag(#Art_Kopieren)
    Case #MP_Verschieben : AktionAuftrag(#Art_Verschieben)
    Case #MP_Packen : AktionPacken()
    Case #MP_Auspacken : AktionAuspacken()
    Case #MP_Auftraege : AuftraegeFensterOeffnen()
    Case #MP_Terminal : RunProgram("/usr/bin/open", "-a Terminal " + PfadArg(*l\Pfad), "")
    Case #MP_PfadEingabeOeffnen : PfadEingabeOeffnen(Aktiv)
    Case #MP_PfadDirektKopieren
      SetClipboardText(Seite(PfadKontextSeite)\Pfad)
      MeldungZeigen("Pfad kopiert: " + Seite(PfadKontextSeite)\Pfad, 3000)
    Case #MP_PfadEingabeOk : PfadEingabeBestaetigen()
    Case #MP_PfadEingabeAbbruch : PfadEingabeSchliessen()
    Case #MP_LeisteAktiv
      If Leiste\KontextPfad <> "" : Gehe(Aktiv, Leiste\KontextPfad) : EndIf
    Case #MP_LeisteAndere
      If Leiste\KontextPfad <> "" : Gehe(1 - Aktiv, Leiste\KontextPfad) : EndIf
    Case #MP_LeisteFinder
      If Leiste\KontextPfad <> ""
        CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
          RunProgram("/usr/bin/open", "-R " + PfadArg(Leiste\KontextPfad), "")
        CompilerElse
          RunProgram("xdg-open", PfadArg(Leiste\KontextPfad), "")
        CompilerEndIf
      EndIf
    Case #MP_LeisteAuswerfen
      If Leiste\KontextPfad <> "" : AuswerfenStarten(Leiste\KontextPfad, Leiste\KontextName) : EndIf
    Case #MP_LeisteFavUmbenennen
      If Leiste\KontextPfad <> ""
        Protected neuerFav.s
        DialogOffen = #True
        neuerFav = Trim(DialogName("Favorit umbenennen", "Neuer Name für den Favoriten:", Leiste\KontextName))
        DialogOffen = #False
        If neuerFav <> ""
          ForEach Einst\Lesezeichen()
            If PfadNormal(Einst\Lesezeichen()\Pfad) = PfadNormal(Leiste\KontextPfad)
              Einst\Lesezeichen()\Name = neuerFav : Break
            EndIf
          Next
          Speichern() : OrteNeu()
        EndIf
      EndIf
    Case #MP_LeisteFavWeg
      If Leiste\KontextPfad <> ""
        ForEach Einst\Lesezeichen()
          If PfadNormal(Einst\Lesezeichen()\Pfad) = PfadNormal(Leiste\KontextPfad)
            DeleteElement(Einst\Lesezeichen()) : Break
          EndIf
        Next
        Speichern() : OrteNeu()
      EndIf
    Case #MP_LeisteFavHinzu
      If Leiste\KontextPfad <> ""
        p = PfadNormal(Leiste\KontextPfad)
        Protected schonDa = #False
        ForEach Einst\Lesezeichen()
          If PfadNormal(Einst\Lesezeichen()\Pfad) = p : schonDa = #True : Break : EndIf
        Next
        If Not schonDa
          AddElement(Einst\Lesezeichen())
          Einst\Lesezeichen()\Pfad = p
          Einst\Lesezeichen()\Name = IIfS(Bool(Leiste\KontextName <> ""), Leiste\KontextName, PfadName(p))
          Speichern() : OrteNeu()
        EndIf
      EndIf
    Case #MP_LeisteAktualisieren : OrteNeu() : MeldungZeigen("Laufwerke aktualisiert", 2500)
    Case #MP_ServerVerbinden : ServerVerbindenDialog()
    Case #PB_Menu_Preferences, #MP_Einstellungen : EinstFensterOeffnen()
    Case #PB_Menu_About
      MessageRequester(#APPNAME$, #APPNAME$ + " " + #VERSION$ + #LF$ + "Zweispalten-Dateimanager in PureBasic" + #LF$ + "Schwester von SimpliNC")
    Case #PB_Menu_Quit : Beenden = #True
    Default
      If KontextEreignis(m) : ProcedureReturn : EndIf
      If m >= #MP_FavoritWeg And m < #MP_FavoritWeg + 999
        If SelectElement(Einst\Lesezeichen(), m - #MP_FavoritWeg)
          DeleteElement(Einst\Lesezeichen()) : Speichern() : OrteNeu()
        EndIf
      ElseIf m >= #MP_Favorit And m < #MP_Favorit + 999
        If SelectElement(Einst\Lesezeichen(), m - #MP_Favorit)
          Gehe(Aktiv, Einst\Lesezeichen()\Pfad)
        EndIf
      EndIf
  EndSelect
EndProcedure

; --- Drag & Drop ----------------------------------------------------------------------------------------------------
; Nach außen nur Kopieren (sonst könnte der Finder auf demselben Laufwerk verschieben – SimpliNC-Regel).
; Intern zwischen den Seiten: Verschieben, mit Option-Taste Kopieren. Von außen: immer Kopieren.
Global DragQuelle.i = -1, DragText.s, DragEnde.q

Procedure DragBeendet(op.i)
  DragEnde = ElapsedMilliseconds()
  Seite(0)\ZiehKandidat = -1 : Seite(1)\ZiehKandidat = -1
  If EreignisProtokoll : PrintN("DragSession beendet op=" + Str(op)) : EndIf
EndProcedure

; Zeichnet eine kompakte Vorschaukarte mit bis zu 5 Dateinamen (wie SimpliNC P-81) für die native Cocoa-Drag-Session.
Procedure.i DragVorschauBild(List pfade.s(), S.d, *karteB.Integer, *karteH.Integer)
  Protected NewList zeilen.s(), i, n = ListSize(pfade()), zH, maxB = 0, b, h, rand, luecke, img, k.String
  If S < 1 : S = 1 : EndIf
  i = 0
  ForEach pfade()
    i + 1
    If i <= 5
      AddElement(zeilen()) : zeilen() = IIfS(Bool(PfadName(pfade()) = ""), pfade(), PfadName(pfade()))
    EndIf
  Next
  If n > 5
    AddElement(zeilen()) : zeilen() = "… + " + Str(n - 5) + " weitere"
  EndIf
  ; Größe anhand der kleinen Schrift messen
  Protected probe = CreateImage(#PB_Any, 16, 16, 32)
  If probe = 0 : ProcedureReturn 0 : EndIf
  If StartDrawing(ImageOutput(probe))
    DrawingFont(FontID(SchriftKlein))
    zH = TextHeight("Ägy")
    ForEach zeilen()
      b = TextWidth(zeilen())
      If b > maxB : maxB = b : EndIf
    Next
    StopDrawing()
  EndIf
  FreeImage(probe)
  If zH < 12 : zH = 14 : EndIf
  rand = Int(9 * S) : luecke = Int(2 * S)
  maxB = MinI(Int(230 * S), MaxI(Int(72 * S), maxB))
  b = maxB + 2 * rand
  h = 2 * rand + ListSize(zeilen()) * zH + MaxI(0, ListSize(zeilen()) - 1) * luecke
  img = CreateImage(#PB_Any, b, h, 32, #PB_Image_Transparent)
  If img = 0 : ProcedureReturn 0 : EndIf
  If StartDrawing(ImageOutput(img))
    DrawingMode(#PB_2DDrawing_AlphaBlend)
    RoundBox(0, 0, b, h, Int(7 * S), Int(7 * S), RGBA(15, 23, 42, 235))
    DrawingMode(#PB_2DDrawing_Outlined | #PB_2DDrawing_AlphaBlend)
    RoundBox(0, 0, b, h, Int(7 * S), Int(7 * S), RGBA(77, 99, 136, 255))
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(FontID(SchriftKlein))
    Protected y = rand
    ForEach zeilen()
      ListeTextKurz(zeilen(), maxB, @k)
      DrawText(rand, y, k\s, RGB(238, 244, 255))
      y + zH + luecke
    Next
    StopDrawing()
  EndIf
  *karteB\i = MaxI(1, Int(b / S))
  *karteH\i = MaxI(1, Int(h / S))
  ProcedureReturn img
EndProcedure

Procedure ZiehenStarten(s.i)
  Protected *l.Liste = @Seite(s), zeile = *l\ZiehKandidat, p.s, text.s, NewList pfade.s()
  *l\ZiehKandidat = -1
  If zeile < 0 Or zeile >= *l\Anzahl : ProcedureReturn : EndIf
  p = PfadNormal(ListeEintragPfad(*l, @*l\Zeile(zeile)))
  If FindMapElement(*l\Korb(), p)
    ForEach *l\Korb()
      AddElement(pfade()) : pfade() = PfadNormal(MapKey(*l\Korb()))
    Next
  Else
    AddElement(pfade()) : pfade() = p
  EndIf
  ForEach pfade()
    If text <> "" : text + Chr(10) : EndIf
    text + pfade()
  Next
  If text = "" : ProcedureReturn : EndIf
  DragQuelle = s : DragText = text
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected kb.i, kh.i, bild = DragVorschauBild(pfade(), *l\S, @kb, @kh)
    Protected ok = MacDragDateienStarten(*l\Gadget, pfade(), bild, kb, kh)
    If Not ok
      If bild And IsImage(bild) : FreeImage(bild) : EndIf
      DragQuelle = -1
    EndIf
    If EreignisProtokoll : PrintN("MacDragDateienStarten ok=" + Str(ok) + " für " + text) : EndIf
  CompilerElse
    Protected ergebnis = DragFiles(text, #PB_Drag_Copy)
    DragEnde = ElapsedMilliseconds()
    If EreignisProtokoll : PrintN("DragFiles Ergebnis " + Str(ergebnis) + " für " + text) : EndIf
  CompilerEndIf
EndProcedure

Procedure.i EinstListeBreitenGeaendert()
  ProcedureReturn #True
EndProcedure

; macOS: DragStart muss sofort im Ereignis behandelt werden (BindGadgetEvent).
; Spalten/Rollbalken/Umschalt-Markieren verfolgen wir weiter wie bisher; Datei-Drags starten erst ab 6 pt Bewegung
; in ListeMausBewegtGebunden(), damit ein leicht wackeliger Klick oder Doppelklick keinen Drag auslöst.
Procedure ListeDragStartGebunden()
  Protected s = Bool(EventGadget() = #G_ListeR), *l.Liste = @Seite(s)
  If EreignisProtokoll : PrintN("DragStart gebunden Seite " + Str(s) + " Kandidat " + Str(*l\ZiehKandidat)) : EndIf
  If *l\ZiehMark >= 0 Or *l\ZiehSpalte Or *l\ZiehRollen
    ; Nach DragStart liefert macOS keine Bewegungen mehr – selbst verfolgen, solange die Taste gedrückt ist
    ListeVerfolgen(*l, #Fenster)
    If EinstListeBreitenGeaendert() : ListenZeichnen() : EndIf
  EndIf
EndProcedure

; Gebundener MouseMove direkt in -[PB_CanvasView mouseDragged:]: hat den echten aktuellen NSEvent für
; beginDraggingSessionWithItems:event:source: und prüft die 6-pt-Schwelle.
Procedure ListeMausBewegtGebunden()
  Protected s = Bool(EventGadget() = #G_ListeR), *l.Liste = @Seite(s), mx, my
  If *l\ZiehKandidat < 0 Or *l\ZiehMark >= 0 Or *l\ZiehSpalte Or *l\ZiehRollen : ProcedureReturn : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If MacDragAktiv Or Not MacIstMausZiehen() : ProcedureReturn : EndIf
  CompilerEndIf
  ListeMaus(*l, #Fenster, @mx, @my)
  If Abs(mx - *l\ZiehX) + Abs(my - *l\ZiehY) > Int(6 * MaxD(1.0, *l\S))
    ZiehenStarten(s)
  EndIf
EndProcedure

Declare GriffVerfolgen()
Procedure GriffDragStartGebunden()
  GriffVerfolgen()
EndProcedure

Declare LeisteGriffVerfolgen()
Procedure LeisteGriffDragStartGebunden()
  LeisteGriffVerfolgen()
EndProcedure

Procedure.i OptionGedrueckt()
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    ProcedureReturn Bool(CocoaMessage(0, 0, "NSEvent modifierFlags") & (1 << 19))
  CompilerElse
    ProcedureReturn #False
  CompilerEndIf
EndProcedure

Procedure AblegenVerarbeiten()
  Protected g = EventGadget(), text.s = EventDropFiles(), normText.s, ziel, intern, i, n, p.s, art, st.SysStat
  Protected NewList q.s()
  n = CountString(text, Chr(10)) + 1
  For i = 1 To n
    p = PfadNormal(Trim(StringField(text, i, Chr(10))))
    If p <> "" And (FileSize(p) <> -1 Or SysInfo(p, @st))
      AddElement(q()) : q() = p
      If normText <> "" : normText + Chr(10) : EndIf
      normText + p
    EndIf
  Next
  Protected dragLaeuft.i = #False
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    dragLaeuft = MacDragAktiv
  CompilerEndIf
  intern = Bool(DragQuelle >= 0 And normText = DragText And (dragLaeuft Or ElapsedMilliseconds() - DragEnde < 3000))
  If EreignisProtokoll : PrintN("Ablegen auf Gadget " + Str(g) + " intern " + Str(intern) + " Aktion " + Str(EventDropAction()) + " Dateien " + normText) : EndIf
  Select g
    Case #G_Leiste
      ForEach q()
        If FileSize(q()) = -2
          AddElement(Einst\Lesezeichen()) : Einst\Lesezeichen()\Pfad = q() : Einst\Lesezeichen()\Name = PfadName(q())
        EndIf
      Next
      Speichern() : OrteNeu()
    Case #G_ListeL, #G_ListeR
      ziel = Bool(g = #G_ListeR)
      If ListSize(q()) = 0 : ProcedureReturn : EndIf
      ; Zeile unter dem Mauszeiger (Ordner oder „..“) – Regeln wie Original P-85/P-86
      Protected *zl.Liste = @Seite(ziel), ey = EventDropY(), my, zeile, zielOrdner.s = "", alleDort = #True
      If ey >= 0
        my = Int(ey * *zl\S)
      Else
        my = Int((WindowMouseY(#Fenster) - GadgetY(*zl\Gadget, #PB_Gadget_WindowCoordinate)) * *zl\S)
      EndIf
      zeile = ListeZeileBei(*zl, my)
      If zeile >= 0 And zeile < *zl\Anzahl
        If *zl\Zeile(zeile)\Typ = #Typ_Hoch And Not ListeIstWurzel(*zl) And Not *zl\Laedt
          zielOrdner = PfadEltern(*zl\Pfad)
        ElseIf *zl\Zeile(zeile)\Typ = #Typ_Ordner
          zielOrdner = ListeEintragPfad(*zl, @*zl\Zeile(zeile))
        EndIf
      EndIf
      If zielOrdner <> ""
        ForEach q()
          If PfadNormal(zielOrdner) = q() Or StartsWith(PfadNormal(zielOrdner), q() + "/") : zielOrdner = "" : Break : EndIf
          If PfadNormal(PfadEltern(q())) <> PfadNormal(zielOrdner) : alleDort = #False : EndIf
        Next
        If zielOrdner <> "" And alleDort : zielOrdner = "" : EndIf
      EndIf
      If intern And ziel = DragQuelle
        ; im selben Fenster nur auf einen Ordner bzw. „..“
        If zielOrdner = "" : DragQuelle = -1 : ProcedureReturn : EndIf
      ElseIf Not (intern And Einst\AufOrdnerAblegen)
        zielOrdner = ""                                  ; zwischen Fenstern: in den Ordner des Fensters
      EndIf
      If zielOrdner = "" : zielOrdner = *zl\Pfad : EndIf
      art = #Art_Kopieren
      If intern And Not OptionGedrueckt() : art = #Art_Verschieben : EndIf
      AuftragNeu(art, zielOrdner, q())
      If intern : ClearMap(Seite(DragQuelle)\Korb()) : ListeZeichnen(@Seite(DragQuelle)) : EndIf
      AuftraegeStarten(#True)
  EndSelect
  DragQuelle = -1
EndProcedure

Procedure AblegenGebunden()
  If Not DialogOffen : AblegenVerarbeiten() : EndIf
EndProcedure

; --- Ereignisse der Listen -------------------------------------------------------------------------------------------
Procedure ListenEreignis(s.i, typ.i)
  Protected a = ListeEreignis(@Seite(s), #Fenster, typ)
  If EreignisProtokoll And typ <> #PB_EventType_MouseMove
    PrintN("Ereignis Seite " + Str(s) + " Typ " + Str(typ) + " → Aktion " + Str(a) + " Cursor " + Str(Seite(s)\Cursor) + " Maus " + Str(GetGadgetAttribute(Seite(s)\Gadget, #PB_Canvas_MouseX)) + "," + Str(GetGadgetAttribute(Seite(s)\Gadget, #PB_Canvas_MouseY)) + " Einheit " + Str(Seite(s)\MausEinheit))
  EndIf
  Select a
    Case #LA_Aktivieren : SeiteAktivieren(s)
    Case #LA_Oeffnen : Oeffnen(s)
    Case #LA_Hoch : Hoch(s)
    Case #LA_SeiteWechseln : SeiteAktivieren(1 - s)
    Case #LA_Kontext : SeiteAktivieren(s) : ListeZeichnen(@Seite(s)) : KontextMenueZeigen(s, Seite(s)\KontextZeile)
    Case #LA_SortGeaendert : ListeZeichnen(@Seite(s)) : Speichern()
    Case #LA_BreiteGeaendert
      ListenZeichnen()
      If typ = #PB_EventType_LeftButtonUp : Speichern() : EndIf
    Case #LA_Neuzeichnen, #LA_MarkGeaendert : ListeZeichnen(@Seite(s))
    Case #LA_ZiehenStart : ZiehenStarten(s)
    Case #LA_PfadSprung
      SeiteAktivieren(s)
      If Seite(s)\PfadKlickZiel <> "" : Gehe(s, Seite(s)\PfadKlickZiel) : EndIf
    Case #LA_PfadEingabe : PfadEingabeOeffnen(s)
    Case #LA_PfadKontext : SeiteAktivieren(s) : PfadKontextMenue(s)
  EndSelect
EndProcedure

Declare GriffEreignis(typ.i)
Global GriffAltX.i, GriffAltY.i
Procedure GriffVerfolgen()
  ; Teiler ziehen: Nach DragStart meldet macOS keine MouseMove mehr. Früher hielt hier eine eigene Schleife die
  ; Ereignisschleife an – dann erscheinen neue Listengrößen vor dem neuen Inhalt (weiße Streifen, Mikes Video
  ; 20.12.2026). Jetzt führt ein 10-ms-Takt den Teiler nach; die App zeichnet dazwischen normal.
  GriffZiehen = #True
  GriffAltX = -99999 : GriffAltY = -99999
  AddWindowTimer(#Fenster, 5, 10)
EndProcedure

Procedure GriffTakt()
  Protected mx, my
  If CocoaMessage(0, 0, "NSEvent pressedMouseButtons") & 1
    mx = WindowMouseX(#Fenster) : my = WindowMouseY(#Fenster)
    If mx <> GriffAltX Or my <> GriffAltY       ; nur bei echter Bewegung neu anordnen
      GriffAltX = mx : GriffAltY = my
      GriffEreignis(#PB_EventType_MouseMove)
    EndIf
  Else
    RemoveWindowTimer(#Fenster, 5)
    GriffZiehen = #False
    Speichern()
  EndIf
EndProcedure

Procedure GriffEreignis(typ.i)
  Protected x0, w, h, lb, mx, my
  Select typ
    Case #PB_EventType_LeftButtonDown : GriffZiehen = #True
    Case #PB_EventType_LeftButtonUp : GriffZiehen = #False : Speichern()
    Case #PB_EventType_MouseEnter
      SetGadgetAttribute(#G_Griff, #PB_Canvas_Cursor, IIfI(Bool(Anordnung = #Anordnung_Neben), #PB_Cursor_LeftRight, #PB_Cursor_UpDown))
    Case #PB_EventType_MouseMove
      If GriffZiehen
        lb = IIfI(Einst\ZeigeSeitenleiste, ClampI(Einst\SeitenleisteBreite, 120, 420) + #LeisteGriffB, 0)
        mx = WindowMouseX(#Fenster) : my = WindowMouseY(#Fenster)
        If Anordnung = #Anordnung_Neben
          w = WindowWidth(#Fenster) - lb - 4 - MitteB - #GriffB
          If mx >= 0 : Einst\TeilungQuer = ClampD((mx - lb) / MaxD(1, w), 0.15, 0.85) : EndIf
        Else
          h = GadgetHeight(#G_ListeL) + GadgetHeight(#G_ListeR)
          If my >= 0 : Einst\TeilungHoch = ClampD((my - 4) / MaxD(1, h), 0.15, 0.85) : EndIf
        EndIf
        Anordnen()
      EndIf
  EndSelect
EndProcedure

Global LeisteGriffAltX.i
Procedure LeisteGriffEreignis(typ.i)
  Protected mx, maxB
  Select typ
    Case #PB_EventType_LeftButtonDown : LeisteGriffZiehen = #True
    Case #PB_EventType_LeftButtonUp : LeisteGriffZiehen = #False : Speichern()
    Case #PB_EventType_MouseEnter
      SetGadgetAttribute(#G_LeisteGriff, #PB_Canvas_Cursor, #PB_Cursor_LeftRight)
    Case #PB_EventType_MouseMove
      If LeisteGriffZiehen
        mx = WindowMouseX(#Fenster)
        maxB = MinI(420, MaxI(160, WindowWidth(#Fenster) - 340))
        If mx >= 0
          Einst\SeitenleisteBreite = ClampI(mx, 120, maxB)
          Anordnen()
        EndIf
      EndIf
  EndSelect
EndProcedure

Procedure LeisteGriffVerfolgen()
  LeisteGriffZiehen = #True
  LeisteGriffAltX = -99999
  AddWindowTimer(#Fenster, 8, 10)
EndProcedure

Procedure LeisteGriffTakt()
  Protected mx
  If CocoaMessage(0, 0, "NSEvent pressedMouseButtons") & 1
    mx = WindowMouseX(#Fenster)
    If mx <> LeisteGriffAltX
      LeisteGriffAltX = mx
      LeisteGriffEreignis(#PB_EventType_MouseMove)
    EndIf
  Else
    RemoveWindowTimer(#Fenster, 8)
    LeisteGriffZiehen = #False
    Speichern()
  EndIf
EndProcedure

; --- Hintergrund-Ergebnisse ------------------------------------------------------------------------------------------
Procedure OrdnerGelesen(*a.LeseAuftrag)
  Protected s = *a\Seite
  If LeserAktuell(*a)
    If *a\Fehler = "" : CacheMerken(*a\Pfad, *a\Eintraege(), *a\DauerMs) : EndIf
    ListeUebernehmen(@Seite(s), *a, Ausstehend(s))
    If CursorZeigen(s) : ListeCursorZeigen(@Seite(s)) : CursorZeigen(s) = #False : EndIf
    SigBasis(s) = *a\Signatur                      ; Signatur aus demselben Lauf = Basis (Original K-83)
    Ausstehend(s) = ""
    ListeZeichnen(@Seite(s))
    StapelhoehenNachziehen()
  EndIf
  LeserFreigeben(*a)
EndProcedure

Procedure FreiGelesen(*f.FreiAuftrag)
  If *f\Ok And PfadNormal(*f\Pfad) = PfadNormal(Seite(Aktiv)\Pfad)
    FreiText = "Frei " + FmtGroesse(*f\Frei) + "/" + FmtGroesse(*f\Gesamt)
    LFreiText = FreiText
    If *f\Gesamt > 0
      LFreiBelegt = ClampD((*f\Gesamt - *f\Frei) / *f\Gesamt, 0.0, 1.0)
    Else
      LFreiBelegt = -1.0
    EndIf
    SetGadgetText(#G_Frei, IIfS(Bool(Not Einst\ZeigeFusszeilen And Einst\FreiAnzeige = "sidebar"), FreiText, ""))
    Titel() : ListeZeichnen(@Seite(Aktiv))
  ElseIf Not *f\Ok
    LFreiBelegt = -1.0
    SetGadgetText(#G_Frei, "")
  EndIf
  FreeStructure(*f)
EndProcedure

; --- Selbsttest (nur mit --selbsttest <ordner> und umgelenkten Einstellungen) ------------------------------------------
Procedure Pruefe(bedingung.i, text.s)
  If bedingung
    PrintN("  ok   " + text)
  Else
    PrintN("  FEHL " + text)
    SelbsttestFehler + 1
  EndIf
EndProcedure

Procedure.i SelbsttestAntwort(*a.Auftrag, *f.Frage)
  Select *f\Art
    Case #F_Konflikt : ProcedureReturn #A_Beide
    Case #F_Platz : ProcedureReturn #A_Ja
  EndSelect
  ProcedureReturn #A_Nein
EndProcedure

Procedure.i SelbsttestReste(ordner.s)
  ; zählt übrig gebliebene Zwischendateien (rekursiv)
  Protected n = 0, verz = ExamineDirectory(#PB_Any, ordner, "*"), name.s
  If verz
    While NextDirectoryEntry(verz)
      name = DirectoryEntryName(verz)
      If StartsWith(name, #SYS_TMP_PRAEFIX$) : n + 1 : EndIf
      If DirectoryEntryType(verz) = #PB_DirectoryEntry_Directory And name <> "." And name <> ".."
        n + SelbsttestReste(ordner + "/" + name)
      EndIf
    Wend
    FinishDirectory(verz)
  EndIf
  ProcedureReturn n
EndProcedure

Procedure SelbsttestWeiter()
  Protected *l.Liste = @Seite(0), i, n, *a.Auftrag, d.s = SelbsttestOrdner
  Protected NewList q.s()
  ; Jeder Schritt wartet, bis beide Seiten gelesen und alle Aufträge fertig sind
  If Seite(0)\Laedt Or Seite(1)\Laedt Or AuftraegeAktiv() > 0 : ProcedureReturn : EndIf
  SelbsttestSchritt + 1
  Select SelbsttestSchritt
    Case 1
      Gehe(0, SelbsttestOrdner) : Gehe(1, SelbsttestOrdner + "/unter")
    Case 2
      Pruefe(Bool(*l\Fehler = ""), "Testordner gelesen")
      Pruefe(Bool(*l\Anzahl = 1 + 1 + 1000 + 1), "Zeilen: .. + 1 Ordner + 1000 Dateien + Link (" + Str(*l\Anzahl) + ")")
      Pruefe(Bool(*l\Zeile(0)\Typ = #Typ_Hoch And *l\Zeile(1)\Typ = #Typ_Ordner), ".. oben, Ordner zuerst")
      Pruefe(Bool(*l\Zeile(2)\Name = "datei0001.txt" And *l\Zeile(11)\Name = "datei0010.txt"), "natürliche Sortierung")
      Pruefe(Bool(Seite(1)\Anzahl = 2 And Seite(1)\Zeile(1)\Name = "drin.txt"), "rechte Seite liest Unterordner")
      ; Markieren per Korb
      ListeMarkSetzen(*l, 2, #True) : ListeMarkSetzen(*l, 3, #True)
      Pruefe(Bool(MapSize(*l\Korb()) = 2), "2 markiert")
      ; Filter
      *l\Filter = "*0007*" : ListeSichtBauen(*l)
      Pruefe(Bool(*l\Anzahl = 2 And *l\Zeile(1)\Name = "datei0007.txt"), "Filter *0007* → .. + 1 Treffer")
      Pruefe(Bool(ListeKorbSichtbar(*l) = 0 And MapSize(*l\Korb()) = 2), "Filter blendet nur aus, Korb bleibt")
      *l\Filter = "" : ListeSichtBauen(*l)
      ; Sortieren absteigend nach Name
      *l\SortSpalte = #Spalte_Name : *l\SortAuf = #False : ListeSortieren(*l) : ListeSichtBauen(*l)
      Pruefe(Bool(*l\Zeile(1)\Typ = #Typ_Ordner And *l\Zeile(2)\Name = "verweis" And *l\Zeile(3)\Name = "datei1000.txt"), "absteigend: Ordner bleibt oben, dann z → a")
      *l\SortAuf = #True : ListeSortieren(*l) : ListeSichtBauen(*l)
      ; In den Ordner und wieder hoch: Cursor auf dem Ordner
      *l\Cursor = 1 : Oeffnen(0)
    Case 3
      Pruefe(Bool(PfadName(*l\Pfad) = "unter"), "Ordner betreten")
      Pruefe(Bool(MapSize(*l\Korb()) = 2), "Korb bleibt beim Ordnerwechsel")
      Hoch(0)
    Case 4
      Pruefe(Bool(*l\Zeile(*l\Cursor)\Name = "unter"), "nach oben: Cursor steht auf dem verlassenen Ordner")
      SeiteAktivieren(1)
      Pruefe(Bool(MapSize(Seite(0)\Korb()) = 0 And Aktiv = 1), "Seitenwechsel leert den Korb der verlassenen Seite")
      Gehe(1, SelbsttestOrdner + "/gibt-es-nicht")
    Case 5
      Pruefe(Bool(Seite(1)\Fehler <> ""), "nicht vorhandener Ordner → Fehlerzeile („" + Seite(1)\Fehler + "“)")
      ; Anordnung: schmal → untereinander, breit → nebeneinander
      ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 700, 700) : Anordnen()
      Protected NewList c.Eintrag()
      n = CacheLesen(SelbsttestOrdner, c())
      Pruefe(Bool(n And ListSize(c()) = 1002), "Cache: großer Ordner gemerkt (" + Str(ListSize(c())) + " Einträge)")
      Pruefe(Bool(Not CacheLesen(SelbsttestOrdner + "/unter", c())), "Cache: kleiner Ordner nicht gemerkt")
      Pruefe(Bool(Anordnung = #Anordnung_Unter), "schmales Fenster → untereinander")
      ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 1500, 700) : Anordnen()
      Pruefe(Bool(Anordnung = #Anordnung_Neben), "breites Fenster → nebeneinander")
      ; Einstellungen speichern und wieder lesen
      Speichern()
      Protected e.Einstellungen
      EinstLaden(@e)
      Pruefe(Bool(e\PfadLinks = PfadNormal(SelbsttestOrdner) And e\AktivRechts = 1), "Einstellungen gespeichert (Pfad, aktive Seite)")
    Case 6
      ; --- Stufe 2: Dateiaktionen (nur im Wegwerf-Ordner) ---
      AuftragFrageHandler = @SelbsttestAntwort()
      Gehe(0, d) : Gehe(1, d + "/unter")
      SeiteAktivieren(0)
    Case 7
      For i = 2 To 4 : ListeMarkSetzen(@Seite(0), i, #True) : Next      ; datei0001..0003
      AktionAuftrag(#Art_Kopieren)
    Case 8
      Pruefe(Bool(FileSize(d + "/unter/datei0001.txt") = 0 And FileSize(d + "/unter/datei0003.txt") = 0), "Kopieren: 3 Dateien im Ziel")
      Pruefe(Bool(FileSize(d + "/datei0001.txt") = 0), "Kopieren: Quelle bleibt")
      Pruefe(Bool(MapSize(Seite(0)\Korb()) = 0), "Korb nach dem Start geleert")
      For i = 2 To 4 : ListeMarkSetzen(@Seite(0), i, #True) : Next
      AktionAuftrag(#Art_Kopieren)                                       ; → Konflikte → „Beide behalten“
    Case 9
      Pruefe(Bool(FileSize(d + "/unter/datei0001 (2).txt") = 0), "Konflikt „Beide behalten“ → „datei0001 (2).txt“")
      Gehe(0, d, "datei0005.txt")
    Case 10
      AktionAuftrag(#Art_Verschieben)                                    ; Cursorzeile datei0005 → unter
    Case 11
      Pruefe(Bool(FileSize(d + "/unter/datei0005.txt") = 0 And FileSize(d + "/datei0005.txt") = -1), "Verschieben: Quelle weg, Ziel da")
      If CreateFile(0, d + "/wegwerf.txt") : CloseFile(0) : EndIf
      AddElement(q()) : q() = d + "/wegwerf.txt"
      AuftragNeu(#Art_Papierkorb, d, q()) : AuftraegePlanen()
    Case 12
      Pruefe(Bool(FileSize(d + "/wegwerf.txt") = -1), "Papierkorb: Datei weg")
      AddElement(q()) : q() = d + "/unter"
      *a = AuftragNeu(#Art_Packen, d, q()) : *a\ZielName = "u.zip" : AuftraegePlanen()
    Case 13
      Pruefe(Bool(FileSize(d + "/u.zip") > 0), "Packen: u.zip angelegt")
      AddElement(q()) : q() = d + "/u.zip"
      CreateDirectory(d + "/aus")
      AuftragNeu(#Art_Auspacken, d + "/aus", q()) : AuftraegePlanen()     ; wie Original: direkt in den Zielordner
    Case 14
      Pruefe(Bool(FileSize(d + "/aus/unter/drin.txt") = 1), "Auspacken direkt in den Zielordner: aus/unter/drin.txt")
      Pruefe(Bool(SelbsttestReste(d) = 0), "keine Zwischendateien übrig")
      LockMutex(AuftragMutex)
      n = 0 : ForEach AuftragListe() : *a = AuftragListe() : If *a\Status <> #St_Fertig : n + 1 : EndIf : Next
      UnlockMutex(AuftragMutex)
      Pruefe(Bool(n = 0), "alle Aufträge ohne Probleme fertig")
      ; Messung: wie lange dauern Neuzeichnen und Anordnen? (Ruckeln beim Fensterziehen)
      Protected tz.q = ElapsedMilliseconds()
      For i = 1 To 20 : ListeZeichnen(@Seite(0)) : Next
      PrintN("  MESSUNG Liste zeichnen (1000 Dateien): " + StrD((ElapsedMilliseconds() - tz) / 20.0, 1) + " ms")
      tz = ElapsedMilliseconds()
      For i = 1 To 20 : LeisteZeichnen(@Leiste) : Next
      PrintN("  MESSUNG Seitenleiste zeichnen: " + StrD((ElapsedMilliseconds() - tz) / 20.0, 1) + " ms")
      tz = ElapsedMilliseconds()
      For i = 1 To 20 : Anordnen() : Next
      PrintN("  MESSUNG Anordnen gesamt: " + StrD((ElapsedMilliseconds() - tz) / 20.0, 1) + " ms")
      tz = ElapsedMilliseconds()
      For i = 1 To 20
        ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 1400 + (i % 2) * 37, 760 + (i % 2) * 23)   ; löst Anordnen selbst aus
      Next
      PrintN("  MESSUNG Größe ändern + Anordnen (echte Größenänderung): " + StrD((ElapsedMilliseconds() - tz) / 20.0, 1) + " ms")
      tz = ElapsedMilliseconds()
      For i = 1 To 20 : ResizeGadget(#G_ListeL, #PB_Ignore, #PB_Ignore, 600 + (i % 2) * 40, 600 + (i % 2) * 30) : ListeZeichnen(@Seite(0)) : Next
      PrintN("  MESSUNG Canvas-Größe + Neuzeichnen: " + StrD((ElapsedMilliseconds() - tz) / 20.0, 1) + " ms")
      ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 1400, 760) : Anordnen()   ; Messung aufräumen
      AuftragFrageHandler = 0
    Case 15
      Seite(0)\Cursor = 0 : Seite(0)\Oben = 0
      Gehe(0, d, "datei0900.txt")                  ; wie nach Umbenennen/Neu: genannte Zeile muss ins Bild
      Pruefe(Bool(Seite(0)\Laedt And Seite(0)\LaedtStill), "Neuladen desselben Ordners läuft still (kein „lädt …“)")
    Case 16
      n = ListeSichtZeilen(@Seite(0))
      Pruefe(Bool(Seite(0)\Zeile(Seite(0)\Cursor)\Name = "datei0900.txt" And Seite(0)\Cursor >= Seite(0)\Oben And Seite(0)\Cursor < Seite(0)\Oben + n), "genannte Zeile nach dem Neuladen im Bild (Cursor " + Str(Seite(0)\Cursor) + ", Oben " + Str(Seite(0)\Oben) + ")")
      Pruefe(Bool(Seite(0)\ZaehlDateien + Seite(0)\ZaehlOrdner + Seite(0)\ZaehlLinks = ListSize(Seite(0)\Alle())), "Fußzeilen-Zähler stimmen mit der Liste überein")
      ; von außen anlegen: der 2-s-Abgleich muss es ohne Zutun zeigen (Original P-71)
      If CreateFile(0, d + "/von-aussen.txt") : CloseFile(0) : EndIf
      Seite(0)\Cursor = 0 : Seite(0)\Oben = 500                         ; weggerollt, Auswahl oben (Mike 20.12.2026)
    Case 17 To 119
      ; warten, bis der Abgleich (2 s, im Hintergrund 10 s) die Datei zeigt
      For i = 0 To Seite(0)\Anzahl - 1
        If Seite(0)\Zeile(i)\Name = "von-aussen.txt"
          Pruefe(#True, "automatisch aktualisiert: von außen angelegte Datei erscheint (nach " + Str((SelbsttestSchritt - 16) * 150) + " ms)")
          Pruefe(Bool(Seite(0)\Oben = 500), "automatisch aktualisiert: Rollposition bleibt stehen (Oben " + Str(Seite(0)\Oben) + ", soll 500)")
          SelbsttestSchritt = 120 : Break
        EndIf
      Next
    Case 120
      Pruefe(#False, "automatisch aktualisiert: von außen angelegte Datei erscheint")
    Case 121
      ; Bildschirmfoto möglich machen: Fenster kurz stehen lassen, dann Ende
      If ProgramParameter(2) = "--zeigen"
        Gehe(0, SelbsttestOrdner) : Gehe(1, SelbsttestOrdner + "/unter")
        SeiteAktivieren(0)
        ListeMarkSetzen(@Seite(0), 3, #True) : ListeMarkSetzen(@Seite(0), 4, #True)
      EndIf
    Case 122
      ; Listen als Bild speichern (SIMPLINC_PB_BILD=<Pfad ohne Endung>): Sichtprüfung ohne Bildschirm, auch wenn er
      ; gesperrt ist. Schmale Liste dazu: Einstellung TeilungQuer im Wegwerf-Ordner vorgeben.
      If GetEnvironmentVariable("SIMPLINC_PB_BILD") <> ""
        ListenZeichnen()
        For i = 0 To 1
          n = CreateImage(#PB_Any, Seite(i)\Breite, Seite(i)\Hoehe)
          If n
            If StartDrawing(ImageOutput(n))
              DrawImage(GetGadgetAttribute(Seite(i)\Gadget, #PB_Canvas_Image), 0, 0, Seite(i)\Breite, Seite(i)\Hoehe)
              StopDrawing()
            EndIf
            SaveImage(n, GetEnvironmentVariable("SIMPLINC_PB_BILD") + "-" + Str(i) + ".png", #PB_ImagePlugin_PNG)
            FreeImage(n)
          EndIf
        Next
        ; Spalten dürfen sich nie überlappen und der Name behält seine Mindestbreite
        Protected sxArt, sxGr, sxDat, sEnde
        ListeSpalten(@Seite(0), @sxArt, @sxGr, @sxDat, @sEnde)
        PrintN("  BILD Seite 0: Breite " + Str(Seite(0)\Breite) + " px, Name bis " + Str(sxArt) + ", Größe ab " + Str(sxGr) + ", Datum ab " + Str(sxDat) + ", Ende " + Str(sEnde))
      EndIf
    Case 130
      If ProgramParameter(3) = "--dialoge" : AuftraegeFensterOeffnen() : EndIf
    Case 145
      If ProgramParameter(3) = "--dialoge"
        CloseWindow(#Fenster_Auftraege)
        Protected f.Frage
        AuftragKonfliktFuellen(@f, d + "/datei0002.txt", d + "/unter/datei0001.txt")
        DialogOffen = #True : DialogKonflikt(@f) : DialogOffen = #False
      EndIf
    Case 175
      If ProgramParameter(3) = "--dialoge" And IsWindow(#D_Fenster) : PostEvent(#PB_Event_CloseWindow, #D_Fenster, 0) : EndIf
    Case 190
      If ProgramParameter(3) = "--dialoge"
        ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 760, 820) : Anordnen()
      EndIf
    Default
      If SelbsttestSchritt >= IIfI(Bool(ProgramParameter(2) = "--zeigen"), 400, 125)
        PrintN(IIfS(Bool(SelbsttestFehler = 0), "SELBSTTEST BESTANDEN", "SELBSTTEST: " + Str(SelbsttestFehler) + " Fehler"))
        Beenden = #True
      EndIf
  EndSelect
EndProcedure

; --- Start -----------------------------------------------------------------------------------------------------------
Procedure Starten()
  Protected flags = #PB_Window_SystemMenu | #PB_Window_SizeGadget | #PB_Window_MinimizeGadget | #PB_Window_MaximizeGadget | #PB_Window_Invisible
  Protected x, y, n
  If ProgramParameter(0) = "--selbsttest"
    Selbsttest = #True
    SelbsttestOrdner = PfadNormal(ProgramParameter(1))
    If GetEnvironmentVariable("SIMPLINC_PB_CONFIG_DIR") = "" Or SelbsttestOrdner = ""
      PrintN("Selbsttest nur mit SIMPLINC_PB_CONFIG_DIR und Testordner (schützt echte Einstellungen).")
      End 2
    EndIf
  EndIf
  EinstLaden(@Einst)
  ; Einzelinstanz (DeepSeek-Befund 3): Sperre im Einstellungsordner, solange die App läuft
  Global InstanzFd = SysOeffnenSperrdatei(EinstOrdner() + "instanz.lock")
  If InstanzFd < 0 Or SysFlock(InstanzFd, #SYS_LOCK_EX | #SYS_LOCK_NB) <> 0
    MessageRequester(#APPNAME$, #APPNAME$ + " läuft bereits.")
    End 3
  EndIf
  Global ResteGeloescht = JournalAufraeumen(EinstOrdner() + "journal.json")
  n = EinstLesezeichenUebernehmen(@Einst)
  If EinstAllesUebernehmen(@Einst) : n + 1 : EndIf          ; einmalig alle SimpliNC-Einstellungen (Ersatz)
  If n Or Not Einst\LesezeichenUebernommen Or Not Einst\AllesUebernommen : EinstSpeichern(@Einst) : EndIf

  ThemaSetzen(Einst\Thema)
  ThemaSchriften(Einst\SchriftName, Einst\SchriftGroesse)
  ; Fensterposition nur übernehmen, wenn sie noch auf einem Bildschirm liegt
  x = Einst\FensterX : y = Einst\FensterY
  If x < 0 Or y < 0 Or ExamineDesktops() = 0 Or x > DesktopUnscaledX(DesktopWidth(0)) + 2000
    x = #PB_Ignore : y = #PB_Ignore : flags | #PB_Window_ScreenCentered
  EndIf
  If Not OpenWindow(#Fenster, IIfI(Bool(x = #PB_Ignore), 0, x), IIfI(Bool(y = #PB_Ignore), 0, y), MaxI(640, Einst\FensterB), MaxI(420, Einst\FensterH), #APPNAME$ + " " + #VERSION$, flags)
    End 1
  EndIf
  WindowBounds(#Fenster, 560, 380, #PB_Ignore, #PB_Ignore)
  LeserFenster = #Fenster
  AuftragFenster = #Fenster
  DialogHaupt = #Fenster

  CanvasGadget(#G_Leiste, 0, 0, 10, 10)
  CanvasGadget(#G_LeisteGriff, 0, 0, 5, 10)
  StringGadget(#G_Filter, 0, 0, 10, 10, "")
  SetGadgetAttribute(#G_Filter, #PB_String_MaximumLength, 200)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    CocoaMessage(0, GadgetID(#G_Filter), "setPlaceholderString:$", @"Filter …")
  CompilerEndIf
  TextGadget(#G_Frei, 0, 0, 10, 10, "")
  CanvasGadget(#G_ListeL, 0, 0, 10, 10, #PB_Canvas_Keyboard)
  CanvasGadget(#G_ListeR, 0, 0, 10, 10, #PB_Canvas_Keyboard)
  CanvasGadget(#G_Griff, 0, 0, 10, 10)
  ButtonGadget(#G_Stop, 0, 0, 10, 10, "✕")        
  ButtonGadget(#G_Kopieren, 0, 0, 10, 10, "⧉")    
  ButtonGadget(#G_Verschieben, 0, 0, 10, 10, "✥") 
  ButtonGadget(#G_Anfang, 0, 0, 10, 10, "⤒")       : GadgetToolTip(#G_Anfang, "Zum Anfang der aktiven Dateiseite")
  ButtonGadget(#G_Ende, 0, 0, 10, 10, "⤓")         : GadgetToolTip(#G_Ende, "Zum Ende der aktiven Dateiseite")
  ButtonGadget(#G_Stern, 0, 0, 10, 10, "☆")        : GadgetToolTip(#G_Stern, "Lesezeichen / Orte")
  ButtonGadget(#G_Auftraege, 0, 0, 10, 10, "☰")   
  ButtonGadget(#G_Papierkorb, 0, 0, 10, 10, "🗑") 
  ButtonGadget(#G_Zahnrad, 0, 0, 10, 10, "⚙")      : GadgetToolTip(#G_Zahnrad, "Einstellungen")
  ButtonGadget(#G_Ansicht, 0, 0, 10, 10, "↕")
  ButtonGadget(#G_Info, 0, 0, 10, 10, "Info")
  ButtonGadget(#G_Editor, 0, 0, 10, 10, "Editor")
  ButtonGadget(#G_NeuOrdner, 0, 0, 10, 10, "Neuer Ordner")
  ButtonGadget(#G_NeuDatei, 0, 0, 10, 10, "Neue Datei")
  ButtonGadget(#G_Packen, 0, 0, 10, 10, "Packen")
  ButtonGadget(#G_Auspacken, 0, 0, 10, 10, "Auspacken")
  CanvasGadget(#G_TitelFortschritt, 0, 0, 260, 22)
  GadgetToolTip(#G_TitelFortschritt, "Aufträge & Fortschritt anzeigen (klicken)")
  StringGadget(#G_PfadEingabe, 0, 0, 100, 22, "")
  HideGadget(#G_PfadEingabe, #True)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    MacTitelleisteEinhaengen(#Fenster, #G_TitelFortschritt, 260)
  CompilerElse
    HideGadget(#G_TitelFortschritt, #True)
  CompilerEndIf
  Global SchriftSymbole = LoadFont(#PB_Any, "Apple Symbols", 20)
  For n = #G_Stop To #G_Ansicht : SetGadgetFont(n, FontID(SchriftSymbole)) : Next
  GadgetToolTip(#G_Info, "Eigenschaften") : GadgetToolTip(#G_Editor, "Im Texteditor öffnen (ohne Datei: neuer Text)")
  GadgetToolTip(#G_NeuOrdner, "Neuer Ordner im aktiven Ordner") : GadgetToolTip(#G_NeuDatei, "Neue leere Datei im aktiven Ordner")
  GadgetToolTip(#G_Packen, "Auswahl als ZIP packen") : GadgetToolTip(#G_Auspacken, "Archiv in einen neuen Ordner auspacken")
  GadgetToolTip(#G_Stop, "Kopieren / Verschieben abbrechen · mit Rückfrage")
  GadgetToolTip(#G_Kopieren, "Kopieren") : GadgetToolTip(#G_Verschieben, "Verschieben")
  GadgetToolTip(#G_Auftraege, "Aufträge und letzte Ergebnisse") : GadgetToolTip(#G_Papierkorb, "In den Papierkorb")
  DisableGadget(#G_Stop, #True)

  ; Menüleiste (macOS: App-Menü mit Über / Einstellungen / Beenden)
  If CreateMenu(#M_Haupt, WindowID(#Fenster))
    MenuTitle("Ablage")
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
      MenuItem(#PB_Menu_About, "Über " + #APPNAME$)
      MenuItem(#PB_Menu_Preferences, "Einstellungen …")
      MenuItem(#PB_Menu_Quit, "Beenden")
    CompilerElse
      MenuItem(#MP_Einstellungen, "Einstellungen …")
    CompilerEndIf
    MenuItem(#MP_Aktualisieren, "Aktualisieren")
    MenuItem(#MP_PfadEingabeOeffnen, "Pfad eingeben …" + #TAB$ + IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "Cmd+L", "Ctrl+L"))
    MenuItem(#MP_ServerVerbinden, "Mit Server verbinden …")
    MenuItem(#MP_Auftraege, "Aufträge …")
  EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Command | #PB_Shortcut_L, #MP_PfadEingabeOeffnen)
  CompilerElse
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Control | #PB_Shortcut_L, #MP_PfadEingabeOeffnen)
  CompilerEndIf

  BindGadgetEvent(#G_ListeL, @ListeDragStartGebunden(), #PB_EventType_DragStart)
  BindGadgetEvent(#G_ListeR, @ListeDragStartGebunden(), #PB_EventType_DragStart)
  BindGadgetEvent(#G_ListeL, @ListeMausBewegtGebunden(), #PB_EventType_MouseMove)
  BindGadgetEvent(#G_ListeR, @ListeMausBewegtGebunden(), #PB_EventType_MouseMove)
  BindGadgetEvent(#G_Griff, @GriffDragStartGebunden(), #PB_EventType_DragStart)
  BindGadgetEvent(#G_LeisteGriff, @LeisteGriffDragStartGebunden(), #PB_EventType_DragStart)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    MacDragEndeHandler = @DragBeendet()
  CompilerEndIf
  ; Ablegen ebenfalls gebunden: findet es während eines Drag-Vorgangs statt, erreicht es die Hauptschleife ggf. erst später
  BindEvent(#PB_Event_GadgetDrop, @AblegenGebunden(), #Fenster)
  EnableGadgetDrop(#G_ListeL, #PB_Drop_Files, #PB_Drag_Copy | #PB_Drag_Move)
  EnableGadgetDrop(#G_ListeR, #PB_Drop_Files, #PB_Drag_Copy | #PB_Drag_Move)
  EnableGadgetDrop(#G_Leiste, #PB_Drop_Files, #PB_Drag_Copy | #PB_Drag_Link)
  CacheOeffnen()
  LeserSignatur = @SignaturBilden()
  MacErsterKlickZulassen(#G_ListeL)            ; erster Klick ins inaktive Fenster wirkt sofort (Original P-54)
  AddWindowTimer(#Fenster, 4, 2000)            ; Ordner-Abgleich alle 2 s (Original H-01)
  ListeNeu(@Seite(0), #G_ListeL, 0)
  ListeNeu(@Seite(1), #G_ListeR, 1)
  Seite(0)\SortSpalte = Einst\SortLinksSpalte : Seite(0)\SortAuf = Einst\SortLinksAuf
  Seite(1)\SortSpalte = Einst\SortRechtsSpalte : Seite(1)\SortAuf = Einst\SortRechtsAuf
  LeisteNeu(@Leiste, #G_Leiste)
  Aktiv = Bool(Einst\AktivRechts)
  Seite(Aktiv)\Aktiv = #True

  ThemaAnwenden()
  BindEvent(#PB_Event_SizeWindow, @GroesseGeaendert(), #Fenster)
  Anordnen()
  OrteNeu()
  HideWindow(#Fenster, #False)
  If Not Selbsttest
    Gehe(0, Einst\PfadLinks)
    Gehe(1, Einst\PfadRechts)
    If GetEnvironmentVariable("SIMPLINC_PB_FOTO") <> "" And GetEnvironmentVariable("SIMPLINC_PB_CONFIG_DIR") <> ""
      AddWindowTimer(#Fenster, 7, 600)
    EndIf
  Else
    AddWindowTimer(#Fenster, 1, 150)
  EndIf
  SetActiveGadget(Seite(Aktiv)\Gadget)
  Anordnen()
EndProcedure

Procedure Ende()
  Speichern()
  LeserAnhalten(2000)
  CacheSchliessen()
  If Selbsttest : End IIfI(Bool(SelbsttestFehler = 0), 0, 1) : EndIf
  End 0
EndProcedure

Procedure SignaturErgebnis(*s.SigAuftrag)
  Protected s = *s\Seite, ziel.s
  SigWartet(s) = #False
  If PfadNormal(*s\Pfad) = PfadNormal(Seite(s)\Pfad) And Not Seite(s)\Laedt
    If *s\Signatur = "WEG"
      ; Ordner verschwunden (Laufwerk ausgeworfen?) → zum nächsten vorhandenen Elternordner
      ziel = PfadEltern(Seite(s)\Pfad)
      While ziel <> "/" And FileSize(ziel) <> -2 : ziel = PfadEltern(ziel) : Wend
      If FileSize(ziel) <> -2 : ziel = GetHomeDirectory() : EndIf
      MeldungZeigen("Ordner nicht mehr vorhanden (Laufwerk ausgeworfen?) – zurück zu " + ziel, 5000)
      Gehe(s, ziel)
    ElseIf *s\Signatur <> ""
      If SigBasis(s) = ""
        SigBasis(s) = *s\Signatur
      ElseIf SigBasis(s) <> *s\Signatur
        SigBasis(s) = *s\Signatur
        Aktualisieren(s)                                ; still neu einlesen, ohne Meldung
      EndIf
    EndIf
  EndIf
  FreeStructure(*s)
EndProcedure

; --- Ereignisse -----------------------------------------------------------------------------------------------------
; Verarbeite() bedient die Hauptschleife UND die Schleifen offener Dialoge (DialogNebenbei), damit keine Meldung der
; Hintergrund-Aufträge verloren geht. Fragen der Aufträge werden nur vorgemerkt und nacheinander gestellt.
Procedure Verarbeite(ev.i)
  Protected g, typ, ziel.s, *a.Auftrag
  Select ev
    Case #PB_Event_CloseWindow
      Select EventWindow()
        Case #Fenster_Auftraege : AuftraegeFensterSchliessen()
        Case #Fenster : If Not DialogOffen : Beenden = #True : EndIf
      EndSelect
    Case #PB_Event_SizeWindow
      If EventWindow() = #Fenster_Auftraege : AuftraegeFensterGroesse() : EndIf
    Case #PB_Event_Menu
      If Not DialogOffen : MenueEreignis(EventMenu()) : EndIf
    Case #PB_Event_Timer
      If EventWindow() = #Fenster_Auftraege
        AuftraegeFuellen() : AktionTitel()
      ElseIf EventTimer() = 3
        RemoveWindowTimer(#Fenster, 3) : Meldung = "" : AktionTitel()
      ElseIf EventTimer() = 5
        GriffTakt()
      ElseIf EventTimer() = 8
        LeisteGriffTakt()
      ElseIf EventTimer() = 6
        RemoveWindowTimer(#Fenster, 6)
        TitelPilleZeichnen(#True)
      ElseIf EventTimer() = 7
        If Not Seite(0)\Laedt And Not Seite(1)\Laedt
          RemoveWindowTimer(#Fenster, 7)
          ListeMarkSetzen(@Seite(0), 2, #True) : ListeMarkSetzen(@Seite(0), 3, #True)
          If GetEnvironmentVariable("SIMPLINC_PB_FOTO_DIALOG") = "1"
            ; Demo-Aufträge für saubere Dokumentation (nur mit Wegwerf-Konfiguration)
            Protected NewList dq1.s(), NewList dq2.s(), *da1.Auftrag, *da2.Auftrag
            AddElement(dq1()) : dq1() = "/tmp/SimpliNC-Demo/Projekte/Bericht_2026.pdf"
            AddElement(dq1()) : dq1() = "/tmp/SimpliNC-Demo/Projekte/Praesentation.key"
            AddElement(dq1()) : dq1() = "/tmp/SimpliNC-Demo/Projekte/Release_v0.4.zip"
            AddElement(dq1()) : dq1() = "/tmp/SimpliNC-Demo/Projekte/Handbuch.md"
            *da1 = AuftragNeu(#Art_Kopieren, "/tmp/SimpliNC-Demo/Backup", dq1())
            *da1\Status = #St_Laeuft : *da1\DateienGesamt = 8 : *da1\DateienFertig = 5
            *da1\BytesGesamt = 12800000000 : *da1\BytesFertig = 8192000000
            *da1\StartMs = ElapsedMilliseconds() - 28000
            AuftragAktuell(*da1, "/tmp/SimpliNC-Demo/Projekte/Release_v0.4.zip")
            AddElement(dq2()) : dq2() = "/tmp/SimpliNC-Demo/Projekte/Archiv"
            AddElement(dq2()) : dq2() = "/tmp/SimpliNC-Demo/Projekte/Bilder"
            *da2 = AuftragNeu(#Art_Kopieren, "/tmp/SimpliNC-Demo/Backup/Archiv_2026", dq2())
            *da2\Status = #St_Wartet
            AktionTitel() : TitelPilleZeichnen(#True)
            ListenZeichnen() : MacJetztAnzeigen(#Fenster)
            CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
              If GetEnvironmentVariable("SIMPLINC_PB_FOTO_PILLE") <> ""
                MacFensterFoto(#Fenster, GetEnvironmentVariable("SIMPLINC_PB_FOTO_PILLE"))
              EndIf
              AuftraegeFensterOeffnen(#True)
              AuftraegeFuellen(#True) : MacJetztAnzeigen(#Fenster_Auftraege)
              MacFensterFoto(#Fenster_Auftraege, GetEnvironmentVariable("SIMPLINC_PB_FOTO"))
              CloseWindow(#Fenster_Auftraege)
            CompilerEndIf
            *da1\Status = #St_Fertig : *da2\Status = #St_Fertig
          Else
            ListenZeichnen() : MacJetztAnzeigen(#Fenster)
            CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
              MacFensterFoto(#Fenster, GetEnvironmentVariable("SIMPLINC_PB_FOTO"))
            CompilerEndIf
          EndIf
          Beenden = #True
        EndIf
      ElseIf EventTimer() = 4
        If ThemaFolgtSystem(Einst\Thema) And Not DialogOffen
          If ThemaSystemDunkel() <> ThemaDunkel
            ThemaAnwenden() : Anordnen() : LeisteZeichnen(@Leiste) : MacJetztAnzeigen(#Fenster)
          EndIf
        EndIf
        ; Laufwerke live abgleichen (USB, DMG, Finder-gemountete NAS/Server erscheinen/verschwinden innerhalb 2 s)
        If Not Selbsttest And Not DialogOffen And GetWindowState(#Fenster) <> #PB_Window_Minimize
          Protected lwSig.s = OrtLaufwerkeSignatur()
          If lwSig <> LetzteLaufwerkSig
            OrteNeu()
          EndIf
        EndIf
        For g = 0 To 1                               ; stilles Neuladen dauert länger als 1 s → doch „lädt …“ zeigen
          If Seite(g)\Laedt And Seite(g)\LaedtStill And ElapsedMilliseconds() - Seite(g)\LaedtSeit > 1000
            Seite(g)\LaedtStill = #False : ListeZeichnen(@Seite(g))
          EndIf
        Next
        If GetWindowState(#Fenster) <> #PB_Window_Minimize And AuftraegeAktiv() = 0 And Not DialogOffen
          SignaturTakt(Seite(0)\Pfad, Seite(1)\Pfad, Bool(GetActiveWindow() >= 0), Seite(0)\Laedt, Seite(1)\Laedt)
        EndIf
      ElseIf Selbsttest And EventTimer() = 1
        SelbsttestWeiter()
      EndIf
    Case #PB_Event_ActivateWindow
      If EventWindow() = #Fenster And Not Selbsttest And Not DialogOffen
        OrteNeu()
      EndIf
    Case #Ereignis_OrdnerGelesen
      OrdnerGelesen(EventData())
    Case #Ereignis_FreiGelesen
      FreiGelesen(EventData())
    Case #Ereignis_Signatur
      SignaturErgebnis(EventData())
    Case #Ereignis_AuftragStand
      AktionTitel()
      AuftraegeFuellen()
    Case #Ereignis_AuftragFrage
      AddElement(FragenOffen()) : FragenOffen() = EventData()
    Case #Ereignis_AuftragFertig
      AktionAuftragFertig(EventData())
    Case #Ereignis_Ausgeworfen
      Protected *ae.AuswerfenErgebnis = EventData()
      If *ae
        If *ae\Ok
          MeldungZeigen("„" + *ae\Name + "“ wurde sicher ausgeworfen.", 4000)
        Else
          MeldungZeigen("Auswerfen fehlgeschlagen: " + *ae\Fehler, 6000)
        EndIf
        OrteNeu()
        FreeStructure(*ae)
      EndIf
    Case #PB_Event_Gadget
      If DialogOffen : ProcedureReturn : EndIf
      g = EventGadget() : typ = EventType()
      Select EventWindow()
        Case #Fenster_Auftraege
          Select g
            Case #G_ACanvas : AuftraegeCanvasEreignis(typ)
            Case #G_ANacheinander
              AuftragWarteschlange = Bool(GetGadgetState(#G_ANacheinander) <> 0)
              AuftraegePlanen() : AktionTitel() : AuftraegeFuellen(#True)
            Case #G_AErledigteWeg
              AuftraegeErledigteEntfernen()
              AuftraegeFuellen(#True)
              TitelPilleZeichnen(#True)
            Case #G_ASchliessen : AuftraegeFensterSchliessen()
          EndSelect
        Default
          Select g
            Case #G_ListeL : ListenEreignis(0, typ)
            Case #G_ListeR : ListenEreignis(1, typ)
            Case #G_Griff : GriffEreignis(typ)
            Case #G_LeisteGriff : LeisteGriffEreignis(typ)
            Case #G_Leiste
              Select LeisteEreignis(@Leiste, #Fenster, typ)
                Case #LSA_Oeffnen
                  If Leiste\KlickPfad <> "" : Gehe(Aktiv, Leiste\KlickPfad) : SetActiveGadget(Seite(Aktiv)\Gadget) : EndIf
                Case #LSA_Kontext
                  LeisteKontextMenue()
              EndSelect
            Case #G_Filter
              If typ = #PB_EventType_Change
                Seite(Aktiv)\Filter = GetGadgetText(#G_Filter)
                ListeSichtBauen(@Seite(Aktiv))
                ListeZeichnen(@Seite(Aktiv))
                StapelhoehenNachziehen()
              EndIf
            Case #G_Anfang : Seite(Aktiv)\Cursor = 0 : ListeCursorZeigen(@Seite(Aktiv)) : ListeZeichnen(@Seite(Aktiv))
            Case #G_Ende : Seite(Aktiv)\Cursor = MaxI(0, Seite(Aktiv)\Anzahl - 1) : ListeCursorZeigen(@Seite(Aktiv)) : ListeZeichnen(@Seite(Aktiv))
            Case #G_Stern : SterneMenue()
            Case #G_Zahnrad : EinstFensterOeffnen()
            Case #G_Ansicht
              ManuellAnordnung = IIfI(Bool(Anordnung = #Anordnung_Neben), #Anordnung_Unter, #Anordnung_Neben)
              Anordnen()
            Case #G_Kopieren : AktionAuftrag(#Art_Kopieren)
            Case #G_Verschieben : AktionAuftrag(#Art_Verschieben)
            Case #G_Papierkorb : AktionAuftrag(#Art_Papierkorb)
            Case #G_Stop : AktionStopp()
            Case #G_Auftraege : AuftraegeFensterOeffnen()
            Case #G_Info : AktionInfo()
            Case #G_Editor : AktionEditor()
            Case #G_NeuOrdner : AktionNeuerOrdner()
            Case #G_NeuDatei : AktionNeueDatei()
            Case #G_Packen : AktionPacken()
            Case #G_Auspacken : AktionAuspacken()
            Case #G_TitelFortschritt : TitelPilleEreignis(typ)
            Case #G_PfadEingabe
              If typ = #PB_EventType_LostFocus : PfadEingabeSchliessen() : EndIf
          EndSelect
          If g >= #G_Stop And g <= #G_Auspacken : SetActiveGadget(Seite(Aktiv)\Gadget) : EndIf
      EndSelect
  EndSelect
EndProcedure

; --- Ereignisschleife ------------------------------------------------------------------------------------------------
Starten()
DialogNebenbei = @Verarbeite()
If ResteGeloescht > 0
  DialogWahl(#APPNAME$, Str(ResteGeloescht) + " unvollständige Zwischendatei(en) aus einem abgebrochenen Lauf wurden entfernt.", "OK")
EndIf
Repeat
  Verarbeite(WaitWindowEvent())
  FragenAbarbeiten()
  If Beenden And Not Selbsttest
    If Not AktionBeendenErlaubt() : Beenden = #False : EndIf
  EndIf
Until Beenden
Ende()
