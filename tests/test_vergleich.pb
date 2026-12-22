; Tests für vergleich.pbi (Claude, 22.12.2026): Einordnung, Angleichen, und vor allem: Bei jeder Änderung zwischen Vergleich und Ausführung bleibt
; alles stehen. Der Papierkorb ist hier ein Ordner im Wegwerf-Ordner, der echte wird nie benutzt.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/auftraege.pbi"
XIncludeFile "../src/kern/vergleich.pbi"
PureUnitOptions(ThreadOnly, MainCode)

Global W.s                  ; Wegwerf-Ordner ohne "/" am Ende

Procedure Gleich(ist.s, soll.s, was.s) : Assert(Bool(ist = soll), was + ": ist [" + ist + "] soll [" + soll + "]") : EndProcedure
Procedure Zahl(ist.q, soll.q, was.s) : Assert(Bool(ist = soll), was + ": ist " + Str(ist) + " soll " + Str(soll)) : EndProcedure
Procedure Datei(rel.s, inhalt.s = "")
  Protected f = CreateFile(#PB_Any, W + "/" + rel)
  Assert(Bool(f <> 0), "anlegen: " + rel) : WriteString(f, inhalt, #PB_UTF8) : CloseFile(f)
EndProcedure
Procedure.s Inhalt(rel.s)
  Protected f = ReadFile(#PB_Any, W + "/" + rel), t.s
  If f = 0 : ProcedureReturn "<fehlt>" : EndIf
  t = ReadString(f, #PB_UTF8 | #PB_File_IgnoreEOL) : CloseFile(f) : ProcedureReturn t
EndProcedure
Procedure.s Eintraege(rel.s = "")                          ; auch versteckte, sortiert: „a|b“
  Protected d = ExamineDirectory(#PB_Any, W + "/" + rel, "*"), aus.s, NewList n.s()
  If d = 0 : ProcedureReturn "<fehlt>" : EndIf
  While NextDirectoryEntry(d) : If DirectoryEntryName(d) <> "." And DirectoryEntryName(d) <> ".." : AddElement(n()) : n() = DirectoryEntryName(d) : EndIf : Wend
  FinishDirectory(d) : SortList(n(), #PB_Sort_Ascending)
  ForEach n() : aus + IIfS(Bool(aus <> ""), "|", "") + n() : Next
  ProcedureReturn aus
EndProcedure
Procedure.s Probleme(*a.Auftrag)
  Protected t.s
  ForEach *a\Probleme() : t + *a\Probleme() + " // " : Next : ProcedureReturn t
EndProcedure

ProcedureUnitBefore vorher()
  W = PfadNormal(GetTemporaryDirectory()) + "/simplinc-pb-vgl-" + Hex(Random($7FFFFFFF)) + Hex(ElapsedMilliseconds())
  Assert(Bool(CreateDirectory(W) <> 0), "Wegwerf-Ordner") : W = SysEchterPfad(W)
  AuftragJournalDatei = W + "/../simplinc-pb-vgl-journal.json"
EndProcedureUnit
ProcedureUnitAfter nachher()
  If FindString(W, "simplinc-pb-vgl-") : DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : EndIf
  DeleteFile(AuftragJournalDatei) : AuftragFrageHandler = 0
EndProcedureUnit


Global KorbAn.i, Fragen.i, Antwort.i, InDerFrage.i
Procedure.i TestKorb(pfad.s)                               ; Papierkorb-Ersatz: W/korb
  If Not KorbAn : ProcedureReturn #False : EndIf
  ProcedureReturn Bool(SysUmbenennenOhneUeberschreiben(pfad, W + "/korb/" + PfadName(pfad)) = 0)
EndProcedure
Procedure.i TestFrage(*a.Auftrag, *f.Frage)
  Fragen + 1
  Select InDerFrage                                        ; was geschieht, während die Rückfrage offen steht
    Case 1 : DeleteFile(W + "/b/1.txt") : Datei("b/1.txt", "ganz neu")
    Case 2 : Datei("a/1.txt", "jetzt auch hier")
    Case 3 : RenameFile(W + "/a", W + "/abgezogen")
    Case 4 : Datei("b/1.txt", "getippt")
    Case 5 : SetFileAttributes(W + "/a", 0)                ; Zugriff weg: „nicht lesbar“ ist nicht „nicht da“
  EndSelect
  ProcedureReturn Antwort
EndProcedure

Procedure Anfang()
  CreateDirectory(W + "/a") : CreateDirectory(W + "/b") : CreateDirectory(W + "/korb")
  AuftragTestKorb = @TestKorb() : AuftragFrageHandler = @TestFrage() : KorbAn = #True : Fragen = 0 : Antwort = #A_Nein : InDerFrage = 0
EndProcedure

Procedure Alt(rel.s, inhalt.s, sek.i)                      ; Datei mit Änderungszeit „vor sek Sekunden“ (feste Uhr)
  Datei(rel, inhalt) : SetFileDate(W + "/" + rel, #PB_Date_Modified, Date(2024, 5, 5, 12, 0, 0) - sek)
EndProcedure

Procedure.i Vergleichen(inhalt.i = #False)
  Protected *v.Vergleich = VglNeu(W + "/a", W + "/b", inhalt) : VglThread(*v) : ProcedureReturn *v
EndProcedure

Procedure.s Bild(*v.Vergleich)                             ; „a.txt=0 b.txt=1 “, sortiert
  Protected t.s, NewList z.s()
  ForEach *v\P() : AddElement(z()) : z() = *v\P()\Rel + "=" + Str(*v\P()\Art) : Next
  SortList(z(), #PB_Sort_Ascending) : ForEach z() : t + z() + " " : Next : ProcedureReturn t
EndProcedure

Procedure Tat(*v.Vergleich, rel.s, tat.i)
  ForEach *v\P() : If *v\P()\Rel = rel : *v\P()\Tat = tat : ProcedureReturn : EndIf : Next
  Assert(#False, "Eintrag fehlt: " + rel)
EndProcedure

ProcedureUnit Einordnung()
  Protected a.VglSeite, b.VglSeite
  a\Groesse = 5 : b\Groesse = 5 : a\Sek = 100000 : b\Sek = 100002 : Zahl(VglEinordnen(@a, @b, -2), #Vg_Gleich, "2 s (FAT)")
  b\Sek = 100003 : Zahl(VglEinordnen(@a, @b, -2), #Vg_Aelter, "3 s: drüben neuer") : b\Sek = 96400 : Zahl(VglEinordnen(@a, @b, -2), #Vg_Gleich, "genau 1 h (Sommerzeit)")
  b\Sek = 96000 : Zahl(VglEinordnen(@a, @b, -2), #Vg_Neuer, "hier neuer") : Zahl(VglEinordnen(@a, @b, 1), #Vg_Gleich, "gleicher Inhalt schlägt Datum")
  b\Sek = 100000 : b\Groesse = 6 : Zahl(VglEinordnen(@a, @b, -2), #Vg_Anders, "andere Größe") : b\Groesse = 5 : Zahl(VglEinordnen(@a, @b, 0), #Vg_Anders, "anderer Inhalt")
  Assert(Bool(Not VglErlaubt(#Vg_Aelter, #Vt_Ersetzen) And Not VglErlaubt(#Vg_Unklar, #Vt_Papierkorb) And Not VglErlaubt(#Vg_Fehlt, #Vt_Papierkorb)), "drüben Neueres und Unklares ist unantastbar")
EndProcedureUnit

ProcedureUnit VergleichBaum()
  Protected *v.Vergleich
  Anfang()
  Alt("a/fehlt.txt", "1", 0) : Alt("a/neu.txt", "neu", 0) : Alt("b/neu.txt", "alt", 5000) : Alt("a/alt.txt", "x", 5000) : Alt("b/alt.txt", "y", 0) : Alt("b/nurb.txt", "b", 0)
  Alt("a/anders.txt", "123", 0) : Alt("b/anders.txt", "1234", 0) : Alt("a/gleich.txt", "g", 0) : Alt("b/gleich.txt", "g", 1) : Datei("a/.DS_Store", "x") : Datei("b/Thumbs.db", "x")
  CreateDirectory(W + "/a/u") : CreateDirectory(W + "/b/u") : Alt("a/u/tief.txt", "t", 0) : CreateDirectory(W + "/a/ganz") : Alt("a/ganz/1.txt", "11", 0) : Alt("a/ganz/2.txt", "22", 0)
  Datei("a/typ", "x") : CreateDirectory(W + "/b/typ") : SysSymlink("ziel1", W + "/a/link") : SysSymlink("ziel2", W + "/b/link")
  *v = Vergleichen()
  Gleich(Bild(*v), "alt.txt=2 anders.txt=3 fehlt.txt=0 ganz=0 link=5 neu.txt=1 nurb.txt=4 typ=5 u/tief.txt=0 ", "Einordnung") : Zahl(*v\Gleich, 1, "gleiche")
  ForEach *v\P() : If *v\P()\Rel = "ganz" : Zahl(*v\P()\A\Zahl, 2, "Ordner zählt") : Zahl(*v\P()\A\Groesse, 4, "Größe") : EndIf : Next
  VglTauschen(*v) : Gleich(Bild(*v), "alt.txt=1 anders.txt=3 fehlt.txt=4 ganz=4 link=5 neu.txt=2 nurb.txt=0 typ=5 u/tief.txt=4 ", "Richtung getauscht") : VglFrei(*v)
EndProcedureUnit

ProcedureUnit InhaltUndNamen()
  Protected *v.Vergleich, nfc.s = "M" + Chr($FC) + "ll.txt", nfd.s = "Mu" + Chr($308) + "ll.txt"
  Anfang() : Alt("a/x.bin", "abc", 0) : Alt("b/x.bin", "abd", 0) : Alt("a/y.bin", "abc", 9000) : Alt("b/y.bin", "abc", 0)
  Alt("a/" + nfc, "ü", 0) : Alt("b/" + nfd, "ü", 0)
  *v = Vergleichen() : Gleich(Bild(*v), "y.bin=2 ", "ohne Inhalt: x gilt als gleich, Umlaut-Schreibweise egal") : VglFrei(*v)
  *v = Vergleichen(#True) : Gleich(Bild(*v), "x.bin=3 ", "mit Inhalt: x verschieden, y gleich") : VglFrei(*v)
  Alt("a/Foto.jpg", "1", 0) : Alt("b/foto.jpg", "22", 0) : *v = Vergleichen() : Assert(Bool(FindString(Bild(*v), "Foto.jpg=5") And Not FindString(Bild(*v), "foto.jpg=")), "nur Groß-/Kleinschreibung anders: ausgelassen " + Bild(*v)) : VglFrei(*v)
EndProcedureUnit

ProcedureUnit NichtLesbar()
  Protected *v.Vergleich
  Anfang() : CreateDirectory(W + "/a/zu") : CreateDirectory(W + "/b/zu") : Datei("a/zu/1.txt", "1") : Datei("b/zu/2.txt", "2") : CreateDirectory(W + "/b/baum") : CreateDirectory(W + "/b/baum/zu") : Datei("b/baum/zu/3.txt")
  SetFileAttributes(W + "/a/zu", 0) : SetFileAttributes(W + "/b/baum/zu", 0)
  *v = Vergleichen() : SetFileAttributes(W + "/a/zu", $1C0) : SetFileAttributes(W + "/b/baum/zu", $1C0)
  Gleich(Bild(*v), "baum=5 zu=5 ", "Unlesbares gilt nie als „fehlt“ oder „nur drüben“") : ForEach *v\P() : *v\P()\Tat = #Vt_Papierkorb : Next
  Zahl(VglAuftrag(*v), 0, "und lässt sich auch mit Gewalt nicht löschen") : VglFrei(*v)
EndProcedureUnit

ProcedureUnit AngleichenAlles()
  Protected *v.Vergleich, *a.Auftrag
  Anfang() : Alt("a/fehlt.txt", "1", 0) : Alt("a/neu.txt", "neu", 0) : Alt("b/neu.txt", "alt", 5000) : Alt("a/alt.txt", "x", 5000) : Alt("b/alt.txt", "y", 0) : Alt("b/weg.txt", "w", 0) : Alt("b/her.txt", "h", 0)
  CreateDirectory(W + "/a/ganz") : CreateDirectory(W + "/a/ganz/tief") : Alt("a/ganz/tief/1.txt", "11", 0)
  *v = Vergleichen() : Tat(*v, "weg.txt", #Vt_Papierkorb) : Tat(*v, "her.txt", #Vt_Zurueck) : Tat(*v, "alt.txt", #Vt_Ersetzen)      ; alt.txt: drüben neuer, darf nicht
  *a = VglAuftrag(*v) : VglFrei(*v) : AuftragSofort(*a)
  Gleich(Probleme(*a), "", "ohne Problem") : Zahl(*a\Status, #St_Fertig, "fertig") : Zahl(*a\DateienFertig, *a\DateienGesamt, "Zähler") : Zahl(*a\BytesFertig, *a\BytesGesamt, "Bytes")
  Gleich(Eintraege("b"), "alt.txt|fehlt.txt|ganz|her.txt|neu.txt", "drüben") : Gleich(Inhalt("b/neu.txt"), "neu", "ersetzt") : Gleich(Inhalt("b/alt.txt"), "y", "drüben Neueres unberührt") : Gleich(Inhalt("b/ganz/tief/1.txt"), "11", "Ordner")
  Gleich(Eintraege("korb"), "neu.txt|weg.txt", "Papierkorb") : Gleich(Inhalt("korb/neu.txt"), "alt", "alte Fassung im Papierkorb") : Gleich(Inhalt("a/her.txt"), "h", "zurückkopiert") : Zahl(Fragen, 0, "keine Rückfrage")
  *v = Vergleichen() : Gleich(Bild(*v), "alt.txt=2 ", "danach sind sie gleich") : VglFrei(*v)
EndProcedureUnit

ProcedureUnit InzwischenGeaendert()
  Protected *v.Vergleich, *a.Auftrag
  Anfang() : Alt("a/1.txt", "neu1", 0) : Alt("b/1.txt", "alt1", 5000) : Alt("a/2.txt", "neu2", 0) : Alt("b/2.txt", "alt2", 5000) : Alt("a/3.txt", "drei", 0) : Alt("b/4.txt", "vier", 0) : Alt("b/5.txt", "fünf", 0) : Alt("a/7.txt", "7", 0)
  CreateDirectory(W + "/b/6") : Alt("b/6/x.txt", "x", 0)
  *v = Vergleichen() : Tat(*v, "4.txt", #Vt_Papierkorb) : Tat(*v, "5.txt", #Vt_Papierkorb) : Tat(*v, "6", #Vt_Papierkorb) : *a = VglAuftrag(*v) : VglFrei(*v)
  Alt("a/1.txt", "gerade getippt", 0) : Alt("b/2.txt", "drüben getippt", 5000) : Datei("b/3.txt", "inzwischen da") : Datei("a/4.txt", "jetzt auch hier") : Alt("b/5.txt", "FÜNF", 0) : Datei("b/6/neu.txt", "neu") : DeleteFile(W + "/a/7.txt")
  AuftragSofort(*a)
  Zahl(ListSize(*a\Probleme()), 7, "jeder Fall gemeldet: " + Probleme(*a)) : Gleich(Eintraege("korb"), "", "nichts im Papierkorb") : Zahl(*a\DateienFertig, 0, "nichts getan") : Zahl(Fragen, 0, "keine Rückfrage")
  Gleich(Inhalt("b/1.txt") + Inhalt("b/2.txt") + Inhalt("b/3.txt") + Inhalt("b/4.txt") + Inhalt("b/5.txt") + Eintraege("b/6"), "alt1drüben getipptinzwischen davierFÜNFneu.txt|x.txt", "alles steht noch da")
EndProcedureUnit

ProcedureUnit OhnePapierkorb()
  Protected *v.Vergleich, *a.Auftrag, i
  For i = 0 To 1
    Anfang() : KorbAn = #False : Antwort = IIfI(i, #A_Ja, #A_Nein)
    Alt("a/1.txt", "neu1", 0) : Alt("b/1.txt", "alt1", 5000) : Alt("a/2.txt", "neu2", 0) : Alt("b/2.txt", "alt2", 5000) : Alt("b/3.txt", "3", 0) : Alt("b/4.txt", "4", 0)
    *v = Vergleichen() : Tat(*v, "3.txt", #Vt_Papierkorb) : Tat(*v, "4.txt", #Vt_Papierkorb) : *a = VglAuftrag(*v) : VglFrei(*v) : AuftragSofort(*a)
    Zahl(Fragen, 2, "je einmal für Ersetzen und Löschen gefragt")
    If i : Gleich(Eintraege("b") + Inhalt("b/1.txt") + Inhalt("b/2.txt"), "1.txt|2.txt" + "neu1neu2", "mit Ja endgültig") : Gleich(Probleme(*a), "", "ohne Problem")
    Else : Gleich(Eintraege("b") + Inhalt("b/1.txt") + Inhalt("b/2.txt"), "1.txt|2.txt|3.txt|4.txt" + "alt1alt2", "ohne Ja bleibt alles, keine Zwischendatei") : Zahl(ListSize(*a\Probleme()), 4, "gemeldet") : EndIf
  Next
EndProcedureUnit

ProcedureUnit AenderungWaehrendDerRueckfrage()             ; ohne Papierkorb, Antwort „Ja, endgültig“ – aber inzwischen ist etwas anderes da
  Protected *v.Vergleich, *a.Auftrag, i
  For i = 1 To 5
    Anfang() : KorbAn = #False : Antwort = #A_Ja : InDerFrage = i : DeleteFile(W + "/a/1.txt")
    If i = 1 : Alt("a/1.txt", "neu1", 0) : EndIf
    Alt("b/1.txt", "alt1", 5000)
    *v = Vergleichen() : If i > 1 : Tat(*v, "1.txt", #Vt_Papierkorb) : EndIf : *a = VglAuftrag(*v) : VglFrei(*v) : AuftragSofort(*a) : If i = 5 : SetFileAttributes(W + "/a", $1C0) : EndIf
    Zahl(Fragen, 1, "gefragt") : Zahl(ListSize(*a\Probleme()), 1, "gemeldet: " + Probleme(*a))
    Gleich(Eintraege("b") + "=" + Inhalt("b/1.txt"), "1.txt=" + StringField("ganz neu|alt1|alt1|getippt|alt1", i, "|"), "Fall " + Str(i) + ": nichts verloren")
    If i = 3 : RenameFile(W + "/abgezogen", W + "/a") : EndIf
  Next
EndProcedureUnit

ProcedureUnit UeberVerknuepfung()                          ; beide Ordner sind über einen Link geöffnet
  Protected *v.Vergleich, *a.Auftrag
  Anfang() : Alt("a/1.txt", "1", 0) : SysSymlink(W + "/a", W + "/la") : SysSymlink(W + "/b", W + "/lb")
  *v = VglNeu(W + "/la", W + "/lb", #False) : VglThread(*v) : *a = VglAuftrag(*v) : VglFrei(*v) : AuftragSofort(*a)
  Gleich(Probleme(*a) + Inhalt("b/1.txt"), "1", "kopiert")
EndProcedureUnit

ProcedureUnit WurzelWeg()                                  ; Quelllaufwerk abgezogen: Dann sieht alles wie „nur drüben“ aus
  Protected *v.Vergleich, *a.Auftrag
  Anfang() : Alt("b/1.txt", "1", 0) : *v = Vergleichen() : Tat(*v, "1.txt", #Vt_Papierkorb) : *a = VglAuftrag(*v) : VglFrei(*v)
  RenameFile(W + "/a", W + "/abgezogen") : AuftragSofort(*a) : Gleich(Eintraege("b"), "1.txt", "nichts gelöscht") : Zahl(ListSize(*a\Probleme()), 1, "gemeldet")
  CreateDirectory(W + "/x") : CreateDirectory(W + "/x/y") : Assert(Bool(VglHindernis(W + "/x", W + "/x/y") <> "" And VglHindernis(W + "/x", W + "/x") <> "" And VglHindernis(W + "/x", W + "/gibtsnicht") <> "" And VglHindernis(W + "/x", W + "/b") = ""), "verschachtelt, gleich oder weg: kein Vergleich")
EndProcedureUnit
