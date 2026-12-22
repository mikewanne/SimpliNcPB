; suche.pbi – eigene Suche über Unterordner (Claude, 22.12.2026; ohne Oberfläche, ohne Index, für macOS und Linux)
; Je Suche ein Thread. Er legt Treffer in *s\Neu() (unter *s\Mutex), der Hauptthread holt sie ab. Der Hauptthread gibt den
; Suchlauf erst frei, wenn der Thread beendet ist (SucheFrei); ein an einem Netzlaufwerk hängender bleibt einfach stehen.
; Nie verfolgt: Verknüpfungen, Programme von innen, Systempfade (SucheAuslassen), Ordner und Dateien, die nur in der Cloud
; liegen (Öffnen würde sie herunterladen). Geöffnet werden nur normale Dateien, nur wenn „auch im Text“ gewünscht ist.
; Braucht pfade, eintraege, posix (SysInfo, SysNFC), leser (LeserHalt, LeserZaehlen).
EnableExplicit

#SUCHE_MAX = 20000                                    ; mehr Treffer zeigt niemand sinnvoll an
#SUCHE_TEXT_MAX = 20 * 1024 * 1024                    ; größere Dateien werden nicht im Text durchsucht
#SUCHE_BLOCK = 1024 * 1024
#SUCHE_DATALESS = $40000000                           ; SF_DATALESS (macOS): Inhalt liegt nur in der Cloud

HeaderSection
  #include <sys/stat.h>
  #include <fcntl.h>
  #include <unistd.h>
  /* Öffnet ohne zu warten und ohne einer Verknüpfung zu folgen und prüft erst am offenen Deskriptor: Zwischen Auflisten und
     Öffnen kann dort etwas anderes stehen. Rückgabe: Deskriptor, -1 = kein Zugriff, -2 = keine normale Datei,
     -3 = zu groß, -4 = nur in der Cloud */
  static int such_oeffnen(const char *p, long long max) {
    struct stat s;
    int f = open(p, O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC);
    if (f < 0) return -1;
    if (fstat(f, &s) != 0 || !S_ISREG(s.st_mode)) { close(f); return -2; }
#ifdef __APPLE__
    if (s.st_flags & 0x40000000) { close(f); return -4; }
#endif
    if ((long long)s.st_size > max) { close(f); return -3; }
    return f;
  }
EndHeaderSection

Structure SucheBytes
  b.a[0]
EndStructure

Structure Suchlauf
  Ordner.s                  ; Vorgaben, nach dem Start unverändert
  Muster.s
  ImText.i
  Versteckte.i
  Home.s
  Mutex.i
  List Neu.Eintrag()        ; ab hier unter Mutex
  Treffer.i
  Ordnerzahl.i
  Gesperrt.i                ; Ordner und Dateien ohne Zugriff
  Cloud.i                   ; nur in der Cloud, nicht angefasst
  Gross.i                   ; zu groß für die Textsuche
  Voll.i                    ; bei #SUCHE_MAX aufgehört
  Fertig.i
  Abbruch.i                 ; Merker vom Hauptthread
  Thread.i
  ; nur der Such-Thread
  List Worte.s()
  Joker.i
  TextKlein.s
  *Nadel                    ; Suchtext als kleine ASCII-Bytes, 0 = enthält Umlaute o. Ä.
  NadelN.i
  *Puffer
EndStructure

; --- Muster ------------------------------------------------------------------------------------------------------------
; Mehrere Wörter müssen alle vorkommen (Reihenfolge egal). Mit * oder ? gilt die ganze Eingabe für den ganzen Namen.
Procedure SucheVorbereiten(*s.Suchlauf)
  Protected m.s = LCase(SysNFC(Trim(*s\Muster))), i, w.s, ascii = #True
  ClearList(*s\Worte())
  *s\Joker = Bool(FindString(m, "*") Or FindString(m, "?"))
  If *s\Joker
    AddElement(*s\Worte()) : *s\Worte() = m
  Else
    For i = 1 To CountString(m, " ") + 1
      w = StringField(m, i, " ")
      If w <> "" : AddElement(*s\Worte()) : *s\Worte() = w : EndIf
    Next
  EndIf
  *s\TextKlein = m
  For i = 1 To Len(m)
    If Asc(Mid(m, i, 1)) > 127 : ascii = #False : Break : EndIf
  Next
  If ascii And m <> "" : *s\Nadel = Ascii(m) : *s\NadelN = Len(m) : EndIf
EndProcedure

Procedure.i SucheNamePasst(*s.Suchlauf, name.s)
  Protected n.s = LCase(SysNFC(name))
  If ListSize(*s\Worte()) = 0 : ProcedureReturn #False : EndIf
  ForEach *s\Worte()
    If *s\Joker
      If Not EtrJokerPasst(n, *s\Worte()) : ProcedureReturn #False : EndIf
    ElseIf FindString(n, *s\Worte()) = 0
      ProcedureReturn #False
    EndIf
  Next
  ProcedureReturn #True
EndProcedure

; --- Was nicht durchsucht wird -------------------------------------------------------------------------------------------
; Startet die Suche selbst in einem dieser Ordner, wird er natürlich durchsucht.
Procedure.i SucheAuslassen(pfad.s, start.s, home.s)
  Protected i, t.s, p.s = PfadNormal(pfad), a.s = PfadNormal(start), h.s = PfadNormal(home)
  For i = 1 To 12
    t = StringField("/dev|/proc|/sys|/run|/Volumes|/System/Volumes|/Network|/mnt|/media|/cores|~/Library/Containers|~/Library/Group Containers", i, "|")
    If Left(t, 1) = "~"
      If h = "" : Continue : EndIf
      t = h + Mid(t, 2)
    EndIf
    If p = t : ProcedureReturn Bool(a <> t And Not StartsWith(a, t + "/")) : EndIf
  Next
  ProcedureReturn #False
EndProcedure

; „Unterordner/2024“ – Lage eines Treffers unter dem Startordner, "" = direkt darin
Procedure.s SucheOrt(voll.s, start.s)
  Protected e.s = PfadEltern(voll), a.s = PfadNormal(start)
  If a = "/" : ProcedureReturn Mid(e, 2) : EndIf
  If StartsWith(e, a + "/") : ProcedureReturn Mid(e, Len(a) + 2) : EndIf
  ProcedureReturn ""
EndProcedure

; --- Text in Dateien ---------------------------------------------------------------------------------------------------
Procedure.i SucheInBytes(*p.SucheBytes, n.i, *nadel.SucheBytes, m.i)
  Protected i, j, c.a, erstes.a = *nadel\b[0]
  For i = 0 To n - m
    c = *p\b[i] : If c >= 'A' And c <= 'Z' : c + 32 : EndIf
    If c = erstes
      j = 1
      While j < m
        c = *p\b[i + j] : If c >= 'A' And c <= 'Z' : c + 32 : EndIf
        If c <> *nadel\b[j] : Break : EndIf
        j + 1
      Wend
      If j = m : ProcedureReturn #True : EndIf
    EndIf
  Next
  ProcedureReturn #False
EndProcedure

; Gültiges UTF-8? *rest = angefangenes Zeichen am Blockende (Bytes, die in den nächsten Block gehören)
Procedure.i SucheUtf8(*p.SucheBytes, n.i, *rest.Integer)
  Protected i, k, l, c
  *rest\i = 0
  While i < n
    c = *p\b[i]
    If c < $80 : i + 1 : Continue : EndIf
    If c >= $C2 And c <= $DF : l = 1 : ElseIf c >= $E0 And c <= $EF : l = 2 : ElseIf c >= $F0 And c <= $F4 : l = 3 : Else : ProcedureReturn #False : EndIf
    For k = 1 To l
      If i + k >= n : *rest\i = n - i : ProcedureReturn #True : EndIf
      If *p\b[i + k] & $C0 <> $80 : ProcedureReturn #False : EndIf
    Next
    i + l + 1
  Wend
  ProcedureReturn #True
EndProcedure

Procedure.i SucheInText(*p.SucheBytes, n.i, format.i, klein.s)
  Protected i, t.s
  If format <> #PB_Unicode                             ; PeekS hört an einem Nullbyte auf
    For i = 0 To n - 1 : If *p\b[i] = 0 : *p\b[i] = 32 : EndIf : Next
    t = PeekS(*p, n, format | #PB_ByteLength)
  Else
    t = PeekS(*p, n / 2, #PB_Unicode)
  EndIf
  If FindString(LCase(t), klein) : ProcedureReturn #True : EndIf
  ProcedureReturn Bool(FindString(LCase(SysNFC(t)), klein))
EndProcedure

; Steht der Suchtext in der Datei? Unbekannter Inhalt (Bilder, Programme …) zählt als nein.
Procedure.i SucheInDatei(*s.Suchlauf, pfad.s)
  Protected n, uebrig, gelesen, gesamt, *p.SucheBytes, treffer, erster = #True, format = #PB_UTF8, rest, i, ueberlapp, dreh, gedreht, letzter, c.a, *u, fd.l, max.q = #SUCHE_TEXT_MAX
  If *s\TextKlein = "" : ProcedureReturn #False : EndIf
  If *s\Puffer = 0 : *s\Puffer = AllocateMemory(2 * #SUCHE_BLOCK) : If *s\Puffer = 0 : ProcedureReturn #False : EndIf : EndIf
  *p = *s\Puffer
  ueberlapp = MinI(#SUCHE_BLOCK / 2, Len(*s\TextKlein) * 4 + 8)
  *u = UTF8(pfad)
  ! v_fd = such_oeffnen((const char*)p_u, v_max);
  FreeMemory(*u)
  If fd < 0
    LockMutex(*s\Mutex)
    Select fd
      Case -1 : *s\Gesperrt + 1
      Case -3 : *s\Gross + 1
      Case -4 : *s\Cloud + 1
    EndSelect
    UnlockMutex(*s\Mutex)
    ProcedureReturn #False
  EndIf
  Repeat
    If *s\Abbruch Or LeserHalt : Break : EndIf
    gelesen = 0                                         ; Block voll machen: read darf auch weniger liefern
    Repeat
      i = SysRead(fd, *p + uebrig + gelesen, #SUCHE_BLOCK - gelesen)
      If i > 0 : gelesen + i : EndIf
    Until i <= 0 Or gelesen = #SUCHE_BLOCK
    letzter = Bool(gelesen < #SUCHE_BLOCK)
    If (gelesen <= 0 And rest = 0) Or gesamt > #SUCHE_TEXT_MAX : Break : EndIf       ; wächst die Datei gerade, ist irgendwann Schluss
    n = uebrig + gelesen : gesamt + gelesen
    If erster
      erster = #False
      If n >= 2 And *p\b[0] = $FF And *p\b[1] = $FE : format = #PB_Unicode
      ElseIf n >= 2 And *p\b[0] = $FE And *p\b[1] = $FF : format = #PB_Unicode : dreh = #True
      Else
        For i = 0 To MinI(n, 8192) - 1 : If *p\b[i] = 0 : Break 2 : EndIf : Next        ; Binärdatei
      EndIf
    EndIf
    If format <> #PB_Unicode And *s\Nadel
      If SucheInBytes(*p, n, *s\Nadel, *s\NadelN) : treffer = #True : Break : EndIf
      uebrig = MinI(n, *s\NadelN - 1)
    Else
      rest = 0
      If format = #PB_UTF8 And Not SucheUtf8(*p, n, @rest) : format = #PB_Ascii : rest = 0 : EndIf
      If format = #PB_UTF8 And letzter And rest : format = #PB_Ascii : rest = 0 : EndIf     ; am Dateiende kommt nichts mehr: Latin-1
      If format = #PB_Unicode : rest = n & 1 : EndIf
      If dreh                                           ; Big Endian: neue Zeichen umdrehen, der Überlapp ist es schon
        i = gedreht
        While i + 1 < n : c = *p\b[i] : *p\b[i] = *p\b[i + 1] : *p\b[i + 1] = c : i + 2 : Wend
      EndIf
      If SucheInText(*p, n - rest, format, *s\TextKlein) : treffer = #True : Break : EndIf
      uebrig = MinI(n, ueberlapp + rest)
      If format = #PB_Unicode And (n - uebrig) & 1 : uebrig + 1 : EndIf
      If format = #PB_UTF8                              ; nicht mitten in einem Zeichen anfangen
        While uebrig < n And *p\b[n - uebrig] & $C0 = $80 : uebrig + 1 : Wend
      EndIf
    EndIf
    If letzter : Break : EndIf
    gedreht = uebrig - rest
    If uebrig : MoveMemory(*p + n - uebrig, *p, uebrig) : EndIf
  ForEver
  SysClose(fd)
  ProcedureReturn treffer
EndProcedure

; --- Durchlauf ---------------------------------------------------------------------------------------------------------
Procedure SucheTreffer(*s.Suchlauf, *e.Eintrag)
  LockMutex(*s\Mutex)
  LastElement(*s\Neu()) : AddElement(*s\Neu()) : CopyStructure(*e, @*s\Neu(), Eintrag)
  *s\Treffer + 1
  If *s\Treffer >= #SUCHE_MAX : *s\Voll = #True : EndIf
  UnlockMutex(*s\Mutex)
EndProcedure

; Sucht synchron (Thread und Tests). Nahe Ordner zuerst, damit die ersten Treffer die naheliegenden sind.
Procedure SucheLaufen(*s.Suchlauf)
  Protected NewList offen.s(), e.Eintrag, leer.Eintrag, st.SysStat, p.s, name.s, voll.s, d, art, passt, ordner
  SucheVorbereiten(*s)
  AddElement(offen()) : offen() = PfadNormal(*s\Ordner)
  While FirstElement(offen()) And Not *s\Voll And Not *s\Abbruch And Not LeserHalt
    p = offen() : DeleteElement(offen())
    If Not SysInfo(p, @st) : Continue : EndIf
    If st\Flags & #SUCHE_DATALESS
      LockMutex(*s\Mutex) : *s\Cloud + 1 : UnlockMutex(*s\Mutex) : Continue
    EndIf
    d = ExamineDirectory(#PB_Any, p, "*")
    LockMutex(*s\Mutex)
    If d : *s\Ordnerzahl + 1 : Else : *s\Gesperrt + 1 : EndIf
    UnlockMutex(*s\Mutex)
    If d = 0 : Continue : EndIf
    While NextDirectoryEntry(d) And Not *s\Voll And Not *s\Abbruch And Not LeserHalt
      name = DirectoryEntryName(d)
      If name = "." Or name = ".." Or (Left(name, 1) = "." And Not *s\Versteckte) : Continue : EndIf
      voll = PfadVerbinden(p, name)
      CopyStructure(@leer, @e, Eintrag)
      ordner = #False
      If DirectoryEntryAttributes(d) & #PB_FileSystem_Link
        art = #Typ_Link
      ElseIf DirectoryEntryType(d) = #PB_DirectoryEntry_Directory
        art = #Typ_Ordner : ordner = #True
        CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
          If LCase(Right(name, 4)) = ".app" : art = #Typ_Datei : e\App = #True : ordner = #False : EndIf
        CompilerEndIf
      Else
        art = #Typ_Datei
      EndIf
      If ordner And Not SucheAuslassen(voll, *s\Ordner, *s\Home) : LastElement(offen()) : AddElement(offen()) : offen() = voll : EndIf
      passt = SucheNamePasst(*s, name)
      If Not passt And *s\ImText And art = #Typ_Datei And Not e\App And SysInfo(voll, @st) And SysTyp(@st) = #SYS_S_IFREG And st\Groesse > 0
        If st\Flags & #SUCHE_DATALESS                    ; schon vor dem Öffnen, damit nichts heruntergeladen wird
          LockMutex(*s\Mutex) : *s\Cloud + 1 : UnlockMutex(*s\Mutex)
        Else
          passt = SucheInDatei(*s, voll)
        EndIf
      EndIf
      If passt
        e\Name = name : e\Typ = art : e\VollPfad = voll : e\Ort = SucheOrt(voll, *s\Ordner) : e\Versteckt = Bool(Left(name, 1) = ".")
        e\Datum = DirectoryEntryDate(d, #PB_Date_Created)
        If e\Datum <= 0 : e\Datum = DirectoryEntryDate(d, #PB_Date_Modified) : EndIf
        If art <> #Typ_Ordner And Not e\App : e\Groesse = DirectoryEntrySize(d) : EndIf
        If art = #Typ_Link And FileSize(voll) = -2 : e\Typ = #Typ_Ordner : EndIf          ; öffnet sich wie ein Ordner (wie in leser.pbi)
        SucheTreffer(*s, @e)
      EndIf
    Wend
    FinishDirectory(d)
  Wend
  If *s\Nadel : FreeMemory(*s\Nadel) : *s\Nadel = 0 : EndIf
  If *s\Puffer : FreeMemory(*s\Puffer) : *s\Puffer = 0 : EndIf
EndProcedure

Procedure SucheThread(*s.Suchlauf)
  SucheLaufen(*s)
  LockMutex(*s\Mutex) : *s\Fertig = #True : UnlockMutex(*s\Mutex)
  LeserZaehlen(-1)
EndProcedure

Procedure.i SucheNeu(ordner.s, muster.s, imText.i, versteckte.i, home.s)
  Protected *s.Suchlauf = AllocateStructure(Suchlauf)
  *s\Ordner = PfadNormal(ordner) : *s\Muster = muster : *s\ImText = imText : *s\Versteckte = versteckte : *s\Home = home
  *s\Mutex = CreateMutex()
  ProcedureReturn *s
EndProcedure

; #True = freigegeben, #False = der Thread läuft noch
Procedure.i SucheFrei(*s.Suchlauf)
  If *s\Thread And IsThread(*s\Thread) : ProcedureReturn #False : EndIf
  FreeMutex(*s\Mutex) : FreeStructure(*s)
  ProcedureReturn #True
EndProcedure

Procedure.i SucheLos(*s.Suchlauf)
  LeserZaehlen(1)
  *s\Thread = CreateThread(@SucheThread(), *s)
  If *s\Thread = 0 : LeserZaehlen(-1) : EndIf
  ProcedureReturn Bool(*s\Thread)
EndProcedure

; --- Trefferliste auffrischen ------------------------------------------------------------------------------------------
; Wirft verschwundene Treffer hinaus und erneuert Größen; meldet wie ein gelesener Ordner (LeseAuftrag, leser.pbi).
Procedure SuchePruefen(*a.LeseAuftrag)
  Protected st.SysStat
  ForEach *a\Eintraege()
    If LeserHalt : Break : EndIf
    If Not SysInfo(*a\Eintraege()\VollPfad, @st)
      DeleteElement(*a\Eintraege())
    ElseIf SysTyp(@st) = #SYS_S_IFREG
      *a\Eintraege()\Groesse = st\Groesse
    EndIf
  Next
EndProcedure

Procedure SuchePruefThread(*a.LeseAuftrag)
  SuchePruefen(*a)
  If LeserHalt : FreeStructure(*a) : Else : PostEvent(#Ereignis_OrdnerGelesen, LeserFenster, 0, 0, *a) : EndIf
  LeserZaehlen(-1)
EndProcedure

; Sind ein Ordner und etwas darin zugleich ausgewählt, zählt nur der Ordner – sonst liefe der zweite Schritt ins Leere.
Procedure SuchePfadeBereinigen(List q.s())
  Protected NewMap da.i(), p.s
  ForEach q() : da(PfadNormal(q())) = 1 : Next
  ForEach q()
    p = PfadEltern(q())
    While p <> "" And p <> "/"
      If FindMapElement(da(), p) : DeleteElement(q()) : Break : EndIf
      p = PfadEltern(p)
    Wend
  Next
EndProcedure
