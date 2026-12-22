; Tests für gitlauf.pbi mit echten lokalen Projekten: T/fern.git ist der „Server“, T/a und T/b sind zwei Klone.
; Name und E-Mail stehen nur in der Konfiguration der Testprojekte; GIT_CONFIG_GLOBAL=/dev/null hält die eigenen
; Einstellungen heraus (nur für diesen Testprozess). Alles unter GetTemporaryDirectory() mit Präfix simplinc-pb-.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/eintraege.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/kern/leser.pbi"
XIncludeFile "../src/kern/git.pbi"
XIncludeFile "../src/kern/gitlauf.pbi"
PureUnitOptions(ThreadOnly, MainCode)

Global T.s, ShCode.i

; --- Helfer ----------------------------------------------------------------------------------------------------------
Procedure.s Sh(befehl.s)
  Protected p = RunProgram("/bin/sh", "-c " + Chr(34) + "{ " + befehl + " ; } 2>&1" + Chr(34), "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide), s.s
  ShCode = -1
  If p = 0 : ProcedureReturn "nicht startbar" : EndIf
  While ProgramRunning(p) Or AvailableProgramOutput(p)
    If AvailableProgramOutput(p) : s + ReadProgramString(p) + #LF$ : Else : Delay(5) : EndIf
  Wend
  ShCode = ProgramExitCode(p)
  CloseProgram(p)
  ProcedureReturn s
EndProcedure

; git im Testprojekt T/wo; muss gelingen
Procedure.s Git(wo.s, args.s)
  Protected aus.s = Sh("cd '" + T + wo + "' && '" + GitProgramm() + "' " + args)
  Assert(Bool(ShCode = 0), "git " + args + ": " + aus)
  ProcedureReturn aus
EndProcedure

Procedure Datei(pfad.s, inhalt.s)
  Protected f = CreateFile(#PB_Any, T + pfad)
  Assert(Bool(f <> 0), "anlegen: " + pfad)
  WriteString(f, inhalt, #PB_UTF8) : CloseFile(f)
EndProcedure

Procedure.s Inhalt(pfad.s)
  Protected f = ReadFile(#PB_Any, T + pfad), s.s
  If f = 0 : ProcedureReturn "FEHLT" : EndIf
  s = ReadString(f, #PB_UTF8 | #PB_File_IgnoreEOL)
  CloseFile(f)
  ProcedureReturn s
EndProcedure

Procedure Einrichten(wo.s)
  Git(wo, "config user.name Test")
  Git(wo, "config user.email test@example.invalid")
  Git(wo, "config commit.gpgsign false")
EndProcedure

Procedure Sichern(wo.s, datei.s, inhalt.s)
  Datei(wo + "/" + datei, inhalt)
  Git(wo, "add -A")
  Git(wo, "commit -q -m " + datei)
EndProcedure

Procedure.i Ausfuehren(was.i, wo.s)
  Protected *a.GitAuftrag = AllocateStructure(GitAuftrag)
  *a\Was = was : *a\Pfad = T + wo
  GitAusfuehren(*a)
  ProcedureReturn *a
EndProcedure

; „geändert neu voraus zurück konflikte“
Procedure.s Zahlen(*a.GitAuftrag)
  ProcedureReturn Str(*a\G\Geaendert) + " " + Str(*a\G\Neu) + " " + Str(*a\G\Voraus) + " " + Str(*a\G\Zurueck) + " " + Str(*a\G\Konflikte)
EndProcedure

Procedure Gleich(ist.s, soll.s, was.s)
  Assert(Bool(ist = soll), was + ": ist [" + ist + "] soll [" + soll + "]")
EndProcedure

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Projekte()
  SetEnvironmentVariable("GIT_CONFIG_GLOBAL", "/dev/null")
  SetEnvironmentVariable("GIT_CONFIG_NOSYSTEM", "1")
  Assert(Bool(GitProgramm() <> ""), "git gefunden")
  T = GetTemporaryDirectory() + "simplinc-pb-gittest-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + "/"
  CreateDirectory(T)
  Git("", "init -q --bare -b main fern.git")
  Git("", "clone -q fern.git a")
  Einrichten("a")
  Git("a", "symbolic-ref HEAD refs/heads/main")
  Sichern("a", "eins.txt", "eins")
  Git("a", "push -q -u origin main")
  Git("", "clone -q fern.git b")
  Einrichten("b")
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  If StartsWith(T, GetTemporaryDirectory() + "simplinc-pb-")
    DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

; === Stand ===============================================================================================================
ProcedureUnit Stand_sauber_geaendert_neu()
  Protected *a.GitAuftrag
  CreateDirectory(T + "a/unter")
  *a = Ausfuehren(#Git_Stand, "a/unter")
  Assert(*a\Ok, "Ok")
  Gleich(*a\G\Wurzel, T + "a", "Wurzel von oben gefunden")
  Gleich(*a\G\Zweig + " " + *a\G\Fern + " " + Zahlen(*a), "main origin/main 0 0 0 0 0", "sauber")
  FreeStructure(*a)
  Datei("a/eins.txt", "anders") : Datei("a/neu mit Leerzeichen Ü.txt", "n")
  *a = Ausfuehren(#Git_Stand, "a")
  Gleich(Zahlen(*a) + " " + *a\G\Fehler, "1 1 0 0 0 ", "geändert und neu")
  FreeStructure(*a)
EndProcedureUnit

ProcedureUnit Voraus_und_zurueck_nach_Holen()
  Protected *a.GitAuftrag
  Sichern("a", "zwei.txt", "2") : Git("a", "push -q")
  Sichern("b", "drei.txt", "3") : Sichern("b", "vier.txt", "4")
  *a = Ausfuehren(#Git_Stand, "b")
  Gleich(Zahlen(*a), "0 0 2 0 0", "vor dem Holen: der Stand fragt den Server nicht")
  FreeStructure(*a)
  *a = Ausfuehren(#Git_Holen, "b")
  Assert(*a\Ok, "Holen: " + *a\Text)
  Gleich(Zahlen(*a), "0 0 2 1 0", "nach dem Holen")
  Gleich(Inhalt("b/zwei.txt"), "FEHLT", "Holen ändert keine Dateien")
  FreeStructure(*a)
EndProcedureUnit

; === Übernehmen ==========================================================================================================
ProcedureUnit Uebernehmen_spult_vor()
  Protected *a.GitAuftrag
  Sichern("a", "zwei.txt", "2") : Git("a", "push -q")
  *a = Ausfuehren(#Git_Uebernehmen, "b")
  Assert(*a\Ok, "Übernehmen: " + *a\Text)
  Gleich(Zahlen(*a), "0 0 0 0 0", "danach gleichauf")
  Gleich(Inhalt("b/zwei.txt"), "2", "Datei da")
  Gleich(Git("b", "rev-parse HEAD"), Git("a", "rev-parse HEAD"), "derselbe Commit")
  FreeStructure(*a)
EndProcedureUnit

ProcedureUnit Uebernehmen_auseinander_scheitert()
  Protected *a.GitAuftrag, kopf.s
  Sichern("a", "eins.txt", "von a") : Git("a", "push -q")
  Sichern("b", "eins.txt", "von b")
  Datei("b/offen.txt", "noch nicht gesichert")
  Git("b", "config pull.rebase true")               ; auch dann: weder Rebase noch Merge
  kopf = Git("b", "rev-parse HEAD")
  *a = Ausfuehren(#Git_Uebernehmen, "b")
  Assert(Bool(Not *a\Ok), "Ok = #False")
  Assert(Bool(*a\Text <> ""), "Text von git")
  Gleich(Zahlen(*a), "0 1 1 1 0", "Stand danach")
  Gleich(Git("b", "rev-parse HEAD"), kopf, "Kopf unverändert")
  Gleich(Inhalt("b/eins.txt") + "|" + Inhalt("b/offen.txt"), "von b|noch nicht gesichert", "Dateien unverändert")
  Assert(Bool(FileSize(T + "b/.git/MERGE_HEAD") = -1 And FileSize(T + "b/.git/rebase-merge") = -1), "nichts angefangen")
  FreeStructure(*a)
EndProcedureUnit

; === Beiseite ============================================================================================================
ProcedureUnit Beiseite_und_zurueck()
  Protected *a.GitAuftrag
  Datei("a/eins.txt", "anders") : Datei("a/neu.txt", "n")
  *a = Ausfuehren(#Git_Beiseite, "a")
  Assert(*a\Ok, "Beiseite: " + *a\Text)
  Gleich(Zahlen(*a), "0 0 0 0 0", "sauber")
  Gleich(Inhalt("a/eins.txt") + "|" + Inhalt("a/neu.txt"), "eins|FEHLT", "weggeräumt")
  Assert(Bool(FindString(Git("a", "stash list"), "SimpliNC PB ")), "Name des Stashes")
  FreeStructure(*a)
  Git("a", "stash pop -q")
  Gleich(Inhalt("a/eins.txt") + "|" + Inhalt("a/neu.txt"), "anders|n", "zurückgeholt")
EndProcedureUnit

; === Sonderfälle =========================================================================================================
ProcedureUnit Ordner_ohne_Git()
  Protected *a.GitAuftrag
  CreateDirectory(T + "ohne")
  *a = Ausfuehren(#Git_Stand, "ohne")
  Gleich(*a\G\Wurzel + "|" + *a\G\Zweig, "|", "keine Wurzel")
  FreeStructure(*a)
EndProcedureUnit

ProcedureUnit Fsmonitor_wird_nicht_gestartet()
  Protected *a.GitAuftrag
  Datei("boese.sh", "#!/bin/sh" + #LF$ + ": > '" + T + "marke'" + #LF$)
  Sh("chmod +x '" + T + "boese.sh'")
  Git("a", "config core.fsmonitor '" + T + "boese.sh'")
  Git("a", "status --porcelain")
  Assert(Bool(FileSize(T + "marke") >= 0), "Gegenprobe: gewöhnliches git status startet das Skript")
  DeleteFile(T + "marke")
  *a = Ausfuehren(#Git_Stand, "a")
  Assert(Bool(*a\G\Zweig = "main"), "Stand gelesen")
  Assert(Bool(FileSize(T + "marke") = -1), "Skript nicht gestartet")
  FreeStructure(*a)
EndProcedureUnit

ProcedureUnit Zeitgrenze()
  Protected aus.String, f.String, code, start.q, dauer.q
  Git("a", "config alias.schlaf '!sleep 5'")
  start = ElapsedMilliseconds()
  code = GitLaufen(T + "a", "schlaf", 300, @aus, @f)
  dauer = ElapsedMilliseconds() - start
  Assert(Bool(code = -2), "Ende-Code " + Str(code) + " " + f\s)
  Assert(Bool(dauer < 2000), "Dauer " + Str(dauer) + " ms")
  Assert(Bool(f\s <> ""), "Meldung")
EndProcedureUnit
