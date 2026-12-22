; Tests für brief.pbi und briefsatz.pbi: sicheres Speichern, Kodierungen, Formatdatei, rechtsbündige Zeilen, Vorlage, Namen, Liste,
; Entwurf und Seitensatz. Alles liegt in einem Wegwerf-Ordner unter GetTemporaryDirectory() mit Präfix simplinc-pb-.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/vorschau.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/brief.pbi"
XIncludeFile "../src/plattform/briefsatz.pbi"
PureUnitOptions(ThreadOnly, MainCode)

Global W.s                  ; Wegwerf-Ordner ohne "/" am Ende

; --- Helfer ----------------------------------------------------------------------------------------------------------
Procedure Gleich(ist.s, soll.s, was.s)
  Assert(Bool(ist = soll), was + ": ist [" + ist + "] soll [" + soll + "]")
EndProcedure

Procedure Zahl(ist.q, soll.q, was.s)
  Assert(Bool(ist = soll), was + ": ist " + Str(ist) + " soll " + Str(soll))
EndProcedure

Procedure Datei(rel.s, inhalt.s = "")
  Protected f = CreateFile(#PB_Any, W + "/" + rel)
  Assert(Bool(f <> 0), "anlegen: " + rel)
  WriteString(f, inhalt, #PB_UTF8)
  CloseFile(f)
EndProcedure

; Bytes als Hexfolge, z. B. "FFFE4100"
Procedure Bytes(rel.s, hex.s)
  Protected f = CreateFile(#PB_Any, W + "/" + rel), i
  Assert(Bool(f <> 0), "anlegen: " + rel)
  For i = 1 To Len(hex) Step 2 : WriteAsciiCharacter(f, Val("$" + Mid(hex, i, 2))) : Next
  CloseFile(f)
EndProcedure

Procedure.s Inhalt(rel.s)                                  ; Rohinhalt als UTF-8, "<fehlt>" ohne Datei
  Protected f = ReadFile(#PB_Any, W + "/" + rel), n, *m, t.s
  If f = 0 : ProcedureReturn "<fehlt>" : EndIf
  n = Lof(f)
  If n : *m = AllocateMemory(n) : ReadData(f, *m, n) : t = PeekS(*m, n, #PB_UTF8 | #PB_ByteLength) : FreeMemory(*m) : EndIf
  CloseFile(f)
  ProcedureReturn t
EndProcedure

; alle Einträge des Ordners (auch versteckte), sortiert: „a|b“
Procedure.s Eintraege(rel.s = "")
  Protected d = ExamineDirectory(#PB_Any, W + "/" + rel, "*"), aus.s
  NewList n.s()
  Assert(Bool(d <> 0), "Ordner lesen")
  While NextDirectoryEntry(d)
    If DirectoryEntryName(d) <> "." And DirectoryEntryName(d) <> ".." : AddElement(n()) : n() = DirectoryEntryName(d) : EndIf
  Wend
  FinishDirectory(d)
  SortList(n(), #PB_Sort_Ascending)
  ForEach n()
    If aus <> "" : aus + "|" : EndIf
    aus + n()
  Next
  ProcedureReturn aus
EndProcedure

Procedure.s Lesen(rel.s, *st.SysStat = 0)
  Protected st.SysStat, fehler.String, t.s
  If *st = 0 : *st = @st : EndIf
  t = BfTextLesen(W + "/" + rel, *st, @fehler)
  Gleich(fehler\s, "", "lesbar: " + rel)
  ProcedureReturn t
EndProcedure

Procedure.i Speichern(rel.s, text.s, *stand.SysStat = 0, *neu.SysStat = 0)
  Protected f.BriefFormat, neu.SysStat, fehler.String
  If *neu = 0 : *neu = @neu : EndIf
  BfVorgaben(@f)
  ProcedureReturn BfSpeichern(W + "/" + rel, text, @f, *stand, *neu, @fehler)
EndProcedure

; rechtsbündige Zeilennummern „2,5“
Procedure.s Nummern(Map r.i(), bis.i = 50)
  Protected i, aus.s
  For i = 0 To bis
    If FindMapElement(r(), Str(i))
      If aus <> "" : aus + "," : EndIf
      aus + Str(i)
    EndIf
  Next
  ProcedureReturn aus
EndProcedure

Procedure.s Teile(text.s, rechtsZeile.i = -1)              ; „absBis empVon empBis rest“
  Protected NewList z.s(), NewMap r.i(), a, v, b, rest
  BfZeilen(text, z())
  If rechtsZeile >= 0 : r(Str(rechtsZeile)) = 1 : EndIf
  BfTeile(z(), r(), @a, @v, @b, @rest)
  ProcedureReturn Str(a) + " " + Str(v) + " " + Str(b) + " " + Str(rest)
EndProcedure

Procedure.s Vorschlag(text.s, art.i = 0)
  Protected f.BriefFormat
  BfVorgaben(@f) : f\Art = art
  ProcedureReturn BfNamensvorschlag(text, @f, Date(2026, 3, 7, 12, 0, 0))
EndProcedure

; Jedes Textstück muss innerhalb der Ränder liegen (25 … 190 mm, 20 … 277 mm)
Procedure ImRahmen(List s.SatzTeil(), schrift.s, was.s)
  Protected w.d, img = CreateImage(#PB_Any, 16, 16, 32)
  Assert(Bool(StartVectorDrawing(ImageVectorOutput(img, #PB_Unit_Millimeter)) <> 0), "messen")
  ForEach s()
    BsSetzeSchrift(schrift, s()\G)
    w = VectorTextWidth(s()\Text)
    If s()\X < 24.99 Or s()\X + w > 190.1 Or s()\Y < 19.99 Or s()\Y + s()\G * 1.2 > 277.02
      StopVectorDrawing()
      Assert(#False, was + ": ragt hinaus, x " + StrD(s()\X, 1) + " bis " + StrD(s()\X + w, 1) + ", y " + StrD(s()\Y, 1) + " [" + Left(s()\Text, 30) + "]")
    EndIf
  Next
  StopVectorDrawing()
  FreeImage(img)
EndProcedure

Procedure.d RechtesEnde(*s.SatzTeil, schrift.s)
  Protected w.d, img = CreateImage(#PB_Any, 16, 16, 32)
  StartVectorDrawing(ImageVectorOutput(img, #PB_Unit_Millimeter))
  BsSetzeSchrift(schrift, *s\G) : w = VectorTextWidth(*s\Text)
  StopVectorDrawing()
  FreeImage(img)
  ProcedureReturn *s\X + w
EndProcedure

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Anlegen()
  W = PfadNormal(GetTemporaryDirectory() + "simplinc-pb-brieftest-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)))
  CreateDirectory(W)
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  If StartsWith(W, PfadNormal(GetTemporaryDirectory()) + "/simplinc-pb-")
    DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

; === Speichern ===========================================================================================================
ProcedureUnit Neu_speichern_und_erneuern()
  Protected st.SysStat, neu.SysStat
  Zahl(Speichern("a.txt", "eins", 0, @st), #Bf_Ok, "neu")
  Zahl(Speichern("a.txt", "fremd"), #Bf_Gibtsschon, "belegter Name")
  Gleich(Inhalt("a.txt"), "eins", "Inhalt unverändert")
  Zahl(Speichern("a.txt", "zwei", @st, @neu), #Bf_Ok, "erneuern mit Stand vom Speichern")
  Zahl(Speichern("a.txt", "alt", @st), #Bf_Geaendert, "der alte Stand gilt nicht mehr")
  Zahl(Speichern("a.txt", "drei", @neu), #Bf_Ok, "mit neuem Stand")
  Gleich(Inhalt("a.txt"), "drei", "Inhalt")
  Gleich(Eintraege(), ".a.txt.format|a.txt", "keine Zwischendateien")
EndProcedureUnit

ProcedureUnit Von_aussen_geaendert_geloescht_ersetzt()
  Protected st.SysStat
  Datei("a.txt", "eins") : Lesen("a.txt", @st)
  Delay(20) : Datei("a.txt", "fremd und länger")
  Zahl(Speichern("a.txt", "meins", @st), #Bf_Geaendert, "geändert")
  Gleich(Inhalt("a.txt"), "fremd und länger", "fremder Inhalt bleibt")
  Datei("b.txt", "eins") : Lesen("b.txt", @st)
  Delay(20) : Datei("b.txt", "zwei")
  Zahl(Speichern("b.txt", "meins", @st), #Bf_Geaendert, "gleiche Größe, andere Zeit")
  Gleich(Inhalt("b.txt"), "zwei", "fremder Inhalt bleibt")
  Datei("c.txt", "eins") : Lesen("c.txt", @st)
  Datei("neu", "neu!") : Zahl(SysUmbenennenErsetzen(W + "/neu", W + "/c.txt"), 0, "ersetzen")
  Zahl(Speichern("c.txt", "meins", @st), #Bf_Geaendert, "ersetzt")
  Gleich(Inhalt("c.txt"), "neu!", "fremder Inhalt bleibt")
  DeleteFile(W + "/c.txt")
  Zahl(Speichern("c.txt", "meins", @st), #Bf_Geaendert, "gelöscht")
  Gleich(Eintraege(), "a.txt|b.txt", "nichts neu angelegt, keine Zwischendateien")
EndProcedureUnit

ProcedureUnit Link_bleibt_ein_Link()
  Protected st.SysStat, l.SysStat
  CreateDirectory(W + "/ziel") : Datei("ziel/echt.txt", "eins")
  Zahl(SysSymlink("ziel/echt.txt", W + "/link.txt"), 0, "Link anlegen")
  Zahl(Speichern("link.txt", "neu"), #Bf_Gibtsschon, "Link belegt den Namen")
  Assert(SysInfo(SysEchterPfad(W + "/link.txt"), @st), "Stand")
  Zahl(Speichern("link.txt", "zwei", @st), #Bf_Ok, "über den Link speichern")
  Assert(Bool(SysInfo(W + "/link.txt", @l) And SysTyp(@l) = #SYS_S_IFLNK), "bleibt ein Link")
  Gleich(Inhalt("ziel/echt.txt"), "zwei", "das Ziel wurde erneuert")
  Gleich(Eintraege("ziel"), "echt.txt", "keine Zwischendatei beim Ziel")
  Gleich(Eintraege(), ".link.txt.format|link.txt|ziel", "keine Zwischendatei beim Link")
EndProcedureUnit

; Ein verknüpfter Brief steht in der Liste und muss sich darum auch öffnen lassen
ProcedureUnit Link_laesst_sich_lesen()
  Datei("echt.txt", "eins")
  Zahl(SysSymlink("echt.txt", W + "/link.txt"), 0, "Link anlegen")
  Gleich(Lesen("link.txt"), "eins", "Text hinter dem Link")
EndProcedureUnit

; === Text und Formatdatei ================================================================================================
ProcedureUnit Text_hin_und_zurueck()
  Protected text.s = "Grüße, Ölmaß" + #TAB$ + "😀" + #LF$ + "zweite Zeile" + #LF$, st.SysStat, fehler.String
  Zahl(Speichern("u.txt", text), #Bf_Ok, "speichern")
  Gleich(Lesen("u.txt"), text, "UTF-8 mit Umlauten, Emoji, Tab")
  Datei("crlf.txt", "a" + #CRLF$ + "b" + #CR$ + "c")
  Gleich(Lesen("crlf.txt"), "a" + #LF$ + "b" + #LF$ + "c", "nur LF")
  Bytes("bom.txt", "EFBBBFC3BC")            : Gleich(Lesen("bom.txt"), "ü", "UTF-8 mit Kennung")
  Bytes("le.txt", "FFFEFC003DD800DE0D000A00") : Gleich(Lesen("le.txt"), "ü😀" + #LF$, "UTF-16 LE")
  Bytes("be.txt", "FEFF00FCD83DDE00")       : Gleich(Lesen("be.txt"), "ü😀", "UTF-16 BE")
  Bytes("win.txt", "84FC9380")              : Gleich(Lesen("win.txt"), "„ü“€", "Windows-1252")
  Datei("leer.txt")                         : Gleich(Lesen("leer.txt"), "", "leere Datei")
  Bytes("nul.txt", "610062")
  Gleich(BfTextLesen(W + "/nul.txt", @st, @fehler), "", "NUL-Byte: kein Text")
  Assert(Bool(fehler\s <> ""), "NUL-Byte wird gemeldet")
EndProcedureUnit

ProcedureUnit Formatdatei_und_Vorgaben()
  Protected f.BriefFormat, i
  Protected Dim kaputt.s(3)
  kaputt(0) = "{kaputt" : kaputt(1) = "[1,2]" : kaputt(3) = ~"{\"Art\":7,\"Schrift\":\"Comic\",\"Groesse\":99,\"Tab\":-5,\"Rechts\":\"nein\"}"
  kaputt(2) = ""
  For i = -1 To 3
    f\Art = 1 : f\Schrift = "mono" : f\Groesse = 14 : f\Tab = 40
    AddElement(f\Rechts())
    If i >= 0 : Datei(".a.txt.format", kaputt(i)) : EndIf         ; i = -1: Datei fehlt
    BfFormatLaden(W + "/a.txt", @f)
    Gleich(Str(f\Art) + " " + f\Schrift + " " + Str(f\Groesse) + " " + Str(f\Tab) + " " + Str(ListSize(f\Rechts())), "0 sans 11 20 0", "Vorgaben, Fall " + Str(i))
  Next
  f\Art = 1 : f\Schrift = "serif" : f\Groesse = 12 : f\Tab = 30
  AddElement(f\Rechts()) : f\Rechts()\Zeile = 4 : f\Rechts()\Pruef = "abc"
  Datei(".a.txt.format", BfFormatText(@f)) : BfVorgaben(@f)
  Assert(BfFormatLaden(W + "/a.txt", @f), "gültige Datei")
  Gleich(Str(f\Art) + " " + f\Schrift + " " + Str(f\Groesse) + " " + Str(f\Tab) + " " + Str(ListSize(f\Rechts())), "1 serif 12 30 1", "zurückgelesen")
  Assert(Bool(FirstElement(f\Rechts()) And f\Rechts()\Zeile = 4 And f\Rechts()\Pruef = "abc"), "rechtsbündige Zeile")
EndProcedureUnit

ProcedureUnit Rechtsbuendig_wiederfinden()
  Protected f.BriefFormat, NewMap r.i(), text.s = ~"oben\nDatum\nMitte\n\nOrt"
  r("1") = 1 : r("4") = 1 : BfRechtsMerken(@f, text, r())
  BfRechtsFinden(@f, text, r())                     : Gleich(Nummern(r()), "1,4", "unverändert")
  BfRechtsFinden(@f, ~"neu\nneu\n" + text, r())     : Gleich(Nummern(r()), "3,6", "Zeilen eingefügt")
  BfRechtsFinden(@f, ~"Datum\nMitte\n\nOrt", r())   : Gleich(Nummern(r()), "0,3", "Zeile gelöscht")
  BfRechtsFinden(@f, ~"oben\nanders\nOrt", r())     : Gleich(Nummern(r()), "2", "geänderte Zeile bleibt links")
  BfRechtsFinden(@f, "", r())                       : Gleich(Nummern(r()), "", "leerer Text")
EndProcedureUnit

ProcedureUnit Zwei_gleiche_rechte_Zeilen()
  Protected f.BriefFormat, NewMap r.i()
  r("1") = 1 : r("2") = 1 : BfRechtsMerken(@f, ~"a\ngleich\ngleich", r())
  BfRechtsFinden(@f, ~"neu\na\ngleich\ngleich", r())
  Gleich(Nummern(r()), "2,3", "beide bleiben rechts")
EndProcedureUnit

; === Vorlage, Teile, Namen ===============================================================================================
ProcedureUnit Teile_eines_Briefs()
  Gleich(Teile(~"Ich\nWeg 1\n\nDu\nGasse 2\n\nDatum\nBetreff", 6), "1 3 4 6", "vollständig")
  Gleich(Teile(~"Ich\n\nDatum\n\nBetreff", 2), "0 -1 -1 2", "das Datum ist kein Empfänger")
  Gleich(Teile(~"Ich\n\nDu\nDatum", 3), "0 2 2 3", "Datum direkt unter dem Empfänger")
  Gleich(Teile(~"\n\nIch\n \t\nDu"), "2 4 4 5", "Leerzeilen vorn, Zeile aus Leerraum trennt")
  Gleich(Teile(""), "-1 -1 -1 1", "leer")
EndProcedureUnit

ProcedureUnit Vorlage()
  Protected f.BriefFormat, von.Integer, laenge.Integer, t.s, NewMap r.i(), d.q = Date(2026, 3, 7, 12, 0, 0)
  BfVorgaben(@f)
  t = BfVorlage(~"\r\nAnna Ärmel\r\n\r\n\r\nWeg 1\r\n", d, @f, @von, @laenge)
  Assert(StartsWith(t, ~"Anna Ärmel\nWeg 1\n\n"), "Absender ohne Leerzeilen")
  Gleich(Mid(t, von\i + 1, laenge\i), #Bf_PlatzName$ + #LF$ + #Bf_PlatzStrasse$ + #LF$ + #Bf_PlatzOrt$, "Empfänger markiert")
  Assert(EndsWith(t, ~"Anna Ärmel\n"), "Unterschrift")
  Zahl(f\Art, 1, "Brief")
  BfRechtsFinden(@f, t, r())
  Gleich(StringField(t, Val(Nummern(r())) + 1, #LF$), "7. März 2026", "Datum rechts")
  Assert(BfPlatzhalterDrin(t), "Platzhalter noch drin")
  Assert(Bool(Not BfPlatzhalterDrin("Betreff: Miete")), "ausgefüllt")
  Gleich(BfNamensvorschlag(t, @f, d), "Brief 2026-03-07", "Platzhalter ist kein Betreff")
  Gleich(BfNamensvorschlag(ReplaceString(t, ~"\nBetreff\n", ~"\nBetreff: Miete 1/2\n"), @f, d), "Miete 1-2", "Betreff")
  t = BfVorlage("", d, @f, @von, @laenge)
  Assert(StartsWith(t, ~"Dein Name\n"), "ohne Absender")
EndProcedureUnit

ProcedureUnit Namensvorschlag()
  Gleich(Vorschlag(~"\n  Einkauf: Obst/Gemüse\\Brot \nzwei"), "Einkauf- Obst-Gemüse-Brot", "Schrägstriche und Doppelpunkt")
  Gleich(Vorschlag("..geheim."), "geheim", "Punkte am Rand")
  Gleich(Vorschlag(~"Was? „Hier“ <*|> 😀"), "Was Hier 😀", "verbotene Zeichen, Emoji bleibt")
  Gleich(Vorschlag(""), "Notiz 2026-03-07", "leere Notiz")
  Gleich(Vorschlag(~"Ich\n\nDu\n\n", 1), "Brief 2026-03-07", "Brief ohne Betreff")
  Gleich(Vorschlag("Ich", 1), "Brief 2026-03-07", "nur der Absender")
  Gleich(Vorschlag("", 1), "Brief 2026-03-07", "leerer Brief")
  Assert(Bool(Len(Vorschlag(StrRepeat("wort ", 40))) <= 80), "gekürzt")
  Gleich(Left(Vorschlag(". .versteckt"), 1), "v", "nie ein Punkt am Anfang")
EndProcedureUnit

; === Ordner und Entwurf ==================================================================================================
ProcedureUnit Umbenennen_FreierName_Liste()
  Protected NewList b.BriefEintrag(), aus.s
  Datei("alt.txt", "A") : Datei(".alt.txt.format", "FA") : Datei("da.txt", "B") : Datei(".da.txt.format", "FB")
  Zahl(BfUmbenennen(W + "/alt.txt", W + "/da.txt"), #SYS_EEXIST, "belegt")
  Gleich(Inhalt("alt.txt") + Inhalt("da.txt") + Inhalt(".alt.txt.format") + Inhalt(".da.txt.format"), "ABFAFB", "nichts überschrieben")
  Zahl(BfUmbenennen(W + "/alt.txt", W + "/neu.txt"), 0, "umbenennen")
  Gleich(Eintraege(), ".da.txt.format|.neu.txt.format|da.txt|neu.txt", "Formatdatei geht mit")
  Gleich(BfFreierName(W, "frei"), "frei", "frei")
  Datei("da 2.txt")
  Gleich(BfFreierName(W, "da"), "da 3", "nächste Nummer")
  Datei("bild.jpg") : Datei(".weg.txt") : CreateDirectory(W + "/ordner.txt") : Datei("GROSS.TXT")
  SetFileDate(W + "/neu.txt", #PB_Date_Modified, Date(2020, 1, 1, 0, 0, 0))
  SetFileDate(W + "/da.txt", #PB_Date_Modified, Date(2024, 1, 1, 0, 0, 0))
  SetFileDate(W + "/da 2.txt", #PB_Date_Modified, Date(2022, 1, 1, 0, 0, 0))
  SetFileDate(W + "/GROSS.TXT", #PB_Date_Modified, Date(2021, 1, 1, 0, 0, 0))
  Assert(BfListe(W, b()), "lesbar")
  ForEach b() : aus + b()\Name + "|" : Next
  Gleich(aus, "da|da 2|GROSS|neu|", "nur .txt, neueste zuerst")
  Assert(Bool(Not BfListe(W + "/fehlt", b()) And ListSize(b()) = 0), "Ordner fehlt")
EndProcedureUnit

ProcedureUnit Entwurf()
  Protected e.BriefEntwurf, l.BriefEntwurf, st.SysStat, s.SysStat
  e\Pfad = "/a/Brief ü.txt" : e\Text = ~"Zeile\n\tzwei 😀 \"x\"" : e\Stand = "1:2:3:4" : BfVorgaben(@e\Format) : e\Format\Art = 1 : e\Format\Groesse = 14
  Assert(Bool(Not BfEntwurfLesen(W + "/e.json", @l)), "keiner da")
  Assert(BfEntwurfSchreiben(W + "/e.json", @e), "schreiben")
  Assert(BfEntwurfSchreiben(W + "/e.json", @e), "ersetzen")
  Assert(SysInfo(W + "/e.json", @st), "vorhanden")
  Zahl(st\Mode & $1FF, $180, "Rechte 0600")
  Assert(BfEntwurfLesen(W + "/e.json", @l), "lesen")
  Gleich(l\Pfad + l\Text + l\Stand + Str(l\Format\Art) + Str(l\Format\Groesse), e\Pfad + e\Text + e\Stand + "114", "zurück")
  BfStandLesen(l\Stand, @s) : Gleich(BfStandText(@s), "1:2:3:4", "Stand")
  Datei("e.json", "{kaputt")
  Assert(Bool(Not BfEntwurfLesen(W + "/e.json", @l)), "kaputt")
  Gleich(Eintraege(), "e.json", "keine Zwischendateien")
EndProcedureUnit

; === Satz ================================================================================================================
ProcedureUnit Satz_Anschriftfeld_und_rechts()
  Protected f.BriefFormat, NewList s.SatzTeil(), NewMap r.i(), text.s = ~"Ich\nWeg 1\n\nEmpfang\nGasse 2\n\nDatum\n\nBetreff", gefunden
  BfVorgaben(@f) : f\Art = 1 : r("6") = 1 : BfRechtsMerken(@f, text, r())
  Zahl(BsSetzen(text, @f, s()), 1, "eine Seite")
  ForEach s()
    Select s()\Text
      Case "Empfang"
        Assert(Bool(Abs(s()\X - 25) < 0.01 And Abs(s()\Y - 62.7) < 0.01), "Empfänger bei 25/62,7") : gefunden + 1
      Case "Datum"
        Assert(Bool(Abs(RechtesEnde(@s(), f\Schrift) - 190) < 0.1), "Datum endet bei 190: " + StrD(RechtesEnde(@s(), f\Schrift), 2))
        Assert(Bool(s()\Y >= 98.49), "Text nicht vor 98,5") : gefunden + 1
      Case "Betreff"
        Assert(Bool(s()\Y >= 98.49), "Text nicht vor 98,5") : gefunden + 1
    EndSelect
  Next
  Zahl(gefunden, 3, "alle Zeilen gesetzt")
  ImRahmen(s(), f\Schrift, "Brief")
EndProcedureUnit

ProcedureUnit Satz_Umbruch_und_Seiten()
  Protected f.BriefFormat, NewList s.SatzTeil(), wort.s = StrRepeat("abcdefghij", 30), aus.s, seiten, i, schrift.s
  BfVorgaben(@f)
  For i = 0 To 2
    schrift = StringField("sans|serif|mono", i + 1, "|") : f\Schrift = schrift
    BsSetzen(wort + " " + StrRepeat("Wort und ", 60), @f, s())
    ImRahmen(s(), schrift, "langes Wort " + schrift)
  Next
  BsSetzen(wort, @f, s()) : ForEach s() : aus + s()\Text : Next
  Gleich(aus, wort, "beim Trennen geht nichts verloren")
  Assert(Bool(ListSize(s()) > 1), "getrennt")
  seiten = BsSetzen(StrRepeat(~"Zeile\n", 150), @f, s())
  Assert(Bool(seiten >= 3), "mehrere Seiten")
  Zahl(ListSize(s()), 150, "keine Zeile verloren")
  ImRahmen(s(), f\Schrift, "viele Zeilen")
  Zahl(BsSetzen("x" + StrRepeat(#LF$, 200), @f, s()), 1, "Leerzeilen am Ende geben kein leeres Blatt")
EndProcedureUnit

; Eingerückte Zeile: das Wort passt für sich aufs Blatt, hinter den Tabs aber nicht mehr
ProcedureUnit Satz_langes_Wort_nach_Tab()
  Protected f.BriefFormat, NewList s.SatzTeil()
  BfVorgaben(@f)
  BsSetzen(StrRepeat(#TAB$, 6) + "Donaudampfschifffahrtsgesellschaft", @f, s())
  ImRahmen(s(), f\Schrift, "Wort nach Tabs")
EndProcedureUnit
