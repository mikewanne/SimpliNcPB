; kontext.pbi – Datei-Kontextmenü genau wie im Original (ui/mainwindow.py _build_file_context_menu, M-23)
; Claude, 20.12.2026. Mit: Nur „X“ …, n markierte Einträge …, Verschieben nach ›/Kopieren nach ›, Neuer Ordner mit
; Auswahl, Rückgängig, Löschen, Pfad kopieren, KI-Programme, Neue Datei/Neuer Ordner,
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
  #K_ImOrdner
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
  #K_Vorschau
  #K_Umwandeln
  #K_Anpassen
  #K_Ausfuehrbar
  #K_ImTerminal
EndEnumeration
#K_ZielVerschieben = 3200     ; + Index in KontextZiele()
#K_ZielKopieren = 3400
#K_FensterKopieren = 3600     ; + Seite (nur wenn es mehr als ein mögliches Ziel gibt)
#K_FensterVerschieben = 3610
#K_Ki = 3620                  ; + Nummer des KI-Programms (kern/ki.pbi)

Global NewList KontextZiele.s()            ; Ziele der Untermenüs (Index = Menüpunkt - Basis)
Global NewList KontextQuellen.s()          ; Auswahl zum Zeitpunkt des Menüs
Global KontextGeklickt.s                    ; angeklickter Eintrag (Vollpfad) oder ""
Global KontextSeite.i
; Was „Rückgängig“ zurücknimmt, das Jüngste zuletzt. Gilt bis zum Beenden der App; im Papierkorb liegt Gelöschtes auch danach noch.
#Rueck_Hoechstens = 20
Structure RueckSchritt
  Art.i                    ; #Art_Verschieben oder #Art_Papierkorb
  List Zeilen.s()          ; verschoben: "ziel" + Chr(9) + "dev:ino" + Chr(9) + "ursprung"
  List Korb.KorbStueck()   ; gelöscht
EndStructure
Global NewList RueckSchritte.RueckSchritt()

; Nur für den eigenen Benutzer lesbar, legt nie über etwas Vorhandenes (auch keinen Link)
Procedure.i KontextTempDatei(pfad.s, text.s)
  Protected fd = SysAnlegenExklusiv(pfad, $180), *u, ok
  If fd < 0 : ProcedureReturn #False : EndIf
  *u = UTF8(text) : ok = SysAllesSchreiben(fd, *u, MemorySize(*u) - 1) : FreeMemory(*u)
  If SysClose(fd) <> 0 : ok = #False : EndIf
  ProcedureReturn ok
EndProcedure

; Führt einen Shell-Befehl im eingebauten Terminal oder in einem neuen Terminalfenster aus; danach bleibt die Shell offen (Skripte wörtlich aus dem Original).
; Der Befehl geht über eine Datei an osascript – nie in den Skripttext eingebettet (wie Original: argv).
Procedure TerminalMitBefehl(befehl.s, terminal.s)
  Protected skript.s, sDatei.s, f, t.s
  If Not StaTextSicher(befehl) : MeldungZeigen("Nicht ausgeführt: Im Namen der Datei oder des Ordners stehen Steuerzeichen.", 8000) : ProcedureReturn : EndIf
  If PrgProbe("terminal " + befehl) : ProcedureReturn : EndIf
  If Einst\TerminalInnen And TeOeffnen(befehl, TeHier()) : ProcedureReturn : EndIf      ; #False: gibt es hier nicht, oder es soll nach außen
  If terminal = "iterm2" And FileSize("/Applications/iTerm.app") <> -2 And FileSize(GetHomeDirectory() + "Applications/iTerm.app") <> -2
    MeldungZeigen("iTerm2 nicht gefunden – Terminal wird verwendet.") : terminal = "terminal"
  EndIf
  f = ExamineDirectory(#PB_Any, GetTemporaryDirectory(), "simplinc-pb-agent-*")          ; Reste früherer Aufrufe
  If f
    While NextDirectoryEntry(f)
      t = DirectoryEntryName(f)
      If DirectoryEntryType(f) = #PB_DirectoryEntry_File And Date() - DirectoryEntryDate(f, #PB_Date_Modified) > 300 : DeleteFile(GetTemporaryDirectory() + t) : EndIf
    Wend
    FinishDirectory(f)
  EndIf
  sDatei = GetTemporaryDirectory() + "simplinc-pb-agent-" + Hex(Random(2147483647)) + Hex(Random(2147483647))
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux                  ; der Befehl steht in einer Datei, die sich selbst löscht; danach bleibt die Shell offen
    If KontextTempDatei(sDatei + ".sh", ~"#!/bin/bash\nrm -f \"$0\"\n" + befehl + ~"\nexec bash\n") : LinTerminalMit(sDatei + ".sh") : ProcedureReturn : EndIf
  CompilerElse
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
    If KontextTempDatei(sDatei + ".applescript", skript) And KontextTempDatei(sDatei + ".cmd", befehl)
      RunProgram("/usr/bin/osascript", PfadArg(sDatei + ".applescript") + " " + PfadArg(sDatei + ".cmd"), "") : ProcedureReturn
    EndIf
  CompilerEndIf
  MeldungZeigen("Das Terminal ließ sich nicht öffnen: Zwischendatei nicht anlegbar.", 6000)
EndProcedure

Procedure.s KiArgumente(nr.i)
  Select KiSchluessel(nr)
    Case "codex" : ProcedureReturn Einst\ArgsCodex
    Case "claude" : ProcedureReturn Einst\ArgsClaude
    Case "agy" : ProcedureReturn Einst\ArgsAgy
    Case "opencode" : ProcedureReturn Einst\ArgsOpencode
    Case "pi" : ProcedureReturn Einst\ArgsPi
  EndSelect
EndProcedure

; Was bekommt die KI genannt? "" = nur den Ordner
Procedure.s KiWomit(imArchiv.i)
  Protected n = ListSize(KontextQuellen())
  If Not Einst\KiDateien Or imArchiv Or n = 0 : ProcedureReturn "" : EndIf
  If n > 1 : ProcedureReturn " mit " + Str(n) + " Einträgen" : EndIf
  FirstElement(KontextQuellen())
  ProcedureReturn IIfS(Bool(FileSize(KontextQuellen()) = -2), " mit diesem Ordner", " mit dieser Datei")
EndProcedure

; Terminal im Ordner und darin die KI, auf Wunsch mit den Namen der markierten Einträge
Procedure KiOeffnen(nr.i, ordner.s, imArchiv.i)
  Protected exe.s = AgentPfad(KiSchluessel(nr)), text.s, datei.s
  If exe = "" : MeldungZeigen(KiName(nr) + " ist nicht installiert.") : ProcedureReturn : EndIf
  If KiWomit(imArchiv) <> ""
    text = KiNachricht(KontextQuellen(), ordner)
    If text = "" : MeldungZeigen("Ohne die Dateien geöffnet: In einem Namen stehen Steuerzeichen.", 8000) : EndIf
  EndIf
  If text <> ""
    datei = GetTemporaryDirectory() + "simplinc-pb-agent-" + Hex(Random(2147483647)) + Hex(Random(2147483647)) + ".txt"
    If Not KontextTempDatei(datei, text) : datei = "" : MeldungZeigen("Ohne die Dateien geöffnet: Zwischendatei nicht anlegbar.", 6000) : EndIf
  EndIf
  TerminalMitBefehl(KiZeile(nr, exe, ordner, KiArgumente(nr), datei), Einst\Terminal)
EndProcedure

Procedure KontextImTerminal(pfad.s)                           ; ein Skript oder Programm in seinem Ordner ausführen
  If Not StaTerminal(pfad, StaModus(pfad)) : MeldungZeigen("„" + PfadName(pfad) + "“ lässt sich nicht im Terminal ausführen.") : ProcedureReturn : EndIf
  TerminalMitBefehl("cd " + ShellQuote(PfadEltern(pfad)) + " && " + ShellQuote(pfad), Einst\Terminal)
EndProcedure

; --- Auswahl ---------------------------------------------------------------------------------------------------------
Procedure.i KontextIstInnerhalb(pfad.s, List quellen.s())
  Protected p.s = PfadNormal(pfad)
  ForEach quellen()
    If p = PfadNormal(quellen()) Or StartsWith(p, PfadNormal(quellen()) + "/") : ProcedureReturn #True : EndIf
  Next
  ProcedureReturn #False
EndProcedure

Procedure.i KontextUmwandelbar()
  ForEach KontextQuellen() : If UwArtVon(KontextQuellen()) And Not ArcIst(KontextQuellen()) : ProcedureReturn #True : EndIf : Next
  ProcedureReturn #False
EndProcedure

; Dateien der Auswahl, für die „Ausführbar“ in Frage kommt (keine Ordner, keine Links). Rückgabe: Anzahl, *alleAn = haben es schon alle?
Global NewList KontextRechte.s()
Procedure.i KontextAusfuehrbar(*alleAn.Integer)
  Protected st.SysStat, lohnt, n
  ClearList(KontextRechte()) : *alleAn\i = #True
  ForEach KontextQuellen()
    If Not SysInfo(KontextQuellen(), @st) Or SysTyp(@st) <> #SYS_S_IFREG : Continue : EndIf
    AddElement(KontextRechte()) : KontextRechte() = KontextQuellen()
    If st\Mode & $49 = 0 : *alleAn\i = #False : EndIf
    n + 1 : If Not lohnt And n <= 50 : lohnt = StaLohnt(KontextQuellen(), st\Mode & $FFF) : EndIf      ; sieht bei Namen ohne Endung in die Datei
  Next
  If Not lohnt : ClearList(KontextRechte()) : EndIf
  ProcedureReturn ListSize(KontextRechte())
EndProcedure

Procedure KontextZielHinzu(menueBasis.i, text.s, pfad.s)
  If pfad = "" Or ArcIst(pfad) Or KontextIstInnerhalb(pfad, KontextQuellen()) : ProcedureReturn : EndIf
  LastElement(KontextZiele()) : AddElement(KontextZiele()) : KontextZiele() = pfad
  MenuItem(menueBasis + ListIndex(KontextZiele()), text)
EndProcedure

; Untermenü „Verschieben nach“ / „Kopieren nach“ (Original _fill_target_menu)
Procedure KontextZielMenue(*l.Liste, basis.i, andererOrdner.i)
  Protected i, n = 0, eltern.s, NewList ordner.s()
  If *l\Suche = ""                                          ; Treffer liegen verstreut, gleiche Namen wären nicht zu unterscheiden
    For i = 0 To *l\Anzahl - 1
      If *l\Zeile(i)\Typ = #Typ_Ordner : AddElement(ordner()) : ordner() = *l\Zeile(i)\Name : EndIf
    Next
  EndIf
  SortList(ordner(), #PB_Sort_Ascending | #PB_Sort_NoCase)
  ForEach ordner()
    n + 1
    If n > 25 : Break : EndIf
    KontextZielHinzu(basis, ordner(), PfadVerbinden(ListeOrdner(*l), ordner()))
  Next
  If ListSize(ordner()) > 25
    MenuItem(basis + 199, "… " + Str(ListSize(ordner()) - 25) + " weitere (über „Anderer Ordner …“)")
    DisableMenuItem(#M_Kontext, basis + 199, #True)
  EndIf
  eltern = PfadEltern(*l\Pfad)
  If eltern <> "" And PfadNormal(eltern) <> PfadNormal(*l\Pfad) : KontextZielHinzu(basis, ".. (übergeordneter Ordner)", eltern) : EndIf
  MenuBar()
  For i = 1 To 3                                          ; alle anderen Fenster einzeln, von oben nach unten
    n = SeiteAnPlatz(i)
    If n <> *l\Seite And SeiteIstZiel(n) : KontextZielHinzu(basis, FensterName(n) + ": " + SeiteOrdnerName(n), Seite(n)\Pfad) : EndIf
  Next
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

; Trennstriche erst zeichnen, wenn davor und danach wirklich etwas steht: Bit 1 = Strich steht aus, Bit 2 = es gibt schon einen Punkt
Global KontextStrich.i
Procedure KontextTrenner()
  If KontextStrich = 3 : MenuBar() : EndIf
  KontextStrich = 2
EndProcedure
Procedure KontextPunkt(nr.i, text.s, gesperrt.i = #False)
  KontextTrenner() : MenuItem(nr, text)
  If gesperrt : DisableMenuItem(#M_Kontext, nr, #True) : EndIf
EndProcedure

Procedure KontextFensterPunkte(s.i, basis.i, text.s)
  Protected i, z
  For i = 1 To 3
    z = SeiteAnPlatz(i)
    If z = s Or Not SeiteIstZiel(z) : Continue : EndIf
    KontextTrenner() : MenuItem(basis + z, text + FensterName(z) + ": " + SeiteOrdnerName(z))
    DisableMenuItem(#M_Kontext, basis + z, Bool(ListSize(KontextQuellen()) = 0 Or PfadNormal(Seite(z)\Pfad) = PfadNormal(Seite(s)\Pfad)))
  Next
EndProcedure

Procedure.s RueckText()                                      ; was „Rückgängig“ gerade zurücknimmt
  Protected n, name.s
  If LastElement(RueckSchritte()) = 0 : ProcedureReturn "Rückgängig" : EndIf
  If RueckSchritte()\Art = #Art_Verschieben
    n = ListSize(RueckSchritte()\Zeilen())
    ProcedureReturn "Rückgängig: " + Str(n) + IIfS(Bool(n = 1), " verschobenen Eintrag", " verschobene Einträge") + " zurück"
  EndIf
  n = ListSize(RueckSchritte()\Korb()) : FirstElement(RueckSchritte()\Korb()) : name = PfadName(RueckSchritte()\Korb()\Von)
  If Len(name) > 40 : name = Left(name, 24) + "…" + Right(name, 14) : EndIf
  ProcedureReturn "Rückgängig: " + IIfS(Bool(n = 1), "„" + name + "“", Str(n) + " gelöschte Einträge") + " zurückholen"
EndProcedure

; Baut das Menü nach der eigenen Reihenfolge (Einstellungen → Rechtsklick)
Procedure KontextMenueBauen(s.i, zeile.i)
  Protected imArchiv, *l.Liste = @Seite(s), kurz.s, mixed, n, anzahl, i, aktive = AuftraegeAktiv(), nichts, keinText, nurKop, nurVer, alleAn, NewList z.MoZeile()
  KontextSeite = s
  KontextGeklickt = ""
  If zeile >= 0 And zeile < *l\Anzahl And *l\Zeile(zeile)\Typ <> #Typ_Hoch
    KontextGeklickt = ListeEintragPfad(*l, @*l\Zeile(zeile))
  EndIf
  ClearList(KontextQuellen()) : ClearList(KontextZiele())
  anzahl = MapSize(*l\Korb())
  If anzahl
    ForEach *l\Korb() : AddElement(KontextQuellen()) : KontextQuellen() = MapKey(*l\Korb()) : Next
    SortList(KontextQuellen(), #PB_Sort_Ascending | #PB_Sort_NoCase)
  ElseIf KontextGeklickt <> ""
    AddElement(KontextQuellen()) : KontextQuellen() = KontextGeklickt
  EndIf
  SuchePfadeBereinigen(KontextQuellen())
  mixed = Bool(anzahl > 0 And KontextGeklickt <> "" And FindMapElement(*l\Korb(), KontextGeklickt) = 0)
  kurz = PfadName(KontextGeklickt)
  imArchiv = ArcIst(*l\Pfad)
  nichts = Bool(ListSize(KontextQuellen()) = 0)
  keinText = Bool(KontextGeklickt = "" Or imArchiv) : If Not keinText : keinText = Bool(*l\Zeile(zeile)\Typ = #Typ_Ordner) : EndIf

  If IsMenu(#M_Kontext) : FreeMenu(#M_Kontext) : EndIf
  CreatePopupMenu(#M_Kontext)
  MoAufbauen(Einst\KontextFolge(), Einst\KontextAus(), z())
  nurKop = Bool(mixed And MoStelle(z(), "kopieren") >= 0 And z()\An) : nurVer = Bool(mixed And MoStelle(z(), "verschieben") >= 0 And z()\An)
  KontextStrich = 0
  ForEach z()
    If MoIstStrich(z()\Schluessel) : KontextStrich | 1 : Continue : EndIf
    If Not z()\An : Continue : EndIf
    Select z()\Schluessel
      Case "oeffnen" : KontextPunkt(#K_Oeffnen, "Öffnen", Bool(KontextGeklickt = ""))
      Case "vorschau" : KontextPunkt(#K_Vorschau, IIfS(VsOffen(), "Vorschau schließen", "Vorschau (Leertaste)"))
      Case "info" : KontextPunkt(#K_Info, "Anzeigen / Eigenschaften", Bool(KontextGeklickt = ""))
      Case "bearbeiten" : KontextPunkt(#K_Bearbeiten, "Bearbeiten", keinText)
      Case "umbenennen" : KontextPunkt(#K_Umbenennen, "Umbenennen …", Bool(KontextGeklickt = "" Or imArchiv))
      Case "ausfuehrbar"
        n = 0 : If Not imArchiv : n = KontextAusfuehrbar(@alleAn) : EndIf
        If n : KontextPunkt(#K_Ausfuehrbar, IIfS(Bool(n = 1), "Ausführbar", "Ausführbar (" + Str(n) + " Dateien)")) : SetMenuItemState(#M_Kontext, #K_Ausfuehrbar, alleAn) : EndIf
      Case "imterminal"
        If KontextGeklickt <> "" And Not imArchiv
          If *l\Zeile(zeile)\Typ <> #Typ_Ordner And Not *l\Zeile(zeile)\App And StaTerminal(KontextGeklickt, StaModus(KontextGeklickt)) : KontextPunkt(#K_ImTerminal, "Im Terminal ausführen") : EndIf
        EndIf
      Case "kopieren", "verschieben"
        If nurKop Or nurVer                                   ; „Nur X …“ steht einmal über beiden
          KontextStrich | 1
          If nurKop : KontextPunkt(#K_NurKopieren, "Nur „" + kurz + "“ kopieren") : EndIf
          If nurVer : KontextPunkt(#K_NurVerschieben, "Nur „" + kurz + "“ verschieben") : EndIf
          nurKop = 0 : nurVer = 0 : KontextStrich | 1
        EndIf
        i = Bool(z()\Schluessel = "verschieben")
        If ZielUnklar()                                       ; mehrere mögliche Ziele: jedes Fenster direkt zur Wahl (Mike 22.12.2026), nie eins stillschweigend bestimmen
          KontextFensterPunkte(s, IIfI(i, #K_FensterVerschieben, #K_FensterKopieren), IIfS(Bool(anzahl > 0), Str(anzahl) + " markierte ", "") + IIfS(Bool(anzahl > 0), IIfS(i, "verschieben nach ", "kopieren nach "), IIfS(i, "Verschieben nach ", "Kopieren nach ")))
        Else
          KontextPunkt(IIfI(i, #K_Verschieben, #K_Kopieren), IIfS(Bool(anzahl > 0), Str(anzahl) + " markierte Einträge " + IIfS(i, "verschieben", "kopieren"), IIfS(i, "Verschieben", "Kopieren")), nichts)
        EndIf
      Case "zielverschieben"
        If Not nichts : KontextTrenner() : OpenSubMenu("Verschieben nach") : KontextZielMenue(*l, #K_ZielVerschieben, #K_AndererOrdnerVerschieben) : CloseSubMenu() : EndIf
      Case "zielkopieren"
        If Not nichts : KontextTrenner() : OpenSubMenu("Kopieren nach") : KontextZielMenue(*l, #K_ZielKopieren, #K_AndererOrdnerKopieren) : CloseSubMenu() : EndIf
      Case "umwandeln" : If KontextUmwandelbar() : KontextPunkt(#K_Umwandeln, "Umwandeln …") : EndIf
      Case "auswahlordner" : KontextPunkt(#K_NeuerOrdnerAuswahl, "Neuer Ordner mit Auswahl …", Bool(nichts Or imArchiv))
      Case "rueckgaengig"
        If ListSize(RueckSchritte()) : KontextPunkt(#K_Rueckgaengig, RueckText(), Bool(aktive > 0)) : EndIf
      Case "loeschen"
        If mixed : KontextPunkt(#K_NurLoeschen, "Nur „" + kurz + "“ löschen") : EndIf
        KontextPunkt(#K_Loeschen, IIfS(Bool(anzahl > 0), Str(anzahl) + " markierte Einträge löschen", "Löschen"), nichts)
      Case "pfad" : KontextPunkt(#K_PfadKopieren, "Pfad kopieren")
      Case "imordner" : If *l\Suche <> "" And KontextGeklickt <> "" : KontextPunkt(#K_ImOrdner, "In seinem Ordner zeigen") : EndIf
      Case "codex", "claude", "agy", "opencode", "pi"
        If AgentPfad(z()\Schluessel) <> "" : KontextPunkt(#K_Ki + KiNummer(z()\Schluessel), KiName(KiNummer(z()\Schluessel)) + IIfS(Bool(KiWomit(imArchiv) = ""), " in diesem Ordner", KiWomit(imArchiv)) + " öffnen") : EndIf
      Case "neuedatei" : KontextPunkt(#K_NeueDatei, "Neue Datei …", imArchiv)
      Case "neuerordner" : KontextPunkt(#K_NeuerOrdner, "Neuer Ordner …", imArchiv)
      Case "paket" : If KontextGeklickt <> "" And *l\Zeile(zeile)\App : KontextPunkt(#K_Paketinhalt, "Paketinhalt zeigen") : EndIf
      Case "link" : KontextPunkt(#K_Symlink, "Symbolischen Link erstellen …", Bool(KontextGeklickt = "" Or imArchiv))
      Case "steg"
        If Not Einst\ZeigeMittelsteg                          ; ohne Mittelsteg bleibt alles über dieses Menü erreichbar (wie Original)
          KontextPunkt(#K_SeitenleisteZeigen, "Seitenleiste anzeigen") : SetMenuItemState(#M_Kontext, #K_SeitenleisteZeigen, Einst\ZeigeSeitenleiste)
          KontextPunkt(#K_Lesezeichen, "Lesezeichen / Orte …") : KontextPunkt(#K_AuftraegeZeigen, "Aufträge anzeigen")
          KontextPunkt(#K_AnordnungWechseln, "Anordnung wechseln") : KontextPunkt(#K_Einstellungen, "Einstellungen …")
        EndIf
      Case "git" : If GitSeite(s)\Wurzel <> "" And Einst\GitAnzeige : KontextTrenner() : OpenSubMenu("Git") : GitMenuePunkte(#M_Kontext, s) : CloseSubMenu() : EndIf
      Case "sortieren"
        KontextTrenner() : OpenSubMenu("Sortieren nach")
        MenuItem(#K_SortName, "Name") : MenuItem(#K_SortArt, "Art") : MenuItem(#K_SortGroesse, "Größe") : MenuItem(#K_SortDatum, "Datum")
        SetMenuItemState(#M_Kontext, #K_SortName + *l\SortSpalte, #True)
        MenuBar()
        MenuItem(#K_SortAbsteigend, "Absteigend")
        SetMenuItemState(#M_Kontext, #K_SortAbsteigend, Bool(Not *l\SortAuf))
        CloseSubMenu()
      Case "anpassen" : KontextPunkt(#K_Anpassen, "Menü anpassen …")
    EndSelect
  Next
  If KontextStrich & 2 = 0 : KontextPunkt(#K_Anpassen, "Menü anpassen …") : EndIf      ; alles ausgeblendet: hier geht es zurück
EndProcedure

Procedure KontextMenueZeigen(s.i, zeile.i)
  KontextMenueBauen(s, zeile)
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
  If Not AuftragPlanen(IIfI(verschieben, #Art_Verschieben, #Art_Kopieren), ziel, q()) : ProcedureReturn : EndIf
  ClearMap(Seite(KontextSeite)\Korb()) : ListeZeichnen(@Seite(KontextSeite))
  AuftraegeStarten(#True)
EndProcedure

Procedure KontextNeuerOrdnerMitAuswahl()
  Protected name.s, ordner.s, NewList q.s()
  If ListSize(KontextQuellen()) = 0 Or ArcSperre(Seite(KontextSeite)\Pfad) : ProcedureReturn : EndIf
  ForEach KontextQuellen() : If ArcSperre(PfadEltern(KontextQuellen())) : ProcedureReturn : EndIf : Next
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
  AuftraegeStarten(#True)
  Gehe(KontextSeite, Seite(KontextSeite)\Pfad, name)
EndProcedure

Procedure KontextSymlink()
  Protected ziel.s, name.s, e, zs = ZielSeite(KontextSeite)
  If KontextGeklickt = "" Or ArcSperre(Seite(KontextSeite)\Pfad) : ProcedureReturn : EndIf
  If ZielFragen(#K_Symlink, "Link anlegen in ", KontextSeite) : ProcedureReturn : EndIf
  name = PfadName(KontextGeklickt)
  ziel = PfadVerbinden(Seite(zs)\Pfad, name)
  If FileSize(ziel) <> -1 Or SysEchterPfad(ziel) <> "" : name = AuftragFreierName(Seite(zs)\Pfad, name) : ziel = PfadVerbinden(Seite(zs)\Pfad, name) : EndIf
  If SysSymlink(KontextGeklickt, ziel) <> 0
    e = SysErrno()
    DialogOffen = #True : DialogWahl("Symbolischen Link erstellen", SysFehlerText(e) + ": " + ziel, "OK") : DialogOffen = #False
  EndIf
  Aktualisieren(zs)
EndProcedure

Procedure KontextRueckgaengig()
  Protected NewList q.s(), *a.Auftrag
  If LastElement(RueckSchritte()) = 0 : MeldungZeigen("Nichts zum Rückgängigmachen.", 3000) : ProcedureReturn : EndIf
  If AuftraegeAktiv() : MeldungZeigen("Rückgängig geht erst, wenn alle Aufträge fertig sind.") : ProcedureReturn : EndIf
  If RueckSchritte()\Art = #Art_Papierkorb
    ForEach RueckSchritte()\Korb() : AddElement(q()) : q() = RueckSchritte()\Korb()\Von : Next
    FirstElement(q())
    *a = AuftragNeu(#Art_AusKorb, PfadEltern(q()), q())
    CopyList(RueckSchritte()\Korb(), *a\Korb()) : AnkunftVorher(Str(*a\Id)) = AnkunftStand()      ; danach steht der Cursor auf dem Zurückgeholten
  Else
    *a = AuftragNeu(#Art_Rueckgaengig, "", RueckSchritte()\Zeilen())
  EndIf
  DeleteElement(RueckSchritte())
  Meldung = "" : AktionTitel()
  AuftraegeStarten(#True)
EndProcedure

; Nach einem Auftrag: Verschobenes und Gelöschtes lässt sich zurücknehmen (Original A-11 kannte nur die letzte Verschiebung)
Procedure KontextLetzteMerken(*a.Auftrag)
  Protected n, t.s
  Select *a\Art
    Case #Art_Verschieben : n = ListSize(*a\Rueck())
    Case #Art_Papierkorb : n = ListSize(*a\Korb())
    Case #Art_AusKorb
      LockMutex(AuftragMutex) : If FirstElement(*a\Probleme()) : t = *a\Probleme() : EndIf : UnlockMutex(AuftragMutex)
      If t <> "" : MeldungZeigen(t, 12000)
      ElseIf *a\DateienFertig : MeldungZeigen(IIfS(Bool(*a\QuellenZahl = 1), "„" + PfadName(*a\Quelle1) + "“ ist wieder da.", Str(*a\DateienFertig) + " Einträge sind wieder da."), 5000) : EndIf
      ProcedureReturn
  EndSelect
  If n = 0 : ProcedureReturn : EndIf
  LastElement(RueckSchritte()) : AddElement(RueckSchritte()) : RueckSchritte()\Art = *a\Art
  If *a\Art = #Art_Verschieben : CopyList(*a\Rueck(), RueckSchritte()\Zeilen()) : Else : CopyList(*a\Korb(), RueckSchritte()\Korb()) : EndIf
  If *a\Art = #Art_Papierkorb
    FirstElement(*a\Korb())
    MeldungZeigen(IIfS(Bool(n = 1), "„" + PfadName(*a\Korb()\Von) + "“ liegt", Str(n) + " Einträge liegen") + " im Papierkorb.", 10000, "Rückgängig")
  EndIf
  While ListSize(RueckSchritte()) > #Rueck_Hoechstens : FirstElement(RueckSchritte()) : DeleteElement(RueckSchritte()) : Wend
EndProcedure

; Rückgabe #True, wenn der Menüpunkt zum Kontextmenü gehörte
Procedure.i KontextEreignis(m.i)
  Protected *l.Liste = @Seite(KontextSeite), NewList q.s(), p.s, z.s
  Select m                                                 ; diese Punkte nehmen die ganze Markierung
    Case #K_Kopieren, #K_Verschieben, #K_FensterKopieren To #K_FensterKopieren + 2, #K_FensterVerschieben To #K_FensterVerschieben + 2, #K_NeuerOrdnerAuswahl, #K_Loeschen, #K_Umwandeln, #K_Ausfuehrbar, #K_AndererOrdnerVerschieben, #K_AndererOrdnerKopieren, #K_ZielVerschieben To #K_ZielVerschieben + 198, #K_ZielKopieren To #K_ZielKopieren + 198
      If Not KorbErlaubt(*l) : ProcedureReturn #True : EndIf
  EndSelect
  Select m
    Case #K_Oeffnen : Oeffnen(KontextSeite)
    Case #K_Vorschau : If VsOffen() : VsSchliessen() : Else : VsOeffnen() : EndIf
    Case #K_Info : AktionInfo()
    Case #K_Umwandeln : UwStarten(KontextQuellen())
    Case #K_Bearbeiten
      If ArcSperre(PfadEltern(KontextGeklickt)) : ProcedureReturn #True : EndIf
      SysTextEditor(KontextGeklickt, Einst\Editor)
    Case #K_Umbenennen : AktionUmbenennen()
    Case #K_Ausfuehrbar : If ListSize(KontextRechte()) : StaRechteSetzen(KontextRechte(), Bool(Not GetMenuItemState(#M_Kontext, #K_Ausfuehrbar))) : EndIf
    Case #K_ImTerminal : KontextImTerminal(KontextGeklickt)
    Case #K_NurKopieren, #K_NurVerschieben
      If ZielFragen(m, "„" + PfadName(KontextGeklickt) + "“ " + IIfS(Bool(m = #K_NurVerschieben), "verschieben nach ", "kopieren nach "), KontextSeite) : ProcedureReturn #True : EndIf
      AddElement(q()) : q() = KontextGeklickt
      KontextUebertragen(q(), Seite(ZielSeite(KontextSeite))\Pfad, Bool(m = #K_NurVerschieben))
    Case #K_Kopieren, #K_Verschieben
      KontextUebertragen(KontextQuellen(), Seite(ZielSeite(KontextSeite))\Pfad, Bool(m = #K_Verschieben))
    Case #K_FensterKopieren To #K_FensterKopieren + 2
      KontextUebertragen(KontextQuellen(), Seite(m - #K_FensterKopieren)\Pfad, #False)
    Case #K_FensterVerschieben To #K_FensterVerschieben + 2
      KontextUebertragen(KontextQuellen(), Seite(m - #K_FensterVerschieben)\Pfad, #True)
    Case #K_NeuerOrdnerAuswahl : KontextNeuerOrdnerMitAuswahl()
    Case #K_Rueckgaengig : KontextRueckgaengig()
    Case #K_NurLoeschen
      AddElement(q()) : q() = KontextGeklickt
      If AuftragPlanen(#Art_Papierkorb, *l\Pfad, q()) : AuftraegeStarten(#False) : EndIf
    Case #K_Loeschen
      ForEach KontextQuellen() : AddElement(q()) : q() = KontextQuellen() : Next
      If AuftragPlanen(#Art_Papierkorb, *l\Pfad, q()) : ClearMap(*l\Korb()) : ListeZeichnen(*l) : AuftraegeStarten(#False) : EndIf
    Case #K_ImOrdner : SucheImOrdnerZeigen(KontextSeite, KontextGeklickt)
    Case #K_PfadKopieren : SetClipboardText(IIfS(Bool(KontextGeklickt <> ""), KontextGeklickt, *l\Pfad))
    Case #K_Ki To #K_Ki + #Ki_Anzahl - 1 : KiOeffnen(m - #K_Ki, ArcEchterOrdner(*l\Pfad), ArcIst(*l\Pfad))
    Case #K_NeueDatei : AktionNeueDatei()
    Case #K_NeuerOrdner : AktionNeuerOrdner()
    Case #K_Paketinhalt : If KontextGeklickt <> "" : Gehe(KontextSeite, KontextGeklickt) : EndIf
    Case #K_Symlink : KontextSymlink()
    Case #K_SeitenleisteZeigen : Einst\ZeigeSeitenleiste = Bool(Not Einst\ZeigeSeitenleiste) : Anordnen() : Speichern()
    Case #K_Lesezeichen : SterneMenue()
    Case #K_AuftraegeZeigen : AuftraegeFensterOeffnen()
    Case #K_AnordnungWechseln : ManuellAnordnung = IIfI(Bool(Anordnung = #Anordnung_Neben), #Anordnung_Unter, #Anordnung_Neben) : Anordnen()
    Case #K_Einstellungen : EinstFensterOeffnen()
    Case #K_Anpassen : EinstStartReiter = #EinstReiterKontext : EinstFensterOeffnen()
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
