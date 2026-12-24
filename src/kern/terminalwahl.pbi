; terminalwahl.pbi – Entscheidungen für das eingebaute Terminal (Claude, 24.12.2026; ohne Oberfläche, startet selbst nichts)
; Braucht starten.pbi (ShellQuote, StaTextSicher).
;   TwStart(wunsch, codexDa, claudeDa)       was wirklich startet; fehlt das Programm, die Shell
;   TwHinweis(da, anmeldung)                 Zusatz in den Einstellungen
;   TwShell(umgebung.s, konto.s, ersatz.s)   welche Shell
;   TwBefehl(befehl.s)                       erste Eingabe für eine frische Shell; "" = nicht ausführen
;   TwSchritt(lebt, laeuft, befehl.s)        was beim Öffnen zu tun ist
;   TwEinfuegenFragen(text.s, klammer)       vor dem Einfügen nachfragen?
;   TwKlammerBekannt(name.s)                 erkennt dieses Programm Eingefügtes als Ganzes?
;   TwProgrammName(kurz.s, start.s)          wie das laufende Programm in Kopfzeile und Rückfragen heißt
EnableExplicit

Enumeration TwProgramm
  #Tw_Shell
  #Tw_Codex
  #Tw_Claude
EndEnumeration

Enumeration TwAnmeldung
  #Tw_Unbekannt
  #Tw_Angemeldet
  #Tw_Abgemeldet
EndEnumeration

Enumeration TwTat
  #Tw_Zeigen            ; das Terminal, wie es ist
  #Tw_Starten           ; neu starten, es ging nichts verloren
  #Tw_Fragen            ; dort läuft noch ein Programm
EndEnumeration

Procedure.s TwName(programm.i)
  ProcedureReturn StringField("Terminal|Codex|Claude", programm + 1, "|")
EndProcedure

Procedure.i TwStart(wunsch.i, codexDa.i, claudeDa.i)
  If wunsch = #Tw_Codex And codexDa : ProcedureReturn #Tw_Codex : EndIf
  If wunsch = #Tw_Claude And claudeDa : ProcedureReturn #Tw_Claude : EndIf
  ProcedureReturn #Tw_Shell
EndProcedure

; „codex login status“ und „claude auth status“: 0 = angemeldet, 1 = nicht. Alles andere (Zeit abgelaufen, Absturz) sagt nichts aus.
Procedure.i TwAnmeldung(rueckgabe.i)
  If rueckgabe = 0 : ProcedureReturn #Tw_Angemeldet : EndIf
  If rueckgabe = 1 : ProcedureReturn #Tw_Abgemeldet : EndIf
  ProcedureReturn #Tw_Unbekannt
EndProcedure

Procedure.s TwHinweis(da.i, anmeldung.i)
  If Not da : ProcedureReturn "nicht installiert" : EndIf
  ProcedureReturn IIfS(Bool(anmeldung = #Tw_Abgemeldet), "nicht angemeldet, das geht im Terminal", "")
EndProcedure

Procedure.i TwShellGut(pfad.s)
  ProcedureReturn Bool(Left(pfad, 1) = "/" And StaTextSicher(pfad) And FileSize(pfad) > 0)
EndProcedure

Procedure.s TwShell(umgebung.s, konto.s, ersatz.s)
  If TwShellGut(umgebung) : ProcedureReturn umgebung : EndIf
  If TwShellGut(konto) : ProcedureReturn konto : EndIf
  ProcedureReturn ersatz
EndProcedure

; Der Befehl ist die erste Eingabe einer eben gestarteten Shell: Halb Getipptes kann sich so nicht mit ihm vermischen, und nach Strg+Z
; holt „fg“ das Programm zurück. Mit „shell -c befehl; exec shell“ ginge ein angehaltenes Programm verloren.
; Eine frische Shell nimmt auf dem Mac höchstens 1024 Bytes je Zeile an; Längeres käme abgeschnitten an und wird deshalb abgelehnt.
#Tw_MaxZeile = 1000
Procedure.s TwBefehl(befehl.s)
  If befehl = "" Or Not StaTextSicher(befehl) Or StringByteLength(befehl, #PB_UTF8) > #Tw_MaxZeile : ProcedureReturn "" : EndIf
  ProcedureReturn befehl + #CR$
EndProcedure

Procedure.i TwSchritt(lebt.i, laeuft.i, befehl.s)
  If Not lebt : ProcedureReturn #Tw_Starten : EndIf
  If befehl = "" : ProcedureReturn #Tw_Zeigen : EndIf
  ProcedureReturn IIfI(laeuft, #Tw_Fragen, #Tw_Starten)
EndProcedure

; Mehrere Zeilen führt eine Shell sofort aus, wenn das Programm Eingefügtes nicht selbst erkennt. Ein Zeilenende ganz am Schluss zählt mit.
Procedure.i TwEinfuegenFragen(text.s, klammer.i)
  If klammer : ProcedureReturn #False : EndIf
  ProcedureReturn Bool(FindString(text, #LF$) Or FindString(text, #CR$))
EndProcedure

; Für Linux, wo libvte den Zustand nicht verrät. Unbekanntes fragt lieber einmal zu viel. bash kann es ab 5.1.
Procedure.i TwKlammerBekannt(name.s)
  ProcedureReturn Bool(name <> "" And FindString("|bash|zsh|fish|claude|codex|agy|opencode|pi|vim|nvim|nano|micro|emacs|", "|" + name + "|") > 0)
EndProcedure

; kurz: Prozessname. start: die ersten Wörter der Startzeile, durch Zeilenenden getrennt. Claude heißt als Prozess wie seine Version („2.1.354“),
; Codex ist ein Skript für node. Darum zählt das erste Wort, bei Sprachen und Shells das zweite, wenn dort eine Datei steht.
Procedure.s TwProgrammName(kurz.s, start.s)
  Protected n.s = GetFilePart(StringField(start, 1, #LF$)), zwei.s = StringField(start, 2, #LF$)
  If Left(n, 1) = "-" : n = Mid(n, 2) : EndIf
  If zwei <> "" And Left(zwei, 1) <> "-" And (FindString("|node|bun|deno|ruby|perl|sh|bash|zsh|dash|fish|", "|" + n + "|") Or LCase(Left(n, 6)) = "python") : n = GetFilePart(zwei) : EndIf
  If n = "" Or Not StaTextSicher(n) : n = kurz : EndIf
  If n = "" Or Not StaTextSicher(n) : ProcedureReturn "ein Programm" : EndIf
  ProcedureReturn IIfS(Bool(Len(n) > 40), Left(n, 39) + "…", n)
EndProcedure
