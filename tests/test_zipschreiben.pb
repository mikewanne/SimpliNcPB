; Tests für zipschreiben.pbi (Claude, 22.12.2026): eigene ZIP-Archive mit zlib, ZIP64, Rechten, Zeiten, Links,
; Prüfsummen und Rücklesen mit unzip, python3 zipfile und PureBasics OpenPack. Alles in einem Wegwerf-Ordner.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/verknuepfung.pbi"
XIncludeFile "../src/kern/einstellungen.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/auftraege.pbi"
XIncludeFile "../src/kern/sichern.pbi"
UseCRC32Fingerprint() : UseZipPacker()
PureUnitOptions(ThreadOnly, MainCode)

#Mi = 1048576

Global W.s, BefehlCode.i
Global HaltFlag.Integer, HaltAufrufe.i, HaltZaehler.q

; --- Helfer ----------------------------------------------------------------------------------------------------------
Procedure Gleich(ist.s, soll.s, was.s) : Assert(Bool(ist = soll), was + ": ist [" + ist + "] soll [" + soll + "]") : EndProcedure
Procedure Zahl(ist.q, soll.q, was.s) : Assert(Bool(ist = soll), was + ": ist " + Str(ist) + " soll " + Str(soll)) : EndProcedure

Procedure Datei(rel.s, inhalt.s = "")
  Protected f = CreateFile(#PB_Any, W + "/" + rel)
  Assert(Bool(f <> 0), "anlegen: " + rel)
  If f : WriteString(f, inhalt, #PB_UTF8) : CloseFile(f) : EndIf
EndProcedure

Procedure.s Befehl(programm.s, args.s)
  Protected p = RunProgram(programm, args, "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Error | #PB_Program_Hide | #PB_Program_UTF8), s.s, z.s, ruhe
  BefehlCode = -1
  If p = 0 : ProcedureReturn "nicht startbar: " + programm : EndIf
  Repeat
    ruhe = #True
    While AvailableProgramOutput(p)
      s + ReadProgramString(p, #PB_UTF8) + #LF$ : ruhe = #False
    Wend
    z = ReadProgramError(p, #PB_UTF8)
    If z <> "" : s + z + #LF$ : ruhe = #False : EndIf
    If Not ProgramRunning(p) And AvailableProgramOutput(p) = 0 : Break : EndIf
    If ruhe : Delay(2) : EndIf
  ForEver
  BefehlCode = ProgramExitCode(p)
  CloseProgram(p)
  ProcedureReturn s
EndProcedure

Procedure.s PythonLauf(skript.s, args.s = "")
  Protected f = CreateFile(#PB_Any, W + "/pruef.py"), aus.s
  Assert(Bool(f <> 0), "Python-Skript anlegen")
  If f
    WriteString(f, ReplaceString(skript, "~", #LF$), #PB_UTF8)
    WriteString(f, #LF$, #PB_UTF8)
    CloseFile(f)
  EndIf
  aus = Befehl("python3", PfadArg(W + "/pruef.py") + IIfS(Bool(args <> ""), " " + args, ""))
  Assert(Bool(BefehlCode = 0), "python3: " + aus)
  ProcedureReturn aus
EndProcedure

Procedure UnzipTest(zip.s)
  Protected aus.s = Befehl("unzip", "-tqq " + PfadArg(zip))
  Assert(Bool(BefehlCode = 0), "unzip -tqq " + PfadName(zip) + " (Code " + Str(BefehlCode) + "): " + aus)
EndProcedure

Procedure.s OpenPackListe(zip.s)
  Protected p = OpenPack(#PB_Any, zip, #PB_PackerPlugin_Zip), s.s
  If p = 0 : ProcedureReturn "<nicht lesbar>" : EndIf
  If ExaminePack(p)
    While NextPackEntry(p)
      s + PackEntryName(p) + #LF$
    Wend
  EndIf
  ClosePack(p)
  ProcedureReturn s
EndProcedure

Procedure.i SchreiberNeu(rel.s, stufe.i = 6)
  Protected fd = SysAnlegenExklusiv(W + "/" + rel, $1A4), *z.ZipSchreiber
  If fd < 0 : ProcedureReturn 0 : EndIf
  *z = ZipNeu(fd, stufe)
  If *z = 0 : SysClose(fd) : EndIf
  ProcedureReturn *z
EndProcedure

Procedure SchreiberZu(*z.ZipSchreiber)
  If *z And *z\Fd >= 0 : SysClose(*z\Fd) : *z\Fd = -1 : EndIf
EndProcedure

Procedure.i FertigClose(*z.ZipSchreiber, kommentar.s = "")
  Protected ok = ZipFertig(*z, kommentar)
  SchreiberZu(*z)
  ProcedureReturn ok
EndProcedure

Procedure.i PackeDatei(*z.ZipSchreiber, quelle.s, name.s)
  Protected st.SysStat, fd, ok
  If Not SysInfo(quelle, @st) : ProcedureReturn #False : EndIf
  fd = SysOeffnenLesen(quelle)
  If fd < 0 : ProcedureReturn #False : EndIf
  ok = ZipDatei(*z, name, fd, st\Groesse, st\Mode, st\MSek)
  SysClose(fd)
  ProcedureReturn ok
EndProcedure

Procedure.i GrosseTextdatei(pfad.s, groesse.q)
  Protected f = CreateFile(#PB_Any, pfad), block.s, bl.q, weg.q
  If f = 0 : ProcedureReturn #False : EndIf
  block = StrRepeat("Zeile mit Text und Umlauten äöü 0123456789" + #LF$, 2000)
  bl = StringByteLength(block, #PB_UTF8)
  While weg < groesse
    WriteString(f, block, #PB_UTF8) : weg + bl
  Wend
  CloseFile(f)
  ProcedureReturn #True
EndProcedure

Procedure.i GrosseZufallsdatei(pfad.s, groesse.q)
  Protected f = CreateFile(#PB_Any, pfad), *m, i, rest.q = groesse, n.q, x.q = 123456789, block.q
  If f = 0 : ProcedureReturn #False : EndIf
  *m = AllocateMemory(#Mi)
  If *m = 0 : CloseFile(f) : ProcedureReturn #False : EndIf
  While rest > 0
    For i = 0 To #Mi - 8 Step 8
      x = x * 6364136223846793005 + 1442695040888963407
      PokeQ(*m + i, x)
    Next
    PokeQ(*m, block)
    n = #Mi : If rest < n : n = rest : EndIf
    WriteData(f, *m, n)
    rest - n : block + 1
  Wend
  FreeMemory(*m) : CloseFile(f)
  ProcedureReturn #True
EndProcedure

Procedure.i DateiKopieren(von.s, nach.s)
  Protected fa = ReadFile(#PB_Any, von), fb, *m, n, ok = #True
  If fa = 0 : ProcedureReturn #False : EndIf
  n = Lof(fa)
  *m = AllocateMemory(MaxI(1, n))
  If *m = 0 : CloseFile(fa) : ProcedureReturn #False : EndIf
  If n > 0 And ReadData(fa, *m, n) <> n : ok = #False : EndIf
  CloseFile(fa)
  fb = CreateFile(#PB_Any, nach)
  If fb = 0 : FreeMemory(*m) : ProcedureReturn #False : EndIf
  If ok And n > 0 And WriteData(fb, *m, n) <> n : ok = #False : EndIf
  CloseFile(fb) : FreeMemory(*m)
  ProcedureReturn ok
EndProcedure

Procedure.i DateiKuerzen(pfad.s, neugroesse.q)
  Protected f = ReadFile(#PB_Any, pfad), n, *m, ok = #True
  If f = 0 : ProcedureReturn #False : EndIf
  n = Lof(f)
  If neugroesse < 0 Or neugroesse > n : CloseFile(f) : ProcedureReturn #False : EndIf
  *m = AllocateMemory(MaxI(1, neugroesse))
  If *m = 0 : CloseFile(f) : ProcedureReturn #False : EndIf
  If neugroesse > 0 And ReadData(f, *m, neugroesse) <> neugroesse : ok = #False : EndIf
  CloseFile(f)
  f = CreateFile(#PB_Any, pfad)
  If f = 0 : FreeMemory(*m) : ProcedureReturn #False : EndIf
  If ok And neugroesse > 0 And WriteData(f, *m, neugroesse) <> neugroesse : ok = #False : EndIf
  CloseFile(f) : FreeMemory(*m)
  ProcedureReturn ok
EndProcedure

Procedure.i ByteLesen(pfad.s, pos.q)
  Protected f = ReadFile(#PB_Any, pfad), *m, wert = -1
  If f = 0 : ProcedureReturn -1 : EndIf
  *m = AllocateMemory(1)
  If *m
    FileSeek(f, pos)
    If ReadData(f, *m, 1) = 1 : wert = PeekA(*m) : EndIf
    FreeMemory(*m)
  EndIf
  CloseFile(f)
  ProcedureReturn wert
EndProcedure

Procedure.i ByteSetzen(pfad.s, pos.q, wert.i)
  Protected f = ReadFile(#PB_Any, pfad), n, *m, ok = #True
  If f = 0 : ProcedureReturn #False : EndIf
  n = Lof(f)
  If pos < 0 Or pos >= n : CloseFile(f) : ProcedureReturn #False : EndIf
  *m = AllocateMemory(n)
  If *m = 0 : CloseFile(f) : ProcedureReturn #False : EndIf
  If ReadData(f, *m, n) <> n : ok = #False : EndIf
  CloseFile(f)
  If ok : PokeA(*m + pos, wert & $FF) : EndIf
  f = CreateFile(#PB_Any, pfad)
  If f = 0 : FreeMemory(*m) : ProcedureReturn #False : EndIf
  If ok And WriteData(f, *m, n) <> n : ok = #False : EndIf
  CloseFile(f) : FreeMemory(*m)
  ProcedureReturn ok
EndProcedure

Procedure.q DatenVersatz(pfad.s, versatz.q)
  Protected f = ReadFile(#PB_Any, pfad), *m, ergebnis.q = -1
  If f = 0 : ProcedureReturn -1 : EndIf
  *m = AllocateMemory(30)
  If *m
    FileSeek(f, versatz)
    If ReadData(f, *m, 30) = 30
      ergebnis = versatz + 30 + PeekU(*m + 26) + PeekU(*m + 28)
    EndIf
    FreeMemory(*m)
  EndIf
  CloseFile(f)
  ProcedureReturn ergebnis
EndProcedure

Procedure.i PruefArchiv(rel.s)
  Protected *z
  Datei("q/pruef.txt", StrRepeat("Prüfinhalt 0123456789 äöü" + #LF$, 80))
  *z = SchreiberNeu(rel)
  If *z = 0 : ProcedureReturn 0 : EndIf
  If Not PackeDatei(*z, W + "/q/pruef.txt", "prüf.txt")
    SchreiberZu(*z) : ZipFrei(*z) : ProcedureReturn 0
  EndIf
  If Not FertigClose(*z)
    ZipFrei(*z) : ProcedureReturn 0
  EndIf
  ProcedureReturn *z
EndProcedure

Procedure HaltMelden(*wer)
  Protected *h.Integer = *wer
  HaltAufrufe + 1
  If HaltAufrufe >= 1 : *h\i = #True : EndIf
EndProcedure

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Ordner()
  W = PfadNormal(GetTemporaryDirectory()) + "/simplinc-pb-zip-" + Hex(Random($7FFFFFFF)) + Hex(ElapsedMilliseconds())
  Assert(Bool(CreateDirectory(W) <> 0), "Wegwerf-Ordner")
  W = SysEchterPfad(W)
  Assert(Bool(CreateDirectory(W + "/q") <> 0), "Quellordner")
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  If FindString(W, "simplinc-pb-zip-") : DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : EndIf
EndProcedureUnit

; === Kleine und leere Dateien ============================================================================================
ProcedureUnit Leer_und_klein()
  Protected *z.ZipSchreiber, liste.s
  Datei("q/leer.bin", "")
  Datei("q/klein.txt", "Hallo Welt äöü")
  *z = SchreiberNeu("klein.zip")
  Assert(Bool(*z <> 0), "ZipNeu")
  If *z = 0 : ProcedureReturn : EndIf
  Assert(PackeDatei(*z, W + "/q/leer.bin", "leer.bin"), "leere Datei eintragen")
  Assert(PackeDatei(*z, W + "/q/klein.txt", "klein.txt"), "kleine Datei eintragen")
  Assert(FertigClose(*z, "Klein und leer"), "ZipFertig")
  Assert(Bool(*z\Fehler = 0 And *z\LeseFehler = 0), "keine Fehler: " + Str(*z\Fehler) + "/" + Str(*z\LeseFehler))
  Assert(ZipPruefen(*z, W + "/klein.zip"), "ZipPruefen")
  UnzipTest(W + "/klein.zip")
  liste = OpenPackListe(W + "/klein.zip")
  Assert(Contains(liste, "leer.bin" + #LF$) And Contains(liste, "klein.txt" + #LF$), "OpenPack: " + ReplaceString(liste, #LF$, "|"))
  PythonLauf("import sys, os, zipfile~" +
             "z = zipfile.ZipFile(sys.argv[1])~" +
             "src = sys.argv[2]~" +
             "assert z.testzip() is None~" +
             "assert z.comment == 'Klein und leer'.encode('utf-8')~" +
             "assert z.namelist() == ['leer.bin', 'klein.txt'], ascii(z.namelist())~" +
             "for n in ['leer.bin', 'klein.txt']:~" +
             "    assert z.read(n) == open(os.path.join(src, n), 'rb').read(), n~" +
             "print('OK')", PfadArg(W + "/klein.zip") + " " + PfadArg(W + "/q"))
  ZipFrei(*z)
EndProcedureUnit

; === Mehrere MB, verdichtbar und nicht verdichtbar =======================================================================
ProcedureUnit Grosse_verdichtbar_und_nicht()
  Protected *z.ZipSchreiber, liste.s, txtMethode = -1, txtGroesse.q, txtGepackt.q, binMethode = -1, binGroesse.q, binGepackt.q
  Assert(GrosseTextdatei(W + "/q/gross.txt", 3 * #Mi + 4321), "grosse Textdatei")
  Assert(GrosseZufallsdatei(W + "/q/gross.bin", 3 * #Mi + 1234), "grosse Zufallsdatei")
  *z = SchreiberNeu("gross.zip")
  Assert(Bool(*z <> 0), "ZipNeu")
  If *z = 0 : ProcedureReturn : EndIf
  Assert(PackeDatei(*z, W + "/q/gross.txt", "gross.txt"), "gross.txt")
  Assert(PackeDatei(*z, W + "/q/gross.bin", "gross.bin"), "gross.bin")
  Assert(FertigClose(*z, "Groß und zufällig"), "ZipFertig")
  Assert(Bool(*z\Fehler = 0 And *z\LeseFehler = 0), "keine Fehler: " + Str(*z\Fehler) + "/" + Str(*z\LeseFehler))
  ForEach *z\E()
    Select *z\E()\Name
      Case "gross.txt" : txtMethode = *z\E()\Methode : txtGroesse = *z\E()\Groesse : txtGepackt = *z\E()\Gepackt
      Case "gross.bin" : binMethode = *z\E()\Methode : binGroesse = *z\E()\Groesse : binGepackt = *z\E()\Gepackt
    EndSelect
  Next
  Zahl(txtMethode, 8, "Text wird verdichtet")
  Assert(Bool(txtGroesse > 3 * #Mi And txtGepackt < txtGroesse / 2), "Text stark verkleinert: " + Str(txtGepackt) + " von " + Str(txtGroesse))
  Zahl(binMethode, 0, "Zufall wird durchgereicht")
  Assert(Bool(binGroesse > 3 * #Mi And binGepackt = binGroesse), "Zufall unverändert groß: " + Str(binGepackt) + " von " + Str(binGroesse))
  Assert(ZipPruefen(*z, W + "/gross.zip"), "ZipPruefen")
  UnzipTest(W + "/gross.zip")
  liste = OpenPackListe(W + "/gross.zip")
  Assert(Contains(liste, "gross.txt" + #LF$) And Contains(liste, "gross.bin" + #LF$), "OpenPack: " + ReplaceString(liste, #LF$, "|"))
  PythonLauf("import sys, os, zipfile~" +
             "z = zipfile.ZipFile(sys.argv[1])~" +
             "src = sys.argv[2]~" +
             "assert z.testzip() is None~" +
             "assert z.namelist() == ['gross.txt', 'gross.bin'], ascii(z.namelist())~" +
             "for n in ['gross.txt', 'gross.bin']:~" +
             "    assert z.read(n) == open(os.path.join(src, n), 'rb').read(), n~" +
             "print('OK')", PfadArg(W + "/gross.zip") + " " + PfadArg(W + "/q"))
  ZipFrei(*z)
EndProcedureUnit

; === Umlaute und Emoji in Namen ==========================================================================================
ProcedureUnit Umlaute_und_Emoji()
  Protected *z.ZipSchreiber, liste.s
  Datei("q/u1.txt", "Umlautinhalt äöü")
  Datei("q/u2.txt", "scharfes s")
  Datei("q/u3.txt", "Emojiinhalt")
  *z = SchreiberNeu("unicode.zip")
  Assert(Bool(*z <> 0), "ZipNeu")
  If *z = 0 : ProcedureReturn : EndIf
  Assert(PackeDatei(*z, W + "/q/u1.txt", "Größe über Ärger.txt"), "Umlautdatei")
  Assert(ZipOrdner(*z, "Ordner Ü", $1FF, Date(2026, 1, 1, 12, 0, 0)), "Ordner mit Umlaut")
  Assert(PackeDatei(*z, W + "/q/u2.txt", "Ordner Ü/Datei mit ß.txt"), "Datei mit Umlaut")
  Assert(ZipOrdner(*z, "Emoji 😀🚀", $1FF, Date(2026, 1, 1, 12, 0, 0)), "Ordner mit Emoji")
  Assert(PackeDatei(*z, W + "/q/u3.txt", "Emoji 😀🚀/Bild 🎉.txt"), "Datei mit Emoji")
  Assert(FertigClose(*z), "ZipFertig")
  Assert(Bool(*z\Fehler = 0 And *z\LeseFehler = 0), "keine Fehler: " + Str(*z\Fehler) + "/" + Str(*z\LeseFehler))
  Assert(ZipPruefen(*z, W + "/unicode.zip"), "ZipPruefen")
  UnzipTest(W + "/unicode.zip")
  liste = OpenPackListe(W + "/unicode.zip")
  Assert(Contains(liste, "Größe über Ärger.txt" + #LF$) And Contains(liste, "Ordner Ü/Datei mit ß.txt" + #LF$) And Contains(liste, "Emoji 😀🚀/Bild 🎉.txt" + #LF$), "OpenPack Namen: " + ReplaceString(liste, #LF$, "|"))
  PythonLauf("import sys, zipfile~" +
             "z = zipfile.ZipFile(sys.argv[1])~" +
             "assert z.testzip() is None~" +
             "erwartet = ['Größe über Ärger.txt', 'Ordner Ü/', 'Ordner Ü/Datei mit ß.txt', 'Emoji 😀🚀/', 'Emoji 😀🚀/Bild 🎉.txt']~" +
             "assert z.namelist() == erwartet, ascii(z.namelist())~" +
             "assert z.read('Größe über Ärger.txt') == 'Umlautinhalt äöü'.encode('utf-8')~" +
             "assert z.read('Ordner Ü/Datei mit ß.txt') == 'scharfes s'.encode('utf-8')~" +
             "assert z.read('Emoji 😀🚀/Bild 🎉.txt') == 'Emojiinhalt'.encode('utf-8')~" +
             "print('OK')", PfadArg(W + "/unicode.zip"))
  ZipFrei(*z)
EndProcedureUnit

; === Ordner, Links, Rechte und Zeiten ====================================================================================
ProcedureUnit Ordner_Links_Rechte_Zeit()
  Protected *z.ZipSchreiber, liste.s, fs.SysStat, ds.SysStat, ls.SysStat
  CreateDirectory(W + "/q/unter")
  Datei("q/unter/skript.sh", "echo hallo" + #LF$)
  Assert(Bool(SysSymlink("skript.sh", W + "/q/unter/verweis") = 0), "Link anlegen")
  PythonLauf("import os, sys~" +
             "os.chmod(sys.argv[1], 0o751)~" +
             "os.chmod(sys.argv[2], 0o750)~" +
             "print('OK')", PfadArg(W + "/q/unter/skript.sh") + " " + PfadArg(W + "/q/unter"))
  Assert(SetFileDate(W + "/q/unter/skript.sh", #PB_Date_Modified, Date(2021, 6, 15, 14, 30, 20)), "Zeit Datei")
  Assert(SetFileDate(W + "/q/unter", #PB_Date_Modified, Date(2020, 2, 3, 4, 5, 6)), "Zeit Ordner")
  Assert(SysInfo(W + "/q/unter/skript.sh", @fs) And SysInfo(W + "/q/unter", @ds) And SysInfo(W + "/q/unter/verweis", @ls), "Stat")
  *z = SchreiberNeu("rechte.zip")
  Assert(Bool(*z <> 0), "ZipNeu")
  If *z = 0 : ProcedureReturn : EndIf
  Assert(ZipOrdner(*z, "unter", ds\Mode, ds\MSek), "Ordner eintragen")
  Assert(PackeDatei(*z, W + "/q/unter/skript.sh", "unter/skript.sh"), "Datei eintragen")
  Assert(ZipLink(*z, "unter/verweis", "skript.sh", ls\MSek), "Link eintragen")
  Assert(FertigClose(*z, "Kommentar für Rechte und Zeit äöü"), "ZipFertig")
  Assert(Bool(*z\Fehler = 0 And *z\LeseFehler = 0), "keine Fehler: " + Str(*z\Fehler) + "/" + Str(*z\LeseFehler))
  Assert(ZipPruefen(*z, W + "/rechte.zip"), "ZipPruefen")
  UnzipTest(W + "/rechte.zip")
  liste = OpenPackListe(W + "/rechte.zip")
  Assert(Contains(liste, "unter/" + #LF$) And Contains(liste, "unter/skript.sh" + #LF$) And Contains(liste, "unter/verweis" + #LF$), "OpenPack: " + ReplaceString(liste, #LF$, "|"))
  PythonLauf("import sys, zipfile, stat, struct, os~" +
             "z = zipfile.ZipFile(sys.argv[1])~" +
             "src = sys.argv[2]~" +
             "assert z.testzip() is None~" +
             "assert z.comment == 'Kommentar für Rechte und Zeit äöü'.encode('utf-8')~" +
             "assert set(z.namelist()) == {'unter/', 'unter/skript.sh', 'unter/verweis'}, ascii(z.namelist())~" +
             "def ut(zi):~" +
             "    e = zi.extra~" +
             "    while len(e) >= 4:~" +
             "        tag, ln = struct.unpack('<HH', e[:4])~" +
             "        val = e[4:4+ln]~" +
             "        e = e[4+ln:]~" +
             "        if tag == 0x5455 and len(val) >= 5 and (val[0] & 1):~" +
             "            return struct.unpack('<I', val[1:5])[0]~" +
             "    return None~" +
             "d = z.getinfo('unter/')~" +
             "f = z.getinfo('unter/skript.sh')~" +
             "l = z.getinfo('unter/verweis')~" +
             "assert stat.S_ISDIR(d.external_attr >> 16) and stat.S_IMODE(d.external_attr >> 16) == 0o750, oct(d.external_attr)~" +
             "assert stat.S_ISREG(f.external_attr >> 16) and stat.S_IMODE(f.external_attr >> 16) == 0o751, oct(f.external_attr)~" +
             "assert stat.S_ISLNK(l.external_attr >> 16) and stat.S_IMODE(l.external_attr >> 16) == 0o777, oct(l.external_attr)~" +
             "assert d.date_time == (2020, 2, 3, 4, 5, 6), d.date_time~" +
             "assert f.date_time == (2021, 6, 15, 14, 30, 20), f.date_time~" +
             "assert ut(d) == int(os.stat(os.path.join(src, 'unter')).st_mtime_ns // 1000000000), ut(d)~" +
             "assert ut(f) == int(os.stat(os.path.join(src, 'unter', 'skript.sh')).st_mtime_ns // 1000000000), ut(f)~" +
             "assert z.read('unter/skript.sh') == b'echo hallo\n'~" +
             "assert z.read('unter/verweis') == b'skript.sh'~" +
             "print('OK')", PfadArg(W + "/rechte.zip") + " " + PfadArg(W + "/q"))
  ZipFrei(*z)
EndProcedureUnit

; === ZIP64 mit mehr als 65535 Einträgen ==================================================================================
ProcedureUnit ZIP64_ueber_65535_Eintraege()
  Protected *z.ZipSchreiber, ok = #True, i, sek.q = Date(2026, 1, 1, 12, 0, 0)
  *z = SchreiberNeu("zip64.zip", 1)
  Assert(Bool(*z <> 0), "ZipNeu")
  If *z = 0 : ProcedureReturn : EndIf
  For i = 0 To 65535
    If Not ZipOrdner(*z, "o" + RSet(Str(i), 6, "0"), $1FF, sek) : ok = #False : Break : EndIf
  Next
  If ok : ok = FertigClose(*z, "") : Else : SchreiberZu(*z) : EndIf
  Assert(ok, "65536 Einträge geschrieben")
  Assert(Bool(*z\Fehler = 0), "kein Schreibfehler: " + Str(*z\Fehler))
  ZipFrei(*z)
  UnzipTest(W + "/zip64.zip")
  PythonLauf("import sys, zipfile, struct~" +
             "p = sys.argv[1]~" +
             "data = open(p, 'rb').read()~" +
             "assert b'PK\x06\x06' in data and b'PK\x06\x07' in data, 'keine ZIP64-Kennung'~" +
             "pos = data.rfind(b'PK\x06\x06')~" +
             "anzahl = struct.unpack('<QQ', data[pos+24:pos+40])~" +
             "assert anzahl == (65536, 65536), str(anzahl)~" +
             "z = zipfile.ZipFile(p)~" +
             "assert z.testzip() is None~" +
             "n = z.namelist()~" +
             "assert len(n) == 65536, str(len(n))~" +
             "assert n[0] == 'o000000/' and n[-1] == 'o065535/', ascii((n[0], n[-1]))~" +
             "print('OK')", PfadArg(W + "/zip64.zip"))
EndProcedureUnit

; === ZipPruefen erkennt nachträgliche Änderungen =========================================================================
ProcedureUnit ZipPruefen_erkennt_Datenfehler()
  Protected *z.ZipSchreiber, daten.q, pos.q, alt
  *z = PruefArchiv("pruef_daten.zip")
  Assert(Bool(*z <> 0), "Archiv angelegt")
  If *z = 0 : ProcedureReturn : EndIf
  Assert(ZipPruefen(*z, W + "/pruef_daten.zip"), "unverändert heil")
  Assert(Bool(FirstElement(*z\E())), "Eintrag vorhanden")
  daten = DatenVersatz(W + "/pruef_daten.zip", *z\E()\Versatz)
  Assert(Bool(daten > 0 And *z\E()\Gepackt > 10), "Datenbereich gefunden: " + Str(daten) + " / " + Str(*z\E()\Gepackt))
  pos = daten + 4
  Assert(Bool(pos < daten + *z\E()\Gepackt), "Position in den Daten")
  alt = ByteLesen(W + "/pruef_daten.zip", pos)
  Assert(Bool(alt >= 0 And ByteSetzen(W + "/pruef_daten.zip", pos, IIfI(Bool((alt & 1) = 0), alt | 1, alt & $FE))), "Datenbyte ändern")
  Assert(Bool(Not ZipPruefen(*z, W + "/pruef_daten.zip")), "veränderte Daten werden gemeldet")
  ZipFrei(*z)
EndProcedureUnit

ProcedureUnit ZipPruefen_erkennt_Verzeichnisfehler()
  Protected *z.ZipSchreiber, pos.q, alt
  *z = PruefArchiv("pruef_verz.zip")
  Assert(Bool(*z <> 0), "Archiv angelegt")
  If *z = 0 : ProcedureReturn : EndIf
  Assert(ZipPruefen(*z, W + "/pruef_verz.zip"), "unverändert heil")
  pos = *z\VerzAb + 46 + 1
  Assert(Bool(pos > *z\VerzAb), "Position im Verzeichnis: " + Str(pos) + " ab " + Str(*z\VerzAb))
  alt = ByteLesen(W + "/pruef_verz.zip", pos)
  Assert(Bool(alt >= 0 And ByteSetzen(W + "/pruef_verz.zip", pos, IIfI(Bool((alt & 1) = 0), alt | 1, alt & $FE))), "Verzeichnisbyte ändern")
  Assert(Bool(Not ZipPruefen(*z, W + "/pruef_verz.zip")), "verändertes Verzeichnis wird gemeldet")
  ZipFrei(*z)
EndProcedureUnit

; === Schreibfehler am Ziel ===============================================================================================
ProcedureUnit Schreibfehler_lesender_Deskriptor()
  Protected fd, *z.ZipSchreiber, ok
  Datei("q/a.txt", "Inhalt")
  Datei("ziel.zip", "")
  fd = SysOeffnenLesen(W + "/ziel.zip")
  Assert(Bool(fd >= 0), "nur lesend offen")
  If fd < 0 : ProcedureReturn : EndIf
  *z = ZipNeu(fd, 6)
  Assert(Bool(*z <> 0), "ZipNeu")
  If *z = 0 : SysClose(fd) : ProcedureReturn : EndIf
  PackeDatei(*z, W + "/q/a.txt", "a.txt")          ; schreibt noch in den Puffer
  ok = ZipFertig(*z, "Schreibfehler")
  Assert(Bool(Not ok), "ZipFertig meldet den Schreibfehler")
  Assert(Bool(*z\Fehler <> 0), "Fehler gesetzt: " + Str(*z\Fehler))
  SysClose(fd) : *z\Fd = -1 : ZipFrei(*z)
EndProcedureUnit

; === Halt ===============================================================================================================
ProcedureUnit Halt_bricht_ab()
  Protected *z.ZipSchreiber, quelle.s = W + "/q/gross.bin", ok
  Assert(GrosseZufallsdatei(quelle, 3 * #Mi + 999), "grosse Datei")
  *z = SchreiberNeu("halt.zip")
  Assert(Bool(*z <> 0), "ZipNeu")
  If *z = 0 : ProcedureReturn : EndIf
  HaltFlag\i = 0 : HaltAufrufe = 0 : HaltZaehler = 0
  *z\Halt = @HaltFlag : *z\Zaehler = @HaltZaehler : *z\Melden = @HaltMelden() : *z\Wer = @HaltFlag
  ok = PackeDatei(*z, quelle, "gross.bin")
  Assert(Bool(Not ok), "ZipDatei bricht ab")
  Assert(Bool(HaltFlag\i), "Halt gesetzt")
  Zahl(HaltAufrufe, 1, "nach dem ersten Block angehalten")
  Assert(Bool(HaltZaehler > 0 And HaltZaehler < 3 * #Mi + 999), "mitten in der Datei: " + Str(HaltZaehler))
  Assert(Bool(*z\LeseFehler = 0 And *z\Fehler = 0), "kein Lese- oder Schreibfehler: " + Str(*z\Fehler) + "/" + Str(*z\LeseFehler))
  SchreiberZu(*z) : ZipFrei(*z)
EndProcedureUnit

; === ZipKommentar =======================================================================================================
ProcedureUnit ZipKommentar_fremd_leer_abgeschnitten()
  Protected *z.ZipSchreiber, kommentar.s = "Guter Kommentar mit Ümlaut", pfad.s = W + "/kommentar.zip", groesse.q
  Datei("fremd.dat", StrRepeat("kein ZIP-Archiv, nur Text. ", 8))
  Assert(Bool(ZipKommentar(W + "/fremd.dat") = ""), "fremde Datei: kein Kommentar")
  Datei("leer.dat", "")
  Assert(Bool(ZipKommentar(W + "/leer.dat") = ""), "leere Datei: kein Kommentar")
  Datei("q/x.txt", "x")
  *z = SchreiberNeu("kommentar.zip")
  Assert(Bool(*z <> 0), "ZipNeu")
  If *z = 0 : ProcedureReturn : EndIf
  Assert(PackeDatei(*z, W + "/q/x.txt", "x.txt"), "eintragen")
  Assert(FertigClose(*z, kommentar), "ZipFertig")
  Assert(Bool(*z\Fehler = 0), "kein Fehler")
  Gleich(ZipKommentar(pfad), kommentar, "Kommentar gelesen")
  ZipFrei(*z)
  Assert(DateiKopieren(pfad, W + "/abgeschnitten.zip"), "Kopie 1")
  groesse = FileSize(W + "/abgeschnitten.zip")
  Assert(DateiKuerzen(W + "/abgeschnitten.zip", groesse - 2), "Kommentar abschneiden")
  Assert(Bool(ZipKommentar(W + "/abgeschnitten.zip") = ""), "abgeschnittener Kommentar: kein Kommentar")
  Assert(DateiKopieren(pfad, W + "/abgeschnitten2.zip"), "Kopie 2")
  Assert(DateiKuerzen(W + "/abgeschnitten2.zip", 10), "Archiv abschneiden")
  Assert(Bool(ZipKommentar(W + "/abgeschnitten2.zip") = ""), "abgeschnittenes Archiv: kein Kommentar")
EndProcedureUnit
