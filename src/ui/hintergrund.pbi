; hintergrund.pbi – Git-Stand in der Fußzeile und Ordnergrößen: Anzeige und Takt (Claude, 22.12.2026; Roadmap P6/P7)
EnableExplicit

; --- Git -------------------------------------------------------------------------------------------------------------
Global Dim GitSeite.GitStand(2)
Global Dim GitWartet.i(2)             ; Abfrage läuft
Global Dim GitNoch.i(2)               ; danach noch einmal fragen
Global Dim GitNaechste.q(2)
Global GitAktion.i                    ; Holen, Übernehmen oder Beiseitelegen läuft
Global GitMenueSeite.i

Procedure GitZeigen(s.i)
  Protected t.s
  If Einst\GitAnzeige : t = GitKurztext(@GitSeite(s)) : EndIf
  If Seite(s)\GitText <> t : Seite(s)\GitText = t : ListeZeichnen(@Seite(s)) : EndIf
EndProcedure

Procedure GitVergessen(s.i)
  Protected leer.GitStand
  CopyStructure(@leer, @GitSeite(s), GitStand)
  Seite(s)\GitText = ""
EndProcedure

Procedure.i GitGehoertDazu(s.i, pfad.s)
  ProcedureReturn Bool(GitSeite(s)\Wurzel <> "" And (pfad = GitSeite(s)\Wurzel Or StartsWith(pfad, GitSeite(s)\Wurzel + "/")))
EndProcedure

Procedure GitAbfragen(s.i)
  If Not Einst\GitAnzeige Or Seite(s)\Pfad = "" Or Not SeiteSichtbar(s) : ProcedureReturn : EndIf
  If GitWartet(s) : GitNoch(s) = #True : ProcedureReturn : EndIf
  GitWartet(s) = GitStarten(#Git_Stand, s, ArcEchterOrdner(Seite(s)\Pfad))
EndProcedure

Procedure GitErgebnis(*a.GitAuftrag)
  Protected s = *a\Seite, i, name.s = PfadName(*a\G\Wurzel)
  If *a\Was = #Git_Stand
    GitWartet(s) = #False
    If ArcEchterOrdner(Seite(s)\Pfad) = *a\Pfad
      CopyStructure(@*a\G, @GitSeite(s), GitStand)
      GitZeigen(s)
    Else
      GitNoch(s) = #True
    EndIf
    ; Von außen gesicherte oder geholte Commits ändern den Ordner nicht: gelegentlich nachsehen, bei langsamen Projekten seltener
    GitNaechste(s) = ElapsedMilliseconds() + ClampI(*a\DauerMs * 50, 15000, 300000)
    If GitNoch(s) : GitNoch(s) = #False : GitAbfragen(s) : EndIf
  Else
    GitAktion = #False
    If *a\Ok
      Select *a\Was
        Case #Git_Holen : MeldungZeigen("Git „" + name + "“: geholt – " + GitLangtext(@*a\G), 6000)
        Case #Git_Uebernehmen : MeldungZeigen("Git „" + name + "“: neueste Fassung übernommen", 6000)
        Case #Git_Beiseite : MeldungZeigen("Git „" + name + "“: Änderungen beiseitegelegt (zurück mit „git stash pop“)", 8000)
      EndSelect
    Else
      MeldeDialog("Git „" + name + "“", "Das hat nicht geklappt. Meldung von git:" + #LF$ + #LF$ + Left(*a\Text, 600), 260)
    EndIf
    AktionTitel()
    For i = 0 To 2
      If SeiteSichtbar(i) And Seite(i)\Pfad <> "" : Aktualisieren(i) : EndIf       ; fragt danach auch den Stand neu ab
    Next
  EndIf
  FreeStructure(*a)
EndProcedure

Procedure GitTakt()
  Protected s
  For s = 0 To 2
    If GitSeite(s)\Wurzel <> "" And ElapsedMilliseconds() > GitNaechste(s) And Not Seite(s)\Laedt : GitAbfragen(s) : EndIf
  Next
EndProcedure

Procedure GitMenuePunkte(menue.i, s.i)
  Protected *g.GitStand = @GitSeite(s)
  GitMenueSeite = s
  MenuItem(#MP_GitInfo, IIfS(Bool(*g\Zweig <> ""), *g\Zweig + ": " + GitLangtext(*g), "Git-Stand nicht lesbar" + IIfS(Bool(*g\Fehler <> ""), ": " + Left(*g\Fehler, 90), ""))) : DisableMenuItem(menue, #MP_GitInfo, #True)
  MenuBar()
  MenuItem(#MP_GitHolen, "Nachsehen, was es Neues gibt (fetch)")
  MenuItem(#MP_GitUebernehmen, "Neueste Fassung übernehmen (pull)")
  MenuItem(#MP_GitBeiseite, "Eigene Änderungen beiseitelegen … (stash)")
  MenuBar()
  MenuItem(#MP_GitTerminal, "Terminal im Projektordner")
  DisableMenuItem(menue, #MP_GitHolen, Bool(GitAktion Or *g\Fern = ""))
  DisableMenuItem(menue, #MP_GitUebernehmen, Bool(GitAktion Or *g\Fern = ""))
  DisableMenuItem(menue, #MP_GitBeiseite, Bool(GitAktion Or *g\Geaendert + *g\Neu = 0 Or *g\Konflikte > 0))
EndProcedure

Procedure GitMenue(s.i)
  If GitSeite(s)\Wurzel = "" : ProcedureReturn : EndIf
  If IsMenu(#M_Git) : FreeMenu(#M_Git) : EndIf
  CreatePopupMenu(#M_Git)
  GitMenuePunkte(#M_Git, s)
  DisplayPopupMenu(#M_Git, WindowID(#Fenster))
EndProcedure

Procedure GitMenueEreignis(m.i)
  Protected *g.GitStand = @GitSeite(GitMenueSeite), was, wahl
  If *g\Wurzel = "" : ProcedureReturn : EndIf
  Select m
    Case #MP_GitTerminal
      If Not Selbsttest And Not (Einst\TerminalInnen And TeOeffnen("cd " + ShellQuote(*g\Wurzel), *g\Wurzel)) : SysTerminal(*g\Wurzel) : EndIf
      ProcedureReturn
    Case #MP_GitHolen : was = #Git_Holen
    Case #MP_GitUebernehmen : was = #Git_Uebernehmen
    Case #MP_GitBeiseite : was = #Git_Beiseite
    Default : ProcedureReturn
  EndSelect
  If GitAktion : ProcedureReturn : EndIf
  If was <> #Git_Holen And AuftraegeAktiv()
    MeldungZeigen("Das geht erst, wenn alle Aufträge fertig sind.") : AktionTitel() : ProcedureReturn
  EndIf
  If was = #Git_Beiseite And Not Selbsttest
    DialogOffen = #True
    wahl = DialogWahl("Eigene Änderungen beiseitelegen", "Projekt „" + PfadName(*g\Wurzel) + "“, Zweig " + *g\Zweig + ": " + GitLangtext(*g) + "." + #LF$ + #LF$ + "Alle geänderten und neuen Dateien verschwinden aus dem Ordner. Git hebt sie auf; zurück kommen sie im Terminal mit „git stash pop“.", "Abbrechen", "Beiseitelegen", "", "", 240)
    DialogOffen = #False
    If wahl <> 2 : ProcedureReturn : EndIf
  EndIf
  GitAktion = GitStarten(was, GitMenueSeite, *g\Wurzel)
  If GitAktion And was <> #Git_Beiseite : MeldungZeigen("Git „" + PfadName(*g\Wurzel) + "“: frage den Server …", 180000) : AktionTitel() : EndIf
EndProcedure

; --- Ordnergrößen ----------------------------------------------------------------------------------------------------
; Alle 2 s: Erst wenn 1,5 s Ruhe ist und kein Auftrag läuft, die sichtbaren Ordner zählen lassen (die im Bild zuerst).
Procedure GroeTakt()
  Static letzte.s
  Protected s, i, runde, p.s, sig.s, home.s = GetHomeDirectory(), NewList wunsch.s()
  If Not Einst\OrdnerGroessen Or AuftraegeAktiv()
    If letzte <> "" : letzte = "" : GroeStarten(wunsch()) : EndIf
    ProcedureReturn
  EndIf
  For s = 0 To 2
    If Not SeiteSichtbar(s) Or Seite(s)\Pfad = "" : Continue : EndIf
    If Seite(s)\Laedt Or ElapsedMilliseconds() - Seite(s)\LaedtSeit < 1500 : ProcedureReturn : EndIf
    sig + Seite(s)\Pfad + #LF$
  Next
  If sig = letzte And GroeBeschaeftigt() : ProcedureReturn : EndIf
  For runde = 0 To 1
    For s = 0 To 2
      If Not SeiteSichtbar(s) Or Seite(s)\Pfad = "" Or ArcIst(Seite(s)\Pfad) : Continue : EndIf
      For i = 0 To Seite(s)\Anzahl - 1
        If ListSize(wunsch()) >= 300 : Break 3 : EndIf
        If (Seite(s)\Zeile(i)\Typ <> #Typ_Ordner And Not Seite(s)\Zeile(i)\App) Or Bool(i >= Seite(s)\Oben And i <= Seite(s)\Oben + ListeSichtZeilen(@Seite(s))) = runde : Continue : EndIf
        p = ListeEintragPfad(@Seite(s), @Seite(s)\Zeile(i))
        If GroeFehlt(p) And GroeErlaubt(p, home) : AddElement(wunsch()) : wunsch() = p : EndIf
      Next
    Next
  Next
  If sig <> letzte Or ListSize(wunsch()) : letzte = sig : GroeStarten(wunsch()) : EndIf
EndProcedure

; Nach dem Lesen eines Ordners, vor dem Zeichnen: gemerkte Größen holen
Procedure GroessenHolen(s.i)
  Protected i, e.s
  If Not Einst\OrdnerGroessen Or Seite(s)\Suche <> "" Or ArcIst(Seite(s)\Pfad) : ProcedureReturn : EndIf
  GroeVonPlatte(ListeOrdner(@Seite(s)))
  For i = 0 To Seite(s)\Anzahl - 1                              ; Programme von macOS stehen in /Applications, liegen aber woanders
    If Seite(s)\Zeile(i)\VollPfad <> "" : e = PfadEltern(Seite(s)\Zeile(i)\VollPfad) : GroeVonPlatte(e) : Break : EndIf
  Next
EndProcedure

; Nach dem Zeichnen: Symbole der Programme weiter unten schon holen, damit beim Rollen nichts nachkommt (Mike, 23.12.2026)
Procedure SymboleVorladen(s.i)
  Protected i, n
  If Not LEchteSymbole Or ArcIst(Seite(s)\Pfad) : ProcedureReturn : EndIf
  For i = 0 To Seite(s)\Anzahl - 1
    If Seite(s)\Zeile(i)\App
      n + 1 : If n > #DS_VORLADEN : Break : EndIf
      DsVorladen(ListeEintragPfad(@Seite(s), @Seite(s)\Zeile(i)))
    EndIf
  Next
EndProcedure
