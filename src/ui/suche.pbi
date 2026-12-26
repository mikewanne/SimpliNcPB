; ui/suche.pbi – Suche im Fenster: Dialog, Treffer abholen, Suche beenden (Claude, 22.12.2026)
; Während einer Suche ist Seite(s)\Suche <> "" und Seite(s)\Pfad bleibt der echte Startordner. Jeder Treffer trägt seinen
; Vollpfad, darum laufen Kopieren, Papierkorb, Vorschau und Info ohne Sonderweg.
EnableExplicit

Global Dim *SucheLauf.Suchlauf(2)                      ; laufende Suche je Fenster, 0 = keine
Global NewList *SucheAlt.Suchlauf()                    ; abgebrochene, deren Thread noch endet
Global Dim SucheNaechste.q(2), Dim SucheNachpruefen.i(2)
Global SucheText.s                                     ; letzte Eingabe, für den nächsten Dialog

Procedure SucheAufraeumen()
  ForEach *SucheAlt()
    If SucheFrei(*SucheAlt()) : DeleteElement(*SucheAlt()) : EndIf
  Next
EndProcedure

; Suche dieses Fensters vergessen (die Liste bleibt stehen, bis der Aufrufer sie neu füllt)
Procedure SucheVergessen(s.i)
  If *SucheLauf(s)
    *SucheLauf(s)\Abbruch = #True
    AddElement(*SucheAlt()) : *SucheAlt() = *SucheLauf(s) : *SucheLauf(s) = 0
  EndIf
  If Seite(s)\Suche <> "" : Seite(s)\ListenPfad = "" : EndIf      ; Treffer tragen ihren Vollpfad; die nächste Liste ist ein neuer Ordner
  Seite(s)\Suche = "" : Seite(s)\SucheLaeuft = #False : SucheNachpruefen(s) = #False
  SucheAufraeumen()
EndProcedure

; Zurück zum normalen Ordner
Procedure SucheBeenden(s.i)
  Protected p.s = Seite(s)\Pfad
  If Seite(s)\Suche = "" : ProcedureReturn : EndIf
  SucheVergessen(s)
  If FindString(Meldung, "Treffer") Or FindString(Meldung, "Nichts gefunden") = 1 : Meldung = "" : AktionTitel() : EndIf
  Seite(s)\Pfad = ""                                   ; wie ein Ordnerwechsel: Rollstand, Filter und Höhen neu
  Gehe(s, p)
EndProcedure

Procedure.i SucheStarten(s.i, muster.s, imText.i)
  Protected *n.Suchlauf
  muster = Trim(muster)
  If muster = "" Or Seite(s)\Pfad = "" : ProcedureReturn #False : EndIf
  If ArcIst(Seite(s)\Pfad) : MeldungZeigen("In Archiven geht die Suche nicht. Bitte zuerst einen normalen Ordner öffnen.", 5000) : ProcedureReturn #False : EndIf
  If Len(muster) > 1000 : MeldungZeigen("Der Suchtext ist zu lang (höchstens 1000 Zeichen).", 5000) : ProcedureReturn #False : EndIf
  If ListSize(*SucheAlt()) >= 3 : Delay(60) : SucheAufraeumen() : EndIf
  If ListSize(*SucheAlt()) >= 3
    MeldungZeigen("Drei frühere Suchen hängen noch (Netzlaufwerk?). Bitte später noch einmal versuchen.", 6000) : ProcedureReturn #False
  EndIf
  SucheVergessen(s)
  *n = SucheNeu(Seite(s)\Pfad, muster, imText, Einst\ZeigeVersteckte, GetHomeDirectory())
  If Not SucheLos(*n) : SucheFrei(*n) : MeldungZeigen("Die Suche ließ sich nicht starten.") : ProcedureReturn #False : EndIf
  *SucheLauf(s) = *n
  If VsAlle() : VsSchliessen() : EndIf
  LeserNummer(s) + 1                                   ; ein noch laufendes Ordnerlesen gilt nicht mehr
  FilterZuruecksetzen(s)
  Seite(s)\Suche = muster : Seite(s)\SucheLaeuft = #True : Seite(s)\Laedt = #False : Seite(s)\Fehler = ""
  Seite(s)\Oben = 0 : Seite(s)\Versatz = 0 : Seite(s)\Cursor = 0 : HoehenVonHand = 0
  ClearMap(Seite(s)\Korb()) : Seite(s)\Wahl = ""
  ListeLeeren(@Seite(s))
  GitVergessen(s)
  SucheNaechste(s) = 0
  AddWindowTimer(#Fenster, 12, 120)
  ListeZeichnen(@Seite(s))
  ProcedureReturn #True
EndProcedure

; Nach einem Auftrag oder „Aktualisieren“: vorhandene Treffer prüfen statt neu zu suchen
Procedure SucheAuffrischen(s.i, cursorName.s)
  Protected *a.LeseAuftrag
  If *SucheLauf(s) : SucheNachpruefen(s) = #True : ProcedureReturn : EndIf
  *a = AllocateStructure(LeseAuftrag)
  LeserNummer(s) + 1
  *a\Seite = s : *a\Nummer = LeserNummer(s) : *a\Pfad = Seite(s)\Pfad
  CopyList(Seite(s)\Alle(), *a\Eintraege())
  ; Treffer heißen oft gleich: Steht der Cursor schon auf diesem Namen, bleibt er auf genau dieser Datei
  If Seite(s)\Cursor >= 0 And Seite(s)\Cursor < Seite(s)\Anzahl And Seite(s)\Zeile(Seite(s)\Cursor)\Name = cursorName : cursorName = "" : EndIf
  Ausstehend(s) = cursorName
  LeserZaehlen(1)
  Seite(s)\SuchePruefNr = *a\Nummer
  If CreateThread(@SuchePruefThread(), *a) = 0 : Seite(s)\SuchePruefNr = 0 : LeserZaehlen(-1) : FreeStructure(*a) : EndIf
EndProcedure

Procedure.i SuchePruefend()
  Protected s
  For s = 0 To 2 : If Seite(s)\Suche <> "" And Seite(s)\SuchePruefNr = LeserNummer(s) : ProcedureReturn #True : EndIf : Next
  ProcedureReturn #False
EndProcedure

Procedure.i SucheKennt(s.i, name.s)
  ForEach Seite(s)\Alle()
    If Seite(s)\Alle()\Name = name : ProcedureReturn #True : EndIf
  Next
  ProcedureReturn #False
EndProcedure

; Schlussmeldung: ehrlich sagen, was nicht durchsucht wurde
Procedure.s SucheErgebnis(*s.Suchlauf)
  Protected t.s
  If *s\Voll
    t = "Bei " + Str(#SUCHE_MAX) + " Treffern aufgehört – bitte genauer eingrenzen"
  Else
    t = IIfS(Bool(*s\Treffer = 0), "Nichts gefunden", Str(*s\Treffer) + " Treffer") + " in " + Str(*s\Ordnerzahl) + IIfS(Bool(*s\Ordnerzahl = 1), " Ordner", " Ordnern")
  EndIf
  If *s\Gesperrt : t + " · " + Str(*s\Gesperrt) + "-mal kein Zugriff" : EndIf
  If *s\Cloud : t + " · " + Str(*s\Cloud) + " nur in der Cloud, nicht durchsucht" : EndIf
  If *s\Gross : t + " · " + Str(*s\Gross) + " über 20 MB nicht im Text durchsucht" : EndIf
  ProcedureReturn t
EndProcedure

; Zeitgeber 12: neue Treffer abholen und einsortieren. Dauert das länger, wird entsprechend seltener abgeholt.
Procedure SucheTakt()
  Protected s, *l.Suchlauf, fertig, n, start.q, offen, NewList neu.Eintrag()
  For s = 0 To 2
    *l = *SucheLauf(s)
    If *l = 0 : Continue : EndIf
    LockMutex(*l\Mutex) : fertig = *l\Fertig : UnlockMutex(*l\Mutex)
    If Not fertig And ElapsedMilliseconds() < SucheNaechste(s) : offen + 1 : Continue : EndIf
    start = ElapsedMilliseconds()
    ClearList(neu())
    LockMutex(*l\Mutex) : MergeLists(*l\Neu(), neu()) : UnlockMutex(*l\Mutex)
    n = ListSize(neu())
    If n : ListeErgaenzen(@Seite(s), neu()) : EndIf
    If fertig
      Seite(s)\SucheLaeuft = #False
      If Seite(s)\Cursor = 0 And Seite(s)\Anzahl > 1 And Seite(s)\Zeile(0)\Typ = #Typ_Hoch : Seite(s)\Cursor = 1 : EndIf
      If s = Aktiv : MeldungZeigen(SucheErgebnis(*l), 6000) : EndIf
      AddElement(*SucheAlt()) : *SucheAlt() = *l : *SucheLauf(s) = 0
      If SucheNachpruefen(s) : SucheNachpruefen(s) = #False : SucheAuffrischen(s, "") : EndIf
      StapelhoehenNachziehen()
    Else
      offen + 1
    EndIf
    If n Or fertig : ListeZeichnen(@Seite(s)) : EndIf
    SucheNaechste(s) = ElapsedMilliseconds() + MaxI(250, 10 * (ElapsedMilliseconds() - start))
  Next
  If offen = 0 : RemoveWindowTimer(#Fenster, 12) : SucheAufraeumen() : EndIf
EndProcedure

Procedure SucheDialogZeigen()
  Protected t.s, imText.i = Einst\SucheImText
  If Not Einst\Suche : MeldungZeigen("Die Suche ist ausgeschaltet (Einstellungen → Leistung).", 5000) : ProcedureReturn : EndIf
  If ArcIst(Seite(Aktiv)\Pfad) : MeldungZeigen("In Archiven geht die Suche nicht. Bitte zuerst einen normalen Ordner öffnen.", 5000) : ProcedureReturn : EndIf
  DialogOffen = #True
  t = DialogSuche(PfadAnzeige(Seite(Aktiv)\Pfad, GetHomeDirectory()), SucheText, @imText)
  DialogOffen = #False
  If t = "" : ProcedureReturn : EndIf
  SucheText = t
  If Einst\SucheImText <> imText : Einst\SucheImText = imText : Speichern() : EndIf
  SucheStarten(Aktiv, t, imText)
  FokusListe()
EndProcedure

; Treffer in seinem Ordner zeigen (beendet die Suche)
Procedure SucheImOrdnerZeigen(s.i, pfad.s)
  If pfad = "" : ProcedureReturn : EndIf
  SucheVergessen(s) : Seite(s)\Pfad = ""
  Gehe(s, PfadEltern(pfad), PfadName(pfad))
EndProcedure
