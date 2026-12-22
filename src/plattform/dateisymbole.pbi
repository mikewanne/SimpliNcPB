; dateisymbole.pbi – echte Symbole des Systems für Dateien und Programme (Claude, 22.12.2026; Roadmap P4)
; macOS: NSWorkspace. Je Endung ein Symbol (sofort, ohne Zugriff auf die Datei); Programme (.app) haben eigene Symbole,
; die ein Hintergrund-Thread aus dem Bündel liest – ein hängendes Netzlaufwerk hält so nie die Oberfläche an.
; Ordner zeichnet weiter die Liste selbst (Ordnerfarbe des Schemas). Andere Systeme: immer 0 = selbst zeichnen.
; Braucht bild.pbi (SpBildMalenKlar) und leser.pbi (LeserZaehlen, LeserHalt, LeserFenster).
;
;   DsBild(name, istApp, pfad, px)       PB-Bild (px × px Pixel) oder 0. Nur im Hauptthread.
;   DsNachholen()                      nach StopDrawing(): Fehlendes holen; #True = noch einmal zeichnen
;   DsFertig(*auftrag)                   bei #Ereignis_Dateisymbol: Bild übernehmen → danach Listen neu zeichnen
EnableExplicit

Enumeration #PB_Event_FirstCustomValue + 60
  #Ereignis_Dateisymbol
EndEnumeration

#DS_HOECHSTENS = 400                  ; Bilder im Speicher (Retina 36×36 = 5 KB, zusammen höchstens 2 MB)

Structure DsAuftrag
  Schluessel.s
  Pfad.s
  Px.i
  *Daten                              ; px × px × 4, vormultipliziert BGRA; 0 = kein Symbol
EndStructure

Global NewMap DsBilder.i()            ; Schlüssel → Bild (0 = gibt es nicht bzw. noch unterwegs)
Global NewList DsFehlt.DsAuftrag()    ; beim Zeichnen vermisst (nur Hauptthread)
Global NewList DsWarten.DsAuftrag()   ; nur unter DsMutex
Global DsMutex = CreateMutex()
Global DsLaeuft.i                     ; Arbeits-Thread aktiv? (unter DsMutex)

; Vormultiplizierte Pixel → PB-Bild mit Alphakanal
Procedure.i DsAusDaten(*p, px.i)
  Protected bild = CreateImage(#PB_Any, px, px, 32, #PB_Image_Transparent), x, y, *q.Ascii = *p, r, g, b, a
  If bild = 0 : ProcedureReturn 0 : EndIf
  If StartDrawing(ImageOutput(bild))
    DrawingMode(#PB_2DDrawing_AllChannels)
    For y = 0 To px - 1
      For x = 0 To px - 1
        b = *q\a : *q + 1 : g = *q\a : *q + 1 : r = *q\a : *q + 1 : a = *q\a : *q + 1
        If a > 0 And a < 255 : r = MinI(255, r * 255 / a) : g = MinI(255, g * 255 / a) : b = MinI(255, b * 255 / a) : EndIf
        Plot(x, y, RGBA(r, g, b, a))
      Next
    Next
    StopDrawing()
  EndIf
  ProcedureReturn bild
EndProcedure

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  ; NSImage → Pixel. Rückgabe: Speicher oder 0.
  Procedure.i DsPixel(nsbild.i, px.i)
    Protected r.NSRect, cg, *p
    If nsbild = 0 : ProcedureReturn 0 : EndIf
    r\size\width = px : r\size\height = px
    cg = CocoaMessage(0, nsbild, "CGImageForProposedRect:", @r, "context:", 0, "hints:", 0)
    If cg
      *p = AllocateMemory(px * px * 4)
      If *p And Not SpBildMalenKlar(cg, px, px, *p) : FreeMemory(*p) : *p = 0 : EndIf
    EndIf
    ProcedureReturn *p
  EndProcedure

  Procedure DsThread(leer.i)
    Protected *a.DsAuftrag, pool
    Repeat
      LockMutex(DsMutex)
      If LeserHalt Or FirstElement(DsWarten()) = 0
        DsLaeuft = #False
        UnlockMutex(DsMutex)
        Break
      EndIf
      *a = AllocateStructure(DsAuftrag)
      CopyStructure(@DsWarten(), *a, DsAuftrag)
      DeleteElement(DsWarten())
      UnlockMutex(DsMutex)
      pool = CocoaMessage(0, 0, "NSAutoreleasePool new")
      *a\Daten = DsPixel(CocoaMessage(0, CocoaMessage(0, 0, "NSWorkspace sharedWorkspace"), "iconForFile:$", @*a\Pfad), *a\Px)
      CocoaMessage(0, pool, "drain")
      PostEvent(#Ereignis_Dateisymbol, LeserFenster, 0, 0, *a)
    ForEver
    LeserZaehlen(-1)
  EndProcedure
CompilerEndIf

Procedure DsLeeren()
  ForEach DsBilder()
    If DsBilder() : FreeImage(DsBilder()) : EndIf
  Next
  ClearMap(DsBilder())
EndProcedure

Procedure.s DsEndung(name.s)
  Protected e.s = LCase(GetExtensionPart(name))
  If e = "" Or Len(e) > 12 Or Left(name, 1) = "." And CountString(name, ".") = 1 : ProcedureReturn "" : EndIf
  ProcedureReturn e
EndProcedure

Procedure.s DsSchluessel(name.s, istApp.i, pfad.s, px.i)
  If istApp : ProcedureReturn "A" + Str(px) + pfad : EndIf
  ProcedureReturn "E" + Str(px) + DsEndung(name)
EndProcedure

; Nur nachschlagen: wird mitten im Zeichnen gerufen, und PureBasic verträgt kein StartDrawing in einem anderen (Absturz).
; Fehlendes kommt auf die Merkliste, der Aufrufer ruft nach StopDrawing() DsNachholen() und zeichnet dann neu.
Procedure.i DsBild(name.s, istApp.i, pfad.s, px.i)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected s.s
    If px < 8 Or px > 256 : ProcedureReturn 0 : EndIf
    s = DsSchluessel(name, istApp, pfad, px)
    If FindMapElement(DsBilder(), s)
      If DsBilder() Or Not istApp : ProcedureReturn DsBilder() : EndIf
    Else
      AddElement(DsFehlt())
      DsFehlt()\Schluessel = s : DsFehlt()\Px = px
      If istApp : DsFehlt()\Pfad = pfad : EndIf
    EndIf
    If istApp : ProcedureReturn DsBild("x.app", #False, "", px) : EndIf       ; noch unterwegs: allgemeines Programmsymbol
  CompilerEndIf
  ProcedureReturn 0
EndProcedure

; Rückgabe #True, wenn sofort neue Bilder da sind (Endungen). Programme folgen über #Ereignis_Dateisymbol.
Procedure.i DsNachholen()
  Protected neu = #False
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected *p, pool, e.s, bild
    If ListSize(DsFehlt()) = 0 : ProcedureReturn #False : EndIf
    If MapSize(DsBilder()) >= #DS_HOECHSTENS : DsLeeren() : EndIf
    pool = CocoaMessage(0, 0, "NSAutoreleasePool new")
    ForEach DsFehlt()
      If FindMapElement(DsBilder(), DsFehlt()\Schluessel) : Continue : EndIf      ; mehrere Dateien mit derselben Endung
      DsBilder(DsFehlt()\Schluessel) = 0
      If DsFehlt()\Pfad <> ""
        LockMutex(DsMutex)
        LastElement(DsWarten()) : AddElement(DsWarten())
        CopyStructure(@DsFehlt(), @DsWarten(), DsAuftrag)
        If Not DsLaeuft
          DsLaeuft = #True : LeserZaehlen(1)
          If CreateThread(@DsThread(), 0) = 0 : DsLaeuft = #False : LeserZaehlen(-1) : ClearList(DsWarten()) : EndIf
        EndIf
        UnlockMutex(DsMutex)
      Else
        e = Mid(DsFehlt()\Schluessel, Len(Str(DsFehlt()\Px)) + 2)
        If e = "" : e = "unbekannt" : EndIf                     ; leerer Text wäre hier ein Nullzeiger
        *p = DsPixel(CocoaMessage(0, CocoaMessage(0, 0, "NSWorkspace sharedWorkspace"), "iconForFileType:$", @e), DsFehlt()\Px)
        If *p
          bild = DsAusDaten(*p, DsFehlt()\Px) : FreeMemory(*p)
          DsBilder(DsFehlt()\Schluessel) = bild : neu = #True
        EndIf
      EndIf
    Next
    ClearList(DsFehlt())
    CocoaMessage(0, pool, "drain")
  CompilerEndIf
  ProcedureReturn neu
EndProcedure

; Rückgabe #True, wenn ein neues Bild da ist
Procedure.i DsFertig(*a.DsAuftrag)
  Protected neu = #False
  If *a\Daten
    If FindMapElement(DsBilder(), *a\Schluessel) And DsBilder() = 0          ; sonst inzwischen geleert
      DsBilder(*a\Schluessel) = DsAusDaten(*a\Daten, *a\Px) : neu = #True
    EndIf
    FreeMemory(*a\Daten)
  EndIf
  FreeStructure(*a)
  ProcedureReturn neu
EndProcedure
