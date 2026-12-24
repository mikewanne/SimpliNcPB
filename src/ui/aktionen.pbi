; aktionen.pbi – Stufe 2: Knöpfe, Auftragsfenster, Fortschritt im Titel, Fragen der Aufträge (Claude, 20.12.2026)
; Wird im Hauptprogramm nach den Navigationsprozeduren eingebunden (nutzt Seite(), Aktiv, Einst, Gehe …).
EnableExplicit

#Fenster_Auftraege = 2
Enumeration AuftragsGadgets 600
  #G_ACanvas
  #G_ANacheinander
  #G_AErledigteWeg
  #G_ASchliessen
EndEnumeration

Structure AuftragKnopf
  X.i
  Y.i
  B.i
  H.i
  *Auftrag.Auftrag
EndStructure

Global NewList FragenOffen.i()     ; *Auftrag mit offener Frage (Dialog nacheinander)
Global DialogOffen.i
Global NachAbschlussSchliessen.i, NachAbschlussAb.q   ; … nur, wenn seit diesem Zeitpunkt alles ohne Probleme lief
Global KorbGefragt.i                                 ; Selbsttest: so oft hätte KorbErlaubt() gefragt
; Nach dem Kopieren/Verschieben: Cursor auf die erste angekommene Datei (Original H-13), sobald kein Auftrag mehr läuft
Global Dim AnkunftName.s(2), Dim AnkunftOrdner.s(2)
Global NewMap AnkunftVorher.s()           ; Auftrag → Cursorzeile des aktiven Fensters beim Einreihen
Global NewMap AnkunftUnklar.i()           ; Auftrag → Konfliktfrage gestellt, der Name am Ziel kann anders sein
Global Meldung.s, MeldungBis.q      ; kurze Meldung im Titel (Original: Statuszeile)
Global MeldungKnopf.s               ; Knopf dazu, nur in der Fußzeile
Global AuftragFensterAusgeblendet.i
Global AuftragAufUm.q, AuftragZuUm.q                          ; wann das Auftragsfenster aufging / durch einen Klick daneben zuging
Global AuftragBleibt.i                                        ; wegen Problemen von selbst aufgegangen: bleibt, bis man es schließt
Global AuftragScrollY.i, AuftragGesamtH.i, AuftragCanvasS.d = 1.0
Global AuftragLetzteZielH.i
Global NewList AuftragKartenKnopf.AuftragKnopf()
Global *AuftragHover.Auftrag
Global AuftragLetztesZeichnen.q
Global TitelPilleHover.i, TitelFertigBis.q, TitelPilleLetztes.q
Declare AuftraegeStarten(zeigDialog.i = #True)
Declare AuftraegeFuellen(sofort.i = #False)
Declare AuftraegeFensterGroesse()
Declare AuftraegeFensterOeffnen(aktivieren.i = #True)
Declare AuftraegeFensterSchliessen()
Declare TitelPilleZeichnen(sofort.i = #False)
Declare AktionStopp(*nur.Auftrag = 0)

Declare MeldungZeigen(text.s, ms.i = 4000, knopf.s = "")
Declare AktionTitel()
; Markierte Einträge, die gerade nicht zu sehen sind (anderer Ordner, Filter), nie stillschweigend mitnehmen. #True = weiter
Procedure.i KorbErlaubt(*l.Liste)
  Protected text.s, n, gesamt = MapSize(*l\Korb()), i, ja, NewMap sichtbar.i(), NewList fehlt.s()
  If gesamt = 0 Or gesamt = ListeKorbSichtbar(*l) : ProcedureReturn #True : EndIf
  For i = 0 To *l\Anzahl - 1 : sichtbar(ListeEintragPfad(*l, @*l\Zeile(i))) = #True : Next
  ForEach *l\Korb()
    If FindMapElement(sichtbar(), MapKey(*l\Korb())) = 0 : AddElement(fehlt()) : fehlt() = MapKey(*l\Korb()) : EndIf
  Next
  n = ListSize(fehlt()) : SortList(fehlt(), #PB_Sort_Ascending | #PB_Sort_NoCase)
  text = Str(n) + " von " + Str(gesamt) + " markierten Einträgen " + IIfS(Bool(n = 1), "ist", "sind") + " gerade nicht zu sehen (anderer Ordner oder Filter):" + #LF$
  ForEach fehlt()
    If ListIndex(fehlt()) = 15 : text + #LF$ + "… und " + Str(n - 15) + " weitere" : Break : EndIf
    text + #LF$ + "• " + PfadAnzeige(fehlt(), GetHomeDirectory())
  Next
  If Selbsttest : KorbGefragt + 1 : ProcedureReturn #False : EndIf
  DialogOffen = #True
  ja = Bool(DialogWahl("Auch nicht sichtbare Einträge?", text, "Alle verwenden", "Abbrechen", "", "", 320) = 1)
  DialogOffen = #False
  ProcedureReturn ja
EndProcedure

; Auswahl der aktiven Seite: Korb, sonst Cursorzeile. Fragt nach, wenn Korb-Einträge gerade nicht sichtbar sind.
; Rückgabe: Anzahl (0 = nichts/abgebrochen)
Procedure.i AktionAuswahl(List aus.s())
  Protected *l.Liste = @Seite(Aktiv)
  ClearList(aus())
  If MapSize(*l\Korb())
    ForEach *l\Korb() : AddElement(aus()) : aus() = MapKey(*l\Korb()) : Next
    SortList(aus(), #PB_Sort_Ascending | #PB_Sort_NoCase)
    If Not KorbErlaubt(*l) : ClearList(aus()) : ProcedureReturn 0 : EndIf
  ElseIf *l\Cursor >= 0 And *l\Cursor < *l\Anzahl And *l\Zeile(*l\Cursor)\Typ <> #Typ_Hoch
    AddElement(aus()) : aus() = ListeEintragPfad(*l, @*l\Zeile(*l\Cursor))
  EndIf
  SuchePfadeBereinigen(aus())
  ProcedureReturn ListSize(aus())
EndProcedure

; Gibt es etwas zu übertragen? (ohne Rückfragen)
Procedure.i AktionHatAuswahl()
  Protected *l.Liste = @Seite(Aktiv)
  If MapSize(*l\Korb()) : ProcedureReturn #True : EndIf
  ProcedureReturn Bool(*l\Cursor >= 0 And *l\Cursor < *l\Anzahl And *l\Zeile(*l\Cursor)\Typ <> #Typ_Hoch)
EndProcedure

; --- Archive als Ordner: nur ansehen und herauskopieren ---
; #True = pfad liegt in einem Archiv, die Aktion ist dort nicht möglich (Meldung steht)
Procedure.i ArcSperre(pfad.s)
  If Not ArcIst(pfad) : ProcedureReturn #False : EndIf
  MeldungZeigen("Im Archiv geht nur Ansehen und Herauskopieren.") : AktionTitel()
  ProcedureReturn #True
EndProcedure

Procedure.s AnkunftStand()
  If Seite(Aktiv)\Cursor < 0 Or Seite(Aktiv)\Cursor >= Seite(Aktiv)\Anzahl : ProcedureReturn Seite(Aktiv)\Pfad : EndIf
  ProcedureReturn Seite(Aktiv)\Pfad + #LF$ + Seite(Aktiv)\Zeile(Seite(Aktiv)\Cursor)\Name
EndProcedure

; Fertiger Auftrag: Welche Datei soll in welchem Fenster gezeigt werden? Im aktiven Fenster nur, wenn der Cursor dort seit dem
; Einreihen nicht bewegt wurde – sonst arbeitet gerade jemand damit.
Procedure AnkunftMerken(*a.Auftrag)
  Protected i, name.s, id.s = Str(*a\Id), vorher.s, unklar
  If FindMapElement(AnkunftVorher(), id) : vorher = AnkunftVorher() : DeleteMapElement(AnkunftVorher()) : EndIf
  If FindMapElement(AnkunftUnklar(), id) : unklar = #True : DeleteMapElement(AnkunftUnklar()) : EndIf
  If *a\Status <> #St_Fertig Or *a\Uebersprungen Or (*a\Art <> #Art_Kopieren And *a\Art <> #Art_Verschieben And *a\Art <> #Art_AusKorb) : ProcedureReturn : EndIf
  If FirstElement(*a\Rueck()) : name = PfadName(StringField(*a\Rueck(), 1, Chr(9)))          ; wirklicher Name am Ziel
  ElseIf Not unklar : name = PfadName(*a\Quelle1) : EndIf
  If name = "" : ProcedureReturn : EndIf
  For i = 0 To 2
    If AnkunftName(i) <> "" Or Not SeiteSichtbar(i) Or PfadNormal(Seite(i)\Pfad) <> PfadNormal(*a\ZielOrdner) : Continue : EndIf
    If i = Aktiv And AnkunftStand() <> vorher : Continue : EndIf
    AnkunftName(i) = name : AnkunftOrdner(i) = PfadNormal(*a\ZielOrdner)
  Next
EndProcedure

; Legt den Auftrag an. Einträge aus Archiven werden ausgepackt (je Archiv ein Auftrag), alle übrigen laufen wie immer.
; Rückgabe #False: nichts angelegt, die Meldung sagt warum.
Procedure.i AuftragPlanen(art.i, ziel.s, List q.s())
  Protected NewList echt.s(), NewMap archive.i(), a.String, i.String, *a.Auftrag, NewList eins.s()
  ForEach q()
    If ArcTeilen(q(), @a, @i) And i\s <> ""
      If art <> #Art_Kopieren
        MeldungZeigen("Aus einem Archiv lässt sich nur kopieren – " + IIfS(Bool(art = #Art_Papierkorb), "löschen", "verschieben") + " geht dort nicht.", 5000)
        AktionTitel() : ProcedureReturn #False
      EndIf
      archive(a\s) = 0
    Else
      AddElement(echt()) : echt() = q()
    EndIf
  Next
  If art <> #Art_Papierkorb And ArcIst(ziel)
    MeldungZeigen("In ein Archiv lässt sich nichts hineinlegen. Bitte einen normalen Ordner als Ziel öffnen.", 5000)
    AktionTitel() : ProcedureReturn #False
  EndIf
  ForEach archive()
    ClearList(eins()) : AddElement(eins()) : eins() = MapKey(archive())
    *a = AuftragNeu(#Art_Auspacken, ziel, eins())            ; startet erst mit AuftraegePlanen
    ForEach q()
      If ArcTeilen(q(), @a, @i) And a\s = MapKey(archive()) And i\s <> "" : *a\Auswahl(AuftragNfc(i\s)) = 1 : EndIf
    Next
  Next
  If ListSize(echt()) : *a = AuftragNeu(art, ziel, echt()) : AnkunftVorher(Str(*a\Id)) = AnkunftStand() : EndIf
  ProcedureReturn #True
EndProcedure

Procedure AktionAuftrag(art.i)
  Protected NewList q.s(), ziel.s
  If art <> #Art_Papierkorb And AktionHatAuswahl()
    If ZielFragen(IIfI(Bool(art = #Art_Kopieren), #MP_Kopieren, #MP_Verschieben), IIfS(Bool(art = #Art_Kopieren), "Kopieren nach ", "Verschieben nach "), Aktiv) : ProcedureReturn : EndIf
  EndIf
  If AktionAuswahl(q()) = 0 : ProcedureReturn : EndIf
  ziel = Seite(ZielSeite(Aktiv))\Pfad
  If art = #Art_Papierkorb : ziel = Seite(Aktiv)\Pfad : EndIf
  If Not AuftragPlanen(art, ziel, q()) : ProcedureReturn : EndIf
  ClearMap(Seite(Aktiv)\Korb())
  ListeZeichnen(@Seite(Aktiv))
  AuftraegeStarten(Bool(art <> #Art_Papierkorb))
EndProcedure

Procedure.s AktionArtText(art.i)
  Select art
    Case #Art_Kopieren : ProcedureReturn "Kopieren"
    Case #Art_Verschieben : ProcedureReturn "Verschieben"
    Case #Art_Papierkorb : ProcedureReturn "Papierkorb"
    Case #Art_Packen : ProcedureReturn "Packen"
    Case #Art_Auspacken : ProcedureReturn "Auspacken"
    Case #Art_Umwandeln : ProcedureReturn "Umwandeln"
    Case #Art_Abgleich : ProcedureReturn "Angleichen"
    Case #Art_Sichern : ProcedureReturn "Sichern"
    Case #Art_Rueckgaengig : ProcedureReturn "Rückgängig"
    Case #Art_AusKorb : ProcedureReturn "Zurückholen"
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
  If *a\BytesFertig <= 0 Or ms < 1200 Or *a\BytesGesamt <= 0 Or *a\BytesFertig >= *a\BytesGesamt : ProcedureReturn "" : EndIf
  rest = (ms * (*a\BytesGesamt - *a\BytesFertig)) / *a\BytesFertig / 1000
  If rest < 60 : ProcedureReturn "noch " + Str(rest) + " s" : EndIf
  If rest >= 5400 : ProcedureReturn "noch " + Str(rest / 3600) + ":" + RSet(Str((rest / 60) % 60), 2, "0") + " Std." : EndIf
  ProcedureReturn "noch " + Str(rest / 60) + ":" + RSet(Str(rest % 60), 2, "0") + " min"
EndProcedure

Procedure.s AktionTempo(*a.Auftrag)
  Protected ms.q, bps.q
  If *a\Zeit Or *a\Art = #Art_Umwandeln Or *a\Art = #Art_Sichern : ProcedureReturn "" : EndIf
  If *a\Status = #St_Laeuft
    ms = ElapsedMilliseconds() - *a\StartMs
  Else
    ms = *a\EndeMs - *a\StartMs
  EndIf
  If ms < 500 Or *a\BytesFertig <= 0 : ProcedureReturn "" : EndIf
  bps = (*a\BytesFertig * 1000) / ms
  If bps <= 0 : ProcedureReturn "" : EndIf
  ProcedureReturn FmtGroesse(bps) + "/s"
EndProcedure

; „Kopieren 45 % · 120 MB/s · noch 20 s“ oder „3 von 10 · 45 % · noch 12:05 min“
Procedure.s AktionKurztext(*a.Auftrag)
  Protected text.s = AktionArtText(*a\Art), t.s
  If *a\Abbrechen : ProcedureReturn "Wird abgebrochen …" : EndIf
  If SichLaufVon(*a) : text + SichNrText(*a) : EndIf
  If *a\Nummer : text = Str(*a\Nummer) + " von " + Str(*a\DateienGesamt) + " ·" : EndIf
  If *a\BytesGesamt > 0 Or *a\DateienGesamt > 0 : text + " " + Str(AktionProzent(*a)) + " %" : Else : text + " …" : EndIf
  t = AktionTempo(*a) : If t <> "" : text + " · " + t : EndIf
  t = AktionRestzeit(*a) : If t <> "" : text + " · " + t : EndIf
  ProcedureReturn text
EndProcedure

; Klickbare Fortschritts-Pille rechts in der Fenstertitelleiste (Mike 21.12.2026: immer im Hintergrund,
; oben in der Titelleiste sichtbar; Klick öffnet/schließt das Auftragsfenster).
Procedure TitelPilleZeichnen(sofort.i = #False)
  Protected n = 0, wartend = 0, fehler = 0, *a.Auftrag, *erster.Auftrag
  Protected modus = 0, text.s, tempo.s, rest.s, proz = 0, pfeil.s
  Protected S.d = 1.0, b, h, zielB, textB, barB, bg, rand, fg, barF, x, k.String, maxB
  CompilerIf #PB_Compiler_OS <> #PB_OS_MacOS
    ProcedureReturn
  CompilerEndIf
  If Not IsGadget(#G_TitelFortschritt) : ProcedureReturn : EndIf
  If Not sofort And ElapsedMilliseconds() - TitelPilleLetztes < 110 : ProcedureReturn : EndIf
  TitelPilleLetztes = ElapsedMilliseconds()

  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If *a\Status = #St_Laeuft Or *a\Status = #St_Wartet
      n + 1
      If *a\Status = #St_Wartet : wartend + 1 : EndIf
      If *erster = 0 And *a\Status = #St_Laeuft : *erster = *a : EndIf
    ElseIf *a\Status = #St_Fehler
      fehler + 1
    EndIf
  Next
  UnlockMutex(AuftragMutex)

  If n > 0
    modus = 1
    If *erster
      proz = AktionProzent(*erster)
      text = AktionKurztext(*erster)
    Else
      text = "Wartet"
    EndIf
    If wartend > 0
      text + " · +" + Str(wartend)
    ElseIf n > 1
      text + " · " + Str(n) + " Aufträge"
    EndIf
  ElseIf fehler > 0
    modus = 2
    text = "⚠ " + Str(fehler) + IIfS(Bool(fehler = 1), " Auftrag mit Problemen", " Aufträge mit Problemen")
  ElseIf ElapsedMilliseconds() < TitelFertigBis
    modus = 3
    text = "✓ Fertig"
  Else
    MacTitelleisteSichtbar(@MacPille, #False) : LastZeigen() : SichHinweisZeigen()
    ProcedureReturn
  EndIf

  pfeil = IIfS(IsWindow(#Fenster_Auftraege), "▴", "▾")
  ; Benötigte Breite messen
  If StartDrawing(CanvasOutput(#G_TitelFortschritt))
    S = OutputWidth() / MaxD(1, GadgetWidth(#G_TitelFortschritt))
    If S < 1 : S = 1 : EndIf
    DrawingFont(SchriftKlein\Id)
    textB = Int(TextWidth(text + "  " + pfeil) / S)
    StopDrawing()
  EndIf
  barB = IIfI(Bool(modus = 1), 40, 0)
  maxB = ClampI(WindowWidth(#Fenster) - 320, 150, 380)
  zielB = ClampI(textB + barB + 26, 92, maxB)
  MacTitelleisteBreite(@MacPille, #G_TitelFortschritt, zielB)

  If Not StartDrawing(CanvasOutput(#G_TitelFortschritt)) : ProcedureReturn : EndIf
  b = OutputWidth() : h = OutputHeight()
  S = b / MaxD(1, GadgetWidth(#G_TitelFortschritt))
  If S < 1 : S = 1 : EndIf
  Select modus
    Case 1
      bg = IIfI(TitelPilleHover, Farbe\Hover, Farbe\KopfAktiv)
      rand = Farbe\Akzent
      fg = Farbe\Text
      barF = IIfI(Bool(*erster <> 0), Farbe\Cursor, Farbe\Markiert)
    Case 2
      bg = IIfI(TitelPilleHover, Farbe\Hover, Farbe\Flaeche)
      rand = Farbe\Fehler
      fg = Farbe\Fehler
    Case 3
      bg = IIfI(TitelPilleHover, Farbe\Hover, Farbe\Flaeche)
      rand = Farbe\Erfolg
      fg = Farbe\Erfolg
  EndSelect

  Box(0, 0, b, h, bg)
  DrawingMode(#PB_2DDrawing_Outlined)
  RoundBox(0, 0, b, h, Int(6 * S), Int(6 * S), rand)
  DrawingMode(#PB_2DDrawing_Transparent)

  x = Int(10 * S)
  If modus = 1
    Protected mb = Int(32 * S), mh = Int(6 * S), my = (h - mh) / 2, fillB = 0
    RoundBox(x, my, mb, mh, mh / 2, mh / 2, Farbe\Linie)
    If *erster
      If *erster\BytesGesamt > 0 Or *erster\DateienGesamt > 0
        fillB = (mb * ClampI(proz, 0, 100)) / 100
        If fillB > 0 And fillB < mh : fillB = mh : EndIf
      Else
        fillB = mb / 3
      EndIf
    EndIf
    If fillB > 0 : RoundBox(x, my, fillB, mh, mh / 2, mh / 2, barF) : EndIf
    x + mb + Int(8 * S)
  EndIf

  DrawingFont(SchriftKlein\Id)
  Protected pfeilB = TextWidth(pfeil)
  ListeTextKurzMessen(text, b - x - pfeilB - Int(14 * S), @k)
  Protected ty = (h - TextHeight("Ä")) / 2
  DrawText(x, ty, k\s, fg)
  DrawText(b - pfeilB - Int(9 * S), ty, pfeil, Farbe\TextGedimmt)
  StopDrawing()
  ; Erst nach dem Zeichnen einhängen, damit nie ein unbemaltes weißes Canvas aufblitzt
  LastWeichen()
  MacTitelleisteSichtbar(@MacPille, #True)
  SichHinweisZeigen()
EndProcedure

; Titelleiste: Pfad bleibt sichtbar, Fortschritt erscheint als klickbare Pille rechts in der Titelleiste
Procedure AktionTitel()
  Protected n = 0, *a.Auftrag, lauf.s
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If *a\Status = #St_Laeuft Or *a\Status = #St_Wartet : n + 1 : EndIf
    CompilerIf #PB_Compiler_OS = #PB_OS_Linux                 ; hier gibt es keine Anzeige in der Titelleiste: Stand als Text
      If lauf = "" And *a\Status = #St_Laeuft : lauf = AktionKurztext(*a) : EndIf
    CompilerEndIf
  Next
  UnlockMutex(AuftragMutex)
  Titel(lauf)
  Protected neu.s
  If Meldung <> "" And ElapsedMilliseconds() < MeldungBis And LFusszeile And Not VsAlle() And SeiteSichtbar(Aktiv) : neu = Meldung : EndIf
  If neu <> LMeldung Or (neu <> "" And LMeldungKnopf <> MeldungKnopf) : LMeldung = neu : LMeldungKnopf = MeldungKnopf : ListeZeichnen(@Seite(Aktiv)) : EndIf
  If neu = "" And Meldung <> "" And ElapsedMilliseconds() < MeldungBis        ; keine Fußzeile zu sehen: im Titel
    SetWindowTitle(#Fenster, #APPNAME$ + " " + #VERSION$ + "  —  " + Meldung)
  EndIf
  KnopfSperren(#G_Stop, Bool(n = 0)) : KnopfBetonen(#G_Auftraege, Bool(n > 0))
  TitelPilleZeichnen(Bool(n = 0))
EndProcedure

; --- Auftragsfenster (nicht modal, themengerecht, mit Fortschrittsbalken, Tempo & Warteschlange) ---------------------
Procedure.s AuftragQuelleKurz(*a.Auftrag)
  Protected n = *a\QuellenZahl, erster.s = *a\Quelle1, ordner.s
  If n = 0 : ProcedureReturn "" : EndIf
  If *a\Art = #Art_Rueckgaengig
    ProcedureReturn Str(n) + IIfS(Bool(n = 1), " Eintrag", " Einträge")
  EndIf
  If n = 1
    ProcedureReturn PfadName(erster)
  EndIf
  ordner = PfadAnzeige(PfadEltern(erster), GetHomeDirectory())
  ProcedureReturn Str(n) + " Einträge (" + ordner + ")"
EndProcedure

Procedure AuftraegeFuellen(sofort.i = #False)
  Protected *a.Auftrag, S.d, b, h, rollB, inhaltsB, pad, y, kH, r, zH, kZH
  Protected titel.s, statusText.s, statusFarbe, randFarbe, balkenFarbe, zeile1.s, zeile2.s, aktuell.s
  Protected k.String, proz, aktiv, knopfB, knopfH, knopfX, knopfY, knopfText.s, knopfBg
  Protected NewList geordnet.i(), NewList probleme.s(), pIdx, pAnz, gesamtH, maxScroll, rbH, rbY
  If Not IsWindow(#Fenster_Auftraege) Or Not IsGadget(#G_ACanvas) : ProcedureReturn : EndIf
  If Not sofort And ElapsedMilliseconds() - AuftragLetztesZeichnen < 110 : ProcedureReturn : EndIf
  AuftragLetztesZeichnen = ElapsedMilliseconds()

  ; Reihenfolge: laufende zuerst, dann wartende (in Warteschlangen-Reihenfolge), dann beendete (neueste zuerst)
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If *a\Status = #St_Laeuft : AddElement(geordnet()) : geordnet() = *a : EndIf
  Next
  ForEach AuftragListe()
    *a = AuftragListe()
    If *a\Status = #St_Wartet : AddElement(geordnet()) : geordnet() = *a : EndIf
  Next
  LastElement(AuftragListe())
  Repeat
    If ListIndex(AuftragListe()) < 0 : Break : EndIf
    *a = AuftragListe()
    If *a\Status <> #St_Laeuft And *a\Status <> #St_Wartet
      AddElement(geordnet()) : geordnet() = *a
    EndIf
  Until Not PreviousElement(AuftragListe())
  UnlockMutex(AuftragMutex)

  If Not StartDrawing(CanvasOutput(#G_ACanvas)) : ProcedureReturn : EndIf
  b = OutputWidth() : h = OutputHeight()
  S = b / MaxD(1, GadgetWidth(#G_ACanvas))
  If S < 1 : S = 1 : EndIf
  AuftragCanvasS = S
  pad = Int(10 * S)
  Box(0, 0, b, h, Farbe\Fenster)
  DrawingMode(#PB_2DDrawing_Transparent)
  ClearList(AuftragKartenKnopf())

  If ListSize(geordnet()) = 0
    DrawingFont(SchriftFett\Id)
    titel = "Keine Aufträge"
    DrawText((b - TextWidth(titel)) / 2, h / 2 - Int(18 * S), titel, Farbe\TextGedimmt)
    DrawingFont(SchriftKlein\Id)
    zeile1 = "Dateien ins andere Fenster ziehen oder Kopieren/Verschieben wählen – weitere Aufträge lassen sich jederzeit anhängen."
    ListeTextKurzMessen(zeile1, b - Int(32 * S), @k)
    DrawText((b - TextWidth(k\s)) / 2, h / 2 + Int(4 * S), k\s, Farbe\TextGedimmt)
    AuftragGesamtH = Int(76 * S) : AuftragScrollY = 0
    StopDrawing()
    ; Fenster kompakt an leeren Inhalt anpassen
    Protected leerH = 124
    If leerH <> AuftragLetzteZielH And IsWindow(#Fenster_Auftraege)
      AuftragLetzteZielH = leerH
      ResizeWindow(#Fenster_Auftraege, #PB_Ignore, #PB_Ignore, #PB_Ignore, leerH)
    EndIf
    ProcedureReturn
  EndIf

  DrawingFont(SchriftFett\Id) : zH = TextHeight("Ägy")
  DrawingFont(SchriftKlein\Id) : kZH = TextHeight("Ägy")
  knopfH = MaxI(Int(20 * S), kZH + Int(6 * S))
  r = Int(8 * S)

  ; Gesamthöhe vorab bestimmen, um Fensterhöhe und Scrollbalken sauber anzupassen
  gesamtH = pad
  ForEach geordnet()
    *a = geordnet()
    LockMutex(AuftragMutex)
    aktuell = *a\Aktuell
    pAnz = ListSize(*a\Probleme())
    UnlockMutex(AuftragMutex)
    kH = Int(10 * S) + zH + Int(7 * S) + Int(8 * S) + Int(7 * S) + 2 * (kZH + Int(3 * S)) + Int(8 * S)
    If (*a\Status = #St_Laeuft Or *a\Status = #St_Wartet) And aktuell <> "" : kH + kZH + Int(3 * S) : EndIf
    If pAnz > 0 : kH + Int(5 * S) + MinI(4, pAnz) * (kZH + Int(3 * S)) + IIfI(Bool(pAnz > 4), kZH + Int(3 * S), 0) : EndIf
    gesamtH + kH + Int(8 * S)
  Next
  gesamtH + Int(2 * S)
  AuftragGesamtH = gesamtH
  ; Fensterhöhe kompakt an die tatsächlichen Karten anpassen (kein leerer Platz darunter, max. 520 pt)
  Protected zielWinH = ClampI(Int(gesamtH / S) + 42, 128, 520)
  If zielWinH <> AuftragLetzteZielH And IsWindow(#Fenster_Auftraege)
    AuftragLetzteZielH = zielWinH
    StopDrawing()
    ResizeWindow(#Fenster_Auftraege, #PB_Ignore, #PB_Ignore, #PB_Ignore, zielWinH)
    AuftraegeFensterGroesse()
    ProcedureReturn
  EndIf
  rollB = IIfI(Bool(gesamtH > h), Int(10 * S), 0)
  inhaltsB = b - rollB - 2 * pad
  maxScroll = MaxI(0, gesamtH - h)
  AuftragScrollY = ClampI(AuftragScrollY, 0, maxScroll)

  y = pad - AuftragScrollY
  ForEach geordnet()
    *a = geordnet()
    ClearList(probleme())
    LockMutex(AuftragMutex)
    aktuell = *a\Aktuell
    ForEach *a\Probleme() : AddElement(probleme()) : probleme() = *a\Probleme() : Next
    UnlockMutex(AuftragMutex)
    pAnz = ListSize(probleme())
    aktiv = Bool(*a\Status = #St_Laeuft Or *a\Status = #St_Wartet)
    kH = Int(10 * S) + zH + Int(7 * S) + Int(8 * S) + Int(7 * S) + 2 * (kZH + Int(3 * S)) + Int(8 * S)
    If aktiv And aktuell <> "" : kH + kZH + Int(3 * S) : EndIf
    If pAnz > 0 : kH + Int(5 * S) + MinI(4, pAnz) * (kZH + Int(3 * S)) + IIfI(Bool(pAnz > 4), kZH + Int(3 * S), 0) : EndIf

    If y + kH >= 0 And y <= h
      proz = AktionProzent(*a)
      Select *a\Status
        Case #St_Laeuft
          If *a\BytesGesamt > 0 Or *a\DateienGesamt > 0
            statusText = "Läuft · " + Str(proz) + " %"
          Else
            statusText = "Vorbereiten …"
          EndIf
          statusFarbe = Farbe\Akzent : randFarbe = Farbe\Akzent : balkenFarbe = Farbe\Cursor
          If *a\Abbrechen                                       ; auf langsamen Karten vergehen Sekunden, bis die halbe Datei weg ist (Mike, 23.12.2026)
            statusText = "Wird abgebrochen …" : statusFarbe = Farbe\Gefahr : balkenFarbe = Farbe\TextGedimmt
          EndIf
        Case #St_Wartet
          statusText = "Wartet in Warteschlange"
          statusFarbe = Farbe\Markiert : randFarbe = Farbe\Linie : balkenFarbe = Farbe\Markiert
        Case #St_Fertig
          statusText = "Fertig" + IIfS(Bool(*a\Uebersprungen > 0), " (" + Str(*a\Uebersprungen) + " übersprungen)", "")
          statusFarbe = Farbe\Erfolg : randFarbe = Farbe\Linie : balkenFarbe = Farbe\Erfolg
        Case #St_Abgebrochen
          statusText = "Abgebrochen"
          statusFarbe = Farbe\TextGedimmt : randFarbe = Farbe\Linie : balkenFarbe = Farbe\TextGedimmt
        Case #St_Fehler
          statusText = "Mit Problemen (" + Str(pAnz) + ")"
          statusFarbe = Farbe\Fehler : randFarbe = Farbe\Fehler : balkenFarbe = Farbe\Fehler
      EndSelect

      ; Karte zeichnen
      RoundBox(pad, y, inhaltsB, kH, r, r, Farbe\Flaeche)
      DrawingMode(#PB_2DDrawing_Outlined)
      RoundBox(pad, y, inhaltsB, kH, r, r, randFarbe)
      DrawingMode(#PB_2DDrawing_Transparent)

      Protected cy = y + Int(10 * S), ix = pad + Int(12 * S), iw = inhaltsB - Int(24 * S)
      ; Abbrechen-/Entfernen-Knopf direkt in der Karte (für laufende/wartende Aufträge)
      knopfB = 0
      If aktiv And Not *a\Abbrechen
        DrawingFont(SchriftKlein\Id)
        knopfText = IIfS(Bool(*a\Status = #St_Wartet), "Entfernen", "Abbrechen")
        knopfB = TextWidth(knopfText) + Int(18 * S)
        knopfX = pad + inhaltsB - Int(12 * S) - knopfB
        knopfY = cy - Int(2 * S)
        knopfBg = IIfI(Bool(*AuftragHover = *a), Farbe\Hover, Farbe\Funktion)
        RoundBox(knopfX, knopfY, knopfB, knopfH, Int(5 * S), Int(5 * S), knopfBg)
        DrawingMode(#PB_2DDrawing_Outlined)
        RoundBox(knopfX, knopfY, knopfB, knopfH, Int(5 * S), Int(5 * S), IIfI(Bool(*AuftragHover = *a), Farbe\Gefahr, Farbe\Linie))
        DrawingMode(#PB_2DDrawing_Transparent)
        DrawText(knopfX + (knopfB - TextWidth(knopfText)) / 2, knopfY + (knopfH - kZH) / 2, knopfText, IIfI(Bool(*AuftragHover = *a), Farbe\Gefahr, Farbe\Text))
        AddElement(AuftragKartenKnopf())
        AuftragKartenKnopf()\X = knopfX : AuftragKartenKnopf()\Y = knopfY
        AuftragKartenKnopf()\B = knopfB : AuftragKartenKnopf()\H = knopfH
        AuftragKartenKnopf()\Auftrag = *a
      EndIf

      ; Kopfzeile: Aktion + Status
      DrawingFont(SchriftFett\Id)
      titel = AktionArtText(*a\Art)
      DrawText(ix, cy, titel, Farbe\Text)
      Protected stX = ix + TextWidth(titel) + Int(10 * S)
      ListeTextKurzMessen("·  " + statusText, iw - (stX - ix) - knopfB - Int(8 * S), @k)
      DrawText(stX, cy, k\s, statusFarbe)
      cy + zH + Int(7 * S)

      ; Fortschrittsbalken
      Protected bH = Int(8 * S), fillB = 0
      RoundBox(ix, cy, iw, bH, bH / 2, bH / 2, Farbe\Linie)
      If *a\Status = #St_Fertig
        fillB = iw
      ElseIf *a\Status = #St_Laeuft
        If *a\BytesGesamt > 0 Or *a\DateienGesamt > 0
          fillB = (iw * ClampI(proz, 0, 100)) / 100
          If fillB > 0 And fillB < bH : fillB = bH : EndIf
        Else
          fillB = MinI(iw, Int(42 * S))
        EndIf
      ElseIf *a\Status = #St_Abgebrochen Or *a\Status = #St_Fehler
        fillB = (iw * ClampI(proz, 0, 100)) / 100
      EndIf
      If fillB > 0
        RoundBox(ix, cy, fillB, bH, bH / 2, bH / 2, balkenFarbe)
      EndIf
      cy + bH + Int(7 * S)

      ; Zeile 1: Quelle → Ziel
      DrawingFont(SchriftKlein\Id)
      If *a\Art = #Art_Papierkorb
        zeile1 = "Quelle: " + AuftragQuelleKurz(*a) + "  →  Papierkorb"
      ElseIf *a\Art = #Art_AusKorb
        zeile1 = "Papierkorb: " + AuftragQuelleKurz(*a) + "  →  zurück an den alten Platz"
      Else
        zeile1 = "Quelle: " + AuftragQuelleKurz(*a) + "  →  Ziel: " + PfadAnzeige(*a\ZielOrdner, GetHomeDirectory())
      EndIf
      ListeTextKurzMessen(zeile1, iw, @k)
      DrawText(ix, cy, k\s, Farbe\TextGedimmt)
      cy + kZH + Int(3 * S)

      ; Zeile 2: Zähler, Bytes, Tempo, Restzeit
      If *a\Status = #St_Wartet
        zeile2 = "Eingereiht – startet automatisch, sobald der laufende Auftrag fertig ist"
      Else
        zeile2 = Str(*a\DateienFertig) + " / " + IIfS(Bool(*a\DateienGesamt > 0), Str(*a\DateienGesamt), "?") + " Dateien"
        If *a\Zeit
          If *a\Status = #St_Laeuft And *a\Nummer : zeile2 = Str(*a\Nummer) + " von " + Str(*a\DateienGesamt) + " in Arbeit" : EndIf
        ElseIf *a\BytesGesamt > 0
          zeile2 + "  ·  " + FmtGroesse(*a\BytesFertig) + " von " + FmtGroesse(*a\BytesGesamt)
        ElseIf *a\BytesFertig > 0
          zeile2 + "  ·  " + FmtGroesse(*a\BytesFertig)
        EndIf
        If AktionTempo(*a) <> "" : zeile2 + "  ·  " + AktionTempo(*a) : EndIf
        If *a\Status = #St_Laeuft And AktionRestzeit(*a) <> "" : zeile2 + "  ·  " + AktionRestzeit(*a) : EndIf
        If *a\KopiertStattVerschoben : zeile2 + "  ·  anderes Laufwerk (kopiert)" : EndIf
      EndIf
      ListeTextKurzMessen(zeile2, iw, @k)
      DrawText(ix, cy, k\s, Farbe\Info)
      cy + kZH + Int(3 * S)

      ; Zeile 3: Aktuelle Datei (während aktiv)
      If aktiv And aktuell <> ""
        ListeTextKurzMessen("Aktuell: " + PfadName(aktuell), iw, @k)
        DrawText(ix, cy, k\s, Farbe\Text)
        cy + kZH + Int(3 * S)
      EndIf

      ; Probleme (falls vorhanden)
      If pAnz > 0
        cy + Int(3 * S)
        pIdx = 0
        ForEach probleme()
          pIdx + 1
          If pIdx <= 4
            ListeTextKurzMessen("• " + probleme(), iw, @k)
            DrawText(ix, cy, k\s, Farbe\Fehler)
            cy + kZH + Int(3 * S)
          EndIf
        Next
        If pAnz > 4
          DrawText(ix, cy, "… und " + Str(pAnz - 4) + " weitere Probleme", Farbe\Fehler)
        EndIf
      EndIf
    EndIf
    y + kH + Int(8 * S)
  Next

  ; Rollbalken bei vielen Aufträgen
  If gesamtH > h And rollB > 0
    rbH = MaxI(Int(28 * S), (h * h) / gesamtH)
    rbY = ((h - rbH) * AuftragScrollY) / MaxI(1, maxScroll)
    RoundBox(b - rollB + Int(2 * S), rbY, rollB - Int(4 * S), rbH, Int(3 * S), Int(3 * S), Farbe\Rollbalken)
  EndIf
  StopDrawing()
EndProcedure

Procedure AuftraegeFensterGroesse()
  If Not IsWindow(#Fenster_Auftraege) : ProcedureReturn : EndIf
  Protected w = WindowWidth(#Fenster_Auftraege), h = WindowHeight(#Fenster_Auftraege)
  ResizeGadget(#G_ACanvas, 0, 0, w, MaxI(60, h - 40))
  ResizeGadget(#G_ANacheinander, 10, h - 30, 210, 22)
  ResizeGadget(#G_AErledigteWeg, 226, h - 33, 165, 26)
  ResizeGadget(#G_ASchliessen, w - 140, h - 33, 130, 26)
  AuftraegeFuellen(#True)
EndProcedure

Procedure AuftraegeFensterThema()
  If Not IsWindow(#Fenster_Auftraege) : ProcedureReturn : EndIf
  SetWindowColor(#Fenster_Auftraege, Farbe\Fenster)
  MacFensterFaerben(#Fenster_Auftraege, Farbe\Fenster)
  MacGadgetFaerben(#G_ACanvas, Farbe\Fenster)
  AuftraegeFuellen(#True)
EndProcedure

Procedure AuftraegeFensterOeffnen(aktivieren.i = #True)
  AuftragFensterAusgeblendet = #False : AuftragAufUm = ElapsedMilliseconds()
  If IsWindow(#Fenster_Auftraege)
    If aktivieren : SetActiveWindow(#Fenster_Auftraege) : EndIf
    AuftraegeFuellen(#True)
    ProcedureReturn
  EndIf
  Protected x = WindowX(#Fenster) + MaxI(20, (WindowWidth(#Fenster) - 620) / 2)
  Protected y = MacFensterY(#Fenster) + 46
  Protected sicht.AnoRahmen, hoch
  If MacSchirm(#Fenster, @sicht, @hoch) <> ""                    ; ganz auf den Monitor des Hauptfensters, Platz zum Wachsen
    x = MaxI(sicht\X, MinI(x, sicht\X + sicht\B - 620)) : y = MaxI(sicht\Y, MinI(y, sicht\Y + sicht\H - 420))
  EndIf
  AuftragLetzteZielH = 0
  OpenWindow(#Fenster_Auftraege, x, y, 620, 168, #APPNAME$ + " — Aufträge & Fortschritt", #PB_Window_SystemMenu | #PB_Window_SizeGadget, WindowID(#Fenster))
  MacFensterSetzen(#Fenster_Auftraege, x, y)
  WindowBounds(#Fenster_Auftraege, 550, 124, #PB_Ignore, #PB_Ignore)
  CanvasGadget(#G_ACanvas, 0, 0, 620, 128)
  CheckBoxGadget(#G_ANacheinander, 10, 138, 210, 22, "Nacheinander (Warteschlange)")
  SetGadgetState(#G_ANacheinander, AuftragWarteschlange)
  GadgetToolTip(#G_ANacheinander, "Angehängte Kopier-/Verschiebeaufträge sauber nacheinander abarbeiten")
  ButtonGadget(#G_AErledigteWeg, 226, 135, 165, 26, "Erledigte ausblenden")
  ButtonGadget(#G_ASchliessen, 480, 135, 130, 26, "Im Hintergrund")
  GadgetToolTip(#G_ASchliessen, "Fenster schließen – laufende Aufträge arbeiten im Hintergrund weiter")
  AddWindowTimer(#Fenster_Auftraege, 2, 250)
  AuftragScrollY = 0 : *AuftragHover = 0
  AuftraegeFensterThema()
  AuftraegeFensterGroesse()
  If Not aktivieren And IsWindow(#Fenster) : SetActiveWindow(#Fenster) : EndIf
  TitelPilleZeichnen(#True)
EndProcedure

Procedure AuftraegeFensterSchliessen()
  AuftragFensterAusgeblendet = #True : AuftragBleibt = #False
  *AuftragHover = 0
  If IsWindow(#Fenster_Auftraege) : CloseWindow(#Fenster_Auftraege) : EndIf
  TitelPilleZeichnen(#True)
EndProcedure

; Klick irgendwo in ein anderes Fenster der App schickt das Auftragsfenster in den Hintergrund (Mike, 23.12.2026). #True = geschlossen
Procedure.i AuftraegeDaneben(fenster.i, g.i, typ.i)
  If fenster = #Fenster_Auftraege Or Not IsWindow(#Fenster_Auftraege) Or AuftragBleibt Or g = #G_TitelFortschritt : ProcedureReturn #False : EndIf      ; die Pille schaltet selbst um
  Select typ
    Case #PB_EventType_LeftButtonDown, #PB_EventType_RightButtonDown
    Case #PB_EventType_Focus : If Not MacMausGedrueckt() : ProcedureReturn #False : EndIf                 ; Textfelder melden keinen Klick, nur den Fokus
    Default : ProcedureReturn #False
  EndSelect
  If ElapsedMilliseconds() - AuftragAufUm < 400 : ProcedureReturn #False : EndIf                         ; derselbe Klick hat es gerade erst geöffnet
  AuftraegeFensterSchliessen() : AuftragZuUm = ElapsedMilliseconds()
  ProcedureReturn #True
EndProcedure

; Pille und Knopf „Aufträge“: auf und zu. Hat derselbe Klick das Fenster eben geschlossen, bleibt es zu.
Procedure AuftraegeUmschalten()
  If IsWindow(#Fenster_Auftraege) : AuftraegeFensterSchliessen()
  ElseIf AuftragZuUm = 0 Or ElapsedMilliseconds() - AuftragZuUm > 600 : AuftraegeFensterOeffnen(#True) : EndIf
  AuftragZuUm = 0
EndProcedure

Procedure AuftraegeCanvasEreignis(typ.i)
  Protected mx, my, d, *ziel.Auftrag = 0, *altHover.Auftrag = *AuftragHover
  Select typ
    Case #PB_EventType_MouseWheel
      d = GetGadgetAttribute(#G_ACanvas, #PB_Canvas_WheelDelta)
      AuftragScrollY = ClampI(AuftragScrollY - d * Int(36 * AuftragCanvasS), 0, MaxI(0, AuftragGesamtH - Int(GadgetHeight(#G_ACanvas) * AuftragCanvasS)))
      AuftraegeFuellen(#True)
    Case #PB_EventType_MouseMove
      mx = GetGadgetAttribute(#G_ACanvas, #PB_Canvas_MouseX)
      my = GetGadgetAttribute(#G_ACanvas, #PB_Canvas_MouseY)
      *AuftragHover = 0
      ForEach AuftragKartenKnopf()
        If mx >= AuftragKartenKnopf()\X And mx <= AuftragKartenKnopf()\X + AuftragKartenKnopf()\B And my >= AuftragKartenKnopf()\Y And my <= AuftragKartenKnopf()\Y + AuftragKartenKnopf()\H
          *AuftragHover = AuftragKartenKnopf()\Auftrag : Break
        EndIf
      Next
      If *AuftragHover <> *altHover
        SetGadgetAttribute(#G_ACanvas, #PB_Canvas_Cursor, IIfI(Bool(*AuftragHover <> 0), #PB_Cursor_Hand, #PB_Cursor_Default))
        AuftraegeFuellen(#True)
      EndIf
    Case #PB_EventType_MouseLeave
      If *AuftragHover <> 0
        *AuftragHover = 0
        SetGadgetAttribute(#G_ACanvas, #PB_Canvas_Cursor, #PB_Cursor_Default)
        AuftraegeFuellen(#True)
      EndIf
    Case #PB_EventType_LeftButtonDown
      mx = GetGadgetAttribute(#G_ACanvas, #PB_Canvas_MouseX)
      my = GetGadgetAttribute(#G_ACanvas, #PB_Canvas_MouseY)
      ForEach AuftragKartenKnopf()
        If mx >= AuftragKartenKnopf()\X And mx <= AuftragKartenKnopf()\X + AuftragKartenKnopf()\B And my >= AuftragKartenKnopf()\Y And my <= AuftragKartenKnopf()\Y + AuftragKartenKnopf()\H
          *ziel = AuftragKartenKnopf()\Auftrag : Break
        EndIf
      Next
      If *ziel
        If *ziel\Status = #St_Wartet
          ; Wartender Auftrag hat noch nichts kopiert → direkt aus der Warteschlange nehmen
          LockMutex(AuftragMutex)
          If *ziel\Status = #St_Wartet
            *ziel\Abbrechen = #True : *ziel\Status = #St_Abgebrochen
          EndIf
          UnlockMutex(AuftragMutex)
          AktionTitel() : AuftraegeFuellen(#True)
        ElseIf *ziel\Status = #St_Laeuft
          AktionStopp(*ziel)
          AuftraegeFuellen(#True)
        EndIf
      EndIf
  EndSelect
EndProcedure

; Startet eingereihte Aufträge immer im Hintergrund; Fortschritt erscheint sofort als klickbare Pille
; rechts in der Fenstertitelleiste. Ist das Auftragsfenster bereits offen, wird es direkt aktualisiert.
Procedure AuftraegeStarten(zeigDialog.i = #True)
  TitelFertigBis = 0
  AuftraegePlanen()
  AktionTitel()
  TitelPilleZeichnen(#True)
  If IsWindow(#Fenster_Auftraege)
    AuftraegeFuellen(#True)
  EndIf
EndProcedure

Procedure TitelPilleEreignis(typ.i)
  Select typ
    Case #PB_EventType_MouseEnter
      TitelPilleHover = #True
      SetGadgetAttribute(#G_TitelFortschritt, #PB_Canvas_Cursor, #PB_Cursor_Hand)
      TitelPilleZeichnen(#True)
    Case #PB_EventType_MouseLeave
      TitelPilleHover = #False
      SetGadgetAttribute(#G_TitelFortschritt, #PB_Canvas_Cursor, #PB_Cursor_Default)
      TitelPilleZeichnen(#True)
    Case #PB_EventType_LeftButtonDown
      AuftraegeUmschalten()
  EndSelect
EndProcedure

; Stopp mit Rückfrage – gilt nur für die jetzt erfassten Kopier-/Verschiebeaufträge
Declare SiLaufEnde(lauf.i)
Procedure AuftraegeAbbrechen(List ziel.i())
  Protected *a.Auftrag, lauf
  ForEach ziel()
    *a = ziel()
    *a\Abbrechen = #True
    If *a\Status = #St_Wartet : *a\Status = #St_Abgebrochen : EndIf
  Next
  ForEach ziel()                                             ; waren von einem Sicherungsjob nur noch Wartende übrig, kommt kein Ende mehr
    lauf = SichLaufVon(ziel()) : If lauf And Not SichLaufOffen(lauf) : SiLaufEnde(lauf) : EndIf
  Next
EndProcedure

Procedure AktionStopp(*nur.Auftrag = 0)
  Protected NewList ziel.i(), *a.Auftrag, text.s, sichern, lauf = SichLaufVon(*nur), ein = #True
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If (*a\Status = #St_Laeuft Or *a\Status = #St_Wartet) And Not *a\Abbrechen And (*nur = 0 Or *nur = *a Or (lauf And SichLaufVon(*a) = lauf))     ; ein Sicherungsjob mit mehreren Ordnern ist EIN Auftrag
      AddElement(ziel()) : ziel() = *a : sichern + Bool(*a\Art = #Art_Sichern)
    EndIf
  Next
  UnlockMutex(AuftragMutex)
  If ListSize(ziel()) = 0 : ProcedureReturn : EndIf
  FirstElement(ziel()) : lauf = SichLaufVon(ziel()) : ForEach ziel() : If lauf = 0 Or SichLaufVon(ziel()) <> lauf : ein = #False : EndIf : Next
  FirstElement(ziel())
  If ListSize(ziel()) = 1 Or ein
    *a = ziel() : text = AktionArtText(*a\Art) + " abbrechen?"
  Else
    text = Str(ListSize(ziel())) + " Aufträge abbrechen?"
  EndIf
  If sichern = ListSize(ziel())
    text + #LF$ + #LF$ + "Die angefangene Sicherung wird wieder entfernt, fertige bleiben. An deinen eigenen Dateien ändert sich nichts."
  Else
    text + #LF$ + #LF$ + "Bereits fertig übertragene Dateien bleiben am Ziel. Die gerade halb geschriebene Datei wird entfernt, ihre Quelle bleibt erhalten."
  EndIf
  DialogOffen = #True
  If DialogWahl("Abbrechen?", text, "Abbrechen", "Weiterlaufen lassen") = 1
    AuftraegeAbbrechen(ziel())
  EndIf
  DialogOffen = #False
  AktionTitel() : TitelPilleZeichnen(#True) : AuftraegeFuellen(#True)
EndProcedure

; Nach einem gewollten Abbruch steht im Auftragsfenster nichts Wichtiges mehr: zu damit, die Meldung kommt in der Fußzeile
Procedure AuftraegeFensterNachAbbruch(*a.Auftrag)
  Protected still, *x.Auftrag
  If *a\Status <> #St_Abgebrochen Or Not IsWindow(#Fenster_Auftraege) Or AuftraegeAktiv() : ProcedureReturn : EndIf
  LockMutex(AuftragMutex)
  still = #True
  ForEach AuftragListe()                                        ; Aufträge mit Problemen bleiben zu lesen
    *x = AuftragListe() : If ListSize(*x\Probleme()) : still = #False : EndIf
  Next
  UnlockMutex(AuftragMutex)
  If still : AuftraegeFensterSchliessen() : EndIf
EndProcedure

; --- Meldungen mit OK-Knopf, die im Hintergrund entstehen (git, Sichern): Steht schon ein Dialog, warten sie, bis er zu ist ---
Structure SpaeterText
  Titel.s
  Text.s
  Hoehe.i
EndStructure
Global NewList SpaeterTexte.SpaeterText()

Procedure MeldeDialog(titel.s, text.s, hoehe.i = 170)
  If DialogOffen Or Selbsttest
    LastElement(SpaeterTexte()) : AddElement(SpaeterTexte())
    SpaeterTexte()\Titel = titel : SpaeterTexte()\Text = text : SpaeterTexte()\Hoehe = hoehe
  Else
    DialogOffen = #True : DialogWahl(titel, text, "OK", "", "", "", hoehe) : DialogOffen = #False
  EndIf
EndProcedure

; --- Fragen der Aufträge (eine nach der anderen) ---------------------------------------------------------------------
Procedure FragenAbarbeiten()
  Protected *a.Auftrag, *f.Frage, t.SpaeterText
  If DialogOffen : ProcedureReturn : EndIf
  While Not Selbsttest And FirstElement(SpaeterTexte())
    CopyStructure(@SpaeterTexte(), @t, SpaeterText) : DeleteElement(SpaeterTexte())
    MeldeDialog(t\Titel, t\Text, t\Hoehe)
  Wend
  While FirstElement(FragenOffen())
    *a = FragenOffen()
    DeleteElement(FragenOffen())
    LockMutex(AuftragMutex)
    *f = *a\Frage
    If *a\Status <> #St_Laeuft Or *a\Abbrechen : *f = 0 : EndIf
    If *f : *a\FrageOffen = #True : EndIf                       ; ab jetzt wartet der Thread, bis die Antwort da ist
    UnlockMutex(AuftragMutex)
    If *f = 0 : Continue : EndIf
    DialogOffen = #True
    Select *f\Art
      Case #F_Konflikt
        AnkunftUnklar(Str(*a\Id)) = #True
        DialogKonflikt(*f)
      Case #F_Platz
        *f\Antwort = IIfI(Bool(DialogWahl("Wenig Platz am Ziel", *f\Text + #LF$ + #LF$ + "Trotzdem beginnen? Bei vollem Ziel bleibt die gerade kopierte Datei unvollständig nicht liegen.", "Trotzdem", "Abbrechen") = 1), #A_Ja, #A_Abbrechen)
      Case #F_OhneKorb
        *f\Antwort = IIfI(Bool(DialogWahl("Kein Papierkorb", *f\Text, "Auslassen", "Endgültig ersetzen", "", "", 360) = 2), #A_Ja, #A_Nein)
      Case #F_Endgueltig
        *f\Antwort = IIfI(Bool(DialogWahl("Endgültig löschen?", *f\Text, "Abbrechen", "Endgültig löschen", "", "", 360) = 2), #A_Ja, #A_Nein)
      Case #F_Fehler
        DialogFehler(*f)
    EndSelect
    DialogOffen = #False
    LockMutex(AuftragMutex) : *a\Frage = 0 : *a\FrageOffen = #False : UnlockMutex(AuftragMutex)
    SignalSemaphore(*a\Sem)
  Wend
EndProcedure

; --- Einzelaktionen im Hauptthread -----------------------------------------------------------------------------------
Procedure AktionNeuerOrdner()
  Protected name.s, ziel.s
  If ArcSperre(Seite(Aktiv)\Pfad) : ProcedureReturn : EndIf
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
  If ArcSperre(Seite(Aktiv)\Pfad) : ProcedureReturn : EndIf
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
  Protected *l.Liste = @Seite(Aktiv), alt.s, neu.s, e, zwischen.s, ordner.s, voll.s
  If *l\Cursor < 0 Or *l\Cursor >= *l\Anzahl Or *l\Zeile(*l\Cursor)\Typ = #Typ_Hoch : ProcedureReturn : EndIf
  alt = *l\Zeile(*l\Cursor)\Name
  voll = ListeEintragPfad(*l, @*l\Zeile(*l\Cursor)) : ordner = PfadEltern(voll)      ; Treffer der Suche liegen in Unterordnern
  If ArcSperre(ordner) : ProcedureReturn : EndIf
  DialogOffen = #True
  neu = DialogName("Umbenennen", "Neuer Name:", alt, Bool(*l\Zeile(*l\Cursor)\Typ <> #Typ_Ordner))
  DialogOffen = #False
  If neu = "" Or neu = alt : ProcedureReturn : EndIf
  If LCase(neu) = LCase(alt)
    ; nur Groß/klein: über Zwischennamen (APFS unterscheidet nicht)
    zwischen = PfadVerbinden(ordner, SysZwischenName())
    e = SysUmbenennenOhneUeberschreiben(PfadVerbinden(ordner, alt), zwischen)
    If e = 0
      e = SysUmbenennenOhneUeberschreiben(zwischen, PfadVerbinden(ordner, neu))
      If e : SysUmbenennenOhneUeberschreiben(zwischen, PfadVerbinden(ordner, alt)) : EndIf      ; zurück zum alten Namen
    EndIf
  Else
    e = SysUmbenennenOhneUeberschreiben(PfadVerbinden(ordner, alt), PfadVerbinden(ordner, neu))
  EndIf
  If e
    DialogOffen = #True
    DialogWahl("Nicht umbenannt", "„" + neu + "“: " + SysFehlerText(e) + IIfS(Bool(e = #SYS_EEXIST), #LF$ + "Es wird nichts überschrieben.", ""), "OK")
    DialogOffen = #False
  EndIf
  ; Markierung umziehen
  If FindMapElement(*l\Korb(), PfadVerbinden(ordner, alt)) And e = 0
    Protected altGr.q = *l\Korb()
    DeleteMapElement(*l\Korb()) : *l\Korb(PfadVerbinden(ordner, neu)) = altGr
  EndIf
  If e = 0 And *l\Suche <> ""
    ForEach *l\Alle()
      If *l\Alle()\VollPfad = voll : *l\Alle()\Name = neu : *l\Alle()\VollPfad = PfadVerbinden(ordner, neu) : EndIf
    Next
  EndIf
  Gehe(Aktiv, *l\Pfad, IIfS(Bool(e = 0), neu, alt))
EndProcedure

; Zählt einen Ordner für das Info-Fenster fertig. Der Thread meldet nichts, das Fenster liest nur die Zwischenstände.
; Hängt er an einem Netzlaufwerk, bleibt er samt Speicher in InfoZaehler() stehen, bis er von selbst endet (höchstens 3).
Structure InfoZaehlung
  Pfad.s
  A.Auftrag
  Fertig.i
  Thread.i
EndStructure
Global NewList *InfoZaehler.InfoZaehlung()

Procedure InfoZaehlThread(*z.InfoZaehlung)
  AuftragZaehlen(@*z\A, *z\Pfad)
  *z\Fertig = #True
EndProcedure

Procedure InfoAufraeumen()
  ForEach *InfoZaehler()
    If Not IsThread(*InfoZaehler()\Thread) : FreeStructure(*InfoZaehler()) : DeleteElement(*InfoZaehler()) : EndIf
  Next
EndProcedure

Procedure.i InfoZaehlStart(pfad.s)
  Protected *z.InfoZaehlung
  InfoAufraeumen()
  If ListSize(*InfoZaehler()) >= 3 : ProcedureReturn 0 : EndIf
  *z = AllocateStructure(InfoZaehlung) : *z\Pfad = pfad
  *z\Thread = CreateThread(@InfoZaehlThread(), *z)
  If *z\Thread = 0 : FreeStructure(*z) : ProcedureReturn 0 : EndIf
  AddElement(*InfoZaehler()) : *InfoZaehler() = *z
  ProcedureReturn *z
EndProcedure

Procedure InfoZaehlEnde(*z.InfoZaehlung)
  If *z = 0 : ProcedureReturn : EndIf
  *z\A\Abbrechen = #True
  WaitThread(*z\Thread, 300)
  InfoAufraeumen()
EndProcedure

Procedure.s InfoZaehlText(*z.InfoZaehlung)
  If *z = 0 : ProcedureReturn "Inhalt: nicht gezählt (frühere Zählungen hängen noch)" : EndIf
  If *z\Fertig : ProcedureReturn "Inhalt: " + Str(*z\A\DateienGesamt) + " Dateien, " + FmtGroesse(*z\A\BytesGesamt) + " (" + DialogBytes(*z\A\BytesGesamt) + ")" : EndIf
  ProcedureReturn "Inhalt: bisher " + Str(*z\A\DateienGesamt) + " Dateien, " + FmtGroesse(*z\A\BytesGesamt) + " – zählt noch …"
EndProcedure

; Info-Fenster; „{INHALT}“ im Text wird laufend durch den Zählstand ersetzt
Procedure InfoDialog(text.s, *z.InfoZaehlung)
  Protected ev, w = 520, h = 300, jetzt.s, alt.s, ende
  DialogOeffnen("Info", w, h)
  EditorGadget(#D_Text, 16, 14, w - 32, h - 66, #PB_Editor_ReadOnly | #PB_Editor_WordWrap)
  ButtonGadget(#D_Knopf1, w - 134, h - 42, 118, 28, "OK", #PB_Button_Default)
  AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Escape, 2) : AddKeyboardShortcut(#D_Fenster, #PB_Shortcut_Return, 1)
  SetActiveGadget(#D_Knopf1)
  Repeat
    jetzt = ReplaceString(text, "{INHALT}", InfoZaehlText(*z), #PB_String_CaseSensitive, 1, 1)
    If jetzt <> alt : SetGadgetText(#D_Text, jetzt) : alt = jetzt : EndIf
    ev = WaitWindowEvent(200)
    If ev = 0 : Continue : EndIf
    If EventWindow() = #D_Fenster
      Select ev
        Case #PB_Event_CloseWindow, #PB_Event_Menu : ende = #True
        Case #PB_Event_Gadget : If EventGadget() = #D_Knopf1 : ende = #True : EndIf
      EndSelect
    ElseIf DialogNebenbei And ev <> #PB_Event_CloseWindow
      DialogNebenbei(ev)
    EndIf
  Until ende
  DialogSchliessen()
EndProcedure

Procedure AktionInfo()
  Protected *l.Liste = @Seite(Aktiv), p.s, st.SysStat, text.s, *z.InfoZaehlung, rechte.s, i, m
  If *l\Cursor < 0 Or *l\Cursor >= *l\Anzahl : ProcedureReturn : EndIf
  If *l\Zeile(*l\Cursor)\Typ = #Typ_Hoch : p = *l\Pfad : Else : p = ListeEintragPfad(*l, @*l\Zeile(*l\Cursor)) : EndIf
  If Not SysInfo(p, @st)
    If ArcIst(p)
      text = "Name: " + PfadName(p) + #LF$ + "Ort: " + PfadEltern(p) + #LF$ + "Art: " + IIfS(Bool(*l\Zeile(*l\Cursor)\Typ = #Typ_Datei), "Datei im Archiv", "Ordner im Archiv")
      If *l\Zeile(*l\Cursor)\Typ = #Typ_Datei : text + #LF$ + "Größe ausgepackt: " + FmtGroesse(*l\Zeile(*l\Cursor)\Groesse) + " (" + DialogBytes(*l\Zeile(*l\Cursor)\Groesse) + ")" : EndIf
      DialogOffen = #True : DialogWahl("Info", text, "OK", "", "", "", 300) : DialogOffen = #False
    EndIf
    ProcedureReturn
  EndIf
  text = "Name: " + PfadName(p) + #LF$ + "Ort: " + PfadEltern(p) + #LF$
  Select SysTyp(@st)
    Case #SYS_S_IFDIR
      text + "Art: Ordner" + #LF$
      text + "{INHALT}" + #LF$
      *z = InfoZaehlStart(p)
      If *z : WaitThread(*z\Thread, 60) : EndIf               ; kleine Ordner stehen sofort fertig da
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
  If SysTyp(@st) = #SYS_S_IFDIR
    InfoDialog(text, *z) : InfoZaehlEnde(*z)
  Else
    DialogWahl("Info", text, "OK", "", "", "", 300)
  EndIf
  DialogOffen = #False
EndProcedure

Procedure AktionEditor()
  Protected *l.Liste = @Seite(Aktiv), p.s, name.s = "Neuer Text.txt", fd
  If ArcSperre(*l\Pfad) : ProcedureReturn : EndIf
  If *l\Cursor >= 0 And *l\Cursor < *l\Anzahl And *l\Zeile(*l\Cursor)\Typ = #Typ_Datei
    p = ListeEintragPfad(*l, @*l\Zeile(*l\Cursor))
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
  SysTextEditor(p)
EndProcedure

Procedure AktionPacken()
  Protected NewList q.s(), name.s, stufe, *a.Auftrag, ziel = ZielSeite(Aktiv)
  If AktionHatAuswahl() And ZielFragen(#MP_Packen, "Packen nach ", Aktiv) : ProcedureReturn : EndIf
  If AktionAuswahl(q()) = 0 : ProcedureReturn : EndIf
  If ArcSperre(Seite(ziel)\Pfad) : ProcedureReturn : EndIf
  ForEach q() : If Not ArcEndung(q()) And ArcSperre(q()) Or ArcSperre(PfadEltern(q())) : ProcedureReturn : EndIf : Next
  Protected NewMap namen.i()
  ForEach q()                                            ; aus mehreren Ordnern: gleiche Namen überschrieben sich beim Auspacken
    If FindMapElement(namen(), LCase(SysNFC(PfadName(q()))))
      MeldungZeigen("Mehrere ausgewählte Einträge heißen „" + PfadName(q()) + "“. Bitte getrennt packen.", 6000) : ProcedureReturn
    EndIf
    namen(LCase(SysNFC(PfadName(q())))) = 1
  Next
  FirstElement(q())
  name = IIfS(Bool(ListSize(q()) = 1), PfadName(q()), "Archiv") + ".zip"
  DialogOffen = #True
  name = DialogPacken(name, Seite(ziel)\Pfad, @stufe)
  DialogOffen = #False
  If name = "" : ProcedureReturn : EndIf
  *a = AuftragNeu(#Art_Packen, Seite(ziel)\Pfad, q())
  *a\ZielName = name
  *a\Stufe = stufe
  ClearMap(Seite(Aktiv)\Korb())
  AuftraegeStarten(#True)
EndProcedure

Procedure AktionAuspacken()
  Protected *l.Liste = @Seite(Aktiv), p.s, NewList q.s(), a.String, i.String
  If ArcTeilen(*l\Pfad, @a, @i)
    p = a\s                                              ; man steht im Archiv: das ganze Archiv auspacken
  Else
    If *l\Cursor < 0 Or *l\Cursor >= *l\Anzahl Or *l\Zeile(*l\Cursor)\Typ <> #Typ_Datei : ProcedureReturn : EndIf
    p = ListeEintragPfad(*l, @*l\Zeile(*l\Cursor))
  EndIf
  If AuftragArchivPlugin(p) = 0
    DialogOffen = #True
    DialogWahl("Auspacken", "„" + PfadName(p) + "“ ist kein bekanntes Archiv." + #LF$ + "Unterstützt: ZIP, 7z, TAR (.gz/.bz2/.xz), RAR (mit 7zz).", "OK")
    DialogOffen = #False
    ProcedureReturn
  EndIf
  If ZielFragen(#MP_Auspacken, "Auspacken nach ", Aktiv) : ProcedureReturn : EndIf
  If ArcSperre(Seite(ZielSeite(Aktiv))\Pfad) : ProcedureReturn : EndIf
  AddElement(q()) : q() = p
  AuftragNeu(#Art_Auspacken, Seite(ZielSeite(Aktiv))\Pfad, q())       ; wie Original: in den Ordner der anderen Seite
  AuftraegeStarten(#True)
EndProcedure

; Ein Auftrag ist fertig: nächste starten, betroffene Listen sofort aktualisieren, Probleme zeigen
Procedure MeldungZeigen(text.s, ms.i = 4000, knopf.s = "")
  Meldung = text : MeldungKnopf = knopf : MeldungBis = ElapsedMilliseconds() + ms
  AddWindowTimer(#Fenster, 3, ms)
  AktionTitel()
EndProcedure

; Alles fertig und „Nach Abschluss schließen“ gewählt: Gab es seitdem Probleme, bleibt die App offen und zeigt sie. #True = beenden
Procedure.i NachAbschlussJetzt()
  Protected *a.Auftrag, schlecht
  LockMutex(AuftragMutex)
  ForEach AuftragListe()
    *a = AuftragListe()
    If *a\EndeMs >= NachAbschlussAb And (*a\Status = #St_Fehler Or ListSize(*a\Probleme())) : schlecht + 1 : EndIf
  Next
  UnlockMutex(AuftragMutex)
  If schlecht = 0 : ProcedureReturn #True : EndIf
  NachAbschlussSchliessen = #False
  If Not Selbsttest : AuftraegeFensterOeffnen(#False) : AuftragBleibt = #True : EndIf
  MeldungZeigen("Nicht geschlossen: Es gab Probleme, siehe Aufträge.", 15000)
  ProcedureReturn #False
EndProcedure

Declare KontextLetzteMerken(*a.Auftrag)
Declare SiFertig(*a.Auftrag)
Procedure AktionAuftragFertig(*a.Auftrag)
  Protected i, z.s = PfadNormal(*a\ZielOrdner)
  KontextLetzteMerken(*a)
  AnkunftMerken(*a)
  If ProtokollAn
    LockMutex(AuftragMutex)
    ForEach *a\Probleme() : ProtokollFehler(AktionArtText(*a\Art), *a\Probleme()) : Next
    UnlockMutex(AuftragMutex)
  EndIf
  If *a\KopiertStattVerschoben : MeldungZeigen("Anderes Laufwerk: kopiert statt verschoben.") : EndIf
  AuftraegePlanen()
  If AuftraegeAktiv() = 0 And *a\Status = #St_Fertig And Not Selbsttest
    TitelFertigBis = ElapsedMilliseconds() + 4000
    AddWindowTimer(#Fenster, 6, 4100)
  EndIf
  AktionTitel()
  TitelPilleZeichnen(#True)
  AuftraegeFuellen(#True)
  If AuftraegeAktiv() = 0
    AlleAktualisieren()
    For i = 0 To 2
      If AnkunftName(i) <> "" And SeiteSichtbar(i) And PfadNormal(Seite(i)\Pfad) = AnkunftOrdner(i) : Gehe(i, Seite(i)\Pfad, AnkunftName(i)) : EndIf
      AnkunftName(i) = "" : AnkunftOrdner(i) = ""
    Next
    FreiStarten(Seite(Aktiv)\Pfad)
    If NachAbschlussSchliessen : Beenden = NachAbschlussJetzt() : EndIf
  Else
    ; Zielseite (und bei Verschieben/Papierkorb auch Quellseite) sofort auffrischen, während Warteschlange weiterläuft
    For i = 0 To 2
      If Not SeiteSichtbar(i) Or Seite(i)\Pfad = "" : Continue : EndIf
      If PfadNormal(Seite(i)\Pfad) = z Or *a\Art = #Art_Verschieben Or *a\Art = #Art_Papierkorb
        Aktualisieren(i)
      EndIf
    Next
    FreiStarten(Seite(Aktiv)\Pfad)
  EndIf
  SiFertig(*a)
  AuftraegeFensterNachAbbruch(*a)
  *a\Gemeldet = #True                       ; ab hier darf „Erledigte ausblenden“ den Auftrag freigeben
EndProcedure

; Beenden mit laufenden Aufträgen. Rückgabe #True = jetzt beenden.
Procedure.i AktionBeendenErlaubt()
  Protected n = AuftraegeAktiv(), w, *a.Auftrag, ende.q
  If n = 0 : ProcedureReturn #True : EndIf
  DialogOffen = #True : ende = ElapsedMilliseconds()
  w = DialogWahl("Aufträge laufen noch", IIfS(Bool(n = 1), "Ein Auftrag läuft oder wartet noch.", Str(n) + " Aufträge laufen oder warten noch.") + #LF$ + #LF$ + "Abbrechen hält an einem sicheren Punkt an: Fertige Dateien bleiben, die halbe Datei wird entfernt, ihre Quelle bleibt.", "Weiterarbeiten", "Nach Abschluss schließen", "Abbrechen und schließen")
  DialogOffen = #False
  Select w
    Case 2
      NachAbschlussSchliessen = #True : NachAbschlussAb = ende
      If AuftraegeAktiv() = 0 : ProcedureReturn NachAbschlussJetzt() : EndIf      ; während der Frage schon fertig geworden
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
