; ui/lastanzeige.pbi – kleine Ampel für Prozessor und Arbeitsspeicher (Claude, 22.12.2026; Mikes Wunsch, ab Werk aus)
; macOS: rechts in der Titelleiste, die Fortschritts-Anzeige hat Vorrang. Linux: unterste Zeile der Seitenleiste, dort gehört die
; Titelleiste dem System. Gemessen wird alle 2 s (Zeitgeber 4), nur wenn die Anzeige an und das Fenster zu sehen ist.
EnableExplicit

Global LastStand.LastWerte, LastDa.i
#LastZeileH = 24

Procedure.i LastFarbe(ampel.i)
  Select ampel
    Case 0 : ProcedureReturn RGB(52, 199, 89)
    Case 1 : ProcedureReturn RGB(245, 180, 20)
  EndSelect
  ProcedureReturn RGB(240, 70, 60)
EndProcedure

Procedure LastZeigen()
  MacTitelleisteSichtbar(@MacLast, Bool(Einst\LastAnzeige And LastDa And Not MacPille\Sichtbar))
EndProcedure

Procedure LastWeichen()                                       ; die Fortschritts-Anzeige braucht den Platz
  MacTitelleisteSichtbar(@MacLast, #False)
EndProcedure

Procedure LastZeichnen()
  Protected S.d, b, h, ty, x, i, t.s, r.d, Dim lx.d(1), breit, ampel
  If Not Einst\LastAnzeige Or Not LastDa : ProcedureReturn : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If StartDrawing(CanvasOutput(#G_Last))
      S = OutputWidth() / MaxD(1, GadgetWidth(#G_Last)) : If S < 1 : S = 1 : EndIf
      DrawingFont(SchriftKlein\Id)
      breit = Int((TextWidth("CPU 100 %") + TextWidth("RAM 100 %")) / S) + 62       ; feste Breite: die Anzeige zappelt nicht
      StopDrawing()
      MacTitelleisteBreite(@MacLast, #G_Last, breit)
    EndIf
  CompilerEndIf
  If GadgetWidth(#G_Last) < 20 Or Not StartDrawing(CanvasOutput(#G_Last)) : ProcedureReturn : EndIf
  b = OutputWidth() : h = OutputHeight() : S = b / MaxD(1, GadgetWidth(#G_Last)) : If S < 1 : S = 1 : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Box(0, 0, b, h, Farbe\Flaeche)
    DrawingMode(#PB_2DDrawing_Outlined) : RoundBox(0, 0, b, h, Int(6 * S), Int(6 * S), Farbe\Linie)
  CompilerElse
    Box(0, 0, b, h, Farbe\Fenster)
  CompilerEndIf
  DrawingMode(#PB_2DDrawing_Transparent)
  DrawingFont(SchriftKlein\Id)
  ty = (h - TextHeight("Ä")) / 2
  x = Int(10 * S)
  For i = 0 To 1
    lx(i) = x + 4 * S
    If i = 0 : t = "CPU " + IIfS(Bool(LastStand\Cpu < 0), "–", Str(Int(LastStand\Cpu + 0.5)) + " %") : Else : t = "RAM " + Str(LastRamProzent(@LastStand)) + " %" : EndIf
    DrawText(x + Int(13 * S), ty, t, Farbe\Text)
    x + Int(13 * S) + TextWidth("RAM 100 %") + Int(14 * S)
  Next
  StopDrawing()
  If StartVectorDrawing(CanvasVectorOutput(#G_Last, #PB_Unit_Pixel))
    For i = 0 To 1
      ampel = IIfI(Bool(i = 0), LastCpuAmpel(LastStand\Cpu), LastStand\Ampel) : r = 4 * S
      AddPathCircle(lx(i), h / 2, r + 1.5 * S) : VectorSourceColor(LastFarbe(ampel) | $40000000) : FillPath()      ; Schein der LED
      AddPathCircle(lx(i), h / 2, r) : VectorSourceColor(LastFarbe(ampel) | $FF000000) : FillPath()
    Next
    StopVectorDrawing()
  EndIf
EndProcedure

; Alle 2 s und nach Änderungen an den Einstellungen
Procedure LastTakt()
  Protected neu
  If Einst\LastAnzeige And MacFensterZuSehen(#Fenster)
    neu = Bool(Not LastDa)
    LastDa = LastMessen(@LastStand)
    LastZeichnen()
    If neu And LastDa : GadgetToolTip(#G_Last, LastHinweis(@LastStand)) : EndIf
  EndIf
  LastZeigen()
  If EreignisProtokoll And Einst\LastAnzeige : PrintN("Ampel: Fenster zu sehen " + Str(MacFensterZuSehen(#Fenster)) + ", gemessen " + Str(LastDa) + ", gezeigt " + Str(MacLast\Sichtbar) + ", CPU " + Str(Int(LastStand\Cpu)) + ", RAM " + Str(LastRamProzent(@LastStand))) : EndIf
EndProcedure

Procedure LastEreignis(typ.i)
  Protected p.s
  Select typ
    Case #PB_EventType_MouseEnter : GadgetToolTip(#G_Last, LastHinweis(@LastStand))
    Case #PB_EventType_LeftClick
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        PrgStarten("/System/Applications/Utilities/Activity Monitor.app")
      CompilerElse
        Protected i, t.s
        For i = 1 To 5
          t = "/usr/bin/" + StringField("gnome-system-monitor|plasma-systemmonitor|ksysguard|xfce4-taskmanager|mate-system-monitor", i, "|")
          If FileSize(t) > 0 : p = t : Break : EndIf
        Next
        If p = "" Or Not PrgStarten(p) : MeldungZeigen("Kein Systemmonitor gefunden.") : EndIf
      CompilerEndIf
  EndSelect
EndProcedure
