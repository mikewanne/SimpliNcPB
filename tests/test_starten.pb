; Tests für src/kern/starten.pbi (Doppelklick, Ausführrecht, Terminal, Name) – pb test tests/test_starten.pb
; Alle Dateien liegen in einem eigenen Wegwerf-Ordner unter GetTemporaryDirectory() (Präfix simplinc-pb-starten-).
; Es wird nie ein Programm oder Skript gestartet; nur entschieden und Rechte geprüft.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/vorschau.pbi"
XIncludeFile "../src/kern/film.pbi"
XIncludeFile "../src/kern/html.pbi"
XIncludeFile "../src/kern/stl.pbi"
XIncludeFile "../src/kern/starten.pbi"
PureUnitOptions(ThreadOnly, MainCode)

Global StartOrdner.s

; --- Helfer ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Vorbereiten()
  StartOrdner = GetTemporaryDirectory() + "simplinc-pb-starten-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(999999)) + "/"
  CreateDirectory(StartOrdner)
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  If StartOrdner <> "" And FindString(StartOrdner, GetTemporaryDirectory() + "simplinc-pb-starten-") = 1
    DeleteDirectory(StartOrdner, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
  StartOrdner = ""
EndProcedureUnit

Procedure.s TextDatei(rel.s, inhalt.s)
  Protected f = CreateFile(#PB_Any, StartOrdner + rel)
  Assert(Bool(f <> 0), "anlegen: " + rel)
  If inhalt <> "" : WriteString(f, inhalt, #PB_UTF8) : EndIf
  CloseFile(f)
  ProcedureReturn StartOrdner + rel
EndProcedure

Procedure.s HexDatei(rel.s, hex.s)
  Protected f = CreateFile(#PB_Any, StartOrdner + rel), i, rein.s = ReplaceString(hex, " ", "")
  Assert(Bool(f <> 0), "anlegen: " + rel)
  For i = 1 To Len(rein) Step 2
    WriteAsciiCharacter(f, Val("$" + Mid(rein, i, 2)))
  Next
  CloseFile(f)
  ProcedureReturn StartOrdner + rel
EndProcedure

Procedure Sh(befehl.s)
  Protected p = RunProgram("/bin/sh", "-c " + Chr(34) + befehl + Chr(34), "", #PB_Program_Open | #PB_Program_Hide), code = -1
  If p : WaitProgram(p) : code = ProgramExitCode(p) : CloseProgram(p) : EndIf
  Assert(Bool(code = 0), "sh: " + befehl)
EndProcedure

Procedure.i DateiRechte(pfad.s)
  Protected st.SysStat
  Assert(Bool(SysInfo(pfad, @st)), "Stat: " + pfad)
  ProcedureReturn st\Mode & $FFF
EndProcedure

; --- StaWas ----------------------------------------------------------------------------------------------------------
ProcedureUnit Dateitypen_zeigen_oder_Programm()
  Assert(StaWas(TextDatei("a.txt", "Hallo Text")) = #Sta_Zeigen, "txt")
  Assert(StaWas(TextDatei("a.md", "# Titel")) = #Sta_Zeigen, "md")
  Assert(StaWas(HexDatei("a.png", "89 50 4E 47 0D 0A 1A 0A 00 00 00 0D")) = #Sta_Zeigen, "png")
  Assert(StaWas(TextDatei("a.pdf", "%PDF-1.7")) = #Sta_Zeigen, "pdf")
  Assert(StaWas(HexDatei("a.mp3", "49 44 33 03 00 00 00 00")) = #Sta_Zeigen, "mp3: NC spielt selbst")
  Assert(StaWas(HexDatei("a.mkv", "1A 45 DF A3 00 00 00 00")) = IIfI(Bool(#PB_Compiler_OS = #PB_OS_MacOS), #Sta_Programm, #Sta_Zeigen), "mkv: nur, was der Player des Systems kennt")
  FilmAn = #False : Assert(StaWas(HexDatei("b.mp3", "49 44 33 03 00 00 00 00")) = #Sta_Programm, "mp3, Player abgeschaltet") : FilmAn = #True
  Assert(StaWas(TextDatei("a.html", "<p>Hallo</p>")) = #Sta_Zeigen, "html: NC zeigt die Seite selbst")
  HtmAn = #False : Assert(StaWas(TextDatei("b.html", "<p>Hallo</p>")) = #Sta_Programm, "html, abgeschaltet") : HtmAn = #True
  Assert(StaWas(TextDatei("a.svg", "<svg xmlns='x'/>")) = #Sta_Zeigen, "svg ist ein Bild")
  Assert(StaWas(TextDatei("a.webloc", "<plist><dict/></plist>")) = #Sta_Programm, "webloc")
EndProcedureUnit

ProcedureUnit Skripte_werden_immer_gezeigt()
  Protected sh.s = TextDatei("lauf.sh", "#!/bin/sh" + #LF$ + "echo hallo" + #LF$)
  Protected cmd.s = TextDatei("start.command", "echo hallo" + #LF$)
  Protected web.s = TextDatei("web.html", "#!/usr/bin/env python3" + #LF$ + "print(1)" + #LF$)
  Assert(StaWas(sh) = #Sta_Zeigen, "Skript ohne Recht")
  Sh("chmod 755 '" + sh + "'")
  Assert(StaWas(sh) = #Sta_Zeigen, "Skript mit Recht")
  Assert(StaWas(cmd) = #Sta_Zeigen, ".command ohne Recht")
  Sh("chmod 755 '" + cmd + "'")
  Assert(StaWas(cmd) = #Sta_Zeigen, ".command mit Recht")
  Assert(StaWas(web) = #Sta_Zeigen, "html mit #! am Anfang")
EndProcedureUnit

ProcedureUnit Archive_und_unbekannte_Binaerdatei()
  Assert(StaWas(HexDatei("paket.zip", "50 4B 03 04 14 00 00 00")) = #Sta_Programm, "zip mit PK")
  Assert(StaWas(HexDatei("bericht.docx", "50 4B 03 04 14 00 00 00")) = #Sta_Programm, "docx mit PK-Kennung")
  Assert(StaWas(HexDatei("roh", "00 01 02 03 04 05 06 07 08 09 0A 0B 0C 0D 0E 0F 10 11 12 13 14 15 16 17 18 19 1A 1B 1C 1D 1E 1F")) = #Sta_Programm, "unbekannte Binärdatei")
EndProcedureUnit

ProcedureUnit MachO_und_ELF_mit_Recht_und_Archiv()
  Protected macho.s = HexDatei("macho", "CF FA ED FE 00 00 00 00 00 00 00 00 02 00 00 00 " + StrRepeat("00 ", 48))
  Protected machoLib.s = HexDatei("libmacho.dylib", "CF FA ED FE 00 00 00 00 00 00 00 00 06 00 00 00 " + StrRepeat("00 ", 48))
  Protected elf.s = HexDatei("elfprog", "7F 45 4C 46 02 01 01 00 00 00 00 00 00 00 00 00 02 00 3E 00 " + StrRepeat("00 ", 44))
  Protected elfLib.s = HexDatei("libelf.so", "7F 45 4C 46 02 01 01 00 00 00 00 00 00 00 00 00 03 00 3E 00 " + StrRepeat("00 ", 44))
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Assert(StaWas(macho) = #Sta_OhneRecht, "Mach-O ohne Recht")
    Sh("chmod 755 '" + macho + "'")
    Assert(StaWas(macho) = #Sta_Programm, "Mach-O Typ 2 mit Recht")
    Assert(StaWas(macho, #True) = #Sta_Zeigen, "Mach-O aus Archiv nie starten")
    Assert(StaWas(elf) = #Sta_Zeigen, "ELF ist auf macOS fremd")
    Sh("chmod 755 '" + elf + "'")
    Assert(StaWas(elf) = #Sta_Zeigen, "ELF mit Recht bleibt fremd")
  CompilerElse
    Assert(StaWas(elf) = #Sta_OhneRecht, "ELF ohne Recht")
    Sh("chmod 755 '" + elf + "'")
    Assert(StaWas(elf) = #Sta_Starten, "ELF Typ 2 mit Recht startet")
    Assert(StaWas(elf, #True) = #Sta_Zeigen, "ELF aus Archiv nie starten")
    Assert(StaWas(macho) = #Sta_Zeigen, "Mach-O ist auf Linux fremd")
    Sh("chmod 755 '" + macho + "'")
    Assert(StaWas(macho) = #Sta_Zeigen, "Mach-O mit Recht bleibt fremd")
  CompilerEndIf
  Sh("chmod 755 '" + machoLib + "'")
  Assert(StaWas(machoLib) = #Sta_Zeigen, "Mach-O Bibliothek Typ 6")
  Sh("chmod 755 '" + elfLib + "'")
  Assert(StaWas(elfLib) = #Sta_Zeigen, "ELF Bibliothek .so")
EndProcedureUnit

; Aus einem Archiv startet nichts, auch nicht über das Programm des Systems (Wine, Java, Installer)
ProcedureUnit Aus_dem_Archiv_startet_nichts()
  Protected pe.s = HexDatei("prog.exe", "4D 5A 90 00 03 00 00 00 " + StrRepeat("00 ", 56)), peOhne.s = HexDatei("prog", "4D 5A 90 00 03 00 00 00 " + StrRepeat("00 ", 56))
  Assert(StaWas(pe) = #Sta_Programm, "exe außerhalb: das System entscheidet")
  Assert(StaWas(pe, #True) = #Sta_Zeigen, "exe aus dem Archiv")
  Assert(StaWas(peOhne, #True) = #Sta_Zeigen, "Windows-Programm ohne Endung aus dem Archiv")
  Assert(StaWas(HexDatei("a.jar", "50 4B 03 04 14 00 00 00"), #True) = #Sta_Zeigen, "jar aus dem Archiv")
  Assert(StaWas(HexDatei("a.docx", "50 4B 03 04 14 00 00 00"), #True) = #Sta_Programm, "docx aus dem Archiv geht weiter an sein Programm")
  Assert(StaTextSicher("cd '/tmp/a b' && 'x'") And Not StaTextSicher("cd '/tmp/a" + Chr(3) + "b'"), "Steuerzeichen im Befehl")
EndProcedureUnit

ProcedureUnit Desktop_nur_auf_Linux()
  Protected d.s = TextDatei("verkn.desktop", "[Desktop Entry]" + #LF$ + "Type=Application" + #LF$ + "Name=Test" + #LF$ + "Exec=true" + #LF$)
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    Assert(StaWas(d) = #Sta_Zeigen, ".desktop ohne Recht")
    Sh("chmod 755 '" + d + "'")
    Assert(StaWas(d) = #Sta_Verknuepfung, ".desktop mit Recht")
    Assert(StaWas(d, #True) = #Sta_Zeigen, ".desktop aus Archiv")
    Sh("chmod 640 '" + d + "'")
    Assert(StaWas(d) = #Sta_Zeigen, ".desktop wieder ohne Recht")
  CompilerElse
    Sh("chmod 755 '" + d + "'")
    Assert(StaWas(d) = #Sta_Zeigen, ".desktop wird auf macOS nicht gestartet")
  CompilerEndIf
EndProcedureUnit

; --- StaRecht --------------------------------------------------------------------------------------------------------
ProcedureUnit StaRecht_setzt_x_nur_wo_r_steht()
  Protected p.s = TextDatei("rechte.txt", "x")
  Sh("chmod 640 '" + p + "'")
  Assert(StaRecht(p, #True) = 0, "setzen 0640")
  Assert(DateiRechte(p) = $1E8, "0640 wird 0750: " + Str(DateiRechte(p)))
  Sh("chmod 444 '" + p + "'")
  Assert(StaRecht(p, #True) = 0, "setzen 0444")
  Assert(DateiRechte(p) = $16D, "0444 wird 0555: " + Str(DateiRechte(p)))
EndProcedureUnit

ProcedureUnit StaRecht_nehmen_und_Sonderrechte_bleiben()
  Protected p.s = TextDatei("weg.txt", "x")
  Protected q.s = TextDatei("sonder.txt", "x")
  Protected vorher, nachher, wieder
  Sh("chmod 755 '" + p + "'")
  Assert(StaRecht(p, #False) = 0, "nehmen 0755")
  Assert(DateiRechte(p) = $1A4, "0755 wird 0644: " + Str(DateiRechte(p)))
  Sh("chmod 3750 '" + q + "'")
  vorher = DateiRechte(q)
  Assert(Bool(vorher & $200), "Sticky-Bit gesetzt: " + Str(vorher))
  Assert(StaRecht(q, #False) = 0, "nehmen mit Sonderbits")
  nachher = DateiRechte(q)
  Assert((nachher & $1FF) = $1A0, "nehmen ergibt 0640: " + Str(nachher))
  Assert(Bool(nachher & $200), "Sticky-Bit bleibt beim Nehmen: " + Str(nachher))
  If vorher & $400 : Assert(Bool(nachher & $400), "setgid bleibt beim Nehmen: " + Str(nachher)) : EndIf
  Assert(StaRecht(q, #True) = 0, "wieder setzen mit Sonderbits")
  wieder = DateiRechte(q)
  Assert((wieder & $1FF) = $1E8, "setzen ergibt 0750: " + Str(wieder))
  Assert(Bool(wieder & $200), "Sticky-Bit bleibt beim Setzen: " + Str(wieder))
  If vorher & $400 : Assert(Bool(wieder & $400), "setgid bleibt beim Setzen: " + Str(wieder)) : EndIf
EndProcedureUnit

ProcedureUnit StaRecht_Link_Ordner_Fehlt_Fifo()
  Protected ziel.s = TextDatei("ziel.txt", "Inhalt")
  Protected link.s = StartOrdner + "verknuepft"
  Protected ordner.s = StartOrdner + "ordner"
  Protected fifo.s = StartOrdner + "rohr"
  Protected e, t0, dauer, st.SysStat
  Sh("chmod 640 '" + ziel + "'")
  Assert(Bool(SysSymlink(ziel, link) = 0), "Link anlegen")
  e = StaRecht(link, #True)
  Assert(e <> 0 And StaRechtText(e) <> "", "Link gibt Fehler")
  Assert(DateiRechte(ziel) = $1A0, "Ziel des Links unverändert (0640)")
  Assert(Bool(CreateDirectory(ordner) <> 0), "Ordner anlegen")
  Sh("chmod 700 '" + ordner + "'")
  e = StaRecht(ordner, #True)
  Assert(e <> 0 And StaRechtText(e) <> "", "Ordner gibt Fehler")
  Assert(DateiRechte(ordner) = $1C0, "Ordner unverändert (0700)")
  e = StaRecht(StartOrdner + "gibt-es-nicht", #True)
  Assert(e <> 0 And StaRechtText(e) <> "", "fehlende Datei gibt Fehler")
  Sh("mkfifo '" + fifo + "'")
  t0 = ElapsedMilliseconds()
  e = StaRecht(fifo, #True)
  dauer = ElapsedMilliseconds() - t0
  Assert(e <> 0 And StaRechtText(e) <> "", "FIFO gibt Fehler")
  Assert(dauer < 2000, "FIFO blockiert nicht: " + Str(dauer) + " ms")
  Assert(Bool(SysInfo(fifo, @st) And SysTyp(@st) <> #SYS_S_IFREG), "FIFO unverändert vorhanden")
EndProcedureUnit

; --- Name, Menüpunkte ------------------------------------------------------------------------------------------------
ProcedureUnit StaNameSicher_Zeichen_und_Pfadform()
  Assert(StaNameSicher("/tmp/ganz/sicher.txt"), "normaler absoluter Pfad")
  Assert(Not StaNameSicher("/tmp/zeile" + #LF$ + "zwei"), "Zeilenumbruch LF")
  Assert(Not StaNameSicher("/tmp/zeile" + #CR$ + "zwei"), "Zeilenumbruch CR")
  Assert(Not StaNameSicher("/tmp/esc" + Chr(27) + "x"), "Escape")
  Assert(Not StaNameSicher("relativ/pfad.txt"), "relativer Pfad")
  Assert(Not StaNameSicher(""), "leer")
  Assert(StaNameSicher("/tmp/Übung äöü.txt"), "Umlaute")
  Assert(StaNameSicher("/tmp/it's a file.txt"), "einfaches Anführungszeichen")
  Assert(Not StaNameSicher("/tmp/a" + Chr($2028) + "b"), "Zeilenumbruch U+2028")
EndProcedureUnit

ProcedureUnit StaLohnt_Endung_Inhalt_und_Recht()
  Protected sh.s = TextDatei("l.sh", "#!/bin/sh")
  Protected txt.s = TextDatei("l.txt", "nur Text")
  Protected os.s = TextDatei("ohne_endung", "#!/bin/sh" + #LF$ + "echo 1")
  Protected roh.s = HexDatei("ohne_binaer", "00 01 02 03 04 05 06 07 08 09 0A 0B 0C 0D 0E 0F 10 11 12 13 14 15 16 17 18 19 1A 1B 1C 1D 1E 1F")
  Protected app.s = TextDatei("l.appimage", "x")
  Protected bin.s = TextDatei("l.bin", "x")
  Protected cmd.s = TextDatei("l.command", "echo 1")
  Protected desk.s = TextDatei("l.desktop", "[Desktop Entry]")
  Protected prog.s
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    prog = HexDatei("l_prog", "CF FA ED FE 00 00 00 00 00 00 00 00 02 00 00 00 " + StrRepeat("00 ", 48))
  CompilerElse
    prog = HexDatei("l_prog", "7F 45 4C 46 02 01 01 00 00 00 00 00 00 00 00 00 02 00 3E 00 " + StrRepeat("00 ", 44))
  CompilerEndIf
  Assert(StaLohnt(sh, $1A4), "Endung .sh ohne Recht")
  Assert(StaLohnt(cmd, $1A4), "Endung .command ohne Recht")
  Assert(StaLohnt(app, $1A4) And StaLohnt(bin, $1A4), ".appimage und .bin")
  Assert(StaLohnt(os, $1A4), "Skript ohne Endung am Inhalt")
  Assert(StaLohnt(prog, $1A4), "Programm ohne Endung am Inhalt")
  Assert(Not StaLohnt(txt, $1A4), "Text mit Endung lohnt nicht")
  Assert(Not StaLohnt(roh, $1A4), "unbekannte Binärdatei ohne Endung lohnt nicht")
  Assert(StaLohnt(txt, $1ED), "mit Ausführrecht lohnt es")
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    Assert(StaLohnt(desk, $1A4), ".desktop auf Linux")
  CompilerElse
    Assert(Not StaLohnt(desk, $1A4), ".desktop auf macOS ohne Recht")
  CompilerEndIf
EndProcedureUnit

ProcedureUnit StaTerminal_Recht_Name_und_Art()
  Protected sh.s = TextDatei("term.sh", "#!/bin/sh" + #LF$ + "echo 1" + #LF$)
  Protected py.s = TextDatei("term.py", "#!/usr/bin/env python3" + #LF$ + "print(1)" + #LF$)
  Protected pyOhne.s = TextDatei("plain.py", "print(1)" + #LF$)
  Protected roh.s = HexDatei("term_bin", "00 01 02 03 04 05 06 07 08 09 0A 0B 0C 0D 0E 0F 10 11 12 13 14 15 16 17 18 19 1A 1B 1C 1D 1E 1F")
  Protected skriptOhne.s = HexDatei("kaputt.sh", "00 01 02 03 04 05 06 07 08 09 0A 0B 0C 0D 0E 0F 10 11 12 13 14 15 16 17 18 19 1A 1B 1C 1D 1E 1F")
  Protected prog.s
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    prog = HexDatei("term_prog", "CF FA ED FE 00 00 00 00 00 00 00 00 02 00 00 00 " + StrRepeat("00 ", 48))
  CompilerElse
    prog = HexDatei("term_prog", "7F 45 4C 46 02 01 01 00 00 00 00 00 00 00 00 00 02 00 3E 00 " + StrRepeat("00 ", 44))
  CompilerEndIf
  Sh("chmod 755 '" + sh + "'")
  Assert(StaTerminal(sh, DateiRechte(sh)), "Shell-Skript mit Recht")
  Assert(Not StaTerminal(sh, $1A4), "Shell-Skript ohne Recht")
  Sh("chmod 755 '" + py + "'")
  Assert(StaTerminal(py, DateiRechte(py)), "Skript mit #! (auch .py)")
  Sh("chmod 755 '" + pyOhne + "'")
  Assert(Not StaTerminal(pyOhne, DateiRechte(pyOhne)), ".py ohne #! kein Shellskript")
  Sh("chmod 755 '" + roh + "'")
  Assert(Not StaTerminal(roh, DateiRechte(roh)), "unbekannte Binärdatei")
  Sh("chmod 755 '" + skriptOhne + "'")
  Assert(Not StaTerminal(skriptOhne, DateiRechte(skriptOhne)), ".sh mit Binärinhalt")
  Sh("chmod 755 '" + prog + "'")
  Assert(StaTerminal(prog, DateiRechte(prog)), "Programm ohne Endung")
  Assert(Not StaTerminal("tests/term.sh", $1ED), "relativer Pfad")
  Assert(Not StaTerminal("/tmp/zeile" + #LF$ + "x.sh", $1ED), "Zeilenumbruch im Namen")
EndProcedureUnit
