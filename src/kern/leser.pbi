; leser.pbi – Ordner im Hintergrund lesen (Claude, 20.12.2026)
; Regeln (FALLSTRICKE 10.1, PLAN „Beenden mit Threads“):
;  - Der Thread fasst nie ein Fenster/Gadget an. Er füllt einen eigenen LeseAuftrag und meldet ihn per PostEvent;
;    ab dann gehört der Auftrag dem Hauptthread (der ihn mit LeserFreigeben löscht).
;  - Jede Seite hat eine laufende Nummer. Ist ein Ergebnis veraltet (inzwischen anderer Ordner gewählt), verwirft der
;    Hauptthread es – so überholt ein langsames Netzlaufwerk nie einen neueren Klick.
;  - Beim Beenden: LeserAnhalten setzt das Haltesignal und wartet höchstens maxMs auf laufende Leser (sie lesen nur).
; Braucht eintraege.pbi (Structure Eintrag, #Typ_*).
EnableExplicit

Enumeration #PB_Event_FirstCustomValue
  #Ereignis_OrdnerGelesen     ; EventData() = *LeseAuftrag
  #Ereignis_FreiGelesen       ; EventData() = *FreiAuftrag
EndEnumeration

Structure LeseAuftrag
  Seite.i
  Nummer.i
  Pfad.s
  Versteckte.i
  Fehler.s                  ; "" = gelesen
  DauerMs.i                 ; wie lange das Lesen dauerte (für den Cache)
  Signatur.s                ; Ordnersignatur aus demselben Lauf (Basis für das automatische Aktualisieren)
  List Eintraege.Eintrag()
EndStructure

Structure FreiAuftrag
  Pfad.s
  Frei.q
  Gesamt.q
  Ok.i
EndStructure

Global LeserMutex = CreateMutex()
Global LeserDirekt.i                ; Während macOS Dateien zieht, ruht die Ereignisschleife: Ergebnisse zusätzlich hier ablegen
Global Dim LeserAblage.i(2)         ; je Seite das neueste *LeseAuftrag (unter LeserMutex), Ereignis kommt dann mit Daten 0
Global LeserLaufend.i               ; Anzahl laufender Hintergrund-Threads (Leser + Frei)
Global LeserHalt.i                  ; Haltesignal beim Beenden
Global LeserFenster.i = -1          ; Fenster für PostEvent
Global Dim LeserNummer.i(2)         ; aktuelle Auftragsnummer je Seite (0 = links, 1 = rechts)
Prototype.s LeserSignaturProto(pfad.s)
Prototype.s LeserCacheTextProto(*a)
Prototype LeserCacheSchreibenProto(pfad.s, text.s)
Prototype.i LeserArchivProto(*a)
Global LeserArchiv.LeserArchivProto                  ; vom Hauptprogramm gesetzt (archiv.pbi): Pfade in Archiven, #True = erledigt
Global LeserCacheText.LeserCacheTextProto            ; vom Hauptprogramm gesetzt (cache.pbi), läuft im Lese-Thread
Global LeserCacheSchreiben.LeserCacheSchreibenProto
Global LeserSignatur.LeserSignaturProto  ; vom Hauptprogramm gesetzt (beobachter.pbi SignaturBilden)

Procedure LeserZaehlen(delta.i)
  LockMutex(LeserMutex)
  LeserLaufend + delta
  UnlockMutex(LeserMutex)
EndProcedure

; macOS trennt seit Catalina Programme in /Applications und /System/Applications (sowie Utilities).
; Der Finder zeigt beide zusammen; hier ermitteln wir den passenden System-Zusatzordner (auch unter /Volumes/<Start>/…).
Procedure.s LeserMacSystemZusatz(pfad.s)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected p.s = PfadNormal(pfad), wurzel.s
    If p = "/Applications"
      If FileSize("/System/Applications") = -2 : ProcedureReturn "/System/Applications" : EndIf
    ElseIf p = "/Applications/Utilities"
      If FileSize("/System/Applications/Utilities") = -2 : ProcedureReturn "/System/Applications/Utilities" : EndIf
    ElseIf StartsWith(p, "/Volumes/")
      If EndsWith(p, "/Applications") And Not EndsWith(p, "/System/Applications")
        wurzel = Left(p, Len(p) - Len("/Applications"))
        If FileSize(wurzel + "/System/Applications") = -2 : ProcedureReturn wurzel + "/System/Applications" : EndIf
      ElseIf EndsWith(p, "/Applications/Utilities") And Not EndsWith(p, "/System/Applications/Utilities")
        wurzel = Left(p, Len(p) - Len("/Applications/Utilities"))
        If FileSize(wurzel + "/System/Applications/Utilities") = -2 : ProcedureReturn wurzel + "/System/Applications/Utilities" : EndIf
      EndIf
    EndIf
  CompilerEndIf
  ProcedureReturn ""
EndProcedure

; merken: Namen für den Zusatzordner notieren. Nur dort zählt „Safari.app“ und „safari.app“ als dasselbe; unter Linux und auf
; Laufwerken mit Groß/klein stehen „Foto“ und „foto“ in einem Ordner, und beide müssen zu sehen sein.
Procedure LeserOrdnerAnhaengen(pfad.s, *a.LeseAuftrag, Map gesehen.i(), merken.i, vollPfadSetzen.i)
  Protected verz, name.s, voll.s
  If Right(pfad, 1) <> "/" : pfad + "/" : EndIf
  verz = ExamineDirectory(#PB_Any, pfad, "*")
  If verz = 0 : ProcedureReturn : EndIf
  While NextDirectoryEntry(verz) And Not LeserHalt
    name = DirectoryEntryName(verz)
    If name = "." Or name = ".." : Continue : EndIf
    If Left(name, 1) = "." And Not *a\Versteckte : Continue : EndIf
    If merken : gesehen(LCase(name)) = 1 : EndIf
    If vollPfadSetzen And FindMapElement(gesehen(), LCase(name)) : Continue : EndIf
    AddElement(*a\Eintraege())
    *a\Eintraege()\Name = name
    If vollPfadSetzen : *a\Eintraege()\VollPfad = PfadVerbinden(pfad, name) : EndIf
    *a\Eintraege()\Versteckt = Bool(Left(name, 1) = ".")
    ; Datum wie Original P-16: Erstellungsdatum, sonst Änderungsdatum
    *a\Eintraege()\Datum = DirectoryEntryDate(verz, #PB_Date_Created)
    If *a\Eintraege()\Datum <= 0 : *a\Eintraege()\Datum = DirectoryEntryDate(verz, #PB_Date_Modified) : EndIf
    If DirectoryEntryAttributes(verz) & #PB_FileSystem_Link
      voll = pfad + name
      If FileSize(voll) = -2              ; Link auf einen Ordner: wie ein Ordner öffnen (außer .app-Bündel wie Safari)
        *a\Eintraege()\Typ = #Typ_Ordner
        CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
          If LCase(Right(name, 4)) = ".app"
            *a\Eintraege()\Typ = #Typ_Datei
            *a\Eintraege()\App = #True
          EndIf
        CompilerEndIf
      Else
        *a\Eintraege()\Typ = #Typ_Link
        *a\Eintraege()\Groesse = DirectoryEntrySize(verz)
      EndIf
    ElseIf DirectoryEntryType(verz) = #PB_DirectoryEntry_Directory
      *a\Eintraege()\Typ = #Typ_Ordner
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        If LCase(Right(name, 4)) = ".app"            ; App-Bündel: wie Datei, nicht betretbar (Original P-13)
          *a\Eintraege()\Typ = #Typ_Datei
          *a\Eintraege()\App = #True
        EndIf
      CompilerEndIf
    Else
      *a\Eintraege()\Typ = #Typ_Datei
      *a\Eintraege()\Groesse = DirectoryEntrySize(verz)
    EndIf
  Wend
  FinishDirectory(verz)
EndProcedure

; Liest pfad synchron in *a\Eintraege() (ohne „.“/„..“). Setzt *a\Fehler bei Problemen. Für Tests direkt nutzbar.
Procedure LeserLesen(*a.LeseAuftrag)
  Protected verz, pfad.s = *a\Pfad, zusatz.s, NewMap gesehen.i()
  If Right(pfad, 1) <> "/" : pfad + "/" : EndIf
  ClearList(*a\Eintraege())
  *a\Fehler = ""
  Select FileSize(pfad)
    Case -1
      If LeserArchiv : If LeserArchiv(*a) : ProcedureReturn : EndIf : EndIf
      *a\Fehler = "Ordner nicht gefunden oder Laufwerk nicht verbunden"
      ProcedureReturn
    Case -2
      ; ok
    Default
      *a\Fehler = "Das ist kein Ordner"
      ProcedureReturn
  EndSelect
  verz = ExamineDirectory(#PB_Any, pfad, "*")
  If verz = 0
    *a\Fehler = "Kein Zugriff – Systemeinstellungen → Datenschutz & Sicherheit → Dateien und Ordner"
    ProcedureReturn
  EndIf
  FinishDirectory(verz)
  zusatz = LeserMacSystemZusatz(*a\Pfad)
  LeserOrdnerAnhaengen(pfad, *a, gesehen(), Bool(zusatz <> ""), #False)
  If zusatz <> "" And Not LeserHalt
    LeserOrdnerAnhaengen(zusatz, *a, gesehen(), #False, #True)
  EndIf
EndProcedure

Procedure LeserThread(*a.LeseAuftrag)
  Protected start.q = ElapsedMilliseconds(), pfad.s, text.s, merken.i
  If LeserSignatur : *a\Signatur = LeserSignatur(*a\Pfad) : EndIf     ; vor dem Lesen: nichts geht verloren
  LeserLesen(*a)
  *a\DauerMs = ElapsedMilliseconds() - start
  If LeserHalt
    FreeStructure(*a)                       ; niemand wartet mehr darauf (evtl. nur halb gelesen: nie merken)
  Else
    ; Schnappschuss für den Cache hier vorbereiten und NACH der Übergabe schreiben: Das hielt sonst die Oberfläche an
    ; (20.000 Einträge: 34 ms). Ab PostEvent gehört *a dem Hauptthread, darum vorher Text und Pfad kopieren.
    If *a\Fehler = "" And LeserCacheText And LeserCacheSchreiben
      merken = #True
      pfad = *a\Pfad
      text = LeserCacheText(*a)
    EndIf
    LockMutex(LeserMutex)
    If LeserDirekt
      Protected seite = *a\Seite
      Protected *vorher.LeseAuftrag = LeserAblage(seite), *weg = 0
      If *vorher And *vorher\Nummer > *a\Nummer : *weg = *a : Else : *weg = *vorher : LeserAblage(seite) = *a : EndIf
      If *weg : FreeStructure(*weg) : EndIf                  ; ein langsamer alter Leser verdrängt nie das neuere Ergebnis
      *a = 0
    EndIf
    UnlockMutex(LeserMutex)
    PostEvent(#Ereignis_OrdnerGelesen, LeserFenster, 0, 0, *a)
    If merken : LeserCacheSchreiben(pfad, text) : EndIf
  EndIf
  LeserZaehlen(-1)
EndProcedure

; Startet das Lesen für eine Seite. Rückgabe: die neue Auftragsnummer.
Procedure.i LeserStarten(seite.i, pfad.s, versteckte.i)
  Protected *a.LeseAuftrag = AllocateStructure(LeseAuftrag)
  LeserNummer(seite) + 1
  *a\Seite = seite
  *a\Nummer = LeserNummer(seite)
  *a\Pfad = pfad
  *a\Versteckte = versteckte
  LeserZaehlen(1)
  If CreateThread(@LeserThread(), *a) = 0
    LeserZaehlen(-1)
    *a\Fehler = "Interner Fehler: kein Thread"
    PostEvent(#Ereignis_OrdnerGelesen, LeserFenster, 0, 0, *a)
  EndIf
  ProcedureReturn *a\Nummer
EndProcedure

; Im Hauptthread nach #Ereignis_OrdnerGelesen: #True, wenn das Ergebnis noch das aktuelle ist.
Procedure.i LeserAktuell(*a.LeseAuftrag)
  ProcedureReturn Bool(*a\Nummer = LeserNummer(*a\Seite))
EndProcedure

; Hauptthread: abgelegtes Ergebnis einer Seite oder 0
Procedure.i LeserAbholen(seite.i)
  Protected *a
  LockMutex(LeserMutex)
  *a = LeserAblage(seite) : LeserAblage(seite) = 0
  UnlockMutex(LeserMutex)
  ProcedureReturn *a
EndProcedure

Procedure LeserFreigeben(*a)
  FreeStructure(*a)
EndProcedure

Procedure FreiThread(*f.FreiAuftrag)
  *f\Ok = OrtFreiErmitteln(*f\Pfad, @*f\Frei, @*f\Gesamt)
  If LeserHalt
    FreeStructure(*f)
  Else
    PostEvent(#Ereignis_FreiGelesen, LeserFenster, 0, 0, *f)
  EndIf
  LeserZaehlen(-1)
EndProcedure

Procedure FreiStarten(pfad.s)
  Protected *f.FreiAuftrag = AllocateStructure(FreiAuftrag)
  *f\Pfad = pfad
  LeserZaehlen(1)
  If CreateThread(@FreiThread(), *f) = 0
    LeserZaehlen(-1)
    FreeStructure(*f)
  EndIf
EndProcedure

; Beim Beenden: Haltesignal, höchstens maxMs warten. Rückgabe: Anzahl noch hängender Threads.
Procedure.i LeserAnhalten(maxMs.i = 2000)
  Protected ende = ElapsedMilliseconds() + maxMs, rest
  LeserHalt = #True
  Repeat
    LockMutex(LeserMutex) : rest = LeserLaufend : UnlockMutex(LeserMutex)
    If rest <= 0 Or ElapsedMilliseconds() > ende : Break : EndIf
    Delay(10)
  ForEver
  ProcedureReturn rest
EndProcedure
