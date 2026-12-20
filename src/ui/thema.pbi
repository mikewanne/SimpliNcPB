; thema.pbi – Farben Hell/Dunkel (nach dem SimpliNC-Bildschirmfoto), System-Erkennung, Schriften (Claude, 20.12.2026)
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
  Gruppe.i                 ; Gruppentitel in der Seitenleiste
  Auswahl.i                ; gewählter Ort in der Seitenleiste
  Fehler.i
  Rollbalken.i
EndStructure

Global Farbe.Farben
Global ThemaDunkel.i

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
    Protected t.s = LCase(GetEnvironmentVariable("GTK_THEME"))
    ProcedureReturn Bool(FindString(t, "dark") > 0)
  CompilerEndIf
EndProcedure

; Schaltet das ganze Programm (auch fertige Gadgets und Dialoge) auf Hell/Dunkel bzw. System.
Procedure ThemaAppDarstellung(modus.s)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected app = CocoaMessage(0, 0, "NSApplication sharedApplication"), aussehen = 0
    Select modus
      Case "hell"   : aussehen = CocoaMessage(0, 0, "NSAppearance appearanceNamed:$", @"NSAppearanceNameAqua")
      Case "dunkel" : aussehen = CocoaMessage(0, 0, "NSAppearance appearanceNamed:$", @"NSAppearanceNameDarkAqua")
    EndSelect
    CocoaMessage(0, app, "setAppearance:", aussehen)       ; 0 = dem System folgen
  CompilerEndIf
EndProcedure

Procedure ThemaSetzen(modus.s)
  Select modus
    Case "hell"   : ThemaDunkel = #False
    Case "dunkel" : ThemaDunkel = #True
    Default       : ThemaDunkel = ThemaSystemDunkel()
  EndSelect
  ThemaAppDarstellung(modus)
  If ThemaDunkel
    Farbe\Fenster      = RGB(22, 26, 34)
    Farbe\Liste        = RGB(15, 20, 29)
    Farbe\ListeInaktiv = RGB(20, 24, 31)
    Farbe\Trenner      = RGB(30, 36, 48)
    Farbe\Text         = RGB(226, 231, 239)
    Farbe\TextGedimmt  = RGB(142, 152, 168)
    Farbe\Ordner       = RGB(78, 205, 196)
    Farbe\Cursor       = RGB(27, 90, 178)
    Farbe\CursorText   = RGB(255, 255, 255)
    Farbe\Markiert     = RGB(178, 110, 18)
    Farbe\MarkiertText = RGB(255, 246, 228)
    Farbe\Rahmen       = RGB(74, 144, 226)
    Farbe\Kopf         = RGB(23, 28, 37)
    Farbe\KopfText     = RGB(140, 150, 166)
    Farbe\PfadAktiv    = RGB(27, 41, 64)
    Farbe\PfadInaktiv  = RGB(24, 28, 36)
    Farbe\Leiste       = RGB(26, 30, 38)
    Farbe\Gruppe       = RGB(130, 142, 162)
    Farbe\Auswahl      = RGB(40, 52, 72)
    Farbe\Fehler       = RGB(240, 120, 110)
    Farbe\Rollbalken   = RGB(70, 78, 94)
  Else
    Farbe\Fenster      = RGB(236, 238, 242)
    Farbe\Liste        = RGB(255, 255, 255)
    Farbe\ListeInaktiv = RGB(246, 247, 249)
    Farbe\Trenner      = RGB(230, 233, 238)
    Farbe\Text         = RGB(28, 32, 38)
    Farbe\TextGedimmt  = RGB(110, 118, 130)
    Farbe\Ordner       = RGB(0, 122, 128)
    Farbe\Cursor       = RGB(42, 110, 210)
    Farbe\CursorText   = RGB(255, 255, 255)
    Farbe\Markiert     = RGB(255, 205, 120)
    Farbe\MarkiertText = RGB(60, 36, 0)
    Farbe\Rahmen       = RGB(52, 120, 220)
    Farbe\Kopf         = RGB(244, 245, 248)
    Farbe\KopfText     = RGB(100, 108, 120)
    Farbe\PfadAktiv    = RGB(222, 233, 250)
    Farbe\PfadInaktiv  = RGB(240, 241, 244)
    Farbe\Leiste       = RGB(242, 243, 246)
    Farbe\Gruppe       = RGB(120, 128, 140)
    Farbe\Auswahl      = RGB(214, 226, 246)
    Farbe\Fehler       = RGB(190, 40, 30)
    Farbe\Rollbalken   = RGB(190, 196, 206)
  EndIf
EndProcedure

; --- Schriften ---------------------------------------------------------------------------------------------------------
Global SchriftNormal.i, SchriftFett.i, SchriftKlein.i
Global SchriftPunkte.i = 13

; Lädt die Schriften. Leerer Name = Systemschrift (macOS: „.AppleSystemUIFont“ über LoadFont nicht ladbar, darum
; Helvetica Neue als Ersatz; LoadFont meldet auch bei fehlender Schrift Erfolg – FALLSTRICKE –, darum feste Wahl).
Procedure ThemaSchriften(name.s, punkte.i)
  If punkte <= 0 : punkte = 13 : EndIf
  If name = ""
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
      name = "Helvetica Neue"
    CompilerElse
      name = "Sans"
    CompilerEndIf
  EndIf
  SchriftPunkte = punkte
  If SchriftNormal : FreeFont(SchriftNormal) : EndIf
  If SchriftFett : FreeFont(SchriftFett) : EndIf
  If SchriftKlein : FreeFont(SchriftKlein) : EndIf
  SchriftNormal = LoadFont(#PB_Any, name, punkte)
  SchriftFett = LoadFont(#PB_Any, name, punkte, #PB_Font_Bold)
  SchriftKlein = LoadFont(#PB_Any, name, MaxI(9, punkte - 2))
EndProcedure
