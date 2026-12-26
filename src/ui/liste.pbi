; liste.pbi – selbst gezeichnete Dateiliste auf einem CanvasGadget (Claude, 20.12.2026)
; Aufbau von oben: Pfadleiste · Spaltenkopf · Zeilen · Fußzeile. Eigener Rollbalken rechts.
; Alle Maße in Punkten (pt) werden beim Zeichnen mit dem Faktor S (Pixel je Punkt, Retina = 2 mit -da) skaliert.
; Markierung: Korb voller Pfade je Seite (Map), unabhängig vom Cursor (PLAN, DeepSeek-Festlegung 2).
; Die Liste kennt keine Fenster außer ihrem Canvas; Wünsche an das Hauptprogramm gibt sie als Aktion zurück.
EnableExplicit

Enumeration ListeAktion
  #LA_Nichts
  #LA_Neuzeichnen
  #LA_Aktivieren          ; Klick in die inaktive Seite
  #LA_Oeffnen             ; Cursorzeile öffnen (Ordner betreten bzw. Datei mit Standardprogramm)
  #LA_Doppelklick         ; wie Öffnen, Dateien aber je nach Art zeigen, öffnen oder starten
  #LA_Hoch                ; Ordner darüber
  #LA_SeiteWechseln       ; Tab
  #LA_Kontext             ; Rechtsklick
  #LA_SortGeaendert
  #LA_BreiteGeaendert
  #LA_MarkGeaendert
  #LA_ZiehenStart        ; Datei-Drag beginnt (Hauptprogramm ruft DragFiles)
  #LA_PfadSprung         ; Klick auf ein Brotkrumen-Segment in der Pfadzeile (Ziel in PfadKlickZiel)
  #LA_PfadEingabe        ; Klick rechts in die Pfadzeile → direkte Pfadeingabe öffnen
  #LA_GitMenue           ; Klick auf den Git-Stand in der Fußzeile
  #LA_PfadKontext        ; Rechtsklick auf die Pfadzeile
  #LA_Loeschen           ; Entf, auf dem Mac auch Cmd+Rückschritt
  #LA_TippNichts         ; getippt, aber keine Datei fängt so an
  #LA_Rueckgaengig       ; Cmd+Z bzw. Strg+Z oder der Knopf neben der Meldung
EndEnumeration

Structure PfadSegment
  X1.i
  X2.i
  Text.s
  Ziel.s
EndStructure

Structure Liste
  Gadget.i
  Seite.i
  Pfad.s
  ListenPfad.s              ; Ordner, zu dem Alle()/Zeile() gehören: nach einem Wechsel bis zum Laden noch der alte
  Aktiv.i
  Laedt.i
  LaedtStill.i              ; stilles Neuladen desselben Ordners: kein „lädt …“ (flackerte sonst alle 2 s)
  LaedtSeit.q
  Fehler.s
  Suche.s                   ; Suchtext, solange statt des Ordners Treffer gezeigt werden ("" = normaler Ordner)
  SucheLaeuft.i
  SuchePruefNr.i            ; Lesenummer des laufenden Trefferabgleichs, 0 = keiner
  List Alle.Eintrag()       ; gelesen und sortiert (ohne "..")
  Array Zeile.Eintrag(0)    ; sichtbar: ".." + gefilterte Einträge
  Anzahl.i                  ; Zeilen in Zeile()
  ZaehlOrdner.i             ; für die Fußzeile, beim Übernehmen gezählt (nicht bei jedem Zeichnen)
  ZaehlDateien.i
  ZaehlLinks.i
  Cursor.i
  Oben.i                    ; erste sichtbare Zeile
  Versatz.i                 ; davon schon nach oben weggerollt (Pixel, 0 … ZeileH-1) – weiches Rollen
  BildPos.i                 ; Rollstand (Pixel), Größe und Hover-Zeile, mit denen das Bild auf dem Canvas gezeichnet wurde
  BildB.i
  BildH.i
  BildHover.i
  RadRest.d                 ; noch nicht verrollte Bruchteile eines Pixels
  GitText.s                 ; „main ●3“ für die Fußzeile, leer = kein Git-Projekt
  GitX1.i                   ; klickbarer Bereich dazu (Pixel)
  GitX2.i
  AblZiel.i                 ; Ablegeziel beim Ziehen: 0 = keins, 1 = das ganze Fenster, ab 2 = Zeile + 2
  AblText.s                 ; „Verschieben nach …“ für die Fußzeile
  HoverZeile.i              ; Zeile unter dem Mauszeiger (-1 = keine)
  HoverVoll.s               ; voller Name, wenn er in dieser Zeile gekürzt gezeichnet wurde
  TippJetzt.s               ; gesetzter Tooltip
  Array Such.s(0)           ; Namen für den Filter (NFC, klein), Reihenfolge wie Alle(); nur gültig mit SuchOk
  SuchOk.i
  Map Korb.q()              ; markierte Vollpfade → Dateigröße in Bytes (-1 für Ordner/Apps)
  SortSpalte.i
  SortAuf.i
  Filter.s
  ; Brotkrumen-Geometrie der Pfadzeile (Pixel)
  Array PfadSeg.PfadSegment(0)
  PfadSegAnzahl.i
  PfadEndeX.i
  PfadHover.i               ; -1 = keins, sonst Index in PfadSeg()
  PfadKlickZiel.s
  ; Interaktion
  Wahl.s                    ; vom Benutzer selbst angewählte Zeile (Vollpfad), "" = der Cursor steht nur von allein dort
  ZiehMark.i                ; -1 aus, 0 demarkieren, 1 markieren (Umschalt+Ziehen)
  ZiehSpalte.i              ; -1 aus, sonst Grenze 1..3
  ZiehStartX.i
  ZiehStartBreiteA.i
  ZiehStartBreiteB.i
  ZiehLinks.i               ; Spalte links der gezogenen Grenze: 0 Name, 1 Art, 2 Größe
  ZiehRollen.i              ; Rollbalken wird gezogen
  ZiehRollY.i
  ZiehRollOben.i            ; Rollstand in Pixeln beim Anfassen des Rollbalkens
  KopfKlickSpalte.i
  ZiehKandidat.i            ; Zeile, auf der ein normaler Klick begann (-1 = keiner)
  KontextZeile.i            ; Zeile des letzten Rechtsklicks (-1 = freie Fläche)
  ZiehX.i
  ZiehY.i
  MausEinheit.i             ; -1 unbekannt, 0 Punkte, 1 Pixel (selbst gemessen, siehe ListeMaus)
  ; zuletzt gezeichnete Geometrie (Pixel)
  S.d
  ZeileH.i
  PfadH.i
  KopfH.i
  FussH.i
  RollB.i
  Breite.i
  Hoehe.i
EndStructure

; Gemeinsame Spaltenbreiten (Punkte) und Sichtbarkeit – kommen aus den Einstellungen
Global LBreiteArt.i = 56, LBreiteGroesse.i = 92, LBreiteDatum.i = 154
Global LZeigeArt.i = #True, LZeigeGroesse.i = #True, LZeigeDatum.i = #True
Global LBequem.i = #False
Global LKompakt.i, LOrdnerHervorheben.i = #True, LOrdnerFett.i = #True, LDateienFett.i
Global LKoepfe.i = #True, LPfadzeile.i = #True, LFusszeile.i = #True
Global LMeldung.s                       ; kurze Meldung in der Fußzeile des aktiven Fensters
Global LMeldungKnopf.s, LMeldungX1.i, LMeldungX2.i      ; Knopf rechts daneben („Rückgängig“), "" = keiner
Global LOrdnerGroessen.i                 ; gezählte Ordnergrößen zeigen (groessen.pbi)
Global LEchteSymbole.i                    ; Dateien und Programme mit dem Symbol des Systems
Global LNummern.i                         ; drei Fenster: Nummer 1–3 vorn in der Pfadzeile
Global LFreiText.s                  ; „Frei x / y“ für die Fußzeile der aktiven Seite
Global LFreiBelegt.d = -1.0         ; 0.0..1.0 Belegung für den Speicher-Füllbalken (-1 = unbekannt)
Global LHeute.q                ; Zeitpunkt „jetzt“ fürs Datumsformat (beim Zeichnen gesetzt)

#L_MinSpalte = #Ano_SpalteMin  ; Punkte (Original P-19: 56)
#L_IconB = 18

; Der Ordner der gezeigten Zeilen. Solange ein neuer Ordner lädt, stehen noch die alten Zeilen da: Mit \Pfad träfe „Löschen“
; oder „Öffnen“ dann eine gleichnamige Datei im neuen Ordner.
Procedure.s ListeOrdner(*l.Liste)
  If *l\ListenPfad <> "" : ProcedureReturn *l\ListenPfad : EndIf
  ProcedureReturn *l\Pfad
EndProcedure

Procedure.s ListeEintragPfad(*l.Liste, *e.Eintrag)
  If *e And *e\VollPfad <> "" : ProcedureReturn *e\VollPfad : EndIf
  If *e : ProcedureReturn PfadVerbinden(ListeOrdner(*l), *e\Name) : EndIf
  ProcedureReturn ""
EndProcedure

Procedure.i ListeIstWurzel(*l.Liste)
  ProcedureReturn Bool(PfadNormal(*l\Pfad) = "/")
EndProcedure

; Baut Zeile() aus Alle() + Filter neu. Merkt sich den Cursor über den Namen; gibt es den nicht mehr, kommt er auf Zeile ersatz.
Procedure ListeSichtBauen(*l.Liste, cursorName.s = "", ersatz.i = 0)
  Protected n = 0, cursorVoll.s, muster.s, joker
  If cursorName = "" And *l\Cursor >= 0 And *l\Cursor < *l\Anzahl
    cursorName = *l\Zeile(*l\Cursor)\Name : cursorVoll = *l\Zeile(*l\Cursor)\VollPfad      ; Treffer heißen oft gleich
  EndIf
  ReDim *l\Zeile(ListSize(*l\Alle()) + 1)
  If Not ListeIstWurzel(*l)
    *l\Zeile(0)\Name = ".."
    *l\Zeile(0)\Typ = #Typ_Hoch
    *l\Zeile(0)\Groesse = 0
    *l\Zeile(0)\Datum = 0
    n = 1
  EndIf
  Protected filterNFC.s = SysNFC(*l\Filter), nr = 0
  muster = EtrMuster(filterNFC, @joker)
  If filterNFC <> "" And Not *l\SuchOk              ; Namen einmal vorbereiten statt bei jedem Tastendruck
    ReDim *l\Such(ListSize(*l\Alle()))
    ForEach *l\Alle()
      *l\Such(nr) = LCase(SysNFC(*l\Alle()\Name)) : nr + 1
    Next
    *l\SuchOk = #True
    nr = 0
  EndIf
  *l\HoverZeile = -1
  ForEach *l\Alle()
    nr + 1
    If muster = "" Or EtrMusterPasst(*l\Such(nr - 1), muster, joker)
      *l\Zeile(n) = *l\Alle()
      n + 1
    EndIf
  Next
  *l\Anzahl = n
  *l\Cursor = ClampI(ersatz, 0, MaxI(0, n - 1))
  If cursorName <> ""
    Protected i
    For i = 0 To n - 1
      If *l\Zeile(i)\Name = cursorName And (cursorVoll = "" Or *l\Zeile(i)\VollPfad = cursorVoll) : *l\Cursor = i : Break : EndIf
    Next
  EndIf
  ; Rollposition bleibt beim Neuladen desselben Ordners stehen (Mike 20.12.2026: beim automatischen Aktualisieren sprang
  ; die Liste nach oben); nur in den gültigen Bereich holen. Beim Ordnerwechsel sorgt das Hauptprogramm für den Cursor.
  *l\Oben = ClampI(*l\Oben, 0, MaxI(0, *l\Anzahl - 1))
EndProcedure

Procedure ListeSortieren(*l.Liste)
  *l\SuchOk = #False                                 ; Such() folgt der Reihenfolge von Alle()
  EtrSortieren(*l\Alle(), *l\SortSpalte, *l\SortAuf)
EndProcedure

Procedure ListeZaehlen(*l.Liste, *e.Eintrag)
  Select *e\Typ
    Case #Typ_Ordner : *l\ZaehlOrdner + 1
    Case #Typ_Link : *l\ZaehlLinks + 1
    Default : *l\ZaehlDateien + 1
  EndSelect
EndProcedure

Procedure ListeLeeren(*l.Liste)
  ClearList(*l\Alle()) : *l\ListenPfad = *l\Pfad
  *l\ZaehlOrdner = 0 : *l\ZaehlDateien = 0 : *l\ZaehlLinks = 0
  *l\SuchOk = #False : *l\Wahl = ""
  ListeSichtBauen(*l)
EndProcedure

; Hängt Treffer einer laufenden Suche an; Cursor und Markierung bleiben auf ihren Dateien
Procedure ListeErgaenzen(*l.Liste, List neu.Eintrag())
  ForEach neu()
    LastElement(*l\Alle()) : AddElement(*l\Alle()) : CopyStructure(@neu(), @*l\Alle(), Eintrag)
    ListeZaehlen(*l, @neu())
  Next
  ListeSortieren(*l)
  ListeSichtBauen(*l)
EndProcedure

; Derselbe Ordner wurde neu gelesen, und der Eintrag unter dem Cursor ist weg (gelöscht, verschoben): den Cursor auf den nächsten
; setzen, der noch da ist, sonst auf den davor. Vor ListeSichtBauen aufrufen, solange Zeile() noch den alten Stand hat.
Procedure ListeCursorRetten(*l.Liste, cursorName.s)
  Protected NewMap da.i(), i, name.s, voll.s
  If *l\Cursor < 0 Or *l\Cursor >= *l\Anzahl Or (*l\Zeile(*l\Cursor)\Typ = #Typ_Hoch And cursorName = "..") : ProcedureReturn : EndIf
  name = *l\Zeile(*l\Cursor)\Name : voll = *l\Zeile(*l\Cursor)\VollPfad
  ForEach *l\Alle()
    If (cursorName <> "" And *l\Alle()\Name = cursorName) Or (*l\Alle()\Name = name And *l\Alle()\VollPfad = voll) : ProcedureReturn : EndIf
  Next
  If *l\Zeile(*l\Cursor)\Typ = #Typ_Hoch : ProcedureReturn : EndIf
  ForEach *l\Alle() : da(ListeEintragPfad(*l, @*l\Alle())) = 1 : Next
  For i = *l\Cursor + 1 To *l\Anzahl - 1
    If FindMapElement(da(), ListeEintragPfad(*l, @*l\Zeile(i))) : *l\Cursor = i : ProcedureReturn : EndIf
  Next
  For i = *l\Cursor - 1 To 0 Step -1
    If *l\Zeile(i)\Typ = #Typ_Hoch Or FindMapElement(da(), ListeEintragPfad(*l, @*l\Zeile(i))) : *l\Cursor = i : ProcedureReturn : EndIf
  Next
EndProcedure

; Übernimmt ein Leseergebnis (im Hauptthread). Fehler → Fehlerzeile. Korb verliert verschwundene Einträge des Ordners.
Procedure ListeUebernehmen(*l.Liste, *a.LeseAuftrag, cursorName.s = "")
  Protected praefix.s, rest.s, alt = *l\Cursor, neu = Bool(PfadNormal(*l\ListenPfad) <> PfadNormal(*a\Pfad))
  *l\Laedt = #False
  *l\ListenPfad = *a\Pfad
  *l\Fehler = *a\Fehler
  ClearList(*l\Alle())
  *l\ZaehlOrdner = 0 : *l\ZaehlDateien = 0 : *l\ZaehlLinks = 0
  ForEach *a\Eintraege()
    AddElement(*l\Alle())
    *l\Alle() = *a\Eintraege()
    ListeZaehlen(*l, @*l\Alle())
  Next
  ; Korb: Einträge dieses Ordners, die es nicht mehr gibt, fallen heraus; Größen vorhandener Dateien auffrischen
  If *l\Fehler = "" And MapSize(*l\Korb()) > 0
    Protected NewMap da.q(), key.s
    ForEach *l\Alle()
      key = ListeEintragPfad(*l, @*l\Alle())
      If *l\Alle()\Typ = #Typ_Datei And Not *l\Alle()\App
        da(key) = *l\Alle()\Groesse
      Else
        da(key) = -1
      EndIf
    Next
    praefix = PfadNormal(*l\Pfad)
    If praefix <> "/" : praefix + "/" : EndIf
    ForEach *l\Korb()
      rest = MapKey(*l\Korb())
      If FindMapElement(da(), rest)
        *l\Korb() = da()
      ElseIf *l\Suche <> "" Or StartsWith(rest, praefix) And FindString(Mid(rest, Len(praefix) + 1), "/") = 0
        DeleteMapElement(*l\Korb())
      EndIf
    Next
  EndIf
  ListeSortieren(*l)
  If neu
    *l\Wahl = "" : *l\Cursor = -1                    ; anderer Ordner: nicht auf einen zufällig gleichnamigen Eintrag springen
  ElseIf *l\Fehler = ""
    ListeCursorRetten(*l, cursorName)
    If *l\Cursor <> alt : cursorName = "" : EndIf    ; gefunden: der neue Platz gilt
  EndIf
  ListeSichtBauen(*l, cursorName)
EndProcedure

Procedure.i ListeKorbSichtbar(*l.Liste)
  Protected i, n = 0
  For i = 0 To *l\Anzahl - 1
    If *l\Zeile(i)\Typ <> #Typ_Hoch And FindMapElement(*l\Korb(), ListeEintragPfad(*l, @*l\Zeile(i))) : n + 1 : EndIf
  Next
  ProcedureReturn n
EndProcedure

; --- Geometrie -------------------------------------------------------------------------------------------------------
Procedure.i ListeSichtZeilen(*l.Liste)
  Protected h = *l\Hoehe - *l\PfadH - *l\KopfH - *l\FussH
  If *l\ZeileH <= 0 : ProcedureReturn 1 : EndIf
  ProcedureReturn MaxI(1, h / *l\ZeileH)
EndProcedure

; Beginnt die Liste oben mit einer ganzen Zeile, wird unten keine halbe gezeigt (Mike, 23.12.2026). Beim weichen Rollen dazwischen schon.
Procedure.i ListeGanzeZeilen(*l.Liste)
  ProcedureReturn Bool(*l\Versatz = 0 And *l\Fehler = "" And *l\ZeileH > 0 And *l\Hoehe - *l\PfadH - *l\KopfH - *l\FussH >= *l\ZeileH)
EndProcedure

Procedure ListeCursorZeigen(*l.Liste)
  Protected sicht = ListeSichtZeilen(*l)
  If *l\Cursor <= *l\Oben : *l\Oben = *l\Cursor : *l\Versatz = 0 : EndIf
  If *l\Cursor >= *l\Oben + sicht : *l\Oben = *l\Cursor - sicht + 1 : *l\Versatz = 0 : EndIf
  *l\Oben = ClampI(*l\Oben, 0, MaxI(0, *l\Anzahl - sicht))
EndProcedure

; Weiches Rollen um deltaPx Pixel (positiv = Inhalt nach unten, wie scrollingDeltaY). #True, wenn sich etwas bewegt hat.
Procedure.i ListeRollen(*l.Liste, deltaPx.d)
  Protected alt = *l\Oben * *l\ZeileH + *l\Versatz, ganz
  *l\RadRest + deltaPx
  ganz = Int(*l\RadRest)
  *l\RadRest - ganz
  If ganz = 0 Or *l\ZeileH <= 0 : ProcedureReturn #False : EndIf
  AnoRollenAuf(alt - ganz, *l\ZeileH, *l\Anzahl, *l\Hoehe - *l\PfadH - *l\KopfH - *l\FussH, @*l\Oben, @*l\Versatz)
  *l\HoverZeile = -1
  ProcedureReturn Bool(*l\Oben * *l\ZeileH + *l\Versatz <> alt)
EndProcedure

; Wirksame Spaltenbreiten dieser Liste in Punkten: Benutzerbreiten, in den Platz eingepasst (AnoSpaltenPassen).
; Ausgeblendete Spalten haben 0. Rückgabe #True, wenn die Schrumpf-Automatik greift.
Procedure.i ListeBreiten(*l.Liste, *name.Integer, *art.Integer, *gr.Integer, *dat.Integer)
  Protected S.d = *l\S
  If S <= 0 : S = 1 : EndIf
  *art\i = IIfI(LZeigeArt, LBreiteArt, 0)
  *gr\i = IIfI(LZeigeGroesse, LBreiteGroesse, 0)
  *dat\i = IIfI(LZeigeDatum, LBreiteDatum, 0)
  ProcedureReturn AnoSpaltenPassen(Int((*l\Breite - *l\RollB) / S), *name, *art, *gr, *dat)
EndProcedure

; Spalten-x (Pixel): gibt die linken Kanten zurück. Name nimmt den Rest; ist die Liste zu schmal, geben die Spalten
; Breite ab (Original P-25). Vorher lagen die Spalten dann über dem Namen (Mike 20.12.2026, Bild).
Procedure ListeSpalten(*l.Liste, *xArt.Integer, *xGr.Integer, *xDat.Integer, *ende.Integer)
  Protected S.d = *l\S, rechts = *l\Breite - *l\RollB, name, art, gr, dat, bArt, bGr, bDat, nameB
  If S <= 0 : S = 1 : EndIf
  ListeBreiten(*l, @name, @art, @gr, @dat)
  bArt = Int(art * S) : bGr = Int(gr * S) : bDat = Int(dat * S)
  nameB = rechts - bArt - bGr - bDat                    ; passt alles, endet die letzte Spalte genau am Rand
  If nameB < Int(name * S) : nameB = Int(name * S) : EndIf   ; sonst bleibt der Name, rechts wird abgeschnitten
  *xArt\i = nameB
  *xGr\i = *xArt\i + bArt
  *xDat\i = *xGr\i + bGr
  *ende\i = *xDat\i + bDat
EndProcedure

; --- Zeichnen --------------------------------------------------------------------------------------------------------
Procedure ListeIcon(x.i, y.i, h.i, typ.i, farbe.i, S.d)
  Protected b.i, hh.i, oy.i
  If LKompakt
    b = Int(11 * S) : hh = Int(9 * S)
  Else
    b = Int(14 * S) : hh = Int(11 * S)
  EndIf
  If h > Int(8 * S) And hh > h - Int(4 * S) : hh = MaxI(Int(7 * S), h - Int(4 * S)) : EndIf
  oy = y + (h - hh) / 2
  Select typ
    Case #Typ_Ordner, #Typ_Hoch
      If typ = #Typ_Hoch : ProcedureReturn : EndIf
      RoundBox(x, oy + Int(2 * S), b, hh - Int(2 * S), Int(2 * S), Int(2 * S), farbe)
      RoundBox(x, oy, b / 2, Int(3.5 * S), Int(1 * S), Int(1 * S), farbe)
    Default
      DrawingMode(#PB_2DDrawing_Outlined)
      Box(x + Int(1.5 * S), oy - Int(1 * S), b - Int(3 * S), hh + Int(2 * S), farbe)
      DrawingMode(#PB_2DDrawing_Transparent)
      Line(x + Int(3.5 * S), oy + Int(2.5 * S), MaxI(1, b - Int(7 * S)), 1, farbe)
      Line(x + Int(3.5 * S), oy + Int(5 * S), MaxI(1, b - Int(7 * S)), 1, farbe)
      If typ = #Typ_Link
        DrawText(x + b - Int(5 * S), oy + hh - Int(6 * S), "↗", farbe)
      EndIf
  EndSelect
EndProcedure

; Zerlegt einen Pfad in klickbare Brotkrumen (~/Projects/SimpliNcPB → "~", "Projects", "SimpliNcPB").
Procedure ListePfadSegmenteBauen(*l.Liste)
  Protected p.s = PfadNormal(*l\Pfad), heim.s = PfadNormal(GetHomeDirectory())
  Protected rest.s, kum.s, teil.s, n = 0, i, anzahlTeile
  If p = "" : p = "/" : EndIf
  Protected NewList segs.PfadSegment()
  If p = heim Or StartsWith(p, heim + "/")
    AddElement(segs()) : segs()\Text = "~" : segs()\Ziel = heim
    kum = heim
    If Len(p) > Len(heim) + 1 : rest = Mid(p, Len(heim) + 2) : EndIf
  Else
    AddElement(segs()) : segs()\Text = "/" : segs()\Ziel = "/"
    kum = ""
    If p <> "/" : rest = Mid(p, 2) : EndIf
  EndIf
  If rest <> ""
    anzahlTeile = CountString(rest, "/") + 1
    For i = 1 To anzahlTeile
      teil = StringField(rest, i, "/")
      If teil <> ""
        kum + "/" + teil
        AddElement(segs()) : segs()\Text = teil : segs()\Ziel = kum
      EndIf
    Next
  EndIf
  *l\PfadSegAnzahl = ListSize(segs())
  ReDim *l\PfadSeg(MaxI(0, *l\PfadSegAnzahl - 1))
  i = 0
  ForEach segs()
    *l\PfadSeg(i) = segs()
    i + 1
  Next
EndProcedure

Procedure.i ListePfadSegmentBei(*l.Liste, mx.i, my.i)
  Protected i
  If *l\PfadH <= 0 Or my < 0 Or my >= *l\PfadH : ProcedureReturn -1 : EndIf
  For i = 0 To *l\PfadSegAnzahl - 1
    If *l\PfadSeg(i)\X2 > *l\PfadSeg(i)\X1 And mx >= *l\PfadSeg(i)\X1 And mx <= *l\PfadSeg(i)\X2
      ProcedureReturn i
    EndIf
  Next
  ProcedureReturn -1
EndProcedure

; Kürzt text auf breite Pixel und hängt „…“ an. Die passende Länge wird durch Halbieren gesucht: Zeichen für Zeichen
; kürzen kostete bei langen Namen je Zeile über hundert Textmessungen (1000 lange Namen: 20 ms je Bild statt 3 ms,
; gemessen 20.12.2026).
Procedure ListeTextKurzMessen(text.s, breite.i, *gekuerzt.String)
  Protected unten.i, oben.i, mitte.i
  If breite <= 0 : *gekuerzt\s = "" : ProcedureReturn : EndIf      ; kein Platz: nichts (vorher lief der ganze Text über)
  If TextWidth(text) <= breite
    *gekuerzt\s = text : ProcedureReturn
  EndIf
  If TextWidth("…") > breite : *gekuerzt\s = "" : ProcedureReturn : EndIf
  unten = 1 : oben = Len(text) - 1
  While unten < oben
    mitte = (unten + oben + 1) / 2
    If TextWidth(Left(text, mitte) + "…") <= breite : unten = mitte : Else : oben = mitte - 1 : EndIf
  Wend
  *gekuerzt\s = Left(text, unten) + "…"
EndProcedure

; Gemerkte Kürzungen: TextWidth kostet mit der Systemschrift 11 µs (Helvetica 2,5 µs), je Zeile fünfmal (gemessen
; 22.12.2026). Schlüssel = Schrift, Platz, Text. LKurzLeeren() bei neuer Schrift oder anderem Maßstab.
Structure KurzText
  Text.s
  Breite.i
EndStructure
Global NewMap LKurz.KurzText(4096)
Global LSchriftJetzt.i, LKurzBreite.i, LKurzMass.d
Procedure LKurzLeeren()
  ClearMap(LKurz())
EndProcedure

Procedure ListeSchrift(id.i)                  ; Schrift nur bei echtem Wechsel setzen (nach StartDrawing: LSchriftJetzt = 0)
  If id <> LSchriftJetzt : DrawingFont(id) : LSchriftJetzt = id : EndIf
EndProcedure

; Wie ListeTextKurzMessen, aber gemerkt; die Breite des Ergebnisses steht danach in LKurzBreite.
Procedure ListeTextKurz(text.s, breite.i, *gekuerzt.String)
  Protected schluessel.s = Hex(LSchriftJetzt) + "|" + Str(breite) + "|" + text
  If FindMapElement(LKurz(), schluessel) = 0
    If MapSize(LKurz()) > 8000 : ClearMap(LKurz()) : EndIf
    ListeTextKurzMessen(text, breite, *gekuerzt)
    AddMapElement(LKurz(), schluessel, #PB_Map_NoElementCheck)
    LKurz()\Text = *gekuerzt\s
    LKurz()\Breite = TextWidth(*gekuerzt\s)
  EndIf
  *gekuerzt\s = LKurz()\Text
  LKurzBreite = LKurz()\Breite
EndProcedure

; Verschiebt die Bildzeilen y0 … y1-1 um roll Pixel nach oben (negativ: nach unten), direkt im Bildspeicher (0,1 ms statt
; neu zeichnen). Nur zwischen StartDrawing und StopDrawing. Rückgabe #False, wenn der Bildspeicher nicht erreichbar ist.
Procedure.i ListeBildSchieben(hoehe.i, y0.i, y1.i, roll.i)
  Protected *p = DrawingBuffer(), zeile.i = DrawingBufferPitch(), von.i, nach.i, n.i = y1 - y0 - Abs(roll)
  If *p = 0 Or zeile <= 0 Or n <= 0 : ProcedureReturn #False : EndIf
  If roll > 0 : von = y0 + roll : nach = y0 : Else : von = y0 : nach = y0 - roll : EndIf
  If DrawingBufferPixelFormat() & #PB_PixelFormat_ReversedY       ; Speicher läuft von unten nach oben
    von = hoehe - von - n : nach = hoehe - nach - n
  EndIf
  MoveMemory(*p + von * zeile, *p + nach * zeile, n * zeile)
  ProcedureReturn #True
EndProcedure

; nurRollen: Seit dem letzten Zeichnen hat sich höchstens der Rollstand geändert → Bild verschieben und nur den frei
; gewordenen Streifen zeichnen. Passt etwas nicht (Größe, Hover, zu weit gerollt), wird voll gezeichnet.
Procedure ListeZeichnen(*l.Liste, nurRollen.i = #False)
  Protected S.d, i, y, z, xArt, xGr, xDat, ende, bg, fg, vg, ty, txt.s, k.String, sicht, korb, linie, rund, einzug, zh, th, zaehlO, zaehlD, zaehlL, st
  Protected pos, roll, y0, y1, y2, streifenY, streifenH, rand, nr.s
  Protected pfadText.s, fuss.s, ziel, rbH, rbY, pad, iconB, korbBytes.q, korbDateien.i
  Protected gross.q, mehr, bild, px, band, bandText, bandPfad, bandH, syFett, letzteB, sep.s, sepB, zusatz.s, zusatzB, maxB, startIdx, sx, sy, sw, j, gesB, barB, barH, barX, barY, barW, barFarbe, freiX
  If Not IsGadget(*l\Gadget) : ProcedureReturn : EndIf
  If Not StartDrawing(CanvasOutput(*l\Gadget)) : ProcedureReturn : EndIf
  *l\Breite = OutputWidth()
  *l\Hoehe = OutputHeight()
  S = *l\Breite / MaxD(1, GadgetWidth(*l\Gadget))
  If S < 1 : S = 1 : EndIf
  *l\S = S
  If S <> LKurzMass : LKurzLeeren() : LKurzMass = S : EndIf      ; anderer Monitor-Maßstab: Breiten neu messen
  LSchriftJetzt = 0
  ListeSchrift(SchriftNormal\Id)
  ; Zeilenabstand wie Original: kompakt / normal / bequem
  If LKompakt : pad = Int(2 * S) : ElseIf LBequem : pad = Int(10 * S) : Else : pad = Int(6 * S) : EndIf
  *l\ZeileH = TextHeight("Ägy") + pad
  *l\PfadH = IIfI(LPfadzeile, TextHeight("Ägy") + Int(IIfI(ThemaDeutlich, 12, 6) * S), 0)
  *l\KopfH = IIfI(LKoepfe, TextHeight("Ägy") + Int(4 * S), 0)
  *l\FussH = IIfI(LFusszeile, TextHeight("Ägy") + Int(4 * S), 0)
  *l\RollB = Int(9 * S)
  LHeute = Date()
  i = MaxI(0, *l\Anzahl - ListeSichtZeilen(*l))
  If *l\Oben >= i Or *l\Versatz >= *l\ZeileH : *l\Oben = ClampI(*l\Oben, 0, i) : *l\Versatz = 0 : EndIf
  ListeSpalten(*l, @xArt, @xGr, @xDat, @ende)

  bg = IIfI(*l\Aktiv, Farbe\Liste, Farbe\ListeInaktiv)
  linie = ThemaMischen(bg, Farbe\Trenner, 0.38)          ; ruhige Trennlinien
  pos = *l\Oben * *l\ZeileH + *l\Versatz
  y0 = *l\PfadH + *l\KopfH : y1 = *l\Hoehe - *l\FussH
  rand = IIfI(*l\Aktiv, 2, MaxI(1, Int(S)))                              ; der Rahmen wandert beim Rollen nicht mit
  y0 = MaxI(rand, y0) : y1 = MinI(*l\Hoehe - rand, y1)
  streifenY = *l\PfadH + *l\KopfH : streifenH = *l\Hoehe - *l\FussH - streifenY
  roll = pos - *l\BildPos
  ; Auf ganzen Zeilen bleibt der Rest unter der letzten leer: Er wandert nicht mit. Von ganz auf angeschnitten (und zurück) hilft nur voll zeichnen.
  y2 = y1 : If *l\Versatz = 0 : y2 = MinI(y1, streifenY + ListeSichtZeilen(*l) * *l\ZeileH) : EndIf
  If nurRollen And roll <> 0 And Bool(*l\Versatz = 0) = Bool(*l\BildPos % *l\ZeileH = 0) And *l\Fehler = "" And *l\BildHover < 0 And *l\HoverZeile < 0 And *l\BildB = *l\Breite And *l\BildH = *l\Hoehe And Abs(roll) < (y2 - y0) / 2
    nurRollen = ListeBildSchieben(*l\Hoehe, y0, y2, roll)
  Else
    nurRollen = #False
  EndIf
  *l\BildPos = pos : *l\BildB = *l\Breite : *l\BildH = *l\Hoehe : *l\BildHover = *l\HoverZeile
  If nurRollen
    If roll > 0 : streifenY = y2 - roll : streifenH = roll : Else : streifenY = y0 : streifenH = -roll : EndIf
    Box(0, streifenY, *l\Breite, streifenH, bg)
    Box(*l\Breite - *l\RollB, y0, *l\RollB, y1 - y0, bg)
  Else
    Box(0, 0, *l\Breite, *l\Hoehe, bg)
  EndIf
  DrawingMode(#PB_2DDrawing_Transparent)

  ; Pfadleiste mit klickbaren Brotkrumen („~ › Projects › SimpliNcPB › src“)
  If *l\PfadH
    bandH = *l\PfadH
    If ThemaDeutlich
      band = IIfI(*l\Aktiv, Farbe\BandAktiv, Farbe\BandInaktiv)
      bandText = IIfI(*l\Aktiv, Farbe\BandAktivText, Farbe\BandInaktivText)
      bandPfad = IIfI(*l\Aktiv, Farbe\BandAktivPfad, Farbe\BandInaktivPfad)
      bandH - Int(2 * S)                                   ; Fuge: trennt den Balken von der Cursorzeile darunter
      Box(0, bandH, *l\Breite, *l\PfadH - bandH, Farbe\Fenster)
    Else
      band = IIfI(*l\Aktiv, ThemaMischen(Farbe\PfadAktiv, Farbe\Akzent, 0.18), ThemaMischen(Farbe\PfadInaktiv, Farbe\Linie, 0.45))
      bandText = IIfI(*l\Aktiv, Farbe\Text, Farbe\TextGedimmt)
      bandPfad = Farbe\TextGedimmt
    EndIf
    Box(0, 0, *l\Breite, bandH, band)
    ListePfadSegmenteBauen(*l)
    ListeSchrift(SchriftFett\Id) : syFett = (bandH - TextHeight("Ägy")) / 2
    ListeSchrift(SchriftKlein\Id)
    sep = " › " : sepB = TextWidth(sep)
    sx = Int(8 * S) : sy = (bandH - TextHeight("Ägy")) / 2
    If LNummern
      ; Nummer wie in den Menüs („Fenster 2 (Mitte)“): oben 1, Mitte 2, unten 3
      nr = StringField("1|3|2", *l\Seite + 1, "|")
      If ThemaDeutlich : ListeSchrift(SchriftFett\Id) : EndIf
      sw = TextWidth(nr)
      If ThemaDeutlich
        RoundBox(Int(5 * S), Int(3 * S), sw + Int(12 * S), bandH - Int(6 * S), Int(4 * S), Int(4 * S), bandText)
        DrawText(Int(11 * S), syFett, nr, band)
      Else
        RoundBox(Int(5 * S), Int(3 * S), sw + Int(10 * S), bandH - Int(6 * S), Int(4 * S), Int(4 * S), IIfI(*l\Aktiv, Farbe\Akzent, Farbe\TextGedimmt))
        DrawText(Int(10 * S), sy, nr, Farbe\Liste)
      EndIf
      ListeSchrift(SchriftKlein\Id)
      sx = sw + Int(22 * S)
    EndIf
    zusatz = ""
    If *l\Laedt And Not *l\LaedtStill : zusatz + "   · lädt …" : EndIf
    If *l\Suche <> "" : zusatz + "   · Suche: „" + *l\Suche + "“" + IIfS(*l\SucheLaeuft, " läuft …", "") + " (Esc: zurück)" : EndIf
    If *l\Filter <> "" : zusatz + "   · Filter: " + *l\Filter : EndIf
    zusatzB = IIfI(Bool(zusatz <> ""), TextWidth(zusatz), 0)
    maxB = *l\Breite - sx - Int(8 * S) - zusatzB
    ; Prüfen, ob alle Segmente passen; sonst mittlere ab Index 1 ausblenden („~ › … › eltern › aktuell“)
    letzteB = 0
    If *l\PfadSegAnzahl > 0
      If ThemaDeutlich : ListeSchrift(SchriftFett\Id) : EndIf          ; der Ordnername selbst größer und fett
      letzteB = TextWidth(*l\PfadSeg(*l\PfadSegAnzahl - 1)\Text)
      ListeSchrift(SchriftKlein\Id)
    EndIf
    gesB = letzteB
    For j = 0 To *l\PfadSegAnzahl - 2
      gesB + TextWidth(*l\PfadSeg(j)\Text) + sepB
    Next
    startIdx = 1
    If gesB > maxB And *l\PfadSegAnzahl > 2
      Protected festB = TextWidth(*l\PfadSeg(0)\Text) + sepB + TextWidth("…") + sepB
      gesB = festB + letzteB
      startIdx = *l\PfadSegAnzahl - 1
      While startIdx > 1 And gesB + sepB + TextWidth(*l\PfadSeg(startIdx - 1)\Text) <= maxB
        startIdx - 1
        gesB + sepB + TextWidth(*l\PfadSeg(startIdx)\Text)
      Wend
    EndIf
    ClipOutput(0, 0, *l\Breite - Int(4 * S), bandH)
    For j = 0 To *l\PfadSegAnzahl - 1
      *l\PfadSeg(j)\X1 = 0 : *l\PfadSeg(j)\X2 = 0
    Next
    For j = 0 To *l\PfadSegAnzahl - 1
      If j > 0 And j < startIdx
        If j = 1
          DrawText(sx, sy, sep, bandPfad) : sx + sepB
          DrawText(sx, sy, "…", bandPfad) : sx + TextWidth("…")
        EndIf
        Continue
      EndIf
      If j > 0
        DrawText(sx, sy, sep, bandPfad) : sx + sepB
      EndIf
      ty = sy : fg = bandPfad : sw = TextWidth(*l\PfadSeg(j)\Text)
      If j = *l\PfadSegAnzahl - 1
        sw = letzteB : fg = bandText
        If ThemaDeutlich : ty = syFett : ListeSchrift(SchriftFett\Id) : EndIf
      EndIf
      *l\PfadSeg(j)\X1 = sx - Int(2 * S)
      *l\PfadSeg(j)\X2 = sx + sw + Int(2 * S)
      If j = *l\PfadHover And *l\PfadSeg(j)\Ziel <> ""
        RoundBox(sx - Int(3 * S), Int(2 * S), sw + Int(6 * S), bandH - Int(4 * S), Int(3 * S), Int(3 * S), Farbe\Hover)
        fg = Farbe\Akzent
      EndIf
      DrawText(sx, ty, *l\PfadSeg(j)\Text, fg)
      ListeSchrift(SchriftKlein\Id)
      sx + sw
    Next
    *l\PfadEndeX = sx
    If zusatz <> ""
      DrawText(sx, sy, zusatz, bandPfad)
    EndIf
    UnclipOutput()
  Else
    *l\PfadSegAnzahl = 0 : *l\PfadEndeX = 0
  EndIf

  ; Spaltenkopf
  y = *l\PfadH
  If *l\KopfH
  Box(0, y, *l\Breite, *l\KopfH, Farbe\Kopf)
  Line(0, y + *l\KopfH - 1, *l\Breite, 1, Farbe\Trenner)
  ClipOutput(0, y, *l\Breite - *l\RollB, *l\KopfH)
  ty = y + (*l\KopfH - TextHeight("Ä")) / 2
  txt = "Name" : If *l\SortSpalte = #Spalte_Name : txt + IIfS(*l\SortAuf, " ▲", " ▼") : EndIf
  ListeTextKurz(txt, xArt - Int(12 * S), @k)
  DrawText(Int(8 * S), ty, k\s, Farbe\KopfText)
  If LZeigeArt
    txt = "Art" : If *l\SortSpalte = #Spalte_Art : txt + IIfS(*l\SortAuf, " ▲", " ▼") : EndIf
    ListeTextKurz(txt, xGr - xArt - Int(10 * S), @k)
    DrawText(xArt + Int(6 * S), ty, k\s, Farbe\KopfText)
    Line(xArt, y + Int(3 * S), 1, *l\KopfH - Int(6 * S), Farbe\Trenner)
  EndIf
  If LZeigeGroesse
    txt = "Größe" : If *l\SortSpalte = #Spalte_Groesse : txt + IIfS(*l\SortAuf, " ▲", " ▼") : EndIf
    ListeTextKurz(txt, xDat - xGr - Int(14 * S), @k)
    DrawText(xDat - Int(8 * S) - TextWidth(k\s), ty, k\s, Farbe\KopfText)
    Line(xGr, y + Int(3 * S), 1, *l\KopfH - Int(6 * S), Farbe\Trenner)
  EndIf
  If LZeigeDatum
    txt = "Datum" : If *l\SortSpalte = #Spalte_Datum : txt + IIfS(*l\SortAuf, " ▲", " ▼") : EndIf
    ListeTextKurz(txt, ende - xDat - Int(12 * S), @k)
    DrawText(xDat + Int(8 * S), ty, k\s, Farbe\KopfText)
    Line(xDat, y + Int(3 * S), 1, *l\KopfH - Int(6 * S), Farbe\Trenner)
  EndIf
  UnclipOutput()
  EndIf

  ; Zeilen
  y = *l\PfadH + *l\KopfH
  sicht = ListeSichtZeilen(*l)
  ListeSchrift(SchriftNormal\Id)
  th = TextHeight("Ä")
  ClipOutput(0, streifenY, *l\Breite - *l\RollB, MaxI(1, streifenH))
  If *l\Fehler <> ""
    DrawText(Int(12 * S), y + Int(10 * S), "⚠ " + *l\Fehler, Farbe\Fehler)
    y + *l\ZeileH + Int(10 * S)
  EndIf
  rund = Int(4 * S) : einzug = Int(3 * S)
  zh = *l\ZeileH - 1
  j = *l\Oben + sicht + 1 : If ListeGanzeZeilen(*l) : j = *l\Oben + sicht - 1 : EndIf
  For i = *l\Oben To MinI(*l\Anzahl - 1, j)
    z = y + (i - *l\Oben) * *l\ZeileH - *l\Versatz
    If z + *l\ZeileH <= streifenY Or z >= streifenY + streifenH : Continue : EndIf
    korb = Bool(*l\Zeile(i)\Typ <> #Typ_Hoch And FindMapElement(*l\Korb(), ListeEintragPfad(*l, @*l\Zeile(i))))
    If *l\Zeile(i)\Typ = #Typ_Ordner Or *l\Zeile(i)\Typ = #Typ_Hoch
      fg = IIfI(LOrdnerHervorheben, Farbe\Ordner, Farbe\Datei)
    Else
      fg = Farbe\Datei
    EndIf
    vg = Farbe\TextGedimmt
    If korb
      RoundBox(einzug, z, *l\Breite - *l\RollB - 2 * einzug, zh, rund, rund, Farbe\Markiert)
      fg = Farbe\MarkiertText : vg = Farbe\MarkiertText
    ElseIf i = *l\Cursor
      If *l\Aktiv
        RoundBox(einzug, z, *l\Breite - *l\RollB - 2 * einzug, zh, rund, rund, Farbe\Cursor)
        fg = Farbe\CursorText : vg = Farbe\CursorText
      Else
        DrawingMode(#PB_2DDrawing_Outlined)
        RoundBox(einzug, z, *l\Breite - *l\RollB - 2 * einzug, zh, rund, rund, Farbe\Cursor)
        DrawingMode(#PB_2DDrawing_Transparent)
      EndIf
    Else
      If i = *l\HoverZeile
        RoundBox(einzug, z, *l\Breite - *l\RollB - 2 * einzug, zh, rund, rund, ThemaMischen(bg, Farbe\Hover, 0.6))
      EndIf
      Line(einzug, z + *l\ZeileH - 1, *l\Breite - *l\RollB - 2 * einzug, 1, linie)
    EndIf
    ty = z + (*l\ZeileH - th) / 2
    If (*l\Zeile(i)\Typ = #Typ_Ordner And LOrdnerFett) Or (*l\Zeile(i)\Typ <> #Typ_Ordner And *l\Zeile(i)\Typ <> #Typ_Hoch And LDateienFett)
      ListeSchrift(SchriftFett\Id)
    Else
      ListeSchrift(SchriftNormal\Id)
    EndIf
    ; Häkchen bei Markierten
    iconB = IIfI(LKompakt, 14, #L_IconB)
    If korb : DrawText(Int(4 * S), ty, "✓", fg) : EndIf
    bild = 0
    If LEchteSymbole And (*l\Zeile(i)\Typ = #Typ_Datei Or *l\Zeile(i)\Typ = #Typ_Link)
      px = MinI(Int(IIfI(LKompakt, 14, 17) * S), *l\ZeileH - Int(2 * S))
      bild = DsBild(*l\Zeile(i)\Name, *l\Zeile(i)\App, ListeEintragPfad(*l, @*l\Zeile(i)), px)
    EndIf
    If bild
      DrawAlphaImage(ImageID(bild), Int(15 * S), z + (*l\ZeileH - px) / 2)
      If *l\Zeile(i)\Typ = #Typ_Link : DrawText(Int(15 * S) + px - Int(6 * S), z + *l\ZeileH - TextHeight("↗"), "↗", fg) : EndIf
    Else
      ListeIcon(Int(16 * S), z, *l\ZeileH, *l\Zeile(i)\Typ, fg, S)
    EndIf
    ListeTextKurz(*l\Zeile(i)\Name, xArt - Int((16 + iconB + 8) * S), @k)
    If i = *l\HoverZeile : *l\HoverVoll = IIfS(Bool(k\s <> *l\Zeile(i)\Name), *l\Zeile(i)\Name, "") : EndIf
    DrawText(Int((16 + iconB + 4) * S), ty, k\s, fg)
    If *l\Zeile(i)\Ort <> ""                              ; Treffer der Suche: Unterordner grau dahinter
      If i = *l\HoverZeile : *l\HoverVoll = *l\Zeile(i)\VollPfad : EndIf
      sw = Int((16 + iconB + 14) * S) + LKurzBreite
      ListeSchrift(SchriftKlein\Id)
      ListeTextKurz("in " + *l\Zeile(i)\Ort, xArt - sw - Int(8 * S), @k)
      If Len(k\s) > 5 : DrawText(sw, z + (*l\ZeileH - TextHeight("Äg")) / 2, k\s, vg) : EndIf
    EndIf
    ListeSchrift(SchriftNormal\Id)
    If *l\Zeile(i)\Typ <> #Typ_Hoch
      If LZeigeArt
        ListeTextKurz(EtrArt(@*l\Zeile(i)), xGr - xArt - Int(10 * S), @k)
        DrawText(xArt + Int(6 * S), ty, k\s, vg)
      EndIf
      If LZeigeGroesse
        ; Ordner: leer statt „?“ (Mike 22.12.2026, vorher wie Original P-14), App „—“, mit eingeschalteter Zählung beide leer, bis die Größe da ist, Datei Größe
        If *l\Zeile(i)\Typ = #Typ_Ordner Or *l\Zeile(i)\App
          txt = IIfS(Bool(*l\Zeile(i)\App And Not LOrdnerGroessen), "—", "")
          If LOrdnerGroessen
            gross = GroeLesen(ListeEintragPfad(*l, @*l\Zeile(i)), @mehr)
            If gross >= 0 : txt = IIfS(mehr, "> ", "") + FmtGroesse(gross) : EndIf
          EndIf
        Else
          txt = FmtGroesse(*l\Zeile(i)\Groesse)
        EndIf
        ListeTextKurz(txt, xDat - xGr - Int(14 * S), @k)
        If k\s <> "" : DrawText(xDat - Int(8 * S) - LKurzBreite, ty, k\s, vg) : EndIf
      EndIf
      If LZeigeDatum
        txt = "—"
        For st = 0 To 2                                      ; zu schmal: erst kürzer schreiben, dann abschneiden
          If *l\Zeile(i)\Datum : txt = FmtDatumStufe(*l\Zeile(i)\Datum, LHeute, st) : EndIf
          ListeTextKurz(txt, ende - xDat - Int(12 * S), @k) : If k\s = txt : Break : EndIf
        Next
        DrawText(xDat + Int(8 * S), ty, k\s, vg)
      EndIf
    EndIf
  Next
  If *l\AblZiel >= 2                                       ; Ordner, in den beim Loslassen abgelegt wird
    z = y + (*l\AblZiel - 2 - *l\Oben) * *l\ZeileH - *l\Versatz
    DrawingMode(#PB_2DDrawing_Outlined)
    For i = 0 To MaxI(1, Int(2 * S)) - 1
      RoundBox(einzug + i, z + i, *l\Breite - *l\RollB - 2 * einzug - 2 * i, zh - 2 * i, rund, rund, Farbe\Akzent)
    Next
    DrawingMode(#PB_2DDrawing_Transparent)
  EndIf
  UnclipOutput()

  ; Rollbalken
  If *l\Anzahl > sicht
    rbH = MaxI(Int(24 * S), (sicht * (*l\Hoehe - *l\PfadH - *l\KopfH - *l\FussH)) / *l\Anzahl)
    rbY = *l\PfadH + *l\KopfH + ((*l\Hoehe - *l\PfadH - *l\KopfH - *l\FussH - rbH) * (*l\Oben * *l\ZeileH + *l\Versatz)) / MaxI(1, (*l\Anzahl - sicht) * *l\ZeileH)
    RoundBox(*l\Breite - *l\RollB + Int(2 * S), rbY, *l\RollB - Int(4 * S), rbH, Int(3 * S), Int(3 * S), Farbe\Rollbalken)
  EndIf

  ; Fußzeile (Zähler + Markierungs-Größensumme + farbiger Speicher-Füllbalken)
  If *l\FussH
    y = *l\Hoehe - *l\FussH
    Box(0, y, *l\Breite, *l\FussH, IIfI(*l\Aktiv, Farbe\PfadAktiv, Farbe\PfadInaktiv))
    fuss = FmtZaehler(*l\ZaehlOrdner, *l\ZaehlDateien, *l\ZaehlLinks)
    If MapSize(*l\Korb())
      korbBytes = 0 : korbDateien = 0
      ForEach *l\Korb()
        If *l\Korb() >= 0 : korbBytes + *l\Korb() : korbDateien + 1 : EndIf
      Next
      If korbDateien > 0
        fuss + " · " + Str(MapSize(*l\Korb())) + " markiert (" + FmtGroesse(korbBytes) + ")"
      Else
        fuss + " · " + Str(MapSize(*l\Korb())) + " markiert"
      EndIf
      ziel = MapSize(*l\Korb()) - ListeKorbSichtbar(*l)
      If ziel > 0 : fuss + " (" + Str(ziel) + " hier nicht sichtbar)" : EndIf
    EndIf
    ListeSchrift(SchriftKlein\Id)
    If *l\AblZiel And *l\AblText <> ""
      Box(0, y, *l\Breite, *l\FussH, Farbe\Cursor)
      DrawText(Int(8 * S), y + (*l\FussH - TextHeight(fuss)) / 2, *l\AblText, Farbe\CursorText)
    ElseIf *l\Aktiv And LMeldung <> ""
      Box(0, y, *l\Breite, *l\FussH, Farbe\Cursor)
      LMeldungX1 = 0 : LMeldungX2 = 0 : maxB = *l\Breite - Int(16 * S)
      If LMeldungKnopf <> "" And TextWidth(LMeldungKnopf) + Int(110 * S) < *l\Breite
        LMeldungX2 = *l\Breite - Int(6 * S) : LMeldungX1 = LMeldungX2 - TextWidth(LMeldungKnopf) - Int(20 * S) : maxB = LMeldungX1 - Int(16 * S)
        RoundBox(LMeldungX1, y + Int(2 * S), LMeldungX2 - LMeldungX1, *l\FussH - Int(4 * S), Int(4 * S), Int(4 * S), Farbe\CursorText)
        DrawText(LMeldungX1 + Int(10 * S), y + (*l\FussH - TextHeight(fuss)) / 2, LMeldungKnopf, Farbe\Cursor)
      EndIf
      ListeTextKurz(LMeldung, maxB, @k)
      DrawText(Int(8 * S), y + (*l\FussH - TextHeight(fuss)) / 2, k\s, Farbe\CursorText)
      *l\GitX1 = 0 : *l\GitX2 = 0
    Else
      DrawText(Int(8 * S), y + (*l\FussH - TextHeight(fuss)) / 2, fuss, Farbe\TextGedimmt)
      *l\GitX1 = 0 : *l\GitX2 = 0
      If *l\GitText <> "" And Int(24 * S) + TextWidth(fuss + "    Git " + *l\GitText) < *l\Breite - *l\RollB
        *l\GitX1 = Int(8 * S) + TextWidth(fuss + "    ")
        fuss + "    Git " + *l\GitText
        *l\GitX2 = Int(8 * S) + TextWidth(fuss)
        DrawText(*l\GitX1, y + (*l\FussH - TextHeight(fuss)) / 2, "Git " + *l\GitText, IIfI(FindString(*l\GitText, " "), Farbe\Text, Farbe\TextGedimmt))
      EndIf
    EndIf
    If *l\Aktiv And LFreiText <> "" And *l\AblZiel = 0 And LMeldung = ""
      barB = Int(58 * S) : barH = Int(7 * S)
      barX = *l\Breite - *l\RollB - Int(8 * S) - barB
      freiX = barX - Int(8 * S) - TextWidth(LFreiText)
      If LFreiBelegt >= 0.0 And freiX > Int(16 * S) + TextWidth(fuss)
        DrawText(freiX, y + (*l\FussH - TextHeight(LFreiText)) / 2, LFreiText, Farbe\TextGedimmt)
        barY = y + (*l\FussH - barH) / 2
        RoundBox(barX, barY, barB, barH, Int(3 * S), Int(3 * S), Farbe\Trenner)
        barW = ClampI(Int(barB * LFreiBelegt), Int(2 * S), barB)
        If LFreiBelegt >= 0.95
          barFarbe = Farbe\Gefahr
        ElseIf LFreiBelegt >= 0.85
          barFarbe = RGB($F5, $9E, $0B)
        Else
          barFarbe = Farbe\Akzent
        EndIf
        RoundBox(barX, barY, barW, barH, Int(3 * S), Int(3 * S), barFarbe)
      Else
        freiX = *l\Breite - *l\RollB - Int(8 * S) - TextWidth(LFreiText)
        If freiX > Int(14 * S) + TextWidth(fuss)
          DrawText(freiX, y + (*l\FussH - TextHeight(LFreiText)) / 2, LFreiText, Farbe\TextGedimmt)
        EndIf
      EndIf
    EndIf
  EndIf

  ; Rahmen: aktive Seite in Akzentfarbe, die anderen dezent – so bleibt jedes Fenster als Fläche erkennbar
  DrawingMode(#PB_2DDrawing_Outlined)
  fg = IIfI(*l\Aktiv, Farbe\Rahmen, ThemaMischen(Farbe\Linie, Farbe\TextGedimmt, IIfD(ThemaDeutlich, 0.5, 0.25)))
  If *l\AblZiel = 1 : fg = Farbe\Akzent : rand = MaxI(rand, Int(3 * S)) : EndIf
  For i = 0 To rand - 1 : Box(i, i, *l\Breite - 2 * i, *l\Hoehe - 2 * i, fg) : Next
  StopDrawing()
  If *l\HoverZeile < 0 : *l\HoverVoll = "" : EndIf
  If *l\HoverVoll <> *l\TippJetzt : *l\TippJetzt = *l\HoverVoll : GadgetToolTip(*l\Gadget, *l\TippJetzt) : EndIf   ; abgeschnittener Name
  Static nachgeholt
  If Not nachgeholt And DsNachholen()                     ; neue Dateisymbole: einmal vollständig nachzeichnen
    nachgeholt = #True : ListeZeichnen(*l) : nachgeholt = #False
  EndIf
EndProcedure

; --- Maus ------------------------------------------------------------------------------------------------------------
; Liefert die Mausposition in Pixeln. Ob der Canvas Punkte oder Pixel meldet, ist nicht dokumentiert: beim ersten
; eindeutigen Ereignis wird es gegen WindowMouseX (Punkte) gemessen und gemerkt.
Procedure ListeMaus(*l.Liste, fenster.i, *mx.Integer, *my.Integer)
  Protected ax = GetGadgetAttribute(*l\Gadget, #PB_Canvas_MouseX), ay = GetGadgetAttribute(*l\Gadget, #PB_Canvas_MouseY)
  Protected px, S.d = *l\S
  If S <= 0 : S = 1 : EndIf
  If *l\MausEinheit = -1 And S > 1.2
    px = WindowMouseX(fenster) - GadgetX(*l\Gadget, #PB_Gadget_WindowCoordinate)
    If px > 20 And WindowMouseX(fenster) >= 0
      If Abs(ax - px * S) < Abs(ax - px) : *l\MausEinheit = 1 : Else : *l\MausEinheit = 0 : EndIf
    EndIf
  EndIf
  If *l\MausEinheit = 1 Or S <= 1.2
    *mx\i = ax : *my\i = ay
  Else
    *mx\i = Int(ax * S) : *my\i = Int(ay * S)
  EndIf
EndProcedure

Procedure.i ListeZeileBei(*l.Liste, y.i)
  Protected oben = *l\PfadH + *l\KopfH
  If y < oben Or y >= *l\Hoehe - *l\FussH Or *l\ZeileH <= 0 : ProcedureReturn -1 : EndIf
  If *l\Fehler <> "" : oben + *l\ZeileH + Int(10 * *l\S) : EndIf
  If y < oben : ProcedureReturn -1 : EndIf
  Protected zeile = *l\Oben + (y - oben + *l\Versatz) / *l\ZeileH
  If ListeGanzeZeilen(*l) And zeile >= *l\Oben + ListeSichtZeilen(*l) : zeile = MaxI(zeile, *l\Anzahl) : EndIf      ; Rest unter der letzten ganzen Zeile: leere Fläche
  ProcedureReturn zeile
EndProcedure

; Spaltengrenze nahe x (Pixel): 1 = Name|Art, 2 = Art|Größe, 3 = Größe|Datum; 0 = keine
Procedure.i ListeGrenzeBei(*l.Liste, x.i)
  Protected xArt, xGr, xDat, ende, tol = Int(5 * *l\S)
  ListeSpalten(*l, @xArt, @xGr, @xDat, @ende)
  If LZeigeArt And Abs(x - xArt) <= tol : ProcedureReturn 1 : EndIf
  If LZeigeGroesse And Abs(x - xGr) <= tol : ProcedureReturn 2 : EndIf
  If LZeigeDatum And Abs(x - xDat) <= tol : ProcedureReturn 3 : EndIf
  ProcedureReturn 0
EndProcedure

Procedure.i ListeSpalteBei(*l.Liste, x.i)
  Protected xArt, xGr, xDat, ende
  ListeSpalten(*l, @xArt, @xGr, @xDat, @ende)
  If x < xArt : ProcedureReturn #Spalte_Name : EndIf
  If x < xGr : ProcedureReturn #Spalte_Art : EndIf
  If x < xDat : ProcedureReturn #Spalte_Groesse : EndIf
  ProcedureReturn #Spalte_Datum
EndProcedure

Procedure ListeMarkSetzen(*l.Liste, zeile.i, an.i)
  Protected p.s
  If zeile < 0 Or zeile >= *l\Anzahl : ProcedureReturn : EndIf
  If *l\Zeile(zeile)\Typ = #Typ_Hoch : ProcedureReturn : EndIf
  p = ListeEintragPfad(*l, @*l\Zeile(zeile))
  If an
    If *l\Zeile(zeile)\Typ = #Typ_Datei And Not *l\Zeile(zeile)\App
      *l\Korb(p) = *l\Zeile(zeile)\Groesse
    Else
      *l\Korb(p) = -1
    EndIf
  ElseIf FindMapElement(*l\Korb(), p)
    DeleteMapElement(*l\Korb(), p)
  EndIf
EndProcedure

; Nach Klick, Pfeiltaste oder Tippen: Diese Zeile hat der Benutzer selbst gewählt.
Procedure ListeWahlMerken(*l.Liste)
  *l\Wahl = ""
  If *l\Cursor < 0 Or *l\Cursor >= *l\Anzahl : ProcedureReturn : EndIf
  If *l\Zeile(*l\Cursor)\Typ <> #Typ_Hoch : *l\Wahl = ListeEintragPfad(*l, @*l\Zeile(*l\Cursor)) : EndIf
EndProcedure

; Umschalt+Klick. Ohne Haken gilt jede Aktion der blauen Zeile, sie ist also schon ausgewählt: Der erste Haken woanders nimmt sie mit (Mike, 26.12.2026).
; Nur, wenn sie selbst gewählt ist: Nach Ordnerwechsel oder Löschen steht der Cursor von allein irgendwo, und Markiertes wird oft gelöscht.
; Rückgabe: #True = markiert, #False = Haken entfernt
Procedure.i ListeUmschaltKlick(*l.Liste, zeile.i)
  Protected an, c = *l\Cursor
  If zeile < 0 Or zeile >= *l\Anzahl : ProcedureReturn #False : EndIf
  an = Bool(Not FindMapElement(*l\Korb(), ListeEintragPfad(*l, @*l\Zeile(zeile))))
  If *l\Zeile(zeile)\Typ = #Typ_Hoch : ProcedureReturn an : EndIf
  If *l\Aktiv And *l\Wahl <> "" And MapSize(*l\Korb()) = 0 And c <> zeile And c >= 0 And c < *l\Anzahl
    If ListeEintragPfad(*l, @*l\Zeile(c)) = *l\Wahl : ListeMarkSetzen(*l, c, #True) : EndIf
  EndIf
  *l\Wahl = "" : ListeMarkSetzen(*l, zeile, an)               ; nur einmal: Ein wieder entfernter Haken kommt nicht zurück
  ProcedureReturn an
EndProcedure

; Bewegung bei gedrückter Taste (Rollbalken, Spaltengrenze, Umschalt+Ziehen, Drag-Schwelle). mx/my in Pixeln.
Procedure.i ListeBewegung(*l.Liste, mx.i, my.i)
  Protected d, a, b, zeile, sicht = ListeSichtZeilen(*l), S.d = *l\S
  If S <= 0 : S = 1 : EndIf
      If *l\ZiehRollen
    a = MaxI(1, *l\Hoehe - *l\PfadH - *l\KopfH - *l\FussH)
    d = ((my - *l\ZiehRollY) * *l\Anzahl * *l\ZeileH) / a
    AnoRollenAuf(*l\ZiehRollOben + d, *l\ZeileH, *l\Anzahl, a, @*l\Oben, @*l\Versatz)
    *l\Cursor = ClampI(*l\Cursor, *l\Oben, MinI(*l\Anzahl - 1, *l\Oben + sicht - 1))
    ProcedureReturn #LA_Neuzeichnen
  EndIf
  If *l\ZiehSpalte
    d = Int((mx - *l\ZiehStartX) / S)
    ; Grenze ändert nur ihre beiden sichtbaren Nachbarn, die Summe bleibt (Original P-21): d wird begrenzt, sodass
    ; keine der beiden unter die Mindestbreite fällt. Links von der ersten sichtbaren Grenze steht Name (Rest).
    a = #L_MinSpalte - *l\ZiehStartBreiteA : b = *l\ZiehStartBreiteB - #L_MinSpalte
    If a > b : ProcedureReturn #LA_Nichts : EndIf           ; beide schon am Minimum: nichts zu verteilen
    d = ClampI(d, a, b)
    Select *l\ZiehLinks
      Case 1 : LBreiteArt = *l\ZiehStartBreiteA + d
      Case 2 : LBreiteGroesse = *l\ZiehStartBreiteA + d
    EndSelect
    Select *l\ZiehSpalte
      Case 1 : LBreiteArt = *l\ZiehStartBreiteB - d
      Case 2 : LBreiteGroesse = *l\ZiehStartBreiteB - d
      Case 3 : LBreiteDatum = *l\ZiehStartBreiteB - d
    EndSelect
    ProcedureReturn #LA_BreiteGeaendert
  EndIf
  If *l\ZiehKandidat >= 0 And *l\ZiehMark < 0
    If Abs(mx - *l\ZiehX) + Abs(my - *l\ZiehY) > Int(8 * S) : ProcedureReturn #LA_ZiehenStart : EndIf
    ProcedureReturn #LA_Nichts
  EndIf
  If *l\ZiehMark >= 0
    zeile = ListeZeileBei(*l, my)
    If zeile >= 0 : ListeMarkSetzen(*l, zeile, *l\ZiehMark) : ProcedureReturn #LA_MarkGeaendert : EndIf
  EndIf
  ProcedureReturn #LA_Nichts

EndProcedure

; Cmd oder Strg gedrückt? #PB_Canvas_Modifiers meldet auf dem Mac, was jetzt gedrückt ist, nicht was beim Tastendruck galt.
Procedure.i ListeBefehlstaste(gadget.i)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected ev = CocoaMessage(0, CocoaMessage(0, 0, "NSApplication sharedApplication"), "currentEvent")
    If ev : If CocoaMessage(0, ev, "type") = 10 : ProcedureReturn Bool(CocoaMessage(0, ev, "modifierFlags") & $140000) : EndIf : EndIf      ; 10 = Taste unten, Cmd | Ctrl
  CompilerEndIf
  ProcedureReturn Bool(GetGadgetAttribute(gadget, #PB_Canvas_Modifiers) & (#PB_Canvas_Control | #PB_Canvas_Command))
EndProcedure

Global LTipp.TippStand
Procedure.i ListeTippen(*l.Liste, c.i, jetzt.q)
  Protected z
  If c < 32 Or (c >= 127 And c < 160) Or (c >= $F700 And c <= $F8FF) : ProcedureReturn #LA_Nichts : EndIf      ; Steuer- und Funktionstasten
  If c = 32 And Not TippLaeuft(@LTipp, jetzt) : ProcedureReturn #LA_Nichts : EndIf                             ; die Leertaste gehört der Vorschau
  z = TippFinden(*l\Zeile(), *l\Anzahl, *l\Cursor, TippZeichen(@LTipp, Chr(c), jetzt))
  If z < 0 : ProcedureReturn #LA_TippNichts : EndIf
  *l\Cursor = z : ListeWahlMerken(*l) : ListeCursorZeigen(*l)
  ProcedureReturn #LA_Neuzeichnen
EndProcedure

; Verarbeitet ein Canvas-Ereignis. Rückgabe: #LA_*
Procedure.i ListeAufGit(*l.Liste, mx.i, my.i)
  ProcedureReturn Bool(*l\GitText <> "" And *l\FussH > 0 And my >= *l\Hoehe - *l\FussH And my < *l\Hoehe And mx >= *l\GitX1 And mx < *l\GitX2 And *l\GitX2 > 0)
EndProcedure

Procedure.i ListeAufMeldung(*l.Liste, mx.i, my.i)              ; auf dem Knopf neben der Meldung
  If Not *l\Aktiv Or LMeldung = "" Or LMeldungKnopf = "" Or LMeldungX2 <= 0 Or *l\FussH <= 0 : ProcedureReturn #False : EndIf
  ProcedureReturn Bool(my >= *l\Hoehe - *l\FussH And my < *l\Hoehe And mx >= LMeldungX1 And mx < LMeldungX2)
EndProcedure

Procedure.i ListeEreignis(*l.Liste, fenster.i, typ.i)
  Protected mx, my, zeile, grenze, umschalt, d, sicht, spalte, a, b, hit, S.d = *l\S
  Static gitDruck, meldungDruck
  If S <= 0 : S = 1 : EndIf
  sicht = ListeSichtZeilen(*l)
  Select typ
    Case #PB_EventType_LeftButtonDown
      ListeMaus(*l, fenster, @mx, @my)
      umschalt = Bool(GetGadgetAttribute(*l\Gadget, #PB_Canvas_Modifiers) & #PB_Canvas_Shift)
      ; Pfadzeile: Klick auf Brotkrume springt direkt hin, Klick rechts öffnet Pfadeingabe
      If *l\PfadH > 0 And my >= 0 And my < *l\PfadH
        hit = ListePfadSegmentBei(*l, mx, my)
        If hit >= 0 And *l\PfadSeg(hit)\Ziel <> ""
          If PfadNormal(*l\PfadSeg(hit)\Ziel) <> PfadNormal(*l\Pfad) Or *l\Suche <> ""
            *l\PfadKlickZiel = *l\PfadSeg(hit)\Ziel
            ProcedureReturn #LA_PfadSprung
          EndIf
          ProcedureReturn IIfI(*l\Aktiv, #LA_Nichts, #LA_Aktivieren)
        EndIf
        ProcedureReturn #LA_PfadEingabe
      EndIf
      ; Rollbalken
      If mx >= *l\Breite - *l\RollB And my > *l\PfadH + *l\KopfH And my < *l\Hoehe - *l\FussH
        *l\ZiehRollen = #True : *l\ZiehRollY = my : *l\ZiehRollOben = *l\Oben * *l\ZeileH + *l\Versatz
        ProcedureReturn IIfI(*l\Aktiv, #LA_Nichts, #LA_Aktivieren)
      EndIf
      ; Spaltenkopf: Grenze ziehen oder Sortierklick (bei Loslassen)
      If my >= *l\PfadH And my < *l\PfadH + *l\KopfH
        grenze = ListeGrenzeBei(*l, mx)
        If grenze
          ; Beginnt das Ziehen, werden die gerade wirksamen (evtl. geschrumpften) Breiten zu Benutzerbreiten (P-26b)
          Protected wName, wArt, wGr, wDat
          ListeBreiten(*l, @wName, @wArt, @wGr, @wDat)
          If LZeigeArt : LBreiteArt = wArt : EndIf
          If LZeigeGroesse : LBreiteGroesse = wGr : EndIf
          If LZeigeDatum : LBreiteDatum = wDat : EndIf
          *l\ZiehSpalte = grenze : *l\ZiehStartX = mx
          ; links der Grenze liegt die nächste SICHTBARE Spalte (bei ausgeblendeter Art also Name oder Größe)
          *l\ZiehLinks = 0 : *l\ZiehStartBreiteA = wName
          If grenze = 3 And LZeigeGroesse : *l\ZiehLinks = 2 : *l\ZiehStartBreiteA = wGr
          ElseIf grenze >= 2 And LZeigeArt : *l\ZiehLinks = 1 : *l\ZiehStartBreiteA = wArt
          EndIf
          Select grenze
            Case 1 : *l\ZiehStartBreiteB = wArt
            Case 2 : *l\ZiehStartBreiteB = wGr
            Case 3 : *l\ZiehStartBreiteB = wDat
          EndSelect
        Else
          *l\KopfKlickSpalte = ListeSpalteBei(*l, mx)
        EndIf
        ProcedureReturn IIfI(*l\Aktiv, #LA_Nichts, #LA_Aktivieren)
      EndIf
      If ListeAufMeldung(*l, mx, my) : meldungDruck = #True : ProcedureReturn #LA_Nichts : EndIf
      If ListeAufGit(*l, mx, my)
        CompilerIf #PB_Compiler_OS = #PB_OS_Linux               ; siehe #MenueKlick
          gitDruck = #True : ProcedureReturn IIfI(*l\Aktiv, #LA_Nichts, #LA_Aktivieren)
        CompilerEndIf
        ProcedureReturn #LA_GitMenue
      EndIf
      zeile = ListeZeileBei(*l, my)
      If zeile >= 0 And zeile < *l\Anzahl
        If umschalt
          *l\ZiehMark = ListeUmschaltKlick(*l, zeile)
        Else
          *l\Cursor = zeile : ListeWahlMerken(*l)
          If *l\Zeile(zeile)\Typ <> #Typ_Hoch : *l\ZiehKandidat = zeile : *l\ZiehX = mx : *l\ZiehY = my : EndIf
        EndIf
      EndIf
      If Not *l\Aktiv : ProcedureReturn #LA_Aktivieren : EndIf
      ProcedureReturn IIfI(umschalt, #LA_MarkGeaendert, #LA_Neuzeichnen)

    Case #PB_EventType_MouseMove
      If Not (GetGadgetAttribute(*l\Gadget, #PB_Canvas_Buttons) & #PB_Canvas_LeftButton)
        ; Mauszeiger über Pfad-Brotkrumen oder Spaltengrenzen
        ListeMaus(*l, fenster, @mx, @my)
        If *l\PfadH > 0 And my >= 0 And my < *l\PfadH
          hit = ListePfadSegmentBei(*l, mx, my)
          If hit >= 0
            SetGadgetAttribute(*l\Gadget, #PB_Canvas_Cursor, #PB_Cursor_Hand)
          Else
            SetGadgetAttribute(*l\Gadget, #PB_Canvas_Cursor, #PB_Cursor_IBeam)
          EndIf
          If hit <> *l\PfadHover : *l\PfadHover = hit : ProcedureReturn #LA_Neuzeichnen : EndIf
          ProcedureReturn #LA_Nichts
        EndIf
        If my >= *l\PfadH And my < *l\PfadH + *l\KopfH And ListeGrenzeBei(*l, mx)
          SetGadgetAttribute(*l\Gadget, #PB_Canvas_Cursor, #PB_Cursor_LeftRight)
        ElseIf ListeAufGit(*l, mx, my) Or ListeAufMeldung(*l, mx, my)
          SetGadgetAttribute(*l\Gadget, #PB_Canvas_Cursor, #PB_Cursor_Hand)
        Else
          SetGadgetAttribute(*l\Gadget, #PB_Canvas_Cursor, #PB_Cursor_Default)
        EndIf
        zeile = ListeZeileBei(*l, my)
        If mx < 0 Or mx >= *l\Breite - *l\RollB Or zeile >= *l\Anzahl : zeile = -1 : EndIf
        If *l\PfadHover <> -1 Or zeile <> *l\HoverZeile
          *l\PfadHover = -1 : *l\HoverZeile = zeile
          ProcedureReturn #LA_Neuzeichnen
        EndIf
        ProcedureReturn #LA_Nichts
      EndIf
      ListeMaus(*l, fenster, @mx, @my)
      ProcedureReturn ListeBewegung(*l, mx, my)

    Case #PB_EventType_MouseLeave
      If *l\PfadHover <> -1 Or *l\HoverZeile <> -1
        *l\PfadHover = -1 : *l\HoverZeile = -1
        ProcedureReturn #LA_Neuzeichnen
      EndIf
      ProcedureReturn #LA_Nichts

    Case #PB_EventType_LeftButtonUp
      If meldungDruck                                        ; erst beim Loslassen auf dem Knopf, wie jeder andere Knopf
        meldungDruck = #False : ListeMaus(*l, fenster, @mx, @my)
        ProcedureReturn IIfI(ListeAufMeldung(*l, mx, my), #LA_Rueckgaengig, #LA_Nichts)
      EndIf
      If gitDruck
        gitDruck = #False : ListeMaus(*l, fenster, @mx, @my)
        If ListeAufGit(*l, mx, my) : ProcedureReturn #LA_GitMenue : EndIf
      EndIf
      If *l\ZiehSpalte : *l\ZiehSpalte = 0 : ProcedureReturn #LA_BreiteGeaendert : EndIf
      *l\ZiehRollen = #False
      *l\ZiehMark = -1
      *l\ZiehKandidat = -1
      If *l\KopfKlickSpalte >= 0
        spalte = *l\KopfKlickSpalte : *l\KopfKlickSpalte = -1
        ListeMaus(*l, fenster, @mx, @my)
        If my >= *l\PfadH And my < *l\PfadH + *l\KopfH And ListeSpalteBei(*l, mx) = spalte
          If *l\SortSpalte = spalte : *l\SortAuf = Bool(Not *l\SortAuf) : Else : *l\SortSpalte = spalte : *l\SortAuf = #True : EndIf
          ListeSortieren(*l)
          ListeSichtBauen(*l)
          ProcedureReturn #LA_SortGeaendert
        EndIf
      EndIf
      ProcedureReturn #LA_Nichts

    Case #PB_EventType_LeftDoubleClick
      ListeMaus(*l, fenster, @mx, @my)
      If GetGadgetAttribute(*l\Gadget, #PB_Canvas_Modifiers) & #PB_Canvas_Shift : ProcedureReturn #LA_Nichts : EndIf
      If mx >= *l\Breite - *l\RollB : ProcedureReturn #LA_Nichts : EndIf      ; zweimal auf den Rollbalken ist kein Öffnen
      zeile = ListeZeileBei(*l, my)
      If zeile >= 0 And zeile < *l\Anzahl
        *l\Cursor = zeile : ListeWahlMerken(*l)
        ProcedureReturn #LA_Doppelklick
      EndIf

    Case #MenueKlick
      ListeMaus(*l, fenster, @mx, @my)
      If *l\PfadH > 0 And my >= 0 And my < *l\PfadH
        ProcedureReturn #LA_PfadKontext
      EndIf
      zeile = ListeZeileBei(*l, my)
      If mx >= *l\Breite - *l\RollB : zeile = -1 : EndIf
      *l\KontextZeile = -1
      If zeile >= 0 And zeile < *l\Anzahl : *l\Cursor = zeile : *l\KontextZeile = zeile : ListeWahlMerken(*l) : EndIf
      ProcedureReturn #LA_Kontext

    Case #PB_EventType_MouseWheel                          ; macOS: läuft über MacRadHandler (pixelgenau), nicht hier
      d = GetGadgetAttribute(*l\Gadget, #PB_Canvas_WheelDelta)
      *l\Oben = ClampI(*l\Oben - d * 3, 0, MaxI(0, *l\Anzahl - sicht))
      ; Cursor bleibt, wo er ist (kann aus dem Bild laufen) – ListeCursorZeigen erst bei Tastatur
      ProcedureReturn #LA_Neuzeichnen

    Case #PB_EventType_Input                                ; tippen springt zur Datei
      If ListeBefehlstaste(*l\Gadget) : ProcedureReturn #LA_Nichts : EndIf
      ProcedureReturn ListeTippen(*l, GetGadgetAttribute(*l\Gadget, #PB_Canvas_Input), ElapsedMilliseconds())

    Case #PB_EventType_KeyDown
      d = GetGadgetAttribute(*l\Gadget, #PB_Canvas_Key)
      If (d = 'z' Or d = 'Z') And ListeBefehlstaste(*l\Gadget) : ProcedureReturn #LA_Rueckgaengig : EndIf
      Select d
        Case #PB_Shortcut_Up : *l\Cursor = MaxI(0, *l\Cursor - 1)
        Case #PB_Shortcut_Down : *l\Cursor = MinI(*l\Anzahl - 1, *l\Cursor + 1)
        Case #PB_Shortcut_PageUp : *l\Cursor = MaxI(0, *l\Cursor - sicht + 1)
        Case #PB_Shortcut_PageDown : *l\Cursor = MinI(*l\Anzahl - 1, *l\Cursor + sicht - 1)
        Case #PB_Shortcut_Home : *l\Cursor = 0
        Case #PB_Shortcut_End : *l\Cursor = MaxI(0, *l\Anzahl - 1)
        Case #PB_Shortcut_Return : ProcedureReturn #LA_Oeffnen
        Case #PB_Shortcut_Back
          CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
            If ListeBefehlstaste(*l\Gadget) : ProcedureReturn #LA_Loeschen : EndIf
          CompilerEndIf
          ProcedureReturn #LA_Hoch
        Case #PB_Shortcut_Delete : ProcedureReturn #LA_Loeschen
        Case #PB_Shortcut_Escape : If *l\Suche <> "" : ProcedureReturn #LA_Hoch : EndIf
        Case #PB_Shortcut_Tab : ProcedureReturn #LA_SeiteWechseln
        Default : ProcedureReturn #LA_Nichts
      EndSelect
      ListeWahlMerken(*l) : ListeCursorZeigen(*l)
      ProcedureReturn #LA_Neuzeichnen
  EndSelect
  ProcedureReturn #LA_Nichts
EndProcedure

Procedure ListeNeu(*l.Liste, gadget.i, seite.i)
  *l\Gadget = gadget
  *l\Seite = seite
  *l\ZiehMark = -1
  *l\KopfKlickSpalte = -1
  *l\ZiehKandidat = -1
  *l\PfadHover = -1
  *l\HoverZeile = -1
  *l\MausEinheit = -1
  *l\SortAuf = #True
  *l\S = 1
EndProcedure

; Umschalt+Ziehen: Maus nahe am oberen/unteren Rand (oder darüber hinaus) → eine Zeile weiterrollen und mitmarkieren (P-48).
; my in Pixeln, darf außerhalb liegen. Rückgabe #True = gerollt.
Procedure.i ListeRandRollen(*l.Liste, my.i)
  Protected oben = *l\PfadH + *l\KopfH, unten = *l\Hoehe - *l\FussH, rand = Int(24 * *l\S), alt = *l\Oben, zeile, r
  If *l\ZiehMark < 0 Or *l\ZeileH <= 0 : ProcedureReturn #False : EndIf
  If my < oben + rand : r = -1 : ElseIf my > unten - rand : r = 1 : EndIf
  If r = 0 : ProcedureReturn #False : EndIf
  *l\Oben = ClampI(*l\Oben + r, 0, MaxI(0, *l\Anzahl - ListeSichtZeilen(*l)))
  *l\Versatz = 0
  If *l\Oben = alt : ProcedureReturn #False : EndIf
  If ListeGanzeZeilen(*l) : unten = MinI(unten, oben + ListeSichtZeilen(*l) * *l\ZeileH) : EndIf      ; nicht in den leeren Rest greifen
  zeile = ListeZeileBei(*l, ClampI(my, oben + 1, unten - 1))
  If zeile >= 0 : ListeMarkSetzen(*l, MinI(zeile, *l\Anzahl - 1), *l\ZiehMark) : EndIf
  ProcedureReturn #True
EndProcedure

; Nach einem DragStart liefert macOS keine Mausbewegungen mehr: selbst abfragen, solange die Taste gedrückt ist.
Procedure ListeVerfolgen(*l.Liste, fenster.i)
  Protected gx = GadgetX(*l\Gadget, #PB_Gadget_WindowCoordinate), gy = GadgetY(*l\Gadget, #PB_Gadget_WindowCoordinate)
  Protected wx, wy, a, altX = -99999, altY = -99999, takt.q
  While MacMausGedrueckt()
    wx = WindowMouseX(fenster) : wy = WindowMouseY(fenster)
    If (wx <> altX Or wy <> altY) And wx >= 0 And wy >= 0     ; nur bei echter Bewegung
      altX = wx : altY = wy
      a = ListeBewegung(*l, Int((wx - gx) * *l\S), Int((wy - gy) * *l\S))
      If a <> #LA_Nichts : ListeZeichnen(*l) : MacJetztAnzeigen(fenster) : EndIf
    EndIf
    If *l\ZiehMark >= 0 And ElapsedMilliseconds() - takt >= 60
      takt = ElapsedMilliseconds()
      If ListeRandRollen(*l, Int((MacMausFensterY(fenster) - gy) * *l\S)) : ListeZeichnen(*l) : MacJetztAnzeigen(fenster) : EndIf
    EndIf
    Delay(8)
  Wend
EndProcedure
