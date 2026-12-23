; ui/sicherhinweis.pbi – „✓ Dokumente gesichert · 23.12.26“ (Mike, 23.12.2026)
; Die Meldung nach „Ordner sichern“ war nach Sekunden weg, und wer gerade nicht hinsah, wusste später nicht, ob gesichert ist. Darum steht
; dieser Hinweis, bis er angeklickt wird, auch nach einem Neustart. Eine neue Sicherung ersetzt ihn.
; macOS: in der Titelleiste links neben Prozessor und Speicher. Linux: Zeile unten in der Seitenleiste, über der Ampel.
EnableExplicit

#SichH_Orange = $0A9FFF                    ; RGB(255, 159, 10); schwarze Schrift darauf ist in jedem Farbschema gut lesbar

; Soll er zu sehen sein? Nicht, solange gerade gesichert wird
Procedure.i SichHinweisDa()
  Protected *a.Auftrag, laeuft
  If Einst\SicherHinweis = "" : ProcedureReturn #False : EndIf
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If *a\Art = #Art_Sichern And (*a\Status = #St_Wartet Or *a\Status = #St_Laeuft) : laeuft = #True : Break : EndIf
  Next
  UnlockMutex(AuftragMutex)
  ProcedureReturn Bool(Not laeuft)
EndProcedure

; Längster Text, der in „platz“ Pixel passt. Gekürzt wird der Name, nie das Datum. Innerhalb von StartDrawing().
Procedure.s SichHinweisText(platz.i)
  Protected d.s = FormatDate("%dd.%mm.%yy", Einst\SicherHinweisZeit), t.s, k.String
  If Einst\SicherHinweisTeil <> ""                            ; nicht alle Ordner: kein Haken, und das Wichtige wird nie weggekürzt
    t = "! " + Einst\SicherHinweis + ": nur " + Einst\SicherHinweisTeil + " gesichert · " + d : If TextWidth(t) <= platz : ProcedureReturn t : EndIf
    ProcedureReturn "! nur " + Einst\SicherHinweisTeil + " gesichert " + d
  EndIf
  t = "✓ " + Einst\SicherHinweis + " gesichert · " + d + ", " + FormatDate("%hh:%ii", Einst\SicherHinweisZeit)
  If TextWidth(t) <= platz : ProcedureReturn t : EndIf
  ListeTextKurzMessen(Einst\SicherHinweis, platz - TextWidth("✓  gesichert " + d), @k)
  If Len(k\s) >= 5 Or k\s = Einst\SicherHinweis : ProcedureReturn "✓ " + k\s + " gesichert " + d : EndIf
  ProcedureReturn "✓ gesichert " + d
EndProcedure

Procedure SichHinweisZeichnen(platz.i)                       ; platz = verfügbare Breite in Punkten
  Protected S.d, b, h, t.s, r
  If Not StartDrawing(CanvasOutput(#G_SicherHinweis)) : ProcedureReturn : EndIf
  S = OutputWidth() / MaxD(1, GadgetWidth(#G_SicherHinweis)) : If S < 1 : S = 1 : EndIf
  DrawingFont(SchriftKlein\Id)
  t = SichHinweisText(Int((platz - 20) * S)) : b = Int(TextWidth(t) / S) + 20
  StopDrawing()
  MacTitelleisteBreite(@MacSicher, #G_SicherHinweis, b)
  If Not StartDrawing(CanvasOutput(#G_SicherHinweis)) : ProcedureReturn : EndIf
  b = OutputWidth() : h = OutputHeight()
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    r = Int(2 * S) : Box(0, 0, b, h, Farbe\Fenster)
  CompilerEndIf
  RoundBox(2 * r, r, b - 4 * r, h - 2 * r, Int(6 * S), Int(6 * S), #SichH_Orange)
  DrawingMode(#PB_2DDrawing_Transparent)
  DrawingFont(SchriftKlein\Id)
  DrawText((b - TextWidth(t)) / 2, (h - TextHeight("Ä")) / 2, t, 0)
  StopDrawing()
  t = "„" + Einst\SicherHinweis + "“ wurde " + IIfS(Bool(Einst\SicherHinweisTeil <> ""), "nur zum Teil (" + Einst\SicherHinweisTeil + " Ordnern) ", "") + "am " + FormatDate("%dd.%mm.%yyyy um %hh:%ii", Einst\SicherHinweisZeit) + " Uhr gesichert." + #LF$ + "Klicken: verstanden, Hinweis ausblenden"
  GadgetToolTip(#G_SicherHinweis, t)
EndProcedure

Procedure SichHinweisZeigen()                                ; nur macOS, unter Linux ordnet AnordnenInnen() ihn an
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected platz, da = SichHinweisDa()
    If da
      platz = WindowWidth(#Fenster) - 340 - IIfI(MacLast\Sichtbar, MacLast\Breite + 8, 0) - IIfI(MacPille\Sichtbar, MacPille\Breite + 8, 0)
      If platz < 130 And MacPille\Sichtbar : da = #False : EndIf                  ; schmales Fenster: Der laufende Auftrag hat Vorrang
    EndIf
    If da : SichHinweisZeichnen(ClampI(platz, 130, 420)) : EndIf
    MacTitelleisteSichtbar(@MacSicher, da)
  CompilerEndIf
EndProcedure

Procedure SichHinweisNeu()                                   ; nach Start oder Ende einer Sicherung und nach dem Bestätigen
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    Anordnen()
  CompilerElse
    SichHinweisZeigen()
  CompilerEndIf
EndProcedure

Procedure SichHinweisEreignis(typ.i)
  If typ = #PB_EventType_LeftClick And Einst\SicherHinweis <> ""
    Einst\SicherHinweis = "" : Speichern()
    SichHinweisNeu()
  EndIf
EndProcedure
