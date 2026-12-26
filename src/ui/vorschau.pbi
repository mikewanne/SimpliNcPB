; vorschau.pbi – eigenes Vorschaufenster (Leertaste/F3): Bild, PDF, Text, Hex, Archiv, Ordner (Claude, 22.12.2026)
; Drei Arten (Einst\VorschauFenster): 0 über alle Dateifenster und Knopfleisten (Standard, hat dann selbst den Fokus),
; 1 eigenes Fenster, 2 an der Stelle eines Dateifensters (VsPlatz, im Hauptprogramm). Dazu 3 = Vollbild (VsVoll), nur auf Zeit.
; Beim Wechsel der Art (VsAnpassen) kommen nur Fenster und Gadgets neu, der Inhalt bleibt: Ein Film läuft dabei weiter.
; Folgt dem Cursor der aktiven Liste, nimmt ihr bei 1 und 2 den Fokus nicht weg und zeichnet alles selbst (auch unter Linux).
; Laden im Thread (VsThread), Buchführung nur im Hauptthread: normal läuft ein Auftrag; hängt er über 3 s (NAS), darf ein
; weiterer starten, höchstens 3. Ergebnisse mit alter Nummer werden verworfen. Inhalte liefern kern/vorschau.pbi,
; plattform/bild.pbi und plattform/pdf.pbi.
EnableExplicit

#Fenster_Vorschau = 3
#G_VCanvas = 650
#G_VFilm = 651                       ; Bild und Leiste des Players: ui/film.pbi
#G_VLeiste = 652
#G_VHtml = 653                       ; HTML-Datei als Seite: ui/html.pbi
#Ereignis_Vorschau = #PB_Event_FirstCustomValue + 50
#Ereignis_VorschauKopie = #PB_Event_FirstCustomValue + 51
; Knöpfe: bis #VsK_Zu im Kopf (in dieser Reihenfolge), danach im Fuß (nur bei Bild und PDF)
Enumeration
  #VsK_Zurueck                       ; nach einem Link in eine andere Datei
  #VsK_Roh                           ; Markdown: Quelltext ↔ formatiert, HTML: ↔ Seite, SVG: ↔ Bild
  #VsK_Netz                          ; HTML: Netz und Skripte für diese Datei erlauben
  #VsK_Fenster                       ; eigenes Fenster ↔ Hauptfenster
  #VsK_Oeffnen                       ; im zugehörigen Programm
  #VsK_Andere
  #VsK_Speichern
  #VsK_Drucken
  #VsK_Zu
  #VsK_Kleiner
  #VsK_Groesser
  #VsK_Einpassen
  #VsK_Breite
  #VsK_Drehen                        ; nur Bilder: die Datei bleibt, wie sie ist
  #VsK_Voll
EndEnumeration
#VsK_Letzter = #VsK_Voll
#Vs_ZeitGif = 18                     ; Zeitgeber für bewegte GIFs
#Vs_MaxPixel = 5000                  ; längste Bildkante im Speicher (5000 × 5000 = 100 MB)
#Vs_MaxText = 1048576
#Vs_ZoomMin = 0.25
#Vs_ZoomMax = 8.0
#Vs_MaxHaenger = 3

Structure VsAuftrag
  Nr.i
  Pfad.s
  Seite.i
  MaxB.i
  MaxH.i
  Hell.i
  Dunkel.i
  Dreh.i
  GifDa.i                            ; die Einzelbilder sind schon geladen
  ; Ergebnis
  Gif.i                              ; bewegtes GIF: Bild mit allen Einzelbildern
  Film.i                             ; der Player soll es versuchen
  Roh.i                              ; Quelltext statt Seite oder Bild (HTML, SVG)
  Html.i                             ; als Seite zeigen
  *Modell                            ; STL (DmModell), geht an die Ansicht über
  Art.i
  Bild.i
  OrigB.i
  OrigH.i
  Seiten.i
  Gekuerzt.i
  Text.s
  Kodierung.s
  Fehler.s
  *Md.MdDokument                     ; zerlegtes Markdown, geht an die Vorschau über
EndStructure
Structure VsHalt
  Pfad.s
  Y.i
EndStructure

Structure VsZeile
  Start.i
  Laenge.i
  Nr.i                               ; Zeilennummer, 0 = Fortsetzung einer umgebrochenen Zeile
EndStructure

Global VsMono.Schrift
Global VsNr.i, VsLaufend.i, VsStartMs.q, VsWunsch.i        ; Threads
Global VsEcht.s                       ; gelesene Datei: wie VsPfad, bei Einträgen aus Archiven die Zwischenkopie
#Vs_MaxArchiv = 300 * 1024 * 1024     ; größere Dateien packt die Vorschau nicht aus
Global VsSchluessel.s, VsPfad.s, VsName.s, VsTyp.i, VsGroesse.q, VsDatum.q      ; was gezeigt werden soll
Global VsHtml.i, VsVektor.i                              ; eine HTML-Datei; Bild ohne feste Größe (PDF, SVG): beim Zoomen neu malen
Global HsPfad.s, HsFrei.s, HsRoh.i                        ; ui/html.pbi: gezeigte Seite ("" = keine); Datei, die ins Netz darf; Quelltext gewünscht
Global VsFertig.i, VsLeer.i, VsSeit.q                     ; Ergebnis da? · schon „lädt …“ gezeigt? · seit wann
Global VsArt.i, VsBild.i, VsOrigB.i, VsOrigH.i, VsText.s, VsKodierung.s, VsGekuerzt.i, VsFehler.s
Global VsSeite.i = 1, VsSeiten.i, VsZoom.d = 1.0
Global VsS.d = 1.0, VsFlB.i, VsFlH.i                      ; Maßstab und Inhaltsfläche in Pixeln
Global VsX.i, VsY.i, VsInhaltB.i, VsInhaltH.i, VsZeileH.i ; Rollstand und Inhaltsgröße in Pixeln
Global Dim VsZeilen.VsZeile(0)
Global VsLaengste.i, VsRohZeilen.i                         ; Zeichen der längsten Bildschirmzeile; Zeilen im Text (0 = noch nicht gezählt)
Global VsZeilenZahl.i, VsUmbruch.i = -1                   ; Spalten, für die umgebrochen wurde (-1 = neu)
Global VsGefragt.s                                        ; letzte angeforderte Größe (gegen Endlosschleifen)
Global VsZieh.i, VsZiehX.i, VsZiehY.i
Global VsModus.i                                          ; Art, in der die offene Vorschau gerade steht (0/1/2)
Global VsEigen.i                                          ; #True = eigenes Fenster, sonst im Hauptfenster
Global VsFest.i, VsFestListe.s                            ; über „Öffnen“ geladen: gilt, bis der Listencursor weitergeht
Global *VsMd.MdDokument, VsLinkHover.s, VsLinkUnten.s     ; Markdown: zerlegt (0 = keins); Link unter der Maus und beim Drücken
Global NewList VsVerlauf.VsHalt(), VsSprung.s, VsSprungY.i = -1      ; über Links verlassene Dateien; Stelle nach dem Laden
Global VsKopien.i                                         ; laufende „Speichern unter“
Global VsFlX.i, VsFlY.i                                   ; linke obere Ecke der Inhaltsfläche in Pixeln
Global VsOrtVorher.i                                      ; Art vor dem Wechsel ins eigene Fenster (0 oder 2)
Global VsDreh.i                                           ; Bild um so viele Vierteldrehungen nach rechts gedreht
Global VsGif.i, VsGifNr.i, VsGifMs.i, VsBildX.i, VsBildY.i ; bewegtes GIF, gezeigtes Einzelbild, laufender Zeitgeber; Lage des Bildes in Pixeln
Global VsVoll.i, VsVollLeiste.i, VsVollUm.q, VsVollMX.i, VsVollMY.i      ; Vollbild; Leiste gerade zu sehen; letzte Mausbewegung
Global Dim VsKnopfX.i(#VsK_Letzter), Dim VsKnopfB.i(#VsK_Letzter), Dim VsKnopfY.i(#VsK_Letzter), VsKnopfH.i, VsKnopfHover.i = -1, VsKnopfUnten.i = -1

Procedure.i VsOffen()
  ProcedureReturn Bool(IsGadget(#G_VCanvas) <> 0)
EndProcedure

Procedure.i VsFenster()
  If VsEigen : ProcedureReturn #Fenster_Vorschau : EndIf
  ProcedureReturn #Fenster
EndProcedure

Procedure.i VsAlle()                                      ; verdeckt sie gerade alle Dateifenster?
  ProcedureReturn Bool(VsModus = 0 And VsOffen())
EndProcedure

; Tasten an die aktive Liste – oder an die Vorschau, wenn sie gerade alle Listen verdeckt
Declare.i BrImHaupt()
Declare BrFokus()
Declare.i InImHaupt()
Declare.i OpOffen()
Declare OpFokus()
Global FiZieh.i, FiStart.s, FiRueckfall.s               ; gehören ui/film.pbi, werden hier schon gebraucht
Declare.i FiAktiv()                                       ; Videos und Musik: ui/film.pbi
Declare.i FiMitBild()
Declare.i FiAuf(pfad.s)
Declare FiWeg()
Declare FiGadgetsNeu()
Declare FiGadgetsWeg()
Declare FiPlatz(oben.i, unten.i, rand.i)
Declare.s FiMitte()
Declare HsGadgetsNeu()                                    ; HTML-Dateien: ui/html.pbi
Declare HsGadgetsWeg()
Declare.i HsZeigen()
Declare HsWeg()
Declare HsPlatz(oben.i, unten.i, rand.i)
Declare HsRohWechseln()
Declare HsNetzWechseln()
Declare HsTakt()
Declare.i DmAktiv()                                       ; 3D-Modelle: ui/modell.pbi
Declare.i DmLaden(pfad.s, *fehler.String)
Declare DmFrei(*s)
Declare DmAuf(*s)
Declare DmWeg()
Declare DmTakt()
Declare DmFrisch(ms.i)
Declare DmDrehen(um.d, kipp.d)
Declare DmZiehen(dx.d, dy.d)
Declare DmZoomen(neu.d, ax.i, ay.i)
Declare DmEinpassen()
Declare.i DmVerstellt()
Declare.s DmInfo()
Global DmPfad.s, DmSchieben.i
Procedure.i HsAktiv() : ProcedureReturn Bool(HsPfad <> "") : EndProcedure
Declare FiTakt()
Declare FiUmschalten()
Declare FiSprung(sekunden.d)
Declare.i OpSchliessen()
Declare InFokus()
Declare.i TeImHaupt()
Declare TeFokus()
Procedure FokusListe()
  If BrImHaupt() : BrFokus() : ElseIf InImHaupt() : InFokus() : ElseIf TeImHaupt() : TeFokus() : ElseIf OpOffen() : OpFokus() : ElseIf VsAlle() Or (VsVoll And VsOffen()) : SetActiveGadget(#G_VCanvas) : Else : SetActiveGadget(Seite(Aktiv)\Gadget) : EndIf
EndProcedure

; Bei nur einem Dateifenster gibt es kein anderes zu ersetzen → alles überdecken.
Procedure.i VsModusGewuenscht()
  If VsVoll : ProcedureReturn 3 : EndIf
  If Einst\VorschauFenster = 1 : ProcedureReturn 1 : EndIf
  ProcedureReturn IIfI(Bool(Einst\VorschauFenster = 2 And FensterZahl() > 1), 2, 0)
EndProcedure

Procedure.i VsSvg() : ProcedureReturn Bool(LCase(GetExtensionPart(VsName)) = "svg") : EndProcedure

Procedure.s VsKnopfName(i.i)
  If i = #VsK_Fenster And VsEigen : ProcedureReturn "Einrasten" : EndIf
  If i = #VsK_Roh And *VsMd And Einst\MarkdownRoh : ProcedureReturn "Formatiert" : EndIf
  If i = #VsK_Roh And *VsMd = 0 And HsRoh : ProcedureReturn IIfS(VsHtml, "Als Seite", "Als Bild") : EndIf
  If i = #VsK_Netz And HvFrei : ProcedureReturn "Netz sperren" : EndIf
  If i = #VsK_Voll And VsVoll : ProcedureReturn "Vollbild aus" : EndIf
  ProcedureReturn StringField("Zurück|Quelltext|Netz erlauben|Eigenes Fenster|Öffnen|Andere Datei …|Speichern …|Drucken …|✕|−|+|Einpassen|Breite|Drehen|Vollbild", i + 1, "|")
EndProcedure

Procedure.i VsKnopfDa(i.i)
  Select i
    Case #VsK_Zurueck : ProcedureReturn Bool(ListSize(VsVerlauf()) > 0)
    Case #VsK_Roh : ProcedureReturn Bool(*VsMd <> 0 Or VsHtml Or (VsSvg() And (VsArt = #Vor_Bild Or HsRoh)))
    Case #VsK_Netz : ProcedureReturn HsAktiv()
    Case #VsK_Einpassen, #VsK_Voll : ProcedureReturn Bool(Not HsAktiv())
    Case #VsK_Breite : ProcedureReturn Bool(Not HsAktiv() And Not DmAktiv())
    Case #VsK_Drehen : ProcedureReturn Bool(VsArt = #Vor_Bild Or DmAktiv())
  EndSelect
  ProcedureReturn #True
EndProcedure

Procedure.i VsFormatiert()                                ; steht gerade formatiertes Markdown da?
  ProcedureReturn Bool(VsFertig And *VsMd <> 0 And Einst\MarkdownRoh = 0)
EndProcedure

Procedure.i VsKnopfAn(i.i)
  Select i
    Case #VsK_Oeffnen : ProcedureReturn Bool(VsPfad <> "" And VsTyp <> #Typ_Ordner)
    Case #VsK_Speichern : ProcedureReturn Bool(VsPfad <> "" And VsTyp <> #Typ_Ordner And VsFertig And VsArt <> #Vor_Nichts And VsArt <> #Vor_Ordner And VsArt <> #Vor_Cloud)
    Case #VsK_Drucken : ProcedureReturn Bool(VsPfad <> "" And VsFertig And Not HsAktiv() And VsArt <> #Vor_Modell And (VsBild <> 0 Or VsText <> ""))
    Case #VsK_Kleiner : ProcedureReturn Bool((VsBild <> 0 Or HsAktiv()) And VsZoom > #Vs_ZoomMin)
    Case #VsK_Groesser : ProcedureReturn Bool((VsBild <> 0 Or HsAktiv()) And VsZoom < #Vs_ZoomMax)
    Case #VsK_Einpassen : ProcedureReturn Bool(VsBild <> 0 And (VsZoom <> 1.0 Or DmVerstellt()))
    Case #VsK_Breite : ProcedureReturn Bool(VsBild <> 0 And Abs(VsInhaltB - VsFlB) > 2)
  EndSelect
  ProcedureReturn #True
EndProcedure

Declare VsZeichnen()
Declare VsStarten()
Declare VsOeffnen(folgen.i = #True)
Declare VsSchliessen()
Declare VsAnpassen()
Declare VsVollbild(an.i)
Declare VsGifZeit()

; Bild laden: erst mit dem eigenen Weg, unter Linux sonst mit dem, was das System kennt (HEIC, WebP, AVIF); dann drehen
Procedure.i VsBildLaden(pfad.s, maxB.i, maxH.i, hell.i, dunkel.i, dreh.i, *origB.Integer, *origH.Integer, *fehler.String)
  Protected bild
  If dreh & 1 : Swap maxB, maxH : EndIf
  If LCase(GetExtensionPart(pfad)) = "svg"                ; meist für weißes Papier gemacht: hell, auch im dunklen Farbschema
    bild = BildSvg(pfad, ClampI(maxB, 16, 8000), ClampI(maxH, 16, 8000), RGB(255, 255, 255), IIfI(Bool(hell = dunkel), RGB(255, 255, 255), RGB(238, 238, 238)), *origB, *origH)
    If bild = 0 : *fehler\s = "Dieses SVG lässt sich hier nicht als Bild zeigen." : ProcedureReturn 0 : EndIf
  Else
  bild = BildLaden(pfad, maxB, maxH, hell, dunkel, *origB, *origH, *fehler)
  CompilerIf #PB_Compiler_OS <> #PB_OS_MacOS
    If bild = 0 : bild = BildLadenSystem(pfad, maxB, maxH, hell, dunkel, *origB, *origH) : If bild : *fehler\s = "" : EndIf : EndIf
  CompilerEndIf
  EndIf
  If bild And dreh & 3 : bild = BildViertel(bild, dreh) : If dreh & 1 : Swap *origB\i, *origH\i : EndIf : EndIf
  ProcedureReturn bild
EndProcedure

; --- Laden (Thread) --------------------------------------------------------------------------------------------------
Procedure.s VsOrdnerText(List o.s(), List f.s(), ordner.i, dateien.i, bytes.q)
  Protected t.s
  SortList(o(), #PB_Sort_Ascending | #PB_Sort_NoCase) : SortList(f(), #PB_Sort_Ascending | #PB_Sort_NoCase)
  t = Str(ordner) + " Ordner, " + Str(dateien) + " Dateien, " + FmtGroesse(bytes) + " (ohne Unterordner)" + #LF$ + #LF$
  ForEach o() : t + LSet("", 10) + "  " + o() + "/" + #LF$ : Next
  ForEach f() : t + RSet(StringField(f(), 2, Chr(9)), 10) + "  " + StringField(f(), 1, Chr(9)) + #LF$ : Next
  If ordner > 1000 Or dateien > 1000 : t + #LF$ + "… (je höchstens 1000 gezeigt)" : EndIf
  ProcedureReturn t
EndProcedure

Procedure.s VsOrdnerListe(pfad.s, *fehler.String)
  Protected d, n, ordner, dateien, bytes.q, name.s, NewList o.s(), NewList f.s()
  If ArcIst(pfad)
    Protected NewList e.Eintrag(), a.String, i.String
    ArcTeilen(pfad, @a, @i)
    *fehler\s = ArcInhalt(a\s, i\s, #True, e())
    If *fehler\s <> "" : ProcedureReturn "" : EndIf
    ForEach e()
      If e()\Typ = #Typ_Ordner
        ordner + 1 : If ordner <= 1000 : AddElement(o()) : o() = e()\Name : EndIf
      Else
        dateien + 1 : bytes + e()\Groesse
        If dateien <= 1000 : AddElement(f()) : f() = e()\Name + Chr(9) + FmtGroesse(e()\Groesse) : EndIf
      EndIf
    Next
    ProcedureReturn VsOrdnerText(o(), f(), ordner, dateien, bytes)
  EndIf
  d = ExamineDirectory(#PB_Any, pfad, "*")
  If d = 0 : *fehler\s = "Der Ordner lässt sich nicht lesen." : ProcedureReturn "" : EndIf
  While NextDirectoryEntry(d)
    If LeserHalt : Break : EndIf
    name = DirectoryEntryName(d)
    If name = "." Or name = ".." : Continue : EndIf
    n + 1
    If DirectoryEntryType(d) = #PB_DirectoryEntry_Directory
      ordner + 1 : If ordner <= 1000 : AddElement(o()) : o() = name : EndIf
    Else
      dateien + 1 : bytes + DirectoryEntrySize(d)
      If dateien <= 1000 : AddElement(f()) : f() = name + Chr(9) + FmtGroesse(DirectoryEntrySize(d)) : EndIf
    EndIf
    If n >= 100000 : Break : EndIf
  Wend
  FinishDirectory(d)
  ProcedureReturn VsOrdnerText(o(), f(), ordner, dateien, bytes)
EndProcedure

Procedure VsThread(*a.VsAuftrag)
  Protected kod.String, f.String, typ, gr.q, echt.s
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected pool = CocoaMessage(0, 0, "NSAutoreleasePool new")
  CompilerEndIf
  If ArcIst(*a\Pfad)                                     ; Eintrag in einem Archiv: über eine private Zwischenkopie
    typ = ArcArt(*a\Pfad, @gr)
    If typ = #Typ_Datei
      echt = ArcDatei(*a\Pfad, #Vs_MaxArchiv, @f)
      *a\Pfad = echt
    EndIf
  EndIf
  If typ = #Typ_Ordner And FileSize(*a\Pfad) < 0 : *a\Art = #Vor_Ordner : Else : *a\Art = VorArtErkennen(*a\Pfad) : EndIf
  If Not LeserHalt And f\s = ""
    Select *a\Art
      Case #Vor_Bild
        *a\Bild = VsBildLaden(*a\Pfad, *a\MaxB, *a\MaxH, *a\Hell, *a\Dunkel, *a\Dreh, @*a\OrigB, @*a\OrigH, @f)
        If *a\Bild And *a\Dreh & 3 = 0 And Not *a\GifDa : *a\Gif = GifLaden(*a\Pfad) : EndIf
      Case #Vor_Pdf
        *a\Bild = PdfSeite(*a\Pfad, *a\Seite, *a\MaxB, *a\MaxH, @*a\Seiten, @f)
      Case #Vor_Text
        If LCase(GetExtensionPart(*a\Pfad)) = "svg" And Not *a\Roh
          *a\Bild = VsBildLaden(*a\Pfad, *a\MaxB, *a\MaxH, *a\Hell, *a\Dunkel, *a\Dreh, @*a\OrigB, @*a\OrigH, @f)
          f\s = "" : If *a\Bild : *a\Art = #Vor_Bild : EndIf      ; sonst wie bisher der Text
        EndIf
        If *a\Bild = 0
        *a\Text = ReplaceString(VorTextLaden(*a\Pfad, #Vs_MaxText, @*a\Gekuerzt, @kod), Chr(9), "    ")
        *a\Kodierung = kod\s
        If kod\s = "" : f\s = "Die Datei lässt sich nicht lesen." : ElseIf *a\Text = "" : f\s = "Die Datei ist leer." : EndIf
        If FindString("|md|markdown|mdown|mkd|", "|" + LCase(GetExtensionPart(*a\Pfad)) + "|") And *a\Text <> ""
          *a\Md = AllocateStructure(MdDokument)
          If *a\Md : MdLesen(*a\Text, *a\Md) : If ListSize(*a\Md\Bloecke()) = 0 : FreeStructure(*a\Md) : *a\Md = 0 : EndIf : EndIf
        EndIf
        *a\Html = Bool(*a\Text <> "" And HtmIst(GetExtensionPart(*a\Pfad)))
        EndIf
      Case #Vor_Hex
        *a\Text = VorHexLaden(*a\Pfad, 65536)
        If *a\Text = "" : f\s = "Die Datei lässt sich nicht lesen." : EndIf
      Case #Vor_Archiv
        *a\Text = VorArchivListe(*a\Pfad, 5000, @f)
      Case #Vor_Ordner
        *a\Text = VsOrdnerListe(*a\Pfad, @f)
      Case #Vor_Medien
        If Not FilmAn : f\s = "Videos und Musik in NC sind abgeschaltet (Einstellungen → Fenster)."
        ElseIf Not FilmGeht(GetExtensionPart(*a\Pfad)) : f\s = "Dieses Format kann der Player des Systems nicht."
        ElseIf Not FpBereit() : f\s = FpGrund
        Else : *a\Film = #True : EndIf
        If f\s <> "" : f\s + #LF$ + "„Öffnen“ oben startet das Programm dafür." : EndIf
      Case #Vor_Modell
        If StlAn : *a\Modell = DmLaden(*a\Pfad, @f) : Else : f\s = "3D-Modelle in NC sind abgeschaltet (Einstellungen → Fenster)." : EndIf
        If f\s <> "" : f\s + #LF$ + "„Öffnen“ oben startet das Programm dafür." : EndIf
      Case #Vor_Cloud
        f\s = "Die Datei liegt nur in der Cloud." + #LF$ + "„Öffnen“ oben lädt und öffnet sie."
      Default
        f\s = "Für diesen Eintrag gibt es keine Vorschau."
    EndSelect
  EndIf
  *a\Fehler = f\s
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    CocoaMessage(0, pool, "drain")
  CompilerEndIf
  If LeserHalt
    If *a\Bild : FreeImage(*a\Bild) : EndIf
    If *a\Gif : FreeImage(*a\Gif) : EndIf
    If *a\Md : FreeStructure(*a\Md) : EndIf
    If *a\Modell : DmFrei(*a\Modell) : EndIf
    FreeStructure(*a)
  Else
    PostEvent(#Ereignis_Vorschau, LeserFenster, 0, 0, *a)
  EndIf
  LeserZaehlen(-1)
EndProcedure

; Größe, in der Bild oder PDF-Seite gebraucht wird
Procedure VsSollMass(*b.Integer, *h.Integer)
  *b\i = ClampI(Int(VsFlB * VsZoom), 16, #Vs_MaxPixel) : *h\i = ClampI(Int(VsFlH * VsZoom), 16, #Vs_MaxPixel)
EndProcedure

Procedure VsWuenschen()
  VsNr + 1 : VsWunsch = #True
  VsStarten()
EndProcedure

Procedure VsStarten()
  Protected *a.VsAuftrag, b, h
  If Not VsWunsch Or LeserHalt Or Not VsOffen() : ProcedureReturn : EndIf
  If VsLaufend > 0 And (VsLaufend >= #Vs_MaxHaenger Or ElapsedMilliseconds() - VsStartMs < 3000) : ProcedureReturn : EndIf
  VsWunsch = #False
  VsSollMass(@b, @h)
  *a = AllocateStructure(VsAuftrag)
  *a\Nr = VsNr : *a\Pfad = VsPfad : *a\Seite = VsSeite : *a\MaxB = b : *a\MaxH = h
  *a\Dreh = VsDreh : *a\GifDa = Bool(VsGif <> 0 And VsFertig) : FilmAn = Bool(Einst\FilmInNC <> 0) : HtmAn = Bool(Einst\HtmlInNC <> 0) : StlAn = Bool(Einst\ModellInNC <> 0) : *a\Roh = HsRoh
  *a\Hell = ThemaMischen(Farbe\Liste, Farbe\Text, 0.10) : *a\Dunkel = ThemaMischen(Farbe\Liste, Farbe\Text, 0.20)
  VsGefragt = Str(b) + "x" + Str(h)
  VsLaufend + 1 : VsStartMs = ElapsedMilliseconds()
  LeserZaehlen(1)
  If CreateThread(@VsThread(), *a) = 0
    LeserZaehlen(-1) : VsLaufend - 1
    FreeStructure(*a)
    VsFehler = "Interner Fehler: kein Thread" : VsFertig = #True
    VsZeichnen()
  EndIf
EndProcedure

Procedure VsLinkVergessen()                               ; Inhalt wechselt unter der Maus: Hand-Zeiger zurücknehmen
  If VsLinkHover <> "" And IsGadget(#G_VCanvas) : SetGadgetAttribute(#G_VCanvas, #PB_Canvas_Cursor, #PB_Cursor_Default) : EndIf
  VsLinkHover = "" : VsLinkUnten = ""
EndProcedure

Procedure VsInhaltWeg(seiteBleibt.i = #False)
  If VsBild : FreeImage(VsBild) : VsBild = 0 : EndIf
  If VsGif : FreeImage(VsGif) : VsGif = 0 : VsGifZeit() : EndIf
  If FiAktiv() : FiWeg() : EndIf
  DmWeg()
  If Not seiteBleibt : HsWeg() : EndIf : VsHtml = #False : VsVektor = #False
  If *VsMd : MzVergessen() : FreeStructure(*VsMd) : *VsMd = 0 : EndIf
  VsLinkVergessen()
  VsText = "" : VsFehler = "" : VsKodierung = "" : VsGekuerzt = #False : VsArt = #Vor_Nichts
  VsOrigB = 0 : VsOrigH = 0 : VsZeilenZahl = 0 : VsUmbruch = -1 : VsRohZeilen = 0 : VsInhaltB = 0 : VsInhaltH = 0
EndProcedure

; Hauptthread, nach #Ereignis_Vorschau
Procedure VsErgebnis(*a.VsAuftrag)
  Protected gif, seite
  If *a = 0 : ProcedureReturn : EndIf
  VsLaufend - 1
  If *a\Nr <> VsNr Or Not VsOffen()
    If *a\Bild : FreeImage(*a\Bild) : EndIf
    If *a\Gif : FreeImage(*a\Gif) : EndIf
    If *a\Md : FreeStructure(*a\Md) : EndIf
    If *a\Modell : DmFrei(*a\Modell) : EndIf
  Else
    If *a\GifDa And *a\Dreh = 0 : gif = VsGif : VsGif = 0 : EndIf      ; nur schärfer nachgeladen: Es läuft an derselben Stelle weiter
    seite = Bool(*a\Html And HsAktiv() And HsPfad = *a\Pfad)          ; dieselbe Datei, neu gespeichert: nur neu laden, die Stelle bleibt
    VsInhaltWeg(seite)
    If *a\GifDa And *a\Dreh = 0 : VsGif = gif : Else : VsGif = *a\Gif : VsGifNr = 0 : If VsGif : SetImageFrame(VsGif, 0) : EndIf : EndIf
    VsArt = *a\Art : VsBild = *a\Bild : VsText = *a\Text : VsFehler = *a\Fehler : VsKodierung = *a\Kodierung
    VsGekuerzt = *a\Gekuerzt : VsSeiten = *a\Seiten : VsOrigB = *a\OrigB : VsOrigH = *a\OrigH
    If VsBild And (VsArt = #Vor_Pdf Or VsOrigB <= 0 Or VsOrigH <= 0) : VsOrigB = ImageWidth(VsBild) : VsOrigH = ImageHeight(VsBild) : EndIf
    VsEcht = *a\Pfad
    *VsMd = *a\Md : If *VsMd : MzSchriftenLaden() : EndIf
    VsFertig = #True : VsLeer = #False
    VsHtml = *a\Html : VsVektor = Bool(VsBild And (VsArt = #Vor_Pdf Or VsSvg()))
    If HsFrei <> VsPfad : HsFrei = "" : EndIf                                  ; erlaubt war es nur für die Datei davor
    If seite : HvNeuLaden() : ElseIf VsHtml And Not HsRoh : HsZeigen() : EndIf
    If *a\Film : If Not FiAuf(VsEcht) : VsFehler = "Der Player des Systems ließ sich nicht starten." : EndIf : EndIf
    If *a\Modell : DmAuf(*a\Modell) : DmFrisch(100) : EndIf
    If VsVoll And VsBild = 0 And Not FiAktiv() And Not DmAktiv() : VsVollbild(#False) : EndIf      ; Text und Fehler gehören nicht ins Vollbild
    VsZeichnen() : VsGifZeit()
    If VsSprung <> "" And *VsMd : VsSprungY = MzMarkeY(VsSprung) : EndIf      ; erst nach dem Umbruch bekannt
    If VsSprungY > 0 : VsY = VsSprungY : VsZeichnen() : EndIf
    VsSprung = "" : VsSprungY = -1
  EndIf
  FreeStructure(*a)
  VsStarten()
EndProcedure

; --- Umbruch ---------------------------------------------------------------------------------------------------------
Procedure VsZeileAn(start.i, laenge.i, nr.i)
  If VsZeilenZahl > ArraySize(VsZeilen()) : ReDim VsZeilen(VsZeilenZahl * 2 + 256) : EndIf
  VsZeilen(VsZeilenZahl)\Start = start : VsZeilen(VsZeilenZahl)\Laenge = laenge : VsZeilen(VsZeilenZahl)\Nr = nr
  VsZeilenZahl + 1 : If laenge > VsLaengste : VsLaengste = laenge : EndIf
EndProcedure

; Zerlegt VsText in Bildschirmzeilen zu höchstens spalten Zeichen (0 = nicht umbrechen), möglichst an Leerzeichen.
Procedure VsUmbrechen(spalten.i)
  Protected *p.Unicode = @VsText, i, start, nr = 1, zeigNr = 1, leer = -1, e
  VsZeilenZahl = 0 : VsLaengste = 0
  If VsText = "" : ProcedureReturn : EndIf
  Repeat
    If *p\u = 0
      If i > start Or VsZeilenZahl = 0 : VsZeileAn(start, i - start, zeigNr) : EndIf
      Break
    ElseIf *p\u = 10
      VsZeileAn(start, i - start, zeigNr)
      nr + 1 : zeigNr = nr : start = i + 1 : leer = -1
    Else
      If spalten > 0 And i - start >= spalten
        e = i
        If leer > start + spalten / 2 : e = leer + 1 : ElseIf *p\u >= $DC00 And *p\u <= $DFFF : e = i - 1 : EndIf
        VsZeileAn(start, e - start, zeigNr)
        zeigNr = 0 : start = e : leer = -1
      EndIf
      If *p\u = 32 : leer = i : EndIf
    EndIf
    i + 1 : *p + 2
  ForEver
EndProcedure

; --- Zeichnen --------------------------------------------------------------------------------------------------------
Procedure.s VsKurz(t.s, maxB.i, hinten.i = #False)  ; in der Mitte kürzen, die Endung bleibt lesbar; hinten: der Anfang ist wichtiger
  Protected n = Len(t)
  If TextWidth(t) <= maxB : ProcedureReturn t : EndIf
  If hinten : While n > 4 And TextWidth(Left(t, n) + "…") > maxB : n - 1 : Wend : ProcedureReturn Left(t, n) + "…" : EndIf
  While n > 4 And TextWidth(Left(t, n / 2) + "…" + Right(t, n - n / 2)) > maxB : n - 1 : Wend
  ProcedureReturn Left(t, n / 2) + "…" + Right(t, n - n / 2)
EndProcedure

Procedure.s VsArtName()
  Select VsArt
    Case #Vor_Bild : ProcedureReturn IIfS(VsSvg(), "SVG", "Bild")
    Case #Vor_Pdf : ProcedureReturn "PDF"
    Case #Vor_Text : ProcedureReturn IIfS(Bool(*VsMd <> 0), "Markdown", IIfS(HsAktiv(), "HTML", "Text"))
    Case #Vor_Hex : ProcedureReturn "Binärdatei"
    Case #Vor_Archiv : ProcedureReturn "Archiv"
    Case #Vor_Ordner : ProcedureReturn "Ordner"
    Case #Vor_Medien : ProcedureReturn IIfS(FilmNurTon(GetExtensionPart(VsName)), "Musik", "Video")
    Case #Vor_Modell : ProcedureReturn "3D-Modell"
    Case #Vor_Cloud : ProcedureReturn "nur in der Cloud"
  EndSelect
  ProcedureReturn ""
EndProcedure

Procedure.s VsInfo()
  Protected t.s = VsArtName()
  If VsPfad = "" : ProcedureReturn "" : EndIf
  If VsArt = #Vor_Bild And VsOrigB : t + " · " + Str(VsOrigB) + " × " + Str(VsOrigH) : EndIf
  If DmAktiv() : t + " · " + DmInfo() : EndIf
  If VsArt = #Vor_Medien And FiMitBild() And FpJetzt\B > 0 : t + " · " + Str(FpJetzt\B) + " × " + Str(FpJetzt\H) : EndIf
  If VsArt = #Vor_Pdf And VsSeiten : t + " · Seite " + Str(VsSeite) + " von " + Str(VsSeiten) : EndIf
  If HsAktiv() : t + IIfS(HvFrei, " · Netz und Skripte erlaubt", " · ohne Netz und Skripte")
  ElseIf VsArt = #Vor_Text And VsKodierung <> "" : t + " · " + VsKodierung : EndIf
  If VsArt = #Vor_Text And VsGekuerzt : t + " · nur das erste MB" : EndIf
  If VsArt = #Vor_Hex And VsGroesse > 65536 : t + " · nur die ersten 64 KB" : EndIf
  If VsTyp <> #Typ_Ordner And VsGroesse >= 0 : t + " · " + FmtGroesse(VsGroesse) : EndIf
  If VsDatum > 0 : t + " · " + FmtDatum(VsDatum, Date()) : EndIf
  If Left(t, 3) = " · " : t = Mid(t, 4) : EndIf
  ProcedureReturn t
EndProcedure

Procedure VsGrenzen()
  VsX = ClampI(VsX, 0, MaxI(0, VsInhaltB - VsFlB)) : VsY = ClampI(VsY, 0, MaxI(0, VsInhaltH - VsFlH))
EndProcedure

; Ein Knopf (Schrift und Zeichenmodus sind gesetzt); Lage merken für die Maus
Procedure VsKnopfMalen(i.i, x.i, y.i, grund.i)
  Protected f, an = VsKnopfAn(i)
  If VsKnopfB(i) = 0 : VsKnopfX(i) = -1 : ProcedureReturn : EndIf
  VsKnopfX(i) = x : VsKnopfY(i) = y
  RoundBox(x, y, VsKnopfB(i), VsKnopfH, Int(5 * VsS), Int(5 * VsS), IIfI(Bool(i = VsKnopfHover And an), Farbe\Cursor, ThemaMischen(grund, Farbe\Text, 0.12)))
  f = IIfI(Bool(i = VsKnopfHover), Farbe\CursorText, Farbe\Text)
  If Not an : f = ThemaMischen(grund, Farbe\TextGedimmt, 0.5) : EndIf
  DrawText(x + (VsKnopfB(i) - TextWidth(VsKnopfName(i))) / 2, y + Int(3 * VsS), VsKnopfName(i), f)
EndProcedure

Procedure.s VsLinkText(ziel.s)                            ; ganze Adresse zeigen, bevor man klickt
  Select MdZielArt(ziel)
    Case #MdZ_Netz : ProcedureReturn "Im Browser öffnen: " + ziel
    Case #MdZ_Marke : ProcedureReturn "Springt zu: " + ziel
    Case #MdZ_Datei : ProcedureReturn "Zeigen: " + URLDecoder(ziel, #PB_UTF8)
  EndSelect
  ProcedureReturn "Wird nicht geöffnet: " + ziel
EndProcedure

Procedure VsZeichnen()
  Protected fussH, grund = IIfI(VsVoll, 0, Farbe\Liste), luecke, rest, prozentB, knY, knB, reihe, w, h, kopf, fuss, rand, zb, i, y, x, nrB, spalten, f.d, t.s, n, m, bh, rb
  If Not VsOffen() : ProcedureReturn : EndIf
  If Not StartDrawing(CanvasOutput(#G_VCanvas)) : ProcedureReturn : EndIf
  w = OutputWidth() : h = OutputHeight()
  VsS = MaxD(1, w / MaxD(1, GadgetWidth(#G_VCanvas)))
  rand = Int(12 * VsS)
  DrawingFont(SchriftKlein\Id) : n = TextHeight("Äg") : fuss = n + Int(14 * VsS)
  luecke = Int(5 * VsS) : VsKnopfH = n + Int(6 * VsS)
  For i = 0 To #VsK_Letzter
    VsKnopfB(i) = 0 : If Not VsKnopfDa(i) Or (VsVoll And i <= #VsK_Zu) : Continue : EndIf
    VsKnopfB(i) = TextWidth(VsKnopfName(i)) + Int(14 * VsS)
    If i <= #VsK_Zu : knB + VsKnopfB(i) + luecke : EndIf
  Next
  prozentB = TextWidth("0000 %")
  If Not VsVoll And w - knB - 2 * rand < 290 * VsS                                 ; schmal: Knöpfe unter dem Namen, bei Bedarf in mehreren Reihen
    reihe = 1 : x = rand
    For i = 0 To #VsK_Zu
      If VsKnopfB(i) = 0 : Continue : EndIf
      If x > rand And x + VsKnopfB(i) > w - rand : reihe + 1 : x = rand : EndIf
      x + VsKnopfB(i) + luecke
    Next
  EndIf
  DrawingFont(SchriftFett\Id) : m = TextHeight("Äg") : kopf = m + n + Int(14 * VsS)
  If reihe : knY = kopf - Int(2 * VsS) : kopf + reihe * (VsKnopfH + luecke) : Else : knY = (kopf - VsKnopfH) / 2 : EndIf
  fussH = fuss : If VsVoll : kopf = 0 : fuss = 0 : rand = 0 : EndIf      ; der Fuß legt sich im Vollbild über das Bild
  VsFlB = MaxI(16, w - 2 * rand) : VsFlH = MaxI(16, h - kopf - fuss - 2 * rand)
  VsFlX = rand : VsFlY = kopf + rand
  Box(0, 0, w, h, grund)
  DrawingMode(#PB_2DDrawing_Transparent)

  If VsFertig And VsBild And DmAktiv()                              ; immer so groß wie die Fläche; beim Drehen vielleicht gröber
    VsInhaltB = VsFlB : VsInhaltH = VsFlH : VsBildX = rand : VsBildY = kopf + rand
    DrawImage(ImageID(VsBild), rand, kopf + rand, VsFlB, VsFlH)
  ElseIf VsFertig And VsBild
    ; eingepasst; kleine Bilder höchstens in Originalgröße (ein Bildpunkt = ein Punkt), dann mal Zoom
    f = MinD(VsFlB / VsOrigB, VsFlH / VsOrigH)
    If VsArt = #Vor_Bild And f > VsS And Not VsVektor : f = VsS : EndIf
    VsInhaltB = MaxI(1, Int(VsOrigB * f * VsZoom)) : VsInhaltH = MaxI(1, Int(VsOrigH * f * VsZoom))
    VsGrenzen()
    x = rand + MaxI(0, (VsFlB - VsInhaltB) / 2) - VsX : y = kopf + rand + MaxI(0, (VsFlH - VsInhaltH) / 2) - VsY
    VsBildX = x : VsBildY = y
    If VsGif : DrawingMode(#PB_2DDrawing_AlphaBlend) : DrawImage(ImageID(VsGif), x, y, VsInhaltB, VsInhaltH) : DrawingMode(#PB_2DDrawing_Transparent)
    Else : DrawImage(ImageID(VsBild), x, y, VsInhaltB, VsInhaltH) : EndIf
  ElseIf VsFertig And HsAktiv()                                     ; die Seite liegt als eigenes Gadget darüber
    VsInhaltB = 0 : VsInhaltH = 0
    If Not HvDa : DrawingFont(SchriftNormal\Id) : DrawText((w - TextWidth("lädt …")) / 2, (h - TextHeight("Äg")) / 2, "lädt …", Farbe\TextGedimmt) : EndIf
  ElseIf VsFormatiert()
    VsInhaltB = 0 : VsInhaltH = MzSatz(*VsMd, VsFlB, VsS) : VsZeileH = MzHoehe(#MzF_Normal)
    VsGrenzen()
    ClipOutput(0, kopf, w, MaxI(1, h - kopf - fuss))
    MzMalen(rand, kopf + rand - VsY, kopf, h - fuss)
    UnclipOutput()
  ElseIf VsFertig And VsText <> ""
    DrawingFont(VsMono\Id)
    VsZeileH = TextHeight("Äg") + Int(2 * VsS) : zb = MaxI(1, TextWidth("0000000000")) 
    If VsRohZeilen = 0 : VsRohZeilen = CountString(VsText, #LF$) + 1 : EndIf      ; bis 1 MB: nicht bei jedem Rollschritt zählen
    If VsArt = #Vor_Text : nrB = (Len(Str(VsRohZeilen)) + 2) * zb / 10 : EndIf
    spalten = MaxI(8, (VsFlB - nrB) * 10 / zb)
    If VsArt <> #Vor_Text : spalten = 0 : EndIf                    ; Hex und Listen nicht umbrechen
    If spalten <> VsUmbruch : VsUmbrechen(spalten) : VsUmbruch = spalten : EndIf
    VsInhaltB = IIfI(spalten, 0, VsLaengste * zb / 10) : VsInhaltH = VsZeilenZahl * VsZeileH      ; Hex und Listen rollen auch seitwärts
    VsGrenzen()
    ClipOutput(0, kopf, w, MaxI(1, h - kopf - fuss))
    For i = VsY / VsZeileH To VsZeilenZahl - 1
      y = kopf + rand + i * VsZeileH - VsY
      If y > h - fuss : Break : EndIf
      If nrB And VsZeilen(i)\Nr
        t = Str(VsZeilen(i)\Nr)
        DrawText(rand + nrB - Int(1.5 * zb / 10) - TextWidth(t), y, t, ThemaMischen(Farbe\Liste, Farbe\TextGedimmt, 0.6))
      EndIf
      If VsZeilen(i)\Laenge : DrawText(rand + nrB - VsX, y, PeekS(@VsText + VsZeilen(i)\Start * 2, VsZeilen(i)\Laenge), Farbe\Datei) : EndIf
    Next
    UnclipOutput()
  Else
    t = VsFehler
    If VsPfad = "" : t = "Kein Eintrag ausgewählt." : ElseIf Not VsFertig Or DmAktiv() : t = "lädt …" : ElseIf FiAktiv() : t = FiMitte() : EndIf
    DrawingFont(SchriftNormal\Id)
    n = CountString(t, #LF$) + 1 : y = kopf + (h - kopf - fuss - n * TextHeight("Äg")) / 2
    For i = 1 To n
      DrawText((w - TextWidth(StringField(t, i, #LF$))) / 2, y, StringField(t, i, #LF$), Farbe\TextGedimmt) : y + TextHeight("Äg")
    Next
  EndIf

  ; Rollbalken (nur Anzeige)
  If VsInhaltH > VsFlH
    m = h - kopf - fuss : bh = MaxI(Int(24 * VsS), Int(m * (VsFlH / VsInhaltH))) : rb = Int(5 * VsS)
    y = kopf + Int((m - bh) * (VsY / MaxD(1, VsInhaltH - VsFlH)))
    RoundBox(w - rb - Int(2 * VsS), y, rb, bh, rb / 2, rb / 2, Farbe\Rollbalken)
  EndIf
  If VsInhaltB > VsFlB
    bh = MaxI(Int(24 * VsS), Int(w * (VsFlB / VsInhaltB))) : rb = Int(5 * VsS)
    x = Int((w - bh) * (VsX / MaxD(1, VsInhaltB - VsFlB)))
    RoundBox(x, h - fuss - rb - Int(2 * VsS), bh, rb, rb / 2, rb / 2, Farbe\Rollbalken)
  EndIf

  ; Kopf und Fuß zuletzt: decken ab, was vom Bild darüber hinausragt
  If Not VsVoll
  Box(0, 0, w, kopf, Farbe\PfadAktiv) : Box(0, kopf - MaxI(1, Int(VsS)), w, MaxI(1, Int(VsS)), Farbe\Linie)
  DrawingFont(SchriftFett\Id) : m = TextHeight("Äg")
  DrawText(rand, Int(5 * VsS), VsKurz(IIfS(Bool(VsName <> ""), VsName, "Vorschau"), w - 2 * rand - IIfI(reihe, 0, knB)), Farbe\Text)
  DrawingFont(SchriftKlein\Id)
  DrawText(rand, Int(7 * VsS) + m, VsKurz(VsInfo(), w - 2 * rand - IIfI(reihe, 0, knB), DmAktiv()), Farbe\TextGedimmt)
  x = IIfI(reihe, rand, w - rand - knB + luecke)
  For i = 0 To #VsK_Zu                                              ; ✕ ganz rechts
    If VsKnopfB(i) = 0 : VsKnopfX(i) = -1 : Continue : EndIf
    If reihe And x > rand And x + VsKnopfB(i) > w - rand : x = rand : knY + VsKnopfH + luecke : EndIf
    VsKnopfMalen(i, x, knY, Farbe\PfadAktiv)
    x + VsKnopfB(i) + luecke
  Next
  Else : For i = 0 To #VsK_Zu : VsKnopfX(i) = -1 : Next
  EndIf
  fuss = fussH : rand = Int(12 * VsS) : rest = w - 2 * rand
  If VsVoll And (Not VsVollLeiste Or VsBild = 0)                    ; nichts über dem Bild; die Leiste des Players ist ein eigenes Gadget
    For i = #VsK_Kleiner To #VsK_Letzter : VsKnopfX(i) = -1 : VsKnopfB(i) = 0 : Next
    StopDrawing()
    FiPlatz(0, 0, 0)
    ProcedureReturn
  EndIf
  Box(0, h - fuss, w, fuss, Farbe\Kopf) : Box(0, h - fuss, w, MaxI(1, Int(VsS)), Farbe\Linie)
  If VsBild Or HsAktiv()
    y = h - fuss + (fuss - VsKnopfH) / 2
    rest - prozentB - luecke
    For i = #VsK_Kleiner To #VsK_Letzter : If VsKnopfB(i) : rest - VsKnopfB(i) - luecke : EndIf : Next
    For i = 1 To 3                                                  ; schmal: erst „Breite“ weg, dann „Einpassen“, dann „Drehen“ (Tasten und Mausrad gehen weiter)
      n = Val(StringField(Str(#VsK_Breite) + "," + Str(#VsK_Einpassen) + "," + Str(#VsK_Drehen), i, ","))
      If rest < 0 And VsKnopfB(n) : rest + VsKnopfB(n) + luecke : VsKnopfB(n) = 0 : EndIf
    Next
    x = rand + MaxI(0, rest) + luecke
    VsKnopfMalen(#VsK_Kleiner, x, y, Farbe\Kopf) : x + VsKnopfB(#VsK_Kleiner) + luecke
    t = Str(Int(Round(VsZoom * 100, #PB_Round_Nearest))) + " %"
    DrawText(x + (prozentB - TextWidth(t)) / 2, y + Int(3 * VsS), t, Farbe\Text) : x + prozentB + luecke
    For i = #VsK_Groesser To #VsK_Letzter : VsKnopfMalen(i, x, y, Farbe\Kopf) : If VsKnopfB(i) : x + VsKnopfB(i) + luecke : EndIf : Next
  Else
    For i = #VsK_Kleiner To #VsK_Letzter : VsKnopfX(i) = -1 : VsKnopfB(i) = 0 : Next
  EndIf
  t = "↑ ↓ Datei"
  If DmAktiv() : t + "   ·   Ziehen dreht, Umschalt verschiebt, Mausrad zoomt" : EndIf
  If HsAktiv() Or (VsText <> "" And VsInhaltH > VsFlH) : t + "   ·   Bild ↑ ↓ rollen" : EndIf
  If VsArt = #Vor_Pdf And VsSeiten > 1 : t + "   ·   ← → Seite" : EndIf
  If ListSize(VsVerlauf()) And Not DmAktiv() : t + "   ·   ← zurück" : EndIf
  If VsArt = #Vor_Bild And Not VsFest : t + "   ·   ← → Bild" : EndIf
  If FiAktiv() : t + "   ·   ← → " + Str(#Film_Sprung) + " Sekunden   ·   Leertaste Start/Pause   ·   Esc schließt"
  ElseIf VsVoll : t = "Esc verlässt das Vollbild   ·   " + t
  Else : t + "   ·   Leertaste schließt" : EndIf
  If VsLinkHover <> "" : t = VsLinkText(VsLinkHover) : EndIf
  If rest > 90 * VsS : DrawText(rand, h - fuss + Int(7 * VsS), VsKurz(t, rest), Farbe\TextGedimmt) : EndIf
  If Not VsEigen                                                    ; Rahmen wie bei den Dateifenstern
    DrawingMode(#PB_2DDrawing_Outlined)
    For i = 0 To MaxI(1, Int(VsS)) - 1 : Box(i, i, w - 2 * i, h - 2 * i, ThemaMischen(Farbe\Linie, Farbe\TextGedimmt, 0.25)) : Next
  EndIf
  StopDrawing()
  If FiAktiv()
    If Not FiMitBild() And StartVectorDrawing(CanvasVectorOutput(#G_VCanvas, #PB_Unit_Pixel))      ; Musik: Note über dem Namen
      x = MinI(Int(96 * VsS), VsFlH / 3)
      If x > 20 * VsS : SymbolMalen(IIfI(Bool(FpJetzt\Zustand = #Fp_Fehler), #Sym_Film, #Sym_Musik), (w - x) / 2, VsFlY + VsFlH / 2 - x * 1.4, x, ThemaMischen(grund, Farbe\TextGedimmt, 0.6), 1.4) : EndIf
      StopVectorDrawing()
    EndIf
    FiPlatz(Int(kopf / VsS), Int(fuss / VsS), IIfI(VsEigen, 0, 1))
  EndIf
  HsPlatz(Int(Round(kopf / VsS, #PB_Round_Up)), Int(Round(fuss / VsS, #PB_Round_Up)), IIfI(VsEigen, 0, 1))
EndProcedure

; --- Bewegte GIFs ----------------------------------------------------------------------------------------------------
Procedure VsGifZeit()                                     ; Zeitgeber passend zum gezeigten Einzelbild, 0 = aus
  Protected ms
  If VsGif And VsOffen() : ms = GetImageFrameDelay(VsGif) : If ms < 20 : ms = 100 : EndIf : EndIf      ; „so schnell es geht“ heißt überall 100 ms
  If ms = VsGifMs : ProcedureReturn : EndIf
  If VsGifMs And IsWindow(VsFenster()) : RemoveWindowTimer(VsFenster(), #Vs_ZeitGif) : EndIf
  VsGifMs = ms : If ms : AddWindowTimer(VsFenster(), #Vs_ZeitGif, ms) : EndIf
EndProcedure

Procedure VsGifTakt()
  If VsGif = 0 Or Not VsOffen() Or Not VsFertig : ProcedureReturn : EndIf
  VsGifNr = (VsGifNr + 1) % ImageFrameCount(VsGif) : SetImageFrame(VsGif, VsGifNr)
  If VsVoll Or VsInhaltB > VsFlB Or VsInhaltH > VsFlH : VsZeichnen()
  ElseIf StartDrawing(CanvasOutput(#G_VCanvas))           ; sonst genügt das Bild selbst: spart bei schnellen GIFs das meiste
    Box(VsBildX, VsBildY, VsInhaltB, VsInhaltH, Farbe\Liste)
    DrawingMode(#PB_2DDrawing_AlphaBlend) : DrawImage(ImageID(VsGif), VsBildX, VsBildY, VsInhaltB, VsInhaltH)
    StopDrawing()
  EndIf
  VsGifZeit()
EndProcedure

; --- Folgen ----------------------------------------------------------------------------------------------------------
Procedure.s VsListenSchluessel()
  Protected *l.Liste = @Seite(Aktiv)
  If *l\Cursor < 0 Or *l\Cursor >= *l\Anzahl : ProcedureReturn "" : EndIf
  ProcedureReturn ListeEintragPfad(*l, @*l\Zeile(*l\Cursor))
EndProcedure

; Zeigt die Cursorzeile der aktiven Liste; tut nichts, solange sich weder Eintrag noch Größe oder Datum ändern.
Procedure VsFolgen()
  Protected *l.Liste = @Seite(Aktiv), *e.Eintrag, pfad.s, schluessel.s
  If Not VsOffen() Or (*l\Laedt And Not *l\LaedtStill) : ProcedureReturn : EndIf
  If *l\Cursor >= 0 And *l\Cursor < *l\Anzahl
    *e = @*l\Zeile(*l\Cursor)
    If *e\Typ <> #Typ_Hoch : pfad = ListeEintragPfad(*l, *e) : EndIf
  EndIf
  If VsFest
    If pfad = VsFestListe Or (pfad = "" And VsFestListe = VsListenSchluessel()) : ProcedureReturn : EndIf
    VsFest = #False
  EndIf
  If pfad <> "" : schluessel = pfad + Chr(9) + Str(*e\Groesse) + Chr(9) + Str(*e\Datum) : EndIf
  If schluessel = VsSchluessel And (VsFertig Or VsLeer Or VsSeit) : ProcedureReturn : EndIf
  ClearList(VsVerlauf()) : VsSprung = "" : VsSprungY = -1
  If pfad <> VsPfad
    DmPfad = "" : VsSeite = 1 : VsZoom = 1.0 : VsX = 0 : VsY = 0 : VsDreh = 0
    If FiAktiv() : FpPause() : EndIf : If pfad <> FiStart : FiStart = "" : EndIf
  ElseIf FiAktiv() And FpJetzt\Zustand <> #Fp_Fehler                                ; wächst noch oder bekam ein neues Datum: der Film läuft weiter
    VsSchluessel = schluessel : VsGroesse = *e\Groesse : VsDatum = *e\Datum : VsZeichnen() : ProcedureReturn
  EndIf                                                                             ; nur neu gespeichert: Stelle behalten
  VsSchluessel = schluessel : VsPfad = pfad
  VsFertig = #False : VsLeer = #False : VsSeit = ElapsedMilliseconds()
  If pfad = ""
    VsName = "" : VsNr + 1 : VsWunsch = #False : VsLeer = #True
    VsInhaltWeg() : VsZeichnen()
  Else
    VsName = *e\Name : VsTyp = *e\Typ : VsGroesse = *e\Groesse : VsDatum = *e\Datum
    VsWuenschen()
  EndIf
EndProcedure

Procedure VsVollLeisteZeigen(an.i)
  VsVollUm = ElapsedMilliseconds()
  If Bool(an) = VsVollLeiste : ProcedureReturn : EndIf
  VsVollLeiste = Bool(an) : VsZeichnen()
  MacZeigerWeg(VsFenster(), Bool(Not an), #G_VFilm) : SetGadgetAttribute(#G_VCanvas, #PB_Canvas_Cursor, IIfI(Bool(an), #PB_Cursor_Default, #PB_Cursor_Invisible))
EndProcedure

Procedure VsVollTakt()                                    ; Leiste kommt mit der Maus und geht nach 2,5 s
  Protected x, y
  If DialogOffen Or Not MacVollbildPasst(#Fenster_Vorschau) : VsVollbild(#False) : ProcedureReturn : EndIf      ; ein Dialog soll nie dahinter liegen; Monitor abgezogen
  x = WindowMouseX(#Fenster_Vorschau) : y = MacMausFensterY(#Fenster_Vorschau)
  If Abs(x - VsVollMX) > 3 Or Abs(y - VsVollMY) > 3
    VsVollMX = x : VsVollMY = y : VsVollLeisteZeigen(#True)
  ElseIf VsVollLeiste And ElapsedMilliseconds() - VsVollUm > 2500 And VsKnopfHover < 0 And FiZieh = 0
    VsVollLeisteZeigen(#False)
  EndIf
EndProcedure

; alle 100 ms
Procedure VsTakt()
  Protected b, h
  If Not VsOffen() : ProcedureReturn : EndIf
  If VsVoll : VsVollTakt() : EndIf
  If Not DialogOffen : VsFolgen() : EndIf
  VsStarten()
  HsTakt() : If Not VsOffen() : ProcedureReturn : EndIf
  DmTakt() : If Not VsOffen() : ProcedureReturn : EndIf
  FiTakt() : If Not VsOffen() : ProcedureReturn : EndIf           ; der Rückfall kann die Ansicht schließen
  If Not VsFertig And VsPfad <> ""
    If Not VsLeer And ElapsedMilliseconds() - VsSeit > 200          ; alter Inhalt bleibt kurz stehen, sonst flackert es
      VsInhaltWeg() : VsLeer = #True : VsZeichnen()
    ElseIf VsWunsch And VsLaufend >= #Vs_MaxHaenger And ElapsedMilliseconds() - VsStartMs > 3000
      VsFehler = "Die Vorschau hängt an einem Laufwerk, das nicht antwortet." : VsFertig = #True : VsZeichnen()
    ElseIf Not VsWunsch And VsLaufend > 0 And ElapsedMilliseconds() - VsStartMs > 15000        ; kommt das Ergebnis doch noch, wird es gezeigt
      VsFehler = "Das Laufwerk antwortet nicht." + #LF$ + "Die Vorschau erscheint, sobald die Datei gelesen ist." : VsFertig = #True : VsZeichnen()
    EndIf
  ElseIf VsBild And Not VsWunsch And VsLaufend = 0 And Not DmAktiv()
    ; Fenster größer oder hineingezoomt: schärfer nachladen, bis dahin steht das alte Bild vergrößert da.
    ; PDF-Seiten auch beim Verkleinern: frisch gemalt sind sie sauberer als verkleinert.
    VsSollMass(@b, @h)
    If VsInhaltB > ImageWidth(VsBild) * 1.02 And VsGefragt <> Str(b) + "x" + Str(h) And (VsVektor Or ImageWidth(VsBild) < VsOrigB)
      VsWuenschen()
    ElseIf VsVektor And ImageWidth(VsBild) > VsInhaltB * 1.3 And VsGefragt <> Str(b) + "x" + Str(h)
      VsWuenschen()
    EndIf
  EndIf
EndProcedure

; --- Bedienung -------------------------------------------------------------------------------------------------------
Declare VsMausGebunden()
Declare VsGroesse_Geaendert()
Procedure VsMerken()
  If VsOffen() And VsModus = 1
    Einst\VorschauX = WindowX(#Fenster_Vorschau) : Einst\VorschauY = MacFensterY(#Fenster_Vorschau)
    Einst\VorschauB = WindowWidth(#Fenster_Vorschau) : Einst\VorschauH = WindowHeight(#Fenster_Vorschau)
  EndIf
EndProcedure

Procedure VsFlaecheWeg()                                  ; Fenster oder Gadgets weg; der Inhalt bleibt im Speicher, ein Film läuft weiter
  VsMerken()
  If VsGifMs : RemoveWindowTimer(VsFenster(), #Vs_ZeitGif) : VsGifMs = 0 : EndIf
  FiGadgetsWeg() : HsGadgetsWeg()
  UnbindGadgetEvent(#G_VCanvas, @VsMausGebunden(), #PB_EventType_MouseMove)
  If VsModus = 3 : MacZeigerWeg(#Fenster_Vorschau, #False) : MacVollbildZu() : EndIf
  FreeGadget(#G_VCanvas)
  If VsEigen
    If VsModus = 1 : UnbindEvent(#PB_Event_SizeWindow, @VsGroesse_Geaendert(), #Fenster_Vorschau) : EndIf
    CloseWindow(#Fenster_Vorschau)
  Else
    RemoveWindowTimer(#Fenster, 10)
  EndIf
EndProcedure

Procedure VsSchliessen()
  If Not VsOffen() : ProcedureReturn : EndIf
  FiWeg() : FiStart = "" : FiRueckfall = ""
  VsFlaecheWeg() : VsVoll = #False
  VsNr + 1 : VsWunsch = #False : VsZieh = #False : ClearList(VsVerlauf()) : VsSprung = "" : VsSprungY = -1
  VsInhaltWeg() : VsSchluessel = "" : VsPfad = "" : VsName = "" : VsFertig = #False : VsLeer = #False : VsSeit = 0 : VsFest = #False : VsDreh = 0 : HsRoh = #False : HsFrei = "" : DmPfad = ""
  If Not VsEigen : VsPlatz = -1 : Anordnen() : EndIf               ; die Dateifenster kommen zurück
  If Not DialogOffen : SetActiveWindow(#Fenster) : FokusListe() : EndIf
EndProcedure

Procedure VsRollen(dx.i, dy.i)
  Protected x = VsX, y = VsY
  VsX + dx : VsY + dy : VsGrenzen()
  If x <> VsX Or y <> VsY : VsZeichnen() : EndIf
EndProcedure

; Der Punkt (ax, ay) der Inhaltsfläche bleibt stehen (Pixel); ohne Angabe die Mitte
Procedure VsZoomen(neu.d, ax.i = -1, ay.i = -1)
  Protected alt.d = VsZoom, cx.d, cy.d
  If HsAktiv() : VsZoom = ClampD(neu, #Vs_ZoomMin, #Vs_ZoomMax) : HvZoom(VsZoom) : VsZeichnen() : ProcedureReturn : EndIf
  If DmAktiv() : DmZoomen(neu, ax, ay) : ProcedureReturn : EndIf
  If VsBild = 0 : ProcedureReturn : EndIf
  VsZoom = ClampD(neu, #Vs_ZoomMin, #Vs_ZoomMax)
  If VsZoom = alt : ProcedureReturn : EndIf
  If ax < 0 : ax = VsFlB / 2 : EndIf
  If ay < 0 : ay = VsFlH / 2 : EndIf
  cx = (VsX + ax - MaxI(0, (VsFlB - VsInhaltB) / 2)) * VsZoom / alt
  cy = (VsY + ay - MaxI(0, (VsFlH - VsInhaltH) / 2)) * VsZoom / alt
  VsInhaltB = Int(VsInhaltB * VsZoom / alt) : VsInhaltH = Int(VsInhaltH * VsZoom / alt)
  VsX = Int(cx) - ax + MaxI(0, (VsFlB - VsInhaltB) / 2) : VsY = Int(cy) - ay + MaxI(0, (VsFlH - VsInhaltH) / 2)
  VsZeichnen()
EndProcedure

; Vergrößern an der Maus (Cmd/Strg + Mausrad, zwei Finger spreizen)
Procedure VsZoomenMaus(faktor.d)
  VsZoomen(VsZoom * faktor, ClampI(Int((WindowMouseX(VsFenster()) - GadgetX(#G_VCanvas)) * VsS) - VsFlX, 0, VsFlB), ClampI(Int((WindowMouseY(VsFenster()) - GadgetY(#G_VCanvas)) * VsS) - VsFlY, 0, VsFlH))
EndProcedure

; Von macOS: zwei Finger auf dem Trackpad spreizen. #True = gehörte der Vorschau.
Procedure.i VsLupe(view.i, faktor.d)
  If Not VsOffen() : ProcedureReturn #False : EndIf
  If view <> GadgetID(#G_VCanvas) : ProcedureReturn #False : EndIf
  If Not DialogOffen And faktor > 0 : VsZoomenMaus(faktor) : EndIf
  ProcedureReturn #True
EndProcedure

Procedure VsBlaettern(schritt.i)
  Protected neu = ClampI(VsSeite + schritt, 1, MaxI(1, VsSeiten))
  If VsArt <> #Vor_Pdf Or neu = VsSeite : ProcedureReturn : EndIf
  VsSeite = neu : VsY = 0
  VsWuenschen()
EndProcedure

Procedure VsBildNachbar(schritt.i)                        ; ← → : voriges, nächstes Bild der Liste, anderes überspringen
  Protected *l.Liste = @Seite(Aktiv), i = *l\Cursor
  If VsFest : ProcedureReturn : EndIf
  Repeat
    i + schritt : If i < 0 Or i >= *l\Anzahl : ProcedureReturn : EndIf
  Until *l\Zeile(i)\Typ <> #Typ_Ordner And *l\Zeile(i)\Typ <> #Typ_Hoch And FindString(#Vor_EndBild$ + "svg|", "|" + LCase(GetExtensionPart(*l\Zeile(i)\Name)) + "|")
  *l\Cursor = i : ListeWahlMerken(*l) : ListeCursorZeigen(*l) : ListeZeichnen(*l) : VsFolgen()
EndProcedure

Declare VsDateiZeigen(pfad.s)
Procedure VsZurueck()                                     ; zur Datei, aus der ein Link hierher führte
  Protected p.s, y
  If LastElement(VsVerlauf()) = 0 : ProcedureReturn : EndIf
  p = VsVerlauf()\Pfad : y = VsVerlauf()\Y : DeleteElement(VsVerlauf())
  VsDateiZeigen(p) : VsSprungY = y
EndProcedure

Procedure VsZeichen(c.i)
  Select c
    Case '+', '=' : VsZoomen(VsZoom * 1.25)
    Case '-' : VsZoomen(VsZoom / 1.25)
    Case '0' : If DmAktiv() : DmEinpassen() : Else : VsX = 0 : VsY = 0 : VsZoomen(1.0) : EndIf
  EndSelect
EndProcedure

; Tasten, die Liste und Vorschaufenster gemeinsam verstehen. #True = verarbeitet.
Procedure.i VsTaste(taste.i)
  Select taste
    Case #PB_Shortcut_Space, #PB_Shortcut_F3, #PB_Shortcut_Escape
      If taste = #PB_Shortcut_Space And FiAktiv() And FpJetzt\Zustand <> #Fp_Fehler : FiUmschalten()
      ElseIf VsVoll : VsVollbild(#False) : Else : VsSchliessen() : EndIf
    Case #PB_Shortcut_F11 : VsVollbild(Bool(Not VsVoll))
    Case #PB_Shortcut_Left, #PB_Shortcut_Right
      If FiAktiv() : FiSprung(IIfI(Bool(taste = #PB_Shortcut_Left), -1, 1) * #Film_Sprung)
      ElseIf DmAktiv() : DmDrehen(IIfI(Bool(taste = #PB_Shortcut_Left), -15, 15), 0)
      ElseIf VsArt = #Vor_Bild And ListSize(VsVerlauf()) = 0 : VsBildNachbar(IIfI(Bool(taste = #PB_Shortcut_Left), -1, 1))
      ElseIf taste = #PB_Shortcut_Right : VsBlaettern(1)
      ElseIf ListSize(VsVerlauf()) And (VsArt <> #Vor_Pdf Or VsSeite = 1) : VsZurueck() : Else : VsBlaettern(-1) : EndIf
    Default : ProcedureReturn #False
  EndSelect
  ProcedureReturn #True
EndProcedure

Procedure.i VsKnopfBei()                            ; Knopf unter der Maus, -1 = keiner
  Protected i, x, y
  x = Int((WindowMouseX(VsFenster()) - GadgetX(#G_VCanvas)) * VsS) : y = Int((WindowMouseY(VsFenster()) - GadgetY(#G_VCanvas)) * VsS)
  For i = 0 To #VsK_Letzter
    If x >= VsKnopfX(i) And x < VsKnopfX(i) + VsKnopfB(i) And y >= VsKnopfY(i) And y < VsKnopfY(i) + VsKnopfH : ProcedureReturn i : EndIf
  Next
  ProcedureReturn -1
EndProcedure

Procedure.s VsLinkBei()                             ; Ziel des Links unter der Maus, "" = keiner
  Protected x, y, i
  If Not VsFormatiert() : ProcedureReturn "" : EndIf
  x = Int((WindowMouseX(VsFenster()) - GadgetX(#G_VCanvas)) * VsS) : y = Int((WindowMouseY(VsFenster()) - GadgetY(#G_VCanvas)) * VsS)
  If y < VsFlY - VsFlX Or y >= VsFlY + VsFlH + VsFlX : ProcedureReturn "" : EndIf      ; unter Kopf oder Fuß verdeckt (VsFlX = Rand)
  i = MzLinkBei(x, y)
  If i < 0 : ProcedureReturn "" : EndIf
  ProcedureReturn MzLinkZiel(i)
EndProcedure

Procedure VsMausGebunden()                          ; gebunden: beim Ziehen steht die Ereignisschleife
  Protected mx, my, i, z.s
  If Not VsZieh
    i = VsKnopfBei()
    z = VsLinkBei()
    If z <> VsLinkHover : SetGadgetAttribute(#G_VCanvas, #PB_Canvas_Cursor, IIfI(Bool(z <> ""), #PB_Cursor_Hand, #PB_Cursor_Default)) : EndIf
    If i <> VsKnopfHover Or z <> VsLinkHover : VsKnopfHover = i : VsLinkHover = z : VsZeichnen() : EndIf
    ProcedureReturn
  EndIf
  mx = WindowMouseX(VsFenster()) : my = WindowMouseY(VsFenster())
  If mx < 0 Or my < 0 : ProcedureReturn : EndIf
  If DmAktiv() : If mx <> VsZiehX Or my <> VsZiehY : DmZiehen(mx - VsZiehX, my - VsZiehY) : EndIf
  Else : VsRollen(Int((VsZiehX - mx) * VsS), Int((VsZiehY - my) * VsS)) : EndIf
  VsZiehX = mx : VsZiehY = my
  MacJetztAnzeigen(VsFenster())
EndProcedure

Procedure VsGroesse_Geaendert()
  If Not VsOffen() Or Not VsEigen : ProcedureReturn : EndIf
  ResizeGadget(#G_VCanvas, 0, 0, WindowWidth(#Fenster_Vorschau), WindowHeight(#Fenster_Vorschau))
  VsZeichnen()
  MacJetztAnzeigen(VsFenster())
EndProcedure

; --- Datei öffnen, Kopie speichern, drucken ---------------------------------------------------------------------------
; Zeigt eine beliebige Datei, bis der Cursor in der Liste weiterwandert.
Procedure VsDateiZeigen(pfad.s)
  VsFest = #True : VsFestListe = VsListenSchluessel()
  VsPfad = pfad : VsName = GetFilePart(pfad) : VsSchluessel = "" : VsTyp = #Typ_Datei
  VsGroesse = FileSize(pfad) : VsDatum = GetFileDate(pfad, #PB_Date_Modified)
  DmPfad = "" : VsSeite = 1 : VsZoom = 1.0 : VsX = 0 : VsY = 0 : VsDreh = 0 : If FiAktiv() : FpPause() : EndIf
  VsFertig = #False : VsLeer = #False : VsSeit = ElapsedMilliseconds()
  VsWuenschen()
EndProcedure

; Eine Datei, die man lesen kann: keine Geräte und Röhren, daran läse der Thread ohne Ende (/dev/zero)
Procedure.i VsLinkLesbar(pfad.s)
  Protected st.SysStat
  If Not SysInfo(pfad, @st) : ProcedureReturn #False : EndIf
  ProcedureReturn Bool(SysTyp(@st) = #SYS_S_IFREG Or (SysTyp(@st) = #SYS_S_IFLNK And FileSize(pfad) > 0))
EndProcedure

; Link im Markdown. Es gehen nur Netzadressen (Browser), Sprungmarken und Dateien; anderes (javascript:, file:, eigene Schemata) nie.
Procedure VsLinkFolgen(ziel.s)
  Protected p.s, y
  Select MdZielArt(ziel)
    Case #MdZ_Netz : If Not Selbsttest : MitStandardprogrammOeffnen(Trim(ziel)) : EndIf
    Case #MdZ_Marke
      y = MzMarkeY(ziel)
      If y < 0 : MeldungZeigen("Die Stelle „" + ziel + "“ gibt es hier nicht.") : AktionTitel() : Else : VsY = y : VsZeichnen() : EndIf
    Case #MdZ_Datei
      p = MdZielPfad(ziel, PfadEltern(VsPfad))
      If p = "" : ProcedureReturn : EndIf
      If Not ArcIst(VsPfad)
        If FileSize(p) = -1 : MeldungZeigen("„" + PfadAnzeige(p, GetHomeDirectory()) + "“ gibt es nicht.", 6000) : AktionTitel() : ProcedureReturn : EndIf
        If FileSize(p) = -2 : Gehe(Aktiv, p) : ProcedureReturn : EndIf
        If Not VsLinkLesbar(p) : MeldungZeigen("„" + PfadName(p) + "“ ist keine Datei zum Ansehen.", 6000) : AktionTitel() : ProcedureReturn : EndIf
      EndIf
      LastElement(VsVerlauf()) : AddElement(VsVerlauf()) : VsVerlauf()\Pfad = VsPfad : VsVerlauf()\Y = VsY
      VsDateiZeigen(p)
      If FindString(ziel, "#") : VsSprung = Mid(ziel, FindString(ziel, "#")) : EndIf
    Default : MeldungZeigen("Dieser Link wird nicht geöffnet: " + Left(ziel, 200), 6000) : AktionTitel()
  EndSelect
EndProcedure

Procedure VsProgramm()                                    ; Knopf „Öffnen“: im zugehörigen Programm
  If Selbsttest : ProcedureReturn : EndIf
  If ArcIst(PfadEltern(VsPfad)) : ArchivDateiOeffnen(VsPfad) : Else : MitStandardprogrammOeffnen(VsPfad) : EndIf
EndProcedure

Procedure VsRohWechseln()                                 ; Markdown: Quelltext ↔ formatiert, ungefähr an derselben Stelle
  Protected teil.d = VsY / MaxD(1, VsInhaltH)
  If *VsMd = 0 : HsRohWechseln() : ProcedureReturn : EndIf
  Einst\MarkdownRoh = Bool(Not Einst\MarkdownRoh) : VsLinkVergessen()
  VsZeichnen() : VsY = Int(teil * VsInhaltH) : VsZeichnen()
  Speichern()
EndProcedure

Procedure VsOeffnenDialog()
  Protected p.s
  DialogOffen = #True
  p = OpenFileRequester("Datei in der Vorschau öffnen", PfadVerbinden(Seite(Aktiv)\Pfad, ""), "Alle Dateien|*", 0)
  DialogOffen = #False
  If p = "" : ProcedureReturn : EndIf
  If Not VsOffen() : VsOeffnen(#False) : EndIf
  ClearList(VsVerlauf()) : FiStart = p : VsDateiZeigen(p)
EndProcedure

Structure VsKopie
  Quelle.s
  Ziel.s
  Ersetzen.i
  Schreibbar.i                ; Zwischenkopie aus einem Archiv: Die ist nur lesbar, die gespeicherte Datei soll es nicht sein
  Fehler.s
EndStructure

; Erst vollständig in eine Zwischendatei im Zielordner, dann umbenennen: Bricht etwas ab, bleibt das alte Ziel heil.
Procedure VsKopieThread(*k.VsKopie)
  Protected tmp.s = PfadVerbinden(PfadEltern(*k\Ziel), SysZwischenName()), ein = -1, aus = -1, *p, n, e, st.SysStat
  ein = SysOeffnenLesen(*k\Quelle)
  If ein < 0
    e = SysErrno()
  Else
    aus = SysAnlegenExklusiv(tmp)
    If aus < 0 : e = SysErrno() : EndIf
  EndIf
  If e = 0
    *p = AllocateMemory(1048576)
    Repeat
      n = SysRead(ein, *p, 1048576)
      If n < 0 : e = SysErrno() : Break : EndIf
      If n = 0 : Break : EndIf
      If LeserHalt : e = -1 : Break : EndIf
      If SysAllesSchreiben(aus, *p, n) = #False : e = SysErrno() : Break : EndIf
    ForEver
    FreeMemory(*p)
    If e = 0 And SysFsync(aus) <> 0 : e = SysErrno() : EndIf
  EndIf
  If ein >= 0 : SysClose(ein) : EndIf
  If aus >= 0
    If SysClose(aus) <> 0 And e = 0 : e = SysErrno() : EndIf
    If e = 0
      SysInfo(*k\Quelle, @st) : SysMetadatenVorab(*k\Quelle, tmp, @st)          ; Datum, Rechte, Attribute; nicht jedes Ziel kann das
      If *k\Schreibbar : SysRechteZeit(tmp, (st\Mode & $1FF) | $180, st\MSek) : EndIf
      If *k\Ersetzen : e = SysUmbenennenErsetzen(tmp, *k\Ziel) : Else : e = SysUmbenennenOhneUeberschreiben(tmp, *k\Ziel) : EndIf
      If e = 0 : SysSchutzNachziehen(*k\Quelle, *k\Ziel, @st) : EndIf
    EndIf
    If e : SysUnlink(tmp) : EndIf
  EndIf
  If e : *k\Fehler = SysFehlerText(e) : EndIf
  If LeserHalt : FreeStructure(*k) : Else : PostEvent(#Ereignis_VorschauKopie, LeserFenster, 0, 0, *k) : EndIf
  LeserZaehlen(-1)
EndProcedure

; ersetzen nur nach ausdrücklicher Zustimmung. Rückgabe: "" = läuft, sonst der Grund
Procedure.s VsKopieStarten(quelle.s, ziel.s, ersetzen.i, schreibbar.i = #False)
  Protected *k.VsKopie, echt.s = SysEchterPfad(quelle), a.SysStat, b.SysStat
  If echt = "" Or VorDateiTyp(echt) <> 2 : ProcedureReturn "Das ist keine normale, lokal vorhandene Datei." : EndIf
  If SysEchterPfad(ziel) <> "" And SysInfo(echt, @a) And SysInfo(SysEchterPfad(ziel), @b) And a\Dev = b\Dev And a\Ino = b\Ino
    ProcedureReturn "Quelle und Ziel sind dieselbe Datei."
  EndIf
  If FileSize(ziel) = -2 : ProcedureReturn "Das Ziel ist ein Ordner." : EndIf
  *k = AllocateStructure(VsKopie)
  *k\Quelle = echt : *k\Ziel = ziel : *k\Ersetzen = ersetzen : *k\Schreibbar = schreibbar
  LeserZaehlen(1) : VsKopien + 1
  If CreateThread(@VsKopieThread(), *k) = 0
    LeserZaehlen(-1) : VsKopien - 1 : FreeStructure(*k)
    ProcedureReturn "Interner Fehler: kein Thread"
  EndIf
  ProcedureReturn ""
EndProcedure

Procedure VsKopieFertig(*k.VsKopie)
  If *k = 0 : ProcedureReturn : EndIf
  VsKopien - 1
  If *k\Fehler = ""
    MeldungZeigen("Kopie gespeichert: " + *k\Ziel)
    AlleAktualisieren()
  Else
    MeldungZeigen("Speichern fehlgeschlagen: " + *k\Fehler, 8000) : ProtokollFehler("Kopie speichern", *k\Ziel + " – " + *k\Fehler)
  EndIf
  AktionTitel()
  FreeStructure(*k)
EndProcedure

Procedure VsSpeichernDialog()
  Protected ziel.s, f.s, da, st.SysStat
  If Not VsKnopfAn(#VsK_Speichern) : ProcedureReturn : EndIf
  DialogOffen = #True
  ziel = SaveFileRequester("Kopie speichern unter", PfadVerbinden(Seite(SeiteNaechste(Aktiv))\Pfad, VsName), "Alle Dateien|*", 0)
  If ziel <> ""
    da = SysInfo(ziel, @st)                          ; macOS hat das Ersetzen im Dialog schon bestätigen lassen
    CompilerIf #PB_Compiler_OS <> #PB_OS_MacOS
      If da And DialogWahl("Kopie speichern", "„" + GetFilePart(ziel) + "“ gibt es dort schon. Ersetzen?", "Abbrechen", "Ersetzen") <> 2 : ziel = "" : EndIf
    CompilerEndIf
  EndIf
  DialogOffen = #False
  If ziel = "" : ProcedureReturn : EndIf
  f = VsKopieStarten(VsEcht, ziel, da, Bool(VsEcht <> VsPfad))
  MeldungZeigen(IIfS(Bool(f = ""), "Speichere „" + GetFilePart(ziel) + "“ …", "Nicht gespeichert: " + f), 8000) : AktionTitel()
EndProcedure

Procedure VsDruckenDialog()
  Protected f.String, b, bb, hh
  If Not VsKnopfAn(#VsK_Drucken) : ProcedureReturn : EndIf
  If VsArt = #Vor_Bild
    b = VsBildLaden(VsEcht, #Vs_MaxPixel, #Vs_MaxPixel, RGB(255, 255, 255), RGB(255, 255, 255), VsDreh, @bb, @hh, @f)
    If b = 0 : MeldungZeigen("Drucken: " + f\s) : AktionTitel() : ProcedureReturn : EndIf
  EndIf
  DialogOffen = #True
  CompilerIf #PB_Compiler_OS <> #PB_OS_MacOS
    If DialogWahl("Drucken", "„" + VsName + "“ auf dem Standarddrucker drucken?", "Abbrechen", "Drucken") <> 2
      DialogOffen = #False
      If b : FreeImage(b) : EndIf
      ProcedureReturn
    EndIf
  CompilerEndIf
  DruckStarten(VsArt, VsEcht, b, VsText, VsName, @f)
  DialogOffen = #False
  If b : FreeImage(b) : EndIf
  If f\s <> "" : ProtokollFehler("Drucken", f\s) : MeldungZeigen("Drucken: " + f\s, 6000) : AktionTitel() : EndIf
EndProcedure

; Wechselt zwischen eigenem Fenster und Hauptfenster; dieselbe Einstellung wie im Dialog
Procedure VsVollbild(an.i)
  Static laeuft
  If laeuft Or Not VsOffen() Or Bool(an) = VsVoll : ProcedureReturn : EndIf
  If an And VsBild = 0 And Not FiMitBild() : ProcedureReturn : EndIf
  laeuft = #True
  If an : MacVollbildMerken(VsFenster()) : EndIf
  VsVoll = Bool(an) : VsVollLeiste = #True : VsVollUm = ElapsedMilliseconds() : VsVollMX = -99 : VsVollMY = -99
  VsAnpassen()
  laeuft = #False
EndProcedure

Procedure VsFensterWechseln()
  If VsEigen
    Einst\VorschauFenster = VsOrtVorher
  Else
    VsOrtVorher = Einst\VorschauFenster : Einst\VorschauFenster = 1
  EndIf
  VsAnpassen()
EndProcedure

Procedure VsKnopfDruecken(i.i)
  If i < 0 Or Not VsKnopfDa(i) Or Not VsKnopfAn(i) : ProcedureReturn : EndIf
  Select i
    Case #VsK_Zurueck : VsZurueck()
    Case #VsK_Roh : VsRohWechseln()
    Case #VsK_Netz : HsNetzWechseln()
    Case #VsK_Oeffnen : VsProgramm()
    Case #VsK_Andere : VsOeffnenDialog()
    Case #VsK_Speichern : VsSpeichernDialog()
    Case #VsK_Drucken : VsDruckenDialog()
    Case #VsK_Zu : VsSchliessen()
    Case #VsK_Fenster : VsFensterWechseln()
    Case #VsK_Kleiner : VsZeichen('-')
    Case #VsK_Groesser : VsZeichen('+')
    Case #VsK_Einpassen : VsZeichen('0')
    Case #VsK_Drehen : If DmAktiv() : DmDrehen(45, 0) : ProcedureReturn : EndIf : VsDreh = (VsDreh + 1) & 3 : VsX = 0 : VsY = 0 : VsWuenschen()
    Case #VsK_Voll : VsVollbild(Bool(Not VsVoll))
    Case #VsK_Breite : If VsInhaltB > 0 : VsX = 0 : VsZoomen(VsZoom * VsFlB / VsInhaltB, 0, 0) : EndIf      ; Seitenanfang bleibt oben
  EndSelect
EndProcedure

Procedure VsEreignis(typ.i)
  Protected taste, *l.Liste = @Seite(Aktiv), alt, ziel.s
  Select typ
    Case #PB_EventType_LeftButtonDown
      SetActiveGadget(#G_VCanvas)
      VsKnopfUnten = VsKnopfBei() : VsLinkUnten = "" : If VsKnopfUnten < 0 : VsLinkUnten = VsLinkBei() : EndIf
      VsZieh = Bool(VsBild <> 0 And VsKnopfUnten < 0) : VsZiehX = WindowMouseX(VsFenster()) : VsZiehY = WindowMouseY(VsFenster())
      DmSchieben = Bool(GetGadgetAttribute(#G_VCanvas, #PB_Canvas_Modifiers) & #PB_Canvas_Shift)
    Case #PB_EventType_RightButtonDown : If DmAktiv() And VsBild And VsKnopfBei() < 0 : VsZieh = #True : DmSchieben = #True : VsZiehX = WindowMouseX(VsFenster()) : VsZiehY = WindowMouseY(VsFenster()) : EndIf
    Case #PB_EventType_RightButtonUp : If DmAktiv() : VsZieh = #False : EndIf
    Case #PB_EventType_LeftButtonUp
      VsZieh = #False
      If VsKnopfUnten >= 0 And VsKnopfBei() = VsKnopfUnten : VsKnopfDruecken(VsKnopfUnten) : EndIf
      VsKnopfUnten = -1 : ziel = VsLinkUnten : VsLinkUnten = ""
      If ziel <> "" And VsLinkBei() = ziel : VsLinkFolgen(ziel) : EndIf
    Case #PB_EventType_LeftDoubleClick : If VsBild And VsKnopfBei() < 0 : VsZieh = #False : VsVollbild(Bool(Not VsVoll)) : EndIf
    Case #PB_EventType_LostFocus : VsZieh = #False
    Case #PB_EventType_MouseLeave
      If VsKnopfHover >= 0 Or VsLinkHover <> "" : VsKnopfHover = -1 : VsLinkVergessen() : VsZeichnen() : EndIf
    Case #PB_EventType_MouseWheel
      If GetGadgetAttribute(#G_VCanvas, #PB_Canvas_Modifiers) & #PB_Canvas_Control
        VsZoomenMaus(Pow(1.25, GetGadgetAttribute(#G_VCanvas, #PB_Canvas_WheelDelta)))
      ElseIf DmAktiv() : VsZoomenMaus(Pow(1.12, GetGadgetAttribute(#G_VCanvas, #PB_Canvas_WheelDelta)))      ; hier gibt es nichts zu rollen
      Else
        VsRollen(0, -GetGadgetAttribute(#G_VCanvas, #PB_Canvas_WheelDelta) * MaxI(20, VsZeileH) * 3)
      EndIf
    Case #PB_EventType_Input
      VsZeichen(GetGadgetAttribute(#G_VCanvas, #PB_Canvas_Input))
    Case #PB_EventType_KeyDown
      taste = GetGadgetAttribute(#G_VCanvas, #PB_Canvas_Key)
      If VsTaste(taste) : ProcedureReturn : EndIf
      If DmAktiv() And (taste = #PB_Shortcut_PageUp Or taste = #PB_Shortcut_PageDown) : DmDrehen(0, IIfI(Bool(taste = #PB_Shortcut_PageUp), 15, -15)) : ProcedureReturn : EndIf
      If HsAktiv()
        Select taste
          Case #PB_Shortcut_PageUp : HvRollen(#HvR_Hoch) : Case #PB_Shortcut_PageDown : HvRollen(#HvR_Runter)
          Case #PB_Shortcut_Home : HvRollen(#HvR_Anfang) : Case #PB_Shortcut_End : HvRollen(#HvR_Ende)
        EndSelect
      EndIf
      Select taste
        Case #PB_Shortcut_Up, #PB_Shortcut_Down
          alt = *l\Cursor
          *l\Cursor = ClampI(alt + IIfI(Bool(taste = #PB_Shortcut_Up), -1, 1), 0, MaxI(0, *l\Anzahl - 1)) : ListeWahlMerken(*l)
          If *l\Cursor <> alt : ListeCursorZeigen(*l) : ListeZeichnen(*l) : VsFolgen() : EndIf
        Case #PB_Shortcut_Back : VsZurueck()
        Case #PB_Shortcut_PageUp : VsRollen(0, -VsFlH * 9 / 10)
        Case #PB_Shortcut_PageDown : VsRollen(0, VsFlH * 9 / 10)
        Case #PB_Shortcut_Home : VsRollen(0, -VsInhaltH)
        Case #PB_Shortcut_End : VsRollen(0, VsInhaltH)
        Case #PB_Shortcut_Return : If VsFest : MitStandardprogrammOeffnen(VsPfad) : Else : Oeffnen(Aktiv) : EndIf
      EndSelect
  EndSelect
EndProcedure

; Von der Liste aus. #True = Taste gehörte der Vorschau.
Procedure.i VsListenTaste(gadget.i, typ.i)
  Protected taste
  If typ = #PB_EventType_Input And VsOffen()
    VsZeichen(GetGadgetAttribute(gadget, #PB_Canvas_Input))
  ElseIf typ = #PB_EventType_KeyDown
    taste = GetGadgetAttribute(gadget, #PB_Canvas_Key)
    If VsOffen() : ProcedureReturn VsTaste(taste) : EndIf
    ProcedureReturn Bool(taste = #PB_Shortcut_Space Or taste = #PB_Shortcut_F3) * 2       ; 2 = öffnen
  EndIf
  ProcedureReturn #False
EndProcedure

Procedure VsThema()
  Protected mono.s
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS : mono = "Menlo" : CompilerElse : mono = "Monospace" : CompilerEndIf
  If Not VsOffen() : ProcedureReturn : EndIf
  SchriftLaden(@VsMono, mono, MaxI(9, SchriftPunkte - 2))
  VsUmbruch = -1
  MzSchriftenWeg() : If *VsMd : MzSchriftenLaden() : EndIf          ; Schrift oder Größe können sich geändert haben
  If VsEigen : SetWindowColor(#Fenster_Vorschau, Farbe\Liste) : MacFensterFaerben(#Fenster_Vorschau, Farbe\Liste) : EndIf
  MacGadgetFaerben(#G_VCanvas, Farbe\Liste)
  VsZeichnen()
EndProcedure

Procedure.i VsFlaecheNeu()                                      ; Fenster oder Gadgets für VsModus; malt, was gerade im Speicher ist
  Protected x, y, b, h, alt
  VsEigen = Bool(VsModus = 1 Or VsModus = 3) : VsKnopfHover = -1 : VsKnopfUnten = -1 : VsZieh = #False
  If Not VsEigen
    alt = UseGadgetList(WindowID(#Fenster))
    CanvasGadget(#G_VCanvas, 0, 0, 10, 10, #PB_Canvas_Keyboard) : FiGadgetsNeu() : HsGadgetsNeu()
    If alt : UseGadgetList(alt) : EndIf
    BindGadgetEvent(#G_VCanvas, @VsMausGebunden(), #PB_EventType_MouseMove)
    AddWindowTimer(#Fenster, 10, 100)
    Anordnen()                                                      ; wählt VsPlatz und setzt die Größe
  Else
    alt = UseGadgetList(0)                                          ; ein Dialog, der gerade gebaut wird, behält seine Liste
    If VsModus = 3
      If Not MacVollbildAuf(#Fenster_Vorschau) : ProcedureReturn #False : EndIf
      b = WindowWidth(#Fenster_Vorschau) : h = WindowHeight(#Fenster_Vorschau)
    Else
      b = Einst\VorschauB : h = Einst\VorschauH : x = Einst\VorschauX : y = Einst\VorschauY
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        If b > 0 And Not MacPunktAufSchirm(x + b / 2, y + 12) : b = 0 : EndIf      ; Monitor ist weg
      CompilerEndIf
      If b < 320 Or h < 240
        b = 720 : h = ClampI(WindowHeight(#Fenster) - 80, 400, 860)
        y = MacFensterY(#Fenster) + 40                               ; neben der aktiven Liste statt darüber
        x = WindowX(#Fenster) + IIfI(Bool(Aktiv = 1 And Anordnung = #Anordnung_Neben), 20, MaxI(20, WindowWidth(#Fenster) - b - 20))
        Protected sicht.AnoRahmen, hoch
        If MacSchirm(#Fenster, @sicht, @hoch) <> ""
          h = MinI(h, sicht\H) : x = MaxI(sicht\X, MinI(x, sicht\X + sicht\B - b)) : y = MaxI(sicht\Y, MinI(y, sicht\Y + sicht\H - h))
        EndIf
      EndIf
      If OpenWindow(#Fenster_Vorschau, x, y, b, h, "Vorschau", #PB_Window_SystemMenu | #PB_Window_SizeGadget | #PB_Window_NoActivate, WindowID(#Fenster)) = 0 : ProcedureReturn #False : EndIf
      MacFensterSetzen(#Fenster_Vorschau, x, y) : FensterInsBild(#Fenster_Vorschau)
      WindowBounds(#Fenster_Vorschau, 320, 240, #PB_Ignore, #PB_Ignore)
    EndIf
    CanvasGadget(#G_VCanvas, 0, 0, b, h, #PB_Canvas_Keyboard) : FiGadgetsNeu() : HsGadgetsNeu()
    If alt : UseGadgetList(alt) : EndIf
    BindGadgetEvent(#G_VCanvas, @VsMausGebunden(), #PB_EventType_MouseMove)
    BindEvent(#PB_Event_SizeWindow, @VsGroesse_Geaendert(), #Fenster_Vorschau)
    AddWindowTimer(#Fenster_Vorschau, 10, 100)
  EndIf
  If FiAktiv() : FpUmhaengen(#G_VFilm) : EndIf
  If HsAktiv() : HvUmhaengen(#G_VHtml) : EndIf
  VsThema() : VsGifZeit()
  If Not DialogOffen : SetActiveWindow(IIfI(VsVoll, #Fenster_Vorschau, #Fenster)) : FokusListe() : EndIf      ; Tasten bleiben in der Liste
  ProcedureReturn #True
EndProcedure

Procedure VsOeffnen(folgen.i = #True)                          ; folgen = #False: gleich kommt VsDateiZeigen()
  If VsOffen() : ProcedureReturn : EndIf
  VsVoll = #False : VsModus = VsModusGewuenscht()
  VsSchluessel = "" : VsSeit = 0 : VsFertig = #False : VsLeer = #False : VsFest = #False : VsDreh = 0
  If Not VsFlaecheNeu() : ProcedureReturn : EndIf
  If folgen Or VsEigen : VsFolgen() : FiStart = VsPfad : EndIf     ; frisch geöffnet: Ein Film spielt sofort
EndProcedure

; Nach jedem Anordnen: passt die Art (eigenes Fenster / im Hauptfenster / Vollbild) noch? Nur die Fläche kommt neu.
Procedure VsAnpassen()
  Static laeuft
  Protected imHaupt
  If laeuft Or Not VsOffen() Or VsModus = VsModusGewuenscht() : ProcedureReturn : EndIf
  laeuft = #True : imHaupt = Bool(Not VsEigen)
  VsFlaecheWeg() : VsModus = VsModusGewuenscht()
  If imHaupt And (VsModus = 1 Or VsModus = 3) : VsPlatz = -1 : Anordnen() : EndIf      ; die Dateifenster kommen zurück
  If Not VsFlaecheNeu() : VsVoll = #False : VsInhaltWeg() : EndIf
  laeuft = #False
EndProcedure
