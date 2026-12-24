; ki.pbi – KI-Programme im Terminal öffnen und ihnen sagen, um welche Dateien es geht (Claude, 24.12.2026; ohne Oberfläche)
; Die App spricht selbst mit keiner KI: Sie startet nur das installierte Programm im Ordner. Braucht starten.pbi (ShellQuote, StaTextSicher).
;   KiNummer(schluessel.s)                         "claude" → Nummer, -1 = kein KI-Programm
;   KiNachricht(pfade(), ordner.s)                 erste Nachricht mit den Namen, "" = nichts mitzugeben oder Namen mit Steuerzeichen
;   KiZeile(nr, exe.s, ordner.s, argumente.s, textdatei.s)   Befehl für das Terminal
;   AgentPfad(programm.s)                          wo es installiert ist, "" = gar nicht
EnableExplicit

#Ki_Anzahl = 5
#Ki_Schluessel$ = "codex|claude|agy|opencode|pi"           ; zugleich der Name des Programms
#Ki_Namen$ = "Codex|Claude|Antigravity|OpenCode|Pi"
#Ki_MaxNamen = 200

Procedure.s KiSchluessel(nr.i)
  ProcedureReturn StringField(#Ki_Schluessel$, nr + 1, "|")
EndProcedure
Procedure.s KiName(nr.i)
  ProcedureReturn StringField(#Ki_Namen$, nr + 1, "|")
EndProcedure
Procedure.i KiNummer(schluessel.s)
  Protected i
  For i = 0 To #Ki_Anzahl - 1 : If KiSchluessel(i) = schluessel : ProcedureReturn i : EndIf : Next
  ProcedureReturn -1
EndProcedure

; Die KI soll erst fragen, nicht gleich loslegen: Beim Öffnen steht noch nicht fest, was mit den Dateien geschehen soll.
; Nicht „Lies und ändere noch nichts“: Das verstand ein Programm in der Probe als „lies!“.
Procedure.s KiNachricht(List pfade.s(), ordner.s)
  Protected t.s, n, name.s
  If ListSize(pfade()) = 0 : ProcedureReturn "" : EndIf
  If Right(ordner, 1) <> "/" : ordner + "/" : EndIf
  ForEach pfade()
    If Not StaTextSicher(pfade()) : ProcedureReturn "" : EndIf
    n + 1 : If n > #Ki_MaxNamen : Continue : EndIf
    name = pfade() : If Left(name, Len(ordner)) = ordner : name = Mid(name, Len(ordner) + 1) : EndIf
    t + "- " + name + IIfS(Bool(FileSize(pfade()) = -2), "/", "") + #LF$
  Next
  If n > #Ki_MaxNamen : t + "- … und " + Str(n - #Ki_MaxNamen) + " weitere" + #LF$ : EndIf
  ProcedureReturn "Es geht um " + IIfS(Bool(n = 1), "diesen Eintrag", "diese " + Str(n) + " Einträge") + " in diesem Ordner:" + #LF$ + t + "Öffne noch keine dieser Dateien und ändere nichts. Frag mich zuerst, was ich damit vorhabe."
EndProcedure

; Der Text steht in einer Datei, die sich beim Lesen selbst löscht: Das Terminal tippt den Befehl ein, und eine frisch geöffnete Shell
; nimmt auf dem Mac höchstens 1024 Zeichen je Zeile an.
Procedure.s KiZeile(nr.i, exe.s, ordner.s, argumente.s, textdatei.s = "")
  Protected b.s = "cd " + ShellQuote(ordner) + " && " + ShellQuote(exe), i, t.s
  argumente = Trim(argumente)
  For i = 1 To CountString(argumente, " ") + 1
    t = StringField(argumente, i, " ") : If t <> "" : b + " " + ShellQuote(t) : EndIf
  Next
  If textdatei = "" : ProcedureReturn b : EndIf
  Select KiSchluessel(nr)
    Case "agy" : b + " -i"
    Case "opencode" : b + " --prompt"
    Default : b + " --"
  EndSelect
  ProcedureReturn b + ~" \"$(cat " + ShellQuote(textdatei) + "; rm -f " + ShellQuote(textdatei) + ~")\""
EndProcedure

; Suchwege wie im Original (core/platformpaths.py): Aus dem Dock gestartet, kennt die App den Suchpfad der Shell nicht
Procedure.s AgentPfad(befehl.s)
  Protected suchpfad.s = GetEnvironmentVariable("PATH"), heim.s = GetHomeDirectory(), i, n, d.s, verz, name.s
  suchpfad + ":" + heim + ".local/bin:" + heim + "bin:" + heim + ".opencode/bin:/opt/homebrew/bin:/usr/local/bin:/opt/local/bin"
  If ExamineDirectory(0, heim + ".nvm/versions/node", "*")
    While NextDirectoryEntry(0)
      name = DirectoryEntryName(0)
      If name <> "." And name <> ".." : suchpfad + ":" + heim + ".nvm/versions/node/" + name + "/bin" : EndIf
    Wend
    FinishDirectory(0)
  EndIf
  n = CountString(suchpfad, ":") + 1
  For i = 1 To n
    d = StringField(suchpfad, i, ":")
    If d <> "" And FileSize(PfadVerbinden(d, befehl)) > 0 : ProcedureReturn PfadVerbinden(d, befehl) : EndIf
  Next
  ProcedureReturn ""
EndProcedure
