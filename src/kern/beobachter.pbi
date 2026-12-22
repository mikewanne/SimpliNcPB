; beobachter.pbi – automatisches Aktualisieren wie Original (P-71, H-01/H-04, K-83, F-41) · Claude, 20.12.2026
; Alle 2 s (App im Hintergrund: alle 10 s, minimiert: nie, nicht während Laden oder eigener Aufträge) wird je Seite in
; einem eigenen Thread eine Signatur des Ordners gebildet: sortierte Liste (Name, Ordner?, Größe, mtime_ns aus lstat)
; über ALLE Einträge (auch versteckte). Die erste Signatur nach einem Einlesen ist nur Basis; weicht eine spätere ab,
; wird still neu eingelesen. Ordner weg → Sonderwert, das Hauptprogramm springt zurück.
EnableExplicit

Enumeration #PB_Event_FirstCustomValue + 20
  #Ereignis_Signatur          ; EventData() = *SigAuftrag
EndEnumeration

Structure SigAuftrag
  Seite.i
  Pfad.s
  DauerMs.i                   ; wie lange das Bilden dauerte (bestimmt die Pause bis zur nächsten Prüfung)
  Signatur.s                  ; "" = kein Ergebnis (Fehler), "WEG" = Ordner nicht mehr da
EndStructure

Global Dim SigBasis.s(2)      ; Basis je Seite ("" = noch keine)
Global Dim SigWartet.i(2)     ; läuft gerade eine Prüfung?
Global SigTakt.i
Prototype.s SigArchivProto(pfad.s)
Global SigArchiv.SigArchivProto   ; vom Hauptprogramm gesetzt (archiv.pbi): Signatur für Pfade in Archiven, "" = keins
Global Dim SigNaechste.q(2)   ; frühestens dann wieder prüfen (ElapsedMilliseconds), gilt nur für SigPfad()
Global Dim SigPfad.s(2)
#SIG_PAUSE_MAX = 30000

; Pause nach einer Prüfung: das 50-Fache ihrer Dauer (höchstens 2 % Dauerlast), höchstens 30 s. Bis 40 ms bleibt es beim
; 2-s-Takt (0). Entlastet große Ordner und Netzlaufwerke, wo jede Datei einzeln abgefragt wird (22.12.2026).
Procedure.i SigPause(dauerMs.i)
  If dauerMs <= 40 : ProcedureReturn 0 : EndIf
  If dauerMs >= #SIG_PAUSE_MAX / 50 : ProcedureReturn #SIG_PAUSE_MAX : EndIf
  ProcedureReturn dauerMs * 50
EndProcedure

; Nach einem Ergebnis (Hauptthread): nächste Prüfung einplanen.
Procedure SigEinplanen(seite.i, pfad.s, dauerMs.i)
  SigPfad(seite) = pfad
  SigNaechste(seite) = ElapsedMilliseconds() + SigPause(dauerMs)
EndProcedure

Procedure.s SignaturBilden(pfad.s)
  Protected verz, name.s, st.SysStat, fp, NewList z.s()
  If Right(pfad, 1) <> "/" : pfad + "/" : EndIf
  If FileSize(pfad) <> -2
    If SigArchiv : name = SigArchiv(pfad) : EndIf
    If name <> "" : ProcedureReturn name : EndIf
    ProcedureReturn "WEG"
  EndIf
  verz = ExamineDirectory(#PB_Any, pfad, "*")
  If verz = 0 : ProcedureReturn "" : EndIf
  While NextDirectoryEntry(verz)
    name = DirectoryEntryName(verz)
    If name = "." Or name = ".." : Continue : EndIf
    If Not SysInfo(pfad + name, @st)
      FinishDirectory(verz) : ProcedureReturn ""          ; nicht lesbar → kein Ergebnis (wie Original)
    EndIf
    AddElement(z()) : z() = name + Chr(1) + Str(Bool(SysTyp(@st) = #SYS_S_IFDIR)) + Chr(1) + Str(st\Groesse) + Chr(1) + Str(st\MSek) + "." + Str(st\MNano)
  Wend
  FinishDirectory(verz)
  SortList(z(), #PB_Sort_Ascending)
  fp = StartFingerprint(#PB_Any, #PB_Cipher_CRC32)
  ForEach z() : AddFingerprintBuffer(fp, @z(), StringByteLength(z())) : Next
  ProcedureReturn Str(ListSize(z())) + "-" + FinishFingerprint(fp)
EndProcedure

Procedure SignaturThread(*s.SigAuftrag)
  Protected start.q = ElapsedMilliseconds()
  *s\Signatur = SignaturBilden(*s\Pfad)
  *s\DauerMs = ElapsedMilliseconds() - start
  If LeserHalt
    FreeStructure(*s)
  Else
    PostEvent(#Ereignis_Signatur, LeserFenster, 0, 0, *s)
  EndIf
  LeserZaehlen(-1)
EndProcedure

; Aus dem 2-s-Takt des Hauptprogramms. appAktiv: Vordergrund? Rückgabe: nichts.
; Leerer Pfad = Seite gerade nicht zu sehen. Mitte = Seite 2.
Procedure SignaturTakt(pfadLinks.s, pfadRechts.s, pfadMitte.s, appAktiv.i, ladenL.i, ladenR.i, ladenM.i)
  Protected s, *s.SigAuftrag, pfad.s, laden
  SigTakt + 1
  If Not appAktiv And SigTakt % 5 <> 0 : ProcedureReturn : EndIf
  For s = 0 To 2
    Select s
      Case 0 : pfad = pfadLinks : laden = ladenL
      Case 1 : pfad = pfadRechts : laden = ladenR
      Default : pfad = pfadMitte : laden = ladenM
    EndSelect
    If SigWartet(s) Or laden Or pfad = "" : Continue : EndIf
    If SigPfad(s) = pfad And ElapsedMilliseconds() < SigNaechste(s) : Continue : EndIf
    *s = AllocateStructure(SigAuftrag)
    *s\Seite = s : *s\Pfad = pfad
    SigWartet(s) = #True
    LeserZaehlen(1)
    If CreateThread(@SignaturThread(), *s) = 0
      LeserZaehlen(-1) : SigWartet(s) = #False : FreeStructure(*s)
    EndIf
  Next
EndProcedure
