; terminal.pbi – die Fläche des eingebauten Terminals (Claude, 24.12.2026)
; macOS: Prozess und Bildschirm in termkern.c, gezeichnet wird hier in einem CanvasGadget. Linux: die Terminal-Ansicht des Systems (libvte),
; erst beim Öffnen geladen. Es gibt genau ein Terminal. Braucht terminalwahl.pbi, posix.pbi, mac.pbi, webansicht.pbi (GTK-Aufrufe).
;   TmBereit()                                #False = geht hier nicht, warum steht in TmGrund
;   TmFlaecheNeu(nr) · TmFlaecheWeg(nr)       Fläche in der offenen Gadgetliste; das Terminal selbst überlebt den Wechsel
;   TmPlatz(b, h) · TmFokus() · TmHatFokus()
;   TmStarten(ordner, shell, eingabe)         "" = läuft, sonst Fehlertext
;   TmLebt() · TmLaeuft() · TmOrdner()        läuft darin ein Programm: dessen Name, sonst ""
;   TmTakt()                                  Zeitgeber: #Tm_Neu | #Tm_Zuende
;   TmBeenden() · TmWeg()                     alle Prozesse beenden · dazu alles freigeben
;   TmKopieren() · TmEinfuegen(text) · TmKlammer() · TmSchrift(punkte) · TmText()
EnableExplicit

#Tm_Neu = 1
#Tm_Zuende = 2
#Tm_Rueckzeilen = 5000
; Immer dunkel mit kräftigen Farben, unabhängig vom Thema der App: Programme im Terminal rechnen damit
#Tm_Hinten = $1C1712                                          ; 0x00BBGGRR
#Tm_Vorn = $F2F2F2
#Tm_Wahl = $A05A1E
Enumeration TmWunsch                                          ; was die Tasten der Oberfläche mitteilen
  #Tm_Nichts
  #Tm_Einfuegen
  #Tm_Groesser
  #Tm_Kleiner
  #Tm_Normal
  #Tm_Neustart
  #Tm_Menue
EndEnumeration
Global TmGrund.s, TmGadget.i = -1, TmPunkte.i = 14, TmWunsch.i
Global TmProbeAblage.i, TmAblageText.s                        ; Prüfläufe lassen die echte Zwischenablage in Ruhe
Procedure.s TmAblage() : If TmProbeAblage : ProcedureReturn TmAblageText : EndIf : ProcedureReturn GetClipboardText() : EndProcedure
Procedure TmAblegen(t.s) : If TmProbeAblage : TmAblageText = t : Else : SetClipboardText(t) : EndIf : EndProcedure
Global Dim TmFarbe.l(15)
Restore TmFarben : Define TmI.i : For TmI = 0 To 15 : Read.l TmFarbe(TmI) : Next
DataSection
  TmFarben:                                                   ; schwarz rot grün gelb blau magenta cyan weiß, danach dieselben hell
  Data.l $766C62, $6B6BFF, $6CD37A, $5CC8F5, $FFA96B, $F08CD8, $DCCB57, $E6E6E6, $9A9088, $8F8FFF, $90EFA0, $80E0FF, $FFC493, $FFB0EA, $F5E88A, $FFFFFF
EndDataSection

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  ImportC "-framework Carbon" : EndImport
  ImportC #PB_Compiler_FilePath + "../../build/libtermkern.a"
    tk_neu.i(zeilen.l, spalten.l, rueck.l)
    tk_start.l(*t, ordner.p-utf8, shell.p-utf8, befehl.p-utf8, sprache.p-utf8)
    tk_takt.l(*t, hoechstens.l)
    tk_lebt.l(*t)
    tk_laeuft.l(*t, *name, platz.l)
    tk_startzeile.l(*t, *aus, platz.l)
    tk_ordner.l(*t, *aus, platz.l)
    tk_ende(*t)
    tk_weg(*t)
    tk_erst(*t, *daten, n.l)
    tk_einfuegen(*t, *daten, n.l)
    tk_klammer.l(*t)
    tk_druck.l(*t, code.l, zusatz.l)
    tk_klick.l(*t, zeile.l, spalte.l)
    tk_rad.l(*t, schritte.l, zeile.l, spalte.l)
    tk_groesse(*t, zeilen.l, spalten.l)
    tk_farben(*t, vorn.l, hinten.l, *ansi)
    tk_rueck.l(*t)
    tk_cursor(*t, *zeile, *spalte, *sichtbar)
    tk_zeile.l(*t, zeile.l, versatz.l, *aus, max.l)
    tk_text.l(*t, z1.l, s1.l, z2.l, s2.l, *aus, platz.l)
  EndImport
  ImportC ""
    TmKlasseSetzen.i(objekt.i, klasse.i) As "_object_setClass"
  EndImport
  Structure TmZelle
    Zeichen.l
    Vorn.l
    Hinten.l
    Art.l                                                     ; 1 fett, 2 kursiv, 4 unterstrichen, 8 durchgestrichen, 16 normaler Hintergrund
    Breite.l
  EndStructure
  #Tm_Rand = 8
  PrototypeC TmTasteImp(self.i, cmd.i, ereignis.i)
  Global TmTerm.i, TmSicht.i, TmKlasse.i, TmTasteAlt.TmTasteImp
  Global TmS.d = 1, TmZB.d = 8, TmZH.i = 16, TmZeilen.i = 24, TmSpalten.i = 80, TmB.i, TmH.i
  Global TmVersatz.i, TmRueckAlt.i, TmRadRest.d               ; Zeilen, die die Ansicht zurückgerollt ist
  Global TmWahlAn.i, TmZieht.i, TmKlickAn.i, TmZ1.i, TmS1.i, TmZ2.i, TmS2.i     ; Auswahl: Zeile ab ältester Rücklaufzeile, Spalte
  Global Dim TmSchriften.Schrift(3)
  Global Dim TmZ.TmZelle(1000)

  Procedure.i TmBereit() : ProcedureReturn #True : EndProcedure
  Procedure.i TmLebt() : ProcedureReturn Bool(TmTerm And tk_lebt(TmTerm)) : EndProcedure
  Procedure.s TmLaeuft()
    Protected Dim n.a(200), Dim z.a(2000)
    If TmTerm = 0 Or Not tk_laeuft(TmTerm, @n(0), 200) : ProcedureReturn "" : EndIf
    tk_startzeile(TmTerm, @z(0), 2000) : ProcedureReturn TwProgrammName(PeekS(@n(0), -1, #PB_UTF8), PeekS(@z(0), -1, #PB_UTF8))
  EndProcedure
  Procedure.s TmOrdner()
    Protected Dim n.a(4100)
    If TmTerm = 0 Or Not tk_ordner(TmTerm, @n(0), 4096) : ProcedureReturn "" : EndIf
    ProcedureReturn SysNfc(PeekS(@n(0), -1, #PB_UTF8))
  EndProcedure

  Procedure.i TmGewaehlt(z.i, s.i)
    Protected a = TmZ1, b = TmS1, c = TmZ2, d = TmS2
    If Not TmWahlAn : ProcedureReturn #False : EndIf
    If a > c Or (a = c And b > d) : Swap a, c : Swap b, d : EndIf
    ProcedureReturn Bool((z > a Or (z = a And s >= b)) And (z < c Or (z = c And s <= d)))
  EndProcedure
  Procedure.s TmZeichenText(c.l)
    Protected n.q = c & $FFFFFFFF
    If n < $20 Or n > $10FFFF : ProcedureReturn " " : EndIf
    If n > $FFFF : n - $10000 : ProcedureReturn Chr($D800 + (n >> 10)) + Chr($DC00 + (n & $3FF)) : EndIf
    ProcedureReturn Chr(n)
  EndProcedure

  Procedure TmMalen()
    Protected z, n, i, j, x, y, t.s, ab, r, cz.l, cs.l, sicht.l, fokus, c.TmZelle, rand
    If TmSicht = 0 Or Not IsGadget(TmGadget) : ProcedureReturn : EndIf
    If Not StartDrawing(CanvasOutput(TmGadget)) : ProcedureReturn : EndIf
    Box(0, 0, OutputWidth(), OutputHeight(), #Tm_Hinten)
    If TmTerm = 0 : StopDrawing() : ProcedureReturn : EndIf
    rand = Int(#Tm_Rand * TmS) : r = tk_rueck(TmTerm) : tk_cursor(TmTerm, @cz, @cs, @sicht) : fokus = Bool(GetActiveGadget() = TmGadget)
    DrawingMode(#PB_2DDrawing_Transparent)
    For z = 0 To TmZeilen - 1
      y = rand + z * TmZH : ab = r - TmVersatz + z
      n = tk_zeile(TmTerm, z, TmVersatz, @TmZ(0), 1000)
      If TmWahlAn
        For i = 0 To n - 1 : If TmGewaehlt(ab, i) : TmZ(i)\Hinten = #Tm_Wahl : TmZ(i)\Vorn = $FFFFFF : TmZ(i)\Art & ~16 : EndIf : Next
      EndIf
      If sicht And fokus And z = cz + TmVersatz And cs >= 0 And cs < n : TmZ(cs)\Hinten = #Tm_Vorn : TmZ(cs)\Vorn = #Tm_Hinten : TmZ(cs)\Art & ~16 : EndIf
      i = 0
      While i < n                                             ; Hintergrund in Läufen gleicher Farbe
        j = i + 1
        If TmZ(i)\Art & 16 : i = j : Continue : EndIf
        While j < n And TmZ(j)\Hinten = TmZ(i)\Hinten And Not TmZ(j)\Art & 16 : j + 1 : Wend
        x = rand + Int(i * TmZB) : Box(x, y, rand + Int(j * TmZB) - x, TmZH, TmZ(i)\Hinten) : i = j
      Wend
      i = 0
      While i < n                                             ; Text ebenso; alles außer lateinischer Schrift einzeln, damit das Raster hält
        CopyStructure(@TmZ(i), @c, TmZelle) : j = i + 1
        If c\Breite = 0 Or (c\Zeichen = ' ' And Not c\Art & 12) : i = j : Continue : EndIf
        t = TmZeichenText(c\Zeichen)
        If c\Zeichen < $250
          While j < n And TmZ(j)\Zeichen < $250 And TmZ(j)\Zeichen >= $20 And TmZ(j)\Breite = 1 And TmZ(j)\Vorn = c\Vorn And (TmZ(j)\Art & 15) = (c\Art & 15) : t + Chr(TmZ(j)\Zeichen) : j + 1 : Wend
        EndIf
        x = rand + Int(i * TmZB)
        DrawingFont(TmSchriften(c\Art & 3)\Id) : DrawText(x, y, t, c\Vorn)
        If c\Art & 4 : Box(x, y + TmZH - Int(2 * TmS), Int((j - i) * TmZB), Int(MaxD(1, TmS)), c\Vorn) : EndIf
        If c\Art & 8 : Box(x, y + TmZH / 2, Int((j - i) * TmZB), Int(MaxD(1, TmS)), c\Vorn) : EndIf
        i = j
      Wend
    Next
    If sicht And Not fokus And cz + TmVersatz < TmZeilen      ; ohne Tasten nur der Rahmen
      DrawingMode(#PB_2DDrawing_Outlined) : Box(rand + Int(cs * TmZB), rand + (cz + TmVersatz) * TmZH, Int(TmZB), TmZH, #Tm_Vorn)
    EndIf
    If TmVersatz                                              ; wo man im Verlauf steht
      DrawingMode(#PB_2DDrawing_Default) : i = OutputHeight() : j = MaxI(Int(24 * TmS), i * TmZeilen / (r + TmZeilen))
      Box(OutputWidth() - Int(6 * TmS), (i - j) * (r - TmVersatz) / MaxI(1, r), Int(4 * TmS), j, $8A8A8A)
    EndIf
    StopDrawing()
  EndProcedure

  Procedure TmRollen(zeilen.i)                                ; > 0 = zurück in den Verlauf
    Protected neu = ClampI(TmVersatz + zeilen, 0, tk_rueck(TmTerm))
    If neu <> TmVersatz : TmVersatz = neu : TmMalen() : EndIf
  EndProcedure
  Procedure TmRad(delta.d, genau.i, x.i, y.i)                 ; x, y in Punkten in der Fläche
    Protected n
    If TmTerm = 0 : ProcedureReturn : EndIf
    TmRadRest + IIfD(genau, delta * TmS / TmZH, Sign(delta) * MaxD(1.0, Abs(delta)) * 3)
    n = Int(TmRadRest) : TmRadRest - n
    If n And Not tk_rad(TmTerm, n, ClampI(Int((y - #Tm_Rand) * TmS) / TmZH, 0, TmZeilen - 1), ClampI(Int((x - #Tm_Rand) * TmS / TmZB), 0, TmSpalten - 1)) : TmRollen(n) : EndIf
  EndProcedure

  Procedure TmGetippt() : TmWahlAn = #False : If TmVersatz : TmVersatz = 0 : TmMalen() : EndIf : EndProcedure
  Procedure.i TmKopieren()
    Protected a = TmZ1, b = TmS1, c = TmZ2, d = TmS2, *p, n, platz
    If TmTerm = 0 Or Not TmWahlAn : ProcedureReturn #False : EndIf
    If a > c Or (a = c And b > d) : Swap a, c : Swap b, d : EndIf
    platz = (c - a + 1) * (TmSpalten * 4 + 1) + 16 : *p = AllocateMemory(platz) : If *p = 0 : ProcedureReturn #False : EndIf
    n = tk_text(TmTerm, a, b, c, d, *p, platz)
    If n > 0 : TmAblegen(PeekS(*p, n, #PB_UTF8 | #PB_ByteLength)) : EndIf
    FreeMemory(*p) : ProcedureReturn Bool(n > 0)
  EndProcedure
  Procedure TmEinfuegen(text.s)
    Protected *p
    If TmTerm = 0 Or text = "" : ProcedureReturn : EndIf
    *p = UTF8(text) : tk_einfuegen(TmTerm, *p, MemorySize(*p) - 1) : FreeMemory(*p) : TmGetippt()
  EndProcedure
  Procedure.i TmKlammer() : ProcedureReturn Bool(TmTerm And tk_klammer(TmTerm)) : EndProcedure
  Procedure.s TmText()                                        ; alles, für Prüfungen
    Protected *p = AllocateMemory(4000000), t.s
    If *p And TmTerm : t = PeekS(*p, tk_text(TmTerm, 0, 0, tk_rueck(TmTerm) + TmZeilen, 9999, *p, 4000000), #PB_UTF8 | #PB_ByteLength) : EndIf
    If *p : FreeMemory(*p) : EndIf
    ProcedureReturn t
  EndProcedure

  ; --- Tasten: eine eigene Unterklasse nur für diese Fläche, die anderen Canvas-Gadgets bleiben, wie sie sind ---
  Procedure.i TmDruck(ereignis.i)
    Protected m.q = CocoaMessage(0, ereignis, "modifierFlags"), code = CocoaMessage(0, ereignis, "keyCode") & $FFFF, z, n, t.s
    If m & (1 << 20)                                          ; Cmd
      n = CocoaMessage(0, ereignis, "charactersIgnoringModifiers") : If n : n = CocoaMessage(0, n, "UTF8String") : If n : t = LCase(PeekS(n, -1, #PB_UTF8)) : EndIf : EndIf
      Select t
        Case "c" : TmKopieren()
        Case "v" : TmWunsch = #Tm_Einfuegen
        Case "+", "=" : TmWunsch = #Tm_Groesser
        Case "-" : TmWunsch = #Tm_Kleiner
        Case "0" : TmWunsch = #Tm_Normal
        Default : ProcedureReturn #False
      EndSelect
      ProcedureReturn #True
    EndIf
    If TmTerm = 0 Or Not tk_lebt(TmTerm) : If code = 36 Or code = 76 : TmWunsch = #Tm_Neustart : EndIf : ProcedureReturn #True : EndIf
    z = Bool(m & (1 << 17)) | (Bool(m & (1 << 19)) << 1) | (Bool(m & (1 << 18)) << 2) | (Bool(m & (1 << 16)) << 4)
    Select tk_druck(TmTerm, code, z)
      Case 1 : TmGetippt()
      Case 2 : TmRollen(TmZeilen - 1)
      Case 3 : TmRollen(1 - TmZeilen)
      Case 4 : TmRollen(1000000)
      Case 5 : TmRollen(-1000000)
    EndSelect
    ProcedureReturn #True
  EndProcedure
  ProcedureC TmTasteRunter(self.i, cmd.i, ereignis.i)
    If self = TmSicht : TmDruck(ereignis) : ElseIf TmTasteAlt : TmTasteAlt(self, cmd, ereignis) : EndIf
  EndProcedure
  ProcedureC.i TmGleichwertig(self.i, cmd.i, ereignis.i)      ; kommt vor dem Menü der App: Cmd+C und Cmd+V, F-Tasten
    Protected w = CocoaMessage(0, self, "window"), code = CocoaMessage(0, ereignis, "keyCode") & $FFFF, m.q = CocoaMessage(0, ereignis, "modifierFlags")
    If w = 0 Or CocoaMessage(0, w, "firstResponder") <> self Or self <> TmSicht : ProcedureReturn #False : EndIf
    Select code
      Case 122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111, 36, 53, 48, 125, 124 : If Not m & (1 << 20) : ProcedureReturn TmDruck(ereignis) : EndIf
    EndSelect
    If m & (1 << 20) Or m & (1 << 18) : ProcedureReturn TmDruck(ereignis) : EndIf
    ProcedureReturn #False
  EndProcedure
  ProcedureC TmMenueKopieren(self.i, cmd.i, von.i) : TmKopieren() : EndProcedure
  ProcedureC TmMenueEinfuegen(self.i, cmd.i, von.i) : TmWunsch = #Tm_Einfuegen : EndProcedure

  Procedure TmFlaecheNeu(nr.i)
    Protected alt
    CanvasGadget(nr, 0, 60, 300, 200, #PB_Canvas_Keyboard) : TmGadget = nr : TmSicht = GadgetID(nr)
    SetGadgetAttribute(nr, #PB_Canvas_Cursor, #PB_Cursor_IBeam)
    alt = MacObjectGetClass(TmSicht)
    If TmKlasse = 0
      TmTasteAlt = MacClassGetImplementation(alt, MacSelRegister("keyDown:"))
      TmKlasse = MacObjcAllocateClassPair(alt, "SpbTerminalSicht", 0)
      If TmKlasse
        MacClassAddMethod(TmKlasse, MacSelRegister("keyDown:"), @TmTasteRunter(), "v@:@") : MacClassAddMethod(TmKlasse, MacSelRegister("performKeyEquivalent:"), @TmGleichwertig(), "c@:@")
        MacClassAddMethod(TmKlasse, MacSelRegister("copy:"), @TmMenueKopieren(), "v@:@") : MacClassAddMethod(TmKlasse, MacSelRegister("paste:"), @TmMenueEinfuegen(), "v@:@")
        MacObjcRegisterClassPair(TmKlasse)
      EndIf
    EndIf
    If TmKlasse : TmKlasseSetzen(TmSicht, TmKlasse) : EndIf
  EndProcedure
  Procedure TmFlaecheWeg(nr.i) : If IsGadget(nr) : FreeGadget(nr) : EndIf : TmSicht = 0 : TmGadget = -1 : TmZieht = #False : EndProcedure

  Procedure TmPlatz(b.i, h.i)                                 ; Größe in Punkten
    TmB = b : TmH = h : If TmSicht = 0 : ProcedureReturn : EndIf
    TmSpalten = ClampI(Int((b - 2 * #Tm_Rand) * TmS / TmZB), 4, 1000) : TmZeilen = ClampI(Int((h - 2 * #Tm_Rand) * TmS) / TmZH, 2, 500)
    If TmTerm : tk_groesse(TmTerm, TmZeilen, TmSpalten) : TmVersatz = ClampI(TmVersatz, 0, tk_rueck(TmTerm)) : TmWahlAn = #False : EndIf
    TmMalen()
  EndProcedure
  Procedure TmSchrift(punkte.i)
    Protected i
    TmPunkte = ClampI(punkte, 9, 32) : If TmSicht = 0 : ProcedureReturn : EndIf
    For i = 0 To 3 : SchriftLaden(@TmSchriften(i), "Menlo", TmPunkte, i & 1, i & 2) : Next
    If StartDrawing(CanvasOutput(TmGadget))
      TmS = MaxD(1, OutputWidth() / MaxD(1, GadgetWidth(TmGadget)))
      DrawingFont(TmSchriften(0)\Id) : TmZB = MaxD(3, TextWidth(LSet("", 100, "M")) / 100) : TmZH = MaxI(6, TextHeight("Äg|")) : StopDrawing()
    EndIf
    TmPlatz(TmB, TmH)
  EndProcedure
  Procedure TmFokus() : If TmSicht : SetActiveGadget(TmGadget) : TmMalen() : EndIf : EndProcedure
  Procedure.i TmHatFokus()
    Protected w : If TmSicht = 0 : ProcedureReturn #False : EndIf
    w = CocoaMessage(0, TmSicht, "window") : ProcedureReturn Bool(w And CocoaMessage(0, w, "firstResponder") = TmSicht)
  EndProcedure

  Procedure.s TmStarten(ordner.s, shell.s, eingabe.s)
    Protected e, *p, sprache.s = PeekS(CocoaMessage(0, CocoaMessage(0, CocoaMessage(0, 0, "NSLocale currentLocale"), "localeIdentifier"), "UTF8String"), -1, #PB_UTF8)
    If TmTerm : tk_weg(TmTerm) : EndIf
    TmTerm = tk_neu(TmZeilen, TmSpalten, #Tm_Rueckzeilen) : If TmTerm = 0 : ProcedureReturn "Kein Arbeitsspeicher frei." : EndIf
    tk_farben(TmTerm, #Tm_Vorn, #Tm_Hinten, @TmFarbe(0)) : TmVersatz = 0 : TmRueckAlt = 0 : TmWahlAn = #False : TmRadRest = 0
    e = tk_start(TmTerm, ordner, shell, "", StringField(sprache, 1, "@") + ".UTF-8")
    If e : tk_weg(TmTerm) : TmTerm = 0 : ProcedureReturn "Die Shell „" + shell + "“ ließ sich nicht starten (Fehler " + Str(e) + ")." : EndIf
    If eingabe <> "" : *p = UTF8(eingabe) : tk_erst(TmTerm, *p, MemorySize(*p) - 1) : FreeMemory(*p) : EndIf
    TmMalen() : ProcedureReturn ""
  EndProcedure
  Procedure.i TmTakt()
    Protected was, r
    If TmTerm = 0 : ProcedureReturn 0 : EndIf
    was = tk_takt(TmTerm, 262144)
    If was & #Tm_Neu
      r = tk_rueck(TmTerm)
      If TmVersatz : TmVersatz = ClampI(TmVersatz + r - TmRueckAlt, 0, r) : EndIf      ; wer zurückgeblättert hat, bleibt an seiner Stelle
      If r >= #Tm_Rueckzeilen And Not TmZieht : TmWahlAn = #False : EndIf              ; ab hier rutschen die Zeilennummern
      TmRueckAlt = r : TmMalen()
    EndIf
    ProcedureReturn was
  EndProcedure
  Procedure TmBeenden() : If TmTerm : tk_ende(TmTerm) : EndIf : EndProcedure
  Procedure TmWeg()
    Protected i
    If TmTerm : tk_weg(TmTerm) : TmTerm = 0 : EndIf
    TmVersatz = 0 : TmWahlAn = #False : For i = 0 To 3 : SchriftFreigeben(@TmSchriften(i)) : Next
  EndProcedure

  ; Maus, x und y in Punkten innerhalb der Fläche. #True = Menü zeigen
  Procedure.i TmMaus(typ.i, x.i, y.i)
    Protected s = ClampI(Int((x - #Tm_Rand) * TmS / TmZB), 0, TmSpalten - 1), z, i, n
    If TmTerm = 0 : ProcedureReturn #False : EndIf
    z = tk_rueck(TmTerm) - TmVersatz + ClampI(Int((y - #Tm_Rand) * TmS) / TmZH, 0, TmZeilen - 1)
    Select typ
      Case #PB_EventType_LeftButtonDown : TmKlickAn = TmHatFokus() : TmFokus() : TmZieht = #True : TmZ1 = z : TmS1 = s : TmZ2 = z : TmS2 = s : If TmWahlAn : TmWahlAn = #False : TmMalen() : EndIf
      Case #PB_EventType_MouseMove
        If TmZieht And (z <> TmZ2 Or s <> TmS2) : TmZ2 = z : TmS2 = s : TmWahlAn = #True : TmMalen() : EndIf
      Case #PB_EventType_LeftButtonUp                         ; nur geklickt, nichts markiert: gehört Programmen wie vim. Der erste Klick holt nur die Tasten her
        If TmZieht And TmKlickAn And Not TmWahlAn And TmVersatz = 0 : tk_klick(TmTerm, z - tk_rueck(TmTerm), s) : EndIf
        TmZieht = #False
      Case #PB_EventType_LeftDoubleClick                      ; ganzes Wort, dazu gehört ein Pfad
        n = tk_zeile(TmTerm, z - tk_rueck(TmTerm) + TmVersatz, TmVersatz, @TmZ(0), 1000)
        If s < n And TmZ(s)\Zeichen > ' '
          TmS1 = s : TmS2 = s : TmZ1 = z : TmZ2 = z
          While TmS1 > 0 And TmZ(TmS1 - 1)\Zeichen > ' ' : TmS1 - 1 : Wend
          While TmS2 < n - 1 And TmZ(TmS2 + 1)\Zeichen > ' ' : TmS2 + 1 : Wend
          TmWahlAn = #True : TmZieht = #False : TmMalen()
        EndIf
      Case #PB_EventType_RightClick : ProcedureReturn #True
      Case #PB_EventType_Focus, #PB_EventType_LostFocus : TmMalen()
    EndSelect
    ProcedureReturn #False
  EndProcedure
  Procedure.i TmHatWahl() : ProcedureReturn TmWahlAn : EndProcedure
  Procedure TmFenster(fenster.i) : EndProcedure

CompilerElse
  ; --- Linux: libvte malt, rollt, kopiert und nimmt die Tasten selbst -------------------------------------------------------------------
  ImportC "-lgtk-3"
    TmGtkWeiter.l(*fenster, *ereignis) As "gtk_window_propagate_key_event"
    TmGtkRandLinks(*teil, b.l) As "gtk_widget_set_margin_start"
    TmGtkRandOben(*teil, h.l) As "gtk_widget_set_margin_top"
    TmGtkFenster.i(*teil) As "gtk_widget_get_window"
  EndImport
  ImportC "-lgdk-3"
    TmGdkKinder.i(*fenster) As "gdk_window_get_children"
    TmGdkBesitzer(*fenster, *wem) As "gdk_window_get_user_data"
    TmGdkBesitz(*fenster, *wer) As "gdk_window_set_user_data"
    TmGdkIstWeg.l(*fenster) As "gdk_window_is_destroyed"
    TmGdkWeg(*fenster) As "gdk_window_destroy"
  EndImport
  ImportC "-lpango-1.0"
    TmPangoSchrift.i(name.p-utf8) As "pango_font_description_from_string"
    TmPangoFrei(*schrift) As "pango_font_description_free"
  EndImport
  ImportC "-lglib-2.0"
    TmGFrei(*p) As "g_free"
    TmGListeWeg(*liste) As "g_list_free"
  EndImport
  ImportC ""
    TmVordergrund.l(fd.l) As "tcgetpgrp"
    TmTermios.l(fd.l, *zustand) As "tcgetattr"
  EndImport
  PrototypeC.i TmF0()
  PrototypeC.i TmF1(*a)
  PrototypeC TmFWahl(*a, wert.l)
  PrototypeC TmFLang(*a, wert.i)
  PrototypeC TmFBytes(*a, *daten, n.i)
  PrototypeC TmFText(*a, text.p-utf8)
  PrototypeC TmFFarben(*a, *vorn, *hinten, *palette, n.i)
  PrototypeC.i TmFHolen(*a, *b, *c, *d)
  PrototypeC.l TmFStart(*a, art.l, ordner.p-utf8, *argumente, *umgebung, wie.l, *ruf, *daten, *pid, *abbruch, *fehler)
  Global TmBibliothek.i, TmSicht.i, TmPid.l, TmEnde.i, TmErst.s, TmErstBis.q
  Global Tm_eingeben.TmFBytes, Tm_einfuegen.TmFText, Tm_pty.TmF1, Tm_fd.TmF1, Tm_wahl.TmF1, Tm_kopieren.TmFWahl

  Procedure.i TmBereit()
    If TmBibliothek : ProcedureReturn #True : EndIf
    TmBibliothek = OpenLibrary(#PB_Any, "libvte-2.91.so.0")
    If TmBibliothek = 0 : TmGrund = "Dafür fehlt das Paket „libvte-2.91-0“. Im Terminal des Systems: sudo apt install libvte-2.91-0" : ProcedureReturn #False : EndIf
    Tm_eingeben = GetFunction(TmBibliothek, "vte_terminal_feed_child") : Tm_einfuegen = GetFunction(TmBibliothek, "vte_terminal_paste_text")
    Tm_pty = GetFunction(TmBibliothek, "vte_terminal_get_pty") : Tm_fd = GetFunction(TmBibliothek, "vte_pty_get_fd")
    Tm_wahl = GetFunction(TmBibliothek, "vte_terminal_get_has_selection") : Tm_kopieren = GetFunction(TmBibliothek, "vte_terminal_copy_clipboard_format")
    If Tm_eingeben And Tm_einfuegen And Tm_pty And Tm_fd And Tm_wahl And Tm_kopieren And GetFunction(TmBibliothek, "vte_terminal_spawn_sync") : ProcedureReturn #True : EndIf
    CloseLibrary(TmBibliothek) : TmBibliothek = 0 : TmGrund = "Die Terminal-Ansicht des Systems (libvte) ist zu alt." : ProcedureReturn #False
  EndProcedure

  Procedure.i TmLebt() : ProcedureReturn Bool(TmSicht And TmPid > 0 And Not TmEnde) : EndProcedure
  Procedure.s TmDatei(pfad.s, bytes.i = 4000, fuerNull.i = 0) ; kleine Datei aus /proc; dort trennen Nullbytes die Wörter
    Protected f = ReadFile(#PB_Any, pfad, #PB_File_SharedRead | #PB_File_SharedWrite), *p, n, i, t.s
    If f = 0 : ProcedureReturn "" : EndIf
    *p = AllocateMemory(bytes + 2) : If *p : n = ReadData(f, *p, bytes) : For i = 0 To n - 1 : If PeekA(*p + i) = 0 : PokeA(*p + i, fuerNull) : EndIf : Next : If n > 0 : t = PeekS(*p, n, #PB_UTF8 | #PB_ByteLength) : EndIf : FreeMemory(*p) : EndIf
    CloseFile(f) : ProcedureReturn t
  EndProcedure
  Procedure.i TmTot(pid.i)                                    ; weg oder nur noch nicht abgeholt
    Protected t.s = TmDatei("/proc/" + Str(pid) + "/stat") : ProcedureReturn Bool(t = "" Or Left(Trim(StringField(t, CountString(t, ")") + 1, ")")), 1) = "Z")
  EndProcedure
  Procedure.i TmSitzung(pid.i)                                ; 0 = weg; Felder hinter dem Namen: Zustand, Elternteil, Gruppe, Sitzung
    Protected t.s = TmDatei("/proc/" + Str(pid) + "/stat") : ProcedureReturn Val(StringField(Trim(StringField(t, CountString(t, ")") + 1, ")")), 4, " "))
  EndProcedure
  Procedure.i TmVorn()                                        ; Prozessgruppe, die gerade die Tasten hat
    Protected p : If Not TmLebt() : ProcedureReturn 0 : EndIf
    p = Tm_pty(TmSicht) : If p = 0 : ProcedureReturn 0 : EndIf
    ProcedureReturn TmVordergrund(Tm_fd(p))
  EndProcedure
  Procedure.i TmKind()                                        ; erstes Programm, das die Shell gestartet hat
    Protected t.s = Trim(TmDatei("/proc/" + Str(TmPid) + "/task/" + Str(TmPid) + "/children")), i, v
    For i = 1 To CountString(t, " ") + 1 : v = Val(StringField(t, i, " ")) : If v And Not TmTot(v) : ProcedureReturn v : EndIf : Next
    ProcedureReturn 0
  EndProcedure
  Procedure.s TmLaeuft()
    Protected v = TmVorn()
    If Not TmLebt() : ProcedureReturn "" : EndIf
    If v <= 1 Or v = TmPid : v = TmKind() : EndIf             ; Angehaltenes (Strg+Z) zählt auch
    If v = 0 : ProcedureReturn "" : EndIf
    ProcedureReturn TwProgrammName(Trim(TmDatei("/proc/" + Str(v) + "/comm"), #LF$), TmDatei("/proc/" + Str(v) + "/cmdline", 2000, #LF))
  EndProcedure
  Procedure.s TmOrdner()
    Protected Dim n.a(4100), k
    If Not TmLebt() : ProcedureReturn "" : EndIf
    k = SysReadlink("/proc/" + Str(TmPid) + "/cwd", @n(0), 4096) : If k <= 0 : ProcedureReturn "" : EndIf
    ProcedureReturn PeekS(@n(0), k, #PB_UTF8 | #PB_ByteLength)
  EndProcedure

  Procedure TmKopieren() : If TmSicht And Tm_wahl(TmSicht) & $FFFFFFFF : Tm_kopieren(TmSicht, 1) : EndIf : EndProcedure
  Procedure.i TmHatWahl() : ProcedureReturn Bool(TmSicht And Tm_wahl(TmSicht) & $FFFFFFFF) : EndProcedure
  Procedure TmEinfuegen(text.s) : If TmSicht And text <> "" : Tm_einfuegen(TmSicht, text) : EndIf : EndProcedure
  Procedure.i TmKlammer()                                     ; libvte verrät nicht, ob Eingefügtes erkannt wird: nach dem Namen gehen
    Protected v = TmVorn() : If v <= 1 : ProcedureReturn #False : EndIf
    ProcedureReturn TwKlammerBekannt(TwProgrammName(Trim(TmDatei("/proc/" + Str(v) + "/comm"), #LF$), TmDatei("/proc/" + Str(v) + "/cmdline", 2000, #LF)))
  EndProcedure
  Procedure.s TmText()
    Protected holen.TmFHolen = GetFunction(TmBibliothek, "vte_terminal_get_text"), *p, t.s
    If TmSicht And holen : *p = holen(TmSicht, 0, 0, 0) : If *p : t = PeekS(*p, -1, #PB_UTF8) : TmGFrei(*p) : EndIf : EndIf
    ProcedureReturn t
  EndProcedure

  ; Fenster-Kürzel (F1 bis F8, Strg+F, Strg+S …) kämen sonst vor dem Terminal dran. GdkEventKey: Umschalttasten bei 24, Taste bei 28
  ProcedureC.l TmTasteRunter(*fenster, *e, daten.i)
    Protected m, k
    If TmSicht = 0 Or Not WaGtkHatFokus(TmSicht) : ProcedureReturn #False : EndIf
    m = PeekL(*e + 24) & $FFFFFFFF : k = PeekL(*e + 28) & $FFFFFFFF
    If Not TmLebt() : If k = $FF0D Or k = $FF8D : TmWunsch = #Tm_Neustart : EndIf : ProcedureReturn #True : EndIf
    If m & 4 And m & 1                                        ; Strg+Umschalt
      If k = 'C' Or k = 'c' : TmKopieren() : ProcedureReturn #True : EndIf
      If k = 'V' Or k = 'v' : TmWunsch = #Tm_Einfuegen : ProcedureReturn #True : EndIf
    EndIf
    If m & 4
      Select k
        Case '+', $FFAB : TmWunsch = #Tm_Groesser : ProcedureReturn #True
        Case '-', $FFAD : TmWunsch = #Tm_Kleiner : ProcedureReturn #True
        Case '0', $FFB0 : TmWunsch = #Tm_Normal : ProcedureReturn #True
      EndSelect
    EndIf
    TmGtkWeiter(*fenster, *e) : ProcedureReturn #True
  EndProcedure
  ; Rechte Taste (GdkEventButton, Nummer bei 52): Menü erst beim Loslassen, sonst macht das Loslassen es gleich wieder zu
  ProcedureC.l TmMausRunter(*sicht, *e, daten.i) : ProcedureReturn Bool(PeekL(*e + 52) = 3) : EndProcedure
  ProcedureC.l TmMausHoch(*sicht, *e, daten.i) : If PeekL(*e + 52) = 3 : TmWunsch = #Tm_Menue : ProcedureReturn #True : EndIf : ProcedureReturn #False : EndProcedure
  ProcedureC TmBeendet(*sicht, status.l, daten.i) : TmEnde = #True : EndProcedure
  Procedure TmFenster(fenster.i) : WaVerbinden(WindowID(fenster), "key-press-event", @TmTasteRunter(), 0, 0, 0) : EndProcedure

  Procedure TmPlatz(b.i, h.i) : If TmSicht : WaGtkMass(TmSicht, MaxI(40, b - 10), MaxI(40, h - 8)) : EndIf : EndProcedure
  Procedure TmSchrift(punkte.i)
    Protected setzen.TmFLang, s
    TmPunkte = ClampI(punkte, 9, 32) : If TmSicht = 0 : ProcedureReturn : EndIf
    setzen = GetFunction(TmBibliothek, "vte_terminal_set_font") : s = TmPangoSchrift("Monospace " + StrD(TmPunkte * 0.78, 1))      ; Punkte wie in der Dateiliste
    If setzen And s : setzen(TmSicht, s) : EndIf
    If s : TmPangoFrei(s) : EndIf
  EndProcedure
  Procedure TmGdkFarbe(*z, f.i)
    Protected i, w
    For i = 0 To 2 : w = f >> (8 * i) & 255 : PokeD(*z + 8 * i, w / 255.0) : Next : PokeD(*z + 24, 1)
  EndProcedure
  Procedure.i TmSichtNeu()
    Protected neu.TmF0 = GetFunction(TmBibliothek, "vte_terminal_new"), lang.TmFLang, wahl.TmFWahl, farben.TmFFarben, *f, i
    TmSicht = neu() : If TmSicht = 0 : ProcedureReturn #False : EndIf
    WaVersenken(TmSicht)
    lang = GetFunction(TmBibliothek, "vte_terminal_set_scrollback_lines") : If lang : lang(TmSicht, #Tm_Rueckzeilen) : EndIf
    wahl = GetFunction(TmBibliothek, "vte_terminal_set_audible_bell") : If wahl : wahl(TmSicht, 0) : EndIf
    wahl = GetFunction(TmBibliothek, "vte_terminal_set_scroll_on_keystroke") : If wahl : wahl(TmSicht, 1) : EndIf
    wahl = GetFunction(TmBibliothek, "vte_terminal_set_cursor_blink_mode") : If wahl : wahl(TmSicht, 2) : EndIf      ; 2 = steht still, ist also immer zu sehen
    TmGtkRandLinks(TmSicht, 8) : TmGtkRandOben(TmSicht, 6)
    farben = GetFunction(TmBibliothek, "vte_terminal_set_colors") : *f = AllocateMemory(18 * 32)
    If farben And *f
      TmGdkFarbe(*f, #Tm_Vorn) : TmGdkFarbe(*f + 32, #Tm_Hinten) : For i = 0 To 15 : TmGdkFarbe(*f + 64 + i * 32, TmFarbe(i)) : Next
      farben(TmSicht, *f, *f + 32, *f + 64, 16)
    EndIf
    If *f : FreeMemory(*f) : EndIf
    WaVerbinden(TmSicht, "child-exited", @TmBeendet(), 0, 0, 0) : WaVerbinden(TmSicht, "button-press-event", @TmMausRunter(), 0, 0, 0) : WaVerbinden(TmSicht, "button-release-event", @TmMausHoch(), 0, 0, 0)
    ProcedureReturn #True
  EndProcedure
  Procedure TmHinein()
    If TmSicht And IsGadget(TmGadget) And WaGtkEltern(TmSicht) = 0 : WaGtkMass(TmSicht, MaxI(40, GadgetWidth(TmGadget) - 10), MaxI(40, GadgetHeight(TmGadget) - 8)) : WaGtkDazu(GadgetID(TmGadget), TmSicht) : WaGtkZeigen(TmSicht) : EndIf
  EndProcedure
  Procedure TmFlaecheNeu(nr.i)
    ContainerGadget(nr, 0, 60, 300, 200, #PB_Container_BorderLess) : CloseGadgetList() : SetGadgetColor(nr, #PB_Gadget_BackColor, #Tm_Hinten)
    TmGadget = nr : TmHinein()
  EndProcedure
  Procedure TmFlaecheWeg(nr.i)
    If TmSicht And WaGtkEltern(TmSicht) : WaGtkHeraus(WaGtkEltern(TmSicht), TmSicht) : EndIf
    If IsGadget(nr) : FreeGadget(nr) : EndIf
    TmGadget = -1
  EndProcedure
  Procedure TmFokus() : If TmSicht : WaGtkFokus(TmSicht) : EndIf : EndProcedure
  Procedure.i TmHatFokus() : ProcedureReturn Bool(TmSicht And WaGtkHatFokus(TmSicht)) : EndProcedure

  Procedure TmBeenden()                                       ; wie tk_ende: erst bitten, höchstens rund 1 s warten, dann hart
    Protected v = TmVorn(), pid = TmPid, i
    If pid <= 1 Or TmEnde : TmPid = 0 : ProcedureReturn : EndIf
    If v = pid Or v <= 1 : v = 0 : EndIf
    If v : SysKill(-v, 1) : SysKill(-v, 18) : EndIf
    SysKill(-pid, 1) : SysKill(-pid, 18)
    For i = 1 To 100 : If TmTot(pid) : Break : EndIf : Delay(10) : Next
    If Not TmTot(pid) : SysKill(-pid, 9) : EndIf              ; erst die Shell, sonst startet sie noch den nächsten Befehl
    If v And Not TmTot(v) And TmSitzung(v) = pid : SysKill(-v, 9) : EndIf      ; die Nummer kann inzwischen einem anderen gehören
    TmPid = 0
  EndProcedure
  ; libvte lässt sein unsichtbares Mausfenster stehen, solange der Behälter bleibt. Steht der Zeiger darin, meldet GTK danach „Zeiger
  ; verlässt“ an die freigegebene Ansicht und stürzt ab (gefunden am 26.12.2026). Darum räumen wir es selbst weg.
  Procedure TmSichtWeg()
    Protected v = TmSicht, w, *liste, *k, wer, NewList rest.i() : If v = 0 : ProcedureReturn : EndIf
    TmSicht = 0 : w = TmGtkFenster(v)
    If w : *liste = TmGdkKinder(w) : EndIf
    *k = *liste
    While *k                                                  ; GList: Inhalt bei 0, nächstes Glied bei 8
      wer = 0 : TmGdkBesitzer(PeekI(*k), @wer) : If wer = v : AddElement(rest()) : rest() = WaHalten(PeekI(*k)) : EndIf
      *k = PeekI(*k + 8)
    Wend
    If *liste : TmGListeWeg(*liste) : EndIf
    WaGtkZerstoeren(v)
    ForEach rest() : If TmGdkIstWeg(rest()) & $FFFFFFFF = 0 : TmGdkBesitz(rest(), 0) : TmGdkWeg(rest()) : EndIf : WaLoslassen(rest()) : Next
    WaLoslassen(v)
  EndProcedure
  Procedure TmWeg() : TmBeenden() : TmSichtWeg() : EndProcedure

  Procedure.s TmStarten(ordner.s, shell.s, eingabe.s)
    Protected starten.TmFStart = GetFunction(TmBibliothek, "vte_terminal_spawn_sync"), *shell, Dim arg.i(1), *fehler, ok, t.s
    TmBeenden() : TmSichtWeg() : TmEnde = #False
    If Not TmSichtNeu() : ProcedureReturn "Das System gibt keine Terminal-Ansicht her." : EndIf
    TmSchrift(TmPunkte) : TmHinein()
    *shell = UTF8(shell) : arg(0) = *shell
    ok = starten(TmSicht, 0, ordner, @arg(0), 0, 0, 0, 0, @TmPid, 0, @*fehler)
    FreeMemory(*shell) : TmErst = ""
    If Not ok
      t = "Die Shell „" + shell + "“ ließ sich nicht starten." : If *fehler And PeekI(*fehler + 8) : t + #LF$ + PeekS(PeekI(*fehler + 8), -1, #PB_UTF8) : EndIf
      TmPid = 0 : ProcedureReturn t
    EndIf
    TmErst = eingabe : TmErstBis = ElapsedMilliseconds() + 2000 : ProcedureReturn ""
  EndProcedure
  Procedure.i TmLage()                                        ; wie lage() in termkern.c: 2 = Eingabezeile da, 1 = Shell ohne erkennbare Zeile, 0 = etwas anderes liest gerade
    Protected Dim z.a(200), l, *p = Tm_pty(TmSicht)
    If *p = 0 Or TmVorn() <> TmPid : ProcedureReturn 0 : EndIf
    If TmTermios(Tm_fd(*p), @z(0)) <> 0 : ProcedureReturn 0 : EndIf
    l = PeekL(@z(0) + 12)                                     ; c_lflag: 2 = ganze Zeilen, 8 = Echo
    If l & 10 = 0 : ProcedureReturn 2 : EndIf
    ProcedureReturn Bool(l & 2 And TmKind() = 0)
  EndProcedure
  Procedure.i TmTakt()
    Protected *p, l
    If TmErst <> "" And TmLebt()
      l = TmLage() : If l = 0 : TmErstBis = ElapsedMilliseconds() + 2000 : EndIf                 ; die Frist zählt erst, wenn niemand sonst liest
      If l = 2 Or (l And ElapsedMilliseconds() > TmErstBis) : *p = UTF8(TmErst) : TmErst = "" : Tm_eingeben(TmSicht, *p, MemorySize(*p) - 1) : FreeMemory(*p) : EndIf
    EndIf
    ProcedureReturn IIfI(Bool(TmSicht And TmEnde And TmPid), #Tm_Zuende, 0)
  EndProcedure
  Procedure.i TmMaus(typ.i, x.i, y.i) : ProcedureReturn #False : EndProcedure
  Procedure TmMalen() : EndProcedure
  Procedure TmRad(delta.d, genau.i, x.i, y.i) : EndProcedure
CompilerEndIf
