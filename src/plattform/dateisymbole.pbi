; dateisymbole.pbi – echte Symbole des Systems für Dateien und Programme (Claude, 22.12.2026; Roadmap P4)
; macOS: NSWorkspace. Je Endung ein Symbol (sofort, ohne Zugriff auf die Datei); Programme (.app) haben eigene Symbole,
; die ein Hintergrund-Thread aus dem Bündel liest – ein hängendes Netzlaufwerk hält so nie die Oberfläche an.
; Ordner zeichnet weiter die Liste selbst (Ordnerfarbe des Schemas). Andere Systeme: immer 0 = selbst zeichnen.
; Braucht bild.pbi (SpBildMalenKlar), leser.pbi (LeserZaehlen, LeserHalt, LeserFenster), cache.pbi und posix.pbi.
; Vorrat (Mike, 23.12.2026): Programmsymbole liegen als fertige Pixel im Zwischenspeicher. Sie erscheinen sofort, der Thread prüft danach,
; ob sich das Programm geändert hat. Ein geöffneter Ordner lädt alle seine Programme vor, die sichtbaren zuerst.
;
;   DsBild(name, istApp, pfad, px)       PB-Bild (px × px Pixel) oder 0. Nur im Hauptthread.
;   DsNachholen()                      nach StopDrawing(): Fehlendes holen; #True = noch einmal zeichnen
;   DsVorladen(pfad)                 Symbol eines Programms holen, das noch nicht im Bild ist, bzw. auf Update prüfen
;   DsFertig(*auftrag)                   bei #Ereignis_Dateisymbol: Bild übernehmen → danach Listen neu zeichnen
EnableExplicit

Enumeration #PB_Event_FirstCustomValue + 60
  #Ereignis_Dateisymbol
EndEnumeration

#DS_HOECHSTENS = 600                  ; Bilder im Speicher (Retina 36×36 = 5 KB, zusammen rund 3 MB)
#DS_VORLADEN = 250                    ; so viele Programme eines Ordners
#DS_PRUEFEN_MS = 10000                ; dasselbe Programm höchstens so oft auf ein Update prüfen

Structure DsAuftrag
  Schluessel.s
  Pfad.s
  Px.i
  Marke.s                             ; Stand des Programms, zu dem das gezeigte Bild gehört; "" = es gibt noch keins
  *Daten                              ; px × px × 4, vormultipliziert BGRA; 0 = kein Symbol
EndStructure
Structure DsStand
  Marke.s
  Ms.q                                ; zuletzt geprüft
EndStructure

Global NewMap DsBilder.i()            ; Schlüssel → Bild (0 = gibt es nicht bzw. noch unterwegs)
Global NewMap DsStaende.DsStand()     ; Schlüssel eines Programms → Stand
Global DsPx.i                         ; zuletzt gezeichnete Größe eines Programmsymbols
Global DsUmgebung.s                   ; macOS-Version und Aussehen der Symbole (hell, dunkel, getönt)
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

  Procedure.s DsVorgabe(name.s)
    Protected w = CocoaMessage(0, CocoaMessage(0, 0, "NSUserDefaults standardUserDefaults"), "stringForKey:$", @name), *u
    If w : *u = CocoaMessage(0, w, "UTF8String") : EndIf
    If *u : ProcedureReturn "." + PeekS(*u, -1, #PB_UTF8) : EndIf
    ProcedureReturn "."
  EndProcedure

  Procedure DsThread(leer.i)
    Protected *a.DsAuftrag, pool, marke.s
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
      marke = SysBuendelMarke(*a\Pfad) + "|" + DsUmgebung
      If *a\Marke = marke : FreeStructure(*a) : Continue : EndIf          ; das gezeigte Bild stimmt noch
      *a\Marke = marke
      pool = CocoaMessage(0, 0, "NSAutoreleasePool new")
      *a\Daten = DsPixel(CocoaMessage(0, CocoaMessage(0, 0, "NSWorkspace sharedWorkspace"), "iconForFile:$", @*a\Pfad), *a\Px)
      CocoaMessage(0, pool, "drain")
      If *a\Daten : CacheSymbolSchreiben(*a\Schluessel, marke, *a\Daten, *a\Px * *a\Px * 4) : EndIf
      PostEvent(#Ereignis_Dateisymbol, LeserFenster, 0, 0, *a)
    ForEver
    LeserZaehlen(-1)
  EndProcedure
CompilerEndIf

Procedure DsLeeren()
  ForEach DsBilder()
    If DsBilder() : FreeImage(DsBilder()) : EndIf
  Next
  ClearMap(DsBilder()) : ClearMap(DsStaende())
EndProcedure

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
; Auftrag für den Thread. vorn = #True: steht er schon in der Schlange, rückt er vor; „neu“ = sonst hinzufügen
Procedure DsEinreihen(*f.DsAuftrag, vorn.i, neu.i)
  Protected da
  LockMutex(DsMutex)
  If vorn
    ForEach DsWarten()
      If DsWarten()\Schluessel = *f\Schluessel : MoveElement(DsWarten(), #PB_List_First) : da = #True : Break : EndIf
    Next
  EndIf
  If neu And Not da
    If vorn : ResetList(DsWarten()) : Else : LastElement(DsWarten()) : EndIf
    AddElement(DsWarten()) : CopyStructure(*f, @DsWarten(), DsAuftrag)
    If Not DsLaeuft
      If DsUmgebung = "" : DsUmgebung = Str(OSVersion()) + DsVorgabe("AppleInterfaceStyle") + DsVorgabe("AppleIconAppearanceTheme") : EndIf
      DsLaeuft = #True : LeserZaehlen(1)
      If CreateThread(@DsThread(), 0) = 0 : DsLaeuft = #False : LeserZaehlen(-1) : ClearList(DsWarten()) : EndIf
    EndIf
  EndIf
  UnlockMutex(DsMutex)
EndProcedure

; Bild aus dem Vorrat? Danach prüft der Thread, ob es noch stimmt.
Procedure.i DsAusVorrat(*f.DsAuftrag)
  Protected marke.String, *p = CacheSymbolLesen(*f\Schluessel, *f\Px * *f\Px * 4, @marke), bild
  If *p = 0 : ProcedureReturn #False : EndIf
  bild = DsAusDaten(*p, *f\Px) : FreeMemory(*p)
  If bild = 0 : ProcedureReturn #False : EndIf
  DsBilder(*f\Schluessel) = bild
  DsStaende(*f\Schluessel)\Marke = marke\s : DsStaende()\Ms = ElapsedMilliseconds()
  *f\Marke = marke\s
  DsEinreihen(*f, #False, #True)
  ProcedureReturn #True
EndProcedure
CompilerEndIf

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
    If istApp : DsPx = px : EndIf
    If FindMapElement(DsBilder(), s) And (DsBilder() Or Not istApp) : ProcedureReturn DsBilder() : EndIf
    If FindMapElement(DsBilder(), s) = 0 Or DsLaeuft             ; unbekannt, oder unterwegs und jetzt im Bild: vorrücken lassen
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
    Protected *p, pool, e.s, bild, weiter
    If ListSize(DsFehlt()) = 0 : ProcedureReturn #False : EndIf
    If MapSize(DsBilder()) >= #DS_HOECHSTENS : DsLeeren() : EndIf
    pool = CocoaMessage(0, 0, "NSAutoreleasePool new")
    weiter = LastElement(DsFehlt())                               ; von unten nach oben: So steht die oberste Zeile am Ende ganz vorn
    While weiter
      If FindMapElement(DsBilder(), DsFehlt()\Schluessel)          ; mehrere Dateien mit derselben Endung, oder schon unterwegs
        If DsBilder() = 0 And DsFehlt()\Pfad <> "" : DsEinreihen(@DsFehlt(), #True, #False) : EndIf
        weiter = PreviousElement(DsFehlt()) : Continue
      EndIf
      DsBilder(DsFehlt()\Schluessel) = 0
      If DsFehlt()\Pfad <> ""
        If DsAusVorrat(@DsFehlt()) : neu = #True : Else : DsEinreihen(@DsFehlt(), #True, #True) : EndIf
      Else
        e = Mid(DsFehlt()\Schluessel, Len(Str(DsFehlt()\Px)) + 2)
        If e = "" : e = "unbekannt" : EndIf                     ; leerer Text wäre hier ein Nullzeiger
        *p = DsPixel(CocoaMessage(0, CocoaMessage(0, 0, "NSWorkspace sharedWorkspace"), "iconForFileType:$", @e), DsFehlt()\Px)
        If *p
          bild = DsAusDaten(*p, DsFehlt()\Px) : FreeMemory(*p)
          DsBilder(DsFehlt()\Schluessel) = bild : neu = #True
        EndIf
      EndIf
      weiter = PreviousElement(DsFehlt())
    Wend
    ClearList(DsFehlt())
    CocoaMessage(0, pool, "drain")
  CompilerEndIf
  ProcedureReturn neu
EndProcedure

Procedure DsVorladen(pfad.s)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected f.DsAuftrag
    If DsPx = 0 : ProcedureReturn : EndIf                          ; noch nie gezeichnet: Größe unbekannt
    f\Px = DsPx : f\Pfad = pfad : f\Schluessel = DsSchluessel("", #True, pfad, DsPx)
    If FindMapElement(DsBilder(), f\Schluessel)
      If DsBilder() And FindMapElement(DsStaende(), f\Schluessel) And ElapsedMilliseconds() - DsStaende()\Ms > #DS_PRUEFEN_MS
        DsStaende()\Ms = ElapsedMilliseconds() : f\Marke = DsStaende()\Marke : DsEinreihen(@f, #False, #True)
      EndIf
    ElseIf MapSize(DsBilder()) < #DS_HOECHSTENS
      DsBilder(f\Schluessel) = 0
      If Not DsAusVorrat(@f) : DsEinreihen(@f, #False, #True) : EndIf
    EndIf
  CompilerEndIf
EndProcedure

; Rückgabe #True, wenn ein neues Bild da ist
Procedure.i DsFertig(*a.DsAuftrag)
  Protected neu = #False
  If *a\Daten
    If FindMapElement(DsBilder(), *a\Schluessel)                             ; sonst inzwischen geleert
      If DsBilder() : FreeImage(DsBilder()) : EndIf                          ; das Programm wurde aktualisiert
      DsBilder() = DsAusDaten(*a\Daten, *a\Px) : neu = #True
      DsStaende(*a\Schluessel)\Marke = *a\Marke : DsStaende()\Ms = ElapsedMilliseconds()
    EndIf
    FreeMemory(*a\Daten)
  EndIf
  FreeStructure(*a)
  ProcedureReturn neu
EndProcedure
