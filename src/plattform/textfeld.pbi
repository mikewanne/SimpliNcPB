; textfeld.pbi – macht aus einem EditorGadget das Textfeld der Briefe: Schrift, Tabweite, rechtsbündige Zeilen (Claude, 22.12.2026)
; Zeilen zählen ab 0, getrennt durch LF wie in GetGadgetText(). Nur im Hauptthread.
; macOS: NSTextView mit Absatzformaten · Linux: GtkTextView mit einem Tag „rechts“.
EnableExplicit

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  CompilerIf #PB_Compiler_Processor = #PB_Processor_Arm64
    #Tf_Rechts = 2                                           ; NSTextAlignmentRight: auf Apple-Chips wie bei iOS
  CompilerElse
    #Tf_Rechts = 1
  CompilerEndIf

  Structure TfBereich
    location.i
    length.i
  EndStructure

  ; „Bearbeiten“ im Hauptmenü: ohne dieses Menü kennen Textfelder auf dem Mac kein Cmd+C/V/X/A/Z. Ziel nil = was gerade die Tasten hat;
  ; kann es den Befehl nicht (Dateiliste), bleibt der Punkt grau und die Taste geht wie bisher ans Programm.
  Procedure TfBearbeitenMenue()
    Protected haupt = CocoaMessage(0, CocoaMessage(0, 0, "NSApplication sharedApplication"), "mainMenu"), menue, punkt, i, z.s, name.s, taste.s, leer.s = ""
    If haupt = 0 : ProcedureReturn : EndIf
    name = "Bearbeiten"
    menue = CocoaMessage(0, CocoaMessage(0, 0, "NSMenu alloc"), "initWithTitle:$", @name)
    For i = 1 To 7
      z = StringField("Widerrufen,undo:,z|Wiederholen,redo:,Z|-|Ausschneiden,cut:,x|Kopieren,copy:,c|Einsetzen,paste:,v|Alles auswählen,selectAll:,a", i, "|")
      If z = "-" : CocoaMessage(0, menue, "addItem:", CocoaMessage(0, 0, "NSMenuItem separatorItem")) : Continue : EndIf
      name = StringField(z, 1, ",") : taste = StringField(z, 3, ",")
      CocoaMessage(0, menue, "addItemWithTitle:$", @name, "action:", sel_registerName_(StringField(z, 2, ",")), "keyEquivalent:$", @taste)
    Next
    name = "Bearbeiten"
    punkt = CocoaMessage(0, CocoaMessage(0, 0, "NSMenuItem alloc"), "initWithTitle:$", @name, "action:", 0, "keyEquivalent:$", @leer)
    CocoaMessage(0, punkt, "setSubmenu:", menue)
    CocoaMessage(0, haupt, "insertItem:", punkt, "atIndex:", MinI(2, CocoaMessage(0, haupt, "numberOfItems")))
    CocoaMessage(0, menue, "release") : CocoaMessage(0, punkt, "release")
  EndProcedure

  Procedure TfEinrichten(g.i)
    Protected tv = GadgetID(g)
    CocoaMessage(0, tv, "setRichText:", #YES) : CocoaMessage(0, tv, "setImportsGraphics:", #NO)
    CocoaMessage(0, tv, "setUsesFontPanel:", #NO) : CocoaMessage(0, tv, "setAllowsUndo:", #YES)
    CocoaMessage(0, tv, "setAutomaticQuoteSubstitutionEnabled:", #NO) : CocoaMessage(0, tv, "setAutomaticDashSubstitutionEnabled:", #NO)
    CocoaMessage(0, tv, "setAutomaticLinkDetectionEnabled:", #NO)
  EndProcedure

  ; Ränder und Zeilenbreite des Blatts in Punkten
  Procedure TfBlatt(g.i, links.i, textB.d, rechts.i, oben.i)
    Protected tv = GadgetID(g), tc = CocoaMessage(0, tv, "textContainer"), rand.NSSize, s.NSSize, null.CGFloat = 0
    rand\width = links : rand\height = oben : s\width = textB : s\height = 10000000
    CocoaMessage(0, tc, "setWidthTracksTextView:", #NO) : CocoaMessage(0, tc, "setLineFragmentPadding:@", @null)
    CocoaMessage(0, tc, "setContainerSize:@", @s) : CocoaMessage(0, tv, "setTextContainerInset:@", @rand)
  EndProcedure

  Procedure.i TfSchriftNeu(basis.i, punkte.d)                  ; gleiche Schrift in genauer Größe; mit TfSchriftWeg() freigeben
    ProcedureReturn CocoaMessage(0, CocoaMessage(0, 0, "NSFont fontWithDescriptor:", CocoaMessage(0, basis, "fontDescriptor"), "size:@", @punkte), "retain")
  EndProcedure
  Procedure TfSchriftWeg(schrift.i) : CocoaMessage(0, schrift, "release") : EndProcedure
  Procedure.d TfRundung(g.i, basis.i, punkte.d) : ProcedureReturn 1 : EndProcedure      ; auf dem Mac stimmt die Breite genau

  Procedure TfUmbrueche(g.i, List z.s())                       ; der Text, wie er auf dem Schirm in Zeilen steht (Selbsttest)
    Protected r.TfBereich, a.TfBereich, t.s = GetGadgetText(g), wo.NSRect
    ClearList(z())
    While r\location < Len(t)
      r\length = Len(t) - r\location : a\length = 0
      CocoaMessage(@wo, GadgetID(g), "firstRectForCharacterRange:@", @r, "actualRange:", @a)
      If a\length <= 0 : Break : EndIf
      AddElement(z()) : z() = RTrim(ReplaceString(Mid(t, r\location + 1, a\location + a\length - r\location), #LF$, ""))
      r\location = a\location + a\length
    Wend
  EndProcedure

  Procedure.i TfAbsatz(alt.i, tabPunkte.d, rechts.i)          ; Absatzformat: Tabs neu, Ausrichtung aus alt (oder -1 = lassen)
    Protected neu
    If alt : neu = CocoaMessage(0, alt, "mutableCopy") : Else : neu = CocoaMessage(0, 0, "NSMutableParagraphStyle new") : EndIf
    CocoaMessage(0, neu, "setTabStops:", CocoaMessage(0, 0, "NSArray array"))
    CocoaMessage(0, neu, "setDefaultTabInterval:@", @tabPunkte)
    If rechts >= 0
      CocoaMessage(0, neu, "setAlignment:", IIfI(rechts, #Tf_Rechts, 0))
    ElseIf CocoaMessage(0, neu, "alignment") <> #Tf_Rechts
      CocoaMessage(0, neu, "setAlignment:", 0)                 ; Eingefügtes bringt Zentriertes mit: hier gibt es nur links und rechts
    EndIf
    ProcedureReturn CocoaMessage(0, neu, "autorelease")
  EndProcedure

  ; Schrift, Farbe und Tabs für alles (auch für Eingefügtes); die Ausrichtung bleibt. von/bis >= 0: Ausrichtung dieser Zeilen setzen.
  Procedure TfAnwenden(g.i, schrift.i, tabPunkte.d, farbe.i, von.i = -1, bis.i = -1, rechts.i = 0)
    Protected pool = CocoaMessage(0, 0, "NSAutoreleasePool new"), tv = GadgetID(g), sp = CocoaMessage(0, tv, "textStorage"), t.s = GetGadgetText(g)
    Protected r.TfBereich, a.TfBereich, stil, i, z, p, fa, rot.d = Red(farbe) / 255, gr.d = Green(farbe) / 255, bl.d = Blue(farbe) / 255, eins.d = 1, d, cz, nz, setzen
    fa = CocoaMessage(0, 0, "NSColor colorWithSRGBRed:@", @rot, "green:@", @gr, "blue:@", @bl, "alpha:@", @eins)
    r\length = CocoaMessage(0, sp, "length")
    CocoaMessage(@a, tv, "selectedRange")
    CocoaMessage(0, sp, "beginEditing")
    CocoaMessage(0, sp, "addAttribute:$", @"NSFont", "value:", schrift, "range:@", @r)
    CocoaMessage(0, sp, "addAttribute:$", @"NSColor", "value:", fa, "range:@", @r)
    CocoaMessage(0, sp, "removeAttribute:$", @"NSBackgroundColor", "range:@", @r)
    CocoaMessage(0, sp, "removeAttribute:$", @"NSUnderline", "range:@", @r)
    CocoaMessage(0, sp, "removeAttribute:$", @"NSLink", "range:@", @r)
    cz = -1
    Repeat
      p = FindString(t, #LF$, i + 1) : If p = 0 : p = Len(t) : EndIf
      r\location = i : r\length = p - i
      setzen = IIfI(Bool(z >= von And z <= bis), rechts, -1)
      If a\location >= i : cz = z : EndIf                      ; Zeile der Schreibmarke
      If r\length > 0
        stil = CocoaMessage(0, sp, "attribute:$", @"NSParagraphStyle", "atIndex:", i, "effectiveRange:", 0)
        CocoaMessage(0, sp, "addAttribute:$", @"NSParagraphStyle", "value:", TfAbsatz(stil, tabPunkte, setzen), "range:@", @r)
      EndIf
      i = p : z + 1
    Until p >= Len(t)
    If t = "" Or Right(t, 1) = #LF$ : nz = z - Bool(t = "") : If a\location >= Len(t) : cz = nz : EndIf : EndIf       ; leere letzte Zeile
    CocoaMessage(0, sp, "endEditing")
    d = CocoaMessage(0, CocoaMessage(0, CocoaMessage(0, tv, "typingAttributes"), "mutableCopy"), "autorelease")
    CocoaMessage(0, d, "setObject:", schrift, "forKey:$", @"NSFont") : CocoaMessage(0, d, "setObject:", fa, "forKey:$", @"NSColor")
    stil = CocoaMessage(0, d, "objectForKey:$", @"NSParagraphStyle")
    CocoaMessage(0, d, "setObject:", TfAbsatz(stil, tabPunkte, IIfI(Bool(cz >= von And cz <= bis And von >= 0), rechts, -1)), "forKey:$", @"NSParagraphStyle")
    CocoaMessage(0, tv, "setTypingAttributes:", d)
    CocoaMessage(0, tv, "setInsertionPointColor:", fa)
    CocoaMessage(0, pool, "drain")
  EndProcedure

  Procedure TfRechtsLesen(g.i, Map rechts.i())
    Protected sp = CocoaMessage(0, GadgetID(g), "textStorage"), t.s = GetGadgetText(g), i, z, p, stil
    ClearMap(rechts())
    While i < Len(t)
      p = FindString(t, #LF$, i + 1) : If p = 0 : p = Len(t) : EndIf
      stil = CocoaMessage(0, sp, "attribute:$", @"NSParagraphStyle", "atIndex:", i, "effectiveRange:", 0)
      If stil And CocoaMessage(0, stil, "alignment") = #Tf_Rechts : rechts(Str(z)) = 1 : EndIf
      i = p : z + 1
    Wend
  EndProcedure

  Procedure TfAuswahlZeilen(g.i, *von.Integer, *bis.Integer)
    Protected r.TfBereich, t.s = GetGadgetText(g), e
    CocoaMessage(@r, GadgetID(g), "selectedRange")
    *von\i = CountString(Left(t, r\location), #LF$)
    e = r\location + r\length : If r\length > 0 And Mid(t, e, 1) = #LF$ : e - 1 : EndIf      ; bis zum Zeilenende markiert zählt nicht die nächste mit
    *bis\i = MaxI(*von\i, CountString(Left(t, e), #LF$))
  EndProcedure

  Procedure TfZeilenWaehlen(g.i, von.i, bis.i)                 ; Text der Zeilen markieren und zeigen
    Protected r.TfBereich, t.s = GetGadgetText(g), i, p
    For i = 1 To von : p = FindString(t, #LF$, p + 1) : If p = 0 : ProcedureReturn : EndIf : Next
    r\location = p
    For i = von To bis : p = FindString(t, #LF$, p + 1) : If p = 0 : p = Len(t) + 1 : Break : EndIf : Next
    r\length = p - 1 - r\location
    CocoaMessage(0, GadgetID(g), "setSelectedRange:@", @r) : CocoaMessage(0, GadgetID(g), "scrollRangeToVisible:@", @r)
  EndProcedure

  Procedure TfRueckgaengigLeeren(g.i)                          ; nach dem Laden: Cmd+Z holt nicht den vorigen Brief zurück
    Protected u = CocoaMessage(0, GadgetID(g), "undoManager")
    If u : CocoaMessage(0, u, "removeAllActions") : EndIf
  EndProcedure
CompilerElse
  Structure TfStelle                                          ; GtkTextIter (80 Bytes)
    b.b[96]
  EndStructure
  ImportC "-lgtk-3"
    TfPuffer.i(*tv) As "gtk_text_view_get_buffer"
    TfTagNeu.i(*puffer, name.p-utf8, eigenschaft.p-utf8, wert.l, ende.i) As "gtk_text_buffer_create_tag"
    TfTagListe.i(*puffer) As "gtk_text_buffer_get_tag_table"
    TfTagSuchen.i(*liste, name.p-utf8) As "gtk_text_tag_table_lookup"
    TfZeilenzahl.l(*puffer) As "gtk_text_buffer_get_line_count"
    TfZeile(*puffer, *stelle, zeile.l) As "gtk_text_buffer_get_iter_at_line"
    TfZeilenende.l(*stelle) As "gtk_text_iter_forward_to_line_end"
    TfAmZeilenende.l(*stelle) As "gtk_text_iter_ends_line"
    TfNaechsteZeile.l(*stelle) As "gtk_text_iter_forward_line"
    TfTagSetzen(*puffer, *tag, *von, *bis) As "gtk_text_buffer_apply_tag"
    TfTagWeg(*puffer, *tag, *von, *bis) As "gtk_text_buffer_remove_tag"
    TfHatTag.l(*stelle, *tag) As "gtk_text_iter_has_tag"
    TfAuswahl.l(*puffer, *von, *bis) As "gtk_text_buffer_get_selection_bounds"
    TfWaehlen(*puffer, *von, *bis) As "gtk_text_buffer_select_range"
    TfZeileVon.l(*stelle) As "gtk_text_iter_get_line"
    TfSpalteVon.l(*stelle) As "gtk_text_iter_get_line_offset"
    TfZeigen.l(*tv, *stelle, rand.d, ausrichten.l, x.d, y.d) As "gtk_text_view_scroll_to_iter"
    TfTabs(*tv, *tabs) As "gtk_text_view_set_tabs"
    TfRandL(*tv, n.l) As "gtk_text_view_set_left_margin"
    TfRandR(*tv, n.l) As "gtk_text_view_set_right_margin"
    TfRandO(*tv, n.l) As "gtk_text_view_set_top_margin"
    TfRandU(*tv, n.l) As "gtk_text_view_set_bottom_margin"
    TfStelleBei(*puffer, *stelle, zeichen.l) As "gtk_text_buffer_get_iter_at_offset"
    TfStelleNr.l(*stelle) As "gtk_text_iter_get_offset"
    TfNaechsteBild.l(*tv, *stelle) As "gtk_text_view_forward_display_line"
    TfStueck.i(*von, *bis) As "gtk_text_iter_get_text"
    TfWartet.l() As "gtk_events_pending"
    TfSchritt.l() As "gtk_main_iteration"
  EndImport
  ImportC "-lpango-1.0"
    TfTabsNeu.i(n.l, pixel.l) As "pango_tab_array_new"
    TfTabSetzen(*tabs, i.l, art.l, stelle.l) As "pango_tab_array_set_tab"
    TfTabsWeg(*tabs) As "pango_tab_array_free"
    TfFontKopie.i(*font) As "pango_font_description_copy"
    TfFontGroesse(*font, einheiten.d) As "pango_font_description_set_absolute_size"
    TfFontWeg(*font) As "pango_font_description_free"
  EndImport
  ImportC "-lglib-2.0" : TfFrei(*p) As "g_free" : EndImport
  ImportC "-lgtk-3" : TfLayout.i(*tv, text.p-utf8) As "gtk_widget_create_pango_layout" : EndImport
  ImportC "-lpango-1.0"
    TfLayoutFont(*l, *font) As "pango_layout_set_font_description"
    TfLayoutMass(*l, *b, *h) As "pango_layout_get_size"
  EndImport
  ImportC "-lgobject-2.0" : TfObjektWeg(*o) As "g_object_unref" : EndImport

  Procedure TfBearbeitenMenue() : EndProcedure                 ; GTK kennt Strg+C/V/X/A von selbst

  Procedure.i TfTag(g.i)
    Protected p = TfPuffer(GadgetID(g)), tag = TfTagSuchen(TfTagListe(p), "rechts")
    If tag = 0 : tag = TfTagNeu(p, "rechts", "justification", 1, 0) : EndIf        ; 1 = GTK_JUSTIFY_RIGHT
    ProcedureReturn tag
  EndProcedure

  Procedure TfEinrichten(g.i)
    TfTag(g)
  EndProcedure

  Procedure TfBlatt(g.i, links.i, textB.d, rechts.i, oben.i)   ; Ränder des Blatts in Punkten; die Zeile ist, was übrig bleibt
    TfRandL(GadgetID(g), links) : TfRandR(GadgetID(g), rechts) : TfRandO(GadgetID(g), oben) : TfRandU(GadgetID(g), oben)
  EndProcedure

  Procedure.i TfSchriftNeu(basis.i, punkte.d)
    Protected f = TfFontKopie(basis) : TfFontGroesse(f, Int(punkte) * 1024) : ProcedureReturn f      ; Textfelder nehmen nur ganze Punkte (gemessen)
  EndProcedure
  Procedure TfSchriftWeg(schrift.i) : TfFontWeg(schrift) : EndProcedure

  ; GTK rundet jede Buchstabenbreite auf ganze Punkte. Wie viel breiter oder schmaler als auf Papier der Text dadurch wird (1 = gleich)
  Procedure.d TfRundung(g.i, basis.i, punkte.d)
    Protected l = TfLayout(GadgetID(g), "Sehr geehrte Damen und Herren, hiermit kündige ich den Vertrag Nr. 12345 zum nächstmöglichen Zeitpunkt."), f, b1.l, b2.l, h.l
    f = TfSchriftNeu(basis, punkte) : TfLayoutFont(l, f) : TfLayoutMass(l, @b1, @h) : TfSchriftWeg(f)
    f = TfSchriftNeu(basis, 400) : TfLayoutFont(l, f) : TfLayoutMass(l, @b2, @h) : TfSchriftWeg(f)
    TfObjektWeg(l)
    ProcedureReturn IIfD(Bool(b1 > 0 And b2 > 0), b1 * 400.0 / (b2 * punkte), 1)
  EndProcedure

  Procedure TfUmbrueche(g.i, List z.s())                       ; der Text, wie er auf dem Schirm in Zeilen steht (Selbsttest)
    Protected p = TfPuffer(GadgetID(g)), a.TfStelle, e.TfStelle, s, weiter
    For s = 1 To 15 : While TfWartet() : TfSchritt() : Wend : Delay(10) : Next     ; neue Schrift gilt erst nach dem nächsten Bild
    ClearList(z()) : TfStelleBei(p, @a, 0)
    Repeat
      CopyMemory(@a, @e, SizeOf(TfStelle)) : weiter = TfNaechsteBild(GadgetID(g), @e)
      If TfStelleNr(@e) <= TfStelleNr(@a) : Break : EndIf
      s = TfStueck(@a, @e) : AddElement(z()) : z() = RTrim(ReplaceString(PeekS(s, -1, #PB_UTF8), #LF$, "")) : TfFrei(s)
      CopyMemory(@e, @a, SizeOf(TfStelle))
    Until Not weiter
  EndProcedure

  Procedure TfAnwenden(g.i, schrift.i, tabPunkte.d, farbe.i, von.i = -1, bis.i = -1, rechts.i = 0)
    Protected p = TfPuffer(GadgetID(g)), tag = TfTag(g), a.TfStelle, e.TfStelle, i, n = TfZeilenzahl(p), tabs, soll
    tabs = TfTabsNeu(20, 1)
    For i = 0 To 19 : TfTabSetzen(tabs, i, 0, Int(tabPunkte * (i + 1))) : Next
    TfTabs(GadgetID(g), tabs) : TfTabsWeg(tabs)
    For i = 0 To n - 1                                         ; das Tag gilt immer für die ganze Zeile samt Zeilenende
      TfZeile(p, @a, i) : TfZeile(p, @e, i)
      soll = Bool(TfHatTag(@a, tag) <> 0) : If i >= von And i <= bis : soll = rechts : EndIf
      If Not TfNaechsteZeile(@e) And Not TfAmZeilenende(@e) : TfZeilenende(@e) : EndIf
      If soll : TfTagSetzen(p, tag, @a, @e) : Else : TfTagWeg(p, tag, @a, @e) : EndIf
    Next
  EndProcedure

  Procedure TfRechtsLesen(g.i, Map rechts.i())
    Protected p = TfPuffer(GadgetID(g)), tag = TfTag(g), a.TfStelle, i
    ClearMap(rechts())
    For i = 0 To TfZeilenzahl(p) - 1 : TfZeile(p, @a, i) : If TfHatTag(@a, tag) : rechts(Str(i)) = 1 : EndIf : Next
  EndProcedure

  Procedure TfAuswahlZeilen(g.i, *von.Integer, *bis.Integer)
    Protected a.TfStelle, e.TfStelle, markiert = TfAuswahl(TfPuffer(GadgetID(g)), @a, @e)
    *von\i = TfZeileVon(@a) : *bis\i = TfZeileVon(@e)
    If markiert And *bis\i > *von\i And TfSpalteVon(@e) = 0 : *bis\i - 1 : EndIf
  EndProcedure

  Procedure TfZeilenWaehlen(g.i, von.i, bis.i)
    Protected p = TfPuffer(GadgetID(g)), a.TfStelle, e.TfStelle
    TfZeile(p, @a, von) : TfZeile(p, @e, bis) : If Not TfAmZeilenende(@e) : TfZeilenende(@e) : EndIf
    TfWaehlen(p, @a, @e) : TfZeigen(GadgetID(g), @a, 0.1, 0, 0, 0)
  EndProcedure

  Procedure TfRueckgaengigLeeren(g.i) : EndProcedure
CompilerEndIf
