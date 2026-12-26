; modell.pbi – 3D-Modelle (STL) in der Ansicht: drehen, zoomen, verschieben (Claude, 26.12.2026)
; Gehört zu vorschau.pbi (laden, Knöpfe, Tasten). Lesen und malen kann kern/stl.pbi. Das fertige Bild liegt wie jedes andere in VsBild,
; ist aber immer so groß wie die Fläche.
; Gemalt wird in einem Thread, je Modell höchstens einer. Während der Bewegung grob (ohne glatte Kanten, bei großen Modellen kleiner), danach fein.
; Der Hauptthread wartet auf ein Bild höchstens #Dm_Warten ms: Auf dem Mac steht beim Ziehen die Ereignisschleife, sonst käme keins an.
; Solange der Thread malt (Laeuft), gehört ihm das Modell. Geht die Ansicht vorher zu, wandert es nach DmAlt() und wird danach freigegeben.
EnableExplicit

#Ereignis_Modell = #PB_Event_FirstCustomValue + 69              ; ohne Daten: nur „sieh nach“
#Dm_Dreh = 30.0                      ; Blick am Anfang
#Dm_Kipp = 25.0
#Dm_Warten = 40
#Dm_Ruhe = 150                       ; ms ohne Bewegung, dann fein
#Dm_MaxGlatt = 3000000               ; Punkte: darüber (sehr große Fenster) ohne Glätten, das kostete zu viel Speicher

Structure DmModell
  M.StlModell
  Halt.i                             ; Hauptthread sagt: aufhören
  Laeuft.i                           ; nur Hauptthread: ein Thread malt gerade
  Fertig.i                           ; Semaphore des Threads
  A.StlAnsicht                       ; Auftrag
  B.i
  H.i
  Fein.i
  Stand.s
  Bild.i                             ; Ergebnis, 0 = abgebrochen
  Ms.i
EndStructure
Global *Dm.DmModell, NewList DmAlt.i()
Global DmDreh.d = #Dm_Dreh, DmKipp.d = #Dm_Kipp, DmX.d, DmY.d     ; Blick; Verschiebung in mm auf dem Bildschirm
Global DmPfad.s                       ; dieselbe Datei neu gespeichert: der Blick bleibt
Global DmGemalt.s, DmGemaltFein.i, DmTeiler.i = 1, DmBewegt.q, DmSchieben.i

Procedure.i DmAktiv() : ProcedureReturn Bool(*Dm <> 0) : EndProcedure

; Thread der Ansicht: lesen. 0 = Fehler
Procedure.i DmLaden(pfad.s, *fehler.String)
  Protected *s.DmModell = AllocateStructure(DmModell)
  If *s = 0 : *fehler\s = "Dafür reicht der Speicher nicht." : ProcedureReturn 0 : EndIf
  If Not StlLesen(pfad, @*s\M, *fehler, @LeserHalt) : FreeStructure(*s) : ProcedureReturn 0 : EndIf
  *s\Fertig = CreateSemaphore()
  ProcedureReturn *s
EndProcedure
Procedure DmFrei(*s.DmModell)
  If *s\Bild : FreeImage(*s\Bild) : EndIf
  StlFrei(@*s\M) : FreeSemaphore(*s\Fertig) : FreeStructure(*s)
EndProcedure

Procedure DmThread(*s.DmModell)
  Protected f.StlFlaeche, a.StlAnsicht, k = 1, t.q = ElapsedMilliseconds()
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected pool = CocoaMessage(0, 0, "NSAutoreleasePool new")
  CompilerEndIf
  CopyStructure(*s\A, @a, StlAnsicht) : If *s\Fein And *s\B * *s\H <= #Dm_MaxGlatt : k = 2 : EndIf
  a\Mass * k : a\X * k : a\Y * k
  If StlFlaeche(@f, *s\B * k, *s\H * k) And StlMalen(@*s\M, @a, @f, @*s\Halt)
    StlKanten(@f, a\Mass, k) : If k = 2 : StlGlaetten(@f) : EndIf
    *s\Bild = PdfBildAusSpeicher(f\Punkte, *s\B, *s\H)
  EndIf
  StlFlaecheWeg(@f)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    CocoaMessage(0, pool, "drain")
  CompilerEndIf
  *s\Ms = ElapsedMilliseconds() - t
  SignalSemaphore(*s\Fertig)                                    ; ab hier gehört *s wieder dem Hauptthread
  If Not LeserHalt : PostEvent(#Ereignis_Modell, LeserFenster, 0, 0, 0) : EndIf
  LeserZaehlen(-1)
EndProcedure

Procedure.i DmGrund() : ProcedureReturn IIfI(VsVoll, 0, Farbe\Liste) : EndProcedure
Procedure.i DmHell(farbe.i) : ProcedureReturn Bool(Red(farbe) * 3 + Green(farbe) * 6 + Blue(farbe) > 1400) : EndProcedure

; Pixel je mm bei 100 %: Am Anfang passt das Modell ganz hinein. Hängt nicht vom Drehen ab, sonst pumpte es dabei.
Procedure.d DmMass(b.i, h.i)
  Protected a.StlAnsicht : a\Dreh = #Dm_Dreh : a\Kipp = #Dm_Kipp
  StlEinpassen(@*Dm\M, @a, b, h) : ProcedureReturn a\Mass
EndProcedure

Procedure.s DmStand()                                           ; alles, wovon das Bild abhängt
  ProcedureReturn Str(VsFlB) + "x" + Str(VsFlH) + " " + StrD(DmDreh, 3) + " " + StrD(DmKipp, 3) + " " + StrD(DmX, 4) + " " + StrD(DmY, 4) + " " + StrD(VsZoom, 4) + " " + Str(DmGrund())
EndProcedure

Procedure DmStarten(fein.i)
  Protected t = IIfI(fein, 1, DmTeiler), *a.StlAnsicht = @*Dm\A
  *Dm\B = MaxI(16, VsFlB / t) : *Dm\H = MaxI(16, VsFlH / t) : *Dm\Fein = fein : *Dm\Stand = DmStand()
  *a\Dreh = DmDreh : *a\Kipp = DmKipp : *a\Mass = DmMass(*Dm\B, *Dm\H) * VsZoom : *a\X = DmX * *a\Mass : *a\Y = DmY * *a\Mass
  *a\Grund = DmGrund() : *a\Farbe = IIfI(DmHell(*a\Grund), RGB(120, 146, 186), RGB(150, 172, 205))
  *Dm\Halt = #False : *Dm\Laeuft = #True : LeserZaehlen(1)
  If CreateThread(@DmThread(), *Dm) = 0 : *Dm\Laeuft = #False : LeserZaehlen(-1) : EndIf
EndProcedure

Procedure.i DmAbholen(ms.i)                                     ; #True = neues Bild in VsBild
  Protected ende.q = ElapsedMilliseconds() + ms, neu
  If Not *Dm\Laeuft : ProcedureReturn #False : EndIf
  While Not TrySemaphore(*Dm\Fertig)
    If ElapsedMilliseconds() >= ende : ProcedureReturn #False : EndIf
    Delay(1)
  Wend
  *Dm\Laeuft = #False : neu = Bool(*Dm\Bild <> 0)
  If neu
    If VsBild : FreeImage(VsBild) : EndIf
    VsBild = *Dm\Bild : *Dm\Bild = 0 : DmGemalt = *Dm\Stand : DmGemaltFein = *Dm\Fein
    If Not *Dm\Fein And *Dm\Ms > 45 And DmTeiler < 3 : DmTeiler + 1 : ElseIf Not *Dm\Fein And *Dm\Ms < 10 And DmTeiler > 1 : DmTeiler - 1 : EndIf
  EndIf
  ProcedureReturn neu
EndProcedure

; Sorgt dafür, dass das Bild zum Blick passt; wartet höchstens ms auf ein neues
Procedure DmFrisch(ms.i)
  Protected neu, fein
  If *Dm = 0 Or Not VsOffen() Or Not VsFertig : ProcedureReturn : EndIf
  neu = DmAbholen(0)
  If *Dm\Laeuft And *Dm\Fein And *Dm\Stand <> DmStand() : *Dm\Halt = #True : neu | DmAbholen(ms) : EndIf      ; schon wieder in Bewegung: das feine Bild braucht keiner mehr
  If Not *Dm\Laeuft
    fein = Bool(Not VsZieh And ElapsedMilliseconds() - DmBewegt > #Dm_Ruhe)
    If DmGemalt <> DmStand() Or (fein And Not DmGemaltFein) : DmStarten(fein) : If ms : neu | DmAbholen(ms) : EndIf : EndIf
  EndIf
  If neu : VsZeichnen() : EndIf
EndProcedure

Procedure DmTakt()                                              ; alle 100 ms (vor FiTakt) und nach #Ereignis_Modell
  ForEach DmAlt() : Protected *s.DmModell = DmAlt() : If TrySemaphore(*s\Fertig) : DmFrei(*s) : DeleteElement(DmAlt()) : EndIf : Next
  If Not VsOffen() : ProcedureReturn : EndIf
  If FiRueckfall <> "" And FiRueckfall = VsPfad And VsFertig And VsArt = #Vor_Modell And Not DialogOffen
    If *Dm : FiRueckfall = "" : Else : FiUebergeben("ist für NC kein lesbares 3D-Modell") : ProcedureReturn : EndIf
  EndIf
  DmFrisch(0)
EndProcedure

Procedure DmAnfang() : DmDreh = #Dm_Dreh : DmKipp = #Dm_Kipp : DmX = 0 : DmY = 0 : EndProcedure
Procedure.i DmVerstellt() : ProcedureReturn Bool(*Dm And (DmDreh <> #Dm_Dreh Or DmKipp <> #Dm_Kipp Or DmX <> 0 Or DmY <> 0)) : EndProcedure

Procedure DmWeg()
  If *Dm = 0 : ProcedureReturn : EndIf
  If *Dm\Laeuft : *Dm\Halt = #True : AddElement(DmAlt()) : DmAlt() = *Dm : Else : DmFrei(*Dm) : EndIf
  *Dm = 0 : DmGemalt = "" : DmGemaltFein = #False
EndProcedure
Procedure DmAuf(*s.DmModell)                                    ; frisch geladen, von VsErgebnis
  *Dm = *s : DmTeiler = 1 : DmGemalt = "" : DmBewegt = 0 : If DmPfad <> VsPfad : DmPfad = VsPfad : DmAnfang() : EndIf
  If *Dm\M\Anzahl > 1000000 : DmTeiler = 2 : EndIf
EndProcedure

Procedure DmBewegen() : DmBewegt = ElapsedMilliseconds() : DmFrisch(#Dm_Warten) : EndProcedure
Procedure DmDrehen(um.d, kipp.d)                                ; Grad
  If *Dm = 0 : ProcedureReturn : EndIf
  DmDreh + um : While DmDreh >= 360 : DmDreh - 360 : Wend : While DmDreh < 0 : DmDreh + 360 : Wend
  DmKipp = ClampD(DmKipp + kipp, -90, 90) : DmBewegen()
EndProcedure
Procedure DmZiehen(dx.d, dy.d)                                  ; Punkte der Maus: quer über das Fenster ist gut eine halbe Drehung
  Protected m.d
  If Not DmSchieben : DmDrehen(-dx * 0.4, dy * 0.4) : ProcedureReturn : EndIf
  m = DmMass(VsFlB, VsFlH) * VsZoom / VsS : DmX + dx / m : DmY + dy / m : DmBewegen()
EndProcedure
Procedure DmZoomen(neu.d, ax.i, ay.i)                           ; Der Punkt (ax, ay) der Fläche bleibt stehen
  Protected m.d = DmMass(VsFlB, VsFlH), alt.d = VsZoom
  VsZoom = ClampD(neu, #Vs_ZoomMin, #Vs_ZoomMax) : If VsZoom = alt : ProcedureReturn : EndIf
  If ax >= 0 And ay >= 0 : DmX + (ax - VsFlB / 2) * (1 / (m * VsZoom) - 1 / (m * alt)) : DmY + (ay - VsFlH / 2) * (1 / (m * VsZoom) - 1 / (m * alt)) : EndIf
  DmBewegen() : VsZeichnen()                                    ; die Prozentzahl stimmt sofort
EndProcedure
Procedure DmEinpassen() : DmAnfang() : VsZoom = 1.0 : DmBewegen() : VsZeichnen() : EndProcedure
Procedure.s DmInfo() : ProcedureReturn StlMasse(@*Dm\M) + " · " + FormatNumber(*Dm\M\Anzahl, 0, ",", ".") + IIfS(Bool(*Dm\M\Anzahl = 1), " Dreieck", " Dreiecke") : EndProcedure
