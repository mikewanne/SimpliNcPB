; groessen.pbi – Ordnergrößen im Hintergrund (Claude, 22.12.2026; Roadmap P7)
; EIN Thread zählt die gewünschten Ordner nacheinander. Zurückhaltend: nur auf eigenen Laufwerken, nie in Systemordnern,
; Cloud-Ordnern oder ~/Library (dort fragt macOS sonst nach Rechten bzw. lädt Dateien herunter), keine Links, nicht auf
; andere Laufwerke, höchstens 60 s je Ordner. Ergebnisse gelten 2 Stunden; „Aktualisieren“ vergisst sie.
; Programme (.app) zählen mit: Sie ändern sich nur bei einem Update, darum gilt ihr Ergebnis 7 Tage, solange das Bündel dasselbe ist.
; Alles Gezählte steht auch im Zwischenspeicher und ist beim nächsten Start sofort da (Mike, 23.12.2026).
; Braucht pfade, orte (OrtStatfs), posix, leser, cache.
;
;   GroeErlaubt(pfad, home)      darf dieser Ordner gezählt werden?
;   GroeZaehlen(pfad, *g)        zählt sofort (Thread, Tests)
;   GroeStarten(List pfade())    neue Wunschliste, ersetzt die alte (Hauptthread)
;   GroeFertig(*e)               Ergebnis übernehmen, #True = neu zeichnen (Hauptthread, #Ereignis_Groesse)
;   GroeVonPlatte(ordner)       gemerkte Größen aus dem Zwischenspeicher holen (Hauptthread)
;   GroeLesen(pfad, *mehr)       Bytes oder -1 (unbekannt oder Netzlaufwerk); *mehr = nur „mindestens“
EnableExplicit

#Ereignis_Groesse = #PB_Event_FirstCustomValue + 63  ; EventData() = *GroeErgebnis
#GROE_GILT_MS = 2 * 60 * 60 * 1000
#GROE_PROGRAMM_S = 7 * 24 * 60 * 60
#GROE_MAX_MS = 60000
#GROE_DATALESS = $40000000                           ; SF_DATALESS: Inhalt liegt nur in der Cloud

Structure GroeErgebnis
  Pfad.s
  Bytes.q
  Mehr.i                  ; abgebrochen wegen Zeitgrenze: mindestens so viel
  Stand.q
EndStructure

Global NewMap GroeBekannt.GroeErgebnis()             ; nur Hauptthread
Global GroeMutex = CreateMutex()
Global NewList GroeWunsch.s()                        ; unter GroeMutex
Global GroeRunde.i                                   ; unter GroeMutex; neue Runde bricht die laufende Zählung ab
Global GroeLaeuft.i                                  ; unter GroeMutex

Procedure.i GroeErlaubt(pfad.s, home.s)
  Protected p.s = PfadNormal(pfad), h.s = PfadNormal(home), i, t.s
  If p = "/" Or p = "/Users" Or p = "/home" : ProcedureReturn #False : EndIf
  If p = "/System/Applications" Or StartsWith(p, "/System/Applications/") : ProcedureReturn #True : EndIf      ; Programme von macOS
  For i = 1 To 13
    t = StringField("/System|/Library|/private|/dev|/Volumes|/Network|/cores|/usr|/proc|/sys|/run|/var|/tmp", i, "|")
    If p = t : ProcedureReturn #False : EndIf
    If t <> "/Volumes" And t <> "/private" And t <> "/tmp" And StartsWith(p, t + "/") : ProcedureReturn #False : EndIf
  Next
  If h <> "" And (p = h Or p = h + "/Library" Or StartsWith(p, h + "/Library/") Or p = h + "/Dropbox" Or StartsWith(p, h + "/Dropbox/")) : ProcedureReturn #False : EndIf
  ProcedureReturn #True
EndProcedure

; Eigenes Laufwerk (kein Netz)? Kann bei hängenden Netzlaufwerken blockieren, darum nur im Thread.
Procedure.i GroeLokal(pfad.s)
  Protected *p, ok = #True
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    *p = AllocateMemory(4096)
    ok = Bool(*p And OrtStatfs(pfad, *p) = 0 And PeekL(*p + 64) & $1000)     ; f_flags: MNT_LOCAL
    If *p : FreeMemory(*p) : EndIf
  CompilerEndIf
  ProcedureReturn ok
EndProcedure

Procedure.i GroeAbbruch(runde.i)
  Protected weg
  If LeserHalt : ProcedureReturn #True : EndIf
  LockMutex(GroeMutex) : weg = Bool(runde And runde <> GroeRunde) : UnlockMutex(GroeMutex)
  ProcedureReturn weg
EndProcedure

; Rückgabe #False = abgebrochen (neue Runde oder Programmende). runde 0 = nicht abbrechen
Procedure.i GroeZaehlen(pfad.s, *g.GroeErgebnis, runde.i = 0)
  Protected NewList offen.s(), st.SysStat, dev, d, n, p.s, name.s, ende.q = ElapsedMilliseconds() + #GROE_MAX_MS
  *g\Pfad = pfad : *g\Bytes = 0 : *g\Mehr = #False
  If Not SysInfo(pfad, @st) Or SysTyp(@st) <> #SYS_S_IFDIR : ProcedureReturn #True : EndIf
  dev = st\Dev
  AddElement(offen()) : offen() = pfad
  While LastElement(offen())
    p = offen() : DeleteElement(offen())
    If GroeAbbruch(runde) : ProcedureReturn #False : EndIf
    If ElapsedMilliseconds() > ende : *g\Mehr = #True : Break : EndIf
    If Not SysInfo(p, @st) Or st\Dev <> dev : Continue : EndIf
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
      If st\Flags & #GROE_DATALESS : *g\Mehr = #True : Continue : EndIf
    CompilerEndIf
    d = ExamineDirectory(#PB_Any, p, "*")
    If d = 0 : *g\Mehr = #True : Continue : EndIf              ; kein Zugriff: ehrlich „mindestens“
    While NextDirectoryEntry(d)
      name = DirectoryEntryName(d)
      If name = "." Or name = ".." Or DirectoryEntryAttributes(d) & #PB_FileSystem_Link : Continue : EndIf
      If DirectoryEntryType(d) = #PB_DirectoryEntry_Directory
        LastElement(offen()) : AddElement(offen()) : offen() = PfadVerbinden(p, name)
      Else
        *g\Bytes + DirectoryEntrySize(d)
      EndIf
      n + 1
      If n % 500 = 0
        Delay(1)                                                ; der Platte und den anderen Programmen Luft lassen
        If GroeAbbruch(runde) : FinishDirectory(d) : ProcedureReturn #False : EndIf
      EndIf
    Wend
    FinishDirectory(d)
  Wend
  ProcedureReturn #True
EndProcedure

; Noch gültiges Ergebnis aus dem Zwischenspeicher? (nur im Thread: fragt die Platte)
Procedure.i GroeGemerkt(pfad.s, marke.s, *g.GroeErgebnis)
  Protected NewList gem.CacheGroesse()
  If Not CacheGroessenLesen("", gem(), #True, pfad) Or Not FirstElement(gem()) Or gem()\Marke <> marke : ProcedureReturn #False : EndIf
  If gem()\Alter > IIfI(Bool(marke <> ""), #GROE_PROGRAMM_S, #GROE_GILT_MS / 1000) : ProcedureReturn #False : EndIf
  *g\Pfad = pfad : *g\Bytes = gem()\Bytes : *g\Mehr = gem()\Mehr
  ProcedureReturn #True
EndProcedure

; Ein Wunsch: gemerkt oder gezählt. #False = abgebrochen. Bytes -1 = keine Angabe (Netzlaufwerk, Link auf einen Ordner)
Procedure.i GroeEinen(pfad.s, *e.GroeErgebnis, runde.i)
  Protected st.SysStat, echt.s = pfad, marke.s = SysBuendelMarke(pfad)
  *e\Pfad = pfad : *e\Bytes = -1 : *e\Mehr = #False
  If SysInfo(pfad, @st) And SysTyp(@st) = #SYS_S_IFLNK
    If marke = "" : ProcedureReturn #True : EndIf
    echt = SysEchterPfad(pfad)                                 ; Safari ist nur ein Link auf das echte Programm
  EndIf
  If echt = "" Or Not GroeLokal(echt) : ProcedureReturn #True : EndIf
  If GroeGemerkt(pfad, marke, *e) : ProcedureReturn #True : EndIf
  If Not GroeZaehlen(echt, *e, runde) : ProcedureReturn #False : EndIf
  *e\Pfad = pfad
  CacheGroesseSchreiben(pfad, marke, *e\Bytes, *e\Mehr)
  ProcedureReturn #True
EndProcedure

Procedure GroeThread(leer.i)
  Protected *e.GroeErgebnis, p.s, runde
  Repeat
    LockMutex(GroeMutex)
    If LeserHalt Or FirstElement(GroeWunsch()) = 0
      GroeLaeuft = #False : UnlockMutex(GroeMutex) : Break
    EndIf
    p = GroeWunsch() : DeleteElement(GroeWunsch()) : runde = GroeRunde
    UnlockMutex(GroeMutex)
    *e = AllocateStructure(GroeErgebnis)
    If GroeEinen(p, *e, runde) : PostEvent(#Ereignis_Groesse, LeserFenster, 0, 0, *e) : Else : FreeStructure(*e) : EndIf
  ForEver
  LeserZaehlen(-1)
EndProcedure

Procedure GroeStarten(List pfade.s())
  LockMutex(GroeMutex)
  GroeRunde + 1
  ClearList(GroeWunsch())
  ForEach pfade() : AddElement(GroeWunsch()) : GroeWunsch() = pfade() : Next
  If ListSize(pfade()) And Not GroeLaeuft
    GroeLaeuft = #True : LeserZaehlen(1)
    If CreateThread(@GroeThread(), 0) = 0 : GroeLaeuft = #False : LeserZaehlen(-1) : ClearList(GroeWunsch()) : EndIf
  EndIf
  UnlockMutex(GroeMutex)
EndProcedure

Procedure.i GroeFertig(*e.GroeErgebnis)
  If MapSize(GroeBekannt()) > 5000 : ClearMap(GroeBekannt()) : EndIf
  *e\Stand = ElapsedMilliseconds()
  CopyStructure(*e, @GroeBekannt(*e\Pfad), GroeErgebnis)
  FreeStructure(*e)
  ProcedureReturn #True
EndProcedure

; Gemerkte Größen der Einträge eines Ordners übernehmen; abgelaufene bleiben sichtbar, bis neu gezählt ist
Procedure GroeVonPlatte(ordner.s)
  Protected NewList g.CacheGroesse(), jetzt.q = ElapsedMilliseconds()
  If Not CacheGroessenLesen(PfadNormal(ordner), g()) : ProcedureReturn : EndIf
  ForEach g()
    If FindMapElement(GroeBekannt(), g()\Pfad) = 0
      AddMapElement(GroeBekannt(), g()\Pfad)
      GroeBekannt()\Pfad = g()\Pfad : GroeBekannt()\Bytes = g()\Bytes : GroeBekannt()\Mehr = g()\Mehr : GroeBekannt()\Stand = jetzt - g()\Alter * 1000
    EndIf
  Next
EndProcedure

Procedure.q GroeLesen(pfad.s, *mehr.Integer)
  If FindMapElement(GroeBekannt(), pfad) = 0 : ProcedureReturn -1 : EndIf
  *mehr\i = GroeBekannt()\Mehr
  ProcedureReturn GroeBekannt()\Bytes
EndProcedure

Procedure.i GroeBeschaeftigt()
  Protected l
  LockMutex(GroeMutex) : l = GroeLaeuft : UnlockMutex(GroeMutex)
  ProcedureReturn l
EndProcedure

; Muss (wieder) gezählt werden?
Procedure.i GroeFehlt(pfad.s)
  If FindMapElement(GroeBekannt(), pfad) = 0 : ProcedureReturn #True : EndIf
  ProcedureReturn Bool(ElapsedMilliseconds() - GroeBekannt()\Stand > #GROE_GILT_MS)
EndProcedure

; „Aktualisieren“: alles unter diesem Ordner neu zählen
Procedure GroeVergessen(ordner.s)
  Protected k.s = PfadNormal(ordner)
  If k <> "/" : k + "/" : EndIf
  ForEach GroeBekannt()
    If StartsWith(MapKey(GroeBekannt()), k) : DeleteMapElement(GroeBekannt()) : EndIf
  Next
  CacheGroessenWeg(ordner)
EndProcedure
