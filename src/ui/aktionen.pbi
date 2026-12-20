; aktionen.pbi – Stufe 2: Knöpfe, Auftragsfenster, Fortschritt im Titel, Fragen der Aufträge (Claude, 20.12.2026)
; Wird im Hauptprogramm nach den Navigationsprozeduren eingebunden (nutzt Seite(), Aktiv, Einst, Gehe …).
EnableExplicit

#Fenster_Auftraege = 2
Enumeration AuftragsGadgets 600
  #G_AListe
  #G_AProbleme
  #G_AStop
  #G_ASchliessen
EndEnumeration

Global NewList FragenOffen.i()     ; *Auftrag mit offener Frage (Dialog nacheinander)
Global DialogOffen.i
Global NachAbschlussSchliessen.i
Global Meldung.s, MeldungBis.q      ; kurze Meldung im Titel (Original: Statuszeile)

; Auswahl der aktiven Seite: Korb, sonst Cursorzeile. Fragt nach, wenn Korb-Einträge gerade nicht sichtbar sind.
; Rückgabe: Anzahl (0 = nichts/abgebrochen)
Procedure.i AktionAuswahl(List aus.s())
  Protected *l.Liste = @Seite(Aktiv), unsichtbar, text.s, n = 0
  ClearList(aus())
  If MapSize(*l\Korb())
    unsichtbar = MapSize(*l\Korb()) - ListeKorbSichtbar(*l)
    ForEach *l\Korb() : AddElement(aus()) : aus() = MapKey(*l\Korb()) : Next
    SortList(aus(), #PB_Sort_Ascending | #PB_Sort_NoCase)
    If unsichtbar > 0
      text = Str(unsichtbar) + " der " + Str(ListSize(aus())) + " markierten Einträge sind gerade nicht sichtbar (anderer Ordner oder Filter):" + #LF$
      ForEach aus()
        n + 1
        If n <= 15 : text + #LF$ + "• " + PfadAnzeige(aus(), GetHomeDirectory()) : EndIf
      Next
      If n > 15 : text + #LF$ + "… und " + Str(n - 15) + " weitere" : EndIf
      DialogOffen = #True
      If DialogWahl("Auch nicht sichtbare Einträge?", text, "Alle verwenden", "Abbrechen", "", "", 320) <> 1
        DialogOffen = #False : ClearList(aus()) : ProcedureReturn 0
      EndIf
      DialogOffen = #False
    EndIf
  ElseIf *l\Cursor >= 0 And *l\Cursor < *l\Anzahl And *l\Zeile(*l\Cursor)\Typ <> #Typ_Hoch
    AddElement(aus()) : aus() = ListeVoll(*l, *l\Zeile(*l\Cursor)\Name)
  EndIf
  ProcedureReturn ListSize(aus())
EndProcedure

Procedure AktionAuftrag(art.i)
  Protected NewList q.s(), *a.Auftrag, ziel.s
  If AktionAuswahl(q()) = 0 : ProcedureReturn : EndIf
  ziel = Seite(1 - Aktiv)\Pfad
  If art = #Art_Papierkorb : ziel = Seite(Aktiv)\Pfad : EndIf
  *a = AuftragNeu(art, ziel, q())
  ClearMap(Seite(Aktiv)\Korb())
  ListeZeichnen(@Seite(Aktiv))
  AuftraegePlanen()
EndProcedure

Procedure.s AktionArtText(art.i)
  Select art
    Case #Art_Kopieren : ProcedureReturn "Kopieren"
    Case #Art_Verschieben : ProcedureReturn "Verschieben"
    Case #Art_Papierkorb : ProcedureReturn "Papierkorb"
    Case #Art_Packen : ProcedureReturn "Packen"
    Case #Art_Auspacken : ProcedureReturn "Auspacken"
    Case #Art_Rueckgaengig : ProcedureReturn "Rückgängig"
  EndSelect
EndProcedure

Procedure.s AktionStatusText(*a.Auftrag)
  Select *a\Status
    Case #St_Wartet : ProcedureReturn "wartet"
    Case #St_Laeuft : ProcedureReturn "läuft"
    Case #St_Fertig : ProcedureReturn "fertig" + IIfS(Bool(*a\Uebersprungen > 0), " (" + Str(*a\Uebersprungen) + " übersprungen)", "")
    Case #St_Abgebrochen : ProcedureReturn "abgebrochen"
    Case #St_Fehler : ProcedureReturn "mit Problemen"
  EndSelect
EndProcedure

Procedure.i AktionProzent(*a.Auftrag)
  If *a\BytesGesamt > 0 : ProcedureReturn Int(100.0 * *a\BytesFertig / *a\BytesGesamt) : EndIf
  If *a\DateienGesamt > 0 : ProcedureReturn Int(100.0 * *a\DateienFertig / *a\DateienGesamt) : EndIf
  ProcedureReturn 0
EndProcedure

Procedure.s AktionRestzeit(*a.Auftrag)
  Protected ms.q = ElapsedMilliseconds() - *a\StartMs, rest.q
  If *a\BytesFertig <= 0 Or ms < 1500 Or *a\BytesGesamt <= 0 : ProcedureReturn "" : EndIf
  rest = (ms * (*a\BytesGesamt - *a\BytesFertig)) / *a\BytesFertig / 1000
  If rest < 60 : ProcedureReturn "noch " + Str(rest) + " s" : EndIf
  ProcedureReturn "noch " + Str(rest / 60) + ":" + RSet(Str(rest % 60), 2, "0") + " min"
EndProcedure

; Titelleiste: laufende Aufträge mit Prozent und Restzeit, sonst Pfad
Procedure AktionTitel()
  Protected n = 0, *a.Auftrag, *erster.Auftrag, t.s
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If *a\Status = #St_Laeuft Or *a\Status = #St_Wartet
      n + 1 : If *erster = 0 And *a\Status = #St_Laeuft : *erster = *a : EndIf
    EndIf
  Next
  UnlockMutex(AuftragMutex)
  If n = 0
    Titel()
    If Meldung <> "" And ElapsedMilliseconds() < MeldungBis
      SetWindowTitle(#Fenster, #APPNAME$ + " " + #VERSION$ + "  —  " + Meldung)
    EndIf
  Else
    If *erster
      t = AktionArtText(*erster\Art) + " " + Str(AktionProzent(*erster)) + " %"
      If AktionRestzeit(*erster) <> "" : t + " · " + AktionRestzeit(*erster) : EndIf
    Else
      t = "wartet"
    EndIf
    If n > 1 : t + " · " + Str(n) + " Aufträge" : EndIf
    SetWindowTitle(#Fenster, #APPNAME$ + " " + #VERSION$ + "  —  " + t)
  EndIf
  DisableGadget(#G_Stop, Bool(n = 0))
EndProcedure

; --- Auftragsfenster (nicht modal) -----------------------------------------------------------------------------------
Procedure AuftraegeFuellen()
  Protected *a.Auftrag, i = 0, zeile.s, sel, text.s
  If Not IsWindow(#Fenster_Auftraege) : ProcedureReturn : EndIf
  sel = GetGadgetState(#G_AListe)
  ClearGadgetItems(#G_AListe)
  LockMutex(AuftragMutex)
  LastElement(AuftragListe())
  Repeat
    If ListIndex(AuftragListe()) < 0 : Break : EndIf
    *a = AuftragListe()
    zeile = AktionArtText(*a\Art) + #LF$ + AktionStatusText(*a) + #LF$ + Str(AktionProzent(*a)) + " %  (" + Str(*a\DateienFertig) + "/" + Str(*a\DateienGesamt) + " · " + FmtGroesse(*a\BytesFertig) + ")" + #LF$
    If *a\Status = #St_Laeuft
      zeile + PfadName(*a\Aktuell) + "  " + AktionRestzeit(*a)
    Else
      zeile + "→ " + PfadAnzeige(*a\ZielOrdner, GetHomeDirectory())
    EndIf
    AddGadgetItem(#G_AListe, -1, zeile)
    SetGadgetItemData(#G_AListe, i, *a)
    i + 1
  Until Not PreviousElement(AuftragListe())
  UnlockMutex(AuftragMutex)
  If i = 0
    AddGadgetItem(#G_AListe, -1, "" + #LF$ + "Keine Aufträge")
  ElseIf sel >= 0 And sel < i
    SetGadgetState(#G_AListe, sel)
  ElseIf i > 0
    SetGadgetState(#G_AListe, 0)
  EndIf
  ; Probleme des gewählten Auftrags
  sel = GetGadgetState(#G_AListe)
  If sel >= 0 And i > 0
    *a = GetGadgetItemData(#G_AListe, sel)
    If *a
      LockMutex(AuftragMutex)
      text = "Quellen:" + #LF$
      ForEach *a\Quellen() : text + "  " + PfadAnzeige(*a\Quellen(), GetHomeDirectory()) + #LF$ : Next
      If *a\Art <> #Art_Papierkorb : text + "Ziel: " + PfadAnzeige(*a\ZielOrdner, GetHomeDirectory()) + #LF$ : EndIf
      If ListSize(*a\Probleme())
        text + #LF$ + "Probleme:" + #LF$
        ForEach *a\Probleme() : text + "• " + *a\Probleme() + #LF$ : Next
      EndIf
      UnlockMutex(AuftragMutex)
      SetGadgetText(#G_AProbleme, text)
    EndIf
  EndIf
EndProcedure

Procedure AuftraegeFensterOeffnen()
  If IsWindow(#Fenster_Auftraege) : SetActiveWindow(#Fenster_Auftraege) : AuftraegeFuellen() : ProcedureReturn : EndIf
  OpenWindow(#Fenster_Auftraege, 0, 0, 720, 440, "Aufträge", #PB_Window_SystemMenu | #PB_Window_SizeGadget | #PB_Window_WindowCentered, WindowID(#Fenster))
  ListIconGadget(#G_AListe, 10, 10, 700, 220, "Aktion", 110, #PB_ListIcon_FullRowSelect)
  AddGadgetColumn(#G_AListe, 1, "Status", 140)
  AddGadgetColumn(#G_AListe, 2, "Fortschritt", 200)
  AddGadgetColumn(#G_AListe, 3, "Datei / Ziel", 240)
  EditorGadget(#G_AProbleme, 10, 238, 700, 150, #PB_Editor_ReadOnly | #PB_Editor_WordWrap)
  ButtonGadget(#G_AStop, 10, 398, 180, 30, "Gewählten abbrechen …")
  ButtonGadget(#G_ASchliessen, 610, 398, 100, 30, "Schließen")
  AddWindowTimer(#Fenster_Auftraege, 2, 500)
  AuftraegeFuellen()
EndProcedure

Procedure AuftraegeFensterGroesse()
  Protected w = WindowWidth(#Fenster_Auftraege), h = WindowHeight(#Fenster_Auftraege)
  ResizeGadget(#G_AListe, 10, 10, w - 20, h / 2)
  ResizeGadget(#G_AProbleme, 10, h / 2 + 18, w - 20, h - h / 2 - 66)
  ResizeGadget(#G_AStop, 10, h - 40, 180, 30)
  ResizeGadget(#G_ASchliessen, w - 110, h - 40, 100, 30)
EndProcedure

; Stopp mit Rückfrage – gilt nur für die jetzt erfassten Kopier-/Verschiebeaufträge
Procedure AktionStopp(*nur.Auftrag = 0)
  Protected NewList ziel.i(), *a.Auftrag, text.s
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If (*a\Status = #St_Laeuft Or *a\Status = #St_Wartet) And (*nur = 0 Or *nur = *a)
      AddElement(ziel()) : ziel() = *a
    EndIf
  Next
  UnlockMutex(AuftragMutex)
  If ListSize(ziel()) = 0 : ProcedureReturn : EndIf
  If ListSize(ziel()) = 1
    *a = ziel() : text = AktionArtText(*a\Art) + " abbrechen?"
  Else
    text = Str(ListSize(ziel())) + " Aufträge abbrechen?"
  EndIf
  text + #LF$ + #LF$ + "Bereits fertig übertragene Dateien bleiben am Ziel. Die gerade halb geschriebene Datei wird entfernt, ihre Quelle bleibt erhalten."
  DialogOffen = #True
  If DialogWahl("Abbrechen?", text, "Abbrechen", "Weiterlaufen lassen") = 1
    ForEach ziel()
      *a = ziel()
      *a\Abbrechen = #True
      If *a\Status = #St_Wartet : *a\Status = #St_Abgebrochen : EndIf
    Next
  EndIf
  DialogOffen = #False
  AktionTitel()
EndProcedure

; --- Fragen der Aufträge (eine nach der anderen) ---------------------------------------------------------------------
Procedure FragenAbarbeiten()
  Protected *a.Auftrag, *f.Frage
  If DialogOffen : ProcedureReturn : EndIf
  While FirstElement(FragenOffen())
    *a = FragenOffen()
    DeleteElement(FragenOffen())
    *f = *a\Frage
    If *f = 0 Or *a\Status <> #St_Laeuft : Continue : EndIf
    DialogOffen = #True
    Select *f\Art
      Case #F_Konflikt
        DialogKonflikt(*f)
      Case #F_Platz
        *f\Antwort = IIfI(Bool(DialogWahl("Wenig Platz am Ziel", *f\Text + #LF$ + #LF$ + "Trotzdem beginnen? Bei vollem Ziel bleibt die gerade kopierte Datei unvollständig nicht liegen.", "Trotzdem", "Abbrechen") = 1), #A_Ja, #A_Abbrechen)
      Case #F_Endgueltig
        *f\Antwort = IIfI(Bool(DialogWahl("Endgültig löschen?", *f\Text, "Abbrechen", "Endgültig löschen", "", "", 360) = 2), #A_Ja, #A_Nein)
      Case #F_Fehler
        DialogFehler(*f)
    EndSelect
    DialogOffen = #False
    SignalSemaphore(*a\Sem)
  Wend
EndProcedure

; --- Einzelaktionen im Hauptthread -----------------------------------------------------------------------------------
Procedure AktionNeuerOrdner()
  Protected name.s, ziel.s
  DialogOffen = #True
  name = DialogName("Neuer Ordner", "Neuer Ordnername:", "Neuer Ordner")
  DialogOffen = #False
  If name = "" : ProcedureReturn : EndIf
  ziel = PfadVerbinden(Seite(Aktiv)\Pfad, name)
  If SysMkdir(ziel, $1ED) <> 0
    DialogOffen = #True : DialogWahl("Nicht angelegt", "„" + name + "“: " + SysFehlerText(SysErrno()), "OK") : DialogOffen = #False
    ProcedureReturn
  EndIf
  Gehe(Aktiv, Seite(Aktiv)\Pfad, name)
EndProcedure

Procedure AktionNeueDatei()
  Protected name.s, ziel.s, fd
  DialogOffen = #True
  name = DialogName("Neue Datei", "Neuer Dateiname:", "Neue Datei.txt", #True)
  DialogOffen = #False
  If name = "" : ProcedureReturn : EndIf
  ziel = PfadVerbinden(Seite(Aktiv)\Pfad, name)
  fd = SysAnlegenExklusiv(ziel, $1A4)              ; nie überschreiben
  If fd < 0
    DialogOffen = #True : DialogWahl("Nicht angelegt", "„" + name + "“: " + SysFehlerText(SysErrno()), "OK") : DialogOffen = #False
    ProcedureReturn
  EndIf
  SysClose(fd)
  Gehe(Aktiv, Seite(Aktiv)\Pfad, name)
EndProcedure

Procedure AktionUmbenennen()
  Protected *l.Liste = @Seite(Aktiv), alt.s, neu.s, e, zwischen.s
  If *l\Cursor < 0 Or *l\Cursor >= *l\Anzahl Or *l\Zeile(*l\Cursor)\Typ = #Typ_Hoch : ProcedureReturn : EndIf
  alt = *l\Zeile(*l\Cursor)\Name
  DialogOffen = #True
  neu = DialogName("Umbenennen", "Neuer Name:", alt, Bool(*l\Zeile(*l\Cursor)\Typ <> #Typ_Ordner))
  DialogOffen = #False
  If neu = "" Or neu = alt : ProcedureReturn : EndIf
  If LCase(neu) = LCase(alt)
    ; nur Groß/klein: über Zwischennamen (APFS unterscheidet nicht)
    zwischen = PfadVerbinden(*l\Pfad, SysZwischenName())
    e = SysUmbenennenOhneUeberschreiben(PfadVerbinden(*l\Pfad, alt), zwischen)
    If e = 0 : e = SysUmbenennenOhneUeberschreiben(zwischen, PfadVerbinden(*l\Pfad, neu)) : EndIf
    If e <> 0 And FileSize(zwischen) <> -1 : SysRename(zwischen, PfadVerbinden(*l\Pfad, alt)) : EndIf
  Else
    e = SysUmbenennenOhneUeberschreiben(PfadVerbinden(*l\Pfad, alt), PfadVerbinden(*l\Pfad, neu))
  EndIf
  If e
    DialogOffen = #True
    DialogWahl("Nicht umbenannt", "„" + neu + "“: " + SysFehlerText(e) + IIfS(Bool(e = #SYS_EEXIST), #LF$ + "Es wird nichts überschrieben.", ""), "OK")
    DialogOffen = #False
  EndIf
  ; Markierung umziehen
  If FindMapElement(*l\Korb(), PfadVerbinden(*l\Pfad, alt)) And e = 0
    DeleteMapElement(*l\Korb()) : *l\Korb(PfadVerbinden(*l\Pfad, neu)) = 1
  EndIf
  Gehe(Aktiv, *l\Pfad, IIfS(Bool(e = 0), neu, alt))
EndProcedure

Structure InfoZaehlung
  Pfad.s
  *A.Auftrag
EndStructure

Procedure InfoZaehlThread(*z.InfoZaehlung)
  AuftragZaehlen(*z\A, *z\Pfad)
EndProcedure

Procedure AktionInfo()
  Protected *l.Liste = @Seite(Aktiv), p.s, st.SysStat, text.s, th, z.InfoZaehlung, a.Auftrag, rechte.s, i, m
  If *l\Cursor < 0 Or *l\Cursor >= *l\Anzahl : ProcedureReturn : EndIf
  If *l\Zeile(*l\Cursor)\Typ = #Typ_Hoch : p = *l\Pfad : Else : p = ListeVoll(*l, *l\Zeile(*l\Cursor)\Name) : EndIf
  If Not SysInfo(p, @st) : ProcedureReturn : EndIf
  text = "Name: " + PfadName(p) + #LF$ + "Ort: " + PfadEltern(p) + #LF$
  Select SysTyp(@st)
    Case #SYS_S_IFDIR
      text + "Art: Ordner" + #LF$
      z\Pfad = p : z\A = @a
      th = CreateThread(@InfoZaehlThread(), @z)
      If th And WaitThread(th, 2000) = 0
        a\Abbrechen = #True : WaitThread(th)
        text + "Inhalt: mehr als " + Str(a\DateienGesamt) + " Dateien, über " + FmtGroesse(a\BytesGesamt) + " (Zählung nach 2 s beendet)" + #LF$
      Else
        text + "Inhalt: " + Str(a\DateienGesamt) + " Dateien, " + FmtGroesse(a\BytesGesamt) + " (" + DialogBytes(a\BytesGesamt) + ")" + #LF$
      EndIf
    Case #SYS_S_IFLNK
      text + "Art: Verknüpfung (Symlink)" + #LF$ + "Zeigt auf: " + SysLinkZiel(p) + #LF$
    Default
      text + "Art: Datei (" + EtrArt(@*l\Zeile(*l\Cursor)) + ")" + #LF$ + "Größe: " + FmtGroesse(st\Groesse) + " (" + DialogBytes(st\Groesse) + ")" + #LF$
  EndSelect
  text + "Erstellt: " + DialogDatum(SysOrtszeit(st\BSek)) + #LF$ + "Geändert: " + DialogDatum(SysOrtszeit(st\MSek)) + #LF$
  m = st\Mode & $1FF
  For i = 8 To 0 Step -1
    If m & (1 << i)
      rechte + Mid("rwx", 3 - (i % 3), 1)
    Else
      rechte + "-"
    EndIf
  Next
  text + "Rechte: " + rechte
  DialogOffen = #True
  DialogWahl("Info", text, "OK", "", "", "", 300)
  DialogOffen = #False
EndProcedure

Procedure AktionEditor()
  Protected *l.Liste = @Seite(Aktiv), p.s, name.s = "Neuer Text.txt", fd
  If *l\Cursor >= 0 And *l\Cursor < *l\Anzahl And *l\Zeile(*l\Cursor)\Typ = #Typ_Datei
    p = ListeVoll(*l, *l\Zeile(*l\Cursor)\Name)
  Else
    If FileSize(PfadVerbinden(*l\Pfad, name)) <> -1 : name = AuftragFreierName(*l\Pfad, name) : EndIf
    p = PfadVerbinden(*l\Pfad, name)
    fd = SysAnlegenExklusiv(p, $1A4)
    If fd < 0
      DialogOffen = #True : DialogWahl("Kein neuer Text", SysFehlerText(SysErrno()), "OK") : DialogOffen = #False
      ProcedureReturn
    EndIf
    SysClose(fd)
    Gehe(Aktiv, *l\Pfad, name)
  EndIf
  RunProgram("/usr/bin/open", "-t " + Chr(34) + p + Chr(34), "")
EndProcedure

Procedure AktionPacken()
  Protected NewList q.s(), name.s, stufe, *a.Auftrag
  If AktionAuswahl(q()) = 0 : ProcedureReturn : EndIf
  FirstElement(q())
  name = IIfS(Bool(ListSize(q()) = 1), PfadName(q()), "Archiv") + ".zip"
  DialogOffen = #True
  name = DialogPacken(name, Seite(1 - Aktiv)\Pfad, @stufe)
  DialogOffen = #False
  If name = "" : ProcedureReturn : EndIf
  *a = AuftragNeu(#Art_Packen, Seite(1 - Aktiv)\Pfad, q())
  *a\ZielName = name
  *a\Stufe = stufe
  ClearMap(Seite(Aktiv)\Korb())
  AuftraegePlanen()
EndProcedure

Procedure AktionAuspacken()
  Protected *l.Liste = @Seite(Aktiv), p.s, NewList q.s()
  If *l\Cursor < 0 Or *l\Cursor >= *l\Anzahl Or *l\Zeile(*l\Cursor)\Typ <> #Typ_Datei : ProcedureReturn : EndIf
  p = ListeVoll(*l, *l\Zeile(*l\Cursor)\Name)
  If AuftragArchivPlugin(p) = 0
    DialogOffen = #True
    DialogWahl("Auspacken", "„" + PfadName(p) + "“ ist kein bekanntes Archiv." + #LF$ + "Unterstützt: ZIP, 7z, TAR (.gz/.bz2/.xz), RAR (mit 7zz).", "OK")
    DialogOffen = #False
    ProcedureReturn
  EndIf
  AddElement(q()) : q() = p
  AuftragNeu(#Art_Auspacken, Seite(1 - Aktiv)\Pfad, q())       ; wie Original: in den Ordner der anderen Seite
  AuftraegePlanen()
EndProcedure

; Ein Auftrag ist fertig: nächste starten, bei Ruhe Listen neu einlesen, Probleme zeigen
Procedure MeldungZeigen(text.s, ms.i = 4000)
  Meldung = text : MeldungBis = ElapsedMilliseconds() + ms
  AddWindowTimer(#Fenster, 3, ms)
EndProcedure

Declare KontextLetzteMerken(*a.Auftrag)
Procedure AktionAuftragFertig(*a.Auftrag)
  KontextLetzteMerken(*a)
  If *a\KopiertStattVerschoben : MeldungZeigen("Anderes Laufwerk: kopiert statt verschoben.") : EndIf
  AuftraegePlanen()
  AktionTitel()
  AuftraegeFuellen()
  If *a\Status = #St_Fehler : AuftraegeFensterOeffnen() : EndIf
  If AuftraegeAktiv() = 0
    Aktualisieren(0) : Aktualisieren(1)
    FreiStarten(Seite(Aktiv)\Pfad)
    If NachAbschlussSchliessen : Beenden = #True : EndIf
  EndIf
EndProcedure

; Beenden mit laufenden Aufträgen. Rückgabe #True = jetzt beenden.
Procedure.i AktionBeendenErlaubt()
  Protected n = AuftraegeAktiv(), w, *a.Auftrag, ende.q
  If n = 0 : ProcedureReturn #True : EndIf
  DialogOffen = #True
  w = DialogWahl("Aufträge laufen noch", Str(n) + " Auftrag/Aufträge laufen oder warten." + #LF$ + #LF$ + "Abbrechen hält an einem sicheren Punkt an: Fertige Dateien bleiben, die halbe Datei wird entfernt, ihre Quelle bleibt.", "Weiterarbeiten", "Nach Abschluss schließen", "Abbrechen und schließen")
  DialogOffen = #False
  Select w
    Case 2 : NachAbschlussSchliessen = #True : ProcedureReturn #False
    Case 3
      LockMutex(AuftragMutex)
      ForEach AuftragListe()
        *a = AuftragListe() : *a\Abbrechen = #True
        If *a\Status = #St_Wartet : *a\Status = #St_Abgebrochen : EndIf
      Next
      UnlockMutex(AuftragMutex)
      ; warten, bis alle Threads an einem sicheren Punkt angehalten haben (Fragen beantworten sie selbst mit Abbruch)
      ende = ElapsedMilliseconds() + 30000
      While AuftraegeAktiv() > 0 And ElapsedMilliseconds() < ende
        WindowEvent() : Delay(20)
        LockMutex(AuftragMutex)
        ForEach AuftragListe()
          *a = AuftragListe()
          If *a\Status = #St_Laeuft And *a\Thread And Not IsThread(*a\Thread) : *a\Status = #St_Abgebrochen : EndIf
        Next
        UnlockMutex(AuftragMutex)
      Wend
      ProcedureReturn #True
  EndSelect
  ProcedureReturn #False
EndProcedure
