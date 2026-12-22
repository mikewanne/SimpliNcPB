; gitlauf.pbi – git im Hintergrund aufrufen (Claude, 22.12.2026; Roadmap P6)
; Auswertung und Texte stehen in git.pbi. Hier: Programm finden, starten, Zeitgrenze, Ergebnis als Ereignis.
; Der Stand wird nur GELESEN, ohne Sperrdateien (--no-optional-locks) und ohne Hilfsprogramme aus der Projekt-Konfiguration
; (core.fsmonitor=false): Ein fremder Ordner darf beim bloßen Ansehen nichts starten.
; Braucht git.pbi, pfade.pbi, leser.pbi (LeserZaehlen, LeserHalt, LeserFenster).
EnableExplicit

#Ereignis_Git = #PB_Event_FirstCustomValue + 62     ; EventData() = *GitAuftrag

Enumeration
  #Git_Stand
  #Git_Holen            ; git fetch
  #Git_Uebernehmen      ; git pull --ff-only: nie ein Merge, nie Konflikte
  #Git_Beiseite         ; git stash push --include-untracked: wegräumen, aber wiederholbar
EndEnumeration

Structure GitAuftrag
  Was.i
  Seite.i
  Pfad.s
  DauerMs.i
  Ok.i
  Text.s                ; Meldung von git bei Fehlern
  G.GitStand
EndStructure

; Unter macOS nie blind /usr/bin/git starten: Ohne Entwicklerwerkzeuge öffnet es nur ein Installationsfenster.
Procedure.s GitProgramm()
  Static pfad.s, gesucht
  If gesucht : ProcedureReturn pfad : EndIf
  Protected i, p.s
  For i = 1 To 5
    p = StringField("/opt/homebrew/bin/git|/usr/local/bin/git|/Library/Developer/CommandLineTools/usr/bin/git|/Applications/Xcode.app/Contents/Developer/usr/bin/git|/usr/bin/git", i, "|")
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
      If p = "/usr/bin/git" : Break : EndIf
    CompilerEndIf
    If FileSize(p) > 0 : pfad = p : Break : EndIf
  Next
  gesucht = #True
  ProcedureReturn pfad
EndProcedure

; Startet git in wurzel. Rückgabe: Ende-Code, -1 = nicht gestartet, -2 = Zeit abgelaufen oder Programmende
Procedure.i GitLaufen(wurzel.s, args.s, maxMs.i, *aus.String, *fehler.String)
  Protected prog, ende.q = ElapsedMilliseconds() + maxMs, code, z.s, ruhe
  *aus\s = "" : *fehler\s = ""
  prog = RunProgram(GitProgramm(), "--no-optional-locks -c core.fsmonitor=false " + args, wurzel, #PB_Program_Open | #PB_Program_Read | #PB_Program_Error | #PB_Program_Hide | #PB_Program_UTF8)
  If prog = 0 : *fehler\s = "git ließ sich nicht starten" : ProcedureReturn -1 : EndIf
  Repeat
    ruhe = #True
    While AvailableProgramOutput(prog) : *aus\s + ReadProgramString(prog, #PB_UTF8) + #LF$ : ruhe = #False : If ElapsedMilliseconds() > ende Or LeserHalt : Break : EndIf : Wend
    z = ReadProgramError(prog, #PB_UTF8)
    If z <> "" : ruhe = #False : If Len(*fehler\s) < 2000 : *fehler\s + z + #LF$ : EndIf : EndIf
    If ElapsedMilliseconds() > ende Or LeserHalt
      KillProgram(prog) : CloseProgram(prog)
      *fehler\s = "git hat nicht rechtzeitig geantwortet"
      ProcedureReturn -2
    EndIf
    If ruhe
      If Not ProgramRunning(prog) And AvailableProgramOutput(prog) = 0 : Break : EndIf
      Delay(5)
    EndIf
  ForEver
  code = ProgramExitCode(prog)
  CloseProgram(prog)
  ProcedureReturn code
EndProcedure

; Den Auftrag direkt ausführen (Thread und Tests)
Procedure GitAusfuehren(*a.GitAuftrag)
  Protected t.String, f.String, code, start.q = ElapsedMilliseconds()
  *a\Ok = #True
  *a\G\Wurzel = GitWurzel(*a\Pfad)
  If *a\G\Wurzel = "" Or GitProgramm() = "" : *a\G\Wurzel = "" : ProcedureReturn : EndIf
  Select *a\Was
    Case #Git_Holen : code = GitLaufen(*a\G\Wurzel, "fetch --quiet", 120000, @t, @f)
    Case #Git_Uebernehmen : code = GitLaufen(*a\G\Wurzel, "pull --ff-only --quiet", 180000, @t, @f)
    Case #Git_Beiseite : code = GitLaufen(*a\G\Wurzel, "stash push --include-untracked --quiet -m " + PfadArg("SimpliNC PB " + FormatDate("%yyyy-%mm-%dd %hh:%ii", Date())), 60000, @t, @f)
  EndSelect
  If code : *a\Ok = #False : *a\Text = Trim(ReplaceString(f\s, #LF$, " ")) : EndIf
  code = GitLaufen(*a\G\Wurzel, "status --porcelain=v2 --branch", 10000, @t, @f)
  If code = 0
    GitAuswerten(t\s, @*a\G)
  Else
    GitAuswerten("", @*a\G) : *a\G\Fehler = Trim(ReplaceString(f\s, #LF$, " "))
  EndIf
  *a\DauerMs = ElapsedMilliseconds() - start
EndProcedure

Procedure GitThread(*a.GitAuftrag)
  GitAusfuehren(*a)
  If LeserHalt : FreeStructure(*a) : Else : PostEvent(#Ereignis_Git, LeserFenster, 0, 0, *a) : EndIf
  LeserZaehlen(-1)
EndProcedure

Procedure.i GitStarten(was.i, seite.i, pfad.s)
  Protected *a.GitAuftrag = AllocateStructure(GitAuftrag)
  *a\Was = was : *a\Seite = seite : *a\Pfad = pfad
  LeserZaehlen(1)
  If CreateThread(@GitThread(), *a) = 0 : LeserZaehlen(-1) : FreeStructure(*a) : ProcedureReturn #False : EndIf
  ProcedureReturn #True
EndProcedure
