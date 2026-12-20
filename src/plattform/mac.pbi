; mac.pbi – macOS-Eigenheiten (Claude, 20.12.2026)
EnableExplicit

ImportC ""
  MacObjectGetClass.i(obj.i) As "_object_getClass"
  MacSelRegister.i(name.p-ascii) As "_sel_registerName"
  MacClassReplaceMethod.i(cls.i, sel.i, *imp, typen.p-ascii) As "_class_replaceMethod"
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
