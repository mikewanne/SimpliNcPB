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
Global LeserLaufend.i               ; Anzahl laufender Hintergrund-Threads (Leser + Frei)
Global LeserHalt.i                  ; Haltesignal beim Beenden
Global LeserFenster.i = -1          ; Fenster für PostEvent
Global Dim LeserNummer.i(2)         ; aktuelle Auftragsnummer je Seite (0 = links, 1 = rechts)
Prototype.s LeserSignaturProto(pfad.s)
Global LeserSignatur.LeserSignaturProto  ; vom Hauptprogramm gesetzt (beobachter.pbi SignaturBilden)

Procedure LeserZaehlen(delta.i)
  LockMutex(LeserMutex)
  LeserLaufend + delta
  UnlockMutex(LeserMutex)
EndProcedure

; Liest pfad synchron in *a\Eintraege() (ohne „.“/„..“). Setzt *a\Fehler bei Problemen. Für Tests direkt nutzbar.
Procedure LeserLesen(*a.LeseAuftrag)
  Protected verz, name.s, voll.s, pfad.s = *a\Pfad
  If Right(pfad, 1) <> "/" : pfad + "/" : EndIf
  ClearList(*a\Eintraege())
  *a\Fehler = ""
  Select FileSize(pfad)
    Case -1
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
  While NextDirectoryEntry(verz) And Not LeserHalt
    name = DirectoryEntryName(verz)
    If name = "." Or name = ".." : Continue : EndIf
    If Left(name, 1) = "." And Not *a\Versteckte : Continue : EndIf
    AddElement(*a\Eintraege())
    *a\Eintraege()\Name = name
    *a\Eintraege()\Versteckt = Bool(Left(name, 1) = ".")
    ; Datum wie Original P-16: Erstellungsdatum, sonst Änderungsdatum
    *a\Eintraege()\Datum = DirectoryEntryDate(verz, #PB_Date_Created)
    If *a\Eintraege()\Datum <= 0 : *a\Eintraege()\Datum = DirectoryEntryDate(verz, #PB_Date_Modified) : EndIf
    If DirectoryEntryAttributes(verz) & #PB_FileSystem_Link
      voll = pfad + name
      If FileSize(voll) = -2              ; Link auf einen Ordner: wie ein Ordner öffnen
        *a\Eintraege()\Typ = #Typ_Ordner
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

Procedure LeserThread(*a.LeseAuftrag)
  Protected start.q = ElapsedMilliseconds()
  If LeserSignatur : *a\Signatur = LeserSignatur(*a\Pfad) : EndIf     ; vor dem Lesen: nichts geht verloren
  LeserLesen(*a)
  *a\DauerMs = ElapsedMilliseconds() - start
  If LeserHalt
    FreeStructure(*a)                       ; niemand wartet mehr darauf
  Else
    PostEvent(#Ereignis_OrdnerGelesen, LeserFenster, 0, 0, *a)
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
