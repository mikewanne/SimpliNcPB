; SimpliNC PB – Zweispalten-Dateimanager in PureBasic (Claude, 20.12.2026)
; Vorbild: SimpliNC 0.5.38 (Python/Qt). Plan: PLAN.md, Stand: UEBERGABE.md. Bauen: ./build.sh
; Ziel: genauer Ersatz für SimpliNC (nur macOS). Dateiaktionen laufen im Hintergrund (src/kern/auftraege.pbi).
EnableExplicit

#VERSION$ = "1.6.2"
#APPNAME$ = "SimpliNC PB"

XIncludeFile "src/werkzeugkasten.pbi"
XIncludeFile "src/kern/pfade.pbi"
XIncludeFile "src/kern/format.pbi"
XIncludeFile "src/kern/eintraege.pbi"
XIncludeFile "src/kern/anordnung.pbi"
XIncludeFile "src/kern/verknuepfung.pbi"
XIncludeFile "src/kern/einstellungen.pbi"
XIncludeFile "src/kern/webseiten.pbi"
XIncludeFile "src/kern/menueordnung.pbi"
XIncludeFile "src/kern/orte.pbi"
XIncludeFile "src/kern/leistenordnung.pbi"
XIncludeFile "src/kern/rechner.pbi"
XIncludeFile "src/kern/leser.pbi"
XIncludeFile "src/kern/cache.pbi"
XIncludeFile "src/plattform/posix.pbi"
XIncludeFile "src/kern/suche.pbi"
XIncludeFile "src/kern/auftraege.pbi"
XIncludeFile "src/kern/vergleich.pbi"
XIncludeFile "src/kern/sichern.pbi"
XIncludeFile "src/kern/beobachter.pbi"
XIncludeFile "src/kern/vorschau.pbi"
XIncludeFile "src/kern/film.pbi"
XIncludeFile "src/kern/html.pbi"
XIncludeFile "src/kern/stl.pbi"
XIncludeFile "src/kern/starten.pbi"
XIncludeFile "src/kern/ki.pbi"
XIncludeFile "src/kern/terminalwahl.pbi"
XIncludeFile "src/kern/tippen.pbi"
XIncludeFile "src/kern/markdown.pbi"
XIncludeFile "src/kern/archiv.pbi"
XIncludeFile "src/plattform/pdf.pbi"
XIncludeFile "src/kern/svg.pbi"
XIncludeFile "src/plattform/bild.pbi"
XIncludeFile "src/kern/umwandeln.pbi"
XIncludeFile "src/plattform/bildwandel.pbi"
XIncludeFile "src/plattform/dateisymbole.pbi"
XIncludeFile "src/plattform/drucken.pbi"
XIncludeFile "src/kern/brief.pbi"
XIncludeFile "src/plattform/briefsatz.pbi"
XIncludeFile "src/plattform/textfeld.pbi"
XIncludeFile "src/plattform/mac.pbi"
XIncludeFile "src/plattform/webansicht.pbi"
XIncludeFile "src/plattform/htmlansicht.pbi"
XIncludeFile "src/plattform/film.pbi"
XIncludeFile "src/plattform/last.pbi"
XIncludeFile "src/plattform/programme.pbi"
XIncludeFile "src/kern/git.pbi"
XIncludeFile "src/kern/gitlauf.pbi"
XIncludeFile "src/kern/groessen.pbi"
XIncludeFile "src/kern/aufraeumen.pbi"
XIncludeFile "src/kern/entfernen.pbi"
XIncludeFile "src/kern/protokoll.pbi"
XIncludeFile "src/kern/filterverlauf.pbi"
XIncludeFile "src/ui/thema.pbi"
XIncludeFile "src/plattform/terminal.pbi"
XIncludeFile "src/ui/symbole.pbi"
XIncludeFile "src/ui/knoepfe.pbi"
XIncludeFile "src/ui/liste.pbi"
XIncludeFile "src/ui/seitenleiste.pbi"
XIncludeFile "src/ui/dialoge.pbi"
XIncludeFile "src/ui/reiter.pbi"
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
  #G_Umwandeln                 ; Knöpfe müssen zwischen #G_Stop und #G_WzKnopf stehen, sonst löst schon das Darüberfahren aus
  #G_Info
  #G_Editor
  #G_NeuOrdner
  #G_NeuDatei
  #G_Packen
  #G_Auspacken
  #G_Suchen
  #G_WzKnopf
  #G_Werkzeuge
  #G_RechnerFenster
  #G_Last
  #G_TitelFortschritt
  #G_SicherHinweis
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
  #G_FilterTipp                ; grauer Rest des Filter-Vorschlags
  #G_BrKopf
  #G_BrListe
  #G_BrText
  #G_BrBlatt
  #G_BrFlaeche                 ; Schreibtisch hinter dem Blatt, darin Rahmen, darin das Textfeld
  #G_BrRahmen
  #G_InKopf
  #G_InLeer                    ; Hinweis an der Stelle der Internetseite
  #G_OpSeite                   ; Optimierer
  #G_TeKopf                    ; Terminal
  #G_TeFlaeche
  #G_FilterRahmen              ; Rahmen, Lupe und ✕ um das Filterfeld
EndEnumeration

Enumeration Menues
  #M_Haupt
  #M_Kontext
  #M_Sterne
  #M_PfadKontext
  #M_LeisteKontext
  #M_ZielWahl
  #M_Git
  #M_Werkzeuge
  #M_Briefe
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
  #MP_Bearbeiten
  #MP_NeuerOrdner
  #MP_Tasten
  #MP_Rueckgaengig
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
  #MP_OrtWeg
  #MP_OrteAlle
  #MP_OrteFolgeWeg
  #MP_LeisteAutoBreite
  #MP_ServerVerbinden
  #MP_Suchen
  #MP_Werkzeuge
  #MP_Rechner
  #MP_WzStarten
  #MP_WzHoch
  #MP_WzRunter
  #MP_WzTeil1
  #MP_WzTeil2
  #MP_WzTeil3
  #MP_WzTeil4
  #MP_WzTeil5
  #MP_WzTeilAlle
  #MP_WzWeg
  #MP_Briefe
  #MP_BrUmbenennen
  #MP_BrZeigen
  #MP_BrPapierkorb
  #MP_Umwandeln
  #MP_Vergleichen
  #MP_SiNeu
  #MP_SiStarten
  #MP_SiZeigen
  #MP_SiAendern
  #MP_SiWeg
  #MP_InOeffnen
  #MP_InSeite
  #MP_InBrowser
  #MP_InEinstellen
  #MP_Optimierer
  #MP_OpTage0
  #MP_OpTage1
  #MP_OpTage2
  #MP_OpTage3
  #MP_TeOeffnen
  #MP_TeKopieren
  #MP_TeEinfuegen
  #MP_TeGroesser
  #MP_TeKleiner
  #MP_TeNeu
  #MP_ZielFenster0            ; Zielwahl: + Seite
  #MP_ZielFenster1
  #MP_ZielFenster2
  #MP_GitInfo
  #MP_GitHolen
  #MP_GitUebernehmen
  #MP_GitBeiseite
  #MP_GitTerminal
  #MP_LeisteFenster0          ; Ort in einem bestimmten Fenster öffnen: + Seite
  #MP_LeisteFenster1
  #MP_LeisteFenster2
  #MP_VorOeffnen
  #MP_VorSpeichern
  #MP_VorDrucken
  #MP_FilterReturn
  #MP_FilterEsc
  #MP_FilterRunter
  #MP_FilterRechts
EndEnumeration
#MP_Favorit = 1000          ; + Index
#MP_FavoritWeg = 2000       ; + Index
#MP_BrSchrift = 4000        ; + 0…2
#MP_BrGroesse = 4100        ; + Punkt
#MP_BrTab = 4200            ; + Millimeter
#MP_OrtHaken = 5000         ; + Index in OrteMenue(), höchstens 899. Nicht 3000: Dort beginnen die Punkte von kontext.pbi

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

#LeisteFilterH = 26
#LeisteFreiH = 22
#UntenKnopfH = 26
#UntenLuecke = 4
MitteB = 46
Global GriffB.i = 7                    ; Abstand/Teiler zwischen den Dateifenstern (setzt AnordnenInnen)
#LeisteGriffB = 5

; --- Hilfen ----------------------------------------------------------------------------------------------------------
Global FreiText.s
Procedure Titel(lauf.s = "")
  Protected t.s = #APPNAME$ + " " + #VERSION$
  If lauf <> "" : t + "  —  " + lauf : EndIf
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
  LEchteSymbole = Einst\EchteSymbole
  LOrdnerGroessen = Einst\OrdnerGroessen
  LKoepfe = Einst\ZeigeSpaltenkoepfe : LPfadzeile = Einst\ZeigePfadzeilen : LFusszeile = Einst\ZeigeFusszeilen
  AuftragSchonend = Einst\Schonend
  ProtokollSetzen(Einst\Fehlerprotokoll, EinstProtokollOrdner())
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

Declare MeldungZeigen(text.s, ms.i = 4000, knopf.s = "")
Procedure Speichern()
  Static gemeldet.q
  EinstAusListe()
  If GetWindowState(#Fenster) = #PB_Window_Normal
    Einst\FensterX = WindowX(#Fenster) : Einst\FensterY = MacFensterY(#Fenster)
    Einst\FensterB = WindowWidth(#Fenster) : Einst\FensterH = WindowHeight(#Fenster)
  EndIf
  If Not EinstSpeichern(@Einst) And (gemeldet = 0 Or ElapsedMilliseconds() - gemeldet > 60000)
    gemeldet = ElapsedMilliseconds()
    MeldungZeigen("Die Einstellungen ließen sich nicht speichern (Laufwerk voll oder gesperrt?).", 8000)
  EndIf
EndProcedure

Procedure.i FotoModus()                                  ; nur mit Wegwerf-Konfiguration
  ProcedureReturn Bool(GetEnvironmentVariable("SIMPLINC_PB_FOTO") <> "" And GetEnvironmentVariable("SIMPLINC_PB_CONFIG_DIR") <> "")
EndProcedure

; --- Seitenleiste: Laufwerke und Orte ---
; Ob ein Ordner da ist, wird in einem Thread geprüft: Ein hängendes Netz- oder Cloud-Laufwerk hält die Oberfläche nicht an.
; Es läuft höchstens ein Thread; solange er hängt, bleibt die letzte bekannte Liste stehen. Favoriten kommen ungeprüft dazu.
; Reste abgebrochener Läufe löschen, sobald ihr Laufwerk da ist. Im Thread: Ein hängendes Netzlaufwerk darf nichts anhalten.
#Ereignis_Reste = #PB_Event_FirstCustomValue + 43              ; EventData() = Anzahl
Global ResteLaeuft.i
Procedure ResteThread(dummy.i)
  Protected n = JournalNachholen()
  ResteLaeuft = #False
  If n And IsWindow(#Fenster) : PostEvent(#Ereignis_Reste, #Fenster, 0, 0, n) : EndIf
EndProcedure

Procedure ResteSuchen()
  Protected n
  LockMutex(JournalMutex) : n = MapSize(JournalAlt()) : UnlockMutex(JournalMutex)
  If n = 0 Or ResteLaeuft : ProcedureReturn : EndIf
  ResteLaeuft = #True : If CreateThread(@ResteThread(), 0) = 0 : ResteLaeuft = #False : EndIf
EndProcedure

#Ereignis_Orte = #PB_Event_FirstCustomValue + 42            ; EventData() = *OrteAuftrag
Structure OrteAuftrag
  List Orte.Ort()
  Sig.s
  AltSig.s
  NurWennNeu.i                                            ; nur sammeln, wenn sich die Laufwerke geändert haben
  Unveraendert.i
  TestWarten.i                                            ; nur Selbsttest: so viele ms „hängen“
EndStructure
Global NewList OrteStand.Ort()
Global OrteLaeuft.i, OrteNochmal.i, OrteTestWarten.i

Procedure OrteSammeln(*o.OrteAuftrag)
  *o\Sig = OrtLaufwerkeSignatur()
  If *o\NurWennNeu And *o\Sig = *o\AltSig : *o\Unveraendert = #True : ProcedureReturn : EndIf
  OrtLaufwerke(*o\Orte())
  OrtStandard(*o\Orte())
EndProcedure

Procedure OrteThread(*o.OrteAuftrag)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected pool = CocoaMessage(0, 0, "NSAutoreleasePool new")
  CompilerEndIf
  If *o\TestWarten : Delay(*o\TestWarten) : EndIf
  OrteSammeln(*o)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    CocoaMessage(0, pool, "drain")
  CompilerEndIf
  If LeserHalt : FreeStructure(*o) : Else : PostEvent(#Ereignis_Orte, #Fenster, 0, 0, *o) : EndIf
  LeserZaehlen(-1)
EndProcedure

Declare Anordnen()
Global LeisteWunschB.i                                    ; breiteste Zeile der Seitenleiste, 0 = noch nicht gemessen
; Misst die breiteste Zeile neu und passt bei Bedarf das ganze Fenster an (nur bei automatischer Breite)
Procedure LeisteBreiteAnpassen()
  Protected alt = Einst\SeitenleisteBreite
  If Not Einst\LeisteAuto Or Not Einst\ZeigeSeitenleiste : LeisteWunschB = 0 : ProcedureReturn : EndIf
  LeisteWunschB = LeisteWunschBreite(@Leiste)
  If LeisteWunschB > 0 And LoBreite(LeisteWunschB, WindowWidth(#Fenster)) <> alt : Anordnen() : EndIf
EndProcedure

Procedure OrteAnzeigen()
  CopyList(OrteStand(), Leiste\Orte())
  LoOrdnen(Leiste\Orte(), Einst\OrteReihenfolge())
  Leiste\OrteWeg = LoAusblenden(Leiste\Orte(), Einst\OrteAus()) : Leiste\Zu = Einst\LeisteZu
  If FotoModus()                                         ; Bilder für die Doku: keine Laufwerke und Dienste dieses Rechners
    ForEach Leiste\Orte()
      If (Leiste\Orte()\Gruppe = #Gruppe_Laufwerke And Leiste\Orte()\Pfad <> "/") Or FindString("|Sync (Syncthing)|Dropbox|", "|" + Leiste\Orte()\Name + "|") : DeleteElement(Leiste\Orte()) : EndIf
    Next
  EndIf
  LastElement(Leiste\Orte())
  ForEach Einst\Lesezeichen()
    AddElement(Leiste\Orte())
    Leiste\Orte()\Name = Einst\Lesezeichen()\Name
    Leiste\Orte()\Pfad = Einst\Lesezeichen()\Pfad
    Leiste\Orte()\Gruppe = #Gruppe_Favoriten
  Next
  Leiste\AktuellerPfad = Seite(Aktiv)\Pfad
  LeisteZeichnen(@Leiste)
  LeisteBreiteAnpassen()
EndProcedure

Procedure OrteStarten(nurWennNeu.i)
  Protected *o.OrteAuftrag
  If OrteLaeuft
    If Not nurWennNeu : OrteNochmal = #True : EndIf
    ProcedureReturn
  EndIf
  *o = AllocateStructure(OrteAuftrag)
  *o\NurWennNeu = nurWennNeu : *o\AltSig = LetzteLaufwerkSig : *o\TestWarten = OrteTestWarten
  LeserZaehlen(1) : OrteLaeuft = #True
  If CreateThread(@OrteThread(), *o) = 0 : LeserZaehlen(-1) : OrteLaeuft = #False : FreeStructure(*o) : EndIf
EndProcedure

Procedure OrteFertig(*o.OrteAuftrag)
  OrteLaeuft = #False
  If Not *o\Unveraendert
    CopyList(*o\Orte(), OrteStand()) : LetzteLaufwerkSig = *o\Sig
    OrteAnzeigen()
    ResteSuchen()                                          ; ein Laufwerk kam oder ging
  EndIf
  FreeStructure(*o)
  If OrteNochmal : OrteNochmal = #False : OrteStarten(#False) : EndIf
EndProcedure

Procedure OrteNeu()
  Protected o.OrteAuftrag
  If FotoModus()                                         ; Doku-Bilder: Liste muss sofort vollständig sein
    OrteSammeln(@o) : CopyList(o\Orte(), OrteStand()) : LetzteLaufwerkSig = o\Sig
  Else
    OrteStarten(#False)
  EndIf
  OrteAnzeigen()
EndProcedure

; --- Schnellfilter merken und zurücksetzen ---
Declare FilterTippZeigen()
Declare FilterRahmenMalen()
Procedure FilterZuruecksetzen(s.i, merken.i = #True)
  If Seite(s)\Filter = "" : ProcedureReturn : EndIf
  If merken : FilterMerken(Einst\FilterVerlauf(), Seite(s)\Filter) : EndIf
  Seite(s)\Filter = ""
  If s = Aktiv : SetGadgetText(#G_Filter, "") : FilterTippZeigen() : FilterRahmenMalen() : EndIf
  ListeSichtBauen(@Seite(s))
EndProcedure

Declare.i GitGehoertDazu(s.i, pfad.s)
Declare GitVergessen(s.i)
; --- Navigation ------------------------------------------------------------------------------------------------------
Global Dim CursorZeigen.i(2)
; zeigen: Die Zeile cursorName nach dem Laden ins Bild holen (neu angelegt, umbenannt). Das automatische Aktualisieren
; ruft mit #False – dort bleibt die Rollposition stehen.
Declare GroessenHolen(s.i)
Declare SucheVergessen(s.i)
Declare SucheAuffrischen(s.i, cursorName.s)
Declare.i SucheKennt(s.i, name.s)
Declare SucheBeenden(s.i)
Procedure Gehe(s.i, pfad.s, cursorName.s = "", zeigen.i = #True)
  Protected still.i
  pfad = PfadNormal(pfad)
  If pfad = "" : pfad = "/" : EndIf
  If Seite(s)\Suche <> ""
    If PfadNormal(Seite(s)\Pfad) = pfad And (Not zeigen Or (cursorName <> "" And SucheKennt(s, cursorName))) : SucheAuffrischen(s, cursorName) : ProcedureReturn : EndIf   ; Treffer bleiben stehen
    SucheVergessen(s)                              ; Ordner angewählt, oder hier ist etwas Neues entstanden: Ordner zeigen
    If PfadNormal(Seite(s)\Pfad) = pfad : Seite(s)\Pfad = "" : EndIf
  EndIf
  If VsAlle() And Seite(s)\Pfad <> "" And PfadNormal(Seite(s)\Pfad) <> pfad : VsSchliessen() : EndIf     ; den neuen Ordner auch zeigen
  If PfadNormal(Seite(s)\Pfad) <> pfad
    FilterZuruecksetzen(s)
    Seite(s)\Oben = 0 : Seite(s)\Versatz = 0
    HoehenVonHand = 0                              ; neuer Ordner: Höhen wieder dem Inhalt anpassen
    CursorZeigen(s) = #True                        ; neuer Ordner: nach dem Laden Cursorzeile ins Bild holen
  Else
    ; derselbe Ordner, der schon ohne Fehler angezeigt wird: still neu laden (kein „lädt …“, kein Schnappschuss)
    still = Bool(Seite(s)\Fehler = "" And Seite(s)\Pfad <> "")
    If cursorName <> "" And zeigen : CursorZeigen(s) = #True : EndIf
  EndIf
  Seite(s)\Pfad = pfad
  If Seite(s)\GitText <> "" And Not GitGehoertDazu(s, pfad) : GitVergessen(s) : EndIf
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
    GroessenHolen(s)
    If CursorZeigen(s) : ListeCursorZeigen(@Seite(s)) : EndIf
    Seite(s)\Laedt = #True
  EndIf
  If s = Aktiv
    If Not still
      Titel()
      Leiste\AktuellerPfad = pfad
      LeisteZeichnen(@Leiste)
    EndIf
    FreiStarten(ArcEchterOrdner(pfad))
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
  If Seite(s)\Suche <> "" : SucheBeenden(s) : ProcedureReturn : EndIf
  If ListeIstWurzel(@Seite(s)) : ProcedureReturn : EndIf
  Gehe(s, PfadEltern(Seite(s)\Pfad), PfadName(Seite(s)\Pfad))
EndProcedure

Procedure MitStandardprogrammOeffnen(pfad.s)
  If PrgProbe("programm " + pfad) : ProcedureReturn : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    RunProgram("/usr/bin/open", PfadArg(pfad), "")
  CompilerElse
    RunProgram("xdg-open", PfadArg(pfad), "")
  CompilerEndIf
EndProcedure

; Datei aus einem Archiv öffnen: im Hintergrund in den privaten Zwischenordner, dann ans Standardprogramm (nur lesbar)
#Ereignis_ArchivDatei = #PB_Event_FirstCustomValue + 41
Structure ArchivDatei
  Pfad.s
  Echt.s
  Fehler.s
EndStructure

Procedure ArchivDateiThread(*d.ArchivDatei)
  Protected f.String
  *d\Echt = ArcDatei(*d\Pfad, 0, @f)
  *d\Fehler = f\s
  If LeserHalt : FreeStructure(*d) : Else : PostEvent(#Ereignis_ArchivDatei, LeserFenster, 0, 0, *d) : EndIf
  LeserZaehlen(-1)
EndProcedure

Declare MeldungZeigen(text.s, ms.i = 4000, knopf.s = "")
Procedure ArchivDateiOeffnen(pfad.s)
  Protected *d.ArchivDatei
  If ArcEndung(pfad) : MeldungZeigen("Archiv im Archiv: bitte erst herauskopieren.") : ProcedureReturn : EndIf
  *d = AllocateStructure(ArchivDatei) : *d\Pfad = pfad
  LeserZaehlen(1)
  If CreateThread(@ArchivDateiThread(), *d) = 0 : LeserZaehlen(-1) : FreeStructure(*d) : EndIf
EndProcedure

Procedure Oeffnen(s.i)
  Protected *l.Liste = @Seite(s), p.s
  If *l\Cursor < 0 Or *l\Cursor >= *l\Anzahl : ProcedureReturn : EndIf
  p = ListeEintragPfad(*l, @*l\Zeile(*l\Cursor))
  Select *l\Zeile(*l\Cursor)\Typ
    Case #Typ_Hoch : Hoch(s)
    Case #Typ_Ordner : Gehe(s, p)
    Default
      If ArcIst(PfadEltern(p))
        ArchivDateiOeffnen(p)
      ElseIf Einst\ArchivWieOrdner And ArcEndung(p) And ArcIst(p)
        Gehe(s, p)
      ElseIf Not Selbsttest
        MitStandardprogrammOeffnen(p)
      EndIf
  EndSelect
EndProcedure

Declare Anordnen()
; Nur umschalten, ohne Listen zu zeichnen und ohne den Tastaturfokus zu setzen
Procedure SeiteUmschalten(s.i)
  ClearMap(Seite(Aktiv)\Korb()) : Seite(Aktiv)\Wahl = ""      ; wie SimpliNC: Korb der verlassenen Seite leeren
  If s <> Aktiv And Einst\FilterModus = "leave" : FilterZuruecksetzen(Aktiv) : EndIf
  Seite(Aktiv)\Aktiv = #False
  Aktiv = s
  Seite(Aktiv)\Aktiv = #True
  SetGadgetText(#G_Filter, Seite(Aktiv)\Filter) : FilterRahmenMalen()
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

Global EreignisProtokoll.i = Bool(GetEnvironmentVariable("SIMPLINC_PB_EREIGNISSE") = "1")
Declare LastZeigen()
Declare LastWeichen()
Declare SichHinweisZeigen()
Declare EinstFensterOeffnen()
Declare TePlatz(x.i, y.i, b.i, h.i)
Declare TeThema()
Declare FKuerzel(an.i)
Global InWahl.i                   ; Seite unter dem Rechtsklick in der Werkzeugleiste
XIncludeFile "src/ui/aktionen.pbi"
XIncludeFile "src/ui/markdown.pbi"
XIncludeFile "src/ui/vorschau.pbi"
XIncludeFile "src/ui/film.pbi"
XIncludeFile "src/ui/starten.pbi"
XIncludeFile "src/ui/tasten.pbi"
XIncludeFile "src/ui/lastanzeige.pbi"
XIncludeFile "src/ui/sicherhinweis.pbi"
XIncludeFile "src/ui/werkzeuge.pbi"
XIncludeFile "src/ui/briefe.pbi"
XIncludeFile "src/ui/internet.pbi"
XIncludeFile "src/ui/html.pbi"
XIncludeFile "src/ui/modell.pbi"
XIncludeFile "src/ui/optimierer.pbi"
Procedure.i HauptBelegt() : ProcedureReturn Bool(VsAlle() Or BrImHaupt() Or InImHaupt() Or TeImHaupt() Or OpOffen()) : EndProcedure      ; steht etwas über den Dateifenstern?

; --- Anordnung -------------------------------------------------------------------------------------------------------
Global GrenzSchrift.i, GrenzName.i, GrenzM.i          ; Textbreiten je Schrift gemerkt (nicht bei jedem Ziehen messen)
Procedure.i AnordnungGrenzen(*schmal.Integer, *breit.Integer)
  Protected name, spalten, panel, leiste, mm, sicht.AnoRahmen, hoch
  If GrenzSchrift <> SchriftNormal\Id Or GrenzName = 0
    If StartDrawing(CanvasOutput(#G_ListeL))
      DrawingFont(SchriftNormal\Id)
      GrenzName = TextWidth("MMMMMMMMMMMMMMMMMM") : GrenzM = TextWidth("M")
      StopDrawing()
      GrenzSchrift = SchriftNormal\Id
    EndIf
  EndIf
  name = Int(GrenzName / Seite(0)\S) : mm = Int(GrenzM / Seite(0)\S)
  spalten = IIfI(LZeigeArt, LBreiteArt, 0) + IIfI(LZeigeGroesse, LBreiteGroesse, 0) + IIfI(LZeigeDatum, LBreiteDatum, 0)
  MacSchirm(#Fenster, @sicht, @hoch)
  If Not hoch : name / 2 : spalten * 2 / 3 : EndIf      ; Querformat: erst stapeln, wenn es wirklich eng wird (Mike 22.12.2026)
  panel = name + spalten + 28
  leiste = IIfI(Einst\ZeigeSeitenleiste, Einst\SeitenleisteBreite, 0)
  *schmal\i = 2 * panel + 72 + leiste
  *breit\i = *schmal\i + MaxI(64, 4 * mm)
EndProcedure

Global KnopfB.i = 42                                      ; Kantenlänge bei Knopfgröße „auto“
Procedure MitteKnoepfe(x.i, y.i, senkrecht.i, laenge.i)
  ; Reihenfolge wie SimpliNC: Stop · Kopieren · Verschieben | Anfang · Ende | Stern · Aufträge | Papierkorb | Zahnrad · Ansicht
  ; Bei schmalem/niedrigem Fenster schrumpfen erst Abstände, dann Knopfgröße, damit Zahnrad & Ansicht nie abgeschnitten werden.
  Protected Dim g.i(10), n = 10 + Bool(Einst\UwKnopf), gruppen = 4 + Bool(Einst\UwKnopf), i, p, b = 42, h = 40, luecke = 6, abs = 14, rand = 8, dimHaupt, bedarf, rest
  If Einst\KnopfGroesse = "small" : b = 32 : h = 32 : EndIf
  If Einst\KnopfGroesse = "auto" : b = KnopfB : h = KnopfB - 2 : EndIf
  dimHaupt = IIfI(senkrecht, h, b)
  bedarf = 2 * rand + n * dimHaupt + (n - 1) * luecke + gruppen * abs
  If laenge > 0 And bedarf > laenge
    rand = 4 : luecke = 3 : abs = 6
    bedarf = 2 * rand + n * dimHaupt + (n - 1) * luecke + gruppen * abs
    If bedarf > laenge
      rand = 2 : luecke = 2 : abs = 4
      rest = laenge - (2 * rand + (n - 1) * luecke + gruppen * abs)
      dimHaupt = ClampI(rest / n, 24, dimHaupt)
      If senkrecht : h = dimHaupt : Else : b = dimHaupt : EndIf
    EndIf
  EndIf
  g(0) = #G_Stop : g(1) = #G_Kopieren : g(2) = #G_Verschieben : g(3) = #G_Anfang : g(4) = #G_Ende
  g(5) = #G_Stern : g(6) = #G_Auftraege : g(7) = #G_Papierkorb : g(8) = #G_Zahnrad : g(9) = #G_Ansicht : g(10) = #G_Umwandeln
  p = rand
  For i = 0 To 10
    If i = 3 Or i = 5 Or i = 7 Or i = 8 Or i = 10 : p + abs : EndIf
    HideGadget(g(i), Bool(MitteB = 0 Or HauptBelegt() Or i >= n))
    If senkrecht
      KnopfPlatz(g(i), x + (MitteB - b) / 2, y + p, b, h)
    Else
      KnopfPlatz(g(i), x + p, y + (MitteB - h) / 2, b, h)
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

Declare StapelhoehenNachziehen()
XIncludeFile "src/ui/filterfeld.pbi"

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
  If FileSize(ziel) = -2 Or ArcIst(ziel)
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
  KnopfB = LoKnopfGroesse(WindowHeight(#Fenster) - MenuHeight())
  MitteB = IIfI(Einst\ZeigeMittelsteg, IIfI(Bool(Einst\KnopfGroesse = "small"), 46, IIfI(Bool(Einst\KnopfGroesse = "auto"), MaxI(46, KnopfB + 8), 50)), 0)
  Protected fb = WindowWidth(#Fenster), fh = WindowHeight(#Fenster) - MenuHeight(), lb, x0, w, h, lw, th, nutzH, schmal, breit, gewollt
  Protected Dim u.i(6), Dim uk.AnoKnopf(6), unten = 5 + Bool(Einst\Suche), Dim h3.i(2), i, untenH, knopfH, zahl, y
  Static Dim versteckt.i(4)
  If Einst\LeisteAuto And LeisteWunschB > 0 : Einst\SeitenleisteBreite = LoBreite(LeisteWunschB, fb) : EndIf      ; gemerkt: der nächste Start beginnt richtig
  Protected zu, wk, lz, frei, fi, br = BrImHaupt()
  If Not Einst\Werkzeuge : WzHaupt\Modus = #Wz_Aus : EndIf
  lb = IIfI(Bool(Einst\ZeigeSeitenleiste Or WzHaupt\Modus Or br), ClampI(Einst\SeitenleisteBreite, 120, 420), 0)
  ; Der Taschenrechner braucht Platz; beim Schreiben gehört er dem Blatt
  If WzHaupt\Modus : lb = MaxI(lb, 200) : ElseIf br : lb = #Br_ListeB : EndIf
  If lb : lb = MinI(lb, MaxI(160, fb - 340)) : EndIf        ; die Mittelleiste braucht 308 Punkte, sonst fehlen hinten Knöpfe
  zu = Bool(lb = 0 Or WzHaupt\Modus Or br)                 ; Werkzeugleiste oder Briefliste stehen anstelle der Laufwerke
  wk = IIfI(Einst\Werkzeuge, KnopfHoehe() + 6, 0)
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    lz = IIfI(Einst\LastAnzeige, #LastZeileH, 0)
    HideGadget(#G_Last, Bool(lb = 0 Or lz = 0))
    If lb And lz : ResizeGadget(#G_Last, 0, fh - lz, lb, lz) : LastZeichnen() : EndIf
    HideGadget(#G_SicherHinweis, Bool(lb = 0 Or Not SichHinweisDa()))
    If lb And SichHinweisDa() : lz + #LastZeileH : ResizeGadget(#G_SicherHinweis, 0, fh - lz, lb, #LastZeileH) : SichHinweisZeichnen(lb) : EndIf
  CompilerEndIf
  frei = Bool(Not Einst\ZeigeFusszeilen And Einst\FreiAnzeige = "sidebar") : fi = IIfI(Einst\FilterFeld, #LeisteFilterH + 4, 0)      ; was ausgeblendet ist, gibt seinen Platz her
  HideGadget(#G_Leiste, zu) : HideGadget(#G_FilterRahmen, Bool(zu Or fi = 0)) : HideGadget(#G_Filter, Bool(zu Or fi = 0)) : HideGadget(#G_Frei, Bool(zu Or Not frei)) : HideGadget(#G_LeisteGriff, Bool(lb = 0))
  HideGadget(#G_WzKnopf, Bool(lb = 0 Or WzHaupt\Modus Or wk = 0)) : HideGadget(#G_Werkzeuge, Bool(WzHaupt\Modus = #Wz_Aus))
  frei = IIfI(frei, #LeisteFreiH + 4, 4)
  If zu Or fi = 0 : HideGadget(#G_FilterTipp, #True) : EndIf
  If lb
    ResizeGadget(#G_Leiste, 0, 0, lb, fh - lz - wk - fi - frei - 4)
    If wk : KnopfPlatz(#G_WzKnopf, 8, fh - lz - wk - IIfI(br, 0, fi + frei), lb - 16, wk - 6) : EndIf
    If fi And Not zu : FilterPlatz(8, fh - lz - frei - fi, lb - 16, #LeisteFilterH) : EndIf
    ResizeGadget(#G_Frei, 10, fh - lz - #LeisteFreiH - 4, lb - 16, #LeisteFreiH)
    If WzHaupt\Modus And (GadgetWidth(#G_Werkzeuge) <> lb Or GadgetHeight(#G_Werkzeuge) <> fh - lz)
      ResizeGadget(#G_Werkzeuge, 0, 0, lb, fh - lz) : WzMalen(@WzHaupt)
    EndIf
    ResizeGadget(#G_LeisteGriff, lb, 0, #LeisteGriffB, fh)
  EndIf
  ; Anordnung bestimmen
  If ManuellAnordnung >= 0
    gewollt = ManuellAnordnung
  ElseIf Einst\AutoAnordnung = 0
    gewollt = #Anordnung_Neben
  ElseIf Einst\AutoAnordnung = 2
    gewollt = #Anordnung_Unter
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
    If HauptBelegt() : y = #True : EndIf
    If versteckt(i) <> y + 1
      versteckt(i) = y + 1
      Select i
        Case 3 : HideGadget(#G_Griff, y)
        Case 4 : HideGadget(#G_Griff2, y)
        Default : HideGadget(Seite(i)\Gadget, y)
      EndSelect
    EndIf
  Next
  KnopfSymbol(#G_Ansicht, IIfI(Bool(Anordnung = #Anordnung_Neben), #Sym_Unter, #Sym_Neben))
  GadgetToolTip(#G_Ansicht, IIfS(Bool(Anordnung = #Anordnung_Neben), "Dateiseiten untereinander anzeigen", "Dateiseiten nebeneinander anzeigen"))
  x0 = lb + IIfI(lb, #LeisteGriffB, 0)
  w = fb - x0 - 4
  ; untere Funktionsleiste: textbreiter Umbruch wie im Original (F-33 / ButtonBar.reflow) statt fixer 118 px je Knopf
  u(0) = #G_Info : u(1) = #G_Editor : u(2) = #G_NeuOrdner : u(3) = #G_NeuDatei : u(4) = #G_Packen : u(5) = #G_Auspacken : u(6) = #G_Suchen
  knopfH = MaxI(#UntenKnopfH, KnopfHoehe())
  For i = 0 To unten
    uk(i)\NatBreite = KnopfNatBreite(u(i))
  Next
  untenH = AnoKnopfleiste(uk(), unten + 1, w, knopfH, #UntenLuecke)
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
  For i = 0 To unten : HideGadget(u(i), HauptBelegt()) : Next
  If unten < 6 : HideGadget(#G_Suchen, #True) : EndIf
  If BrImHaupt()
    HideGadget(#G_BrListe, Bool(WzHaupt\Modus <> #Wz_Aus))
    BrPlatz(x0, 4, w, MaxI(1, fh - 8), lb, fh - lz - wk - 4)
  ElseIf InImHaupt()
    InPlatz(x0, 4, w, MaxI(1, fh - 8))
  ElseIf TeImHaupt()
    TePlatz(x0, 4, w, MaxI(1, fh - 8))
  ElseIf OpOffen()
    OpPlatz(x0, 4, w, MaxI(1, fh - 8))
  ElseIf VsAlle()
    ResizeGadget(#G_VCanvas, x0, 4, w, MaxI(1, fh - 8))
    VsZeichnen()
  ElseIf VsPlatz >= 0
    i = Seite(VsPlatz)\Gadget
    ResizeGadget(#G_VCanvas, GadgetX(i), GadgetY(i), GadgetWidth(i), GadgetHeight(i))
    VsZeichnen()
  EndIf
  For i = 0 To unten
    KnopfPlatz(u(i), x0 + uk(i)\X, fh - untenH - 4 + uk(i)\Y, uk(i)\Breite, knopfH)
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
    If MacPille\Sichtbar : TitelPilleZeichnen(#True) : EndIf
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
  MacGemeinsam(#True)
  AnordnenInnen()
  MacGemeinsam(#False)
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

; --- Fensterhöhe einrasten (Mike, 23.12.2026) ------------------------------------------------------------------------
; Nach dem Ziehen am oberen oder unteren Rand springt die Höhe auf die nächste ganze Zeile der Seitenleiste.
Global RastRuheH.i, RastKante.i, RastZieht.i                  ; Höhe vor dem Ziehen; gezogene Kante (1 unten, 2 oben, 0 seitlich)
Procedure FensterEinrasten(kante.i)
  Protected runde, soll, d
  If kante = 0 Or Not Einst\ZeigeSeitenleiste Or WzHaupt\Modus Or BrImHaupt() Or GadgetWidth(#G_Leiste) < 40 : ProcedureReturn : EndIf
  For runde = 1 To 2                                          ; zweite Runde: die Knopfgröße kann der Höhe folgen
    soll = GadgetHeight(#G_Leiste) : d = LeistePassHoehe(@Leiste, soll, soll + MacHoehePlatz(#Fenster, kante)) - soll
    If d = 0 Or Abs(d) > 60 Or WindowHeight(#Fenster) + d < 460 : Break : EndIf
    MacHoeheAendern(#Fenster, kante, d) : Anordnen()
  Next
EndProcedure

Procedure RastTakt()                                          ; Zeitgeber 15: wartet auf das Loslassen
  If MacZieht(#Fenster) : ProcedureReturn : EndIf
  RemoveWindowTimer(#Fenster, 15)
  If WindowHeight(#Fenster) <> RastRuheH And (MacHoehePlatz(#Fenster, 1) > 0 Or MacHoehePlatz(#Fenster, 2) > 0)      ; bildschirmhoch gezogen: so lassen
    FensterEinrasten(RastKante)
  EndIf
  RastZieht = #False : RastRuheH = WindowHeight(#Fenster)
EndProcedure

Procedure GroesseGeaendert()
  If MacZieht(#Fenster) And MacMausGedrueckt()
    If Not RastZieht : RastZieht = #True : AddWindowTimer(#Fenster, 15, 40) : EndIf
    RastKante = MacZiehKante(#Fenster)
  ElseIf Not RastZieht : RastRuheH = WindowHeight(#Fenster) : EndIf
  Anordnen()
  SichHinweisZeigen()                                       ; schmales Fenster: kürzerer Text
EndProcedure

; --- Thema / Einstellungen -------------------------------------------------------------------------------------------
Procedure ThemaAnwenden()
  Protected g
  ThemaDeutlich = Bool(Einst\FensterDeutlich) : ThemaSetzen(Einst\Thema)
  ThemaSchriften(Einst\SchriftName, Einst\SchriftGroesse)
  GrenzSchrift = 0
  SetWindowColor(#Fenster, Farbe\Fenster)
  MacFensterFaerben(#Fenster, Farbe\Fenster)
  MacGadgetFaerben(#G_ListeL, Farbe\Liste) : MacGadgetFaerben(#G_ListeR, Farbe\Liste) : MacGadgetFaerben(#G_ListeM, Farbe\Liste)
  MacGadgetFaerben(#G_Griff2, Farbe\Fenster) : MacGadgetFaerben(#G_FilterRahmen, Farbe\Fenster)
  SetGadgetColor(#G_Filter, #PB_Gadget_BackColor, Farbe\Liste) : SetGadgetColor(#G_Filter, #PB_Gadget_FrontColor, Farbe\Text) : FilterRahmenMalen()
  MacGadgetFaerben(#G_Leiste, Farbe\Leiste) : MacGadgetFaerben(#G_LeisteGriff, Farbe\Fenster) : MacGadgetFaerben(#G_Griff, Farbe\Fenster)
  MacGadgetFaerben(#G_TitelFortschritt, Farbe\KopfAktiv) : MacGadgetFaerben(#G_Last, IIfI(Bool(#PB_Compiler_OS = #PB_OS_MacOS), Farbe\Flaeche, Farbe\Fenster))
  SetGadgetColor(#G_Frei, #PB_Gadget_FrontColor, Farbe\TextGedimmt)
  SetGadgetColor(#G_Frei, #PB_Gadget_BackColor, Farbe\Leiste)
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    LinThema(ThemaDunkel, ThemaSystemDunkel(), Farbe\Fenster, Farbe\Liste, Farbe\Text, Farbe\Linie, Farbe\Cursor, Farbe\CursorText)
  CompilerEndIf
  EinstUebernehmenListe()
  AuftraegeFensterThema()
  For g = #G_Stop To #G_WzKnopf : MacGadgetFaerben(g, Farbe\Fenster) : Next
  KnoepfeMalen()
  VsThema()
  WzThema()
  BrThema()
  InThema()
  TeThema()
  OpThema()
  TitelPilleZeichnen(#True)
  LastTakt()
EndProcedure

Procedure EinstLiveAnwenden(*neu.Einstellungen)
  Protected altAuto = Einst\AutoAnordnung
  EinstDialogUebernehmen(*neu, @Einst)
  If altAuto <> Einst\AutoAnordnung : ManuellAnordnung = -1 : EndIf
  ThemaAnwenden()
  LeisteBreiteAnpassen()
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
    If Not Einst\FilterFeld : FilterAlleZuruecksetzen() : If FilterFokus : FokusListe() : EndIf : EndIf      ; ohne Feld sähe man nicht, dass gefiltert ist
    LeisteBreiteAnpassen()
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
    LeisteBreiteAnpassen()
    Anordnen()
    LeisteZeichnen(@Leiste)
    Titel()
    SetGadgetText(#G_Frei, IIfS(Bool(Not Einst\ZeigeFusszeilen And Einst\FreiAnzeige = "sidebar"), FreiText, ""))
    MacJetztAnzeigen(#Fenster)
  EndIf
  DialogOffen = #False
  InNachDialog()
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
  If CreateThread(@AuswerfenThread(), *e) = 0 : FreeStructure(*e) : MeldungZeigen("„" + name + "“ ließ sich nicht auswerfen: zu wenig Speicher.", 5000) : EndIf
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

; --- Orte ein- und ausblenden, umsortieren ---
Global NewList OrteMenue.s()                              ; Pfade zu den Häkchen im Menü

Procedure OrteMenuePunkte()
  Protected NewList alle.Ort(), i
  CopyList(OrteStand(), alle()) : LoOrdnen(alle(), Einst\OrteReihenfolge())
  ClearList(OrteMenue())
  ForEach alle()
    If alle()\Gruppe = #Gruppe_Orte And i < 900
      AddElement(OrteMenue()) : OrteMenue() = alle()\Pfad
      MenuItem(#MP_OrtHaken + i, ReplaceString(alle()\Name, "&", "&&"))
      SetMenuItemState(#M_LeisteKontext, #MP_OrtHaken + i, Bool(Not LoEnthaelt(Einst\OrteAus(), alle()\Pfad)))
      i + 1
    EndIf
  Next
  MenuBar()
  MenuItem(#MP_OrteAlle, "Alle Orte anzeigen") : DisableMenuItem(#M_LeisteKontext, #MP_OrteAlle, Bool(ListSize(Einst\OrteAus()) = 0))
  MenuItem(#MP_OrteFolgeWeg, "Reihenfolge zurücksetzen") : DisableMenuItem(#M_LeisteKontext, #MP_OrteFolgeWeg, Bool(ListSize(Einst\OrteReihenfolge()) = 0))
EndProcedure

Procedure OrtZeigen(pfad.s, an.i)
  LoZeigen(Einst\OrteAus(), pfad, an)
  Speichern() : OrteAnzeigen()
EndProcedure

Procedure LeisteKlappen(gruppe.i)
  Einst\LeisteZu ! (1 << gruppe)
  Speichern() : OrteAnzeigen()
  Leiste\Oben = ClampI(Leiste\Oben, 0, MaxI(0, Leiste\Inhaltshoehe - Int(GadgetHeight(#G_Leiste) * Leiste\S))) : LeisteZeichnen(@Leiste)
EndProcedure

; Gezogener Eintrag Leiste\KlickPfad soll vor vorPfad stehen ("" = ans Ende seiner Gruppe)
Procedure LeisteUmsortieren(vorPfad.s)
  Protected l.Lesezeichen, da
  If Leiste\ZiehGruppe = #Gruppe_Orte
    Protected NewList alle.Ort()
    CopyList(OrteStand(), alle()) : LoOrdnen(alle(), Einst\OrteReihenfolge())
    If Not LoVerschieben(alle(), Einst\OrteReihenfolge(), Leiste\KlickPfad, vorPfad) : ProcedureReturn : EndIf
  Else
    If Leiste\KlickPfad = vorPfad : ProcedureReturn : EndIf
    ForEach Einst\Lesezeichen()
      If Einst\Lesezeichen()\Pfad = Leiste\KlickPfad : CopyStructure(@Einst\Lesezeichen(), @l, Lesezeichen) : DeleteElement(Einst\Lesezeichen()) : da = #True : Break : EndIf
    Next
    If Not da : ProcedureReturn : EndIf
    da = #False
    ForEach Einst\Lesezeichen()
      If vorPfad <> "" And Einst\Lesezeichen()\Pfad = vorPfad : InsertElement(Einst\Lesezeichen()) : da = #True : Break : EndIf
    Next
    If Not da : LastElement(Einst\Lesezeichen()) : AddElement(Einst\Lesezeichen()) : EndIf
    CopyStructure(@l, @Einst\Lesezeichen(), Lesezeichen)
  EndIf
  Speichern() : OrteAnzeigen()
EndProcedure

Procedure.i LeisteAuswerfbar(pfad.s)
  ForEach Leiste\Orte() : If Leiste\Orte()\Gruppe = #Gruppe_Laufwerke And Leiste\Orte()\Pfad = pfad : ProcedureReturn Leiste\Orte()\Auswerfbar : EndIf : Next
EndProcedure

Procedure LeisteKontextMenue()
  If IsMenu(#M_LeisteKontext) : FreeMenu(#M_LeisteKontext) : EndIf
  CreatePopupMenu(#M_LeisteKontext)
  If Leiste\KontextKopf And Leiste\KontextGruppe = #Gruppe_Orte
    OrteMenuePunkte()
    DisplayPopupMenu(#M_LeisteKontext, WindowID(#Fenster))
    ProcedureReturn
  EndIf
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
    If Leiste\KontextGruppe = #Gruppe_Laufwerke And LeisteAuswerfbar(Leiste\KontextPfad)
      MenuBar()
      MenuItem(#MP_LeisteAuswerfen, "„" + Leiste\KontextName + "“ auswerfen")
    ElseIf Leiste\KontextGruppe = #Gruppe_Favoriten
      MenuBar()
      MenuItem(#MP_LeisteFavUmbenennen, "Favorit umbenennen …")
      MenuItem(#MP_LeisteFavWeg, "Aus Favoriten entfernen")
    Else
      MenuBar()
      MenuItem(#MP_LeisteFavHinzu, "Als Favorit merken")
      If Leiste\KontextGruppe = #Gruppe_Orte : MenuItem(#MP_OrtWeg, "„" + ReplaceString(Leiste\KontextName, "&", "&&") + "“ ausblenden") : EndIf
    EndIf
    MenuBar()
  EndIf
  OpenSubMenu("Orte ein- und ausblenden") : OrteMenuePunkte() : CloseSubMenu()
  MenuItem(#MP_LeisteAutoBreite, "Breite automatisch anpassen") : SetMenuItemState(#M_LeisteKontext, #MP_LeisteAutoBreite, Bool(Einst\LeisteAuto))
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
  MenuItem(#MP_FavoritHinzu, "Aktuellen Ordner als Favorit: " + SeiteOrdnerName(Aktiv))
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

XIncludeFile "src/ui/hintergrund.pbi"
XIncludeFile "src/ui/suche.pbi"
XIncludeFile "src/ui/umwandeln.pbi"
XIncludeFile "src/ui/vergleich.pbi"
XIncludeFile "src/ui/sichern.pbi"
XIncludeFile "src/ui/kontext.pbi"
XIncludeFile "src/ui/terminal.pbi"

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
      Protected arc.String, innen.String
      If ArcTeilen(p, @arc, @innen) : p = arc\s : EndIf        ; im Archiv: das Archiv selbst zeigen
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
    Case #MP_Aktualisieren
      For i = 0 To 2 : If SeiteSichtbar(i) : GroeVergessen(Seite(i)\Pfad) : EndIf : Next
      AlleAktualisieren() : OrteNeu()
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
    Case #MP_Papierkorb : TasteLoeschen()
    Case #MP_Bearbeiten : TasteBearbeiten()
    Case #MP_NeuerOrdner : AktionNeuerOrdner()
    Case #MP_Tasten : TastenZeigen()
    Case #MP_Rueckgaengig : KontextRueckgaengig()
    Case #MP_Info : AktionInfo()
    Case #MP_Kopieren : AktionAuftrag(#Art_Kopieren)
    Case #MP_Verschieben : AktionAuftrag(#Art_Verschieben)
    Case #MP_Packen : AktionPacken()
    Case #MP_Auspacken : AktionAuspacken()
    Case #MP_Auftraege : AuftraegeFensterOeffnen()
    Case #MP_Terminal : If Not TeOeffnen("", TeHier()) : SysTerminal(ArcEchterOrdner(*l\Pfad)) : EndIf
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
    Case #MP_FilterReturn : FilterReturn()
    Case #MP_FilterEsc : FilterEsc()
    Case #MP_FilterRunter : FilterInDieListe()
    Case #MP_FilterRechts : FilterVorschlagNehmen()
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
    Case #MP_OrtWeg : If Leiste\KontextPfad <> "" : OrtZeigen(Leiste\KontextPfad, #False) : MeldungZeigen("Ausgeblendet. Zurückholen: Rechtsklick auf „Orte“", 5000) : EndIf
    Case #MP_OrteAlle : ClearList(Einst\OrteAus()) : Speichern() : OrteAnzeigen()
    Case #MP_OrteFolgeWeg : ClearList(Einst\OrteReihenfolge()) : Speichern() : OrteAnzeigen()
    Case #MP_LeisteAutoBreite : Einst\LeisteAuto = Bool(Not Einst\LeisteAuto) : LeisteBreiteAnpassen() : Speichern()
    Case #MP_LeisteAktualisieren : OrteNeu() : MeldungZeigen("Laufwerke aktualisiert", 2500)
    Case #MP_GitInfo To #MP_GitTerminal : GitMenueEreignis(m)
    Case #MP_ServerVerbinden : ServerVerbindenDialog()
    Case #MP_Suchen : SucheDialogZeigen()
    Case #MP_Werkzeuge To #MP_WzWeg : WzMenue(m)
    Case #MP_Umwandeln : AktionUmwandeln()
    Case #MP_Vergleichen : AktionVergleichen()
    Case #MP_SiNeu To #MP_SiWeg : SiMenue(m)
    Case #MP_InOeffnen To #MP_InEinstellen : InMenue(m)
    Case #MP_Optimierer To #MP_OpTage3 : OpMenue(m)
    Case #MP_TeOeffnen To #MP_TeNeu : TeMenue(m)
    Case #MP_Briefe To #MP_BrPapierkorb, #MP_BrSchrift To #MP_BrTab + 40 : BrMenue(m)
    Case #PB_Menu_Preferences, #MP_Einstellungen : EinstFensterOeffnen()
    Case #PB_Menu_About
      MessageRequester(#APPNAME$, #APPNAME$ + " " + #VERSION$ + #LF$ + "Zweispalten-Dateimanager in PureBasic" + #LF$ + "Schwester von SimpliNC")
    Case #PB_Menu_Quit : If TeDarfEnden() : Beenden = #True : EndIf
    Default
      If KontextEreignis(m) : ProcedureReturn : EndIf
      If m >= #MP_OrtHaken And m < #MP_OrtHaken + 900
        If SelectElement(OrteMenue(), m - #MP_OrtHaken) : OrtZeigen(OrteMenue(), LoEnthaelt(Einst\OrteAus(), OrteMenue())) : EndIf
      ElseIf m >= #MP_FavoritWeg And m < #MP_FavoritWeg + 999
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
Global DragQuelle.i = -1, DragText.s, DragEnde.q, DragFilesLaeuft.i

Declare AblegeRuecksetzen()
Procedure DragBeendet(op.i)
  DragEnde = ElapsedMilliseconds()
  AblegeRuecksetzen()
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
      ListeTextKurzMessen(zeilen(), maxB, @k)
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
    MacDragNurIntern = #False
    ForEach pfade() : If ArcIst(PfadEltern(pfade())) : MacDragNurIntern = #True : Break : EndIf : Next
  CompilerEndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected kb.i, kh.i, bild = DragVorschauBild(pfade(), *l\S, @kb, @kh)
    Protected ok = MacDragDateienStarten(*l\Gadget, pfade(), bild, kb, kh)
    If Not ok
      If bild And IsImage(bild) : FreeImage(bild) : EndIf
      DragQuelle = -1
    EndIf
    If EreignisProtokoll : PrintN("MacDragDateienStarten ok=" + Str(ok) + " für " + text) : EndIf
  CompilerElse
    DragFilesLaeuft = #True                                  ; DragFiles kehrt erst nach dem Ablegen zurück
    Protected ergebnis = DragFiles(text, #PB_Drag_Copy)
    DragFilesLaeuft = #False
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

; Umsortieren in der Seitenleiste: nach DragStart meldet macOS keine Mausbewegung mehr, darum per Zeitgeber verfolgen
Procedure.i LeisteZiehY()
  ProcedureReturn Int((MacMausFensterY(#Fenster) - GadgetY(#G_Leiste)) * Leiste\S)
EndProcedure

Procedure LeisteDragStartGebunden()
  Protected y = Leiste\DruckY
  If DialogOffen Or Leiste\ZiehPfad <> "" : ProcedureReturn : EndIf
  If y < 0 : y = LeisteMausY(@Leiste, #Fenster) : EndIf        ; gezogen wird, was unter dem Druckpunkt lag
  Leiste\DruckY = -1
  If LeisteZiehStart(@Leiste, y) : AddWindowTimer(#Fenster, 11, 15) : EndIf
EndProcedure

Procedure LeisteZiehTakt()
  Protected vor.String, mx = WindowMouseX(#Fenster)
  LeisteZiehen(@Leiste, LeisteZiehY(), Bool(mx >= 0 And mx < GadgetWidth(#G_Leiste) + 30))
  If Not MacMausGedrueckt()
    RemoveWindowTimer(#Fenster, 11)
    If LeisteZiehEnde(@Leiste, @vor) : LeisteUmsortieren(vor\s) : EndIf
  EndIf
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

; --- Ziehen: Wohin würde abgelegt? ---
; EINE Stelle entscheidet, für die Anzeige beim Ziehen und für das Ablegen selbst: Was der Rahmen zeigt, passiert auch.
Structure AblegeZiel
  Ok.i
  Seite.i
  Zeile.i                 ; -1 = Ordner des Fensters
  Ordner.s
  Art.i
EndStructure

; y in Punkten ab Oberkante des Gadgets. q() leer = Dateien von außen (Namen beim Ziehen noch unbekannt)
Procedure AblegeBestimmen(ziel.i, y.i, intern.i, List q.s(), *z.AblegeZiel)
  Protected *zl.Liste = @Seite(ziel), zeile, ordner.s, alleDort = #True
  *z\Ok = #False : *z\Seite = ziel : *z\Zeile = -1 : *z\Ordner = ""
  ; Zeile unter dem Mauszeiger (Ordner oder „..“) – Regeln wie Original P-85/P-86
  zeile = ListeZeileBei(*zl, Int(y * *zl\S))
  If zeile >= 0 And zeile < *zl\Anzahl
    If *zl\Zeile(zeile)\Typ = #Typ_Hoch And *zl\Suche = "" And Not ListeIstWurzel(*zl) And Not *zl\Laedt
      ordner = PfadEltern(*zl\Pfad)
    ElseIf *zl\Zeile(zeile)\Typ = #Typ_Ordner
      ordner = ListeEintragPfad(*zl, @*zl\Zeile(zeile))
    EndIf
  EndIf
  If ordner <> ""
    ForEach q()
      If PfadNormal(ordner) = q() Or StartsWith(PfadNormal(ordner), q() + "/") : ordner = "" : Break : EndIf
      If PfadNormal(PfadEltern(q())) <> PfadNormal(ordner) : alleDort = #False : EndIf
    Next
    If ordner <> "" And alleDort : ordner = "" : EndIf
  EndIf
  If intern And ziel = DragQuelle
    If ordner = "" : ProcedureReturn : EndIf                ; im selben Fenster nur auf einen Ordner bzw. „..“
  ElseIf Not (intern And Einst\AufOrdnerAblegen)
    ordner = ""                                             ; zwischen Fenstern: in den Ordner des Fensters
  EndIf
  If ordner = "" : ordner = *zl\Pfad : Else : *z\Zeile = zeile : EndIf
  *z\Ordner = ordner
  *z\Art = #Art_Kopieren
  If intern And Not OptionGedrueckt() : *z\Art = #Art_Verschieben : EndIf
  If *z\Art = #Art_Verschieben And FirstElement(q()) And ArcIst(PfadEltern(q())) : *z\Art = #Art_Kopieren : EndIf    ; aus Archiven immer kopieren
  *z\Ok = #True
EndProcedure

Global AblSeite.i = -1, AblSeit.q, AblX.i, AblY.i, AblRuhe.i   ; AblRuhe: nach dem Aufspringen erst wieder nach einer Mausbewegung

Procedure AblegeZeigen(s.i, ziel.i, text.s)
  Protected i, z, t.s
  For i = 0 To 2
    z = 0 : t = "" : If i = s : z = ziel : t = text : EndIf
    If Seite(i)\AblZiel <> z Or Seite(i)\AblText <> t
      Seite(i)\AblZiel = z : Seite(i)\AblText = t
      ListeZeichnen(@Seite(i))
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        MacJetztAnzeigen(#Fenster)
      CompilerEndIf
    EndIf
  Next
EndProcedure

Declare OrdnerGelesen(*a.LeseAuftrag)

; Rückruf von PureBasic, solange über einem unserer Fenster gezogen wird. #False = hier nicht ablegbar (Verbotszeichen).
; Die Ereignisschleife ruht dabei, darum zeichnet und liest der Rückruf selbst.
Procedure.i AblegeRueckruf(handle.i, status.i, format.i, aktion.i, x.i, y.i)
  Protected s = -1, i, intern, z.AblegeZiel, neu, *a, NewList q.s()
  For i = 0 To 2
    If IsGadget(Seite(i)\Gadget) And GadgetID(Seite(i)\Gadget) = handle : s = i : EndIf
  Next
  If status = #PB_Drag_Leave Or s < 0
    AblegeRuecksetzen()
    ProcedureReturn #True
  EndIf
  LeserDirekt = #True
  *a = LeserAbholen(s)
  If *a
    OrdnerGelesen(*a)
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
      MacJetztAnzeigen(#Fenster)
    CompilerEndIf
  EndIf
  intern = Bool(DragQuelle >= 0)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    intern = Bool(intern And MacDragAktiv)
  CompilerElse
    intern = Bool(intern And DragFilesLaeuft)
  CompilerEndIf
  If intern
    For i = 1 To CountString(DragText, Chr(10)) + 1 : AddElement(q()) : q() = StringField(DragText, i, Chr(10)) : Next
  EndIf
  AblegeBestimmen(s, y, intern, q(), @z)
  If status = #PB_Drag_Finish : AblegeRuecksetzen() : ProcedureReturn Bool(z\Ok And Not ArcIst(z\Ordner)) : EndIf
  If Not z\Ok
    AblegeZeigen(-1, 0, "") : AblSeite = -1
  ElseIf ArcIst(z\Ordner)
    AblegeZeigen(s, 1, "In ein Archiv lässt sich nichts hineinlegen") : AblSeite = -1
    z\Ok = #False
  Else
    neu = z\Zeile + 2                                       ; -1 → 1 = ganzes Fenster
    If AblRuhe And Abs(x - AblX) + Abs(y - AblY) > 4 : AblRuhe = #False : AblSeite = -1 : EndIf
    If neu <> Seite(s)\AblZiel Or AblSeite <> s : AblSeite = s : AblSeit = ElapsedMilliseconds() : EndIf
    AblegeZeigen(s, neu, IIfS(Bool(z\Art = #Art_Verschieben), "Verschieben nach „", "Kopieren nach „") + IIfS(Bool(PfadName(z\Ordner) = ""), z\Ordner, PfadName(z\Ordner)) + "“")
    ; Eine Sekunde auf einem Ordner verweilen öffnet ihn (Einstellung „auf Ordner ablegen“)
    If z\Zeile >= 0 And Einst\AufOrdnerAblegen And Not AblRuhe And ElapsedMilliseconds() - AblSeit >= 1000
      AblRuhe = #True : AblX = x : AblY = y
      AblegeZeigen(-1, 0, "")
      Gehe(s, z\Ordner)
    EndIf
  EndIf
  ProcedureReturn z\Ok
EndProcedure

Procedure AblegeRuecksetzen()
  Protected i, *a
  AblegeZeigen(-1, 0, "")
  AblSeite = -1 : AblRuhe = #False
  LockMutex(LeserMutex) : LeserDirekt = #False : UnlockMutex(LeserMutex)
  For i = 0 To 2 : *a = LeserAbholen(i) : If *a : OrdnerGelesen(*a) : EndIf : Next
EndProcedure

Procedure.i FavoritDa(pfad.s)
  ForEach Einst\Lesezeichen() : If PfadNormal(Einst\Lesezeichen()\Pfad) = PfadNormal(pfad) : ProcedureReturn #True : EndIf : Next
  ProcedureReturn #False
EndProcedure

Procedure AblegenVerarbeiten()
  Protected g = EventGadget(), text.s = EventDropFiles(), normText.s, ziel, intern, i, n, p.s, st.SysStat
  Protected NewList q.s()
  n = CountString(text, Chr(10)) + 1
  For i = 1 To n
    p = PfadNormal(StringField(text, i, Chr(10)))             ; kein Trim: Namen dürfen mit Leerzeichen beginnen und enden
    If p <> "" And (FileSize(p) <> -1 Or SysInfo(p, @st) Or ArcIst(p))
      AddElement(q()) : q() = p
      If normText <> "" : normText + Chr(10) : EndIf
      normText + p
    EndIf
  Next
  Protected dragLaeuft.i = #False
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    dragLaeuft = MacDragAktiv
  CompilerElse
    dragLaeuft = DragFilesLaeuft
  CompilerEndIf
  intern = Bool(DragQuelle >= 0 And normText = DragText And (dragLaeuft Or ElapsedMilliseconds() - DragEnde < 3000))
  If EreignisProtokoll : PrintN("Ablegen auf Gadget " + Str(g) + " intern " + Str(intern) + " Aktion " + Str(EventDropAction()) + " Dateien " + normText) : EndIf
  Select g
    Case #G_Leiste
      ForEach q()
        If FileSize(q()) = -2 And Not FavoritDa(q())
          LastElement(Einst\Lesezeichen()) : AddElement(Einst\Lesezeichen()) : Einst\Lesezeichen()\Pfad = q() : Einst\Lesezeichen()\Name = PfadName(q())
        EndIf
      Next
      Speichern() : OrteNeu()
    Case #G_ListeL, #G_ListeR, #G_ListeM
      ziel = SeiteVonGadget(g)
      If ListSize(q()) = 0 : DragQuelle = -1 : ProcedureReturn : EndIf
      Protected z.AblegeZiel, ey = EventDropY()
      If ey < 0 : ey = WindowMouseY(#Fenster) - GadgetY(Seite(ziel)\Gadget, #PB_Gadget_WindowCoordinate) : EndIf
      AblegeBestimmen(ziel, ey, intern, q(), @z)
      If Not z\Ok : DragQuelle = -1 : ProcedureReturn : EndIf
      If Not AuftragPlanen(z\Art, z\Ordner, q()) : DragQuelle = -1 : ProcedureReturn : EndIf
      If intern : ClearMap(Seite(DragQuelle)\Korb()) : ListeZeichnen(@Seite(DragQuelle)) : EndIf
      AuftraegeStarten(#True)
  EndSelect
  DragQuelle = -1
EndProcedure

Procedure AblegenGebunden()
  If Not DialogOffen : AblegenVerarbeiten() : EndIf
EndProcedure

; --- Ereignisse der Listen -------------------------------------------------------------------------------------------
Procedure.i WiderrufInListe(view.i)                          ; Mac: „Widerrufen“, während eine Dateiliste die Tasten hat
  Protected i
  For i = 0 To 2
    If GadgetID(Seite(i)\Gadget) = view : PostEvent(#PB_Event_Menu, #Fenster, #MP_Rueckgaengig) : ProcedureReturn #True : EndIf
  Next
  ProcedureReturn #False
EndProcedure

Procedure ListenEreignis(s.i, typ.i)
  Protected a, c
  If typ = #PB_EventType_KeyDown And Not VsOffen() And GetGadgetAttribute(Seite(s)\Gadget, #PB_Canvas_Key) = #PB_Shortcut_Space
    If TippLaeuft(@LTipp, ElapsedMilliseconds()) : ProcedureReturn : EndIf      ; „neue datei“ tippen: Das Leerzeichen gehört zum Namen
  EndIf
  a = VsListenTaste(Seite(s)\Gadget, typ)
  If typ = #PB_EventType_Input And VsOffen()                 ; + − 0 vergrößern die Ansicht; verdeckt sie die Listen, springt darunter nichts
    c = GetGadgetAttribute(Seite(s)\Gadget, #PB_Canvas_Input)
    If VsAlle() Or c = '+' Or c = '-' Or c = '=' Or c = '0' : ProcedureReturn : EndIf
  EndIf
  If a = 2 : VsOeffnen() : EndIf
  If a : ProcedureReturn : EndIf
  a = ListeEreignis(@Seite(s), #Fenster, typ)
  If EreignisProtokoll And typ <> #PB_EventType_MouseMove
    PrintN("Ereignis Seite " + Str(s) + " Typ " + Str(typ) + " → Aktion " + Str(a) + " Cursor " + Str(Seite(s)\Cursor) + " Maus " + Str(GetGadgetAttribute(Seite(s)\Gadget, #PB_Canvas_MouseX)) + "," + Str(GetGadgetAttribute(Seite(s)\Gadget, #PB_Canvas_MouseY)) + " Einheit " + Str(Seite(s)\MausEinheit))
  EndIf
  Select a
    Case #LA_Aktivieren : SeiteAktivieren(s)
    Case #LA_Oeffnen : Oeffnen(s)
    Case #LA_Doppelklick : DoppelklickOeffnen(s)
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
      If Seite(s)\Suche <> "" And PfadNormal(Seite(s)\PfadKlickZiel) = PfadNormal(Seite(s)\Pfad) : SucheBeenden(s)
      ElseIf Seite(s)\PfadKlickZiel <> "" : Gehe(s, Seite(s)\PfadKlickZiel) : EndIf
    Case #LA_GitMenue : SeiteAktivieren(s) : GitMenue(s)
    Case #LA_PfadEingabe : PfadEingabeOeffnen(s)
    Case #LA_PfadKontext : SeiteAktivieren(s) : PfadKontextMenue(s)
    Case #LA_Rueckgaengig : If Not TastenSperre(#MP_Rueckgaengig, ElapsedMilliseconds()) : KontextRueckgaengig() : EndIf
    Case #LA_Loeschen : If Not TastenSperre(#MP_Papierkorb, ElapsedMilliseconds()) : TasteLoeschen() : EndIf
    Case #LA_TippNichts : MeldungZeigen("Nichts fängt mit „" + LTipp\Text + "“ an.", 2000) : AktionTitel()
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
  If MacMausGedrueckt()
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
          Einst\LeisteAuto = #False                          ; wer selbst zieht, will diese Breite behalten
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
  If MacMausGedrueckt()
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
    If *a\Fehler <> "" And *a\Fehler <> Seite(s)\Fehler : ProtokollFehler("Ordner lesen", *a\Pfad + " – " + *a\Fehler) : EndIf    ; nur beim ersten Mal
    Seite(s)\SuchePruefNr = 0
    ListeUebernehmen(@Seite(s), *a, Ausstehend(s))
    If CursorZeigen(s) : ListeCursorZeigen(@Seite(s)) : CursorZeigen(s) = #False : EndIf
    SigBasis(s) = *a\Signatur                      ; Signatur aus demselben Lauf = Basis (Original K-83)
    Ausstehend(s) = ""
    GroessenHolen(s)
    ListeZeichnen(@Seite(s))
    SymboleVorladen(s)
    StapelhoehenNachziehen()
    If Seite(s)\Suche = "" : GitAbfragen(s) : EndIf
  EndIf
  LeserFreigeben(*a)
EndProcedure

Procedure FreiGelesen(*f.FreiAuftrag)
  If *f\Ok And PfadNormal(*f\Pfad) = PfadNormal(ArcEchterOrdner(Seite(Aktiv)\Pfad))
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
  If OpOffen() And view = GadgetID(#G_OpSeite)
    If Not DialogOffen : OpRollen(IIfD(genau, -delta, -Sign(delta) * MaxD(1.0, Abs(delta)) * 48)) : EndIf
    ProcedureReturn #True
  EndIf
  If TeOffen() And view = GadgetID(#G_TeFlaeche)
    If Not DialogOffen : TmRad(delta, genau, WindowMouseX(TeFenster()) - GadgetX(#G_TeFlaeche, #PB_Gadget_WindowCoordinate), WindowMouseY(TeFenster()) - GadgetY(#G_TeFlaeche, #PB_Gadget_WindowCoordinate)) : EndIf
    ProcedureReturn #True
  EndIf
  If VsOffen()
    If FiAktiv() And (view = GadgetID(#G_VFilm) Or view = GadgetID(#G_VLeiste))
      FiRad(IIfD(genau, delta / 12, Sign(delta))) : ProcedureReturn #True
    EndIf
    If view = GadgetID(#G_VCanvas)
      If genau : px = delta * VsS : Else : px = Sign(delta) * MaxD(1.0, Abs(delta)) * 3 * MaxI(20, VsZeileH) : EndIf
      If DialogOffen : ProcedureReturn #True : EndIf
      If MacRadCmd                                         ; Cmd/Strg + Rad vergrößert
        If delta <> 0 : VsZoomenMaus(IIfD(genau, Pow(1.01, delta), Pow(1.25, Sign(delta)))) : EndIf
      Else
        VsRollen(-Int(Round(IIfD(genau, MacRadX * VsS, 0), #PB_Round_Nearest)), -Int(Round(px, #PB_Round_Nearest)))
      EndIf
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
Global FotoTakte.i
Global SchirmKennung.s, SchirmHoch.i
Procedure SchirmPruefen()
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected sicht.AnoRahmen, f.AnoRahmen, hoch, kennung.s
    If GetWindowState(#Fenster) <> #PB_Window_Normal : ProcedureReturn : EndIf
    kennung = MacSchirm(#Fenster, @sicht, @hoch)
    If kennung = "" Or kennung = SchirmKennung : ProcedureReturn : EndIf
    f\X = WindowX(#Fenster) : f\Y = MacFensterY(#Fenster) : f\B = WindowWidth(#Fenster) : f\H = WindowHeight(#Fenster)
    If SchirmKennung = "" : SchirmHoch = Bool(hoch And Einst\FensterQuerB > 0) : EndIf      ; Start auf dem Hochkant-Monitor
    SchirmKennung = kennung
    If AnoSchirmWechsel(SchirmHoch, hoch, @sicht, @f, @Einst\FensterQuerB, @Einst\FensterQuerH)
      MacFensterSetzen(#Fenster, f\X, f\Y, f\B, f\H)
      Anordnen()
    EndIf
    SchirmHoch = hoch
  CompilerEndIf
EndProcedure

Procedure SchirmTakt()
  If MacMausGedrueckt() : ProcedureReturn : EndIf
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
  For runde = 0 To 7                                        ; ab 4: ganze Zeilen (Rastrad), der leere Rest unten darf nicht mitwandern
    LPfadzeile = Bool(runde & 1) : LKoepfe = LPfadzeile : LFusszeile = LPfadzeile : *l\Aktiv = Bool(runde & 2)
    *l\Cursor = 45 : ListeMarkSetzen(*l, 43, #True) : ListeMarkSetzen(*l, 60, #True)
    *l\Oben = 40 : *l\Versatz = 0 : *l\HoverZeile = -1 : ListeZeichnen(*l)
    For i = 1 To 40
      n = (i * 37) % 61 - 32
      If runde >= 4 : n = (i * 37) % 5 - 2 : RadGerollt(v, n, #False) : Else : RadGerollt(v, n / 2.0, #True) : EndIf      ; bunt gemischte Schritte in beide Richtungen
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
  Pruefe(Bool(falsch = 0), "Rollen: verschobenes Bild = voll gezeichnetes Bild (320 Vergleiche, " + Str(falsch) + " abweichend)")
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
    MacFensterSetzen(#Fenster, 60, 60, 1200, 700)
    SchirmPruefen()
    x0 = WindowX(#Fenster) : y0 = MacFensterY(#Fenster) : b0 = WindowWidth(#Fenster) : h0 = WindowHeight(#Fenster)
    MacFensterSetzen(#Fenster, x, y)
    SchirmPruefen()
    MacSchirm(#Fenster, @sicht, @hoch)
    Pruefe(Bool(hoch And WindowX(#Fenster) = sicht\X And WindowWidth(#Fenster) = sicht\B), "Hochkant-Monitor: links angelegt, bis zum rechten Rand (x " + Str(WindowX(#Fenster)) + ", Breite " + Str(WindowWidth(#Fenster)) + " von " + Str(sicht\B) + ", y " + Str(MacFensterY(#Fenster)) + ")")
    Pruefe(Bool(MacPunktAufSchirm(WindowX(#Fenster) + 60, MacFensterY(#Fenster) + 12)), "Hochkant-Monitor: Fensterlage wird beim nächsten Start erkannt")
    Pruefe(Bool(Anordnung = #Anordnung_Unter), "Hochkant-Monitor: Seiten untereinander")
    MacFensterSetzen(#Fenster, x0, y0)
    SchirmPruefen()
    Pruefe(Bool(WindowWidth(#Fenster) = b0 And WindowHeight(#Fenster) = h0), "zurück auf Querformat: alte Größe " + Str(WindowWidth(#Fenster)) + "×" + Str(WindowHeight(#Fenster)))
    ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 1400, 760) : Anordnen()
  CompilerEndIf
EndProcedure

; Drei Fenster untereinander und Ein-Fenster-Modus (22.12.2026). Zwischen den Schritten ist alles gelesen.
; Echter Tastendruck über die Ereignisschleife von macOS (nicht nur der Aufruf der Prozedur)
Declare.i SelbsttestFokus(g.i)
CompilerIf #PB_Compiler_OS = #PB_OS_MacOS                 ; CocoaMessage nimmt nicht so viele Parameter
  ImportC ""
    SelbsttestTasteNeu.i(klasse.i, sel.i, typ.i, x.d, y.d, zusatz.i, zeit.d, fenster.i, umgebung.i, zeichen.i, zeichen2.i, wiederholt.b, code.w) As "_objc_msgSend"
  EndImport
CompilerEndIf
Global SelbsttestTasteUm.q
Procedure SelbsttestTaste(code.i, zeichen.s, zusatz.i = 0)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected klasse = CocoaMessage(0, 0, "NSEvent class"), zeit.d, t = CocoaMessage(0, 0, "NSString stringWithString:$", @zeichen), ereignis, typ, app = CocoaMessage(0, 0, "NSApplication sharedApplication")
    CocoaMessage(@zeit, CocoaMessage(0, 0, "NSProcessInfo processInfo"), "systemUptime")
    For typ = 10 To 11
      ereignis = SelbsttestTasteNeu(klasse, MacSelRegister("keyEventWithType:location:modifierFlags:timestamp:windowNumber:context:characters:charactersIgnoringModifiers:isARepeat:keyCode:"), typ, 0, 0, zusatz, zeit, CocoaMessage(0, WindowID(#Fenster), "windowNumber"), 0, t, t, #NO, code)
      If zusatz & $100000 And TmHatFokus()                   ; Cmd-Kürzel gibt macOS nur dem vorderen Programm: hier denselben Weg selbst gehen
        If typ = 10 : CocoaMessage(0, WindowID(#Fenster), "performKeyEquivalent:", ereignis) : EndIf
        Continue
      EndIf
      CocoaMessage(0, app, "postEvent:", ereignis, "atStart:", #NO)
    Next
  CompilerElse                                             ; xdotool, landet beim Fenster unter dem Mauszeiger bzw. mit Fokus
    Select code
      Case 36 : zeichen = "Return"
      Case 53 : zeichen = "Escape"
      Case 49 : zeichen = "space"
      Case 51 : zeichen = "Delete"
      Case 96 : zeichen = "F5"
      Case 122 : zeichen = "F1"
      Case 6 : If zusatz : zeichen = "ctrl+z" : EndIf
      Case 8 : If zusatz : zeichen = "ctrl+c" : EndIf
    EndSelect
    ; Mit Zusatztaste nicht warten: Bis xdotool fertig ist, ist Strg schon wieder oben, und das Canvas meldet nur den jetzigen Stand
    RunProgram("xdotool", "key " + zeichen, "", IIfI(Bool(zusatz), 0, #PB_Program_Wait)) : SelbsttestTasteUm = ElapsedMilliseconds()
  CompilerEndIf
EndProcedure

CompilerIf #PB_Compiler_OS = #PB_OS_Linux
  ImportC ""
    SelbsttestFensterNr.i(gdkFenster.i) As "gdk_x11_window_get_xid"
    SelbsttestGdkFenster.i(widget.i) As "gtk_widget_get_window"
  EndImport
CompilerEndIf
; Cmd+Z bzw. Strg+Z. Auf dem Mac geht die Taste über „Widerrufen“ im Menü, und das hat nur im vorderen Programm ein Ziel. Der Selbsttest
; bleibt im Hintergrund, darum bekommt das Dateifenster den Befehl direkt (mit echter Taste im Vordergrund geprüft am 24.12.2026).
Procedure SelbsttestWiderrufen()
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected sel = MacSelRegister("undo:"), z.s = "Widerrufen", menue, punkt
    menue = CocoaMessage(0, CocoaMessage(0, CocoaMessage(0, CocoaMessage(0, 0, "NSApplication sharedApplication"), "mainMenu"), "itemWithTitle:$", @"Bearbeiten"), "submenu")
    If menue : punkt = CocoaMessage(0, menue, "itemWithTitle:$", @z) : EndIf
    Pruefe(Bool(punkt And CocoaMessage(0, punkt, "action") = sel), "Cmd+Z: „Widerrufen“ steht im Menü")
    Pruefe(Bool(CocoaMessage(0, CocoaMessage(0, WindowID(#Fenster), "firstResponder"), "tryToPerform:", sel, "with:", 0) & $FF), "Cmd+Z: das Dateifenster nimmt den Befehl an")
  CompilerElse                                             ; ohne Fensterverwaltung verliert das Hauptfenster nach einem Dialog die Tasten
    RunProgram("xdotool", "windowfocus --sync " + Str(SelbsttestFensterNr(SelbsttestGdkFenster(WindowID(#Fenster)))), "", #PB_Program_Wait) : FokusListe()
    SelbsttestTaste(6, "z", $100000)
  CompilerEndIf
EndProcedure

Global KleinWarten.q
; Kleinigkeiten aus 0.5.3
; Seitenleiste: klappen, ausblenden, umsortieren, automatische Breite, Knopfgröße, Info-Zählung (mit erfundenen Orten)
Procedure.i SelbsttestLeisteY(pfad.s)                    ; Mitte der Zeile, -1 = nicht sichtbar
  ForEach Leiste\TrefferPfad()
    If Leiste\TrefferPfad() = pfad : SelectElement(Leiste\TrefferY(), ListIndex(Leiste\TrefferPfad())) : ProcedureReturn Leiste\TrefferY() + Leiste\ZeileH / 2 : EndIf
  Next
  ProcedureReturn -1
EndProcedure

Procedure.s SelbsttestLeisteFolge(gruppe.i)
  Protected t.s
  ForEach Leiste\Orte()
    If Leiste\Orte()\Gruppe = gruppe : t + Leiste\Orte()\Name + "," : EndIf
  Next
  ProcedureReturn t
EndProcedure

Procedure SelbsttestLeisteZug(von.s, nach.s, unten.i = #False)   ; zieht einen Eintrag über die obere (untere) Hälfte eines anderen
  Protected vor.String, h = Leiste\ZeileH / 4
  LeisteZiehStart(@Leiste, SelbsttestLeisteY(von))
  LeisteZiehen(@Leiste, SelbsttestLeisteY(nach) + IIfI(unten, h, -h), #True)
  If LeisteZiehEnde(@Leiste, @vor) : LeisteUmsortieren(vor\s) : EndIf
EndProcedure

; Keine angeschnittene Zeile, Höhe rastet ein, Filterfeld ausblendbar (1.3.1)
Procedure.i SelbsttestLetzteZeile()                       ; Unterkante der letzten gezeigten Zeile der Seitenleiste in Punkten
  Protected u = -1
  ForEach Leiste\TrefferY()
    If Leiste\Grenze < 0 Or Leiste\TrefferY() < Leiste\Grenze : u = Round((Leiste\TrefferY() + Leiste\ZeileH) / Leiste\S, #PB_Round_Up) : EndIf
  Next
  ProcedureReturn u
EndProcedure

Procedure SelbsttestRasten()
  Protected NewList alteOrte.Ort(), i, h, fh = WindowHeight(#Fenster), schief, daneben, oben, unten, *l.Liste = @Seite(0), feld = Einst\FilterFeld, z
  CopyList(OrteStand(), alteOrte())
  For i = 1 To 30 : OrtHinzu(OrteStand(), "Probe " + Str(i), "/probe/" + Str(i), #Gruppe_Orte, #False) : Next
  Leiste\Oben = 0 : OrteAnzeigen()
  For i = 0 To 24                                         ; 25 verschiedene Fensterhöhen
    ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, #PB_Ignore, 620 + i) : Anordnen()
    If SelbsttestLetzteZeile() > GadgetHeight(#G_Leiste) Or Leiste\Grenze < 0 Or LeisteTrefferBei(@Leiste, Leiste\Grenze + 2) <> -1 : schief + 1 : EndIf
    h = WindowHeight(#Fenster) : FensterEinrasten(1)
    If SelbsttestLetzteZeile() <> GadgetHeight(#G_Leiste) Or Abs(WindowHeight(#Fenster) - h) > 34 : daneben + 1 : EndIf
  Next
  Pruefe(Bool(schief = 0), "Seitenleiste: keine angeschnittene Zeile, darunter kein Treffer (25 Höhen, " + Str(schief) + " falsch)")
  Pruefe(Bool(daneben = 0), "Fensterhöhe rastet auf ganze Zeilen ein (25 Höhen, " + Str(daneben) + " daneben)")
  ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, #PB_Ignore, 633) : Anordnen() : FensterEinrasten(1) : h = WindowHeight(#Fenster) : FensterEinrasten(1)
  Pruefe(Bool(WindowHeight(#Fenster) = h), "eingerastet bleibt eingerastet")
  FensterEinrasten(0) : FensterEinrasten(2)
  Pruefe(Bool(WindowHeight(#Fenster) = h), "seitlich gezogen: Höhe bleibt")
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS               ; die nicht gezogene Kante steht still
    Protected a.NSRect, b.NSRect
    ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, #PB_Ignore, h + 9) : Anordnen() : CocoaMessage(@a, WindowID(#Fenster), "frame") : FensterEinrasten(1) : CocoaMessage(@b, WindowID(#Fenster), "frame")
    Pruefe(Bool(Abs(a\origin\y + a\size\height - b\origin\y - b\size\height) < 0.6 And a\size\height <> b\size\height), "unten gezogen: Oberkante bleibt stehen")
    ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, #PB_Ignore, h + 9) : Anordnen() : CocoaMessage(@a, WindowID(#Fenster), "frame") : FensterEinrasten(2) : CocoaMessage(@b, WindowID(#Fenster), "frame")
    Pruefe(Bool(Abs(a\origin\y - b\origin\y) < 0.6 And a\size\height <> b\size\height), "oben gezogen: Unterkante bleibt stehen")
    RastZieht = #True : RastKante = 1 : RastRuheH = 500 : ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, #PB_Ignore, h + 9) : Anordnen() : RastTakt()
    Pruefe(Bool(Not RastZieht And SelbsttestLetzteZeile() = GadgetHeight(#G_Leiste)), "nach dem Loslassen wird eingerastet")
  CompilerEndIf
  ; Dateiliste: unter der letzten ganzen Zeile ist leere Fläche
  i = *l\Oben : z = *l\Versatz : *l\Oben = 0 : *l\Versatz = 0 : ListeZeichnen(*l)
  h = *l\PfadH + *l\KopfH + ListeSichtZeilen(*l) * *l\ZeileH
  If *l\Anzahl > ListeSichtZeilen(*l) And h + 2 < *l\Hoehe - *l\FussH
    Pruefe(Bool(ListeZeileBei(*l, h + 1) >= *l\Anzahl And ListeZeileBei(*l, h - 2) = ListeSichtZeilen(*l) - 1), "Dateiliste: Rest unter der letzten ganzen Zeile gehört zu keiner Datei")
  EndIf
  *l\Oben = i : *l\Versatz = z : ListeZeichnen(*l)
  ; Filterfeld aus: Platz geht an die Seitenleiste, Knopf „Werkzeuge“ rutscht mit
  h = GadgetHeight(#G_Leiste) : oben = GadgetY(#G_WzKnopf) : Einst\FilterFeld = #False : Anordnen()
  Pruefe(Bool(GadgetHeight(#G_Leiste) = h + #LeisteFilterH + 4 And GadgetY(#G_WzKnopf) = oben + #LeisteFilterH + 4), "Filterfeld ausgeblendet: Seitenleiste " + Str(GadgetHeight(#G_Leiste) - h) + " Punkte höher")
  Einst\FilterFeld = #True : Anordnen()
  Pruefe(Bool(GadgetHeight(#G_Leiste) = h And GadgetY(#G_FilterRahmen) >= GadgetY(#G_Leiste) + h And GadgetX(#G_Filter) > GadgetX(#G_FilterRahmen) + 20 And GadgetX(#G_Filter) + GadgetWidth(#G_Filter) < GadgetX(#G_FilterRahmen) + GadgetWidth(#G_FilterRahmen) - 20), "eingeblendet: Feld sitzt im Rahmen")
  Einst\FilterFeld = feld : CopyList(alteOrte(), OrteStand()) : ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, #PB_Ignore, fh) : OrteAnzeigen() : Anordnen()
EndProcedure

; Rechtsklick-Menü nach eigener Reihenfolge. Rückgabe: Titel mit | getrennt, Trennstrich = „-“ (Linux: nur, was da ist, ohne Reihenfolge)
Procedure.i SelbsttestOrte()                                   ; ohne das RAM-Laufwerk, das test_auftraege.pb gleichzeitig einhängen kann
  Protected n
  ForEach Leiste\Orte() : If Left(Leiste\Orte()\Name, 7) <> "SPBTEST" : n + 1 : EndIf : Next
  ProcedureReturn n
EndProcedure

Procedure.s SelbsttestMenue()
  Protected t.s, i
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected *m = MenuID(#M_Kontext), *p, *u
    For i = 0 To CocoaMessage(0, *m, "numberOfItems") - 1
      *p = CocoaMessage(0, *m, "itemAtIndex:", i)
      If CocoaMessage(0, *p, "isSeparatorItem") & $FF : t + "-|" : Continue : EndIf
      *u = CocoaMessage(0, CocoaMessage(0, *p, "title"), "UTF8String") : t + PeekS(*u, -1, #PB_UTF8) + "|"
    Next
  CompilerEndIf
  ProcedureReturn t
EndProcedure
Procedure SelbsttestKontext()
  Protected NewList f.s(), NewList a.s(), t.s, z
  CopyList(Einst\KontextFolge(), f()) : CopyList(Einst\KontextAus(), a())
  ClearList(Einst\KontextFolge()) : ClearList(Einst\KontextAus())
  For z = 0 To Seite(0)\Anzahl - 1 : If Seite(0)\Zeile(z)\Typ <> #Typ_Hoch : Break : EndIf : Next
  KontextMenueBauen(0, z) : t = SelbsttestMenue()
  Pruefe(Bool(GetMenuItemText(#M_Kontext, #K_Oeffnen) = "Öffnen" And GetMenuItemText(#M_Kontext, #K_Anpassen) = "Menü anpassen …" And FindString(t, "-|-|") = 0), "Rechtsklick-Menü ab Werk")
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Pruefe(Bool(StartsWith(t, "Öffnen|Vorschau (Leertaste)|Anzeigen / Eigenschaften|Bearbeiten|Umbenennen …|-|Kopieren") And EndsWith(t, "|Sortieren nach|-|Menü anpassen …|")), "… Reihenfolge wie bisher")
  CompilerEndIf
  AddElement(Einst\KontextFolge()) : Einst\KontextFolge() = "-1" : AddElement(Einst\KontextFolge()) : Einst\KontextFolge() = "loeschen"
  AddElement(Einst\KontextFolge()) : Einst\KontextFolge() = "-2" : AddElement(Einst\KontextFolge()) : Einst\KontextFolge() = "-3"
  AddElement(Einst\KontextFolge()) : Einst\KontextFolge() = "pfad" : AddElement(Einst\KontextFolge()) : Einst\KontextFolge() = "-4"
  Restore MoPunkte
  Protected s.s, titel.s
  Repeat
    Read.s s : Read.s titel : If s = "" : Break : EndIf
    If s <> "loeschen" And s <> "pfad" And Not MoIstStrich(s) : AddElement(Einst\KontextAus()) : Einst\KontextAus() = s : EndIf
  ForEver
  KontextMenueBauen(0, z) : t = SelbsttestMenue()
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Pruefe(Bool(t = "Löschen|-|Pfad kopieren|"), "Rechtsklick-Menü: eigene Reihenfolge, keine doppelten oder losen Striche (" + t + ")")
  CompilerEndIf
  AddElement(Einst\KontextAus()) : Einst\KontextAus() = "loeschen" : AddElement(Einst\KontextAus()) : Einst\KontextAus() = "pfad"
  KontextMenueBauen(0, z)
  Pruefe(Bool(GetMenuItemText(#M_Kontext, #K_Anpassen) = "Menü anpassen …"), "alles ausgeblendet: „Menü anpassen …“ bleibt")
  FreeMenu(#M_Kontext)
  CopyList(f(), Einst\KontextFolge()) : CopyList(a(), Einst\KontextAus())
EndProcedure

Procedure SelbsttestLeiste(d.s)
  Protected b, i, vor.String, *z.InfoZaehlung, t.s, NewList alteOrte.Ort(), NewList alteFav.Lesezeichen(), hoehe
  CopyList(OrteStand(), alteOrte()) : CopyList(Einst\Lesezeichen(), alteFav())
  ClearList(OrteStand()) : ClearList(Einst\Lesezeichen())
  OrtHinzu(OrteStand(), "System", "/", #Gruppe_Laufwerke, #False)
  For i = 1 To 4 : OrtHinzu(OrteStand(), StringField("Eins|Zwei|Drei|Vier", i, "|"), "/probe/" + Str(i), #Gruppe_Orte, #False) : Next
  For i = 1 To 3 : AddElement(Einst\Lesezeichen()) : Einst\Lesezeichen()\Name = "F" + Str(i) : Einst\Lesezeichen()\Pfad = "/fav/" + Str(i) : Next
  Einst\LeisteAuto = #True : OrteAnzeigen()
  b = GadgetWidth(#G_Leiste) : hoehe = Leiste\Inhaltshoehe
  Pruefe(Bool(b >= 120 And b < 190 And Einst\SeitenleisteBreite = b), "kurze Namen: Seitenleiste " + Str(b) + " Punkte breit")
  LastElement(OrteStand()) : OrtHinzu(OrteStand(), "Ein ziemlich langer Ordnername zum Messen", "/probe/lang", #Gruppe_Orte, #False) : OrteAnzeigen()
  Pruefe(Bool(GadgetWidth(#G_Leiste) > b + 80 And GadgetWidth(#G_Leiste) <= 420), "langer Name: Seitenleiste wächst auf " + Str(GadgetWidth(#G_Leiste)))
  OrtZeigen("/probe/lang", #False)
  Pruefe(Bool(SelbsttestLeisteY("/probe/lang") = -1 And GadgetWidth(#G_Leiste) = b), "ausgeblendet: weg und wieder schmal")
  SelbsttestLeisteZug("/probe/4", "/probe/1")
  Pruefe(Bool(SelbsttestLeisteFolge(#Gruppe_Orte) = "Vier,Eins,Zwei,Drei,"), "Ort nach oben gezogen (" + SelbsttestLeisteFolge(#Gruppe_Orte) + ")")
  SelbsttestLeisteZug("/probe/4", "/probe/3", #True)
  Pruefe(Bool(SelbsttestLeisteFolge(#Gruppe_Orte) = "Eins,Zwei,Drei,Vier,"), "und wieder ans Ende (" + SelbsttestLeisteFolge(#Gruppe_Orte) + ")")
  SelbsttestLeisteZug("/fav/1", "/fav/2", #True)
  Pruefe(Bool(SelbsttestLeisteFolge(#Gruppe_Favoriten) = "F2,F1,F3," And ListSize(Einst\Lesezeichen()) = 3), "Favoriten umsortiert (" + SelbsttestLeisteFolge(#Gruppe_Favoriten) + ")")
  Pruefe(Bool(Not LeisteZiehStart(@Leiste, SelbsttestLeisteY("/"))), "Laufwerke lassen sich nicht ziehen")
  LeisteZiehStart(@Leiste, SelbsttestLeisteY("/probe/1")) : LeisteZiehen(@Leiste, SelbsttestLeisteY("/probe/3"), #False)
  Pruefe(Bool(Not LeisteZiehEnde(@Leiste, @vor) And Leiste\ZiehPfad = ""), "Loslassen außerhalb bricht ab")
  SelectElement(Leiste\KopfY(), 1) : i = LeisteKopfBei(@Leiste, Leiste\KopfY() + 3) : LeisteKlappen(i)
  Pruefe(Bool(i = #Gruppe_Orte And SelbsttestLeisteY("/probe/1") = -1 And SelbsttestLeisteY("/fav/1") > 0 And Leiste\Inhaltshoehe = hoehe - 4 * Leiste\ZeileH), "Klick auf „Orte“ klappt nur diese Gruppe ein")
  LeisteKlappen(i)
  Pruefe(Bool(SelbsttestLeisteY("/probe/1") > 0 And Einst\LeisteZu = 0), "zweiter Klick klappt sie wieder aus")
  For i = 1 To 4 : LoZeigen(Einst\OrteAus(), "/probe/" + Str(i), #False) : Next : OrteAnzeigen()
  Pruefe(Bool(ListSize(Leiste\KopfY()) = 3), "alle Orte ausgeblendet: Überschrift „Orte“ bleibt zum Zurückholen")
  ClearList(Einst\OrteAus())
  ; Knopfgröße automatisch
  t = Einst\KnopfGroesse : Einst\KnopfGroesse = "auto"
  ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 1300, 560) : Anordnen() : i = GadgetWidth(#G_Stop)
  ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 1300, 800) : Anordnen()
  Pruefe(Bool(i >= 28 And GadgetWidth(#G_Stop) > i + 6 And GadgetWidth(#G_Stop) + 4 <= MitteB), "Knöpfe wachsen mit der Fensterhöhe (" + Str(i) + " → " + Str(GadgetWidth(#G_Stop)) + ")")
  Einst\KnopfGroesse = t
  ; Info: Ordner wird fertig gezählt, Abbruch räumt auf
  *z = InfoZaehlStart(d) : If *z : WaitThread(*z\Thread, 5000) : t = InfoZaehlText(*z) : EndIf : InfoZaehlEnde(*z)
  Pruefe(Bool(FindString(t, "Inhalt: 1") = 1 And FindString(t, "Bytes)") And ListSize(*InfoZaehler()) = 0), "Info zählt den Ordner fertig (" + t + ")")
  *z = InfoZaehlStart("/usr") : i = ElapsedMilliseconds() : InfoZaehlEnde(*z)
  Pruefe(Bool(*z And ElapsedMilliseconds() - i < 600), "Info schließen bricht die Zählung ab (" + Str(ElapsedMilliseconds() - i) + " ms)")
  CopyList(alteOrte(), OrteStand()) : CopyList(alteFav(), Einst\Lesezeichen()) : ClearList(Einst\OrteReihenfolge())
  OrteAnzeigen()
  SelbsttestRasten() : SelbsttestKontext()
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If GetEnvironmentVariable("SIMPLINC_PB_VORSCHAU_FOTO") <> "" : LeisteKlappen(#Gruppe_Laufwerke) : MacFensterFoto(#Fenster, GetEnvironmentVariable("SIMPLINC_PB_VORSCHAU_FOTO") + "-leiste.png") : LeisteKlappen(#Gruppe_Laufwerke) : EndIf
  CompilerEndIf
EndProcedure

Procedure SelbsttestKlein(schritt.i, d.s)
  Protected i, n, t.s, *l.Liste = @Seite(0), sicht.AnoRahmen, hoch, f
  Static alt.i, laenge.i
  Select schritt
    Case 1
      Einst\FensterAnzahl = 2 : Einst\FilterModus = "folder" : ManuellAnordnung = #Anordnung_Neben : ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 1300, 700) : Anordnen()
      SeiteAktivieren(0) : Gehe(0, d) : Gehe(1, d + "/unter")
    Case 2                                                 ; Meldung in der Fußzeile
      MeldungZeigen("Probe-Meldung", 60000)
      Pruefe(Bool(LMeldung = "Probe-Meldung" And FindString(GetWindowTitle(#Fenster), "Probe") = 0), "Meldung steht in der Fußzeile, nicht im Titel")
      LFusszeile = #False : AktionTitel()
      Pruefe(Bool(LMeldung = "" And FindString(GetWindowTitle(#Fenster), "Probe-Meldung")), "ohne Fußzeile steht sie im Titel")
      LFusszeile = #True : Meldung = "" : AktionTitel()
      Pruefe(Bool(LMeldung = "" And FindString(GetWindowTitle(#Fenster), "Probe") = 0), "danach ist sie wieder weg")
      ; Rollen beim Umschalt-Ziehen
      *l\Oben = 0 : *l\Versatz = 0 : ClearMap(*l\Korb())
      Pruefe(Bool(ListeRandRollen(*l, *l\Hoehe - *l\FussH - 2) = 0), "ohne Markierziehen rollt am Rand nichts")
      *l\ZiehMark = 1
      For i = 1 To 5 : n + ListeRandRollen(*l, *l\Hoehe + 200) : Next
      Pruefe(Bool(n = 5 And *l\Oben = 5 And MapSize(*l\Korb()) >= 4), "Umschalt-Ziehen unter den Rand: 5 Zeilen gerollt, " + Str(MapSize(*l\Korb())) + " markiert")
      n = 0 : For i = 1 To 8 : n + ListeRandRollen(*l, -50) : Next
      Pruefe(Bool(n = 5 And *l\Oben = 0), "nach oben genauso, am Anfang ist Schluss")
      Pruefe(Bool(ListeRandRollen(*l, *l\Hoehe / 2) = 0), "in der Mitte rollt nichts")
      *l\ZiehMark = -1 : ClearMap(*l\Korb()) : ListeZeichnen(*l)
      ; Erste Datei angewählt, weitere mit Umschalt (1.6.1)
      n = *l\Cursor : *l\Cursor = 3 : ListeWahlMerken(*l) : ListeUmschaltKlick(*l, 5) : ListeUmschaltKlick(*l, 7)
      Pruefe(Bool(MapSize(*l\Korb()) = 3 And FindMapElement(*l\Korb(), ListeEintragPfad(*l, @*l\Zeile(3)))), "angewählte Datei bekommt beim ersten Umschalt-Klick auch einen Haken")
      ListeUmschaltKlick(*l, 3) : ListeUmschaltKlick(*l, 5) : ListeUmschaltKlick(*l, 7) : ListeUmschaltKlick(*l, 8)
      Pruefe(Bool(MapSize(*l\Korb()) = 1 And FindMapElement(*l\Korb(), ListeEintragPfad(*l, @*l\Zeile(8)))), "alle Haken wieder weg: der nächste Klick bringt die erste nicht zurück")
      ListeWahlMerken(*l) : ListeUmschaltKlick(*l, 9)
      Pruefe(Bool(MapSize(*l\Korb()) = 2 And FindMapElement(*l\Korb(), ListeEintragPfad(*l, @*l\Zeile(3))) = 0), "gibt es schon Haken, kommt die blaue Zeile nicht dazu")
      ClearMap(*l\Korb()) : ListeWahlMerken(*l) : *l\Cursor = 4 : ListeUmschaltKlick(*l, 6)
      Pruefe(Bool(MapSize(*l\Korb()) = 1), "Cursor von allein weitergerückt (gelöscht, aktualisiert): kein Haken")
      ClearMap(*l\Korb()) : *l\Cursor = 4 : ListeWahlMerken(*l) : ListeUmschaltKlick(*l, 4)
      Pruefe(Bool(MapSize(*l\Korb()) = 1), "Umschalt-Klick auf die angewählte Datei selbst setzt ihren Haken")
      ClearMap(*l\Korb()) : *l\Wahl = "" : *l\Cursor = n : ListeZeichnen(*l)
      ; Tooltip nur bei gekürztem Namen
      t = *l\Zeile(2)\Name : *l\HoverZeile = 2 : ListeZeichnen(*l)
      Pruefe(Bool(*l\TippJetzt = ""), "kurzer Name: kein Tooltip")
      *l\Zeile(2)\Name = LSet("sehr langer Name ", 400, "x") : ListeZeichnen(*l)
      Pruefe(Bool(*l\TippJetzt = *l\Zeile(2)\Name), "abgeschnittener Name steht ganz im Tooltip")
      *l\Zeile(2)\Name = t : *l\HoverZeile = -1 : ListeZeichnen(*l)
      Pruefe(Bool(*l\TippJetzt = ""), "Maus weg: Tooltip weg")
      ; Filterverlauf vorbereiten, Feld bekommt den Fokus
      ClearList(Einst\FilterVerlauf()) : FilterMerken(Einst\FilterVerlauf(), "datei055")
      SetActiveWindow(#Fenster) : SetActiveGadget(#G_Filter)
    Case 3
      SelbsttestTaste(2, "d") : SelbsttestTaste(0, "a")
    Case 4
      Pruefe(Bool(GetGadgetText(#G_Filter) = "da" And FilterTipp = "datei055" And GetGadgetText(#G_FilterTipp) = "tei055"), "getippt „da“: grauer Vorschlag „tei055“ (" + GetGadgetText(#G_Filter) + "|" + GetGadgetText(#G_FilterTipp) + ")")
      If GetEnvironmentVariable("SIMPLINC_PB_VORSCHAU_FOTO") <> ""
        CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
          MacFensterFoto(#Fenster, GetEnvironmentVariable("SIMPLINC_PB_VORSCHAU_FOTO") + "-filter.png")
        CompilerEndIf
      EndIf
      SelbsttestTaste(36, #CR$)
    Case 5
      Pruefe(Bool(GetGadgetText(#G_Filter) = "datei055" And Seite(0)\Filter = "datei055" And Seite(0)\Anzahl < 30 And FilterFokus), "Return übernimmt den Vorschlag und filtert (" + Str(Seite(0)\Anzahl) + " Zeilen)")
      SelbsttestTaste(53, Chr(27))
    Case 6
      Pruefe(Bool(GetGadgetText(#G_Filter) = "" And Seite(0)\Filter = "" And Seite(0)\Anzahl > 500), "Esc leert den Filter (" + Str(Seite(0)\Anzahl) + " Zeilen)")
      SetGadgetText(#G_Filter, "0555") : FilterEreignis(#PB_EventType_Change)
      SelbsttestTaste(36, #CR$)
    Case 7
      Pruefe(Bool(SelbsttestFokus(#G_ListeL) And Not FilterFokus And FirstElement(Einst\FilterVerlauf()) And Einst\FilterVerlauf() = "0555"), "Return ohne Vorschlag: in die Liste, Muster gemerkt")
      SeiteAktivieren(1)
      Pruefe(Bool(Seite(0)\Filter = "0555"), "Einstellung „behalten“: Filter bleibt beim Fensterwechsel")
      SeiteAktivieren(0)
      Einst\FilterModus = "leave" : SeiteAktivieren(1)
      Pruefe(Bool(Seite(0)\Filter = "" And Seite(0)\Anzahl > 500), "Einstellung „beim Verlassen zurücksetzen“: Filter ist weg")
      SeiteAktivieren(0)
      ; Kopieren: Cursor im Zielfenster auf die erste angekommene Datei
      For i = 0 To Seite(0)\Anzahl - 1
        If Seite(0)\Zeile(i)\Name = "datei0321.txt" Or Seite(0)\Zeile(i)\Name = "datei0322.txt" : ListeMarkSetzen(@Seite(0), i, #True) : EndIf
      Next
      Seite(1)\Cursor = 0 : AktionAuftrag(#Art_Kopieren)
    Case 8
      Pruefe(Bool(Seite(1)\Zeile(Seite(1)\Cursor)\Name = "datei0321.txt" Or Seite(1)\Zeile(Seite(1)\Cursor)\Name = "datei0322.txt"), "nach dem Kopieren steht der Cursor auf der angekommenen Datei (" + Seite(1)\Zeile(Seite(1)\Cursor)\Name + ")")
      ; Fehlerprotokoll
      ProtokollSetzen(#True, d + "/protokoll") : Gehe(1, d + "/gibt-es-nicht")
    Case 9
      f = ReadFile(#PB_Any, d + "/protokoll/fehler-" + FormatDate("%yyyy-%mm-%dd", Date()) + ".log")
      If f : t = ReadString(f, #PB_UTF8) : CloseFile(f) : EndIf
      Pruefe(Bool(FindString(t, "Ordner lesen: " + d + "/gibt-es-nicht")), "Fehlerprotokoll schreibt den Lesefehler (" + t + ")")
      ProtokollSetzen(#False, "") : Gehe(1, d + "/unter")
      ; Seitenleiste: hängendes Laufwerk hält nichts an
      laenge = SelbsttestOrte()
      OrteLaeuft = #False : OrteTestWarten = 1200 : KleinWarten = ElapsedMilliseconds()
      OrteStarten(#False) : AddElement(Einst\Lesezeichen()) : Einst\Lesezeichen()\Name = "Probe-Favorit" : Einst\Lesezeichen()\Pfad = d
      OrteNeu()
      Pruefe(Bool(ElapsedMilliseconds() - KleinWarten < 100 And OrteLaeuft And OrteNochmal), "Laufwerk hängt: Oberfläche läuft weiter (" + Str(ElapsedMilliseconds() - KleinWarten) + " ms)")
      Pruefe(Bool(SelbsttestOrte() = laenge + 1), "neuer Favorit erscheint trotzdem sofort")
      OrteTestWarten = 0
    Case 10 To 18
      If schritt = 18 : Pruefe(Bool(Not OrteLaeuft And Not OrteNochmal And SelbsttestOrte() = laenge + 1), "danach ist die Seitenleiste vollständig (" + Str(SelbsttestOrte()) + " Orte, erwartet " + Str(laenge + 1) + ")")
        If SelbsttestOrte() <> laenge + 1 : t = "" : ForEach Leiste\Orte() : t + Leiste\Orte()\Name + " | " : Next : PrintN("  Orte: " + t) : EndIf
      EndIf
    Case 19                                                ; Dialog bleibt auf dem Monitor, auch wenn das Hauptfenster unten hinausragt
      If MacSchirm(#Fenster, @sicht, @hoch) <> ""
        i = WindowX(#Fenster) : n = MacFensterY(#Fenster)
        CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
          Protected r.NSRect
          CocoaMessage(@r, WindowID(#Fenster), "frame") : r\origin\y - 520
          CocoaMessage(0, WindowID(#Fenster), "setFrame:@", @r, "display:", #YES)
        CompilerElse
          MacFensterSetzen(#Fenster, i, n + 520)
        CompilerEndIf
        DialogOeffnen("Probe", 620, 640)
        Pruefe(Bool(MacFensterY(#Fenster) > n + 300 And MacFensterY(#D_Fenster) >= sicht\Y And MacFensterY(#D_Fenster) + WindowHeight(#D_Fenster) <= sicht\Y + sicht\H + 2), "Hauptfenster ragt unten hinaus, Dialog bleibt ganz im Bild (" + Str(MacFensterY(#Fenster)) + " / " + Str(MacFensterY(#D_Fenster)) + ")")
        DialogSchliessen()
        MacFensterSetzen(#Fenster, i, n)
      EndIf
    Case 20 : SelbsttestLeiste(d)
  EndSelect
EndProcedure

Procedure SelbsttestDrei(schritt.i, d.s)
  Protected yM, yR, yG, h, a.d, i
  Static gezogen.i
  Select schritt
    Case 1
      Einst\PfadMitte = d + "/unter"
      Einst\FensterAnzahl = 3 : Einst\HoehenAnpassen = #False
      ManuellAnordnung = #Anordnung_Neben : ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 1300, 800) : Anordnen()
      Pruefe(Bool(FensterZahl() = 2 And Not SeiteSichtbar(2)), "3 Fenster eingestellt, nebeneinander → es bleiben 2")
      h = Einst\AutoAnordnung : ManuellAnordnung = -1
      Einst\AutoAnordnung = 2 : ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 1700, 800) : Anordnen() : yM = Anordnung
      Einst\AutoAnordnung = 0 : ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 700, 800) : Anordnen() : yR = Anordnung
      Einst\AutoAnordnung = 1 : Anordnen()
      Pruefe(Bool(yM = #Anordnung_Unter And yR = #Anordnung_Neben And Anordnung = #Anordnung_Unter), "Anordnung fest: breit untereinander, schmal nebeneinander; automatisch schmal untereinander")
      Einst\AutoAnordnung = h
      AnordnungGrenzen(@h, @i)
      Pruefe(Bool(h > 800 And h < 1040), "automatisch: im Querformat erst unter " + Str(h) + " Punkten untereinander")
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
      gezogen = GadgetHeight(#G_ListeM)
      Aktualisieren(0) : Aktualisieren(2)
      SeiteAktivieren(2)
    Case 4
      Pruefe(Bool(HoehenVonHand = 3 And GadgetHeight(#G_ListeM) = gezogen), "Neuladen desselben Ordners lässt die gezogene Höhe stehen (Mitte " + Str(GadgetHeight(#G_ListeM)) + ")")
      Gehe(1, d + "/unter")
    Case 5
      Pruefe(Bool(HoehenVonHand = 0 And GadgetHeight(#G_ListeM) > gezogen + 40), "nach einem Ordnerwechsel passen sich die Höhen wieder an (Mitte " + Str(GadgetHeight(#G_ListeM)) + ")")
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

Procedure.i SelbsttestBildPunkt(x.d, y.d)                     ; Farbe im geladenen Bild, x und y als Anteil
  Protected f = 0
  If VsBild And StartDrawing(ImageOutput(VsBild)) : f = Point(Int(x * (ImageWidth(VsBild) - 1)), Int(y * (ImageHeight(VsBild) - 1))) : StopDrawing() : EndIf
  ProcedureReturn f
EndProcedure

Procedure SelbsttestCursor(name.s)
  Protected i
  For i = 0 To Seite(Aktiv)\Anzahl - 1
    If Seite(Aktiv)\Zeile(i)\Name = name : Seite(Aktiv)\Cursor = i : VsFolgen() : ProcedureReturn : EndIf
  Next
  Pruefe(#False, "Vorschau: „" + name + "“ steht in der Liste")
EndProcedure

; Hat das Gadget die Tasten? GetActiveGadget liefert im Hintergrund (Testlauf) nichts, darum macOS direkt fragen.
; Wohin geht der Cursor, wenn sein Eintrag beim Neulesen fehlt? Auf einer eigenen Liste, die nichts zeichnet.
Procedure SelbsttestCursorRetten()
  Protected l.Liste, a.LeseAuftrag, i
  a\Pfad = "/gibt/es/nicht/eins"
  For i = 1 To 6 : AddElement(a\Eintraege()) : a\Eintraege()\Name = "d" + Str(i) : a\Eintraege()\Typ = #Typ_Datei : Next
  l\Pfad = a\Pfad : l\SortSpalte = #Spalte_Name : l\SortAuf = #True : l\Cursor = 3
  ListeUebernehmen(@l, @a) : Pruefe(Bool(l\Cursor = 0 And l\Anzahl = 7), "neuer Ordner: Cursor oben")
  l\Cursor = 3 : ForEach a\Eintraege() : If a\Eintraege()\Name = "d3" Or a\Eintraege()\Name = "d4" : DeleteElement(a\Eintraege()) : EndIf : Next
  ListeUebernehmen(@l, @a, "d3") : Pruefe(Bool(l\Zeile(l\Cursor)\Name = "d5"), "gelöscht: Cursor auf dem nächsten Eintrag, nicht auf „..“ (" + l\Zeile(l\Cursor)\Name + ")")
  l\Cursor = 4 : LastElement(a\Eintraege()) : DeleteElement(a\Eintraege())
  ListeUebernehmen(@l, @a, "d6") : Pruefe(Bool(l\Zeile(l\Cursor)\Name = "d5"), "letzten gelöscht: Cursor auf dem davor (" + l\Zeile(l\Cursor)\Name + ")")
  a\Pfad = "/gibt/es/nicht/zwei"
  Pruefe(Bool(ListeEintragPfad(@l, @l\Zeile(1)) = "/gibt/es/nicht/eins/d1"), "alte Zeilen gehören zum alten Ordner, bis der neue gelesen ist")
  l\Pfad = a\Pfad : ListeUebernehmen(@l, @a) : Pruefe(Bool(l\Cursor = 0), "anderer Ordner mit gleichnamigem Eintrag: Cursor oben")
  Pruefe(Bool(#MP_OrtHaken > #K_FensterVerschieben + 100 Or #MP_OrtHaken + 1000 < #K_Oeffnen), "Menünummern der Orte und des Kontextmenüs überschneiden sich nicht")
EndProcedure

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

Global GroeWarten.q, SymWartet.i, ArchivZuletzt.s
CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
; Selbsttest „Ziehen“: ein nachgemachtes NSDraggingInfo geht an die echten Methoden des Canvas. So laufen Rückruf,
; Koordinaten und Ablegen wie bei einer echten Maus, ohne die Maus des Benutzers anzufassen.
HeaderSection
  typedef struct { double x, y; } sp_zpunkt;
  static sp_zpunkt sp_zort; static void *sp_zbrett;
  static sp_zpunkt sp_zfn_ort(void *s, void *c) { return sp_zort; }
  static void *sp_zfn_brett(void *s, void *c) { return sp_zbrett; }
  static long sp_zfn_eins(void *s, void *c) { return 1; }
  static void *sp_zfn_null(void *s, void *c) { return 0; }
EndHeaderSection
Procedure.i SelbsttestZiehInfo(brett.i, x.d, y.d)
  Static obj
  Protected cls, a, b, c, n
  ! sp_zort.x = v_x; sp_zort.y = v_y; sp_zbrett = (void*)v_brett;
  ! v_a = (integer)sp_zfn_ort; v_b = (integer)sp_zfn_brett; v_c = (integer)sp_zfn_eins; v_n = (integer)sp_zfn_null;
  If obj = 0
    cls = MacObjcAllocateClassPair(MacObjcGetClass("NSObject"), "SimpliNCTestZiehInfo", 0)
    MacClassAddMethod(cls, MacSelRegister("draggingLocation"), a, "{CGPoint=dd}@:")
    MacClassAddMethod(cls, MacSelRegister("draggingPasteboard"), b, "@@:")
    MacClassAddMethod(cls, MacSelRegister("draggingSourceOperationMask"), c, "Q@:")
    MacClassAddMethod(cls, MacSelRegister("draggingSequenceNumber"), c, "q@:")
    MacClassAddMethod(cls, MacSelRegister("numberOfValidItemsForDrop"), c, "q@:")
    MacClassAddMethod(cls, MacSelRegister("draggingSource"), n, "@@:")
    MacClassAddMethod(cls, MacSelRegister("draggingDestinationWindow"), n, "@@:")
    MacObjcRegisterClassPair(cls)
    obj = CocoaMessage(0, CocoaMessage(0, cls, "alloc"), "init")
  EndIf
  ProcedureReturn obj
EndProcedure

; phase: 0 hinein, 1 bewegen, 2 hinaus, 3 loslassen. zeile = Zeile der Liste, -1 = freie Fläche unten. Rückgabe: Antwort des Canvas
Procedure.i SelbsttestZiehen(s.i, zeile.i, pfad.s, phase.i)
  Protected *l.Liste = @Seite(s), view = GadgetID(*l\Gadget), p.NSPoint, brett, url, info, y.d
  y = *l\Hoehe - *l\FussH - 6 * *l\S
  If zeile >= 0 : y = *l\PfadH + *l\KopfH + (zeile - *l\Oben + 0.5) * *l\ZeileH : EndIf
  p\x = 80 : p\y = y / *l\S
  If CocoaMessage(0, view, "isFlipped") = 0 : p\y = GadgetHeight(*l\Gadget) - p\y : EndIf
  CocoaMessage(@p, view, "convertPoint:@", @p, "toView:", 0)
  brett = CocoaMessage(0, 0, "NSPasteboard pasteboardWithName:$", @"simplinc-pb-selbsttest")
  CocoaMessage(0, brett, "clearContents")
  url = CocoaMessage(0, 0, "NSURL fileURLWithPath:$", @pfad)
  CocoaMessage(0, brett, "writeObjects:", CocoaMessage(0, 0, "NSArray arrayWithObject:", url))
  info = SelbsttestZiehInfo(brett, p\x, p\y)
  Select phase
    Case 0 : ProcedureReturn CocoaMessage(0, view, "draggingEntered:", info)
    Case 1 : ProcedureReturn CocoaMessage(0, view, "draggingUpdated:", info)
    Case 2 : CocoaMessage(0, view, "draggingExited:", info)
    Case 3 : ProcedureReturn CocoaMessage(0, view, "performDragOperation:", info) & $FF
  EndSelect
EndProcedure
CompilerEndIf
Procedure.i FarbAbstand(a.i, b.i)
  ProcedureReturn Abs(Red(a) - Red(b)) + Abs(Green(a) - Green(b)) + Abs(Blue(a) - Blue(b))
EndProcedure

Procedure SelbsttestVsFoto(nr.i, fenster.i = -1)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If GetEnvironmentVariable("SIMPLINC_PB_VORSCHAU_FOTO") <> ""
      If fenster < 0 : fenster = VsFenster() : EndIf
      MacJetztAnzeigen(fenster)
      MacFensterFoto(fenster, GetEnvironmentVariable("SIMPLINC_PB_VORSCHAU_FOTO") + "-" + Str(nr) + ".png")
    EndIf
  CompilerEndIf
EndProcedure

; Zwei Finger spreizen: nachgemachtes Ereignis an die echte Methode des Canvas
CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
ProcedureC.d SelbsttestSpreizen(self.i, cmd.i) : ProcedureReturn 0.5 : EndProcedure
CompilerEndIf
Procedure SelbsttestLupe()
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected cls = MacObjcAllocateClassPair(MacObjcGetClass("NSObject"), "SpTestLupe", 0), e, z.d = VsZoom
    MacClassAddMethod(cls, MacSelRegister("magnification"), @SelbsttestSpreizen(), "d@:")
    MacObjcRegisterClassPair(cls)
    e = CocoaMessage(0, cls, "new")
    CocoaMessage(0, GadgetID(#G_VCanvas), "magnifyWithEvent:", e)
    CocoaMessage(0, e, "release")
    Pruefe(Bool(Abs(VsZoom - z * 1.5) < 0.001), "Trackpad: Spreizen vergrößert die Vorschau")
    z = VsZoom : MacRadCmd = #True : RadGerollt(GadgetID(#G_VCanvas), 1.0, #False) : MacRadCmd = #False
    Pruefe(Bool(Abs(VsZoom - z * 1.25) < 0.001), "Cmd + Mausrad vergrößert die Vorschau")
    z = VsX : MacRadX = -20 : RadGerollt(GadgetID(#G_VCanvas), 0.0, #True) : MacRadX = 0
    Pruefe(Bool(VsX > z Or VsInhaltB - VsFlB <= VsX), "Trackpad: vergrößerte Seite rollt auch seitlich")
  CompilerEndIf
EndProcedure

Procedure SelbsttestVorschau(schritt.i, d.s)
  Protected NewList gem.CacheGroesse()
  Protected ga.String, gf.String
  Protected kf, kr, ki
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
      t + "5 0 obj<</Length 44>>stream" + #LF$ + "BT /F1 18 Tf 20 260 Td (Seite 1 gross) Tj ET" + #LF$ + "endstream endobj" + #LF$ + "6 0 obj<</Type/Font/Subtype/Type1/BaseFont/Helvetica>>endobj" + #LF$
      t + "3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 300]/Contents 5 0 R/Resources<</Font<</F1 6 0 R>>>>>>endobj" + #LF$ + "4 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 300 200]>>endobj" + #LF$ + "trailer<</Root 1 0 R>>" + #LF$ + "%%EOF"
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
      b = VsInhaltB : VsKnopfDruecken(#VsK_Groesser) : VsKnopfDruecken(#VsK_Groesser)
      Pruefe(Bool(Abs(VsInhaltB - b * 1.5625) <= 2 And VsKnopfB(#VsK_Groesser) > 0), "Vorschau PDF: Knopf + vergrößert (" + Str(b) + " → " + Str(VsInhaltB) + ")")
      SelbsttestLupe()
      VsKnopfDruecken(#VsK_Einpassen) : Pruefe(Bool(VsInhaltB = b And VsZoom = 1.0 And Not VsKnopfAn(#VsK_Einpassen)), "Vorschau PDF: Einpassen")
      VsKnopfDruecken(#VsK_Breite)
      Pruefe(Bool(Abs(VsInhaltB - VsFlB) <= 2 And VsInhaltH > VsFlH And VsY = 0 And Not VsKnopfAn(#VsK_Breite)), "Vorschau PDF: ganze Breite, Seitenanfang oben")
      SelbsttestVsFoto(20)
      VsTaste(#PB_Shortcut_Right)
    Case 6
      Pruefe(Bool(VsSeite = 2 And VsBild And VsOrigB > VsOrigH), "Vorschau PDF: Pfeil rechts zeigt Seite 2, quer")
      VsBlaettern(1) : Pruefe(Bool(VsSeite = 2 And VsFertig), "Vorschau PDF: nach der letzten Seite ist Schluss")
      Pruefe(Bool(VsZoom > 1 And Abs(ImageWidth(VsBild) - VsInhaltB) <= 2), "Vorschau PDF: vergrößert scharf gezeichnet, Zoom bleibt beim Blättern (" + Str(ImageWidth(VsBild)) + " Pixel)")
      SelbsttestVsFoto(21)
      VsKnopfDruecken(#VsK_Fenster)
      Pruefe(Bool(VsAlle() And Einst\VorschauFenster = 0 And Not IsWindow(#Fenster_Vorschau) And VsName = "zwei.pdf" And VsSeite = 2), "Knopf „Ins Hauptfenster“: gleiche Datei, gleiche Seite")
      VsKnopfDruecken(#VsK_Fenster)
      Pruefe(Bool(VsEigen And Einst\VorschauFenster = 1 And IsWindow(#Fenster_Vorschau) And VsSeite = 2), "Knopf „Eigenes Fenster“: und wieder zurück")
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
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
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
      CompilerElse                                         ; Linux druckt nur über lp: der Test darf keinen Auftrag auslösen
        Pruefe(Bool(DruckStarten(#Vor_Pdf, v + "/zwei.pdf", 0, "", "t", @fs, d + "/d1.pdf") = 0 And fs\s <> ""), "Drucken in eine Datei wird abgelehnt, ohne zu drucken")
        If b : FreeImage(b) : EndIf
      CompilerEndIf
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
        KnopfFarben(@Farbe, FindMapElement(Knoepfe(), Str(#G_Zahnrad)), @kf, @kr, @ki)
        Pruefe(Bool(FarbAbstand(SelbsttestPixel(#G_Zahnrad, 0.5, 5), kf) <= 3 And FarbAbstand(SelbsttestPixel(#G_Info, 0.5, 4), kf) <= 3), "Knöpfe im Farbschema " + Einst\Thema + " gezeichnet")
        SelbsttestVsFoto(10 + i)
      Next
      ; Knopf: Sperren verhindert den Klick, Drücken ohne Loslassen ist noch keiner
      KnopfSperren(#G_Stop, #True)
      Pruefe(Bool(KnopfEreignis(#G_Stop, #PB_EventType_LeftButtonDown) = #False And Knoepfe(Str(#G_Stop))\Unten = #False), "gesperrter Knopf lässt sich nicht drücken")
      Pruefe(Bool(KnopfEreignis(#G_Info, #PB_EventType_LeftButtonDown) = #False And Knoepfe(Str(#G_Info))\Unten), "Drücken zählt erst beim Loslassen")
      KnopfRuhe(#G_Info) : KnopfRuhe(#G_Stop)
      Pruefe(Bool(Knoepfe(Str(#G_Info))\Unten = #False And Knoepfe(Str(#G_Info))\Hover = #False), "Knopf wieder in Ruhe")
      Einst\FensterDeutlich = #True : Einst\ZeigeSpaltenkoepfe = #True : Einst\FensterAnzahl = 2
      Einst\Thema = "tokyo-night" : ThemaAnwenden() : Anordnen()
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        DsBild("a.pdf", #False, "", 32) : DsBild("a.txt", #False, "", 32) : DsNachholen()
        i = DsBild("a.pdf", #False, "", 32) : b = DsBild("a.txt", #False, "", 32)
        Pruefe(Bool(i And b And i <> b And ImageWidth(i) = 32 And DsBild("zweite.PDF", #False, "", 32) = i), "echte Symbole: je Endung eins, aus dem Speicher")
        t = "/System/Applications/Calculator.app"
        SymWartet = Bool(FileSize(t) = -2) : If SymWartet : DsBild(t, #True, t, 32) : DsNachholen() : EndIf
      CompilerEndIf
      Gehe(0, d + "/vorschau") : If FileSize("/System/Applications") = -2 : Gehe(1, "/System/Applications") : EndIf
    Case 22
      ; der Selbsttest läuft weiter, wenn das Programmsymbol da ist (siehe SelbsttestWeiter)
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        If SymWartet
          t = "/System/Applications/Calculator.app"
          Pruefe(Bool(DsBild(t, #True, t, 32) <> DsBild("x.app", #False, "", 32)), "Programmsymbol aus dem Bündel kam im Hintergrund")
        EndIf
      CompilerEndIf
      ListenZeichnen() : SelbsttestVsFoto(16)
      CopyFile(d + "/u.zip", d + "/vorschau/pack.zip")
      CreateDirectory(d + "/ausarchiv")
      Gehe(0, d + "/vorschau") : Gehe(1, d + "/ausarchiv")
    Case 23                                                 ; ZIP wie ein Ordner
      SeiteAktivieren(0) : SelbsttestCursor("pack.zip") : Oeffnen(0)
    Case 24
      Pruefe(Bool(Seite(0)\Pfad = d + "/vorschau/pack.zip" And Seite(0)\Fehler = "" And Seite(0)\Anzahl = 2 And Seite(0)\Zeile(1)\Name = "unter" And Seite(0)\Zeile(1)\Typ = #Typ_Ordner), "ZIP mit Enter betreten, Ordner darin sichtbar")
      Gehe(0, d + "/vorschau/pack.zip/unter")
    Case 25
      Pruefe(Bool(Seite(0)\Anzahl > 1), "Unterordner im ZIP gelesen (" + Str(Seite(0)\Anzahl - 1) + " Einträge)")
      SelbsttestVsFoto(17)
      SelbsttestCursor("drin.txt") : AktionAuftrag(#Art_Papierkorb)
      Pruefe(Bool(AuftraegeAktiv() = 0 And FindString(Meldung, "Archiv")), "Löschen im Archiv abgelehnt")
      AktionAuftrag(#Art_Verschieben)
      Pruefe(Bool(AuftraegeAktiv() = 0), "Verschieben aus dem Archiv abgelehnt")
      SelbsttestCursor("drin.txt") : AktionAuftrag(#Art_Kopieren)
    Case 26
      Pruefe(Bool(FileSize(d + "/ausarchiv/drin.txt") = 1 And FileSize(d + "/ausarchiv/unter") = -1), "Herauskopieren: genau die gewählte Datei, direkt im Ziel")
      SelbsttestCursor("drin.txt") : VsOeffnen()
    Case 27
      Pruefe(Bool(VsArt = #Vor_Text And VsFehler = "" And VsEcht <> VsPfad And FileSize(VsEcht) = 1), "Vorschau einer Datei im Archiv")
      VsSchliessen()
      SeiteAktivieren(1) : SelbsttestCursor("drin.txt") : AktionAuftrag(#Art_Kopieren)
      Pruefe(Bool(AuftraegeAktiv() = 0 And FileSize(d + "/vorschau/pack.zip") > 0), "in das Archiv hinein wird nichts gelegt")
      SeiteAktivieren(0) : ArchivZuletzt = "" : SelbsttestCursor("drin.txt") : Oeffnen(0)
      Hoch(0)
    Case 28
      Pruefe(Bool(Seite(0)\Pfad = d + "/vorschau/pack.zip" And Seite(0)\Zeile(Seite(0)\Cursor)\Name = "unter"), "Hoch im Archiv, Cursor auf dem verlassenen Ordner")
      Hoch(0)
    Case 29
      Pruefe(Bool(Seite(0)\Pfad = d + "/vorschau" And Seite(0)\Zeile(Seite(0)\Cursor)\Name = "pack.zip"), "aus dem Archiv heraus, Cursor auf dem ZIP")
      Pruefe(Bool(FileSize(ArchivZuletzt) = 1), "Datei aus dem Archiv zum Öffnen ausgepackt")
      CreateDirectory(d + "/ziehen") : CreateDirectory(d + "/ziehen/innen")
      If CreateFile(0, d + "/ziehen.txt") : CloseFile(0) : EndIf
      Gehe(0, d) : Gehe(1, d + "/ziehen")
    Case 30                                                 ; Ziehen
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        t = d + "/ziehen.txt" : DragQuelle = -1 : Einst\AufOrdnerAblegen = #True
        i = SelbsttestZiehen(1, 1, t, 0) : i = SelbsttestZiehen(1, 1, t, 1)
        Pruefe(Bool(i = 1 And Seite(1)\AblZiel = 1 And Seite(1)\AblText = "Kopieren nach „ziehen“"), "Ziehen von außen: ganzes Fenster als Ziel (" + Str(i) + ", " + Str(Seite(1)\AblZiel) + ", " + Seite(1)\AblText + ")")
        SelbsttestZiehen(1, 1, t, 2)
        Pruefe(Bool(Seite(1)\AblZiel = 0), "Ziehen hinaus: Rahmen weg")
        DragQuelle = 0 : DragText = t : MacDragAktiv = #True
        i = SelbsttestZiehen(1, 1, t, 0) : i = SelbsttestZiehen(1, 1, t, 1)
        Pruefe(Bool(i = 1 And Seite(1)\AblZiel = 3 And Seite(1)\AblText = "Verschieben nach „innen“"), "Ziehen auf einen Ordner: Rahmen um die Zeile (" + Str(i) + ", " + Str(Seite(1)\AblZiel) + ", " + Seite(1)\AblText + ")")
        SelbsttestVsFoto(18)
        i = SelbsttestZiehen(0, -1, t, 1)
        Pruefe(Bool(i = 0 And Seite(0)\AblZiel = 0 And Seite(1)\AblZiel = 0), "im eigenen Fenster ohne Ordner: nicht ablegbar (" + Str(i) + ")")
        SelbsttestZiehen(1, 1, t, 1) : Delay(1050) : SelbsttestZiehen(1, 1, t, 1)
        Pruefe(Bool(Seite(1)\Pfad = d + "/ziehen/innen"), "eine Sekunde verweilen öffnet den Ordner")
        For i = 1 To 100                                    ; ohne Ereignisschleife, wie beim echten Ziehen
          If Not Seite(1)\Laedt : Break : EndIf
          Delay(10) : SelbsttestZiehen(1, -1, t, 1)
        Next
        Pruefe(Bool(Not Seite(1)\Laedt And Seite(1)\Anzahl = 1), "sein Inhalt erscheint noch während des Ziehens")
        i = SelbsttestZiehen(1, -1, t, 1)
        Pruefe(Bool(i = 1 And Seite(1)\AblText = "Verschieben nach „innen“"), "danach ist er selbst das Ziel")
        SelbsttestZiehen(1, -1, t, 3)
        MacDragAktiv = #False : DragBeendet(1)
        Pruefe(Bool(Seite(1)\AblZiel = 0 And LeserDirekt = #False), "Loslassen räumt auf")
      CompilerEndIf
    Case 31 : Delay(50)                                     ; das Ablege-Ereignis kommt über die Ereignisschleife
    Case 32
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        Pruefe(Bool(FileSize(d + "/ziehen/innen/ziehen.txt") = 0 And FileSize(d + "/ziehen.txt") = -1), "Loslassen verschiebt in den aufgesprungenen Ordner")
      CompilerEndIf
      Einst\OrdnerGroessen = #True : Einst\GitAnzeige = #True : LOrdnerGroessen = #True
      If GitProgramm() <> ""                                ; ein kleines Projekt mit „Server“ daneben
        CreateDirectory(d + "/projekt")
        GitLaufen(d, "init -q --bare fern.git", 10000, @ga, @gf)
        GitLaufen(d + "/projekt", "init -q -b main", 10000, @ga, @gf)
        If CreateFile(0, d + "/projekt/a.txt") : WriteString(0, "eins") : CloseFile(0) : EndIf
        t = "-c user.name=Test -c user.email=test@example.invalid -c commit.gpgsign=false "
        GitLaufen(d + "/projekt", "add a.txt", 10000, @ga, @gf)
        GitLaufen(d + "/projekt", t + "commit -q -m eins", 10000, @ga, @gf)
        GitLaufen(d + "/projekt", "remote add origin ../fern.git", 10000, @ga, @gf)
        GitLaufen(d + "/projekt", "push -q -u origin main", 10000, @ga, @gf)
        GitLaufen(d + "/projekt", "config user.name Test", 10000, @ga, @gf)
        GitLaufen(d + "/projekt", "config user.email test@example.invalid", 10000, @ga, @gf)
        If CreateFile(0, d + "/projekt/a.txt") : WriteString(0, "zwei") : CloseFile(0) : EndIf
        If CreateFile(0, d + "/projekt/neu.txt") : CloseFile(0) : EndIf
        CreateDirectory(d + "/projekt/leer")
      EndIf
      CreateDirectory(d + "/Probe.app") : CreateDirectory(d + "/Probe.app/Contents")
      If CreateFile(0, d + "/Probe.app/Contents/Info.plist") : WriteString(0, Space(1234)) : CloseFile(0) : EndIf
      Gehe(0, d + "/projekt/leer") : Gehe(1, d)
    Case 33
      If GitProgramm() <> ""
        Pruefe(Bool(Seite(0)\GitText = "main ●2" And GitSeite(0)\Fern = "origin/main"), "Git-Stand im Unterordner: „" + Seite(0)\GitText + "“, Fern „" + GitSeite(0)\Fern + "“")
        Pruefe(Bool(Seite(1)\GitText = ""), "kein Git-Stand außerhalb des Projekts")
        Meldung = "" : AktionTitel()                        ; eine laufende Meldung verdeckt den Git-Stand kurz
        ListeZeichnen(@Seite(0))
        Pruefe(Bool(Seite(0)\GitX2 > Seite(0)\GitX1 And ListeAufGit(@Seite(0), Seite(0)\GitX1 + 3, Seite(0)\Hoehe - 4) And Not ListeAufGit(@Seite(0), 4, Seite(0)\Hoehe - 4)), "Klickbereich in der Fußzeile")
        GitMenueSeite = 0 : GitMenueEreignis(#MP_GitBeiseite)
      EndIf
    Case 34
      If GitProgramm() <> ""
        GitLaufen(d + "/projekt", "stash list", 10000, @ga, @gf)
        Pruefe(Bool(Seite(0)\GitText = "main" And FileSize(d + "/projekt/neu.txt") = -1 And FindString(ga\s, "SimpliNC PB")), "Beiseitelegen: Ordner sauber, alles im Stash (" + Seite(0)\GitText + ")")
        GitLaufen(d + "/projekt", "stash pop -q", 10000, @ga, @gf)
        Pruefe(Bool(FileSize(d + "/projekt/neu.txt") = 0), "und wieder zurückholbar")
        GitMenueSeite = 0 : GitMenueEreignis(#MP_GitHolen)
      EndIf
    Case 35
      If GitProgramm() <> "" : Pruefe(Bool(Seite(0)\GitText = "main ●2" And GitAktion = #False), "Holen vom Server lief durch (" + Seite(0)\GitText + ")") : EndIf
      GroeWarten = ElapsedMilliseconds() + 9000
    Case 36
      Pruefe(Bool(GroeLesen(d + "/unter", @i) = 1 And i = 0), "Ordnergröße im Hintergrund gezählt (unter: " + Str(GroeLesen(d + "/unter", @i)) + " Bytes)")
      Pruefe(Bool(GroeLesen(d + "/Probe.app", @i) = 1234 And i = 0), "Programmgröße gezählt (" + Str(GroeLesen(d + "/Probe.app", @i)) + " Bytes)")
      Pruefe(CacheGroessenLesen("", gem(), #True, d + "/Probe.app"), "und auf der Platte gemerkt")
      ListenZeichnen() : SelbsttestVsFoto(19)
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        t = DsSchluessel("Probe.app", #True, d + "/Probe.app", DsPx) : DsLeeren()
        DsBild("Probe.app", #True, d + "/Probe.app", DsPx) : DsNachholen()
        Pruefe(Bool(DsPx > 0 And DsBilder(t) <> 0), "Programmsymbol kommt sofort aus dem Vorrat, ohne Warten")
        ListenZeichnen()
      CompilerEndIf
      DeleteDirectory(d + "/Probe.app", "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
      Einst\OrdnerGroessen = #False : LOrdnerGroessen = #False
      Gehe(0, d) : Gehe(1, d + "/unter")
  EndSelect
EndProcedure

Procedure SelbsttestSucheDatei(pfad.s, inhalt.s)
  If CreateFile(0, pfad) : WriteString(0, inhalt, #PB_UTF8) : CloseFile(0) : EndIf
EndProcedure

Procedure.i SelbsttestTreffer(name.s)                       ; Zeile im linken Fenster oder -1
  Protected i
  For i = 0 To Seite(0)\Anzahl - 1 : If Seite(0)\Zeile(i)\Name = name : ProcedureReturn i : EndIf : Next
  ProcedureReturn -1
EndProcedure

Procedure SelbsttestSuche(schritt.i, d.s)
  Protected i, o.s = d + "/suchen", *l.Liste = @Seite(0)
  Select schritt
    Case 1
      CreateDirectory(o) : CreateDirectory(o + "/unter") : CreateDirectory(o + "/unter/tief") : CreateDirectory(d + "/suchziel")
      SelbsttestSucheDatei(o + "/Bericht.txt", "x") : SelbsttestSucheDatei(o + "/unter/Bericht 2024.txt", "xx")
      SelbsttestSucheDatei(o + "/unter/tief/alter bericht.md", "xxx") : SelbsttestSucheDatei(o + "/unter/notiz.txt", "Hier steht der Schlüsselsatz.")
      SeiteAktivieren(0) : Gehe(0, o) : Gehe(1, d + "/suchziel")
    Case 2 : Pruefe(SucheStarten(0, "bericht", #False), "Suche gestartet")
    Case 3
      i = SelbsttestTreffer("alter bericht.md")
      Pruefe(Bool(*l\Anzahl = 4 And *l\Pfad = o And i > 0), "drei Treffer aus drei Ebenen, Ordner des Fensters bleibt (" + Str(*l\Anzahl - 1) + ")")
      If i > 0 : Pruefe(Bool(*l\Zeile(i)\Ort = "unter/tief" And ListeEintragPfad(*l, @*l\Zeile(i)) = o + "/unter/tief/alter bericht.md"), "Treffer kennt Unterordner und vollen Pfad") : EndIf
      SelbsttestVsFoto(30)
      If i > 0 : *l\Cursor = i : AktionAuftrag(#Art_Kopieren) : EndIf
    Case 5
      Pruefe(Bool(FileSize(d + "/suchziel/alter bericht.md") = 3 And *l\Suche = "bericht" And *l\Anzahl = 4), "Treffer kopiert, die Trefferliste bleibt stehen")
      DeleteFile(o + "/unter/Bericht 2024.txt") : AlleAktualisieren()
    Case 6
      Pruefe(Bool(*l\Anzahl = 3 And SelbsttestTreffer("Bericht 2024.txt") = -1), "verschwundener Treffer fällt heraus")
      SucheStarten(0, "SCHLÜSSELSATZ", #True)
    Case 7
      Pruefe(Bool(*l\Anzahl = 2 And SelbsttestTreffer("notiz.txt") = 1), "Suche im Text findet Umlaute, Groß/klein egal")
      Hoch(0)
      Pruefe(Bool(*l\Suche = "" And *l\Pfad = o And *l\Laedt), "zurück zum Ordner")
      Einst\Suche = #False : Anordnen() : i = GadgetY(#G_Suchen) : SucheDialogZeigen()
      Pruefe(Bool(FindString(Meldung, "ausgeschaltet") And Not DialogOffen), "abgeschaltet: kein Suchdialog")
      Einst\Suche = #True : Anordnen()
      Pruefe(Bool(GadgetWidth(#G_Suchen) > 30 And GadgetY(#G_Suchen) + GadgetHeight(#G_Suchen) <= WindowHeight(#Fenster)), "Knopf „Suchen“ steht in der unteren Leiste")
  EndSelect
EndProcedure

Procedure SelbsttestWzKlick(*f.WzFlaeche, aktion.i, wert.s = "")   ; findet das Feld und führt es wie ein Klick aus
  ForEach *f\Feld()
    If *f\Feld()\Aktion = aktion And *f\Feld()\Wert = wert : WzAktionAusfuehren(*f, aktion, wert) : ProcedureReturn #True : EndIf
  Next
  ProcedureReturn #False
EndProcedure

Procedure.s SelbsttestRechts()                               ; rechtsbündige Zeilen des Briefs als „4,7,“
  Protected NewMap r.i(), i, t.s
  TfRechtsLesen(#G_BrText, r())
  For i = 0 To 60 : If FindMapElement(r(), Str(i)) : t + Str(i) + "," : EndIf : Next
  ProcedureReturn t
EndProcedure

Procedure.s SelbsttestUmbruch()                              ; "" = der Schirm bricht um wie der Druck, sonst die erste andere Zeile
  Protected NewList a.s(), NewList b.s(), y.d = -1, seite
  TfUmbrueche(#G_BrText, a()) : BsSetzen(BrText(), @BrFormat, BrSatz())
  ForEach a() : If a() = "" : DeleteElement(a()) : EndIf : Next
  ForEach BrSatz()
    If BrSatz()\Y <> y Or BrSatz()\Seite <> seite : AddElement(b()) : y = BrSatz()\Y : seite = BrSatz()\Seite : EndIf
    b() + BrSatz()\Text
  Next
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux                  ; GTK rundet Buchstaben: ein Wort an der Kante darf rutschen
    If ListSize(a()) >= 15 And Abs(ListSize(a()) - ListSize(b())) <= 1 : ProcedureReturn "" : EndIf
  CompilerEndIf
  ForEach a()
    If SelectElement(b(), ListIndex(a())) = 0 Or Trim(a()) <> Trim(b()) : ProcedureReturn Str(ListIndex(a())) + ": Schirm „" + a() + "“, Druck „" + b() + "“" : EndIf
  Next
  If ListSize(a()) < 15 Or ListSize(a()) <> ListSize(b()) : ProcedureReturn Str(ListSize(a())) + " statt " + Str(ListSize(b())) + " Zeilen" : EndIf
  ProcedureReturn ""
EndProcedure

Procedure SelbsttestBriefe(schritt.i, d.s)
  Protected t.s, i, von, bis, e.BriefEntwurf, f.String, st.SysStat, p.s
  Static gross
  Select schritt
    Case 1
      Einst\BriefOrdner = d + "/briefe" : Einst\Absender = "Erika Muster" + #LF$ + "Weg 1" + #LF$ + "12345 Ort" : Einst\BriefFenster = 0
      BrOeffnen() : t = BrText()
      Pruefe(Bool(BrImHaupt() And StartsWith(t, "Erika Muster" + #LF$) And FindString(t, #Bf_PlatzName$)), "Briefe öffnen über den Dateifenstern, neuer Brief mit Absender")
      TfAuswahlZeilen(#G_BrText, @von, @bis) : Pruefe(Bool(von = 4 And bis = 6), "Empfänger ist markiert (" + Str(von) + "–" + Str(bis) + ")")
      Pruefe(Bool(SelbsttestRechts() = "8," And StringField(t, 9, #LF$) = BfDatum(Date())), "Datum steht rechts: " + SelbsttestRechts())
      Pruefe(Bool(GadgetX(#G_BrKopf) > GadgetX(#G_LeisteGriff) And GadgetY(#G_BrFlaeche) + GadgetHeight(#G_BrFlaeche) <= WindowHeight(#Fenster) - MenuHeight() And GadgetX(#G_BrFlaeche) + GadgetWidth(#G_BrFlaeche) <= WindowWidth(#Fenster)), "Fläche passt ins Fenster")
      Pruefe(Bool(GadgetX(#G_BrListe) = 0 And GadgetY(#G_BrListe) = 0 And GadgetWidth(#G_BrListe) = GadgetX(#G_LeisteGriff) And GadgetX(#G_BrFlaeche) = GadgetX(#G_BrKopf) And GadgetY(#G_WzKnopf) >= GadgetHeight(#G_BrListe)), "Briefliste steht anstelle der Laufwerke, der Text hat die volle Breite (" + Str(GadgetX(#G_BrListe)) + "/" + Str(GadgetY(#G_BrListe)) + "/" + Str(GadgetWidth(#G_BrListe)) + "/" + Str(GadgetX(#G_LeisteGriff)) + "/" + Str(GadgetX(#G_BrText)) + "/" + Str(GadgetX(#G_BrKopf)) + "/" + Str(GadgetY(#G_WzKnopf)) + "/" + Str(GadgetHeight(#G_BrListe)) + ")")
      Pruefe(Bool(BrF(#Br_Fenster)\Y = BrF(#Br_Zu)\Y And BrF(#Br_Fenster)\X + BrF(#Br_Fenster)\B < BrF(#Br_Zu)\X), "Abkoppeln steht oben neben ✕")
      WzOeffnen(#Wz_Rechner) : Pruefe(Bool(GadgetWidth(#G_Werkzeuge) = GadgetX(#G_LeisteGriff) And BrOffen()), "Taschenrechner neben dem Brief")
      WzSchliessen() : Pruefe(SelbsttestFokus(#G_BrText), "danach tippt man im Brief weiter")
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS                ; Bearbeiten-Menü: gilt im Textfeld, die Dateiliste behält ihre Tasten
        von = 0 : bis = 0
        For i = 1 To 4
          p = StringField("cut:|copy:|paste:|selectAll:", i, "|")
          von + Bool(CocoaMessage(0, GadgetID(#G_BrText), "respondsToSelector:", sel_registerName_(p)) & $FF)
          bis + Bool(CocoaMessage(0, GadgetID(#G_ListeL), "respondsToSelector:", sel_registerName_(p)) & $FF)
        Next
        Pruefe(Bool(von = 4 And bis = 0), "Cmd+X/C/V/A wirken im Textfeld (" + Str(von) + ") und nicht in der Dateiliste (" + Str(bis) + ")")
      CompilerEndIf
      SelbsttestVsFoto(34)
    Case 2
      BrLadend = #True : t = ReplaceString(BrText(), #Bf_PlatzBetreff$, "Kündigung „Zeitung“ 😀") : SetGadgetText(#G_BrText, t) : BrLadend = #False : BrFormatieren()
      TfZeilenWaehlen(#G_BrText, 8, 8) : BrAusrichten(#True) : BrAenderung(#True)
      Pruefe(Bool(SelbsttestRechts() = "8," And BrGeaendert), "Zeile mit dem Knopf rechtsbündig gemacht")
      TfZeilenWaehlen(#G_BrText, 0, 2) : BrAusrichten(#True) : Pruefe(Bool(SelbsttestRechts() = "0,1,2,8,"), "mehrere Zeilen auf einmal: " + SelbsttestRechts())
      BrAusrichten(#False) : Pruefe(Bool(SelbsttestRechts() = "8,"), "und wieder links")
      Pruefe(BrEntwurfSichern(), "Zwischensicherung geschrieben")
      Pruefe(Bool(BfEntwurfLesen(BrEntwurfDatei(), @e) And e\Text = BrText() And ListSize(e\Format\Rechts()) = 1), "und vollständig lesbar")
      BrAntwort = 0 : Pruefe(Bool(BrSchliessen() = #False And BrOffen()), "Schließen mit Ungespeichertem fragt, Abbrechen bleibt offen")
      BrBlattZeigen(#True) : Pruefe(Bool(BrSeiten = 1 And ListSize(BrSatz()) > 8), "Ansehen zeigt eine Seite") : SelbsttestVsFoto(35) : BrBlattZeigen(#False)
    Case 3
      Pruefe(BrSpeichern(), "Speichern") : p = d + "/briefe/Kündigung Zeitung 😀.txt"
      t = BfTextLesen(p, @st, @f) : Pruefe(Bool(t = BrText() And t <> "" And Not BrGeaendert), "liegt als Text im Briefordner, Name aus dem Betreff " + f\s)
      Pruefe(Bool(FileSize(BfFormatPfad(p)) > 20 And FileSize(BrEntwurfDatei()) = -1 And ListSize(BrListe()) = 1), "Formatdatei daneben, Zwischensicherung weg, Liste zeigt den Brief")
      BrNeu(#False)
      p = "" : For i = 1 To 150 : t = StringField("Hiermit kündige ich|den Vertrag|zum nächstmöglichen Zeitpunkt,|spätestens aber|zum Jahresende.|Bitte bestätigen Sie mir|den Eingang schriftlich.|Größere Übergänge|(z. B. Straßenschäden)|AVATAR To We", Mod(i * 7, 10) + 1, "|") : p + t + " " : Next
      BrLadend = #True : SetGadgetText(#G_BrText, p) : BrLadend = #False
      For i = 0 To 5
        BrFormat\Schrift = StringField("sans|serif|mono", i % 3 + 1, "|") : BrFormat\Groesse = 11 + 2 * (i / 3) : BrFormatieren() : BrNeuLegen()
        t = SelbsttestUmbruch() : Pruefe(Bool(t = ""), "Blatt bricht um wie im Druck: " + BrFormat\Schrift + " " + Str(BrFormat\Groesse) + " bei " + StrD(BrMass, 2) + ", Rundung " + StrD(TfRundung(#G_BrText, BrBasis(), BrFormat\Groesse * 25.4 / 72 * BrMass), 3) + ", Blatt " + Str(GadgetWidth(#G_BrText)) + " in " + Str(GadgetWidth(#G_BrFlaeche)) + " " + t)
      Next
      SelbsttestVsFoto(40) : BrFormat\Schrift = "sans" : BrFormat\Groesse = 11 : BrFormatieren() : BrNeuLegen()
      p = d + "/briefe/Kündigung Zeitung 😀.txt" : t = BfTextLesen(p, @st, @f)
      BrLadend = #True : SetGadgetText(#G_BrText, "Einkauf" + #LF$ + #TAB$ + "Milch") : BrLadend = #False : BrAenderung(#True)
      BrAntwortName = GetFilePart(p, #PB_FileSystem_NoExtension) : BrAntwort = 1
      Pruefe(Bool(BrSpeichern() And GetFilePart(BrPfad) = "Kündigung Zeitung 😀 2.txt" And BfTextLesen(p, @st, @f) = t), "belegter Name: beide bleiben erhalten")
      BrAntwortName = "Einkauf" : BrKontext = BrPfad : BrUmbenennen()
      Pruefe(Bool(BrPfad = d + "/briefe/Einkauf.txt" And FileSize(BrPfad) > 5 And FileSize(BfFormatPfad(BrPfad)) > 20 And ListSize(BrListe()) = 2), "Umbenennen nimmt die Formatdatei mit")
    Case 4
      i = OpenFile(#PB_Any, BrPfad) : FileSeek(i, Lof(i)) : WriteString(i, " von außen", #PB_UTF8) : CloseFile(i)
      BrAenderung(#True) : BrAntwort = 0
      Pruefe(Bool(BrSpeichern() = #False And FindString(BfTextLesen(BrPfad, @st, @f), "von außen")), "fremde Änderung wird nicht überschrieben")
      BrAntwort = 1 : Pruefe(Bool(BrSpeichern() And GetFilePart(BrPfad) = "Einkauf 2.txt"), "als neue Datei gespeichert")
      Pruefe(Bool(BrLaden(d + "/briefe/Kündigung Zeitung 😀.txt") And SelbsttestRechts() = "8," And BrFormat\Art = 1), "Brief wieder geladen, Datum noch rechts")
      BrFormatWaehlen(#MP_BrSchrift + 1) : BrFormatWaehlen(#MP_BrGroesse + 14)
      Pruefe(Bool(BrFormat\Schrift = "serif" And Einst\BriefGroesse = 14 And SelbsttestRechts() = "8,"), "Schrift und Größe gewechselt, Ausrichtung bleibt")
    Case 5
      t = BrText() : BrFensterWechseln()
      SelbsttestVsFoto(37, #Fenster_Briefe)
      Pruefe(Bool(BrArt = 2 And BrText() = t And BrGeaendert And SelbsttestRechts() = "8," And GadgetWidth(#G_ListeL) > 50), "eigenes Fenster: Text, Ausrichtung und Änderungen ziehen mit")
      Pruefe(Bool(BsPdf(d + "/brief.pdf", t, @BrFormat) = 1 And FileSize(d + "/brief.pdf") > 1000), "PDF erzeugt")
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        Pruefe(Bool(DruckStarten(#Vor_Pdf, d + "/brief.pdf", 0, "", "t", @f, d + "/brief-druck.pdf", #True)), "Drucken in Originalgröße (in Datei) " + f\s)
      CompilerEndIf
      BrFensterWechseln()
    Case 6
      Pruefe(Bool(BrArt = 1 And BrGeaendert), "und zurück ins Hauptfenster")
      BrEnde() : BrGeaendert = #False : BrFlaecheZu()                 ; wie Programmende mit Ungespeichertem
      BrOeffnen() : Pruefe(Bool(BrGeaendert And BrFormat\Groesse = 14 And FindString(BrText(), "😀")), "Ungespeichertes ist beim nächsten Öffnen wieder da")
      BrAntwort = 2 : Pruefe(Bool(BrSchliessen() And Not BrOffen() And FileSize(BrEntwurfDatei()) = -1), "Verwerfen schließt und räumt auf")
      Pruefe(SelbsttestFokus(Seite(Aktiv)\Gadget), "danach haben die Dateifenster die Tasten")
  EndSelect
EndProcedure

Procedure SelbsttestSichern(schritt.i, d.s)                   ; „Ordner sichern“ über die Werkzeugleiste
  Protected q.s = d + "/sich/quelle", z.s = d + "/sich/ziel", i, NewList n.SichStand(), id.s, NewList alle.i(), NewList o.SicherOrdner(), NewList fr.SicherOrdner(), alt.SicherJob
  Select schritt
    Case 1
      CreateDirectory(d + "/sich") : CreateDirectory(q) : CreateDirectory(z)
      For i = 1 To 20 : If CreateFile(0, q + "/Brief ä" + Str(i) + ".txt") : WriteString(0, LSet("", 5000, "Text ")) : CloseFile(0) : EndIf : Next
      Gehe(Aktiv, q) : Gehe(ZielSeite(Aktiv), z)
    Case 2
      WzOeffnen(#Wz_Liste) : SiAntwort = "ja"
      i = ListSize(WzHaupt\Feld()) : SelbsttestWzKlick(@WzHaupt, #WzA_Klappen, Str(#WzG_Eingebaut))
      Pruefe(Bool(ListSize(WzHaupt\Feld()) = i - #WzEingebaute And Not SelbsttestWzKlick(@WzHaupt, #WzA_Vergleichen)), "Klick auf „Eingebaut“ klappt die Gruppe zu")
      SelbsttestWzKlick(@WzHaupt, #WzA_Klappen, Str(#WzG_Eingebaut)) : Pruefe(Bool(ListSize(WzHaupt\Feld()) = i And Einst\WerkzeugeZu = 0), "und wieder auf")
      WzMenue(#MP_WzTeil2) : Pruefe(Bool(ListSize(WzHaupt\Feld()) = i - 1 And Not SelbsttestWzKlick(@WzHaupt, #WzA_Briefe)), "ein einzelnes Werkzeug ausgeblendet")
      WzMenue(#MP_WzTeilAlle) : Pruefe(Bool(ListSize(WzHaupt\Feld()) = i And Einst\WerkzeugeAus = 0), "„Alle anzeigen“ holt es zurück")
      Pruefe(Bool(ThemaKontrast(Farbe\Werkzeug, Farbe\Leiste) > 1.1), "Werkzeugleiste hat eine andere Farbe als die Ordner")
      Pruefe(SelbsttestWzKlick(@WzHaupt, #WzA_SichernNeu), "Werkzeugleiste zeigt „Neuer Job …“") : SiNeu()
      Pruefe(Bool(ListSize(Einst\Sicherungen()) = 1 And FirstElement(Einst\Sicherungen()) And Einst\Sicherungen()\Name = "quelle" And Einst\Sicherungen()\Quelle = q And Einst\Sicherungen()\Ziel = z), "Vorschlag: aktives Fenster ins andere")
      SiNeu() : Pruefe(Bool(ListSize(Einst\Sicherungen()) = 2), "zweiter Job")
      LastElement(Einst\Sicherungen()) : SiKontext = Einst\Sicherungen()\Id : SiMenue(#MP_SiWeg) : Pruefe(Bool(ListSize(Einst\Sicherungen()) = 1), "Job aus der Liste entfernt")
      FirstElement(Einst\Sicherungen()) : Pruefe(SelbsttestWzKlick(@WzHaupt, #WzA_Sichern, Einst\Sicherungen()\Id), "Klick auf den Job")
      Pruefe(Bool(IsMenu(#M_Werkzeuge) And GetMenuItemText(#M_Werkzeuge, #MP_SiStarten) = "Jetzt sichern" And Not SichGruppeLaeuft(SiKontext)), "öffnet nur sein Menü, startet noch nichts")
      i = SichLaufNr : SiMenue(#MP_SiStarten) : Pruefe(Bool(SichLaufNr = i + 1), "„Jetzt sichern“ startet")      ; bei so wenig Daten kann sie schon fertig sein
    Case 4
      FirstElement(Einst\Sicherungen()) : id = Einst\Sicherungen()\Id : SichStaende(z, id, n())
      Pruefe(Bool(ListSize(n()) = 1 And FindString(SiLetzte, "ist gesichert")), "Sicherung liegt im Ziel: " + SiLetzte)
      Pruefe(Bool(Einst\Sicherungen()\Zuletzt > 0 And SiStandText(@Einst\Sicherungen()) = ""), "Zeile zeigt nur Name und „⋯“, kein Datum")
      Pruefe(Bool(Einst\SicherHinweis = "quelle" And Date() - Einst\SicherHinweisZeit < 60 And SichHinweisDa()), "Hinweis „gesichert“ steht da und bleibt")
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        Pruefe(MacSicher\Sichtbar, "in der Titelleiste")
      CompilerElse
        Pruefe(Bool(GadgetHeight(#G_SicherHinweis) > 12 And GadgetY(#G_SicherHinweis) + GadgetHeight(#G_SicherHinweis) <= WindowHeight(#Fenster) - MenuHeight()), "unten in der Seitenleiste")
      CompilerEndIf
      WzZeichnen() : SelbsttestVsFoto(41)
      SichHinweisEreignis(#PB_EventType_LeftClick) : Pruefe(Bool(Einst\SicherHinweis = "" And Not SichHinweisDa() And Not MacSicher\Sichtbar), "Klick bestätigt: Hinweis ist weg")
      SiLetzte = "" : SiStarten(id)                             ; dieselbe Minute: darf nichts anfassen
    Case 6
      FirstElement(Einst\Sicherungen()) : SichStaende(z, Einst\Sicherungen()\Id, n())
      Pruefe(Bool(ListSize(n()) >= 1 And ListSize(n()) <= 2 And SelbsttestReste(z) = 0), "noch einmal in derselben Minute: nichts verloren, kein Rest (" + SiLetzte + ")")
      Pruefe(Bool(Bool(Einst\SicherHinweis <> "") = Bool(FindString(SiLetzte, "ist gesichert") > 0)), "neuer Hinweis nur nach einer fertigen Sicherung")
      Einst\SicherHinweis = "" : SichHinweisNeu()
      ; Abbrechen: sofort zu sehen, danach geht das Auftragsfenster von selbst zu
      AuftraegeErledigteEntfernen() : AuftraegeFensterOeffnen(#False)
      Protected *ab.Auftrag = AllocateStructure(Auftrag)
      *ab\Art = #Art_Sichern : *ab\Status = #St_Laeuft : *ab\BytesGesamt = 100 : *ab\BytesFertig = 40
      Pruefe(Bool(FindString(AktionKurztext(*ab), "40 %")), "laufende Sicherung zeigt den Stand (" + AktionKurztext(*ab) + ")")
      *ab\Abbrechen = #True : Pruefe(Bool(AktionKurztext(*ab) = "Wird abgebrochen …"), "nach dem Abbrechen steht das sofort da")
      AuftraegeFensterNachAbbruch(*ab) : Pruefe(Bool(IsWindow(#Fenster_Auftraege) <> 0), "das Fenster bleibt, bis der Auftrag wirklich zu Ende ist")
      *ab\Status = #St_Abgebrochen : AuftraegeFensterNachAbbruch(*ab) : Pruefe(Bool(IsWindow(#Fenster_Auftraege) = 0), "danach geht es von selbst zu")
      ; Klick daneben schickt es in den Hintergrund
      AuftraegeFensterOeffnen(#False)
      Pruefe(Bool(Not AuftraegeDaneben(#Fenster, #G_ListeL, #PB_EventType_LeftButtonDown) And IsWindow(#Fenster_Auftraege)), "gerade erst geöffnet: derselbe Klick schließt es nicht")
      AuftragAufUm - 1000
      Pruefe(Bool(Not AuftraegeDaneben(#Fenster, #G_ListeL, #PB_EventType_MouseMove) And Not AuftraegeDaneben(#Fenster_Auftraege, #G_ACanvas, #PB_EventType_LeftButtonDown) And IsWindow(#Fenster_Auftraege)), "Maus bewegen oder Klick im Auftragsfenster: bleibt offen")
      Pruefe(Bool(AuftraegeDaneben(#Fenster, #G_ListeL, #PB_EventType_LeftButtonDown) And Not IsWindow(#Fenster_Auftraege)), "Klick in die Dateiliste: ab in den Hintergrund")
      AuftraegeUmschalten() : Pruefe(Bool(Not IsWindow(#Fenster_Auftraege)), "derselbe Klick auf „Aufträge“ holt es nicht gleich zurück")
      AuftraegeUmschalten() : Pruefe(Bool(IsWindow(#Fenster_Auftraege)), "der nächste schon")
      AuftragAufUm - 1000 : AuftragBleibt = #True
      Pruefe(Bool(Not AuftraegeDaneben(#Fenster, #G_ListeL, #PB_EventType_LeftButtonDown) And IsWindow(#Fenster_Auftraege)), "wegen Problemen aufgegangen: bleibt stehen")
      AuftraegeUmschalten() : Pruefe(Bool(Not IsWindow(#Fenster_Auftraege) And Not AuftragBleibt), "bis man es selbst schließt")
      FreeStructure(*ab)
      FirstElement(Einst\Sicherungen()) : id = Einst\Sicherungen()\Id
      Pruefe(Bool(Left(SiTipp(id), 5) = "✓ " + FormatDate("%dd.", Date())), "beim Darüberfahren steht, wann gesichert wurde: " + ReplaceString(SiTipp(id), #LF$, " | "))
      ; Ein Job mit drei Ordnern, einer davon fehlt gerade
      CreateDirectory(d + "/sich/bilder") : CreateDirectory(d + "/sich/stick") : If CreateFile(0, d + "/sich/bilder/a.jpg") : WriteString(0, "bild") : CloseFile(0) : EndIf
      SiOrdnerHolen(@Einst\Sicherungen(), o()) : SiOrdnerHolen(@Einst\Sicherungen(), fr())
      Pruefe(Bool(SiOrdnerDazu(o(), fr(), d + "/sich/bilder") And SiOrdnerDazu(o(), fr(), d + "/sich/stick") And Not SiOrdnerDazu(o(), fr(), q) And ListSize(o()) = 3), "Ordner dazu, derselbe nicht zweimal")
      SiOrdnerSetzen(@Einst\Sicherungen(), o()) : Einst\Sicherungen()\Name = "Meine Sachen" : CopyStructure(@Einst\Sicherungen(), @alt, SicherJob)
      DeleteDirectory(d + "/sich/stick", "")
      Pruefe(Bool(SiHindernis(@Einst\Sicherungen()) <> "" And SiHindernis(@Einst\Sicherungen(), @alt) = ""), "fehlender Ordner: neu nicht erlaubt, ein vorhandener Job bleibt änderbar")
      FirstElement(o()) : DeleteElement(o()) : SiOrdnerDazu(o(), fr(), q) : LastElement(o()) : Pruefe(Bool(o()\Id = id), "herausgenommen und wieder dazu: behält seine Sicherungen")
      SichTestZeit = Date() + 60 : SiLetzte = "" : SiStarten(id)
    Case 8
      FirstElement(Einst\Sicherungen()) : id = Einst\Sicherungen()\Id
      Pruefe(Bool(FindString(SiLetzte, "nur 2 von 3") And Einst\SicherHinweisTeil = "2 von 3" And SichHinweisDa()), "ein Ordner fehlt, die anderen sind gesichert: " + SiLetzte)
      FirstElement(Einst\Sicherungen()\Weitere()) : SichStaende(z, Einst\Sicherungen()\Weitere()\Id, n())
      Pruefe(Bool(ListSize(n()) = 1 And FirstElement(n()) And StartsWith(n()\Name, "Meine Sachen - bilder ")), "eigenes ZIP je Ordner")
      WzZeichnen() : SelbsttestVsFoto(42)
      FirstElement(Einst\Sicherungen())                        ; das Zeichnen hat die Liste durchlaufen
      LastElement(Einst\Sicherungen()\Weitere()) : DeleteElement(Einst\Sicherungen()\Weitere())
      SichTestZeit = Date() + 120 : SiLetzte = "" : SiStarten(id)
      LockMutex(AuftragMutex) : ForEach AuftragListe() : If SichLaufVon(AuftragListe()) = SichLaufNr : AddElement(alle()) : alle() = AuftragListe() : EndIf : Next : UnlockMutex(AuftragMutex)
      Pruefe(Bool(ListSize(alle()) = 2 And FirstElement(alle()) And FindString(AktionKurztext(alle()), "Sichern 1 von 2")), "Fortschritt nennt den Ordner: " + AktionKurztext(alle()))
    Case 10
      FirstElement(Einst\Sicherungen()) : id = Einst\Sicherungen()\Id
      Pruefe(Bool(FindString(SiLetzte, "alle 2 Ordner") And Einst\SicherHinweisTeil = "" And Einst\SicherHinweis = "Meine Sachen"), "alles da: " + SiLetzte)
      SichStaende(z, id, n()) : i = ListSize(n())
      SichTestZeit = Date() + 180 : SiLetzte = "" : SiStarten(id)
      LockMutex(AuftragMutex) : ForEach AuftragListe() : If SichLaufVon(AuftragListe()) = SichLaufNr : AddElement(alle()) : alle() = AuftragListe() : EndIf : Next : UnlockMutex(AuftragMutex)
      AuftraegeAbbrechen(alle())
      Pruefe(Bool(i = 3 And ListSize(alle()) = 2), "höchstens drei je Ordner (" + Str(i) + ")")
    Case 11                                                    ; abbrechen, bevor der erste Ordner begonnen hat
      FirstElement(Einst\Sicherungen()) : id = Einst\Sicherungen()\Id : SiLetzte = "" : SichTestZeit = Date() + 240
      i = SichGruppeStarten(@Einst\Sicherungen(), 15) : SiLaeufe(Str(SichLaufNr))\Id = id : SiLaeufe(Str(SichLaufNr))\Name = "Meine Sachen" : SiLaeufe(Str(SichLaufNr))\Zahl = i
      SiAendern(id) : Pruefe(Bool(i = 2 And Not IsWindow(#D_Fenster)), "während der Sicherung lässt sich der Job nicht ändern")
      LockMutex(AuftragMutex) : ForEach AuftragListe() : If SichLaufVon(AuftragListe()) = SichLaufNr : AddElement(alle()) : alle() = AuftragListe() : EndIf : Next : UnlockMutex(AuftragMutex)
      AuftraegeAbbrechen(alle()) : Pruefe(Bool(FindString(SiLetzte, "abgebrochen") And MapSize(SiLaeufe()) = 0), "vor dem Beginn abgebrochen: " + SiLetzte)
    Case 12
      FirstElement(Einst\Sicherungen()) : id = Einst\Sicherungen()\Id
      Pruefe(Bool(Not SichGruppeLaeuft(id) And MapSize(SiLaeufe()) = 0 And FindString(SiLetzte, "Meine Sachen")), "Abbrechen beendet den ganzen Job: " + SiLetzte)
      Pruefe(Bool(SelbsttestReste(z) = 0), "kein Rest am Ziel")
      Pruefe(Bool(FindString(SiTipp(id), "quelle: ✓ ") And FindString(SiTipp(id), #LF$ + "bilder: ✓ ")), "Hinweis nennt jeden Ordner: " + ReplaceString(SiTipp(id), #LF$, " | "))
      SichTestZeit = 0 : Einst\SicherHinweis = "" : Einst\SicherHinweisTeil = "" : SichHinweisNeu()
      SiAendern(id)                                           ; echtes Fenster, die nächsten Schritte laufen in seiner Schleife
    Case 13
      Pruefe(Bool(IsWindow(#D_Fenster) And IsGadget(#SG_Ordner) And CountGadgetItems(#SG_Ordner) = 2 And GetGadgetText(#D_Eingabe) = "Meine Sachen"), "„Ändern …“ zeigt Name und beide Ordner")
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        If GetEnvironmentVariable("SIMPLINC_PB_VORSCHAU_FOTO") <> "" And IsWindow(#D_Fenster) : MacJetztAnzeigen(#D_Fenster) : MacFensterFoto(#D_Fenster, GetEnvironmentVariable("SIMPLINC_PB_VORSCHAU_FOTO") + "-job.png") : EndIf
      CompilerEndIf
      If IsGadget(#SG_Ordner) : SetGadgetState(#SG_Ordner, 0) : PostEvent(#PB_Event_Gadget, #D_Fenster, #SG_OrdnerWeg) : EndIf
    Case 14
      If IsGadget(#SG_Ordner) : Pruefe(Bool(CountGadgetItems(#SG_Ordner) = 1), "„Entfernen“ nimmt den gewählten Ordner heraus") : PostEvent(#PB_Event_Gadget, #D_Fenster, #D_Ok) : EndIf
    Case 15
      FirstElement(Einst\Sicherungen())
      Pruefe(Bool(Not IsWindow(#D_Fenster) And ListSize(Einst\Sicherungen()\Weitere()) = 0 And PfadName(Einst\Sicherungen()\Quelle) = "bilder"), "übernommen: ein Ordner bleibt")
      SichStaende(z, Einst\Sicherungen()\Id, n()) : Pruefe(Bool(ListSize(n()) >= 2), "und er kennt seine Sicherungen weiter (" + Str(ListSize(n())) + ")")
      ClearList(Einst\Sicherungen()) : WzSchliessen() : Gehe(ZielSeite(Aktiv), d) : Gehe(Aktiv, d)
  EndSelect
EndProcedure

Procedure SelbsttestUmwandeln(schritt.i, d.s)
  Protected o.s = d + "/umw", i, *l.Liste = @Seite(Aktiv), *a.Auftrag, b.i, h.i, w.UwOptionen, t.s
  Static *lauf.Auftrag, film
  Select schritt
    Case 1
      CreateDirectory(o)
      i = CreateImage(#PB_Any, 2400, 1200, 24, RGB(200, 60, 40)) : SaveImage(i, o + "/foto.png", #PB_ImagePlugin_PNG) : FreeImage(i)
      i = CreateFile(#PB_Any, o + "/kaputt.jpg") : WriteString(i, "kein Bild") : CloseFile(i)
      i = CreateFile(#PB_Any, o + "/text.txt") : CloseFile(i)
      film = UwFilmBereit()
      If film
        i = RunProgram(UwProgramm("ffmpeg"), "-nostdin -v error -f lavfi -i testsrc2=s=1920x1080:r=25:d=2 -f lavfi -i sine=d=2 -c:v libx264 -preset ultrafast -c:a ac3 -ac 6 " + PfadArg(o + "/clip.mkv"), "", #PB_Program_Open | #PB_Program_Hide)
        If i : WaitProgram(i, 20000) : CloseProgram(i) : EndIf
      Else                                                  ; ohne ffmpeg: Das Fenster muss die Installation anbieten
        i = CreateFile(#PB_Any, o + "/clip.mkv") : WriteString(i, "x") : CloseFile(i)
      EndIf
      Gehe(Aktiv, o)
    Case 3
      For i = 0 To *l\Anzahl - 1 : If *l\Zeile(i)\Name = "text.txt" : *l\Cursor = i : EndIf : Next
      UwKnopfPflegen() : Pruefe(Bool(Knoepfe(Str(#G_Umwandeln))\Gesperrt And GadgetWidth(#G_Umwandeln) > 20), "Knopf „Umwandeln“ ist da und bei Text gesperrt")
      Pruefe(Bool(#G_Umwandeln > #G_Stop And #G_Umwandeln < #G_WzKnopf), "Knopf reagiert nur auf Klicks")
      Pruefe(Bool(GadgetY(#G_Umwandeln) + GadgetHeight(#G_Umwandeln) <= WindowHeight(#Fenster) - MenuHeight() And GadgetX(#G_Umwandeln) + GadgetWidth(#G_Umwandeln) <= WindowWidth(#Fenster)), "und liegt im Fenster")
      For i = 0 To *l\Anzahl - 1 : If *l\Zeile(i)\Typ <> #Typ_Hoch And *l\Zeile(i)\Typ <> #Typ_Ordner : *l\Korb(ListeEintragPfad(*l, @*l\Zeile(i))) = 1 : EndIf : Next
      UwKnopfPflegen() : Pruefe(Bool(Not Knoepfe(Str(#G_Umwandeln))\Gesperrt), "mit markierten Bildern aktiv")
      Einst\UwKnopf = #False : Anordnen() : Pruefe(Bool(IsGadget(#G_Umwandeln) And GadgetWidth(#G_Umwandeln) > 0), "Knopf abschaltbar") : Einst\UwKnopf = #True : Anordnen()
      Einst\UwWahl = "" : UwAntwort = "" : ListeZeichnen(*l)
      AktionUmwandeln()                                     ; echtes Fenster, die nächsten Schritte laufen in seiner Schleife
    Case 6
      Pruefe(Bool(IsWindow(#D_Fenster) And IsGadget(#UG_Liste) And CountGadgetItems(#UG_Liste) = 3), "Fenster zeigt nur Bilder und Videos")
      If IsGadget(#UG_Liste)
        For i = 0 To CountGadgetItems(#UG_Liste) - 1 : t + GetGadgetItemText(#UG_Liste, i, 0) + "|" + GetGadgetItemText(#UG_Liste, i, 1) + "|" + GetGadgetItemText(#UG_Liste, i, 2) + #LF$ : Next
        Pruefe(Bool(FindString(t, "foto.png|2400×1200 · PNG|2400×1200 · JPG") And FindString(t, "kaputt.jpg|nicht lesbar|wird übersprungen")), "je Datei steht da, was sie ist und was daraus wird")
        If Not film : Pruefe(Bool(FindString(t, "clip.mkv||braucht ffmpeg") And FindString(GetGadgetText(#D_Hinweis), "fehlt") And UwInstallBefehl() <> ""), "ohne ffmpeg: Hinweis und Installation: " + UwInstallBefehl()) : EndIf
        If film : Pruefe(Bool(FindString(t, "Dolby Digital 5.1|Bild bleibt, Ton Stereo") Or FindString(t, "Dolby Digital 5.1|1920×1080 · Stereo")), "auch bei Videos: " + StringField(t, 1, #LF$)) : EndIf
        SetGadgetState(#UG_BildGroesse, 1) : PostEvent(#PB_Event_Gadget, #D_Fenster, #UG_BildGroesse)
        SetGadgetState(#UG_FilmHoehe, 2) : PostEvent(#PB_Event_Gadget, #D_Fenster, #UG_FilmHoehe)
      EndIf
    Case 7
      If IsGadget(#UG_Liste)
        CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
          If GetEnvironmentVariable("SIMPLINC_PB_VORSCHAU_FOTO") <> "" : MacJetztAnzeigen(#D_Fenster) : MacFensterFoto(#D_Fenster, GetEnvironmentVariable("SIMPLINC_PB_VORSCHAU_FOTO") + "-uw.png") : EndIf
        CompilerEndIf
        For i = 0 To CountGadgetItems(#UG_Liste) - 1 : t + GetGadgetItemText(#UG_Liste, i, 2) + "|" : Next
        Pruefe(Bool(FindString(t, "1920×960 · JPG") And (Not film Or FindString(t, "854×480 · Stereo"))), "Größe gewählt, Liste rechnet neu: " + t)
        PostEvent(#PB_Event_Gadget, #D_Fenster, #D_Ok)
      EndIf
    Case 8
      LockMutex(AuftragMutex) : LastElement(AuftragListe()) : *lauf = AuftragListe() : UnlockMutex(AuftragMutex)
      UwOptionenLesen(Einst\UwWahl, @w)
      Pruefe(Bool(*lauf\Art = #Art_Umwandeln And MapSize(*l\Korb()) = 0 And w\BildKante = 1920 And w\FilmHoehe = 480), "Auftrag läuft, Wahl gemerkt")
    Case 9 To 40
      If *lauf And (*lauf\Status = #St_Laeuft Or *lauf\Status = #St_Wartet) And schritt < 40 : ProcedureReturn : EndIf
      If *lauf = 0 : ProcedureReturn : EndIf
      t = *lauf\ZielOrdner
      Pruefe(Bool(BildMasse(t + "/foto.jpg", @b, @h) And b = 1920 And h = 960), "Bild umgewandelt")
      If film : Pruefe(Bool(FileSize(t + "/clip.mp4") > 1000), "Video umgewandelt") : EndIf
      Pruefe(Bool(*lauf\Status = #St_Fehler And *lauf\DateienFertig = 1 + film And ListSize(*lauf\Probleme()) = 1), "kaputtes Bild gemeldet, der Rest ist fertig")
      Pruefe(Bool(FileSize(o + "/foto.png") > 0), "Original bleibt")
      *lauf = 0
  EndSelect
EndProcedure

Global SelbsttestKorbOrdner.s
Procedure.i SelbsttestKorb(pfad.s)                         ; nie der echte Papierkorb
  ProcedureReturn Bool(SysUmbenennenOhneUeberschreiben(pfad, SelbsttestKorbOrdner + "/" + PfadName(pfad)) = 0)
EndProcedure

Procedure SelbsttestVglDatei(pfad.s, inhalt.s, alt.i)
  Protected f = CreateFile(#PB_Any, pfad) : WriteString(f, inhalt) : CloseFile(f) : SetFileDate(pfad, #PB_Date_Modified, Date(2024, 5, 5, 12, 0, 0) - alt)
EndProcedure

Procedure SelbsttestVergleichen(schritt.i, d.s)
  Protected o.s = d + "/vgl", i, t.s, haken.s
  Static phase, start, *lauf.Auftrag
  If schritt = 1
    CreateDirectory(o) : CreateDirectory(o + "/a") : CreateDirectory(o + "/b") : CreateDirectory(o + "/korb") : SelbsttestKorbOrdner = o + "/korb"
    SelbsttestVglDatei(o + "/a/fehlt.txt", "1", 0) : SelbsttestVglDatei(o + "/a/neu.txt", "neu", 0) : SelbsttestVglDatei(o + "/b/neu.txt", "alt", 9000)
    SelbsttestVglDatei(o + "/a/alt.txt", "x", 9000) : SelbsttestVglDatei(o + "/b/alt.txt", "y", 0) : SelbsttestVglDatei(o + "/b/weg.txt", "w", 0)
    Gehe(Aktiv, o + "/a") : Gehe(ZielSeite(Aktiv), o + "/b") : phase = 0
  ElseIf schritt = 3
    Pruefe(Bool(Not ZielUnklar()), "zwei Fenster, Vergleichsziel ist klar") : start = VgStart : AuftragTestKorb = @SelbsttestKorb()
    AktionVergleichen()                                     ; echtes Fenster, die nächsten Schritte laufen in seiner Schleife
  ElseIf schritt > 3 And phase = 0
    If (Not IsWindow(#D_Fenster) Or Not IsGadget(#VF_Liste) Or CountGadgetItems(#VF_Liste) = 0) And schritt < 20 : ProcedureReturn : EndIf
    phase = 1
    If Not IsGadget(#VF_Liste) : Pruefe(#False, "Vergleichsfenster öffnet sich") : ProcedureReturn : EndIf
    For i = 0 To CountGadgetItems(#VF_Liste) - 1 : t + GetGadgetItemText(#VF_Liste, i, 0) + "=" + GetGadgetItemText(#VF_Liste, i, 1) + "=" + GetGadgetItemText(#VF_Liste, i, 4) + "|" : Next
    Pruefe(Bool(FindString(t, "fehlt.txt=fehlt drüben=wird kopiert|") And FindString(t, "neu.txt=hier neuer=wird ersetzt|") And FindString(t, "alt.txt=drüben neuer=bleibt|") And FindString(t, "weg.txt=nur drüben=bleibt|")), "Vergleich: " + t)
    SetGadgetState(#VF_NurB, 2) : PostEvent(#PB_Event_Gadget, #D_Fenster, #VF_NurB)
    For i = 0 To CountGadgetItems(#VF_Liste) - 1 : If GetGadgetItemText(#VF_Liste, i, 0) = "alt.txt" : SetGadgetItemState(#VF_Liste, i, #PB_ListIcon_Checked) : EndIf : Next
  ElseIf phase = 1
    phase = 2 : PostEvent(#PB_Event_Gadget, #D_Fenster, #VF_Liste)
  ElseIf phase = 2
    phase = 3 : If Not IsGadget(#VF_Liste) : ProcedureReturn : EndIf
    For i = 0 To CountGadgetItems(#VF_Liste) - 1 : If GetGadgetItemState(#VF_Liste, i) & #PB_ListIcon_Checked : haken + GetGadgetItemText(#VF_Liste, i, 0) + "|" : EndIf : t + GetGadgetItemText(#VF_Liste, i, 0) + "=" + GetGadgetItemText(#VF_Liste, i, 4) + "|" : Next
    Pruefe(Bool(FindString(t, "weg.txt=in den Papierkorb") And FindString(haken, "weg.txt") And Not FindString(haken, "alt.txt") And FindString(t, "alt.txt=bleibt")), "drüben Neueres lässt sich nicht anhaken, „nur drüben“ in den Papierkorb: " + haken)
    Pruefe(Bool(FindString(GetGadgetText(#VF_Bilanz), "1 kopieren, 1 ersetzen") And FindString(GetGadgetText(#VF_Bilanz), "1 drüben in den Papierkorb")), "Zusammenfassung: " + GetGadgetText(#VF_Bilanz))
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
      If GetEnvironmentVariable("SIMPLINC_PB_VORSCHAU_FOTO") <> "" : MacJetztAnzeigen(#D_Fenster) : MacFensterFoto(#D_Fenster, GetEnvironmentVariable("SIMPLINC_PB_VORSCHAU_FOTO") + "-vgl.png") : EndIf
    CompilerEndIf
    PostEvent(#PB_Event_Gadget, #D_Fenster, #D_Ok)
  ElseIf phase = 3
    If VgStart = start : If schritt >= 28 : phase = 5 : Pruefe(#False, "„Angleichen“ legt einen Auftrag an") : EndIf : ProcedureReturn : EndIf
    LockMutex(AuftragMutex) : LastElement(AuftragListe()) : *lauf = AuftragListe() : UnlockMutex(AuftragMutex) : phase = 4
  ElseIf phase = 4
    If (*lauf\Status = #St_Laeuft Or *lauf\Status = #St_Wartet) And schritt < 28 : ProcedureReturn : EndIf
    phase = 5 : AuftragTestKorb = 0
    Pruefe(Bool(*lauf\Status = #St_Fertig And FileSize(o + "/b/fehlt.txt") = 1 And FileSize(o + "/b/weg.txt") = -1 And FileSize(o + "/korb/weg.txt") = 1 And FileSize(o + "/korb/neu.txt") = 3), "angeglichen, Ersetztes und Gelöschtes liegt im Papierkorb")
    Pruefe(Bool(FileFingerprint(o + "/a/neu.txt", #PB_Cipher_CRC32) = FileFingerprint(o + "/b/neu.txt", #PB_Cipher_CRC32) And FileFingerprint(o + "/a/alt.txt", #PB_Cipher_CRC32) <> FileFingerprint(o + "/b/alt.txt", #PB_Cipher_CRC32)), "Neueres übernommen, drüben Neueres unberührt")
  EndIf
EndProcedure

Procedure SelbsttestWerkzeuge(schritt.i, d.s)
  Protected i, t.s, w.LastWerte, ok, NewList p.Programm(), v.s
  Static alt.s
  Select schritt
    Case 1
      Einst\ZeigeSeitenleiste = #True : Anordnen()
      Pruefe(Bool(GadgetY(#G_WzKnopf) >= GadgetY(#G_Leiste) + GadgetHeight(#G_Leiste) And GadgetY(#G_WzKnopf) + GadgetHeight(#G_WzKnopf) <= GadgetY(#G_Filter)), "Knopf „Werkzeuge“ sitzt zwischen Leiste und Filter")
      PrgSuchen(p()) : ok = 0
      ForEach p() : If p()\Name = "" Or Not PrgBrauchbar(p()\Pfad) : ok + 1 : v + p()\Pfad + " " : EndIf : Next
      Pruefe(Bool(ListSize(p()) > 2 And ok = 0), Str(ListSize(p())) + " installierte Programme gefunden, alle startbar " + v)
      If FirstElement(p()) : alt = p()\Pfad : VkDazu(Einst\Programme(), #VK_SYSTEM$, p()\Name, alt) : EndIf
      VkDazu(Einst\Programme(), #VK_SYSTEM$, "Weg", d + "/gibtesnicht") : VkDazu(Einst\Programme(), "anderes", "Fremd", "/fremd")
      WzOeffnen(#Wz_Liste)
    Case 2
      Pruefe(Bool(GadgetWidth(#G_Werkzeuge) = GadgetX(#G_LeisteGriff) And GadgetWidth(#G_Werkzeuge) >= 200 And SelbsttestFokus(#G_Werkzeuge)), "Werkzeugleiste überdeckt die Seitenleiste und bekommt die Tasten")
      t = "" : ForEach WzHaupt\Feld() : If WzHaupt\Feld()\Aktion = #WzA_Programm : t + WzHaupt\Feld()\Wert + "|" : EndIf : Next
      Pruefe(Bool(t = alt + "|" And ListSize(Einst\Programme()) = 3 And FindString(Meldung, "„Weg“")), "fehlendes Programm ausgeblendet, einmal gemeldet, nichts gelöscht")
      WzZeichnen() : SelbsttestVsFoto(31)
      SelbsttestWzKlick(@WzHaupt, #WzA_Rechner)
      For i = 1 To 9 : SelbsttestWzKlick(@WzHaupt, #WzA_Taste, Mid("12+3*4,5=", i, 1)) : Next
      Pruefe(Bool(RechnerAnzeige(@WzRechnen) = "25,5" And WzHaupt\Modus = #Wz_Rechner), "Taschenrechner in der Leiste: 12+3×4,5 = " + RechnerAnzeige(@WzRechnen))
      SelbsttestVsFoto(32)
    Case 3
      SelbsttestWzKlick(@WzHaupt, #WzA_EigenesFenster)
      Pruefe(Bool(IsWindow(#Fenster_Rechner) And WzHaupt\Modus = 0 And GadgetWidth(#G_Leiste) > 100), "Taschenrechner im eigenen Fenster, Seitenleiste ist zurück")
      WzTaste("+") : WzTaste("1") : WzTaste("=")
      Pruefe(Bool(RechnerAnzeige(@WzRechnen) = "26,5" And ListSize(WzRechner\Feld()) = 22), "rechnet dort mit demselben Stand weiter")
      SelbsttestVsFoto(36, #Fenster_Rechner)
      SelbsttestWzKlick(@WzRechner, #WzA_EigenesFenster)
      Pruefe(Bool(Not IsWindow(#Fenster_Rechner) And WzHaupt\Modus = #Wz_Rechner And RechnerAnzeige(@WzRechnen) = "26,5"), "Einrasten: wieder in der Seitenleiste, Ergebnis bleibt")
      SelbsttestWzKlick(@WzHaupt, #WzA_EigenesFenster) : WzRechnerSchliessen()
      Pruefe(Bool(Not IsWindow(#Fenster_Rechner)), "und lässt sich schließen")
    Case 4
      Einst\LastAnzeige = #True : Anordnen() : LastMessen(@w) : Delay(120) : LastTakt()
      If Not MacFensterZuSehen(#Fenster) : LastMessen(@LastStand) : EndIf     ; verdeckt misst die App absichtlich nicht
      For i = 1 To 15 : If LastStand\Cpu >= 0 : Break : EndIf : Delay(120) : LastMessen(@LastStand) : Next      ; macOS hält die Werte bis zu 0,85 s fest (die App misst alle 2 s)
      Pruefe(Bool(LastStand\Cpu >= 0 And LastStand\Gesamt > 1 << 30 And LastStand\Belegt > 1 << 28 And LastStand\Belegt < LastStand\Gesamt), "Auslastung: " + ReplaceString(LastHinweis(@LastStand), #LF$, " · "))
      CompilerIf #PB_Compiler_OS = #PB_OS_Linux
        Pruefe(Bool(GadgetY(#G_Last) + GadgetHeight(#G_Last) = GadgetY(#G_LeisteGriff) + GadgetHeight(#G_LeisteGriff)), "Ampel steht unten in der Seitenleiste")
      CompilerElse
        LastDa = #True : LastZeichnen() : LastZeigen()
        Pruefe(Bool(MacLast\Sichtbar), "Ampel steht in der Titelleiste")
        Protected o.NSPoint, p1.NSPoint, p2.NSPoint
        Einst\SicherHinweis = "Probe" : Einst\SicherHinweisZeit = Date() : SichHinweisZeigen() : MacJetztAnzeigen(#Fenster)
        CocoaMessage(@p1, MacSicher\Wrap, "convertPoint:@", @o, "toView:", 0) : CocoaMessage(@p2, MacLast\Wrap, "convertPoint:@", @o, "toView:", 0)
        Pruefe(Bool(MacSicher\Sichtbar And p1\x > 100 And p1\x + MacSicher\Breite <= p2\x), "Hinweis „gesichert“ steht links neben der Ampel (" + Str(p1\x) + " vor " + Str(p2\x) + ")")
      CompilerEndIf
      SelbsttestVsFoto(33)
      Einst\LastAnzeige = #False : Anordnen() : LastTakt()
      Pruefe(Bool(Not MacLast\Sichtbar), "und verschwindet beim Abschalten")
      Einst\SicherHinweis = "" : SichHinweisNeu()
    Case 5
      Einst\Werkzeuge = #False : Anordnen() : i = GadgetHeight(#G_Leiste) : WzOeffnen(#Wz_Liste)
      Pruefe(Bool(WzHaupt\Modus = 0 And FindString(Meldung, "ausgeschaltet")), "Werkzeuge abgeschaltet")
      Einst\Werkzeuge = #True : Anordnen()
      Pruefe(Bool(GadgetHeight(#G_Leiste) < i), "der Knopf macht der Leiste wieder Platz")
      Einst\ZeigeSeitenleiste = #False : WzMenue(#MP_Werkzeuge)
      Pruefe(Bool(GadgetWidth(#G_Werkzeuge) >= 200 And GadgetX(#G_ListeL) >= 200), "auch ohne Seitenleiste über das Menü erreichbar")
      WzMenue(#MP_Werkzeuge) : Pruefe(Bool(GadgetX(#G_ListeL) < 20), "danach ist der Platz wieder frei")
      Einst\ZeigeSeitenleiste = #True : ClearList(Einst\Programme()) : Anordnen()
  EndSelect
EndProcedure

; Internet-Schnellwahl gegen den eigenen Testserver (tests/web_server.py, Adresse in SIMPLINC_PB_WEBPROBE)
Procedure SelbsttestSeite(name.s, adresse.s) : AddElement(Einst\Webseiten()) : Einst\Webseiten()\Name = name : Einst\Webseiten()\Adresse = adresse : EndProcedure
Procedure SelbsttestInternet(schritt.i, d.s)
  Static phase, seit
  Protected u.s = GetEnvironmentVariable("SIMPLINC_PB_WEBPROBE"), n, t.s, da, ja, ziel.s
  If phase < 0 Or u = "" : If schritt = 1 And u = "" : PrintN("  übersprungen: Internetseiten (kein Testserver)") : EndIf : ProcedureReturn : EndIf
  If InOffen() : InTakt() : EndIf
  ziel = StringField("|Startseite|Seite zwei|Startseite|Startseite|Startseite||||Startseite", phase + 1, "|") : da = Bool(ziel = "" Or (InStand\Titel = ziel And Not InStand\Laedt))
  If phase = 6 : da = InLeer : EndIf
  If phase = 10 : da = Bool(InRestAb = 0) : EndIf
  If Not da
    seit + 1 : If seit > 25 : Pruefe(#False, "Internet: Schritt " + Str(phase) + " kommt nicht an (" + InStand\Titel + " " + InFehler() + ")") : phase = -1 : InSchliessen() : ClearList(Einst\Webseiten()) : EndIf
    ProcedureReturn
  EndIf
  seit = 0 : phase + 1
  Select phase
    Case 1
      InNurMerken = #True : Einst\InternetFenster = #False
      SelbsttestSeite("Nachrichten", u + "/") : SelbsttestSeite("", u + "/zwei") : SelbsttestSeite("Kaputt", "127.0.0.1:59998")
      WzOeffnen(#Wz_Liste) : WzZeichnen()
      ForEach WzHaupt\Feld() : If WzHaupt\Feld()\Aktion = #WzA_Seite : n + 1 : EndIf : Next
      Pruefe(Bool(n = 3 And InSeiteName(1) = "127.0.0.1"), "drei Seiten in der Werkzeugleiste, ohne Namen steht dort der Rechner")
      WzAktionAusfuehren(@WzHaupt, #WzA_Seite, "0")
    Case 2
      ja = WaHatFokus()
      Pruefe(Bool(InImHaupt() And HauptBelegt() And ja And GadgetWidth(InFlaeche) > 300), "Seite steht über den Dateifenstern und hat die Tastatur")
      n = Bool(VerdecktSperre(#MP_Suchen) And VerdecktSperre(#MP_Umwandeln) And VerdecktSperre(#MP_VorDrucken) And VerdecktSperre(#MP_Papierkorb) And VerdecktSperre(#MP_Kopieren) And VerdecktSperre(#MP_FilterReturn))
      Pruefe(Bool(n And Not VerdecktSperre(#MP_Einstellungen) And Not VerdecktSperre(#MP_InSeite) And InImHaupt()), "Dateiaktionen sind gesperrt, solange die Listen verdeckt sind")
      SelbsttestVsFoto(40, #Fenster)
      InKnopfDruecken(#In_Browser) : Pruefe(Bool(InGemerkt = u + "/"), "„Im Browser“ gibt die gezeigte Adresse weiter: " + InGemerkt)
      InKnopfDruecken(#In_Seite1)
    Case 3
      Pruefe(Bool(InNr = 1 And InKnopfAn(#In_Zurueck) And WindowWidth(#Fenster) > 0), "Knopf im Kopf wechselt die Seite")
      InKnopfDruecken(#In_Zurueck)
    Case 4
      Pruefe(Bool(InNr = 0), "nach „Zurück“ ist wieder der erste Knopf hervorgehoben")
      InKnopfDruecken(#In_Fenster)
      Pruefe(Bool(InArt = 2 And IsWindow(#Fenster_Internet) And Not HauptBelegt() And GadgetWidth(#G_ListeL) > 50 And InStand\Titel = "Startseite" And InKnopfAn(#In_Vor)), "eigenes Fenster: Seite zieht um, ohne neu zu laden, die Dateien sind wieder da")
    Case 5
      SelbsttestVsFoto(41, #Fenster_Internet)
      InKnopfDruecken(#In_Fenster) : Pruefe(Bool(InImHaupt() And Not IsWindow(#Fenster_Internet) And InStand\Titel = "Startseite" And InKnopfAn(#In_Vor)), "und wieder zurück ins Hauptfenster")
    Case 6
      InKnopfDruecken(#In_Seite2)
    Case 7
      t = InFehler() : Pruefe(Bool(t <> "" And InAdresse() = "http://127.0.0.1:59998/"), "nicht erreichbar: Grund und Adresse statt leerer Fläche (" + t + " " + InAdresse() + ")")
      SelbsttestVsFoto(42, #Fenster)
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS : n = Bool(CocoaMessage(0, WindowID(#Fenster), "firstResponder") = GadgetID(#G_InLeer)) : CompilerElse : n = Bool(GetActiveGadget() = #G_InLeer) : CompilerEndIf
      Pruefe(n, "steht nur ein Hinweis da, gehen Tasten nicht an die verdeckte Liste")
      InKnopfDruecken(#In_Zurueck) : InTakt() : Pruefe(Bool(InLeer = #False And InStand\Titel = "Startseite"), "Zurück führt zur Seite davor")
      Pruefe(Bool(VerdecktSperre(#MP_Aktualisieren) And InArt = 1), "Aktualisieren gilt der Seite, nicht den verdeckten Listen")
      BrOeffnen() : Pruefe(Bool(InArt = 0 And WaSicht = 0 And BrImHaupt() And VerdecktSperre(#MP_Umwandeln)), "ein Brief löst die Seite ab, auch dort sind Dateiaktionen gesperrt")
    Case 8
      BrGeaendert = #False : BrSchliessen() : WzOeffnen(#Wz_Liste)
      ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 700, 620) : Anordnen()
    Case 9
      InOeffnen(0)
    Case 10
      Pruefe(Bool(InKurz And InF(#In_Zu)\X + InF(#In_Zu)\B <= GadgetWidth(#G_InKopf) And InF(#In_Seite2)\X + InF(#In_Seite2)\B <= GadgetWidth(#G_InKopf)), "schmales Fenster: alle Knöpfe bleiben erreichbar")
      SelbsttestVsFoto(43, #Fenster)
      InSchliessen() : ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 1100, 700) : Anordnen()
      Pruefe(Bool(InArt = 0 And WaSicht = 0 And Not HauptBelegt() And GadgetWidth(#G_ListeL) > 50), "Schließen gibt die Seite frei, die Dateien sind wieder da")
      Pruefe(Bool(InRestAb > 0), "der letzte Rest von WebKit ist zum Beenden vorgemerkt")
    Case 11
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS : n = Bool(WaVorrat Or WaSpeicher) : CompilerElse : n = Bool(WaUmgebung <> 0) : CompilerEndIf
      Pruefe(Bool(n = 0 And WaSicht = 0), "eine Sekunde später läuft nichts mehr im Hintergrund")
      ClearList(Einst\Webseiten()) : WzSchliessen() : phase = -1
  EndSelect
EndProcedure

; --- Optimierer: alles in einem Wegwerf-Ordner, Papierkorb und Befehle sind Attrappen -------------------------------------
Global SelbsttestBefehle.s
Procedure.i SelbsttestOpKorb(pfad.s)
  CreateDirectory(PfadEltern(SelbsttestOrdner) + "/korb")
  ProcedureReturn RenameFile(pfad, PfadEltern(SelbsttestOrdner) + "/korb/" + PfadName(pfad))
EndProcedure
Procedure.i SelbsttestOpKorbVoll(pfad.s) : ProcedureReturn #False : EndProcedure
Procedure SelbsttestLauf(programm.s, args.s, *l.EnLauf)
  SelbsttestBefehle + programm + " " + args + #LF$ : *l\Code = 0
  If FindString(args, "flatpak list") : *l\Aus = "org.probe.Da" + #TAB$ + "Probe" + #TAB$ + "1,5 MB" + #TAB$ + "user" + #LF$ : EndIf
EndProcedure
Procedure SelbsttestLege(pfad.s, text.s)
  Protected i, p.s, f
  For i = 2 To CountString(pfad, "/") : p = Left(pfad, FindString(pfad, StringField(pfad, i + 1, "/"), Len(p) + 2) - 2) : CreateDirectory(p) : Next
  f = CreateFile(#PB_Any, pfad, #PB_UTF8) : If f : WriteString(f, text, #PB_UTF8) : CloseFile(f) : EndIf
EndProcedure
Procedure.i SelbsttestOpZeile(art.i, name.s)
  ForEach OpZeile()
    If OpZeile()\Art <> art : Continue : EndIf
    If art = #OpZ_Gruppe And OpTitel(OpZeile()\Nr) = name : ProcedureReturn ListIndex(OpZeile()) : EndIf
    If art = #OpZ_Eintrag And SelectElement(OpSicht(), OpZeile()\Nr) And OpSicht()\Name = name : ProcedureReturn ListIndex(OpZeile()) : EndIf
  Next
  ProcedureReturn -1
EndProcedure
Procedure SelbsttestOpKlick(z.i, x.i) : If SelectElement(OpZeile(), z) : OpKlick(x, OpKopfH + OpZeile()\Y - OpOben + 12) : EndIf : EndProcedure

Procedure SelbsttestOptimierer(schritt.i, d.s)
  Static h.s, cache.s, reste.s, sammel.s
  Protected mac = Bool(#PB_Compiler_OS = #PB_OS_MacOS), i, k, n, b, x, y, t.s, ueber, an, s.q, sAn.q, NewList w.s()
  Select schritt
    Case 1
      h = PfadEltern(d) + "/heim" : cache = h + IIfS(mac, "/Library/Caches", "/.cache") : reste = h + IIfS(mac, "/Library/Application Support/com.weg.programm", "/.var/app/com.weg.programm")
      SelbsttestLege(cache + "/Altprogramm/unter/größe 1.tmp", "alt") : SelbsttestLege(cache + "/Zweites/a.tmp", "zwei") : SelbsttestLege(cache + "/pip/x/y.whl", "rad") : SelbsttestLege(cache + "/Google/wichtig", "nein")
      SelbsttestLege(cache + "/MitDatenbank/cache.db", "nein") : SelbsttestLege(h + "/temp/lose.tmp", "lose") : SelbsttestLege(reste + "/daten/spielstand", "merken") : SelbsttestLege(h + "/.local/share/flatpak/app/org.probe.Da/x", "")
      SelbsttestLege(IIfS(mac, cache + "/com.weg.programm", reste + "/cache") + "/bild", "weg")
      SelbsttestLege(h + "/Applications/Probe.app/Contents/Info.plist", ~"<?xml version=\"1.0\"?><plist version=\"1.0\"><dict><key>CFBundleIdentifier</key><string>de.probe.test</string></dict></plist>")
      OpHeim = h : OpTestVor = 40 * 86400 : ArTestKorb = @SelbsttestOpKorb() : EnTestLauf = @SelbsttestLauf() : OpTestAntwort = 1 : ClearList(Einst\OptimiererWahl())
      WzOeffnen(#Wz_Liste) : WzZeichnen() : Pruefe(SelbsttestWzKlick(@WzHaupt, #WzA_Optimierer), "Optimierer steht in der Werkzeugleiste")
      Pruefe(Bool(OpOffen() And HauptBelegt() And OpLaeuft = #Op_Suchen), "öffnet über den Dateifenstern und sucht")
    Case 2
      For i = 0 To #Ar_Gruppen - 1 : OpAuf(i) = #True : Next : OpMalen()
      t = "" : ForEach OpSicht() : t + OpKuerzel(OpSicht()\Gruppe) + ":" + OpSicht()\Name + IIfS(OpSicht()\An, "+", "-") + "|" : Next
      Pruefe(Bool(FindString(t, "zwischen:Altprogramm+") And FindString(t, "zwischen:Zweites+") And FindString(t, "temp:Einzelne Dateien+") And FindString(t, "entwickler:pip-") And FindString(t, "reste:com.weg.programm+") And FindString(t, "daten:com.weg.programm-")), "gefunden und richtig angehakt (" + t + ")")
      Pruefe(Bool(FindString(t, "Google") = 0 And FindString(t, "MitDatenbank") = 0), "Browser und Ordner mit Datenbank kommen nicht vor")
      Pruefe(Bool(VerdecktSperre(#MP_Papierkorb) And Not VerdecktSperre(#MP_Einstellungen) And OpOffen()), "Dateiaktionen sind gesperrt, solange die Listen verdeckt sind")
      i = SelbsttestOpZeile(#OpZ_Eintrag, "Zweites") : SelbsttestOpKlick(i, 200)
      Pruefe(Bool(Not OpWahl(#Ar_Zwischen, "Zweites") And OpWahl(#Ar_Zwischen, "Altprogramm")), "Haken weg wird gemerkt")
      i = SelbsttestOpZeile(#OpZ_Gruppe, OpTitel(#Ar_Zwischen)) : SelbsttestOpKlick(i, 20) : n = OpSumme(#Ar_Zwischen, @an, @s, @sAn)
      Pruefe(Bool(an = n And ListSize(Einst\OptimiererWahl()) = 0), "Haken an der Gruppe wählt alles")
      i = SelbsttestOpZeile(#OpZ_Gruppe, OpTitel(#Ar_Zwischen)) : SelbsttestOpKlick(i, 20) : n = OpSumme(#Ar_Zwischen, @an, @s, @sAn)
      Pruefe(Bool(an = 0 And Not OpWahl(#Ar_Zwischen, "Neues Programm")), "und wieder ab, auch für später Gefundenes")
      i = SelbsttestOpZeile(#OpZ_Gruppe, OpTitel(#Ar_Zwischen)) : SelbsttestOpKlick(i, 20) : i = SelbsttestOpZeile(#OpZ_Eintrag, "Zweites") : SelbsttestOpKlick(i, 200)
      i = SelbsttestOpZeile(#OpZ_Eintrag, "com.weg.programm")          ; erster Treffer: Reste, der zweite sind die Einstellungen
      ForEach OpSicht() : If OpSicht()\Gruppe = #Ar_ResteDaten : k = ListIndex(OpSicht()) : EndIf : Next
      ForEach OpZeile() : If OpZeile()\Art = #OpZ_Eintrag And OpZeile()\Nr = k : i = ListIndex(OpZeile()) : EndIf : Next
      OpUmschalten(i) : t = "" : ForEach Einst\OptimiererWahl() : t + Einst\OptimiererWahl() + "|" : Next
      Pruefe(Bool(t = "-zwischen:Zweites|"), "Einstellungen entfernter Programme werden nie als angehakt gemerkt (" + t + ")")
      n = WindowWidth(#Fenster)                                ; nichts überlappt, egal wie schmal
      For b = 640 To 1500 Step 86
        ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, b, #PB_Ignore) : Anordnen()
        For i = 0 To ListSize(OpKnopf()) - 1
          SelectElement(OpKnopf(), i) : x = OpKnopf()\X : y = OpKnopf()\Y : k = OpKnopf()\B : If OpKnopf()\Innen : Continue : EndIf
          If x < 0 Or x + k > GadgetWidth(#G_OpSeite) : ueber + 1 : EndIf
          While NextElement(OpKnopf()) : If Not OpKnopf()\Innen And OpKnopf()\Y < y + OpKnopf()\H And y < OpKnopf()\Y + OpKnopf()\H And OpKnopf()\X < x + k And x < OpKnopf()\X + OpKnopf()\B : ueber + 1 : EndIf : Wend
        Next
      Next
      ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, n, #PB_Ignore) : Anordnen()
      Pruefe(Bool(ueber = 0), "Knöpfe überlappen in keiner Breite (" + Str(ueber) + ")")
      SelbsttestBefehle = "" : OpTestFrage = "" : OpDruecken(#OpA_Los)
      Pruefe(Bool(FindString(OpTestFrage, "Aufräumen: ") = 1 And FindString(OpTestFrage, "Einstellungen und Daten von: com.weg.programm") And OpLaeuft = #Op_Raeumen And Not OpSchliessen()), "fragt vorher, nennt die Einstellungen, bleibt dabei offen")
    Case 3
      Pruefe(Bool(FileSize(cache + "/Altprogramm/unter/größe 1.tmp") = -1 And FileSize(h + "/temp/lose.tmp") = -1 And FileSize(reste) = -1), "Angehaktes ist weg (" + OpMeldung + ")")
      Pruefe(Bool(FileSize(cache + "/Zweites/a.tmp") = 4 And FileSize(cache + "/pip/x/y.whl") = 3 And FileSize(cache + "/Google/wichtig") = 4 And FileSize(cache + "/MitDatenbank/cache.db") = 4), "alles andere liegt unverändert da")
      i = ExamineDirectory(#PB_Any, PfadEltern(d) + "/korb", #Ar_SammelName$ + "*") : If i : While NextDirectoryEntry(i) : sammel = PfadEltern(d) + "/korb/" + DirectoryEntryName(i) : n + 1 : Wend : FinishDirectory(i) : EndIf
      Pruefe(Bool(n = 1 And FileSize(OpOrdner() + "/optimierer.log") > 0), "ein einziger Ordner im Papierkorb, alles aufgeschrieben")
      Pruefe(Bool(FindString(SelbsttestBefehle, "empty trash") = 0 And FindString(SelbsttestBefehle, "pkexec") = 0), "ohne „Endgültig leeren“ bleibt der Papierkorb unberührt")
      OpZuruecklegen(sammel)
    Case 4
      Pruefe(Bool(FileSize(cache + "/Altprogramm/unter/größe 1.tmp") = 3 And FileSize(reste + "/daten/spielstand") = 6 And FileSize(h + "/temp/lose.tmp") = 4 And FileSize(sammel) = -1), "„Zurücklegen“ holt alles an den alten Platz (" + OpMeldung + ")")
      ArTestKorb = @SelbsttestOpKorbVoll() : OpRaeumen()
    Case 5
      Pruefe(Bool(ListSize(OpReste()) = 1 And SelbsttestOpZeile(#OpZ_Rest, "") = -1 And FileSize(cache + "/Altprogramm/unter/größe 1.tmp") = -1), "Papierkorb nimmt nichts an: der Ordner wird oben angeboten")
      ArTestKorb = @SelbsttestOpKorb() : If FirstElement(OpReste()) : OpZuruecklegen(OpReste()) : EndIf
    Case 6
      Pruefe(Bool(ListSize(OpReste()) = 0 And FileSize(cache + "/Altprogramm/unter/größe 1.tmp") = 3), "und lässt sich von dort zurücklegen")
      OpDruecken(#OpA_Programme) : Pruefe(Bool(OpReiter = 1 And ListSize(*OpFund\P()) = 1 And ListSize(OpZeile()) = 1), "Reiter „Programme“ zeigt das Probe-Programm (" + Str(ListSize(*OpFund\P())) + ")")
      SelbsttestBefehle = "" : OpTestFrage = "" : If Not mac : OpTestAntwort = 2 : EndIf
      OpEntfernenFragen(0) : Pruefe(Bool(OpLaeuft = #Op_Pruefen Or OpMeldung <> ""), "Deinstallieren sieht zuerst nach")
    Case 7
      If mac : i = Bool(FileSize(h + "/Applications/Probe.app") = -1 And FileSize(PfadEltern(d) + "/korb/Probe.app") = -2)
      Else : i = Bool(FindString(SelbsttestBefehle, "/usr/bin/flatpak uninstall --noninteractive --app --user org.probe.Da" + #LF$) And FindString(SelbsttestBefehle, "delete-data") = 0) : EndIf
      Pruefe(Bool(i And FindString(OpTestFrage, "Daten bleiben") And FindString(OpMeldung, "ist entfernt")), "Programm entfernt, Daten bleiben (" + OpMeldung + ")")
      OpDruecken(#OpA_Zu) : Pruefe(Bool(Not OpOffen() And Not HauptBelegt() And Not IsGadget(#G_OpSeite)), "✕ führt zurück zu den Dateien")
      OpHeim = "" : OpTestVor = 0 : OpTestAntwort = 0 : ArTestKorb = 0 : EnTestLauf = 0 : ClearList(Einst\OptimiererWahl()) : WzSchliessen()
  EndSelect
EndProcedure

; Doppelklick, Markdown-Ansicht mit Links, Ausführrecht im Rechtsklick-Menü. Gestartet wird dabei nichts.
Procedure SelbsttestDoppelklick(schritt.i, d.s)
  Protected v.s = d + "/doppel", f, i, y, t.s
  Select schritt
    Case 1
      CreateDirectory(v) : CreateDirectory(v + "/unter")
      f = CreateFile(#PB_Any, v + "/seite.md", #PB_UTF8)
      If f
        WriteString(f, "# Größe" + #LF$ + #LF$ + "Ein **fetter** Satz mit [zwei](unter/zwei.md#das-ende), [böse](javascript:x) und `Code`." + #LF$ + #LF$ + "| A | B |" + #LF$ + "|---|--:|" + #LF$ + "| 1 | 2 |" + #LF$ + #LF$)
        For i = 1 To 60 : WriteString(f, "- Punkt " + Str(i) + #LF$) : Next
        WriteString(f, #LF$ + "## Ganz unten" + #LF$ + #LF$ + "Schluss." + #LF$) : For i = 1 To 40 : WriteString(f, #LF$ + "Absatz " + Str(i) + #LF$) : Next
        CloseFile(f)
      EndIf
      f = CreateFile(#PB_Any, v + "/unter/zwei.md", #PB_UTF8)
      If f : For i = 1 To 80 : WriteString(f, "Absatz " + Str(i) + #LF$ + #LF$) : Next : WriteString(f, "## Das Ende" + #LF$ + #LF$) : For i = 1 To 60 : WriteString(f, "Rest " + Str(i) + #LF$ + #LF$) : Next : CloseFile(f) : EndIf
      f = CreateFile(#PB_Any, v + "/skript.sh", #PB_UTF8) : If f : WriteString(f, "#!/bin/sh" + #LF$ + "touch " + ShellQuote(v + "/GELAUFEN") + #LF$) : CloseFile(f) : EndIf
      f = CreateFile(#PB_Any, v + "/brief.html", #PB_UTF8) : If f : WriteString(f, "<p>Hallo</p>") : CloseFile(f) : EndIf
      f = CreateFile(#PB_Any, v + "/text.txt", #PB_UTF8) : If f : WriteString(f, "nur Text") : CloseFile(f) : EndIf
      If VsOffen() : VsSchliessen() : EndIf
      Einst\VorschauFenster = 0 : Einst\DoppelklickZeigen = #True : Einst\MarkdownRoh = #False
      SeiteAktivieren(0) : Gehe(0, v)
    Case 2
      SelbsttestCursor("seite.md") : DoppelklickOeffnen(0)
    Case 3
      Pruefe(Bool(StaLetzte = #Sta_Zeigen And VsAlle() And VsName = "seite.md" And VsFormatiert() And VsInhaltH > VsFlH), "Doppelklick zeigt Markdown formatiert (" + Str(MzZahl) + " Stücke, " + Str(VsInhaltH) + " Pixel)")
      SelbsttestVsFoto(30)
      i = 0 : ForEach MzLinks() : If MzLinks()\Ziel = "unter/zwei.md#das-ende" : i = Bool(MzLinkZiel(MzLinkBei(MzLinks()\X + 2, MzLinks()\Y + 2)) = "unter/zwei.md#das-ende") : Break : EndIf : Next
      Pruefe(Bool(i And ListSize(MzLinks()) = 2), "Links liegen dort, wo sie gezeichnet sind")
      VsLinkFolgen("#ganz-unten") : y = VsY
      Pruefe(Bool(y > 0 And y = MzMarkeY("#ganz-unten")), "Sprungmarke rollt zur Überschrift (" + Str(y) + ")")
      VsKnopfDruecken(#VsK_Roh)
      Pruefe(Bool(Not VsFormatiert() And Einst\MarkdownRoh And VsZeilenZahl > 100 And VsY > 0), "Knopf „Quelltext“ zeigt den rohen Text, ungefähr dieselbe Stelle")
      VsKnopfDruecken(#VsK_Roh) : Pruefe(Bool(VsFormatiert() And VsKnopfName(#VsK_Roh) = "Quelltext"), "… und wieder formatiert")
      VsLinkFolgen("javascript:x") : VsLinkFolgen("file:///etc/passwd") : VsLinkFolgen("gibtsnicht.md")
      Pruefe(Bool(VsName = "seite.md" And ListSize(VsVerlauf()) = 0 And Not VsKnopfDa(#VsK_Zurueck)), "fremde Schemata und fehlende Dateien werden nicht geöffnet")
      VsY = 50 : VsZeichnen() : VsLinkFolgen("unter/zwei.md#das-ende")
    Case 4
      Pruefe(Bool(VsName = "zwei.md" And VsY > 0 And VsY = MzMarkeY("das-ende") And VsKnopfDa(#VsK_Zurueck)), "Link öffnet die andere Datei an der Stelle (" + Str(VsY) + ")")
      VsKnopfDruecken(#VsK_Zurueck)
    Case 5
      Pruefe(Bool(VsName = "seite.md" And VsY = 50 And Not VsKnopfDa(#VsK_Zurueck)), "„Zurück“ führt an die alte Stelle (" + Str(VsY) + ")")
      VsSchliessen() : Pruefe(Bool(*VsMd = 0 And MzZahl = 0), "nach dem Schließen ist nichts mehr im Speicher")
      SysRechteZeit(v + "/skript.sh", $1ED, 0) : SelbsttestCursor("skript.sh") : DoppelklickOeffnen(0)
    Case 6
      Pruefe(Bool(StaLetzte = #Sta_Zeigen And VsName = "skript.sh" And FileSize(v + "/GELAUFEN") = -1), "Doppelklick zeigt ein ausführbares Skript, startet es nicht")
      VsSchliessen() : SelbsttestCursor("brief.html") : DoppelklickOeffnen(0)
    Case 7
      Pruefe(Bool(StaLetzte = #Sta_Zeigen And VsOffen() And VsName = "brief.html"), "HTML zeigt NC selbst") : VsSchliessen()
      SelbsttestCursor("skript.sh") : KontextMenueBauen(0, Seite(0)\Cursor) : t = SelbsttestMenue()
      Pruefe(Bool(GetMenuItemText(#M_Kontext, #K_Ausfuehrbar) = "Ausführbar" And GetMenuItemState(#M_Kontext, #K_Ausfuehrbar)), "Rechtsklick auf das Skript: „Ausführbar“ mit Haken")
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        Pruefe(Bool(FindString(t, "|Umbenennen …|Ausführbar|Im Terminal ausführen|-|") > 0), "… und „Im Terminal ausführen“")
      CompilerEndIf
      KontextEreignis(#K_Ausfuehrbar)
    Case 8
      Pruefe(Bool(StaModus(v + "/skript.sh") = $1A4), "Haken weg: nicht mehr ausführbar (" + Str(StaModus(v + "/skript.sh")) + ")")
      KontextMenueBauen(0, Seite(0)\Cursor) : t = SelbsttestMenue()
      Pruefe(Bool(GetMenuItemState(#M_Kontext, #K_Ausfuehrbar) = 0 And FindString(t, "Im Terminal") = 0), "ohne Ausführrecht kein „Im Terminal ausführen“")
      SelbsttestCursor("text.txt") : KontextMenueBauen(0, Seite(0)\Cursor) : t = SelbsttestMenue()
      Pruefe(Bool(FindString(t, "Ausführbar") = 0), "Textdatei: Punkt erscheint nicht")
      For i = 0 To Seite(0)\Anzahl - 1 : If Seite(0)\Zeile(i)\Name = "skript.sh" Or Seite(0)\Zeile(i)\Name = "text.txt" : ListeMarkSetzen(@Seite(0), i, #True) : EndIf : Next
      KontextMenueBauen(0, Seite(0)\Cursor)
      Pruefe(Bool(GetMenuItemText(#M_Kontext, #K_Ausfuehrbar) = "Ausführbar (2 Dateien)"), "zwei markiert: gilt für beide")
      KontextEreignis(#K_Ausfuehrbar) : ClearMap(Seite(0)\Korb())
    Case 9
      Pruefe(Bool(StaModus(v + "/skript.sh") & $49 = $49 And StaModus(v + "/text.txt") & $49 = $49), "beide sind jetzt ausführbar")      ; je nach umask 755 oder 775
      Gehe(0, d + "/vorschau/pack.zip/unter")
    Case 10
      SelbsttestCursor("drin.txt") : DoppelklickOeffnen(0)
    Case 11
      Pruefe(Bool(StaLetzte = #Sta_Zeigen And VsName = "drin.txt" And VsText = "x"), "Doppelklick im Archiv zeigt die Datei")
      VsSchliessen() : Einst\DoppelklickZeigen = #False : StaLetzte = -1 : Gehe(0, v)
    Case 12
      SelbsttestCursor("seite.md") : DoppelklickOeffnen(0)
      Pruefe(Bool(StaLaufend = 0 And StaLetzte = -1 And Not VsOffen()), "abgeschaltet: Doppelklick wie früher ans Standardprogramm")
      Einst\DoppelklickZeigen = #True : Gehe(0, d)
  EndSelect
EndProcedure

; Tasten (1.4.3): tippen springt zur Datei, F-Tasten, Rückfrage beim Löschen, Übersicht, KI-Punkte im Rechtsklick-Menü.
; Die Tasten kommen als echte Tastendrücke durch die Ereignisschleife des Systems.
Procedure.s SelbsttestBei(s.i)
  If Seite(s)\Cursor < 0 Or Seite(s)\Cursor >= Seite(s)\Anzahl : ProcedureReturn "" : EndIf
  ProcedureReturn Seite(s)\Zeile(Seite(s)\Cursor)\Name
EndProcedure
; Terminal mit echter Shell (bash ohne eigene Startdateien, persönlicher Ordner im Prüfordner). wieder = noch nicht so weit, denselben Schritt noch einmal
Procedure.i SelbsttestTeWarten(fertig.i)
  Static n
  If fertig Or n >= 40 : n = 0 : ProcedureReturn #False : EndIf
  n + 1 : SelbsttestSchritt - 1 : ProcedureReturn #True
EndProcedure
Procedure SelbsttestTeKlick() : WzOeffnen(#Wz_Liste) : SelbsttestWzKlick(@WzHaupt, #WzA_Terminal) : EndProcedure
Procedure SelbsttestTerminal(schritt.i, d.s)
  Protected v.s = d + "/Term Größe", f, t.s = TmText(), i, m
  Static fertig, breite
  If fertig : ProcedureReturn : EndIf
  Select schritt
    Case 1
      CreateDirectory(v) : CreateDirectory(d + "/heim") : f = CreateFile(#PB_Any, d + "/shell.sh")
      If f : WriteString(f, ~"#!/bin/bash\nexport HOME='" + d + ~"/heim' HISTFILE=/dev/null PS1='> '; unset PROMPT_COMMAND\nexec /bin/bash --norc --noprofile -i\n") : CloseFile(f) : EndIf
      SetFileAttributes(d + "/shell.sh", #PB_FileSystem_ReadUser | #PB_FileSystem_WriteUser | #PB_FileSystem_ExecUser)
      If Not TmBereit() : PrintN("  übersprungen: Terminal (" + TmGrund + ")") : fertig = #True : ProcedureReturn : EndIf
      TeProbeShell = d + "/shell.sh" : TmProbeAblage = #True : Einst\TerminalStart = #Tw_Shell : Einst\TerminalFenster = #False : SeiteAktivieren(0) : Gehe(0, v)
    Case 2 : SelbsttestTeKlick()
    Case 3 : If SelbsttestTeWarten(Bool(FindString(t, ">") > 0 And TeOrt <> "")) : ProcedureReturn : EndIf
      Pruefe(Bool(TeImHaupt() And HauptBelegt() And GadgetWidth(#G_TeFlaeche) > 300 And TmHatFokus()), "Terminal: Klick öffnet es über den Dateifenstern, die Tasten sind dort")
      Pruefe(Bool(PfadName(TmOrdner()) = "Term Größe" And FindString(TeOrt, "Term Größe")), "im aktuellen Ordner (" + TeOrt + ")")
      Pruefe(Bool(VerdecktSperre(#MP_Papierkorb) And VerdecktSperre(#MP_Kopieren) And Not VerdecktSperre(#MP_TeNeu)), "Dateiaktionen sind solange gesperrt")
      SelbsttestTaste(14, "e") : SelbsttestTaste(8, "c") : SelbsttestTaste(4, "h") : SelbsttestTaste(31, "o") : SelbsttestTaste(49, " ") : SelbsttestTaste(4, "h") : SelbsttestTaste(31, "o") : SelbsttestTaste(36, #CR$)
    Case 4 : If SelbsttestTeWarten(Bool(FindString(t, #LF$ + "ho") > 0)) : ProcedureReturn : EndIf
      Pruefe(Bool(FindString(t, "echo ho" + #LF$ + "ho") > 0), "getippt und mit Return ausgeführt")
      TmEinfuegen("cat") : SelbsttestTaste(36, #CR$)
    Case 5 : If SelbsttestTeWarten(Bool(TmLaeuft() = "cat")) : ProcedureReturn : EndIf
      Meldung = "" : SelbsttestTaste(96, "") : SelbsttestTaste(122, "")
    Case 6 : If SelbsttestTeWarten(Bool(FindString(t, "^[OP") > 0)) : ProcedureReturn : EndIf
      Pruefe(Bool(FindString(t, "^[[15~^[OP") > 0 And Not DialogOffen And Meldung = ""), "F5 und F1 kommen im Terminal an, nicht bei der Dateiliste") : SelbsttestTaste(8, "c", $40000)
    Case 7 : If SelbsttestTeWarten(Bool(TmLaeuft() = "")) : ProcedureReturn : EndIf
      Pruefe(Bool(TmLaeuft() = ""), "Strg+C beendet das Programm") : TmEinfuegen("x") : TmEinfuegen("y")
    Case 8 : If SelbsttestTeWarten(Bool(FindString(t, "xy") > 0)) : ProcedureReturn : EndIf
      Pruefe(Bool(FindString(t, "xy") > 0), "Eingefügtes steht in der Eingabezeile") : SelbsttestTaste(8, "c", $40000)
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        TeAntwort = 1 : TmAblegen("echo eins" + #LF$ + "echo zwei" + #LF$) : SelbsttestTaste(9, "v", $100000)
      CompilerEndIf
      WzZeichnen()
    Case 9 : If SelbsttestTeWarten(Bool(FindString(Mid(t, FindString(t, "xy")), #LF$ + ">") > 0)) : ProcedureReturn : EndIf
      Pruefe(Bool(FindString(Mid(t, FindString(t, "xy")), #LF$ + ">") > 0 And FindString(t, "not found") = 0), "Strg+C verwirft sie")
      Pruefe(Bool(FindString(t, "echo eins") = 0), "mehrere Zeilen: ohne Zustimmung wird nichts eingefügt")
      TeOeffnen("sleep 291", v)
    Case 10 : If SelbsttestTeWarten(Bool(TeName = "sleep")) : ProcedureReturn : EndIf
      Pruefe(Bool(TeName = "sleep" And FindString(t, "sleep 291") > 0), "Befehl aus dem Rechtsklick-Menü läuft im selben Terminal (" + TeName + ")")
      TeAntwort = 1 : TeKnopfDruecken(#Te_Zu) : Pruefe(Bool(TeImHaupt() And TmLebt()), "✕ fragt, solange etwas läuft: Abbrechen lässt es offen")
      Pruefe(Bool(Not TeDarfEnden()), "auch das Beenden der App fragt")
      TeAntwort = 3 : TeKnopfDruecken(#Te_Zu) : Pruefe(Bool(TeOffen() And Not TeImHaupt() And Not HauptBelegt() And TeName = "sleep"), "Im Hintergrund lassen: Dateien sichtbar, das Programm läuft weiter")
      Pruefe(Bool(TeStandText() = "sleep läuft"), "die Werkzeugleiste sagt es")
      TeAntwort = 3 : TeOeffnen("echo nein", v) : Pruefe(Bool(TmLaeuft() = "sleep"), "zweiter Befehl: Abbrechen lässt das laufende Programm in Ruhe")
      TeAntwort = 1 : Pruefe(Bool(TeOeffnen("echo nein", v) = #False And TmLaeuft() = "sleep"), "oder er geht nach draußen, ins Terminal des Systems")
    Case 11
      SelbsttestTeKlick() : Pruefe(Bool(TeImHaupt() And TmLaeuft() = "sleep"), "der Knopf zeigt dasselbe Terminal wieder") : breite = GadgetWidth(#G_TeFlaeche)
      TeKnopfDruecken(#Te_Fenster)
    Case 12
      Pruefe(Bool(TeArt = 2 And IsWindow(#Fenster_Terminal) And Not HauptBelegt() And TmLaeuft() = "sleep" And FindString(t, "sleep 291") > 0), "eigenes Fenster: Inhalt und Programm ziehen mit um")
      Pruefe(Bool(Einst\TerminalFenster), "gemerkt für das nächste Mal")
    Case 13 : TeKnopfDruecken(#Te_Fenster)
    Case 14
      Pruefe(Bool(TeImHaupt() And Not IsWindow(#Fenster_Terminal) And TmLaeuft() = "sleep" And GadgetWidth(#G_TeFlaeche) = breite), "Einrasten: zurück über den Dateifenstern")
      BrOeffnen()
    Case 15
      Pruefe(Bool(BrImHaupt() And TeOffen() And Not TeImHaupt() And TmLaeuft() = "sleep"), "Briefe öffnen versteckt es nur")
      BrSchliessen() : TeAntwort = 2 : TeOeffnen("echo fertig-$((40+2)); pwd", v)
    Case 16 : If SelbsttestTeWarten(Bool(FindString(t, #LF$ + "fertig-42") > 0)) : ProcedureReturn : EndIf
      Pruefe(Bool(TeImHaupt() And FindString(t, #LF$ + "fertig-42") > 0 And FindString(t, "sleep") = 0 And CountString(t, "echo fertig") = 1 And TmLaeuft() = ""), "beenden und neu: frische Shell, der Befehl ist ihre erste Eingabe und steht nur einmal da")
      i = TmPunkte : TeMenue(#MP_TeGroesser) : Pruefe(Bool(TmPunkte = i + 1 And Einst\TerminalSchrift = i + 1), "Schrift größer, gemerkt") : TeMenue(#MP_TeKleiner)
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        i = #Tm_Rand + (CountString(Left(t, FindString(t, #LF$ + "fertig-42")), #LF$) + 0.5) * TmZH / TmS      ; mit der Maus über die ersten sechs Zeichen dieser Zeile
        TmAblegen("") : TmMaus(#PB_EventType_LeftButtonDown, #Tm_Rand + 1, i) : TmMaus(#PB_EventType_MouseMove, #Tm_Rand + Int(5.5 * TmZB / TmS), i) : TmMaus(#PB_EventType_LeftButtonUp, 0, 0) : SelbsttestTaste(8, "c", $100000)
      CompilerEndIf
    Case 17
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS : Pruefe(Bool(TmAblage() = "fertig"), "mit der Maus markiert, Cmd+C kopiert („" + TmAblage() + "“)") : CompilerEndIf
      TmEinfuegen("seq 1 300" + #CR$)
      CompilerIf #PB_Compiler_OS = #PB_OS_Linux : Tm_eingeben(TmSicht, @"\r", 1) : CompilerEndIf
    Case 18 : If SelbsttestTeWarten(Bool(FindString(t, #LF$ + "300") > 0)) : ProcedureReturn : EndIf
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        TmRad(10, #False, 50, 50) : i = TmVersatz : SelbsttestTaste(116, "", $20000) : Pruefe(Bool(i > 0 And tk_rueck(TmTerm) > 200), "das Mausrad blättert zurück (" + Str(i) + " Zeilen von " + Str(tk_rueck(TmTerm)) + ")")
      CompilerEndIf
      TeStartZeit - 5000 : TeAntwort = 0
    Case 19
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS : Pruefe(Bool(TmVersatz > 30), "Umschalt+Bild auf blättert weiter (" + Str(TmVersatz) + ")") : CompilerEndIf
      SelbsttestTaste(14, "e") : SelbsttestTaste(7, "x") : SelbsttestTaste(34, "i") : SelbsttestTaste(17, "t") : SelbsttestTaste(36, #CR$)
    Case 20 : If SelbsttestTeWarten(Bool(Not TeOffen())) : ProcedureReturn : EndIf
      Pruefe(Bool(Not TeOffen() And Not HauptBelegt() And Not IsGadget(#G_TeFlaeche) And TmLaeuft() = "" And Not TmLebt()), "„exit“ schließt das Terminal, die Dateien sind wieder da")
      Pruefe(Bool(TeTaktMs = 0), "danach läuft kein Zeitgeber mehr")
      WzSchliessen() : FokusListe() : Gehe(0, d)
    Case 21 : SelbsttestTaste(122, "")
    Case 22 : If SelbsttestTeWarten(VsOffen()) : ProcedureReturn : EndIf
      Pruefe(VsOffen(), "F1 gehört wieder den Dateifenstern") : VsSchliessen() : TmProbeAblage = #False : TeProbeShell = ""
  EndSelect
EndProcedure

Procedure SelbsttestTasten(schritt.i, d.s)
  Protected v.s = d + "/tasten", i, f, t.s, x.s, NewList q.s()
  Static aus.s, vorher
  Select schritt
    Case 1
      CreateDirectory(v) : CreateDirectory(v + "/ziel")
      For i = 1 To 5 : f = CreateFile(#PB_Any, v + "/" + StringField("alpha.txt|anton.txt|beta neu.txt|beta.txt|zettel.txt", i, "|")) : If f : WriteString(f, "x") : CloseFile(f) : EndIf : Next
      ClearMap(Seite(0)\Korb()) : ClearMap(Seite(1)\Korb()) : SeiteAktivieren(0) : Gehe(0, v) : Gehe(1, v + "/ziel")
    Case 2
      FokusListe() : Seite(0)\Cursor = 0 : SelbsttestTaste(0, "a")
    Case 3
      Pruefe(Bool(SelbsttestBei(0) = "alpha.txt"), "„a“ getippt: Cursor steht auf alpha.txt (" + SelbsttestBei(0) + ")")
      LTipp\Text = "" : SelbsttestTaste(0, "a")
    Case 4
      Pruefe(Bool(SelbsttestBei(0) = "anton.txt"), "noch einmal „a“: weiter zu anton.txt (" + SelbsttestBei(0) + ")")
      LTipp\Text = "" : SelbsttestTaste(11, "b") : SelbsttestTaste(14, "e") : SelbsttestTaste(17, "t") : SelbsttestTaste(0, "a") : SelbsttestTaste(49, " ") : SelbsttestTaste(45, "n")
    Case 5
      Pruefe(Bool(SelbsttestBei(0) = "beta neu.txt" And LTipp\Text = "beta n" And Not VsOffen()), "„beta n“ mit Leerzeichen: richtige Datei, Vorschau bleibt zu (" + SelbsttestBei(0) + ")")
      Pruefe(Bool(ListeTippen(@Seite(0), 'q', ElapsedMilliseconds() + 9999) = #LA_TippNichts And SelbsttestBei(0) = "beta neu.txt"), "nichts passt: Cursor bleibt stehen")
      LTipp\Text = ""
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS : Seite(0)\Cursor = 1 : SelbsttestTaste(6, "z", $100000) : CompilerEndIf      ; die Zusatztaste gibt es nur hier
      SelbsttestTaste(49, " ")
    Case 6
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        Pruefe(Bool(SelbsttestBei(0) = Seite(0)\Zeile(1)\Name), "Cmd + Buchstabe springt nicht (" + SelbsttestBei(0) + ")")
        SelbsttestCursor("beta neu.txt")
      CompilerEndIf
      Pruefe(VsOffen(), "Leertaste allein öffnet weiter die Ansicht")
      Pruefe(Bool(TastenSperre(#MP_Papierkorb, 1000000) And TastenSperre(#MP_Kopieren, 2000000)), "Ansicht verdeckt die Listen: Kopieren und Löschen gesperrt")
      VsSchliessen()
      Pruefe(Bool(Not TastenSperre(#MP_Kopieren, 3000000) And TastenSperre(#MP_Kopieren, 3000500) And TastenSperre(#MP_Kopieren, 3001100) And Not TastenSperre(#MP_Kopieren, 3002000)), "gehaltene Taste wirkt nur einmal")
      TasteUm = 0 : FokusListe() : SelbsttestTaste(96, Chr($F708), $800000)
    Case 7
      Pruefe(Bool(FileSize(v + "/ziel/beta neu.txt") = 1 And FileSize(v + "/beta neu.txt") = 1), "F5 kopiert ins andere Fenster")
      SelbsttestCursor("zettel.txt") : PostEvent(#PB_Event_Gadget, #D_Fenster, #D_Knopf2) : TasteLoeschen()
      Pruefe(Bool(FileSize(v + "/zettel.txt") = 1 And AuftraegeAktiv() = 0 And Not DialogOffen), "Löschen per Taste, dann „Abbrechen“: Datei bleibt")
      TasteUm = 0 : FokusListe()
      SelbsttestTaste(51, Chr(127), $100000)                 ; öffnet den Dialog wirklich, der nächste Schritt läuft darin
    Case 8
      Pruefe(Bool(DialogOffen And IsWindow(#D_Fenster) And FindString(GetGadgetText(#D_Text), "„zettel.txt“ in den Papierkorb legen?") > 0), IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "Cmd+Rückschritt", "Entf") + " fragt nach, statt zu löschen oder hochzugehen")
      If IsWindow(#D_Fenster) : PostEvent(#PB_Event_Gadget, #D_Fenster, #D_Knopf2) : EndIf
    Case 9
      Pruefe(Bool(Not DialogOffen And FileSize(v + "/zettel.txt") = 1 And PfadNormal(Seite(0)\Pfad) = PfadNormal(v)), "… „Abbrechen“: Datei bleibt, Ordner bleibt")
      TasteUm = 0 : FokusListe() : SelbsttestTaste(122, Chr($F704), $800000)
    Case 10
      Pruefe(Bool(VsOffen() And VsName = "Alle Tasten.md" And VsFormatiert() And FindString(VsText, "| `F5` | Ins andere Fenster kopieren |") > 0), "F1 zeigt die Übersicht aller Tasten (" + Str(MzZahl) + " Stücke)")
      SelbsttestVsFoto(31)
      TastenZeigen() : Pruefe(Bool(Not VsOffen()), "F1 noch einmal schließt sie")
      ; KI-Punkte: erfundene Programme im Suchpfad, gestartet wird nichts (PrgProbe schreibt nur auf)
      aus = GetEnvironmentVariable("PATH") : CreateDirectory(v + "/bin")
      For i = 0 To #Ki_Anzahl - 1 : f = CreateFile(#PB_Any, v + "/bin/" + KiSchluessel(i)) : If f : WriteString(f, "#!/bin/sh") : CloseFile(f) : EndIf : Next
      SetEnvironmentVariable("PATH", v + "/bin") : SetEnvironmentVariable("SIMPLINC_PB_STARTPROBE", d + "/ki-start") : Einst\KiDateien = #True
      ClearMap(Seite(0)\Korb()) : SelbsttestCursor("alpha.txt") : KontextMenueBauen(0, Seite(0)\Cursor)
      Pruefe(Bool(GetMenuItemText(#M_Kontext, #K_Ki + 1) = "Claude mit dieser Datei öffnen" And GetMenuItemText(#M_Kontext, #K_Ki + 4) = "Pi mit dieser Datei öffnen"), "Rechtsklick auf eine Datei: KI-Programme mit dieser Datei")
      KontextEreignis(#K_Ki + 1)
      f = ReadFile(#PB_Any, d + "/ki-start", #PB_UTF8) : If f : While Not Eof(f) : t = ReadString(f) : Wend : CloseFile(f) : EndIf
      x = StringField(t, CountString(t, "'"), "'")
      Pruefe(Bool(FindString(t, "terminal cd '") = 1 And FindString(t, "/bin/claude' ") > 0 And FindString(t, ~" -- \"$(cat '") > 0 And FileSize(x) > 0), "Claude startet im Ordner und bekommt den Text (" + t + ")")
      f = ReadFile(#PB_Any, x, #PB_UTF8) : If f : t = ReadString(f, #PB_File_IgnoreEOL) : CloseFile(f) : DeleteFile(x) : EndIf
      Pruefe(Bool(FindString(t, #LF$ + "- alpha.txt" + #LF$) > 0 And FindString(t, "Frag mich zuerst") > 0), "… darin steht der Name der Datei")
      ListeMarkSetzen(@Seite(0), 2, #True) : ListeMarkSetzen(@Seite(0), 3, #True) : KontextMenueBauen(0, 2)
      Pruefe(Bool(GetMenuItemText(#M_Kontext, #K_Ki) = "Codex mit 2 Einträgen öffnen"), "zwei markiert: „" + GetMenuItemText(#M_Kontext, #K_Ki) + "“")
      Einst\KiDateien = #False : KontextMenueBauen(0, 2)
      Pruefe(Bool(GetMenuItemText(#M_Kontext, #K_Ki) = "Codex in diesem Ordner öffnen"), "abgeschaltet: nur der Ordner")
      ClearMap(Seite(0)\Korb()) : Einst\KiDateien = #True : SetEnvironmentVariable("PATH", aus) : RemoveEnvironmentVariable("SIMPLINC_PB_STARTPROBE") : DeleteFile(d + "/ki-start")
      Gehe(0, d)
    Case 11                                                ; Rückgängig beim Löschen, mit dem echten Papierkorb (nur eigene Wegwerfdateien, kommen zurück)
      For i = 1 To 2 : f = CreateFile(#PB_Any, v + "/rueck " + StringField("eins|zwei", i, "|") + ".txt") : If f : WriteString(f, "Inhalt " + Str(i)) : CloseFile(f) : EndIf : Next
      vorher = ListSize(RueckSchritte()) : SeiteAktivieren(0) : Gehe(0, v)
    Case 12
      SelbsttestCursor("rueck eins.txt") : AktionAuftrag(#Art_Papierkorb)
    Case 13
      Pruefe(Bool(FileSize(v + "/rueck eins.txt") = -1 And FindString(LMeldung, "„rueck eins.txt“ liegt im Papierkorb") And LMeldungKnopf = "Rückgängig" And LMeldungX2 > LMeldungX1), "gelöscht: Meldung mit Knopf „Rückgängig“ (" + LMeldung + ")")
      Pruefe(Bool(ListeAufMeldung(@Seite(0), LMeldungX1 + 3, Seite(0)\Hoehe - 4) And Not ListeAufMeldung(@Seite(0), 4, Seite(0)\Hoehe - 4) And Not ListeAufMeldung(@Seite(1), LMeldungX1 + 3, Seite(1)\Hoehe - 4)), "der Knopf ist nur dort anklickbar, wo er steht")
      KontextMenueBauen(0, 1)
      Pruefe(Bool(GetMenuItemText(#M_Kontext, #K_Rueckgaengig) = "Rückgängig: „rueck eins.txt“ zurückholen"), "Rechtsklick-Menü nennt die Datei (" + GetMenuItemText(#M_Kontext, #K_Rueckgaengig) + ")")
      SelbsttestCursor("rueck zwei.txt") : AktionAuftrag(#Art_Papierkorb)
    Case 14
      Pruefe(Bool(FileSize(v + "/rueck zwei.txt") = -1 And ListSize(RueckSchritte()) = MinI(#Rueck_Hoechstens, vorher + 2)), "zwei Löschungen, zwei Schritte zurück")
      Seite(0)\Cursor = 0 : TasteUm = 0 : FokusListe() : SelbsttestWiderrufen()
    Case 15
      Pruefe(Bool(FileSize(v + "/rueck zwei.txt") = 8 And FileSize(v + "/rueck eins.txt") = -1), IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "Cmd", "Strg") + "+Z holt die zuletzt gelöschte Datei zurück")
      Pruefe(Bool(SelbsttestBei(0) = "rueck zwei.txt" And FindString(LMeldung, "ist wieder da") And LMeldungKnopf = ""), "der Cursor steht darauf (" + SelbsttestBei(0) + ", " + LMeldung + ")")
      KontextEreignis(#K_Rueckgaengig)
    Case 16
      Pruefe(Bool(FileSize(v + "/rueck eins.txt") = 8 And ListSize(RueckSchritte()) = MinI(#Rueck_Hoechstens, vorher + 2) - 2), "noch einmal: auch die erste ist wieder da")
      Gehe(0, d)
  EndSelect
EndProcedure

; Videos, Musik, bewegte GIFs, Drehen, Vollbild (1.6.0). Die Testfilme liegen in tests/film (SIMPLINC_PB_FILMPROBE); immer stumm.
Procedure.i SelbsttestFiWarten(fertig.i)                       ; #True = noch warten (höchstens 6 s, dann geht es mit einem Fehler weiter)
  Static seit.q
  If fertig : seit = 0 : ProcedureReturn #False : EndIf
  If seit = 0 : seit = ElapsedMilliseconds() : EndIf
  If ElapsedMilliseconds() - seit > 6000 : seit = 0 : ProcedureReturn #False : EndIf
  SelbsttestSchritt - 1 : ProcedureReturn #True
EndProcedure

Procedure SelbsttestFilm(schritt.i, d.s)
  Protected q.s = GetEnvironmentVariable("SIMPLINC_PB_FILMPROBE"), v.s = d + "/film", i, t.s
  Static z.d, um.q, b, h
  If q = "" : If schritt = 1 : PrintN("  übersprungen: Filme (kein SIMPLINC_PB_FILMPROBE)") : EndIf : ProcedureReturn : EndIf
  Select schritt
    Case 1
      CreateDirectory(v)
      For i = 1 To 6 : t = StringField("klein.mp4|ton.mp3|bewegt.gif|ecke.png|ecke.webp|klein.webm", i, "|") : CopyFile(q + "/" + t, v + "/" + t) : Next
      i = CreateFile(#PB_Any, v + "/kaputt.mp4") : If i : For b = 1 To 500 : WriteStringN(i, "kein Film " + Str(b)) : Next : CloseFile(i) : EndIf
      If VsOffen() : VsSchliessen() : EndIf
      Einst\VorschauFenster = 0 : Einst\DoppelklickZeigen = #True : Einst\FilmInNC = #True
      SeiteAktivieren(0) : Gehe(0, v)
    Case 2 : SelbsttestCursor("klein.mp4") : DoppelklickOeffnen(0)
    Case 3 : If SelbsttestFiWarten(Bool(FpJetzt\Zustand = #Fp_Spielt And FpJetzt\Zeit > 0.2)) : ProcedureReturn : EndIf
      Pruefe(Bool(StaLetzte = #Sta_Zeigen And VsAlle() And FiAktiv() And FpJetzt\Zustand = #Fp_Spielt And FpJetzt\B = 160), "Doppelklick auf ein Video: spielt in NC (" + FilmZeit(FpJetzt\Zeit) + " von " + FilmZeit(FpJetzt\Dauer) + ")")
      Pruefe(Bool(GadgetWidth(#G_VFilm) > 200 And GadgetHeight(#G_VFilm) > 100 And GadgetY(#G_VLeiste) = GadgetY(#G_VFilm) + GadgetHeight(#G_VFilm)), "Bild über der ganzen Fläche, Leiste direkt darunter (" + Str(GadgetWidth(#G_VFilm)) + "×" + Str(GadgetHeight(#G_VFilm)) + ")")
      SelbsttestVsFoto(40) : VsTaste(#PB_Shortcut_Space)
    Case 4 : If SelbsttestFiWarten(Bool(FpJetzt\Zustand = #Fp_Steht)) : ProcedureReturn : EndIf
      Pruefe(Bool(FpJetzt\Zustand = #Fp_Steht And VsOffen()), "Leertaste hält an, statt die Ansicht zu schließen")
      FiSprung(-10) : Pruefe(Bool(FpJetzt\Zeit < 0.01), "zehn Sekunden zurück: am Anfang ist Schluss")
      FiZieh = #Fi_Balken : FiZiehen(FiX(#Fi_Balken) + FiB(#Fi_Balken) / 2, #True) : FiZieh = 0 : um = ElapsedMilliseconds()
    Case 5 : If SelbsttestFiWarten(Bool(ElapsedMilliseconds() - um > 600)) : ProcedureReturn : EndIf
      Pruefe(Bool(Abs(FpJetzt\Zeit - 1.5) < 0.12 And FpJetzt\Zustand = #Fp_Steht), "Zeitleiste in der Mitte losgelassen: " + StrD(FpJetzt\Zeit, 2) + " s, steht noch")
      i = Einst\FilmLaut : FiLautSetzen(35) : Pruefe(Bool(Einst\FilmLaut = 35 And Not FiStumm And FiLautJetzt() = 0), "Lautstärke gemerkt, der Selbsttest bleibt stumm") : FiLautSetzen(i)
      z = FpJetzt\Zeit : VsVollbild(#True) : um = ElapsedMilliseconds()
    Case 6 : If SelbsttestFiWarten(Bool(ElapsedMilliseconds() - um > 500)) : ProcedureReturn : EndIf
      ExamineDesktops()
      Pruefe(Bool(VsVoll And VsModus = 3 And IsWindow(#Fenster_Vorschau) And WindowWidth(#Fenster_Vorschau) >= 1000 And GadgetHeight(#G_VFilm) = WindowHeight(#Fenster_Vorschau) And GadgetWidth(#G_VFilm) = WindowWidth(#Fenster_Vorschau)), "Vollbild: Film füllt den Monitor (" + Str(WindowWidth(#Fenster_Vorschau)) + "×" + Str(WindowHeight(#Fenster_Vorschau)) + ")")
      Pruefe(Bool(FiAktiv() And FpJetzt\Zustand = #Fp_Steht And Abs(FpJetzt\Zeit - z) < 0.1), "… und steht noch an derselben Stelle (" + StrD(FpJetzt\Zeit, 2) + " s)")
      b = Einst\VorschauB : VsTaste(#PB_Shortcut_Space) : um = ElapsedMilliseconds()
    Case 7 : If SelbsttestFiWarten(Bool(ElapsedMilliseconds() - um > 400 And FpJetzt\Zustand = #Fp_Spielt)) : ProcedureReturn : EndIf
      Pruefe(Bool(FpJetzt\Zustand = #Fp_Spielt And VsVoll), "Leertaste im Vollbild: läuft weiter")
      VsVollLeisteZeigen(#False) : Pruefe(Bool(Not VsVollLeiste And VsVoll), "Leiste verschwindet") : VsVollLeisteZeigen(#True)
      VsTaste(#PB_Shortcut_Escape)
      Pruefe(Bool(Not VsVoll And VsAlle() And Not IsWindow(#Fenster_Vorschau) And FiAktiv() And Einst\VorschauB = b), "Esc verlässt nur das Vollbild, die Ansicht ist wieder an ihrem Platz")
    Case 8 : If SelbsttestFiWarten(Bool(FpJetzt\Zustand = #Fp_Ende)) : ProcedureReturn : EndIf
      Pruefe(Bool(FpJetzt\Zustand = #Fp_Ende), "der Film lief dabei bis zum Ende")
      Einst\VorschauFenster = 1 : VsAnpassen() : Pruefe(Bool(VsEigen And FiAktiv() And GadgetWidth(#G_VFilm) = WindowWidth(#Fenster_Vorschau)), "eigenes Fenster: Film zieht mit um")
      Einst\VorschauFenster = 2 : VsAnpassen() : Pruefe(Bool(VsModus = 2 And VsPlatz = 1 And FiAktiv() And GadgetX(#G_VFilm) > GadgetX(#G_ListeR)), "… und an die Stelle eines Dateifensters")
      Einst\VorschauFenster = 0 : VsAnpassen()
      SelbsttestCursor("ton.mp3")
    Case 9 : If SelbsttestFiWarten(Bool(FiAktiv() And FpJetzt\Zustand = #Fp_Steht)) : ProcedureReturn : EndIf
      Pruefe(Bool(VsName = "ton.mp3" And FpJetzt\Zustand = #Fp_Steht And Not FiMitBild() And FpJetzt\Dauer > 2.5), "weitergeblättert zur Musik: wartet, Länge " + StrD(FpJetzt\Dauer, 1) + " s")
      VsVollbild(#True) : Pruefe(Bool(Not VsVoll And FiB(#Fi_Voll) = 0), "Musik hat kein Vollbild") : SelbsttestVsFoto(41)
      VsTaste(#PB_Shortcut_Space)
    Case 10 : If SelbsttestFiWarten(Bool(FpJetzt\Zustand = #Fp_Spielt And FpJetzt\Zeit > 0.2)) : ProcedureReturn : EndIf
      Pruefe(Bool(FpJetzt\Zustand = #Fp_Spielt), "Leertaste spielt sie ab")
      SetFileDate(v + "/ton.mp3", #PB_Date_Modified, Date() - 5000) : Aktualisieren(0)
    Case 11
      VsFolgen() : Pruefe(Bool(FiAktiv() And FpJetzt\Zustand = #Fp_Spielt And FpJetzt\Zeit > 0.2), "neues Datum an derselben Datei: spielt einfach weiter")
      VsSchliessen() : Pruefe(Bool(Not FiAktiv() And FpJetzt\Zustand = #Fp_Aus And Not IsGadget(#G_VFilm)), "Ansicht zu: Player ist aus") : um = ElapsedMilliseconds()
    Case 12 : If SelbsttestFiWarten(Bool(FpRest() = 0)) : ProcedureReturn : EndIf
      Pruefe(Bool(FpRest() = 0), "nichts läuft im Hintergrund weiter (" + Str(ElapsedMilliseconds() - um) + " ms)")
      StaLetzte = -1 : SelbsttestCursor("kaputt.mp4") : DoppelklickOeffnen(0)
    Case 13 : If SelbsttestFiWarten(Bool(StaLetzte = #Sta_Programm)) : ProcedureReturn : EndIf
      Pruefe(Bool(StaLetzte = #Sta_Programm And Not VsOffen() And FiRueckfall = ""), "kaputter Film: das Programm des Systems übernimmt, die Ansicht ist wieder zu")
      VsOeffnen()
    Case 14 : If SelbsttestFiWarten(Bool(FpJetzt\Zustand = #Fp_Fehler)) : ProcedureReturn : EndIf
      Pruefe(Bool(VsOffen() And FpJetzt\Zustand = #Fp_Fehler And FindString(FiMitte(), "Öffnen")), "mit der Leertaste angesehen: sagt es nur (" + FpJetzt\Fehler + ")") : SelbsttestVsFoto(42)
      VsTaste(#PB_Shortcut_Space) : Pruefe(Bool(Not VsOffen()), "… und die Leertaste schließt")
      Einst\FilmInNC = #False : StaLetzte = -1 : SelbsttestCursor("klein.mp4") : DoppelklickOeffnen(0)
    Case 15
      Pruefe(Bool(StaLetzte = #Sta_Programm And Not VsOffen()), "abgeschaltet: Videos gehen gleich ans Programm des Systems")
      VsOeffnen()
    Case 16
      Pruefe(Bool(Not FiAktiv() And FindString(VsFehler, "abgeschaltet")), "… und die Leertaste sagt warum") : Einst\FilmInNC = #True : VsSchliessen()
      SelbsttestCursor("klein.webm") : VsOeffnen() : um = ElapsedMilliseconds()
    Case 17
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        Pruefe(Bool(Not FiAktiv() And FindString(VsFehler, "Format")), "WebM kennt macOS nicht: Hinweis statt schwarzem Bild")
      CompilerElse
        If SelbsttestFiWarten(Bool(FpJetzt\Zustand = #Fp_Spielt)) : ProcedureReturn : EndIf
        Pruefe(Bool(FpJetzt\Zustand = #Fp_Spielt And FpJetzt\B = 160), "WebM spielt unter Linux")
      CompilerEndIf
      SelbsttestCursor("bewegt.gif") : b = 0 : um = ElapsedMilliseconds()
    Case 18 : b | (1 << VsGifNr) : If SelbsttestFiWarten(Bool(b & (b - 1))) : ProcedureReturn : EndIf
      h = VsGifNr : For i = 1 To 4 : VsGifTakt() : Next
      Pruefe(Bool(b & (b - 1) And VsGif And ImageFrameCount(VsGif) = 4 And VsGifMs >= 60 And VsGifNr = h), "GIF bewegt sich von selbst, nach vier Bildern von vorn") : SelbsttestVsFoto(43)
      VsTaste(#PB_Shortcut_Right)
    Case 19
      Pruefe(Bool(VsName = "ecke.png" And VsGif = 0 And VsGifMs = 0 And VsOrigB = 60 And VsOrigH = 30), "Pfeil rechts: nächstes Bild, das GIF steht nicht mehr im Speicher")
      Pruefe(Bool(Red(SelbsttestBildPunkt(0.2, 0.2)) > 150 And Blue(SelbsttestBildPunkt(0.8, 0.2)) > 150), "rote Ecke oben links")
      VsKnopfDruecken(#VsK_Drehen)
    Case 20
      Pruefe(Bool(VsOrigB = 30 And VsOrigH = 60 And Red(SelbsttestBildPunkt(0.8, 0.2)) > 150 And Blue(SelbsttestBildPunkt(0.2, 0.2)) > 150), "Drehen: hochkant, rote Ecke oben rechts") : SelbsttestVsFoto(44)
      VsKnopfDruecken(#VsK_Drehen)
    Case 21
      Pruefe(Bool(VsOrigB = 60 And Red(SelbsttestBildPunkt(0.8, 0.8)) > 150 And Blue(SelbsttestBildPunkt(0.2, 0.2)) > 150), "noch einmal: rote Ecke unten rechts") : VsKnopfDruecken(#VsK_Drehen)
    Case 22
      Pruefe(Bool(VsOrigB = 30 And Red(SelbsttestBildPunkt(0.2, 0.8)) > 150 And Blue(SelbsttestBildPunkt(0.8, 0.2)) > 150), "dreimal: rote Ecke unten links")
      VsVollbild(#True) : um = ElapsedMilliseconds()
    Case 23 : If SelbsttestFiWarten(Bool(ElapsedMilliseconds() - um > 400)) : ProcedureReturn : EndIf
      Pruefe(Bool(VsVoll And VsDreh = 3 And VsFlH = Int(WindowHeight(#Fenster_Vorschau) * VsS) And VsKnopfB(#VsK_Voll) > 0), "Bild im Vollbild, weiter gedreht, Knöpfe da")
      VsVollLeisteZeigen(#False) : Pruefe(Bool(VsKnopfB(#VsK_Voll) = 0), "… und nach einer Weile weg") : VsTaste(#PB_Shortcut_Right)
    Case 24
      Pruefe(Bool(VsVoll And VsName = "ecke.webp" And VsDreh = 0 And VsBild And VsOrigB = 60 And Red(SelbsttestBildPunkt(0.2, 0.2)) > 150), "Pfeil rechts im Vollbild: das nächste Bild (WebP), nicht gedreht " + VsFehler)
      SelbsttestCursor("kaputt.mp4") : um = ElapsedMilliseconds()
    Case 25 : If SelbsttestFiWarten(Bool(ElapsedMilliseconds() - um > 500 And FpJetzt\Zustand = #Fp_Fehler)) : ProcedureReturn : EndIf
      Pruefe(Bool(Not VsVoll And VsAlle()), "kaputte Datei im Vollbild: Es geht von selbst zu")
      SelbsttestCursor("ecke.png")
    Case 26
      VsVollbild(#True) : DialogOffen = #True : VsTakt() : Pruefe(Bool(Not VsVoll And VsOffen()), "ein Dialog beendet das Vollbild") : DialogOffen = #False
      VsSchliessen() : Gehe(0, d)
  EndSelect
EndProcedure

; HTML als Seite, SVG als Bild (1.6.1). Dass aus der gesperrten Seite nichts ins Netz geht, prüft tests/html_pruefen.sh mit einem Horchposten.
Procedure SelbsttestDatei(pfad.s, text.s)
  Protected f = CreateFile(#PB_Any, pfad) : If f : WriteString(f, text, #PB_UTF8) : CloseFile(f) : EndIf
EndProcedure
Procedure SelbsttestHtml(schritt.i, d.s)
  Protected v.s = d + "/html", i, t.s
  Static um.q, geht
  Select schritt
    Case 1
      CreateDirectory(v) : CreateDirectory(v + "/unter")
      SelbsttestDatei(v + "/a.html", "<title>A</title><body style='background:#14b43c'><script>document.title='SKRIPT'</script><h1>Größe</h1><a href='unter/b.html#x'>b</a>")
      SelbsttestDatei(v + "/unter/b.html", "<title>B</title><body>zweite") : SelbsttestDatei(v + "/kaputt.svg", "<svg kein SVG")
      SelbsttestDatei(v + "/form.svg", "<svg xmlns='http://www.w3.org/2000/svg' width='40' height='20'><rect width='20' height='20' fill='#d01010'/><rect x='20' width='20' height='20' fill='#1010d0'/></svg>")
      If VsOffen() : VsSchliessen() : EndIf
      Einst\VorschauFenster = 0 : Einst\DoppelklickZeigen = #True : Einst\HtmlInNC = #True
      SeiteAktivieren(0) : Gehe(0, v)
    Case 2 : SelbsttestCursor("a.html") : DoppelklickOeffnen(0)
    Case 3 : If SelbsttestFiWarten(Bool(HsZeigt Or Not VsOffen())) : ProcedureReturn : EndIf
      geht = Bool(HvGrund = "")                                 ; fehlt WebKit oder die Abschottung, übernimmt der Browser
      If Not geht
        PrintN("  übersprungen: HTML als Seite (" + HvGrund + ")")
        Pruefe(Bool(StaLetzte = #Sta_Programm And Not VsOffen() And FiRueckfall = ""), "ohne WebKit übernimmt der Browser") : SelbsttestSchritt + 6 : ProcedureReturn
      EndIf
      Pruefe(Bool(StaLetzte = #Sta_Zeigen And VsAlle() And HsAktiv() And HvDa And FiRueckfall = ""), "Doppelklick zeigt die HTML-Datei als Seite " + HvFehler)
      Pruefe(Bool(GadgetWidth(#G_VHtml) > 200 And GadgetHeight(#G_VHtml) > 100 And GadgetY(#G_VHtml) > GadgetY(#G_VCanvas) + 20 And GadgetY(#G_VHtml) + GadgetHeight(#G_VHtml) < GadgetY(#G_VCanvas) + GadgetHeight(#G_VCanvas) - 10), "zwischen Kopf und Fuß der Ansicht")
      Pruefe(Bool(FindString(VsInfo(), "HTML · ohne Netz und Skripte") = 1 And VsKnopfDa(#VsK_Netz) And VsKnopfDa(#VsK_Roh) And Not VsKnopfDa(#VsK_Breite) And Not VsKnopfAn(#VsK_Drucken)), "Kopf sagt es: " + VsInfo())
      SelbsttestVsFoto(50) : VsZeichen('+') : Pruefe(Bool(VsZoom > 1.2 And HsAktiv()), "„+“ vergrößert die Seite")
      VsKnopfDruecken(#VsK_Roh) : Pruefe(Bool(Not HsAktiv() And VsZeilenZahl > 0 And FindString(VsText, "<h1>Größe") And VsKnopfName(#VsK_Roh) = "Als Seite" And Not VsKnopfDa(#VsK_Netz)), "Knopf „Quelltext“ zeigt den Text der Datei")
      VsKnopfDruecken(#VsK_Roh)
    Case 4 : If SelbsttestFiWarten(HsZeigt) : ProcedureReturn : EndIf
      Pruefe(Bool(HsAktiv() And HsZeigt And VsKnopfName(#VsK_Roh) = "Quelltext"), "… und wieder die Seite")
      VsKnopfDruecken(#VsK_Netz)
    Case 5 : If SelbsttestFiWarten(HsZeigt) : ProcedureReturn : EndIf
      Pruefe(Bool(HvFrei And VsKnopfName(#VsK_Netz) = "Netz sperren" And FindString(VsInfo(), "erlaubt")), "Knopf „Netz erlauben“ gilt: " + VsInfo())
      HvLink = HtmAdresse(v + "/unter/b.html", "#x")            ; wie nach einem Klick, den prüfen Horchposten und Mausprobe
    Case 6 : If SelbsttestFiWarten(Bool(VsName = "b.html" And HsZeigt)) : ProcedureReturn : EndIf
      Pruefe(Bool(VsName = "b.html" And HsAktiv() And Not HvFrei And HsFrei = "" And VsKnopfDa(#VsK_Zurueck)), "Link öffnet die andere Datei, dort ist das Netz wieder zu")
      VsKnopfDruecken(#VsK_Zurueck)
    Case 7 : If SelbsttestFiWarten(Bool(VsName = "a.html" And HsZeigt)) : ProcedureReturn : EndIf
      Pruefe(Bool(VsName = "a.html" And HsAktiv() And Not HvFrei), "„Zurück“ führt zur ersten, auch dort ist es wieder zu")
      HvLink = "javascript:x" : HsTakt() : HvLink = HtmAdresse(v + "/fehlt.html") : HsTakt() : Pruefe(Bool(VsName = "a.html" And HsAktiv() And ListSize(VsVerlauf()) = 0), "fremde Schemata und fehlende Dateien werden nicht geöffnet")
      VsFensterWechseln() : um = ElapsedMilliseconds()
    Case 8 : If SelbsttestFiWarten(Bool(ElapsedMilliseconds() - um > 300 And HsZeigt)) : ProcedureReturn : EndIf
      Pruefe(Bool(VsEigen And HsAktiv() And HsZeigt And HvDa), "im eigenen Fenster steht sie weiter da") : SelbsttestVsFoto(51) : VsFensterWechseln()
      Pruefe(Bool(VsAlle() And HsAktiv()), "… und wieder eingerastet")
      VsSchliessen() : Pruefe(Bool(HvSicht = 0 And Not HsAktiv() And Not HsRoh And InRestAb > 0), "Ansicht zu: Seite weg, der letzte Prozess folgt") : um = ElapsedMilliseconds()
    Case 9 : If SelbsttestFiWarten(Bool(InRestAb = 0 And ElapsedMilliseconds() - um > 1000)) : ProcedureReturn : EndIf
      Pruefe(Bool(InRestAb = 0), "nach einer Sekunde aufgeräumt")
    Case 10
      Einst\HtmlInNC = #False : StaLetzte = -1 : SelbsttestCursor("a.html") : DoppelklickOeffnen(0)
    Case 11
      Pruefe(Bool(StaLetzte = #Sta_Programm And Not VsOffen()), "abgeschaltet: HTML geht an den Browser") : VsOeffnen()
    Case 12
      Pruefe(Bool(Not HsAktiv() And Not VsKnopfDa(#VsK_Roh) And FindString(VsText, "<h1>Größe")), "… und die Leertaste zeigt den Quelltext") : Einst\HtmlInNC = #True : VsSchliessen()
      SelbsttestCursor("form.svg") : DoppelklickOeffnen(0)
    Case 13
      Pruefe(Bool(StaLetzte = #Sta_Zeigen And VsArt = #Vor_Bild And VsOrigB = 40 And VsOrigH = 20 And Red(SelbsttestBildPunkt(0.25, 0.5)) > 180 And Blue(SelbsttestBildPunkt(0.75, 0.5)) > 180), "SVG als Bild (" + VsInfo() + ")")
      Pruefe(Bool(VsBild And VsInhaltB > VsFlB * 0.95 Or VsInhaltH > VsFlH * 0.95), "eingepasst, nicht 40 Punkte klein (" + Str(VsInhaltB) + " × " + Str(VsInhaltH) + ")") : SelbsttestVsFoto(52)
      VsKnopfDruecken(#VsK_Drehen)
    Case 14
      Pruefe(Bool(VsOrigB = 20 And VsOrigH = 40 And Red(SelbsttestBildPunkt(0.5, 0.25)) > 180 And Blue(SelbsttestBildPunkt(0.5, 0.75)) > 180), "gedreht wie jedes Bild") : VsKnopfDruecken(#VsK_Roh)
    Case 15
      Pruefe(Bool(VsBild = 0 And VsArt = #Vor_Text And FindString(VsText, "<rect") And VsKnopfName(#VsK_Roh) = "Als Bild"), "Knopf „Quelltext“ zeigt das SVG als Text") : VsKnopfDruecken(#VsK_Roh)
    Case 16
      Pruefe(Bool(VsArt = #Vor_Bild And VsBild), "… und wieder als Bild") : SelbsttestCursor("kaputt.svg")
    Case 17
      Pruefe(Bool(VsName = "kaputt.svg" And VsBild = 0 And FindString(VsText, "kein SVG") And Not VsKnopfDa(#VsK_Roh)), "kaputtes SVG: der Text wie bisher " + VsFehler)
      VsSchliessen() : Gehe(0, d)
  EndSelect
EndProcedure

; STL-Datei mit n mal n Kästen von je bx × by × bz mm, dicht an dicht
Procedure SelbsttestStl(pfad.s, bx.f, by.f, bz.f, n.i = 1)
  Protected f = CreateFile(#PB_Any, pfad), i, k, e, x, y, ecke, px, py, pz
  If f = 0 : ProcedureReturn : EndIf
  For i = 1 To 80 : WriteByte(f, 32) : Next : WriteLong(f, n * n * 12)
  For y = 0 To n - 1 : For x = 0 To n - 1 : For i = 0 To 11
    For k = 1 To 3 : WriteFloat(f, 0) : Next
    For e = 0 To 2                                              ; Ecken 0–7: Bit 0 = x, 1 = y, 2 = z
      ecke = Val(Mid("021" + "123" + "456" + "576" + "014" + "154" + "263" + "367" + "042" + "246" + "135" + "375", i * 3 + e + 1, 1))
      px = x + (ecke & 1) : py = y + ((ecke >> 1) & 1) : pz = ecke >> 2
      WriteFloat(f, px * bx) : WriteFloat(f, py * by) : WriteFloat(f, pz * bz)
    Next
    WriteWord(f, 0)
  Next : Next : Next
  CloseFile(f)
EndProcedure
Procedure.i SelbsttestDmRuhig() : ProcedureReturn Bool(*Dm And Not *Dm\Laeuft And VsBild And DmGemaltFein And DmGemalt = DmStand()) : EndProcedure

Procedure SelbsttestModell(schritt.i, d.s)
  Protected v.s = d + "/modell", i, m.d, t.q, x.d
  Static teil
  Select schritt
    Case 1
      CreateDirectory(v) : SelbsttestStl(v + "/kasten.stl", 40, 20, 10) : SelbsttestStl(v + "/gross.stl", 1, 1, 3, 220) : SelbsttestDatei(v + "/kaputt.stl", "kein Modell, nur Text")
      SelbsttestDatei(v + "/text.stl", "solid t" + #LF$ + "facet normal 0 0 1" + #LF$ + "outer loop" + #LF$ + "vertex 0 0 0" + #LF$ + "vertex 12.5 0 0" + #LF$ + "vertex 0 8e0 -1.25" + #LF$ + "endloop" + #LF$ + "endfacet" + #LF$ + "endsolid")
      If VsOffen() : VsSchliessen() : EndIf
      Einst\VorschauFenster = 0 : Einst\DoppelklickZeigen = #True : Einst\ModellInNC = #True
      SeiteAktivieren(0) : Gehe(0, v)
    Case 2 : SelbsttestCursor("kasten.stl") : DoppelklickOeffnen(0)
    Case 3 : If SelbsttestFiWarten(SelbsttestDmRuhig()) : ProcedureReturn : EndIf
      Pruefe(Bool(StaLetzte = #Sta_Zeigen And VsAlle() And SelbsttestDmRuhig() And FiRueckfall = ""), "Doppelklick zeigt das 3D-Modell " + VsFehler)
      Pruefe(Bool(FindString(VsInfo(), "3D-Modell · 40 × 20 × 10 mm · 12 Dreiecke · ") = 1), "Kopf nennt Maße und Dreiecke: " + VsInfo())
      Pruefe(Bool(Not VsKnopfDa(#VsK_Breite) And VsKnopfDa(#VsK_Drehen) And Not VsKnopfAn(#VsK_Drucken) And Not VsKnopfAn(#VsK_Einpassen) And VsKnopfAn(#VsK_Groesser) And VsKnopfAn(#VsK_Speichern)), "nur Knöpfe, die hier etwas tun")
      Pruefe(Bool(ImageWidth(VsBild) = VsFlB And ImageHeight(VsBild) = VsFlH And SelbsttestBildPunkt(0, 0) = Farbe\Liste And SelbsttestBildPunkt(1, 1) = Farbe\Liste And SelbsttestBildPunkt(0.5, 0.5) <> Farbe\Liste), "Modell in der Mitte, Rand frei") : SelbsttestVsFoto(53)
      VsKnopfDruecken(#VsK_Drehen)
    Case 4 : If SelbsttestFiWarten(SelbsttestDmRuhig()) : ProcedureReturn : EndIf
      Pruefe(Bool(SelbsttestDmRuhig() And DmDreh = 75 And VsKnopfAn(#VsK_Einpassen)), "Knopf „Drehen“ dreht um 45 Grad")
      VsTaste(#PB_Shortcut_Left) : Pruefe(Bool(DmDreh = 60 And VsName = "kasten.stl"), "Pfeil links dreht, statt zu blättern")
      VsZieh = #True : DmSchieben = #False
      For i = 1 To 30 : DmZiehen(5, 2) : Next                   ; schneller, als gemalt werden kann
      x = 60 - 30 * 5 * 0.4 : Pruefe(Bool(Abs(DmDreh - x) < 0.01 And Abs(DmKipp - 49) < 0.01 And Not DmGemaltFein), "Ziehen dreht und kippt, gemalt wird dabei grob (" + StrD(DmDreh, 1) + ", " + StrD(DmKipp, 1) + ")")
      DmZiehen(0, 9999) : Pruefe(Bool(DmKipp = 90), "weiter als senkrecht von oben geht es nicht") : VsZieh = #False
    Case 5 : If SelbsttestFiWarten(SelbsttestDmRuhig()) : ProcedureReturn : EndIf
      Pruefe(SelbsttestDmRuhig(), "nach dem Loslassen kommt das feine Bild")
      VsKnopfDruecken(#VsK_Einpassen) : Pruefe(Bool(Not DmVerstellt() And VsZoom = 1.0), "„Einpassen“ stellt den Blick zurück")
      m = DmMass(VsFlB, VsFlH) : VsZoomen(2.0, VsFlB / 4, VsFlH / 4)      ; der Punkt unter der Maus bleibt stehen
      Pruefe(Bool(VsZoom = 2.0 And Abs(DmX * m * 2 - VsFlB / 4) < 3 And Abs(DmY * m * 2 - VsFlH / 4) < 3), "Zoomen hält den Punkt unter der Maus")
      DmEinpassen() : VsZieh = #True : DmSchieben = #True : DmZiehen(10, -6) : VsZieh = #False : DmSchieben = #False
      Pruefe(Bool(DmX > 0 And DmY < 0 And DmDreh = #Dm_Dreh), "Umschalt + Ziehen verschiebt, dreht aber nicht")
      VsFensterWechseln()
    Case 6 : If SelbsttestFiWarten(SelbsttestDmRuhig()) : ProcedureReturn : EndIf
      Pruefe(Bool(VsEigen And SelbsttestDmRuhig() And DmX > 0 And ImageWidth(VsBild) = VsFlB), "im eigenen Fenster: neu gemalt in dessen Größe, Blick bleibt") : SelbsttestVsFoto(54) : VsFensterWechseln()
      SelbsttestStl(v + "/kasten.stl", 40, 20, 12.5) : VsSchluessel = "" : VsFolgen()
    Case 7 : If SelbsttestFiWarten(SelbsttestDmRuhig()) : ProcedureReturn : EndIf
      Pruefe(Bool(FindString(VsInfo(), "40 × 20 × 12,5 mm") And DmX > 0), "neu gespeichert: neue Maße, der Blick bleibt (" + VsInfo() + ")")
      SelbsttestCursor("text.stl")
    Case 8 : If SelbsttestFiWarten(SelbsttestDmRuhig()) : ProcedureReturn : EndIf
      Pruefe(Bool(FindString(VsInfo(), "12,5 × 8 × 1,25 mm · 1 Dreieck · ") And Not DmVerstellt()), "Textfassung, und eine andere Datei fängt von vorn an (" + VsInfo() + ")") : SelbsttestCursor("gross.stl")
    Case 9 : If SelbsttestFiWarten(Bool(*Dm And VsName = "gross.stl" And VsBild)) : ProcedureReturn : EndIf
      Pruefe(Bool(*Dm And FindString(VsInfo(), "220 × 220 × 3 mm · 580.800 Dreiecke")), "großes Modell (" + VsInfo() + ")")
      VsZieh = #True : t = ElapsedMilliseconds() : For i = 1 To 20 : DmZiehen(7, 1) : Next : t = ElapsedMilliseconds() - t : VsZieh = #False
      Pruefe(Bool(t < 20 * (#Dm_Warten + 45)), "Ziehen hält das Fenster nicht an (20 Schritte in " + Str(t) + " ms, Teiler " + Str(DmTeiler) + ")")
    Case 10 : If SelbsttestFiWarten(SelbsttestDmRuhig()) : ProcedureReturn : EndIf
      Pruefe(SelbsttestDmRuhig(), "… und wird danach fein") : SelbsttestVsFoto(55)
      DmBewegt = 0 : DmDreh = 10 : DmFrisch(0) : teil = *Dm\Laeuft : VsSchliessen()
      Pruefe(Bool(teil And *Dm = 0 And ListSize(DmAlt()) = 1), "Ansicht zu, während noch gemalt wird: Das Modell wartet auf seinen Thread")
    Case 11 : If SelbsttestFiWarten(Bool(ListSize(DmAlt()) = 0)) : ProcedureReturn : EndIf
      Pruefe(Bool(ListSize(DmAlt()) = 0), "… und ist danach freigegeben")
      StaLetzte = -1 : SelbsttestCursor("kaputt.stl") : DoppelklickOeffnen(0)
    Case 12 : If SelbsttestFiWarten(Bool(StaLetzte = #Sta_Programm)) : ProcedureReturn : EndIf
      Pruefe(Bool(StaLetzte = #Sta_Programm And Not VsOffen() And FiRueckfall = ""), "kein lesbares Modell: das Programm des Systems übernimmt") : VsOeffnen()
    Case 13
      Pruefe(Bool(VsOffen() And VsBild = 0 And FindString(VsFehler, "kein STL-Modell")), "… die Leertaste sagt den Grund: " + StringField(VsFehler, 1, #LF$)) : VsSchliessen()
      Einst\ModellInNC = #False : StaLetzte = -1 : SelbsttestCursor("kasten.stl") : DoppelklickOeffnen(0)
    Case 14
      Pruefe(Bool(StaLetzte = #Sta_Programm And Not VsOffen()), "abgeschaltet: STL geht ans Programm des Systems") : VsOeffnen()
    Case 15
      Pruefe(Bool(Not DmAktiv() And FindString(VsFehler, "abgeschaltet")), "… und die Leertaste sagt es") : Einst\ModellInNC = #True : VsSchliessen() : Gehe(0, d)
  EndSelect
EndProcedure

Procedure SelbsttestWeiter()
  Protected *l.Liste = @Seite(0), i, n, *a.Auftrag, d.s = SelbsttestOrdner
  Protected NewList q.s()
  ; Jeder Schritt wartet, bis beide Seiten gelesen und alle Aufträge fertig sind
  If Seite(0)\Laedt Or Seite(1)\Laedt Or Seite(2)\Laedt Or AuftraegeAktiv() > 0 : ProcedureReturn : EndIf
  If Seite(0)\SucheLaeuft Or Seite(1)\SucheLaeuft Or SuchePruefend() Or WzPrueft : ProcedureReturn : EndIf
  If OpLaeuft Or OpZaehlt Or VsKopien Or StaLaufend Or DsLaeuft Or GitWartet(0) Or GitWartet(1) Or GitWartet(2) Or GitAktion : ProcedureReturn : EndIf
  If GroeWarten > ElapsedMilliseconds() And (GroeFehlt(d + "/unter") Or GroeFehlt(d + "/Probe.app")) : ProcedureReturn : EndIf
  If VsOffen() And VsPfad <> "" And (Not VsFertig Or VsWunsch Or VsLaufend) : ProcedureReturn : EndIf
  SelbsttestSchritt + 1
  If SelbsttestSchritt = 2                                    ; nur ein Teil: beim Entwickeln und für gleichzeitige Läufe
    Select GetEnvironmentVariable("SIMPLINC_PB_NUR") : Case "film" : SelbsttestSchritt = 424 : Case "html" : SelbsttestSchritt = 450 : Case "modell" : SelbsttestSchritt = 470 : Case "terminal" : SelbsttestSchritt = 402 : EndSelect
  EndIf
  If SelbsttestSchritt = 402 And GetEnvironmentVariable("SIMPLINC_PB_NUR") = "rest" : SelbsttestSchritt = 490 : EndIf      ; alles vor Terminal und Filmen
  Select SelbsttestSchritt
    Case 1
      Gehe(0, SelbsttestOrdner) : Gehe(1, SelbsttestOrdner + "/unter")
    Case 2
      Pruefe(Bool(*l\Fehler = ""), "Testordner gelesen")
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        Pruefe(Bool(MacEreignisOriginal And Not MacAufbauLaeuft And MacClassGetImplementation(MacObjectGetClass(CocoaMessage(0, 0, "NSApplication sharedApplication")), MacSelRegister("nextEventMatchingMask:untilDate:inMode:dequeue:")) = MacEreignisOriginal), "nach dem Start läuft die Ereignisschleife wieder unverändert")
      CompilerEndIf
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
      SelbsttestCursorRetten()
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
      For i = 1 To Seite(0)\Anzahl - 1 : ListeMarkSetzen(@Seite(0), i, #True) : Next
      tz = ElapsedMilliseconds()
      For i = 1 To 20 : ListeZeichnen(@Seite(0)) : Next
      PrintN("  MESSUNG … alles markiert: " + StrD((ElapsedMilliseconds() - tz) / 20.0, 1) + " ms")
      ClearMap(Seite(0)\Korb())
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
    Case 131 To 144, 146 To 166
      If ProgramParameter(2) <> "--zeigen" : SelbsttestVorschau(SelbsttestSchritt - 130, d) : EndIf
    Case 167 To 186
      If ProgramParameter(2) <> "--zeigen" And ProgramParameter(3) <> "--dialoge" : SelbsttestKlein(SelbsttestSchritt - 166, d) : EndIf
      If SelbsttestSchritt = 175 And ProgramParameter(3) = "--dialoge" And IsWindow(#D_Fenster) : PostEvent(#PB_Event_CloseWindow, #D_Fenster, 0) : EndIf
    Case 145
      If ProgramParameter(3) = "--dialoge"
        CloseWindow(#Fenster_Auftraege)
        Protected f.Frage
        AuftragKonfliktFuellen(@f, d + "/datei0002.txt", d + "/unter/datei0001.txt")
        DialogOffen = #True : DialogKonflikt(@f) : DialogOffen = #False
      EndIf
    Case 196 To 200
      If ProgramParameter(2) <> "--zeigen" And ProgramParameter(3) <> "--dialoge" : SelbsttestWerkzeuge(SelbsttestSchritt - 195, d) : EndIf
    Case 201 To 206
      If ProgramParameter(2) <> "--zeigen" And ProgramParameter(3) <> "--dialoge" : SelbsttestBriefe(SelbsttestSchritt - 200, d) : EndIf
    Case 187 To 189, 191 To 194
      If ProgramParameter(2) <> "--zeigen" And ProgramParameter(3) <> "--dialoge" : SelbsttestSuche(SelbsttestSchritt - 186, d) : EndIf
    Case 190
      If ProgramParameter(3) = "--dialoge"
        ResizeWindow(#Fenster, #PB_Ignore, #PB_Ignore, 760, 820) : Anordnen()
      EndIf
    Case 207 To 246
      If ProgramParameter(2) <> "--zeigen" And ProgramParameter(3) <> "--dialoge" : SelbsttestUmwandeln(SelbsttestSchritt - 206, d) : EndIf
    Case 247 To 276
      If ProgramParameter(2) <> "--zeigen" And ProgramParameter(3) <> "--dialoge" : SelbsttestVergleichen(SelbsttestSchritt - 246, d) : EndIf
    Case 277 To 306
      If ProgramParameter(2) <> "--zeigen" And ProgramParameter(3) <> "--dialoge" : If SelbsttestSchritt % 2 : SelbsttestSichern((SelbsttestSchritt - 275) / 2, d) : EndIf : EndIf
    Case 307 To 366
      If ProgramParameter(2) <> "--zeigen" And ProgramParameter(3) <> "--dialoge" : SelbsttestInternet(SelbsttestSchritt - 306, d) : EndIf
    Case 367 To 373
      If ProgramParameter(2) <> "--zeigen" And ProgramParameter(3) <> "--dialoge" : SelbsttestOptimierer(SelbsttestSchritt - 366, d) : EndIf
    Case 374 To 385
      If ProgramParameter(2) <> "--zeigen" And ProgramParameter(3) <> "--dialoge" : SelbsttestDoppelklick(SelbsttestSchritt - 373, d) : EndIf
    Case 386 To 423                                          ; Linux: Tasten von xdotool brauchen einen Moment, bis sie ankommen
      If ElapsedMilliseconds() - SelbsttestTasteUm < 600 And SelbsttestTasteUm : SelbsttestSchritt - 1 : ProcedureReturn : EndIf
      If ProgramParameter(2) <> "--zeigen" And ProgramParameter(3) <> "--dialoge" : SelbsttestTasten(SelbsttestSchritt - 385, d) : SelbsttestTerminal(SelbsttestSchritt - 401, d) : EndIf
    Case 424 To 449
      If ProgramParameter(2) <> "--zeigen" And ProgramParameter(3) <> "--dialoge" : SelbsttestFilm(SelbsttestSchritt - 423, d) : EndIf
    Case 450 To 469
      If ProgramParameter(2) <> "--zeigen" And ProgramParameter(3) <> "--dialoge" : SelbsttestHtml(SelbsttestSchritt - 449, d) : EndIf
    Case 470 To 489
      If ProgramParameter(2) <> "--zeigen" And ProgramParameter(3) <> "--dialoge" : SelbsttestModell(SelbsttestSchritt - 469, d) : EndIf
    Default
      If SelbsttestSchritt >= IIfI(Bool(ProgramParameter(2) = "--zeigen"), 400, 490)
        If IsWindow(#D_Fenster) : Pruefe(#False, "ein Dialog blieb offen") : PostEvent(#PB_Event_CloseWindow, #D_Fenster, 0) : ProcedureReturn : EndIf      ; sonst hängt der Test darin fest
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
  If GetEnvironmentVariable("SIMPLINC_PB_CONFIG_DIR") <> "" : OpTestVor = Val(GetEnvironmentVariable("SIMPLINC_PB_UHR_VOR")) * 86400 : EndIf      ; Mausprobe: frische Dateien gelten als alt
  ; Einzelinstanz (DeepSeek-Befund 3): Sperre im Einstellungsordner, solange die App läuft
  Global InstanzFd = SysOeffnenSperrdatei(EinstOrdner() + "instanz.lock")
  If InstanzFd < 0 Or SysFlock(InstanzFd, #SYS_LOCK_EX | #SYS_LOCK_NB) <> 0
    MessageRequester(#APPNAME$, #APPNAME$ + " läuft bereits.")
    End 3
  EndIf
  JournalLaden(EinstOrdner() + "journal.json")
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
  MacAufbau(#True)                             ; bis das Fenster zu sehen ist: keine fremden Anfragen dazwischen
  WindowBounds(#Fenster, 560, 460, #PB_Ignore, #PB_Ignore)
  LeserFenster = #Fenster
  AuftragFenster = #Fenster
  DialogHaupt = #Fenster
  KnopfFenster = #Fenster
  If Not n                                     ; gespeicherte Lage genau setzen und ganz in den Monitor holen
    MacFensterSetzen(#Fenster, x, y)
    FensterInsBild(#Fenster)
  EndIf

  CanvasGadget(#G_Leiste, 0, 0, 10, 10)
  CanvasGadget(#G_LeisteGriff, 0, 0, 5, 10)
  CanvasGadget(#G_FilterRahmen, 0, 0, 10, 10)
  StringGadget(#G_Filter, 0, 0, 10, 10, "", #PB_String_BorderLess)
  SetGadgetAttribute(#G_Filter, #PB_String_MaximumLength, 200)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    CocoaMessage(0, GadgetID(#G_Filter), "setPlaceholderString:$", @"Filter …") : CocoaMessage(0, GadgetID(#G_Filter), "setFocusRingType:", 1)      ; den Fokus zeigt der Rahmen
  CompilerElse
    LinFeldHinweis(GadgetID(#G_Filter), "Filter …")
  CompilerEndIf
  TextGadget(#G_FilterTipp, 0, 0, 10, 10, "") : HideGadget(#G_FilterTipp, #True)
  SetGadgetColor(#G_FilterTipp, #PB_Gadget_FrontColor, RGB(128, 128, 128))
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    CocoaMessage(0, GadgetID(#G_FilterTipp), "setDrawsBackground:", #NO)
  CompilerEndIf
  TextGadget(#G_Frei, 0, 0, 10, 10, "")
  CanvasGadget(#G_ListeL, 0, 0, 10, 10, #PB_Canvas_Keyboard)
  CanvasGadget(#G_ListeR, 0, 0, 10, 10, #PB_Canvas_Keyboard)
  CanvasGadget(#G_ListeM, 0, 0, 10, 10, #PB_Canvas_Keyboard)
  CanvasGadget(#G_Griff, 0, 0, 10, 10)
  CanvasGadget(#G_Griff2, 0, 0, 10, 10)
  KnopfNeu(#G_Stop, #Sym_Stopp, "Abbrechen", "Kopieren / Verschieben abbrechen · mit Rückfrage")
  KnopfNeu(#G_Kopieren, #Sym_Kopieren, "Kopieren", "Kopieren · F5")
  KnopfNeu(#G_Verschieben, #Sym_Verschieben, "Verschieben", "Verschieben · F6")
  KnopfNeu(#G_Anfang, #Sym_Anfang, "Zum Anfang", "Zum Anfang der aktiven Dateiseite")
  KnopfNeu(#G_Ende, #Sym_Ende, "Zum Ende", "Zum Ende der aktiven Dateiseite")
  KnopfNeu(#G_Stern, #Sym_Stern, "Lesezeichen", "Lesezeichen / Orte")
  KnopfNeu(#G_Auftraege, #Sym_Liste, "Aufträge", "Aufträge und letzte Ergebnisse")
  KnopfNeu(#G_Papierkorb, #Sym_Papierkorb, "Papierkorb", "In den Papierkorb · F8")
  KnopfNeu(#G_Zahnrad, #Sym_Zahnrad, "Einstellungen", "Einstellungen")
  KnopfNeu(#G_Ansicht, #Sym_Unter, "Anordnung wechseln")
  KnopfNeu(#G_Umwandeln, #Sym_Umwandeln, "Umwandeln", "Markierte Bilder und Videos umwandeln …")
  KnopfNeu(#G_Info, #Sym_Keins, "Info", "Eigenschaften")
  KnopfNeu(#G_Editor, #Sym_Keins, "Editor", "Im Texteditor öffnen (ohne Datei: neuer Text) · F4")
  KnopfNeu(#G_NeuOrdner, #Sym_Keins, "Neuer Ordner", "Neuer Ordner im aktiven Ordner · F7")
  KnopfNeu(#G_NeuDatei, #Sym_Keins, "Neue Datei", "Neue leere Datei im aktiven Ordner")
  KnopfNeu(#G_Packen, #Sym_Keins, "Packen", "Auswahl als ZIP packen")
  KnopfNeu(#G_Auspacken, #Sym_Keins, "Auspacken", "Archiv in einen neuen Ordner auspacken")
  KnopfNeu(#G_Suchen, #Sym_Keins, "Suchen", "Im aktiven Ordner und seinen Unterordnern suchen")
  KnopfNeu(#G_WzKnopf, #Sym_Keins, "Werkzeuge", "Taschenrechner, Briefe, Ordner vergleichen und sichern, eigene Programme") : Knoepfe(Str(#G_WzKnopf))\Werkzeug = #True
  CanvasGadget(#G_Werkzeuge, 0, 0, 10, 10, #PB_Canvas_Keyboard) : HideGadget(#G_Werkzeuge, #True)
  CanvasGadget(#G_Last, 0, 0, 150, 22) : HideGadget(#G_Last, #True)
  WzNeu()
  CanvasGadget(#G_TitelFortschritt, 0, 0, 260, 22)
  GadgetToolTip(#G_TitelFortschritt, "Aufträge & Fortschritt anzeigen (klicken)")
  CanvasGadget(#G_SicherHinweis, 0, 0, 260, 22) : HideGadget(#G_SicherHinweis, #True)
  SetGadgetAttribute(#G_SicherHinweis, #PB_Canvas_Cursor, #PB_Cursor_Hand)
  StringGadget(#G_PfadEingabe, 0, 0, 100, 22, "")
  HideGadget(#G_PfadEingabe, #True)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    MacTitelleisteEinhaengen(@MacPille, #Fenster, #G_TitelFortschritt, 260)
    MacTitelleisteEinhaengen(@MacLast, #Fenster, #G_Last, 150)
    MacTitelleisteEinhaengen(@MacSicher, #Fenster, #G_SicherHinweis, 260)
  CompilerElse
    HideGadget(#G_TitelFortschritt, #True)
  CompilerEndIf
  KnopfSperren(#G_Stop, #True)

  ; Menüleiste (macOS: App-Menü mit Über / Einstellungen / Beenden)
  If CreateMenu(#M_Haupt, WindowID(#Fenster))
    MenuTitle(IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "Ablage", "Datei"))
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
      MenuItem(#PB_Menu_About, "Über " + #APPNAME$)
      MenuItem(#PB_Menu_Preferences, "Einstellungen …")
      MenuItem(#PB_Menu_Quit, "Beenden")
    CompilerElse
      MenuItem(#MP_Einstellungen, "Einstellungen …")
    CompilerEndIf
    MenuItem(#MP_Umbenennen, "Umbenennen …" + #TAB$ + "F2")
    MenuItem(#MP_Bearbeiten, "Im Texteditor bearbeiten" + #TAB$ + "F4")
    MenuItem(#MP_Kopieren, "Kopieren" + #TAB$ + "F5")
    MenuItem(#MP_Verschieben, "Verschieben" + #TAB$ + "F6")
    MenuItem(#MP_NeuerOrdner, "Neuer Ordner …" + #TAB$ + "F7")
    MenuItem(#MP_Papierkorb, "In den Papierkorb …" + #TAB$ + "F8")
    MenuItem(#MP_Rueckgaengig, "Löschen oder Verschieben rückgängig")
    MenuBar()
    MenuItem(#MP_Aktualisieren, "Aktualisieren")
    MenuItem(#MP_PfadEingabeOeffnen, "Pfad eingeben …" + #TAB$ + IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "Cmd+L", "Ctrl+L"))
    MenuItem(#MP_Suchen, "Suchen …" + #TAB$ + IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "Cmd+F", "Ctrl+F"))
    MenuItem(#MP_ServerVerbinden, "Mit Server verbinden …")
    MenuItem(#MP_Auftraege, "Aufträge …")
    MenuTitle("Werkzeuge")
    MenuItem(#MP_Werkzeuge, "Werkzeugleiste ein/aus")
    MenuItem(#MP_Rechner, "Taschenrechner im eigenen Fenster")
    MenuItem(#MP_Briefe, "Briefe und Notizen")
    MenuItem(#MP_InOeffnen, "Internetseiten")
    MenuItem(#MP_Optimierer, "Optimierer")
    MenuItem(#MP_TeOeffnen, "Terminal")
    MenuItem(#MP_Umwandeln, "Bilder und Videos umwandeln …")
    MenuItem(#MP_Vergleichen, "Ordner vergleichen …")
    MenuItem(#MP_SiNeu, "Ordner sichern: neuer Job …")
    MenuTitle("Vorschau")
    MenuItem(#MP_VorOeffnen, "Datei in der Vorschau öffnen …" + #TAB$ + IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "Cmd+O", "Ctrl+O"))
    MenuItem(#MP_VorSpeichern, "Kopie speichern unter …" + #TAB$ + IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "Cmd+S", "Ctrl+S"))
    MenuItem(#MP_VorDrucken, "Drucken …" + #TAB$ + IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "Cmd+P", "Ctrl+P"))
    MenuTitle("Hilfe")
    MenuItem(#MP_Tasten, "Alle Tasten" + #TAB$ + "F1")
  EndIf
  TfBearbeitenMenue() : BrPdfAufraeumen()
  WaFluechtig = Bool(GetEnvironmentVariable("SIMPLINC_PB_CONFIG_DIR") <> "")      ; Proben hinterlassen keine Cookies
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Command | #PB_Shortcut_F, #MP_Suchen)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Command | #PB_Shortcut_L, #MP_PfadEingabeOeffnen)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Command | #PB_Shortcut_O, #MP_VorOeffnen)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Command | #PB_Shortcut_S, #MP_VorSpeichern)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Command | #PB_Shortcut_P, #MP_VorDrucken)
  CompilerElse
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Control | #PB_Shortcut_F, #MP_Suchen)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Control | #PB_Shortcut_L, #MP_PfadEingabeOeffnen)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Control | #PB_Shortcut_O, #MP_VorOeffnen)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Control | #PB_Shortcut_S, #MP_VorSpeichern)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Control | #PB_Shortcut_P, #MP_VorDrucken)
  CompilerEndIf

  FKuerzel(#True)

  BindGadgetEvent(#G_ListeL, @ListeDragStartGebunden(), #PB_EventType_DragStart)
  BindGadgetEvent(#G_ListeR, @ListeDragStartGebunden(), #PB_EventType_DragStart)
  BindGadgetEvent(#G_ListeL, @ListeMausBewegtGebunden(), #PB_EventType_MouseMove)
  BindGadgetEvent(#G_ListeR, @ListeMausBewegtGebunden(), #PB_EventType_MouseMove)
  BindGadgetEvent(#G_ListeM, @ListeDragStartGebunden(), #PB_EventType_DragStart)
  BindGadgetEvent(#G_ListeM, @ListeMausBewegtGebunden(), #PB_EventType_MouseMove)
  BindGadgetEvent(#G_Griff2, @GriffDragStartGebunden(), #PB_EventType_DragStart)
  BindGadgetEvent(#G_Griff, @GriffDragStartGebunden(), #PB_EventType_DragStart)
  BindGadgetEvent(#G_LeisteGriff, @LeisteGriffDragStartGebunden(), #PB_EventType_DragStart)
  BindGadgetEvent(#G_Leiste, @LeisteDragStartGebunden(), #PB_EventType_DragStart)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    MacDragEndeHandler = @DragBeendet()
  CompilerEndIf
  ; Ablegen ebenfalls gebunden: findet es während eines Drag-Vorgangs statt, erreicht es die Hauptschleife ggf. erst später
  BindEvent(#PB_Event_GadgetDrop, @AblegenGebunden(), #Fenster)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    MacZiehRueckruf(#G_ListeL, @AblegeRueckruf())
  CompilerElse
    SetDropCallback(@AblegeRueckruf())
  CompilerEndIf
  EnableGadgetDrop(#G_ListeL, #PB_Drop_Files, #PB_Drag_Copy | #PB_Drag_Move)
  EnableGadgetDrop(#G_ListeR, #PB_Drop_Files, #PB_Drag_Copy | #PB_Drag_Move)
  EnableGadgetDrop(#G_ListeM, #PB_Drop_Files, #PB_Drag_Copy | #PB_Drag_Move)
  EnableGadgetDrop(#G_Leiste, #PB_Drop_Files, #PB_Drag_Copy | #PB_Drag_Link)
  CacheOeffnen()
  LeserSignatur = @SignaturBilden()
  SetEnvironmentVariable("GIT_TERMINAL_PROMPT", "0")          ; git fragt nie unsichtbar nach einem Passwort
  LeserArchiv = @ArcLesen() : SigArchiv = @ArcSignatur()
  LeserCacheText = @CacheTextFuerLeser() : LeserCacheSchreiben = @CacheSchreiben()
  MacLupeEinhaengen(#G_ListeL, @VsLupe())      ; Vorschau: zwei Finger spreizen vergrößert
  TmFenster(#Fenster)                          ; Tasten zuerst ans Terminal, wenn es sie hat
  MacRadEinhaengen(#G_ListeL, @RadGerollt())   ; pixelgenaues Rollen für Listen und Seitenleiste
  MacWiderrufEinhaengen(#G_ListeL, @WiderrufInListe())      ; Cmd+Z in der Dateiliste holt Gelöschtes zurück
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
  MacAufbau(#False)
  HideWindow(#Fenster, #False)
  If Not Selbsttest
    Gehe(0, Einst\PfadLinks)
    Gehe(1, Einst\PfadRechts)
    If FotoModus()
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
  VsMerken() : FpEnde()                          ; ein laufender Film ist sofort still
  BrEnde() : InEnde() : OpEnde() : TeEnde()
  Speichern()
  LeserAnhalten(2000)
  ArcAufraeumen()
  CacheSchliessen()
  ; Nicht mit „End“: Steckt ein Thread noch in ExamineDirectory fest (Laufwerk antwortet nicht, macOS wartet auf eine Freigabe), dreht sich
  ; das Aufräumen von PureBasic (PB_FreeFileSystem) endlos im Kreis, mit voller Prozessorlast. Gespeichert ist hier schon alles.
  SysAusgabeLeeren(0)
  SysSofortEnde(IIfI(Bool(Selbsttest And SelbsttestFehler), 1, 0))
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
      Gehe(s, ziel)
      MeldungZeigen("Ordner nicht mehr vorhanden (Laufwerk ausgeworfen?) – zurück zu " + ziel, 5000)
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
        Case #Fenster_Vorschau : If VsVoll : VsVollbild(#False) : Else : VsSchliessen() : EndIf
        Case #Fenster_Rechner : WzRechnerSchliessen()
        Case #Fenster_Briefe : If Not DialogOffen : BrSchliessen() : EndIf
        Case #Fenster_Internet : If Not DialogOffen : InSchliessen() : EndIf
        Case #Fenster_Terminal : If Not DialogOffen : TeSchliessen() : EndIf
        Case #Fenster : If Not DialogOffen And TeDarfEnden() : Beenden = #True : EndIf
      EndSelect
    Case #PB_Event_SizeWindow
      If EventWindow() = #Fenster_Auftraege : AuftraegeFensterGroesse() : EndIf
      If EventWindow() = #Fenster_Rechner : WzRechnerGroesse() : EndIf
    Case #PB_Event_MoveWindow
      If EventWindow() = #Fenster : AddWindowTimer(#Fenster, 9, 100) : EndIf    ; nach dem Loslassen: anderer Monitor?
    Case #PB_Event_Menu
      If VsVoll And EventMenu() <> #PB_Menu_Quit                    ; im Vollbild gelten nur die Tasten der Ansicht: Niemand soll blind löschen
      ElseIf Not DialogOffen And Not BrKuerzel(EventMenu()) And Not VerdecktSperre(EventMenu()) And Not TastenSperre(EventMenu(), ElapsedMilliseconds()) : MenueEreignis(EventMenu()) : EndIf
    Case #PB_Event_Timer
      If EventWindow() = #Fenster_Auftraege
        AuftraegeFuellen() : AktionTitel()
      ElseIf EventTimer() = 10
        VsTakt()
      ElseIf EventTimer() = #Vs_ZeitGif
        VsGifTakt()
      ElseIf EventTimer() = 3
        RemoveWindowTimer(#Fenster, 3) : Meldung = "" : AktionTitel()
      ElseIf EventTimer() = 5
        GriffTakt()
      ElseIf EventTimer() = 9
        SchirmTakt()
      ElseIf EventTimer() = 8
        LeisteGriffTakt()
      ElseIf EventTimer() = 15
        RastTakt()
      ElseIf EventTimer() = 13
        BrEntwurfSichern()
      ElseIf EventTimer() = #In_Zeitgeber
        InTakt()
      ElseIf EventTimer() = #Te_Zeitgeber
        TeTakt()
      ElseIf EventTimer() = #Op_Zeitgeber
        OpMalen()
      ElseIf EventTimer() = 12
        SucheTakt()
      ElseIf EventTimer() = 11
        LeisteZiehTakt()
      ElseIf EventTimer() = 6
        RemoveWindowTimer(#Fenster, 6)
        TitelPilleZeichnen(#True)
      ElseIf EventTimer() = 7
        If OpLaeuft Or OpZaehlt                                   ; erst fertig suchen lassen
        ElseIf VsOffen()
          If VsFertig And Not VsWunsch And VsLaufend = 0
            FotoTakte + 1
            If FotoTakte = 1 : VsKnopfDruecken(#VsK_Breite) : EndIf
            If FotoTakte = 3                                ; beim zweiten Mal ist die Seite schon scharf nachgezeichnet
              CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
                MacJetztAnzeigen(#Fenster) : MacFensterFoto(#Fenster, GetEnvironmentVariable("SIMPLINC_PB_FOTO"))
              CompilerEndIf
              Beenden = #True
            EndIf
          EndIf
        ElseIf Not Seite(0)\Laedt And Not Seite(1)\Laedt And Not Seite(2)\Laedt And Not GitWartet(0) And Not DsLaeuft And GetEnvironmentVariable("SIMPLINC_PB_FOTO_WERKZEUG") <> "" And FotoTakte < 2
          FotoTakte + 1                                       ; Doku-Bild mit Werkzeugleiste („leiste“) oder Brief („brief“)
          If FotoTakte = 1
            If GetEnvironmentVariable("SIMPLINC_PB_FOTO_WERKZEUG") = "brief" : BrOeffnen()
            ElseIf Left(GetEnvironmentVariable("SIMPLINC_PB_FOTO_WERKZEUG"), 5) = "optim" : WzOeffnen(#Wz_Liste) : OpOeffnen() : If Right(GetEnvironmentVariable("SIMPLINC_PB_FOTO_WERKZEUG"), 1) = "2" : OpDruecken(#OpA_Programme) : EndIf : Else : WzOeffnen(#Wz_Liste) : EndIf
          EndIf
        ElseIf Not Seite(0)\Laedt And Not Seite(1)\Laedt And Not Seite(2)\Laedt And Not GitWartet(0) And Not DsLaeuft And GetEnvironmentVariable("SIMPLINC_PB_FOTO_VORSCHAU") <> ""
          VsOeffnen() : VsDateiZeigen(GetEnvironmentVariable("SIMPLINC_PB_FOTO_VORSCHAU"))
        ElseIf Not Seite(0)\Laedt And Not Seite(1)\Laedt And Not Seite(2)\Laedt And Not GitWartet(0) And Not DsLaeuft
          RemoveWindowTimer(#Fenster, 7)
          ListeMarkSetzen(@Seite(0), 2, #True) : ListeMarkSetzen(@Seite(0), 3, #True)
          If GetEnvironmentVariable("SIMPLINC_PB_FOTO_DIALOG") = "1"
            ; Demo-Aufträge für saubere Dokumentation (nur mit Wegwerf-Konfiguration)
            Protected NewList dq1.s(), NewList dq2.s(), *da1.Auftrag, *da2.Auftrag
            AddElement(dq1()) : dq1() = "/tmp/SimpliNC-Demo/Projekte/Bericht_2026.pdf"
            AddElement(dq1()) : dq1() = "/tmp/SimpliNC-Demo/Projekte/Praesentation.key"
            AddElement(dq1()) : dq1() = "/tmp/SimpliNC-Demo/Projekte/Release_v0.5.zip"
            AddElement(dq1()) : dq1() = "/tmp/SimpliNC-Demo/Projekte/Handbuch.md"
            *da1 = AuftragNeu(#Art_Kopieren, "/tmp/SimpliNC-Demo/Backup", dq1())
            *da1\Status = #St_Laeuft : *da1\DateienGesamt = 8 : *da1\DateienFertig = 5
            *da1\BytesGesamt = 12800000000 : *da1\BytesFertig = 8192000000
            *da1\StartMs = ElapsedMilliseconds() - 28000
            AuftragAktuell(*da1, "/tmp/SimpliNC-Demo/Projekte/Release_v0.5.zip")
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
        FpRest()                                                  ; beendete Filme ganz freigeben
        If ThemaFolgtSystem(Einst\Thema) And Not DialogOffen
          If ThemaSystemDunkel() <> ThemaDunkel
            ThemaAnwenden() : Anordnen() : LeisteZeichnen(@Leiste) : MacJetztAnzeigen(#Fenster)
          EndIf
        EndIf
        If Einst\LastAnzeige And Not DialogOffen : LastTakt() : EndIf
        ; Laufwerke live abgleichen (USB, DMG, Finder-gemountete NAS/Server erscheinen/verschwinden innerhalb 2 s)
        If Not Selbsttest And Not DialogOffen And GetWindowState(#Fenster) <> #PB_Window_Minimize
          OrteStarten(#True)
        EndIf
        If Einst\FilterModus = "leave" And Not DialogOffen And Not Selbsttest And Not MacAppAktiv() : FilterAlleZuruecksetzen() : EndIf
        For g = 0 To 2                               ; stilles Neuladen dauert länger als 1 s → doch „lädt …“ zeigen
          If Seite(g)\Laedt And Seite(g)\LaedtStill And ElapsedMilliseconds() - Seite(g)\LaedtSeit > 1000
            Seite(g)\LaedtStill = #False : ListeZeichnen(@Seite(g))
          EndIf
        Next
        If GetWindowState(#Fenster) <> #PB_Window_Minimize And Not DialogOffen
          GroeTakt() : If GetActiveWindow() >= 0 : GitTakt() : EndIf
        EndIf
        If GetWindowState(#Fenster) <> #PB_Window_Minimize And AuftraegeAktiv() = 0 And Not DialogOffen
          SignaturTakt(IIfS(Bool(SeiteSichtbar(0) And Seite(0)\Suche = ""), Seite(0)\Pfad, ""), IIfS(Bool(SeiteSichtbar(1) And Seite(1)\Suche = ""), Seite(1)\Pfad, ""), IIfS(Bool(SeiteSichtbar(2) And Seite(2)\Suche = ""), Seite(2)\Pfad, ""), Bool(GetActiveWindow() >= 0), Seite(0)\Laedt, Seite(1)\Laedt, Seite(2)\Laedt)
        EndIf
      ElseIf Selbsttest And EventTimer() = 1
        SelbsttestWeiter()
      EndIf
    Case #PB_Event_ActivateWindow
      SigNaechste(0) = 0 : SigNaechste(1) = 0 : SigNaechste(2) = 0            ; zurück in der App: Ordner beim nächsten Takt sofort abgleichen
      If EventWindow() = #Fenster And Not Selbsttest And Not DialogOffen
        OrteNeu()
      EndIf
      If Not DialogOffen And EventWindow() <> #Fenster_Auftraege And IsWindow(#Fenster_Auftraege)
        If MacKlickNeben(#Fenster_Auftraege) : AuftraegeDaneben(EventWindow(), -1, #PB_EventType_LeftButtonDown) : EndIf
      EndIf
    Case #Ereignis_OrdnerGelesen
      If EventData()
        OrdnerGelesen(EventData())
      Else                                                 ; lag in der Ablage (Ziehen), vielleicht schon abgeholt
        Protected ab, *ab
        For ab = 0 To 2 : *ab = LeserAbholen(ab) : If *ab : OrdnerGelesen(*ab) : EndIf : Next
      EndIf
    Case #Ereignis_Orte
      OrteFertig(EventData())
    Case #Ereignis_FreiGelesen
      FreiGelesen(EventData())
    Case #Ereignis_ArchivDatei
      Protected *ad.ArchivDatei = EventData()
      ArchivZuletzt = *ad\Echt
      If *ad\Fehler <> "" : MeldungZeigen("„" + PfadName(*ad\Pfad) + "“: " + ReplaceString(*ad\Fehler, #LF$, " "), 6000) : ProtokollFehler("Archiv", *ad\Pfad + " – " + *ad\Fehler)
      ElseIf Not Selbsttest : MitStandardprogrammOeffnen(*ad\Echt) : EndIf
      FreeStructure(*ad)
    Case #Ereignis_Doppelklick : StaFertig(EventData())
    Case #Ereignis_Ausfuehrbar : StaRechteFertig(EventData())
    Case #Ereignis_Git : GitErgebnis(EventData())
    Case #Ereignis_Groesse
      If GroeFertig(EventData()) : ListenZeichnen() : OpGroesseDa() : EndIf
    Case #Ereignis_Dateisymbol
      If DsFertig(EventData()) : ListenZeichnen() : WzZeichnen() : EndIf
    Case #Ereignis_Werkzeuge : WzGeprueft(EventData())
    Case #Ereignis_Sicherungen : SiGeschautFertig(EventData())
    Case #Ereignis_Optimierer : OpFertig(EventData())
    Case #Ereignis_Vorschau
      VsErgebnis(EventData())
    Case #Ereignis_Modell : DmTakt()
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
    Case #Ereignis_Reste
      MeldungZeigen(Str(EventData()) + IIfS(Bool(EventData() = 1), " angefangene Datei", " angefangene Dateien") + " aus einem abgebrochenen Lauf entfernt.", 6000)
    Case #Ereignis_Ausgeworfen
      Protected *ae.AuswerfenErgebnis = EventData()
      If *ae
        If *ae\Ok
          MeldungZeigen("„" + *ae\Name + "“ wurde sicher ausgeworfen.", 4000)
        Else
          MeldungZeigen("Auswerfen fehlgeschlagen: " + *ae\Fehler, 6000) : ProtokollFehler("Auswerfen", *ae\Name + " – " + *ae\Fehler)
        EndIf
        OrteNeu()
        FreeStructure(*ae)
      EndIf
    Case #PB_Event_Gadget
      If DialogOffen : ProcedureReturn : EndIf
      g = EventGadget() : typ = EventType() : Protected quelle = EventWindow()
      AuftraegeDaneben(quelle, g, typ)
      Select quelle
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
        Case #Fenster_Rechner
          If g = #G_RechnerFenster : WzEreignis(@WzRechner, typ) : EndIf
        Case #Fenster_Briefe
          BrEreignis(g, typ)
        Case #Fenster_Internet
          InEreignis(g, typ)
        Case #Fenster_Terminal
          TeEreignis(g, typ)
        Case #Fenster_Vorschau
          If g = #G_VCanvas : VsEreignis(typ) : ElseIf g = #G_VLeiste : FiLeisteEreignis(typ) : ElseIf g = #G_VFilm : FiBildEreignis(typ) : EndIf
        Default
          If g >= #G_Stop And g <= #G_WzKnopf
            If Not KnopfEreignis(g, typ) : ProcedureReturn : EndIf
          EndIf
          Select g
            Case #G_ListeL : ListenEreignis(0, typ)
            Case #G_ListeR : ListenEreignis(1, typ)
            Case #G_ListeM : ListenEreignis(2, typ)
            Case #G_VCanvas : VsEreignis(typ)
            Case #G_VLeiste : FiLeisteEreignis(typ)
            Case #G_VFilm : FiBildEreignis(typ)
            Case #G_BrKopf To #G_BrBlatt : BrEreignis(g, typ)
            Case #G_InKopf : InEreignis(g, typ)
            Case #G_TeKopf, #G_TeFlaeche : TeEreignis(g, typ)
            Case #G_OpSeite : OpEreignis(typ)
            Case #G_Griff, #G_Griff2
              If Not GriffZiehen : GriffNr = Bool(g = #G_Griff2) : EndIf
              GriffEreignis(typ)
            Case #G_LeisteGriff : LeisteGriffEreignis(typ)
            Case #G_Leiste
              Select LeisteEreignis(@Leiste, #Fenster, typ)
                Case #LSA_Oeffnen
                  If Leiste\KlickPfad <> "" And BrImHaupt() And Not BrSchliessen() : ProcedureReturn : EndIf
                  If Leiste\KlickPfad <> "" And InImHaupt() : InSchliessen() : EndIf
                  If Leiste\KlickPfad <> "" : TeVerstecken() : EndIf
                  If Leiste\KlickPfad <> "" And Not OpSchliessen() : ProcedureReturn : EndIf
                  If Leiste\KlickPfad <> "" And VsAlle() : VsSchliessen() : EndIf
                  If Leiste\KlickPfad <> "" : Gehe(Aktiv, Leiste\KlickPfad) : FokusListe() : EndIf
                Case #LSA_Auswerfen : AuswerfenStarten(Leiste\KlickPfad, PfadName(Leiste\KlickPfad))
                Case #LSA_Ziehen : LeisteDragStartGebunden()
                Case #LSA_Klappen
                  LeisteKlappen(Leiste\KlickGruppe)
                Case #LSA_Kontext
                  LeisteKontextMenue()
              EndSelect
            Case #G_Filter
              FilterEreignis(typ)
            Case #G_FilterRahmen
              FilterRahmenKlick(typ)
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
            Case #G_Umwandeln : AktionUmwandeln()
            Case #G_Stop : AktionStopp()
            Case #G_Auftraege : AuftraegeUmschalten()
            Case #G_Info : AktionInfo()
            Case #G_Editor : AktionEditor()
            Case #G_NeuOrdner : AktionNeuerOrdner()
            Case #G_NeuDatei : AktionNeueDatei()
            Case #G_Packen : AktionPacken()
            Case #G_Auspacken : AktionAuspacken()
            Case #G_Suchen : SucheDialogZeigen()
            Case #G_WzKnopf : WzOeffnen(#Wz_Liste)
            Case #G_Werkzeuge : WzEreignis(@WzHaupt, typ)
            Case #G_Last : LastEreignis(typ)
            Case #G_SicherHinweis : SichHinweisEreignis(typ)
            Case #G_TitelFortschritt : TitelPilleEreignis(typ)
            Case #G_PfadEingabe
              If typ = #PB_EventType_LostFocus : PfadEingabeSchliessen() : EndIf
          EndSelect
          If g >= #G_Stop And g <= #G_WzKnopf : KnopfRuhe(g) : If g = #G_WzKnopf And WzHaupt\Modus : SetActiveGadget(#G_Werkzeuge) : Else : FokusListe() : EndIf : EndIf
      EndSelect
  EndSelect
EndProcedure

; --- Ereignisschleife ------------------------------------------------------------------------------------------------
Starten()
DialogNebenbei = @Verarbeite()
ResteSuchen()
Repeat
  Verarbeite(WaitWindowEvent())
  UwKnopfPflegen()
  FragenAbarbeiten()
  If Beenden And Not Selbsttest
    If Not OpBeendenErlaubt() Or Not AktionBeendenErlaubt() : Beenden = #False : EndIf
  EndIf
Until Beenden
Ende()
