; vorschau.pbi – eigenes Vorschaufenster (Leertaste/F3): Bild, PDF, Text, Hex, Archiv, Ordner (Claude, 22.12.2026)
; Drei Arten (Einst\VorschauFenster): 0 über alle Dateifenster und Knopfleisten (Standard, hat dann selbst den Fokus),
; 1 eigenes Fenster, 2 an der Stelle eines Dateifensters (VsPlatz, im Hauptprogramm).
; Folgt dem Cursor der aktiven Liste, nimmt ihr bei 1 und 2 den Fokus nicht weg und zeichnet alles selbst (auch unter Linux).
; Laden im Thread (VsThread), Buchführung nur im Hauptthread: normal läuft ein Auftrag; hängt er über 3 s (NAS), darf ein
; weiterer starten, höchstens 3. Ergebnisse mit alter Nummer werden verworfen. Inhalte liefern kern/vorschau.pbi,
; plattform/bild.pbi und plattform/pdf.pbi.
EnableExplicit

#Fenster_Vorschau = 3
#G_VCanvas = 650
#Ereignis_Vorschau = #PB_Event_FirstCustomValue + 50
#Ereignis_VorschauKopie = #PB_Event_FirstCustomValue + 51
; Knöpfe: bis #VsK_Zu im Kopf (in dieser Reihenfolge), danach im Fuß (nur bei Bild und PDF)
Enumeration
  #VsK_Zurueck                       ; nach einem Link in eine andere Datei
  #VsK_Roh                           ; Markdown: Quelltext ↔ formatiert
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
EndEnumeration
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
  ; Ergebnis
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
Global Dim VsKnopfX.i(#VsK_Breite), Dim VsKnopfB.i(#VsK_Breite), Dim VsKnopfY.i(#VsK_Breite), VsKnopfH.i, VsKnopfHover.i = -1, VsKnopfUnten.i = -1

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
Declare.i OpSchliessen()
Declare InFokus()
Declare.i TeImHaupt()
Declare TeFokus()
Procedure FokusListe()
  If BrImHaupt() : BrFokus() : ElseIf InImHaupt() : InFokus() : ElseIf TeImHaupt() : TeFokus() : ElseIf OpOffen() : OpFokus() : ElseIf VsAlle() : SetActiveGadget(#G_VCanvas) : Else : SetActiveGadget(Seite(Aktiv)\Gadget) : EndIf
EndProcedure

; Bei nur einem Dateifenster gibt es kein anderes zu ersetzen → alles überdecken.
Procedure.i VsModusGewuenscht()
  If Einst\VorschauFenster = 1 : ProcedureReturn 1 : EndIf
  ProcedureReturn IIfI(Bool(Einst\VorschauFenster = 2 And FensterZahl() > 1), 2, 0)
EndProcedure

Procedure.s VsKnopfName(i.i)
  If i = #VsK_Fenster And VsEigen : ProcedureReturn "Einrasten" : EndIf
  If i = #VsK_Roh And Einst\MarkdownRoh : ProcedureReturn "Formatiert" : EndIf
  ProcedureReturn StringField("Zurück|Quelltext|Eigenes Fenster|Öffnen|Andere Datei …|Speichern …|Drucken …|✕|−|+|Einpassen|Breite", i + 1, "|")
EndProcedure

Procedure.i VsKnopfDa(i.i)
  Select i
    Case #VsK_Zurueck : ProcedureReturn Bool(ListSize(VsVerlauf()) > 0)
    Case #VsK_Roh : ProcedureReturn Bool(*VsMd <> 0)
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
    Case #VsK_Drucken : ProcedureReturn Bool(VsPfad <> "" And VsFertig And (VsBild <> 0 Or VsText <> ""))
    Case #VsK_Kleiner : ProcedureReturn Bool(VsBild <> 0 And VsZoom > #Vs_ZoomMin)
    Case #VsK_Groesser : ProcedureReturn Bool(VsBild <> 0 And VsZoom < #Vs_ZoomMax)
    Case #VsK_Einpassen : ProcedureReturn Bool(VsBild <> 0 And VsZoom <> 1.0)
    Case #VsK_Breite : ProcedureReturn Bool(VsBild <> 0 And Abs(VsInhaltB - VsFlB) > 2)
  EndSelect
  ProcedureReturn #True
EndProcedure

Declare VsZeichnen()
Declare VsStarten()
Declare VsOeffnen(folgen.i = #True)
Declare VsSchliessen()
Declare VsAnpassen()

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
        *a\Bild = BildLaden(*a\Pfad, *a\MaxB, *a\MaxH, *a\Hell, *a\Dunkel, @*a\OrigB, @*a\OrigH, @f)
      Case #Vor_Pdf
        *a\Bild = PdfSeite(*a\Pfad, *a\Seite, *a\MaxB, *a\MaxH, @*a\Seiten, @f)
      Case #Vor_Text
        *a\Text = ReplaceString(VorTextLaden(*a\Pfad, #Vs_MaxText, @*a\Gekuerzt, @kod), Chr(9), "    ")
        *a\Kodierung = kod\s
        If kod\s = "" : f\s = "Die Datei lässt sich nicht lesen." : ElseIf *a\Text = "" : f\s = "Die Datei ist leer." : EndIf
        If FindString("|md|markdown|mdown|mkd|", "|" + LCase(GetExtensionPart(*a\Pfad)) + "|") And *a\Text <> ""
          *a\Md = AllocateStructure(MdDokument)
          If *a\Md : MdLesen(*a\Text, *a\Md) : If ListSize(*a\Md\Bloecke()) = 0 : FreeStructure(*a\Md) : *a\Md = 0 : EndIf : EndIf
        EndIf
      Case #Vor_Hex
        *a\Text = VorHexLaden(*a\Pfad, 65536)
        If *a\Text = "" : f\s = "Die Datei lässt sich nicht lesen." : EndIf
      Case #Vor_Archiv
        *a\Text = VorArchivListe(*a\Pfad, 5000, @f)
      Case #Vor_Ordner
        *a\Text = VsOrdnerListe(*a\Pfad, @f)
      Case #Vor_Medien
        f\s = "Ton und Video werden hier nicht abgespielt." + #LF$ + "„Öffnen“ oben startet das Programm dafür."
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
    If *a\Md : FreeStructure(*a\Md) : EndIf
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

Procedure VsInhaltWeg()
  If VsBild : FreeImage(VsBild) : VsBild = 0 : EndIf
  If *VsMd : MzVergessen() : FreeStructure(*VsMd) : *VsMd = 0 : EndIf
  VsLinkVergessen()
  VsText = "" : VsFehler = "" : VsKodierung = "" : VsGekuerzt = #False : VsArt = #Vor_Nichts
  VsOrigB = 0 : VsOrigH = 0 : VsZeilenZahl = 0 : VsUmbruch = -1 : VsRohZeilen = 0 : VsInhaltB = 0 : VsInhaltH = 0
EndProcedure

; Hauptthread, nach #Ereignis_Vorschau
Procedure VsErgebnis(*a.VsAuftrag)
  If *a = 0 : ProcedureReturn : EndIf
  VsLaufend - 1
  If *a\Nr <> VsNr Or Not VsOffen()
    If *a\Bild : FreeImage(*a\Bild) : EndIf
    If *a\Md : FreeStructure(*a\Md) : EndIf
  Else
    VsInhaltWeg()
    VsArt = *a\Art : VsBild = *a\Bild : VsText = *a\Text : VsFehler = *a\Fehler : VsKodierung = *a\Kodierung
    VsGekuerzt = *a\Gekuerzt : VsSeiten = *a\Seiten : VsOrigB = *a\OrigB : VsOrigH = *a\OrigH
    If VsBild And (VsArt = #Vor_Pdf Or VsOrigB <= 0 Or VsOrigH <= 0) : VsOrigB = ImageWidth(VsBild) : VsOrigH = ImageHeight(VsBild) : EndIf
    VsEcht = *a\Pfad
    *VsMd = *a\Md : If *VsMd : MzSchriftenLaden() : EndIf
    VsFertig = #True : VsLeer = #False
    VsZeichnen()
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
Procedure.s VsKurz(t.s, maxB.i)                     ; in der Mitte kürzen, die Endung bleibt lesbar
  Protected n = Len(t)
  If TextWidth(t) <= maxB : ProcedureReturn t : EndIf
  While n > 4 And TextWidth(Left(t, n / 2) + "…" + Right(t, n - n / 2)) > maxB : n - 1 : Wend
  ProcedureReturn Left(t, n / 2) + "…" + Right(t, n - n / 2)
EndProcedure

Procedure.s VsArtName()
  Select VsArt
    Case #Vor_Bild : ProcedureReturn "Bild"
    Case #Vor_Pdf : ProcedureReturn "PDF"
    Case #Vor_Text : ProcedureReturn IIfS(Bool(*VsMd <> 0), "Markdown", "Text")
    Case #Vor_Hex : ProcedureReturn "Binärdatei"
    Case #Vor_Archiv : ProcedureReturn "Archiv"
    Case #Vor_Ordner : ProcedureReturn "Ordner"
    Case #Vor_Medien : ProcedureReturn "Ton/Video"
    Case #Vor_Cloud : ProcedureReturn "nur in der Cloud"
  EndSelect
  ProcedureReturn ""
EndProcedure

Procedure.s VsInfo()
  Protected t.s = VsArtName()
  If VsPfad = "" : ProcedureReturn "" : EndIf
  If VsArt = #Vor_Bild And VsOrigB : t + " · " + Str(VsOrigB) + " × " + Str(VsOrigH) : EndIf
  If VsArt = #Vor_Pdf And VsSeiten : t + " · Seite " + Str(VsSeite) + " von " + Str(VsSeiten) : EndIf
  If VsArt = #Vor_Text And VsKodierung <> "" : t + " · " + VsKodierung : EndIf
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
  Protected luecke, rest, prozentB, knY, knB, reihe, w, h, kopf, fuss, rand, zb, i, y, x, nrB, spalten, f.d, t.s, n, m, bh, rb
  If Not VsOffen() : ProcedureReturn : EndIf
  If Not StartDrawing(CanvasOutput(#G_VCanvas)) : ProcedureReturn : EndIf
  w = OutputWidth() : h = OutputHeight()
  VsS = MaxD(1, w / MaxD(1, GadgetWidth(#G_VCanvas)))
  rand = Int(12 * VsS)
  DrawingFont(SchriftKlein\Id) : n = TextHeight("Äg") : fuss = n + Int(14 * VsS)
  luecke = Int(5 * VsS) : VsKnopfH = n + Int(6 * VsS)
  For i = 0 To #VsK_Breite
    VsKnopfB(i) = 0 : If Not VsKnopfDa(i) : Continue : EndIf
    VsKnopfB(i) = TextWidth(VsKnopfName(i)) + Int(14 * VsS)
    If i <= #VsK_Zu : knB + VsKnopfB(i) + luecke : EndIf
  Next
  prozentB = TextWidth("0000 %")
  If w - knB - 2 * rand < 290 * VsS                                 ; schmal: Knöpfe unter dem Namen, bei Bedarf in mehreren Reihen
    reihe = 1 : x = rand
    For i = 0 To #VsK_Zu
      If VsKnopfB(i) = 0 : Continue : EndIf
      If x > rand And x + VsKnopfB(i) > w - rand : reihe + 1 : x = rand : EndIf
      x + VsKnopfB(i) + luecke
    Next
  EndIf
  DrawingFont(SchriftFett\Id) : m = TextHeight("Äg") : kopf = m + n + Int(14 * VsS)
  If reihe : knY = kopf - Int(2 * VsS) : kopf + reihe * (VsKnopfH + luecke) : Else : knY = (kopf - VsKnopfH) / 2 : EndIf
  VsFlB = MaxI(16, w - 2 * rand) : VsFlH = MaxI(16, h - kopf - fuss - 2 * rand)
  VsFlX = rand : VsFlY = kopf + rand
  Box(0, 0, w, h, Farbe\Liste)
  DrawingMode(#PB_2DDrawing_Transparent)

  If VsFertig And VsBild
    ; eingepasst; kleine Bilder höchstens in Originalgröße (ein Bildpunkt = ein Punkt), dann mal Zoom
    f = MinD(VsFlB / VsOrigB, VsFlH / VsOrigH)
    If VsArt = #Vor_Bild And f > VsS : f = VsS : EndIf
    VsInhaltB = MaxI(1, Int(VsOrigB * f * VsZoom)) : VsInhaltH = MaxI(1, Int(VsOrigH * f * VsZoom))
    VsGrenzen()
    x = rand + MaxI(0, (VsFlB - VsInhaltB) / 2) - VsX : y = kopf + rand + MaxI(0, (VsFlH - VsInhaltH) / 2) - VsY
    DrawImage(ImageID(VsBild), x, y, VsInhaltB, VsInhaltH)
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
    If VsPfad = "" : t = "Kein Eintrag ausgewählt." : ElseIf Not VsFertig : t = "lädt …" : EndIf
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
  Box(0, 0, w, kopf, Farbe\PfadAktiv) : Box(0, kopf - MaxI(1, Int(VsS)), w, MaxI(1, Int(VsS)), Farbe\Linie)
  DrawingFont(SchriftFett\Id) : m = TextHeight("Äg")
  DrawText(rand, Int(5 * VsS), VsKurz(IIfS(Bool(VsName <> ""), VsName, "Vorschau"), w - 2 * rand - IIfI(reihe, 0, knB)), Farbe\Text)
  DrawingFont(SchriftKlein\Id)
  DrawText(rand, Int(7 * VsS) + m, VsKurz(VsInfo(), w - 2 * rand - IIfI(reihe, 0, knB)), Farbe\TextGedimmt)
  x = IIfI(reihe, rand, w - rand - knB + luecke)
  For i = 0 To #VsK_Zu                                              ; ✕ ganz rechts
    If VsKnopfB(i) = 0 : VsKnopfX(i) = -1 : Continue : EndIf
    If reihe And x > rand And x + VsKnopfB(i) > w - rand : x = rand : knY + VsKnopfH + luecke : EndIf
    VsKnopfMalen(i, x, knY, Farbe\PfadAktiv)
    x + VsKnopfB(i) + luecke
  Next
  Box(0, h - fuss, w, fuss, Farbe\Kopf) : Box(0, h - fuss, w, MaxI(1, Int(VsS)), Farbe\Linie)
  rest = w - 2 * rand
  If VsBild
    y = h - fuss + (fuss - VsKnopfH) / 2
    For i = #VsK_Kleiner To #VsK_Breite : rest - VsKnopfB(i) - luecke : Next
    rest - prozentB - luecke
    x = rand + MaxI(0, rest) + luecke
    VsKnopfMalen(#VsK_Kleiner, x, y, Farbe\Kopf) : x + VsKnopfB(#VsK_Kleiner) + luecke
    t = Str(Int(Round(VsZoom * 100, #PB_Round_Nearest))) + " %"
    DrawText(x + (prozentB - TextWidth(t)) / 2, y + Int(3 * VsS), t, Farbe\Text) : x + prozentB + luecke
    For i = #VsK_Groesser To #VsK_Breite : VsKnopfMalen(i, x, y, Farbe\Kopf) : x + VsKnopfB(i) + luecke : Next
  Else
    For i = #VsK_Kleiner To #VsK_Breite : VsKnopfX(i) = -1 : VsKnopfB(i) = 0 : Next
  EndIf
  t = "↑ ↓ Datei"
  If VsText <> "" And VsInhaltH > VsFlH : t + "   ·   Bild ↑ ↓ rollen" : EndIf
  If VsArt = #Vor_Pdf And VsSeiten > 1 : t + "   ·   ← → Seite" : EndIf
  If ListSize(VsVerlauf()) : t + "   ·   ← zurück" : EndIf
  t + "   ·   Leertaste schließt"
  If VsLinkHover <> "" : t = VsLinkText(VsLinkHover) : EndIf
  If rest > 90 * VsS : DrawText(rand, h - fuss + Int(7 * VsS), VsKurz(t, rest), Farbe\TextGedimmt) : EndIf
  If Not VsEigen                                                    ; Rahmen wie bei den Dateifenstern
    DrawingMode(#PB_2DDrawing_Outlined)
    For i = 0 To MaxI(1, Int(VsS)) - 1 : Box(i, i, w - 2 * i, h - 2 * i, ThemaMischen(Farbe\Linie, Farbe\TextGedimmt, 0.25)) : Next
  EndIf
  StopDrawing()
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
  If pfad <> VsPfad : VsSeite = 1 : VsZoom = 1.0 : VsX = 0 : VsY = 0 : EndIf      ; nur neu gespeichert: Stelle behalten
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

; alle 100 ms
Procedure VsTakt()
  Protected b, h
  If Not VsOffen() : ProcedureReturn : EndIf
  If Not DialogOffen : VsFolgen() : EndIf
  VsStarten()
  If Not VsFertig And VsPfad <> ""
    If Not VsLeer And ElapsedMilliseconds() - VsSeit > 200          ; alter Inhalt bleibt kurz stehen, sonst flackert es
      VsInhaltWeg() : VsLeer = #True : VsZeichnen()
    ElseIf VsWunsch And VsLaufend >= #Vs_MaxHaenger And ElapsedMilliseconds() - VsStartMs > 3000
      VsFehler = "Die Vorschau hängt an einem Laufwerk, das nicht antwortet." : VsFertig = #True : VsZeichnen()
    ElseIf Not VsWunsch And VsLaufend > 0 And ElapsedMilliseconds() - VsStartMs > 15000        ; kommt das Ergebnis doch noch, wird es gezeigt
      VsFehler = "Das Laufwerk antwortet nicht." + #LF$ + "Die Vorschau erscheint, sobald die Datei gelesen ist." : VsFertig = #True : VsZeichnen()
    EndIf
  ElseIf VsBild And Not VsWunsch And VsLaufend = 0
    ; Fenster größer oder hineingezoomt: schärfer nachladen, bis dahin steht das alte Bild vergrößert da.
    ; PDF-Seiten auch beim Verkleinern: frisch gemalt sind sie sauberer als verkleinert.
    VsSollMass(@b, @h)
    If VsInhaltB > ImageWidth(VsBild) * 1.02 And VsGefragt <> Str(b) + "x" + Str(h) And (VsArt = #Vor_Pdf Or ImageWidth(VsBild) < VsOrigB)
      VsWuenschen()
    ElseIf VsArt = #Vor_Pdf And ImageWidth(VsBild) > VsInhaltB * 1.3 And VsGefragt <> Str(b) + "x" + Str(h)
      VsWuenschen()
    EndIf
  EndIf
EndProcedure

; --- Bedienung -------------------------------------------------------------------------------------------------------
Declare VsMausGebunden()
Procedure VsMerken()
  If VsOffen() And VsEigen
    Einst\VorschauX = WindowX(#Fenster_Vorschau) : Einst\VorschauY = MacFensterY(#Fenster_Vorschau)
    Einst\VorschauB = WindowWidth(#Fenster_Vorschau) : Einst\VorschauH = WindowHeight(#Fenster_Vorschau)
  EndIf
EndProcedure

Procedure VsSchliessen()
  If Not VsOffen() : ProcedureReturn : EndIf
  VsMerken()
  If VsEigen
    CloseWindow(#Fenster_Vorschau)
  Else
    RemoveWindowTimer(#Fenster, 10)
    UnbindGadgetEvent(#G_VCanvas, @VsMausGebunden(), #PB_EventType_MouseMove)
    FreeGadget(#G_VCanvas)
  EndIf
  VsNr + 1 : VsWunsch = #False : VsZieh = #False : ClearList(VsVerlauf()) : VsSprung = "" : VsSprungY = -1
  VsInhaltWeg() : VsSchluessel = "" : VsPfad = "" : VsName = "" : VsFertig = #False : VsLeer = #False : VsSeit = 0 : VsFest = #False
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
    Case '0' : VsX = 0 : VsY = 0 : VsZoomen(1.0)
  EndSelect
EndProcedure

; Tasten, die Liste und Vorschaufenster gemeinsam verstehen. #True = verarbeitet.
Procedure.i VsTaste(taste.i)
  Select taste
    Case #PB_Shortcut_Space, #PB_Shortcut_F3, #PB_Shortcut_Escape : VsSchliessen()
    Case #PB_Shortcut_Left : If ListSize(VsVerlauf()) And (VsArt <> #Vor_Pdf Or VsSeite = 1) : VsZurueck() : Else : VsBlaettern(-1) : EndIf
    Case #PB_Shortcut_Right : VsBlaettern(1)
    Default : ProcedureReturn #False
  EndSelect
  ProcedureReturn #True
EndProcedure

Procedure.i VsKnopfBei()                            ; Knopf unter der Maus, -1 = keiner
  Protected i, x, y
  x = Int((WindowMouseX(VsFenster()) - GadgetX(#G_VCanvas)) * VsS) : y = Int((WindowMouseY(VsFenster()) - GadgetY(#G_VCanvas)) * VsS)
  For i = 0 To #VsK_Breite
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
  VsRollen(Int((VsZiehX - mx) * VsS), Int((VsZiehY - my) * VsS))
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
  VsSeite = 1 : VsZoom = 1.0 : VsX = 0 : VsY = 0
  VsFertig = #False : VsLeer = #False : VsSeit = ElapsedMilliseconds()
  VsWuenschen()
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
  ClearList(VsVerlauf()) : VsDateiZeigen(p)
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
    b = BildLaden(VsEcht, #Vs_MaxPixel, #Vs_MaxPixel, RGB(255, 255, 255), RGB(255, 255, 255), @bb, @hh, @f)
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
    Case #VsK_Oeffnen : VsProgramm()
    Case #VsK_Andere : VsOeffnenDialog()
    Case #VsK_Speichern : VsSpeichernDialog()
    Case #VsK_Drucken : VsDruckenDialog()
    Case #VsK_Zu : VsSchliessen()
    Case #VsK_Fenster : VsFensterWechseln()
    Case #VsK_Kleiner : VsZeichen('-')
    Case #VsK_Groesser : VsZeichen('+')
    Case #VsK_Einpassen : VsZeichen('0')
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
    Case #PB_EventType_LeftButtonUp
      VsZieh = #False
      If VsKnopfUnten >= 0 And VsKnopfBei() = VsKnopfUnten : VsKnopfDruecken(VsKnopfUnten) : EndIf
      VsKnopfUnten = -1 : ziel = VsLinkUnten : VsLinkUnten = ""
      If ziel <> "" And VsLinkBei() = ziel : VsLinkFolgen(ziel) : EndIf
    Case #PB_EventType_LostFocus : VsZieh = #False
    Case #PB_EventType_MouseLeave
      If VsKnopfHover >= 0 Or VsLinkHover <> "" : VsKnopfHover = -1 : VsLinkVergessen() : VsZeichnen() : EndIf
    Case #PB_EventType_MouseWheel
      If GetGadgetAttribute(#G_VCanvas, #PB_Canvas_Modifiers) & #PB_Canvas_Control
        VsZoomenMaus(Pow(1.25, GetGadgetAttribute(#G_VCanvas, #PB_Canvas_WheelDelta)))
      Else
        VsRollen(0, -GetGadgetAttribute(#G_VCanvas, #PB_Canvas_WheelDelta) * MaxI(20, VsZeileH) * 3)
      EndIf
    Case #PB_EventType_Input
      VsZeichen(GetGadgetAttribute(#G_VCanvas, #PB_Canvas_Input))
    Case #PB_EventType_KeyDown
      taste = GetGadgetAttribute(#G_VCanvas, #PB_Canvas_Key)
      If VsTaste(taste) : ProcedureReturn : EndIf
      Select taste
        Case #PB_Shortcut_Up, #PB_Shortcut_Down
          alt = *l\Cursor
          *l\Cursor = ClampI(alt + IIfI(Bool(taste = #PB_Shortcut_Up), -1, 1), 0, MaxI(0, *l\Anzahl - 1))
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

Procedure VsOeffnen(folgen.i = #True)                          ; folgen = #False: gleich kommt VsDateiZeigen()
  Protected x, y, b, h, alt
  If VsOffen() : ProcedureReturn : EndIf
  VsModus = VsModusGewuenscht() : VsEigen = Bool(VsModus = 1) : VsKnopfHover = -1 : VsKnopfUnten = -1
  VsSchluessel = "" : VsSeit = 0 : VsFertig = #False : VsLeer = #False : VsFest = #False
  If Not VsEigen
    alt = UseGadgetList(WindowID(#Fenster))
    CanvasGadget(#G_VCanvas, 0, 0, 10, 10, #PB_Canvas_Keyboard)
    If alt : UseGadgetList(alt) : EndIf
    BindGadgetEvent(#G_VCanvas, @VsMausGebunden(), #PB_EventType_MouseMove)
    AddWindowTimer(#Fenster, 10, 100)
    Anordnen()                                                      ; wählt VsPlatz und setzt die Größe
    VsThema()
    If Not DialogOffen : FokusListe() : EndIf
    If folgen : VsFolgen() : EndIf
    ProcedureReturn
  EndIf
  b = Einst\VorschauB : h = Einst\VorschauH : x = Einst\VorschauX : y = Einst\VorschauY
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If b > 0 And Not MacPunktAufSchirm(x + b / 2, y + 12) : b = 0 : EndIf          ; Monitor ist weg
  CompilerEndIf
  If b < 320 Or h < 240
    b = 720 : h = ClampI(WindowHeight(#Fenster) - 80, 400, 860)
    y = MacFensterY(#Fenster) + 40                                   ; neben der aktiven Liste statt darüber
    x = WindowX(#Fenster) + IIfI(Bool(Aktiv = 1 And Anordnung = #Anordnung_Neben), 20, MaxI(20, WindowWidth(#Fenster) - b - 20))
    Protected sicht.AnoRahmen, hoch
    If MacSchirm(#Fenster, @sicht, @hoch) <> ""
      h = MinI(h, sicht\H) : x = MaxI(sicht\X, MinI(x, sicht\X + sicht\B - b)) : y = MaxI(sicht\Y, MinI(y, sicht\Y + sicht\H - h))
    EndIf
  EndIf
  If OpenWindow(#Fenster_Vorschau, x, y, b, h, "Vorschau", #PB_Window_SystemMenu | #PB_Window_SizeGadget | #PB_Window_NoActivate, WindowID(#Fenster)) = 0
    ProcedureReturn
  EndIf
  MacFensterSetzen(#Fenster_Vorschau, x, y) : FensterInsBild(#Fenster_Vorschau)
  WindowBounds(#Fenster_Vorschau, 320, 240, #PB_Ignore, #PB_Ignore)
  CanvasGadget(#G_VCanvas, 0, 0, b, h, #PB_Canvas_Keyboard)
  BindGadgetEvent(#G_VCanvas, @VsMausGebunden(), #PB_EventType_MouseMove)
  BindEvent(#PB_Event_SizeWindow, @VsGroesse_Geaendert(), #Fenster_Vorschau)
  AddWindowTimer(#Fenster_Vorschau, 10, 100)
  VsThema()
  If Not DialogOffen : SetActiveWindow(#Fenster) : FokusListe() : EndIf     ; Tasten bleiben in der Liste
  VsFolgen()
EndProcedure

; Nach jedem Anordnen: passt die Art (eigenes Fenster / im Hauptfenster) noch zur Einstellung?
Procedure VsAnpassen()
  Static laeuft
  Protected fest.s, pfad.s, seite
  If laeuft Or Not VsOffen() Or VsModus = VsModusGewuenscht() : ProcedureReturn : EndIf
  laeuft = #True
  If VsFest : fest = VsPfad : EndIf
  pfad = VsPfad : seite = VsSeite
  VsSchliessen() : VsOeffnen()
  If fest <> "" : VsDateiZeigen(fest) : EndIf
  If seite > 1 And VsPfad = pfad : VsSeite = seite : VsWuenschen() : EndIf          ; PDF: auf derselben Seite bleiben
  laeuft = #False
EndProcedure
