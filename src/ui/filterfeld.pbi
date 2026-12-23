; filterfeld.pbi – Tasten und grauer Vorschlag im Schnellfilter (Original P-77, F-108, S-27, S-28) · Claude, 22.12.2026
; Return: Vorschlag übernehmen, sonst in die Liste · → am Textende: Vorschlag übernehmen · ↓: in die Liste · Esc: leeren.
; Die Tasten gelten nur, solange das Feld den Fokus hat (sonst fehlten sie der Liste und der Pfadeingabe).
Global FilterFokus.i, FilterTipp.s, FilterRechtsAn.i

; Rahmen mit Lupe links und ✕ rechts, darin das Textfeld ohne eigenen Rand. Farbiger Rand = man tippt gerade oder die Liste ist gefiltert.
Procedure FilterRahmenMalen()
  Protected w.d, h.d, S.d, an = Bool(GetGadgetText(#G_Filter) <> ""), m.d, r.d, x.d, zeichen
  If GadgetWidth(#G_FilterRahmen) < 40 Or Not StartVectorDrawing(CanvasVectorOutput(#G_FilterRahmen, #PB_Unit_Pixel)) : ProcedureReturn : EndIf
  w = VectorOutputWidth() : h = VectorOutputHeight() : S = w / MaxD(1, GadgetWidth(#G_FilterRahmen)) : If S < 1 : S = 1 : EndIf
  AddPathBox(0, 0, w, h) : VectorSourceColor(SymFarbe(Farbe\Fenster)) : FillPath()
  SymRundPfad(S / 2, S / 2, w - S, h - S, 6 * S)
  VectorSourceColor(SymFarbe(Farbe\Liste)) : FillPath(#PB_Path_Preserve)
  VectorSourceColor(SymFarbe(IIfI(Bool(FilterFokus Or an), Farbe\Akzent, ThemaMischen(Farbe\Fenster, Farbe\Text, 0.20)))) : StrokePath(S)
  zeichen = SymFarbe(IIfI(an, Farbe\Akzent, ThemaMischen(Farbe\Liste, Farbe\Text, 0.65)))
  m = h / 2 : r = 4.2 * S : x = 13 * S
  AddPathCircle(x, m - 1 * S, r) : MovePathCursor(x + r * 0.72, m - 1 * S + r * 0.72) : AddPathLine(x + r * 0.72 + 3.6 * S, m - 1 * S + r * 0.72 + 3.6 * S)
  VectorSourceColor(zeichen) : StrokePath(1.6 * S, #PB_Path_RoundEnd)
  If an
    x = w - 13 * S : r = 3.4 * S
    MovePathCursor(x - r, m - r) : AddPathLine(x + r, m + r) : MovePathCursor(x + r, m - r) : AddPathLine(x - r, m + r)
    VectorSourceColor(SymFarbe(Farbe\Text)) : StrokePath(1.6 * S, #PB_Path_RoundEnd)
  EndIf
  StopVectorDrawing()
EndProcedure

Procedure FilterPlatz(x.i, y.i, b.i, h.i)
  Protected th = MinI(h - 4, GadgetHeight(#G_Filter, #PB_Gadget_RequiredSize))
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux : th = h - 4 : CompilerEndIf
  ResizeGadget(#G_FilterRahmen, x, y, b, h)
  ResizeGadget(#G_Filter, x + 23, y + (h - th + 1) / 2, MaxI(20, b - 23 - 24), th)
  FilterRahmenMalen()
EndProcedure

Procedure FilterTippZeigen()
  Protected text.s = GetGadgetText(#G_Filter), x, frei, breite.d
  FilterTipp = ""
  If FilterFokus : FilterTipp = FilterVorschlag(Einst\FilterVerlauf(), text) : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected feld = GadgetID(#G_Filter), schreiber, wahl.NSRangeX, groesse.NSSize
    If FilterTipp <> ""
      schreiber = CocoaMessage(0, feld, "currentEditor")
      If schreiber
        CocoaMessage(@wahl, schreiber, "selectedRange")
        If wahl\length > 0 Or wahl\location < Len(text) : FilterTipp = "" : EndIf        ; nur mit der Schreibmarke am Ende
      EndIf
      CocoaMessage(@groesse, CocoaMessage(0, feld, "attributedStringValue"), "size")
      breite = groesse\width
    EndIf
  CompilerElse
    If FilterTipp <> "" And LinFeldStelleLesen(GadgetID(#G_Filter)) < Len(text) : FilterTipp = "" : EndIf
    breite = LinFeldTextEnde(GadgetID(#G_Filter)) - 3
  CompilerEndIf
  x = GadgetX(#G_Filter) + Int(Round(breite, #PB_Round_Nearest)) + 3 * Bool(#PB_Compiler_OS = #PB_OS_Linux) : frei = GadgetX(#G_Filter) + GadgetWidth(#G_Filter) - 2 - x
  If frei < 12 : FilterTipp = "" : EndIf                            ; kein Platz, ihn zu zeigen: dann auch nicht übernehmen
  If FilterTipp <> ""
    SetGadgetText(#G_FilterTipp, Mid(FilterTipp, Len(text) + 1))
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS : ResizeGadget(#G_FilterTipp, x, GadgetY(#G_Filter), frei, GadgetHeight(#G_Filter))
    CompilerElse : ResizeGadget(#G_FilterTipp, x, GadgetY(#G_Filter) + 2, frei, GadgetHeight(#G_Filter) - 4) : CompilerEndIf
    HideGadget(#G_FilterTipp, #False)
  Else
    HideGadget(#G_FilterTipp, #True)
  EndIf
  If Bool(FilterTipp <> "") <> FilterRechtsAn                       ; → nur abfangen, wenn es etwas zu übernehmen gibt
    FilterRechtsAn = Bool(FilterTipp <> "")
    If FilterRechtsAn : AddKeyboardShortcut(#Fenster, #PB_Shortcut_Right, #MP_FilterRechts) : Else : RemoveKeyboardShortcut(#Fenster, #PB_Shortcut_Right) : EndIf
  EndIf
EndProcedure

Procedure FilterAnwenden()
  Seite(Aktiv)\Filter = GetGadgetText(#G_Filter) : FilterRahmenMalen()
  ListeSichtBauen(@Seite(Aktiv), "", Bool(Trim(Seite(Aktiv)\Filter) <> "" And Not ListeIstWurzel(@Seite(Aktiv))))      ; sonst auf den ersten Treffer (P-76)
  ListeCursorZeigen(@Seite(Aktiv))
  ListeZeichnen(@Seite(Aktiv))
  StapelhoehenNachziehen()
EndProcedure

Procedure FilterTasten(an.i)
  FilterFokus = an
  If an
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Return, #MP_FilterReturn)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Escape, #MP_FilterEsc)
    AddKeyboardShortcut(#Fenster, #PB_Shortcut_Down, #MP_FilterRunter)
  Else
    RemoveKeyboardShortcut(#Fenster, #PB_Shortcut_Down)
    If PfadEingabeSeite < 0                                         ; die Pfadeingabe hat Return und Esc inzwischen selbst belegt
      RemoveKeyboardShortcut(#Fenster, #PB_Shortcut_Return) : RemoveKeyboardShortcut(#Fenster, #PB_Shortcut_Escape)
    EndIf
  EndIf
  FilterTippZeigen() : FilterRahmenMalen()
EndProcedure

Procedure FilterEreignis(typ.i)
  Select typ
    Case #PB_EventType_Change : FilterAnwenden() : FilterTippZeigen()
    Case #PB_EventType_Focus : FilterTasten(#True)
    Case #PB_EventType_LostFocus : FilterTasten(#False)
  EndSelect
EndProcedure

Procedure FilterVorschlagNehmen()
  If FilterTipp = "" : ProcedureReturn : EndIf
  SetGadgetText(#G_Filter, FilterTipp)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected schreiber = CocoaMessage(0, GadgetID(#G_Filter), "currentEditor")
    If schreiber : CocoaMessage(0, schreiber, "moveToEndOfDocument:", 0) : EndIf
  CompilerElse
    LinFeldStelle(GadgetID(#G_Filter), -1)
  CompilerEndIf
  FilterMerken(Einst\FilterVerlauf(), FilterTipp)
  FilterAnwenden() : FilterTippZeigen()
EndProcedure

Procedure FilterInDieListe()
  FilterMerken(Einst\FilterVerlauf(), GetGadgetText(#G_Filter))
  FokusListe()
EndProcedure

Procedure FilterReturn()
  If FilterTipp <> "" : FilterVorschlagNehmen() : Else : FilterInDieListe() : EndIf
EndProcedure

Procedure FilterEsc()
  If GetGadgetText(#G_Filter) = "" : FokusListe() : ProcedureReturn : EndIf
  SetGadgetText(#G_Filter, "")
  FilterAnwenden() : FilterTippZeigen()
EndProcedure

; Klick in den Rahmen: ✕ leert, sonst ins Feld
Procedure FilterRahmenKlick(typ.i)
  Protected kreuz = Bool(GetGadgetText(#G_Filter) <> "" And WindowMouseX(#Fenster) >= GadgetX(#G_FilterRahmen) + GadgetWidth(#G_FilterRahmen) - 26)
  Select typ
    Case #PB_EventType_MouseMove : SetGadgetAttribute(#G_FilterRahmen, #PB_Canvas_Cursor, IIfI(kreuz, #PB_Cursor_Hand, #PB_Cursor_IBeam))
    Case #PB_EventType_LeftButtonDown
      If kreuz : FilterEsc() : FokusListe() : Else : SetActiveGadget(#G_Filter) : EndIf
  EndSelect
EndProcedure

; Einstellung „Beim Verlassen zurücksetzen“: eine andere App ist nach vorn gekommen
Procedure FilterAlleZuruecksetzen()
  Protected s
  For s = 0 To 2
    If Seite(s)\Filter <> "" : FilterZuruecksetzen(s) : ListeCursorZeigen(@Seite(s)) : ListeZeichnen(@Seite(s)) : EndIf
  Next
EndProcedure
