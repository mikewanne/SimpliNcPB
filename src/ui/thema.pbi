; thema.pbi – Farbschemata des Originals (system, light, dark, gruvbox, tokyo-night, dracula), System-Erkennung, Schriften
; Claude, 20.12.2026. Farbwerte exakt aus SimpliNC ui/appearance.py (FUNKTIONSLISTE D-21). Alte Werte „hell“/„dunkel“ = light/dark.
EnableExplicit

Structure Farben
  Fenster.i
  Liste.i
  ListeInaktiv.i
  Trenner.i
  Text.i
  TextGedimmt.i
  Ordner.i
  Cursor.i
  CursorText.i
  Markiert.i
  MarkiertText.i
  Rahmen.i                 ; aktive Seite
  Kopf.i                   ; Spaltenkopf
  KopfText.i
  PfadAktiv.i
  PfadInaktiv.i
  Leiste.i                 ; Seitenleiste
  Werkzeug.i               ; dieselbe Fläche, solange dort Werkzeuge oder Briefe stehen: sichtbar anders als die Ordner
  WerkzeugKopf.i
  WerkzeugGruppe.i         ; Gruppentitel darauf
  Gruppe.i                 ; Gruppentitel in der Seitenleiste
  Auswahl.i                ; gewählter Ort in der Seitenleiste
  Fehler.i
  Rollbalken.i
  ; --- ergänzt: Schlüssel des Originals (ui/appearance.py) für Vorschau und spätere Oberfläche ---
  Flaeche.i                ; surface: Panel-, Leisten-, Reiter-, Vorschaufläche
  Wechsel.i                ; alternate: wechselnde Zeile (aktiv)
  WechselInaktiv.i         ; inactive_alt
  Feld.i                   ; field: Eingabefelder
  Linie.i                  ; border: Rahmen und Trennlinien
  Datei.i                  ; file: Dateinamen
  Akzent.i                 ; accent
  Hover.i                  ; hover
  Gefahr.i                 ; danger
  Erfolg.i                 ; success
  Info.i                   ; info: Zähler, Größe in der Vorschau
  Funktion.i               ; function: Funktionsknöpfe
  KopfAktiv.i              ; active_head: Kopfzeile des aktiven Panels
  Gitter.i                 ; grid
  ; --- Kopfzeile der Dateifenster, nur mit ThemaDeutlich benutzt ---
  BandAktiv.i
  BandAktivText.i          ; Ordnername
  BandAktivPfad.i          ; Rest des Pfads
  BandInaktiv.i
  BandInaktivText.i
  BandInaktivPfad.i
  MarkiertRGBA.i           ; Markierung wie Original: RGBA(245,158,11,215), Text #1a1206 (in allen Schemata gleich)
EndStructure

Global Farbe.Farben
; Rechtsklick-Menüs: Unter Linux (GTK) schließt das Loslassen ein Menü wieder, das beim Drücken aufging (gemessen 23.12.2026, ab 0,03 s Druck).
; Dort öffnen sie deshalb erst beim Loslassen, auf dem Mac wie üblich beim Drücken.
CompilerIf #PB_Compiler_OS = #PB_OS_Linux
  #MenueKlick = #PB_EventType_RightButtonUp
CompilerElse
  #MenueKlick = #PB_EventType_RightButtonDown
CompilerEndIf

Global ThemaDunkel.i
Global ThemaDeutlich.i     ; Barrierefreiheit: Dateifenster deutlich voneinander abheben (Einst\FensterDeutlich)

CompilerIf #PB_Compiler_OS = #PB_OS_Linux
  ImportC "-lgtk-3"
    ThemaGtkEinst.i() As "gtk_settings_get_default"
  EndImport
  ImportC "-lgobject-2.0"
    ThemaGtkLesen(*objekt, name.p-ascii, *wert, ende.i) As "g_object_get"
  EndImport
CompilerEndIf

; macOS: Systemeinstellung lesen (Muster aus PRAXIS 3.2, kenmo-pb CocoaHelper). Linux: GTK-Thema-Name.
Procedure.i ThemaSystemDunkel()
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected *stil = CocoaMessage(0, CocoaMessage(0, 0, "NSUserDefaults standardUserDefaults"), "stringForKey:$", @"AppleInterfaceStyle")
    If *stil
      *stil = CocoaMessage(0, *stil, "UTF8String")
      If *stil And FindString(PeekS(*stil, -1, #PB_UTF8), "Dark")
        ProcedureReturn #True
      EndIf
    EndIf
    ProcedureReturn #False
  CompilerElse
    ; Einmal lesen: danach stellt das Programm diese GTK-Werte selbst um (LinThema). Ein Wechsel im System gilt ab dem nächsten Start.
    Static gelesen, dunkel
    Protected t.s, *e, *name, vor.l
    If Not gelesen
      gelesen = #True : t = GetEnvironmentVariable("GTK_THEME") : *e = ThemaGtkEinst()
      If *e
        ThemaGtkLesen(*e, "gtk-application-prefer-dark-theme", @vor, 0)
        If t = "" : ThemaGtkLesen(*e, "gtk-theme-name", @*name, 0) : If *name : t = PeekS(*name, -1, #PB_UTF8) : LinThemaName = t : EndIf : EndIf
      EndIf
      dunkel = Bool(vor Or FindString(LCase(t), "dark"))
    EndIf
    ProcedureReturn dunkel
  CompilerEndIf
EndProcedure

; Farbwert $RRGGBB -> RGB()
Procedure.i ThemaHex(h.i)
  ProcedureReturn RGB((h >> 16) & $FF, (h >> 8) & $FF, h & $FF)
EndProcedure

; Name eines echten Schemas: light, dark, gruvbox, tokyo-night, dracula. „hell“/„dunkel“ gelten als light/dark,
; „system“ und alles Unbekannte folgen dem Modus des Betriebssystems (dunkel -> dark, sonst light).
Procedure.s ThemaAufloesen(modus.s)
  Select LCase(modus)
    Case "light", "hell"   : ProcedureReturn "light"
    Case "dark", "dunkel"  : ProcedureReturn "dark"
    Case "gruvbox", "tokyo-night", "dracula" : ProcedureReturn LCase(modus)
  EndSelect
  ProcedureReturn IIfS(ThemaSystemDunkel(), "dark", "light")
EndProcedure

; #True, wenn der Wert dem Betriebssystem folgt (system oder unbekannt).
Procedure.i ThemaFolgtSystem(modus.s)
  Select LCase(modus)
    Case "light", "hell", "dark", "dunkel", "gruvbox", "tokyo-night", "dracula" : ProcedureReturn #False
  EndSelect
  ProcedureReturn #True
EndProcedure

; Füllt *f mit den Farben des Schemas, ohne die globale Farbe zu ändern (Vorschau im Einstellungsdialog).
Procedure ThemaVorschauFarben(modus.s, *f.Farben)
  Protected name.s = ThemaAufloesen(modus), i, h.l, bl.i, r, g, b
  Dim p.i(22)
  Select name
    Case "dark"        : Restore ThemaDaten_dark
    Case "gruvbox"     : Restore ThemaDaten_gruvbox
    Case "tokyo-night" : Restore ThemaDaten_tokyo
    Case "dracula"     : Restore ThemaDaten_dracula
    Default            : Restore ThemaDaten_light
  EndSelect
  For i = 0 To 22
    Read.l h
    p(i) = ThemaHex(h)
  Next
  ; p: 0 bg, 1 surface, 2 alternate, 3 field, 4 border, 5 text, 6 file, 7 folder, 8 muted, 9 accent, 10 select, 11 hover,
  ; 12 danger, 13 success, 14 mark, 15 mark_text, 16 active_head, 17 inactive, 18 inactive_alt, 19 grid,
  ; 20 row_separator, 21 info, 22 function
  *f\Fenster        = p(0)
  *f\Liste          = p(1)
  *f\ListeInaktiv   = p(17)
  *f\Trenner        = p(20)
  *f\Text           = p(5)
  *f\TextGedimmt    = p(8)
  *f\Ordner         = p(7)
  *f\Cursor         = p(10)
  *f\CursorText     = RGB(255, 255, 255)
  *f\MarkiertText   = RGB($1A, $12, $06)
  *f\Rahmen         = p(9)
  *f\Kopf           = p(2)
  *f\KopfText       = p(8)
  *f\PfadAktiv      = p(16)
  *f\PfadInaktiv    = p(17)
  *f\Leiste         = p(1)
  *f\Gruppe         = p(8)
  *f\Auswahl        = p(10)
  *f\Fehler         = p(12)
  *f\Rollbalken     = p(20)
  *f\Flaeche        = p(1)
  *f\Wechsel        = p(2)
  *f\WechselInaktiv = p(18)
  *f\Feld           = p(3)
  *f\Linie          = p(4)
  *f\Datei          = p(6)
  *f\Akzent         = p(9)
  *f\Hover          = p(11)
  *f\Gefahr         = p(12)
  *f\Erfolg         = p(13)
  *f\Info           = p(21)
  *f\Funktion       = p(22)
  *f\KopfAktiv      = p(16)
  *f\Gitter         = p(19)
  *f\MarkiertRGBA   = RGBA(245, 158, 11, 215)
  ; Die Liste zeichnet mit Box() ohne Alphamischung: Markierung = RGBA(245,158,11,215) über der Listenfläche vorgemischt
  bl = *f\Liste
  r = (245 * 215 + Red(bl) * 40) / 255
  g = (158 * 215 + Green(bl) * 40) / 255
  b = (11 * 215 + Blue(bl) * 40) / 255
  *f\Markiert       = RGB(r, g, b)
EndProcedure

; Schaltet das ganze Programm (auch fertige Gadgets und Dialoge) auf Hell/Dunkel bzw. System.
Procedure ThemaAppDarstellung(modus.s)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected app = CocoaMessage(0, 0, "NSApplication sharedApplication"), aussehen = 0
    If Not ThemaFolgtSystem(modus)
      If ThemaAufloesen(modus) = "light"
        aussehen = CocoaMessage(0, 0, "NSAppearance appearanceNamed:$", @"NSAppearanceNameAqua")
      Else
        aussehen = CocoaMessage(0, 0, "NSAppearance appearanceNamed:$", @"NSAppearanceNameDarkAqua")
      EndIf
    EndIf
    CocoaMessage(0, app, "setAppearance:", aussehen)       ; 0 = dem System folgen
  CompilerEndIf
EndProcedure

; Mischt zwei Farben: anteil 0.0 = nur a, 1.0 = nur b.
Procedure.i ThemaMischen(a.i, b.i, anteil.d)
  ProcedureReturn RGB(Int(Red(a) + (Red(b) - Red(a)) * anteil), Int(Green(a) + (Green(b) - Green(a)) * anteil), Int(Blue(a) + (Blue(b) - Blue(a)) * anteil))
EndProcedure

; Dateifenster als Karten: Zwischenraum dunkler, Fenster heller, Kopfzeile als kräftiger Balken. Rechnet nur mit den
; Farben des Schemas und gilt deshalb für alle. Kontraste (WCAG) prüft tests/dialog_probe.pb.
Procedure ThemaAbheben(*f.Farben, dunkel.i)
  Protected weiss = RGB(255, 255, 255), schwarz = RGB(0, 0, 0)
  If dunkel
    *f\Fenster = ThemaMischen(*f\Fenster, schwarz, 0.55)
    *f\ListeInaktiv = *f\Liste
    *f\Liste = ThemaMischen(*f\Liste, weiss, 0.045)
  Else
    *f\Fenster = ThemaMischen(*f\Fenster, schwarz, 0.11)
    *f\ListeInaktiv = ThemaMischen(*f\Liste, *f\ListeInaktiv, 0.4)
  EndIf
  *f\PfadInaktiv = ThemaMischen(*f\ListeInaktiv, *f\Linie, 0.5)          ; Fußzeile
  *f\BandAktiv = ThemaMischen(*f\Cursor, schwarz, 0.14)                   ; etwas dunkler als die Cursorzeile darunter
  *f\BandAktivText = *f\CursorText
  *f\BandAktivPfad = ThemaMischen(*f\BandAktiv, *f\CursorText, 0.88)
  *f\BandInaktiv = ThemaMischen(*f\Linie, *f\TextGedimmt, 0.12)
  *f\BandInaktivText = *f\Text
  *f\BandInaktivPfad = ThemaMischen(*f\TextGedimmt, *f\Text, 0.75)
EndProcedure

Procedure.d ThemaKontrast(a.i, b.i)                       ; nach WCAG, 1 … 21
  Protected i, f, c, k.d, Dim hell.d(1)
  For f = 0 To 1
    For i = 0 To 2
      c = (IIfI(f, b, a) >> (8 * i)) & $FF : k = c / 255.0
      If k <= 0.03928 : k / 12.92 : Else : k = Pow((k + 0.055) / 1.055, 2.4) : EndIf
      Select i : Case 0 : hell(f) + 0.2126 * k : Case 1 : hell(f) + 0.7152 * k : Case 2 : hell(f) + 0.0722 * k : EndSelect
    Next
  Next
  If hell(0) < hell(1) : Swap hell(0), hell(1) : EndIf
  ProcedureReturn (hell(0) + 0.05) / (hell(1) + 0.05)
EndProcedure

; Werkzeugleiste (Mike, 23.12.2026: „dass man sieht, dass sie aktiv sind und nicht die Ordner“): Akzentfarbe des Schemas untergemischt.
; Der Gruppentitel wird so weit zur Textfarbe geschoben, bis er gut lesbar ist (Kontrast 6, die Norm verlangt 4,5).
Procedure ThemaWerkzeuge(*f.Farben)
  Protected i, dunkel = Bool(ThemaKontrast(*f\Leiste, 0) < ThemaKontrast(*f\Leiste, $FFFFFF))
  *f\Werkzeug = ThemaMischen(*f\Leiste, *f\Akzent, IIfI(dunkel, 20, 13) / 100.0)      ; auf dunklem Grund fällt dieselbe Mischung weniger auf
  *f\WerkzeugKopf = ThemaMischen(*f\Leiste, *f\Akzent, IIfI(dunkel, 36, 30) / 100.0)
  *f\WerkzeugGruppe = *f\Gruppe
  For i = 1 To 10
    If ThemaKontrast(*f\WerkzeugGruppe, *f\Werkzeug) >= 6 : Break : EndIf
    *f\WerkzeugGruppe = ThemaMischen(*f\Gruppe, *f\Text, i / 10.0)
  Next
EndProcedure

Procedure ThemaSetzen(modus.s)
  ThemaDunkel = Bool(ThemaAufloesen(modus) <> "light")
  ThemaAppDarstellung(modus)
  ThemaVorschauFarben(modus, @Farbe)
  If ThemaDeutlich : ThemaAbheben(@Farbe, ThemaDunkel) : EndIf
  ThemaWerkzeuge(@Farbe)
EndProcedure

; --- Schriften ---------------------------------------------------------------------------------------------------------
; Schrift\Id geht direkt an DrawingFont(). macOS-Systemschrift (San Francisco) kennt LoadFont nicht („.AppleSystemUIFont“
; ist nicht ladbar), DrawingFont nimmt aber jedes NSFont-Objekt. Mit gleich breiten Ziffern, damit Größen und Daten
; untereinander stehen (geprüft 22.12.2026).
Structure Schrift
  Id.i                     ; für DrawingFont()
  Pb.i                     ; LoadFont-Nummer (0 = Systemschrift)
EndStructure
Global SchriftNormal.Schrift, SchriftFett.Schrift, SchriftKlein.Schrift
Global SchriftPunkte.i = 13

Procedure SchriftFreigeben(*s.Schrift)
  If *s\Pb
    FreeFont(*s\Pb)
  ElseIf *s\Id
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
      CocoaMessage(0, *s\Id, "release")
    CompilerEndIf
  EndIf
  *s\Pb = 0 : *s\Id = 0
EndProcedure

; Leerer Name = Systemschrift. Eine schon geladene Schrift in *s wird ersetzt.
Procedure SchriftLaden(*s.Schrift, name.s, punkte.i, fett.i = #False, kursiv.i = #False)
  SchriftFreigeben(*s)
  If name = ""
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
      Protected groesse.d = punkte, staerke.d = 0.0, schraeg
      If fett : staerke = 0.3 : EndIf                    ; NSFontWeightSemibold
      *s\Id = CocoaMessage(0, 0, "NSFont monospacedDigitSystemFontOfSize:@", @groesse, "weight:@", @staerke)
      If *s\Id And kursiv                                 ; #NSItalicFontMask = 1
        schraeg = CocoaMessage(0, CocoaMessage(0, 0, "NSFontManager sharedFontManager"), "convertFont:", *s\Id, "toHaveTrait:", 1)
        If schraeg : *s\Id = schraeg : EndIf
      EndIf
      If *s\Id : CocoaMessage(0, *s\Id, "retain") : ProcedureReturn : EndIf
      name = "Helvetica Neue"
    CompilerElse
      name = "Sans"
    CompilerEndIf
  EndIf
  *s\Pb = LoadFont(#PB_Any, name, punkte, IIfI(fett, #PB_Font_Bold, 0) | IIfI(kursiv, #PB_Font_Italic, 0))
  If *s\Pb : *s\Id = FontID(*s\Pb) : EndIf
EndProcedure

Procedure ThemaSchriften(name.s, punkte.i)
  If punkte <= 0 : punkte = 13 : EndIf
  SchriftPunkte = punkte
  SchriftLaden(@SchriftNormal, name, punkte)
  SchriftLaden(@SchriftFett, name, punkte, #True)
  SchriftLaden(@SchriftKlein, name, MaxI(9, punkte - 2))
EndProcedure

DataSection
  ; Reihenfolge: bg, surface, alternate, field, border, text, file, folder, muted, accent, select, hover, danger, success, mark, mark_text, active_head, inactive, inactive_alt, grid, row_separator, info, function
  ; (aus ~/Projects/SimpliNC/ui/appearance.py übernommen, nicht von Hand getippt)
  ThemaDaten_light:
  Data.l $eef1f5, $ffffff, $f6f8fb, $ffffff, $d3dbe6, $182434, $304156, $08766f, $52647a, $155aab, $2865b5, $e2edfc
  Data.l $a52835, $137451, $f3bf55, $241802, $dfedfc, $f0f2f5, $eceff3, $e2e6ec, $cdd5e0, $386a70, $dfe8f3
  ThemaDaten_dark:
  Data.l $141820, $1b202b, $1e2430, $151b25, $303949, $e6eaf2, $c9d2e1, $60d4c6, $a3afc2, $79baff, $2865b5, $29374b
  Data.l $f59696, $52c99b, $f59e0b, $241802, $253c57, $161b24, $19202a, $252d3b, $465267, $8cbbba, $253247
  ThemaDaten_gruvbox:
  Data.l $282828, $32302f, $3a3735, $282828, $504945, $ebdbb2, $d5c4a1, $8ec07c, $a89984, $83a598, $3f7478, $3c3836
  Data.l $fb4934, $b8bb26, $fabd2f, $282828, $45403d, $282828, $2e2c2b, $3c3836, $665c54, $bdae93, $3c3836
  ThemaDaten_tokyo:
  Data.l $16161e, $1a1b26, $1f2130, $16161e, $292e42, $c0caf5, $a9b1d6, $7dcfff, $8a91b8, $7aa2f7, $3d59a1, $292e42
  Data.l $f7768e, $9ece6a, $e0af68, $1a1b26, $24283b, $16161e, $1b1c28, $232433, $3b4261, $73daca, $24283b
  ThemaDaten_dracula:
  Data.l $21222c, $282a36, $2d2f3d, $21222c, $44475a, $f8f8f2, $e2e2dc, $8be9fd, $8a94c7, $bd93f9, $6272a4, $343746
  Data.l $ff5555, $50fa7b, $ffb86c, $282a36, $343746, $21222c, $262833, $343746, $44475a, $8be9fd, $343746
EndDataSection
