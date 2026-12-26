; ui/internet.pbi – Internet-Schnellwahl: bis zu drei eigene Seiten, über den Dateifenstern oder im eigenen Fenster (Claude, 23.12.2026)
; Die Seite selbst zeigt src/plattform/webansicht.pbi. Hier stehen Kopfleiste, Fläche, Fensterwechsel und die Sperre für Menüpunkte,
; die sonst auf die verdeckten Dateilisten wirkten. Kein Browser: keine Tabs, keine Adresszeile, keine Downloads.
EnableExplicit

#Fenster_Internet = 6
#In_Zeitgeber = 14

Enumeration InKnopf
  #In_Zurueck
  #In_Vor
  #In_Neu
  #In_Seite0
  #In_Seite1
  #In_Seite2
  #In_Browser
  #In_Fenster
  #In_Zu
  #In_Knoepfe
EndEnumeration

Structure InFeld
  X.i
  Y.i
  B.i
  H.i
EndStructure

Global InArt.i                                                ; 0 zu, 1 im Hauptfenster, 2 eigenes Fenster
Global InNr.i, InStand.WaStand, InGrund.s                     ; InGrund: warum es hier gar nicht geht
Global InFlaeche.i, InLeer.i                                  ; Behälter der Seite; InLeer: statt ihrer steht ein Hinweis da
Global InRestAb.q                                             ; nach dem Schließen: ab dann den letzten Prozess von WebKit beenden, 0 = nichts zu tun
Global InMeldung.s, InMeldungBis.q, InTippNr.i = -1
Global Dim InF.InFeld(#In_Knoepfe), InHover.i = -1, InKopfH.i = 60, InZeileY.i, InKurz.i
Global InX.i, InY.i, InB.i, InH.i
Global InNurMerken.i, InGemerkt.s                             ; Selbsttest: Adresse merken statt den Browser zu öffnen

Declare OpAktualisieren()
Declare.i TeFenster()
Declare InZeichnen()
Declare InTakt()

Procedure.i InOffen() : ProcedureReturn Bool(InArt <> 0) : EndProcedure
Procedure.i InImHaupt() : ProcedureReturn Bool(InArt = 1) : EndProcedure
Procedure.i InFenster() : ProcedureReturn IIfI(Bool(InArt = 2), #Fenster_Internet, #Fenster) : EndProcedure
Procedure.i InZahl() : ProcedureReturn MinI(#Se_Zahl, ListSize(Einst\Webseiten())) : EndProcedure

Procedure.s InSeiteName(nr.i)
  If nr >= InZahl() Or Not SelectElement(Einst\Webseiten(), nr) : ProcedureReturn "" : EndIf
  ProcedureReturn SeName(Einst\Webseiten()\Name, SeAdresse(Einst\Webseiten()\Adresse))
EndProcedure
Procedure.s InSeiteAdresse(nr.i)
  If nr >= InZahl() Or Not SelectElement(Einst\Webseiten(), nr) : ProcedureReturn "" : EndIf
  ProcedureReturn SeAdresse(Einst\Webseiten()\Adresse)
EndProcedure
Procedure.s InAdresse()                                       ; was gerade gezeigt wird oder gezeigt werden sollte
  If InStand\Fehler <> "" And WaErlaubt(WaFehlerAdresse) : ProcedureReturn WaFehlerAdresse : EndIf
  If InStand\Adresse <> "" And InStand\Adresse <> "about:blank" : ProcedureReturn InStand\Adresse : EndIf
  ProcedureReturn InSeiteAdresse(InNr)
EndProcedure
Procedure.s InFehler() : ProcedureReturn IIfS(Bool(InGrund <> ""), InGrund, InStand\Fehler) : EndProcedure

Procedure InFokus()
  If Not InOffen() Or DialogOffen : ProcedureReturn : EndIf
  If InLeer : SetActiveGadget(#G_InLeer) : Else : WaFokus() : EndIf      ; steht nur ein Hinweis da, dürfen die Tasten nicht bei der verdeckten Liste bleiben
EndProcedure

Procedure InMelden(text.s)
  InMeldung = text : InMeldungBis = ElapsedMilliseconds() + 6000 : InZeichnen()
EndProcedure

; --- Kopfleiste ------------------------------------------------------------------------------------------------------------
Procedure.s InKnopfText(i.i)
  Select i
    Case #In_Seite0 To #In_Seite2 : ProcedureReturn InSeiteName(i - #In_Seite0)
    Case #In_Browser : ProcedureReturn "Im Browser"
    Case #In_Fenster : ProcedureReturn IIfS(Bool(InArt = 2), "Einrasten", "Eigenes Fenster")
    Case #In_Zu : ProcedureReturn "✕"
  EndSelect
  ProcedureReturn ""
EndProcedure

Procedure.s InKnopfTipp(i.i)
  Select i
    Case #In_Zurueck : ProcedureReturn "Zurück"
    Case #In_Vor : ProcedureReturn "Vor"
    Case #In_Neu : ProcedureReturn "Neu laden"
    Case #In_Seite0 To #In_Seite2 : ProcedureReturn SeRechner(InSeiteAdresse(i - #In_Seite0))
    Case #In_Browser : ProcedureReturn "Diese Seite im Browser öffnen"
    Case #In_Fenster : ProcedureReturn IIfS(Bool(InArt = 2), "Wieder über den Dateifenstern anzeigen", "In einem eigenen Fenster anzeigen")
    Case #In_Zu : ProcedureReturn "Schließen, zurück zu den Dateien"
  EndSelect
  ProcedureReturn ""
EndProcedure

Procedure.i InKnopfAn(i.i)
  Select i
    Case #In_Zurueck : ProcedureReturn Bool(InStand\Zurueck Or (InStand\Fehler <> "" And InStand\Titel <> ""))
    Case #In_Vor : ProcedureReturn InStand\Vor
    Case #In_Neu : ProcedureReturn Bool(WaSicht <> 0)
    Case #In_Browser : ProcedureReturn Bool(InAdresse() <> "")
  EndSelect
  ProcedureReturn #True
EndProcedure

; Verteilt die Knöpfe. Reicht der Platz nicht, zeigen „Im Browser“ und „Eigenes Fenster“ nur ihr Symbol; dann rutschen die Seiten in Reihe zwei.
Procedure InKnoepfeLegen(b.i)
  Protected i, x, y = 7, h = MaxI(26, SchriftPunkte + 13), zu, seiten, S.d, Dim w.i(#In_Knoepfe)
  If Not StartDrawing(CanvasOutput(#G_InKopf)) : ProcedureReturn : EndIf
  S = MaxD(1, OutputWidth() / MaxD(1, GadgetWidth(#G_InKopf)))
  DrawingFont(SchriftNormal\Id)
  For i = 0 To #In_Knoepfe - 1 : w(i) = Int(TextWidth(InKnopfText(i)) / S) + 18 : Next
  StopDrawing()
  For i = #In_Zurueck To #In_Neu : w(i) = h + 4 : Next
  For i = 0 To #Se_Zahl - 1 : w(#In_Seite0 + i) = IIfI(Bool(i < InZahl()), MinI(w(#In_Seite0 + i), 190), 0) : seiten + w(#In_Seite0 + i) + 5 : Next
  w(#In_Browser) + 22 : w(#In_Fenster) + 22
  InKurz = Bool(8 + 3 * (h + 9) + 10 + seiten + w(#In_Browser) + w(#In_Fenster) + w(#In_Zu) + 28 > b)
  If InKurz : w(#In_Browser) = h + 6 : w(#In_Fenster) = h + 6 : EndIf
  zu = b - 8
  For i = #In_Zu To #In_Browser Step -1 : zu - w(i) : InF(i)\X = zu : InF(i)\Y = y : InF(i)\B = w(i) : InF(i)\H = h : zu - 6 : Next
  x = 8
  For i = #In_Zurueck To #In_Seite2
    If i = #In_Seite0 : x + 10 : EndIf
    If i >= #In_Seite0 And x + w(i) > IIfI(Bool(y = 7), zu - 4, b - 8) And x > 8 : x = 8 : y + h + 6 : EndIf
    InF(i)\X = x : InF(i)\Y = y : InF(i)\B = w(i) : InF(i)\H = h
    x + w(i) + 5
  Next
  InZeileY = y + h + 5 : InKopfH = InZeileY + SchriftPunkte + 14
EndProcedure

Procedure InKopfZeichnen()
  Protected i, S.d, bg, fg, x, th, t.s, a.s, m, f.InFeld
  If Not InOffen() Or Not IsGadget(#G_InKopf) : ProcedureReturn : EndIf
  If Not StartDrawing(CanvasOutput(#G_InKopf)) : ProcedureReturn : EndIf
  S = MaxD(1, OutputWidth() / MaxD(1, GadgetWidth(#G_InKopf)))
  Box(0, 0, OutputWidth(), OutputHeight(), Farbe\Leiste) : Box(0, OutputHeight() - Int(S), OutputWidth(), Int(S), Farbe\Trenner)
  If InStand\Laedt And InFehler() = "" : Box(0, OutputHeight() - Int(3 * S), Int(OutputWidth() * ClampI(Int(InStand\Anteil * 100), 4, 100) / 100), Int(3 * S), Farbe\Akzent) : EndIf
  DrawingMode(#PB_2DDrawing_Transparent) : DrawingFont(SchriftNormal\Id) : th = TextHeight("Ä")
  For i = 0 To #In_Knoepfe - 1
    If InF(i)\B = 0 : Continue : EndIf
    bg = ThemaMischen(Farbe\Leiste, Farbe\Text, 0.10) : fg = Farbe\Text
    If i = #In_Seite0 + InNr : bg = Farbe\Cursor : fg = Farbe\CursorText : EndIf
    If i = InHover And InKnopfAn(i) : bg = ThemaMischen(bg, Farbe\Text, 0.18) : EndIf
    RoundBox(Int(InF(i)\X * S), Int(InF(i)\Y * S), Int(InF(i)\B * S), Int(InF(i)\H * S), Int(5 * S), Int(5 * S), bg)
    t = InKnopfText(i) : m = 0
    If i = #In_Browser Or i = #In_Fenster : m = 10 : If InKurz : t = "" : EndIf : EndIf
    If t <> ""
      t = LeisteTextKurz(t, Int((InF(i)\B - 12) * S))
      DrawText(Int(InF(i)\X * S) + (Int(InF(i)\B * S) - TextWidth(t)) / 2 + Int(m * S), Int(InF(i)\Y * S) + (Int(InF(i)\H * S) - th) / 2, t, fg)
    EndIf
  Next
  ; Zeile darunter: immer der Rechnername, dann der Titel; ein Hinweis verdrängt beides für ein paar Sekunden
  x = Int(10 * S)
  If InMeldung <> ""
    DrawText(x, Int(InZeileY * S), LeisteTextKurz(InMeldung, OutputWidth() - 2 * x), Farbe\Text)
  Else
    a = InAdresse() : t = SeRechner(a) : If t = "" : t = GetURLPart(a, #PB_URL_Site) : EndIf
    t = LeisteTextKurz(t, OutputWidth() / 2)
    DrawText(x, Int(InZeileY * S), t, Farbe\Text) : x + TextWidth(t)
    If SeOffen(a) : t = "  unverschlüsselt" : DrawText(x, Int(InZeileY * S), t, Farbe\Fehler) : x + TextWidth(t) : EndIf
    t = InStand\Titel : If InFehler() <> "" : t = "" : ElseIf t = "" And InStand\Laedt : t = "Lädt …" : EndIf
    If t <> "" : DrawText(x, Int(InZeileY * S), LeisteTextKurz("  " + t, MaxI(0, OutputWidth() - x - Int(10 * S))), Farbe\TextGedimmt) : EndIf
  EndIf
  StopDrawing()
  If StartVectorDrawing(CanvasVectorOutput(#G_InKopf, #PB_Unit_Pixel))
    For i = 0 To #In_Fenster
      If i >= #In_Seite0 And i <= #In_Seite2 : Continue : EndIf
      CopyStructure(@InF(i), @f, InFeld)
      fg = IIfI(InKnopfAn(i), Farbe\Text, ThemaMischen(Farbe\Leiste, Farbe\Text, 0.35))
      x = IIfI(Bool(i <= #In_Neu Or InKurz), (f\B - 16) / 2, 8)
      Select i
        Case #In_Zurueck : SymbolMalen(#Sym_Zurueck, (f\X + x) * S, (f\Y + (f\H - 16) / 2.0) * S, 16 * S, fg, 2.2)
        Case #In_Vor                                          ; gespiegeltes „Zurück“
          SaveVectorState() : TranslateCoordinates((2 * f\X + f\B) * S, 0) : ScaleCoordinates(-1, 1)
          SymbolMalen(#Sym_Zurueck, (f\X + x) * S, (f\Y + (f\H - 16) / 2.0) * S, 16 * S, fg, 2.2) : RestoreVectorState()
        Case #In_Neu : SymbolMalen(#Sym_Abgleich, (f\X + x) * S, (f\Y + (f\H - 16) / 2.0) * S, 16 * S, fg, 1.8)
        Case #In_Browser : SymbolMalen(#Sym_Netz, (f\X + x) * S, (f\Y + (f\H - 16) / 2.0) * S, 16 * S, fg, 1.7)
        Case #In_Fenster : SymbolMalen(IIfI(Bool(InArt = 2), #Sym_Einrasten, #Sym_EigenesFenster), (f\X + x) * S, (f\Y + (f\H - 16) / 2.0) * S, 16 * S, fg, 1.7)
      EndSelect
    Next
    StopVectorDrawing()
  EndIf
EndProcedure

; Fläche statt der Seite: was nicht ging und was man tun kann
Procedure InLeerZeichnen()
  Protected S.d, x, y, i, wort.s, zeile.s, text.s = InFehler(), breit
  If Not InLeer Or Not StartDrawing(CanvasOutput(#G_InLeer)) : ProcedureReturn : EndIf
  S = MaxD(1, OutputWidth() / MaxD(1, GadgetWidth(#G_InLeer)))
  Box(0, 0, OutputWidth(), OutputHeight(), Farbe\Liste) : DrawingMode(#PB_2DDrawing_Transparent)
  x = Int(24 * S) : y = Int(28 * S) : breit = MinI(OutputWidth() - 2 * x, Int(620 * S))
  DrawingFont(SchriftFett\Id) : DrawText(x, y, LeisteTextKurz(IIfS(Bool(InGrund <> ""), "Internetseiten gehen hier nicht", "Die Seite ist nicht erreichbar"), breit), Farbe\Text) : y + TextHeight("Ä") + Int(10 * S)
  DrawingFont(SchriftNormal\Id)
  text + #LF$ + #LF$ + "„Im Browser“ öffnet sie in deinem Browser."
  For i = 1 To CountString(text, #LF$) + 1
    Protected absatz.s = StringField(text, i, #LF$), n
    zeile = ""
    For n = 1 To CountString(absatz, " ") + 1
      wort = StringField(absatz, n, " ")
      If zeile <> "" And TextWidth(zeile + " " + wort) > breit : DrawText(x, y, zeile, Farbe\Text) : y + TextHeight("Ä") + Int(3 * S) : zeile = wort
      Else : zeile = IIfS(Bool(zeile = ""), wort, zeile + " " + wort) : EndIf
    Next
    DrawText(x, y, zeile, Farbe\Text) : y + TextHeight("Ä") + Int(3 * S)
  Next
  StopDrawing()
EndProcedure

Procedure InFlaecheZeigen()                                   ; Seite oder Hinweis
  Protected leer = Bool(InFehler() <> "")
  If leer <> InLeer : InLeer = leer : HideGadget(#G_InLeer, Bool(Not leer)) : HideGadget(InFlaeche, leer) : EndIf
  InLeerZeichnen()
EndProcedure

Procedure InZeichnen() : InKopfZeichnen() : EndProcedure

Procedure InPlatz(x.i, y.i, b.i, h.i)
  Protected nr
  If Not InOffen() : ProcedureReturn : EndIf
  InX = x : InY = y : InB = b : InH = h
  ResizeGadget(#G_InKopf, x, y, b, InKopfH) : InKnoepfeLegen(b) : ResizeGadget(#G_InKopf, x, y, b, InKopfH)
  nr = MaxI(20, h - InKopfH)
  ResizeGadget(InFlaeche, x, y + InKopfH, b, nr) : ResizeGadget(#G_InLeer, x, y + InKopfH, b, nr)
  WaPlatz(b, nr)
  InKopfZeichnen() : InLeerZeichnen()
EndProcedure

Procedure InThema()                                           ; Farben, Schrift oder die Seiten selbst haben sich geändert
  If Not InOffen() : ProcedureReturn : EndIf
  If InNr >= InZahl() : InNr = MaxI(0, InZahl() - 1) : EndIf
  MacGadgetFaerben(#G_InKopf, Farbe\Leiste) : MacGadgetFaerben(#G_InLeer, Farbe\Liste) : SetGadgetColor(InFlaeche, #PB_Gadget_BackColor, Farbe\Liste)
  If InArt = 2 : SetWindowColor(#Fenster_Internet, Farbe\Leiste) : MacFensterFaerben(#Fenster_Internet, Farbe\Leiste) : EndIf
  InPlatz(InX, InY, InB, InH)
EndProcedure

; --- Öffnen, umhängen, schließen ---------------------------------------------------------------------------------------------
Procedure InFensterGroesse()
  If InArt = 2 : InPlatz(0, 0, WindowWidth(#Fenster_Internet), WindowHeight(#Fenster_Internet)) : MacJetztAnzeigen(#Fenster_Internet) : EndIf
EndProcedure

Procedure InFensterMerken()
  If InArt = 2 : Einst\InternetX = WindowX(#Fenster_Internet) : Einst\InternetY = MacFensterY(#Fenster_Internet) : Einst\InternetB = WindowWidth(#Fenster_Internet) : Einst\InternetH = WindowHeight(#Fenster_Internet) : EndIf
EndProcedure

Procedure.i InBehaelter()
  Protected g = ContainerGadget(#PB_Any, 0, 60, 300, 200, #PB_Container_BorderLess)
  If g : CloseGadgetList() : EndIf
  ProcedureReturn g
EndProcedure
Procedure InKopfNeu()
  CanvasGadget(#G_InKopf, 0, 0, 300, 60) : CanvasGadget(#G_InLeer, 0, 60, 300, 200, #PB_Canvas_Keyboard) : HideGadget(#G_InLeer, #True)
  InLeer = #False : InHover = -1 : InTippNr = -1
EndProcedure

Procedure.i InFensterNeu()                                    ; leeres eigenes Fenster an der gemerkten Stelle
  Protected x = Einst\InternetX, y = Einst\InternetY, b = Einst\InternetB, h = Einst\InternetH, sicht.AnoRahmen, hoch
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If b > 0 And Not MacPunktAufSchirm(x + b / 2, y + 12) : b = 0 : EndIf
  CompilerEndIf
  If b < 420 Or h < 300
    b = 1040 : h = ClampI(WindowHeight(#Fenster) - 40, 480, 900) : x = WindowX(#Fenster) + 50 : y = MacFensterY(#Fenster) + 40
    If MacSchirm(#Fenster, @sicht, @hoch) <> "" : b = MinI(b, sicht\B) : h = MinI(h, sicht\H) : x = MaxI(sicht\X, MinI(x, sicht\X + sicht\B - b)) : y = MaxI(sicht\Y, MinI(y, sicht\Y + sicht\H - h)) : EndIf
  EndIf
  If OpenWindow(#Fenster_Internet, x, y, b, h, "Internet", #PB_Window_SystemMenu | #PB_Window_SizeGadget | #PB_Window_MaximizeGadget) = 0 : ProcedureReturn #False : EndIf
  MacFensterSetzen(#Fenster_Internet, x, y) : FensterInsBild(#Fenster_Internet)
  WindowBounds(#Fenster_Internet, 420, 300, #PB_Ignore, #PB_Ignore)
  BindEvent(#PB_Event_SizeWindow, @InFensterGroesse(), #Fenster_Internet)
  ProcedureReturn #True
EndProcedure

Procedure.i InHauptFrei()                                     ; Platz im Hauptfenster schaffen, #False = Brief soll offen bleiben
  If BrImHaupt() And Not BrSchliessen() : ProcedureReturn #False : EndIf
  If VsOffen() And VsAlle() : VsSchliessen() : EndIf
  TeVerstecken()                                              ; läuft darin weiter
  ProcedureReturn OpSchliessen()
EndProcedure

Procedure InTaktgeber() : RemoveWindowTimer(#Fenster, #In_Zeitgeber) : AddWindowTimer(#Fenster, #In_Zeitgeber, 250) : EndProcedure
Procedure InNachDialog()                                       ; „Cookies löschen“ in den Einstellungen startet Prozesse, die wieder enden müssen
  If EinstWebGeloescht And Not InOffen() : InRestAb = ElapsedMilliseconds() + 3000 : InTaktgeber() : EndIf
  EinstWebGeloescht = #False
EndProcedure
Procedure.i InFlaecheAuf(eigen.i)
  Protected alt
  If eigen And InFensterNeu()
    InArt = 2 : InKopfNeu() : InFlaeche = InBehaelter()
  Else
    If Not InHauptFrei() : ProcedureReturn #False : EndIf
    alt = UseGadgetList(WindowID(#Fenster)) : InKopfNeu() : InFlaeche = InBehaelter() : If alt : UseGadgetList(alt) : EndIf
    InArt = 1
  EndIf
  InTaktgeber() : InRestAb = 0
  ProcedureReturn #True
EndProcedure

Procedure InTitel() : If InArt = 2 : SetWindowTitle(#Fenster_Internet, IIfS(Bool(InStand\Titel = ""), "Internet", InStand\Titel)) : EndIf : EndProcedure

Procedure InLegen()                                           ; Fläche an ihren Platz, Farben setzen
  If InArt = 2 : InFensterGroesse() : Else : Anordnen() : EndIf
  InThema()
EndProcedure

Procedure InSchliessen()
  Protected art = InArt, eigen = Bool(GetActiveWindow() = #Fenster_Internet)
  If art = 0 : ProcedureReturn : EndIf
  InFensterMerken() : WaWeg() : InArt = 0
  InRestAb = ElapsedMilliseconds() + 1000                      ; der Zeitgeber läuft noch so lange und räumt dann auf, siehe InTakt()
  If art = 2 : UnbindEvent(#PB_Event_SizeWindow, @InFensterGroesse(), #Fenster_Internet) : CloseWindow(#Fenster_Internet)
  Else : FreeGadget(#G_InKopf) : FreeGadget(#G_InLeer) : FreeGadget(InFlaeche) : Anordnen() : EndIf
  InFlaeche = 0 : InGrund = "" : InMeldung = "" : ClearStructure(@InStand, WaStand) : InitializeStructure(@InStand, WaStand)
  WzZeichnen()
  If Not DialogOffen And (art = 1 Or eigen) : SetActiveWindow(#Fenster) : FokusListe() : EndIf
EndProcedure

Procedure InOeffnen(nr.i)                                     ; Seite 0 bis 2
  Protected a.s = InSeiteAdresse(nr)
  If a = "" : MeldungZeigen("Diese Adresse ist ungültig. Ändern: Einstellungen, Reiter „Internet“.", 6000) : ProcedureReturn : EndIf
  If Not InOffen()
    If Not InFlaecheAuf(Einst\InternetFenster) : ProcedureReturn : EndIf
    InNr = nr : InGrund = "" : InLegen()
    WaCookies = Einst\InternetCookies
    If Not WaNeu(InFlaeche, EinstOrdner()) : InGrund = IIfS(Bool(WaGrund <> ""), WaGrund, "Das System gibt keine Seitenansicht her.") : EndIf
  EndIf
  InNr = nr : InMeldung = ""
  WaLaden(a)
  InThema() : InTakt() : InFlaecheZeigen() : WzZeichnen()
  SetActiveWindow(InFenster()) : InFokus()
EndProcedure

; Die Seite zieht um und lädt dabei nicht neu: erst die neue Fläche, dann umhängen, dann die alte weg
Procedure InFensterWechseln()
  Protected neu, alt = InFlaeche
  If InArt = 1
    If Not InFensterNeu() : ProcedureReturn : EndIf
    neu = InBehaelter() : WaUmhaengen(neu)
    FreeGadget(#G_InKopf) : FreeGadget(#G_InLeer) : FreeGadget(alt)
    UseGadgetList(WindowID(#Fenster_Internet)) : InKopfNeu()
    InFlaeche = neu : InArt = 2 : Anordnen()
  Else
    If Not InHauptFrei() : ProcedureReturn : EndIf
    UseGadgetList(WindowID(#Fenster)) : neu = InBehaelter() : WaUmhaengen(neu)
    InFensterMerken() : UnbindEvent(#PB_Event_SizeWindow, @InFensterGroesse(), #Fenster_Internet) : CloseWindow(#Fenster_Internet)
    UseGadgetList(WindowID(#Fenster)) : InKopfNeu()
    InFlaeche = neu : InArt = 1
  EndIf
  Einst\InternetFenster = Bool(InArt = 2) : Speichern()
  InLegen() : InTakt() : InFlaecheZeigen() : InTitel()
  SetActiveWindow(InFenster()) : InFokus()
EndProcedure

Procedure InEnde() : InFensterMerken() : WaWeg() : HvWeg() : EndProcedure

Procedure InBrowser(adresse.s)
  If Not WaErlaubt(adresse) Or LCase(adresse) = "about:blank" : ProcedureReturn : EndIf
  If InNurMerken : InGemerkt = adresse : ProcedureReturn : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected url = CocoaMessage(0, 0, "NSURL URLWithString:$", @adresse)
    If url : CocoaMessage(0, CocoaMessage(0, 0, "NSWorkspace sharedWorkspace"), "openURL:", url) : EndIf
  CompilerElse
    RunProgram("xdg-open", PfadArg(adresse), "")
  CompilerEndIf
EndProcedure

; Zeitgeber, 250 ms, nur solange eine Seite offen ist
Procedure InTakt()
  Protected neu.WaStand, malen, fehler.s, n, wechsel, titel
  If Not InOffen()
    If ElapsedMilliseconds() >= InRestAb : WaRest() : InRestAb = 0 : RemoveWindowTimer(#Fenster, #In_Zeitgeber) : EndIf
    ProcedureReturn
  EndIf
  WaStand(@neu)
  If WaMeldung <> "" : InMeldung = WaMeldung : InMeldungBis = ElapsedMilliseconds() + 6000 : WaMeldung = "" : malen = #True : EndIf
  If InMeldung <> "" And ElapsedMilliseconds() > InMeldungBis : InMeldung = "" : malen = #True : EndIf
  titel = Bool(neu\Titel <> InStand\Titel) : wechsel = Bool(neu\Adresse <> InStand\Adresse)
  If neu\Titel <> InStand\Titel Or neu\Adresse <> InStand\Adresse Or neu\Laedt <> InStand\Laedt Or neu\Anteil <> InStand\Anteil Or neu\Zurueck <> InStand\Zurueck Or neu\Vor <> InStand\Vor : malen = #True : EndIf
  fehler = InStand\Fehler : CopyStructure(@neu, @InStand, WaStand)
  If titel : InTitel() : EndIf
  If wechsel : For n = 0 To InZahl() - 1 : If InSeiteAdresse(n) = neu\Adresse : InNr = n : Break : EndIf : Next : EndIf      ; nach „Zurück“ den richtigen Knopf hervorheben
  If fehler <> neu\Fehler : malen = #True : InFlaecheZeigen() : If GetActiveWindow() = InFenster() Or GetActiveWindow() < 0 : InFokus() : EndIf : EndIf      ; < 0: Programm liegt gerade im Hintergrund
  If malen : InKopfZeichnen() : EndIf
EndProcedure

; --- Bedienung ---------------------------------------------------------------------------------------------------------------
Procedure InKnopfDruecken(i.i)
  If i < 0 Or Not InKnopfAn(i) : ProcedureReturn : EndIf
  Select i
    Case #In_Zurueck : If InStand\Fehler <> "" And InStand\Titel <> "" : WaFehler = "" : Else : WaZurueck() : EndIf      ; die Seite mit dem Link steht noch dahinter
    Case #In_Vor : WaVor()
    Case #In_Neu : If InStand\Fehler <> "" And WaErlaubt(WaFehlerAdresse) : WaLaden(WaFehlerAdresse) : Else : WaNeuLaden() : EndIf
    Case #In_Seite0 To #In_Seite2 : InOeffnen(i - #In_Seite0) : ProcedureReturn
    Case #In_Browser : InBrowser(InAdresse()) : ProcedureReturn
    Case #In_Fenster : InFensterWechseln() : ProcedureReturn
    Case #In_Zu : InSchliessen() : ProcedureReturn
  EndSelect
  InTakt() : InFokus()
EndProcedure

Procedure InEreignis(g.i, typ.i)
  Protected i = -1, x, y, k
  If g <> #G_InKopf : ProcedureReturn : EndIf
  Select typ
    Case #PB_EventType_MouseMove, #PB_EventType_LeftButtonDown, #PB_EventType_LeftButtonUp, #PB_EventType_MouseLeave
      x = WindowMouseX(InFenster()) - GadgetX(g, #PB_Gadget_WindowCoordinate) : y = WindowMouseY(InFenster()) - GadgetY(g, #PB_Gadget_WindowCoordinate)
      If typ <> #PB_EventType_MouseLeave
        For k = 0 To #In_Knoepfe - 1 : If x >= InF(k)\X And y >= InF(k)\Y And x < InF(k)\X + InF(k)\B And y < InF(k)\Y + InF(k)\H : i = k : Break : EndIf : Next
      EndIf
      If i <> InHover
        InHover = i : InKopfZeichnen() : GadgetToolTip(g, InKnopfTipp(i))
        SetGadgetAttribute(g, #PB_Canvas_Cursor, IIfI(Bool(i >= 0), #PB_Cursor_Hand, #PB_Cursor_Default))
      EndIf
      If typ = #PB_EventType_LeftButtonUp : InKnopfDruecken(i) : EndIf
  EndSelect
EndProcedure

Procedure InEinstellen() : EinstStartReiter = #EinstReiterInternet : EinstFensterOeffnen() : WzZeichnen() : EndProcedure

Procedure InKontextMenue(nr.i)                                ; Rechtsklick auf eine Seite in der Werkzeugleiste
  InWahl = nr
  If IsMenu(#M_Werkzeuge) : FreeMenu(#M_Werkzeuge) : EndIf
  CreatePopupMenu(#M_Werkzeuge)
  MenuItem(#MP_InSeite, "Hier öffnen") : MenuItem(#MP_InBrowser, "Im Browser öffnen") : MenuBar() : MenuItem(#MP_InEinstellen, "Seiten einstellen …")
  DisplayPopupMenu(#M_Werkzeuge, WindowID(#Fenster))
EndProcedure

Procedure InMenue(m.i)
  Select m
    Case #MP_InOeffnen : If InZahl() : InOeffnen(MinI(InNr, InZahl() - 1)) : Else : InEinstellen() : EndIf
    Case #MP_InSeite : InOeffnen(InWahl)
    Case #MP_InBrowser : InBrowser(InSeiteAdresse(InWahl))
    Case #MP_InEinstellen : InEinstellen()
  EndSelect
EndProcedure

; Solange eine Seite oder ein Brief die Dateifenster verdeckt, darf kein Menüpunkt und kein Kürzel auf die unsichtbare Auswahl wirken.
; Erlaubt ist nur, was hier steht. #True = gesperrt
Procedure.i VerdecktSperre(m.i)
  Protected netz = Bool(InArt = 2 And GetActiveWindow() = #Fenster_Internet), term = Bool(TeFenster() <> #Fenster And GetActiveWindow() = TeFenster())
  If Not BrImHaupt() And Not InImHaupt() And Not OpOffen() And Not TeImHaupt() And Not netz And Not term : ProcedureReturn #False : EndIf
  Select m
    Case #PB_Menu_Preferences, #PB_Menu_About, #PB_Menu_Quit, #MP_Einstellungen, #MP_Ueber, #MP_Auftraege, #MP_ServerVerbinden, #MP_FilterEsc : ProcedureReturn #False
    Case #MP_Aktualisieren                                      ; gilt dem, was man gerade sieht
      If OpOffen() And Not netz : OpAktualisieren() : ProcedureReturn #True : EndIf
      If InOffen() : InKnopfDruecken(#In_Neu) : ProcedureReturn #True : Else : ProcedureReturn #False : EndIf
    Case #MP_Werkzeuge To #MP_WzWeg, #MP_Briefe To #MP_BrPapierkorb, #MP_BrSchrift To #MP_BrTab + 40, #MP_SiNeu, #MP_SiStarten, #MP_SiAendern, #MP_SiWeg, #MP_InOeffnen To #MP_TeNeu : ProcedureReturn #False
    Case #MP_LeisteFinder To #MP_LeisteAutoBreite, #MP_OrtHaken To #MP_OrtHaken + 899 : ProcedureReturn #False
    Case #MP_LeisteAktiv, #MP_LeisteAndere, #MP_LeisteFenster0 To #MP_LeisteFenster2, #MP_SiZeigen      ; einen Ordner zeigen: dafür macht die Seite Platz
      If InImHaupt() : InSchliessen() : EndIf
      If Not OpSchliessen() : ProcedureReturn #True : EndIf
      TeVerstecken()
      If Not BrImHaupt() : ProcedureReturn #False : EndIf
  EndSelect
  If netz : InMelden("Das gilt den Dateifenstern. Klicke zuerst ins Hauptfenster.")
  ElseIf InImHaupt() : InMelden("Erst die Internetseite schließen (✕).")
  ElseIf term : MeldungZeigen("Das gilt den Dateifenstern. Klicke zuerst ins Hauptfenster.")
  ElseIf TeImHaupt() : MeldungZeigen("Erst das Terminal schließen (✕).")
  ElseIf OpOffen() : MeldungZeigen("Erst den Optimierer schließen (✕).")
  Else : MeldungZeigen("Erst die Briefe schließen (✕).") : EndIf
  ProcedureReturn #True
EndProcedure
