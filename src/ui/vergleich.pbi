; ui/vergleich.pbi – Fenster „Ordner vergleichen“ (Claude, 22.12.2026). Gelesen wird in kern/vergleich.pbi (Thread), hier nur angezeigt.
; Von = aktives Fenster, Nach = das andere. Nichts geschieht ohne Haken und den Knopf „Angleichen“; drüben Neueres ist nie anhakbar.
EnableExplicit

Enumeration VgGadgets 900
  #VF_Von
  #VF_Nach
  #VF_Tauschen
  #VF_Inhalt
  #VF_Gruppe
  #VF_AlleAn
  #VF_AlleAus
  #VF_Liste
  #VF_NurB
  #VF_NurBText
  #VF_Bilanz
  #VF_Gleich
EndEnumeration
#VF_Max = 3000                       ; so viele Zeilen zeigt die Liste; Haken für „alle“ gelten auch für den Rest

Global VgStart.i                     ; Selbsttest: Zahl der angelegten Aufträge

Procedure.s VgStandText(*p.VglPaar)
  Select *p\Art
    Case #Vg_Fehlt : ProcedureReturn "fehlt drüben"
    Case #Vg_Neuer : ProcedureReturn "hier neuer"
    Case #Vg_Aelter : ProcedureReturn "drüben neuer"
    Case #Vg_Anders : ProcedureReturn *p\Grund
    Case #Vg_NurB : ProcedureReturn "nur drüben"
  EndSelect
  ProcedureReturn "ausgelassen: " + *p\Grund
EndProcedure

Procedure.s VgTatText(*p.VglPaar)
  Select *p\Tat
    Case #Vt_Kopieren : ProcedureReturn "wird kopiert"
    Case #Vt_Ersetzen : ProcedureReturn "wird ersetzt"
    Case #Vt_Zurueck : ProcedureReturn "wird hierher kopiert"
    Case #Vt_Papierkorb : ProcedureReturn "in den Papierkorb"
  EndSelect
  ProcedureReturn "bleibt"
EndProcedure

Procedure.i VgFarbe(*p.VglPaar)
  Select *p\Art
    Case #Vg_Fehlt : ProcedureReturn Farbe\Erfolg
    Case #Vg_Neuer : ProcedureReturn Farbe\Akzent
    Case #Vg_Aelter, #Vg_Anders : ProcedureReturn Farbe\Gefahr
    Case #Vg_NurB : ProcedureReturn Farbe\Ordner
  EndSelect
  ProcedureReturn Farbe\TextGedimmt
EndProcedure

Procedure.s VgSeiteText(*s.VglSeite)
  If *s\Name = "" : ProcedureReturn "–" : EndIf
  If *s\Typ = #SYS_S_IFDIR : ProcedureReturn "Ordner, " + Str(*s\Zahl) + IIfS(Bool(*s\Zahl = 1), " Datei, ", " Dateien, ") + FmtGroesse(*s\Groesse) : EndIf
  If *s\Typ = #SYS_S_IFLNK : ProcedureReturn "Link" : EndIf
  ProcedureReturn FmtGroesse(*s\Groesse) + " · " + FmtDatum(SysOrtszeit(*s\Sek), Date())
EndProcedure

Procedure.i VgPasst(*p.VglPaar, gruppe.i) : ProcedureReturn Bool(gruppe = 0 Or *p\Art = gruppe - 1) : EndProcedure

; Haken einer Zeile setzen; nurB = was mit „nur drüben“ geschehen soll. #False = hier ist kein Haken möglich
Procedure.i VgHaken(*p.VglPaar, an.i, nurB.i)
  Protected tat = #Vt_Nichts
  If an
    Select *p\Art
      Case #Vg_Fehlt : tat = #Vt_Kopieren
      Case #Vg_Neuer, #Vg_Anders : tat = #Vt_Ersetzen
      Case #Vg_NurB : tat = IIfI(Bool(nurB = 2), #Vt_Papierkorb, #Vt_Zurueck)
      Default : *p\Tat = #Vt_Nichts : ProcedureReturn #False
    EndSelect
  EndIf
  *p\Tat = tat
  ProcedureReturn #True
EndProcedure

; „34 kopieren, 12 ersetzen, 2 in den Papierkorb – zusammen 2,1 GB“
Procedure.s VgBilanz(*v.Vergleich, *korb.Integer, *anzahl.Integer)
  Protected Dim n.i(4), bytes.q, t.s, i, was.s
  ForEach *v\P()
    n(*v\P()\Tat) + 1
    If *v\P()\Tat = #Vt_Zurueck : bytes + *v\P()\B\Groesse : ElseIf *v\P()\Tat = #Vt_Kopieren Or *v\P()\Tat = #Vt_Ersetzen : bytes + *v\P()\A\Groesse : EndIf
  Next
  *korb\i = n(#Vt_Papierkorb) : *anzahl\i = n(1) + n(2) + n(3) + n(4)
  For i = 1 To 4
    If n(i) = 0 : Continue : EndIf
    was = StringField("kopieren|ersetzen (alte Fassung in den Papierkorb)|hierher kopieren|drüben in den Papierkorb", i, "|")
    If t <> "" : t + ", " : EndIf
    t + Str(n(i)) + " " + was
  Next
  If t = "" : ProcedureReturn "Nichts angehakt." : EndIf
  ProcedureReturn t + " – zusammen " + FmtGroesse(bytes) + "."
EndProcedure

Procedure VgGruppenFuellen(*v.Vergleich, wahl.i)
  Protected Dim n.i(#Vg_Gleich), i, alle
  ForEach *v\P() : n(*v\P()\Art) + 1 : alle + 1 : Next
  ClearGadgetItems(#VF_Gruppe)
  AddGadgetItem(#VF_Gruppe, -1, "Alle Unterschiede (" + Str(alle) + ")")
  For i = 0 To #Vg_Unklar : AddGadgetItem(#VF_Gruppe, -1, StringField("Fehlt drüben|Hier neuer|Drüben neuer|Gleiche Zeit, trotzdem anders|Nur drüben|Ausgelassen", i + 1, "|") + " (" + Str(n(i)) + ")") : Next
  SetGadgetState(#VF_Gruppe, wahl)
EndProcedure

Procedure.i VgStarten(a.s, b.s, inhalt.i)
  Protected *v.Vergleich = VglNeu(a, b, inhalt)
  *v\Thread = CreateThread(@VglThread(), *v)
  If *v\Thread = 0 : VglThread(*v) : EndIf                   ; kein Thread zu bekommen: dann eben hier
  ProcedureReturn *v
EndProcedure

; Langer Pfad: Anfang und Ende zeigen, der ganze steht im Tooltip
Procedure VgPfadZeigen(g.i, davor.s, pfad.s)
  Protected t.s = PfadAnzeige(pfad, GetHomeDirectory())
  If Len(t) > 92 : t = Left(t, 34) + "…" + Right(t, 57) : EndIf
  SetGadgetText(g, davor + t) : GadgetToolTip(g, pfad)
EndProcedure

Procedure.i VgFenster(a.s, b.s)                            ; Rückgabe: angelegter Auftrag oder 0
  Protected *v.Vergleich, g, breite = 920, i, n, k, *p.VglPaar, *auftrag, liest = #True, fuellen, bilanz, gruppe, korb, anzahl, t.s, an, x
  Protected Dim zeile.i(#VF_Max)
  *v = VgStarten(a, b, #False)
  DialogOeffnen("Ordner vergleichen", breite, 620)
  TextGadget(#VF_Von, 16, 14, breite - 200, 20, "") : TextGadget(#VF_Nach, 16, 36, breite - 200, 20, "")
  ButtonGadget(#VF_Tauschen, breite - 176, 18, 160, 28, "Richtung tauschen")
  ComboBoxGadget(#VF_Gruppe, 16, 68, 260, 28)
  ButtonGadget(#VF_AlleAn, 288, 68, 100, 28, "Alle an") : ButtonGadget(#VF_AlleAus, 394, 68, 100, 28, "Alle aus")
  CheckBoxGadget(#VF_Inhalt, 512, 71, breite - 528, 22, "Inhalt genau vergleichen (dauert länger)")
  GadgetToolTip(#VF_Inhalt, EinstUmbruch("Ohne Haken zählen Größe und Datum. Mit Haken werden Dateien gleicher Größe Byte für Byte verglichen."))
  ListIconGadget(#VF_Liste, 16, 106, breite - 32, 380, "Name", 286, #PB_ListIcon_CheckBoxes | #PB_ListIcon_FullRowSelect)
  AddGadgetColumn(#VF_Liste, 1, "Stand", 140) : AddGadgetColumn(#VF_Liste, 2, "Hier", 150) : AddGadgetColumn(#VF_Liste, 3, "Drüben", 150) : AddGadgetColumn(#VF_Liste, 4, "Danach", 140)
  TextGadget(#VF_NurBText, 16, 502, 190, 20, "Was es nur drüben gibt:") : ComboBoxGadget(#VF_NurB, 206, 498, 260, 28)
  AddGadgetItem(#VF_NurB, -1, "Nicht anfassen") : AddGadgetItem(#VF_NurB, -1, "Hierher kopieren") : AddGadgetItem(#VF_NurB, -1, "Drüben in den Papierkorb") : SetGadgetState(#VF_NurB, 0)
  TextGadget(#VF_Gleich, 480, 502, breite - 496, 20, "", #PB_Text_Right)
  TextGadget(#VF_Bilanz, 16, 538, breite - 32, 34, "")
  ButtonGadget(#D_Abbrechen, breite - 256, 580, 110, 28, "Schließen") : ButtonGadget(#D_Ok, breite - 136, 580, 120, 28, "Angleichen", #PB_Button_Default)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Escape, 2)   ; Return löst hier absichtlich nichts aus
  AddWindowTimer(#D_Fenster, 1, 150)
  i = 1
  Repeat
    If i                                                    ; Kopf und Sperren
      i = 0
      VgPfadZeigen(#VF_Von, "Von (hier):  ", *v\A) : VgPfadZeigen(#VF_Nach, "Nach (drüben):  ", *v\B)
      For k = #VF_Tauschen To #VF_NurB : If k <> #VF_Inhalt : DisableGadget(k, liest) : EndIf : Next
      DisableGadget(#D_Ok, #True)
    EndIf
    If liest And VglIstFertig(*v)
      liest = #False : i = 1 : fuellen = #True : gruppe = 0 : VgGruppenFuellen(*v, 0) : SetGadgetState(#VF_NurB, 0)
      SetGadgetText(#VF_Gleich, Str(*v\Gleich) + IIfS(Bool(*v\Gleich = 1), " Datei ist gleich", " Dateien sind gleich")) : Continue
    ElseIf liest
      LockMutex(*v\Mutex) : t = *v\Aktuell : UnlockMutex(*v\Mutex)
      SetGadgetText(#VF_Bilanz, "Vergleiche … " + Str(*v\Gesehen) + " Einträge · " + Right(t, 90))
    EndIf
    If fuellen
      fuellen = #False : bilanz = #True : n = 0 : ClearGadgetItems(#VF_Liste)
      ForEach *v\P()
        If Not VgPasst(@*v\P(), gruppe) : Continue : EndIf
        If n >= #VF_Max : Break : EndIf
        *p = @*v\P() : zeile(n) = *p
        AddGadgetItem(#VF_Liste, -1, *p\Rel + IIfS(Bool(*p\A\Typ = #SYS_S_IFDIR Or *p\B\Typ = #SYS_S_IFDIR), "/", "") + #LF$ + VgStandText(*p) + #LF$ + VgSeiteText(@*p\A) + #LF$ + VgSeiteText(@*p\B) + #LF$ + VgTatText(*p))
        If *p\Tat : SetGadgetItemState(#VF_Liste, n, #PB_ListIcon_Checked) : EndIf
        SetGadgetItemColor(#VF_Liste, n, #PB_Gadget_FrontColor, VgFarbe(*p), 1)
        n + 1
      Next
    EndIf
    If bilanz
      bilanz = #False : t = VgBilanz(*v, @korb, @anzahl)
      If ListSize(*v\P()) = 0 : t = IIfS(*v\Inhalt, "Beide Ordner sind gleich, auch im Inhalt.", "Beide Ordner sind gleich (nach Größe und Datum).") : EndIf
      If n >= #VF_Max : t + " Die Liste zeigt die ersten " + Str(#VF_Max) + " Einträge, „Alle an/aus“ gilt auch für die übrigen." : EndIf
      SetGadgetText(#VF_Bilanz, t) : DisableGadget(#D_Ok, Bool(anzahl = 0))
    EndIf
    g = DialogWarten()
    Select g
      Case -1, #D_Abbrechen : Break
      Case #VF_Inhalt                                       ; neu lesen
        If Bool(GetGadgetState(#VF_Inhalt) <> 0) <> *v\Inhalt
          a = *v\A : b = *v\B : VglFrei(*v)
          *v = VgStarten(a, b, Bool(GetGadgetState(#VF_Inhalt) <> 0))
          liest = #True : i = 1 : n = 0 : ClearGadgetItems(#VF_Liste) : ClearGadgetItems(#VF_Gruppe) : SetGadgetText(#VF_Gleich, "")
        EndIf
      Case #VF_Tauschen
        If Not liest : VglTauschen(*v) : SetGadgetState(#VF_NurB, 0) : gruppe = 0 : VgGruppenFuellen(*v, 0) : fuellen = #True : i = 1 : EndIf
      Case #VF_Gruppe
        If Not liest And GetGadgetState(#VF_Gruppe) >= 0 And GetGadgetState(#VF_Gruppe) <> gruppe : gruppe = GetGadgetState(#VF_Gruppe) : fuellen = #True : EndIf
      Case #VF_NurB
        If Not liest
          ForEach *v\P() : If *v\P()\Art = #Vg_NurB : VgHaken(@*v\P(), Bool(GetGadgetState(#VF_NurB) > 0), GetGadgetState(#VF_NurB)) : EndIf : Next
          fuellen = #True
        EndIf
      Case #VF_AlleAn, #VF_AlleAus
        If Not liest
          ForEach *v\P()
            If VgPasst(@*v\P(), gruppe) And (g = #VF_AlleAus Or *v\P()\Art <> #Vg_NurB Or GetGadgetState(#VF_NurB) > 0) : VgHaken(@*v\P(), Bool(g = #VF_AlleAn), GetGadgetState(#VF_NurB)) : EndIf
          Next
          fuellen = #True
        EndIf
      Case #VF_Liste, #D_Ok
        If liest : Continue : EndIf
        For k = 0 To n - 1                                  ; Haken einsammeln
          *p = zeile(k) : an = Bool(GetGadgetItemState(#VF_Liste, k) & #PB_ListIcon_Checked)
          If an = Bool(*p\Tat <> 0) : Continue : EndIf
          If an And *p\Art = #Vg_NurB And GetGadgetState(#VF_NurB) = 0 : x = 1 : Else : x = GetGadgetState(#VF_NurB) : EndIf      ; ohne Vorgabe das Harmlose: herkopieren
          If Not VgHaken(*p, an, x) : SetGadgetItemState(#VF_Liste, k, 0) : EndIf
          SetGadgetItemText(#VF_Liste, k, VgTatText(*p), 4) : bilanz = #True
        Next
        If g = #D_Ok
          t = VgBilanz(*v, @korb, @anzahl) : If anzahl = 0 : Continue : EndIf
          If korb And Not Selbsttest
            If MessageRequester("Ordner angleichen", Str(korb) + IIfS(Bool(korb = 1), " Eintrag, den", " Einträge, die") + " es nur drüben gibt, " + IIfS(Bool(korb = 1), "kommt", "kommen") + " dort in den Papierkorb:" + #LF$ + PfadAnzeige(*v\B, GetHomeDirectory()) + #LF$ + #LF$ + "So angleichen?", #PB_MessageRequester_YesNo) <> #PB_MessageRequester_Yes : Continue : EndIf
          EndIf
          *auftrag = VglAuftrag(*v) : Break
        EndIf
    EndSelect
  ForEver
  RemoveWindowTimer(#D_Fenster, 1) : DialogSchliessen()
  VglFrei(*v)
  ProcedureReturn *auftrag
EndProcedure

Procedure AktionVergleichen()
  Protected z, grund.s, *a
  If ZielFragen(#MP_Vergleichen, "Vergleichen mit ", Aktiv) : ProcedureReturn : EndIf
  z = ZielSeite(Aktiv)
  If ArcIst(Seite(Aktiv)\Pfad) Or ArcIst(Seite(z)\Pfad) : grund = "Archive lassen sich nicht vergleichen. Bitte erst auspacken." : Else : grund = VglHindernis(Seite(Aktiv)\Pfad, Seite(z)\Pfad) : EndIf
  If grund <> "" : MeldungZeigen(grund, 6000) : AktionTitel() : ProcedureReturn : EndIf
  DialogOffen = #True : *a = VgFenster(PfadNormal(Seite(Aktiv)\Pfad), PfadNormal(Seite(z)\Pfad)) : DialogOffen = #False
  If *a : VgStart + 1 : AuftraegeStarten() : EndIf
EndProcedure
