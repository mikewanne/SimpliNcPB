; sichern.pbi – „Ordner sichern“: ein Ordner als ZIP mit Datum, höchstens drei Stände je Job (Claude, 22.12.2026; ohne Oberfläche)
; Eine Richtung: Die Quelle wird nur gelesen. Entschieden ist: Die älteste Sicherung wird VOR dem Packen gelöscht. Darum stehen alle Prüfungen
; davor; scheitert eine, bleibt alles, wie es ist. Scheitert es danach, verschwindet die Zwischendatei – nie ein halbes ZIP unter richtigem Namen.
; Eigene Stände erkennt der Job an ZWEI Dingen: Kommentar im ZIP mit seiner Id UND Name mit Datum am Ende. Alles andere fasst er nie an.
; Braucht auftraege.pbi, orte.pbi, einstellungen.pbi (SicherJob).
EnableExplicit

#Sich_Staende = 3
#Sich_Kommentar$ = "SimpliNC PB Sicherung "
#Sich_Reserve = 67108864                  ; so viel soll am Ziel mindestens frei bleiben

Structure SichEintrag
  Rel.s
  Typ.i
  Modus.i
  Groesse.q
  Sek.q
  Nano.q
  Ino.q
EndStructure

Structure SichStand
  Datum.s                                 ; „2026-12-22 16-30“
  Name.s
  Groesse.q
  Ino.q
  Sek.q
EndStructure

Structure SichDaten                       ; hängt am Auftrag
  Job.SicherJob                           ; genau EIN Ordner; ein Job mit mehreren Ordnern wird zu mehreren Aufträgen
  Gruppe.s                                ; Id und Name des Jobs, zu dem der Ordner gehört
  GruppeName.s
  Lauf.i                                  ; gemeinsame Nummer aller Aufträge eines Klicks, 0 = einzeln gestartet
  Nr.i
  Zahl.i
  Grenze.q                                ; Bytes
  List E.SichEintrag()
  Map Oben.q()                            ; Größe je Eintrag der obersten Ebene
  Summe.q
  Dateien.i
  NichtLesbar.i
  NichtLesbar1.s
  Dev.q
  Ergebnis.s                              ; Pfad der fertigen Sicherung
  Groesse.q
  Geloescht.i
  Vorhanden.i                             ; eigene Stände danach
EndStructure

Global SichTestZeit.q                     ; nur Tests: feste Uhrzeit
Global SichLaufNr.i

Procedure.s SichNeueId()
  ProcedureReturn RSet(Hex(Random($7FFFFFFF)), 8, "0") + RSet(Hex(Random($7FFFFFFF)), 8, "0")
EndProcedure

Procedure.s SichSauber(name.s)            ; taugt als Anfang eines Dateinamens auf allen Laufwerken
  Protected i, z.s = "/\:*?|<>" + Chr(34)
  For i = 1 To Len(z) : name = ReplaceString(name, Mid(z, i, 1), "-") : Next
  For i = 0 To 31 : name = ReplaceString(name, Chr(i), "") : Next
  name = Trim(name) : If Left(name, 1) = "." : name = "_" + Mid(name, 2) : EndIf
  If name = "" : name = "Sicherung" : EndIf
  name = Trim(Left(name, 60))
  If Asc(Right(name, 1)) >= $D800 And Asc(Right(name, 1)) <= $DBFF : name = Left(name, Len(name) - 1) : EndIf      ; kein halbes Emoji; 60 Zeichen sind höchstens 180 Bytes
  ProcedureReturn RTrim(name)
EndProcedure

; „… 2026-12-22 16-30.zip“ → „2026-12-22 16-30“, sonst ""
Procedure.s SichDatumAusName(name.s)
  Protected d.s = Mid(name, Len(name) - 19, 16), i, c.s
  If Len(name) < 22 Or Right(name, 4) <> ".zip" Or Mid(name, Len(name) - 20, 1) <> " " : ProcedureReturn "" : EndIf
  For i = 1 To 16
    c = Mid("0000-00-00 00-00", i, 1)
    If c = "0" : If FindString("0123456789", Mid(d, i, 1)) = 0 : ProcedureReturn "" : EndIf
    ElseIf Mid(d, i, 1) <> c : ProcedureReturn "" : EndIf
  Next
  ProcedureReturn d
EndProcedure

Procedure.i SichIstEigen(pfad.s, id.s)
  ProcedureReturn Bool(id <> "" And SichDatumAusName(PfadName(pfad)) <> "" And ZipKommentar(pfad) = #Sich_Kommentar$ + id)
EndProcedure

; Alle Namen eines Ordners, ohne Ausnahme (VglNamen lässt Systemkram weg). #False = nicht lesbar
Procedure.i SichNamen(pfad.s, List n.s())
  Protected d = ExamineDirectory(#PB_Any, pfad, "*"), name.s
  ClearList(n()) : If d = 0 : ProcedureReturn #False : EndIf
  While NextDirectoryEntry(d)
    name = DirectoryEntryName(d) : If name <> "." And name <> ".." : AddElement(n()) : n() = name : EndIf
  Wend
  FinishDirectory(d)
  ProcedureReturn #True
EndProcedure

; Eigene Stände im Zielordner, älteste zuerst. #False = Ordner nicht lesbar
Procedure.i SichStaende(ziel.s, id.s, List s.SichStand())
  Protected NewList n.s(), st.SysStat, p.s
  ClearList(s())
  If Not SichNamen(ziel, n()) : ProcedureReturn #False : EndIf
  ForEach n()
    If SichDatumAusName(n()) = "" : Continue : EndIf
    p = PfadVerbinden(ziel, n())
    If Not SysInfo(p, @st) Or SysTyp(@st) <> #SYS_S_IFREG Or Not SichIstEigen(p, id) : Continue : EndIf      ; ein Link auf einen Stand ist kein Stand
    AddElement(s()) : s()\Name = n() : s()\Datum = SichDatumAusName(n()) : s()\Groesse = st\Groesse : s()\Ino = st\Ino : s()\Sek = st\MSek
  Next
  SortStructuredList(s(), #PB_Sort_Ascending, OffsetOf(SichStand\Datum), #PB_String)
  ProcedureReturn #True
EndProcedure

; FAT32 (viele USB-Sticks) fasst keine Datei ab 4 GB
Procedure.i SichFat32(pfad.s)
  Protected ja
  CompilerIf #ORT_STATFS
    Protected *p = AllocateMemory(4096)
    If OrtStatfs(pfad, *p) = 0
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        ja = Bool(PeekS(*p + 72, 16, #PB_Ascii) = "msdos")
      CompilerElse
        ja = Bool(PeekQ(*p) = $4D44)
      CompilerEndIf
    EndIf
    FreeMemory(*p)
  CompilerEndIf
  ProcedureReturn ja
EndProcedure

; Liest den Baum und öffnet jede Datei einmal: Was sich jetzt nicht lesen lässt, verhindert die Sicherung, bevor etwas gelöscht wird.
Procedure SichBaum(*a.Auftrag, *d.SichDaten, rel.s)
  Protected NewList n.s(), pfad.s = *d\Job\Quelle, st.SysStat, p.s, r.s, fd, oben.s
  If rel <> "" : pfad = PfadVerbinden(pfad, rel) : EndIf
  If Not SichNamen(pfad, n())
    *d\NichtLesbar + 1 : If *d\NichtLesbar1 = "" : *d\NichtLesbar1 = pfad : EndIf
    ProcedureReturn
  EndIf
  ForEach n()
    If *a\Abbrechen : ProcedureReturn : EndIf
    r = IIfS(Bool(rel = ""), n(), rel + "/" + n()) : p = PfadVerbinden(pfad, n())
    If Not SysInfo(p, @st)
      If SysErrno() <> #SYS_ENOENT : *d\NichtLesbar + 1 : If *d\NichtLesbar1 = "" : *d\NichtLesbar1 = p : EndIf : EndIf
      Continue                                                ; eben gelöscht: gehört nicht mehr dazu
    EndIf
    Select SysTyp(@st)
      Case #SYS_S_IFDIR
        If st\Dev <> *d\Dev : AuftragProblem(*a, "Nicht mitgesichert (dort ist ein anderes Laufwerk eingehängt): " + p) : Continue : EndIf
      Case #SYS_S_IFREG
        fd = SysOeffnenLesen(p)
        If fd < 0
          If SysErrno() <> #SYS_ENOENT : *d\NichtLesbar + 1 : If *d\NichtLesbar1 = "" : *d\NichtLesbar1 = p : EndIf : EndIf
          Continue
        EndIf
        SysClose(fd)
        *d\Summe + st\Groesse : *d\Dateien + 1
        oben = StringField(r, 1, "/") : *d\Oben(oben) + st\Groesse
      Case #SYS_S_IFLNK
        *d\Dateien + 1
      Default
        AuftragProblem(*a, "Nicht mitgesichert (Pipe, Socket oder Gerät): " + p) : Continue
    EndSelect
    If *d\Summe > *d\Grenze                                   ; zu groß, wird nie gepackt: nur noch zählen, sonst liegen Hunderttausende Einträge im Speicher
      If ListSize(*d\E()) : ClearList(*d\E()) : EndIf
    Else
      LastElement(*d\E()) : AddElement(*d\E())
      *d\E()\Rel = r : *d\E()\Typ = SysTyp(@st) : *d\E()\Modus = st\Mode : *d\E()\Groesse = st\Groesse : *d\E()\Sek = st\MSek : *d\E()\Nano = st\MNano : *d\E()\Ino = st\Ino
    EndIf
    If SysTyp(@st) = #SYS_S_IFDIR : AuftragAktuell(*a, p) : SichBaum(*a, *d, r) : EndIf
  Next
EndProcedure

Procedure.q SichBedarf(*d.SichDaten)                           ; Obergrenze des ZIP: alles unverdichtet, dazu die Köpfe
  Protected b.q = *d\Summe + 200, w = Len(PfadName(*d\Job\Quelle))
  ForEach *d\E() : b + 200 + 2 * (StringByteLength(*d\E()\Rel, #PB_UTF8) + 3 * w + 1) + *d\E()\Groesse / 4096 : If *d\E()\Typ = #SYS_S_IFLNK : b + *d\E()\Groesse : EndIf : Next
  ProcedureReturn b
EndProcedure

; Alles, was vor dem Löschen stimmen muss. "" = gut, sonst der Grund in einem Satz
Procedure.s SichVorpruefen(*a.Auftrag, *d.SichDaten, List s.SichStand(), *zeit.Quad)
  Protected st.SysStat, frei.q, gesamt.q, b.q, wird.q, i, k.s, g.q, t.s, name.s
  If Not SysInfo(*d\Job\Quelle, @st) : ProcedureReturn "Der Ordner „" + *d\Job\Quelle + "“ ist nicht da." : EndIf
  If SysTyp(@st) = #SYS_S_IFLNK : *d\Job\Quelle = SysEchterPfad(*d\Job\Quelle) : EndIf
  If *d\Job\Quelle = "" Or Not SysInfo(*d\Job\Quelle, @st) Or SysTyp(@st) <> #SYS_S_IFDIR : ProcedureReturn "Die Quelle ist kein Ordner mehr." : EndIf
  *d\Dev = st\Dev
  If FileSize(*d\Job\Ziel) <> -2 : ProcedureReturn "Das Ziel „" + *d\Job\Ziel + "“ ist nicht da. Ist das Laufwerk angeschlossen?" : EndIf
  If AuftragZielInQuelle(*d\Job\Quelle, *d\Job\Ziel) : ProcedureReturn "Das Ziel liegt im Ordner, der gesichert werden soll." : EndIf
  SichBaum(*a, *d, "")
  If *a\Abbrechen : ProcedureReturn "Abgebrochen." : EndIf
  If *d\NichtLesbar
    t = *d\NichtLesbar1 : If *d\NichtLesbar > 1 : t + " (und " + Str(*d\NichtLesbar - 1) + " weitere)" : EndIf
    ProcedureReturn "Nicht lesbar: " + t
  EndIf
  If *d\Summe > *d\Grenze
    ForEach *d\Oben() : If *d\Oben() > g : g = *d\Oben() : k = MapKey(*d\Oben()) : EndIf : Next
    ProcedureReturn "„" + PfadName(*d\Job\Quelle) + "“ hat " + FmtGroesse(*d\Summe) + ", erlaubt sind " + FmtGroesse(*d\Grenze) + ". Am größten: " + k + ", " + FmtGroesse(g) + "."
  EndIf
  If ListSize(*d\E()) = 0 : ProcedureReturn "Der Ordner „" + PfadName(*d\Job\Quelle) + "“ ist leer." : EndIf
  If Not SichStaende(*d\Job\Ziel, *d\Job\Id, s()) : ProcedureReturn "Der Zielordner lässt sich nicht lesen." : EndIf
  *d\Vorhanden = ListSize(s())
  b = SichBedarf(*d)
  If b >= $FFFFFFFF And SichFat32(*d\Job\Ziel) : ProcedureReturn "Das Ziellaufwerk ist mit FAT32 formatiert und fasst keine Datei ab 4 GB." : EndIf
  i = ListSize(s()) - (#Sich_Staende - 1)                      ; nur was wirklich gelöscht wird, zählt als Platz
  ForEach s() : If i <= 0 : Break : EndIf : wird + s()\Groesse : i - 1 : Next
  If Not OrtFreiErmitteln(*d\Job\Ziel, @frei, @gesamt) : ProcedureReturn "Der freie Platz am Ziel lässt sich nicht ermitteln." : EndIf
  If b + #Sich_Reserve > frei + wird
    ProcedureReturn "Am Ziel ist zu wenig Platz: gebraucht werden bis zu " + FmtGroesse(b + #Sich_Reserve) + ", frei " + IIfS(Bool(wird > 0), "wären ohne die älteste Sicherung ", "sind ") + FmtGroesse(frei + wird) + "."
  EndIf
  *zeit\q = IIfI(Bool(SichTestZeit <> 0), SichTestZeit, Date())
  name = SichSauber(*d\Job\Name) + " " + FormatDate("%yyyy-%mm-%dd %hh-%ii", *zeit\q) + ".zip"
  If SysInfo(PfadVerbinden(*d\Job\Ziel, name), @st) : ProcedureReturn "Diese Sicherung gibt es schon: „" + name + "“. Bitte in einer Minute noch einmal." : EndIf
  If SysErrno() <> #SYS_ENOENT Or StringByteLength(PfadVerbinden(*d\Job\Ziel, name), #PB_UTF8) > 1000 : ProcedureReturn "Am Ziel lässt sich „" + name + "“ nicht anlegen (Name oder Pfad zu lang)." : EndIf
  ProcedureReturn ""
EndProcedure

; Löscht so viele eigene alte Stände, dass mit dem neuen höchstens drei bleiben. Direkt davor wird jede Datei noch einmal erkannt.
Procedure.s SichAlteWeg(*d.SichDaten, List s.SichStand())
  Protected p.s, st.SysStat, weg = ListSize(s()) - (#Sich_Staende - 1)
  ForEach s()
    If weg <= 0 : Break : EndIf
    p = PfadVerbinden(*d\Job\Ziel, s()\Name)
    If Not SysInfo(p, @st) Or SysTyp(@st) <> #SYS_S_IFREG Or st\Ino <> s()\Ino Or st\Groesse <> s()\Groesse Or st\MSek <> s()\Sek Or Not SichIstEigen(p, *d\Job\Id)
      ProcedureReturn "Die älteste Sicherung hat sich gerade verändert: " + s()\Name
    EndIf
    If SysUnlink(p) <> 0 : ProcedureReturn "Die älteste Sicherung lässt sich nicht löschen (" + SysFehlerText(SysErrno()) + "): " + s()\Name : EndIf
    *d\Geloescht + 1 : *d\Vorhanden - 1 : weg - 1
  Next
  ProcedureReturn ""
EndProcedure

; Packt alles aus der Liste. "" = gut
Procedure.s SichPacken(*a.Auftrag, *d.SichDaten, *z.ZipSchreiber, List anders.s())
  Protected wurzel.s = PfadName(*d\Job\Quelle), st.SysStat, p.s, n.s, fd, ok
  SysInfo(*d\Job\Quelle, @st) : ZipOrdner(*z, wurzel, st\Mode, st\MSek)
  ForEach *d\E()
    If *a\Abbrechen : ProcedureReturn "Abgebrochen." : EndIf
    If *z\Fehler : Break : EndIf
    With *d\E()
      p = PfadVerbinden(*d\Job\Quelle, \Rel) : n = wurzel + "/" + \Rel
      Select \Typ
        Case #SYS_S_IFDIR : ZipOrdner(*z, n, \Modus, \Sek)
        Case #SYS_S_IFLNK
          If Not SysInfo(p, @st) Or SysTyp(@st) <> #SYS_S_IFLNK Or st\Groesse > \Groesse Or SysLinkZiel(p) = "" : ProcedureReturn "Während des Sicherns verschwunden oder ersetzt: " + p : EndIf
          If st\Ino <> \Ino : AddElement(anders()) : anders() = p : EndIf
          ZipLink(*z, n, SysLinkZiel(p), \Sek) : *a\DateienFertig + 1
        Default
          AuftragAktuell(*a, p)
          fd = SysOeffnenLesen(p)
          If fd < 0 Or SysFstat(fd, @st) <> 0 Or SysTyp(@st) <> #SYS_S_IFREG
            If fd >= 0 : SysClose(fd) : EndIf
            ProcedureReturn "Während des Sicherns verschwunden oder nicht mehr lesbar: " + p
          EndIf
          ok = ZipDatei(*z, n, fd, MinI(st\Groesse, \Groesse), st\Mode, st\MSek)   ; nie mehr als geplant: Der Platz ist so berechnet
          If ok And (SysFstat(fd, @st) <> 0 Or st\Groesse <> \Groesse Or st\MSek <> \Sek Or st\MNano <> \Nano Or st\Ino <> \Ino) : AddElement(anders()) : anders() = p : EndIf
          SysClose(fd)
          If Not ok And *z\Fehler = 0 : ProcedureReturn IIfS(*a\Abbrechen, "Abgebrochen.", "Nicht lesbar (" + SysFehlerText(*z\LeseFehler) + "): " + p) : EndIf
          *a\DateienFertig + 1
      EndSelect
    EndWith
    AuftragMelden(*a)
  Next
  If *z\Fehler = 0 : ZipFertig(*z, #Sich_Kommentar$ + *d\Job\Id) : EndIf
  If *z\Fehler : ProcedureReturn "Schreiben am Ziel ging schief (" + SysFehlerText(*z\Fehler) + ")." : EndIf
  ProcedureReturn ""
EndProcedure

Procedure SicherAuftrag(*a.Auftrag)
  Protected *d.SichDaten = *a\Daten, NewList s.SichStand(), NewList anders.s(), grund.s, tmp.s, fd = -1, *z.ZipSchreiber, zeit.q, e, name.s, ziel.s, st.SysStat, n, t.s
  If *d = 0 : ProcedureReturn : EndIf
  grund = SichVorpruefen(*a, *d, s(), @zeit)
  If grund = ""
    *a\DateienGesamt = *d\Dateien : *a\BytesGesamt = 2 * *d\Summe        ; einmal packen, einmal zurücklesen
    tmp = PfadVerbinden(*d\Job\Ziel, SysZwischenName()) : fd = SysAnlegenExklusiv(tmp, $1A4)
    If fd < 0 : grund = "Am Ziel lässt sich nichts anlegen (" + SysFehlerText(SysErrno()) + ")." : Else : JournalEintragen(tmp, fd) : EndIf
  EndIf
  If grund = ""
    *z = ZipNeu(fd, 1) : If *z = 0 : grund = "Zu wenig Arbeitsspeicher." : EndIf
  EndIf
  If grund = "" : grund = SichAlteWeg(*d, s()) : EndIf          ; ab hier ist die älteste weg
  If grund = ""
    *z\Zaehler = @*a\BytesFertig : *z\Halt = @*a\Abbrechen : *z\Melden = @AuftragZipMelden() : *z\Wer = *a
    grund = SichPacken(*a, *d, *z, anders())
  EndIf
  If fd >= 0
    If grund = "" And SysFsync(fd) <> 0 : grund = "Schreiben am Ziel ging schief (" + SysFehlerText(SysErrno()) + ")." : EndIf
    If SysClose(fd) <> 0 And grund = "" : grund = "Schreiben am Ziel ging schief (" + SysFehlerText(SysErrno()) + ")." : EndIf
  EndIf
  If grund = ""
    AuftragAktuell(*a, "Sicherung wird geprüft …") : AuftragMelden(*a, #True)
    If Not ZipPruefen(*z, tmp) : grund = IIfS(*a\Abbrechen, "Abgebrochen.", "Die geschriebene Sicherung ließ sich nicht fehlerfrei zurücklesen.") : EndIf
  EndIf
  ZipFrei(*z)
  If grund = ""
    For n = 0 To 59                                            ; der Name war eben frei; ist er es nicht mehr, nimmt sie die nächste Minute
      name = SichSauber(*d\Job\Name) + " " + FormatDate("%yyyy-%mm-%dd %hh-%ii", zeit + n * 60) + ".zip"
      ziel = PfadVerbinden(*d\Job\Ziel, name) : e = SysUmbenennenOhneUeberschreiben(tmp, ziel)
      If e <> #SYS_EEXIST : Break : EndIf
    Next
    If e : grund = "Die fertige Sicherung ließ sich nicht umbenennen (" + SysFehlerText(e) + ")." : EndIf
  EndIf
  If grund = ""
    *d\Ergebnis = ziel : *d\Vorhanden + 1 : If SysInfo(ziel, @st) : *d\Groesse = st\Groesse : EndIf
    *a\BytesFertig = *a\BytesGesamt
    If ListSize(anders())
      FirstElement(anders()) : t = anders() : If ListSize(anders()) > 1 : t + " (und " + Str(ListSize(anders()) - 1) + " weitere)" : EndIf
      AuftragProblem(*a, "Gesichert. Diese Datei wurde währenddessen verändert und ist darin vielleicht nicht auf dem letzten Stand: " + t)
    EndIf
  ElseIf fd >= 0
    JournalWegwerfen(tmp)
  EndIf
  If *d\Ergebnis <> "" : JournalAustragen(tmp) : EndIf
  If grund <> "" And Not *a\Abbrechen
    AuftragProblem(*a, "Nicht gesichert. " + grund + IIfS(Bool(*d\Geloescht > 0), " Die älteste Sicherung war schon gelöscht, " + Str(*d\Vorhanden) + " sind noch da.", ""))
  EndIf
  ClearList(*d\E()) : ClearMap(*d\Oben())                     ; der Auftrag bleibt in der Anzeige stehen, die Dateiliste braucht niemand mehr
EndProcedure
AuftragSichern = @SicherAuftrag()

; Legt den Auftrag an; der Auftrag bekommt eine eigene Kopie des Jobs. 0 = derselbe Job läuft oder wartet schon
Procedure.i SichStarten(*j.SicherJob, grenzeGB.i)
  Protected *d.SichDaten, *a.Auftrag, *x.SichDaten, NewList q.s(), schon
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If *a\Art = #Art_Sichern And *a\Daten And (*a\Status = #St_Wartet Or *a\Status = #St_Laeuft) : *x = *a\Daten : If *j\Id <> "" And *x\Job\Id = *j\Id : schon = #True : EndIf : EndIf
  Next
  UnlockMutex(AuftragMutex)
  If schon : ProcedureReturn 0 : EndIf
  *d = AllocateStructure(SichDaten) : CopyStructure(*j, @*d\Job, SicherJob) : ClearList(*d\Job\Weitere())
  *d\Gruppe = *j\Id : *d\GruppeName = *j\Name : *d\Nr = 1 : *d\Zahl = 1
  *d\Grenze = ClampI(grenzeGB, 1, #Sich_HoechstGB) * 1073741824
  AddElement(q()) : q() = *j\Quelle
  *a = AuftragNeu(#Art_Sichern, *j\Ziel, q()) : *a\Daten = *d
  ProcedureReturn *a
EndProcedure

; --- Mehrere Ordner in einem Job: je Ordner ein eigenes ZIP. So wird jeder für sich geprüft, gepackt und gezählt; fehlt ein Laufwerk,
; werden die anderen trotzdem ganz gesichert. ------------------------------------------------------------------------------------
; Zerlegt den Job in einen je Ordner. Ein einzelner heißt wie der Job, mehrere „Job - Ordner“, jeder Name nur einmal.
Procedure SichTeile(*j.SicherJob, List t.SicherJob())
  Protected NewMap namen.i(), NewMap ids.i(), basis.s, n
  ClearList(t())
  AddElement(t()) : t()\Id = *j\Id : t()\Quelle = *j\Quelle : t()\Ziel = *j\Ziel : t()\Zuletzt = *j\Zuletzt
  ForEach *j\Weitere() : AddElement(t()) : t()\Id = *j\Weitere()\Id : t()\Quelle = *j\Weitere()\Quelle : t()\Ziel = *j\Ziel : Next
  If ListSize(t()) = 1 : t()\Name = *j\Name : ProcedureReturn : EndIf
  ForEach t() : ids(t()\Id) + 1 : Next
  ForEach t()
    If ids(t()\Id) > 1 : t()\Id = "" : EndIf                   ; doppelte Id (verpfuschte Einstellungen): Keiner von beiden darf je etwas löschen
    basis = PfadName(t()\Quelle) : If LCase(basis) <> LCase(*j\Name) : basis = *j\Name + " - " + basis : EndIf
    basis = SichSauber(basis) : t()\Name = basis : n = 1
    While namen(LCase(t()\Name)) : n + 1 : t()\Name = RTrim(Left(basis, 56)) + " " + Str(n) : Wend
    namen(LCase(t()\Name)) = 1
  Next
EndProcedure

; Läuft oder wartet noch ein Ordner dieses Jobs?
Procedure.i SichGruppeLaeuft(id.s)
  Protected *a.Auftrag, *d.SichDaten, ja
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If *a\Art = #Art_Sichern And *a\Daten And (*a\Status = #St_Wartet Or *a\Status = #St_Laeuft) : *d = *a\Daten : If *d\Gruppe = id : ja = #True : EndIf : EndIf
  Next
  UnlockMutex(AuftragMutex)
  ProcedureReturn ja
EndProcedure

; Legt für jeden Ordner einen Auftrag an. Rückgabe: wie viele; 0 = der Job läuft oder wartet schon
Procedure.i SichGruppeStarten(*j.SicherJob, grenzeGB.i)
  Protected NewList t.SicherJob(), *a.Auftrag, *d.SichDaten, n
  If SichGruppeLaeuft(*j\Id) : ProcedureReturn 0 : EndIf
  SichTeile(*j, t()) : SichLaufNr + 1
  ForEach t()
    *a = SichStarten(@t(), grenzeGB) : If *a = 0 : Continue : EndIf
    *d = *a\Daten : *d\Gruppe = *j\Id : *d\GruppeName = *j\Name : *d\Lauf = SichLaufNr : *d\Nr = ListIndex(t()) + 1 : *d\Zahl = ListSize(t()) : n + 1
  Next
  ProcedureReturn n
EndProcedure

; Gemeinsame Nummer des Klicks, 0 = kein Sichern-Auftrag oder einzeln
Procedure.i SichLaufVon(*a.Auftrag)
  Protected *d.SichDaten
  If *a = 0 Or *a\Art <> #Art_Sichern Or *a\Daten = 0 : ProcedureReturn 0 : EndIf
  *d = *a\Daten : ProcedureReturn *d\Lauf
EndProcedure

Procedure.s SichNrText(*a.Auftrag)                             ; „ 1 von 2 ·“, bei einem einzelnen Ordner ""
  Protected *d.SichDaten = *a\Daten
  If *d = 0 Or *d\Zahl < 2 : ProcedureReturn "" : EndIf
  ProcedureReturn " " + Str(*d\Nr) + " von " + Str(*d\Zahl) + " ·"
EndProcedure

; Fehlt aus diesem Lauf noch ein Ergebnis? *ohne wird gerade verarbeitet. Wartende, die abgebrochen wurden, melden sich nie.
Procedure.i SichLaufOffen(lauf.i, *ohne.Auftrag = 0)
  Protected *a.Auftrag, offen
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If *a <> *ohne And SichLaufVon(*a) = lauf And (*a\Status = #St_Wartet Or *a\Status = #St_Laeuft Or (*a\Thread And Not *a\Gemeldet)) : offen = #True : EndIf
  Next
  UnlockMutex(AuftragMutex)
  ProcedureReturn offen
EndProcedure

; „2026-12-22 16-30“ → „22.12. 16:30“, aus einem anderen Jahr „22.12.25 16:30“
Procedure.s SichDatumKurz(d.s, jahr.i)
  ProcedureReturn Mid(d, 9, 2) + "." + Mid(d, 6, 2) + "." + IIfS(Bool(Val(Left(d, 4)) <> jahr), Mid(d, 3, 2), "") + " " + Mid(d, 12, 2) + ":" + Mid(d, 15, 2)
EndProcedure

; Was beim Darüberfahren steht: die vorhandenen Stände, neueste zuerst. Liest den Zielordner, darum nur im Thread.
Procedure.s SichUebersicht(*j.SicherJob, jahr.i)
  Protected NewList t.SicherJob(), NewList s.SichStand(), z.s, aus.s, n
  If FileSize(*j\Ziel) <> -2
    ProcedureReturn IIfS(Bool(*j\Zuletzt = 0), "noch nie gesichert", "zuletzt " + SichDatumKurz(FormatDate("%yyyy-%mm-%dd %hh-%ii", *j\Zuletzt), jahr)) + " · Ziel ist gerade nicht da"
  EndIf
  SichTeile(*j, t())
  ForEach t()
    z = "" : n = 0
    If Not SichStaende(t()\Ziel, t()\Id, s()) : ProcedureReturn "Das Ziel lässt sich nicht lesen" : EndIf
    If LastElement(s())
      Repeat
        If z <> "" : z + IIfS(Bool(ListSize(t()) = 1), #LF$, " · ") : EndIf
        z + IIfS(Bool(ListSize(t()) = 1 Or n = 0), "✓ ", "") + SichDatumKurz(s()\Datum, jahr) : n + 1
      Until n >= #Sich_Staende Or PreviousElement(s()) = 0
    Else : z = "noch nicht gesichert" : EndIf
    If ListSize(t()) > 1 : z = PfadName(t()\Quelle) + ": " + z : EndIf
    aus + IIfS(Bool(aus <> ""), #LF$, "") + z
  Next
  ProcedureReturn aus
EndProcedure
