; vergleich.pbi – zwei Ordner vergleichen und angleichen (Claude, 22.12.2026; PLAN.md „1.0 Vergleichen“)
; Vergleichen liest nur (eigener Thread). Angleichen ist ein Auftrag: Jeder Schritt wird unmittelbar vorher noch einmal mit dem Stand aus dem
; Vergleich verglichen; passt etwas nicht mehr, wird er ausgelassen und gemeldet. Ersetztes und Gelöschtes kommt in den Papierkorb.
; Links werden nie verfolgt. Ein Ordner, den es nur auf einer Seite gibt, ist EIN Eintrag. Braucht auftraege und posix.
EnableExplicit

Enumeration VglArt
  #Vg_Fehlt                          ; nur links (A)
  #Vg_Neuer                          ; links neuer
  #Vg_Aelter                         ; drüben (B) neuer – wird nie überschrieben
  #Vg_Anders                         ; gleiche Zeit, aber andere Größe oder anderer Inhalt
  #Vg_NurB                           ; nur drüben
  #Vg_Unklar                         ; nicht lesbar oder nicht vergleichbar, wird nie angefasst
  #Vg_Gleich
EndEnumeration

Enumeration VglTat
  #Vt_Nichts
  #Vt_Kopieren                       ; A → B, neu
  #Vt_Ersetzen                       ; A → B, die alte Fassung in den Papierkorb
  #Vt_Zurueck                        ; B → A, neu
  #Vt_Papierkorb                     ; B in den Papierkorb
EndEnumeration

Structure VglSeite
  Name.s                             ; "" = auf dieser Seite nicht da
  Typ.i                              ; #SYS_S_IFREG, #SYS_S_IFDIR, #SYS_S_IFLNK …
  Groesse.q
  Sek.q
  Nano.q
  CSek.q                             ; letzte Statusänderung: lässt sich anders als das Datum nicht zurücksetzen
  CNano.q
  Dev.q
  Ino.q
  Zahl.i                             ; Dateien (Ordner: im ganzen Baum)
  Summe.q                            ; Ordner: Prüfsumme über Inode, Zeit und Größe von allem darin
EndStructure

Structure VglPaar
  OrdA.s                             ; Ordner, in dem der Eintrag links liegt bzw. läge
  OrdB.s
  Rel.s                              ; Anzeige: Pfad ab der Wurzel
  A.VglSeite
  B.VglSeite
  Art.i
  Tat.i
  Grund.s                            ; bei Unklar und Anders
EndStructure

Structure Vergleich
  A.s
  B.s
  Inhalt.i                           ; Dateien gleicher Größe byteweise vergleichen
  Halt.i
  Fertig.i                           ; Fertig, Verwaist und Aktuell nur unter Mutex
  Verwaist.i                         ; das Fenster ist zu: Der Thread gibt alles selbst frei
  Gesehen.i
  Gleich.i
  Mutex.i
  Aktuell.s
  Thread.i
  List P.VglPaar()                   ; erst nach Fertig lesen
EndStructure

Structure AbgSchritt
  Was.i
  Quelle.s
  ZielOrdner.s
  Name.s
  Gegen.s                            ; Papierkorb: Dieser Pfad links muss weiterhin fehlen
  Q.VglSeite
  Z.VglSeite
EndStructure
Structure AbgleichDaten
  Wurzel.s                           ; links; muss beim Löschen noch erreichbar sein
  WurzelIno.q
  WurzelDev.q
  DruebenIno.q                       ; rechts, der Pfad steht in Auftrag\ZielOrdner
  DruebenDev.q
  Bytes.q                            ; wird drüben gebraucht
  BytesHier.q                        ; … und links, für „Hierher kopieren“
  List S.AbgSchritt()
EndStructure

Procedure.i VglMuell(name.s)                               ; Verwaltungskram der Systeme, gehört in keinen Abgleich
  Select LCase(name)
    Case ".ds_store", "thumbs.db", "desktop.ini", ".localized", ".spotlight-v100", ".trashes", ".fseventsd", ".temporaryitems", ".documentrevisions-v100", "$recycle.bin", "system volume information", "lost+found" : ProcedureReturn #True
  EndSelect
  ProcedureReturn Bool(Left(name, 2) = "._" Or Left(name, 7) = ".Trash-" Or StartsWith(name, #SYS_TMP_PRAEFIX$))
EndProcedure

; Namen eines Ordners ohne Müll. #False = nicht lesbar oder angehalten
Procedure.i VglNamen(pfad.s, List n.s(), *halt.Integer)
  Protected d = ExamineDirectory(#PB_Any, pfad, "*"), name.s
  ClearList(n()) : If d = 0 : ProcedureReturn #False : EndIf
  While NextDirectoryEntry(d)
    If *halt\i : FinishDirectory(d) : ProcedureReturn #False : EndIf
    name = DirectoryEntryName(d)
    If name <> "." And name <> ".." And Not VglMuell(name) : AddElement(n()) : n() = name : EndIf
  Wend
  FinishDirectory(d)
  ProcedureReturn #True
EndProcedure

Procedure.i VglStand(pfad.s, *s.VglSeite)                  ; Eckdaten ohne den Namen; #False = nicht da
  Protected st.SysStat
  If Not SysInfo(pfad, @st) : ProcedureReturn #False : EndIf
  *s\Typ = SysTyp(@st) : *s\Groesse = 0 : If *s\Typ = #SYS_S_IFREG : *s\Groesse = st\Groesse : EndIf
  *s\Sek = st\MSek : *s\Nano = st\MNano : *s\CSek = st\CSek : *s\CNano = st\CNano : *s\Dev = st\Dev : *s\Ino = st\Ino : *s\Zahl = Bool(*s\Typ <> #SYS_S_IFDIR) : *s\Summe = 0
  ProcedureReturn #True
EndProcedure

; Zählt einen ganzen Baum. #False = etwas darin ist nicht lesbar oder abgebrochen
Procedure.i VglBaum(pfad.s, *s.VglSeite, *halt.Integer)
  Protected NewList n.s(), k.VglSeite, ok = #True
  If Not VglNamen(pfad, n(), *halt) : ProcedureReturn #False : EndIf
  ForEach n()
    If *halt\i Or Not VglStand(PfadVerbinden(pfad, n()), @k) : ProcedureReturn #False : EndIf
    *s\Summe + (k\Ino * 31 + k\Sek * 7 + k\Nano + k\CSek * 5 + k\CNano * 3 + k\Groesse * 13)
    *s\Zahl + k\Zahl : *s\Groesse + k\Groesse
    If k\Typ = #SYS_S_IFDIR And Not VglBaum(PfadVerbinden(pfad, n()), *s, *halt) : ok = #False : EndIf
  Next
  ProcedureReturn ok
EndProcedure

Procedure.i VglZeitGleich(a.q, b.q)                        ; FAT rundet auf 2 s; nach der Zeitumstellung liegt FAT genau 1 h daneben
  Protected d.q = Abs(a - b)
  ProcedureReturn Bool(d <= 2 Or (d >= 3598 And d <= 3602))
EndProcedure

Procedure.i VglVoll(fd.i, *p, n.i)                         ; liest n Bytes oder bis zum Ende (ein read darf weniger liefern), -1 = Fehler
  Protected da, k
  While da < n
    k = SysRead(fd, *p + da, n - da)
    If k < 0 : ProcedureReturn -1 : EndIf
    If k = 0 : Break : EndIf
    da + k
  Wend
  ProcedureReturn da
EndProcedure

Procedure.i VglInhalt(a.s, b.s, *halt.Integer)             ; 1 = gleich, 0 = verschieden, -1 = nicht lesbar oder abgebrochen
  Protected fa, fb, *a, *b, na, nb, e = 1, block = 1 << 20
  fa = SysOeffnenLesen(a) : If fa < 0 : ProcedureReturn -1 : EndIf
  fb = SysOeffnenLesen(b) : If fb < 0 : SysClose(fa) : ProcedureReturn -1 : EndIf
  *a = AllocateMemory(block, #PB_Memory_NoClear) : *b = AllocateMemory(block, #PB_Memory_NoClear)
  Repeat
    If *halt\i : e = -1 : Break : EndIf
    na = VglVoll(fa, *a, block) : nb = VglVoll(fb, *b, block)
    If na < 0 Or nb < 0 : e = -1 : Break : EndIf
    If na <> nb : e = 0 : Break : EndIf
    If na = 0 : Break : EndIf
    If Not CompareMemory(*a, *b, na) : e = 0 : Break : EndIf
  ForEver
  FreeMemory(*a) : FreeMemory(*b) : SysClose(fa) : SysClose(fb)
  ProcedureReturn e
EndProcedure

; Reine Einordnung zweier Dateien; inhalt: 1 gleich, 0 verschieden, -2 = nicht verglichen
Procedure.i VglEinordnen(*a.VglSeite, *b.VglSeite, inhalt.i)
  If inhalt = 1 : ProcedureReturn #Vg_Gleich : EndIf
  If VglZeitGleich(*a\Sek, *b\Sek)
    If *a\Groesse = *b\Groesse And inhalt <> 0 : ProcedureReturn #Vg_Gleich : EndIf
    ProcedureReturn #Vg_Anders
  EndIf
  ProcedureReturn IIfI(Bool(*a\Sek > *b\Sek), #Vg_Neuer, #Vg_Aelter)
EndProcedure

Procedure.i VglVorgabe(art.i)
  If art = #Vg_Fehlt : ProcedureReturn #Vt_Kopieren : EndIf
  If art = #Vg_Neuer : ProcedureReturn #Vt_Ersetzen : EndIf
  ProcedureReturn #Vt_Nichts
EndProcedure

Procedure.i VglErlaubt(art.i, tat.i)                       ; drüben Neueres und Unklares ist unantastbar
  Select tat
    Case #Vt_Nichts : ProcedureReturn #True
    Case #Vt_Kopieren : ProcedureReturn Bool(art = #Vg_Fehlt)
    Case #Vt_Ersetzen : ProcedureReturn Bool(art = #Vg_Neuer Or art = #Vg_Anders)
    Case #Vt_Zurueck, #Vt_Papierkorb : ProcedureReturn Bool(art = #Vg_NurB)
  EndSelect
  ProcedureReturn #False
EndProcedure

Procedure VglEintrag(*v.Vergleich, ordA.s, ordB.s, rel.s, *a.VglSeite, *b.VglSeite, art.i, grund.s = "")
  If art = #Vg_Gleich : *v\Gleich + 1 : ProcedureReturn : EndIf
  AddElement(*v\P())
  *v\P()\OrdA = ordA : *v\P()\OrdB = ordB : *v\P()\Rel = rel : *v\P()\Art = art : *v\P()\Tat = VglVorgabe(art) : *v\P()\Grund = grund
  If *a : CopyStructure(*a, @*v\P()\A, VglSeite) : EndIf
  If *b : CopyStructure(*b, @*v\P()\B, VglSeite) : EndIf
EndProcedure

; Nur auf einer Seite vorhanden
Procedure VglEinzeln(*v.Vergleich, ordA.s, ordB.s, rel.s, *s.VglSeite, links.i)
  Protected art = IIfI(links, #Vg_Fehlt, #Vg_NurB), grund.s, pfad.s = PfadVerbinden(IIfS(links, ordA, ordB), *s\Name)
  Select *s\Typ
    Case #SYS_S_IFREG, #SYS_S_IFLNK
    Case #SYS_S_IFDIR
      If Not VglBaum(pfad, *s, @*v\Halt) : art = #Vg_Unklar : grund = "darin ist etwas nicht lesbar" : EndIf
    Default : art = #Vg_Unklar : grund = "Sonderdatei"
  EndSelect
  If links : VglEintrag(*v, ordA, ordB, rel, *s, 0, art, grund) : Else : VglEintrag(*v, ordA, ordB, rel, 0, *s, art, grund) : EndIf
EndProcedure

; Liest einen Ordner als Karte „Name in Normalform → Eckdaten“. doppelt(): Namen, die sich nur in der Schreibweise der Umlaute unterscheiden
Procedure.i VglKarte(pfad.s, Map m.VglSeite(), List doppelt.s(), *halt.Integer)
  Protected NewList n.s(), s.VglSeite, k.s
  If Not VglNamen(pfad, n(), *halt) : ProcedureReturn #False : EndIf
  ForEach n()
    If *halt\i : ProcedureReturn #False : EndIf
    k = SysNFC(n())
    If FindMapElement(m(), k) : AddElement(doppelt()) : doppelt() = k : Continue : EndIf
    If Not VglStand(PfadVerbinden(pfad, n()), @s) : s\Typ = 0 : EndIf                       ; verschwunden oder gesperrt: Typ 0 = unklar
    s\Name = n() : CopyStructure(@s, @m(k), VglSeite)
  Next
  ProcedureReturn #True
EndProcedure

Procedure.s VglTypText(typ.i)
  Select typ : Case #SYS_S_IFREG : ProcedureReturn "eine Datei" : Case #SYS_S_IFDIR : ProcedureReturn "ein Ordner" : Case #SYS_S_IFLNK : ProcedureReturn "ein Link" : EndSelect
  ProcedureReturn "etwas anderes"
EndProcedure

Procedure VglOrdner(*v.Vergleich, ordA.s, ordB.s, rel.s)
  Protected NewMap a.VglSeite(), NewMap b.VglSeite(), NewList namen.s(), NewList doppelt.s(), NewMap klein.s(), NewMap kleinA.i(), okA, okB, k.s, r.s, art, inhalt, pa.s, pb.s
  If *v\Halt : ProcedureReturn : EndIf
  LockMutex(*v\Mutex) : *v\Aktuell = IIfS(Bool(rel = ""), ordA, rel) : UnlockMutex(*v\Mutex)
  okA = VglKarte(ordA, a(), doppelt(), @*v\Halt) : okB = VglKarte(ordB, b(), doppelt(), @*v\Halt)
  If *v\Halt : ProcedureReturn : EndIf
  If Not okA Or Not okB
    VglEintrag(*v, ordA, ordB, IIfS(Bool(rel = ""), "(ganzer Ordner)", rel), 0, 0, #Vg_Unklar, "Ordner " + IIfS(okA, "drüben", "hier") + " nicht lesbar") : ProcedureReturn
  EndIf
  ForEach doppelt()                                        ; zwei Namen, die gleich aussehen: von beiden die Finger lassen
    r = IIfS(Bool(rel = ""), "", rel + "/") + doppelt() : VglEintrag(*v, ordA, ordB, r, 0, 0, #Vg_Unklar, "zwei gleich aussehende Namen")
    DeleteMapElement(a(), doppelt()) : DeleteMapElement(b(), doppelt())
  Next
  ForEach a() : AddElement(namen()) : namen() = MapKey(a()) : Next
  ForEach b()
    If Not FindMapElement(a(), MapKey(b())) : AddElement(namen()) : namen() = MapKey(b()) : klein(LCase(MapKey(b()))) = MapKey(b()) : EndIf
  Next
  ForEach a() : If Not FindMapElement(b(), MapKey(a())) : kleinA(LCase(MapKey(a()))) = 1 : EndIf : Next
  SortList(namen(), #PB_Sort_Ascending | #PB_Sort_NoCase)
  ForEach namen()
    If *v\Halt : Break : EndIf
    *v\Gesehen + 1 : k = namen() : r = IIfS(Bool(rel = ""), "", rel + "/") + k
    If FindMapElement(a(), k) And FindMapElement(b(), k)
      pa = PfadVerbinden(ordA, a()\Name) : pb = PfadVerbinden(ordB, b()\Name)
      If a()\Typ = 0 Or b()\Typ = 0
        VglEintrag(*v, ordA, ordB, r, @a(), @b(), #Vg_Unklar, "nicht lesbar")
      ElseIf a()\Typ <> b()\Typ
        VglEintrag(*v, ordA, ordB, r, @a(), @b(), #Vg_Unklar, "hier " + VglTypText(a()\Typ) + ", drüben " + VglTypText(b()\Typ))
      ElseIf a()\Typ = #SYS_S_IFDIR
        VglOrdner(*v, pa, pb, r)
      ElseIf a()\Typ = #SYS_S_IFLNK
        If SysLinkZiel(pa) = SysLinkZiel(pb) : *v\Gleich + 1 : Else : VglEintrag(*v, ordA, ordB, r, @a(), @b(), #Vg_Unklar, "Link zeigt woandershin") : EndIf
      ElseIf a()\Typ <> #SYS_S_IFREG
        VglEintrag(*v, ordA, ordB, r, @a(), @b(), #Vg_Unklar, "Sonderdatei")
      Else
        inhalt = -2
        If *v\Inhalt And a()\Groesse = b()\Groesse
          LockMutex(*v\Mutex) : *v\Aktuell = r : UnlockMutex(*v\Mutex)
          inhalt = VglInhalt(pa, pb, @*v\Halt)
        EndIf
        If inhalt = -1 : VglEintrag(*v, ordA, ordB, r, @a(), @b(), #Vg_Unklar, "nicht lesbar") : Continue : EndIf
        art = VglEinordnen(@a(), @b(), inhalt)
        VglEintrag(*v, ordA, ordB, r, @a(), @b(), art, IIfS(Bool(art = #Vg_Anders), IIfS(Bool(inhalt = 0), "gleiche Zeit, anderer Inhalt", "gleiche Zeit, andere Größe"), ""))
      EndIf
    ElseIf FindMapElement(a(), k)
      If FindMapElement(klein(), LCase(k))                 ; „Foto.jpg“ und „foto.jpg“: Auf vielen Laufwerken ist das dieselbe Datei
        FindMapElement(b(), klein()) : VglEintrag(*v, ordA, ordB, r, @a(), @b(), #Vg_Unklar, "andere Groß-/Kleinschreibung: " + a()\Name + " / " + b()\Name)
      Else
        VglEinzeln(*v, ordA, ordB, r, @a(), #True)
      EndIf
    ElseIf FindMapElement(b(), k)
      If FindMapElement(kleinA(), LCase(k)) : Continue : EndIf                             ; steht schon beim linken Namen
      VglEinzeln(*v, ordA, ordB, r, @b(), #False)
    EndIf
  Next
EndProcedure

Procedure VglThread(*v.Vergleich)
  Protected weg
  VglOrdner(*v, *v\A, *v\B, "")
  LockMutex(*v\Mutex) : *v\Fertig = #True : weg = *v\Verwaist : UnlockMutex(*v\Mutex)
  If weg : FreeMutex(*v\Mutex) : FreeStructure(*v) : EndIf
EndProcedure

Procedure.i VglIstFertig(*v.Vergleich)
  Protected f
  LockMutex(*v\Mutex) : f = *v\Fertig : UnlockMutex(*v\Mutex)
  ProcedureReturn f
EndProcedure

; "" = die beiden Ordner lassen sich vergleichen, sonst der Grund
Procedure.s VglHindernis(a.s, b.s)
  Protected ea.s = SysEchterPfad(a), eb.s = SysEchterPfad(b)
  If ea = "" Or eb = "" Or FileSize(a) <> -2 Or FileSize(b) <> -2 : ProcedureReturn "Einer der beiden Ordner ist nicht erreichbar." : EndIf
  If ea = eb : ProcedureReturn "In beiden Fenstern steht derselbe Ordner. Bitte in einem den anderen Ordner öffnen." : EndIf
  If AuftragZielInQuelle(a, b) Or AuftragZielInQuelle(b, a) : ProcedureReturn "Der eine Ordner liegt im anderen. Vergleichen geht nur mit zwei getrennten Ordnern." : EndIf
  ProcedureReturn ""
EndProcedure

Procedure.i VglNeu(a.s, b.s, inhalt.i)
  Protected *v.Vergleich = AllocateStructure(Vergleich), st.SysStat
  If SysInfo(a, @st) And SysTyp(@st) = #SYS_S_IFLNK : a = SysEchterPfad(a) : EndIf       ; Ordner über eine Verknüpfung geöffnet
  If SysInfo(b, @st) And SysTyp(@st) = #SYS_S_IFLNK : b = SysEchterPfad(b) : EndIf
  *v\A = a : *v\B = b : *v\Inhalt = inhalt : *v\Mutex = CreateMutex()
  ProcedureReturn *v
EndProcedure

; „hier“ und „drüben“ im Grund vertauschen (nur ganze Wörter, wie VglOrdner sie schreibt)
Procedure.s VglGrundTauschen(t.s)
  t = ReplaceString(t, "hier ", Chr(1)) : t = ReplaceString(t, "drüben ", "hier ") : ProcedureReturn ReplaceString(t, Chr(1), "drüben ")
EndProcedure

; Hält einen laufenden Vergleich an. Steckt er an einem Laufwerk fest, das nicht antwortet, wartet das Fenster nicht darauf:
; Der Thread räumt dann selbst auf, sobald er zurückkommt.
Procedure VglFrei(*v.Vergleich)
  Protected fertig = #True
  If *v = 0 : ProcedureReturn : EndIf
  *v\Halt = #True
  If *v\Thread
    If IsThread(*v\Thread) : WaitThread(*v\Thread, 300) : EndIf
    LockMutex(*v\Mutex) : fertig = *v\Fertig : If Not fertig : *v\Verwaist = #True : EndIf : UnlockMutex(*v\Mutex)
    If fertig And IsThread(*v\Thread) : WaitThread(*v\Thread) : EndIf      ; hat alles gelesen, verlässt nur noch seine Prozedur
  EndIf
  If fertig : FreeMutex(*v\Mutex) : FreeStructure(*v) : EndIf
EndProcedure

Procedure VglTauschen(*v.Vergleich)                        ; Richtung umdrehen, ohne neu zu lesen
  Protected s.VglSeite
  Swap *v\A, *v\B
  ForEach *v\P()
    Swap *v\P()\OrdA, *v\P()\OrdB
    CopyStructure(@*v\P()\A, @s, VglSeite) : CopyStructure(@*v\P()\B, @*v\P()\A, VglSeite) : CopyStructure(@s, @*v\P()\B, VglSeite)
    Select *v\P()\Art
      Case #Vg_Fehlt : *v\P()\Art = #Vg_NurB
      Case #Vg_NurB : *v\P()\Art = #Vg_Fehlt
      Case #Vg_Neuer : *v\P()\Art = #Vg_Aelter
      Case #Vg_Aelter : *v\P()\Art = #Vg_Neuer
    EndSelect
    *v\P()\Tat = VglVorgabe(*v\P()\Art)
    *v\P()\Grund = VglGrundTauschen(*v\P()\Grund)
  Next
EndProcedure

; --- Angleichen als Auftrag --------------------------------------------------------------------------------------------------------------
Procedure.i VglAuftrag(*v.Vergleich)                       ; legt den Auftrag aus allen gewählten Taten an, 0 = nichts gewählt
  Protected *d.AbgleichDaten = AllocateStructure(AbgleichDaten), *a.Auftrag, NewList q.s(), dateien, bytes.q, st.SysStat
  *d\Wurzel = *v\A : If SysInfo(*v\A, @st) : *d\WurzelIno = st\Ino : *d\WurzelDev = st\Dev : EndIf
  If SysInfo(*v\B, @st) : *d\DruebenIno = st\Ino : *d\DruebenDev = st\Dev : EndIf
  ForEach *v\P()
    With *v\P()
      If \Tat = #Vt_Nichts Or Not VglErlaubt(\Art, \Tat) : Continue : EndIf
      AddElement(*d\S()) : *d\S()\Was = \Tat
      Select \Tat
        Case #Vt_Kopieren : *d\S()\Quelle = PfadVerbinden(\OrdA, \A\Name) : *d\S()\ZielOrdner = \OrdB : *d\S()\Name = \A\Name : CopyStructure(@\A, @*d\S()\Q, VglSeite)
        Case #Vt_Ersetzen : *d\S()\Quelle = PfadVerbinden(\OrdA, \A\Name) : *d\S()\ZielOrdner = \OrdB : *d\S()\Name = \B\Name : CopyStructure(@\A, @*d\S()\Q, VglSeite) : CopyStructure(@\B, @*d\S()\Z, VglSeite)
        Case #Vt_Zurueck : *d\S()\Quelle = PfadVerbinden(\OrdB, \B\Name) : *d\S()\ZielOrdner = \OrdA : *d\S()\Name = \B\Name : CopyStructure(@\B, @*d\S()\Q, VglSeite)
        Case #Vt_Papierkorb : *d\S()\Quelle = PfadVerbinden(\OrdB, \B\Name) : *d\S()\Gegen = PfadVerbinden(\OrdA, \B\Name) : CopyStructure(@\B, @*d\S()\Q, VglSeite)
      EndSelect
      AddElement(q()) : q() = *d\S()\Quelle
      dateien + *d\S()\Q\Zahl
      If \Tat <> #Vt_Papierkorb : bytes + *d\S()\Q\Groesse : EndIf
      If \Tat = #Vt_Kopieren Or \Tat = #Vt_Ersetzen : *d\Bytes + *d\S()\Q\Groesse : EndIf
      If \Tat = #Vt_Zurueck : *d\BytesHier + *d\S()\Q\Groesse : EndIf
    EndWith
  Next
  If ListSize(*d\S()) = 0 : FreeStructure(*d) : ProcedureReturn 0 : EndIf
  *a = AuftragNeu(#Art_Abgleich, *v\B, q())
  *a\Daten = *d : *a\DateienGesamt = dateien : *a\BytesGesamt = bytes
  ProcedureReturn *a
EndProcedure

Procedure.i VglNochSo(pfad.s, *soll.VglSeite, *halt.Integer)      ; Stand genau wie beim Vergleich?
  Protected i.VglSeite
  If Not VglStand(pfad, @i) Or i\Typ <> *soll\Typ Or i\Dev <> *soll\Dev Or i\Ino <> *soll\Ino Or i\Sek <> *soll\Sek Or i\Nano <> *soll\Nano Or i\CSek <> *soll\CSek Or i\CNano <> *soll\CNano : ProcedureReturn #False : EndIf
  If i\Typ = #SYS_S_IFDIR
    If Not VglBaum(pfad, @i, *halt) : ProcedureReturn #False : EndIf
  EndIf
  ProcedureReturn Bool(i\Groesse = *soll\Groesse And i\Zahl = *soll\Zahl And i\Summe = *soll\Summe)
EndProcedure

; Ist der Eintrag wirklich noch „nur drüben“? "" = ja, sonst der Grund. Wird vor UND nach einer Rückfrage geprüft.
Procedure.s VglNurDrueben(*d.AbgleichDaten, gegen.s, quelle.s, *soll.VglSeite, *halt.Integer)
  Protected st.SysStat
  If Not SysInfo(*d\Wurzel, @st) Or st\Ino <> *d\WurzelIno Or st\Dev <> *d\WurzelDev Or Not SysInfo(PfadEltern(gegen), @st) : ProcedureReturn "der andere Ordner ist nicht mehr erreichbar" : EndIf
  If SysInfo(gegen, @st) : ProcedureReturn "gibt es inzwischen auf beiden Seiten" : EndIf
  If Not AuftragFehlt(gegen) : ProcedureReturn "der andere Ordner ist nicht lesbar" : EndIf
  If Not VglNochSo(quelle, *soll, *halt) : ProcedureReturn "hat sich seit dem Vergleich geändert" : EndIf
  ProcedureReturn ""
EndProcedure

; Reicht der Platz? Sonst fragen; „Abbrechen“ hält den Auftrag an.
Procedure VglPlatz(*a.Auftrag, ordner.s, bytes.q)
  Protected f.Frage, frei.q, gesamt.q
  If bytes <= 0 Or *a\Abbrechen Or Not OrtFreiErmitteln(ordner, @frei, @gesamt) Or bytes <= frei : ProcedureReturn : EndIf
  f\Art = #F_Platz : f\Text = "In „" + PfadName(ordner) + "“ sind nur " + FmtGroesse(frei) + " frei, gebraucht werden " + FmtGroesse(bytes) + "."
  If AuftragFragen(*a, @f) <> #A_Ja : *a\Abbrechen = #True : EndIf
EndProcedure

; Stehen unter beiden Pfaden noch dieselben Ordner wie beim Vergleich? (Laufwerk getauscht, Ordner umbenannt und neu angelegt)
Procedure.i VglWurzelnDa(*a.Auftrag, *d.AbgleichDaten)
  Protected st.SysStat
  If Not SysInfo(*d\Wurzel, @st) Or st\Ino <> *d\WurzelIno Or st\Dev <> *d\WurzelDev : ProcedureReturn #False : EndIf
  ProcedureReturn Bool(SysInfo(*a\ZielOrdner, @st) And st\Ino = *d\DruebenIno And st\Dev = *d\DruebenDev)
EndProcedure

Procedure AbgleichAuftrag(*a.Auftrag)
  Protected *d.AbgleichDaten = *a\Daten, f.Frage, st.SysStat, ziel.s, grund.s, vorher.q, ohneKorb
  If *d = 0 : ProcedureReturn : EndIf
  VglPlatz(*a, *a\ZielOrdner, *d\Bytes)
  VglPlatz(*a, *d\Wurzel, *d\BytesHier)
  ForEach *d\S()
    If *a\Abbrechen : Break : EndIf
    With *d\S()
      AuftragAktuell(*a, \Quelle) : grund = "" : vorher = *a\BytesFertig
      ziel = PfadVerbinden(\ZielOrdner, \Name)
      If Not VglWurzelnDa(*a, *d)
        grund = "einer der beiden Ordner ist nicht mehr da oder nicht mehr derselbe"
      ElseIf Not VglNochSo(\Quelle, @\Q, @*a\Abbrechen)
        grund = "hat sich seit dem Vergleich geändert"
      ElseIf \Was <> #Vt_Papierkorb And (Not SysInfo(\ZielOrdner, @st) Or SysTyp(@st) <> #SYS_S_IFDIR)
        grund = "der Zielordner ist nicht mehr da"
      Else
        Select \Was
          Case #Vt_Kopieren, #Vt_Zurueck
            If SysInfo(ziel, @st) : grund = "ist am Ziel inzwischen vorhanden"
            Else : *a\Regel = #A_Ueberspringen : AuftragElement(*a, \Quelle, \ZielOrdner, \Name, #False) : EndIf
          Case #Vt_Ersetzen
            If Not VglNochSo(ziel, @\Z, @*a\Abbrechen) : grund = "hat sich am Ziel seit dem Vergleich geändert"
            Else
              *a\Regel = #A_Ersetzen : *a\ErsetztInKorb = #True
              AuftragDateiKopieren(*a, \Quelle, \ZielOrdner, \Name, #False)
              *a\ErsetztInKorb = #False : *a\Regel = #A_Ueberspringen
            EndIf
          Case #Vt_Papierkorb
            grund = VglNurDrueben(*d, \Gegen, \Quelle, @\Q, @*a\Abbrechen)
            If grund = "" And AuftragInKorb(\Quelle) : *a\DateienFertig + \Q\Zahl
            ElseIf grund = ""
              If ohneKorb = 0
                f\Art = #F_Endgueltig : f\Text = "Auf diesem Laufwerk gibt es keinen Papierkorb (z. B. Netzlaufwerk oder USB-Stick). Was nur drüben vorhanden ist, dort endgültig löschen?" + #LF$ + #LF$ + "Als Erstes: " + \Quelle
                ohneKorb = IIfI(Bool(AuftragFragen(*a, @f) = #A_Ja), 1, 2)
              EndIf
              If ohneKorb = 1 : grund = VglNurDrueben(*d, \Gegen, \Quelle, @\Q, @*a\Abbrechen) : Else : grund = "kein Papierkorb, nicht gelöscht" : EndIf
              If grund = "" And Not *a\Abbrechen
                If AuftragLoeschenBaum(\Quelle) : *a\DateienFertig + \Q\Zahl : Else : grund = "nicht vollständig löschbar" : EndIf
              EndIf
            EndIf
        EndSelect
      EndIf
      If grund <> "" And Not *a\Abbrechen
        AuftragProblem(*a, "Ausgelassen (" + grund + "): " + \Quelle)
        If \Was <> #Vt_Papierkorb : *a\BytesFertig = vorher + \Q\Groesse : EndIf
      EndIf
    EndWith
    AuftragMelden(*a)
  Next
EndProcedure
AuftragAbgleich = @AbgleichAuftrag()
