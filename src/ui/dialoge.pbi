; dialoge.pbi – modale Dialoge für Stufe 2 (Claude, 20.12.2026)
; Jeder Dialog hat eine eigene Ereignisschleife. Ereignisse anderer Fenster (Fortschritt, Fragen der Aufträge,
; gelesene Ordner) werden NICHT verschluckt, sondern an DialogNebenbei (Hauptprogramm) weitergereicht.
EnableExplicit

Prototype DialogNebenbeiProto(ev.i)
Global DialogNebenbei.DialogNebenbeiProto
Global DialogHaupt.i                      ; Hauptfenster (wird während des Dialogs gesperrt)

Enumeration DialogGadgets 500
  #D_Text
  #D_Eingabe
  #D_Hinweis
  #D_Ok
  #D_Abbrechen
  #D_Knopf1
  #D_Knopf2
  #D_Knopf3
  #D_Knopf4
  #D_FuerAlle
  #D_Auswahl
  #D_Info
EndEnumeration

#D_Fenster = 50

Structure NSRangeX
  location.i
  length.i
EndStructure

Procedure DialogOeffnen(titel.s, b.i, h.i)
  OpenWindow(#D_Fenster, 0, 0, b, h, titel, #PB_Window_SystemMenu | #PB_Window_WindowCentered, WindowID(DialogHaupt))
  DisableWindow(DialogHaupt, #True)
EndProcedure

Procedure DialogSchliessen()
  DisableWindow(DialogHaupt, #False)
  CloseWindow(#D_Fenster)
  SetActiveWindow(DialogHaupt)
EndProcedure

; Wartet auf ein Ereignis des Dialogs; andere werden weitergereicht. Rückgabe: Gadget-Nummer, -1 = geschlossen.
Procedure.i DialogWarten()
  Protected ev
  Repeat
    ev = WaitWindowEvent()
    If EventWindow() = #D_Fenster
      Select ev
        Case #PB_Event_CloseWindow : ProcedureReturn -1
        Case #PB_Event_Gadget : ProcedureReturn EventGadget()
        Case #PB_Event_Menu
          If EventMenu() = 1 : ProcedureReturn #D_Ok : EndIf
          If EventMenu() = 2 : ProcedureReturn -1 : EndIf
      EndSelect
    ElseIf DialogNebenbei And ev <> #PB_Event_CloseWindow
      DialogNebenbei(ev)
    EndIf
  ForEver
EndProcedure

; Prüft einen Dateinamen. Rückgabe "" = gültig, sonst Erklärung.
Procedure.s DialogNameFehler(name.s)
  If Trim(name) = "" : ProcedureReturn "Der Name darf nicht leer sein." : EndIf
  If name = "." Or name = ".." : ProcedureReturn "„.“ und „..“ sind keine erlaubten Namen." : EndIf
  If FindString(name, "/") : ProcedureReturn "Ein Name darf kein „/“ enthalten." : EndIf
  If FindString(name, ":") : ProcedureReturn "Ein Name sollte kein „:“ enthalten (der Finder zeigt es als „/“)." : EndIf
  If Len(name) > 255 : ProcedureReturn "Der Name ist zu lang (höchstens 255 Zeichen)." : EndIf
  If Left(name, 1) = " " Or Right(name, 1) = " " : ProcedureReturn "Bitte keine Leerzeichen am Anfang oder Ende." : EndIf
  ProcedureReturn ""
EndProcedure

; Texteingabe mit Prüfung. ohneEndung: beim Umbenennen nur den Namen ohne Endung vorauswählen.
; Rückgabe: Name oder "" bei Abbruch.
Procedure.s DialogName(titel.s, frage.s, vorgabe.s, ohneEndung.i = #False)
  Protected g, ergebnis.s, fehler.s, ende, editor
  DialogOeffnen(titel, 440, 150)
  TextGadget(#D_Text, 16, 14, 408, 20, frage)
  StringGadget(#D_Eingabe, 16, 38, 408, 24, vorgabe)
  TextGadget(#D_Hinweis, 16, 68, 408, 36, "")
  SetGadgetColor(#D_Hinweis, #PB_Gadget_FrontColor, RGB(200, 60, 50))
  ButtonGadget(#D_Abbrechen, 214, 110, 100, 28, "Abbrechen")
  ButtonGadget(#D_Ok, 324, 110, 100, 28, "OK", #PB_Button_Default)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Return, 1)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Escape, 2)
  SetActiveGadget(#D_Eingabe)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    ; Auswahl: ganzer Name bzw. ohne Endung (NSRange über den Feld-Editor)
    ende = Len(vorgabe)
    If ohneEndung And FindString(vorgabe, ".") > 1
      ende = Len(vorgabe) - FindString(ReverseString(vorgabe), ".")
    EndIf
    editor = CocoaMessage(0, GadgetID(#D_Eingabe), "currentEditor")
    If editor
      Protected bereich.NSRangeX
      bereich\location = 0 : bereich\length = ende
      CocoaMessage(0, editor, "setSelectedRange:@", @bereich)
    EndIf
  CompilerEndIf
  Repeat
    g = DialogWarten()
    Select g
      Case -1, #D_Abbrechen : ergebnis = "" : Break
      Case #D_Ok
        fehler = DialogNameFehler(GetGadgetText(#D_Eingabe))
        If fehler = ""
          ergebnis = GetGadgetText(#D_Eingabe) : Break
        EndIf
        SetGadgetText(#D_Hinweis, fehler)
    EndSelect
  ForEver
  DialogSchliessen()
  ProcedureReturn ergebnis
EndProcedure

; Frage mit bis zu vier Knöpfen (von rechts nach links: k1 = Standard). Rückgabe 1..4, 0 = geschlossen.
Procedure.i DialogWahl(titel.s, text.s, k1.s, k2.s = "", k3.s = "", k4.s = "", hoehe.i = 170)
  Protected g, w = 520, x, ergebnis = 0, i
  Protected Dim k.s(3)
  k(0) = k1 : k(1) = k2 : k(2) = k3 : k(3) = k4
  DialogOeffnen(titel, w, hoehe)
  EditorGadget(#D_Text, 16, 14, w - 32, hoehe - 66, #PB_Editor_ReadOnly | #PB_Editor_WordWrap)
  SetGadgetText(#D_Text, text)
  x = w - 16
  For i = 0 To 3
    If k(i) <> ""
      x - 118
      ButtonGadget(#D_Knopf1 + i, x, hoehe - 42, 112, 28, k(i), IIfI(Bool(i = 0), #PB_Button_Default, 0))
      x - 6
    EndIf
  Next
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Escape, 2)
  Repeat
    g = DialogWarten()
    If g = -1 : ergebnis = 0 : Break : EndIf
    If g >= #D_Knopf1 And g <= #D_Knopf4 : ergebnis = g - #D_Knopf1 + 1 : Break : EndIf
  ForEver
  DialogSchliessen()
  ProcedureReturn ergebnis
EndProcedure

Procedure.s DialogDatum(d.q)
  If d <= 0 : ProcedureReturn "–" : EndIf
  ProcedureReturn FormatDate("%dd.%mm.%yyyy %hh:%ii:%ss", d)
EndProcedure

Procedure.s DialogBytes(n.q)
  Protected s.s = Str(n), t.s, i, z = 0
  For i = Len(s) To 1 Step -1
    t = Mid(s, i, 1) + t : z + 1
    If z % 3 = 0 And i > 1 : t = "." + t : EndIf
  Next
  ProcedureReturn t + " Bytes"
EndProcedure

; Konfliktdialog: Quelle und Ziel nebeneinander. Setzt *f\Antwort und *f\FuerAlle.
Procedure DialogKonflikt(*f.Frage)
  Protected g, w = 620, h = 270, links.s, rechts.s
  DialogOeffnen("Ziel existiert bereits", w, h)
  TextGadget(#PB_Any, 16, 12, w - 32, 22, "„" + PfadName(*f\Ziel) + "“ gibt es im Zielordner schon.")
  links = "Neu (Quelle)" + #LF$ + IIfS(*f\QOrdner, "Ordner", "Datei") + #LF$ + DialogDatum(*f\QDatum) + #LF$ + IIfS(*f\QOrdner, "", DialogBytes(*f\QGroesse)) + #LF$ + #LF$ + PfadEltern(*f\Quelle)
  rechts = "Vorhanden (Ziel)" + #LF$ + IIfS(*f\ZOrdner, "Ordner", "Datei") + #LF$ + DialogDatum(*f\ZDatum) + #LF$ + IIfS(*f\ZOrdner, "", DialogBytes(*f\ZGroesse)) + #LF$ + #LF$ + PfadEltern(*f\Ziel)
  EditorGadget(#D_Info, 16, 40, (w - 44) / 2, 140, #PB_Editor_ReadOnly | #PB_Editor_WordWrap) : SetGadgetText(#D_Info, links)
  EditorGadget(#D_Text, 28 + (w - 44) / 2, 40, (w - 44) / 2, 140, #PB_Editor_ReadOnly | #PB_Editor_WordWrap) : SetGadgetText(#D_Text, rechts)
  CheckBoxGadget(#D_FuerAlle, 16, 190, w - 32, 22, "Für alle weiteren Konflikte dieses Auftrags")
  ButtonGadget(#D_Knopf4, 16, 226, 110, 28, "Abbrechen")
  ButtonGadget(#D_Knopf3, w - 16 - 3 * 116 - 4, 226, 116, 28, "Beide behalten")
  ButtonGadget(#D_Knopf2, w - 16 - 2 * 116 - 2, 226, 116, 28, "Überspringen")
  ButtonGadget(#D_Knopf1, w - 16 - 116, 226, 116, 28, "Ersetzen")
  If Not *f\ErsetzenErlaubt : DisableGadget(#D_Knopf1, #True) : GadgetToolTip(#D_Knopf1, "Ordner und Dateien ersetzen sich nicht gegenseitig") : EndIf
  Repeat
    g = DialogWarten()
    Select g
      Case #D_Knopf1 : *f\Antwort = #A_Ersetzen : Break
      Case #D_Knopf2 : *f\Antwort = #A_Ueberspringen : Break
      Case #D_Knopf3 : *f\Antwort = #A_Beide : Break
      Case #D_Knopf4, -1 : *f\Antwort = #A_Abbrechen : Break
    EndSelect
  ForEver
  *f\FuerAlle = GetGadgetState(#D_FuerAlle)
  DialogSchliessen()
EndProcedure

; Packen: Name + Stufe. Rückgabe Name ("" = Abbruch), *stufe erhält 1/6/9.
Procedure.s DialogPacken(vorgabe.s, zielOrdner.s, *stufe.Integer)
  Protected g, ergebnis.s, fehler.s
  DialogOeffnen("Packen", 460, 200)
  TextGadget(#PB_Any, 16, 14, 428, 20, "ZIP-Name:")
  StringGadget(#D_Eingabe, 16, 36, 428, 24, vorgabe)
  TextGadget(#PB_Any, 16, 68, 428, 20, "Zielordner: " + zielOrdner)
  TextGadget(#PB_Any, 16, 98, 120, 22, "Kompression:")
  ComboBoxGadget(#D_Auswahl, 130, 94, 160, 26)
  AddGadgetItem(#D_Auswahl, -1, "Schnell") : AddGadgetItem(#D_Auswahl, -1, "Normal") : AddGadgetItem(#D_Auswahl, -1, "Stärker")
  SetGadgetState(#D_Auswahl, 1)
  TextGadget(#D_Hinweis, 16, 126, 428, 20, "")
  ButtonGadget(#D_Abbrechen, 234, 158, 100, 28, "Abbrechen")
  ButtonGadget(#D_Ok, 344, 158, 100, 28, "Packen", #PB_Button_Default)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Return, 1)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Escape, 2)
  SetActiveGadget(#D_Eingabe)
  Repeat
    g = DialogWarten()
    Select g
      Case -1, #D_Abbrechen : ergebnis = "" : Break
      Case #D_Ok
        ergebnis = GetGadgetText(#D_Eingabe)
        If LCase(Right(ergebnis, 4)) <> ".zip" : ergebnis + ".zip" : EndIf
        fehler = DialogNameFehler(ergebnis)
        If fehler = "" : Break : EndIf
        SetGadgetText(#D_Hinweis, fehler)
    EndSelect
  ForEver
  Select GetGadgetState(#D_Auswahl)
    Case 0 : *stufe\i = 1
    Case 2 : *stufe\i = 9
    Default : *stufe\i = 6
  EndSelect
  DialogSchliessen()
  ProcedureReturn ergebnis
EndProcedure
