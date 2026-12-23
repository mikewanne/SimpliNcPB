; ui/sichern.pbi – Werkzeug „Ordner sichern“: Jobs anlegen, ändern, starten (Claude, 22.12.2026). Die Arbeit macht kern/sichern.pbi.
; Die Jobs stehen in der Werkzeugleiste (werkzeuge.pbi). Ein Klick (oder „⋯“, oder die rechte Taste) öffnet das Menü des Jobs; erst „Jetzt sichern“
; startet (Mike, 23.12.2026: Ein versehentlicher Klick löschte sonst die älteste Sicherung, und Ändern/Entfernen fand niemand).
; Ein Job kann mehrere Ordner haben. Rückfragen gibt es keine, weil vor dem Löschen alles geprüft wird.
EnableExplicit

Enumeration SiGadgets 930
  #SG_Ordner
  #SG_OrdnerDazu
  #SG_OrdnerWeg
  #SG_Ziel
  #SG_ZielWahl
EndEnumeration

Global SiKontext.s                                            ; Job des offenen Rechtsklick-Menüs
Global SiAntwort.s                                            ; nur Selbsttest: "ja" statt Fenster
Global SiLetzte.s                                             ; nur Selbsttest: letzte Meldung

#Ereignis_Sicherungen = #PB_Event_FirstCustomValue + 65       ; EventData() = *SiSchau
Structure SiSchau                                             ; ein Thread liest die Zielordner (Karte, Netz), nie der Hauptthread
  List Job.SicherJob()
  Map Text.s()
  Jahr.i
EndStructure
Global NewMap SiStaende.s(), SiSchaut.i, SiGeschaut.q         ; Text je Job für den Hinweis beim Darüberfahren

Structure SiLauf                                              ; ein Klick auf einen Job mit mehreren Ordnern, bis der letzte fertig ist
  Id.s
  Name.s
  Zahl.i
  Gut.i
  Weg.i                                                       ; abgebrochen
  Groesse.q
  Fehlt.s
  Achtung.s
  Achtungen.i
EndStructure
Global NewMap SiLaeufe.SiLauf()

Procedure.i SiFinden(id.s)
  ForEach Einst\Sicherungen() : If Einst\Sicherungen()\Id = id : ProcedureReturn #True : EndIf : Next
  ProcedureReturn #False
EndProcedure

; Alle Ordner des Jobs als Liste (der erste steht in Id/Quelle) und wieder zurück
Procedure SiOrdnerHolen(*j.SicherJob, List o.SicherOrdner())
  ClearList(o())
  If *j\Quelle <> "" : AddElement(o()) : o()\Id = *j\Id : o()\Quelle = *j\Quelle : EndIf
  ForEach *j\Weitere() : AddElement(o()) : o()\Id = *j\Weitere()\Id : o()\Quelle = *j\Weitere()\Quelle : Next
EndProcedure

Procedure SiOrdnerSetzen(*j.SicherJob, List o.SicherOrdner())
  ClearList(*j\Weitere()) : *j\Quelle = ""
  ForEach o()
    If ListIndex(o()) = 0 : *j\Id = o()\Id : *j\Quelle = o()\Quelle
    Else : AddElement(*j\Weitere()) : *j\Weitere()\Id = o()\Id : *j\Weitere()\Quelle = o()\Quelle : EndIf
  Next
EndProcedure

; "" = der Job ist brauchbar. Was schon vorher im Job stand (*alt), darf gerade fehlen, z. B. ein abgestecktes USB-Laufwerk.
Procedure.s SiHindernis(*j.SicherJob, *alt.SicherJob = 0)
  Protected f.s = DialogNameFehler(*j\Name), NewList o.SicherOrdner(), NewList v.SicherOrdner(), NewMap kenn.i()
  If f <> "" : ProcedureReturn f : EndIf
  SiOrdnerHolen(*j, o()) : If *alt : SiOrdnerHolen(*alt, v()) : ForEach v() : kenn(v()\Quelle) = 1 : Next : EndIf
  If ListSize(o()) = 0 : ProcedureReturn "Bitte mindestens einen Ordner hinzufügen, der gesichert werden soll." : EndIf
  ForEach o()
    If FileSize(o()\Quelle) <> -2 And Not FindMapElement(kenn(), o()\Quelle) : ProcedureReturn "Diesen Ordner gibt es nicht: " + o()\Quelle : EndIf
  Next
  If *j\Ziel = "" : ProcedureReturn "Bitte einen Zielordner wählen." : EndIf
  If FileSize(*j\Ziel) <> -2 : If *alt = 0 : ProcedureReturn "Bitte einen Zielordner wählen." : ElseIf *alt\Ziel <> *j\Ziel : ProcedureReturn "Den Zielordner gibt es nicht." : EndIf : EndIf
  ForEach o()
    If AuftragZielInQuelle(o()\Quelle, *j\Ziel) : ProcedureReturn "Das Ziel darf nicht in einem Ordner liegen, der gesichert wird: " + PfadName(o()\Quelle) : EndIf
  Next
  ProcedureReturn ""
EndProcedure

; Ordner dazu. #False = steht schon drin. Kommt einer zurück, der eben entfernt wurde, behält er seine Id und damit seine Sicherungen.
Procedure.i SiOrdnerDazu(List o.SicherOrdner(), List frueher.SicherOrdner(), pfad.s)
  Protected id.s
  ForEach o() : If AuftragNorm(o()\Quelle) = AuftragNorm(pfad) : ProcedureReturn #False : EndIf : Next
  ForEach frueher() : If AuftragNorm(frueher()\Quelle) = AuftragNorm(pfad) : id = frueher()\Id : Break : EndIf : Next
  LastElement(o()) : AddElement(o()) : o()\Quelle = pfad : o()\Id = IIfS(Bool(id <> ""), id, SichNeueId())
  ProcedureReturn #True
EndProcedure

Procedure SiOrdnerZeigen(List o.SicherOrdner(), wahl.i)
  ClearGadgetItems(#SG_Ordner)
  ForEach o() : AddGadgetItem(#SG_Ordner, -1, PfadAnzeige(o()\Quelle, GetHomeDirectory())) : Next
  SetGadgetState(#SG_Ordner, MinI(wahl, ListSize(o()) - 1)) : DisableGadget(#SG_OrdnerWeg, Bool(ListSize(o()) = 0))
EndProcedure

Procedure.i SiFenster(*j.SicherJob, neu.i)                    ; #True = übernehmen
  Protected g, b = 600, y, f.s, t.s, ok, vor.s = PfadName(*j\Quelle), alt.SicherJob, NewList o.SicherOrdner(), NewList frueher.SicherOrdner()
  CopyStructure(*j, @alt, SicherJob) : SiOrdnerHolen(*j, o()) : SiOrdnerHolen(*j, frueher())
  DialogOeffnen(IIfS(neu, "Neue Ordner-Sicherung", "Ordner-Sicherung ändern"), b, 366)
  TextGadget(#PB_Any, 16, 20, 80, 20, "Name") : StringGadget(#D_Eingabe, 100, 16, b - 116, 26, *j\Name)
  TextGadget(#PB_Any, 16, 58, 80, 20, "Ordner") : ListViewGadget(#SG_Ordner, 100, 54, b - 236, 104)
  ButtonGadget(#SG_OrdnerDazu, b - 128, 53, 112, 28, "Hinzufügen …") : ButtonGadget(#SG_OrdnerWeg, b - 128, 87, 112, 28, "Entfernen")
  y = 172
  TextGadget(#PB_Any, 16, y + 4, 80, 20, "Ziel") : StringGadget(#SG_Ziel, 100, y, b - 236, 26, *j\Ziel, #PB_String_ReadOnly) : ButtonGadget(#SG_ZielWahl, b - 128, y - 1, 112, 28, "Wählen …")
  TextGadget(#D_Text, 16, y + 42, b - 32, 76, "Jeder Ordner wird ganz als eigenes ZIP mit Datum ins Ziel gepackt. Je Ordner bleiben höchstens 3 Sicherungen: Vor der vierten wird die älteste gelöscht. Deine Ordner selbst werden nie verändert. Nimmst du einen Ordner hier heraus, bleiben seine Sicherungen liegen.")
  TextGadget(#D_Hinweis, 16, y + 122, b - 32, 20, "")
  ButtonGadget(#D_Abbrechen, b - 256, y + 152, 110, 28, "Abbrechen") : ButtonGadget(#D_Ok, b - 136, y + 152, 120, 28, IIfS(neu, "Anlegen", "Übernehmen"), #PB_Button_Default)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Return, 1) : AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Escape, 2)
  SiOrdnerZeigen(o(), 0)
  SetActiveGadget(#D_Eingabe)
  Repeat
    g = DialogWarten()
    *j\Name = GetGadgetText(#D_Eingabe)
    Select g
      Case -1, #D_Abbrechen : Break
      Case #SG_OrdnerDazu
        t = PathRequester("Welcher Ordner soll gesichert werden?", IIfS(Bool(LastElement(o()) <> 0), PfadEltern(*j\Quelle) + "/", GetHomeDirectory()))
        If t <> ""
          SetGadgetText(#D_Hinweis, "")
          If Not SiOrdnerDazu(o(), frueher(), PfadNormal(t)) : SetGadgetText(#D_Hinweis, "Dieser Ordner steht schon in der Liste.") : EndIf
          SiOrdnerSetzen(*j, o()) : SiOrdnerZeigen(o(), ListSize(o()) - 1)
          If *j\Name = "" Or (*j\Name = vor And ListSize(o()) = 1) : vor = PfadName(*j\Quelle) : *j\Name = vor : SetGadgetText(#D_Eingabe, vor) : EndIf      ; eigenen Namen nie überschreiben
        EndIf
      Case #SG_OrdnerWeg
        If GetGadgetState(#SG_Ordner) >= 0 And SelectElement(o(), GetGadgetState(#SG_Ordner))
          g = ListIndex(o()) : DeleteElement(o()) : SiOrdnerSetzen(*j, o()) : SiOrdnerZeigen(o(), g)
        EndIf
        SetGadgetText(#D_Hinweis, "")
      Case #SG_ZielWahl
        t = PathRequester("Wohin mit den Sicherungen?", *j\Ziel)
        If t <> "" : *j\Ziel = PfadNormal(t) : SetGadgetText(#SG_Ziel, *j\Ziel) : EndIf
        SetGadgetText(#D_Hinweis, "")
      Case #D_Ok
        f = SiHindernis(*j, IIfI(neu, 0, @alt)) : If f = "" : ok = #True : Break : EndIf
        SetGadgetText(#D_Hinweis, f)
    EndSelect
  ForEver
  DialogSchliessen()
  ProcedureReturn ok
EndProcedure

; --- Vorhandene Sicherungen je Job, für den Hinweis beim Darüberfahren ---
Procedure SiSchauThread(*p.SiSchau)
  ForEach *p\Job()
    If LeserHalt : Break : EndIf
    *p\Text(*p\Job()\Id) = SichUebersicht(@*p\Job(), *p\Jahr)
  Next
  If LeserHalt : FreeStructure(*p) : Else : PostEvent(#Ereignis_Sicherungen, LeserFenster, 0, 0, *p) : EndIf
  LeserZaehlen(-1)
EndProcedure

Procedure SiSchauen()
  Protected *p.SiSchau
  If SiSchaut Or ListSize(Einst\Sicherungen()) = 0 : ProcedureReturn : EndIf       ; der vorige läuft (oder hängt) noch
  *p = AllocateStructure(SiSchau) : *p\Jahr = Year(Date())
  ForEach Einst\Sicherungen() : AddElement(*p\Job()) : CopyStructure(@Einst\Sicherungen(), @*p\Job(), SicherJob) : Next
  SiSchaut = #True : SiGeschaut = ElapsedMilliseconds() : LeserZaehlen(1)
  If CreateThread(@SiSchauThread(), *p) = 0 : SiSchaut = #False : LeserZaehlen(-1) : FreeStructure(*p) : EndIf
EndProcedure

Procedure SiGeschautFertig(*p.SiSchau)
  SiSchaut = #False : CopyMap(*p\Text(), SiStaende()) : FreeStructure(*p)
  WzTippZeigen(@WzHaupt)
EndProcedure

Procedure.s SiTipp(id.s)                                      ; beim Darüberfahren; ältere Angaben werden dabei im Hintergrund erneuert
  If Not SiFinden(id) : ProcedureReturn "" : EndIf
  If ElapsedMilliseconds() - SiGeschaut > 10000 : SiSchauen() : EndIf
  If FindMapElement(SiStaende(), id) : ProcedureReturn SiStaende() : EndIf
  ProcedureReturn "Sicherungen werden nachgesehen …"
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
    MeldungZeigen("„" + j\Name + "“ steht jetzt in der Werkzeugleiste. Anklicken, dann „Jetzt sichern“.", 6000)
    SiSchauen()
  EndIf
  WzZeichnen() : If WzHaupt\Modus : SetActiveGadget(#G_Werkzeuge) : EndIf
EndProcedure

Procedure SiAendern(id.s)
  Protected j.SicherJob, ok
  If Not SiFinden(id) : ProcedureReturn : EndIf
  If SichGruppeLaeuft(id) : MeldungZeigen("„" + Einst\Sicherungen()\Name + "“ wird gerade gesichert. Danach lässt es sich ändern.", 5000) : ProcedureReturn : EndIf      ; sonst hieße es „gesichert“, obwohl ein neuer Ordner fehlt
  CopyStructure(@Einst\Sicherungen(), @j, SicherJob)
  DialogOffen = #True : ok = SiFenster(@j, #False) : DialogOffen = #False
  If ok And SiFinden(id) : j\Zuletzt = Einst\Sicherungen()\Zuletzt : CopyStructure(@j, @Einst\Sicherungen(), SicherJob) : Speichern() : DeleteMapElement(SiStaende(), id) : SiSchauen() : EndIf
  WzZeichnen()
EndProcedure

Procedure SiStarten(id.s)
  If Not SiFinden(id) : ProcedureReturn : EndIf
  If SichGruppeStarten(@Einst\Sicherungen(), Einst\SicherGrenze) = 0
    MeldungZeigen("„" + Einst\Sicherungen()\Name + "“ wird gerade schon gesichert.") : ProcedureReturn
  EndIf
  If ListSize(Einst\Sicherungen()\Weitere())                 ; schon jetzt anlegen: Wird abgebrochen, bevor der erste beginnt, meldet sich keiner
    id = Str(SichLaufNr) : SiLaeufe(id)\Id = Einst\Sicherungen()\Id : SiLaeufe(id)\Name = Einst\Sicherungen()\Name : SiLaeufe(id)\Zahl = ListSize(Einst\Sicherungen()\Weitere()) + 1
  EndIf
  MeldungZeigen("„" + Einst\Sicherungen()\Name + "“ wird gesichert …", 3000)
  AuftraegeStarten() : WzZeichnen() : SichHinweisNeu()
EndProcedure

Procedure.s SiStandText(*j.SicherJob)                         ; rechts in der Zeile; sonst steht dort „⋯“
  If SichGruppeLaeuft(*j\Id) : ProcedureReturn "läuft …" : EndIf
  ProcedureReturn ""
EndProcedure

; Alle Ordner eines Klicks sind durch: eine Meldung für alle
Procedure SiLaufEnde(lauf.i)
  Protected t.s, alle, l.SiLauf
  If Not FindMapElement(SiLaeufe(), Str(lauf)) : ProcedureReturn : EndIf
  CopyStructure(@SiLaeufe(), @l, SiLauf) : DeleteMapElement(SiLaeufe())
  alle = Bool(l\Gut = l\Zahl)
  If l\Gut
    If alle And SiFinden(l\Id) : Einst\Sicherungen()\Zuletzt = Date() : EndIf
    Einst\SicherHinweis = l\Name : Einst\SicherHinweisZeit = Date() : Einst\SicherHinweisTeil = IIfS(alle, "", Str(l\Gut) + " von " + Str(l\Zahl)) : Speichern()
  EndIf
  If alle : t = "„" + l\Name + "“ ist gesichert: alle " + Str(l\Zahl) + " Ordner (" + FmtGroesse(l\Groesse) + ")."
  ElseIf l\Gut : t = "„" + l\Name + "“: nur " + Str(l\Gut) + " von " + Str(l\Zahl) + " Ordnern gesichert (" + FmtGroesse(l\Groesse) + ")."
  ElseIf l\Fehlt = "" : t = "„" + l\Name + "“: Sicherung abgebrochen."
  Else : t = "„" + l\Name + "“ wurde nicht gesichert." : EndIf
  MeldungZeigen(t, 8000)
  If l\Achtungen > 8 : l\Achtung + #LF$ + "… und " + Str(l\Achtungen - 8) + " weitere, siehe Aufträge" : EndIf
  If (l\Fehlt <> "" Or l\Achtung <> "") And Not Selbsttest
    MeldeDialog("Ordner sichern: " + l\Name, t + IIfS(Bool(l\Fehlt <> ""), #LF$ + #LF$ + "Es fehlt:" + l\Fehlt, "") + IIfS(Bool(l\Achtung <> ""), #LF$ + #LF$ + "Bitte beachten:" + l\Achtung, ""), 260)
  EndIf
  SiLetzte = t
EndProcedure

Procedure SiFertig(*a.Auftrag)                                ; nach dem Auftrag, im Hauptthread
  Protected *d.SichDaten = *a\Daten, t.s, p.s, n, k.s, name.s
  If *a\Art <> #Art_Sichern Or *d = 0 : ProcedureReturn : EndIf
  If *d\Zahl > 1                                              ; einer von mehreren Ordnern: sammeln, gemeldet wird am Ende
    k = Str(*d\Lauf) : name = PfadName(*d\Job\Quelle)
    LockMutex(AuftragMutex)
    If *d\Ergebnis <> ""
      SiLaeufe(k)\Gut + 1 : SiLaeufe(k)\Groesse + *d\Groesse
      ForEach *a\Probleme()
        SiLaeufe(k)\Achtungen + 1 : If SiLaeufe(k)\Achtungen <= 8 : SiLaeufe(k)\Achtung + #LF$ + "• " + name + ": " + *a\Probleme() : EndIf
      Next
    ElseIf *a\Abbrechen
      SiLaeufe(k)\Weg + 1 : If *d\Geloescht : SiLaeufe(k)\Fehlt + #LF$ + "• " + name + ": abgebrochen, vorhanden sind noch " + Str(*d\Vorhanden) + " Sicherungen" : EndIf
    Else
      If LastElement(*a\Probleme()) : t = *a\Probleme() : EndIf
      SiLaeufe(k)\Fehlt + #LF$ + "• " + name + ": " + t
    EndIf
    UnlockMutex(AuftragMutex)
    If Not SichLaufOffen(*d\Lauf, *a) : SiLaufEnde(*d\Lauf) : EndIf
  ElseIf *d\Ergebnis <> ""
    If SiFinden(*d\Job\Id) : Einst\Sicherungen()\Zuletzt = Date() : EndIf
    Einst\SicherHinweis = *d\Job\Name : Einst\SicherHinweisZeit = Date() : Einst\SicherHinweisTeil = "" : Speichern()      ; steht, bis er angeklickt ist
    t = "„" + *d\Job\Name + "“ ist gesichert (" + FmtGroesse(*d\Groesse) + "). " + IIfS(Bool(*d\Vorhanden = 1), "Das ist die erste Sicherung.", "Vorhanden sind jetzt " + Str(*d\Vorhanden) + " Sicherungen.")
    MeldungZeigen(t, 8000)
    LockMutex(AuftragMutex)                                   ; fertig, aber nicht alles ist drin: Das muss man sehen
    ForEach *a\Probleme()
      n + 1 : If n <= 8 : p + #LF$ + "• " + *a\Probleme() : EndIf
    Next
    UnlockMutex(AuftragMutex)
    If n > 8 : p + #LF$ + "… und " + Str(n - 8) + " weitere, siehe Aufträge" : EndIf
    If n : MeldeDialog("Ordner sichern: " + *d\Job\Name, t + #LF$ + #LF$ + "Bitte beachten:" + p, 260) : EndIf
    SiLetzte = t
  ElseIf Not *a\Abbrechen
    LockMutex(AuftragMutex) : If LastElement(*a\Probleme()) : t = *a\Probleme() : EndIf : UnlockMutex(AuftragMutex)
    If Selbsttest : MeldungZeigen(t, 8000) : Else : MeldeDialog("Ordner sichern: " + *d\Job\Name, t) : EndIf
    SiLetzte = t
  Else
    t = "Sicherung abgebrochen. " + IIfS(Bool(*d\Geloescht > 0), "Vorhanden sind noch " + Str(*d\Vorhanden) + ".", "Es wurde nichts gelöscht.")
    MeldungZeigen(t, 8000) : SiLetzte = t
  EndIf
  SiSchauen() : WzZeichnen() : SichHinweisNeu()
EndProcedure

Procedure SiKontextMenue(id.s)
  SiKontext = id
  If IsMenu(#M_Werkzeuge) : FreeMenu(#M_Werkzeuge) : EndIf
  If Not SiFinden(id) : ProcedureReturn : EndIf
  CreatePopupMenu(#M_Werkzeuge)
  MenuItem(#MP_SiStarten, "Jetzt sichern") : MenuItem(#MP_SiZeigen, "Sicherungen zeigen") : MenuBar()
  MenuItem(#MP_SiAendern, "Ändern …") : MenuItem(#MP_SiWeg, "Aus der Liste entfernen")
  If SichGruppeLaeuft(id) : SetMenuItemText(#M_Werkzeuge, #MP_SiStarten, "Wird gerade gesichert …") : DisableMenuItem(#M_Werkzeuge, #MP_SiStarten, #True) : DisableMenuItem(#M_Werkzeuge, #MP_SiAendern, #True) : EndIf
  If Selbsttest : ProcedureReturn : EndIf                     ; ein offenes Menü hielte ihn an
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
