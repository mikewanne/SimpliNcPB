; linux.pbi – Gegenstück zu mac.pbi (Claude, 22.12.2026; Roadmap P9). NOCH NIE AUF LINUX ÜBERSETZT, nur Syntax geprüft.
; Enthält nur, was das Hauptprogramm auf jedem System ruft. Was macOS-Feinschliff ist, tut hier nichts.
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

Procedure.i MacMausGedrueckt()
  Protected x.l, y.l, maske.l, *a = LinAnzeige()
  If *a = 0 : ProcedureReturn #False : EndIf
  LinStellung(LinWurzel(), LinZeiger(LinSitz(*a)), @x, @y, @maske)
  ProcedureReturn Bool(maske & 256)                          ; GDK_BUTTON1_MASK
EndProcedure

Procedure MacErsterKlickZulassen(gadget.i) : EndProcedure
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

Procedure SysTextEditor(pfad.s, programm.s = "")
  RunProgram(IIfS(Bool(programm = ""), "xdg-open", programm), PfadArg(pfad), "")
EndProcedure

Procedure MacAufbau(an.i) : EndProcedure
Procedure.i MacMausFensterY(fenster.i) : ProcedureReturn DesktopMouseY() - WindowY(fenster) : EndProcedure
Procedure.i MacFensterY(fenster.i) : ProcedureReturn WindowY(fenster) : EndProcedure
Procedure MacFensterSetzen(fenster.i, x.i, y.i, b.i = #PB_Ignore, h.i = #PB_Ignore) : ResizeWindow(fenster, x, y, b, h) : EndProcedure
Procedure.i MacAppAktiv() : ProcedureReturn Bool(GetActiveWindow() >= 0) : EndProcedure
Procedure MacGemeinsam(beginn.i) : EndProcedure
Procedure MacJetztAnzeigen(fenster.i) : EndProcedure

; Bedienelement in der Titelleiste gibt es nur auf macOS (der Fortschritt steht hier im Titeltext)
Procedure MacTitelleisteEinhaengen(fenster.i, gadget.i, breite.i) : EndProcedure
Procedure MacTitelleisteBreite(gadget.i, breite.i) : EndProcedure
Procedure MacTitelleisteSichtbar(zeigen.i) : EndProcedure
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
