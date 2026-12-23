; ui/sichern.pbi – Werkzeug „Ordner sichern“: Jobs anlegen, ändern, starten (Claude, 22.12.2026). Die Arbeit macht kern/sichern.pbi.
; Die Jobs stehen in der Werkzeugleiste (werkzeuge.pbi). Ein Klick sichert sofort; Rückfragen gibt es keine, weil vorher alles geprüft wird.
EnableExplicit

Enumeration SiGadgets 930
  #SG_Quelle
  #SG_QuelleWahl
  #SG_Ziel
  #SG_ZielWahl
EndEnumeration

Global SiKontext.s                                            ; Job des offenen Rechtsklick-Menüs
Global SiAntwort.s                                            ; nur Selbsttest: "ja" statt Fenster
Global SiLetzte.s                                             ; nur Selbsttest: letzte Meldung

Procedure.i SiFinden(id.s)
  ForEach Einst\Sicherungen() : If Einst\Sicherungen()\Id = id : ProcedureReturn #True : EndIf : Next
  ProcedureReturn #False
EndProcedure

Procedure.s SiHindernis(*j.SicherJob)                         ; "" = der Job ist brauchbar
  Protected f.s = DialogNameFehler(*j\Name)
  If f <> "" : ProcedureReturn f : EndIf
  If *j\Quelle = "" Or FileSize(*j\Quelle) <> -2 : ProcedureReturn "Bitte den Ordner wählen, der gesichert werden soll." : EndIf
  If *j\Ziel = "" Or FileSize(*j\Ziel) <> -2 : ProcedureReturn "Bitte einen Zielordner wählen." : EndIf
  If AuftragZielInQuelle(*j\Quelle, *j\Ziel) : ProcedureReturn "Das Ziel darf nicht im Ordner liegen, der gesichert wird." : EndIf
  ProcedureReturn ""
EndProcedure

Procedure.i SiFenster(*j.SicherJob, neu.i)                    ; #True = übernehmen
  Protected g, b = 600, f.s, t.s, ok, vor.s = PfadName(*j\Quelle)
  DialogOeffnen(IIfS(neu, "Neue Ordner-Sicherung", "Ordner-Sicherung ändern"), b, 268)
  TextGadget(#PB_Any, 16, 20, 80, 20, "Name") : StringGadget(#D_Eingabe, 100, 16, b - 116, 26, *j\Name)
  TextGadget(#PB_Any, 16, 58, 80, 20, "Ordner") : StringGadget(#SG_Quelle, 100, 54, b - 226, 26, *j\Quelle, #PB_String_ReadOnly) : ButtonGadget(#SG_QuelleWahl, b - 118, 53, 102, 28, "Wählen …")
  TextGadget(#PB_Any, 16, 96, 80, 20, "Ziel") : StringGadget(#SG_Ziel, 100, 92, b - 226, 26, *j\Ziel, #PB_String_ReadOnly) : ButtonGadget(#SG_ZielWahl, b - 118, 91, 102, 28, "Wählen …")
  TextGadget(#D_Text, 16, 134, b - 32, 58, "Ein Klick auf den Namen packt den ganzen Ordner als ZIP mit Datum ins Ziel. Es bleiben höchstens 3 Sicherungen: Vor der vierten wird die älteste gelöscht. Der Ordner selbst wird nie verändert.")
  TextGadget(#D_Hinweis, 16, 200, b - 32, 20, "")
  ButtonGadget(#D_Abbrechen, b - 256, 228, 110, 28, "Abbrechen") : ButtonGadget(#D_Ok, b - 136, 228, 120, 28, IIfS(neu, "Anlegen", "Übernehmen"), #PB_Button_Default)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Return, 1) : AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Escape, 2)
  SetActiveGadget(#D_Eingabe)
  Repeat
    g = DialogWarten()
    *j\Name = GetGadgetText(#D_Eingabe)
    Select g
      Case -1, #D_Abbrechen : Break
      Case #SG_QuelleWahl
        t = PathRequester("Welcher Ordner soll gesichert werden?", *j\Quelle)
        If t <> ""
          *j\Quelle = PfadNormal(t) : SetGadgetText(#SG_Quelle, *j\Quelle)
          If *j\Name = "" Or *j\Name = vor : vor = PfadName(*j\Quelle) : *j\Name = vor : SetGadgetText(#D_Eingabe, vor) : EndIf      ; eigenen Namen nie überschreiben
        EndIf
        SetGadgetText(#D_Hinweis, "")
      Case #SG_ZielWahl
        t = PathRequester("Wohin mit den Sicherungen?", *j\Ziel)
        If t <> "" : *j\Ziel = PfadNormal(t) : SetGadgetText(#SG_Ziel, *j\Ziel) : EndIf
        SetGadgetText(#D_Hinweis, "")
      Case #D_Ok
        f = SiHindernis(*j) : If f = "" : ok = #True : Break : EndIf
        SetGadgetText(#D_Hinweis, f)
    EndSelect
  ForEver
  DialogSchliessen()
  ProcedureReturn ok
EndProcedure

; Neuer Job; Vorschlag wie beim Kopieren: aktives Fenster ist die Quelle, das andere das Ziel
Procedure SiNeu()
  Protected j.SicherJob, ok, z = ZielSeite(Aktiv)
  If Not ArcIst(Seite(Aktiv)\Pfad) : j\Quelle = PfadNormal(Seite(Aktiv)\Pfad) : EndIf
  If z >= 0 And z <> Aktiv And SeiteSichtbar(z) And Not ArcIst(Seite(z)\Pfad) And Not AuftragZielInQuelle(j\Quelle, Seite(z)\Pfad) : j\Ziel = PfadNormal(Seite(z)\Pfad) : EndIf
  j\Name = PfadName(j\Quelle) : j\Id = SichNeueId()
  If Selbsttest : ok = Bool(SiAntwort = "ja" And SiHindernis(@j) = "")
  Else : DialogOffen = #True : ok = SiFenster(@j, #True) : DialogOffen = #False : EndIf
  If ok
    LastElement(Einst\Sicherungen()) : AddElement(Einst\Sicherungen()) : CopyStructure(@j, @Einst\Sicherungen(), SicherJob)
    Speichern()
    MeldungZeigen("„" + j\Name + "“ steht jetzt in der Werkzeugleiste. Ein Klick darauf sichert.", 6000)
  EndIf
  WzZeichnen() : If WzHaupt\Modus : SetActiveGadget(#G_Werkzeuge) : EndIf
EndProcedure

Procedure SiAendern(id.s)
  Protected j.SicherJob, ok
  If Not SiFinden(id) : ProcedureReturn : EndIf
  CopyStructure(@Einst\Sicherungen(), @j, SicherJob)
  DialogOffen = #True : ok = SiFenster(@j, #False) : DialogOffen = #False
  If ok And SiFinden(id) : j\Zuletzt = Einst\Sicherungen()\Zuletzt : CopyStructure(@j, @Einst\Sicherungen(), SicherJob) : Speichern() : EndIf
  WzZeichnen()
EndProcedure

Procedure SiStarten(id.s)
  If Not SiFinden(id) : ProcedureReturn : EndIf
  If SichStarten(@Einst\Sicherungen(), Einst\SicherGrenze) = 0
    MeldungZeigen("„" + Einst\Sicherungen()\Name + "“ wird gerade schon gesichert.") : ProcedureReturn
  EndIf
  MeldungZeigen("„" + Einst\Sicherungen()\Name + "“ wird gesichert …", 3000)
  AuftraegeStarten() : WzZeichnen() : SichHinweisNeu()
EndProcedure

Procedure.i SiLaeuft(id.s)
  Protected *a.Auftrag, *d.SichDaten, ja
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If *a\Art = #Art_Sichern And *a\Daten And (*a\Status = #St_Wartet Or *a\Status = #St_Laeuft) : *d = *a\Daten : If *d\Job\Id = id : ja = #True : EndIf : EndIf
  Next
  UnlockMutex(AuftragMutex)
  ProcedureReturn ja
EndProcedure

Procedure.s SiStandText(*j.SicherJob)                         ; rechts neben dem Namen
  If SiLaeuft(*j\Id) : ProcedureReturn "läuft …" : EndIf
  If *j\Zuletzt = 0 : ProcedureReturn "" : EndIf
  If FormatDate("%yyyy%mm%dd", *j\Zuletzt) = FormatDate("%yyyy%mm%dd", Date()) : ProcedureReturn "heute" : EndIf
  ProcedureReturn FormatDate("%dd.%mm.", *j\Zuletzt)
EndProcedure

Procedure SiFertig(*a.Auftrag)                                ; nach dem Auftrag, im Hauptthread
  Protected *d.SichDaten = *a\Daten, t.s, p.s, n
  If *a\Art <> #Art_Sichern Or *d = 0 : ProcedureReturn : EndIf
  If *d\Ergebnis <> ""
    If SiFinden(*d\Job\Id) : Einst\Sicherungen()\Zuletzt = Date() : EndIf
    Einst\SicherHinweis = *d\Job\Name : Einst\SicherHinweisZeit = Date() : Speichern()      ; steht, bis er angeklickt ist
    t = "„" + *d\Job\Name + "“ ist gesichert (" + FmtGroesse(*d\Groesse) + "). " + IIfS(Bool(*d\Vorhanden = 1), "Das ist die erste Sicherung.", "Vorhanden sind jetzt " + Str(*d\Vorhanden) + " Sicherungen.")
    MeldungZeigen(t, 8000)
    LockMutex(AuftragMutex)                                   ; fertig, aber nicht alles ist drin: Das muss man sehen
    ForEach *a\Probleme()
      n + 1 : If n <= 8 : p + #LF$ + "• " + *a\Probleme() : EndIf
    Next
    UnlockMutex(AuftragMutex)
    If n > 8 : p + #LF$ + "… und " + Str(n - 8) + " weitere, siehe Aufträge" : EndIf
    If n : MeldeDialog("Ordner sichern: " + *d\Job\Name, t + #LF$ + #LF$ + "Bitte beachten:" + p, 260) : EndIf
  ElseIf Not *a\Abbrechen
    LockMutex(AuftragMutex) : If LastElement(*a\Probleme()) : t = *a\Probleme() : EndIf : UnlockMutex(AuftragMutex)
    If Selbsttest : MeldungZeigen(t, 8000) : Else : MeldeDialog("Ordner sichern: " + *d\Job\Name, t) : EndIf
  Else
    t = "Sicherung abgebrochen. " + IIfS(Bool(*d\Geloescht > 0), "Vorhanden sind noch " + Str(*d\Vorhanden) + ".", "Es wurde nichts gelöscht.")
    MeldungZeigen(t, 8000)
  EndIf
  SiLetzte = t : WzZeichnen() : SichHinweisNeu()
EndProcedure

Procedure SiKontextMenue(id.s)
  SiKontext = id
  If IsMenu(#M_Werkzeuge) : FreeMenu(#M_Werkzeuge) : EndIf
  If Not SiFinden(id) : ProcedureReturn : EndIf
  CreatePopupMenu(#M_Werkzeuge)
  MenuItem(#MP_SiStarten, "Jetzt sichern") : MenuItem(#MP_SiZeigen, "Sicherungen zeigen") : MenuBar()
  MenuItem(#MP_SiAendern, "Ändern …") : MenuItem(#MP_SiWeg, "Aus der Liste entfernen")
  DisplayPopupMenu(#M_Werkzeuge, WindowID(#Fenster))
EndProcedure

Procedure SiMenue(m.i)
  Select m
    Case #MP_SiNeu : SiNeu()
    Case #MP_SiStarten : SiStarten(SiKontext)
    Case #MP_SiAendern : SiAendern(SiKontext)
    Case #MP_SiZeigen : If SiFinden(SiKontext) : Gehe(Aktiv, Einst\Sicherungen()\Ziel) : EndIf
    Case #MP_SiWeg
      If SiFinden(SiKontext)
        MeldungZeigen("„" + Einst\Sicherungen()\Name + "“ ist aus der Liste. Die vorhandenen Sicherungen bleiben liegen.", 6000)
        DeleteElement(Einst\Sicherungen()) : Speichern() : WzZeichnen()
      EndIf
  EndSelect
EndProcedure
