; mac.pbi – macOS-Eigenheiten (Claude, 20.12.2026)
EnableExplicit

CompilerIf #PB_Compiler_OS <> #PB_OS_MacOS
  XIncludeFile "linux.pbi"                 ; gleichnamige Prozeduren, soweit das Hauptprogramm sie überall ruft
CompilerElse


ImportC ""
  MacKlickAlter.d(quelle.l, art.l) As "_CGEventSourceSecondsSinceLastEventType"
  MacObjectGetClass.i(obj.i) As "_object_getClass"
  MacObjcGetClass.i(name.p-ascii) As "_objc_getClass"
  MacObjcAllocateClassPair.i(superCls.i, name.p-ascii, extra.i) As "_objc_allocateClassPair"
  MacObjcRegisterClassPair(cls.i) As "_objc_registerClassPair"
  MacSelRegister.i(name.p-ascii) As "_sel_registerName"
  MacClassReplaceMethod.i(cls.i, sel.i, *imp, typen.p-ascii) As "_class_replaceMethod"
  MacClassAddMethod.i(cls.i, sel.i, *imp, typen.p-ascii) As "_class_addMethod"
  MacClassGetInstanceVariable.i(cls.i, name.p-ascii) As "_class_getInstanceVariable"
  MacIvarGetOffset.i(ivar.i) As "_ivar_getOffset"
  MacClassGetImplementation.i(cls.i, sel.i) As "_class_getMethodImplementation"
EndImport

ProcedureC.i MacJaErsterKlick(self.i, cmd.i, ereignis.i)
  ProcedureReturn #True
EndProcedure

; Erster Klick in ein inaktives Fenster soll gleich wirken (Original P-54: jeder Maustastendruck aktiviert die
; Liste). macOS schickt ihn sonst nur zum Aktivieren. Gilt für die Klasse des Gadgets (alle Canvas-Gadgets).
Procedure MacErsterKlickZulassen(gadget.i)
  Protected cls = MacObjectGetClass(GadgetID(gadget))
  If cls
    MacClassReplaceMethod(cls, MacSelRegister("acceptsFirstMouse:"), @MacJaErsterKlick(), "c@:@")
  EndIf
EndProcedure

; --- Cmd+Z in der Dateiliste (24.12.2026) ------------------------------------------------------------------------------
; „Widerrufen“ im Bearbeiten-Menü geht an das, was gerade die Tasten hat, und sonst ans Fenster. Dort steht noch, was man zuletzt ins
; Filterfeld getippt hat: Cmd+Z in der Liste änderte dann den Filter. Darum beantwortet die Canvas-Klasse undo: selbst.
; handler(view) → #True = erledigt; sonst geht der Befehl wie bisher ans Fenster (Brief). Textfelder betrifft das nicht.
Prototype.i MacWiderrufProto(view.i)
Global MacWiderrufHandler.MacWiderrufProto
ProcedureC MacWiderrufEreignis(self.i, cmd.i, sender.i)
  Protected w
  If MacWiderrufHandler : If MacWiderrufHandler(self) : ProcedureReturn : EndIf : EndIf
  w = CocoaMessage(0, self, "window")
  If w : CocoaMessage(0, w, "tryToPerform:", cmd, "with:", sender) : EndIf
EndProcedure

Procedure MacWiderrufEinhaengen(gadget.i, handler.i)
  Protected cls = MacObjectGetClass(GadgetID(gadget))
  MacWiderrufHandler = handler
  If cls : MacClassAddMethod(cls, MacSelRegister("undo:"), @MacWiderrufEreignis(), "v@:@") : EndIf
EndProcedure

; --- Pixelgenaues Rollen (22.12.2026) --------------------------------------------------------------------------------
; PureBasic meldet am CanvasGadget nur ganze Rad-Schritte (#PB_Canvas_WheelDelta). Das Trackpad liefert Bruchteile von
; Punkten: dafür wird scrollWheel: der Canvas-Klasse ersetzt. handler(view, delta, genau) → #True = erledigt; sonst läuft
; die bisherige Behandlung weiter (andere Canvas-Gadgets, z. B. Auftragsfenster).
Prototype.i MacRadProto(view.i, delta.d, genau.i)
PrototypeC MacRadImp(self.i, cmd.i, ereignis.i)
Global MacRadHandler.MacRadProto
Global MacRadOriginal.MacRadImp
Global MacRadX.d, MacRadCmd.i                         ; zum laufenden Ereignis: waagerechter Weg, Cmd oder Strg gedrückt

ProcedureC MacRadEreignis(self.i, cmd.i, ereignis.i)
  Protected delta.d, genau
  If MacRadHandler
    CocoaMessage(@delta, ereignis, "scrollingDeltaY")
    genau = Bool(CocoaMessage(0, ereignis, "hasPreciseScrollingDeltas") & $FF)
    CocoaMessage(@MacRadX, ereignis, "scrollingDeltaX")
    MacRadCmd = Bool(CocoaMessage(0, ereignis, "modifierFlags") & ((1 << 20) | (1 << 18)))
    If MacRadHandler(self, delta, genau) : ProcedureReturn : EndIf
  EndIf
  If MacRadOriginal : MacRadOriginal(self, cmd, ereignis) : EndIf
EndProcedure

Procedure MacRadEinhaengen(gadget.i, handler.i)
  Protected cls = MacObjectGetClass(GadgetID(gadget)), sel = MacSelRegister("scrollWheel:")
  If cls = 0 Or MacRadHandler : ProcedureReturn : EndIf
  MacRadOriginal = MacClassGetImplementation(cls, sel)       ; auch geerbt; vor dem Ersetzen holen
  MacRadHandler = handler
  MacClassReplaceMethod(cls, sel, @MacRadEreignis(), "v@:@")
EndProcedure

; Zwei Finger auf dem Trackpad spreizen: handler(view, faktor) → #True = erledigt
Prototype.i MacLupeProto(view.i, faktor.d)
Global MacLupeHandler.MacLupeProto
Global MacLupeOriginal.MacRadImp

ProcedureC MacLupeEreignis(self.i, cmd.i, ereignis.i)
  Protected m.d
  If MacLupeHandler
    CocoaMessage(@m, ereignis, "magnification")
    If MacLupeHandler(self, 1.0 + m) : ProcedureReturn : EndIf
  EndIf
  If MacLupeOriginal : MacLupeOriginal(self, cmd, ereignis) : EndIf
EndProcedure

Procedure MacLupeEinhaengen(gadget.i, handler.i)
  Protected cls = MacObjectGetClass(GadgetID(gadget)), sel = MacSelRegister("magnifyWithEvent:")
  If cls = 0 Or MacLupeHandler : ProcedureReturn : EndIf
  MacLupeOriginal = MacClassGetImplementation(cls, sel)
  MacLupeHandler = handler
  MacClassReplaceMethod(cls, sel, @MacLupeEreignis(), "v@:@")
EndProcedure

; --- Bildschirme (22.12.2026) ----------------------------------------------------------------------------------------
; Nutzbare Fläche (ohne Menüleiste/Dock) des Bildschirms, auf dem das Fenster überwiegend liegt, in PureBasic-Koordinaten
; (Punkte, y nach unten, Nullpunkt oben links am Hauptbildschirm). H ist um die Titelleiste vermindert (Innenhöhe).
; Rückgabe: Kennung des Bildschirms ("" = keiner, z. B. minimiert); *hoch\i = Hochkant?
Procedure.s MacSchirm(fenster.i, *sicht.AnoRahmen, *hoch.Integer)
  Protected schirm, haupt, r.NSRect, v.NSRect, h.NSRect, fr.NSRect, titel
  schirm = CocoaMessage(0, WindowID(fenster), "screen")
  If schirm = 0 : ProcedureReturn "" : EndIf
  haupt = CocoaMessage(0, CocoaMessage(0, 0, "NSScreen screens"), "objectAtIndex:", 0)
  CocoaMessage(@h, haupt, "frame")
  CocoaMessage(@r, schirm, "frame")
  CocoaMessage(@v, schirm, "visibleFrame")
  CocoaMessage(@fr, WindowID(fenster), "frame")
  titel = MaxI(0, Int(fr\size\height) - WindowHeight(fenster))
  *sicht\X = Int(v\origin\x)
  *sicht\Y = Int(h\size\height - v\origin\y - v\size\height)
  *sicht\B = Int(v\size\width)
  *sicht\H = Int(v\size\height) - titel
  *hoch\i = Bool(r\size\height > r\size\width)
  ProcedureReturn Str(Int(r\origin\x)) + "," + Str(Int(r\origin\y)) + "," + Str(Int(r\size\width)) + "x" + Str(Int(r\size\height))
EndProcedure

; Liegt der Punkt (PureBasic-Koordinaten, auch negativ) auf irgendeinem Bildschirm?
Procedure.i MacPunktAufSchirm(x.i, y.i)
  Protected alle = CocoaMessage(0, 0, "NSScreen screens"), i, n, r.NSRect, h.NSRect, oben.d
  n = CocoaMessage(0, alle, "count")
  For i = 0 To n - 1
    CocoaMessage(@r, CocoaMessage(0, alle, "objectAtIndex:", i), "frame")
    If i = 0 : CopyStructure(@r, @h, NSRect) : EndIf
    oben = h\size\height - r\origin\y - r\size\height
    If x >= r\origin\x And x < r\origin\x + r\size\width And y >= oben And y < oben + r\size\height : ProcedureReturn #True : EndIf
  Next
  ProcedureReturn #False
EndProcedure

; Hintergrundfarbe auf Systemebene (CALayer) für ein Gadget bzw. die Fensterfläche: Beim Vergrößern aufgedeckte
; Bereiche erscheinen sofort im Themenfarbton statt weiß; der alte Inhalt bleibt beim Ziehen oben links stehen
; (layerContentsPlacement = TopLeft) – gegen weiße Streifen und Flackern beim Größe ändern (Mike 20.12.2026).
Procedure MacEbeneFaerben(view.i, farbe.i)
  Protected r.d = Red(farbe) / 255.0, g.d = Green(farbe) / 255.0, b.d = Blue(farbe) / 255.0, a.d = 1.0
  Protected pool, nsfarbe, ebene
  If view = 0 : ProcedureReturn : EndIf
  pool = CocoaMessage(0, 0, "NSAutoreleasePool new")
  CocoaMessage(0, view, "setWantsLayer:", #YES)
  CocoaMessage(0, view, "setLayerContentsPlacement:", 11)            ; NSViewLayerContentsPlacementTopLeft
  ebene = CocoaMessage(0, view, "layer")
  nsfarbe = CocoaMessage(0, 0, "NSColor colorWithSRGBRed:@", @r, "green:@", @g, "blue:@", @b, "alpha:@", @a)
  If ebene And nsfarbe
    CocoaMessage(0, ebene, "setBackgroundColor:", CocoaMessage(0, nsfarbe, "CGColor"))
  EndIf
  CocoaMessage(0, pool, "drain")
EndProcedure

Procedure MacGadgetFaerben(gadget.i, farbe.i)
  If IsGadget(gadget) : MacEbeneFaerben(GadgetID(gadget), farbe) : EndIf
EndProcedure

Procedure MacFensterFaerben(fenster.i, farbe.i)
  If IsWindow(fenster) : MacEbeneFaerben(CocoaMessage(0, WindowID(fenster), "contentView"), farbe) : EndIf
EndProcedure

; Während eigener Mausverfolgungs-Schleifen (die Ereignisschleife läuft nicht) Änderungen sofort auf den Bildschirm
; bringen: Größe und Inhalt der Gadgets gemeinsam, sonst bleiben helle Streifen stehen (Mike 20.12.2026).
Procedure MacJetztAnzeigen(fenster.i)
  If IsWindow(fenster)
    CocoaMessage(0, WindowID(fenster), "displayIfNeeded")
    CocoaMessage(0, 0, "CATransaction flush")
  EndIf
EndProcedure

; --- Rückruf beim Ziehen über ein CanvasGadget (22.12.2026) ----------------------------------------------------------
; SetDropCallback() wird in PureBasic 6.50 auf macOS nie aufgerufen (mit nachgemachtem NSDraggingInfo geprüft). Darum
; hängen wir uns vor die Methoden der Canvas-Klasse. Gleiche Parameter wie SetDropCallback, Koordinaten in Punkten von
; oben links. Antwort #False = hier nicht ablegbar.
Prototype.i MacZiehProto(handle.i, status.i, format.i, aktion.i, x.i, y.i)
Prototype.i MacZiehAltProto(self.i, cmd.i, info.i)
Global MacZiehHandler.MacZiehProto
Global MacZiehRein.MacZiehAltProto, MacZiehWeiter.MacZiehAltProto, MacZiehRaus.MacZiehAltProto, MacZiehLos.MacZiehAltProto

Procedure.i MacZiehFragen(self.i, info.i, status.i)
  Protected p.NSPoint, r.NSRect
  CocoaMessage(@p, info, "draggingLocation")
  CocoaMessage(@p, self, "convertPoint:@", @p, "fromView:", 0)
  If CocoaMessage(0, self, "isFlipped") & $FF = 0
    CocoaMessage(@r, self, "bounds")
    p\y = r\size\height - p\y
  EndIf
  ProcedureReturn MacZiehHandler(self, status, #PB_Drop_Files, #PB_Drag_Copy, Int(p\x), Int(p\y))
EndProcedure

ProcedureC.i MacZiehHinein(self.i, cmd.i, info.i)
  Protected op = MacZiehRein(self, cmd, info)
  If op And Not MacZiehFragen(self, info, #PB_Drag_Enter) : op = 0 : EndIf
  ProcedureReturn op
EndProcedure

ProcedureC.i MacZiehBewegt(self.i, cmd.i, info.i)
  Protected op = MacZiehWeiter(self, cmd, info)
  If Not MacZiehFragen(self, info, #PB_Drag_Update)
    op = 0
  ElseIf op = 0
    op = MacZiehRein(self, cmd, info)                      ; nach einer verbotenen Stelle wieder erlaubt
  EndIf
  ProcedureReturn op
EndProcedure

ProcedureC.i MacZiehHinaus(self.i, cmd.i, info.i)
  MacZiehHandler(self, #PB_Drag_Leave, 0, 0, 0, 0)
  ProcedureReturn MacZiehRaus(self, cmd, info)
EndProcedure

ProcedureC.i MacZiehLoslassen(self.i, cmd.i, info.i)
  If Not MacZiehFragen(self, info, #PB_Drag_Finish) : ProcedureReturn 0 : EndIf
  ProcedureReturn MacZiehLos(self, cmd, info) & $FF
EndProcedure

; Einmal für die Canvas-Klasse; der Rückruf erkennt seine Gadgets am handle.
Procedure MacZiehRueckruf(gadget.i, *rueckruf)
  Protected cls = MacObjectGetClass(GadgetID(gadget))
  MacZiehHandler = *rueckruf
  If MacZiehRein : ProcedureReturn : EndIf
  MacZiehRein = MacClassGetImplementation(cls, MacSelRegister("draggingEntered:"))
  MacZiehWeiter = MacClassGetImplementation(cls, MacSelRegister("draggingUpdated:"))
  MacZiehRaus = MacClassGetImplementation(cls, MacSelRegister("draggingExited:"))
  MacZiehLos = MacClassGetImplementation(cls, MacSelRegister("performDragOperation:"))
  MacClassReplaceMethod(cls, MacSelRegister("draggingEntered:"), @MacZiehHinein(), "Q@:@")
  MacClassReplaceMethod(cls, MacSelRegister("draggingUpdated:"), @MacZiehBewegt(), "Q@:@")
  MacClassReplaceMethod(cls, MacSelRegister("draggingExited:"), @MacZiehHinaus(), "v@:@")
  MacClassReplaceMethod(cls, MacSelRegister("performDragOperation:"), @MacZiehLoslassen(), "c@:@")
EndProcedure

; --- Natives macOS-Datei-Drag&Drop aus einem CanvasGadget (21.12.2026) -----------------------------------------------
; PureBasic 6.50 startet aus einem CanvasGadget heraus keine Cocoa-Drag-Session: PB_CanvasView mouseDragged: schickt
; nur DragStart/MouseMove und legt kein PB_DragDrop_PasteBoard an, sodass DragFiles() ins Leere läuft. Hier starten
; wir eine echte NSDraggingSession über beginDraggingSessionWithItems:event:source: mit NSURL-Dateieinträgen.
Prototype MacDragEndeProz(op.i)
Global MacDragQuelleObj.i
Global MacDragAktiv.i
Global MacDragQuellGadget.i = -1
Global MacDragBild.i
Global MacDragEndeHandler.MacDragEndeProz

; PB_CanvasView setzt sein Feld DragEventSent erst in mouseUp zurück – während einer NSDraggingSession verschluckt
; Cocoa mouseUp, sodass ohne Zurücksetzen kein zweites DragStart-Ereignis (Spalten/Umschalt-Markieren) mehr käme.
Procedure MacCanvasDragReset(gadget.i)
  If Not IsGadget(gadget) : ProcedureReturn : EndIf
  Protected view = GadgetID(gadget), cls = MacObjectGetClass(view), ivar, off
  If cls
    ivar = MacClassGetInstanceVariable(cls, "DragEventSent")
    If ivar
      off = MacIvarGetOffset(ivar)
      PokeB(view + off, 0)
    EndIf
  EndIf
EndProcedure

Global MacDragNurIntern.i
ProcedureC.i MacDragSourceMask(self.i, cmd.i, session.i, context.i)
  ; Außerhalb der App (Finder etc.) nur Kopieren (nie Löschvollmacht an Fremd-Apps, SimpliNC-Regel).
  ; Innerhalb der App ebenfalls Copy als Transport-Maske (PB_CanvasView und Seitenleiste akzeptieren Copy);
  ; Verschieben vs. Kopieren entscheidet AblegenVerarbeiten über die Option-Taste wie im Original.
  If MacDragNurIntern And context = 0 : ProcedureReturn 0 : EndIf     ; NSDraggingContextOutsideApplication: Einträge aus Archiven gibt es draußen nicht
  ProcedureReturn 1    ; NSDragOperationCopy
EndProcedure

ProcedureC MacDragEnded(self.i, cmd.i, session.i, x.d, y.d, op.i)
  MacDragAktiv = #False
  If MacDragQuellGadget >= 0
    MacCanvasDragReset(MacDragQuellGadget)
    MacDragQuellGadget = -1
  EndIf
  If MacDragBild And IsImage(MacDragBild)
    FreeImage(MacDragBild)
    MacDragBild = 0
  EndIf
  If MacDragEndeHandler
    MacDragEndeHandler(op)
  EndIf
EndProcedure

Procedure.i MacDragQuelle()
  If MacDragQuelleObj : ProcedureReturn MacDragQuelleObj : EndIf
  Protected cls = MacObjcGetClass("SimpliNCDragSource")
  If cls = 0
    cls = MacObjcAllocateClassPair(MacObjcGetClass("NSObject"), "SimpliNCDragSource", 0)
    If cls
      MacClassAddMethod(cls, MacSelRegister("draggingSession:sourceOperationMaskForDraggingContext:"), @MacDragSourceMask(), "Q@:@q")
      MacClassAddMethod(cls, MacSelRegister("draggingSession:endedAtPoint:operation:"), @MacDragEnded(), "v@:@{CGPoint=dd}Q")
      MacObjcRegisterClassPair(cls)
    EndIf
  EndIf
  If cls
    MacDragQuelleObj = CocoaMessage(0, CocoaMessage(0, cls, "alloc"), "init")
  EndIf
  ProcedureReturn MacDragQuelleObj
EndProcedure

; Prüft, ob das laufende Cocoa-Ereignis eine linke Mausbewegung bei gedrückter Taste ist (NSLeftMouseDragged = 6).
Procedure.i MacIstMausZiehen()
  Protected app = CocoaMessage(0, 0, "NSApplication sharedApplication")
  Protected ev = CocoaMessage(0, app, "currentEvent")
  If ev = 0 : ProcedureReturn #False : EndIf
  Protected typ = CocoaMessage(0, ev, "type")
  ProcedureReturn Bool(typ = 6 Or typ = 1)
EndProcedure

; Startet eine echte NSDraggingSession für pfade() aus dem CanvasGadget.
; bild: optionales Vorschau-Image (Eigentum geht über, wird beim Drag-Ende freigegeben); karteB/karteH in Punkten.
Procedure.i MacDragDateienStarten(gadget.i, List pfade.s(), bild.i, karteB.d, karteH.d)
  If Not IsGadget(gadget) Or ListSize(pfade()) = 0 : ProcedureReturn #False : EndIf
  Protected app = CocoaMessage(0, 0, "NSApplication sharedApplication")
  Protected ev = CocoaMessage(0, app, "currentEvent")
  If ev = 0 : ProcedureReturn #False : EndIf
  Protected typ = CocoaMessage(0, ev, "type")
  If typ <> 6 And typ <> 1 : ProcedureReturn #False : EndIf
  Protected src = MacDragQuelle()
  If src = 0 : ProcedureReturn #False : EndIf
  Protected view = GadgetID(gadget)
  Protected pool = CocoaMessage(0, 0, "NSAutoreleasePool new")
  Protected items = CocoaMessage(0, 0, "NSMutableArray arrayWithCapacity:", ListSize(pfade()))
  Protected winPt.NSPoint, viewPt.NSPoint, r.NSRect, erster = #True
  Protected nsImg = 0, p.s, url, item, session = 0
  If MacDragBild And IsImage(MacDragBild) : FreeImage(MacDragBild) : MacDragBild = 0 : EndIf
  If bild And IsImage(bild)
    MacDragBild = bild
    nsImg = ImageID(bild)
    If karteB < 1 : karteB = ImageWidth(bild) : EndIf
    If karteH < 1 : karteH = ImageHeight(bild) : EndIf
  EndIf
  CocoaMessage(@winPt, ev, "locationInWindow")
  CocoaMessage(@viewPt, view, "convertPoint:@", @winPt, "fromView:", 0)
  ForEach pfade()
    p = pfade()
    url = CocoaMessage(0, 0, "NSURL fileURLWithPath:$", @p)
    If url
      item = CocoaMessage(0, CocoaMessage(0, 0, "NSDraggingItem alloc"), "initWithPasteboardWriter:", url)
      If item
        If erster And nsImg
          r\origin\x = viewPt\x + 12
          r\origin\y = viewPt\y - karteH + 8
          r\size\width = karteB
          r\size\height = karteH
          CocoaMessage(0, item, "setDraggingFrame:@", @r, "contents:", nsImg)
          erster = #False
        Else
          r\origin\x = viewPt\x : r\origin\y = viewPt\y : r\size\width = 1 : r\size\height = 1
          CocoaMessage(0, item, "setDraggingFrame:@", @r, "contents:", 0)
        EndIf
        CocoaMessage(0, items, "addObject:", item)
        CocoaMessage(0, item, "release")
      EndIf
    EndIf
  Next
  If CocoaMessage(0, items, "count") > 0
    MacDragAktiv = #True
    MacDragQuellGadget = gadget
    session = CocoaMessage(0, view, "beginDraggingSessionWithItems:", items, "event:", ev, "source:", src)
    If session
      CocoaMessage(0, session, "setDraggingFormation:", 0)     ; NSDraggingFormationNone: unsere Vorschaukarte bleibt ruhig
    Else
      MacDragAktiv = #False
      MacDragQuellGadget = -1
    EndIf
  EndIf
  If session = 0 : MacDragBild = 0 : EndIf                 ; nichts gestartet: Das Bild gehört weiter dem Aufrufer
  CocoaMessage(0, pool, "drain")
  ProcedureReturn Bool(session <> 0)
EndProcedure

; --- Klickbare Fortschritts-Pille in der macOS-Fenstertitelleiste (21.12.2026) ---------------------------------------
; Hängt ein CanvasGadget abgerundet (CALayer cornerRadius) über NSTitlebarAccessoryViewController rechts in die
; Titelleiste des Hauptfensters. Im Leerlauf wird der Controller komplett ausgehängt (kein weißes Rechteck).
Structure MacTitelTeil
  Fenster.i
  Gadget.i
  VC.i
  Wrap.i
  Sichtbar.i
  Breite.i
EndStructure
Global MacPille.MacTitelTeil, MacLast.MacTitelTeil, MacSicher.MacTitelTeil   ; Fortschritt · Prozessor/Speicher · „gesichert“

Procedure MacTitelleisteEinhaengen(*t.MacTitelTeil, fenster.i, gadget.i, breite.i)
  If Not IsWindow(fenster) Or Not IsGadget(gadget) : ProcedureReturn : EndIf
  Protected gView = GadgetID(gadget), wr.NSRect, gr.NSRect, ebene, rad.d = 6.0
  Protected pool = CocoaMessage(0, 0, "NSAutoreleasePool new")
  *t\Fenster = fenster
  *t\Gadget = gadget
  wr\origin\x = 0 : wr\origin\y = 0 : wr\size\width = breite + 8 : wr\size\height = 32
  *t\Wrap = CocoaMessage(0, CocoaMessage(0, 0, "NSView alloc"), "initWithFrame:@", @wr)
  CocoaMessage(0, gView, "removeFromSuperview")
  gr\origin\x = 0 : gr\origin\y = 5 : gr\size\width = breite : gr\size\height = 22
  CocoaMessage(0, gView, "setFrame:@", @gr)
  CocoaMessage(0, gView, "setAutoresizingMask:", 0)
  CocoaMessage(0, gView, "setWantsLayer:", #YES)
  ebene = CocoaMessage(0, gView, "layer")
  If ebene
    CocoaMessage(0, ebene, "setCornerRadius:@", @rad)
    CocoaMessage(0, ebene, "setMasksToBounds:", #YES)
  EndIf
  CocoaMessage(0, *t\Wrap, "addSubview:", gView)
  *t\VC = CocoaMessage(0, CocoaMessage(0, 0, "NSTitlebarAccessoryViewController alloc"), "init")
  CocoaMessage(0, *t\VC, "setView:", *t\Wrap)
  CocoaMessage(0, *t\VC, "setLayoutAttribute:", 2)          ; NSLayoutAttributeRight
  HideGadget(gadget, #True)
  *t\Sichtbar = #False
  *t\Breite = breite
  CocoaMessage(0, pool, "drain")
EndProcedure

Procedure MacTitelleisteBreite(*t.MacTitelTeil, gadget.i, breite.i)
  If *t\Wrap = 0 Or Not IsGadget(gadget) : ProcedureReturn : EndIf
  If breite = *t\Breite : ProcedureReturn : EndIf
  *t\Breite = breite
  Protected sz.NSSize
  sz\width = breite + 8 : sz\height = 32
  CocoaMessage(0, *t\Wrap, "setFrameSize:@", @sz)
  ResizeGadget(gadget, 0, 5, breite, 22)
EndProcedure

Procedure MacTitelleisteSichtbar(*t.MacTitelTeil, zeigen.i)
  Protected soll = Bool(zeigen <> 0), arr, i, n
  If *t\VC = 0 Or *t\Fenster < 0 Or Not IsWindow(*t\Fenster) : ProcedureReturn : EndIf
  If soll = *t\Sichtbar : ProcedureReturn : EndIf
  *t\Sichtbar = soll
  If soll
    If *t\Gadget >= 0 And IsGadget(*t\Gadget) : HideGadget(*t\Gadget, #False) : EndIf
    CocoaMessage(0, *t\VC, "setHidden:", #NO)
    ; Rechts in der Titelleiste zählt macOS von rechts nach links: Der Hinweis „gesichert“ kommt ans Ende und steht damit links neben den anderen
    n = CocoaMessage(0, CocoaMessage(0, WindowID(*t\Fenster), "titlebarAccessoryViewControllers"), "count")
    CocoaMessage(0, WindowID(*t\Fenster), "insertTitlebarAccessoryViewController:", *t\VC, "atIndex:", IIfI(Bool(*t = @MacSicher), n, 0))
  Else
    arr = CocoaMessage(0, WindowID(*t\Fenster), "titlebarAccessoryViewControllers")
    If arr
      n = CocoaMessage(0, arr, "count")
      For i = n - 1 To 0 Step -1
        If CocoaMessage(0, arr, "objectAtIndex:", i) = *t\VC
          CocoaMessage(0, WindowID(*t\Fenster), "removeTitlebarAccessoryViewControllerAtIndex:", i)
        EndIf
      Next
    EndIf
    CocoaMessage(0, *t\VC, "setHidden:", #YES)
    If *t\Gadget >= 0 And IsGadget(*t\Gadget) : HideGadget(*t\Gadget, #True) : EndIf
  EndIf
EndProcedure

; Ist vom Fenster gerade etwas zu sehen? (verdeckt, ausgeblendet oder im Dock: nein)
Procedure.i MacFensterZuSehen(fenster.i)
  ProcedureReturn Bool(CocoaMessage(0, WindowID(fenster), "occlusionState") & 2)
EndProcedure

; Speichert das gesamte Fenster (inkl. Titelleiste) als Retina-PNG – ganz ohne Bildschirmaufnahme-Berechtigung.
Procedure.i MacFensterFoto(fenster.i, pfad.s)
  If Not IsWindow(fenster) Or pfad = "" : ProcedureReturn #False : EndIf
  Protected pool = CocoaMessage(0, 0, "NSAutoreleasePool new")
  Protected cv = CocoaMessage(0, WindowID(fenster), "contentView")
  Protected v = CocoaMessage(0, cv, "superview")
  If v = 0 : v = cv : EndIf
  Protected r.NSRect, rep, dat, ok = #False
  CocoaMessage(@r, v, "bounds")
  rep = CocoaMessage(0, v, "bitmapImageRepForCachingDisplayInRect:@", @r)
  If rep
    CocoaMessage(0, v, "cacheDisplayInRect:@", @r, "toBitmapImageRep:", rep)
    dat = CocoaMessage(0, rep, "representationUsingType:", 4, "properties:", 0) ; PNG
    If dat : ok = Bool(CocoaMessage(0, dat, "writeToFile:$", @pfad, "atomically:", #YES) <> 0) : EndIf
  EndIf
  CocoaMessage(0, pool, "drain")
  ProcedureReturn ok
EndProcedure

Procedure SysTerminal(ordner.s)
  RunProgram("/usr/bin/open", "-a Terminal " + PfadArg(ordner), "")
EndProcedure

; Datei im Texteditor öffnen; programm leer = Standard
Procedure SysTextEditor(pfad.s, programm.s = "")
  RunProgram("/usr/bin/open", IIfS(Bool(programm = ""), "-t ", "-a " + PfadArg(programm) + " ") + PfadArg(pfad), "")
EndProcedure

; Mehrere Größenänderungen in einem Schritt auf den Bildschirm bringen
Procedure MacGemeinsam(beginn.i)
  If beginn : CocoaMessage(0, 0, "CATransaction begin") : Else : CocoaMessage(0, 0, "CATransaction commit") : EndIf
EndProcedure

; Mausposition senkrecht in Fensterkoordinaten (Punkte von oben), auch außerhalb des Fensters – WindowMouseY() liefert dort -1
Procedure.i MacMausFensterY(fenster.i)
  Protected p.NSPoint, r.NSRect
  CocoaMessage(@p, 0, "NSEvent mouseLocation")
  CocoaMessage(@r, WindowID(fenster), "frame")
  ProcedureReturn WindowHeight(fenster) - Int(p\y - r\origin\y)
EndProcedure

; --- Fensterlage (Mike 22.12.2026: Knöpfe und Dialoge auf dem Hochkant-Monitor) ---------------------------------------
; PureBasic rechnet y nach der Höhe des Monitors mit dem FOKUS um (NSScreen mainScreen) statt nach der des ersten Monitors.
; Sind die Monitore verschieden hoch, liegen WindowY(), ResizeWindow(y), OpenWindow(y) und GadgetY(#PB_Gadget_ScreenCoordinate)
; um den Unterschied daneben. Darum Lagen nur über diese beiden Hilfen lesen und setzen (tests/selbsttest.sh prüft das).
Procedure.i MacFensterY(fenster.i)
  Protected r.NSRect, h.NSRect
  CocoaMessage(@h, CocoaMessage(0, CocoaMessage(0, 0, "NSScreen screens"), "objectAtIndex:", 0), "frame")
  CocoaMessage(@r, WindowID(fenster), "frame")
  ProcedureReturn Int(h\size\height - r\origin\y - r\size\height)
EndProcedure

Procedure MacFensterSetzen(fenster.i, x.i, y.i, b.i = #PB_Ignore, h.i = #PB_Ignore)
  Protected s.NSRect, p.NSPoint
  If b <> #PB_Ignore Or h <> #PB_Ignore : ResizeWindow(fenster, #PB_Ignore, #PB_Ignore, b, h) : EndIf
  CocoaMessage(@s, CocoaMessage(0, CocoaMessage(0, 0, "NSScreen screens"), "objectAtIndex:", 0), "frame")
  p\x = x : p\y = s\size\height - y
  CocoaMessage(0, WindowID(fenster), "setFrameTopLeftPoint:@", @p)
EndProcedure

; --- Fensterhöhe einrasten (23.12.2026): Zieht gerade jemand am Rand, und an welchem? 1 = unten, 2 = oben, 0 = seitlich
Procedure.i MacZieht(fenster.i) : ProcedureReturn Bool(CocoaMessage(0, WindowID(fenster), "inLiveResize") & $FF) : EndProcedure
Procedure.i MacZiehKante(fenster.i)
  Protected r.NSRect, m.NSPoint, u.d, o.d
  CocoaMessage(@r, WindowID(fenster), "frame") : CocoaMessage(@m, 0, "NSEvent mouseLocation")
  u = Abs(m\y - r\origin\y) : o = Abs(m\y - r\origin\y - r\size\height)
  If MinD(u, o) > 24 : ProcedureReturn 0 : EndIf
  ProcedureReturn IIfI(Bool(u <= o), 1, 2)
EndProcedure
; Wie weit kann das Fenster an dieser Kante noch wachsen, ohne unter Dock oder Menüleiste zu geraten?
Procedure.i MacHoehePlatz(fenster.i, kante.i)
  Protected r.NSRect, s.NSRect, schirm = CocoaMessage(0, WindowID(fenster), "screen")
  If schirm = 0 : ProcedureReturn 0 : EndIf
  CocoaMessage(@r, WindowID(fenster), "frame") : CocoaMessage(@s, schirm, "visibleFrame")
  If kante = 2 : ProcedureReturn MaxI(0, Int(s\origin\y + s\size\height - r\origin\y - r\size\height)) : EndIf
  ProcedureReturn MaxI(0, Int(r\origin\y - s\origin\y))
EndProcedure
Procedure MacHoeheAendern(fenster.i, kante.i, d.i)            ; die andere Kante bleibt stehen
  Protected r.NSRect
  CocoaMessage(@r, WindowID(fenster), "frame")
  r\size\height + d : If kante <> 2 : r\origin\y - d : EndIf
  CocoaMessage(0, WindowID(fenster), "setFrame:@", @r, "display:", #YES)
EndProcedure

; Kam gerade ein Mausklick, und zwar nicht auf dieses Fenster? (Titelleiste, Internetseite: dort meldet PureBasic keinen Klick)
Procedure.i MacKlickNeben(fenster.i)
  Protected r.NSRect, m.NSPoint
  If MacKlickAlter(0, 1) > 0.6 And MacKlickAlter(0, 3) > 0.6 : ProcedureReturn #False : EndIf          ; 0 = Sitzung, 1 = linke, 3 = rechte Taste gedrückt
  CocoaMessage(@r, WindowID(fenster), "frame") : CocoaMessage(@m, 0, "NSEvent mouseLocation")
  ProcedureReturn Bool(m\x < r\origin\x Or m\y < r\origin\y Or m\x > r\origin\x + r\size\width Or m\y > r\origin\y + r\size\height)
EndProcedure

; Liegt gerade eine andere App vorn?
Procedure.i MacAppAktiv()
  ProcedureReturn Bool(CocoaMessage(0, CocoaMessage(0, 0, "NSApplication sharedApplication"), "isActive") & $FF)
EndProcedure

; --- Schneller Start (22.12.2026) -------------------------------------------------------------------------------------
; Bei jedem ResizeGadget eines CanvasGadgets holt PureBasic ein Ereignis ab. Dabei bearbeitet macOS auch wartende Anfragen
; von Hilfsprogrammen mit Bedienungshilfen-Zugriff und lädt dafür rund 300 ms lang Bibliotheken – mitten im Aufbau, bevor
; das Fenster zu sehen ist. Während des Aufbaus werden darum nur bereits vorliegende Ereignisse abgeholt (eigener Modus der
; Ereignisschleife, ohne zu warten); die Anfragen kommen gleich nach dem Anzeigen dran.
PrototypeC.i MacEreignisImp(self.i, cmd.i, maske.q, datum.i, modus.i, entnehmen.b)
Global MacEreignisOriginal.MacEreignisImp
Global MacAufbauLaeuft.i

ProcedureC.i MacEreignisHolen(self.i, cmd.i, maske.q, datum.i, modus.i, entnehmen.b)
  If MacAufbauLaeuft
    datum = CocoaMessage(0, 0, "NSDate distantPast")
    modus = CocoaMessage(0, 0, "NSString stringWithString:$", @"SimpliNCAufbau")
  EndIf
  ProcedureReturn MacEreignisOriginal(self, cmd, maske, datum, modus, entnehmen)
EndProcedure

Procedure MacAufbau(an.i)
  Protected cls = MacObjectGetClass(CocoaMessage(0, 0, "NSApplication sharedApplication")), sel = MacSelRegister("nextEventMatchingMask:untilDate:inMode:dequeue:")
  If cls = 0 Or Bool(an) = MacAufbauLaeuft : ProcedureReturn : EndIf
  If an
    MacEreignisOriginal = MacClassGetImplementation(cls, sel)
    If MacEreignisOriginal = 0 : ProcedureReturn : EndIf
    MacAufbauLaeuft = #True
    MacClassReplaceMethod(cls, sel, @MacEreignisHolen(), "@@:Q@@c")
  Else
    MacAufbauLaeuft = #False
    MacClassReplaceMethod(cls, sel, MacEreignisOriginal, "@@:Q@@c")          ; Normalbetrieb wieder ohne Umweg
  EndIf
EndProcedure

; Linke Maustaste gerade gedrückt?
Procedure.i MacMausGedrueckt()
  ProcedureReturn Bool(CocoaMessage(0, 0, "NSEvent pressedMouseButtons") & 1)
EndProcedure

; --- Vollbild der Ansicht (26.12.2026) --------------------------------------------------------------------------------
; Ein randloses Fenster in normaler Höhe über den ganzen Monitor; Menüleiste und Dock blendet macOS aus, solange die App vorn ist.
; So liegt nie etwas Unsichtbares über anderen Programmen oder Dialogen. Den Monitor merken, bevor das alte Fenster weg ist.
Global MacVollRahmen.NSRect
Procedure MacVollbildMerken(fenster.i)
  Protected schirm = CocoaMessage(0, WindowID(fenster), "screen")
  If schirm = 0 : schirm = CocoaMessage(0, 0, "NSScreen mainScreen") : EndIf
  CocoaMessage(@MacVollRahmen, schirm, "frame")
EndProcedure
Procedure.i MacVollbildAuf(fenster.i)
  If OpenWindow(fenster, 0, 0, 640, 480, "Vollbild", #PB_Window_BorderLess | #PB_Window_NoActivate) = 0 : ProcedureReturn #False : EndIf
  CocoaMessage(0, WindowID(fenster), "setFrame:@", @MacVollRahmen, "display:", #YES)
  CocoaMessage(0, CocoaMessage(0, 0, "NSApplication sharedApplication"), "setPresentationOptions:", 2 | 8)      ; HideDock, HideMenuBar
  ProcedureReturn #True
EndProcedure
Procedure MacVollbildZu() : CocoaMessage(0, CocoaMessage(0, 0, "NSApplication sharedApplication"), "setPresentationOptions:", 0) : EndProcedure
Procedure.i MacVollbildPasst(fenster.i)                       ; Monitor abgezogen oder umgestellt?
  Protected f.NSRect, r.NSRect, schirm = CocoaMessage(0, WindowID(fenster), "screen")
  If schirm = 0 : ProcedureReturn #False : EndIf
  CocoaMessage(@f, WindowID(fenster), "frame") : CocoaMessage(@r, schirm, "frame")
  ProcedureReturn Bool(f\origin\x = r\origin\x And f\origin\y = r\origin\y And f\size\width = r\size\width And f\size\height = r\size\height)
EndProcedure
Procedure MacZeigerWeg(fenster.i, weg.i, flaeche.i = -1) : CocoaMessage(0, 0, "NSCursor setHiddenUntilMouseMoves:", Bool(weg)) : EndProcedure
CompilerEndIf
