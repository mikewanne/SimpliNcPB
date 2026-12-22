; SimpliNC PB – Zweispalten-Dateimanager in PureBasic (Claude, 20.12.2026)
; Vorbild: SimpliNC 0.5.38 (Python/Qt). Plan: PLAN.md, Stand: UEBERGABE.md. Bauen: ./build.sh
; Ziel: genauer Ersatz für SimpliNC (nur macOS). Dateiaktionen laufen im Hintergrund (src/kern/auftraege.pbi).
EnableExplicit

#VERSION$ = "0.4.23"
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
XIncludeFile "src/kern/vorschau.pbi"
XIncludeFile "src/plattform/pdf.pbi"
XIncludeFile "src/plattform/bild.pbi"
XIncludeFile "src/plattform/drucken.pbi"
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
  #G_ListeM                   ; mittlere Liste (nur bei drei Fenstern bzw. im Ein-Fenster-Modus)
  #G_Griff
  #G_Griff2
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
  #M_ZielWahl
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
  #MP_ZielFenster0            ; Zielwahl: + Seite
  #MP_ZielFenster1
  #MP_ZielFenster2
  #MP_LeisteFenster0          ; Ort in einem bestimmten Fenster öffnen: + Seite
  #MP_LeisteFenster1
  #MP_LeisteFenster2
  #MP_VorOeffnen
  #MP_VorSpeichern
  #MP_VorDrucken
EndEnumeration
#MP_Favorit = 1000          ; + Index
#MP_FavoritWeg = 2000       ; + Index

Global Einst.Einstellungen
Global Dim Seite.Liste(2)          ; 0 links/oben, 1 rechts/unten, 2 Mitte (nur bei drei Fenstern/Ein-Fenster-Modus)
Global Leiste.Seitenleiste
Global Aktiv.i                    ; 0 links/oben, 1 rechts/unten, 2 Mitte
Global Anordnung.i = #Anordnung_Neben
Global ManuellAnordnung.i = -1    ; -1 = Automatik, sonst #Anordnung_* (nur für diese Sitzung)
Global Dim Ausstehend.s(2)        ; Cursorname nach dem nächsten Einlesen
#Ereignis_Ausgeworfen = #PB_Event_FirstCustomValue + 40

Structure AuswerfenErgebnis
  Pfad.s
  Name.s
  Ok.i
  Fehler.s
EndStructure

; Höhen folgen dem Inhalt, aber gerade von Hand gezogen: gilt bis zum nächsten Ordnerwechsel (Mike 22.12.2026)
Global HoehenVonHand.i                ; 0 = nein, sonst die Fensterzahl (2/3), für die gezogen wurde
Global HandOben.d, HandMitte.d        ; Anteile; bei zwei Fenstern zählt nur HandOben
Global GriffNr.i                      ; welcher Teiler: 0 = nach dem ersten Fenster, 1 = zwischen Mitte und unten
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
Global GriffB.i = 7                    ; Abstand/Teiler zwischen den Dateifenstern (setzt AnordnenInnen)
#LeisteGriffB = 5

; --- Hilfen ----------------------------------------------------------------------------------------------------------
Global FreiText.s
Procedure Titel()
  Protected t.s = #APPNAME$ + " " + #VERSION$
  If Einst\PfadImTitel : t + "  —  " + Seite(Aktiv)\Pfad : EndIf
  If Not Einst\ZeigeFusszeilen And Einst\FreiAnzeige = "title" And FreiText <> "" : t + "  ·  " + FreiText : EndIf
  SetWindowTitle(#Fenster, t)
EndProcedure

; --- Welche Fenster sind zu sehen? (Original F-10, F-11) ---
; Drei Fenster gibt es nur untereinander; nebeneinander bleibt es bei zwei.
Procedure.i FensterZahl()
  If Einst\FensterAnzahl = 1 : ProcedureReturn 1 : EndIf
  If Einst\FensterAnzahl = 3 And Anordnung = #Anordnung_Unter : ProcedureReturn 3 : EndIf
  ProcedureReturn 2
EndProcedure

Declare.i VsAlle()
Declare FokusListe()
Declare VsSchliessen()
Global VsPlatz.i = -1                  ; Seite, an deren Stelle gerade die Vorschau steht (-1 = keine)
Procedure.i SeiteSichtbar(s.i)
  If s = VsPlatz : ProcedureReturn #False : EndIf
  Select FensterZahl()
    Case 1 : ProcedureReturn Bool(s = Aktiv)
    Case 3 : ProcedureReturn #True
  EndSelect
  ProcedureReturn Bool(s <> 2)
EndProcedure

; Platz 1 … 3 von oben nach unten → Seite (oben 0, Mitte 2, unten 1)
Procedure.i SeiteAnPlatz(platz.i)
  Select platz
    Case 1 : ProcedureReturn 0
    Case 2 : ProcedureReturn 2
  EndSelect
  ProcedureReturn 1
EndProcedure

; Nächstes Fenster reihum (Tab-Taste)
Procedure.i SeiteNaechste(s.i)
  If FensterZahl() = 2 : ProcedureReturn Bool(s = 0) : EndIf
  Select s
    Case 0 : ProcedureReturn 2
    Case 2 : ProcedureReturn 1
  EndSelect
  ProcedureReturn 0
EndProcedure

; Tab überspringt das von der Vorschau verdeckte Fenster
Procedure.i SeiteTab(s.i)
  s = SeiteNaechste(s)
  If s = VsPlatz : s = SeiteNaechste(s) : EndIf
  ProcedureReturn s
EndProcedure

; Fenster für die Vorschau: das bisherige, wenn es noch passt, sonst das unterste bzw. andere – nie das aktive.
Procedure.i VsPlatzWaehlen(bisher.i, zahl.i)
  If bisher >= 0 And bisher <> Aktiv And (bisher <> 2 Or zahl = 3) : ProcedureReturn bisher : EndIf
  If zahl = 3 : ProcedureReturn IIfI(Bool(Aktiv = 1), 2, 1) : EndIf
  ProcedureReturn Bool(Aktiv = 0)
EndProcedure

Procedure.s FensterName(s.i)
  Select FensterZahl()
    Case 2 : ProcedureReturn "Fenster " + Str(s + 1)
    Case 3
      Select s
        Case 0 : ProcedureReturn "Fenster 1 (oben)"
        Case 2 : ProcedureReturn "Fenster 2 (Mitte)"
      EndSelect
      ProcedureReturn "Fenster 3 (unten)"
  EndSelect
  Select s
    Case 0 : ProcedureReturn "Fenster 1"
    Case 2 : ProcedureReturn "Fenster 2"
  EndSelect
  ProcedureReturn "Fenster 3"
EndProcedure

Procedure.s SeiteOrdnerName(s.i)
  Protected n.s = PfadName(Seite(s)\Pfad)
  If n = "" : n = Seite(s)\Pfad : EndIf
  ProcedureReturn n
EndProcedure

; Kommt die Seite als Ziel in Frage? Bei zwei Fenstern nie die unsichtbare Mitte.
Procedure.i SeiteIstZiel(s.i)
  ProcedureReturn Bool(Seite(s)\Pfad <> "" And (s <> 2 Or FensterZahl() <> 2))
EndProcedure

Procedure.i SeiteVonGadget(g.i)
  Select g
    Case #G_ListeR : ProcedureReturn 1
    Case #G_ListeM : ProcedureReturn 2
  EndSelect
  ProcedureReturn 0
EndProcedure

; --- Zielfenster wählen (Mike 22.12.2026) ---
; Bei zwei Fenstern ist das Ziel eindeutig. Sonst fragt ein kleines Menü; die Wahl führt die Aktion mit ZielVorgabe erneut aus.
Global ZielVorgabe.i = -1, ZielAktion.i
Procedure.i ZielSeite(von.i)
  If ZielVorgabe >= 0 And ZielVorgabe <> von : ProcedureReturn ZielVorgabe : EndIf
  ProcedureReturn SeiteNaechste(von)
EndProcedure

; Rückgabe #True: Menü steht offen, die Aktion kommt später mit gewähltem Ziel wieder.
; Mehrere Fenster möglich, oder die Vorschau verdeckt das Ziel: lieber fragen als unbemerkt woandershin kopieren.
Procedure.i ZielUnklar()
  ProcedureReturn Bool(FensterZahl() <> 2 Or VsPlatz >= 0 Or VsAlle())
EndProcedure

Procedure.i ZielFragen(aktion.i, text.s, von.i)
  Protected i, z
  If Not ZielUnklar() Or ZielVorgabe >= 0 : ProcedureReturn #False : EndIf
  ZielAktion = aktion
  If IsMenu(#M_ZielWahl) : FreeMenu(#M_ZielWahl) : EndIf
  CreatePopupMenu(#M_ZielWahl)
  For i = 1 To 3
    z = SeiteAnPlatz(i)
    If z <> von And SeiteIstZiel(z) : MenuItem(#MP_ZielFenster0 + z, text + FensterName(z) + ": " + SeiteOrdnerName(z)) : EndIf
  Next
  DisplayPopupMenu(#M_ZielWahl, WindowID(#Fenster))
  ProcedureReturn #True
EndProcedure

Procedure ListenZeichnen()
  Protected s
  For s = 0 To 2
    If SeiteSichtbar(s) : ListeZeichnen(@Seite(s)) : EndIf
  Next
EndProcedure

Procedure EinstUebernehmenListe()
  LBreiteArt = Einst\BreiteArt : LBreiteGroesse = Einst\BreiteGroesse : LBreiteDatum = Einst\BreiteDatum
  LZeigeArt = Einst\ZeigeArt : LZeigeGroesse = Einst\ZeigeGroesse : LZeigeDatum = Einst\ZeigeDatum
  LBequem = Einst\Bequem : LKompakt = Einst\Kompakt
  LOrdnerHervorheben = Einst\OrdnerHervorheben : LOrdnerFett = Einst\OrdnerFett : LDateienFett = Einst\DateienFett
  LKoepfe = Einst\ZeigeSpaltenkoepfe : LPfadzeile = Einst\ZeigePfadzeilen : LFusszeile = Einst\ZeigeFusszeilen
  AuftragSchonend = Einst\Schonend
  LKurzLeeren()                                          ; neue Schrift: gemerkte Textbreiten verwerfen
  SchriftFreigeben(@SchriftLeiste)
  If Einst\SeitenleisteSchrift > 0
    SchriftLaden(@SchriftLeiste, Einst\SchriftName, Einst\SeitenleisteSchrift)
  EndIf
EndProcedure

Procedure EinstAusListe()
  Einst\BreiteArt = LBreiteArt : Einst\BreiteGroesse = LBreiteGroesse : Einst\BreiteDatum = LBreiteDatum
  Einst\PfadLinks = Seite(0)\Pfad : Einst\PfadRechts = Seite(1)\Pfad
  Einst\AktivRechts = Aktiv
  Einst\SortLinksSpalte = Seite(0)\SortSpalte : Einst\SortLinksAuf = Seite(0)\SortAuf
  Einst\SortRechtsSpalte = Seite(1)\SortSpalte : Einst\SortRechtsAuf = Seite(1)\SortAuf
  If Seite(2)\Pfad <> ""                               ; die Mitte war in dieser Sitzung zu sehen
    Einst\PfadMitte = Seite(2)\Pfad
    Einst\SortMitteSpalte = Seite(2)\SortSpalte : Einst\SortMitteAuf = Seite(2)\SortAuf
  EndIf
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
Global Dim CursorZeigen.i(2)
; zeigen: Die Zeile cursorName nach dem Laden ins Bild holen (neu angelegt, umbenannt). Das automatische Aktualisieren
; ruft mit #False – dort bleibt die Rollposition stehen.
Procedure Gehe(s.i, pfad.s, cursorName.s = "", zeigen.i = #True)
  Protected still.i
  pfad = PfadNormal(pfad)
  If pfad = "" : pfad = "/" : EndIf
  If VsAlle() And Seite(s)\Pfad <> "" And PfadNormal(Seite(s)\Pfad) <> pfad : VsSchliessen() : EndIf     ; den neuen Ordner auch zeigen
  If PfadNormal(Seite(s)\Pfad) <> pfad
    Seite(s)\Filter = ""
    If s = Aktiv : SetGadgetText(#G_Filter, "") : EndIf
    Seite(s)\Oben = 0 : Seite(s)\Versatz = 0
    HoehenVonHand = 0                              ; neuer Ordner: Höhen wieder dem Inhalt anpassen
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

; Alle sichtbaren Fenster neu lesen (verdeckte werden beim Einblenden aufgefrischt)
Procedure AlleAktualisieren()
  Protected s
  For s = 0 To 2
    If SeiteSichtbar(s) And Seite(s)\Pfad <> "" : Aktualisieren(s) : EndIf
  Next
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

Declare Anordnen()
; Nur umschalten, ohne Listen zu zeichnen und ohne den Tastaturfokus zu setzen
Procedure SeiteUmschalten(s.i)
  ClearMap(Seite(Aktiv)\Korb())          ; wie SimpliNC: Korb der verlassenen Seite leeren
  Seite(Aktiv)\Aktiv = #False
  Aktiv = s
  Seite(Aktiv)\Aktiv = #True
  SetGadgetText(#G_Filter, Seite(Aktiv)\Filter)
  If Seite(Aktiv)\Pfad <> ""
    Titel()
    Leiste\AktuellerPfad = Seite(Aktiv)\Pfad
    LeisteZeichnen(@Leiste)
    FreiStarten(Seite(Aktiv)\Pfad)
  EndIf
EndProcedure

Procedure SeiteAktivieren(s.i)
  If s = Aktiv : ProcedureReturn : EndIf
  SeiteUmschalten(s)
  If FensterZahl() = 1 Or s = VsPlatz : Anordnen() : Else : ListenZeichnen() : EndIf    ; Ein-Fenster-Modus: das andere Fenster zeigen
  FokusListe()
EndProcedure

XIncludeFile "src/ui/aktionen.pbi"
XIncludeFile "src/ui/vorschau.pbi"

; --- Anordnung -------------------------------------------------------------------------------------------------------
Global GrenzSchrift.i, GrenzName.i, GrenzM.i          ; Textbreiten je Schrift gemerkt (nicht bei jedem Ziehen messen)
Procedure.i AnordnungGrenzen(*schmal.Integer, *breit.Integer)
  Protected name, art, gr, dat, panel, leiste, mm
  If GrenzSchrift <> SchriftNormal\Id Or GrenzName = 0
    If StartDrawing(CanvasOutput(#G_ListeL))
      DrawingFont(SchriftNormal\Id)
      GrenzName = TextWidth("MMMMMMMMMMMMMMMMMM") : GrenzM = TextWidth("M")
      StopDrawing()
      GrenzSchrift = SchriftNormal\Id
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
    HideGadget(g(i), Bool(MitteB = 0 Or VsAlle()))
    If senkrecht
      ResizeGadget(g(i), x + (MitteB - b) / 2, y + p, b, h)
    Else
      ResizeGadget(g(i), x + p, y + (MitteB - h) / 2, b, h)
    EndIf
    p + IIfI(senkrecht, h, b) + luecke
  Next
EndProcedure

; Höhe, die eine Seite für alle Zeilen (+2 leere) braucht; *minH wird auf ihre Mindesthöhe angehoben
Procedure.i StapelBedarf(s.i, *minH.Integer)
  If s = VsPlatz : ProcedureReturn 100000 : EndIf          ; die Vorschau nimmt, was die Listen übrig lassen
  Protected S_.d = MaxD(1.0, Seite(s)\S), zH, kopf
  zH = MaxI(16, Int(Seite(s)\ZeileH / S_))
  kopf = Int((Seite(s)\PfadH + Seite(s)\KopfH + Seite(s)\FussH) / S_)
  *minH\i = MaxI(*minH\i, kopf + zH * 2)
  ProcedureReturn kopf + (MaxI(Seite(s)\Anzahl, 1) + 2) * zH
EndProcedure

Procedure.i StapelVonHand()
  ProcedureReturn Bool(Einst\HoehenAnpassen And HoehenVonHand <> 0 And HoehenVonHand = FensterZahl())
EndProcedure

Procedure.i StapelAnpassen()
  Protected s
  If Not Einst\HoehenAnpassen Or GriffZiehen Or StapelVonHand() : ProcedureReturn #False : EndIf
  For s = 0 To 2
    If SeiteSichtbar(s) And (Seite(s)\Laedt Or Seite(s)\ZeileH <= 0) : ProcedureReturn #False : EndIf
  Next
  ProcedureReturn #True
EndProcedure

Procedure.i StapelObenHoehe(nutzH.i)
  Protected th, bh, bedarfO, bedarfU, minH = 48
  If StapelVonHand() : th = Int(nutzH * ClampD(HandOben, 0.06, 0.94)) : Else : th = Int(nutzH * ClampD(Einst\TeilungHoch, 0.15, 0.85)) : EndIf
  bh = nutzH - th
  If StapelAnpassen()
    bedarfO = StapelBedarf(0, @minH) : bedarfU = StapelBedarf(1, @minH)
    AnoHoehenPassen(nutzH, MaxI(1, th), MaxI(1, bh), bedarfO, bedarfU, minH, @th, @bh)
  EndIf
  ProcedureReturn th
EndProcedure

; Drei Fenster: h(0) oben, h(1) Mitte, h(2) unten
Procedure StapelHoehenDrei(nutzH.i, Array h.i(1))
  Protected Dim basis.i(2), Dim bedarf.i(2), i, minH = 48, a.d = Einst\TeilungDreiOben, b.d = Einst\TeilungDreiMitte
  If StapelVonHand() : a = HandOben : b = HandMitte : EndIf
  AnoAnteileDrei(@a, @b)
  h(0) = Int(nutzH * a) : h(1) = Int(nutzH * b) : h(2) = nutzH - h(0) - h(1)
  If StapelAnpassen()
    For i = 0 To 2
      basis(i) = h(i) : bedarf(i) = StapelBedarf(SeiteAnPlatz(i + 1), @minH)
    Next
    AnoHoehenVerteilen(3, nutzH, minH, basis(), bedarf(), h())
  EndIf
EndProcedure

Procedure PfadEingabeSchliessen()
  If PfadEingabeSeite < 0 : ProcedureReturn : EndIf
  PfadEingabeSeite = -1
  If IsGadget(#G_PfadEingabe) : HideGadget(#G_PfadEingabe, #True) : EndIf
  RemoveKeyboardShortcut(#Fenster, #PB_Shortcut_Return)
  RemoveKeyboardShortcut(#Fenster, #PB_Shortcut_Escape)
  FokusListe()
EndProcedure

Procedure PfadEingabeOeffnen(s.i)
  Protected g.i, x.i, y.i, b.i, h.i, *l.Liste, p.s
  If s < 0 Or s > 2 : s = Aktiv : EndIf
  If VsAlle() : VsSchliessen() : EndIf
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

; Teiler: kurzer Balken in der Mitte zum Anfassen (vorher nur ein Punkt)
Procedure GriffMalen()
  Protected w = OutputWidth(), h = OutputHeight(), S.d = Seite(0)\S, l, d = Int(3 * S)
  Box(0, 0, w, h, Farbe\Fenster)
  If w > h
    l = MinI(Int(44 * S), w) : RoundBox((w - l) / 2, (h - d) / 2, l, d, d / 2, d / 2, Farbe\Gruppe)
  Else
    l = MinI(Int(44 * S), h) : RoundBox((w - d) / 2, (h - l) / 2, d, l, d / 2, d / 2, Farbe\Gruppe)
  EndIf
EndProcedure

Procedure AnordnenInnen()
  If PfadEingabeSeite >= 0 : PfadEingabeSchliessen() : EndIf
  MitteB = IIfI(Einst\ZeigeMittelsteg, IIfI(Bool(Einst\KnopfGroesse = "small"), 46, 50), 0)
  Protected fb = WindowWidth(#Fenster), fh = WindowHeight(#Fenster), lb, x0, w, h, lw, th, nutzH, schmal, breit, gewollt
  Protected Dim u.i(5), Dim uk.AnoKnopf(5), Dim h3.i(2), i, untenH, knopfH, zahl, y
  Static Dim versteckt.i(4)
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
  zahl = FensterZahl()
  GriffB = IIfI(ThemaDeutlich, 12, 7)
  LPfadzeile = Bool(Einst\ZeigePfadzeilen Or (zahl = 3 And Einst\PfadBeiDrei)) : LNummern = Bool(zahl = 3)
  i = VsPlatz : VsPlatz = -1
  If Not SeiteSichtbar(Aktiv)                              ; die Mitte verschwindet, war aber aktiv
    SeiteUmschalten(0)
    If Not DialogOffen : FokusListe() : EndIf
  EndIf
  If VsOffen() And VsModus = 2 And zahl > 1 : VsPlatz = VsPlatzWaehlen(i, zahl) : EndIf
  For i = 0 To 4                                           ; Listen und Teiler ein-/ausblenden, nur bei Wechsel
    Select i
      Case 3 : y = Bool(zahl = 1)
      Case 4 : y = Bool(zahl <> 3)
      Default : y = Bool(Not SeiteSichtbar(i))
    EndSelect
    If VsAlle() : y = #True : EndIf
    If versteckt(i) <> y + 1
      versteckt(i) = y + 1
      Select i
        Case 3 : HideGadget(#G_Griff, y)
        Case 4 : HideGadget(#G_Griff2, y)
        Default : HideGadget(Seite(i)\Gadget, y)
      EndSelect
    EndIf
  Next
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
  If zahl = 1
    If Anordnung = #Anordnung_Neben
      ResizeGadget(Seite(Aktiv)\Gadget, x0, 4, w - MitteB, h)
      MitteKnoepfe(x0 + w - MitteB, 4, #True, h)
    Else
      ResizeGadget(Seite(Aktiv)\Gadget, x0, 4, w, MaxI(1, h - MitteB))
      MitteKnoepfe(x0, 4 + MaxI(1, h - MitteB), #False, w)
    EndIf
  ElseIf zahl = 3
    nutzH = MaxI(3, h - MitteB - 2 * GriffB)
    StapelHoehenDrei(nutzH, h3())
    ResizeGadget(#G_ListeL, x0, 4, w, MaxI(1, h3(0)))
    y = 4 + h3(0)
    ResizeGadget(#G_Griff, x0, y, w, GriffB)
    MitteKnoepfe(x0, y + GriffB, #False, w)
    y + GriffB + MitteB
    ResizeGadget(#G_ListeM, x0, y, w, MaxI(1, h3(1)))
    y + h3(1)
    ResizeGadget(#G_Griff2, x0, y, w, GriffB)
    ResizeGadget(#G_ListeR, x0, y + GriffB, w, MaxI(1, h3(2)))
  ElseIf Anordnung = #Anordnung_Neben
    lw = Int((w - MitteB - GriffB) * ClampD(Einst\TeilungQuer, 0.15, 0.85))
    ResizeGadget(#G_ListeL, x0, 4, lw, h)
    ResizeGadget(#G_Griff, x0 + lw, 4, GriffB, h)
    MitteKnoepfe(x0 + lw + GriffB, 4, #True, h)
    ResizeGadget(#G_ListeR, x0 + lw + GriffB + MitteB, 4, w - lw - GriffB - MitteB, h)
  Else
    nutzH = MaxI(2, h - MitteB - GriffB)
    th = StapelObenHoehe(nutzH)
    ResizeGadget(#G_ListeL, x0, 4, w, th)
    ResizeGadget(#G_Griff, x0, 4 + th, w, GriffB)
    MitteKnoepfe(x0, 4 + th + GriffB, #False, w)
    ResizeGadget(#G_ListeR, x0, 4 + th + GriffB + MitteB, w, MaxI(1, nutzH - th))
  EndIf
  For i = 0 To 5 : HideGadget(u(i), VsAlle()) : Next
  If VsAlle()
    ResizeGadget(#G_VCanvas, x0, 4, w, MaxI(1, fh - 8))
    VsZeichnen()
  ElseIf VsPlatz >= 0
    i = Seite(VsPlatz)\Gadget
    ResizeGadget(#G_VCanvas, GadgetX(i), GadgetY(i), GadgetWidth(i), GadgetHeight(i))
    VsZeichnen()
  EndIf
  For i = 0 To 5
    ResizeGadget(u(i), x0 + uk(i)\X, fh - untenH - 4 + uk(i)\Y, uk(i)\Breite, knopfH)
  Next
  ; Griff und Seitenleiste nur neu zeichnen, wenn sich ihre Größe geändert hat (spart Zeit beim Ziehen)
  Static griffB, griffH, griff2B, griff2Thema, leisteH, leisteB, leisteThema
  If griffB <> GadgetWidth(#G_Griff) Or griffH <> GadgetHeight(#G_Griff) Or leisteThema <> Farbe\Fenster
    griffB = GadgetWidth(#G_Griff) : griffH = GadgetHeight(#G_Griff)
    If StartDrawing(CanvasOutput(#G_Griff))
      GriffMalen()
      StopDrawing()
    EndIf
  EndIf
  If zahl = 3 And (griff2B <> GadgetWidth(#G_Griff2) Or griff2Thema <> Farbe\Fenster + 1)
    griff2B = GadgetWidth(#G_Griff2) : griff2Thema = Farbe\Fenster + 1
    If StartDrawing(CanvasOutput(#G_Griff2))
      GriffMalen()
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
Global Dim WarSichtbar.i(2)
; Neu eingeblendete Fenster auffrischen; die Mitte beim ersten Mal lesen (sie ist auch im Ein-Fenster-Modus ein Ziel)
Procedure SeitenNachladen()
  Protected s, sichtbar
  If Seite(0)\Pfad = "" : ProcedureReturn : EndIf         ; Programmstart: es ist noch nichts gelesen
  For s = 0 To 2
    sichtbar = SeiteSichtbar(s)
    If s = 2 And Seite(2)\Pfad = ""
      If FensterZahl() <> 2 : Gehe(2, IIfS(Bool(Einst\PfadMitte = ""), GetHomeDirectory(), Einst\PfadMitte)) : EndIf
    ElseIf sichtbar And Not WarSichtbar(s) And Seite(s)\Pfad <> "" And Not Seite(s)\Laedt
      Aktualisieren(s)
    EndIf
    WarSichtbar(s) = sichtbar
  Next
EndProcedure

Procedure Anordnen()
  CocoaMessage(0, 0, "CATransaction begin")
  AnordnenInnen()
  CocoaMessage(0, 0, "CATransaction commit")
  SeitenNachladen()
  VsAnpassen()
EndProcedure

Procedure StapelhoehenNachziehen()
  Protected nutzH, Dim h3.i(2), zahl = FensterZahl()
  If Anordnung <> #Anordnung_Unter Or zahl = 1 Or Not StapelAnpassen() : ProcedureReturn : EndIf
  nutzH = GadgetHeight(#G_ListeL) + GadgetHeight(#G_ListeR)
  If zahl = 3 : nutzH + GadgetHeight(#G_ListeM) : EndIf
  If nutzH <= 3 : ProcedureReturn : EndIf
  If zahl = 3
    StapelHoehenDrei(nutzH, h3())
    If Abs(h3(0) - GadgetHeight(#G_ListeL)) > 2 Or Abs(h3(1) - GadgetHeight(#G_ListeM)) > 2 : Anordnen() : EndIf
  ElseIf Abs(StapelObenHoehe(nutzH) - GadgetHeight(#G_ListeL)) > 2
    Anordnen()
  EndIf
EndProcedure

Procedure GroesseGeaendert()
  Anordnen()
EndProcedure

; --- Thema / Einstellungen -------------------------------------------------------------------------------------------
Procedure ThemaAnwenden()
  ThemaDeutlich = Bool(Einst\FensterDeutlich) : ThemaSetzen(Einst\Thema)
  ThemaSchriften(Einst\SchriftName, Einst\SchriftGroesse)
  GrenzSchrift = 0
  SetWindowColor(#Fenster, Farbe\Fenster)
  MacFensterFaerben(#Fenster, Farbe\Fenster)
  MacGadgetFaerben(#G_ListeL, Farbe\Liste) : MacGadgetFaerben(#G_ListeR, Farbe\Liste) : MacGadgetFaerben(#G_ListeM, Farbe\Liste)
  MacGadgetFaerben(#G_Griff2, Farbe\Fenster)
  MacGadgetFaerben(#G_Leiste, Farbe\Leiste) : MacGadgetFaerben(#G_LeisteGriff, Farbe\Fenster) : MacGadgetFaerben(#G_Griff, Farbe\Fenster)
  MacGadgetFaerben(#G_TitelFortschritt, Farbe\KopfAktiv)
  SetGadgetColor(#G_Frei, #PB_Gadget_FrontColor, Farbe\TextGedimmt)
  SetGadgetColor(#G_Frei, #PB_Gadget_BackColor, Farbe\Leiste)
  EinstUebernehmenListe()
  AuftraegeFensterThema()
  VsThema()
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
    If altVersteckt <> Einst\ZeigeVersteckte : AlleAktualisieren() : EndIf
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
  For s = 0 To 2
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
    If FensterZahl() = 2
      MenuItem(#MP_LeisteAndere, "Im anderen Fenster öffnen")
    Else
      Protected i, z
      For i = 1 To 3
        z = SeiteAnPlatz(i)
        If z <> Aktiv : MenuItem(#MP_LeisteFenster0 + z, "In " + FensterName(z) + " öffnen") : EndIf
      Next
    EndIf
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
    Case #MP_Aktualisieren : AlleAktualisieren() : OrteNeu()
    Case #MP_Versteckte
      Einst\ZeigeVersteckte = Bool(Not Einst\ZeigeVersteckte)
      AlleAktualisieren() : Speichern()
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
    Case #MP_VorOeffnen : VsOeffnenDialog()
    Case #MP_VorSpeichern, #MP_VorDrucken
      If Not VsOffen()
        MeldungZeigen("Erst mit der Leertaste die Vorschau öffnen.") : AktionTitel()
      ElseIf m = #MP_VorSpeichern : VsSpeichernDialog() : Else : VsDruckenDialog() : EndIf
    Case #MP_PfadEingabeOk : PfadEingabeBestaetigen()
    Case #MP_PfadEingabeAbbruch : PfadEingabeSchliessen()
    Case #MP_LeisteAktiv
      If Leiste\KontextPfad <> "" : Gehe(Aktiv, Leiste\KontextPfad) : EndIf
    Case #MP_LeisteAndere
      If Leiste\KontextPfad <> "" : Gehe(SeiteNaechste(Aktiv), Leiste\KontextPfad) : EndIf
    Case #MP_LeisteFenster0 To #MP_LeisteFenster2
      If Leiste\KontextPfad <> "" : Gehe(m - #MP_LeisteFenster0, Leiste\KontextPfad) : EndIf
    Case #MP_ZielFenster0 To #MP_ZielFenster2
      ZielVorgabe = m - #MP_ZielFenster0
      MenueEreignis(ZielAktion)
      ZielVorgabe = -1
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
  Seite(0)\ZiehKandidat = -1 : Seite(1)\ZiehKandidat = -1 : Seite(2)\ZiehKandidat = -1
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
    DrawingFont(SchriftKlein\Id)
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
    DrawingFont(SchriftKlein\Id)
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
  Protected s = SeiteVonGadget(EventGadget()), *l.Liste = @Seite(s)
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
  Protected s = SeiteVonGadget(EventGadget()), *l.Liste = @Seite(s), mx, my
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
  GriffNr = Bool(EventGadget() = #G_Griff2)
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
    Case #G_ListeL, #G_ListeR, #G_ListeM
      ziel = SeiteVonGadget(g)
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
  Protected a = VsListenTaste(Seite(s)\Gadget, typ)
  If a = 2 : VsOeffnen() : EndIf
  If a : ProcedureReturn : EndIf
  a = ListeEreignis(@Seite(s), #Fenster, typ)
  If EreignisProtokoll And typ <> #PB_EventType_MouseMove
    PrintN("Ereignis Seite " + Str(s) + " Typ " + Str(typ) + " → Aktion " + Str(a) + " Cursor " + Str(Seite(s)\Cursor) + " Maus " + Str(GetGadgetAttribute(Seite(s)\Gadget, #PB_Canvas_MouseX)) + "," + Str(GetGadgetAttribute(Seite(s)\Gadget, #PB_Canvas_MouseY)) + " Einheit " + Str(Seite(s)\MausEinheit))
  EndIf
  Select a
    Case #LA_Aktivieren : SeiteAktivieren(s)
    Case #LA_Oeffnen : Oeffnen(s)
    Case #LA_Hoch : Hoch(s)
    Case #LA_SeiteWechseln : SeiteAktivieren(SeiteTab(s))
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
  If typ <> #PB_EventType_MouseMove : VsFolgen() : EndIf
EndProcedure

Declare GriffEreignis(typ.i)
Declare GriffLosgelassen()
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
    GriffLosgelassen()
  EndIf
EndProcedure

; Teiler zwischen gestapelten Fenstern auf die Fensterhöhe my (Punkte) ziehen
Procedure StapelZiehen(griff.i, my.i)
  Protected zahl = FensterZahl(), h0 = GadgetHeight(#G_ListeL), h1 = GadgetHeight(#G_ListeM), h = h0 + GadgetHeight(#G_ListeR), pos.d
  If zahl = 3 : h + h1 : EndIf
  If h < 1 Or zahl = 1 : ProcedureReturn : EndIf
  If griff : my - GriffB - MitteB : EndIf
  pos = (my - 4) / MaxD(1, h)
  If Einst\HoehenAnpassen
    If Not StapelVonHand()                                 ; beim ersten Zug: von den gerade gezeigten Höhen ausgehen
      HandOben = h0 / MaxD(1, h) : HandMitte = h1 / MaxD(1, h) : HoehenVonHand = zahl
    EndIf
    If zahl = 3 : AnoTeilungDrei(griff, pos, @HandOben, @HandMitte) : Else : HandOben = ClampD(pos, 0.06, 0.94) : EndIf
  ElseIf zahl = 3
    AnoTeilungDrei(griff, pos, @Einst\TeilungDreiOben, @Einst\TeilungDreiMitte)
  Else
    Einst\TeilungHoch = ClampD(pos, 0.15, 0.85)
  EndIf
EndProcedure

Procedure GriffLosgelassen()
  GriffZiehen = #False
  If Not Einst\HoehenHandHalten : HoehenVonHand = 0 : EndIf
  Speichern()
EndProcedure

Procedure GriffEreignis(typ.i)
  Protected w, lb, mx, my
  Select typ
    Case #PB_EventType_LeftButtonDown : GriffZiehen = #True
    Case #PB_EventType_LeftButtonUp : GriffLosgelassen()
    Case #PB_EventType_MouseEnter
      SetGadgetAttribute(IIfI(GriffNr, #G_Griff2, #G_Griff), #PB_Canvas_Cursor, IIfI(Bool(Anordnung = #Anordnung_Neben), #PB_Cursor_LeftRight, #PB_Cursor_UpDown))
    Case #PB_EventType_MouseMove
      If GriffZiehen
        lb = IIfI(Einst\ZeigeSeitenleiste, ClampI(Einst\SeitenleisteBreite, 120, 420) + #LeisteGriffB, 0)
        mx = WindowMouseX(#Fenster) : my = WindowMouseY(#Fenster)
        If Anordnung = #Anordnung_Neben
          w = WindowWidth(#Fenster) - lb - 4 - MitteB - GriffB
          If mx >= 0 : Einst\TeilungQuer = ClampD((mx - lb) / MaxD(1, w), 0.15, 0.85) : EndIf
        ElseIf my >= 0
          StapelZiehen(GriffNr, my)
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

; Lese-Thread: Schnappschuss-Text für den Cache (leser.pbi kennt cache.pbi nicht)
Procedure.s CacheTextFuerLeser(*a.LeseAuftrag)
  ProcedureReturn CacheText(*a\Eintraege(), *a\DauerMs)
EndProcedure

; --- Pixelgenaues Rollen (Trackpad/Mausrad) --------------------------------------------------------------------------
Procedure.i RadGerollt(view.i, delta.d, genau.i)
  Protected s, px.d
  If VsOffen()
    If view = GadgetID(#G_VCanvas)
      If genau : px = delta * VsS : Else : px = Sign(delta) * MaxD(1.0, Abs(delta)) * 3 * MaxI(20, VsZeileH) : EndIf
      If Not DialogOffen : VsRollen(0, -Int(Round(px, #PB_Round_Nearest))) : EndIf
      ProcedureReturn #True
    EndIf
  EndIf
  For s = 0 To 2
    If view = GadgetID(Seite(s)\Gadget)
      If DialogOffen : ProcedureReturn #True : EndIf
      If genau
        px = delta * Seite(s)\S
      ElseIf delta <> 0                                   ; Rastrad: wie bisher drei Zeilen je Schritt
        px = Sign(delta) * MaxD(1.0, Abs(delta)) * 3 * Seite(s)\ZeileH
      EndIf
      If ListeRollen(@Seite(s), px) : ListeZeichnen(@Seite(s), #True) : EndIf
      ProcedureReturn #True
    EndIf
  Next
  If genau And view = GadgetID(#G_Leiste)
    If Not DialogOffen
      s = ClampI(Leiste\Oben - Int(Round(delta * Leiste\S, #PB_Round_Nearest)), 0, MaxI(0, Leiste\Inhaltshoehe - Int(GadgetHeight(#G_Leiste) * Leiste\S)))
      If s <> Leiste\Oben : Leiste\Oben = s : Leiste\HoverIndex = -1 : LeisteZeichnen(@Leiste) : EndIf
    EndIf
    ProcedureReturn #True
  EndIf
  ProcedureReturn #False
EndProcedure

; --- Monitorwechsel (Mike 22.12.2026): Auf dem Hochkant-Monitor links anlegen und bis zum rechten Rand ----------------
; Gehandelt wird nur beim Wechsel des Bildschirms und erst nach dem Loslassen der Maus; wer das Fenster dort danach von
; Hand ändert, behält seine Größe.
Global SchirmKennung.s, SchirmHoch.i
Procedure SchirmPruefen()
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected sicht.AnoRahmen, f.AnoRahmen, hoch, kennung.s
    If GetWindowState(#Fenster) <> #PB_Window_Normal : ProcedureReturn : EndIf
    kennung = MacSchirm(#Fenster, @sicht, @hoch)
    If kennung = "" Or kennung = SchirmKennung : ProcedureReturn : EndIf
    f\X = WindowX(#Fenster) : f\Y = WindowY(#Fenster) : f\B = WindowWidth(#Fenster) : f\H = WindowHeight(#Fenster)
    If SchirmKennung = "" : SchirmHoch = Bool(hoch And Einst\FensterQuerB > 0) : EndIf      ; Start auf dem Hochkant-Monitor
    SchirmKennung = kennung
    If AnoSchirmWechsel(SchirmHoch, hoch, @sicht, @f, @Einst\FensterQuerB, @Einst\FensterQuerH)
      ResizeWindow(#Fenster, f\X, f\Y, f\B, f\H)
      Anordnen()
    EndIf
    SchirmHoch = hoch
  CompilerEndIf
EndProcedure

Procedure SchirmTakt()
  If CocoaMessage(0, 0, "NSEvent pressedMouseButtons") & 1 : ProcedureReturn : EndIf
  RemoveWindowTimer(#Fenster, 9)
  SchirmPruefen()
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

Procedure SelbsttestRollen()
  Protected *l.Liste = @Seite(0), v = GadgetID(#G_ListeL), n, i, tz.q, z, max
  *l\Oben = 10 : *l\Versatz = 0 : *l\RadRest = 0 : ListeZeichnen(*l)
  RadGerollt(v, -3.0, #True)
  Pruefe(Bool(*l\Oben = 10 And *l\Versatz = Int(3 * *l\S)), "Rollen: 3 Punkte Trackpad = " + Str(*l\Versatz) + " Pixel Versatz, gleiche Zeile")
  z = *l\PfadH + *l\KopfH
  Pruefe(Bool(ListeZeileBei(*l, z) = 10 And ListeZeileBei(*l, z + *l\ZeileH - *l\Versatz) = 11), "Rollen: Klick trifft die sichtbare Zeile")
  RadGerollt(v, 3.0, #True)
  Pruefe(Bool(*l\Oben = 10 And *l\Versatz = 0), "Rollen: zurück an den Ausgangspunkt")
  For i = 1 To 10 : RadGerollt(v, -0.1, #True) : Next
  Pruefe(Bool(Abs(*l\Versatz - *l\S) <= 1), "Rollen: Bruchteile summieren sich")
  RadGerollt(v, -1.0, #False)
  Pruefe(Bool(*l\Oben = 13), "Rollen: Rastrad springt drei Zeilen")
  RadGerollt(v, -9999999.0, #True)
  max = *l\Anzahl * *l\ZeileH - (*l\Hoehe - *l\PfadH - *l\KopfH - *l\FussH)
  Pruefe(Bool(*l\Oben * *l\ZeileH + *l\Versatz = max), "Rollen: Ende bündig")
  RadGerollt(v, 9999999.0, #True)
  Pruefe(Bool(*l\Oben = 0 And *l\Versatz = 0), "Rollen: Anfang bündig")
  tz = ElapsedMilliseconds()
  For i = 1 To 100 : RadGerollt(v, -7.0, #True) : Next
  PrintN("  MESSUNG Rollen (Bild je Trackpad-Schritt): " + StrD((ElapsedMilliseconds() - tz) / 100.0, 1) + " ms")
  ; Verschobenes Bild muss Pixel für Pixel dem voll gezeichneten gleichen – mit Marken, Cursor, Pfad- und Fußzeile
  Protected runde, falsch, *bild, gross, altP = LPfadzeile, altK = LKoepfe, altF = LFusszeile, akt = *l\Aktiv
  For runde = 0 To 3
    LPfadzeile = Bool(runde & 1) : LKoepfe = LPfadzeile : LFusszeile = LPfadzeile : *l\Aktiv = Bool(runde & 2)
    *l\Cursor = 45 : ListeMarkSetzen(*l, 43, #True) : ListeMarkSetzen(*l, 60, #True)
    *l\Oben = 40 : *l\Versatz = 0 : *l\HoverZeile = -1 : ListeZeichnen(*l)
    For i = 1 To 40
      n = (i * 37) % 61 - 32
      RadGerollt(v, n / 2.0, #True)                         ; bunt gemischte Schritte in beide Richtungen
      If StartDrawing(CanvasOutput(#G_ListeL))
        gross = DrawingBufferPitch() * OutputHeight()
        *bild = AllocateMemory(gross) : CopyMemory(DrawingBuffer(), *bild, gross)
        StopDrawing()
        ListeZeichnen(*l)
        StartDrawing(CanvasOutput(#G_ListeL))
        If CompareMemory(DrawingBuffer(), *bild, gross) = 0 : falsch + 1 : EndIf
        StopDrawing()
        FreeMemory(*bild)
      EndIf
    Next
  Next
  ClearMap(*l\Korb()) : LPfadzeile = altP : LKoepfe = altK : LFusszeile = altF : *l\Aktiv = akt
  Pruefe(Bool(falsch = 0), "Rollen: verschobenes Bild = voll gezeichnetes Bild (160 Vergleiche, " + Str(falsch) + " abweichend)")
  ; Filter: vorbereitete Namen müssen auch nach dem Umsortieren zur richtigen Zeile gehören
  *l\Filter = "0007" : ListeSichtBauen(*l)
  n = *l\Anzahl
  *l\SortAuf = #False : ListeSortieren(*l) : ListeSichtBauen(*l)
  Pruefe(Bool(n >= 2 And *l\Anzahl = n And FindString(*l\Zeile(1)\Name, "0007")), "Filter stimmt nach dem Umsortieren (" + *l\Zeile(1)\Name + ")")
  *l\SortAuf = #True : *l\Filter = "" : ListeSortieren(*l) : ListeSichtBauen(*l)
  *l\Oben = 0 : *l\Versatz = 0 : ListeZeichnen(*l)
EndProcedure

; Zieht das Fenster auf einen Hochkant-Monitor (falls angeschlossen) und zurück.
Procedure SelbsttestMonitor()
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected alle = CocoaMessage(0, 0, "NSScreen screens"), i, r.NSRect, h.NSRect, hochNr = -1, x, y, x0, y0, b0, h0, sicht.AnoRahmen, hoch
    For i = 0 To CocoaMessage(0, alle, "count") - 1
      CocoaMessage(@r, CocoaMessage(0, alle, "objectAtIndex:", i), "frame")
      If i = 0 : CopyStructure(@r, @h, NSRect) : EndIf
      If r\size\height > r\size\width
        hochNr = i : x = Int(r\origin\x) + 40 : y = Int(h\size\height - r\origin\y - r\size\height) + 60 : Break
      EndIf
    Next
    MacSchirm(#Fenster, @sicht, @hoch)
    If hochNr < 0 Or hoch : PrintN("  --   Monitorwechsel übersprungen (kein zweiter Hochkant-Monitor)") : ProcedureReturn : EndIf
    ResizeWindow(#Fenster, 60, 60, 1200, 700)
    SchirmPruefen()
    x0 = WindowX(#Fenster) : y0 = WindowY(#Fenster) : b0 = WindowWidth(#Fenster) : h0 = WindowHeight(#Fenster)
    ResizeWindow(#Fenster, x, y, #PB_Ignore, #PB_Ignore)
    SchirmPruefen()
    MacSchirm(#Fenster, @sicht, @hoch)
    Pruefe(Bool(hoch And WindowX(#Fenster) = sicht\X And WindowWidth(#Fenster) = sicht\B), "Hochkant-Monitor: links angelegt, bis zum rechten Rand (x " + Str(WindowX(#Fenster)) + ", Breite " + Str(WindowWidth(#Fenster)) + " von " + Str(sicht\B) + ", y " + Str(WindowY(#Fenster)) + ")")
    Pruefe(Bool(MacPunktAufSchirm(WindowX(#Fenster) + 60, WindowY(#Fenster) + 12)), "Hochkant-Monitor: Fensterlage wird beim nächsten Start erkannt")
    Pruefe(Bool(Anordnung = #Anordnung_Unter), "Hochkant-Monitor: Seiten untereinander")
    ResizeWindow(#Fenster, x0, y0, #PB_Ignore, #PB_Ignore)
    SchirmPruefen()
    Pruefe(Bool(WindowWidth(#Fenster) = b0 And WindowHeight(#Fenster) = h0), "zurück auf Querformat: alte Größe " + Str(WindowWidth(#Fenster)) + "×" + Str(WindowHeight(#Fenster)))
    ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 1400, 760) : Anordnen()
  CompilerEndIf
EndProcedure

; Drei Fenster untereinander und Ein-Fenster-Modus (22.12.2026). Zwischen den Schritten ist alles gelesen.
Procedure SelbsttestDrei(schritt.i, d.s)
  Protected yM, yR, yG, h, a.d, i
  Select schritt
    Case 1
      Einst\PfadMitte = d + "/unter"
      Einst\FensterAnzahl = 3 : Einst\HoehenAnpassen = #False
      ManuellAnordnung = #Anordnung_Neben : ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 1300, 800) : Anordnen()
      Pruefe(Bool(FensterZahl() = 2 And Not SeiteSichtbar(2)), "3 Fenster eingestellt, nebeneinander → es bleiben 2")
      ManuellAnordnung = -1 : ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 800, 900) : Anordnen()
      Gehe(1, d)
    Case 2
      yM = GadgetY(#G_ListeM) : yR = GadgetY(#G_ListeR) : yG = GadgetY(#G_Griff2)
      Pruefe(Bool(FensterZahl() = 3 And SeiteSichtbar(0) And SeiteSichtbar(1) And SeiteSichtbar(2)), "3 Fenster untereinander sichtbar")
      Pruefe(Bool(GadgetY(#G_ListeL) + GadgetHeight(#G_ListeL) < yM And yM + GadgetHeight(#G_ListeM) = yG And yG + GriffB = yR And Abs(GadgetHeight(#G_ListeL) - GadgetHeight(#G_ListeM)) <= 2 And Abs(GadgetHeight(#G_ListeM) - GadgetHeight(#G_ListeR)) <= 2), "oben, Mitte, unten ohne Überlappung und gleich hoch (" + Str(GadgetHeight(#G_ListeL)) + "/" + Str(GadgetHeight(#G_ListeM)) + "/" + Str(GadgetHeight(#G_ListeR)) + ")")
      Pruefe(Bool(Seite(2)\Pfad = d + "/unter" And Seite(2)\Fehler = "" And Seite(2)\Anzahl >= 2), "Mitte zeigt ihren gemerkten Ordner (" + Str(Seite(2)\Anzahl) + " Zeilen)")
      SeiteAktivieren(0)
      SeiteAktivieren(SeiteNaechste(Aktiv)) : i = Aktiv : SeiteAktivieren(SeiteNaechste(Aktiv))
      Pruefe(Bool(i = 2 And Aktiv = 1 And SeiteNaechste(1) = 0), "Tab: oben → Mitte → unten → oben")
      SeiteAktivieren(0)
      ; Teiler zwischen Mitte und unten: oben bleibt
      h = GadgetHeight(#G_ListeL) : a = Einst\TeilungDreiOben
      AnoTeilungDrei(1, 0.8, @Einst\TeilungDreiOben, @Einst\TeilungDreiMitte) : Anordnen()
      Pruefe(Bool(GadgetHeight(#G_ListeL) = h And GadgetHeight(#G_ListeM) > GadgetHeight(#G_ListeR) * 2), "unterer Teiler ändert nur Mitte und unten")
      ; ins mittlere Fenster kopieren: gewähltes Ziel zählt
      ClearMap(Seite(0)\Korb())
      For i = 0 To Seite(0)\Anzahl - 1
        If Seite(0)\Zeile(i)\Name = "datei0555.txt" : ListeMarkSetzen(@Seite(0), i, #True) : EndIf
      Next
      ZielVorgabe = 2 : AktionAuftrag(#Art_Kopieren) : ZielVorgabe = -1
    Case 3
      Pruefe(Bool(FileSize(d + "/unter/datei0555.txt") >= 0 And FileSize(d + "/datei0555.txt") >= 0), "Kopieren ins gewählte mittlere Fenster")
      h = 0
      For i = 0 To Seite(2)\Anzahl - 1
        If Seite(2)\Zeile(i)\Name = "datei0555.txt" : h = 1 : EndIf
      Next
      Pruefe(h, "mittlere Liste zeigt die Kopie sofort")
      ; Mitte 60 % hoch, braucht aber weniger → der Überschuss geht nach unten, oben bleibt
      Einst\TeilungDreiOben = 0.2 : Einst\TeilungDreiMitte = 0.6 : Anordnen()
      h = GadgetHeight(#G_ListeM) : yR = GadgetHeight(#G_ListeR)
      Einst\HoehenAnpassen = #True : Anordnen()
      Pruefe(Bool(GadgetHeight(#G_ListeM) < h - 20 And GadgetHeight(#G_ListeR) = yR + h - GadgetHeight(#G_ListeM)), "Höhen nach Inhalt: kurze Mitte gibt Platz nach unten ab (Mitte " + Str(h) + " → " + Str(GadgetHeight(#G_ListeM)) + ", unten " + Str(yR) + " → " + Str(GadgetHeight(#G_ListeR)) + ")")
      ; von Hand ziehen (Mike 22.12.2026): gilt trotz Neuladen und Filter, bis irgendwo der Ordner wechselt
      h = GadgetHeight(#G_ListeL) : i = GadgetHeight(#G_ListeM)
      StapelZiehen(1, GadgetY(#G_Griff2) - 60) : Anordnen()
      Pruefe(Bool(GadgetHeight(#G_ListeL) = h And Abs(GadgetHeight(#G_ListeM) - (i - 60)) <= 2), "von Hand gezogen: Mitte " + Str(i) + " → " + Str(GadgetHeight(#G_ListeM)) + ", oben bleibt")
      Aktualisieren(0) : Aktualisieren(2)
      SeiteAktivieren(2)
    Case 4
      Pruefe(Bool(HoehenVonHand = 3 And GadgetHeight(#G_ListeM) < 280), "Neuladen desselben Ordners lässt die gezogene Höhe stehen (Mitte " + Str(GadgetHeight(#G_ListeM)) + ")")
      Gehe(1, d + "/unter")
    Case 5
      Pruefe(Bool(HoehenVonHand = 0 And GadgetHeight(#G_ListeM) > 290), "nach einem Ordnerwechsel passen sich die Höhen wieder an (Mitte " + Str(GadgetHeight(#G_ListeM)) + ")")
      Pruefe(Bool(Seite(0)\PfadH > 0 And LNummern), "drei Fenster: Pfadzeile mit Nummer")
      EinstAusListe()
      Pruefe(Bool(Einst\PfadMitte = d + "/unter" And Einst\AktivRechts = 2), "Pfad der Mitte und aktives Fenster werden gemerkt")
      ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 1400, 760) : ManuellAnordnung = #Anordnung_Neben : Anordnen()
      Pruefe(Bool(FensterZahl() = 2 And Aktiv = 0 And Seite(0)\Aktiv And Not Seite(2)\Aktiv), "wieder nebeneinander: 2 Fenster, aktiv ist nie ein unsichtbares")
    Case 6
      Einst\FensterAnzahl = 1 : Anordnen()
      Pruefe(Bool(SeiteSichtbar(0) And Not SeiteSichtbar(1) And GadgetWidth(#G_ListeL) > 900), "1 Fenster: nur das aktive, ganze Breite (" + Str(GadgetWidth(#G_ListeL)) + ")")
      SeiteAktivieren(SeiteNaechste(Aktiv))
      Pruefe(Bool(Aktiv = 2 And SeiteSichtbar(2) And Not SeiteSichtbar(0) And GadgetWidth(#G_ListeM) > 900), "1 Fenster: Tab zeigt das nächste")
    Case 7
      Einst\FensterAnzahl = 2 : Anordnen()
      Pruefe(Bool(Aktiv = 0 And SeiteSichtbar(0) And SeiteSichtbar(1) And Not SeiteSichtbar(2)), "zurück auf 2 Fenster")
  EndSelect
EndProcedure

Procedure SelbsttestCursor(name.s)
  Protected i
  For i = 0 To Seite(Aktiv)\Anzahl - 1
    If Seite(Aktiv)\Zeile(i)\Name = name : Seite(Aktiv)\Cursor = i : VsFolgen() : ProcedureReturn : EndIf
  Next
  Pruefe(#False, "Vorschau: „" + name + "“ steht in der Liste")
EndProcedure

; Hat das Gadget die Tasten? GetActiveGadget liefert im Hintergrund (Testlauf) nichts, darum macOS direkt fragen.
Procedure.i SelbsttestFokus(g.i)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected r = CocoaMessage(0, WindowID(#Fenster), "firstResponder")
    PrintN("  Fokus: GetActiveGadget " + Str(GetActiveGadget()) + ", soll " + Str(g) + ", firstResponder passt: " + Str(Bool(r = GadgetID(g))))
    ProcedureReturn Bool(r = GadgetID(g))
  CompilerElse
    ProcedureReturn Bool(GetActiveGadget() = g)
  CompilerEndIf
EndProcedure

; Farbe eines Punkts der Zeichenfläche: x als Anteil der Breite, y in Punkten
Procedure.i SelbsttestPixel(g.i, x.d, y.i)
  Protected f = -1, S.d
  If StartDrawing(CanvasOutput(g))
    S = OutputWidth() / MaxD(1, GadgetWidth(g))
    f = Point(Int(OutputWidth() * x), Int(y * S)) & $FFFFFF
    StopDrawing()
  EndIf
  ProcedureReturn f
EndProcedure

Procedure SelbsttestVsFoto(nr.i)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If GetEnvironmentVariable("SIMPLINC_PB_VORSCHAU_FOTO") <> ""
      MacJetztAnzeigen(VsFenster())
      MacFensterFoto(VsFenster(), GetEnvironmentVariable("SIMPLINC_PB_VORSCHAU_FOTO") + "-" + Str(nr) + ".png")
    EndIf
  CompilerEndIf
EndProcedure

Procedure SelbsttestVorschau(schritt.i, d.s)
  Protected v.s = d + "/vorschau", f, i, b, t.s
  Select schritt
    Case 1
      CreateDirectory(v) : CreateDirectory(v + "/ordner")
      f = CreateFile(#PB_Any, v + "/a.txt", #PB_UTF8)
      If f
        For i = 1 To 300 : WriteStringN(f, "Zeile " + Str(i) + " mit Umlauten äöü und etwas mehr Text, damit sie im schmalen Fenster umbrechen muss, ganz sicher und ohne jeden Zweifel.") : Next
        CloseFile(f)
      EndIf
      f = CreateFile(#PB_Any, v + "/b.bin") : If f : For i = 0 To 999 : WriteAsciiCharacter(f, i & 255) : Next : CloseFile(f) : EndIf
      f = CreateFile(#PB_Any, v + "/leer.txt") : If f : CloseFile(f) : EndIf
      b = CreateImage(#PB_Any, 1600, 800, 24, RGB(200, 60, 40)) : If b : SaveImage(b, v + "/bild.png", #PB_ImagePlugin_PNG) : FreeImage(b) : EndIf
      CopyFile(d + "/u.zip", v + "/pack.zip")
      t = "%PDF-1.4" + #LF$ + "1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj" + #LF$ + "2 0 obj<</Type/Pages/Kids[3 0 R 4 0 R]/Count 2>>endobj" + #LF$
      t + "3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 300]>>endobj" + #LF$ + "4 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 300 200]>>endobj" + #LF$ + "trailer<</Root 1 0 R>>" + #LF$ + "%%EOF"
      f = CreateFile(#PB_Any, v + "/zwei.pdf") : If f : WriteString(f, t, #PB_Ascii) : CloseFile(f) : EndIf
      SeiteAktivieren(0) : Gehe(0, v)
    Case 2
      Einst\VorschauFenster = #True : VsOeffnen() : SelbsttestCursor("a.txt")
      Pruefe(Bool(IsWindow(#Fenster_Vorschau) And GetActiveWindow() <> #Fenster_Vorschau), "Vorschau öffnet sich, ohne der Liste den Fokus zu nehmen")
    Case 3
      Pruefe(Bool(VsArt = #Vor_Text And VsKodierung = "UTF-8" And VsZeilenZahl > 300 And VsZeilen(0)\Nr = 1), "Vorschau Text: umgebrochen (300 → " + Str(VsZeilenZahl) + " Zeilen)")
      VsRollen(0, 1000000) : Pruefe(Bool(VsY = VsInhaltH - VsFlH And VsY > 0), "Vorschau Text: rollt genau bis zum Ende")
      SelbsttestVsFoto(1)
      SelbsttestCursor("bild.png")
    Case 4
      Pruefe(Bool(VsArt = #Vor_Bild And VsBild And VsOrigB = 1600 And VsOrigH = 800 And VsY = 0 And VsInhaltB <= VsFlB And VsInhaltH <= VsFlH), "Vorschau Bild: 1600 × 800, eingepasst, Rollstand zurückgesetzt")
      SelbsttestVsFoto(2)
      b = VsInhaltB : VsZeichen('+') : VsZeichen('+')
      Pruefe(Bool(VsInhaltB > b * 1.5 And VsInhaltB > VsFlB), "Vorschau Bild: Zoom vergrößert (" + Str(b) + " → " + Str(VsInhaltB) + ")")
      VsZeichen('0') : Pruefe(Bool(VsInhaltB = b), "Vorschau Bild: 0 passt wieder ein")
      SelbsttestCursor("zwei.pdf")
    Case 5
      Pruefe(Bool(VsArt = #Vor_Pdf And VsBild And VsSeiten = 2 And VsSeite = 1 And VsOrigH > VsOrigB), "Vorschau PDF: Seite 1 von 2, hochkant")
      SelbsttestVsFoto(3)
      VsTaste(#PB_Shortcut_Right)
    Case 6
      Pruefe(Bool(VsSeite = 2 And VsBild And VsOrigB > VsOrigH), "Vorschau PDF: Pfeil rechts zeigt Seite 2, quer")
      VsBlaettern(1) : Pruefe(Bool(VsSeite = 2 And VsFertig), "Vorschau PDF: nach der letzten Seite ist Schluss")
      SelbsttestCursor("b.bin")
    Case 7
      Pruefe(Bool(VsArt = #Vor_Hex And VsSeite = 1 And Left(VsText, 8) = "00000000"), "Vorschau Hex")
      SelbsttestVsFoto(4)
      SelbsttestCursor("pack.zip")
    Case 8
      Pruefe(Bool(VsArt = #Vor_Archiv And FindString(VsText, "drin.txt") And VsFehler = ""), "Vorschau Archiv: Inhalt gelistet")
      SelbsttestVsFoto(5)
      SelbsttestCursor("leer.txt")
    Case 9
      Pruefe(Bool(VsText = "" And FindString(VsFehler, "leer")), "Vorschau: leere Datei wird gesagt")
      Seite(0)\Cursor = 0 : VsFolgen() : Pruefe(Bool(VsPfad = "" And VsBild = 0), "Vorschau: bei „..“ nichts ausgewählt")
      ; schnell durchlaufen: nur der letzte Eintrag zählt
      SelbsttestCursor("bild.png") : SelbsttestCursor("zwei.pdf") : SelbsttestCursor("b.bin") : SelbsttestCursor("ordner")
    Case 10
      Pruefe(Bool(VsArt = #Vor_Ordner And VsName = "ordner" And VsBild = 0 And FindString(VsText, "0 Ordner, 0 Dateien")), "Vorschau: nach schnellem Durchlaufen zählt der letzte Eintrag")
      SelbsttestCursor("bild.png") : VsSchliessen()                       ; schließen, während noch geladen wird
      Pruefe(Bool(Not VsOffen() And VsBild = 0 And Einst\VorschauB > 0), "Vorschau geschlossen, Größe gemerkt")
    Case 11
      Pruefe(Bool(VsLaufend = 0 And VsBild = 0), "Vorschau: Ergebnis nach dem Schließen verworfen")
    Case 12                                              ; an der Stelle eines Dateifensters (Mike 22.12.2026)
      Einst\VorschauFenster = 2 : VsOeffnen() : SelbsttestCursor("bild.png")
      Pruefe(Bool(Not IsWindow(#Fenster_Vorschau) And VsPlatz = 1 And Not SeiteSichtbar(1) And SeiteSichtbar(0)), "Vorschau ersetzt das andere Dateifenster")
      Pruefe(Bool(GadgetX(#G_VCanvas) = GadgetX(#G_ListeR) And GadgetWidth(#G_VCanvas) = GadgetWidth(#G_ListeR) And GadgetHeight(#G_VCanvas) = GadgetHeight(#G_ListeR)), "Vorschau füllt genau dessen Fläche")
      Pruefe(Bool(SeiteTab(0) = 0 And ZielUnklar()), "Tab bleibt in der Liste, Kopieren fragt nach dem verdeckten Ziel")
    Case 13
      Pruefe(Bool(VsBild And VsArt = #Vor_Bild), "eingebettete Vorschau zeigt das Bild")
      SelbsttestVsFoto(6)
      VsDateiZeigen(d + "/unter/drin.txt")
    Case 14
      VsFolgen()
      Pruefe(Bool(VsName = "drin.txt" And VsText = "x" And VsFertig), "Öffnen: fremde Datei bleibt stehen, solange der Cursor bleibt")
      Pruefe(Bool(VsKopieStarten(v + "/bild.png", v + "/kopie.png", #False) = ""), "Speichern unter startet")
      Pruefe(Bool(VsKopieStarten(v + "/bild.png", v + "/bild.png", #True) <> "" And VsKopieStarten(v + "/ordner", v + "/x", #False) <> ""), "Speichern auf sich selbst und von Ordnern abgelehnt")
    Case 16
      Pruefe(Bool(FileSize(v + "/kopie.png") > 0 And FileFingerprint(v + "/kopie.png", #PB_Cipher_CRC32) = FileFingerprint(v + "/bild.png", #PB_Cipher_CRC32)), "Speichern unter: Kopie ist gleich")
      VsKopieStarten(v + "/a.txt", v + "/kopie.png", #True)
      VsKopieStarten(v + "/a.txt", v + "/b.bin", #False)
    Case 17
      Pruefe(Bool(FileFingerprint(v + "/kopie.png", #PB_Cipher_CRC32) = FileFingerprint(v + "/a.txt", #PB_Cipher_CRC32)), "Speichern unter: bestätigtes Ersetzen")
      Pruefe(Bool(FileSize(v + "/b.bin") = 1000 And SelbsttestReste(v) = 0), "Speichern unter: ohne Zustimmung bleibt das Ziel, keine Reste")
      Protected fs.String, s1, s2, s3, bb, hh
      b = BildLaden(v + "/bild.png", 5000, 5000, RGB(255, 255, 255), RGB(255, 255, 255), @bb, @hh, @fs)
      Pruefe(Bool(DruckStarten(#Vor_Pdf, v + "/zwei.pdf", 0, "", "t", @fs, d + "/d1.pdf") And DruckStarten(#Vor_Bild, "", b, "", "t", @fs, d + "/d2.pdf")), "Drucken (in Datei): PDF und Bild " + fs\s)
      If b : FreeImage(b) : EndIf
      Pruefe(DruckStarten(#Vor_Text, "", 0, VorTextLaden(v + "/a.txt", 1000000, @i, @fs), "t", @fs, d + "/d3.pdf"), "Drucken (in Datei): Text")
      b = PdfSeite(d + "/d1.pdf", 1, 400, 400, @s1, @fs) : If b : FreeImage(b) : EndIf
      b = PdfSeite(d + "/d3.pdf", 1, 400, 400, @s3, @fs) : If b : FreeImage(b) : EndIf
      b = PdfSeite(d + "/d2.pdf", 1, 400, 400, @s2, @fs) : i = 0
      If b
        If StartDrawing(ImageOutput(b)) : i = Point(ImageWidth(b) / 2, ImageHeight(b) / 2) : StopDrawing() : EndIf
        bb = Bool(ImageWidth(b) > ImageHeight(b)) : FreeImage(b)
      EndIf
      Pruefe(Bool(s1 = 2 And s2 = 1 And s3 >= 5), "Drucken: Seitenzahl PDF " + Str(s1) + ", Bild " + Str(s2) + ", Text " + Str(s3))
      Pruefe(Bool(bb And Red(i) > 150 And Green(i) < 110), "Drucken: Bild liegt quer auf der Seite (Mitte " + Hex(i) + ")")
      SelbsttestCursor("zwei.pdf")
      Pruefe(Bool(Not VsFest And VsName = "zwei.pdf"), "Cursor weiter: Vorschau folgt wieder der Liste")
      Einst\FensterAnzahl = 3 : ManuellAnordnung = #Anordnung_Unter : ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 800, 900) : Anordnen()
    Case 18
      Pruefe(Bool(VsPlatz = 1 And SeiteSichtbar(0) And SeiteSichtbar(2) And SeiteTab(0) = 2 And SeiteTab(2) = 0), "3 Fenster: Vorschau unten, Tab wechselt zwischen den beiden Listen")
      SelbsttestVsFoto(7)
      SeiteAktivieren(1)
      Pruefe(Bool(Aktiv = 1 And SeiteSichtbar(1) And VsPlatz = 2), "verdecktes Fenster wird aktiv → Vorschau weicht aus")
      SeiteAktivieren(0)
      Einst\FensterAnzahl = 1 : Anordnen()
      Pruefe(Bool(VsAlle() And VsPlatz = -1 And Not IsWindow(#Fenster_Vorschau)), "1 Fenster: Vorschau überdeckt es ganz")
    Case 19
      Einst\FensterAnzahl = 2 : ManuellAnordnung = #Anordnung_Neben : Anordnen()
      Pruefe(Bool(Not VsAlle() And VsPlatz >= 0), "2 Fenster: Vorschau steht wieder an der Stelle des anderen")
      VsSchliessen()
      Pruefe(Bool(Not VsOffen() And VsPlatz = -1 And SeiteSichtbar(0) And SeiteSichtbar(1)), "Vorschau zu: beide Dateifenster sind zurück")
      ; über alle Dateifenster (Standard, Mike 22.12.2026), hochkant mit drei Fenstern wie bei ihm
      Einst\VorschauFenster = 0 : Einst\FensterAnzahl = 3 : ManuellAnordnung = #Anordnung_Unter
      ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 900, 860) : Anordnen()
      VsOeffnen() : SelbsttestCursor("a.txt")
    Case 20
      Pruefe(Bool(VsAlle() And VsFertig And GadgetY(#G_VCanvas) = GadgetY(#G_ListeL) And GadgetWidth(#G_VCanvas) = GadgetWidth(#G_ListeL) And GadgetY(#G_VCanvas) + GadgetHeight(#G_VCanvas) >= GadgetY(#G_Info) + GadgetHeight(#G_Info)), "Vorschau überdeckt alle drei Dateifenster und die Knopfleisten (" + Str(GadgetWidth(#G_VCanvas)) + "×" + Str(GadgetHeight(#G_VCanvas)) + ")")
      Pruefe(Bool(SelbsttestFokus(#G_VCanvas) And ZielUnklar()), "Tasten gehen an die Vorschau")
      SelbsttestVsFoto(8)
      Aktualisieren(0) : Pruefe(VsAlle(), "stilles Neuladen lässt die Vorschau offen")
      Gehe(0, d)
      Pruefe(Bool(Not VsOffen() And SelbsttestFokus(#G_ListeL)), "Ordnerwechsel schließt sie, Tasten wieder in der Liste")
      SelbsttestVsFoto(9)
    Case 21                                                ; Fenster deutlich abheben (Mike 22.12.2026), an/aus, alle Schemata
      Einst\ZeigeSpaltenkoepfe = #False
      For i = 0 To 5
        Einst\FensterDeutlich = Bool(i < 5) : Einst\Thema = StringField("tokyo-night|light|dark|gruvbox|dracula|tokyo-night", i + 1, "|")
        ThemaAnwenden() : Anordnen() : LeisteZeichnen(@Leiste)
        Pruefe(Bool(GadgetHeight(#G_Griff2) = IIfI(Bool(i < 5), 12, 7) And GadgetY(#G_Griff2) + GadgetHeight(#G_Griff2) = GadgetY(#G_ListeR) And SelbsttestPixel(#G_ListeL, 0.75, 8) = IIfI(Bool(i < 5), Farbe\BandAktiv, ThemaMischen(Farbe\PfadAktiv, Farbe\Akzent, 0.18))), "Fenster abheben " + IIfS(Bool(i < 5), "an", "aus") + ", " + Einst\Thema + ": Abstand und Kopfzeile")
        SelbsttestVsFoto(10 + i)
      Next
      Einst\FensterDeutlich = #True : Einst\ZeigeSpaltenkoepfe = #True : Einst\FensterAnzahl = 2
      ThemaAnwenden() : Anordnen()
  EndSelect
EndProcedure

Procedure SelbsttestWeiter()
  Protected *l.Liste = @Seite(0), i, n, *a.Auftrag, d.s = SelbsttestOrdner
  Protected NewList q.s()
  ; Jeder Schritt wartet, bis beide Seiten gelesen und alle Aufträge fertig sind
  If Seite(0)\Laedt Or Seite(1)\Laedt Or Seite(2)\Laedt Or AuftraegeAktiv() > 0 : ProcedureReturn : EndIf
  If VsKopien : ProcedureReturn : EndIf
  If VsOffen() And VsPfad <> "" And (Not VsFertig Or VsWunsch Or VsLaufend) : ProcedureReturn : EndIf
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
      ; schreibt der Lese-Thread gerade, meldet der Cache absichtlich „nichts da“ → kurz wiederholen
      For i = 1 To 40
        n = CacheLesen(SelbsttestOrdner, c())
        If n : Break : EndIf
        Delay(25)
      Next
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
      SelbsttestRollen()
      SelbsttestMonitor()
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
    Case 123 To 129
      If ProgramParameter(2) <> "--zeigen" : SelbsttestDrei(SelbsttestSchritt - 122, d) : EndIf
    Case 130
      If ProgramParameter(3) = "--dialoge" : AuftraegeFensterOeffnen() : EndIf
    Case 131 To 144, 146 To 151
      If ProgramParameter(2) <> "--zeigen" : SelbsttestVorschau(SelbsttestSchritt - 130, d) : EndIf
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
      If SelbsttestSchritt >= IIfI(Bool(ProgramParameter(2) = "--zeigen"), 400, 152)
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

  ThemaDeutlich = Bool(Einst\FensterDeutlich) : ThemaSetzen(Einst\Thema)
  ThemaSchriften(Einst\SchriftName, Einst\SchriftGroesse)
  ; Fensterposition nur übernehmen, wenn sie noch auf einem Bildschirm liegt
  x = Einst\FensterX : y = Einst\FensterY
  ; (Neben-Monitore dürfen negative Koordinaten haben, z. B. links vom Hauptmonitor oder höher; -1/-1 = noch nie gespeichert)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    n = Bool((x = -1 And y = -1) Or Not (MacPunktAufSchirm(x + 60, y + 12) Or MacPunktAufSchirm(x + Einst\FensterB / 2, y + 12)))
  CompilerElse
    n = Bool(x < 0 Or y < 0 Or ExamineDesktops() = 0 Or x > DesktopUnscaledX(DesktopWidth(0)) + 2000)
  CompilerEndIf
  If n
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
  CanvasGadget(#G_ListeM, 0, 0, 10, 10, #PB_Canvas_Keyboard)
  CanvasGadget(#G_Griff, 0, 0, 10, 10)
  CanvasGadget(#G_Griff2, 0, 0, 10, 10)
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
    MenuTitle("Vorschau")
    MenuItem(#MP_VorOeffnen, "Datei in der Vorschau öffnen …" + #TAB$ + IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "Cmd+O", "Ctrl+O"))
    MenuItem(#MP_VorSpeichern, "Kopie speichern unter …" + #TAB$ + IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "Cmd+S", "Ctrl+S"))
    MenuItem(#MP_VorDrucken, "Drucken …" + #TAB$ + IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "Cmd+P", "Ctrl+P"))
  EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Command | #PB_Shortcut_L, #MP_PfadEingabeOeffnen)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Command | #PB_Shortcut_O, #MP_VorOeffnen)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Command | #PB_Shortcut_S, #MP_VorSpeichern)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Command | #PB_Shortcut_P, #MP_VorDrucken)
  CompilerElse
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Control | #PB_Shortcut_L, #MP_PfadEingabeOeffnen)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Control | #PB_Shortcut_O, #MP_VorOeffnen)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Control | #PB_Shortcut_S, #MP_VorSpeichern)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Control | #PB_Shortcut_P, #MP_VorDrucken)
  CompilerEndIf

  BindGadgetEvent(#G_ListeL, @ListeDragStartGebunden(), #PB_EventType_DragStart)
  BindGadgetEvent(#G_ListeR, @ListeDragStartGebunden(), #PB_EventType_DragStart)
  BindGadgetEvent(#G_ListeL, @ListeMausBewegtGebunden(), #PB_EventType_MouseMove)
  BindGadgetEvent(#G_ListeR, @ListeMausBewegtGebunden(), #PB_EventType_MouseMove)
  BindGadgetEvent(#G_ListeM, @ListeDragStartGebunden(), #PB_EventType_DragStart)
  BindGadgetEvent(#G_ListeM, @ListeMausBewegtGebunden(), #PB_EventType_MouseMove)
  BindGadgetEvent(#G_Griff2, @GriffDragStartGebunden(), #PB_EventType_DragStart)
  BindGadgetEvent(#G_Griff, @GriffDragStartGebunden(), #PB_EventType_DragStart)
  BindGadgetEvent(#G_LeisteGriff, @LeisteGriffDragStartGebunden(), #PB_EventType_DragStart)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    MacDragEndeHandler = @DragBeendet()
  CompilerEndIf
  ; Ablegen ebenfalls gebunden: findet es während eines Drag-Vorgangs statt, erreicht es die Hauptschleife ggf. erst später
  BindEvent(#PB_Event_GadgetDrop, @AblegenGebunden(), #Fenster)
  EnableGadgetDrop(#G_ListeL, #PB_Drop_Files, #PB_Drag_Copy | #PB_Drag_Move)
  EnableGadgetDrop(#G_ListeR, #PB_Drop_Files, #PB_Drag_Copy | #PB_Drag_Move)
  EnableGadgetDrop(#G_ListeM, #PB_Drop_Files, #PB_Drag_Copy | #PB_Drag_Move)
  EnableGadgetDrop(#G_Leiste, #PB_Drop_Files, #PB_Drag_Copy | #PB_Drag_Link)
  CacheOeffnen()
  LeserSignatur = @SignaturBilden()
  LeserCacheText = @CacheTextFuerLeser() : LeserCacheSchreiben = @CacheSchreiben()
  MacRadEinhaengen(#G_ListeL, @RadGerollt())   ; pixelgenaues Rollen für Listen und Seitenleiste
  MacErsterKlickZulassen(#G_ListeL)            ; erster Klick ins inaktive Fenster wirkt sofort (Original P-54)
  AddWindowTimer(#Fenster, 4, 2000)            ; Ordner-Abgleich alle 2 s (Original H-01)
  ListeNeu(@Seite(0), #G_ListeL, 0)
  ListeNeu(@Seite(1), #G_ListeR, 1)
  ListeNeu(@Seite(2), #G_ListeM, 2)
  Seite(0)\SortSpalte = Einst\SortLinksSpalte : Seite(0)\SortAuf = Einst\SortLinksAuf
  Seite(1)\SortSpalte = Einst\SortRechtsSpalte : Seite(1)\SortAuf = Einst\SortRechtsAuf
  Seite(2)\SortSpalte = Einst\SortMitteSpalte : Seite(2)\SortAuf = Einst\SortMitteAuf
  LeisteNeu(@Leiste, #G_Leiste)
  Aktiv = ClampI(Einst\AktivRechts, 0, 2)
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
  FokusListe()
  Anordnen()
  SchirmPruefen()
EndProcedure

Procedure Ende()
  VsMerken()
  Speichern()
  LeserAnhalten(2000)
  CacheSchliessen()
  If Selbsttest : End IIfI(Bool(SelbsttestFehler = 0), 0, 1) : EndIf
  End 0
EndProcedure

Procedure SignaturErgebnis(*s.SigAuftrag)
  Protected s = *s\Seite, ziel.s
  SigWartet(s) = #False
  SigEinplanen(s, *s\Pfad, *s\DauerMs)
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
        Case #Fenster_Vorschau : VsSchliessen()
        Case #Fenster : If Not DialogOffen : Beenden = #True : EndIf
      EndSelect
    Case #PB_Event_SizeWindow
      If EventWindow() = #Fenster_Auftraege : AuftraegeFensterGroesse() : EndIf
    Case #PB_Event_MoveWindow
      If EventWindow() = #Fenster : AddWindowTimer(#Fenster, 9, 100) : EndIf    ; nach dem Loslassen: anderer Monitor?
    Case #PB_Event_Menu
      If Not DialogOffen : MenueEreignis(EventMenu()) : EndIf
    Case #PB_Event_Timer
      If EventWindow() = #Fenster_Auftraege
        AuftraegeFuellen() : AktionTitel()
      ElseIf EventTimer() = 10
        VsTakt()
      ElseIf EventTimer() = 3
        RemoveWindowTimer(#Fenster, 3) : Meldung = "" : AktionTitel()
      ElseIf EventTimer() = 5
        GriffTakt()
      ElseIf EventTimer() = 9
        SchirmTakt()
      ElseIf EventTimer() = 8
        LeisteGriffTakt()
      ElseIf EventTimer() = 6
        RemoveWindowTimer(#Fenster, 6)
        TitelPilleZeichnen(#True)
      ElseIf EventTimer() = 7
        If Not Seite(0)\Laedt And Not Seite(1)\Laedt And Not Seite(2)\Laedt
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
        For g = 0 To 2                               ; stilles Neuladen dauert länger als 1 s → doch „lädt …“ zeigen
          If Seite(g)\Laedt And Seite(g)\LaedtStill And ElapsedMilliseconds() - Seite(g)\LaedtSeit > 1000
            Seite(g)\LaedtStill = #False : ListeZeichnen(@Seite(g))
          EndIf
        Next
        If GetWindowState(#Fenster) <> #PB_Window_Minimize And AuftraegeAktiv() = 0 And Not DialogOffen
          SignaturTakt(IIfS(SeiteSichtbar(0), Seite(0)\Pfad, ""), IIfS(SeiteSichtbar(1), Seite(1)\Pfad, ""), IIfS(SeiteSichtbar(2), Seite(2)\Pfad, ""), Bool(GetActiveWindow() >= 0), Seite(0)\Laedt, Seite(1)\Laedt, Seite(2)\Laedt)
        EndIf
      ElseIf Selbsttest And EventTimer() = 1
        SelbsttestWeiter()
      EndIf
    Case #PB_Event_ActivateWindow
      SigNaechste(0) = 0 : SigNaechste(1) = 0 : SigNaechste(2) = 0            ; zurück in der App: Ordner beim nächsten Takt sofort abgleichen
      If EventWindow() = #Fenster And Not Selbsttest And Not DialogOffen
        OrteNeu()
      EndIf
    Case #Ereignis_OrdnerGelesen
      OrdnerGelesen(EventData())
    Case #Ereignis_FreiGelesen
      FreiGelesen(EventData())
    Case #Ereignis_Vorschau
      VsErgebnis(EventData())
    Case #Ereignis_VorschauKopie
      VsKopieFertig(EventData())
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
        Case #Fenster_Vorschau
          If g = #G_VCanvas : VsEreignis(typ) : EndIf
        Default
          Select g
            Case #G_ListeL : ListenEreignis(0, typ)
            Case #G_ListeR : ListenEreignis(1, typ)
            Case #G_ListeM : ListenEreignis(2, typ)
            Case #G_VCanvas : VsEreignis(typ)
            Case #G_Griff, #G_Griff2
              If Not GriffZiehen : GriffNr = Bool(g = #G_Griff2) : EndIf
              GriffEreignis(typ)
            Case #G_LeisteGriff : LeisteGriffEreignis(typ)
            Case #G_Leiste
              Select LeisteEreignis(@Leiste, #Fenster, typ)
                Case #LSA_Oeffnen
                  If Leiste\KlickPfad <> "" And VsAlle() : VsSchliessen() : EndIf
                  If Leiste\KlickPfad <> "" : Gehe(Aktiv, Leiste\KlickPfad) : FokusListe() : EndIf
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
          If g >= #G_Stop And g <= #G_Auspacken : FokusListe() : EndIf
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
