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

; Ragt ein Fenster unten oder oben aus seinem Monitor (gespeicherte Lage, anderer Bildschirm), wird es hineingeschoben.
Procedure FensterInsBild(fenster.i)
  Protected sicht.AnoRahmen, hoch, y = MacFensterY(fenster), neu
  If MacSchirm(fenster, @sicht, @hoch) = "" : ProcedureReturn : EndIf
  neu = MaxI(sicht\Y, MinI(y, sicht\Y + sicht\H - WindowHeight(fenster)))
  If neu <> y : MacFensterSetzen(fenster, WindowX(fenster), neu) : EndIf
EndProcedure

; Legt ein Dialogfenster mittig über das Hauptfenster und ganz auf dessen Monitor (Mike 22.12.2026: lag SimpliNC weit unten
; auf dem Hochkant-Monitor, ging der Dialog unterhalb des Bildschirmrands auf).
Procedure DialogInsBild(fenster.i, haupt.i, hoehe.i)
  Protected sicht.AnoRahmen, f.AnoRahmen, h.AnoRahmen, hoch
  If MacSchirm(haupt, @sicht, @hoch) = "" : ProcedureReturn : EndIf
  h\X = WindowX(haupt) : h\Y = MacFensterY(haupt) : h\B = WindowWidth(haupt) : h\H = WindowHeight(haupt)
  f\B = WindowWidth(fenster) : f\H = hoehe
  AnoInsBild(@sicht, @h, @f)
  MacFensterSetzen(fenster, f\X, f\Y, #PB_Ignore, f\H)
EndProcedure

; Linux: Ein gesperrtes Fenster (DisableWindow) verliert seinen Tastaturfokus und bekommt ihn beim Entsperren nicht zurück.
; Bis 1.4.2 waren Pfeiltasten und Entf darum nach jedem Dialog tot, bis man wieder in die Liste klickte.
Global DialogFokus.i = -1

Procedure DialogOeffnen(titel.s, b.i, h.i)
  DialogFokus = GetActiveGadget()
  OpenWindow(#D_Fenster, 0, 0, b, h, titel, #PB_Window_SystemMenu | #PB_Window_WindowCentered, WindowID(DialogHaupt))
  DialogInsBild(#D_Fenster, DialogHaupt, h)
  DisableWindow(DialogHaupt, #True)
EndProcedure

Procedure DialogSchliessen()
  DisableWindow(DialogHaupt, #False)
  CloseWindow(#D_Fenster)
  SetActiveWindow(DialogHaupt)
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    If DialogFokus >= 0 And IsGadget(DialogFokus) : SetActiveGadget(DialogFokus) : EndIf
  CompilerEndIf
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
        Case #PB_Event_GadgetDrop : ProcedureReturn -4        ; nur, wenn der Dialog Ablegen erlaubt
        Case #PB_Event_Timer : ProcedureReturn -3             ; nur, wenn der Dialog einen Zeitgeber anlegt
        Case #PB_Event_Menu
          If EventMenu() = 1 Or EventMenu() = 3 : ProcedureReturn #D_Ok : EndIf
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

CompilerIf #PB_Compiler_OS = #PB_OS_Linux
  ImportC ""
    DialogGtkAuswahl(feld.i, von.l, bis.l) As "gtk_editable_select_region"
  EndImport
CompilerEndIf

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
  ; Auswahl: ganzer Name bzw. ohne Endung
  ende = Len(vorgabe)
  If ohneEndung And FindString(vorgabe, ".") > 1
    ende = Len(vorgabe) - FindString(ReverseString(vorgabe), ".")
  EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    For g = ende To 1 Step -1                                ; GTK zählt ein Bildzeichen (Emoji) einmal, Len() zweimal
      If Asc(Mid(vorgabe, g, 1)) & $FC00 = $D800 : ende - 1 : EndIf
    Next
    DialogGtkAuswahl(GadgetID(#D_Eingabe), 0, ende)
  CompilerEndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS                  ; NSRange über den Feld-Editor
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

; Freie Texteingabe ohne Dateinamen-Prüfung (z. B. für Server-URLs smb://…). Rückgabe "" bei Abbruch.
Procedure.s DialogEingabe(titel.s, frage.s, vorgabe.s)
  Protected g, ergebnis.s
  DialogOeffnen(titel, 460, 130)
  TextGadget(#D_Text, 16, 14, 428, 20, frage)
  StringGadget(#D_Eingabe, 16, 38, 428, 24, vorgabe)
  ButtonGadget(#D_Abbrechen, 234, 84, 100, 28, "Abbrechen")
  ButtonGadget(#D_Ok, 344, 84, 100, 28, "Verbinden", #PB_Button_Default)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Return, 1)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Escape, 2)
  SetActiveGadget(#D_Eingabe)
  Repeat
    g = DialogWarten()
    Select g
      Case -1, #D_Abbrechen : ergebnis = "" : Break
      Case #D_Ok : ergebnis = Trim(GetGadgetText(#D_Eingabe)) : Break
    EndSelect
  ForEver
  DialogSchliessen()
  ProcedureReturn ergebnis
EndProcedure

; Frage mit bis zu vier Knöpfen (von rechts nach links: k1 = Standard). Rückgabe 1..4, 0 = geschlossen.
Procedure.i DialogWahl(titel.s, text.s, k1.s, k2.s = "", k3.s = "", k4.s = "", hoehe.i = 170)
  Protected g, w = 520, x = 26, ergebnis = 0, i
  Protected Dim k.s(3), Dim b.i(3)
  k(0) = k1 : k(1) = k2 : k(2) = k3 : k(3) = k4
  DialogOeffnen(titel, w, hoehe)
  EditorGadget(#D_Text, 16, 14, w - 32, hoehe - 66, #PB_Editor_ReadOnly | #PB_Editor_WordWrap)
  SetGadgetText(#D_Text, text)
  For i = 0 To 3                                             ; so breit wie die Aufschrift
    If k(i) <> ""
      ButtonGadget(#D_Knopf1 + i, 0, hoehe - 42, 112, 28, k(i), IIfI(Bool(i = 0), #PB_Button_Default, 0))
      b(i) = MaxI(112, GadgetWidth(#D_Knopf1 + i, #PB_Gadget_RequiredSize) + 14) : x + b(i) + 6
    EndIf
  Next
  If x > w
    w = x : ResizeWindow(#D_Fenster, #PB_Ignore, #PB_Ignore, w, #PB_Ignore) : DialogInsBild(#D_Fenster, DialogHaupt, hoehe)
    ResizeGadget(#D_Text, #PB_Ignore, #PB_Ignore, w - 32, #PB_Ignore)
  EndIf
  x = w - 16
  For i = 0 To 3
    If k(i) <> "" : x - b(i) : ResizeGadget(#D_Knopf1 + i, x, #PB_Ignore, b(i), #PB_Ignore) : x - 6 : EndIf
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

; Konfliktdialog wie Original (ui/dialogs.py ConflictDialog, Variante „exists“): Standard ist „Überspringen“.
Procedure DialogKonflikt(*f.Frage)
  Protected g, w = 660, h = 330, y, mitte = 230, rechts = 445, ersetzen.s
  DialogOeffnen("SimpliNC PB — Rückfrage", w, h)
  TextGadget(#PB_Any, 18, 14, w - 36, 22, "Im Ziel ist bereits ein Eintrag mit diesem Namen vorhanden:")
  TextGadget(#PB_Any, 18, 38, w - 36, 22, "„" + PfadName(*f\Ziel) + "“")
  y = 72
  TextGadget(#PB_Any, mitte - 100, y, 190, 20, "Zu übertragen") : TextGadget(#PB_Any, rechts - 100, y, 210, 20, "Vorhanden im Ziel")
  y + 24
  TextGadget(#PB_Any, 18, y, 100, 20, "Name:") : TextGadget(#PB_Any, mitte - 100, y, 205, 20, PfadName(*f\Quelle)) : TextGadget(#PB_Any, rechts - 100, y, 210, 20, PfadName(*f\Ziel)) : y + 22
  TextGadget(#PB_Any, 18, y, 100, 20, "Typ:") : TextGadget(#PB_Any, mitte - 100, y, 205, 20, IIfS(*f\QOrdner, "Ordner", "Datei")) : TextGadget(#PB_Any, rechts - 100, y, 210, 20, IIfS(*f\ZOrdner, "Ordner", "Datei")) : y + 22
  TextGadget(#PB_Any, 18, y, 100, 20, "Geändert:") : TextGadget(#PB_Any, mitte - 100, y, 205, 20, FormatDate("%dd.%mm.%yyyy, %hh:%ii:%ss", *f\QDatum)) : TextGadget(#PB_Any, rechts - 100, y, 210, 20, FormatDate("%dd.%mm.%yyyy, %hh:%ii:%ss", *f\ZDatum)) : y + 22
  TextGadget(#PB_Any, 18, y, 100, 20, "Größe:")
  TextGadget(#PB_Any, mitte - 100, y, 205, 20, IIfS(*f\QOrdner, "— (Ordnerinhalt wird einzeln geprüft)", DialogBytes(*f\QGroesse) + " · " + FmtGroesse(*f\QGroesse)))
  TextGadget(#PB_Any, rechts - 100, y, 210, 20, IIfS(*f\ZOrdner, "— (Ordnerinhalt wird einzeln geprüft)", DialogBytes(*f\ZGroesse) + " · " + FmtGroesse(*f\ZGroesse)))
  y + 34
  CheckBoxGadget(#D_FuerAlle, 18, y, w - 36, 22, "Diese Entscheidung für alle weiteren Konflikte der Aufgabe übernehmen")
  y + 34
  ersetzen = IIfS(Bool(*f\QOrdner And *f\ZOrdner), "Zusammenführen", "Überschreiben")
  ButtonGadget(#D_Knopf2, 18, y, 300, 30, "Überspringen", #PB_Button_Default)
  ButtonGadget(#D_Knopf3, 330, y, 310, 30, "Beide behalten")
  ButtonGadget(#D_Knopf1, 18, y + 38, 300, 30, ersetzen)
  ButtonGadget(#D_Knopf4, 330, y + 38, 310, 30, "Aufgabe abbrechen")
  If Not *f\ErsetzenErlaubt : DisableGadget(#D_Knopf1, #True) : GadgetToolTip(#D_Knopf1, "Ordner und Dateien ersetzen sich nicht gegenseitig") : EndIf
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Return, 3)
  SetActiveGadget(#D_Knopf2)
  Repeat
    g = DialogWarten()
    Select g
      Case #D_Knopf1 : *f\Antwort = #A_Ersetzen : Break
      Case #D_Knopf2, #D_Ok : *f\Antwort = #A_Ueberspringen : Break
      Case #D_Knopf3 : *f\Antwort = #A_Beide : Break
      Case #D_Knopf4 : *f\Antwort = #A_Abbrechen : Break
      Case -1 : *f\Antwort = #A_Ueberspringen : Break          ; Schließen = Überspringen (wie Original)
    EndSelect
  ForEver
  *f\FuerAlle = GetGadgetState(#D_FuerAlle)
  DialogSchliessen()
EndProcedure

; Fehler bei einer Dateioperation (Original: Variante „operation_error“). Setzt *f\Antwort.
Procedure DialogFehler(*f.Frage)
  Protected g, w = 460, y
  DialogOeffnen("SimpliNC PB — Fehler bei Dateioperation", w, IIfI(*f\Wiederholbar, 230, 270))
  TextGadget(#PB_Any, 18, 14, w - 36, 22, "Der Auftrag wartet auf Ihre Entscheidung.")
  EditorGadget(#D_Text, 18, 40, w - 36, 70, #PB_Editor_ReadOnly | #PB_Editor_WordWrap)
  SetGadgetText(#D_Text, *f\Text)
  y = 118
  If Not *f\Wiederholbar
    TextGadget(#PB_Any, 18, y, w - 36, 40, "Wiederholen ist für diesen Schritt nicht sicher möglich. Prüfen Sie Quelle und Ziel vor einem neuen Auftrag.")
    y + 44
  EndIf
  ButtonGadget(#D_Knopf1, 18, y, w - 36, 28, "Wiederholen")
  ButtonGadget(#D_Knopf2, 18, y + 34, w - 36, 28, "Überspringen", #PB_Button_Default)
  ButtonGadget(#D_Knopf3, 18, y + 68, w - 36, 28, "Auftrag abbrechen")
  DisableGadget(#D_Knopf1, Bool(Not *f\Wiederholbar))
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Return, 3)
  Repeat
    g = DialogWarten()
    Select g
      Case #D_Knopf1 : *f\Antwort = #A_Wiederholen : Break
      Case #D_Knopf2, #D_Ok, -1 : *f\Antwort = #A_Ueberspringen : Break
      Case #D_Knopf3 : *f\Antwort = #A_Abbrechen : Break
    EndSelect
  ForEver
  DialogSchliessen()
EndProcedure

; Auswahl aus einer langen Liste mit Suchfeld. Rückgabe: Stelle in namen() ab 0, -1 = Abbruch, -2 = zweiter Knopf („Andere …“).
Procedure.i DialogListe(titel.s, frage.s, List namen.s(), ok.s, andere.s)
  Protected g, ergebnis = -1, muster.s, neu = #True, NewList stelle.i()
  DialogOeffnen(titel, 420, 430)
  TextGadget(#D_Text, 16, 14, 388, 20, frage)
  StringGadget(#D_Eingabe, 16, 38, 388, 24, "") : GadgetToolTip(#D_Eingabe, "Tippen grenzt die Liste ein")
  ListViewGadget(#D_Auswahl, 16, 70, 388, 304)
  ButtonGadget(#D_Knopf1, 16, 388, 100, 28, andere)
  ButtonGadget(#D_Abbrechen, 194, 388, 100, 28, "Abbrechen")
  ButtonGadget(#D_Ok, 304, 388, 100, 28, ok, #PB_Button_Default)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Return, 1)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Escape, 2)
  SetActiveGadget(#D_Eingabe)
  Repeat
    If neu
      neu = #False : muster = LCase(SysNFC(Trim(GetGadgetText(#D_Eingabe)))) : ClearGadgetItems(#D_Auswahl) : ClearList(stelle())
      ForEach namen()
        If muster = "" Or FindString(LCase(SysNFC(namen())), muster) : AddGadgetItem(#D_Auswahl, -1, namen()) : AddElement(stelle()) : stelle() = ListIndex(namen()) : EndIf
      Next
      If ListSize(stelle()) : SetGadgetState(#D_Auswahl, 0) : EndIf
    EndIf
    g = DialogWarten()
    Select g
      Case -1, #D_Abbrechen : Break
      Case #D_Knopf1 : ergebnis = -2 : Break
      Case #D_Eingabe : neu = Bool(EventType() = #PB_EventType_Change)
      Case #D_Ok, #D_Auswahl
        If g = #D_Auswahl And EventType() <> #PB_EventType_LeftDoubleClick : Continue : EndIf
        If SelectElement(stelle(), GetGadgetState(#D_Auswahl)) : ergebnis = stelle() : Break : EndIf
    EndSelect
  ForEver
  DialogSchliessen()
  ProcedureReturn ergebnis
EndProcedure

; Suche: Text und Haken „auch im Text“. Rückgabe Suchtext ("" = Abbruch), *imText erhält den Haken.
Procedure.s DialogSuche(ordner.s, vorgabe.s, *imText.Integer)
  Protected g, ergebnis.s
  DialogOeffnen("Suchen", 480, 214)
  TextGadget(#PB_Any, 16, 14, 448, 20, "In " + ordner + " und allen Unterordnern:")
  StringGadget(#D_Eingabe, 16, 38, 448, 24, vorgabe)
  CheckBoxGadget(#D_FuerAlle, 16, 72, 448, 22, "Auch im Text der Dateien suchen (dauert länger)")
  SetGadgetState(#D_FuerAlle, *imText\i)
  TextGadget(#D_Hinweis, 16, 100, 448, 56, "Mehrere Wörter: alle müssen im Namen vorkommen. * und ? sind Platzhalter, z. B. *.pdf. Im Text wird die Eingabe als Ganzes gesucht, nicht in PDF- und Office-Dateien.")
  ButtonGadget(#D_Abbrechen, 254, 172, 100, 28, "Abbrechen")
  ButtonGadget(#D_Ok, 364, 172, 100, 28, "Suchen", #PB_Button_Default)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Return, 1)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Escape, 2)
  SetActiveGadget(#D_Eingabe)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected editor = CocoaMessage(0, GadgetID(#D_Eingabe), "currentEditor")
    If editor : CocoaMessage(0, editor, "selectAll:", 0) : EndIf
  CompilerEndIf
  Repeat
    g = DialogWarten()
    Select g
      Case -1, #D_Abbrechen : ergebnis = "" : Break
      Case #D_Ok
        ergebnis = Trim(GetGadgetText(#D_Eingabe))
        If ergebnis <> "" : Break : EndIf
    EndSelect
  ForEver
  *imText\i = Bool(GetGadgetState(#D_FuerAlle) <> 0)
  DialogSchliessen()
  ProcedureReturn ergebnis
EndProcedure

; Packen: Name + Stufe. Rückgabe Name ("" = Abbruch), *stufe erhält 1/6/9.
Procedure.s DialogPacken(vorgabe.s, zielOrdner.s, *stufe.Integer)
  Protected g, ergebnis.s, fehler.s
  DialogOeffnen("SimpliNC PB — Packen", 460, 200)
  TextGadget(#PB_Any, 16, 14, 428, 20, "ZIP-Archiv erstellen")
  StringGadget(#D_Eingabe, 16, 36, 428, 24, vorgabe)
  TextGadget(#PB_Any, 16, 68, 428, 20, "Ziel: " + zielOrdner)
  TextGadget(#PB_Any, 16, 98, 120, 22, "Kompression:")
  ComboBoxGadget(#D_Auswahl, 130, 94, 160, 26)
  AddGadgetItem(#D_Auswahl, -1, "Schnell") : AddGadgetItem(#D_Auswahl, -1, "Normal") : AddGadgetItem(#D_Auswahl, -1, "Klein")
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
