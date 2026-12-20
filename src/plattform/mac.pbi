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
