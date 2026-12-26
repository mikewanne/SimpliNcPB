; Tests für src/kern/terminalwahl.pbi – pb test tests/test_terminalwahl.pb (startet keine Programme)
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/vorschau.pbi"
XIncludeFile "../src/kern/film.pbi"
XIncludeFile "../src/kern/html.pbi"
XIncludeFile "../src/kern/stl.pbi"
XIncludeFile "../src/kern/starten.pbi"
XIncludeFile "../src/kern/terminalwahl.pbi"
PureUnitOptions(ThreadOnly, MainCode)

ProcedureUnit Fehlt_das_Programm_startet_die_Shell()
  Assert(TwStart(#Tw_Claude, #True, #True) = #Tw_Claude, "Claude gewünscht und da")
  Assert(TwStart(#Tw_Claude, #True, #False) = #Tw_Shell, "Claude fehlt, Codex springt nicht ein")
  Assert(TwStart(#Tw_Codex, #True, #False) = #Tw_Codex, "Codex da")
  Assert(TwStart(#Tw_Codex, #False, #True) = #Tw_Shell, "Codex fehlt")
  Assert(TwStart(#Tw_Shell, #True, #True) = #Tw_Shell, "Shell gewünscht")
  Assert(TwStart(99, #True, #True) = #Tw_Shell, "kaputte Einstellung")
EndProcedureUnit

ProcedureUnit Hinweis_nur_wenn_sicher()
  Assert(TwHinweis(#False, #Tw_Angemeldet) = "nicht installiert", "fehlt")
  Assert(FindString(TwHinweis(#True, TwAnmeldung(1)), "nicht angemeldet") = 1, "abgemeldet")
  Assert(TwHinweis(#True, TwAnmeldung(0)) = "", "angemeldet")
  Assert(TwHinweis(#True, TwAnmeldung(-1)) = "" And TwHinweis(#True, TwAnmeldung(137)) = "", "Prüfung gescheitert: nichts behaupten")
EndProcedureUnit

ProcedureUnit Shell_nur_mit_vollem_Pfad()
  Assert(TwShell("/bin/sh", "/bin/bash", "/bin/zsh") = "/bin/sh", "aus der Umgebung")
  Assert(TwShell("", "/bin/sh", "/x") = "/bin/sh", "aus dem Konto")
  Assert(TwShell("sh", "/gibt/es/nicht", "/bin/ersatz") = "/bin/ersatz", "ohne vollen Pfad oder nicht vorhanden: Ersatz")
  Assert(TwShell("/bin/sh" + #LF$ + "x", "", "/bin/ersatz") = "/bin/ersatz", "Steuerzeichen: Ersatz")
  Assert(TwShell("/bin", "", "/bin/ersatz") = "/bin/ersatz", "ein Ordner ist keine Shell")
EndProcedureUnit

ProcedureUnit Befehl_nur_ganz_oder_gar_nicht()
  Assert(TwBefehl("cd '/a b' && 'claude'") = "cd '/a b' && 'claude'" + #CR$, "mit Return am Ende")
  Assert(TwBefehl("") = "", "kein Befehl")
  Assert(TwBefehl("echo a" + #LF$ + "rm b") = "" And TwBefehl("echo " + Chr(27) + "[0m") = "", "Steuerzeichen: nicht ausführen")
  Assert(TwBefehl(LSet("", #Tw_MaxZeile, "x")) <> "" And TwBefehl(LSet("", #Tw_MaxZeile + 1, "x")) = "", "zu lang: lieber gar nicht als abgeschnitten")
  Assert(TwBefehl(LSet("", 600, "ä")) = "", "gezählt werden Bytes, nicht Zeichen")
EndProcedureUnit

ProcedureUnit Dateiname_wird_nie_zum_Befehl()
  Protected b.s = Chr(92), n.s = "x'; touch /tmp/pwned; echo '"
  Assert(ShellQuote(n) = "'x'" + b + "''; touch /tmp/pwned; echo '" + b + "'''", ShellQuote(n))
  n = "$(id) `id` " + Chr(34) + "; &" : Assert(ShellQuote(n) = "'" + n + "'", ShellQuote(n))
EndProcedureUnit

ProcedureUnit Laufendes_wird_nie_ungefragt_beendet()
  Assert(TwSchritt(#False, #False, "") = #Tw_Starten And TwSchritt(#False, #False, "claude") = #Tw_Starten, "noch keins da")
  Assert(TwSchritt(#True, #True, "") = #Tw_Zeigen And TwSchritt(#True, #False, "") = #Tw_Zeigen, "nur zeigen")
  Assert(TwSchritt(#True, #False, "claude") = #Tw_Starten, "Shell wartet nur")
  Assert(TwSchritt(#True, #True, "claude") = #Tw_Fragen, "es läuft etwas: fragen")
EndProcedureUnit

ProcedureUnit Mehrere_Zeilen_einfuegen_fragt()
  Assert(TwEinfuegenFragen("ls -la", #False) = #False, "eine Zeile")
  Assert(TwEinfuegenFragen("ls" + #LF$, #False) And TwEinfuegenFragen("ls" + #CR$ + "rm x", #False), "führt sofort etwas aus")
  Assert(TwEinfuegenFragen("a" + #LF$ + "b", #True) = #False, "das Programm erkennt Eingefügtes selbst")
  Assert(TwKlammerBekannt("bash") And TwKlammerBekannt("claude") And TwKlammerBekannt("codex"))
  Assert(TwKlammerBekannt("sh") = #False And TwKlammerBekannt("dash") = #False And TwKlammerBekannt("python3") = #False And TwKlammerBekannt("") = #False, "führt Zeilen sofort aus: fragen")
EndProcedureUnit

ProcedureUnit Laufendes_Programm_heisst_wie_getippt()
  Protected n.s = #LF$
  Assert(TwProgrammName("2.1.354", "claude" + n + "--resume") = "claude", "Prozess heißt wie die Version")
  Assert(TwProgrammName("2.1.354", "/Users/x/.local/bin/claude") = "claude", "mit ganzem Pfad gestartet")
  Assert(TwProgrammName("node", "node" + n + "/opt/homebrew/bin/codex") = "codex", "Skript für node")
  Assert(TwProgrammName("bash", "/bin/bash" + n + "./auf räumen.sh" + n + "-x") = "auf räumen.sh")
  Assert(TwProgrammName("Python", "python3.13" + n + "-m" + n + "http.server") = "python3.13", "kein Dateiname")
  Assert(TwProgrammName("cat", "cat" + n + "/tmp/claude") = "cat", "der Name der Datei zählt nicht")
  Assert(TwProgrammName("bash", "-bash") = "bash" And TwProgrammName("sleep", "") = "sleep" And TwProgrammName("", "") = "ein Programm")
  Assert(TwProgrammName("böse", "a" + Chr(27) + "[2J") = "böse" And Len(TwProgrammName("x", LSet("", 500, "y"))) = 40, "Steuerzeichen, Überlänge")
EndProcedureUnit
