; auftraege.pbi – sichere Dateiaktionen als Hintergrundaufträge (Claude, 20.12.2026)
; Entwurf: STUFE2_ENTWURF.md + DeepSeek-Befunde (exklusive Zwischendateien, RENAME_EXCL, Byte-Prüfung vor dem
; Löschen der Quelle, robustes Journal mit Einzelinstanz). Schutzziel: keine Datei geht verloren oder wird still
; überschrieben. Der Auftrags-Thread fasst nie die Oberfläche an: Fragen und Stand gehen per PostEvent an den
; Hauptthread; Antworten kommen über ein Semaphore zurück (in Tests über AuftragFrageHandler direkt).
EnableExplicit

XIncludeFile "zipschreiben.pbi"
XIncludeFile "archivinfo.pbi"

Enumeration AuftragArt
  #Art_Kopieren
  #Art_Verschieben
  #Art_Papierkorb
  #Art_Packen
  #Art_Auspacken
  #Art_Umwandeln        ; Bilder und Videos (umwandeln.pbi), Wahl in Optionen
  #Art_Abgleich         ; Ergebnis eines Ordnervergleichs ausführen (vergleich.pbi), Schritte in Daten
  #Art_Sichern          ; Ordner als ZIP sichern (sichern.pbi), Angaben in Daten
  #Art_Rueckgaengig     ; letzte Verschiebung zurück (Original UndoMoveTask): Quellen = "ziel<TAB>dev:ino<TAB>ursprung"
  #Art_AusKorb          ; zuletzt Gelöschtes zurück an seinen Platz: Stücke in Korb
EndEnumeration

Enumeration AuftragStatus
  #St_Wartet
  #St_Laeuft
  #St_Fertig
  #St_Abgebrochen
  #St_Fehler
EndEnumeration

Enumeration FrageArt
  #F_Konflikt            ; Ziel existiert
  #F_Platz               ; zu wenig Platz am Ziel
  #F_OhneKorb            ; Ersetzen ohne Papierkorb: endgültig überschreiben?
  #F_Endgueltig          ; Papierkorb ging nicht – endgültig löschen?
  #F_Fehler              ; Fehler bei einer Datei: Wiederholen / Überspringen / Auftrag abbrechen (Original D-08)
EndEnumeration

Enumeration Antwort
  #A_Offen
  #A_Ersetzen
  #A_Ueberspringen
  #A_Beide
  #A_Abbrechen
  #A_Ja
  #A_Nein
  #A_Wiederholen
EndEnumeration

Enumeration #PB_Event_FirstCustomValue + 10
  #Ereignis_AuftragStand
  #Ereignis_AuftragFrage
  #Ereignis_AuftragFertig
EndEnumeration

Structure Frage
  Art.i
  Quelle.s
  Ziel.s
  QOrdner.i
  ZOrdner.i
  QGroesse.q
  ZGroesse.q
  QDatum.q
  ZDatum.q
  ErsetzenErlaubt.i
  Text.s                 ; bei #F_Platz / #F_Endgueltig / #F_Fehler
  Wiederholbar.i         ; #F_Fehler: Wiederholen ist sicher möglich
  Antwort.i
  FuerAlle.i
EndStructure

; Ein in den Papierkorb gelegter Eintrag, der sich zurückholen lässt
Structure KorbStueck
  Ort.s                  ; wo er im Papierkorb liegt
  Kennung.s              ; KorbKennung dort: nur genau dieser Eintrag kommt zurück
  Von.s                  ; sein alter Platz
EndStructure

Structure Auftrag
  Id.i
  Art.i
  List Quellen.s()       ; gehört ab dem Start dem Auftrags-Thread: Schon FirstElement() von außen verstellt seinen Lesezeiger
  Quelle1.s              ; für die Anzeige: erste Quelle und Anzahl beim Anlegen
  QuellenZahl.i
  ZielOrdner.s
  ZielName.s             ; Packen: Archivname
  Stufe.i                ; Packen: 1 schnell, 6 normal, 9 stark
  Status.i
  DateienGesamt.i
  DateienFertig.i
  BytesGesamt.q
  BytesFertig.q
  Aktuell.s              ; nur unter AuftragMutex lesen/schreiben
  StartMs.q
  EndeMs.q
  List Probleme.s()      ; nur unter AuftragMutex
  Abbrechen.i
  Regel.i                ; „für alle“-Antwort bei Konflikten (#A_Offen = fragen)
  Sem.i
  *Frage.Frage               ; nur unter AuftragMutex; liegt auf dem Stapel des Auftrags-Threads
  FrageOffen.i               ; der Hauptthread zeigt die Frage gerade: Bis zur Antwort darf der Thread nicht weiterlaufen
  Thread.i
  LetzteMeldung.q
  Uebersprungen.i
  KopiertStattVerschoben.i   ; Verschieben auf ein anderes Laufwerk wurde zum Kopieren (wie Original K-31)
  Map Auswahl.i()            ; Auspacken: nur diese Einträge (bereinigte Namen im Archiv, NFC), jeder landet direkt im Ziel; leer = alles
  *Daten                     ; Abgleich: AbgleichDaten; wird mit dem Auftrag freigegeben
  ErsetztInKorb.i            ; Abgleich: Ersetztes erst in den Papierkorb, ein inzwischen verändertes Ziel nie anfassen
  OhneKorb.i                 ; Antwort auf #F_OhneKorb: 0 = noch nicht gefragt, 1 = ja, 2 = nein
  Optionen.s                 ; Umwandeln: UwOptionen als JSON
  Zeit.i                     ; #True = BytesGesamt/BytesFertig zählen Millisekunden Spielzeit
  Nummer.i                   ; Umwandeln: gerade beim wievielten Stück
  StueckVon.q                ; Umwandeln: Fortschritt beim Beginn dieses Stücks und sein Anteil
  StueckLang.q
  Gemeldet.i                 ; der Hauptthread hat das Ende verarbeitet: Erst jetzt darf der Auftrag freigegeben werden
  List Rueck.s()             ; erfolgreich verschobene Einträge für „Rückgängig“ (ziel, dev:ino, ursprung)
  List Korb.KorbStueck()     ; #Art_Papierkorb: was wohin gelegt wurde · #Art_AusKorb: was zurück soll. Wie Quellen: während des Laufs nur der Thread
EndStructure

Prototype.i AuftragFrageProto(*a.Auftrag, *f.Frage)

Global AuftragMutex = CreateMutex()
Global NewList AuftragListe.i()          ; *Auftrag, unter AuftragMutex
Global AuftragNaechsteId.i
Global AuftragFenster.i = -1
Global AuftragSchonend.i
Global AuftragWarteschlange.i = #True        ; #True = angehängte Aufträge sauber nacheinander abarbeiten (schont USB/SSD)
Global AuftragFrageHandler.AuftragFrageProto   ; Tests: direkte Antwort statt Dialog
Global AuftragJournalDatei.s
Global JournalMutex = CreateMutex()
Global NewMap JournalOffen.s()           ; Zwischenpfad → "dev:ino"
Global NewMap JournalAlt.s()             ; Zwischenpfad → "dev:ino:seit"; Reste, deren Laufwerk noch nicht wieder da war
#Journal_Frist = 15552000                 ; nach einem halben Jahr gibt ein Eintrag auf, dessen Laufwerk nicht wiederkommt
Global JournalUngeschrieben.i            ; Austragungen stehen noch nicht in der Datei (siehe JournalAustragen)
Prototype AuftragLaufProto(*a.Auftrag)
Global AuftragAbgleich.AuftragLaufProto      ; von vergleich.pbi eingehängt
Prototype.i AuftragKorbProto(pfad.s)
Global AuftragTestKorb.AuftragKorbProto      ; nur Tests: ersetzt den echten Papierkorb
Global AuftragTestOrt.s                      ; nur Tests: dorthin hat AuftragTestKorb gelegt
Global AuftragSichern.AuftragLaufProto      ; von sichern.pbi eingehängt
Global AuftragUmwandeln.AuftragLaufProto    ; von umwandeln.pbi eingehängt
Prototype AuftragHakenProto(pfad.s)
Global AuftragOhneKlon.i                     ; nur Tests: Block für Block kopieren, auch wo eine Sofort-Kopie ginge
Global AuftragTestVorAnlegen.AuftragHakenProto    ; nur Tests: Quellordner gelesen, Zielordner noch nicht angelegt
Global AuftragTestVorLoeschen.AuftragHakenProto   ; nur Tests: wird direkt vor dem Löschen der Quelle gerufen

#Block = 1048576

; --- kleine Helfer ---------------------------------------------------------------------------------------------------
Procedure AuftragProblem(*a.Auftrag, text.s)
  LockMutex(AuftragMutex)
  AddElement(*a\Probleme()) : *a\Probleme() = text
  UnlockMutex(AuftragMutex)
EndProcedure

Procedure AuftragAktuell(*a.Auftrag, text.s)
  LockMutex(AuftragMutex)
  *a\Aktuell = text
  UnlockMutex(AuftragMutex)
EndProcedure

Procedure.s AuftragAktuellLesen(*a.Auftrag)
  Protected t.s
  LockMutex(AuftragMutex) : t = *a\Aktuell : UnlockMutex(AuftragMutex)
  ProcedureReturn t
EndProcedure

Procedure AuftragMelden(*a.Auftrag, erzwingen.i = #False)
  Protected jetzt.q = ElapsedMilliseconds()
  If erzwingen Or jetzt - *a\LetzteMeldung >= 100
    *a\LetzteMeldung = jetzt
    If AuftragFenster >= 0 : PostEvent(#Ereignis_AuftragStand, AuftragFenster, 0, 0, *a) : EndIf
  EndIf
EndProcedure

Procedure.s AuftragNorm(p.s)
  ProcedureReturn PfadNormal(p)
EndProcedure

Procedure.s AuftragVerbinden(ordner.s, name.s)
  ProcedureReturn PfadVerbinden(ordner, name)
EndProcedure

; „Name (2).ext“, „Name (3).ext“ … bis frei. Ein Ordner hat keine Endung („Projekt 1.0“ → „Projekt 1.0 (2)“), außer er ist ein Paket.
Procedure.s AuftragFreierName(ordner.s, name.s, istOrdner.i = #False)
  Protected basis.s = name, endung.s = "", i, kandidat.s, st.SysStat, p
  p = FindString(ReverseString(name), ".")
  If istOrdner And p > 0 And FindString(" app bundle framework plugin kext rtfd pages numbers key photoslibrary xcodeproj band logicx ", " " + LCase(Right(name, p - 1)) + " ") = 0 : p = 0 : EndIf
  If p > 0 And p < Len(name)
    basis = Left(name, Len(name) - p) : endung = Right(name, p)
  EndIf
  For i = 2 To 9999
    kandidat = basis + " (" + Str(i) + ")" + endung
    If Not SysInfo(AuftragVerbinden(ordner, kandidat), @st) : ProcedureReturn kandidat : EndIf
  Next
  ProcedureReturn basis + " (" + Hex(Random($FFFFFF)) + ")" + endung
EndProcedure

; --- Journal (DeepSeek-Befund 3): JSON, atomar neu geschrieben, nur unsere Zwischennamen mit Identität ------------
Procedure JournalSchreiben()
  Protected json = CreateJSON(#PB_Any), obj, arr, e, tmp.s
  If json = 0 Or AuftragJournalDatei = "" : ProcedureReturn : EndIf
  obj = SetJSONObject(JSONValue(json))
  SetJSONInteger(AddJSONMember(obj, "Instanz"), SysGetpid())
  arr = SetJSONArray(AddJSONMember(obj, "Dateien"))
  ForEach JournalOffen()
    e = SetJSONObject(AddJSONElement(arr))
    SetJSONString(AddJSONMember(e, "Pfad"), MapKey(JournalOffen()))
    SetJSONString(AddJSONMember(e, "Id"), JournalOffen())
  Next
  ForEach JournalAlt()
    e = SetJSONObject(AddJSONElement(arr))
    SetJSONString(AddJSONMember(e, "Pfad"), MapKey(JournalAlt()))
    SetJSONString(AddJSONMember(e, "Id"), JournalAlt())
  Next
  tmp = AuftragJournalDatei + ".tmp"
  JournalUngeschrieben = Bool(SaveJSON(json, tmp) = 0 Or RenameFile(tmp, AuftragJournalDatei) = 0)      ; misslungen: später noch einmal
  If JournalUngeschrieben And FileSize(tmp) >= 0 : DeleteFile(tmp) : EndIf
  FreeJSON(json)
EndProcedure

Procedure JournalEintragenStand(pfad.s, *st.SysStat)
  LockMutex(JournalMutex)
  JournalOffen(pfad) = Str(*st\Dev) + ":" + Str(*st\Ino)
  JournalSchreiben()
  UnlockMutex(JournalMutex)
EndProcedure

Procedure JournalEintragen(pfad.s, fd.i)
  Protected st.SysStat
  SysFstat(fd, @st) : JournalEintragenStand(pfad, @st)
EndProcedure

Procedure JournalEintragenPfad(pfad.s)
  Protected st.SysStat
  If SysInfo(pfad, @st) : JournalEintragenStand(pfad, @st) : EndIf
EndProcedure

; Austragen schreibt die Datei NICHT sofort: Wird ausgetragen, gibt es die Zwischendatei unter diesem Namen nicht mehr
; (gelöscht oder umbenannt). Ein veralteter Eintrag ist deshalb harmlos – die Startbereinigung löscht nur, was unter dem
; Zwischennamen mit derselben Identität noch da ist. Geschrieben wird beim nächsten Eintragen und am Auftragsende.
; Gemessen 20.12.2026: 3000 kleine Dateien 1,9 s → (ohne jedes Journal 1,0 s); das Journal schrieb je Datei zweimal.
Procedure JournalAustragen(pfad.s)
  LockMutex(JournalMutex)
  If FindMapElement(JournalOffen(), pfad) : DeleteMapElement(JournalOffen(), pfad) : EndIf
  JournalUngeschrieben = #True
  UnlockMutex(JournalMutex)
EndProcedure

; Die Zwischendatei löschen und austragen. Geht das Löschen nicht, etwa weil das Laufwerk gerade abgezogen wurde (ausprobiert 22.12.2026),
; bleibt der Eintrag stehen, und der Rest verschwindet, sobald das Laufwerk wieder da ist.
Procedure JournalWegwerfen(pfad.s)
  Protected id.s, st.SysStat
  LockMutex(JournalMutex) : If FindMapElement(JournalOffen(), pfad) : id = JournalOffen() : EndIf : UnlockMutex(JournalMutex)
  If SysInfo(pfad, @st) And (id = "" Or Str(st\Ino) = StringField(id, 2, ":")) And SysUnlink(pfad) = 0 : JournalAustragen(pfad) : ProcedureReturn : EndIf
  LockMutex(JournalMutex)
  If FindMapElement(JournalOffen(), pfad)
    id = JournalOffen() : DeleteMapElement(JournalOffen(), pfad)
    If SysInfo(pfad, @st) Or Not SysInfo(PfadEltern(pfad), @st) Or Str(st\Dev) <> StringField(id, 1, ":")
      JournalAlt(pfad) = id + ":" + Str(Date())
    EndIf
    JournalUngeschrieben = #True
  EndIf
  UnlockMutex(JournalMutex)
EndProcedure

Procedure JournalAbschliessen()
  LockMutex(JournalMutex)
  If JournalUngeschrieben : JournalSchreiben() : EndIf
  UnlockMutex(JournalMutex)
EndProcedure

; Beim Start (Einzelinstanz gesichert): Reste früherer Läufe löschen, nur wenn Name-Merkmal und Identität passen.
; Ein Wechsellaufwerk bekommt beim Anstecken oft eine andere Gerätenummer (gemessen 22.12.2026), die Inode bleibt. Darum zählt nur sie; der
; Name selbst enthält 62 zufällige Bit. Ist das Laufwerk gerade nicht da, bleibt der Eintrag in JournalAlt und im Journal stehen und wird
; beim nächsten Start und vor jedem Auftrag wieder versucht.
Procedure JournalLaden(datei.s)
  Protected json, arr, i, e
  AuftragJournalDatei = datei
  LockMutex(JournalMutex)
  ClearMap(JournalOffen()) : ClearMap(JournalAlt())
  json = LoadJSON(#PB_Any, datei)
  If json
    If JSONType(JSONValue(json)) = #PB_JSON_Object
      arr = GetJSONMember(JSONValue(json), "Dateien")
      If arr And JSONType(arr) = #PB_JSON_Array
        For i = 0 To JSONArraySize(arr) - 1
          e = GetJSONElement(arr, i)
          If JSONType(e) = #PB_JSON_Object And GetJSONMember(e, "Pfad") And GetJSONMember(e, "Id")
            If JSONType(GetJSONMember(e, "Pfad")) = #PB_JSON_String And JSONType(GetJSONMember(e, "Id")) = #PB_JSON_String
              If StartsWith(GetFilePart(GetJSONString(GetJSONMember(e, "Pfad"))), #SYS_TMP_PRAEFIX$)
                JournalAlt(GetJSONString(GetJSONMember(e, "Pfad"))) = GetJSONString(GetJSONMember(e, "Id"))
                If CountString(JournalAlt(), ":") < 2 : JournalAlt() + ":" + Str(Date()) : EndIf      ; seit wann er wartet
              EndIf
            EndIf
          EndIf
        Next
      EndIf
    EndIf
    FreeJSON(json)
  EndIf
  JournalSchreiben()
  UnlockMutex(JournalMutex)
EndProcedure

; Versucht die alten Einträge. Kann an einem hängenden Laufwerk stehen bleiben: nicht im Hauptthread rufen. Rückgabe: gelöschte Reste.
; ordner: nur Reste unter diesem Ordner – sonst hielte ein hängendes Netzlaufwerk jeden Auftrag auf.
Procedure.i JournalNachholen(ordner.s = "")
  Protected NewMap m.s(), pfad.s, st.SysStat, n, weg, geaendert
  LockMutex(JournalMutex) : CopyMap(JournalAlt(), m()) : UnlockMutex(JournalMutex)
  ForEach m()
    pfad = MapKey(m()) : weg = #True
    If ordner <> "" And Not StartsWith(pfad, RTrim(ordner, "/") + "/") : Continue : EndIf
    If SysInfo(pfad, @st)
      If SysTyp(@st) = #SYS_S_IFREG And Str(st\Ino) = StringField(m(), 2, ":")
        If SysUnlink(pfad) = 0 : n + 1 : Else : weg = #False : EndIf
      EndIf
    ElseIf SysErrno() <> #SYS_ENOENT Or Not SysInfo(PfadEltern(pfad), @st) Or Str(st\Dev) <> StringField(m(), 1, ":")
      weg = Bool(Date() - Val(StringField(m(), 3, ":")) > #Journal_Frist)      ; Laufwerk ab, nicht lesbar oder nur sein leerer Einhängeordner da: später wieder
    EndIf
    If weg
      LockMutex(JournalMutex) : If FindMapElement(JournalAlt(), pfad) : DeleteMapElement(JournalAlt(), pfad) : geaendert = #True : EndIf : UnlockMutex(JournalMutex)
    EndIf
  Next
  If geaendert : LockMutex(JournalMutex) : JournalSchreiben() : UnlockMutex(JournalMutex) : EndIf
  ProcedureReturn n
EndProcedure

Procedure.i JournalAufraeumen(datei.s)
  JournalLaden(datei)
  ProcedureReturn JournalNachholen()
EndProcedure

; --- Fragen an den Hauptthread ---------------------------------------------------------------------------------------
Procedure.i AuftragFragen(*a.Auftrag, *f.Frage)
  If *f\Art = #F_Konflikt And *a\Regel <> #A_Offen
    If *a\Regel <> #A_Ersetzen Or *f\ErsetzenErlaubt : ProcedureReturn *a\Regel : EndIf
  EndIf
  *f\Antwort = #A_Offen
  If AuftragFrageHandler
    *f\Antwort = AuftragFrageHandler(*a, *f)
  ElseIf AuftragFenster >= 0
    Protected offen
    LockMutex(AuftragMutex) : *a\Frage = *f : *a\FrageOffen = #False : UnlockMutex(AuftragMutex)
    PostEvent(#Ereignis_AuftragFrage, AuftragFenster, 0, 0, *a)
    Repeat
      If TrySemaphore(*a\Sem) : Break : EndIf
      If *a\Abbrechen                                        ; Frage zurückziehen, solange noch kein Dialog sie benutzt
        LockMutex(AuftragMutex)
        offen = *a\FrageOffen : If Not offen : *a\Frage = 0 : EndIf
        UnlockMutex(AuftragMutex)
        If Not offen : *f\Antwort = #A_Abbrechen : Break : EndIf
      EndIf
      Delay(50)
    ForEver
  Else
    *f\Antwort = #A_Abbrechen
  EndIf
  If *f\Art = #F_Konflikt And *f\Antwort = #A_Ersetzen And Not *f\ErsetzenErlaubt
    AuftragProblem(*a, "Ersetzen nicht möglich (Ordner und Datei ersetzen sich nicht) – übersprungen: " + *f\Ziel)
    *f\Antwort = #A_Ueberspringen
    *f\FuerAlle = #False
  EndIf
  If *f\Antwort = #A_Abbrechen : *a\Abbrechen = #True : EndIf
  If *f\Art = #F_Konflikt And *f\FuerAlle And *f\Antwort <> #A_Abbrechen : *a\Regel = *f\Antwort : EndIf
  ProcedureReturn *f\Antwort
EndProcedure

; Fehler bei einem Schritt: fragt Wiederholen/Überspringen/Auftrag abbrechen. Rückgabe #True = wiederholen.
; Ohne Antwort (Tests ohne Fehlerbehandlung) gilt Überspringen; der Fehler bleibt als Problem sichtbar.
Procedure.i AuftragFehlerFragen(*a.Auftrag, text.s, wiederholbar.i = #True)
  Protected f.Frage, antwort
  f\Art = #F_Fehler : f\Text = text : f\Wiederholbar = wiederholbar
  antwort = AuftragFragen(*a, @f)
  If antwort = #A_Wiederholen And wiederholbar : ProcedureReturn #True : EndIf
  If antwort <> #A_Abbrechen : AuftragProblem(*a, text) : EndIf
  ProcedureReturn #False
EndProcedure

Procedure AuftragKonfliktFuellen(*f.Frage, quelle.s, ziel.s)
  Protected q.SysStat, z.SysStat
  *f\Art = #F_Konflikt
  *f\Quelle = quelle : *f\Ziel = ziel
  SysInfo(quelle, @q) : SysInfo(ziel, @z)
  *f\QOrdner = Bool(SysTyp(@q) = #SYS_S_IFDIR) : *f\ZOrdner = Bool(SysTyp(@z) = #SYS_S_IFDIR)
  *f\QGroesse = q\Groesse : *f\ZGroesse = z\Groesse
  *f\QDatum = SysOrtszeit(q\MSek) : *f\ZDatum = SysOrtszeit(z\MSek)
  ; Datei↔Datei: Überschreiben · Ordner↔Ordner: Zusammenführen · gemischt: weder noch
  *f\ErsetzenErlaubt = Bool(*f\QOrdner = *f\ZOrdner)
EndProcedure

; --- Vorprüfung ------------------------------------------------------------------------------------------------------
Procedure AuftragZaehlen(*a.Auftrag, pfad.s)
  Protected st.SysStat, verz, name.s
  If Not SysInfo(pfad, @st) : ProcedureReturn : EndIf
  If SysTyp(@st) = #SYS_S_IFDIR
    verz = ExamineDirectory(#PB_Any, pfad, "*")
    If verz
      While NextDirectoryEntry(verz) And Not *a\Abbrechen
        name = DirectoryEntryName(verz)
        If name <> "." And name <> ".." : AuftragZaehlen(*a, AuftragVerbinden(pfad, name)) : EndIf
      Wend
      FinishDirectory(verz)
    EndIf
  Else
    *a\DateienGesamt + 1
    If SysTyp(@st) = #SYS_S_IFREG : *a\BytesGesamt + st\Groesse : EndIf
  EndIf
EndProcedure

; #True, wenn ziel gleich quelle ist oder darin liegt (Pfad UND Geräte/Inode der Vorfahren – fängt Symlink-Wege)
Procedure.i AuftragZielInQuelle(quelle.s, ziel.s)
  Protected q.SysStat, z.SysStat, p.s = AuftragNorm(ziel), qn.s = AuftragNorm(quelle)
  If p = qn Or StartsWith(p, qn + "/") : ProcedureReturn #True : EndIf
  If Not SysInfo(quelle, @q) Or SysTyp(@q) <> #SYS_S_IFDIR : ProcedureReturn #False : EndIf
  ; aufgelöste Pfade (Ziel kann über einen Symlink in die Quelle führen – Befund Sonnet-Tests)
  Protected eq.s = SysEchterPfad(quelle), ez.s = SysEchterPfad(ziel)
  If eq <> "" And ez <> "" And (ez = eq Or StartsWith(ez, eq + "/")) : ProcedureReturn #True : EndIf
  p = ez
  Repeat
    If SysInfo(p, @z) And z\Dev = q\Dev And z\Ino = q\Ino : ProcedureReturn #True : EndIf
    If p = "/" Or p = "" : Break : EndIf
    p = PfadEltern(p)
  ForEver
  ProcedureReturn #False
EndProcedure

; --- Datei kopieren (sicherer Kern) ----------------------------------------------------------------------------------
; Rückgabe: #True veröffentlicht (bei verschieben: Quelle gelöscht), #False übersprungen/Fehler/Abbruch.
; Eine Antwort gilt nur für die Fassung, die beim Fragen da war (DeepSeek 22.12.2026): Rückfragen können lange offen stehen. Darum
; den Stand VOR der Frage merken und danach vergleichen.
Procedure.i AuftragNochDa(pfad.s, *soll.SysStat)
  Protected i.SysStat
  If Not SysInfo(pfad, @i) Or i\Ino <> *soll\Ino Or i\Dev <> *soll\Dev : ProcedureReturn #False : EndIf
  ProcedureReturn Bool(i\Groesse = *soll\Groesse And i\MSek = *soll\MSek And i\MNano = *soll\MNano And i\CSek = *soll\CSek And i\CNano = *soll\CNano)
EndProcedure

; Wirklich nicht da? „Zugriff verweigert“ oder ein Lesefehler ist KEIN Beweis dafür (DeepSeek 22.12.2026)
Procedure.i AuftragFehlt(pfad.s)
  Protected i.SysStat
  If SysInfo(pfad, @i) : ProcedureReturn #False : EndIf
  ProcedureReturn Bool(SysErrno() = #SYS_ENOENT)
EndProcedure

Procedure.i AuftragInKorb(pfad.s, *ort.String = 0)
  Protected ok
  If AuftragTestKorb
    AuftragTestOrt = "" : ok = AuftragTestKorb(pfad) : If *ort : *ort\s = AuftragTestOrt : EndIf
    ProcedureReturn ok
  EndIf
  ProcedureReturn SysInKorb(pfad, *ort)
EndProcedure

; Woran ein Eintrag im Papierkorb wiedererkannt wird. Die Nummer allein genügt nicht: Linux vergibt die einer endgültig gelöschten Datei
; sofort wieder. Darum zählt die Erstellungszeit mit, bei Dateien auch Größe und Änderungszeit.
Procedure.s KorbKennung(*st.SysStat)
  Protected t.s = Str(*st\Dev) + ":" + Str(*st\Ino) + ":" + Str(SysTyp(*st)) + ":" + Str(*st\BSek)
  If SysTyp(*st) = #SYS_S_IFREG : t + ":" + Str(*st\Groesse) + ":" + Str(*st\MSek) + ":" + Str(*st\MNano) : EndIf
  ProcedureReturn t
EndProcedure

; Für „Rückgängig“ merken, wenn sicher ist, wo der Eintrag liegt. Sonst fehlt er dort nur; gelöscht ist er wie gewünscht.
Procedure AuftragKorbMerken(*a.Auftrag, von.s, ort.s, *vorher.SysStat)
  Protected st.SysStat
  If ort = "" Or Not SysInfo(ort, @st) Or SysTyp(@st) <> SysTyp(*vorher) : ProcedureReturn : EndIf
  If SysTyp(@st) = #SYS_S_IFREG And (st\Groesse <> *vorher\Groesse Or st\MSek <> *vorher\MSek) : ProcedureReturn : EndIf
  LastElement(*a\Korb()) : AddElement(*a\Korb())
  *a\Korb()\Ort = ort : *a\Korb()\Kennung = KorbKennung(@st) : *a\Korb()\Von = von
EndProcedure

; Rückwärts: Was zuletzt gelöscht wurde, kommt zuerst zurück (erst der Ordner, dann die vorher einzeln daraus gelöschte Datei).
; Überschreibt nie; was nicht geht, bleibt im Papierkorb.
Procedure AuftragAusKorb(*a.Auftrag)
  Protected st.SysStat, e, da, grund.s
  *a\DateienGesamt = ListSize(*a\Korb())
  da = LastElement(*a\Korb())
  While da
    If *a\Abbrechen : Break : EndIf
    AuftragAktuell(*a, *a\Korb()\Von) : grund = ""
    If Not SysInfo(*a\Korb()\Ort, @st) Or KorbKennung(@st) <> *a\Korb()\Kennung
      grund = "Nicht mehr im Papierkorb"
    ElseIf Not SysInfo(PfadEltern(*a\Korb()\Von), @st)
      grund = "Den Ordner gibt es nicht mehr, bleibt im Papierkorb"
    Else
      e = SysAusKorb(*a\Korb()\Ort, *a\Korb()\Von)
      If e = #SYS_EEXIST : grund = "Dort liegt schon etwas mit diesem Namen, bleibt im Papierkorb"
      ElseIf e : grund = SysFehlerText(e) + ", bleibt im Papierkorb" : EndIf
    EndIf
    If grund = "" : *a\DateienFertig + 1 : Else : AuftragProblem(*a, grund + ": " + *a\Korb()\Von) : EndIf
    AuftragMelden(*a)
    da = PreviousElement(*a\Korb())
  Wend
EndProcedure

; Abgleich: ziel ist noch das freigegebene. Alte Fassung in den Papierkorb, dann die fertige neue an ihren Platz. Rückgabe: Fehlernummer, 0 = gut, -1 = gelassen
Procedure.i AuftragErsetzenMitKorb(*a.Auftrag, tmp.s, ziel.s, *soll.SysStat)
  Protected f.Frage, e
  If AuftragInKorb(ziel)
    e = SysUmbenennenOhneUeberschreiben(tmp, ziel)
    If e : AuftragProblem(*a, "Die alte Fassung liegt im Papierkorb, die neue ließ sich nicht ablegen (" + SysFehlerText(e) + "): " + ziel) : ProcedureReturn -1 : EndIf
    ProcedureReturn 0
  EndIf
  If *a\OhneKorb = 0
    f\Art = #F_OhneKorb
    f\Text = "Auf diesem Laufwerk gibt es keinen Papierkorb (z. B. Netzlaufwerk oder USB-Stick). Ältere Dateien dort endgültig durch die neuen ersetzen?" + #LF$ + #LF$ + "Als Erstes: " + ziel
    *a\OhneKorb = IIfI(Bool(AuftragFragen(*a, @f) = #A_Ja), 1, 2)
  EndIf
  If *a\OhneKorb = 1 And Not *a\Abbrechen
    If AuftragNochDa(ziel, *soll) : ProcedureReturn SysUmbenennenErsetzen(tmp, ziel) : EndIf
    AuftragProblem(*a, "Am Ziel inzwischen verändert – nicht ersetzt: " + ziel) : ProcedureReturn -1
  EndIf
  If Not *a\Abbrechen : AuftragProblem(*a, "Nicht ersetzt (kein Papierkorb auf diesem Laufwerk): " + ziel) : EndIf
  ProcedureReturn -1
EndProcedure

Procedure.i AuftragDateiKopieren(*a.Auftrag, quelle.s, zielOrdner.s, name.s, verschieben.i)
  Protected q.SysStat, q2.SysStat, z.SysStat, zg.SysStat, tmp.s, ziel.s, fdq, fdz, *puffer, n, gelesen.q
  Protected crcA.s, crcB.s, fp, e, antwort, f.Frage, freigabe = #False, blind, linkZiel.s, zo.SysStat, geklont
  ziel = AuftragVerbinden(zielOrdner, name)
  AuftragAktuell(*a, quelle)
  If Not SysInfo(quelle, @q)
    AuftragProblem(*a, "Quelle verschwunden: " + quelle) : ProcedureReturn #False
  EndIf
  ; Pipe, Socket, Gerät: Das Öffnen einer Pipe wartet endlos auf einen Schreiber, der Auftrag hinge unabbrechbar
  ; (DeepSeek 20.12.2026). Nur normale Dateien und Links werden kopiert.
  If SysTyp(@q) <> #SYS_S_IFREG And SysTyp(@q) <> #SYS_S_IFLNK
    AuftragProblem(*a, "Sonderdatei übersprungen (Pipe, Socket oder Gerät): " + quelle)
    *a\DateienFertig + 1
    ProcedureReturn #False
  EndIf
  ; Vorab fragen, wenn das Ziel schon existiert (spart das Kopieren beim Überspringen)
  If SysInfo(ziel, @z)
    AuftragKonfliktFuellen(@f, quelle, ziel)
    antwort = AuftragFragen(*a, @f)
    Select antwort
      Case #A_Ueberspringen : *a\Uebersprungen + 1 : *a\DateienFertig + 1 : *a\BytesFertig + q\Groesse : ProcedureReturn #False
      Case #A_Abbrechen : ProcedureReturn #False
      Case #A_Beide : name = AuftragFreierName(zielOrdner, name) : ziel = AuftragVerbinden(zielOrdner, name)
      Case #A_Ersetzen
        If Not f\ErsetzenErlaubt : AuftragProblem(*a, "Ordner kann nicht durch Datei ersetzt werden: " + ziel) : ProcedureReturn #False : EndIf
        freigabe = #True : CopyStructure(@z, @zg, SysStat)
    EndSelect
  EndIf
  tmp = AuftragVerbinden(zielOrdner, SysZwischenName())

  ; Dasselbe Laufwerk: Sofort-Kopie, 1 GB in 3 ms statt 2,7 s, und sie braucht keinen Platz (gemessen 22.12.2026). Sie entsteht ganz oder gar
  ; nicht und nie über etwas Vorhandenem, darum ohne Umweg gleich unter dem richtigen Namen. Beim Ersetzen über die Zwischendatei.
  ; Geht sie nicht, folgt der gewöhnliche Weg. Verschieben prüft Prüfsummen und kommt hier nur in Sonderfällen vorbei: nie so.
  If SysTyp(@q) = #SYS_S_IFREG And Not verschieben And Not AuftragOhneKlon And SysInfo(zielOrdner, @zo) And zo\Dev = q\Dev
    If Not freigabe
      If SysKlonen(quelle, ziel, @q, #True)
        *a\DateienFertig + 1 : *a\BytesFertig + q\Groesse
        AuftragMelden(*a)
        ProcedureReturn #True
      EndIf
    ElseIf SysKlonen(quelle, tmp, @q, #False)
      geklont = #True
      If q\Flags & #SYS_SCHUTZ : SysSchutzLoesen(tmp, @q) : EndIf
      JournalEintragenPfad(tmp)
      *a\BytesFertig + q\Groesse
    EndIf
  EndIf

  If geklont
    ; fertig, unten veröffentlichen
  ElseIf SysTyp(@q) = #SYS_S_IFLNK
    ; Symlink bleibt Symlink
    linkZiel = SysLinkZiel(quelle)
    If SysSymlink(linkZiel, tmp) <> 0
      AuftragProblem(*a, "Link nicht anlegbar (" + SysFehlerText(SysErrno()) + "): " + ziel) : ProcedureReturn #False
    EndIf
  Else
    fdq = SysOeffnenLesen(quelle)
    If fdq < 0
      If AuftragFehlerFragen(*a, "Nicht lesbar (" + SysFehlerText(SysErrno()) + "): " + quelle) : ProcedureReturn AuftragDateiKopieren(*a, quelle, zielOrdner, name, verschieben) : EndIf
      ProcedureReturn #False
    EndIf
    fdz = SysAnlegenExklusiv(tmp, $180)          ; 0600, Rechte kommen danach per copyfile
    If fdz < 0
      e = SysErrno() : SysClose(fdq)
      If AuftragFehlerFragen(*a, "Ziel nicht beschreibbar (" + SysFehlerText(e) + "): " + zielOrdner) : ProcedureReturn AuftragDateiKopieren(*a, quelle, zielOrdner, name, verschieben) : EndIf
      ProcedureReturn #False
    EndIf
    JournalEintragen(tmp, fdz)
    *puffer = AllocateMemory(#Block, #PB_Memory_NoClear)
    fp = StartFingerprint(#PB_Any, #PB_Cipher_CRC32)
    e = 0
    Repeat
      If *a\Abbrechen : Break : EndIf
      n = SysRead(fdq, *puffer, #Block)
      If n < 0 : e = SysErrno() : Break : EndIf
      If n = 0 : Break : EndIf
      If Not SysAllesSchreiben(fdz, *puffer, n) : e = SysErrno() : Break : EndIf
      AddFingerprintBuffer(fp, *puffer, n)
      gelesen + n
      *a\BytesFertig + n
      AuftragMelden(*a)
      If AuftragSchonend : Delay(2) : EndIf
    ForEver
    crcA = FinishFingerprint(fp)
    If e = 0 And Not *a\Abbrechen And SysFsync(fdz) <> 0 : e = SysErrno() : EndIf
    SysClose(fdz) : SysClose(fdq)
    If e Or *a\Abbrechen
      JournalWegwerfen(tmp) : FreeMemory(*puffer)
      *a\BytesFertig - gelesen
      If e And Not *a\Abbrechen
        If AuftragFehlerFragen(*a, SysFehlerText(e) + ": " + ziel) : ProcedureReturn AuftragDateiKopieren(*a, quelle, zielOrdner, name, verschieben) : EndIf
      EndIf
      ProcedureReturn #False
    EndIf
    ; Quelle während des Kopierens verändert? (Größe, Inode, Änderungszeit) → nicht veröffentlichen
    If Not SysInfo(quelle, @q2) Or q2\Ino <> q\Ino Or q2\Groesse <> q\Groesse Or q2\MSek <> q\MSek Or q2\MNano <> q\MNano Or gelesen <> q\Groesse
      JournalWegwerfen(tmp) : FreeMemory(*puffer)
      AuftragProblem(*a, "Quelle hat sich während des Kopierens geändert – nicht übernommen: " + quelle)
      ProcedureReturn #False
    EndIf
    ; Beim Verschieben: geschriebene Bytes zurücklesen und Prüfsumme vergleichen (DeepSeek-Befund 2)
    If verschieben
      fdz = SysOeffnenLesen(tmp)
      fp = StartFingerprint(#PB_Any, #PB_Cipher_CRC32)
      Repeat
        n = SysRead(fdz, *puffer, #Block)
        If n <= 0 : Break : EndIf
        AddFingerprintBuffer(fp, *puffer, n)
      ForEver
      crcB = FinishFingerprint(fp)
      SysClose(fdz)
      If crcA <> crcB
        JournalWegwerfen(tmp) : FreeMemory(*puffer)
        AuftragProblem(*a, "Prüfsumme weicht ab – Quelle bleibt erhalten: " + quelle)
        ProcedureReturn #False
      EndIf
    EndIf
    FreeMemory(*puffer)
    SysMetadatenVorab(quelle, tmp, @q)
  EndIf

  ; Veröffentlichen
  Repeat
    If freigabe
      ; Ersetzen nur, wenn das Ziel noch das freigegebene ist
      If AuftragNochDa(ziel, @zg)
        If *a\ErsetztInKorb : e = AuftragErsetzenMitKorb(*a, tmp, ziel, @zg) : Else : e = SysUmbenennenErsetzen(tmp, ziel) : EndIf
      ElseIf *a\ErsetztInKorb
        AuftragProblem(*a, "Am Ziel inzwischen verändert – nicht ersetzt: " + ziel) : e = -1
      Else
        e = SysUmbenennenOhneUeberschreiben(tmp, ziel)
      EndIf
      If e = -1 : JournalWegwerfen(tmp) : ProcedureReturn #False : EndIf
    Else
      e = SysUmbenennenOhneUeberschreiben(tmp, ziel)
    EndIf
    If e = 0 : Break : EndIf
    If e <> #SYS_EEXIST
      JournalWegwerfen(tmp)
      AuftragProblem(*a, SysFehlerText(e) + ": " + ziel) : ProcedureReturn #False
    EndIf
    ; Ziel ist (neu) da → erneut fragen; die Antwort gilt nur für die Fassung von jetzt
    freigabe = #False
    If Not SysInfo(ziel, @zg)                               ; eben noch da, jetzt weg: gleich noch einmal, aber nicht endlos
      blind + 1 : If blind < 20 And Not *a\Abbrechen : Delay(5) : Continue : EndIf
      JournalWegwerfen(tmp) : AuftragProblem(*a, "Ziel nicht lesbar: " + ziel) : ProcedureReturn #False
    EndIf
    AuftragKonfliktFuellen(@f, quelle, ziel)
    antwort = AuftragFragen(*a, @f)
    Select antwort
      Case #A_Ersetzen
        If Not f\ErsetzenErlaubt
          JournalWegwerfen(tmp) : AuftragProblem(*a, "Nicht ersetzbar: " + ziel) : ProcedureReturn #False
        EndIf
        freigabe = #True
      Case #A_Beide
        name = AuftragFreierName(zielOrdner, name) : ziel = AuftragVerbinden(zielOrdner, name)
      Default
        JournalWegwerfen(tmp)
        If antwort = #A_Ueberspringen : *a\Uebersprungen + 1 : EndIf
        ProcedureReturn #False
    EndSelect
  ForEver
  JournalAustragen(tmp)
  If SysTyp(@q) = #SYS_S_IFREG : SysSchutzNachziehen(quelle, ziel, @q) : EndIf
  *a\DateienFertig + 1
  If verschieben
    ; Quelle nur löschen, wenn sie noch dieselbe ist wie beim Kopieren: Seit der ersten Prüfung liefen Prüfsumme,
    ; Veröffentlichen und vielleicht eine Konfliktfrage (DeepSeek 20.12.2026). Sonst ginge eine Änderung verloren.
    If AuftragTestVorLoeschen : AuftragTestVorLoeschen(quelle) : EndIf
    If Not SysInfo(quelle, @q2) Or q2\Ino <> q\Ino Or q2\Groesse <> q\Groesse Or q2\MSek <> q\MSek Or q2\MNano <> q\MNano
      AuftragProblem(*a, "Kopiert, aber die Quelle wurde inzwischen verändert – sie bleibt erhalten: " + quelle)
    ElseIf SysUnlink(quelle) <> 0
      AuftragProblem(*a, "Kopiert, aber Quelle nicht löschbar (" + SysFehlerText(SysErrno()) + "): " + quelle)
    EndIf
  EndIf
  AuftragMelden(*a)
  ProcedureReturn #True
EndProcedure

; --- Element (Datei/Ordner/Link) kopieren oder verschieben -----------------------------------------------------------
Declare.i AuftragElement(*a.Auftrag, quelle.s, zielOrdner.s, name.s, verschieben.i)

Procedure.i AuftragOrdner(*a.Auftrag, quelle.s, zielOrdner.s, name.s, verschieben.i)
  Protected ziel.s, z.SysStat, f.Frage, antwort, verz, alles.i = #True, kind.s, neu.i = #False, da
  Protected NewList kinder.s()
  ziel = AuftragVerbinden(zielOrdner, name)
  If SysInfo(ziel, @z)
    da = #True
    ; Ziel existiert: Ordner → „Zusammenführen“ anbieten, Datei → nur Beide behalten/Überspringen
    AuftragKonfliktFuellen(@f, quelle, ziel)
    antwort = AuftragFragen(*a, @f)
    Select antwort
      Case #A_Ersetzen                       ; = Zusammenführen (nur Ordner↔Ordner erlaubt)
        If SysTyp(@z) <> #SYS_S_IFDIR : ProcedureReturn #False : EndIf
      Case #A_Beide
        name = AuftragFreierName(zielOrdner, name, #True) : ziel = AuftragVerbinden(zielOrdner, name) : da = #False
      Default
        If antwort = #A_Ueberspringen : *a\Uebersprungen + 1 : EndIf
        ProcedureReturn #False
    EndSelect
  EndIf
  ; Erst lesen, dann anlegen: Von einem gesperrten Ordner bleibt am Ziel keine leere Hülle
  verz = ExamineDirectory(#PB_Any, quelle, "*")
  If verz = 0 : AuftragProblem(*a, "Ordner nicht lesbar: " + quelle) : ProcedureReturn #False : EndIf
  While NextDirectoryEntry(verz)
    kind = DirectoryEntryName(verz)
    If kind <> "." And kind <> ".." : AddElement(kinder()) : kinder() = kind : EndIf
  Wend
  FinishDirectory(verz)
  If AuftragTestVorAnlegen : AuftragTestVorAnlegen(ziel) : EndIf
  If SysInfo(ziel, @z)
    ; Inzwischen steht dort etwas Neues, oder aus dem Ordner wurde ein Link: neu fragen, nie ungesehen hineinschreiben (DeepSeek 22.12.2026)
    If Not da Or SysTyp(@z) <> #SYS_S_IFDIR : ProcedureReturn AuftragOrdner(*a, quelle, zielOrdner, name, verschieben) : EndIf
  Else
    If SysMkdir(ziel, $1C0) <> 0                               ; 0700, Rechte danach per copyfile
      If SysErrno() = #SYS_EEXIST : ProcedureReturn AuftragOrdner(*a, quelle, zielOrdner, name, verschieben) : EndIf
      AuftragProblem(*a, "Ordner nicht anlegbar (" + SysFehlerText(SysErrno()) + "): " + ziel) : ProcedureReturn #False
    EndIf
    neu = #True
  EndIf
  ForEach kinder()
    If *a\Abbrechen : alles = #False : Break : EndIf
    If Not AuftragElement(*a, AuftragVerbinden(quelle, kinder()), ziel, kinder(), verschieben) : alles = #False : EndIf
  Next
  If neu : SysCopyfile(quelle, ziel, 0, #SYS_COPYFILE_METADATA) : EndIf
  If verschieben And alles And Not *a\Abbrechen
    If SysRmdir(quelle) <> 0 : alles = #False : AuftragProblem(*a, "Inhalt verschoben, aber der alte Ordner ließ sich nicht entfernen (" + SysFehlerText(SysErrno()) + "): " + quelle) : EndIf
  EndIf
  ProcedureReturn alles
EndProcedure

Procedure.i AuftragElement(*a.Auftrag, quelle.s, zielOrdner.s, name.s, verschieben.i)
  Protected q.SysStat, zo.SysStat, z.SysStat, ziel.s = AuftragVerbinden(zielOrdner, name), e, f.Frage, antwort
  Protected vorher.i
  If *a\Abbrechen : ProcedureReturn #False : EndIf
  If Not SysInfo(quelle, @q) : AuftragProblem(*a, "Quelle verschwunden: " + quelle) : ProcedureReturn #False : EndIf
  ; Schneller Weg beim Verschieben auf demselben Laufwerk: ein rename, nie überschreibend
  ; Anderes Laufwerk: wie im Original nur kopieren, die Quelle bleibt (Mike 20.12.2026, Entscheidung 1)
  If verschieben And SysInfo(zielOrdner, @zo) And zo\Dev <> q\Dev
    verschieben = #False
    *a\KopiertStattVerschoben = #True
  EndIf
  If verschieben And SysInfo(zielOrdner, @zo) And zo\Dev = q\Dev
    e = SysUmbenennenOhneUeberschreiben(quelle, ziel)
    If e = 0
      vorher = *a\DateienGesamt
      ; Fortschritt: ganzer Teilbaum ist erledigt
      If SysTyp(@q) = #SYS_S_IFDIR
        Protected zaehler.Auftrag
        AuftragZaehlen(@zaehler, ziel)
        *a\DateienFertig + zaehler\DateienGesamt : *a\BytesFertig + zaehler\BytesGesamt
      Else
        *a\DateienFertig + 1 : *a\BytesFertig + q\Groesse
      EndIf
      AuftragMelden(*a)
      ProcedureReturn #True
    EndIf
    If e = #SYS_EEXIST And SysTyp(@q) <> #SYS_S_IFDIR And SysInfo(ziel, @z) And SysTyp(@z) <> #SYS_S_IFDIR
      ; Datei-Konflikt auf demselben Laufwerk: fragen, dann atomar ersetzen bzw. unter freiem Namen
      AuftragKonfliktFuellen(@f, quelle, ziel)
      antwort = AuftragFragen(*a, @f)
      Select antwort
        Case #A_Ersetzen
          If Not AuftragNochDa(ziel, @z) : ProcedureReturn AuftragElement(*a, quelle, zielOrdner, name, verschieben) : EndIf      ; neue Fassung: neu fragen
          e = SysUmbenennenErsetzen(quelle, ziel)
          If e = 0 : *a\DateienFertig + 1 : *a\BytesFertig + q\Groesse : ProcedureReturn #True : EndIf
          AuftragProblem(*a, SysFehlerText(e) + ": " + ziel) : ProcedureReturn #False
        Case #A_Beide
          ProcedureReturn AuftragElement(*a, quelle, zielOrdner, AuftragFreierName(zielOrdner, name), verschieben)
        Default
          If antwort = #A_Ueberspringen : *a\Uebersprungen + 1 : *a\DateienFertig + 1 : *a\BytesFertig + q\Groesse : EndIf
          ProcedureReturn #False
      EndSelect
    EndIf
    ; Der Zielordner war nur ein Link auf ein anderes Laufwerk: auch dann nur kopieren, die Quelle bleibt
    If e = #SYS_EXDEV : verschieben = #False : *a\KopiertStattVerschoben = #True : EndIf
    ; sonst (Ordner zusammenführen, anderes Problem): normaler Weg
  EndIf
  If SysTyp(@q) = #SYS_S_IFDIR
    ProcedureReturn AuftragOrdner(*a, quelle, zielOrdner, name, verschieben)
  EndIf
  ProcedureReturn AuftragDateiKopieren(*a, quelle, zielOrdner, name, verschieben)
EndProcedure

; --- Löschen ohne Symlinks zu folgen ---------------------------------------------------------------------------------
Procedure.i AuftragLoeschenBaum(pfad.s)
  Protected st.SysStat, st2.SysStat, verz, name.s, ok = #True
  Protected NewList kinder.s()
  If Not SysInfo(pfad, @st) : ProcedureReturn #True : EndIf
  If SysTyp(@st) = #SYS_S_IFDIR
    verz = ExamineDirectory(#PB_Any, pfad, "*")
    If verz
      While NextDirectoryEntry(verz)
        name = DirectoryEntryName(verz)
        If name <> "." And name <> ".." : AddElement(kinder()) : kinder() = AuftragVerbinden(pfad, name) : EndIf
      Wend
      FinishDirectory(verz)
    EndIf
    ; Ist pfad noch derselbe Ordner wie eben geprüft? Wurde er inzwischen gegen einen Link getauscht, stammen die
    ; Kinder aus einem fremden Ordner → nichts löschen (verkleinert das Zeitfenster, DeepSeek 20.12.2026)
    If Not SysInfo(pfad, @st2) Or SysTyp(@st2) <> #SYS_S_IFDIR Or st2\Ino <> st\Ino Or st2\Dev <> st\Dev : ProcedureReturn #False : EndIf
    ForEach kinder()
      If Not AuftragLoeschenBaum(kinder()) : ok = #False : EndIf
    Next
    If SysRmdir(pfad) <> 0 : ok = #False : EndIf
  Else
    If SysUnlink(pfad) <> 0 : ok = #False : EndIf
  EndIf
  ProcedureReturn ok
EndProcedure

; --- Packen / Auspacken ----------------------------------------------------------------------------------------------
; *eigen: das gerade entstehende Archiv (Pfad und Geräte-/Inode-Kennung) – es wird nie in sich selbst gepackt.
Procedure AuftragPackenRek(*a.Auftrag, *z.ZipSchreiber, pfad.s, imPack.s, eigenPfad.s, *eigen.SysStat)
  Protected st.SysStat, verz, name.s, fd
  Protected NewList kinder.s()
  If *a\Abbrechen Or *z\Fehler Or *z\LeseFehler : ProcedureReturn : EndIf
  If Not SysInfo(pfad, @st) : AuftragProblem(*a, "Nicht gepackt (" + SysFehlerText(SysErrno()) + "): " + pfad) : ProcedureReturn : EndIf
  ; Liegt der Zielordner in einer Quelle, stünde das entstehende Archiv sonst in sich selbst (DeepSeek 20.12.2026).
  ; Nur genau diese eine Datei auslassen (Pfad oder Kennung) – nie nach dem Namensanfang filtern, sonst fehlten
  ; fremde Dateien mit ähnlichem Namen still im Archiv (DeepSeek-Nachprüfung).
  If AuftragNorm(pfad) = eigenPfad Or (*eigen\Ino <> 0 And st\Ino = *eigen\Ino And st\Dev = *eigen\Dev) : ProcedureReturn : EndIf
  Select SysTyp(@st)
    Case #SYS_S_IFDIR
      ZipOrdner(*z, imPack, st\Mode, st\MSek)
      verz = ExamineDirectory(#PB_Any, pfad, "*")
      If verz
        While NextDirectoryEntry(verz)
          name = DirectoryEntryName(verz)
          If name <> "." And name <> ".." : AddElement(kinder()) : kinder() = name : EndIf
        Wend
        FinishDirectory(verz)
      Else
        AuftragProblem(*a, "Inhalt nicht gepackt, Ordner nicht lesbar: " + pfad)
      EndIf
      ForEach kinder() : AuftragPackenRek(*a, *z, AuftragVerbinden(pfad, kinder()), imPack + "/" + kinder(), eigenPfad, *eigen) : Next
    Case #SYS_S_IFREG
      AuftragAktuell(*a, pfad)
      fd = SysOeffnenLesen(pfad)
      If fd < 0 Or SysFstat(fd, @st) <> 0 Or SysTyp(@st) <> #SYS_S_IFREG
        AuftragProblem(*a, "Nicht gepackt (" + SysFehlerText(SysErrno()) + "): " + pfad) : *a\BytesFertig + st\Groesse
      ElseIf Not ZipDatei(*z, imPack, fd, st\Groesse, st\Mode, st\MSek) And *z\LeseFehler And *z\Fehler = 0
        AuftragProblem(*a, "Nicht lesbar (" + SysFehlerText(*z\LeseFehler) + "): " + pfad)
        If st\Groesse <= #Zip_Block : *z\LeseFehler = 0 : EndIf        ; kleine Datei: noch nichts geschrieben, der Rest geht weiter
      EndIf
      If fd >= 0 : SysClose(fd) : EndIf
      *a\DateienFertig + 1
      AuftragMelden(*a)
    Case #SYS_S_IFLNK
      AuftragProblem(*a, "Link nicht gepackt (wird nicht verfolgt): " + pfad)
      *a\DateienFertig + 1
    Default
      AuftragProblem(*a, "Sonderdatei nicht gepackt (Pipe, Socket oder Gerät): " + pfad)
      *a\DateienFertig + 1
  EndSelect
EndProcedure

Procedure AuftragZipMelden(*a.Auftrag) : AuftragMelden(*a) : EndProcedure

Procedure AuftragPacken(*a.Auftrag)
  Protected tmp.s = AuftragVerbinden(*a\ZielOrdner, SysZwischenName()), *z.ZipSchreiber, ziel.s, e, f.Frage, fd, eigen.SysStat, ok, stand.SysStat, blind
  fd = SysAnlegenExklusiv(tmp, $1A4)               ; exklusiv: kein fremder Symlink, keine vorhandene Datei
  If fd < 0 : AuftragProblem(*a, "Zielordner nicht beschreibbar: " + *a\ZielOrdner) : ProcedureReturn : EndIf
  JournalEintragen(tmp, fd) : SysFstat(fd, @eigen)
  *z = ZipNeu(fd, *a\Stufe)
  If *z = 0 : SysClose(fd) : JournalWegwerfen(tmp) : AuftragProblem(*a, "Archiv nicht anlegbar") : ProcedureReturn : EndIf
  *z\Zaehler = @*a\BytesFertig : *z\Halt = @*a\Abbrechen : *z\Melden = @AuftragZipMelden() : *z\Wer = *a
  ForEach *a\Quellen()
    AuftragPackenRek(*a, *z, *a\Quellen(), PfadName(*a\Quellen()), AuftragNorm(tmp), @eigen)
    If *a\Abbrechen Or *z\Fehler Or *z\LeseFehler : Break : EndIf
  Next
  ; Ein halbes Archiv bekommt nie seinen richtigen Namen: volles Laufwerk, Lesefehler mitten in einer Datei, Abbruch
  ok = Bool(Not *a\Abbrechen And *z\LeseFehler = 0 And ListSize(*z\E()) > 0 And ZipFertig(*z))      ; gar nichts gepackt: kein leeres Archiv
  If ok And SysFsync(fd) <> 0 : ok = #False : *z\Fehler = MaxI(1, SysErrno()) : EndIf
  If SysClose(fd) <> 0 And ok : ok = #False : *z\Fehler = MaxI(1, SysErrno()) : EndIf
  If *z\Fehler : AuftragProblem(*a, "Archiv nicht fertig geworden, nichts bleibt zurück (" + SysFehlerText(*z\Fehler) + "): " + *a\ZielName) : EndIf
  ZipFrei(*z)
  If Not ok : JournalWegwerfen(tmp) : ProcedureReturn : EndIf
  ziel = AuftragVerbinden(*a\ZielOrdner, *a\ZielName)
  Repeat
    e = SysUmbenennenOhneUeberschreiben(tmp, ziel)
    If e = 0 : Break : EndIf
    If e = #SYS_EEXIST
      If Not SysInfo(ziel, @stand) : blind + 1 : If blind < 20 And Not *a\Abbrechen : Delay(5) : Continue : EndIf : EndIf
      AuftragKonfliktFuellen(@f, tmp, ziel)
      Select AuftragFragen(*a, @f)
        Case #A_Ersetzen
          If f\ErsetzenErlaubt And Not AuftragNochDa(ziel, @stand) : Continue : EndIf        ; neue Fassung: neu fragen
          If f\ErsetzenErlaubt : e = SysUmbenennenErsetzen(tmp, ziel) : If e = 0 : Break : EndIf : EndIf
        Case #A_Beide : *a\ZielName = AuftragFreierName(*a\ZielOrdner, *a\ZielName) : ziel = AuftragVerbinden(*a\ZielOrdner, *a\ZielName) : Continue
        Case #A_Ueberspringen : *a\Uebersprungen + 1 : e = 0 : JournalWegwerfen(tmp) : Break
        Case #A_Abbrechen : e = 0 : JournalWegwerfen(tmp) : Break
      EndSelect
    EndIf
    If e : AuftragProblem(*a, SysFehlerText(e) + ": " + ziel) : EndIf
    JournalWegwerfen(tmp) : Break
  ForEver
  JournalAustragen(tmp)
EndProcedure

; Archivformat aus dem Namen. Rückgabe: Plugin oder 0 (unbekannt), -1 = RAR (extern)
Procedure.i AuftragArchivPlugin(name.s)
  Protected n.s = LCase(name)
  If EndsWith(n, ".zip") : ProcedureReturn #PB_PackerPlugin_Zip : EndIf
  If EndsWith(n, ".7z") : ProcedureReturn #PB_PackerPlugin_Lzma : EndIf
  If EndsWith(n, ".tar") Or EndsWith(n, ".tar.gz") Or EndsWith(n, ".tgz") Or EndsWith(n, ".tar.bz2") Or EndsWith(n, ".tbz2") Or EndsWith(n, ".tar.xz") Or EndsWith(n, ".txz")
    ProcedureReturn #PB_PackerPlugin_Tar
  EndIf
  If EndsWith(n, ".rar") : ProcedureReturn -1 : EndIf
  ProcedureReturn 0
EndProcedure

Procedure.s AuftragArchivStamm(name.s)
  Protected n.s = LCase(name), e
  Restore ArchivEndungen
  Protected endung.s
  Repeat
    Read.s endung
    If endung = "" : Break : EndIf
    If EndsWith(n, endung) : ProcedureReturn Left(name, Len(name) - Len(endung)) : EndIf
  ForEver
  ProcedureReturn name
EndProcedure

; Zip-Slip-Schutz: nur relative Namen ohne „..“-Teile; Rückgabe bereinigter Name oder ""
Procedure.s AuftragEintragSicher(name.s)
  Protected teile.s, i, n, t.s, ergebnis.s
  name = ReplaceString(name, "\", "/")
  If Left(name, 1) = "/" Or name = "" : ProcedureReturn "" : EndIf
  n = CountString(name, "/") + 1
  For i = 1 To n
    t = StringField(name, i, "/")
    If t = ".." : ProcedureReturn "" : EndIf
    If t = "" Or t = "." : Continue : EndIf
    If FindString(t, Chr(0)) : ProcedureReturn "" : EndIf
    If ergebnis <> "" : ergebnis + "/" : EndIf
    ergebnis + t
  Next
  ProcedureReturn ergebnis
EndProcedure

Procedure.i AuftragOrdnerKette(basis.s, rel.s, Map eigene.i())
  ; legt basis/rel (nur Ordnerteile) an, ohne Symlinks zu folgen; selbst angelegte Ordner stehen danach in eigene()
  Protected i, n = CountString(rel, "/") + 1, p.s = basis, st.SysStat
  For i = 1 To n
    p = AuftragVerbinden(p, StringField(rel, i, "/"))
    If SysInfo(p, @st)
      If SysTyp(@st) <> #SYS_S_IFDIR : ProcedureReturn #False : EndIf
    ElseIf SysMkdir(p, $1ED) = 0
      eigene(p) = 1
    ElseIf SysErrno() <> #SYS_EEXIST
      ProcedureReturn #False
    EndIf
  Next
  ProcedureReturn #True
EndProcedure

; ZIP-Zentralverzeichnis lesen und Einträge finden, die Symlinks sind (PureBasic zeigt sie als normale Datei).
; Auch ZIP64 (ab 4 GB oder 65535 Einträgen). Rückgabe: Anzahl gefundener Links (Namen in links()).
Procedure.i AuftragZipLesen(archiv.s, Map links.i(), Map datum.q(), mitDatum.i)
  Protected f, groesse.q, lesen, *p, i, ende = -1, anzahl, cdStart, pos, n, nameLen, extraLen, kommLen, attr.l, name.s
  Protected rest.q, zeit, tag, wann.q
  f = ReadFile(#PB_Any, archiv)
  If f = 0 : ProcedureReturn 0 : EndIf
  groesse = Lof(f)
  lesen = MinI(groesse, 65557)
  *p = AllocateMemory(lesen + 4)
  If *p = 0 : CloseFile(f) : ProcedureReturn 0 : EndIf
  FileSeek(f, groesse - lesen) : ReadData(f, *p, lesen)
  For i = lesen - 22 To 0 Step -1
    If PeekL(*p + i) = $06054B50 : ende = i : Break : EndIf
  Next
  If ende >= 0
    anzahl = PeekU(*p + ende + 10)
    cdStart = PeekL(*p + ende + 16) & $FFFFFFFF
    If (anzahl = $FFFF Or cdStart = $FFFFFFFF) And ende >= 20 And PeekL(*p + ende - 20) = $07064B50      ; die echten Werte stehen davor
      wann = PeekQ(*p + ende - 12)
      If wann > 0 And wann <= groesse - 56
        FileSeek(f, wann)
        If ReadData(f, *p, 56) = 56 And PeekL(*p) = $06064B50 : anzahl = PeekQ(*p + 32) : cdStart = PeekQ(*p + 48) : EndIf
      EndIf
    EndIf
    FreeMemory(*p)
    *p = 0
    rest = groesse - cdStart
    ; Beschädigte oder präparierte Archive: Start, Größe und jede Namenslänge gegen den Puffer prüfen, sonst liest
    ; PeekS hinter dem Speicher (Absturz; DeepSeek 20.12.2026). Verzeichnis über 64 MiB: keine Link-Erkennung.
    If cdStart > 0 And cdStart < groesse And anzahl > 0 And rest <= 64 * 1024 * 1024
      *p = AllocateMemory(rest + 4)
      If *p
        FileSeek(f, cdStart)
        rest = ReadData(f, *p, rest)
        pos = 0
        For i = 1 To anzahl
          If pos + 46 > rest Or PeekL(*p + pos) <> $02014B50 : Break : EndIf
          nameLen = PeekU(*p + pos + 28) : extraLen = PeekU(*p + pos + 30) : kommLen = PeekU(*p + pos + 32)
          If pos + 46 + nameLen > rest : Break : EndIf
          attr = PeekL(*p + pos + 38)
          name = PeekS(*p + pos + 46, nameLen, #PB_UTF8 | #PB_ByteLength)
          If ((attr >> 16) & $F000) = $A000 : links(name) = 1 : n + 1 : EndIf
          If mitDatum
            zeit = PeekU(*p + pos + 12) : tag = PeekU(*p + pos + 14)
            wann = Date(1980 + (tag >> 9), (tag >> 5) & 15, tag & 31, zeit >> 11, (zeit >> 5) & 63, MinI(59, (zeit & 31) * 2))
            If wann > 0 : datum(name) = wann : EndIf
          EndIf
          pos + 46 + nameLen + extraLen + kommLen
        Next
      EndIf
    EndIf
  EndIf
  If *p : FreeMemory(*p) : EndIf
  CloseFile(f)
  ProcedureReturn n
EndProcedure

Procedure.i AuftragZipLinks(archiv.s, Map links.i())
  Protected NewMap leer.q()
  ProcedureReturn AuftragZipLesen(archiv, links(), leer(), #False)
EndProcedure

; Umlaute in TAR und 7z stehen oft zerlegt darin (A + Punkte). Zum Vergleichen zusammensetzen; reines ASCII bleibt, wie es ist.
Procedure.s AuftragNfc(t.s)
  Protected *c.Character = @t
  If *c = 0 : ProcedureReturn t : EndIf
  While *c\c
    If *c\c > 127 : ProcedureReturn SysNFC(t) : EndIf
    *c + SizeOf(Character)
  Wend
  ProcedureReturn t
EndProcedure

; Auswahl beim Auspacken: rel = bereinigter Name im Archiv. Rückgabe: Name am Ziel (ab dem gewählten Eintrag gerechnet),
; "" = nicht gewählt. Ohne Auswahl bleibt rel, wie es ist.
Procedure.s AuftragAuswahlName(*a.Auftrag, rel.s)
  Protected pos, start = 1, teil.s
  If MapSize(*a\Auswahl()) = 0 Or rel = "" : ProcedureReturn rel : EndIf
  Repeat
    pos = FindString(rel, "/", start)
    If pos : teil = Left(rel, pos - 1) : Else : teil = rel : EndIf
    If FindMapElement(*a\Auswahl(), AuftragNfc(teil)) : ProcedureReturn Mid(rel, start) : EndIf
    start = pos + 1
  Until pos = 0
  ProcedureReturn ""
EndProcedure

; Rechte aus dem Archiv: Lesen, Schreiben, Ausführen – nie setuid/setgid, nie für andere beschreibbar (wie unzip mit der üblichen umask).
; Ohne Angabe im Archiv: 0644, Ordner 0755. Ein Ordner bleibt für den Besitzer immer benutzbar.
Procedure.i AuftragArchivRechte(modus.i, ordner.i)
  If modus & $1FF = 0 : ProcedureReturn IIfI(ordner, $1ED, $1A4) : EndIf
  ProcedureReturn (modus & $1FF & ~$12) | IIfI(ordner, $1C0, $100)
EndProcedure

; Hardlink im TAR: Der Eintrag ist leer, der Inhalt steht beim genannten. gelandet = dessen schon ausgepackte Datei (noch unverändert?),
; sonst wird er eigens aus dem Archiv geholt. Ohne das entstanden leere Dateien, ohne jede Meldung (gefunden 22.12.2026).
Procedure.i AuftragHartHolen(archiv.s, plugin.i, hart.s, tmp.s, gelandet.s, *stand.SysStat)
  Protected pack, ok, n.q
  If gelandet <> "" And AuftragNochDa(gelandet, *stand) And CopyFile(gelandet, tmp) And FileSize(tmp) = *stand\Groesse : ProcedureReturn #True : EndIf
  pack = OpenPack(#PB_Any, archiv, plugin)
  If pack = 0 : ProcedureReturn #False : EndIf
  If ExaminePack(pack)
    While NextPackEntry(pack)
      If PackEntryName(pack) = hart And PackEntryType(pack) <> #PB_Packer_Directory
        n = PackEntrySize(pack)
        ok = Bool(n > 0 And UncompressPackFile(pack, tmp) >= 0 And FileSize(tmp) = n)
        Break
      EndIf
    Wend
  EndIf
  ClosePack(pack)
  ProcedureReturn ok
EndProcedure

; „Aus dem Internet geladen“ gilt auch für alles, was 7zz aus einem solchen Archiv ausgepackt hat
Procedure AuftragQuarantaeneBaum(archiv.s, ordner.s)
  Protected verz = ExamineDirectory(#PB_Any, ordner, "*"), name.s
  If verz = 0 : ProcedureReturn : EndIf
  While NextDirectoryEntry(verz)
    name = DirectoryEntryName(verz)
    If name = "." Or name = ".." Or DirectoryEntryAttributes(verz) & #PB_FileSystem_Link : Continue : EndIf
    SysQuarantaeneUebernehmen(archiv, AuftragVerbinden(ordner, name))
    If DirectoryEntryType(verz) = #PB_DirectoryEntry_Directory : AuftragQuarantaeneBaum(archiv, AuftragVerbinden(ordner, name)) : EndIf
  Wend
  FinishDirectory(verz)
EndProcedure

Procedure.s Auftrag7zz()
  Protected i, p.s
  For i = 1 To 6
    p = StringField("/opt/homebrew/bin/7zz|/opt/homebrew/bin/7z|/usr/local/bin/7zz|/usr/local/bin/7z|/usr/bin/7zz|/usr/bin/7z", i, "|")
    If FileSize(p) > 0 : ProcedureReturn p : EndIf
  Next
EndProcedure

; RAR: 7zz würde vorhandene Dateien überschreiben → in einen neuen Unterordner „<Archivname>“
Procedure AuftragAuspackenRar(*a.Auftrag, archiv.s)
  Protected ordnerName.s, basis.s, st.SysStat, p.s = Auftrag7zz(), prog
  If p = "" : AuftragProblem(*a, "RAR braucht das Programm 7zz (" + IIfS(Bool(#PB_Compiler_OS = #PB_OS_MacOS), "brew install sevenzip", "sudo apt install 7zip") + ")") : ProcedureReturn : EndIf
  ordnerName = AuftragArchivStamm(PfadName(archiv))
  If SysInfo(AuftragVerbinden(*a\ZielOrdner, ordnerName), @st) : ordnerName = AuftragFreierName(*a\ZielOrdner, ordnerName, #True) : EndIf
  basis = AuftragVerbinden(*a\ZielOrdner, ordnerName)
  If SysMkdir(basis, $1ED) <> 0 : AuftragProblem(*a, "Ordner nicht anlegbar: " + basis) : ProcedureReturn : EndIf
  AuftragAktuell(*a, archiv)
  prog = RunProgram(p, "x -y -snl- -o" + PfadArg(basis) + " " + PfadArg(archiv), "", #PB_Program_Open | #PB_Program_Hide | #PB_Program_Read)
  If prog
    While ProgramRunning(prog)
      If AvailableProgramOutput(prog) : ReadProgramString(prog) : Else : Delay(20) : EndIf
      If *a\Abbrechen : KillProgram(prog) : EndIf
    Wend
    If ProgramExitCode(prog) <> 0 And Not *a\Abbrechen : AuftragProblem(*a, "7zz meldet einen Fehler beim Entpacken") : EndIf
    CloseProgram(prog)
  Else
    AuftragProblem(*a, "7zz ließ sich nicht starten")
  EndIf
  If *a\Abbrechen : AuftragProblem(*a, "Abgebrochen, der Ordner ist unvollständig: " + basis) : EndIf
  If SysQuarantaeneUebernehmen(archiv, basis) : AuftragQuarantaeneBaum(archiv, basis) : EndIf
EndProcedure

Procedure AuftragAuspacken(*a.Auftrag)
  Protected archiv.s, plugin, pack, basis.s, roh.s, rel.s, ziel.s, tmp.s, e, fd, ok, ganz, art, nachbar
  Protected NewList info.ArcInfo(), NewMap nach.i(), *i.ArcInfo, NewMap links.i(), NewMap eigene.i()
  Protected NewMap hartZiel.s(), NewMap hartStand.SysStat(), NewMap ordnerInfo.i(), fk.Frage, zg.SysStat, blind
  FirstElement(*a\Quellen()) : archiv = *a\Quellen()
  plugin = AuftragArchivPlugin(archiv)
  If plugin = 0 : AuftragProblem(*a, "Unbekanntes Archivformat: " + archiv) : ProcedureReturn : EndIf
  If plugin = -1 : AuftragAuspackenRar(*a, archiv) : ProcedureReturn : EndIf
  ; Wie im Original direkt in den Zielordner (Ordner der anderen Seite); jeder Eintrag mit Konfliktfrage.
  basis = *a\ZielOrdner
  AuftragAktuell(*a, archiv)
  ganz = AiLesen(archiv, info(), @*a\Abbrechen)
  If *a\Abbrechen : ProcedureReturn : EndIf
  ForEach info()
    If Not FindMapElement(nach(), info()\Name) : nach(info()\Name) = @info() : EndIf
    If info()\Hart <> "" : hartZiel(info()\Hart) = "" : EndIf
    If info()\Modus & $F000 = #SYS_S_IFDIR Or Right(info()\Name, 1) = "/" : Continue : EndIf
    If MapSize(*a\Auswahl()) And AuftragAuswahlName(*a, AuftragEintragSicher(info()\Name)) = "" : Continue : EndIf
    *a\DateienGesamt + 1 : *a\BytesGesamt + info()\Groesse
  Next
  ResetList(info())
  If plugin = #PB_PackerPlugin_Zip : AuftragZipLinks(archiv, links()) : EndIf
  pack = OpenPack(#PB_Any, archiv, plugin)
  If pack = 0 : AuftragProblem(*a, "Archiv nicht lesbar (verschlüsselt oder beschädigt?): " + archiv) : ProcedureReturn : EndIf
  If ExaminePack(pack)
    While NextPackEntry(pack) And Not *a\Abbrechen
      roh = PackEntryName(pack)
      ; Beide Leser gehen dieselbe Reihe durch. Stimmt der Name nicht überein, entscheidet der Name.
      *i = 0
      nachbar = NextElement(info())
      If nachbar And info()\Name = roh : *i = @info() : ElseIf FindMapElement(nach(), roh) : *i = nach() : EndIf
      art = 0 : If *i : art = *i\Modus & $F000 : EndIf
      rel = AuftragEintragSicher(roh)
      If rel = "" And Trim(Trim(RemoveString(roh, "/"), ".")) = "" And Left(roh, 1) <> "/" And FindString(roh, "..") = 0 : Continue : EndIf      ; „./“ = der Zielordner selbst
      If MapSize(*a\Auswahl())
        rel = AuftragAuswahlName(*a, rel)
        If rel = "" : Continue : EndIf
      EndIf
      If FindMapElement(links(), roh) Or art = #SYS_S_IFLNK
        AuftragProblem(*a, "Link-Eintrag im Archiv übersprungen (wird nie angelegt): " + roh)
        *a\DateienFertig + 1 : Continue
      EndIf
      If rel = ""
        AuftragProblem(*a, "Unsicherer Eintrag übersprungen: " + roh) : *a\DateienFertig + 1 : Continue
      EndIf
      AuftragAktuell(*a, rel)
      If PackEntryType(pack) = #PB_Packer_Directory Or art = #SYS_S_IFDIR
        If Not AuftragOrdnerKette(basis, rel, eigene()) : AuftragProblem(*a, "Ordner nicht anlegbar: " + rel) : EndIf
        If *i And FindMapElement(eigene(), AuftragVerbinden(basis, rel)) : ordnerInfo(AuftragVerbinden(basis, rel)) = *i : EndIf
        Continue
      EndIf
      If art And art <> #SYS_S_IFREG And *i\Hart = ""
        AuftragProblem(*a, "Sonderdatei im Archiv übersprungen (Pipe, Socket oder Gerät): " + roh) : *a\DateienFertig + 1 : Continue
      EndIf
      If CountString(rel, "/") > 0
        If Not AuftragOrdnerKette(basis, GetPathPart(rel), eigene()) : AuftragProblem(*a, "Ordner nicht anlegbar: " + rel) : Continue : EndIf
      EndIf
      ziel = AuftragVerbinden(basis, rel)
      tmp = AuftragVerbinden(PfadEltern(ziel), SysZwischenName())
      fd = SysAnlegenExklusiv(tmp, $1A4)
      If fd < 0 : AuftragProblem(*a, "Nicht schreibbar: " + rel) : Continue : EndIf
      JournalEintragen(tmp, fd) : SysClose(fd)
      If *i And *i\Hart <> ""
        If FindMapElement(hartZiel(), *i\Hart) = 0 : hartZiel(*i\Hart) = "" : EndIf
        ok = AuftragHartHolen(archiv, plugin, *i\Hart, tmp, hartZiel(*i\Hart), @hartStand(*i\Hart))
      Else
        ok = Bool(UncompressPackFile(pack, tmp) >= 0)
        If ok And *i And *i\Groesse > 0 : ok = Bool(FileSize(tmp) = *i\Groesse) : EndIf
      EndIf
      If Not ok
        AuftragProblem(*a, "Nicht entpackbar: " + rel) : JournalWegwerfen(tmp) : Continue
      EndIf
      If SysEchterPfad(ziel) <> "" And SysEchterPfad(ziel) = SysEchterPfad(archiv)
        AuftragProblem(*a, "Ein Archiv darf sich beim Auspacken nicht selbst ersetzen: " + rel)
        JournalWegwerfen(tmp) : Continue
      EndIf
      ; Erst das Kennzeichen „aus dem Internet“, dann Rechte und Zeit: Was ausführbar wird, muss macOS vorher prüfen können.
      SysQuarantaeneUebernehmen(archiv, tmp)
      If *i : SysRechteZeit(tmp, AuftragArchivRechte(*i\Modus, #False), *i\Sek) : EndIf
      blind = 0
      Repeat
        e = SysUmbenennenOhneUeberschreiben(tmp, ziel)
        If e <> #SYS_EEXIST : Break : EndIf
        If Not SysInfo(ziel, @zg) : blind + 1 : If blind < 20 And Not *a\Abbrechen : Delay(5) : Continue : EndIf : Break : EndIf
        AuftragKonfliktFuellen(@fk, tmp, ziel)
        fk\Quelle = archiv + " › " + rel
        Select AuftragFragen(*a, @fk)
          Case #A_Ersetzen
            If fk\ErsetzenErlaubt And Not AuftragNochDa(ziel, @zg) : Continue : EndIf       ; neue Fassung: neu fragen
            If fk\ErsetzenErlaubt : e = SysUmbenennenErsetzen(tmp, ziel) : EndIf
            Break
          Case #A_Beide
            ziel = AuftragVerbinden(PfadEltern(ziel), AuftragFreierName(PfadEltern(ziel), PfadName(ziel)))
          Default
            e = -1 : Break
        EndSelect
      ForEver
      If e > 0 : AuftragProblem(*a, SysFehlerText(e) + ": " + rel) : EndIf
      If e : JournalWegwerfen(tmp) : EndIf
      JournalAustragen(tmp)
      If e = 0 And FindMapElement(hartZiel(), roh)               ; ein Hardlink weiter hinten braucht diesen Inhalt noch
        hartZiel() = ziel : SysInfo(ziel, @hartStand(roh))
      EndIf
      *a\DateienFertig + 1 : *a\BytesFertig + PackEntrySize(pack)
      AuftragMelden(*a)
    Wend
  EndIf
  ClosePack(pack)
  ; Ordnerrechte und -zeiten zuletzt, sonst ändern die Dateien darin sie wieder. Nur bei Ordnern, die es vorher nicht gab.
  ForEach ordnerInfo()
    *i = ordnerInfo()
    SysQuarantaeneUebernehmen(archiv, MapKey(ordnerInfo()))
    SysRechteZeit(MapKey(ordnerInfo()), AuftragArchivRechte(*i\Modus, #True), *i\Sek)
  Next
  If Not ganz And Not *a\Abbrechen : AuftragProblem(*a, "Das Archiv ist beschädigt oder unvollständig, es fehlt vermutlich etwas: " + PfadName(archiv)) : EndIf
EndProcedure

; --- Thread und Warteschlange ----------------------------------------------------------------------------------------
Procedure AuftragThread(*a.Auftrag)
  Protected f.Frage, frei.q, gesamt.q, n, ok, liste.s
  *a\StartMs = ElapsedMilliseconds()
  If *a\ZielOrdner <> "" : JournalNachholen(*a\ZielOrdner) : EndIf        ; vielleicht ist das Laufwerk mit dem Rest von neulich wieder da
  Select *a\Art
    Case #Art_Kopieren, #Art_Verschieben
      ; Vorprüfung
      Protected echtZiel.s = SysEchterPfad(*a\ZielOrdner)
      ForEach *a\Quellen()
        If AuftragZielInQuelle(*a\Quellen(), *a\ZielOrdner)
          AuftragProblem(*a, "Ziel liegt in der Quelle oder ist sie selbst: " + *a\Quellen())
          DeleteElement(*a\Quellen())
        ElseIf AuftragNorm(PfadEltern(*a\Quellen())) = AuftragNorm(*a\ZielOrdner) Or (echtZiel <> "" And SysEchterPfad(PfadEltern(*a\Quellen())) = echtZiel)
          ; auch wenn das Ziel nur über einen Link derselbe Ordner ist (DeepSeek 20.12.2026)
          AuftragProblem(*a, "Quelle und Ziel sind derselbe Ordner: " + PfadName(*a\Quellen()))
          DeleteElement(*a\Quellen())
        EndIf
      Next
      ForEach *a\Quellen() : AuftragZaehlen(*a, *a\Quellen()) : Next
      If ListSize(*a\Quellen()) And OrtFreiErmitteln(*a\ZielOrdner, @frei, @gesamt) And *a\BytesGesamt > frei
        Protected q0.SysStat, z0.SysStat
        FirstElement(*a\Quellen())
        If *a\Art = #Art_Kopieren Or (SysInfo(*a\Quellen(), @q0) And SysInfo(*a\ZielOrdner, @z0) And q0\Dev <> z0\Dev)
          f\Art = #F_Platz
          f\Text = "Am Ziel sind nur " + FmtGroesse(frei) + " frei, gebraucht werden " + FmtGroesse(*a\BytesGesamt) + "."
          If AuftragFragen(*a, @f) <> #A_Ja : *a\Abbrechen = #True : EndIf
        EndIf
      EndIf
      Protected qs.SysStat, zs.SysStat, zpfad.s
      ForEach *a\Quellen()
        If *a\Abbrechen : Break : EndIf
        SysInfo(*a\Quellen(), @qs)
        AuftragElement(*a, *a\Quellen(), *a\ZielOrdner, PfadName(*a\Quellen()), Bool(*a\Art = #Art_Verschieben))
        ; Für „Rückgängig“ merken: nur wenn am Ziel nachweislich derselbe Eintrag liegt (Gerät + Inode)
        If *a\Art = #Art_Verschieben
          zpfad = AuftragVerbinden(*a\ZielOrdner, PfadName(*a\Quellen()))
          If SysInfo(zpfad, @zs) And zs\Dev = qs\Dev And zs\Ino = qs\Ino And Not SysInfo(*a\Quellen(), @qs)
            AddElement(*a\Rueck()) : *a\Rueck() = zpfad + Chr(9) + Str(zs\Dev) + ":" + Str(zs\Ino) + Chr(9) + PfadEltern(*a\Quellen())
          EndIf
        EndIf
      Next
    Case #Art_Papierkorb
      *a\DateienGesamt = ListSize(*a\Quellen())
      Protected NewList fehlgeschlagen.s(), NewMap fehlStand.SysStat(), jetzt.SysStat, korbOrt.String, korbVorher.SysStat, korbDa
      ForEach *a\Quellen()
        If *a\Abbrechen : Break : EndIf
        AuftragAktuell(*a, *a\Quellen())
        korbDa = SysInfo(*a\Quellen(), @korbVorher)
        If AuftragInKorb(*a\Quellen(), @korbOrt)
          *a\DateienFertig + 1
          If korbDa : AuftragKorbMerken(*a, *a\Quellen(), korbOrt\s, @korbVorher) : EndIf
        Else
          AddElement(fehlgeschlagen()) : fehlgeschlagen() = *a\Quellen() : SysInfo(*a\Quellen(), @fehlStand(*a\Quellen()))
        EndIf
        AuftragMelden(*a)
      Next
      If ListSize(fehlgeschlagen()) And Not *a\Abbrechen
        f\Art = #F_Endgueltig
        liste = ""
        n = 0
        ForEach fehlgeschlagen()
          n + 1
          If n <= 12 : liste + #LF$ + "• " + fehlgeschlagen() : EndIf
        Next
        If n > 12 : liste + #LF$ + "… und " + Str(n - 12) + " weitere" : EndIf
        f\Text = Str(n) + " Einträge können nicht in den Papierkorb (z. B. Netzlaufwerk oder USB-Stick)." + #LF$ + "Endgültig löschen?" + liste
        If AuftragFragen(*a, @f) = #A_Ja
          ForEach fehlgeschlagen()
            AuftragAktuell(*a, fehlgeschlagen())
            If SysInfo(fehlgeschlagen(), @jetzt) And (jetzt\Ino <> fehlStand(fehlgeschlagen())\Ino Or jetzt\Dev <> fehlStand()\Dev Or (SysTyp(@jetzt) = #SYS_S_IFREG And Not AuftragNochDa(fehlgeschlagen(), @fehlStand())))
              AuftragProblem(*a, "Inzwischen verändert – nicht gelöscht: " + fehlgeschlagen())
            ElseIf AuftragLoeschenBaum(fehlgeschlagen())
              *a\DateienFertig + 1
            Else
              AuftragProblem(*a, "Nicht löschbar: " + fehlgeschlagen())
            EndIf
          Next
        Else
          ForEach fehlgeschlagen() : AuftragProblem(*a, "Nicht gelöscht (Papierkorb nicht möglich): " + fehlgeschlagen()) : Next
        EndIf
      EndIf
    Case #Art_Packen
      ForEach *a\Quellen() : AuftragZaehlen(*a, *a\Quellen()) : Next
      AuftragPacken(*a)
    Case #Art_Auspacken
      AuftragAuspacken(*a)
    Case #Art_Umwandeln
      If AuftragUmwandeln : AuftragUmwandeln(*a) : EndIf
    Case #Art_Abgleich
      If AuftragAbgleich : AuftragAbgleich(*a) : EndIf
    Case #Art_Sichern
      If AuftragSichern : AuftragSichern(*a) : EndIf
    Case #Art_Rueckgaengig
      ; Jeden Eintrag nur zurückschieben, wenn er noch derselbe ist; nie etwas am Ursprung überschreiben
      Protected ziel.s, ident.s, ursprung.s, st.SysStat, e
      *a\DateienGesamt = ListSize(*a\Quellen())
      ForEach *a\Quellen()
        ziel = StringField(*a\Quellen(), 1, Chr(9)) : ident = StringField(*a\Quellen(), 2, Chr(9)) : ursprung = StringField(*a\Quellen(), 3, Chr(9))
        AuftragAktuell(*a, ziel)
        If Not SysInfo(ziel, @st) Or Str(st\Dev) + ":" + Str(st\Ino) <> ident
          AuftragProblem(*a, "Nicht zurückgeschoben (inzwischen verändert oder entfernt): " + ziel) : Continue
        EndIf
        e = SysUmbenennenOhneUeberschreiben(ziel, AuftragVerbinden(ursprung, PfadName(ziel)))
        If e = 0
          *a\DateienFertig + 1
        Else
          AuftragProblem(*a, SysFehlerText(e) + ": " + AuftragVerbinden(ursprung, PfadName(ziel)))
        EndIf
      Next
    Case #Art_AusKorb
      AuftragAusKorb(*a)
  EndSelect
  JournalAbschliessen()
  *a\EndeMs = ElapsedMilliseconds()
  LockMutex(AuftragMutex)
  If *a\Abbrechen
    *a\Status = #St_Abgebrochen
  ElseIf ListSize(*a\Probleme())
    *a\Status = #St_Fehler
  Else
    *a\Status = #St_Fertig
  EndIf
  UnlockMutex(AuftragMutex)
  If AuftragFenster >= 0 : PostEvent(#Ereignis_AuftragFertig, AuftragFenster, 0, 0, *a) : Else : *a\Gemeldet = #True : EndIf
EndProcedure

Procedure.i AuftragNeu(art.i, ziel.s, List quellen.s())
  Protected *a.Auftrag = AllocateStructure(Auftrag)
  AuftragNaechsteId + 1
  *a\Id = AuftragNaechsteId
  *a\Art = art
  *a\ZielOrdner = ziel
  *a\Stufe = 6
  *a\Regel = #A_Offen
  *a\Sem = CreateSemaphore()
  ForEach quellen() : AddElement(*a\Quellen()) : *a\Quellen() = quellen() : Next
  *a\QuellenZahl = ListSize(*a\Quellen()) : If FirstElement(*a\Quellen()) : *a\Quelle1 = *a\Quellen() : EndIf
  LockMutex(AuftragMutex)
  LastElement(AuftragListe()) : AddElement(AuftragListe()) : AuftragListe() = *a
  UnlockMutex(AuftragMutex)
  ProcedureReturn *a
EndProcedure

Procedure.i AuftraegeAktiv()
  Protected n = 0, *a.Auftrag
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If *a\Status = #St_Wartet Or *a\Status = #St_Laeuft : n + 1 : EndIf
  Next
  UnlockMutex(AuftragMutex)
  ProcedureReturn n
EndProcedure

Procedure.i AuftraegeWartend()
  Protected n = 0, *a.Auftrag
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If *a\Status = #St_Wartet : n + 1 : EndIf
  Next
  UnlockMutex(AuftragMutex)
  ProcedureReturn n
EndProcedure

; Entfernt alle beendeten Aufträge (fertig/abgebrochen/Fehler, Thread beendet) aus der Übersicht.
Procedure.i AuftraegeErledigteEntfernen()
  Protected n = 0, *a.Auftrag
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    ; Gemeldet: Das Ereignis „fertig“ trägt den Zeiger. Liegt es noch in der Schlange, wäre der Auftrag schon weg, wenn es drankommt.
    If *a\Status <> #St_Laeuft And *a\Status <> #St_Wartet And (*a\Gemeldet Or *a\Thread = 0)
      If *a\Thread = 0 Or Not IsThread(*a\Thread)
        If *a\Sem : FreeSemaphore(*a\Sem) : *a\Sem = 0 : EndIf
        If *a\Daten : FreeStructure(*a\Daten) : EndIf
        FreeStructure(*a)
        DeleteElement(AuftragListe())
        n + 1
      EndIf
    EndIf
  Next
  UnlockMutex(AuftragMutex)
  ProcedureReturn n
EndProcedure

; Startet wartende Aufträge (nacheinander bei AuftragWarteschlange/Schonend, sonst bis 2 mit verschiedenen Zielen).
; Aus dem Hauptthread rufen.
Procedure AuftraegePlanen()
  Protected laufend = 0, wandelt = 0, *a.Auftrag, grenze = IIfI(Bool(AuftragSchonend Or AuftragWarteschlange), 1, 2)
  Protected NewMap belegt.i()
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If *a\Status = #St_Laeuft
      If *a\Art = #Art_Umwandeln : wandelt + 1 : Else : laufend + 1 : belegt(AuftragNorm(*a\ZielOrdner)) = 1 : EndIf
    EndIf
  Next
  ForEach AuftragListe()
    *a = AuftragListe()
    ; Umwandeln dauert oft Stunden: Es läuft neben dem Kopieren (immer nur eins) und hält die Warteschlange nicht auf.
    ; Beide dürfen in denselben Ordner schreiben, denn Umgewandeltes überschreibt nie etwas.
    If *a\Art = #Art_Umwandeln
      If *a\Status = #St_Wartet And wandelt = 0 : *a\Status = #St_Laeuft : wandelt = 1 : *a\Thread = CreateThread(@AuftragThread(), *a) : EndIf
      Continue
    EndIf
    If laufend >= grenze : Continue : EndIf
    If *a\Status = #St_Wartet And FindMapElement(belegt(), AuftragNorm(*a\ZielOrdner)) = 0
      *a\Status = #St_Laeuft
      belegt(AuftragNorm(*a\ZielOrdner)) = 1
      laufend + 1
      *a\Thread = CreateThread(@AuftragThread(), *a)
    EndIf
  Next
  UnlockMutex(AuftragMutex)
EndProcedure

; Für Tests: Auftrag synchron ausführen (ohne Warteschlange/Thread)
Procedure AuftragSofort(*a.Auftrag)
  *a\Status = #St_Laeuft
  AuftragThread(*a)
EndProcedure

DataSection
  ArchivEndungen:
  Data.s ".tar.gz", ".tar.bz2", ".tar.xz", ".tgz", ".tbz2", ".txz", ".tar", ".zip", ".7z", ".rar", ""
EndDataSection
