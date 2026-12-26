; dialog_probe.pb – Probe für thema.pbi + einstellungen_dialog.pbi (Claude, 20.12.2026)
; Öffnet ein unsichtbares Hauptfenster und lässt den Einstellungsdialog per Timer bedienen:
;  1) nach 1 s PostEvent(#PB_Event_CloseWindow) = Abbrechen → Rückgabe #False, *e unverändert
;  2) Eingaben setzen, Kompakt/Komfort-Ausschluss prüfen, „Speichern“ → #True, Felder in *e, Rest unberührt
;  3) Altwerte (Thema „hell“, unbekannter Wert, Schriftgröße 17, Seitenleiste 9) → richtige Vorbelegung
;  4) Farbtabellen aller Schemata als Text ausgeben (Vergleich mit appearance.py geschieht außerhalb)
; Aufruf: pb run tests/dialog_probe.pb   (Rückgabe 0 = alles ok)
; Zum Ansehen: SIMPLINC_PB_PROBE_HALTEN=<Sekunden> [SIMPLINC_PB_PROBE_REITER=0..8] [SIMPLINC_PB_PROBE_THEMA=dracula]
EnableExplicit

XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/eintraege.pbi"
XIncludeFile "../src/kern/anordnung.pbi"
XIncludeFile "../src/kern/verknuepfung.pbi"
XIncludeFile "../src/kern/einstellungen.pbi"
XIncludeFile "../src/kern/webseiten.pbi"
XIncludeFile "../src/kern/menueordnung.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/kern/leser.pbi"
XIncludeFile "../src/kern/cache.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/auftraege.pbi"
XIncludeFile "../src/kern/vorschau.pbi"
XIncludeFile "../src/kern/film.pbi"
XIncludeFile "../src/kern/html.pbi"
XIncludeFile "../src/kern/stl.pbi"
XIncludeFile "../src/kern/starten.pbi"
XIncludeFile "../src/kern/ki.pbi"
XIncludeFile "../src/kern/terminalwahl.pbi"
XIncludeFile "../src/plattform/mac.pbi"
XIncludeFile "../src/plattform/webansicht.pbi"
XIncludeFile "../src/ui/thema.pbi"
XIncludeFile "../src/ui/symbole.pbi"
XIncludeFile "../src/ui/knoepfe.pbi"
XIncludeFile "../src/ui/dialoge.pbi"
XIncludeFile "../src/ui/reiter.pbi"
XIncludeFile "../src/ui/einstellungen_dialog.pbi"

#Haupt = 1
Global Phase.i, Tick.i, Fehler.i, Halten.i, Reiter.i
Global LiveAufrufe.i, LiveLetztesThema.s
Global E.Einstellungen

Procedure LiveTest(*neu.Einstellungen)
  LiveAufrufe + 1
  LiveLetztesThema = *neu\Thema
  EinstDialogUebernehmen(*neu, @E)
EndProcedure

Procedure Pruefe(ok.i, text.s)
  If ok
    PrintN("ok   " + text)
  Else
    PrintN("FEHL " + text)
    Fehler + 1
  EndIf
EndProcedure

Procedure.i Gruppe(id.i, daten.i)
  Protected i
  For i = 0 To CountGadgetItems(id) - 1
    If GetGadgetItemData(id, i) = daten : ProcedureReturn i : EndIf
  Next
  ProcedureReturn -1
EndProcedure

Procedure.s EinstKoSchluessel(i.i)
  If SelectElement(EinstKo(), i) : ProcedureReturn EinstKo()\Schluessel : EndIf
  ProcedureReturn ""
EndProcedure

Procedure Neben(ev.i)
  Protected i, f.s
  If ev <> #PB_Event_Timer : ProcedureReturn : EndIf
  Tick + 1
  Select Phase
    Case 1                                        ; Live-Vorschau + Schließen mit ungespeicherten Änderungen: erst Weiter bearbeiten, dann Verwerfen
      Select Tick
        Case 2
          SetGadgetState(#EI_Thema, 5) : PostEvent(#PB_Event_Gadget, #D_Fenster, #EI_Thema)
        Case 3
          Pruefe(Bool(LiveAufrufe = 1 And LiveLetztesThema = "dracula"), "Live-Vorschau sofort bei Thema-Wechsel ausgelöst (dracula)")
          SetGadgetState(#EI_Mittelsteg, 0) : PostEvent(#PB_Event_Gadget, #D_Fenster, #EI_Mittelsteg)
          SetGadgetText(#EI_Editor, "/x/y")
        Case 4
          Pruefe(Bool(LiveAufrufe = 2 And E\ZeigeMittelsteg = #False), "Live-Vorschau sofort bei Mittelsteg-Wechsel ausgelöst")
          PostEvent(#PB_Event_CloseWindow, #D_Fenster, 0)
        Case 5
          Pruefe(Bool(IsWindow(#EI_FrageFenster) <> 0), "Schließen mit Änderungen öffnet Rückfrage-Fenster")
          PostEvent(#PB_Event_Gadget, #EI_FrageFenster, #EI_FrageWeiter)
        Case 6
          Pruefe(Bool(IsWindow(#EI_FrageFenster) = 0 And IsWindow(#D_Fenster) <> 0), "Weiter bearbeiten schließt Rückfrage, lässt Einstellungen offen")
          PostEvent(#PB_Event_CloseWindow, #D_Fenster, 0)
        Case 7
          If IsWindow(#EI_FrageFenster)
            PostEvent(#PB_Event_Gadget, #EI_FrageFenster, #EI_FrageVerwerfen)
          EndIf
      EndSelect
    Case 2                                        ; Speichern
      Select Tick
        Case 1
          Pruefe(Bool(GetGadgetState(#EI_Abstand) = 2 And CountGadgetItems(#EI_Abstand) = 3), "Start: Zeilenabstand komfortabel")
          Pruefe(Bool(GetGadgetState(#EI_SystemSchrift) = 1 And IsGadget(#EI_SchriftName)), "Start: Systemschrift an")
          Pruefe(Bool(CountGadgetItems(#EI_SchriftName) = 1), "Systemschrift an → Schriften erst bei Bedarf laden (1 Platzhalter)")
          Pruefe(Bool(CountGadgetItems(#EI_Thema) = 6 And GetGadgetItemText(#EI_Thema, 4) = "Tokyo Night – tiefes Nachtblau"), "Farbschema-Liste: 6 Einträge, Text wörtlich")
        Case 2
          SetGadgetState(#EI_HoehenAnpassen, 1) : PostEvent(#PB_Event_Gadget, #D_Fenster, #EI_HoehenAnpassen)
        Case 3
          SetGadgetState(#EI_HoehenHand, 0) : SetGadgetState(#EI_VorschauOrt, 2) : SetGadgetState(#EI_Deutlich, 0) : SetGadgetState(#EI_EchteSymbole, 0) : SetGadgetState(#EI_ArchivOrdner, 0) : SetGadgetState(#EI_Doppelklick, 0) : SetGadgetState(#EI_Film, 0) : SetGadgetState(#EI_Html, 0) : SetGadgetState(#EI_Modell, 0) : SetGadgetState(#EI_Git, 0) : SetGadgetState(#EI_OrdnerGroessen, 1)
          SetGadgetState(#EI_Abstand, 0) : PostEvent(#PB_Event_Gadget, #D_Fenster, #EI_Abstand)
        Case 4
          Pruefe(Bool(CountGadgetItems(#EI_Reiter) = 9 And GetGadgetItemText(#EI_Reiter, 1) = "Fenster" And GetGadgetItemText(#EI_Reiter, #EinstReiterInternet) = "Internet" And GetGadgetItemText(#EI_Reiter, 7) = "Programme" And GetGadgetItemText(#EI_Reiter, #EinstReiterKontext) = "Rechtsklick"), "neun Reiter")
          Pruefe(Bool(CountGadgetItems(#EI_KoListe) = ListSize(EinstKo()) And GetGadgetItemText(#EI_KoListe, 0) = "Öffnen" And GetGadgetItemState(#EI_KoListe, 0) & #PB_ListIcon_Checked), "Rechtsklick-Menü vorbelegt (" + Str(CountGadgetItems(#EI_KoListe)) + " Zeilen, alle an)")
          Protected rf.AnoRahmen, treffer
          For i = 0 To 8 : RlFeld(i, @rf) : treffer + Bool(RlTreffer(rf\X + rf\B / 2, rf\Y + rf\H / 2) = i And rf\X >= 0 And rf\X + rf\B <= GadgetWidth(#EI_Kopf) And rf\Y + rf\H <= GadgetHeight(#EI_Kopf)) : Next
          Pruefe(Bool(Rl\Anzahl = 9 And treffer = 9 And RlTreffer(rf\X + rf\B + 20, rf\Y + 5) = -1 And RlTreffer(1, 1) = -1), "Reiterleiste: jedes der neun Felder ist mit der Maus zu treffen, daneben nichts")
          Pruefe(Bool(RlFuellung() > 0.2 And RlFuellung() < 0.92), "kein Reitername abgeschnitten (breitester füllt " + Str(RlFuellung() * 100) + " % seines Feldes)")
          Pruefe(Bool(GadgetY(#EI_Reiter) >= GadgetY(#EI_Kopf) + GadgetHeight(#EI_Kopf) And GetGadgetAttribute(#EI_Reiter, #PB_Panel_ItemHeight) >= GadgetHeight(#EI_Reiter) - 12), "Seiten liegen unter der Leiste, die Leiste des Systems ist weg")
          EinstReiterZeigen(8) : Pruefe(Bool(Rl\Wahl = 8 And GetGadgetState(#EI_Reiter) = 8), "Leiste und Seite wechseln zusammen") : EinstReiterZeigen(0)
        Case 5
          ; Systemschrift abhaken → lädt erst jetzt alle Systemschriften nach
          SetGadgetState(#EI_Thema, 3)                                   ; gruvbox
          PostEvent(#PB_Event_Gadget, #D_Fenster, #EI_Thema)
          SetGadgetState(#EI_SystemSchrift, 0) : PostEvent(#PB_Event_Gadget, #D_Fenster, #EI_SystemSchrift)
        Case 6
          Pruefe(Bool(CountGadgetItems(#EI_SchriftName) > 5), "Schriftliste bei Bedarf nachgeladen (" + Str(CountGadgetItems(#EI_SchriftName)) + " Familien)")
          For i = 0 To CountGadgetItems(#EI_SchriftName) - 1
            If GetGadgetItemText(#EI_SchriftName, i) = "Menlo" : SetGadgetState(#EI_SchriftName, i) : EndIf
          Next
          SetGadgetState(#EI_SchriftGroesse, Gruppe(#EI_SchriftGroesse, 14))
          SetGadgetState(#EI_OrdnerFett, 0) : SetGadgetState(#EI_DateienFett, 1)
          SetGadgetState(#EI_Hervorheben, 0)
          SetGadgetState(#EI_Anzahl, 2) : SetGadgetState(#EI_Untereinander, 1) : SetGadgetState(#EI_Mittelsteg, 0)
          SetGadgetState(#EI_Knoepfe, 0) : SetGadgetState(#EI_Pfadzeilen, 2) : SetGadgetState(#EI_PfadTitel, 1)
          SetGadgetState(#EI_Spaltenkoepfe, 0) : SetGadgetState(#EI_Art, 0) : SetGadgetState(#EI_Groesse, 0) : SetGadgetState(#EI_Datum, 0)
          SetGadgetState(#EI_Fusszeilen, 0) : SetGadgetState(#EI_Frei, 1)
          SetGadgetState(#EI_FilterFeld, 0) : SetGadgetState(#EI_Leiste, 1) : SetGadgetState(#EI_LeisteSchrift, Gruppe(#EI_LeisteSchrift, 18)) : SetGadgetState(#EI_Filter, 1)
          SetGadgetState(#EI_UwKnopf, 0) : SetGadgetState(#EI_LastAnzeige, 1) : SetGadgetState(#EI_Werkzeuge, 0)
          SetGadgetState(#EI_Schonend, 1) : SetGadgetState(#EI_Ablegen, 1) : SetGadgetState(#EI_Protokoll, 1)
          SetGadgetText(#EI_Editor, "  /Applications/Zed.app  ")
          SetGadgetText(#EI_Absender, "Erika Muster" + #LF$ + "Weg 1" + #LF$ + "12345 Ort" + #LF$) : SetGadgetText(#EI_BriefOrdner, "/tmp/briefe")
          SetGadgetState(#EI_TermTerminal, #True) : SetGadgetText(#EI_ArgsCodex, " --a ") : SetGadgetText(#EI_ArgsClaude, "--verbose  ") : SetGadgetText(#EI_ArgsPi, " --p ") : SetGadgetState(#EI_KiDateien, 0)
          Protected gut.s, ohne.s, falsch.s
          SetGadgetText(#EI_Web2Name, "Nur ein Name") : ohne = EinstSeitenFehler() : SetGadgetText(#EI_Web2Name, "")
          SetGadgetText(#EI_Web2Adresse, "file:///etc/hosts") : falsch = EinstSeitenFehler() : SetGadgetText(#EI_Web2Adresse, "")
          SetGadgetText(#EI_Web1Adresse, " tagesschau.de ") : SetGadgetText(#EI_Web3Name, " Wetter ") : SetGadgetText(#EI_Web3Adresse, "http://wetter.example/x") : SetGadgetState(#EI_WebFenster, 1) : SetGadgetState(#EI_WebCookies, 1) : gut = EinstSeitenFehler()
          Pruefe(Bool(gut = "" And FindString(ohne, "Seite 2") And FindString(falsch, "file:///etc/hosts")), "Internetseiten: fehlende und falsche Adressen werden gemeldet")
          SetGadgetItemState(#EI_KoListe, 3, 0)                           ; Bearbeiten weg
          SetGadgetState(#EI_KoListe, 1) : EinstKoKnopf(#EI_KoHoch)       ; Vorschau nach oben
          Pruefe(Bool(GetGadgetItemText(#EI_KoListe, 0) = "Vorschau" And GetGadgetState(#EI_KoListe) = 0 And GetGadgetItemState(#EI_KoListe, 3) & #PB_ListIcon_Checked = 0), "nach oben: Zeile wandert, Auswahl und Haken bleiben")
          EinstKoKnopf(#EI_KoStrich)
          Pruefe(Bool(MoIstStrich(EinstKoSchluessel(1)) And GetGadgetState(#EI_KoListe) = 1), "Trennstrich unter die gewählte Zeile")
          SetGadgetState(#EI_HoehenAnpassen, 1)
          E\FensterB = 777                                                ; Hauptprogramm ändert *e, während der Dialog offen ist
        Case 7
          PostEvent(#PB_Event_Gadget, #D_Fenster, #EI_Speichern)
      EndSelect
    Case 3                                        ; Vorbelegung aus Altwerten
      Select Tick
        Case 1
          Pruefe(Bool(GetGadgetState(#EI_Thema) = 1), "Altwert Thema „hell“ → Eintrag „Hell“")
          Pruefe(Bool(GetGadgetItemText(#EI_SchriftGroesse, GetGadgetState(#EI_SchriftGroesse)) = "17 pt"), "Schriftgröße 17 (nicht in der Liste) wird einsortiert und gewählt")
          Pruefe(Bool(GetGadgetItemText(#EI_SchriftGroesse, 0) = "Systemgröße" And GetGadgetItemText(#EI_SchriftGroesse, 7) = "16 pt" And GetGadgetItemText(#EI_SchriftGroesse, 8) = "17 pt" And GetGadgetItemText(#EI_SchriftGroesse, 9) = "18 pt" And CountGadgetItems(#EI_SchriftGroesse) = 12), "…aufsteigend zwischen 16 und 18, 12 Einträge")
          Pruefe(Bool(GetGadgetItemText(#EI_LeisteSchrift, 0) = "Wie Programmschrift" And GetGadgetItemText(#EI_LeisteSchrift, GetGadgetState(#EI_LeisteSchrift)) = "9 pt" And GetGadgetItemText(#EI_LeisteSchrift, 1) = "9 pt"), "Seitenleiste 9 pt einsortiert, Eintrag 0 = Wie Programmschrift")
          Pruefe(Bool(GetGadgetState(#EI_SystemSchrift) = 0 And GetGadgetText(#EI_SchriftName) = "Menlo" And GetGadgetAttribute(#EI_Reiter, #PB_Panel_ItemWidth) > 0), "Schriftart Menlo vorbelegt, Systemschrift aus")
          Pruefe(Bool(GetGadgetState(#EI_Abstand) = 0), "gespeichert Kompakt+Bequem → Kompakt gewählt")
          Pruefe(Bool(GetGadgetState(#EI_Anzahl) = 1 And GetGadgetState(#EI_Frei) = 0 And GetGadgetState(#EI_Filter) = 0 And GetGadgetState(#EI_Knoepfe) = 1), "ungültige Werte → Standard (2 Fenster, Titelleiste, folder, Groß)")
        Case 2
          PostEvent(#PB_Event_CloseWindow, #D_Fenster, 0)
      EndSelect
    Case 4                                        ; Vorbelegung: unbekanntes Thema → erster Eintrag; Fenstergröße
      If Tick = 1
        Pruefe(Bool(GetGadgetState(#EI_Thema) = 0), "unbekanntes Thema → „System“ (erster Eintrag)")
        Pruefe(Bool(GetGadgetState(#EI_Anzahl) = 0 And GetGadgetState(#EI_Frei) = 1 And GetGadgetState(#EI_Filter) = 1 And GetGadgetState(#EI_Knoepfe) = 0), "gespeichert 1 Fenster / sidebar / leave / small")
        Pruefe(Bool(GetGadgetState(#EI_SchriftGroesse) = 0), "Schriftgröße 99 → Systemgröße")
      EndIf
      If Tick >= 2 : PostEvent(#PB_Event_CloseWindow, #D_Fenster, 0) : EndIf
    Case 9                                        ; Ansehen
      If Tick = 1 : EinstReiterZeigen(Reiter) : EndIf
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        If GetEnvironmentVariable("SIMPLINC_PB_PROBE_FOTO") <> "" And Tick % 2 = 0 And Tick <= 18
          MacFensterFoto(#D_Fenster, GetEnvironmentVariable("SIMPLINC_PB_PROBE_FOTO") + "-" + Str(Tick / 2 - 1) + ".png")
          If Tick / 2 < CountGadgetItems(#EI_Reiter) : EinstReiterZeigen(Tick / 2) : EndIf
        EndIf
      CompilerEndIf
      If Tick >= Halten * 4 : PostEvent(#PB_Event_CloseWindow, #D_Fenster, 0) : EndIf
  EndSelect
EndProcedure

Procedure FarbenAusgeben()
  Protected f.Farben, i, n.s
  For i = 0 To 6
    Select i
      Case 0 : n = "light"
      Case 1 : n = "dark"
      Case 2 : n = "gruvbox"
      Case 3 : n = "tokyo-night"
      Case 4 : n = "dracula"
      Case 5 : n = "hell"
      Case 6 : n = "dunkel"
    EndSelect
    ThemaVorschauFarben(n, @f)
    PrintN("FARBEN " + n + " " + Hex(f\Fenster, #PB_Long) + " " + Hex(f\Flaeche, #PB_Long) + " " + Hex(f\Wechsel, #PB_Long) + " " + Hex(f\Feld, #PB_Long) + " " + Hex(f\Linie, #PB_Long) + " " + Hex(f\Text, #PB_Long) + " " + Hex(f\Datei, #PB_Long) + " " + Hex(f\Ordner, #PB_Long) + " " + Hex(f\TextGedimmt, #PB_Long) + " " + Hex(f\Akzent, #PB_Long) + " " + Hex(f\Cursor, #PB_Long) + " " + Hex(f\Hover, #PB_Long) + " " + Hex(f\Gefahr, #PB_Long) + " " + Hex(f\Erfolg, #PB_Long) + " " + Hex(f\KopfAktiv, #PB_Long) + " " + Hex(f\ListeInaktiv, #PB_Long) + " " + Hex(f\WechselInaktiv, #PB_Long) + " " + Hex(f\Gitter, #PB_Long) + " " + Hex(f\Trenner, #PB_Long) + " " + Hex(f\Info, #PB_Long) + " " + Hex(f\Funktion, #PB_Long))
  Next
EndProcedure

Procedure Einstellen(thema.s)
  EinstStandard(@E)
  E\Thema = thema
  E\PfadLinks = "/tmp/links"
EndProcedure

Define ok.i, vorher.Einstellungen, t.s
OpenConsole()
If OpenWindow(#Haupt, 0, 0, 300, 200, "Probe", #PB_Window_Invisible) = 0
  PrintN("FEHL Hauptfenster") : End 1
EndIf
DialogHaupt = #Haupt
DialogNebenbei = @Neben()
AddWindowTimer(#Haupt, 1, 250)
Halten = Val(GetEnvironmentVariable("SIMPLINC_PB_PROBE_HALTEN"))
Reiter = Val(GetEnvironmentVariable("SIMPLINC_PB_PROBE_REITER"))

If Halten > 0
  Einstellen(GetEnvironmentVariable("SIMPLINC_PB_PROBE_THEMA"))
  If E\Thema = "" : E\Thema = "system" : EndIf
  ThemaAppDarstellung(E\Thema) : ThemaSetzen(E\Thema)
  Phase = 9 : Tick = 0
  ok = EinstDialog(@E)
  End 0
EndIf

; 1) Live-Vorschau + Abbrechen/Verwerfen mit Rückfrage
Einstellen("hell") : E\Bequem = #True
LiveAufrufe = 0 : LiveLetztesThema = ""
EinstLiveHandler = @LiveTest()
Phase = 1 : Tick = 0
CopyStructure(@E, @vorher, Einstellungen)
ok = EinstDialog(@E)
EinstLiveHandler = 0
Pruefe(Bool(ok = #False), "Verwerfen über Rückfrage liefert #False")
Pruefe(Bool(E\Thema = vorher\Thema And E\ZeigeMittelsteg = vorher\ZeigeMittelsteg And E\Editor = vorher\Editor), "Verwerfen stellt *e wieder her")
Pruefe(Bool(LiveLetztesThema = vorher\Thema), "Verwerfen setzt auch Live-Vorschau auf Ausgangszustand zurück")
Pruefe(Bool(IsWindow(#D_Fenster) = 0 And IsWindow(#EI_FrageFenster) = 0 And IsWindow(#Haupt) <> 0), "Dialoge geschlossen, Hauptfenster da")

; 2) Speichern
Einstellen("system") : E\Bequem = #True
E\FensterX = 12 : E\FensterH = 555 : E\SortLinksSpalte = 2
AddElement(E\FilterVerlauf()) : E\FilterVerlauf() = "abc"
Phase = 2 : Tick = 0
ok = EinstDialog(@E)
Pruefe(Bool(ok = #True), "Speichern liefert #True")
Pruefe(Bool(E\Thema = "gruvbox"), "Thema → gruvbox (Original-Schlüssel)")
Pruefe(Bool(E\SchriftName = "Menlo" And E\SchriftGroesse = 14), "Schrift Menlo / 14")
Pruefe(Bool(E\OrdnerFett = #False And E\DateienFett = #True And E\OrdnerHervorheben = #False), "fett/hervorheben")
Pruefe(Bool(E\Kompakt = #True And E\Bequem = #False), "Kompakt an, Komfortabel aus")
Pruefe(Bool(E\FensterAnzahl = 3 And E\AutoAnordnung = 0 And E\ZeigeMittelsteg = #False And E\KnopfGroesse = "small"), "Anordnung 3 Fenster / untereinander aus / Mittelsteg aus / small")
Pruefe(Bool(E\ZeigePfadzeilen = #False And E\PfadBeiDrei = #False And E\HoehenHandHalten = #False), "Pfadzeile nie, Höhe von Hand nicht halten")
Pruefe(Bool(E\ZeigePfadzeilen = #False And E\PfadImTitel = #True And E\ZeigeSpaltenkoepfe = #False And E\ZeigeFusszeilen = #False And E\FreiAnzeige = "sidebar"), "Kopf-/Fußzeilen")
Pruefe(Bool(E\ZeigeArt = #False And E\ZeigeGroesse = #False And E\ZeigeDatum = #False), "Spalten Art/Größe/Datum aus")
Pruefe(Bool(E\ZeigeSeitenleiste = #True And E\SeitenleisteSchrift = 18 And E\FilterModus = "leave" And Not E\FilterFeld), "Seitenleiste an / 18 pt / leave / Filterfeld aus")
Pruefe(Bool(E\Schonend And E\AufOrdnerAblegen And E\Fehlerprotokoll And E\HoehenAnpassen), "Programme/Entwickler-Schalter")
Pruefe(Bool(E\Editor = "/Applications/Zed.app" And E\ArgsCodex = "--a" And E\ArgsClaude = "--verbose" And E\ArgsAgy = "" And E\ArgsPi = "--p" And E\KiDateien = #False), "Editor/Agent-Parameter ohne Randleerzeichen")
Pruefe(Bool(E\Absender = "Erika Muster" + #LF$ + "Weg 1" + #LF$ + "12345 Ort" And E\BriefOrdner = "/tmp/briefe"), "Absender (mehrzeilig) und Briefordner gespeichert")
FirstElement(E\Webseiten()) : Define webEins.s = E\Webseiten()\Name + "|" + E\Webseiten()\Adresse : NextElement(E\Webseiten())
Pruefe(Bool(ListSize(E\Webseiten()) = 2 And webEins = "|https://tagesschau.de/" And E\Webseiten()\Name = "Wetter" And E\Webseiten()\Adresse = "http://wetter.example/x" And E\InternetFenster And E\InternetCookies), "Internetseiten gespeichert, Adresse ergänzt, leere Zeile fällt weg")
Pruefe(Bool(E\LastAnzeige = #True And E\Werkzeuge = #False), "Ampel an, Werkzeuge aus gespeichert")
FirstElement(E\KontextAus()) : FirstElement(E\KontextFolge()) : webEins = E\KontextFolge() : NextElement(E\KontextFolge())
Pruefe(Bool(ListSize(E\KontextAus()) = 1 And E\KontextAus() = "bearbeiten" And webEins = "vorschau" And MoIstStrich(E\KontextFolge())), "Rechtsklick-Menü gespeichert: Reihenfolge, Strich, ausgeblendeter Punkt")
Pruefe(Bool(E\ArchivWieOrdner = #False And E\DoppelklickZeigen = #False And E\FilmInNC = #False And E\HtmlInNC = #False And E\ModellInNC = #False), "Archive wie Ordner, Doppelklick, Videos, HTML und 3D-Modelle in NC ausgeschaltet gespeichert")
Pruefe(Bool(E\GitAnzeige = #False And E\OrdnerGroessen), "Git-Anzeige aus, Ordnergrößen an gespeichert")
Pruefe(Bool(E\EchteSymbole = #False), "echte Symbole ausgeschaltet gespeichert")
Pruefe(Bool(E\FensterDeutlich = #False), "Fenster abheben ausgeschaltet gespeichert")
Pruefe(Bool(E\VorschauFenster = 2), "Vorschau an der Stelle eines Dateifensters gespeichert")
Pruefe(Bool(E\Terminal = "terminal" And Not E\TerminalInnen), "Terminal des Systems gewählt")
Pruefe(Bool(E\FensterB = 777 And E\PfadLinks = "/tmp/links" And E\FensterX = 12 And E\FensterH = 555 And E\SortLinksSpalte = 2 And ListSize(E\FilterVerlauf()) = 1), "Felder außerhalb des Dialogs unberührt (auch während des Dialogs geänderte)")

; 3) Altwerte
Einstellen("hell") : E\SchriftName = "Menlo" : E\SchriftGroesse = 17 : E\SeitenleisteSchrift = 9
E\Kompakt = #True : E\Bequem = #True
E\FensterAnzahl = 7 : E\FreiAnzeige = "quatsch" : E\FilterModus = "x" : E\KnopfGroesse = "mittel"
Phase = 3 : Tick = 0
ok = EinstDialog(@E)
Pruefe(Bool(ok = #False), "Phase 3 geschlossen = #False")

; 3b) unbekanntes Thema, Außergewöhnliches
Einstellen("blabla") : E\SchriftGroesse = 99 : E\FensterAnzahl = 1 : E\FreiAnzeige = "sidebar" : E\FilterModus = "leave" : E\KnopfGroesse = "small"
Phase = 4 : Tick = 0
ok = EinstDialog(@E)

; 3c) Fenster deutlich abheben: Kopfzeilen lesbar (WCAG 4,5:1), Zwischenraum hebt sich in jedem Schema stärker ab
Procedure.d Hell(f.i)
  Protected i, c, k.d, sum.d
  For i = 0 To 2
    c = (f >> (8 * i)) & $FF : k = c / 255.0
    If k <= 0.03928 : k / 12.92 : Else : k = Pow((k + 0.055) / 1.055, 2.4) : EndIf
    Select i : Case 0 : sum + 0.2126 * k : Case 1 : sum + 0.7152 * k : Case 2 : sum + 0.0722 * k : EndSelect
  Next
  ProcedureReturn sum
EndProcedure
Procedure.d Kontrast(a.i, b.i)
  Protected x.d = Hell(a), y.d = Hell(b)
  If x < y : Swap x, y : EndIf
  ProcedureReturn (x + 0.05) / (y + 0.05)
EndProcedure
Define rfa.ReiterFarben, kn.Knopf, kz, kf, kr, ki, knMin.d
Define wzMin.d, kMin2.d, ab.Farben, vorAb.Farben, schema.s, si, kMin.d
For si = 1 To 5
  schema = StringField("light|dark|gruvbox|tokyo-night|dracula", si, "|")
  ThemaVorschauFarben(schema, @vorAb) : ThemaVorschauFarben(schema, @ab) : ThemaAbheben(@ab, Bool(schema <> "light"))
  kMin = Kontrast(ab\BandAktiv, ab\BandAktivText)
  If Kontrast(ab\BandAktiv, ab\BandAktivPfad) < kMin : kMin = Kontrast(ab\BandAktiv, ab\BandAktivPfad) : EndIf
  If Kontrast(ab\BandInaktiv, ab\BandInaktivText) < kMin : kMin = Kontrast(ab\BandInaktiv, ab\BandInaktivText) : EndIf
  If Kontrast(ab\BandInaktiv, ab\BandInaktivPfad) < kMin : kMin = Kontrast(ab\BandInaktiv, ab\BandInaktivPfad) : EndIf
  For kz = 0 To 3                                         ; Knopf: Ruhe, Hover, gedrückt, betont – mit und ohne Abheben
    kn\Hover = Bool(kz = 1 Or kz = 2) : kn\Unten = Bool(kz = 2) : kn\Betont = Bool(kz = 3)
    KnopfFarben(@ab, @kn, @kf, @kr, @ki) : If kz = 0 : knMin = 99 : EndIf
    If Kontrast(kf, ki) < knMin : knMin = Kontrast(kf, ki) : EndIf
    KnopfFarben(@vorAb, @kn, @kf, @kr, @ki)
    If Kontrast(kf, ki) < knMin : knMin = Kontrast(kf, ki) : EndIf
  Next
  RlFarben(@ab, @rfa) : kMin2 = MinD(MinD(Kontrast(rfa\Text, rfa\Feld), Kontrast(rfa\Text, rfa\Hover)), Kontrast(rfa\WahlText, rfa\Wahl))
  Pruefe(Bool(kMin2 >= 4.5 And Kontrast(rfa\Wahl, rfa\Feld) >= 1.3), "Reiterleiste lesbar in " + schema + " (kleinster Kontrast " + StrD(kMin2, 2) + "), gewählter Reiter hebt sich ab (" + StrD(Kontrast(rfa\Wahl, rfa\Feld), 2) + ")")
  ThemaWerkzeuge(@ab) : ThemaWerkzeuge(@vorAb)
  wzMin = Kontrast(ab\Text, ab\WerkzeugKopf)
  If Kontrast(ab\Text, ab\Werkzeug) < wzMin : wzMin = Kontrast(ab\Text, ab\Werkzeug) : EndIf
  If Kontrast(ab\WerkzeugGruppe, ab\Werkzeug) < wzMin : wzMin = Kontrast(ab\WerkzeugGruppe, ab\Werkzeug) : EndIf
  Pruefe(Bool(wzMin >= 4.5), "Werkzeugleiste lesbar in " + schema + " (kleinster Kontrast " + StrD(wzMin, 2) + ", gedimmt " + StrD(Kontrast(ab\TextGedimmt, ab\Werkzeug), 2) + ")")
  Pruefe(Bool(Kontrast(ab\Werkzeug, ab\Leiste) > 1.06 And Kontrast(ab\WerkzeugKopf, ab\Leiste) > 1.2), "und hebt sich von den Ordnern ab: Fläche " + StrD(Kontrast(ab\Werkzeug, ab\Leiste), 2) + ", Kopf " + StrD(Kontrast(ab\WerkzeugKopf, ab\Leiste), 2))
  kn\Werkzeug = #True : kn\Hover = #False : kn\Unten = #False : kn\Betont = #False : KnopfFarben(@ab, @kn, @kf, @kr, @ki) : kMin2 = Kontrast(kf, ki) : wzMin = Kontrast(kf, ab\Fenster)
  kn\Hover = #True : KnopfFarben(@ab, @kn, @kf, @kr, @ki) : kMin2 = MinD(kMin2, Kontrast(kf, ki)) : kn\Werkzeug = #False
  Pruefe(Bool(kMin2 >= 4.5 And wzMin >= 1.3), "Knopf „Werkzeuge“ fällt auf in " + schema + ": Schrift " + StrD(kMin2, 2) + ", Fläche gegen Fenster " + StrD(wzMin, 2))
  Pruefe(Bool(knMin >= 4.5), "Knöpfe lesbar in " + schema + " (kleinster Kontrast " + StrD(knMin, 2) + ")")
  Pruefe(Bool(kMin >= 4.5), "Kopfzeilen lesbar in " + schema + " (kleinster Kontrast " + StrD(kMin, 2) + ")")
  Pruefe(Bool(Kontrast(ab\Fenster, ab\ListeInaktiv) > Kontrast(vorAb\Fenster, vorAb\ListeInaktiv) + 0.08), "Zwischenraum in " + schema + ": " + StrD(Kontrast(vorAb\Fenster, vorAb\ListeInaktiv), 2) + " → " + StrD(Kontrast(ab\Fenster, ab\ListeInaktiv), 2))
Next

; 4) ThemaVorschauFarben ändert die globale Farbe nicht, ThemaSetzen schon; Altwerte hell/dunkel
Define vf.Farben
ThemaSetzen("dracula")
ThemaVorschauFarben("light", @vf)
Pruefe(Bool(Farbe\Fenster = RGB($21, $22, $2C) And vf\Fenster = RGB($EE, $F1, $F5) And ThemaDunkel = #True), "Vorschau-Farben lassen die globale Farbe (dracula) unberührt")
ThemaSetzen("hell")
Pruefe(Bool(Farbe\Fenster = RGB($EE, $F1, $F5) And ThemaDunkel = #False), "ThemaSetzen hell = light")
ThemaSetzen("dunkel")
Pruefe(Bool(Farbe\Fenster = RGB($14, $18, $20) And ThemaDunkel = #True), "ThemaSetzen dunkel = dark")
ThemaSetzen("tokyo-night")
Pruefe(Bool(Farbe\Akzent = RGB($7A, $A2, $F7) And Farbe\MarkiertText = RGB($1A, $12, $06) And Farbe\MarkiertRGBA = RGBA(245, 158, 11, 215)), "tokyo-night Akzent, Markierung fest (Text #1a1206, RGBA 245,158,11,215)")
ThemaSetzen("system")

FarbenAusgeben()
PrintN(IIfS(Bool(Fehler = 0), "ALLES OK", "FEHLER: " + Str(Fehler)))
End IIfI(Bool(Fehler = 0), 0, 1)
