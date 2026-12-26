; tasten.pbi – F-Tasten für die Dateiaktionen, Rückfrage beim Löschen per Taste, Übersicht aller Tasten (Claude, 24.12.2026)
; Die Aktionen selbst stehen in aktionen.pbi; die Tasten kommen als Menüpunkte (#MP_…) an.
EnableExplicit

Global TasteZuletzt.i, TasteUm.q

; #True = der Menüpunkt gilt gerade nicht (die Meldung steht schon da). Auf dem Mac gelten Menütasten in jedem Fenster der App,
; und eine gehaltene Taste meldet sich immer wieder: Beides darf nichts kopieren oder löschen.
Procedure.i TastenSperre(m.i, jetzt.q)
  Protected gehalten
  Select m
    Case #MP_Umbenennen, #MP_Bearbeiten, #MP_Kopieren, #MP_Verschieben, #MP_NeuerOrdner, #MP_Papierkorb, #MP_Rueckgaengig
      gehalten = Bool(TasteZuletzt = m And jetzt - TasteUm < 700) : TasteZuletzt = m : TasteUm = jetzt
      If gehalten : ProcedureReturn #True : EndIf
      If GetActiveWindow() >= 0 And GetActiveWindow() <> #Fenster : MeldungZeigen("Das gilt den Dateifenstern. Klicke zuerst ins Hauptfenster.") : AktionTitel() : ProcedureReturn #True : EndIf
      If VsAlle() : MeldungZeigen("Erst die Ansicht schließen (Leertaste).") : AktionTitel() : ProcedureReturn #True : EndIf
  EndSelect
  ProcedureReturn #False
EndProcedure

; Eine Taste ist schnell aus Versehen gedrückt; der Knopf mit der Maus fragt wie bisher nicht.
Procedure TasteLoeschen()
  Protected NewList q.s(), text.s, ja
  If ArcSperre(Seite(Aktiv)\Pfad) Or AktionAuswahl(q()) = 0 : ProcedureReturn : EndIf
  FirstElement(q())
  text = IIfS(Bool(ListSize(q()) = 1), "„" + PfadName(q()) + "“", Str(ListSize(q())) + " markierte Einträge") + " in den Papierkorb legen?"
  DialogOffen = #True
  ja = Bool(DialogWahl("Löschen", text, "In den Papierkorb", "Abbrechen") = 1)
  DialogOffen = #False
  If ja : AktionAuftrag(#Art_Papierkorb) : EndIf
  TasteUm = ElapsedMilliseconds()
EndProcedure

Procedure TasteBearbeiten()
  Protected *l.Liste = @Seite(Aktiv)
  If *l\Cursor < 0 Or *l\Cursor >= *l\Anzahl : ProcedureReturn : EndIf
  If *l\Zeile(*l\Cursor)\Typ <> #Typ_Datei : MeldungZeigen("Zum Bearbeiten eine Datei wählen, keinen Ordner.") : AktionTitel() : ProcedureReturn : EndIf
  AktionEditor()
EndProcedure

; Als Markdown: So lässt sich die Übersicht vergrößern und drucken wie jede andere Seite.
Procedure.s TastenText()
  Protected t.s, cmd.s = "Strg", loesch.s = "`F8` oder `Entf`"
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS : cmd = "Cmd" : loesch = "`F8` oder `Cmd` + `⌫`" : CompilerEndIf
  t = "# Alle Tasten" + #LF$ + #LF$
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    t + "Auf Apple-Tastaturen die F-Tasten zusammen mit **fn** drücken." + #LF$ + #LF$
  CompilerEndIf
  t + "## Dateien" + #LF$ + #LF$ + "| Taste | Was sie tut |" + #LF$ + "|---|---|" + #LF$
  t + "| `F2` | Umbenennen |" + #LF$ + "| `F3` oder Leertaste | Ansehen |" + #LF$ + "| `F4` | Im Texteditor bearbeiten |" + #LF$
  t + "| `F5` | Ins andere Fenster kopieren |" + #LF$ + "| `F6` | Ins andere Fenster verschieben |" + #LF$ + "| `F7` | Neuer Ordner |" + #LF$
  t + "| " + loesch + " | In den Papierkorb, mit Rückfrage |" + #LF$ + "| `" + cmd + "` + `Z` | Zuletzt Gelöschtes oder Verschobenes zurück |" + #LF$ + #LF$
  t + "## In der Liste" + #LF$ + #LF$ + "| Taste | Was sie tut |" + #LF$ + "|---|---|" + #LF$
  t + "| Buchstaben tippen | Springt zur Datei, die so anfängt |" + #LF$ + "| `↑` `↓` `Bild↑` `Bild↓` | Zeile wählen |" + #LF$ + "| `Pos1` `Ende` | Ganz nach oben, ganz nach unten |" + #LF$
  t + "| `Enter` | Öffnen |" + #LF$ + "| `⌫` | Einen Ordner höher |" + #LF$ + "| `Tab` | Anderes Fenster |" + #LF$ + "| Umschalt + Klick | Markieren (die angewählte Datei zählt mit) |" + #LF$ + #LF$
  t + "## In der Ansicht" + #LF$ + #LF$ + "| Taste | Was sie tut |" + #LF$ + "|---|---|" + #LF$
  t + "| `↑` `↓` | Vorige, nächste Datei |" + #LF$ + "| `←` `→` | Seite im PDF, voriges und nächstes Bild, im Film 10 Sekunden |" + #LF$ + "| `+` `−` `0` | Größer, kleiner, normal |" + #LF$ + "| `F11` oder Doppelklick aufs Bild | Vollbild, `Esc` verlässt es |" + #LF$ + "| Leertaste | Schließen; bei Videos und Musik Start und Pause |" + #LF$ + "| `Esc` | Schließen |" + #LF$ + #LF$
  t + "## Überall" + #LF$ + #LF$ + "| Taste | Was sie tut |" + #LF$ + "|---|---|" + #LF$
  t + "| `F1` | Diese Übersicht |" + #LF$ + "| `" + cmd + "` + `F` | Suchen |" + #LF$ + "| `" + cmd + "` + `L` | Pfad eingeben |" + #LF$ + "| `" + cmd + "` + `O` | Datei ansehen |" + #LF$
  t + "| `" + cmd + "` + `S` | Speichern: Kopie aus der Ansicht, Brief |" + #LF$ + "| `" + cmd + "` + `P` | Drucken |" + #LF$
  ProcedureReturn t
EndProcedure

Procedure TastenZeigen()
  Protected p.s = GetPathPart(CacheDatei) + "Alle Tasten.md", f
  If Not VsOffen() Or VsPfad <> p Or Not VsFest
    f = CreateFile(#PB_Any, p, #PB_UTF8)
    If f = 0 : MeldungZeigen("Die Übersicht ließ sich nicht anlegen.") : AktionTitel() : ProcedureReturn : EndIf
    WriteString(f, TastenText()) : CloseFile(f)
    If Not VsOffen() : VsOeffnen(#False) : EndIf
    ClearList(VsVerlauf()) : VsDateiZeigen(p)
  Else
    VsSchliessen()                                         ; F1 noch einmal: wieder zu
  EndIf
EndProcedure

; F1 bis F8 im Hauptfenster. PureBasic fängt sie auf dem Mac ab, bevor ein Gadget sie sieht: Solange das Terminal die Tasten hat, ruhen sie.
Procedure FKuerzel(an.i)
  Static ist = #False
  Protected i, taste
  If Bool(an <> 0) = ist : ProcedureReturn : EndIf
  ist = Bool(an <> 0)
  For i = 1 To 7
    taste = Val(StringField(Str(#PB_Shortcut_F1) + "|" + Str(#PB_Shortcut_F2) + "|" + Str(#PB_Shortcut_F4) + "|" + Str(#PB_Shortcut_F5) + "|" + Str(#PB_Shortcut_F6) + "|" + Str(#PB_Shortcut_F7) + "|" + Str(#PB_Shortcut_F8), i, "|"))
    If ist : AddKeyboardShortcut(#Fenster, taste, Val(StringField(Str(#MP_Tasten) + "|" + Str(#MP_Umbenennen) + "|" + Str(#MP_Bearbeiten) + "|" + Str(#MP_Kopieren) + "|" + Str(#MP_Verschieben) + "|" + Str(#MP_NeuerOrdner) + "|" + Str(#MP_Papierkorb), i, "|")))
    Else : RemoveKeyboardShortcut(#Fenster, taste) : EndIf
  Next
EndProcedure
