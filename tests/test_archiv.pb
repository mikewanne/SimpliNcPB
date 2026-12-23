; Tests für archiv.pbi (Archive wie Ordner ansehen) und das Auspacken mit Auswahl aus auftraege.pbi.
; Archive entstehen im Test selbst: /usr/bin/zip und /usr/bin/tar; böse Namen, Link-Einträge und Zwischenordner ohne
; eigenen Eintrag baut python3 (zipfile/tarfile). Alles liegt in einem Wegwerf-Ordner unter GetTemporaryDirectory()
; mit Präfix simplinc-pb-; den privaten Zwischenordner des Moduls räumt ArcAufraeumen nach jedem Test weg.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/eintraege.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/kern/leser.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/auftraege.pbi"
XIncludeFile "../src/kern/beobachter.pbi"
XIncludeFile "../src/kern/vorschau.pbi"
XIncludeFile "../src/kern/archiv.pbi"
PureUnitOptions(ThreadOnly, MainCode)
UseZipPacker()
UseLzmaPacker()
UseTarPacker()
UseCRC32Fingerprint()

Global T.s, ShCode.i, FrageAnzahl.i, FrageAntwort.i

; --- Helfer ----------------------------------------------------------------------------------------------------------
Procedure Datei(pfad.s, inhalt.s)
  Protected f = CreateFile(#PB_Any, pfad)
  If f : WriteString(f, inhalt, #PB_UTF8) : CloseFile(f) : EndIf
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

; Führt Python-Zeilen (durch „~“ getrennt) im Testordner aus
Procedure Python(zeilen.s)
  Protected f = CreateFile(#PB_Any, T + "bau.py"), i, aus.s
  WriteStringN(f, "import zipfile, tarfile, io, os", #PB_UTF8)
  For i = 1 To CountString(zeilen, "~") + 1
    WriteStringN(f, StringField(zeilen, i, "~"), #PB_UTF8)
  Next
  CloseFile(f)
  aus = Sh("cd '" + T + "' && python3 bau.py")
  Assert(Bool(ShCode = 0), "python3: " + aus)
EndProcedure

; Quellbaum unter T/q
Procedure Baum()
  Protected q.s = T + "q/"
  CreateDirectory(q + "leer") : CreateDirectory(q + "unter") : CreateDirectory(q + "unter/tief")
  CreateDirectory(q + "Ordner Ü") : CreateDirectory(q + "ab") : CreateDirectory(q + "abc") : CreateDirectory(q + ".config")
  Datei(q + "a.txt", "Hallo Welt")
  Datei(q + ".geheim", "x")
  Datei(q + ".config/k.txt", "k")
  Datei(q + "Ordner Ü/Größe.txt", "Umlaute")
  Datei(q + "unter/b.txt", "bbb")
  Datei(q + "unter/tief/c.txt", "cc")
  Datei(q + "ab/x.txt", "x")
  Datei(q + "abc/y.txt", "y")
EndProcedure

Procedure.s ZipBauen(name.s, schalter.s = "")
  Protected aus.s = Sh("cd '" + T + "q' && /usr/bin/zip -qr " + schalter + " '../" + name + "' .")
  Assert(Bool(ShCode = 0), "zip: " + aus)
  ProcedureReturn T + name
EndProcedure

Procedure.s TarBauen(name.s, schalter.s)
  Protected aus.s = Sh("cd '" + T + "q' && COPYFILE_DISABLE=1 /usr/bin/tar " + schalter + " '../" + name + "' .")
  Assert(Bool(ShCode = 0), "tar: " + aus)
  ProcedureReturn T + name
EndProcedure

Procedure.s SiebenBauen(name.s)
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux                ; das tar von Linux kann kein 7z
    Protected aus.s = Sh("cd '" + T + "q' && 7z a -bd '../" + name + "' .")
    Assert(Bool(ShCode = 0), "7z: " + aus)
    ProcedureReturn T + name
  CompilerElse
    ProcedureReturn TarBauen(name, "--format 7zip -cf")
  CompilerEndIf
EndProcedure

; Ordnerinhalt über LeserLesen, sortiert: „D name“, „F name größe“, „L name“, mit „;“ verbunden; sonst „FEHLER: …“
Procedure.s Liste(pfad.s, versteckte.i = #False)
  Protected *a.LeseAuftrag = AllocateStructure(LeseAuftrag), s.s
  NewList z.s()
  *a\Pfad = pfad : *a\Versteckte = versteckte
  LeserLesen(*a)
  If *a\Fehler <> ""
    s = "FEHLER: " + *a\Fehler
  Else
    ForEach *a\Eintraege()
      AddElement(z())
      Select *a\Eintraege()\Typ
        Case #Typ_Ordner : z() = "D " + *a\Eintraege()\Name
        Case #Typ_Datei : z() = "F " + *a\Eintraege()\Name + " " + Str(*a\Eintraege()\Groesse)
        Case #Typ_Link : z() = "L " + *a\Eintraege()\Name
        Default : z() = "? " + *a\Eintraege()\Name
      EndSelect
    Next
    SortList(z(), #PB_Sort_Ascending)
    ForEach z()
      If s <> "" : s + ";" : EndIf
      s + z()
    Next
  EndIf
  FreeStructure(*a)
  ProcedureReturn s
EndProcedure

; Das tar-Lesen liefert Umlaute zerlegt (NFD, „U“ + Chr($308)); zum Vergleichen wieder zusammensetzen
Procedure.s Zusammen(s.s)
  ProcedureReturn ReplaceString(ReplaceString(s, "U" + Chr($308), "Ü"), "o" + Chr($308), "ö")
EndProcedure

Procedure Gleich(ist.s, soll.s, was.s)
  Assert(Bool(ist = soll), was + ": ist [" + ist + "] soll [" + soll + "]")
EndProcedure

; Alles unter wurzel, sortiert und relativ; Ordner mit „/“, Links mit „@“
Procedure.s BaumListe(wurzel.s, rel.s = "")
  Protected v = ExamineDirectory(#PB_Any, wurzel + rel, "*"), n.s, s.s, st.SysStat
  NewList z.s()
  If v
    While NextDirectoryEntry(v)
      n = DirectoryEntryName(v)
      If n <> "." And n <> ".." : AddElement(z()) : z() = n : EndIf
    Wend
    FinishDirectory(v)
  EndIf
  SortList(z(), #PB_Sort_Ascending)
  ForEach z()
    If SysInfo(wurzel + rel + z(), @st)
      Select SysTyp(@st)
        Case #SYS_S_IFDIR : s + rel + z() + "/;" + BaumListe(wurzel, rel + z() + "/")
        Case #SYS_S_IFLNK : s + rel + z() + "@;"
        Default : s + rel + z() + ";"
      EndSelect
    EndIf
  Next
  ProcedureReturn s
EndProcedure

Procedure.s Holen(pfad.s, max.q = 0)
  Protected f.String, ziel.s = ArcDatei(pfad, max, @f)
  If ziel = "" : ProcedureReturn "FEHLER: " + f\s : EndIf
  ProcedureReturn ziel
EndProcedure

Procedure.i TestFrage(*a.Auftrag, *f.Frage)
  FrageAnzahl + 1
  ProcedureReturn FrageAntwort
EndProcedure

; Auspacken nach T/z mit Auswahl (Namen durch „;“ getrennt)
Procedure.i Auspacken(archiv.s, wahl.s)
  Protected *a.Auftrag, i
  NewList q.s()
  AddElement(q()) : q() = archiv
  *a = AuftragNeu(#Art_Auspacken, T + "z", q())
  For i = 1 To CountString(wahl, ";") + 1
    *a\Auswahl(StringField(wahl, i, ";")) = 1
  Next
  AuftragSofort(*a)
  ProcedureReturn *a
EndProcedure

Procedure.s Probleme(*a.Auftrag)
  Protected s.s
  ForEach *a\Probleme() : s + " | " + *a\Probleme() : Next
  ProcedureReturn s
EndProcedure

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Ordner()
  T = GetTemporaryDirectory() + "simplinc-pb-arctest-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + "/"
  CreateDirectory(T) : CreateDirectory(T + "q") : CreateDirectory(T + "z")
  LeserArchiv = @ArcLesen() : SigArchiv = @ArcSignatur()
  AuftragJournalDatei = T + "journal.json"
  ClearMap(JournalOffen())
  AuftragSchonend = #False
  AuftragFenster = -1
  AuftragFrageHandler = @TestFrage()
  FrageAnzahl = 0 : FrageAntwort = #A_Abbrechen
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  ArcAufraeumen()
  If StartsWith(T, GetTemporaryDirectory() + "simplinc-pb-")
    Sh("chmod -R u+rwx '" + T + "'")
    DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

; === Pfade ===============================================================================================================
ProcedureUnit Teilen_Pfade_durch_Archive()
  Protected a.String, i.String, zip.s
  Baum()
  zip = ZipBauen("paket.ZIP")
  Assert(Bool(ArcTeilen(T + "q/a.txt", @a, @i) = #False), "normaler Pfad")
  Assert(Bool(ArcIst(T + "q") = #False), "normaler Ordner")
  Assert(Bool(ArcIst(T + "fehlt.zip/unter") = #False), "fehlendes Archiv")
  Assert(ArcTeilen(zip, @a, @i), "Archiv selbst")
  Gleich(a\s + "|" + i\s, zip + "|", "Archiv selbst")
  Assert(ArcTeilen(T + "/paket.ZIP//unter/tief/", @a, @i), "Pfad darin")
  Gleich(a\s + "|" + i\s, zip + "|unter/tief", "Pfad darin, doppelte Schrägstriche")
  Gleich(ArcEchterOrdner(zip + "/unter/tief"), Left(T, Len(T) - 1), "echter Ordner im Archiv")
  Gleich(ArcEchterOrdner(T + "q"), T + "q", "echter Ordner außerhalb")
EndProcedureUnit

ProcedureUnit Ordner_namens_zip_und_Endungen()
  Protected a.String, i.String
  CreateDirectory(T + "q/x.zip") : Datei(T + "q/x.zip/in.txt", "1")
  Assert(Bool(ArcTeilen(T + "q/x.zip", @a, @i) = #False), "Ordner x.zip ist kein Archiv")
  Assert(Bool(ArcTeilen(T + "q/x.zip/in.txt", @a, @i) = #False), "auch nicht für Pfade darin")
  Gleich(Liste(T + "q/x.zip"), "F in.txt 1", "wird als Ordner gelesen")
  Sh("cd '" + T + "q/x.zip' && /usr/bin/zip -q ../x.zip/y.zip in.txt")
  Assert(ArcTeilen(T + "q/x.zip/y.zip/in.txt", @a, @i), "Archiv im Ordner x.zip")
  Gleich(a\s + "|" + i\s, T + "q/x.zip/y.zip|in.txt", "erst beim echten Archiv geteilt")
  Assert(Bool(ArcEndung("a.zip") And ArcEndung("A.7Z") And ArcEndung("a.tar") And ArcEndung("a.tar.gz")), "Endungen 1")
  Assert(Bool(ArcEndung("a.TGZ") And ArcEndung("a.tar.bz2") And ArcEndung("a.tbz2")), "Endungen 2")
  Assert(Bool(Not ArcEndung("a.tar.xz") And Not ArcEndung("a.txz") And Not ArcEndung("a.rar") And Not ArcEndung("a.txt") And Not ArcEndung("a.gz")), "nicht betretbar")
EndProcedureUnit

; === Lesen ===============================================================================================================
ProcedureUnit Zip_Wurzel_Unterordner_Umlaute_versteckt_Datum()
  Protected zip.s, *a.LeseAuftrag = AllocateStructure(LeseAuftrag), gefunden
  Baum()
  Sh("touch -t 202001020304.06 '" + T + "q/a.txt'")
  zip = ZipBauen("a.zip")
  Gleich(Liste(zip), "D Ordner Ü;D ab;D abc;D leer;D unter;F a.txt 10", "Wurzel ohne versteckte")
  Gleich(Liste(zip + "/"), "D Ordner Ü;D ab;D abc;D leer;D unter;F a.txt 10", "Wurzel mit Schrägstrich")
  Gleich(Liste(zip, #True), "D .config;D Ordner Ü;D ab;D abc;D leer;D unter;F .geheim 1;F a.txt 10", "Wurzel mit versteckten")
  Gleich(Liste(zip + "/unter"), "D tief;F b.txt 3", "Unterordner")
  Gleich(Liste(zip + "/unter/tief"), "F c.txt 2", "tiefer")
  Gleich(Liste(zip + "/leer"), "", "leerer Ordner ist kein Fehler")
  Gleich(Liste(zip + "/Ordner Ü"), "F Größe.txt 7", "Umlaute")
  *a\Pfad = zip
  LeserLesen(*a)
  ForEach *a\Eintraege()
    If *a\Eintraege()\Name = "a.txt"
      gefunden = #True
      Gleich(FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", *a\Eintraege()\Datum), "2020-01-02 03:04:06", "Datum aus dem ZIP")
    EndIf
  Next
  Assert(gefunden, "a.txt gelistet")
  FreeStructure(*a)
EndProcedureUnit

ProcedureUnit Zip_ohne_Ordnereintraege_und_boese_Namen()
  Protected zip.s = T + "p.zip"
  Python("z = zipfile.ZipFile('p.zip', 'w')~" +
         "for n in ['tief/er/datei.txt', '../boese.txt', '/absolut.txt', 'tief/../../raus.txt', 'gut.txt', 'tief/.h/x']:~" +
         "    z.writestr(zipfile.ZipInfo(n), 'abc')~" +
         "z.close()")
  Gleich(Liste(zip, #True), "D tief;F gut.txt 3", "Wurzel: böse Namen fehlen")
  Gleich(Liste(zip + "/tief"), "D er", "Zwischenordner aus den Namen")
  Gleich(Liste(zip + "/tief", #True), "D .h;D er", "mit verstecktem Zwischenordner")
  Gleich(Liste(zip + "/tief/er"), "F datei.txt 3", "Datei im impliziten Ordner")
  Assert(Bool(ArcArt(zip + "/boese.txt", #Null) = -1 And ArcArt(zip + "/absolut.txt", #Null) = -1 And ArcArt(zip + "/raus.txt", #Null) = -1), "auch ArcArt kennt sie nicht")
EndProcedureUnit

ProcedureUnit Fehlertexte_unbekannter_Ordner_und_kaputtes_Zip()
  Protected zip.s, s.s
  Baum()
  zip = ZipBauen("a.zip")
  Gleich(Liste(zip + "/gibtsnicht"), "FEHLER: Diesen Ordner gibt es im Archiv nicht", "unbekannter Ordner")
  Gleich(Liste(zip + "/a.txt"), "FEHLER: Diesen Ordner gibt es im Archiv nicht", "Datei ist kein Ordner")
  Gleich(Liste(zip + "/unt"), "FEHLER: Diesen Ordner gibt es im Archiv nicht", "Namensanfang reicht nicht")
  Sh("head -c 300 '" + zip + "' > '" + T + "kurz.zip'")
  s = Liste(T + "kurz.zip")
  Assert(Bool(Left(s, 7) = "FEHLER:" And FindString(s, "nicht lesbar")), "abgeschnittenes ZIP: " + s)
  Datei(T + "muell.zip", "das ist kein Archiv")
  s = Liste(T + "muell.zip")
  Assert(Bool(Left(s, 7) = "FEHLER:"), "Textdatei mit Endung zip: " + s)
EndProcedureUnit

ProcedureUnit Tar_gz_von_usr_bin_tar()
  Protected tgz.s, z.s, ordner.s, datei.s
  Baum()
  tgz = TarBauen("a.tar.gz", "-czf")
  Gleich(Zusammen(Liste(tgz)), "D Ordner Ü;D ab;D abc;D leer;D unter;F a.txt 10", "Wurzel")
  Gleich(Zusammen(Liste(tgz, #True)), "D .config;D Ordner Ü;D ab;D abc;D leer;D unter;F .geheim 1;F a.txt 10", "mit versteckten")
  Gleich(Liste(tgz + "/unter"), "D tief;F b.txt 3", "Unterordner")
  ; wie die Oberfläche: Pfad aus den gelisteten Namen bauen
  ordner = Mid(StringField(Liste(tgz), 1, ";"), 3)
  datei = StringField(Liste(tgz + "/" + ordner), 2, " ")
  Gleich(Zusammen(datei), "Größe.txt", "Umlaute im Unterordner")
  z = Holen(tgz + "/" + ordner + "/" + datei)
  Gleich(Inhalt(z), "Umlaute", "Inhalt aus tar.gz (" + z + ")")
  z = Holen(tgz + "/unter/tief/c.txt")
  Gleich(Inhalt(z), "cc", "zweite Datei (" + z + ")")
EndProcedureUnit

; Wie auf APFS: Ein getippter oder gemerkter Pfad (zusammengesetzte Umlaute) muss denselben Eintrag finden
ProcedureUnit Tar_getippter_Pfad_mit_Umlauten()
  Protected tgz.s
  Baum()
  tgz = TarBauen("a.tar.gz", "-czf")
  Gleich(Zusammen(Liste(tgz + "/Ordner Ü")), "F Größe.txt 7", "Ordner mit getipptem Ü")
  Gleich(Inhalt(Holen(tgz + "/Ordner Ü/Größe.txt")), "Umlaute", "Datei mit getipptem Ü und ö")
  Gleich(Zusammen(Liste(SiebenBauen("a.7z") + "/Ordner Ü")), "F Größe.txt 7", "dasselbe in 7z")
EndProcedureUnit

ProcedureUnit Siebenzip_lesen_und_holen()
  Protected sz.s, z.s
  Baum()
  sz = SiebenBauen("a.7z")
  Gleich(Liste(sz + "/unter"), "D tief;F b.txt 3", "Unterordner")
  z = Holen(sz + "/unter/tief/c.txt")
  Gleich(Inhalt(z), "cc", "Inhalt aus 7z (" + z + ")")
EndProcedureUnit

ProcedureUnit Signatur_folgt_dem_Archiv()
  Protected zip.s, s1.s, s2.s
  Baum()
  zip = ZipBauen("a.zip")
  s1 = SignaturBilden(zip + "/unter")
  Assert(Bool(s1 <> "" And s1 <> "WEG"), "Signatur im Archiv: " + s1)
  Gleich(SignaturBilden(zip + "/unter"), s1, "unverändert stabil")
  Datei(T + "q/neu.txt", "neu")
  ZipBauen("a.zip")
  s2 = SignaturBilden(zip + "/unter")
  Assert(Bool(s2 <> "" And s2 <> "WEG" And s2 <> s1), "geändert: " + s1 + " / " + s2)
  Assert(Bool(FindString(Liste(zip), "F neu.txt 3")), "neuer Inhalt wird gelesen, nicht das gemerkte Verzeichnis")
  DeleteFile(zip)
  Gleich(SignaturBilden(zip + "/unter"), "WEG", "Archiv weg")
  Gleich(SignaturBilden(zip), "WEG", "Wurzel weg")
EndProcedureUnit

ProcedureUnit Art_eines_Eintrags()
  Protected zip.s = T + "p.zip", g.q
  Python("z = zipfile.ZipFile('p.zip', 'w')~z.writestr('o/u/d.txt', 'vier')~z.writestr('o/ab.txt', 'x')~z.close()")
  Assert(Bool(ArcArt(zip, @g) = #Typ_Ordner), "Archiv selbst")
  Assert(Bool(ArcArt(zip + "/o", @g) = #Typ_Ordner), "impliziter Ordner")
  Assert(Bool(ArcArt(zip + "/o/u", @g) = #Typ_Ordner), "tiefer impliziter Ordner")
  Assert(Bool(ArcArt(zip + "/o/u/d.txt", @g) = #Typ_Datei And g = 4), "Datei mit Größe " + Str(g))
  Assert(Bool(ArcArt(zip + "/o/a", @g) = -1), "Namensanfang ist kein Eintrag")
  Assert(Bool(ArcArt(T + "q", @g) = -1), "außerhalb eines Archivs")
EndProcedureUnit

; === Datei holen =========================================================================================================
ProcedureUnit Datei_holen_nur_lesbar_im_privaten_Ordner()
  Protected zip.s, z.s, ordner.s, st.SysStat
  Baum()
  zip = ZipBauen("a.zip")
  z = Holen(zip + "/unter/tief/c.txt")
  Gleich(Inhalt(z), "cc", "Inhalt (" + z + ")")
  Gleich(PfadName(z), "c.txt", "Name bleibt")
  Assert(Bool(StartsWith(z, GetTemporaryDirectory() + "simplinc-pb-archiv-")), "im Zwischenordner: " + z)
  Assert(SysInfo(z, @st), "lstat Datei")
  Assert(Bool(SysTyp(@st) = #SYS_S_IFREG And (st\Mode & $92) = 0), "nur lesbar, Rechte " + Str(st\Mode & $1FF))
  ordner = PfadEltern(PfadEltern(z))
  Assert(SysInfo(ordner, @st), "lstat Ordner")
  Assert(Bool((st\Mode & $1FF) = $1C0), "Zwischenordner 0700, ist " + Str(st\Mode & $1FF))
  Gleich(Holen(zip + "/unter/tief/c.txt"), z, "zweiter Aufruf liefert denselben Pfad")
  Datei(T + "q/unter/tief/c.txt", "geändert und länger")
  ZipBauen("a.zip")
  Gleich(Inhalt(Holen(zip + "/unter/tief/c.txt")), "geändert und länger", "nach Änderung des Archivs neu gepackt")
EndProcedureUnit

ProcedureUnit Datei_holen_Grenze_und_verschluesselt()
  Protected zip.s, s.s, geheim.s
  Baum()
  zip = ZipBauen("a.zip")
  s = Holen(zip + "/a.txt", 9)
  Assert(Bool(FindString(s, "FEHLER:") = 1 And FindString(s, "zu groß")), "über der Grenze: " + s)
  Gleich(Inhalt(Holen(zip + "/a.txt", 10)), "Hallo Welt", "genau an der Grenze")
  Assert(Bool(FindString(Holen(zip + "/unter"), "FEHLER:") = 1), "Ordner ist keine Datei")
  Assert(Bool(FindString(Holen(zip + "/nix"), "FEHLER:") = 1), "fehlender Eintrag")
  ArcAufraeumen()
  Datei(T + "q/lang.txt", RSet("", 4000, "G"))
  geheim = ZipBauen("g.zip", "-P kennwort")
  s = Holen(geheim + "/lang.txt")
  Assert(Bool(FindString(s, "FEHLER:") = 1), "verschlüsselt: " + s)
  s = Holen(geheim + "/a.txt")
  Assert(Bool(FindString(s, "FEHLER:") = 1), "verschlüsselt, ungepackt gespeichert: " + s)
  If ArcOrdner <> ""
    s = BaumListe(ArcOrdner + "/")
    Assert(Bool(FindString(s, ".txt") = 0), "keine Datei liegen geblieben: " + s)
  EndIf
EndProcedureUnit

ProcedureUnit Aufraeumen_loescht_alles()
  Protected zip.s, z1.s, z2.s, ordner.s
  Baum()
  zip = ZipBauen("a.zip")
  z1 = Holen(zip + "/a.txt") : z2 = Holen(zip + "/unter/b.txt")
  Assert(Bool(FileSize(z1) = 10 And FileSize(z2) = 3), "beide da")
  ordner = PfadEltern(PfadEltern(z1))
  ArcAufraeumen()
  Assert(Bool(FileSize(ordner) = -1), "Zwischenordner samt nur lesbarer Dateien weg")
  Gleich(Inhalt(Holen(zip + "/a.txt")), "Hallo Welt", "danach wieder holbar")
EndProcedureUnit

; === Link-Einträge =======================================================================================================
ProcedureUnit Link_Eintraege_im_Zip()
  Protected zip.s = T + "l.zip", *a.Auftrag
  Datei(T + "fremd.txt", "FREMDES GEHEIMNIS")
  Python("z = zipfile.ZipFile('l.zip', 'w')~i = zipfile.ZipInfo('o/link')~i.create_system = 3~i.external_attr = 0o120777 << 16~" +
         "z.writestr(i, os.path.abspath('fremd.txt'))~z.writestr('o/echt.txt', 'echt')~z.close()")
  Gleich(Liste(zip + "/o"), "F echt.txt 4;L link", "Link als Link gezeigt")
  Assert(Bool(FindString(Holen(zip + "/o/link"), "FEHLER:") = 1), "Link wird nicht geholt")
  Gleich(Inhalt(Holen(zip + "/o/echt.txt")), "echt", "Datei nach dem Link holbar")
  *a = Auspacken(zip, "o")
  Gleich(BaumListe(T + "z/"), "o/;o/echt.txt;", "Auspacken legt keinen Link an")
EndProcedureUnit

; Zwei Namen für dieselbe Datei: Im TAR steht der Inhalt nur beim ersten, der zweite hat dort die Größe 0
ProcedureUnit Hardlink_und_Datum_im_Tar()
  Protected tar.s = T + "h.tar.gz", z.s, NewList e.Eintrag(), n
  Python("t = tarfile.open('h.tar.gz', 'w:gz', format=tarfile.USTAR_FORMAT)~i = tarfile.TarInfo('o/eins.txt')~i.size = 5~i.mtime = 1700000000~" +
         "t.addfile(i, io.BytesIO(b'inhal'))~i = tarfile.TarInfo('o/zwei.txt')~i.type = tarfile.LNKTYPE~i.linkname = 'o/eins.txt'~i.mtime = 1700000000~" +
         "t.addfile(i)~t.close()")
  Gleich(Liste(tar + "/o"), "F eins.txt 5;F zwei.txt 5", "beide mit richtiger Größe")
  z = Holen(tar + "/o/zwei.txt")
  Gleich(Inhalt(z), "inhal", "Inhalt über den zweiten Namen (" + z + ")")
  Gleich(PfadName(z), "zwei.txt", "Zwischenkopie heißt wie der Eintrag")
  Gleich(ArcInhalt(tar, "o", #False, e()), "", "lesbar")
  ForEach e() : If e()\Datum = SysOrtszeit(1700000000) : n + 1 : EndIf : Next
  Gleich(Str(n), "2", "Änderungsdatum aus dem TAR in Ortszeit")
EndProcedureUnit

ProcedureUnit Link_Eintraege_im_Tar()
  Protected tar.s = T + "l.tar", z.s, s.s, st.SysStat, *a.Auftrag
  Datei(T + "fremd.txt", "FREMDES GEHEIMNIS")
  Python("t = tarfile.open('l.tar', 'w', format=tarfile.USTAR_FORMAT)~i = tarfile.TarInfo('o/link')~i.type = tarfile.SYMTYPE~" +
         "i.linkname = os.path.abspath('fremd.txt')~t.addfile(i)~i = tarfile.TarInfo('o/echt.txt')~i.size = 4~" +
         "t.addfile(i, io.BytesIO(b'echt'))~t.close()")
  s = Liste(tar + "/o")
  Assert(Bool(FindString(s, "F echt.txt 4")), "Datei neben dem Link: " + s)
  Assert(Bool(FindString(s, "L link")), "Link als Link gezeigt: " + s)
  z = Holen(tar + "/o/link")
  Assert(Bool(Left(z, 7) = "FEHLER:"), "ein Link lässt sich nicht als Datei holen: " + z)
  If Left(z, 7) <> "FEHLER:"
    Assert(Bool(SysInfo(z, @st) And SysTyp(@st) <> #SYS_S_IFLNK), "Zwischenkopie darf kein Link sein: " + z + " → " + SysLinkZiel(z))
    Assert(Bool(Inhalt(z) <> "FREMDES GEHEIMNIS"), "kein fremder Inhalt über den Link")
  EndIf
  *a = Auspacken(tar, "o")
  s = BaumListe(T + "z/")
  Assert(Bool(FindString(s, "@") = 0), "Auspacken legt keinen Link an: " + s + Probleme(*a))
  Gleich(Inhalt(T + "z/o/echt.txt"), "echt", "echte Datei ausgepackt")
  Gleich(Inhalt(T + "fremd.txt"), "FREMDES GEHEIMNIS", "Ziel des Links unberührt")
EndProcedureUnit

; === Auspacken mit Auswahl ===============================================================================================
ProcedureUnit Auswahlname()
  Protected *a.Auftrag
  NewList q.s()
  *a = AuftragNeu(#Art_Auspacken, T, q())
  Gleich(AuftragAuswahlName(*a, "x/y"), "x/y", "ohne Auswahl unverändert")
  *a\Auswahl("unter/tief") = 1 : *a\Auswahl("ab") = 1
  Gleich(AuftragAuswahlName(*a, "unter/tief"), "tief", "der Eintrag selbst")
  Gleich(AuftragAuswahlName(*a, "unter/tief/n/c.txt"), "tief/n/c.txt", "Inhalt")
  Gleich(AuftragAuswahlName(*a, "ab/x.txt"), "ab/x.txt", "Ordner an der Wurzel")
  Gleich(AuftragAuswahlName(*a, "abc/y.txt"), "", "ab trifft nicht abc")
  Gleich(AuftragAuswahlName(*a, "unter/tiefer"), "", "tief trifft nicht tiefer")
  Gleich(AuftragAuswahlName(*a, "unter"), "", "der Elternordner ist nicht gewählt")
  Gleich(AuftragAuswahlName(*a, "z/ab/x"), "", "gilt nur ab der Wurzel")
  Gleich(AuftragAuswahlName(*a, ""), "", "leer bleibt leer")
EndProcedureUnit

ProcedureUnit Auspacken_Datei_und_Ordner_gewaehlt()
  Protected zip.s, *a.Auftrag
  Baum()
  zip = ZipBauen("a.zip")
  *a = Auspacken(zip, "unter/tief/c.txt;ab;Ordner Ü")
  Assert(Bool(*a\Status = #St_Fertig), "Status " + Str(*a\Status) + Probleme(*a))
  Gleich(BaumListe(T + "z/"), "Ordner Ü/;Ordner Ü/Größe.txt;ab/;ab/x.txt;c.txt;", "nur das Gewählte, ab dem Eintrag")
  Gleich(Inhalt(T + "z/c.txt"), "cc", "Inhalt")
  Assert(Bool(*a\DateienGesamt = 3 And *a\DateienFertig = 3), "Zähler " + Str(*a\DateienFertig) + "/" + Str(*a\DateienGesamt))
  Assert(Bool(*a\BytesGesamt = 10 And *a\BytesFertig = 10), "Bytes " + Str(*a\BytesFertig) + "/" + Str(*a\BytesGesamt))
  Assert(Bool(FrageAnzahl = 0), "keine Frage")
EndProcedureUnit

ProcedureUnit Auspacken_Auswahl_uebergeht_boese_Eintraege()
  Protected zip.s = T + "p.zip", *a.Auftrag
  Python("z = zipfile.ZipFile('p.zip', 'w')~" +
         "for n in ['../boese.txt', '/absolut.txt', 'o/../../raus.txt', 'o/er/d.txt', 'gut.txt']:~" +
         "    z.writestr(zipfile.ZipInfo(n), 'abc')~" +
         "z.close()")
  *a = Auspacken(zip, "o/er")
  Assert(Bool(*a\Status = #St_Fertig And ListSize(*a\Probleme()) = 0), "keine Probleme: " + Probleme(*a))
  Gleich(BaumListe(T + "z/"), "er/;er/d.txt;", "impliziter Ordner unter seinem Namen")
  Assert(Bool(FileSize(T + "boese.txt") = -1 And FileSize(T + "raus.txt") = -1), "nichts außerhalb")
  Assert(Bool(*a\DateienGesamt = 1), "gezählt " + Str(*a\DateienGesamt))
EndProcedureUnit

ProcedureUnit Auspacken_Auswahl_Konflikt_nur_mit_Ersetzen()
  Protected zip.s, *a.Auftrag
  Baum()
  zip = ZipBauen("a.zip")
  Datei(T + "z/b.txt", "VORHANDEN")
  FrageAntwort = #A_Ueberspringen
  *a = Auspacken(zip, "unter/b.txt")
  Gleich(Inhalt(T + "z/b.txt"), "VORHANDEN", "Überspringen lässt die Datei")
  Assert(Bool(FrageAnzahl = 1), "einmal gefragt")
  FrageAntwort = #A_Abbrechen
  *a = Auspacken(zip, "unter/b.txt")
  Gleich(Inhalt(T + "z/b.txt"), "VORHANDEN", "Abbrechen lässt die Datei")
  FrageAntwort = #A_Ersetzen
  *a = Auspacken(zip, "unter/b.txt")
  Gleich(Inhalt(T + "z/b.txt"), "bbb", "Ersetzen überschreibt")
  Assert(Bool(FrageAnzahl = 3), "Fragen " + Str(FrageAnzahl))
  Gleich(BaumListe(T + "z/"), "b.txt;", "keine Zwischendatei bleibt")
EndProcedureUnit
