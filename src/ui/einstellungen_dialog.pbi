; einstellungen_dialog.pbi – Einstellungsdialog wie SimpliNC (ui/dialogs.py, SettingsDialog), FUNKTIONSLISTE E-01…E-30
; Claude, 20.12.2026. Modal über DialogOeffnen/DialogWarten (dialoge.pbi, Fenster #D_Fenster); Gadget-Nummern ab 700.
; Der Dialog arbeitet auf einer Kopie und übernimmt erst bei „Speichern“ die Felder aus E-30 nach *e.
; Texte und Hinweise sind wörtlich aus dem Original. Voraussetzung: werkzeugkasten, einstellungen, thema, dialoge.
EnableExplicit

Enumeration EinstDialogGadgets 700
  #EI_Reiter                 ; die Seiten (ohne eigene Leiste)
  #EI_Kopf                   ; die Reiterleiste darüber (reiter.pbi)
  ; Darstellung
  #EI_Thema
  #EI_Vorschau
  #EI_SystemSchrift
  #EI_SchriftName
  #EI_SchriftGroesse
  #EI_OrdnerFett
  #EI_DateienFett
  #EI_SchriftReset
  #EI_Hervorheben
  #EI_Abstand
  ; Fenster
  #EI_Anzahl
  #EI_Untereinander
  #EI_Mittelsteg
  #EI_Knoepfe
  #EI_Pfadzeilen
  #EI_PfadTitel
  #EI_Spaltenkoepfe
  #EI_Art
  #EI_Groesse
  #EI_Datum
  #EI_Fusszeilen
  #EI_Frei
  ; Seitenleiste
  #EI_Leiste
  #EI_LeisteSchrift
  #EI_Filter
  ; Programme
  #EI_Schonend
  #EI_Ablegen
  #EI_Protokoll
  #EI_ProtokollOrdner
  #EI_Editor
  #EI_EditorWahl
  #EI_EditorAuto
  #EI_TermInnen
  #EI_TermTerminal
  #EI_TermITerm
  #EI_TeShell
  #EI_TeCodex
  #EI_TeClaude
  #EI_TeHinweis
  #EI_ArgsCodex
  #EI_ArgsClaude
  #EI_ArgsAgy
  #EI_ArgsOpencode
  #EI_ArgsPi
  #EI_KiDateien
  #EI_HoehenAnpassen
  #EI_HoehenHand
  #EI_VorschauOrt
  #EI_Deutlich
  #EI_EchteSymbole
  #EI_Git
  #EI_OrdnerGroessen
  #EI_ArchivOrdner
  #EI_Doppelklick
  #EI_Film
  #EI_Html
  #EI_Modell
  #EI_LeisteAuto
  #EI_FilterFeld
  #EI_Suche
  #EI_Werkzeuge
  #EI_LastAnzeige
  #EI_Absender
  #EI_BriefOrdner
  #EI_BriefWahl
  #EI_BriefStandard
  #EI_UwKnopf
  #EI_SicherGrenze
  #EI_ZugriffZeigen
  #EI_ZugriffWeg
  #EI_Web1Name               ; Name und Adresse im Wechsel
  #EI_Web1Adresse
  #EI_Web2Name
  #EI_Web2Adresse
  #EI_Web3Name
  #EI_Web3Adresse
  #EI_WebFenster
  #EI_WebCookies
  #EI_WebLoeschen
  #EI_KoListe                ; Rechtsklick-Menü
  #EI_KoHoch
  #EI_KoRunter
  #EI_KoStrich
  #EI_KoWerk
  ; Knöpfe
  #EI_Abbrechen
  #EI_Speichern
  ; Rückfrage bei ungespeicherten Änderungen
  #EI_FrageText
  #EI_FrageWeiter
  #EI_FrageVerwerfen
  #EI_FrageSpeichern
EndEnumeration

#EI_FrageFenster = 51

Prototype EinstVorschauProto(*e.Einstellungen)
Global EinstLiveHandler.EinstVorschauProto
Global EinstWebGeloescht.i                                    ; „Cookies löschen“ gedrückt, das Hauptprogramm räumt danach auf (InNachDialog)
Global EinstStartReiter.i                                     ; mit welchem Reiter der Dialog aufgeht, gilt einmal
#EinstReiterInternet = 5
#EinstReiterKontext = 8
#EinstReiter$ = "Aussehen|Fenster|Dateiliste|Seitenleiste|Werkzeuge|Internet|Leistung|Programme|Rechtsklick"
Global EinstKoVon.i = -1                                      ; gezogene Zeile
Global NewList EinstKo.MoZeile()                              ; Zeilen der Seite „Rechtsklick“

; Layout des Reiters, der gerade gebaut wird (x/Breite der Gruppenrahmen, aktuelle Zeile, laufende Gruppe)
Global ED_x.i, ED_b.i, ED_Y.i, ED_Top.i, ED_Rahmen.i, ED_Mess.i, ED_SchriftenGeladen.i
#ED_LabelB = 128
#EinstReiterJeReihe = 5
CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  #ED_FensterB = 640
CompilerElse
  #ED_FensterB = 890
CompilerEndIf

; --- kleine Helfer -----------------------------------------------------------------------------------------------------

; Bricht Text für Tooltips an Wortgrenzen um (harte Zeilenumbrüche bleiben).
Procedure.s EinstUmbruch(text.s, spalten.i = 70)
  Protected ergebnis.s, absatz.s, zeile.s, wort.s, a, w, nA, nW
  nA = CountString(text, #LF$) + 1
  For a = 1 To nA
    absatz = StringField(text, a, #LF$)
    zeile = ""
    nW = CountString(absatz, " ") + 1
    For w = 1 To nW
      wort = StringField(absatz, w, " ")
      If zeile = ""
        zeile = wort
      ElseIf Len(zeile) + 1 + Len(wort) > spalten
        ergebnis + zeile + #LF$
        zeile = wort
      Else
        zeile + " " + wort
      EndIf
    Next
    ergebnis + zeile
    If a < nA : ergebnis + #LF$ : EndIf
  Next
  ProcedureReturn ergebnis
EndProcedure

; Höhe eines umbrechenden Textes in der Standardschrift der Gadgets bei gegebener Breite. Gemessen wird mit einem
; unsichtbaren TextGadget (ED_Mess, Wunschgröße): Mit -da misst StartDrawing(WindowOutput) eine andere Schrift/Skala.
Procedure.i EinstTextHoehe(text.s, breite.i)
  Protected zeilen = 0, absatz.s, zeile.s, wort.s, probe.s, a, w, nA, nW, th
  If ED_Mess = 0
    ProcedureReturn (Len(text) / 60 + 1) * 18 + 4
  EndIf
  SetGadgetText(ED_Mess, "Ägy")
  th = GadgetHeight(ED_Mess, #PB_Gadget_RequiredSize)
  nA = CountString(text, #LF$) + 1
  For a = 1 To nA
    absatz = StringField(text, a, #LF$)
    zeilen + 1
    zeile = ""
    nW = CountString(absatz, " ") + 1
    For w = 1 To nW
      wort = StringField(absatz, w, " ")
      If zeile = ""
        zeile = wort
      Else
        probe = zeile + " " + wort
        SetGadgetText(ED_Mess, probe)
        If GadgetWidth(ED_Mess, #PB_Gadget_RequiredSize) > breite - 8
          zeilen + 1
          zeile = wort
        Else
          zeile = probe
        EndIf
      EndIf
    Next
  Next
  ProcedureReturn zeilen * th + 4
EndProcedure

Procedure EinstReiterZeigen(nr.i)
  SetGadgetState(#EI_Reiter, nr) : RlSetzen(nr)
EndProcedure

Procedure.s EinstSystemSchrift()
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    ProcedureReturn "Helvetica Neue"
  CompilerElse
    ProcedureReturn "Sans"
  CompilerEndIf
EndProcedure

; Installierte Schriftfamilien (macOS: NSFontManager availableFontFamilies), alphabetisch ohne Groß/Klein.
Procedure EinstSchriftenLaden(List familien.s())
  ClearList(familien())
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected verwalter = CocoaMessage(0, 0, "NSFontManager sharedFontManager")
    Protected feld = CocoaMessage(0, verwalter, "availableFontFamilies")
    Protected anzahl = CocoaMessage(0, feld, "count"), i, eintrag, *utf, name.s
    For i = 0 To anzahl - 1
      eintrag = CocoaMessage(0, feld, "objectAtIndex:", i)
      If eintrag
        *utf = CocoaMessage(0, eintrag, "UTF8String")
        If *utf
          name = PeekS(*utf, -1, #PB_UTF8)
          If name <> "" And Left(name, 1) <> "."
            AddElement(familien()) : familien() = name
          EndIf
        EndIf
      EndIf
    Next
  CompilerElse
    AddElement(familien()) : familien() = "Sans"
    AddElement(familien()) : familien() = "Serif"
    AddElement(familien()) : familien() = "Monospace"
  CompilerEndIf
  SortList(familien(), #PB_Sort_Ascending | #PB_Sort_NoCase)
EndProcedure

; iTerm2 gilt als installiert, wenn in /Applications oder ~/Applications ein Paket „iTerm*.app“ mit der Kennung
; com.googlecode.iterm2 liegt (E-27).
Procedure.i EinstITermDa()
  Protected ordner.s, d, name.s, pfad.s, prog, ausgabe.s, i
  For i = 0 To 1
    If i = 0 : ordner = "/Applications/" : Else : ordner = GetHomeDirectory() + "Applications/" : EndIf
    d = ExamineDirectory(#PB_Any, ordner, "*")
    If d
      While NextDirectoryEntry(d)
        name = DirectoryEntryName(d)
        If Left(name, 5) = "iTerm" And Right(name, 4) = ".app"
          pfad = ordner + name : ausgabe = ""
          CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
            prog = CocoaMessage(0, 0, "NSBundle bundleWithPath:$", @pfad) : If prog : prog = CocoaMessage(0, prog, "bundleIdentifier") : EndIf
            If prog : ausgabe = PeekS(CocoaMessage(0, prog, "UTF8String"), -1, #PB_UTF8) : EndIf
          CompilerEndIf
          If ausgabe = "com.googlecode.iterm2" : FinishDirectory(d) : ProcedureReturn #True : EndIf
        EndIf
      Wend
      FinishDirectory(d)
    EndIf
  Next
  ProcedureReturn #False
EndProcedure

; Protokollordner (E-25): Testordner → {Konfig}/error-logs, sonst Systemordner für Protokolle.
Procedure.s EinstProtokollOrdner()
  Protected d.s = GetEnvironmentVariable("SIMPLINC_PB_CONFIG_DIR")
  If d <> "" : ProcedureReturn RTrim(d, "/") + "/error-logs" : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    ProcedureReturn GetHomeDirectory() + "Library/Logs/SimpliNC PB"
  CompilerElse
    d = GetEnvironmentVariable("XDG_STATE_HOME")
    If d = "" : d = GetHomeDirectory() + ".local/state" : EndIf
    ProcedureReturn d + "/SimpliNC PB"
  CompilerEndIf
EndProcedure

Procedure EinstPlatzhalter(id.i, text.s)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    CocoaMessage(0, GadgetID(id), "setPlaceholderString:$", @text)
  CompilerEndIf
EndProcedure

Procedure.s EinstThemaWert(index.i)
  Select index
    Case 1 : ProcedureReturn "light"
    Case 2 : ProcedureReturn "dark"
    Case 3 : ProcedureReturn "gruvbox"
    Case 4 : ProcedureReturn "tokyo-night"
    Case 5 : ProcedureReturn "dracula"
  EndSelect
  ProcedureReturn "system"
EndProcedure

Procedure.i EinstThemaIndex(wert.s)
  Select LCase(wert)
    Case "light", "hell" : ProcedureReturn 1
    Case "dark", "dunkel" : ProcedureReturn 2
    Case "gruvbox" : ProcedureReturn 3
    Case "tokyo-night" : ProcedureReturn 4
    Case "dracula" : ProcedureReturn 5
  EndSelect
  ProcedureReturn 0                       ; unbekannt → erster Eintrag
EndProcedure

; --- Zeilen und Gruppen -------------------------------------------------------------------------------------------------

; Überschrift groß und fett über der Kachel, mit Abstand. Der Titel im Rahmen selbst war klein und klebte an der Linie (Mike, 23.12.2026).
Procedure EinstGruppe(titel.s)
  Protected kopf = TextGadget(#PB_Any, ED_x + 2, ED_Y, ED_b - 4, 20, titel)
  Static fett.i
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected gr.CGFloat = 14
    If fett = 0 : fett = CocoaMessage(0, CocoaMessage(0, 0, "NSFont boldSystemFontOfSize:@", @gr), "retain") : EndIf
  CompilerElse
    Protected f
    If fett = 0 : f = LoadFont(#PB_Any, "Sans", 11, #PB_Font_Bold) : If f : fett = FontID(f) : EndIf : EndIf
  CompilerEndIf
  If fett : SetGadgetFont(kopf, fett) : EndIf
  ED_Y + 25
  ED_Top = ED_Y
  ED_Rahmen = FrameGadget(#PB_Any, ED_x, ED_Y, ED_b, 40, "")
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    CocoaMessage(0, GadgetID(ED_Rahmen), "setTitlePosition:", 0)                        ; NSNoTitle: kein leerer Platz für den Titel
  CompilerEndIf
  ED_Y + 12
EndProcedure

Procedure EinstGruppeEnde()
  Protected h = ED_Y - ED_Top + 2
  ResizeGadget(ED_Rahmen, #PB_Ignore, #PB_Ignore, #PB_Ignore, h)
  ED_Y = ED_Top + h + 14
EndProcedure

Procedure EinstKasten(id.i, text.s, zustand.i, tipp.s = "", zeilen.i = 1)
  Protected h = 22
  If zeilen > 1 : h = 38 : EndIf
  CheckBoxGadget(id, ED_x + 14, ED_Y, ED_b - 28, h, text)
  SetGadgetState(id, IIfI(Bool(zustand <> 0), #PB_Checkbox_Checked, #PB_Checkbox_Unchecked))
  If tipp <> "" : GadgetToolTip(id, EinstUmbruch(tipp)) : EndIf
  ED_Y + h + 10
EndProcedure

Procedure EinstBeschriftung(text.s, hoehe.i = 24)
  TextGadget(#PB_Any, ED_x + 14, ED_Y + (hoehe - 17) / 2, #ED_LabelB - 6, 18, text)
EndProcedure

; Beschriftung links, Auswahlliste rechts (E-03: wächst in der Breite, mindestens 230)
Procedure EinstAuswahl(id.i, beschriftung.s, tipp.s = "")
  EinstBeschriftung(beschriftung, 26)
  ComboBoxGadget(id, ED_x + 14 + #ED_LabelB, ED_Y, ED_b - 28 - #ED_LabelB, 26)
  If tipp <> "" : GadgetToolTip(id, EinstUmbruch(tipp)) : EndIf
  ED_Y + 36
EndProcedure

Procedure EinstFeld(id.i, beschriftung.s, text.s, platzhalter.s = "", tipp.s = "", nurLesen.i = #False)
  EinstBeschriftung(beschriftung, 24)
  StringGadget(id, ED_x + 14 + #ED_LabelB, ED_Y, ED_b - 28 - #ED_LabelB, 24, text, IIfI(Bool(nurLesen <> 0), #PB_String_ReadOnly, 0))
  If platzhalter <> "" : EinstPlatzhalter(id, platzhalter) : EndIf
  If tipp <> "" : GadgetToolTip(id, EinstUmbruch(tipp)) : EndIf
  ED_Y + 34
EndProcedure

; Hinweistext über die ganze Gruppenbreite (umbrechend)
Procedure EinstHinweis(text.s, einzug.i = 0)
  Protected b = ED_b - 28 - einzug, h = EinstTextHoehe(text, ED_b - 28 - einzug)
  If einzug = 20 : ED_Y - 8 : EndIf                          ; Erklärung zu einem Kästchen: rückt näher an ihr Kästchen heran
  TextGadget(#PB_Any, ED_x + 14 + einzug, ED_Y, b, h, text)
  ED_Y + h + 10
EndProcedure

; Schriftgrößen-Liste (E-09/E-23): erster Eintrag = 0, dann 10…22 und ein gespeicherter Wert 8–22 einsortiert
Procedure EinstGroessenFuellen(id.i, nullText.s, gespeichert.i)
  Protected n, i
  If gespeichert < 8 Or gespeichert > 22 : gespeichert = 0 : EndIf
  AddGadgetItem(id, -1, nullText) : SetGadgetItemData(id, 0, 0)
  For n = 8 To 22
    If FindString(",10,11,12,13,14,15,16,18,20,22,", "," + Str(n) + ",") Or n = gespeichert
      AddGadgetItem(id, -1, Str(n) + " pt")
      SetGadgetItemData(id, CountGadgetItems(id) - 1, n)
    EndIf
  Next
  SetGadgetState(id, 0)
  For i = 0 To CountGadgetItems(id) - 1
    If GetGadgetItemData(id, i) = gespeichert : SetGadgetState(id, i) : EndIf
  Next
EndProcedure

Procedure.s EinstSchriftWahl()
  If GetGadgetState(#EI_SystemSchrift) <> 0 Or GetGadgetState(#EI_SchriftName) < 0
    ProcedureReturn EinstSystemSchrift()
  EndIf
  ProcedureReturn GetGadgetText(#EI_SchriftName)
EndProcedure

; --- Vorschau (E-06) ----------------------------------------------------------------------------------------------------

Procedure EinstVorschauZeichnen()
  Protected f.Farben, name.s, pt, fN.Schrift, fF.Schrift, skala.d, w, h, pad, y, x, th, zh, tw, t.s, rand
  If Not IsGadget(#EI_Vorschau) : ProcedureReturn : EndIf
  ThemaVorschauFarben(EinstThemaWert(GetGadgetState(#EI_Thema)), @f)
  name = EinstSchriftWahl()
  If GetGadgetState(#EI_SystemSchrift) <> 0 : name = "" : EndIf      ; Systemschrift wie in den Listen
  pt = GetGadgetItemData(#EI_SchriftGroesse, GetGadgetState(#EI_SchriftGroesse))
  If pt <= 0 : pt = 13 : EndIf
  SchriftLaden(@fN, name, pt)
  SchriftLaden(@fF, name, pt, #True)
  If StartDrawing(CanvasOutput(#EI_Vorschau))
    w = OutputWidth() : h = OutputHeight()
    skala = w / MaxD(1, GadgetWidth(#EI_Vorschau))
    If skala < 1 : skala = 1 : EndIf
    rand = Int(skala)
    Box(0, 0, w, h, f\Linie)
    Box(rand, rand, w - 2 * rand, h - 2 * rand, f\Flaeche)
    DrawingMode(#PB_2DDrawing_Transparent)
    pad = Int(8 * skala)
    DrawingFont(fN\Id)
    th = TextHeight("Ägy")
    zh = th + Int(4 * skala)
    ; Zeile 1: Ordner · Beispiel.txt · 12,4 MB
    y = pad : x = pad
    DrawingFont(IIfI(Bool(GetGadgetState(#EI_OrdnerFett) <> 0), fF\Id, fN\Id))
    DrawText(x, y, "Ordner", f\Ordner) : x + TextWidth("Ordner")
    DrawingFont(fN\Id)
    t = " " + Chr($A0) + "·" + Chr($A0) + " "
    DrawText(x, y, t, f\Text) : x + TextWidth(t)
    DrawingFont(IIfI(Bool(GetGadgetState(#EI_DateienFett) <> 0), fF\Id, fN\Id))
    DrawText(x, y, "Beispiel.txt", f\Datei) : x + TextWidth("Beispiel.txt")
    DrawingFont(fN\Id)
    DrawText(x, y, t, f\Text) : x + TextWidth(t)
    DrawText(x, y, "12,4 MB", f\Info)
    ; Zeile 2: Cursor (weiß auf select), markiert (#1a1206 auf #f59e0b, fest), Pfad (accent)
    y + zh : x = pad
    t = Chr($A0) + "Cursor" + Chr($A0)
    tw = TextWidth(t)
    Box(x, y, tw, th, f\Cursor)
    DrawText(x, y, t, RGB(255, 255, 255)) : x + tw
    t = Chr($A0) + " "
    DrawText(x, y, t, f\Text) : x + TextWidth(t)
    t = Chr($A0) + "markiert" + Chr($A0)
    tw = TextWidth(t)
    Box(x, y, tw, th, RGB($F5, $9E, $0B))
    DrawText(x, y, t, RGB($1A, $12, $06)) : x + tw
    t = Chr($A0) + " "
    DrawText(x, y, t, f\Text) : x + TextWidth(t)
    DrawText(x, y, "Pfad", f\Akzent)
    ; Zeile 3: Zeichenprobe (zwei Leerzeichen vor den Ziffern)
    y + zh
    DrawText(pad, y, "ÄÖÜ äöü ß  0123456789", f\Text)
    StopDrawing()
  EndIf
  SchriftFreigeben(@fN)
  SchriftFreigeben(@fF)
EndProcedure

Procedure EinstSchriftZuruecksetzen()
  Protected i, sys.s = EinstSystemSchrift()
  SetGadgetState(#EI_SystemSchrift, #PB_Checkbox_Checked)
  DisableGadget(#EI_SchriftName, #True)
  SetGadgetState(#EI_SchriftGroesse, 0)
  For i = 0 To CountGadgetItems(#EI_SchriftName) - 1
    If GetGadgetItemText(#EI_SchriftName, i) = sys : SetGadgetState(#EI_SchriftName, i) : EndIf
  Next
EndProcedure

Procedure EinstSchriftenNachladen(vorgabe.s)
  Protected NewList familien.s(), i, wahl = -1
  If ED_SchriftenGeladen : ProcedureReturn : EndIf
  EinstSchriftenLaden(familien())
  ClearGadgetItems(#EI_SchriftName)
  ForEach familien()
    AddGadgetItem(#EI_SchriftName, -1, familien())
  Next
  If vorgabe <> ""
    For i = 0 To CountGadgetItems(#EI_SchriftName) - 1
      If GetGadgetItemText(#EI_SchriftName, i) = vorgabe : wahl = i : Break : EndIf
    Next
  EndIf
  If wahl < 0
    For i = 0 To CountGadgetItems(#EI_SchriftName) - 1
      If GetGadgetItemText(#EI_SchriftName, i) = EinstSystemSchrift() : wahl = i : Break : EndIf
    Next
  EndIf
  SetGadgetState(#EI_SchriftName, MaxI(0, wahl))
  ED_SchriftenGeladen = #True
EndProcedure

; --- Reiter -------------------------------------------------------------------------------------------------------------

Procedure EinstSeiteDarstellung(*k.Einstellungen)
  EinstGruppe("Farbschema")
  EinstAuswahl(#EI_Thema, "Farbschema", "Gruvbox: warme, gedämpfte Farben — angenehm bei Kunstlicht und abends. Tokyo Night: tiefes Nachtblau mit klaren Akzenten. Dracula: dunkel mit Lila und Cyan. Markierungen bleiben in jedem Schema bernsteinfarben.")
  AddGadgetItem(#EI_Thema, -1, "System (hell/dunkel automatisch)")
  AddGadgetItem(#EI_Thema, -1, "Hell")
  AddGadgetItem(#EI_Thema, -1, "Dunkel")
  AddGadgetItem(#EI_Thema, -1, "Gruvbox – warm, für Abend und Halbdunkel")
  AddGadgetItem(#EI_Thema, -1, "Tokyo Night – tiefes Nachtblau")
  AddGadgetItem(#EI_Thema, -1, "Dracula – dunkel mit Lila")
  SetGadgetState(#EI_Thema, EinstThemaIndex(*k\Thema))
  EinstBeschriftung("Vorschau", 24)
  CanvasGadget(#EI_Vorschau, ED_x + 14 + #ED_LabelB, ED_Y, ED_b - 28 - #ED_LabelB, 96)
  ED_Y + 106
  EinstGruppeEnde()

  EinstGruppe("Barrierefreiheit")
  EinstKasten(#EI_Deutlich, "Dateifenster deutlich voneinander abheben", *k\FensterDeutlich, "Dunklerer Zwischenraum, hellere Fenster, mehr Abstand und eine kräftige Kopfzeile mit fettem Ordnernamen. Gilt in jedem Farbschema.")
  EinstGruppeEnde()

  EinstGruppe("Schrift")
  EinstKasten(#EI_SystemSchrift, "Systemschrift verwenden", Bool(*k\SchriftName = ""))
  EinstAuswahl(#EI_SchriftName, "Schriftart")
  If *k\SchriftName <> ""
    ; Eigene Schrift konfiguriert → alle Systemschriften sofort laden
    EinstSchriftenNachladen(*k\SchriftName)
  Else
    ; Systemschrift aktiv → spart das Laden aller ~182 Systemschriften (erst bei Abhaken nachladen)
    AddGadgetItem(#EI_SchriftName, -1, EinstSystemSchrift())
    SetGadgetState(#EI_SchriftName, 0)
  EndIf
  DisableGadget(#EI_SchriftName, Bool(GetGadgetState(#EI_SystemSchrift) <> 0))
  EinstAuswahl(#EI_SchriftGroesse, "Schriftgröße")
  EinstGroessenFuellen(#EI_SchriftGroesse, "Systemgröße", *k\SchriftGroesse)
  EinstKasten(#EI_OrdnerFett, "Ordnernamen fett", *k\OrdnerFett, "Nur Ordnernamen in beiden Dateiseiten fett darstellen.")
  EinstKasten(#EI_DateienFett, "Dateinamen fett", *k\DateienFett, "Nur Dateinamen in beiden Dateiseiten fett darstellen.")
  ButtonGadget(#EI_SchriftReset, ED_x + 14 + #ED_LabelB, ED_Y, 170, 28, "Schrift zurücksetzen")
  ED_Y + 38
  EinstGruppeEnde()
EndProcedure

Procedure EinstSeiteFenster(*k.Einstellungen)
  EinstGruppe("Anordnung")
  EinstAuswahl(#EI_Anzahl, "Dateifenster", "3 Fenster gibt es nur untereinander (oben, Mitte, unten); nebeneinander bleibt es bei 2.")
  AddGadgetItem(#EI_Anzahl, -1, "1 Fenster")
  AddGadgetItem(#EI_Anzahl, -1, "2 Fenster")
  AddGadgetItem(#EI_Anzahl, -1, "3 Fenster (nur untereinander)")
  If *k\FensterAnzahl >= 1 And *k\FensterAnzahl <= 3
    SetGadgetState(#EI_Anzahl, *k\FensterAnzahl - 1)
  Else
    SetGadgetState(#EI_Anzahl, 1)
  EndIf
  EinstAuswahl(#EI_Untereinander, "Anordnung", "Automatisch: untereinander, sobald die Breite für zwei Fenster nicht reicht. Der Ansichtsknopf im Mittelsteg gilt nur für die Sitzung; Ändern dieser Auswahl setzt ihn zurück.")
  AddGadgetItem(#EI_Untereinander, -1, "Automatisch nach Fensterbreite")
  AddGadgetItem(#EI_Untereinander, -1, "Immer nebeneinander")
  AddGadgetItem(#EI_Untereinander, -1, "Immer untereinander")
  Select *k\AutoAnordnung
    Case 0 : SetGadgetState(#EI_Untereinander, 1)
    Case 2 : SetGadgetState(#EI_Untereinander, 2)
    Default : SetGadgetState(#EI_Untereinander, 0)
  EndSelect
  EinstGruppeEnde()

  EinstGruppe("Höhe bei Fenstern untereinander")
  EinstKasten(#EI_HoehenAnpassen, "Höhe an die Anzahl der Dateien anpassen", *k\HoehenAnpassen, "Jedes Fenster wird nur so hoch wie seine Einträge plus zwei Leerzeilen. Freier Platz geht zuerst ans Fenster darunter, der Rest nach oben.")
  EinstKasten(#EI_HoehenHand, "Von Hand gezogene Höhe bis zum nächsten Ordnerwechsel behalten", *k\HoehenHandHalten, "An: Ziehst du einen Teiler, bleibt die Höhe, bis du in einem der Fenster den Ordner wechselst. Aus: Sie wird schon beim nächsten Aktualisieren wieder angepasst.")
  DisableGadget(#EI_HoehenHand, Bool(*k\HoehenAnpassen = 0))
  EinstGruppeEnde()

  EinstGruppe("Dateivorschau (Leertaste)")
  EinstAuswahl(#EI_VorschauOrt, "Anzeigen", "Über alle: füllt alles rechts der Seitenleiste, bis du sie schließt. An der Stelle eines Dateifensters: verdeckt nur das Fenster neben dem aktiven.")
  AddGadgetItem(#EI_VorschauOrt, -1, "Über alle Dateifenster")
  AddGadgetItem(#EI_VorschauOrt, -1, "In einem eigenen Fenster")
  AddGadgetItem(#EI_VorschauOrt, -1, "An der Stelle eines Dateifensters")
  SetGadgetState(#EI_VorschauOrt, ClampI(*k\VorschauFenster, 0, 2))
  EinstKasten(#EI_Doppelklick, "Doppelklick zeigt Dateien hier an", *k\DoppelklickZeigen, "Texte, Markdown, Bilder, PDF, HTML, 3D-Modelle, Videos und Musik. Programme starten, Word und Ähnliches geht in seinem Programm auf. Skripte werden nur gezeigt. Aus: Jede Datei öffnet sich im zugehörigen Programm.")
  EinstKasten(#EI_Film, "Videos und Musik hier abspielen", *k\FilmInNC, "Mit dem Player, den das System mitbringt; installiert wird nichts. Was er nicht kennt, öffnet der Doppelklick im zugehörigen Programm. Aus: Videos und Musik gehen immer dorthin.")
  EinstKasten(#EI_Html, "HTML-Dateien hier als Seite anzeigen", *k\HtmlInNC, "Ohne Internet und ohne Skripte, bis du es in der Ansicht für die eine Datei erlaubst. Aus: Der Doppelklick öffnet deinen Browser, die Leertaste zeigt den Quelltext.")
  EinstKasten(#EI_Modell, "3D-Modelle (STL) hier anzeigen", *k\ModellInNC, "Mit der Maus drehen, mit dem Mausrad zoomen; die Maße stehen oben. Aus: Der Doppelklick öffnet sie im zugehörigen Programm.")
  EinstGruppeEnde()

  EinstGruppe("Mittelsteg")
  EinstKasten(#EI_Mittelsteg, "Mittelsteg anzeigen", *k\ZeigeMittelsteg, "Die Knopfleiste zwischen den Fenstern (Kopieren, Verschieben, Papierkorb …). Ohne sie bleibt alles über das Rechtsklick-Menü erreichbar.")
  EinstAuswahl(#EI_Knoepfe, "Knopfgröße")
  AddGadgetItem(#EI_Knoepfe, -1, "Klein")
  AddGadgetItem(#EI_Knoepfe, -1, "Groß")
  AddGadgetItem(#EI_Knoepfe, -1, "Automatisch nach Fensterhöhe")
  SetGadgetState(#EI_Knoepfe, IIfI(Bool(*k\KnopfGroesse = "small"), 0, IIfI(Bool(*k\KnopfGroesse = "auto"), 2, 1)))
  EinstGruppeEnde()
EndProcedure

Procedure EinstSeiteListe(*k.Einstellungen)
  EinstGruppe("Zeilen")
  EinstAuswahl(#EI_Abstand, "Zeilenabstand", "Nur der Abstand ändert sich, die Schriftgröße bleibt.")
  AddGadgetItem(#EI_Abstand, -1, "Kompakt")
  AddGadgetItem(#EI_Abstand, -1, "Normal")
  AddGadgetItem(#EI_Abstand, -1, "Komfortabel")
  If *k\Kompakt : SetGadgetState(#EI_Abstand, 0) : ElseIf *k\Bequem : SetGadgetState(#EI_Abstand, 2) : Else : SetGadgetState(#EI_Abstand, 1) : EndIf
  EinstKasten(#EI_Hervorheben, "Ordner farblich hervorheben", *k\OrdnerHervorheben, "Ordnersymbol und Name in der Ordnerfarbe des Farbschemas.")
  EinstGruppeEnde()

  EinstGruppe("Spalten")
  EinstKasten(#EI_Spaltenkoepfe, "Spaltenköpfe anzeigen", *k\ZeigeSpaltenkoepfe, "Die Kopfzeile mit Name, Art, Größe und Datum. Sortierung und Breiten bleiben beim Ausblenden erhalten.")
  EinstBeschriftung("Zeigen", 22)
  CheckBoxGadget(#EI_Art, ED_x + 14 + #ED_LabelB, ED_Y, 70, 22, "Art") : SetGadgetState(#EI_Art, IIfI(Bool(*k\ZeigeArt <> 0), #PB_Checkbox_Checked, #PB_Checkbox_Unchecked))
  CheckBoxGadget(#EI_Groesse, ED_x + 14 + #ED_LabelB + 80, ED_Y, 80, 22, "Größe") : SetGadgetState(#EI_Groesse, IIfI(Bool(*k\ZeigeGroesse <> 0), #PB_Checkbox_Checked, #PB_Checkbox_Unchecked))
  CheckBoxGadget(#EI_Datum, ED_x + 14 + #ED_LabelB + 170, ED_Y, 80, 22, "Datum") : SetGadgetState(#EI_Datum, IIfI(Bool(*k\ZeigeDatum <> 0), #PB_Checkbox_Checked, #PB_Checkbox_Unchecked))
  ED_Y + 32
  EinstGruppeEnde()

  EinstGruppe("Pfad und Zähler")
  EinstAuswahl(#EI_Pfadzeilen, "Pfadzeile", "Die Zeile mit dem Ordnerpfad über jedem Fenster. Bei 3 Fenstern steht davor die Nummer aus den Menüs.")
  AddGadgetItem(#EI_Pfadzeilen, -1, "Immer anzeigen")
  AddGadgetItem(#EI_Pfadzeilen, -1, "Nur bei 3 Fenstern")
  AddGadgetItem(#EI_Pfadzeilen, -1, "Nie anzeigen")
  If *k\ZeigePfadzeilen : SetGadgetState(#EI_Pfadzeilen, 0) : ElseIf *k\PfadBeiDrei : SetGadgetState(#EI_Pfadzeilen, 1) : Else : SetGadgetState(#EI_Pfadzeilen, 2) : EndIf
  EinstKasten(#EI_PfadTitel, "Pfad des aktiven Fensters in der Titelleiste", *k\PfadImTitel)
  EinstKasten(#EI_Fusszeilen, "Fußzeile mit Zähler und freiem Speicher", *k\ZeigeFusszeilen, "Ohne Fußzeile steht der freie Speicher an der Stelle, die du darunter wählst.")
  EinstAuswahl(#EI_Frei, "Freier Speicher", "Wo der freie Speicher steht, wenn die Fußzeile aus ist. Ohne Seitenleiste immer in der Titelleiste.")
  AddGadgetItem(#EI_Frei, -1, "in der Titelleiste")
  AddGadgetItem(#EI_Frei, -1, "in der Seitenleiste")
  SetGadgetState(#EI_Frei, IIfI(Bool(*k\FreiAnzeige = "sidebar"), 1, 0))
  DisableGadget(#EI_Frei, Bool(*k\ZeigeFusszeilen <> 0))
  EinstGruppeEnde()

  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    EinstGruppe("Zugriff auf Ordner")
    EinstHinweis("macOS fragt einmal je Ort: Schreibtisch, Dokumente, Downloads, Wechseldatenträger, Netzlaufwerke. Dein Ja gilt auch für alle Unterordner.")
    ButtonGadget(#EI_ZugriffZeigen, ED_x + 14, ED_Y, 200, 28, "Freigaben ansehen …")
    ButtonGadget(#EI_ZugriffWeg, ED_x + 14 + 208, ED_Y, 200, 28, "Neu fragen lassen …")
    GadgetToolTip(#EI_ZugriffZeigen, EinstUmbruch("Öffnet die Systemeinstellungen bei Datenschutz → Dateien und Ordner."))
    GadgetToolTip(#EI_ZugriffWeg, EinstUmbruch("Setzt alle Antworten für SimpliNC PB zurück. Nützlich, wenn du einmal auf „Nicht erlauben“ geklickt hast."))
    ED_Y + 38
    EinstGruppeEnde()
  CompilerEndIf
EndProcedure

Procedure EinstSeiteLeiste(*k.Einstellungen)
  EinstGruppe("Seitenleiste")
  EinstKasten(#EI_Leiste, "Seitenleiste anzeigen", *k\ZeigeSeitenleiste, "Linke Seitenleiste mit Laufwerken und Favoriten. Ein Klick navigiert immer das aktive Dateifenster dorthin — Ersatz für den Favoriten-Stern bei ausgeblendetem Mittelsteg.")
  EinstKasten(#EI_LeisteAuto, "Breite automatisch an die Namen anpassen", *k\LeisteAuto, "Die Seitenleiste wird so breit wie der längste sichtbare Name. Ziehst du ihren Rand selbst, schaltet sich das aus.")
  EinstKasten(#EI_Werkzeuge, "Knopf „Werkzeuge“ anzeigen", *k\Werkzeuge, "Öffnet statt der Seitenleiste eine Leiste mit Taschenrechner und deinen eigenen Programmen. ✕ bringt die Seitenleiste zurück. Klick auf eine Überschrift klappt die Gruppe zu, Rechtsklick auf „Eingebaut“ blendet einzelne Werkzeuge aus.")
  EinstAuswahl(#EI_LeisteSchrift, "Schrift", "Eigene Schriftgröße für Laufwerke, Orte, Favoriten und den Schnellfilter in der Seitenleiste — unabhängig von der Schrift der Dateifenster.")
  EinstGroessenFuellen(#EI_LeisteSchrift, "Wie Programmschrift", *k\SeitenleisteSchrift)
  EinstHinweis("Klick auf „Laufwerke“, „Orte“ oder „Favoriten“ klappt die Gruppe ein und aus. Rechtsklick auf „Orte“: einzelne Orte ein- und ausblenden. Orte und Favoriten lassen sich mit der Maus umsortieren.")
  EinstGruppeEnde()

  EinstGruppe("Schnellfilter")
  EinstKasten(#EI_FilterFeld, "Filterfeld unten in der Seitenleiste anzeigen", *k\FilterFeld, "Aus: Laufwerke, Orte und Favoriten bekommen den Platz.")
  EinstAuswahl(#EI_Filter, "Verhalten", "Bis zum Ordnerwechsel behalten: Der Schnellfilter bleibt stehen, wenn du kurz ins andere Dateifenster oder in eine andere App wechselst — erst ein anderer Ordner leert ihn." + #LF$ + "Beim Verlassen zurücksetzen: Ordnerwechsel, Klick ins andere Dateifenster oder Wechsel in eine andere App leeren ihn." + #LF$ + "Ein aktiver Filter steht immer als Hinweis im Dateifenster.")
  AddGadgetItem(#EI_Filter, -1, "Bis zum Ordnerwechsel behalten")
  AddGadgetItem(#EI_Filter, -1, "Beim Verlassen zurücksetzen")
  SetGadgetState(#EI_Filter, IIfI(Bool(*k\FilterModus = "leave"), 1, 0))
  EinstHinweis("Tippen filtert das aktive Fenster, frühere Filter erscheinen grau (Return oder → übernimmt), Esc leert.")
  EinstGruppeEnde()
EndProcedure

Procedure EinstSeiteKopieren(*k.Einstellungen)
  Protected ordner.s = EinstProtokollOrdner()
  EinstGruppe("Briefe")
  EinstBeschriftung("Dein Absender", 24)
  EditorGadget(#EI_Absender, ED_x + 14 + #ED_LabelB, ED_Y, ED_b - 28 - #ED_LabelB, 72)
  SetGadgetText(#EI_Absender, *k\Absender)
  GadgetToolTip(#EI_Absender, EinstUmbruch("Name, Straße, Ort – steht in jedem neuen Brief oben. Bleibt nur auf diesem Rechner."))
  ED_Y + 82
  EinstFeld(#EI_BriefOrdner, "Briefordner", *k\BriefOrdner, "Dokumente/Briefe", "Hier liegen deine Briefe und Notizen als normale Textdateien. Vorhandene ziehen beim Ändern nicht mit um.", #True)
  ButtonGadget(#EI_BriefWahl, ED_x + 14 + #ED_LabelB, ED_Y, 180, 28, "Ordner auswählen …")
  ButtonGadget(#EI_BriefStandard, ED_x + 14 + #ED_LabelB + 188, ED_Y, 110, 28, "Standard")
  ED_Y + 38
  EinstGruppeEnde()
  EinstGruppe("Umwandeln")
  EinstKasten(#EI_UwKnopf, "Knopf „Umwandeln“ in der Mittelleiste anzeigen", *k\UwKnopf, "Macht aus markierten Bildern und Videos JPG, PNG oder MP4. Steht auch im Rechtsklick-Menü und im Menü „Werkzeuge“.")
  EinstGruppeEnde()
  EinstGruppe("Ordner sichern")
  EinstAuswahl(#EI_SicherGrenze, "Größter Ordner", "Ist ein Ordner größer, wird er nicht gesichert, und du erfährst, was darin so viel Platz braucht. Für Filmsammlungen gibt es „Ordner vergleichen“.")
  Protected i, g
  For i = 1 To 5
    g = i * 5 : AddGadgetItem(#EI_SicherGrenze, -1, Str(g) + " GB") : SetGadgetItemData(#EI_SicherGrenze, i - 1, g)
    If g <= *k\SicherGrenze Or i = 1 : SetGadgetState(#EI_SicherGrenze, i - 1) : EndIf
  Next
  EinstGruppeEnde()
  EinstGruppe("Kopieren und Verschieben")
  EinstKasten(#EI_Ablegen, "Beim Ziehen zwischen Fenstern auch auf Ordner ablegen" + #LF$ + "und Ordner nach 1 s Verweilen öffnen", *k\AufOrdnerAblegen, "", 2)
  EinstKasten(#EI_ArchivOrdner, "Archive mit Enter wie einen Ordner öffnen", *k\ArchivWieOrdner, "Gilt auch für den Doppelklick: ZIP, 7z und TAR ansehen und einzelne Dateien herauskopieren. Aus: Enter öffnet das Archivprogramm.")
  EinstGruppeEnde()
  EinstGruppe("Fehlerprotokoll")
  EinstKasten(#EI_Protokoll, "Fehlerprotokoll schreiben (höchstens 5 Tage)", *k\Fehlerprotokoll, "Nur lokale Fehler, keine Dateiinhalte.")
  EinstFeld(#EI_ProtokollOrdner, "Protokollordner", ordner, "", ordner, #True)
  EinstGruppeEnde()
EndProcedure

Procedure EinstSeiteInternet(*k.Einstellungen)
  Protected i, n.s, a.s, x = ED_x + 14 + #ED_LabelB, b = ED_b - 28 - #ED_LabelB
  EinstGruppe("Deine Seiten")
  EinstHinweis("Bis zu drei Seiten, zum Beispiel Nachrichten oder Wetter. Sie stehen in der Werkzeugleiste unter „Internet“.")
  TextGadget(#PB_Any, x + 2, ED_Y, 126, 18, "Name") : TextGadget(#PB_Any, x + 140, ED_Y, b - 142, 18, "Adresse, zum Beispiel tagesschau.de")
  ED_Y + 22
  For i = 0 To 2
    n = "" : a = "" : If SelectElement(*k\Webseiten(), i) : n = *k\Webseiten()\Name : a = *k\Webseiten()\Adresse : EndIf
    EinstBeschriftung("Seite " + Str(i + 1), 24)
    StringGadget(#EI_Web1Name + 2 * i, x, ED_Y, 130, 24, n)
    StringGadget(#EI_Web1Adresse + 2 * i, x + 138, ED_Y, b - 138, 24, a)
    ED_Y + 34
  Next
  EinstHinweis("Ohne Namen steht dort die Adresse. Eine Zeile leeren entfernt die Seite.")
  EinstGruppeEnde()
  EinstGruppe("Anzeige")
  EinstKasten(#EI_WebFenster, "Seiten in einem eigenen Fenster öffnen", *k\InternetFenster, "Aus: Die Seite steht über den Dateifenstern, ✕ bringt dich zurück. Umschalten geht auch oben in der Seite.")
  EinstGruppeEnde()
  EinstGruppe("Cookies")
  EinstKasten(#EI_WebCookies, "Cookie-Hinweise automatisch annehmen", *k\InternetCookies, "Gilt ab dem nächsten Öffnen einer Seite. Klappt nicht auf jeder Seite, dann selbst klicken.")
  EinstHinweis("Klickt für dich auf „Akzeptieren“, nie auf Kauf oder Abo. Du stimmst damit auch Werbung und Tracking zu.")
  EinstHinweis("Cookies bleiben gespeichert, sonst fragt jede Seite jedes Mal neu.")
  ButtonGadget(#EI_WebLoeschen, ED_x + 14, ED_Y, 290, 28, "Cookies und Zwischenspeicher löschen")
  ED_Y + 38
  EinstGruppeEnde()
EndProcedure

; Stimmen die Adressen? "" = ja, sonst der Satz für die Meldung
Procedure.s EinstSeitenFehler()
  Protected i, n.s, a.s
  For i = 0 To 2
    n = Trim(GetGadgetText(#EI_Web1Name + 2 * i)) : a = Trim(GetGadgetText(#EI_Web1Adresse + 2 * i))
    If a = "" And n <> "" : ProcedureReturn "Zu Seite " + Str(i + 1) + " „" + n + "“ fehlt die Adresse." : EndIf
    If a <> "" And SeAdresse(a) = "" : ProcedureReturn "Die Adresse von Seite " + Str(i + 1) + " stimmt nicht: „" + a + "“. Richtig ist zum Beispiel „tagesschau.de“." : EndIf
  Next
  ProcedureReturn ""
EndProcedure
Procedure.i EinstSeitenPruefen()                              ; #False: Dialog bleibt offen
  Protected t.s = EinstSeitenFehler()
  If t = "" : ProcedureReturn #True : EndIf
  EinstReiterZeigen(#EinstReiterInternet)
  MessageRequester("Internet", t, #PB_MessageRequester_Warning)
  ProcedureReturn #False
EndProcedure
Procedure.i EinstSeitenGleich(*a.Einstellungen, *b.Einstellungen)
  If ListSize(*a\Webseiten()) <> ListSize(*b\Webseiten()) : ProcedureReturn #False : EndIf
  ResetList(*b\Webseiten())
  ForEach *a\Webseiten()
    NextElement(*b\Webseiten())
    If *a\Webseiten()\Name <> *b\Webseiten()\Name Or *a\Webseiten()\Adresse <> *b\Webseiten()\Adresse : ProcedureReturn #False : EndIf
  Next
  ProcedureReturn #True
EndProcedure

Procedure EinstSeiteLeistung(*k.Einstellungen)
  EinstGruppe("Was im Hintergrund mitläuft")
  EinstKasten(#EI_EchteSymbole, "Echte Datei- und Programmsymbole anzeigen", *k\EchteSymbole, "Symbole wie im Finder. Aus: schlichte gezeichnete Symbole in den Farben des Farbschemas.")
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    EinstHinweis("Kostet wenig: Jedes Programmsymbol wird nur einmal geholt und dann gemerkt.", 20)
  CompilerElse
    DisableGadget(#EI_EchteSymbole, #True)
    EinstHinweis("Gibt es bisher nur auf dem Mac.", 20)
  CompilerEndIf
  EinstKasten(#EI_Git, "Git-Stand in der Fußzeile anzeigen", *k\GitAnzeige, "In Git-Projekten: Zweig und Zahl der offenen Änderungen. Ein Klick darauf öffnet das Git-Menü.")
  EinstHinweis("Kostet wenig, und nur in Git-Projekten.", 20)
  EinstKasten(#EI_OrdnerGroessen, IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "Größe von Ordnern und Programmen zählen", "Ordnergrößen im Hintergrund zählen"), *k\OrdnerGroessen, "Erscheinen nach und nach in der Spalte Größe und werden gemerkt. Pause, solange ein Auftrag läuft. Nicht für System-, Cloud- und Netzordner. macOS kann beim ersten Mal nach Zugriff auf geschützte Ordner fragen.")
  EinstHinweis("Kostet am meisten: Jeder Unterordner wird ganz gelesen" + IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), ", Programme nur nach einem Update.", "."), 20)
  EinstKasten(#EI_LastAnzeige, "Prozessor und Arbeitsspeicher als Ampel anzeigen", *k\LastAnzeige, "Grün: alles gut, Gelb: viel zu tun oder Speicher wird eng, Rot: ausgelastet. Mit der Maus darauf stehen die genauen Werte.")
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    EinstHinweis("Rechts in der Titelleiste. Kostet fast nichts, misst alle 2 Sekunden.", 20)
  CompilerElse
    EinstHinweis("Unten in der Seitenleiste. Kostet fast nichts, misst alle 2 Sekunden.", 20)
  CompilerEndIf
  EinstGruppeEnde()
  EinstGruppe("Suche")
  EinstKasten(#EI_Suche, "Suche in Unterordnern anbieten", *k\Suche, "Knopf „Suchen“ unten, Menüpunkt und Cmd+F bzw. Strg+F.")
  EinstHinweis("Kostet nur etwas, während du suchst. Es läuft kein Suchdienst im Hintergrund.", 20)
  EinstGruppeEnde()
  EinstGruppe("Kopieren und Verschieben")
  EinstKasten(#EI_Schonend, "Schonend arbeiten (geringe Systemlast)", *k\Schonend)
  EinstHinweis("Aufträge dauern länger, dafür bleibt der Rechner nebenbei flotter.", 20)
  EinstGruppeEnde()
EndProcedure

; Ist die KI installiert, und ist man angemeldet? Fragt die Programme selbst („codex login status“, „claude auth status“), nebenher und
; höchstens 6 Sekunden lang. Prüfläufe mit eigenem Einstellungsordner starten hier nichts.
Global Dim EinstTeDa.i(1), Dim EinstTeStand.i(1), EinstTeWunsch.i, EinstTeFaden.i
Procedure.s EinstTeText()
  Protected i, h.s, t.s
  For i = 0 To 1 : h = TwHinweis(EinstTeDa(i), EinstTeStand(i)) : If h <> "" : t + IIfS(Bool(t <> ""), " · ", "") + StringField("Codex|Claude", i + 1, "|") + ": " + h : EndIf : Next
  ProcedureReturn IIfS(Bool(t <> ""), t + ".", "Öffnet im Ordner des aktiven Dateifensters.")
EndProcedure
Procedure EinstAnmeldungFaden(nichts.i)
  Protected i, p, bis.q
  For i = 0 To 1
    If Not EinstTeDa(i) : Continue : EndIf
    p = RunProgram(AgentPfad(StringField("codex|claude", i + 1, "|")), StringField("login status|auth status", i + 1, "|"), GetTemporaryDirectory(), #PB_Program_Open | #PB_Program_Hide)
    If p = 0 : Continue : EndIf
    bis = ElapsedMilliseconds() + 6000
    While ProgramRunning(p) And ElapsedMilliseconds() < bis : Delay(40) : Wend
    If ProgramRunning(p) : KillProgram(p) : Else : EinstTeStand(i) = TwAnmeldung(ProgramExitCode(p)) : EndIf
    CloseProgram(p)
  Next
  PostEvent(#PB_Event_Gadget, #D_Fenster, #EI_TeHinweis)
EndProcedure
Procedure EinstAnmeldungPruefen()
  If GetEnvironmentVariable("SIMPLINC_PB_CONFIG_DIR") <> "" Or (EinstTeFaden And IsThread(EinstTeFaden)) : ProcedureReturn : EndIf
  EinstTeFaden = CreateThread(@EinstAnmeldungFaden(), 0)
EndProcedure

Procedure EinstSeiteProgramme(*k.Einstellungen)
  Protected da.i
  EinstGruppe("Texteditor")
  EinstFeld(#EI_Editor, "Anwendung", *k\Editor, "Automatisch – Systemeditor")
  ButtonGadget(#EI_EditorWahl, ED_x + 14 + #ED_LabelB, ED_Y, 180, 28, "Anwendung auswählen …")
  ButtonGadget(#EI_EditorAuto, ED_x + 14 + #ED_LabelB + 188, ED_Y, 110, 28, "Automatisch")
  ED_Y + 38
  EinstGruppeEnde()

  Protected x = ED_x + 14 + #ED_LabelB
  EinstGruppe("Terminal")
  EinstBeschriftung("Öffnen in", 22)
  OptionGadget(#EI_TermInnen, x, ED_Y, 90, 22, "SimpliNC")
  GadgetToolTip(#EI_TermInnen, EinstUmbruch("KI-Programme, Skripte und „Terminal“ öffnen im eingebauten Terminal, über den Dateifenstern oder im eigenen Fenster."))
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    da = EinstITermDa()
    OptionGadget(#EI_TermTerminal, x + 95, ED_Y, 90, 22, "Terminal") : OptionGadget(#EI_TermITerm, x + 190, ED_Y, 180, 22, IIfS(da, "iTerm2", "iTerm2 (nicht installiert)"))
    DisableGadget(#EI_TermITerm, Bool(Not da))
    SetGadgetState(IIfI(Bool(*k\TerminalInnen <> 0), #EI_TermInnen, IIfI(Bool(da And *k\Terminal = "iterm2"), #EI_TermITerm, #EI_TermTerminal)), #True)
  CompilerElse
    OptionGadget(#EI_TermTerminal, x + 95, ED_Y, 200, 22, "Terminal des Systems") : SetGadgetState(IIfI(Bool(*k\TerminalInnen <> 0), #EI_TermInnen, #EI_TermTerminal), #True)
  CompilerEndIf
  ED_Y + 32
  EinstBeschriftung("Beginnt mit", 22)
  EinstTeDa(0) = Bool(AgentPfad("codex") <> "") : EinstTeDa(1) = Bool(AgentPfad("claude") <> "")
  OptionGadget(#EI_TeShell, x, ED_Y, 90, 22, "Terminal") : OptionGadget(#EI_TeCodex, x + 95, ED_Y, 90, 22, "Codex") : OptionGadget(#EI_TeClaude, x + 190, ED_Y, 90, 22, "Claude")
  GadgetToolTip(#EI_TeShell, EinstUmbruch("Nur die Eingabezeile, ohne KI."))
  DisableGadget(#EI_TeCodex, Bool(Not EinstTeDa(0))) : DisableGadget(#EI_TeClaude, Bool(Not EinstTeDa(1)))
  SetGadgetState(#EI_TeShell + TwStart(*k\TerminalStart, EinstTeDa(0), EinstTeDa(1)), #True)
  EinstTeWunsch = ClampI(*k\TerminalStart, #Tw_Shell, #Tw_Claude)      ; steht in der Datei Unsinn, sonst ein Griff neben EinstTeDa()
  ED_Y + 32
  TextGadget(#EI_TeHinweis, x, ED_Y, ED_b - 28 - #ED_LabelB, 36, EinstTeText()) : ED_Y + 44
  EinstAnmeldungPruefen()
  EinstGruppeEnde()

  EinstGruppe("KI-Programme (Rechtsklick)")
  EinstKasten(#EI_KiDateien, "Markierte Dateien mitgeben", *k\KiDateien, "Die KI erfährt beim Öffnen die Namen der markierten Einträge und fragt dich, was damit geschehen soll. Aus oder ohne Markierung: Sie öffnet sich nur im Ordner.")
  EinstFeld(#EI_ArgsCodex, "Codex", *k\ArgsCodex, "Leer = ohne Parameter", "Zusätzliche Startparameter, z. B. --verbose. Leer lassen für normalen Start; mehrere mit Leerzeichen trennen.")
  EinstFeld(#EI_ArgsClaude, "Claude", *k\ArgsClaude, "Leer = ohne Parameter")
  EinstFeld(#EI_ArgsAgy, "Antigravity", *k\ArgsAgy, "Leer = ohne Parameter")
  EinstFeld(#EI_ArgsOpencode, "OpenCode", *k\ArgsOpencode, "Leer = ohne Parameter")
  EinstFeld(#EI_ArgsPi, "Pi", *k\ArgsPi, "Leer = ohne Parameter")
  EinstHinweis("Startparameter; im Menü steht nur, was installiert ist.", #ED_LabelB)
  EinstGruppeEnde()
EndProcedure

; Seite „Rechtsklick“ (Mike, 23.12.2026): Punkte an- und abwählen, Reihenfolge mit Knöpfen oder Maus
Procedure EinstKoZeigen(zeile.i)
  ClearGadgetItems(#EI_KoListe)
  ForEach EinstKo()
    AddGadgetItem(#EI_KoListe, -1, MoTitel(EinstKo()\Schluessel))
    If EinstKo()\An : SetGadgetItemState(#EI_KoListe, ListIndex(EinstKo()), #PB_ListIcon_Checked) : EndIf
  Next
  If zeile >= 0 : SetGadgetState(#EI_KoListe, zeile) : EndIf
EndProcedure
Procedure EinstKoHaken()                                      ; Haken aus der Liste übernehmen
  ForEach EinstKo() : EinstKo()\An = Bool(GetGadgetItemState(#EI_KoListe, ListIndex(EinstKo())) & #PB_ListIcon_Checked) : Next
EndProcedure
Procedure EinstKoSchieben(von.i, nach.i)
  EinstKoHaken()
  If MoVerschieben(EinstKo(), von, nach) >= 0 : EinstKoZeigen(nach) : EndIf
  SetActiveGadget(#EI_KoListe)
EndProcedure
Procedure EinstKoKnopf(g.i)
  Protected z = GetGadgetState(#EI_KoListe)
  Select g
    Case #EI_KoHoch : EinstKoSchieben(z, z - 1)
    Case #EI_KoRunter : EinstKoSchieben(z, z + 1)
    Case #EI_KoStrich : EinstKoHaken() : EinstKoZeigen(MoStrichNeu(EinstKo(), z)) : SetActiveGadget(#EI_KoListe)
    Case #EI_KoWerk : MoStandard(EinstKo()) : EinstKoZeigen(-1)
  EndSelect
EndProcedure

; Zeile, auf der abgelegt wurde. Unter der letzten Zeile = ans Ende
Procedure.i EinstKoZiel()
  Protected z = GetGadgetState(#EI_KoListe)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected p.NSPoint, r.NSRect
    CocoaMessage(@r, GadgetID(#EI_KoListe), "visibleRect")
    p\x = 10 : p\y = r\origin\y + EventDropY()
    z = CocoaMessage(0, GadgetID(#EI_KoListe), "rowAtPoint:@", @p)
  CompilerEndIf
  If z < 0 : z = CountGadgetItems(#EI_KoListe) - 1 : EndIf
  ProcedureReturn z
EndProcedure

Procedure EinstSeiteKontext(*k.Einstellungen)
  Protected b = ED_b - 28 - 178, x = ED_x + 14 + b + 14, y
  EinstGruppe("Rechtsklick-Menü der Dateifenster")
  EinstHinweis("Haken weg blendet einen Punkt aus. Verschieben: Zeile mit der Maus ziehen oder die Knöpfe nehmen.")
  y = ED_Y
  ListIconGadget(#EI_KoListe, ED_x + 14, y, b, 420, "Punkt", b - 64, #PB_ListIcon_CheckBoxes | #PB_ListIcon_FullRowSelect | #PB_ListIcon_AlwaysShowSelection | #PB_ListIcon_NoHeaders)
  EnableGadgetDrop(#EI_KoListe, #PB_Drop_Private, #PB_Drag_Move, #EI_KoListe)
  ButtonGadget(#EI_KoHoch, x, y, 164, 28, "Nach oben") : ButtonGadget(#EI_KoRunter, x, y + 36, 164, 28, "Nach unten")
  ButtonGadget(#EI_KoStrich, x, y + 84, 164, 28, "Trennstrich einfügen") : ButtonGadget(#EI_KoWerk, x, y + 132, 164, 28, "Wie ab Werk")
  GadgetToolTip(#EI_KoStrich, EinstUmbruch("Kommt unter die gewählte Zeile. Haken weg und speichern entfernt einen Strich wieder."))
  ED_Y + 430
  EinstHinweis("Ein Hinweis in Klammern sagt, wann der Punkt erscheint. Ausgeblendetes holst du hier jederzeit zurück.")
  EinstGruppeEnde()
  MoAufbauen(*k\KontextFolge(), *k\KontextAus(), EinstKo()) : EinstKoZeigen(-1)
EndProcedure
Procedure.i EinstTexteGleich(List a.s(), List b.s())
  If ListSize(a()) <> ListSize(b()) : ProcedureReturn #False : EndIf
  ResetList(b())
  ForEach a() : NextElement(b()) : If a() <> b() : ProcedureReturn #False : EndIf : Next
  ProcedureReturn #True
EndProcedure

; --- Werte zurückschreiben (E-30) ---------------------------------------------------------------------------------------

Procedure EinstDialogLesen(*k.Einstellungen)
  *k\Thema = EinstThemaWert(GetGadgetState(#EI_Thema))
  If GetGadgetState(#EI_SystemSchrift) <> 0
    *k\SchriftName = ""
  Else
    *k\SchriftName = GetGadgetText(#EI_SchriftName)
  EndIf
  *k\SchriftGroesse = GetGadgetItemData(#EI_SchriftGroesse, GetGadgetState(#EI_SchriftGroesse))
  *k\OrdnerFett = Bool(GetGadgetState(#EI_OrdnerFett) <> 0)
  *k\DateienFett = Bool(GetGadgetState(#EI_DateienFett) <> 0)
  *k\Bequem = Bool(GetGadgetState(#EI_Abstand) = 2)
  *k\Kompakt = Bool(GetGadgetState(#EI_Abstand) = 0)
  *k\OrdnerHervorheben = Bool(GetGadgetState(#EI_Hervorheben) <> 0)
  *k\ZeigePfadzeilen = Bool(GetGadgetState(#EI_Pfadzeilen) = 0)
  *k\PfadBeiDrei = Bool(GetGadgetState(#EI_Pfadzeilen) <> 2)
  *k\HoehenHandHalten = Bool(GetGadgetState(#EI_HoehenHand) <> 0)
  *k\Schonend = Bool(GetGadgetState(#EI_Schonend) <> 0)
  *k\AufOrdnerAblegen = Bool(GetGadgetState(#EI_Ablegen) <> 0)
  *k\Fehlerprotokoll = Bool(GetGadgetState(#EI_Protokoll) <> 0)
  *k\Editor = Trim(GetGadgetText(#EI_Editor))
  *k\Absender = Trim(ReplaceString(ReplaceString(GetGadgetText(#EI_Absender), #CRLF$, #LF$), #CR$, #LF$), #LF$)
  *k\BriefOrdner = GetGadgetText(#EI_BriefOrdner)
  *k\TerminalInnen = Bool(GetGadgetState(#EI_TermInnen) <> 0)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If Not *k\TerminalInnen : *k\Terminal = IIfS(Bool(GetGadgetState(#EI_TermITerm) <> 0), "iterm2", "terminal") : EndIf
  CompilerEndIf
  *k\TerminalStart = Bool(GetGadgetState(#EI_TeCodex) <> 0) * #Tw_Codex + Bool(GetGadgetState(#EI_TeClaude) <> 0) * #Tw_Claude
  If *k\TerminalStart = #Tw_Shell And EinstTeWunsch <> #Tw_Shell And Not EinstTeDa(EinstTeWunsch - 1) : *k\TerminalStart = EinstTeWunsch : EndIf      ; gerade nicht installiert: Wunsch behalten
  *k\ArgsCodex = Trim(GetGadgetText(#EI_ArgsCodex))
  *k\ArgsClaude = Trim(GetGadgetText(#EI_ArgsClaude))
  *k\ArgsAgy = Trim(GetGadgetText(#EI_ArgsAgy))
  *k\ArgsOpencode = Trim(GetGadgetText(#EI_ArgsOpencode))
  *k\ArgsPi = Trim(GetGadgetText(#EI_ArgsPi))
  *k\KiDateien = Bool(GetGadgetState(#EI_KiDateien) <> 0)
  *k\ArchivWieOrdner = Bool(GetGadgetState(#EI_ArchivOrdner) <> 0)
  *k\DoppelklickZeigen = Bool(GetGadgetState(#EI_Doppelklick) <> 0)
  *k\FilmInNC = Bool(GetGadgetState(#EI_Film) <> 0) : *k\HtmlInNC = Bool(GetGadgetState(#EI_Html) <> 0) : *k\ModellInNC = Bool(GetGadgetState(#EI_Modell) <> 0)
  *k\GitAnzeige = Bool(GetGadgetState(#EI_Git) <> 0)
  *k\OrdnerGroessen = Bool(GetGadgetState(#EI_OrdnerGroessen) <> 0)
  *k\EchteSymbole = Bool(GetGadgetState(#EI_EchteSymbole) <> 0)
  *k\FensterDeutlich = Bool(GetGadgetState(#EI_Deutlich) <> 0)
  *k\VorschauFenster = ClampI(GetGadgetState(#EI_VorschauOrt), 0, 2)
  *k\KnopfGroesse = StringField("small|large|auto", ClampI(GetGadgetState(#EI_Knoepfe), 0, 2) + 1, "|")
  *k\FilterFeld = Bool(GetGadgetState(#EI_FilterFeld) <> 0)
  *k\LeisteAuto = Bool(GetGadgetState(#EI_LeisteAuto) <> 0)
  *k\Suche = Bool(GetGadgetState(#EI_Suche) <> 0)
  *k\Werkzeuge = Bool(GetGadgetState(#EI_Werkzeuge) <> 0)
  *k\LastAnzeige = Bool(GetGadgetState(#EI_LastAnzeige) <> 0)
  *k\UwKnopf = Bool(GetGadgetState(#EI_UwKnopf) <> 0)
  *k\SicherGrenze = 5 * (ClampI(GetGadgetState(#EI_SicherGrenze), 0, 4) + 1)
  *k\InternetCookies = Bool(GetGadgetState(#EI_WebCookies) <> 0)
  *k\InternetFenster = Bool(GetGadgetState(#EI_WebFenster) <> 0)
  Protected i
  ClearList(*k\Webseiten())
  For i = 0 To 2
    If Trim(GetGadgetText(#EI_Web1Adresse + 2 * i)) <> "" : AddElement(*k\Webseiten()) : *k\Webseiten()\Name = Trim(GetGadgetText(#EI_Web1Name + 2 * i)) : *k\Webseiten()\Adresse = Trim(GetGadgetText(#EI_Web1Adresse + 2 * i)) : EndIf
  Next
  EinstKoHaken() : MoAblegen(EinstKo(), *k\KontextFolge(), *k\KontextAus())
  *k\ZeigeMittelsteg = Bool(GetGadgetState(#EI_Mittelsteg) <> 0)
  *k\FensterAnzahl = GetGadgetState(#EI_Anzahl) + 1
  If *k\FensterAnzahl < 1 Or *k\FensterAnzahl > 3 : *k\FensterAnzahl = 2 : EndIf
  *k\ZeigeSpaltenkoepfe = Bool(GetGadgetState(#EI_Spaltenkoepfe) <> 0)
  *k\ZeigeSeitenleiste = Bool(GetGadgetState(#EI_Leiste) <> 0)
  *k\SeitenleisteSchrift = GetGadgetItemData(#EI_LeisteSchrift, GetGadgetState(#EI_LeisteSchrift))
  *k\FilterModus = IIfS(Bool(GetGadgetState(#EI_Filter) = 1), "leave", "folder")
  *k\HoehenAnpassen = Bool(GetGadgetState(#EI_HoehenAnpassen) <> 0)
  *k\ZeigeFusszeilen = Bool(GetGadgetState(#EI_Fusszeilen) <> 0)
  *k\FreiAnzeige = IIfS(Bool(GetGadgetState(#EI_Frei) = 1), "sidebar", "title")
  *k\PfadImTitel = Bool(GetGadgetState(#EI_PfadTitel) <> 0)
  *k\ZeigeArt = Bool(GetGadgetState(#EI_Art) <> 0)
  *k\ZeigeGroesse = Bool(GetGadgetState(#EI_Groesse) <> 0)
  *k\ZeigeDatum = Bool(GetGadgetState(#EI_Datum) <> 0)
  Select GetGadgetState(#EI_Untereinander)
    Case 1 : *k\AutoAnordnung = 0
    Case 2 : *k\AutoAnordnung = 2
    Default : *k\AutoAnordnung = 1
  EndSelect
EndProcedure

; Überträgt genau die Felder des Dialogs (E-30) – alles andere in *nach (Fensterlage, Verlauf, …) bleibt unberührt.
Procedure EinstDialogUebernehmen(*von.Einstellungen, *nach.Einstellungen)
  *nach\Thema = *von\Thema
  *nach\SchriftName = *von\SchriftName
  *nach\SchriftGroesse = *von\SchriftGroesse
  *nach\OrdnerFett = *von\OrdnerFett
  *nach\DateienFett = *von\DateienFett
  *nach\Bequem = *von\Bequem
  *nach\Kompakt = *von\Kompakt
  *nach\OrdnerHervorheben = *von\OrdnerHervorheben
  *nach\ZeigePfadzeilen = *von\ZeigePfadzeilen
  *nach\PfadBeiDrei = *von\PfadBeiDrei
  *nach\HoehenHandHalten = *von\HoehenHandHalten
  *nach\Schonend = *von\Schonend
  *nach\AufOrdnerAblegen = *von\AufOrdnerAblegen
  *nach\Fehlerprotokoll = *von\Fehlerprotokoll
  *nach\Editor = *von\Editor
  *nach\Absender = *von\Absender : *nach\BriefOrdner = *von\BriefOrdner
  *nach\Terminal = *von\Terminal : *nach\TerminalInnen = *von\TerminalInnen : *nach\TerminalStart = *von\TerminalStart
  *nach\ArgsCodex = *von\ArgsCodex
  *nach\ArgsClaude = *von\ArgsClaude
  *nach\ArgsAgy = *von\ArgsAgy : *nach\ArgsOpencode = *von\ArgsOpencode : *nach\ArgsPi = *von\ArgsPi
  *nach\KiDateien = *von\KiDateien
  *nach\ArchivWieOrdner = *von\ArchivWieOrdner
  *nach\DoppelklickZeigen = *von\DoppelklickZeigen
  *nach\FilmInNC = *von\FilmInNC : *nach\HtmlInNC = *von\HtmlInNC : *nach\ModellInNC = *von\ModellInNC
  *nach\GitAnzeige = *von\GitAnzeige : *nach\OrdnerGroessen = *von\OrdnerGroessen
  *nach\EchteSymbole = *von\EchteSymbole
  *nach\FensterDeutlich = *von\FensterDeutlich
  *nach\VorschauFenster = *von\VorschauFenster
  *nach\KnopfGroesse = *von\KnopfGroesse
  *nach\FilterFeld = *von\FilterFeld : *nach\LeisteAuto = *von\LeisteAuto : *nach\Suche = *von\Suche
  *nach\Werkzeuge = *von\Werkzeuge : *nach\LastAnzeige = *von\LastAnzeige : *nach\UwKnopf = *von\UwKnopf : *nach\SicherGrenze = *von\SicherGrenze
  *nach\ZeigeMittelsteg = *von\ZeigeMittelsteg
  CopyList(*von\KontextFolge(), *nach\KontextFolge()) : CopyList(*von\KontextAus(), *nach\KontextAus())
  *nach\InternetCookies = *von\InternetCookies : *nach\InternetFenster = *von\InternetFenster : CopyList(*von\Webseiten(), *nach\Webseiten())
  *nach\FensterAnzahl = *von\FensterAnzahl
  *nach\ZeigeSpaltenkoepfe = *von\ZeigeSpaltenkoepfe
  *nach\ZeigeSeitenleiste = *von\ZeigeSeitenleiste
  *nach\SeitenleisteSchrift = *von\SeitenleisteSchrift
  *nach\FilterModus = *von\FilterModus
  *nach\HoehenAnpassen = *von\HoehenAnpassen
  *nach\ZeigeFusszeilen = *von\ZeigeFusszeilen
  *nach\FreiAnzeige = *von\FreiAnzeige
  *nach\PfadImTitel = *von\PfadImTitel
  *nach\ZeigeArt = *von\ZeigeArt
  *nach\ZeigeGroesse = *von\ZeigeGroesse
  *nach\ZeigeDatum = *von\ZeigeDatum
  *nach\AutoAnordnung = *von\AutoAnordnung
EndProcedure

; Vergleicht genau die Dialogfelder: #True, sobald sich mindestens ein Wert unterscheidet.
Procedure.i EinstDialogGeaendert(*a.Einstellungen, *b.Einstellungen)
  If *a\Thema <> *b\Thema : ProcedureReturn #True : EndIf
  If *a\SchriftName <> *b\SchriftName : ProcedureReturn #True : EndIf
  If *a\SchriftGroesse <> *b\SchriftGroesse : ProcedureReturn #True : EndIf
  If Bool(*a\OrdnerFett <> 0) <> Bool(*b\OrdnerFett <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\DateienFett <> 0) <> Bool(*b\DateienFett <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\Bequem <> 0) <> Bool(*b\Bequem <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\Kompakt <> 0) <> Bool(*b\Kompakt <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\OrdnerHervorheben <> 0) <> Bool(*b\OrdnerHervorheben <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\ZeigePfadzeilen <> 0) <> Bool(*b\ZeigePfadzeilen <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\PfadBeiDrei <> 0) <> Bool(*b\PfadBeiDrei <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\HoehenHandHalten <> 0) <> Bool(*b\HoehenHandHalten <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\Schonend <> 0) <> Bool(*b\Schonend <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\AufOrdnerAblegen <> 0) <> Bool(*b\AufOrdnerAblegen <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\Fehlerprotokoll <> 0) <> Bool(*b\Fehlerprotokoll <> 0) : ProcedureReturn #True : EndIf
  If *a\Editor <> *b\Editor Or *a\Absender <> *b\Absender Or *a\BriefOrdner <> *b\BriefOrdner : ProcedureReturn #True : EndIf
  If *a\Terminal <> *b\Terminal Or Bool(*a\TerminalInnen <> 0) <> Bool(*b\TerminalInnen <> 0) Or *a\TerminalStart <> *b\TerminalStart : ProcedureReturn #True : EndIf
  If *a\ArgsCodex <> *b\ArgsCodex : ProcedureReturn #True : EndIf
  If *a\ArgsClaude <> *b\ArgsClaude : ProcedureReturn #True : EndIf
  If *a\ArgsAgy <> *b\ArgsAgy Or *a\ArgsOpencode <> *b\ArgsOpencode Or *a\ArgsPi <> *b\ArgsPi : ProcedureReturn #True : EndIf
  If Bool(*a\KiDateien <> 0) <> Bool(*b\KiDateien <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\DoppelklickZeigen <> 0) <> Bool(*b\DoppelklickZeigen <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\FilmInNC <> 0) <> Bool(*b\FilmInNC <> 0) Or Bool(*a\HtmlInNC <> 0) <> Bool(*b\HtmlInNC <> 0) Or Bool(*a\ModellInNC <> 0) <> Bool(*b\ModellInNC <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\ArchivWieOrdner <> 0) <> Bool(*b\ArchivWieOrdner <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\GitAnzeige <> 0) <> Bool(*b\GitAnzeige <> 0) Or Bool(*a\OrdnerGroessen <> 0) <> Bool(*b\OrdnerGroessen <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\EchteSymbole <> 0) <> Bool(*b\EchteSymbole <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\FensterDeutlich <> 0) <> Bool(*b\FensterDeutlich <> 0) : ProcedureReturn #True : EndIf
  If *a\VorschauFenster <> *b\VorschauFenster : ProcedureReturn #True : EndIf
  If *a\KnopfGroesse <> *b\KnopfGroesse : ProcedureReturn #True : EndIf
  If Bool(*a\FilterFeld <> 0) <> Bool(*b\FilterFeld <> 0) Or Bool(*a\LeisteAuto <> 0) <> Bool(*b\LeisteAuto <> 0) Or Bool(*a\Suche <> 0) <> Bool(*b\Suche <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\ZeigeMittelsteg <> 0) <> Bool(*b\ZeigeMittelsteg <> 0) : ProcedureReturn #True : EndIf
  If *a\SicherGrenze <> *b\SicherGrenze : ProcedureReturn #True : EndIf
  If Not EinstTexteGleich(*a\KontextFolge(), *b\KontextFolge()) Or Not EinstTexteGleich(*a\KontextAus(), *b\KontextAus()) : ProcedureReturn #True : EndIf
  If Bool(*a\InternetFenster <> 0) <> Bool(*b\InternetFenster <> 0) Or Bool(*a\InternetCookies <> 0) <> Bool(*b\InternetCookies <> 0) Or Not EinstSeitenGleich(*a, *b) : ProcedureReturn #True : EndIf
  If Bool(*a\UwKnopf <> 0) <> Bool(*b\UwKnopf <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\Werkzeuge <> 0) <> Bool(*b\Werkzeuge <> 0) Or Bool(*a\LastAnzeige <> 0) <> Bool(*b\LastAnzeige <> 0) : ProcedureReturn #True : EndIf
  If *a\FensterAnzahl <> *b\FensterAnzahl : ProcedureReturn #True : EndIf
  If Bool(*a\ZeigeSpaltenkoepfe <> 0) <> Bool(*b\ZeigeSpaltenkoepfe <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\ZeigeSeitenleiste <> 0) <> Bool(*b\ZeigeSeitenleiste <> 0) : ProcedureReturn #True : EndIf
  If *a\SeitenleisteSchrift <> *b\SeitenleisteSchrift : ProcedureReturn #True : EndIf
  If *a\FilterModus <> *b\FilterModus : ProcedureReturn #True : EndIf
  If Bool(*a\HoehenAnpassen <> 0) <> Bool(*b\HoehenAnpassen <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\ZeigeFusszeilen <> 0) <> Bool(*b\ZeigeFusszeilen <> 0) : ProcedureReturn #True : EndIf
  If *a\FreiAnzeige <> *b\FreiAnzeige : ProcedureReturn #True : EndIf
  If Bool(*a\PfadImTitel <> 0) <> Bool(*b\PfadImTitel <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\ZeigeArt <> 0) <> Bool(*b\ZeigeArt <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\ZeigeGroesse <> 0) <> Bool(*b\ZeigeGroesse <> 0) : ProcedureReturn #True : EndIf
  If Bool(*a\ZeigeDatum <> 0) <> Bool(*b\ZeigeDatum <> 0) : ProcedureReturn #True : EndIf
  If *a\AutoAnordnung <> *b\AutoAnordnung : ProcedureReturn #True : EndIf
  ProcedureReturn #False
EndProcedure

; Eigene modale Rückfrage über #D_Fenster (ohne #D_Fenster zu überschreiben):
; Rückgabe: 1 = Speichern, 2 = Verwerfen, 0 = Weiter bearbeiten.
Procedure.i EinstUngespeichertFragen()
  Protected w = 470, h = 148, ev, antwort = 0
  OpenWindow(#EI_FrageFenster, 0, 0, w, h, "SimpliNC PB — Ungespeicherte Änderungen", #PB_Window_SystemMenu | #PB_Window_WindowCentered, WindowID(#D_Fenster))
  DialogInsBild(#EI_FrageFenster, #D_Fenster, h)
  DisableWindow(#D_Fenster, #True)
  TextGadget(#EI_FrageText, 18, 18, w - 36, 72, "Du hast Änderungen an den Einstellungen vorgenommen, die noch nicht gespeichert wurden." + #LF$ + #LF$ + "Möchtest du die Änderungen speichern oder verwerfen?")
  ButtonGadget(#EI_FrageWeiter, 18, h - 44, 152, 28, "Weiter bearbeiten")
  ButtonGadget(#EI_FrageVerwerfen, w - 18 - 104 - 10 - 104, h - 44, 104, 28, "Verwerfen")
  ButtonGadget(#EI_FrageSpeichern, w - 18 - 104, h - 44, 104, 28, "Speichern", #PB_Button_Default)
  AddKeyboardShortcut(#EI_FrageFenster, #PB_Shortcut_Return, 11)
  AddKeyboardShortcut(#EI_FrageFenster, #PB_Shortcut_Escape, 12)
  SetActiveGadget(#EI_FrageSpeichern)
  Repeat
    ev = WaitWindowEvent()
    If EventWindow() = #EI_FrageFenster
      Select ev
        Case #PB_Event_CloseWindow : antwort = 0 : Break
        Case #PB_Event_Gadget
          Select EventGadget()
            Case #EI_FrageSpeichern : antwort = 1 : Break
            Case #EI_FrageVerwerfen : antwort = 2 : Break
            Case #EI_FrageWeiter    : antwort = 0 : Break
          EndSelect
        Case #PB_Event_Menu
          If EventMenu() = 11 : antwort = 1 : Break : EndIf
          If EventMenu() = 12 : antwort = 0 : Break : EndIf
      EndSelect
    ElseIf DialogNebenbei And ev <> #PB_Event_CloseWindow
      DialogNebenbei(ev)
    EndIf
  ForEver
  DisableWindow(#D_Fenster, #False)
  CloseWindow(#EI_FrageFenster)
  SetActiveWindow(#D_Fenster)
  ProcedureReturn antwort
EndProcedure

; Zugriff auf Ordner (macOS): Die Antworten verwaltet das System, die App kann sie nur vergessen lassen.
#EinstZugriffe$ = "SystemPolicyDesktopFolder|SystemPolicyDocumentsFolder|SystemPolicyDownloadsFolder|SystemPolicyRemovableVolumes|SystemPolicyNetworkVolumes"
; Rückgabe: Anzahl der zurückgesetzten Arten
Procedure.i EinstZugriffeVergessen(kennung.s)
  Protected i, p, n
  If kennung = "" Or FindString(kennung, " ") : ProcedureReturn 0 : EndIf                ; ohne Kennung träfe der Befehl alle Programme
  For i = 1 To 5
    p = RunProgram("/usr/bin/tccutil", "reset " + StringField(#EinstZugriffe$, i, "|") + " " + kennung, "", #PB_Program_Open | #PB_Program_Hide)
    If p : WaitProgram(p, 3000) : If Not ProgramRunning(p) And ProgramExitCode(p) = 0 : n + 1 : EndIf : CloseProgram(p) : EndIf
  Next
  ProcedureReturn n
EndProcedure

Procedure EinstZugriff(zeigen.i)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected b, kennung.s
    If zeigen : RunProgram("/usr/bin/open", "x-apple.systempreferences:com.apple.preference.security?Privacy_FilesAndFolders", "") : ProcedureReturn : EndIf
    b = CocoaMessage(0, CocoaMessage(0, 0, "NSBundle mainBundle"), "bundleIdentifier")
    If b : kennung = PeekS(CocoaMessage(0, b, "UTF8String"), -1, #PB_UTF8) : EndIf
    If MessageRequester("Neu fragen lassen?", "SimpliNC PB verliert den Zugriff auf Schreibtisch, Dokumente, Downloads, Wechseldatenträger und Netzlaufwerke." + #LF$ + #LF$ + "Beim nächsten Öffnen fragt macOS wieder. Beende die App danach und starte sie neu.", #PB_MessageRequester_YesNo | #PB_MessageRequester_Warning) <> #PB_MessageRequester_Yes : ProcedureReturn : EndIf
    If EinstZugriffeVergessen(kennung) = 0
      MessageRequester("Zugriff auf Ordner", "macOS hat das nicht angenommen. In den Systemeinstellungen kannst du es von Hand ändern: Datenschutz → Dateien und Ordner.", #PB_MessageRequester_Error)
    EndIf
  CompilerEndIf
EndProcedure

; --- der Dialog ---------------------------------------------------------------------------------------------------------

; Zeigt den Einstellungsdialog (modal, mit Live-Vorschau über EinstLiveHandler und Rückfrage bei ungespeicherten
; Änderungen). Rückgabe #True = gespeichert (die Dialogfelder sind in *e übernommen), #False = verworfen/abgebrochen
; (*e unverändert). Ob sich „Bei schmalem Fenster …“ geändert hat, vergleicht der Aufrufer (E-04).
Procedure.i EinstDialog(*e.Einstellungen)
  Protected k.Einstellungen, altKopie.Einstellungen, startStand.Einstellungen, letzteVorschau.Einstellungen
  Protected datei.s, g, wahl, ergebnis = #False, seite, iw, ih, chrome, panelH, hoehenMax, winH
  Protected sicht.AnoRahmen, hoch, platz = 780, rollen, oben, Dim rolle.i(#EinstReiterKontext)
  Protected Dim seitenH.i(#EinstReiterKontext)
  CopyStructure(*e, @altKopie, Einstellungen)
  CopyStructure(*e, @k, Einstellungen)
  ED_SchriftenGeladen = #False

  If MacSchirm(DialogHaupt, @sicht, @hoch) <> "" : platz = sicht\H - 20 : EndIf     ; der Monitor, auf dem das Programm liegt
  If GetEnvironmentVariable("SIMPLINC_PB_PROBE_PLATZ") <> "" : platz = Val(GetEnvironmentVariable("SIMPLINC_PB_PROBE_PLATZ")) : EndIf
  rollen = Bool(platz < 830)                                 ; niedriger Bildschirm: Die Reiter rollen, statt unten abgeschnitten zu sein
  DialogOeffnen("SimpliNC PB — Einstellungen", #ED_FensterB, 700)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Return, 1)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Escape, 2)
  ED_Mess = TextGadget(#PB_Any, -3000, -3000, 20, 20, "")          ; Messgadget außerhalb des sichtbaren Bereichs
  oben = 16 + RlNeu(#EI_Kopf, 18, 16, #ED_FensterB - 36, #EinstReiter$, #EinstReiterJeReihe) + 2
  PanelGadget(#EI_Reiter, 4, oben, #ED_FensterB - 8, 640)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    CocoaMessage(0, GadgetID(#EI_Reiter), "setTabViewType:", 6)                         ; NSNoTabsNoBorder
  CompilerElse
    LinReiterOhneLeiste(GadgetID(#EI_Reiter), 0) : LinReiterOhneRand(GadgetID(#EI_Reiter), 0)
  CompilerEndIf

  For seite = 0 To #EinstReiterKontext
    AddGadgetItem(#EI_Reiter, -1, StringField(#EinstReiter$, seite + 1, "|"))
    iw = GetGadgetAttribute(#EI_Reiter, #PB_Panel_ItemWidth)
    ih = GetGadgetAttribute(#EI_Reiter, #PB_Panel_ItemHeight)
    ED_x = 14 : ED_b = iw - 28 - 4 * rollen : ED_Y = 14
    If rollen : rolle(seite) = ScrollAreaGadget(#PB_Any, 0, 0, iw, ih, iw - 18, 2000, 30, #PB_ScrollArea_BorderLess) : EndIf
    Select seite
      Case 0 : EinstSeiteDarstellung(@k)
      Case 1 : EinstSeiteFenster(@k)
      Case 2 : EinstSeiteListe(@k)
      Case 3 : EinstSeiteLeiste(@k)
      Case 4 : EinstSeiteKopieren(@k)
      Case #EinstReiterInternet : EinstSeiteInternet(@k)
      Case 6 : EinstSeiteLeistung(@k)
      Case 7 : EinstSeiteProgramme(@k)
      Case #EinstReiterKontext : EinstSeiteKontext(@k)
    EndSelect
    seitenH(seite) = ED_Y + 2
    If rollen : CloseGadgetList() : EndIf
  Next
  chrome = 640 - ih
  CloseGadgetList()
  FreeGadget(ED_Mess) : ED_Mess = 0

  ; Fensterhöhe = höchster fester Reiter (wie im Original, das keine feste Höhe hat), begrenzt auf den Bildschirm
  hoehenMax = 0
  For seite = 0 To #EinstReiterKontext
    If seitenH(seite) > hoehenMax : hoehenMax = seitenH(seite) : EndIf
  Next
  panelH = hoehenMax + chrome
  If GetEnvironmentVariable("SIMPLINC_PB_PROBE_HOEHEN") <> "" : For seite = 0 To #EinstReiterKontext : PrintN("Reiter " + Str(seite) + ": " + Str(seitenH(seite))) : Next : PrintN("Fenster " + Str(oben + panelH + 56) + ", Seite " + Str(iw) + " x " + Str(ih)) : EndIf
  winH = oben + panelH + 12 + 28 + 16
  If winH > platz : winH = platz : panelH = winH - oben - 12 - 28 - 16 : EndIf
  ResizeGadget(#EI_Reiter, #PB_Ignore, #PB_Ignore, #PB_Ignore, panelH)
  For seite = 0 To (#EinstReiterKontext + 1) * rollen - 1
    ResizeGadget(rolle(seite), #PB_Ignore, #PB_Ignore, #PB_Ignore, panelH - chrome) : SetGadgetAttribute(rolle(seite), #PB_ScrollArea_InnerHeight, MaxI(seitenH(seite), panelH - chrome - 4))
  Next
  DialogInsBild(#D_Fenster, DialogHaupt, winH)

  ButtonGadget(#EI_Abbrechen, #ED_FensterB - 226, oben + panelH + 12, 100, 28, "Abbrechen")
  ButtonGadget(#EI_Speichern, #ED_FensterB - 118, oben + panelH + 12, 100, 28, "Speichern", #PB_Button_Default)
  SetActiveGadget(#EI_Speichern)
  If EinstStartReiter : EinstReiterZeigen(EinstStartReiter) : If EinstStartReiter = #EinstReiterInternet : SetActiveGadget(#EI_Web1Adresse) : EndIf : EinstStartReiter = 0 : EndIf
  EinstVorschauZeichnen()

  ; Ausgangsstand aus den vorbelegten Gadgets lesen (damit Altwerte wie „hell“ nicht als ungespeichert gelten)
  CopyStructure(*e, @startStand, Einstellungen)
  EinstDialogLesen(@startStand)
  CopyStructure(@startStand, @letzteVorschau, Einstellungen)

  Repeat
    g = DialogWarten()
    Select g
      Case #EI_Kopf
        seite = RlEreignis(#EI_Kopf, #D_Fenster) : If seite >= 0 : EinstReiterZeigen(seite) : EndIf
      Case -1, #EI_Abbrechen
        EinstDialogLesen(@k)
        If EinstDialogGeaendert(@startStand, @k)
          wahl = EinstUngespeichertFragen()
          If wahl = 1 : If Not EinstSeitenPruefen() : Continue : EndIf : ergebnis = #True : Break : EndIf
          If wahl = 2 : ergebnis = #False : Break : EndIf
        Else
          ergebnis = #False : Break
        EndIf
      Case #EI_Speichern, #D_Ok
        If Not EinstSeitenPruefen() : Continue : EndIf
        ergebnis = #True : Break
      Case #EI_Thema, #EI_SchriftName, #EI_SchriftGroesse, #EI_OrdnerFett, #EI_DateienFett
        EinstVorschauZeichnen()
      Case #EI_SystemSchrift
        If GetGadgetState(#EI_SystemSchrift) = 0
          EinstSchriftenNachladen(EinstSystemSchrift())
        EndIf
        DisableGadget(#EI_SchriftName, Bool(GetGadgetState(#EI_SystemSchrift) <> 0))
        EinstVorschauZeichnen()
      Case #EI_SchriftReset
        EinstSchriftZuruecksetzen()
        EinstVorschauZeichnen()
      Case #EI_HoehenAnpassen : DisableGadget(#EI_HoehenHand, Bool(GetGadgetState(#EI_HoehenAnpassen) = 0))
      Case #EI_Fusszeilen : DisableGadget(#EI_Frei, Bool(GetGadgetState(#EI_Fusszeilen) <> 0))
      Case #EI_EditorWahl
        datei = OpenFileRequester("Texteditor auswählen", IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "/Applications/", "/usr/bin/"), "", 0)
        If datei <> "" : SetGadgetText(#EI_Editor, datei) : EndIf
      Case #EI_TeHinweis : SetGadgetText(#EI_TeHinweis, EinstTeText())      ; Antwort von EinstAnmeldungFaden()
      Case #EI_EditorAuto
        SetGadgetText(#EI_Editor, "")
      Case #EI_Absender                                     ; Return macht hier eine neue Zeile, sonst speichert es den Dialog
        If EventType() = #PB_EventType_Focus : RemoveKeyboardShortcut(#D_Fenster, #PB_Shortcut_Return)
        ElseIf EventType() = #PB_EventType_LostFocus : AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Return, 1) : EndIf
      Case #EI_BriefWahl
        datei = GetGadgetText(#EI_BriefOrdner) : If datei = "" : datei = GetUserDirectory(#PB_Directory_Documents) : EndIf
        datei = PathRequester("Briefordner auswählen", datei)
        If datei <> "" : SetGadgetText(#EI_BriefOrdner, PfadNormal(datei)) : EndIf
      Case #EI_BriefStandard
        SetGadgetText(#EI_BriefOrdner, "")
      Case #EI_WebLoeschen : WaDatenLoeschen(EinstOrdner()) : EinstWebGeloescht = #True : SetGadgetText(#EI_WebLoeschen, "Gelöscht") : DisableGadget(#EI_WebLoeschen, #True)
      Case #EI_KoHoch To #EI_KoWerk : EinstKoKnopf(g)
      Case -4 : If EinstKoVon >= 0 : EinstKoSchieben(EinstKoVon, EinstKoZiel()) : EinstKoVon = -1 : g = #EI_KoListe : EndIf
      Case #EI_KoListe : If EventType() = #PB_EventType_DragStart : EinstKoVon = GetGadgetState(#EI_KoListe) : DragPrivate(#EI_KoListe, #PB_Drag_Move) : EndIf
      Case #EI_ZugriffZeigen : EinstZugriff(#True)
      Case #EI_ZugriffWeg : EinstZugriff(#False)
    EndSelect
    If g >= #EI_Thema And g <> #EI_Vorschau And g <> #EI_Abbrechen And g <> #EI_Speichern And g <> #D_Ok
      EinstDialogLesen(@k)
      If EinstDialogGeaendert(@letzteVorschau, @k)
        CopyStructure(@k, @letzteVorschau, Einstellungen)
        Select g                                                  ; Texte ändern am Hauptfenster nichts: nicht bei jedem Buchstaben alles neu aufbauen
          Case #EI_Absender, #EI_Editor, #EI_EditorWahl, #EI_EditorAuto, #EI_TeHinweis, #EI_ArgsCodex, #EI_ArgsClaude, #EI_ArgsAgy, #EI_ArgsOpencode, #EI_ArgsPi, #EI_KiDateien, #EI_BriefOrdner, #EI_BriefWahl, #EI_BriefStandard, #EI_Web1Name To #EI_KoWerk
          Default : If EinstLiveHandler : EinstLiveHandler(@k) : RlMalen() : EndIf              ; Farbschema kann gewechselt haben
        EndSelect
        SetWindowTitle(#D_Fenster, IIfS(Bool(EinstDialogGeaendert(@startStand, @k)), "SimpliNC PB — Einstellungen (ungespeichert)", "SimpliNC PB — Einstellungen"))
      EndIf
    EndIf
  ForEver

  If ergebnis
    EinstDialogLesen(@k)
    ForEach k\Webseiten() : k\Webseiten()\Adresse = SeAdresse(k\Webseiten()\Adresse) : Next
    EinstDialogUebernehmen(@k, *e)
  Else
    EinstDialogUebernehmen(@altKopie, *e)
    If EinstLiveHandler And EinstDialogGeaendert(@startStand, @letzteVorschau)
      EinstLiveHandler(@altKopie)
    EndIf
  EndIf
  DialogSchliessen()
  ProcedureReturn ergebnis
EndProcedure
