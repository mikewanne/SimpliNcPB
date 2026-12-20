; kontext.pbi – Datei-Kontextmenü genau wie im Original (ui/mainwindow.py _build_file_context_menu, M-23)
; Claude, 20.12.2026. Mit: Nur „X“ …, n markierte Einträge …, Verschieben nach ›/Kopieren nach ›, Neuer Ordner mit
; Auswahl, Rückgängig, Löschen, Pfad kopieren, Terminal mit Codex/Claude/Muse, Neue Datei/Neuer Ordner,
; Paketinhalt zeigen, Symbolischen Link erstellen, Menü ohne Mittelsteg, Sortieren nach ›.
EnableExplicit

Enumeration KontextPunkte 3000
  #K_Oeffnen
  #K_Info
  #K_Bearbeiten
  #K_Umbenennen
  #K_NurKopieren
  #K_NurVerschieben
  #K_Kopieren
  #K_Verschieben
  #K_NeuerOrdnerAuswahl
  #K_Rueckgaengig
  #K_NurLoeschen
  #K_Loeschen
  #K_PfadKopieren
  #K_AgentCodex
  #K_AgentClaude
  #K_AgentMuse
  #K_NeueDatei
  #K_NeuerOrdner
  #K_Paketinhalt
  #K_Symlink
  #K_SeitenleisteZeigen
  #K_Lesezeichen
  #K_AuftraegeZeigen
  #K_AnordnungWechseln
  #K_Einstellungen
  #K_SortName
  #K_SortArt
  #K_SortGroesse
  #K_SortDatum
  #K_SortAbsteigend
  #K_AndererOrdnerVerschieben
  #K_AndererOrdnerKopieren
EndEnumeration
#K_ZielVerschieben = 3200     ; + Index in KontextZiele()
#K_ZielKopieren = 3400

Global NewList KontextZiele.s()            ; Ziele der Untermenüs (Index = Menüpunkt - Basis)
Global NewList KontextQuellen.s()          ; Auswahl zum Zeitpunkt des Menüs
Global KontextGeklickt.s                    ; angeklickter Eintrag (Vollpfad) oder ""
Global KontextSeite.i
Global NewList LetzteVerschiebung.s()      ; "ziel" + Chr(9) + "dev:ino" + Chr(9) + "ursprung" (Rückgängig)

; --- Agenten wie Original (core/platformpaths.py AGENT_TERMINALS, _user_bin_dirs) --------------------------------------
Procedure.s AgentPfad(befehl.s)
  Protected suchpfad.s = GetEnvironmentVariable("PATH"), heim.s = GetHomeDirectory(), i, n, d.s, verz, name.s
  suchpfad + ":" + heim + ".local/bin:" + heim + "bin:/opt/homebrew/bin:/usr/local/bin:/opt/local/bin"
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

Procedure.s ShellQuote(s.s)
  ProcedureReturn "'" + ReplaceString(s, "'", "'\''") + "'"
EndProcedure

; Startet Terminal.app oder iTerm2 im Ordner und darin den Agenten (Skripte wörtlich aus dem Original).
; Der Shell-Befehl geht über eine Datei an osascript – nie in den Skripttext eingebettet (wie Original: argv).
Procedure AgentTerminalOeffnen(agent.s, ordner.s, argumente.s, terminal.s)
  Protected exe.s = AgentPfad(agent), befehl.s, skript.s, sDatei.s, bDatei.s, f, i, n, t.s
  If exe = ""
    MeldungZeigen(UCase(Left(agent, 1)) + Mid(agent, 2) + " ist nicht installiert.") : ProcedureReturn
  EndIf
  If terminal = "iterm2" And FileSize("/Applications/iTerm.app") <> -2 And FileSize(GetHomeDirectory() + "Applications/iTerm.app") <> -2
    MeldungZeigen("iTerm2 nicht gefunden – Terminal wird verwendet.") : terminal = "terminal"
  EndIf
  befehl = "cd " + ShellQuote(ordner) + " && " + ShellQuote(exe)
  argumente = Trim(argumente)
  If argumente <> ""
    n = CountString(argumente, " ") + 1
    For i = 1 To n
      t = StringField(argumente, i, " ")
      If t <> "" : befehl + " " + ShellQuote(t) : EndIf
    Next
  EndIf
  If terminal = "iterm2"
    Restore SkriptITerm2
  Else
    Restore SkriptTerminal
  EndIf
  Repeat
    Read.s t
    If t = "" : Break : EndIf
    skript + t + #LF$
  ForEver
  sDatei = GetTemporaryDirectory() + "simplinc-pb-agent-" + Str(Random(99999999)) + ".applescript"
  bDatei = sDatei + ".cmd"
  f = CreateFile(#PB_Any, sDatei, #PB_UTF8) : If f : WriteString(f, skript, #PB_UTF8) : CloseFile(f) : EndIf
  f = CreateFile(#PB_Any, bDatei, #PB_UTF8) : If f : WriteString(f, befehl, #PB_UTF8) : CloseFile(f) : EndIf
  RunProgram("/usr/bin/osascript", Chr(34) + sDatei + Chr(34) + " " + Chr(34) + bDatei + Chr(34), "")
EndProcedure

; --- Auswahl ---------------------------------------------------------------------------------------------------------
Procedure.i KontextIstInnerhalb(pfad.s, List quellen.s())
  Protected p.s = PfadNormal(pfad)
  ForEach quellen()
    If p = PfadNormal(quellen()) Or StartsWith(p, PfadNormal(quellen()) + "/") : ProcedureReturn #True : EndIf
  Next
  ProcedureReturn #False
EndProcedure

Procedure KontextZielHinzu(menueBasis.i, text.s, pfad.s)
  If pfad = "" Or KontextIstInnerhalb(pfad, KontextQuellen()) : ProcedureReturn : EndIf
  LastElement(KontextZiele()) : AddElement(KontextZiele()) : KontextZiele() = pfad
  MenuItem(menueBasis + ListIndex(KontextZiele()), text)
EndProcedure

; Untermenü „Verschieben nach“ / „Kopieren nach“ (Original _fill_target_menu)
Procedure KontextZielMenue(*l.Liste, basis.i, andererOrdner.i)
  Protected i, n = 0, eltern.s, andere.s, NewList ordner.s()
  For i = 0 To *l\Anzahl - 1
    If *l\Zeile(i)\Typ = #Typ_Ordner : AddElement(ordner()) : ordner() = *l\Zeile(i)\Name : EndIf
  Next
  SortList(ordner(), #PB_Sort_Ascending | #PB_Sort_NoCase)
  ForEach ordner()
    n + 1
    If n > 25 : Break : EndIf
    KontextZielHinzu(basis, ordner(), PfadVerbinden(*l\Pfad, ordner()))
  Next
  If ListSize(ordner()) > 25
    MenuItem(basis + 199, "… " + Str(ListSize(ordner()) - 25) + " weitere (über „Anderer Ordner …“)")
    DisableMenuItem(#M_Kontext, basis + 199, #True)
  EndIf
  eltern = PfadEltern(*l\Pfad)
  If eltern <> "" And PfadNormal(eltern) <> PfadNormal(*l\Pfad) : KontextZielHinzu(basis, ".. (übergeordneter Ordner)", eltern) : EndIf
  MenuBar()
  andere = Seite(1 - *l\Seite)\Pfad
  KontextZielHinzu(basis, "Fenster " + Str(2 - *l\Seite) + ": " + IIfS(Bool(PfadName(andere) = ""), andere, PfadName(andere)), andere)
  If ListSize(Einst\Lesezeichen())
    MenuBar()
    n = 0
    ForEach Einst\Lesezeichen()
      n + 1 : If n > 15 : Break : EndIf
      KontextZielHinzu(basis, "★ " + Einst\Lesezeichen()\Name, Einst\Lesezeichen()\Pfad)
    Next
  EndIf
  MenuBar()
  MenuItem(andererOrdner, "Anderer Ordner …")
EndProcedure

Procedure KontextMenueZeigen(s.i, zeile.i)
  Protected *l.Liste = @Seite(s), kurz.s, mixed, n, anzahl, i, aktive = AuftraegeAktiv()
  KontextSeite = s
  KontextGeklickt = ""
  If zeile >= 0 And zeile < *l\Anzahl And *l\Zeile(zeile)\Typ <> #Typ_Hoch
    KontextGeklickt = ListeVoll(*l, *l\Zeile(zeile)\Name)
  EndIf
  ClearList(KontextQuellen()) : ClearList(KontextZiele())
  anzahl = MapSize(*l\Korb())
  If anzahl
    ForEach *l\Korb() : AddElement(KontextQuellen()) : KontextQuellen() = MapKey(*l\Korb()) : Next
    SortList(KontextQuellen(), #PB_Sort_Ascending | #PB_Sort_NoCase)
  ElseIf KontextGeklickt <> ""
    AddElement(KontextQuellen()) : KontextQuellen() = KontextGeklickt
  EndIf
  mixed = Bool(anzahl > 0 And KontextGeklickt <> "" And FindMapElement(*l\Korb(), KontextGeklickt) = 0)
  kurz = PfadName(KontextGeklickt)

  If IsMenu(#M_Kontext) : FreeMenu(#M_Kontext) : EndIf
  CreatePopupMenu(#M_Kontext)
  MenuItem(#K_Oeffnen, "Öffnen")
  MenuItem(#K_Info, "Anzeigen / Eigenschaften")
  MenuItem(#K_Bearbeiten, "Bearbeiten")
  MenuItem(#K_Umbenennen, "Umbenennen …")
  DisableMenuItem(#M_Kontext, #K_Oeffnen, Bool(KontextGeklickt = ""))
  DisableMenuItem(#M_Kontext, #K_Info, Bool(KontextGeklickt = ""))
  DisableMenuItem(#M_Kontext, #K_Bearbeiten, Bool(KontextGeklickt = "" Or *l\Zeile(zeile)\Typ = #Typ_Ordner))
  DisableMenuItem(#M_Kontext, #K_Umbenennen, Bool(KontextGeklickt = ""))
  MenuBar()
  If mixed
    MenuItem(#K_NurKopieren, "Nur „" + kurz + "“ kopieren")
    MenuItem(#K_NurVerschieben, "Nur „" + kurz + "“ verschieben")
    MenuBar()
  EndIf
  MenuItem(#K_Kopieren, IIfS(Bool(anzahl > 0), Str(anzahl) + " markierte Einträge kopieren", "Kopieren"))
  MenuItem(#K_Verschieben, IIfS(Bool(anzahl > 0), Str(anzahl) + " markierte Einträge verschieben", "Verschieben"))
  DisableMenuItem(#M_Kontext, #K_Kopieren, Bool(ListSize(KontextQuellen()) = 0))
  DisableMenuItem(#M_Kontext, #K_Verschieben, Bool(ListSize(KontextQuellen()) = 0))
  If ListSize(KontextQuellen())
    OpenSubMenu("Verschieben nach")
    KontextZielMenue(*l, #K_ZielVerschieben, #K_AndererOrdnerVerschieben)
    CloseSubMenu()
    OpenSubMenu("Kopieren nach")
    KontextZielMenue(*l, #K_ZielKopieren, #K_AndererOrdnerKopieren)
    CloseSubMenu()
  EndIf
  MenuItem(#K_NeuerOrdnerAuswahl, "Neuer Ordner mit Auswahl …")
  DisableMenuItem(#M_Kontext, #K_NeuerOrdnerAuswahl, Bool(ListSize(KontextQuellen()) = 0))
  If ListSize(LetzteVerschiebung())
    n = ListSize(LetzteVerschiebung())
    MenuItem(#K_Rueckgaengig, "Rückgängig: " + Str(n) + IIfS(Bool(n = 1), " verschobenen Eintrag", " verschobene Einträge") + " zurück")
    DisableMenuItem(#M_Kontext, #K_Rueckgaengig, Bool(aktive > 0))
  EndIf
  MenuBar()
  If mixed : MenuItem(#K_NurLoeschen, "Nur „" + kurz + "“ löschen") : EndIf
  MenuItem(#K_Loeschen, IIfS(Bool(anzahl > 0), Str(anzahl) + " markierte Einträge löschen", "Löschen"))
  DisableMenuItem(#M_Kontext, #K_Loeschen, Bool(ListSize(KontextQuellen()) = 0))
  MenuBar()
  MenuItem(#K_PfadKopieren, "Pfad kopieren")
  MenuBar()
  n = 0
  If AgentPfad("codex") <> "" : MenuItem(#K_AgentCodex, "Terminal mit Codex öffnen") : n + 1 : EndIf
  If AgentPfad("claude") <> "" : MenuItem(#K_AgentClaude, "Terminal mit Claude öffnen") : n + 1 : EndIf
  If AgentPfad("muse") <> "" : MenuItem(#K_AgentMuse, "Terminal mit Muse öffnen") : n + 1 : EndIf
  If n : MenuBar() : EndIf
  MenuItem(#K_NeueDatei, "Neue Datei …")
  MenuItem(#K_NeuerOrdner, "Neuer Ordner …")
  If KontextGeklickt <> "" And *l\Zeile(zeile)\App : MenuItem(#K_Paketinhalt, "Paketinhalt zeigen") : EndIf
  MenuItem(#K_Symlink, "Symbolischen Link erstellen …")
  DisableMenuItem(#M_Kontext, #K_Symlink, Bool(KontextGeklickt = ""))
  If Not Einst\ZeigeMittelsteg
    ; Ohne Mittelsteg bleibt alles über dieses Menü erreichbar (wie Original)
    MenuBar()
    MenuItem(#K_SeitenleisteZeigen, "Seitenleiste anzeigen")
    SetMenuItemState(#M_Kontext, #K_SeitenleisteZeigen, Einst\ZeigeSeitenleiste)
    MenuItem(#K_Lesezeichen, "Lesezeichen / Orte …")
    MenuItem(#K_AuftraegeZeigen, "Aufträge anzeigen")
    MenuItem(#K_AnordnungWechseln, "Anordnung wechseln")
    MenuItem(#K_Einstellungen, "Einstellungen …")
  EndIf
  MenuBar()
  OpenSubMenu("Sortieren nach")
  MenuItem(#K_SortName, "Name") : MenuItem(#K_SortArt, "Art") : MenuItem(#K_SortGroesse, "Größe") : MenuItem(#K_SortDatum, "Datum")
  SetMenuItemState(#M_Kontext, #K_SortName + *l\SortSpalte, #True)
  MenuBar()
  MenuItem(#K_SortAbsteigend, "Absteigend")
  SetMenuItemState(#M_Kontext, #K_SortAbsteigend, Bool(Not *l\SortAuf))
  CloseSubMenu()
  DisplayPopupMenu(#M_Kontext, WindowID(#Fenster))
EndProcedure

; --- Aktionen --------------------------------------------------------------------------------------------------------
Procedure KontextUebertragen(List quellen.s(), ziel.s, verschieben.i)
  Protected NewList q.s(), alle = #True
  ForEach quellen()
    AddElement(q()) : q() = quellen()
    If PfadNormal(PfadEltern(quellen())) <> PfadNormal(ziel) : alle = #False : EndIf
  Next
  If ListSize(q()) = 0 : ProcedureReturn : EndIf
  If KontextIstInnerhalb(ziel, q()) Or alle
    MeldungZeigen("Dorthin geht es nicht (Ziel ist die Quelle selbst oder schon ihr Ordner).") : ProcedureReturn
  EndIf
  AuftragNeu(IIfI(verschieben, #Art_Verschieben, #Art_Kopieren), ziel, q())
  ClearMap(Seite(KontextSeite)\Korb()) : ListeZeichnen(@Seite(KontextSeite))
  AuftraegePlanen()
EndProcedure

Procedure KontextNeuerOrdnerMitAuswahl()
  Protected name.s, ordner.s, NewList q.s()
  If ListSize(KontextQuellen()) = 0 : ProcedureReturn : EndIf
  DialogOffen = #True
  name = DialogName("Neuer Ordner mit Auswahl", "Name des neuen Ordners für die Auswahl:", "")
  DialogOffen = #False
  If name = "" : ProcedureReturn : EndIf
  ordner = PfadVerbinden(Seite(KontextSeite)\Pfad, name)
  If SysMkdir(ordner, $1ED) <> 0
    DialogOffen = #True : DialogWahl("Neuer Ordner mit Auswahl", "„" + name + "“: " + SysFehlerText(SysErrno()), "OK") : DialogOffen = #False
    ProcedureReturn
  EndIf
  ForEach KontextQuellen() : AddElement(q()) : q() = KontextQuellen() : Next
  AuftragNeu(#Art_Verschieben, ordner, q())
  ClearMap(Seite(KontextSeite)\Korb())
  AuftraegePlanen()
  Gehe(KontextSeite, Seite(KontextSeite)\Pfad, name)
EndProcedure

Procedure KontextSymlink()
  Protected ziel.s, name.s, e
  If KontextGeklickt = "" : ProcedureReturn : EndIf
  name = PfadName(KontextGeklickt)
  ziel = PfadVerbinden(Seite(1 - KontextSeite)\Pfad, name)
  If FileSize(ziel) <> -1 Or SysEchterPfad(ziel) <> "" : name = AuftragFreierName(Seite(1 - KontextSeite)\Pfad, name) : ziel = PfadVerbinden(Seite(1 - KontextSeite)\Pfad, name) : EndIf
  If SysSymlink(KontextGeklickt, ziel) <> 0
    e = SysErrno()
    DialogOffen = #True : DialogWahl("Symbolischen Link erstellen", SysFehlerText(e) + ": " + ziel, "OK") : DialogOffen = #False
  EndIf
  Aktualisieren(1 - KontextSeite)
EndProcedure

Procedure KontextRueckgaengig()
  Protected NewList q.s(), *a.Auftrag
  If ListSize(LetzteVerschiebung()) = 0 : MeldungZeigen("Nichts zum Rückgängigmachen.", 3000) : ProcedureReturn : EndIf
  If AuftraegeAktiv() : MeldungZeigen("Rückgängig geht erst, wenn alle Aufträge fertig sind.") : ProcedureReturn : EndIf
  ForEach LetzteVerschiebung() : AddElement(q()) : q() = LetzteVerschiebung() : Next
  ClearList(LetzteVerschiebung())
  *a = AuftragNeu(#Art_Rueckgaengig, "", q())
  AuftraegePlanen()
EndProcedure

; Nach einem Verschiebe-Auftrag: dessen Einträge werden die neue „letzte Verschiebung“ (Original A-11)
Procedure KontextLetzteMerken(*a.Auftrag)
  If *a\Art <> #Art_Verschieben Or ListSize(*a\Rueck()) = 0 : ProcedureReturn : EndIf
  ClearList(LetzteVerschiebung())
  ForEach *a\Rueck() : AddElement(LetzteVerschiebung()) : LetzteVerschiebung() = *a\Rueck() : Next
EndProcedure

; Rückgabe #True, wenn der Menüpunkt zum Kontextmenü gehörte
Procedure.i KontextEreignis(m.i)
  Protected *l.Liste = @Seite(KontextSeite), NewList q.s(), p.s, z.s
  Select m
    Case #K_Oeffnen : Oeffnen(KontextSeite)
    Case #K_Info : AktionInfo()
    Case #K_Bearbeiten
      If Einst\Editor <> ""
        RunProgram("/usr/bin/open", "-a " + Chr(34) + Einst\Editor + Chr(34) + " " + Chr(34) + KontextGeklickt + Chr(34), "")
      Else
        RunProgram("/usr/bin/open", "-t " + Chr(34) + KontextGeklickt + Chr(34), "")
      EndIf
    Case #K_Umbenennen : AktionUmbenennen()
    Case #K_NurKopieren, #K_NurVerschieben
      AddElement(q()) : q() = KontextGeklickt
      KontextUebertragen(q(), Seite(1 - KontextSeite)\Pfad, Bool(m = #K_NurVerschieben))
    Case #K_Kopieren, #K_Verschieben
      KontextUebertragen(KontextQuellen(), Seite(1 - KontextSeite)\Pfad, Bool(m = #K_Verschieben))
    Case #K_NeuerOrdnerAuswahl : KontextNeuerOrdnerMitAuswahl()
    Case #K_Rueckgaengig : KontextRueckgaengig()
    Case #K_NurLoeschen
      AddElement(q()) : q() = KontextGeklickt
      AuftragNeu(#Art_Papierkorb, *l\Pfad, q()) : AuftraegePlanen()
    Case #K_Loeschen
      ForEach KontextQuellen() : AddElement(q()) : q() = KontextQuellen() : Next
      AuftragNeu(#Art_Papierkorb, *l\Pfad, q()) : ClearMap(*l\Korb()) : ListeZeichnen(*l) : AuftraegePlanen()
    Case #K_PfadKopieren : SetClipboardText(IIfS(Bool(KontextGeklickt <> ""), KontextGeklickt, *l\Pfad))
    Case #K_AgentCodex : AgentTerminalOeffnen("codex", *l\Pfad, Einst\ArgsCodex, Einst\Terminal)
    Case #K_AgentClaude : AgentTerminalOeffnen("claude", *l\Pfad, Einst\ArgsClaude, Einst\Terminal)
    Case #K_AgentMuse : AgentTerminalOeffnen("muse", *l\Pfad, Einst\ArgsMuse, Einst\Terminal)
    Case #K_NeueDatei : AktionNeueDatei()
    Case #K_NeuerOrdner : AktionNeuerOrdner()
    Case #K_Paketinhalt : If KontextGeklickt <> "" : Gehe(KontextSeite, KontextGeklickt) : EndIf
    Case #K_Symlink : KontextSymlink()
    Case #K_SeitenleisteZeigen : Einst\ZeigeSeitenleiste = Bool(Not Einst\ZeigeSeitenleiste) : Anordnen() : Speichern()
    Case #K_Lesezeichen : SterneMenue()
    Case #K_AuftraegeZeigen : AuftraegeFensterOeffnen()
    Case #K_AnordnungWechseln : ManuellAnordnung = IIfI(Bool(Anordnung = #Anordnung_Neben), #Anordnung_Unter, #Anordnung_Neben) : Anordnen()
    Case #K_Einstellungen : EinstFensterOeffnen()
    Case #K_SortName, #K_SortArt, #K_SortGroesse, #K_SortDatum
      *l\SortSpalte = m - #K_SortName : *l\SortAuf = #True
      ListeSortieren(*l) : ListeSichtBauen(*l) : ListeZeichnen(*l) : Speichern()
    Case #K_SortAbsteigend
      *l\SortAuf = Bool(Not *l\SortAuf) : ListeSortieren(*l) : ListeSichtBauen(*l) : ListeZeichnen(*l) : Speichern()
    Case #K_AndererOrdnerVerschieben, #K_AndererOrdnerKopieren
      z = PathRequester(IIfS(Bool(m = #K_AndererOrdnerVerschieben), "Verschieben nach", "Kopieren nach"), *l\Pfad)
      If z <> "" : KontextUebertragen(KontextQuellen(), z, Bool(m = #K_AndererOrdnerVerschieben)) : EndIf
    Default
      If m >= #K_ZielVerschieben And m < #K_ZielVerschieben + 199
        If SelectElement(KontextZiele(), m - #K_ZielVerschieben) : KontextUebertragen(KontextQuellen(), KontextZiele(), #True) : EndIf
      ElseIf m >= #K_ZielKopieren And m < #K_ZielKopieren + 199
        If SelectElement(KontextZiele(), m - #K_ZielKopieren) : KontextUebertragen(KontextQuellen(), KontextZiele(), #False) : EndIf
      Else
        ProcedureReturn #False
      EndIf
  EndSelect
  ProcedureReturn #True
EndProcedure

DataSection
  SkriptTerminal:
  Data.s "on run argv", "set shellCommand to read (POSIX file (item 1 of argv)) as «class utf8»"
  Data.s ~"set wasRunning to application id \"com.apple.Terminal\" is running", ~"tell application id \"com.apple.Terminal\""
  Data.s "if wasRunning then", "do script shellCommand", "else", "activate", "repeat 30 times"
  Data.s "if (count of windows) > 0 then exit repeat", "delay 0.1", "end repeat", "if (count of windows) > 0 then"
  Data.s "do script shellCommand in window 1", "else", "do script shellCommand", "end if", "end if", "activate"
  Data.s "end tell", "end run", ""
  SkriptITerm2:
  Data.s "on run argv", "set shellCommand to read (POSIX file (item 1 of argv)) as «class utf8»"
  Data.s ~"set wasRunning to application id \"com.googlecode.iterm2\" is running", ~"tell application id \"com.googlecode.iterm2\""
  Data.s "activate", "if not wasRunning then", "repeat 30 times", "if (count of windows) > 0 then exit repeat"
  Data.s "delay 0.1", "end repeat", "end if", "if (count of windows) > 0 then", "set targetWindow to current window"
  Data.s "if targetWindow is missing value then set targetWindow to window 1"
  Data.s "tell targetWindow to set newTab to (create tab with default profile)", "set targetSession to current session of newTab"
  Data.s "else", "set targetSession to current session of (create window with default profile)", "end if"
  Data.s "tell targetSession to write text shellCommand", "end tell", "end run", ""
EndDataSection
