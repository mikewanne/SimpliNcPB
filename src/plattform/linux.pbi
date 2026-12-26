; linux.pbi – Gegenstück zu mac.pbi (Claude, 22.12.2026; Roadmap P9). Erstmals übersetzt am 22.12.2026 auf Zorin OS 18.2.
; Enthält nur, was das Hauptprogramm auf jedem System ruft. Was macOS-Feinschliff ist, tut hier nichts.
; Menüpunkte des App-Menüs kennt PureBasic nur auf macOS (Linux: „Constant not found“)
CompilerIf Not Defined(PB_Menu_Preferences, #PB_Constant)
  #PB_Menu_Preferences = 60001
  #PB_Menu_About = 60002
  #PB_Menu_Quit = 60003
CompilerEndIf
Prototype.i MacRadProto(view.i, delta.d, genau.i)
Global MacDragAktiv.i, MacDragNurIntern.i
Global MacRadX.d, MacRadCmd.i

ImportC "-lgdk-3"
  LinAnzeige.i() As "gdk_display_get_default"
  LinSitz.i(*anzeige) As "gdk_display_get_default_seat"
  LinZeiger.i(*sitz) As "gdk_seat_get_pointer"
  LinWurzel.i() As "gdk_get_default_root_window"
  LinStellung.i(*fenster, *geraet, *x, *y, *maske) As "gdk_window_get_device_position"
EndImport

; --- Aussehen der GTK-Teile (Menüleiste, Eingabefelder, Dialoge) passend zum Farbschema ---
ImportC "-lgtk-3"
  LinGtkEinst.i() As "gtk_settings_get_default"
  LinCssNeu.i() As "gtk_css_provider_new"
  LinCssLaden.i(*css, text.p-utf8, laenge.i, *fehler) As "gtk_css_provider_load_from_data"
  LinCssDazu(*schirm, *css, vorrang.l) As "gtk_style_context_add_provider_for_screen"
  LinFeldLayout.i(*feld) As "gtk_entry_get_layout"
  LinFeldVersatz(*feld, *x, *y) As "gtk_entry_get_layout_offsets"
  LinFeldHinweis(*feld, text.p-utf8) As "gtk_entry_set_placeholder_text"
  LinFeldStelle(*feld, stelle.l) As "gtk_editable_set_position"
  LinFeldStelleLesen.l(*feld) As "gtk_editable_get_position"
  LinReiterOhneLeiste(*reiter, zeigen.l) As "gtk_notebook_set_show_tabs"
  LinReiterOhneRand(*reiter, zeigen.l) As "gtk_notebook_set_show_border"
EndImport
ImportC "-lgdk-3"
  LinSchirm.i() As "gdk_screen_get_default"
EndImport
ImportC "-lgobject-2.0"
  LinObjZahl(*objekt, name.p-ascii, wert.l, ende.i) As "g_object_set"
  LinObjText(*objekt, name.p-ascii, wert.p-utf8, ende.i) As "g_object_set"
EndImport
ImportC "-lpango-1.0"
  LinTextMasse(*layout, *b, *h) As "pango_layout_get_pixel_size"
EndImport

Procedure.s LinCssFarbe(f.i)
  ProcedureReturn "rgb(" + Str(Red(f)) + "," + Str(Green(f)) + "," + Str(Blue(f)) + ")"
EndProcedure

Global LinThemaName.s                                       ; Thema des Systems, bevor wir es umstellen (setzt ThemaSystemDunkel)
Procedure LinThema(dunkel.i, systemDunkel.i, flaeche.i, feld.i, text.i, linie.i, auswahl.i, auswahlText.i)
  Static *css, fremd
  Protected *e = LinGtkEinst(), s.s, f.s = LinCssFarbe(flaeche), t.s = LinCssFarbe(text)
  If *e = 0 : ProcedureReturn : EndIf
  LinObjZahl(*e, "gtk-application-prefer-dark-theme", dunkel, 0)
  If Bool(dunkel) <> Bool(systemDunkel) : LinObjText(*e, "gtk-theme-name", "Adwaita", 0) : fremd = #True   ; Systemthema passt nicht zum gewählten Schema
  ElseIf fremd And LinThemaName <> "" : LinObjText(*e, "gtk-theme-name", LinThemaName, 0) : fremd = #False : EndIf
  If *css = 0
    *css = LinCssNeu() : LinCssDazu(LinSchirm(), *css, 600)
  EndIf
  s = "menubar, menubar > menuitem, menubar > menuitem label { background-image: none; background-color: " + f + "; color: " + t + "; }" + #LF$
  s + "menubar > menuitem:hover, menubar > menuitem:hover label { background-color: " + LinCssFarbe(auswahl) + "; color: " + LinCssFarbe(auswahlText) + "; }" + #LF$
  s + "entry { background-image: none; background-color: " + LinCssFarbe(feld) + "; color: " + t + "; caret-color: " + t + "; border-color: " + LinCssFarbe(linie) + "; }" + #LF$
  s + "entry.flat, entry.flat:focus { border: none; box-shadow: none; outline: none; padding: 0 2px; min-height: 0; }" + #LF$      ; Felder ohne Rand (#PB_String_BorderLess) auch wirklich ohne
  s + "entry selection { background-color: " + LinCssFarbe(auswahl) + "; color: " + LinCssFarbe(auswahlText) + "; }"
  LinCssLaden(*css, s, -1, 0)
EndProcedure

; Ende des Texts in einem Eingabefeld, in Punkten ab dem linken Rand
Procedure.i LinFeldTextEnde(*feld)
  Protected x.l, y.l, b.l, h.l
  LinFeldVersatz(*feld, @x, @y) : LinTextMasse(LinFeldLayout(*feld), @b, @h)
  ProcedureReturn x + b
EndProcedure

Procedure.i MacMausGedrueckt()
  Protected x.l, y.l, maske.l, *a = LinAnzeige()
  If *a = 0 : ProcedureReturn #False : EndIf
  LinStellung(LinWurzel(), LinZeiger(LinSitz(*a)), @x, @y, @maske)
  ProcedureReturn Bool(maske & 256)                          ; GDK_BUTTON1_MASK
EndProcedure

Procedure MacErsterKlickZulassen(gadget.i) : EndProcedure
Procedure MacWiderrufEinhaengen(gadget.i, handler.i) : EndProcedure     ; Strg+Z kommt hier als Taste bei der Liste an
Procedure MacRadEinhaengen(gadget.i, handler.i) : EndProcedure     ; Mausrad läuft über #PB_EventType_MouseWheel
Procedure MacLupeEinhaengen(gadget.i, handler.i) : EndProcedure
Procedure MacEbeneFaerben(view.i, farbe.i) : EndProcedure
Procedure MacGadgetFaerben(gadget.i, farbe.i) : EndProcedure
Procedure MacFensterFaerben(fenster.i, farbe.i) : If IsWindow(fenster) : SetWindowColor(fenster, farbe) : EndIf : EndProcedure
Procedure SysTerminal(ordner.s)
  Protected i, p.s
  For i = 1 To 5                                             ; startet jeweils im angegebenen Arbeitsordner
    p = StringField("x-terminal-emulator|gnome-terminal|konsole|xfce4-terminal|xterm", i, "|")
    If FileSize("/usr/bin/" + p) > 0 : RunProgram("/usr/bin/" + p, "", ordner) : ProcedureReturn : EndIf
  Next
EndProcedure

; Skript in einem neuen Terminalfenster ausführen
Procedure LinTerminalMit(skript.s)
  Protected i, t.s
  For i = 1 To 5
    t = StringField("gnome-terminal --|konsole -e|xfce4-terminal -x|x-terminal-emulator -e|xterm -e", i, "|")
    If FileSize("/usr/bin/" + StringField(t, 1, " ")) > 0 : RunProgram("/usr/bin/" + StringField(t, 1, " "), StringField(t, 2, " ") + " bash " + PfadArg(skript), "") : ProcedureReturn : EndIf
  Next
EndProcedure

Procedure SysTextEditor(pfad.s, programm.s = "")
  RunProgram(IIfS(Bool(programm = ""), "xdg-open", programm), PfadArg(pfad), "")
EndProcedure

Procedure MacAufbau(an.i) : EndProcedure
Procedure.i MacMausFensterY(fenster.i) : ProcedureReturn DesktopMouseY() - WindowY(fenster, #PB_Window_InnerCoordinate) : EndProcedure      ; InnerCoordinate zählt unter Linux schon ab unter der Menüzeile (gemessen)
Procedure.i MacFensterY(fenster.i) : ProcedureReturn WindowY(fenster) : EndProcedure
Procedure MacFensterSetzen(fenster.i, x.i, y.i, b.i = #PB_Ignore, h.i = #PB_Ignore) : ResizeWindow(fenster, x, y, b, h) : EndProcedure
; Unter Linux zieht der Fensterverwalter, das Programm erfährt nicht, wann losgelassen wird: hier rastet die Höhe nicht von selbst ein
Procedure.i MacZieht(fenster.i) : ProcedureReturn #False : EndProcedure
Procedure.i MacKlickNeben(fenster.i) : ProcedureReturn #False : EndProcedure      ; hier genügen die Klicks, die PureBasic meldet
Procedure.i MacZiehKante(fenster.i) : ProcedureReturn 0 : EndProcedure
Procedure.i MacHoehePlatz(fenster.i, kante.i) : ProcedureReturn 100 : EndProcedure
Procedure MacHoeheAendern(fenster.i, kante.i, d.i) : ResizeWindow(fenster, #PB_Ignore, #PB_Ignore, #PB_Ignore, WindowHeight(fenster) + d) : EndProcedure
Procedure.i MacAppAktiv() : ProcedureReturn Bool(GetActiveWindow() >= 0) : EndProcedure
Procedure MacGemeinsam(beginn.i) : EndProcedure
Procedure MacJetztAnzeigen(fenster.i) : EndProcedure

; Bedienelement in der Titelleiste gibt es nur auf macOS (der Fortschritt steht hier im Titeltext)
Structure MacTitelTeil
  Sichtbar.i
EndStructure
Global MacPille.MacTitelTeil, MacLast.MacTitelTeil, MacSicher.MacTitelTeil
Procedure MacTitelleisteEinhaengen(*t.MacTitelTeil, fenster.i, gadget.i, breite.i) : EndProcedure
Procedure.i MacFensterZuSehen(fenster.i) : ProcedureReturn Bool(GetWindowState(fenster) <> #PB_Window_Minimize) : EndProcedure
Procedure MacTitelleisteBreite(*t.MacTitelTeil, gadget.i, breite.i) : EndProcedure
Procedure MacTitelleisteSichtbar(*t.MacTitelTeil, zeigen.i) : EndProcedure
Procedure.i MacFensterFoto(fenster.i, pfad.s) : ProcedureReturn #False : EndProcedure

Procedure.s MacSchirm(fenster.i, *sicht.AnoRahmen, *hoch.Integer)
  Protected i, n = ExamineDesktops(), x = WindowX(fenster) + WindowWidth(fenster) / 2, y = WindowY(fenster) + WindowHeight(fenster) / 2
  For i = 0 To n - 1
    If x >= DesktopX(i) And x < DesktopX(i) + DesktopWidth(i) And y >= DesktopY(i) And y < DesktopY(i) + DesktopHeight(i)
      *sicht\X = DesktopX(i) : *sicht\Y = DesktopY(i) : *sicht\B = DesktopWidth(i) : *sicht\H = DesktopHeight(i) - 60   ; Leisten: Schätzwert
      *hoch\i = Bool(DesktopHeight(i) > DesktopWidth(i))
      ProcedureReturn Str(DesktopX(i)) + "," + Str(DesktopY(i)) + "," + Str(DesktopWidth(i)) + "x" + Str(DesktopHeight(i))
    EndIf
  Next
  ProcedureReturn ""
EndProcedure

Procedure.i MacPunktAufSchirm(x.i, y.i)
  Protected i, n = ExamineDesktops()
  For i = 0 To n - 1
    If x >= DesktopX(i) And x < DesktopX(i) + DesktopWidth(i) And y >= DesktopY(i) And y < DesktopY(i) + DesktopHeight(i) : ProcedureReturn #True : EndIf
  Next
  ProcedureReturn #False
EndProcedure

; --- Vollbild der Ansicht (26.12.2026) --------------------------------------------------------------------------------
ImportC "-lgtk-3"
  LinVollbild(*fenster) As "gtk_window_fullscreen"
  LinGdkFenster.i(*ding) As "gtk_widget_get_window"
EndImport
ImportC "-lgdk-3"
  LinZeigerNeu.i(*anzeige, name.p-ascii) As "gdk_cursor_new_from_name"
  LinZeigerSetzen(*gdkfenster, *zeiger) As "gdk_window_set_cursor"
EndImport
Global LinVollX.i, LinVollY.i, LinVollB.i, LinVollH.i
Procedure MacVollbildMerken(fenster.i)
  Protected i, n = ExamineDesktops(), x = WindowX(fenster) + WindowWidth(fenster) / 2, y = WindowY(fenster) + WindowHeight(fenster) / 2
  LinVollX = DesktopX(0) : LinVollY = DesktopY(0) : LinVollB = DesktopWidth(0) : LinVollH = DesktopHeight(0)
  For i = 0 To n - 1
    If x >= DesktopX(i) And x < DesktopX(i) + DesktopWidth(i) And y >= DesktopY(i) And y < DesktopY(i) + DesktopHeight(i) : LinVollX = DesktopX(i) : LinVollY = DesktopY(i) : LinVollB = DesktopWidth(i) : LinVollH = DesktopHeight(i) : EndIf
  Next
EndProcedure
Procedure.i MacVollbildAuf(fenster.i)                         ; mit #PB_Window_SizeGadget: Fenster fester Größe lassen manche Fensterverwalter nicht ins Vollbild
  If OpenWindow(fenster, LinVollX, LinVollY, LinVollB, LinVollH, "Vollbild", #PB_Window_BorderLess | #PB_Window_SizeGadget) = 0 : ProcedureReturn #False : EndIf
  LinVollbild(WindowID(fenster))
  ProcedureReturn #True
EndProcedure
Procedure MacVollbildZu() : EndProcedure
Procedure.i MacVollbildPasst(fenster.i) : ProcedureReturn #True : EndProcedure      ; darum kümmert sich der Fensterverwalter
Procedure MacZeigerWeg(fenster.i, weg.i, flaeche.i = -1)       ; flaeche: Gadget darin, das seinen eigenen Zeiger hat
  Static *leer
  If Not IsWindow(fenster) : ProcedureReturn : EndIf
  If weg And *leer = 0 : *leer = LinZeigerNeu(LinAnzeige(), "none") : EndIf
  If LinGdkFenster(WindowID(fenster)) : LinZeigerSetzen(LinGdkFenster(WindowID(fenster)), IIfI(Bool(weg), *leer, 0)) : EndIf
  If IsGadget(flaeche) : If LinGdkFenster(GadgetID(flaeche)) : LinZeigerSetzen(LinGdkFenster(GadgetID(flaeche)), IIfI(Bool(weg), *leer, 0)) : EndIf : EndIf
EndProcedure
