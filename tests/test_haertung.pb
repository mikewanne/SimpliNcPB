; Härtungstests für den neuen Code vom 20.12.2026 (DeepSeek-Befunde): PfadArg, Sonderdateien, Packen in sich selbst,
; kaputte ZIP-Verzeichnisse, Quelle ändert sich vor dem Löschen, Ziel über Link, Journal ohne Reste.
; Gründliche Tests: test_auftraege.pb. Nur Wegwerf-Ordner unter GetTemporaryDirectory() mit Präfix simplinc-pb-.
; Konfliktfragen beantwortet TestFrage() über AuftragFrageHandler (kein Dialog).
; Nach JEDEM Test prüft ProcedureUnitAfter: keine .simplinc-pb-tmp-* übrig, Journal leer, Haken und Handler zurückgesetzt.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/auftraege.pbi"
PureUnitOptions(ThreadOnly, MainCode)
UseZipPacker()
UseCRC32Fingerprint()

#TypFifo = $1000                          ; st_mode-Typ einer benannten Pipe

Global T.s, ShCode.i
Global FrageAnzahl.i, FrageKonflikte.i, FrageAntwort.i
Global FrageLetzte.Frage

; --- Antworten auf Fragen des Auftrags -------------------------------------------------------------------------------
Procedure.i TestFrage(*a.Auftrag, *f.Frage)
  Protected antwort.i = #A_Abbrechen
  FrageAnzahl + 1
  If *f\Art = #F_Konflikt
    FrageKonflikte + 1
    CopyStructure(*f, @FrageLetzte, Frage)
    antwort = FrageAntwort
  EndIf
  ProcedureReturn antwort
EndProcedure

; Test-Haken: wird direkt vor dem Löschen der Quelle gerufen und hängt etwas an die Quelle an
Procedure HakenAnhaengen(pfad.s)
  Protected f = OpenFile(#PB_Any, pfad)
  If f
    FileSeek(f, Lof(f))
    WriteString(f, "-ANGEHAENGT", #PB_UTF8)
    CloseFile(f)
  EndIf
EndProcedure

; --- Helfer ----------------------------------------------------------------------------------------------------------
Procedure Datei(pfad.s, inhalt.s)
  Protected f = CreateFile(#PB_Any, pfad)
  If f : WriteString(f, inhalt, #PB_UTF8) : CloseFile(f) : EndIf
EndProcedure

; Rohe Bytes als Datei (für kaputte Archive)
Procedure Roh(pfad.s, *m, n.i)
  Protected f = CreateFile(#PB_Any, pfad)
  If f : WriteData(f, *m, n) : CloseFile(f) : EndIf
EndProcedure

; Datei mit unkomprimierbarem Zufallsinhalt (damit das Archiv beim Packen schnell wächst und auf die Platte geschrieben wird)
Procedure Zufall(pfad.s, groesse.i)
  Protected f = CreateFile(#PB_Any, pfad), *m = AllocateMemory(groesse), i
  If f And *m
    For i = 0 To groesse - 8 Step 8 : PokeQ(*m + i, Random(2147483647) * 4294967311 + Random(2147483647)) : Next
    WriteData(f, *m, groesse)
  EndIf
  If f : CloseFile(f) : EndIf
  If *m : FreeMemory(*m) : EndIf
EndProcedure

; Ganzer Dateiinhalt als Text; Chr(1)+"FEHLT" wenn nicht lesbar
Procedure.s Inhalt(pfad.s)
  Protected f = ReadFile(#PB_Any, pfad), n, *m, t.s
  If f = 0 : ProcedureReturn Chr(1) + "FEHLT" : EndIf
  n = Lof(f)
  *m = AllocateMemory(n + 1)
  If n > 0 : ReadData(f, *m, n) : EndIf
  t = PeekS(*m, n, #PB_UTF8 | #PB_ByteLength)
  FreeMemory(*m) : CloseFile(f)
  ProcedureReturn t
EndProcedure

Procedure Eintraege(ordner.s, List namen.s())
  Protected v = ExamineDirectory(#PB_Any, ordner, "*"), n.s
  ClearList(namen())
  If v
    While NextDirectoryEntry(v)
      n = DirectoryEntryName(v)
      If n <> "." And n <> ".." : AddElement(namen()) : namen() = n : EndIf
    Wend
    FinishDirectory(v)
  EndIf
EndProcedure

; Sortierte Liste "D name", "F name", "L name" (relativ zur Wurzel), je Zeile ein Eintrag. "" bei leerem/fehlendem Ordner.
Procedure.s BaumListe(wurzel.s, rel.s = "")
  Protected NewList namen.s(), s.s, st.SysStat, vollst.s, r.s
  Eintraege(IIfS(Bool(rel = ""), wurzel, wurzel + "/" + rel), namen())
  SortList(namen(), #PB_Sort_Ascending)
  ForEach namen()
    r = IIfS(Bool(rel = ""), namen(), rel + "/" + namen())
    vollst = wurzel + "/" + r
    If SysInfo(vollst, @st)
      Select SysTyp(@st)
        Case #SYS_S_IFDIR : s + "D " + r + #LF$ + BaumListe(wurzel, r)
        Case #SYS_S_IFLNK : s + "L " + r + #LF$
        Default : s + "F " + r + #LF$
      EndSelect
    EndIf
  Next
  ProcedureReturn s
EndProcedure

; Anzahl Zwischendateien (.simplinc-pb-tmp-*) im ganzen Baum
Procedure.i ZwischenAnzahl(wurzel.s)
  Protected NewList namen.s(), n = 0, st.SysStat
  Eintraege(wurzel, namen())
  ForEach namen()
    If StartsWith(namen(), #SYS_TMP_PRAEFIX$) : n + 1 : EndIf
    If SysInfo(wurzel + "/" + namen(), @st) And SysTyp(@st) = #SYS_S_IFDIR : n + ZwischenAnzahl(wurzel + "/" + namen()) : EndIf
  Next
  ProcedureReturn n
EndProcedure

; Anzahl Einträge im Feld Dateien der Journaldatei; -1 wenn die Datei fehlt oder kein Feld Dateien hat
Procedure.i JournalEintraege()
  Protected json = LoadJSON(#PB_Any, AuftragJournalDatei), n = -1, arr
  If json
    arr = GetJSONMember(JSONValue(json), "Dateien")
    If arr : n = JSONArraySize(arr) : EndIf
    FreeJSON(json)
  EndIf
  ProcedureReturn n
EndProcedure

Procedure.s Sh(befehl.s)
  Protected p = RunProgram("/bin/sh", "-c " + Chr(34) + befehl + " 2>&1" + Chr(34), "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide), s.s
  ShCode = -1
  If p = 0 : ProcedureReturn "nicht startbar" : EndIf
  While ProgramRunning(p) Or AvailableProgramOutput(p)
    If AvailableProgramOutput(p) : s + ReadProgramString(p) + #LF$ : Else : Delay(5) : EndIf
  Wend
  ShCode = ProgramExitCode(p)
  CloseProgram(p)
  ProcedureReturn s
EndProcedure

Procedure.i Neu1(art.i, ziel.s, q1.s)
  NewList q.s()
  AddElement(q()) : q() = q1
  ProcedureReturn AuftragNeu(art, ziel, q())
EndProcedure

Procedure.s Probleme(*a.Auftrag)
  Protected s.s
  ForEach *a\Probleme() : s + " | " + *a\Probleme() : Next
  ProcedureReturn s
EndProcedure

; Namen aller Einträge eines ZIP, je Zeile einer; Dateien (ohne Ordner) zählt der Rückgabewert in *dateien
Procedure.s PackListe(pfad.s, *dateien.Integer)
  Protected p = OpenPack(#PB_Any, pfad, #PB_PackerPlugin_Zip), s.s
  *dateien\i = 0
  If p = 0 : ProcedureReturn Chr(1) + "NICHT LESBAR" : EndIf
  If ExaminePack(p)
    While NextPackEntry(p)
      s + PackEntryName(p) + #LF$
      If PackEntryType(p) <> #PB_Packer_Directory : *dateien\i + 1 : EndIf
    Wend
  EndIf
  ClosePack(p)
  ProcedureReturn s
EndProcedure

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Ordner()
  T = GetTemporaryDirectory() + "simplinc-pb-haertung-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + "/"
  CreateDirectory(T) : CreateDirectory(T + "q") : CreateDirectory(T + "z")
  AuftragJournalDatei = T + "journal.json"
  AuftragOhneKlon = Bool(GetEnvironmentVariable("SPB_TEST_KLON") = "")      ; hier geht es um den Weg Block für Block; Sofort-Kopie: test_klon.pb
  ClearMap(JournalOffen())
  AuftragSchonend = #False
  AuftragFenster = -1
  AuftragFrageHandler = @TestFrage()
  AuftragTestVorLoeschen = 0
  FrageAnzahl = 0 : FrageKonflikte = 0 : FrageAntwort = #A_Abbrechen
  ClearStructure(@FrageLetzte, Frage)
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  ; Gilt für jeden Test: Haken und Handler zurück, keine Zwischendatei bleibt liegen, das Journal ist leer
  AuftragTestVorLoeschen = 0
  AuftragFrageHandler = 0
  Assert(ZwischenAnzahl(T) = 0, "keine .simplinc-pb-tmp-* im Testordner übrig")
  Assert(Bool(MapSize(JournalOffen()) = 0), "Journal im Speicher leer, Einträge: " + Str(MapSize(JournalOffen())))
  Assert(Bool(JournalEintraege() <= 0), "Journal-Datei ohne offene Einträge")
  If StartsWith(T, GetTemporaryDirectory() + "simplinc-pb-")
    Sh("chmod -R u+rwx " + T)
    Sh("rm -rf " + T)
    DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

; === (1) PfadArg ==========================================================================================================
ProcedureUnit PfadArg_Gestalt()
  Protected q.s = #DQUOTE$, bs.s = "\"
  Assert(Bool(PfadArg("/a/b c") = q + "/a/b c" + q), "in Anführungszeichen, Leerzeichen bleiben: " + PfadArg("/a/b c"))
  Assert(Bool(PfadArg("") = q + q), "leerer Name ergibt zwei Anführungszeichen")
  Assert(Bool(PfadArg("x" + q + "y") = q + "x" + bs + q + "y" + q), "Anführungszeichen im Namen wird mit Rückstrich maskiert: " + PfadArg("x" + q + "y"))
  Assert(Bool(PfadArg("x" + bs + "y") = q + "x" + bs + "y" + q), "Rückstrich mitten im Namen bleibt einfach: " + PfadArg("x" + bs + "y"))
  Assert(Bool(PfadArg("x" + bs + q + "y") = q + "x" + bs + bs + bs + q + "y" + q), "Rückstrich vor Anführungszeichen wird verdoppelt: " + PfadArg("x" + bs + q + "y"))
  Assert(Bool(PfadArg("x" + bs) = q + "x" + bs + bs + q), "Rückstrich am Ende wird vor dem schließenden Anführungszeichen verdoppelt: " + PfadArg("x" + bs))
  Assert(Bool(PfadArg("x" + bs + bs) = q + "x" + bs + bs + bs + bs + q), "zwei Rückstriche am Ende werden vier: " + PfadArg("x" + bs + bs))
EndProcedureUnit

ProcedureUnit PfadArg_Rundlauf_genau_ein_Argument()
  Protected q.s = #DQUOTE$, bs.s = "\", name.s, p, aus.s
  name = "Leer zeichen " + q + "Anf" + q + " 'Hoch' a" + bs + q + "b" + bs      ; endet auf einem Rückstrich
  Datei(T + "args.sh", "printf '%s\n' " + q + "$#" + q + " > " + q + T + "args.txt" + q + #LF$ + "printf '%s\n' " + q + "$@" + q + " >> " + q + T + "args.txt" + q + #LF$)
  p = RunProgram("/bin/sh", PfadArg(T + "args.sh") + " " + PfadArg(name), "", #PB_Program_Open | #PB_Program_Wait | #PB_Program_Hide)
  Assert(p <> 0, "Skript startbar")
  If p : Assert(Bool(ProgramExitCode(p) = 0), "Skript endet mit 0") : CloseProgram(p) : EndIf
  aus = Inhalt(T + "args.txt")
  Assert(Bool(aus = "1" + #LF$ + name + #LF$), "genau ein Argument, unverändert. Bekommen: " + ReplaceString(aus, #LF$, "<LF>"))
EndProcedureUnit

; === (2) Ordner mit benannter Pipe kopieren ===============================================================================
ProcedureUnit Pipe_im_Ordner_wird_nicht_kopiert_und_haengt_nicht()
  Protected *a.Auftrag, st.SysStat, p
  CreateDirectory(T + "q/ordner")
  Datei(T + "q/ordner/a.txt", "AAA") : Datei(T + "q/ordner/b.txt", "BBBB")
  p = RunProgram("/usr/bin/mkfifo", PfadArg(T + "q/ordner/pipe"), "", #PB_Program_Open | #PB_Program_Wait | #PB_Program_Hide)
  If p : CloseProgram(p) : EndIf
  Assert(SysInfo(T + "q/ordner/pipe", @st) And Bool(SysTyp(@st) = #TypFifo), "Vorbedingung: die Pipe liegt in der Quelle")
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/ordner")
  AuftragSofort(*a)                          ; hinge hier, wenn die Pipe geöffnet würde
  Assert(Bool(*a\Status = #St_Fehler), "Auftrag endet mit Problemen, Status " + Str(*a\Status) + Probleme(*a))
  Assert(Bool(Inhalt(T + "z/ordner/a.txt") = "AAA") And Bool(Inhalt(T + "z/ordner/b.txt") = "BBBB"), "normale Dateien kopiert")
  Assert(Contains(Probleme(*a), "Sonderdatei"), "Probleme nennt Sonderdatei: " + Probleme(*a))
  Assert(Bool(BaumListe(T + "z") = "D ordner" + #LF$ + "F ordner/a.txt" + #LF$ + "F ordner/b.txt" + #LF$), "die Pipe liegt nicht am Ziel: " + BaumListe(T + "z"))
  Assert(Bool(*a\DateienFertig = *a\DateienGesamt) And Bool(*a\DateienGesamt = 3), "Zähler läuft durch (3 von 3): " + Str(*a\DateienFertig) + "/" + Str(*a\DateienGesamt))
  Assert(SysInfo(T + "q/ordner/pipe", @st) And Bool(SysTyp(@st) = #TypFifo), "die Pipe in der Quelle bleibt")
EndProcedureUnit

; === (3) Ordner in sich selbst packen =====================================================================================
ProcedureUnit Packen_in_den_eigenen_Ordner_ohne_Zwischendatei()
  Protected *a.Auftrag, liste.s, dateien.Integer, i
  CreateDirectory(T + "q/paket") : CreateDirectory(T + "q/paket/unter")
  For i = 1 To 6 : Zufall(T + "q/paket/gross" + Str(i) + ".bin", 1000000) : Next      ; das Archiv ist schon auf der Platte gewachsen
  Datei(T + "q/paket/a.txt", "AAA") : Datei(T + "q/paket/mit Leerzeichen.txt", "LLL") : Datei(T + "q/paket/unter/b.txt", "BBB")
  *a = Neu1(#Art_Packen, T + "q/paket", T + "q/paket")    ; Zielordner = der gepackte Ordner
  *a\ZielName = "paket.zip"
  AuftragSofort(*a)
  Assert(Bool(*a\Status = #St_Fertig), "Packen endet fertig, Status " + Str(*a\Status) + Probleme(*a))
  liste = PackListe(T + "q/paket/paket.zip", @dateien)
  Assert(Bool(Left(liste, 1) <> Chr(1)), "Archiv lesbar: " + liste)
  Assert(Not Contains(liste, #SYS_TMP_PRAEFIX$), "kein Eintrag mit dem Zwischenpräfix: " + ReplaceString(liste, #LF$, " | "))
  Assert(Contains(liste, "paket/a.txt" + #LF$) And Contains(liste, "paket/mit Leerzeichen.txt" + #LF$) And Contains(liste, "paket/unter/b.txt" + #LF$), "alle echten Dateien drin: " + ReplaceString(liste, #LF$, " | "))
  Assert(Bool(dateien\i = 9), "genau neun Dateien, nicht das Archiv selbst: " + Str(dateien\i))
  For i = 1 To 6 : Assert(Contains(liste, "paket/gross" + Str(i) + ".bin" + #LF$), "gross" + Str(i) + ".bin drin") : Next
  Assert(Bool(BaumListe(T + "q/paket") = "F a.txt" + #LF$ + "F gross1.bin" + #LF$ + "F gross2.bin" + #LF$ + "F gross3.bin" + #LF$ + "F gross4.bin" + #LF$ + "F gross5.bin" + #LF$ + "F gross6.bin" + #LF$ + "F mit Leerzeichen.txt" + #LF$ + "F paket.zip" + #LF$ + "D unter" + #LF$ + "F unter/b.txt" + #LF$), "Ordner danach: " + BaumListe(T + "q/paket"))
EndProcedureUnit

; Nur die eigene Zwischendatei bleibt draußen: Eine fremde Datei mit demselben Namensanfang gehört ins Archiv
; (DeepSeek-Nachprüfung 20.12.2026: kein stilles Weglassen nach dem Namen). Claude.
ProcedureUnit Packen_fremde_Datei_mit_Zwischenpraefix_wird_gepackt()
  Protected *a.Auftrag, liste.s, dateien.Integer
  CreateDirectory(T + "q/paket2")
  Datei(T + "q/paket2/a.txt", "AAA") : Datei(T + "q/paket2/" + #SYS_TMP_PRAEFIX$ + "nutzer.txt", "NUTZER")
  *a = Neu1(#Art_Packen, T + "z", T + "q/paket2")
  *a\ZielName = "p2.zip"
  AuftragSofort(*a)
  Assert(Bool(*a\Status = #St_Fertig), "Packen endet fertig, Status " + Str(*a\Status) + Probleme(*a))
  liste = PackListe(T + "z/p2.zip", @dateien)
  Assert(Contains(liste, "paket2/" + #SYS_TMP_PRAEFIX$ + "nutzer.txt" + #LF$), "fremde Datei mit dem Präfix ist im Archiv: " + ReplaceString(liste, #LF$, " | "))
  Assert(Bool(dateien\i = 2) And Bool(*a\DateienFertig = *a\DateienGesamt), "zwei Dateien, Fortschritt vollständig: " + Str(dateien\i) + ", " + Str(*a\DateienFertig) + "/" + Str(*a\DateienGesamt))
  DeleteFile(T + "q/paket2/" + #SYS_TMP_PRAEFIX$ + "nutzer.txt")     ; der Rahmen prüft danach: keine Zwischendateien übrig
EndProcedureUnit

; === (4) kaputte ZIP-Archive ===============================================================================================
ProcedureUnit ZipLinks_kaputte_Archive_liefern_0()
  Protected NewMap links.i()
  Protected *m = AllocateMemory(200), n.i
  ; a) Zentralverzeichnis-Kopf (ab Byte 10), dessen Namenslänge 65535 weit über das Dateiende zeigt
  PokeL(*m + 10, $02014B50) : PokeU(*m + 10 + 28, 65535) : PokeL(*m + 10 + 38, $A1FF0000)
  PokeL(*m + 56, $06054B50) : PokeU(*m + 56 + 8, 1) : PokeU(*m + 56 + 10, 1) : PokeL(*m + 56 + 12, 46) : PokeL(*m + 56 + 16, 10)
  Roh(T + "namenslaenge.zip", *m, 78)
  Assert(Bool(AuftragZipLinks(T + "namenslaenge.zip", links()) = 0) And Bool(MapSize(links()) = 0), "Namenslänge über das Dateiende: 0 Links")
  ; b) nur eine End-Kennung, cdStart weit hinter dem Dateiende
  FillMemory(*m, 200, 0)
  PokeL(*m, $06054B50) : PokeU(*m + 8, 1) : PokeU(*m + 10, 1) : PokeL(*m + 16, 1000)
  Roh(T + "cdstart.zip", *m, 22)
  Assert(Bool(AuftragZipLinks(T + "cdstart.zip", links()) = 0), "cdStart hinter dem Dateiende: 0")
  ; b2) cdStart = $FFFFFFFF
  PokeL(*m + 16, -1)
  Roh(T + "cdstart2.zip", *m, 22)
  Assert(Bool(AuftragZipLinks(T + "cdstart2.zip", links()) = 0), "cdStart = $FFFFFFFF: 0")
  ; c) Anzahl größer als das Verzeichnis: ein leerer Kopf, dann Ende der Daten
  FillMemory(*m, 200, 0)
  PokeL(*m + 10, $02014B50)
  PokeL(*m + 56, $06054B50) : PokeU(*m + 56 + 8, 60000) : PokeU(*m + 56 + 10, 60000) : PokeL(*m + 56 + 12, 46) : PokeL(*m + 56 + 16, 10)
  Roh(T + "anzahl.zip", *m, 78)
  n = AuftragZipLinks(T + "anzahl.zip", links())
  Assert(Bool(n = 0), "Anzahl größer als das Verzeichnis: kein Absturz, 0 Links: " + Str(n))
  ; d) leere Datei, fehlende Datei, Datei kürzer als eine End-Kennung
  Datei(T + "leer.zip", "")
  Assert(Bool(AuftragZipLinks(T + "leer.zip", links()) = 0), "leere Datei: 0")
  Assert(Bool(AuftragZipLinks(T + "gibtsnicht.zip", links()) = 0), "fehlende Datei: 0")
  Datei(T + "kurz.zip", "PK")
  Assert(Bool(AuftragZipLinks(T + "kurz.zip", links()) = 0), "Datei mit zwei Bytes: 0")
  Assert(Bool(MapSize(links()) = 0), "nirgends ein Link erfunden")
  FreeMemory(*m)
EndProcedureUnit

ProcedureUnit ZipLinks_echtes_ZIP_ohne_Links_0_mit_Link_1()
  Protected NewMap links.i(), NewMap links2.i()
  Protected p
  Datei(T + "q/a.txt", "AAA") : Datei(T + "q/b.txt", "BBB")
  p = CreatePack(#PB_Any, T + "ohne.zip", #PB_PackerPlugin_Zip)
  Assert(p <> 0, "Archiv angelegt")
  If p
    AddPackFile(p, T + "q/a.txt", "a.txt") : AddPackFile(p, T + "q/b.txt", "b.txt")
    ClosePack(p)
  EndIf
  Assert(Bool(FileSize(T + "ohne.zip") > 0), "Archiv hat Inhalt")
  Assert(Bool(AuftragZipLinks(T + "ohne.zip", links()) = 0) And Bool(MapSize(links()) = 0), "echtes ZIP ohne Links: 0")
  ; Gegenprobe: ein ZIP mit Link-Eintrag (zip -y speichert den Link selbst) wird erkannt
  SysSymlink("a.txt", T + "q/lnk")
  Sh("cd " + T + "q && /usr/bin/zip -y -q " + T + "mit.zip a.txt lnk")
  Assert(Bool(ShCode = 0), "zip lief")
  Assert(Bool(AuftragZipLinks(T + "mit.zip", links2()) = 1) And FindMapElement(links2(), "lnk"), "ZIP mit einem Link: 1, Name lnk")
EndProcedureUnit

; === (5) Verschieben, Quelle ändert sich vor dem Löschen ==================================================================
ProcedureUnit Verschieben_veraenderte_Quelle_bleibt_erhalten()
  Protected *a.Auftrag
  Datei(T + "q/x", "ORIGINAL")
  CreateDirectory(T + "z/x") : Datei(T + "z/x/in.txt", "drin")      ; Ordner x am Ziel: rename geht nicht, der Kopierweg läuft
  FrageAntwort = #A_Beide
  AuftragTestVorLoeschen = @HakenAnhaengen()
  *a = Neu1(#Art_Verschieben, T + "z", T + "q/x")
  AuftragSofort(*a)
  AuftragTestVorLoeschen = 0 : AuftragFrageHandler = 0
  Assert(Bool(FrageKonflikte = 1) And FrageLetzte\ZOrdner And Not FrageLetzte\QOrdner, "Kopierweg mit Konfliktfrage (Datei gegen Ordner)")
  Assert(Bool(Inhalt(T + "q/x") = "ORIGINAL-ANGEHAENGT"), "Quelle bleibt mit dem neuen Inhalt erhalten: " + Inhalt(T + "q/x"))
  Assert(Contains(Probleme(*a), "verändert"), "Probleme nennt verändert: " + Probleme(*a))
  Assert(Bool(Inhalt(T + "z/x (2)") = "ORIGINAL"), "Kopie x (2) liegt am Ziel: " + Inhalt(T + "z/x (2)"))
  Assert(Bool(Inhalt(T + "z/x/in.txt") = "drin"), "Zielordner x unberührt")
EndProcedureUnit

ProcedureUnit Verschieben_unveraenderte_Quelle_wird_geloescht()
  Protected *a.Auftrag
  Datei(T + "q/x", "ORIGINAL")
  CreateDirectory(T + "z/x") : Datei(T + "z/x/in.txt", "drin")
  FrageAntwort = #A_Beide
  AuftragTestVorLoeschen = 0
  *a = Neu1(#Art_Verschieben, T + "z", T + "q/x")
  AuftragSofort(*a)
  AuftragFrageHandler = 0
  Assert(Bool(*a\Status = #St_Fertig), "fertig, Status " + Str(*a\Status) + Probleme(*a))
  Assert(Bool(FileSize(T + "q/x") = -1), "ohne Haken ist die Quelle weg")
  Assert(Bool(Inhalt(T + "z/x (2)") = "ORIGINAL"), "Kopie x (2) liegt am Ziel")
  Assert(Bool(FrageKonflikte = 1), "dieselbe Konfliktfrage wie oben")
EndProcedureUnit

; === (6) Ziel ist über einen Link derselbe Ordner =========================================================================
ProcedureUnit Ziel_ueber_Link_ist_derselbe_Ordner()
  Protected *a.Auftrag, st.SysStat
  Datei(T + "q/a.txt", "UNVERAENDERT")
  DeleteDirectory(T + "z", "")
  Assert(Bool(SysSymlink(T + "q", T + "z") = 0), "Link z -> q angelegt")
  FrageAntwort = #A_Beide                    ; würde sonst "a (2).txt" erzeugen
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/a.txt")
  AuftragSofort(*a)
  Assert(Contains(Probleme(*a), "derselbe Ordner"), "Probleme nennt derselben Ordner: " + Probleme(*a))
  Assert(Bool(*a\Status = #St_Fehler), "Status Fehler, ist " + Str(*a\Status))
  Assert(Bool(BaumListe(T + "q") = "F a.txt" + #LF$), "nichts kopiert: " + BaumListe(T + "q"))
  Assert(Bool(Inhalt(T + "q/a.txt") = "UNVERAENDERT"), "a.txt unverändert")
  Assert(Bool(FrageAnzahl = 0), "keine Frage gestellt")
  Assert(SysInfo(T + "z", @st) And Bool(SysTyp(@st) = #SYS_S_IFLNK), "der Link z bleibt")
EndProcedureUnit

; === (7) Journal ohne Reste ===============================================================================================
ProcedureUnit Journal_nach_Kopierauftrag_ohne_Dateieintraege()
  Protected *a.Auftrag, i
  CreateDirectory(T + "q/baum") : CreateDirectory(T + "q/baum/unter")
  For i = 1 To 5 : Datei(T + "q/baum/d" + Str(i) + ".txt", "Datei " + Str(i)) : Next
  Datei(T + "q/baum/unter/e.txt", "E")
  *a = Neu1(#Art_Kopieren, T + "z", T + "q/baum")
  AuftragSofort(*a)
  Assert(Bool(*a\Status = #St_Fertig), "fertig, Status " + Str(*a\Status) + Probleme(*a))
  Assert(Bool(*a\DateienFertig = 6), "sechs Dateien kopiert: " + Str(*a\DateienFertig))
  Assert(Bool(FileSize(AuftragJournalDatei) > 0), "Journaldatei wurde geschrieben")
  Assert(Bool(JournalEintraege() = 0), "Feld Dateien ist leer, Einträge: " + Str(JournalEintraege()))
  Assert(Bool(MapSize(JournalOffen()) = 0), "auch im Speicher nichts offen")
  Assert(Bool(ZwischenAnzahl(T + "z") = 0), "im Zielordner keine Zwischendatei")
  Assert(Bool(Inhalt(T + "z/baum/d5.txt") = "Datei 5") And Bool(Inhalt(T + "z/baum/unter/e.txt") = "E"), "Dateien da")
EndProcedureUnit
