; html.pbi – HTML-Dateien als Seite in der Ansicht: Fläche, Links, „Quelltext“, „Netz erlauben“ (Claude, 26.12.2026)
; Gehört zu vorschau.pbi (laden, Knöpfe, Tasten). Die Seite zeigt plattform/htmlansicht.pbi, die Regeln für Links stehen in kern/html.pbi.
; #G_VHtml ist ein Behälter über der Ansicht, zwischen Kopf und Fuß. Der Text der Datei ist immer mit geladen: Er steht da, wenn der Benutzer
; ihn sehen will oder das System keine Seite zeigen kann. Nur Hauptthread. HsRoh, HsFrei und HsPfad stehen in vorschau.pbi.
EnableExplicit

Global HsAnker.s                     ; nach einem Link: diese Stelle der nächsten Seite („#…“)
Global HsZeigt.i                     ; Behälter gerade zu sehen

Procedure HsGadgetsNeu()
  ContainerGadget(#G_VHtml, 0, 0, 10, 10, #PB_Container_BorderLess) : CloseGadgetList() : HideGadget(#G_VHtml, #True) : HsZeigt = #False
EndProcedure
Procedure HsGadgetsWeg()
  If HsAktiv() : HvParken() : EndIf
  If IsGadget(#G_VHtml) : FreeGadget(#G_VHtml) : EndIf
  HsZeigt = #False
EndProcedure

Procedure HsWeg()                                             ; Seite zu; den letzten Prozess von WebKit beendet InTakt() eine Sekunde später
  If Not HsAktiv() : ProcedureReturn : EndIf
  HsPfad = "" : HvWeg() : InRestAb = ElapsedMilliseconds() + 1000 : InTaktgeber()
  If IsGadget(#G_VHtml) : HideGadget(#G_VHtml, #True) : EndIf
  HsZeigt = #False
EndProcedure

Procedure.i HsZeigen()                                        ; #False = das System kann es nicht, der Quelltext bleibt stehen
  HsWeg()
  If Not HvAuf(#G_VHtml, VsEcht, HsAnker, Bool(HsFrei <> "" And HsFrei = VsPfad), GetPathPart(CacheDatei) + "html-regel/") : HsAnker = "" : ProcedureReturn #False : EndIf
  HsPfad = VsEcht : HsAnker = "" : If VsZoom <> 1.0 : HvZoom(VsZoom) : EndIf
  ProcedureReturn #True
EndProcedure

; Von VsZeichnen: oben und unten in Punkten = belegter Platz (Kopf, Fuß)
Procedure HsPlatz(oben.i, unten.i, rand.i)
  Protected x = GadgetX(#G_VCanvas) + rand, y = GadgetY(#G_VCanvas) + oben, b = MaxI(1, GadgetWidth(#G_VCanvas) - 2 * rand), h = MaxI(1, GadgetHeight(#G_VCanvas) - oben - unten)
  If Not HsAktiv() Or Not IsGadget(#G_VHtml) : ProcedureReturn : EndIf
  If GadgetX(#G_VHtml) <> x Or GadgetY(#G_VHtml) <> y Or GadgetWidth(#G_VHtml) <> b Or GadgetHeight(#G_VHtml) <> h : ResizeGadget(#G_VHtml, x, y, b, h) : HvPlatz(b, h) : EndIf
  If HvDa And VsFertig And Not HsZeigt : HsZeigt = #True : HideGadget(#G_VHtml, #False) : EndIf
EndProcedure

; Ein Link: Netz geht in den Browser, eine Datei daneben zeigt NC selbst, mit „Zurück“
Procedure HsLink(ziel.s)
  Protected p.String, a.String, ordner.s = PfadEltern(VsEcht)
  Select HtmZiel(ziel, @p, @a)
    Case #HtmZ_Netz : VsLinkFolgen(ziel)
    Case #HtmZ_Datei
      If ArcIst(VsPfad)                                       ; VsEcht ist nur die Zwischenkopie: denselben Weg im Archiv gehen
        If Not StartsWith(p\s, ordner + "/") : MeldungZeigen("Dieser Link führt aus dem Archiv hinaus.", 6000) : AktionTitel() : ProcedureReturn : EndIf
        p\s = PfadVerbinden(PfadEltern(VsPfad), Mid(p\s, Len(ordner) + 2))
      ElseIf FileSize(p\s) = -1 : MeldungZeigen("„" + PfadAnzeige(p\s, GetHomeDirectory()) + "“ gibt es nicht.", 6000) : AktionTitel() : ProcedureReturn
      ElseIf FileSize(p\s) = -2 : Gehe(Aktiv, p\s) : ProcedureReturn
      ElseIf Not VsLinkLesbar(p\s) : MeldungZeigen("„" + PfadName(p\s) + "“ ist keine Datei zum Ansehen.", 6000) : AktionTitel() : ProcedureReturn
      EndIf
      LastElement(VsVerlauf()) : AddElement(VsVerlauf()) : VsVerlauf()\Pfad = VsPfad : VsVerlauf()\Y = 0
      HsAnker = a\s : VsDateiZeigen(p\s)
    Default : MeldungZeigen("Dieser Link wird nicht geöffnet: " + Left(ziel, 200), 6000) : AktionTitel()
  EndSelect
EndProcedure

Procedure HsRohWechseln()                                     ; Quelltext ↔ Seite (bei SVG: ↔ Bild); gilt, bis die Ansicht zugeht
  HsRoh = Bool(Not HsRoh)
  If Not VsHtml : VsWuenschen() : ProcedureReturn : EndIf
  VsX = 0 : VsY = 0 : If HsRoh : HsWeg() : ElseIf Not HsZeigen() : MeldungZeigen(HvGrund, 8000) : AktionTitel() : EndIf
  VsZeichnen()
EndProcedure

Procedure HsNetzWechseln()                                    ; Netz und Skripte, nur für diese Datei und nur, solange sie dasteht
  HsFrei = IIfS(HvFrei, "", VsPfad) : HsZeigen() : VsZeichnen()
EndProcedure

Procedure.i HsMausUnten()
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS : ProcedureReturn Bool(CocoaMessage(0, 0, "NSEvent pressedMouseButtons") & 3) : CompilerElse : ProcedureReturn #False : CompilerEndIf
EndProcedure

Procedure HsTakt()                                            ; alle 100 ms, vor FiTakt()
  Protected t.s
  If HsAktiv()
    If HvFehler <> "" : t = HvFehler : HsWeg() : MeldungZeigen("Als Seite geht es nicht: " + t, 8000) : AktionTitel() : VsZeichnen()
    ElseIf HvDa And VsFertig And Not HsZeigt : VsZeichnen() : EndIf
    If HvLink <> "" And Not DialogOffen : t = HvLink : HvLink = "" : HsLink(t) : If Not VsOffen() : ProcedureReturn : EndIf : EndIf
    ; Nach einem Klick in die Seite sollen Leertaste, Esc und Pfeile weiter NC gehören. Mit Skripten nicht: Da tippt man vielleicht in ein Feld
    If Not HvFrei And Not DialogOffen And GetActiveWindow() = VsFenster() And (HvHatFokus() Or (VsEigen And GetActiveGadget() <> #G_VCanvas)) And Not HsMausUnten() : SetActiveGadget(#G_VCanvas) : EndIf
  EndIf
  If FiRueckfall <> "" And FiRueckfall = VsPfad And VsFertig And VsHtml And Not DialogOffen
    If HsRoh Or HvDa : FiRueckfall = ""
    ElseIf Not HsAktiv() : FiUebergeben("kann NC hier nicht als Seite zeigen") : EndIf
  EndIf
EndProcedure
