; Tests für src/kern/ki.pbi (KI-Programme, Nachricht, Befehlszeile) – pb test tests/test_ki.pb
; Alle Dateien liegen in einem Wegwerf-Ordner unter GetTemporaryDirectory() (Präfix simplinc-pb-ki-).
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/vorschau.pbi"
XIncludeFile "../src/kern/film.pbi"
XIncludeFile "../src/kern/html.pbi"
XIncludeFile "../src/kern/stl.pbi"
XIncludeFile "../src/kern/starten.pbi"
XIncludeFile "../src/kern/ki.pbi"
PureUnitOptions(ThreadOnly, MainCode)

Global KiOrdner.s

; --- Helfer ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Vorbereiten()
  KiOrdner = GetTemporaryDirectory() + "simplinc-pb-ki-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(999999))
  CreateDirectory(KiOrdner)
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  If KiOrdner <> "" And FindString(KiOrdner, GetTemporaryDirectory() + "simplinc-pb-ki-") = 1
    DeleteDirectory(KiOrdner, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
  KiOrdner = ""
EndProcedureUnit

Procedure.s TextDatei(pfad.s, inhalt.s)
  Protected f = CreateFile(#PB_Any, pfad)
  Assert(Bool(f <> 0), "anlegen: " + pfad)
  If inhalt <> "" : WriteString(f, inhalt, #PB_UTF8) : EndIf
  CloseFile(f)
  ProcedureReturn pfad
EndProcedure

Procedure.s ArgQuoted(text.s)
  Protected aus.s = Chr(34), i, n = Len(text), c.s, rueck = 0
  For i = 1 To n
    c = Mid(text, i, 1)
    If c = "\"
      rueck + 1
    ElseIf c = Chr(34)
      aus + RSet("", rueck * 2 + 1, "\") + Chr(34) : rueck = 0
    Else
      aus + RSet("", rueck, "\") + c : rueck = 0
    EndIf
  Next
  ProcedureReturn aus + RSet("", rueck * 2, "\") + Chr(34)
EndProcedure

Procedure Sh(befehl.s)
  Protected p = RunProgram("/bin/sh", "-c " + ArgQuoted(befehl), "", #PB_Program_Open | #PB_Program_Hide), code = -1
  If p : WaitProgram(p) : code = ProgramExitCode(p) : CloseProgram(p) : EndIf
  Assert(Bool(code = 0), "sh: " + befehl)
EndProcedure

Procedure.s Inhalt(pfad.s)
  Protected f = ReadFile(#PB_Any, pfad), s.s, *buf, n
  If f
    n = Lof(f)
    If n > 0
      *buf = AllocateMemory(n)
      If *buf : ReadData(f, *buf, n) : s = PeekS(*buf, n, #PB_UTF8) : FreeMemory(*buf) : EndIf
    EndIf
    CloseFile(f)
  EndIf
  ProcedureReturn s
EndProcedure

; --- Schlüssel, Namen, Nummern ----------------------------------------------------------------------------------------
ProcedureUnit KiNummer_Name_und_Schluessel()
  AssertString(KiSchluessel(0), "codex")
  AssertString(KiSchluessel(1), "claude")
  AssertString(KiSchluessel(2), "agy")
  AssertString(KiSchluessel(3), "opencode")
  AssertString(KiSchluessel(4), "pi")
  AssertString(KiName(0), "Codex")
  AssertString(KiName(1), "Claude")
  AssertString(KiName(2), "Antigravity")
  AssertString(KiName(3), "OpenCode")
  AssertString(KiName(4), "Pi")
  Assert(KiNummer("codex") = 0, "codex")
  Assert(KiNummer("claude") = 1, "claude")
  Assert(KiNummer("agy") = 2, "agy")
  Assert(KiNummer("opencode") = 3, "opencode")
  Assert(KiNummer("pi") = 4, "pi")
  Assert(KiNummer("gibt-es-nicht") = -1, "unbekannt")
  Assert(KiNummer("Claude") = -1, "Groß/klein zählt")
  Assert(KiNummer("") = -1, "leer")
EndProcedureUnit

; --- KiNachricht -----------------------------------------------------------------------------------------------------
ProcedureUnit KiNachricht_leer_und_ein_Eintrag()
  Protected NewList p.s()
  AssertString(KiNachricht(p(), KiOrdner), "", "leere Liste")
  AddElement(p()) : p() = TextDatei(KiOrdner + "/brief.txt", "Hallo")
  Protected soll.s = "Es geht um diesen Eintrag in diesem Ordner:" + #LF$ + "- brief.txt" + #LF$
  soll + "Öffne noch keine dieser Dateien und ändere nichts. Frag mich zuerst, was ich damit vorhabe."
  AssertString(KiNachricht(p(), KiOrdner), soll, "Ordner bekommt / am Ende")
EndProcedureUnit

ProcedureUnit KiNachricht_mehrere_Namen_und_Ordner()
  Protected NewList p.s()
  TextDatei(KiOrdner + "/a.txt", "A")
  TextDatei(KiOrdner + "/b c.txt", "B")
  CreateDirectory(KiOrdner + "/unter")
  AddElement(p()) : p() = KiOrdner + "/a.txt"
  AddElement(p()) : p() = KiOrdner + "/b c.txt"
  AddElement(p()) : p() = KiOrdner + "/unter"
  Protected t.s = KiNachricht(p(), KiOrdner)
  Protected soll.s = "Es geht um diese 3 Einträge in diesem Ordner:" + #LF$ + "- a.txt" + #LF$ + "- b c.txt" + #LF$ + "- unter/" + #LF$
  soll + "Öffne noch keine dieser Dateien und ändere nichts. Frag mich zuerst, was ich damit vorhabe."
  AssertString(t, soll, "Liste")
EndProcedureUnit

ProcedureUnit KiNachricht_Ordner_Wurzel_und_Steuerzeichen()
  Protected NewList p.s()
  AddElement(p()) : p() = "/tmp"
  Protected t.s = KiNachricht(p(), "/")
  Assert(FindString(t, "- tmp/" + #LF$) > 0, "Wurzel /: Name relativ, Ordner mit /")
  Assert(FindString(t, "- /tmp") = 0, "kein führender Schrägstrich im Namen")
  ClearList(p())
  AddElement(p()) : p() = KiOrdner + "/a" + Chr(3) + "b.txt"
  AssertString(KiNachricht(p(), KiOrdner), "", "Steuerzeichen im Namen")
EndProcedureUnit

ProcedureUnit KiNachricht_mehr_als_200_Eintraege_gekuerzt()
  Protected NewList p.s(), i
  For i = 1 To 202
    AddElement(p()) : p() = KiOrdner + "/datei" + Str(i) + ".txt"
  Next
  Protected t.s = KiNachricht(p(), KiOrdner)
  Assert(FindString(t, "- datei1.txt" + #LF$) > 0, "erster Eintrag")
  Assert(FindString(t, "- datei200.txt" + #LF$) > 0, "Eintrag 200")
  Assert(FindString(t, "- datei201.txt" + #LF$) = 0, "Eintrag 201 fehlt")
  Assert(FindString(t, "- datei202.txt" + #LF$) = 0, "Eintrag 202 fehlt")
  Assert(FindString(t, "- … und 2 weitere" + #LF$) > 0, "Kürzung mit Anzahl")
  Assert(FindString(t, "diese 202 Einträge") > 0, "Kopf nennt alle")
EndProcedureUnit

; --- KiZeile ---------------------------------------------------------------------------------------------------------
ProcedureUnit KiZeile_ohne_Textdatei_und_Argumente()
  AssertString(KiZeile(0, "/Applications/Claude.app/Contents/MacOS/claude", "/tmp/ordner", ""),
               "cd '/tmp/ordner' && '/Applications/Claude.app/Contents/MacOS/claude'", "ohne Argumente")
  AssertString(KiZeile(1, "/bin/claude", "/tmp/ordner", "  eins zwei drei  "),
               "cd '/tmp/ordner' && '/bin/claude' 'eins' 'zwei' 'drei'", "mehrere Argumente")
  AssertString(KiZeile(2, "/bin/agy", "/tmp/Ordner mit Leerzeichen", "a b"),
               "cd '/tmp/Ordner mit Leerzeichen' && '/bin/agy' 'a' 'b'", "Leerzeichen im Ordner")
EndProcedureUnit

ProcedureUnit KiZeile_mit_Textdatei_je_Programm()
  Protected q.s = Chr(34)
  Protected ende.s = " " + q + "$(cat '/tmp/text datei'; rm -f '/tmp/text datei')" + q
  AssertString(KiZeile(0, "/bin/codex", "/tmp/x", "a", "/tmp/text datei"),
               "cd '/tmp/x' && '/bin/codex' 'a' --" + ende, "codex --")
  AssertString(KiZeile(1, "/bin/claude", "/tmp/x", "", "/tmp/text datei"),
               "cd '/tmp/x' && '/bin/claude' --" + ende, "claude --")
  AssertString(KiZeile(4, "/bin/pi", "/tmp/x", "", "/tmp/text datei"),
               "cd '/tmp/x' && '/bin/pi' --" + ende, "pi --")
  AssertString(KiZeile(2, "/bin/agy", "/tmp/x", "", "/tmp/text datei"),
               "cd '/tmp/x' && '/bin/agy' -i" + ende, "agy -i")
  AssertString(KiZeile(3, "/bin/opencode", "/tmp/x", "", "/tmp/text datei"),
               "cd '/tmp/x' && '/bin/opencode' --prompt" + ende, "opencode --prompt")
EndProcedureUnit

ProcedureUnit KiZeile_Apostroph_und_Leerzeichen_sicher_eingepackt()
  Protected ordner.s = "/tmp/Ordner mit 'Apostroph' und Leerzeichen"
  Protected zeile.s = KiZeile(1, "/bin/claude", ordner, "eins zwei", "/tmp/datei mit 'Strich'")
  Assert(Left(zeile, 4) = "cd '", "beginnt mit cd")
  Assert(FindString(zeile, "&& '/bin/claude' 'eins' 'zwei' -- ") > 0, "Programm und Argumente getrennt")
  Assert(FindString(zeile, "'\''Apostroph'\''") > 0, "Apostroph im Ordner maskiert")
  Assert(FindString(zeile, "cat '/tmp/datei mit '\''Strich'\'''") > 0, "Apostroph in der Textdatei maskiert")
EndProcedureUnit

; --- echte Ausführung über /bin/sh -c --------------------------------------------------------------------------------
ProcedureUnit KiZeile_laeuft_mit_Shellskript_und_Text_als_ein_Argument()
  Protected ordner.s = KiOrdner + "/ord'ner mit leer" + "/"
  Assert(Bool(CreateDirectory(ordner) <> 0), "Ordner mit Apostroph anlegen")
  Protected skript.s = ordner + "ki_probe.sh"
  Protected log.s = KiOrdner + "/args.log"
  Protected inhalt.s = "Hallo Welt" + #LF$ + "mit 'Apostroph' und Leerzeichen"
  Protected text.s = TextDatei(ordner + "text datei.txt", inhalt)
  Protected s.s = "#!/bin/sh" + #LF$
  s + "{" + #LF$
  s + "  printf 'COUNT=%s\n' " + Chr(34) + "$#" + Chr(34) + #LF$
  s + "  i=1" + #LF$
  s + "  for a in " + Chr(34) + "$@" + Chr(34) + "; do" + #LF$
  s + "    printf 'ARG%s=<%s>\n' " + Chr(34) + "$i" + Chr(34) + " " + Chr(34) + "$a" + Chr(34) + #LF$
  s + "    i=$((i+1))" + #LF$
  s + "  done" + #LF$
  s + "} > " + Chr(34) + log + Chr(34) + #LF$
  TextDatei(skript, s)
  Sh("chmod 755 '" + ReplaceString(skript, "'", "'\''") + "'")
  Protected befehl.s = KiZeile(0, skript, ordner, "", text)
  Assert(Bool(FileSize(text) >= 0), "Textdatei vorher da")
  Sh(befehl)
  Assert(Bool(FileSize(text) = -1), "Textdatei danach gelöscht")
  Protected aus.s = Inhalt(log)
  Protected soll.s = "COUNT=2" + #LF$ + "ARG1=<-->" + #LF$ + "ARG2=<" + inhalt + ">" + #LF$
  AssertString(aus, soll, "Skript bekam -- und den Text als ein Argument")
EndProcedureUnit
