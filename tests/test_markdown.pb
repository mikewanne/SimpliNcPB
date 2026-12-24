; Tests für src/kern/markdown.pbi (reine Blöcke und Auszeichnungen)
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/markdown.pbi"

Procedure GleichS(ist.s, soll.s, was.s = "")
  Assert(Bool(ist = soll), was + ": [" + ist + "] statt [" + soll + "]")
EndProcedure
Procedure GleichI(ist.i, soll.i, was.s = "")
  Assert(Bool(ist = soll), was + ": " + Str(ist) + " statt " + Str(soll))
EndProcedure
Procedure.s BlockText(*b.MdBlock)
  If FirstElement(*b\Zellen()) : ProcedureReturn *b\Zellen()\Text : EndIf
  ProcedureReturn ""
EndProcedure
Procedure.s ZellText(*b.MdBlock, nr.i)
  Protected i
  ResetList(*b\Zellen())
  While NextElement(*b\Zellen())
    If i = nr : ProcedureReturn *b\Zellen()\Text : EndIf
    i + 1
  Wend
  ProcedureReturn ""
EndProcedure
Procedure.s Stile(*b.MdBlock, nr.i = 0)
  Protected i, t.s, *z.MdZelle
  ResetList(*b\Zellen())
  While NextElement(*b\Zellen())
    If i = nr
      *z = @*b\Zellen()
      ResetList(*z\Stile())
      While NextElement(*z\Stile())
        t + Str(*z\Stile()\Start) + "," + Str(*z\Stile()\Laenge) + "," + Str(*z\Stile()\Bits)
        If *z\Stile()\Ziel <> "" : t + "," + *z\Stile()\Ziel : EndIf
        t + "|"
      Wend
    EndIf
    i + 1
  Wend
  ProcedureReturn t
EndProcedure

ProcedureUnit Titel_ATX_und_setext()
  Protected d.MdDokument
  MdLesen("# Eins" + #LF$ + "Zwei" + #LF$ + "===" + #LF$ + "Drei" + #LF$ + "---" + #LF$ + "#kein" + #LF$ + "## Schluss ##" + #LF$ + #LF$ + "---", @d)
  GleichI(ListSize(d\Bloecke()), 6, "Anzahl Blöcke")
  SelectElement(d\Bloecke(), 0)
  GleichI(d\Bloecke()\Art, #Md_Titel) : GleichI(d\Bloecke()\Ebene, 1) : GleichS(BlockText(@d\Bloecke()), "Eins", "ATX")
  SelectElement(d\Bloecke(), 1)
  GleichI(d\Bloecke()\Art, #Md_Titel) : GleichI(d\Bloecke()\Ebene, 1) : GleichS(BlockText(@d\Bloecke()), "Zwei", "unterstrichen mit =")
  SelectElement(d\Bloecke(), 2)
  GleichI(d\Bloecke()\Art, #Md_Titel) : GleichI(d\Bloecke()\Ebene, 2) : GleichS(BlockText(@d\Bloecke()), "Drei", "unterstrichen mit -")
  SelectElement(d\Bloecke(), 3)
  GleichI(d\Bloecke()\Art, #Md_Absatz) : GleichS(BlockText(@d\Bloecke()), "#kein", "ohne Leerzeichen kein Titel")
  SelectElement(d\Bloecke(), 4)
  GleichI(d\Bloecke()\Art, #Md_Titel) : GleichI(d\Bloecke()\Ebene, 2) : GleichS(BlockText(@d\Bloecke()), "Schluss", "schließende Rauten")
  SelectElement(d\Bloecke(), 5)
  GleichI(d\Bloecke()\Art, #Md_Linie) : GleichI(d\Bloecke()\Tiefe, 0)
EndProcedureUnit

ProcedureUnit Auszeichnungen_fett_kursiv_beides_durch()
  Protected d.MdDokument
  MdLesen("**fett** *kursiv* ***beides*** ~~weg~~", @d)
  GleichI(ListSize(d\Bloecke()), 1)
  FirstElement(d\Bloecke())
  GleichS(BlockText(@d\Bloecke()), "fett kursiv beides weg", "Text ohne Sternchen")
  GleichS(Stile(@d\Bloecke()), "0,4,1|5,6,2|12,6,3|19,3,8|", "Fett, Kursiv, beides, Durch")
EndProcedureUnit

ProcedureUnit Unterstrich_in_Woertern_bleibt_Text()
  Protected d.MdDokument
  MdLesen("snake_case und foo_bar_baz", @d)
  GleichI(ListSize(d\Bloecke()), 1)
  FirstElement(d\Bloecke())
  GleichS(BlockText(@d\Bloecke()), "snake_case und foo_bar_baz", "Unterstriche bleiben")
  GleichS(Stile(@d\Bloecke()), "", "keine Auszeichnung")
EndProcedureUnit

ProcedureUnit Code_inline_und_Block_ohne_Auszeichnung()
  Protected d.MdDokument
  MdLesen("Text `a **b** _c_` Ende", @d)
  GleichI(ListSize(d\Bloecke()), 1)
  FirstElement(d\Bloecke())
  GleichS(BlockText(@d\Bloecke()), "Text a **b** _c_ Ende", "Inline-Code roh")
  GleichS(Stile(@d\Bloecke()), "5,11,4|", "nur der Code ist ausgezeichnet")
  MdLesen("```pb" + #LF$ + "**fett** _kursiv_" + #LF$ + "`x`" + #LF$ + "```", @d)
  GleichI(ListSize(d\Bloecke()), 1, "Codeblock als ein Block")
  FirstElement(d\Bloecke())
  GleichI(d\Bloecke()\Art, #Md_Code)
  GleichS(BlockText(@d\Bloecke()), "**fett** _kursiv_" + #LF$ + "`x`", "Zeilen roh verbunden")
  GleichS(Stile(@d\Bloecke()), "", "keine Stile im Codeblock")
EndProcedureUnit

ProcedureUnit Verschachtelte_Listen_mit_Absatz_im_Punkt()
  Protected d.MdDokument
  MdLesen("- eins" + #LF$ + "  - zwei" + #LF$ + #LF$ + "    weiter", @d)
  GleichI(ListSize(d\Bloecke()), 3)
  SelectElement(d\Bloecke(), 0) : GleichI(d\Bloecke()\Art, #Md_Absatz) : GleichI(d\Bloecke()\Tiefe, 1) : GleichS(d\Bloecke()\Marke, "•") : GleichS(BlockText(@d\Bloecke()), "eins")
  SelectElement(d\Bloecke(), 1) : GleichI(d\Bloecke()\Tiefe, 2) : GleichS(d\Bloecke()\Marke, "•") : GleichS(BlockText(@d\Bloecke()), "zwei")
  SelectElement(d\Bloecke(), 2) : GleichI(d\Bloecke()\Art, #Md_Absatz) : GleichI(d\Bloecke()\Tiefe, 2) : GleichS(d\Bloecke()\Marke, "", "Folgeabsatz ohne Marke") : GleichS(BlockText(@d\Bloecke()), "weiter")
EndProcedureUnit

ProcedureUnit Aufgaben_kasten()
  Protected d.MdDokument
  MdLesen("- [ ] offen" + #LF$ + "- [x] erledigt" + #LF$ + "- [X] gross", @d)
  GleichI(ListSize(d\Bloecke()), 3)
  SelectElement(d\Bloecke(), 0) : GleichS(d\Bloecke()\Marke, "☐") : GleichS(BlockText(@d\Bloecke()), "offen")
  SelectElement(d\Bloecke(), 1) : GleichS(d\Bloecke()\Marke, "☑") : GleichS(BlockText(@d\Bloecke()), "erledigt")
  SelectElement(d\Bloecke(), 2) : GleichS(d\Bloecke()\Marke, "☑") : GleichS(BlockText(@d\Bloecke()), "gross")
EndProcedureUnit

ProcedureUnit Nummerierte_Liste_mit_Startzahl()
  Protected d.MdDokument
  MdLesen("5. fünf" + #LF$ + "   - unter" + #LF$ + "6. sechs", @d)
  GleichI(ListSize(d\Bloecke()), 3)
  SelectElement(d\Bloecke(), 0) : GleichI(d\Bloecke()\Tiefe, 1) : GleichS(d\Bloecke()\Marke, "5.") : GleichS(BlockText(@d\Bloecke()), "fünf")
  SelectElement(d\Bloecke(), 1) : GleichI(d\Bloecke()\Tiefe, 2) : GleichS(d\Bloecke()\Marke, "•") : GleichS(BlockText(@d\Bloecke()), "unter")
  SelectElement(d\Bloecke(), 2) : GleichI(d\Bloecke()\Tiefe, 1) : GleichS(d\Bloecke()\Marke, "6.") : GleichS(BlockText(@d\Bloecke()), "sechs")
EndProcedureUnit

ProcedureUnit Zitate_und_Hinweis()
  Protected d.MdDokument
  MdLesen("> Eins" + #LF$ + "> Zwei" + #LF$ + #LF$ + "> > tief" + #LF$ + #LF$ + "> [!WARNING]" + #LF$ + "> Achtung", @d)
  GleichI(ListSize(d\Bloecke()), 4)
  SelectElement(d\Bloecke(), 0) : GleichI(d\Bloecke()\Zitat, 1) : GleichS(BlockText(@d\Bloecke()), "Eins Zwei")
  SelectElement(d\Bloecke(), 1) : GleichI(d\Bloecke()\Zitat, 2) : GleichS(BlockText(@d\Bloecke()), "tief")
  SelectElement(d\Bloecke(), 2) : GleichI(d\Bloecke()\Zitat, 1) : GleichS(BlockText(@d\Bloecke()), "Warnung") : GleichS(Stile(@d\Bloecke()), "0,7,1|", "Hinweis fett")
  SelectElement(d\Bloecke(), 3) : GleichI(d\Bloecke()\Zitat, 1) : GleichS(BlockText(@d\Bloecke()), "Achtung")
EndProcedureUnit

ProcedureUnit Tabelle_Ausrichtung_und_Pipe()
  Protected d.MdDokument
  MdLesen("| A | B | C |" + #LF$ + "|:--|:-:|--:|" + #LF$ + "| 1 | 2 | 3 |" + #LF$ + "| a \| b | **f** | 3 |", @d)
  GleichI(ListSize(d\Bloecke()), 1)
  FirstElement(d\Bloecke())
  GleichI(d\Bloecke()\Art, #Md_Tabelle)
  GleichI(d\Bloecke()\Spalten, 3)
  GleichS(d\Bloecke()\Ausrichtung, "lcr", "links, Mitte, rechts")
  GleichI(ListSize(d\Bloecke()\Zellen()), 9, "Kopf und zwei Reihen")
  GleichS(ZellText(@d\Bloecke(), 0), "A") : GleichS(ZellText(@d\Bloecke(), 1), "B") : GleichS(ZellText(@d\Bloecke(), 2), "C")
  GleichS(ZellText(@d\Bloecke(), 3), "1") : GleichS(ZellText(@d\Bloecke(), 4), "2") : GleichS(ZellText(@d\Bloecke(), 5), "3")
  GleichS(ZellText(@d\Bloecke(), 6), "a | b", "maskierter senkrechter Strich")
  GleichS(ZellText(@d\Bloecke(), 7), "f") : GleichS(Stile(@d\Bloecke(), 7), "0,1,1|", "Auszeichnung in Zelle")
  GleichS(ZellText(@d\Bloecke(), 8), "3")
EndProcedureUnit

ProcedureUnit Links_inline_Verweis_und_nackt()
  Protected d.MdDokument
  MdLesen("[Text](https://example.com " + Chr(34) + "Titel" + Chr(34) + ") und [zwei](bild%20x.png#a) und [ref][Marke] und [Marke] und https://beispiel.de/pfad, ende und <mail@example.de>" + #LF$ + #LF$ + "[Marke]: https://ref.example/x", @d)
  GleichI(ListSize(d\Bloecke()), 1, "Verweiszeile wird kein Block")
  FirstElement(d\Bloecke())
  GleichS(BlockText(@d\Bloecke()), "Text und zwei und ref und Marke und https://beispiel.de/pfad, ende und mail@example.de")
  GleichS(Stile(@d\Bloecke()), "0,4,16,https://example.com|9,4,16,bild%20x.png#a|18,3,16,https://ref.example/x|26,5,16,https://ref.example/x|36,24,16,https://beispiel.de/pfad|71,15,16,mailto:mail@example.de|")
EndProcedureUnit

ProcedureUnit HTML_Tags_und_Kommentare()
  Protected d.MdDokument
  MdLesen("Text <b>fett</b> und <i>kursiv</i>" + #LF$ + #LF$ + "a<!-- weg -->b" + #LF$ + #LF$ + "eins" + #LF$ + #LF$ + "<!--" + #LF$ + "geheim" + #LF$ + "-->" + #LF$ + #LF$ + "zwei", @d)
  GleichI(ListSize(d\Bloecke()), 4)
  SelectElement(d\Bloecke(), 0) : GleichS(BlockText(@d\Bloecke()), "Text fett und kursiv") : GleichS(Stile(@d\Bloecke()), "5,4,1|14,6,2|")
  SelectElement(d\Bloecke(), 1) : GleichS(BlockText(@d\Bloecke()), "ab", "HTML-Kommentar inline entfernt")
  SelectElement(d\Bloecke(), 2) : GleichS(BlockText(@d\Bloecke()), "eins")
  SelectElement(d\Bloecke(), 3) : GleichS(BlockText(@d\Bloecke()), "zwei", "Kommentar über mehrere Zeilen entfernt")
EndProcedureUnit

ProcedureUnit YAML_Kopf_und_leerer_Text()
  Protected d.MdDokument
  MdLesen("", @d)
  GleichI(ListSize(d\Bloecke()), 0, "leerer Text ohne Blöcke")
  MdLesen("---" + #LF$ + "title: Test" + #LF$ + "tags: a, b" + #LF$ + "---" + #LF$ + "# Hallo", @d)
  GleichI(ListSize(d\Bloecke()), 2)
  SelectElement(d\Bloecke(), 0) : GleichI(d\Bloecke()\Art, #Md_Code) : GleichS(BlockText(@d\Bloecke()), "title: Test" + #LF$ + "tags: a, b") : GleichS(Stile(@d\Bloecke()), "")
  SelectElement(d\Bloecke(), 1) : GleichI(d\Bloecke()\Art, #Md_Titel) : GleichI(d\Bloecke()\Ebene, 1) : GleichS(BlockText(@d\Bloecke()), "Hallo")
EndProcedureUnit

ProcedureUnit Nicht_geschlossener_Codeblock()
  Protected d.MdDokument
  MdLesen("```" + #LF$ + "**roh** _kursiv_" + #LF$ + "`x`", @d)
  GleichI(ListSize(d\Bloecke()), 1)
  FirstElement(d\Bloecke())
  GleichI(d\Bloecke()\Art, #Md_Code)
  GleichS(BlockText(@d\Bloecke()), "**roh** _kursiv_" + #LF$ + "`x`")
  GleichS(Stile(@d\Bloecke()), "", "keine Auszeichnung")
EndProcedureUnit

ProcedureUnit Sehr_lange_Zeile_schnell()
  Protected d.MdDokument, s.s, t0, dauer
  s = StrRepeat("*", 20000)
  t0 = ElapsedMilliseconds()
  MdLesen("Anfang " + s + " Ende", @d)
  dauer = ElapsedMilliseconds() - t0
  Assert(dauer < 2000, "20000 Sternchen zu langsam: " + Str(dauer) + " ms")
  GleichI(ListSize(d\Bloecke()), 1)
  FirstElement(d\Bloecke())
  GleichI(Len(BlockText(@d\Bloecke())), 20012, "Länge Sternchen")
  GleichS(Left(BlockText(@d\Bloecke()), 7), "Anfang ", "Anfang")
  GleichS(Right(BlockText(@d\Bloecke()), 5), " Ende", "Ende")
  GleichS(Stile(@d\Bloecke()), "", "Sternchen bleiben Text")
  s = StrRepeat("[", 20000)
  t0 = ElapsedMilliseconds()
  MdLesen(s, @d)
  dauer = ElapsedMilliseconds() - t0
  Assert(dauer < 2000, "20000 eckige Klammern zu langsam: " + Str(dauer) + " ms")
  GleichI(ListSize(d\Bloecke()), 1)
  FirstElement(d\Bloecke())
  GleichI(Len(BlockText(@d\Bloecke())), 20000, "Länge Klammern")
  GleichS(Stile(@d\Bloecke()), "", "Klammern bleiben Text")
EndProcedureUnit

ProcedureUnit Ziele_Pfade_und_Anker()
  GleichI(MdZielArt("https://example.com/a"), #MdZ_Netz)
  GleichI(MdZielArt("http://example.com"), #MdZ_Netz)
  GleichI(MdZielArt("mailto:a@b.de"), #MdZ_Netz)
  GleichI(MdZielArt("#abschnitt"), #MdZ_Marke)
  GleichI(MdZielArt("bild.png"), #MdZ_Datei)
  GleichI(MdZielArt("unter/tiefe.md"), #MdZ_Datei)
  GleichI(MdZielArt("javascript:alert(1)"), #MdZ_Nichts)
  GleichI(MdZielArt("file:///etc/passwd"), #MdZ_Nichts)
  GleichI(MdZielArt("a" + Chr(7) + "b.png"), #MdZ_Nichts, "Steuerzeichen")
  GleichI(MdZielArt(""), #MdZ_Nichts)
  GleichS(MdZielPfad("bild%20eins.png", "/Doku/Seite"), "/Doku/Seite/bild eins.png")
  GleichS(MdZielPfad("unter/a.md#stelle", "/Doku/Seite"), "/Doku/Seite/unter/a.md")
  GleichS(MdZielPfad("frage.html?x=1#y", "/Doku"), "/Doku/frage.html")
  GleichS(MdZielPfad("/abs//pfad%20x", "/Doku"), "/abs/pfad x")
  GleichS(MdZielPfad("../b/./c.md", "/Doku/Seite"), "/Doku/b/c.md")
  GleichS(MdZielPfad("../../../../x.md", "/Doku/Seite"), "/x.md", "nie über die Wurzel hinaus")
  GleichS(MdAnker("Überschrift Eins!"), "überschrift-eins")
  GleichS(MdAnker("  A_b-c: D  "), "a_b-c-d")
  GleichS(MdAnker("Titel mit Umlaut: äöü"), "titel-mit-umlaut-äöü")
EndProcedureUnit

; Viele lange Bildnamen, direkt danach ein langer Lauf Rückstriche: früher schrieb das über den Puffer hinaus (Review 23.12.2026)
ProcedureUnit Puffer_wird_nie_ueberschritten()
  Protected z.MdZelle, NewMap refs.s(), roh.s, i, bilder
  refs("r") = "/" + LSet("", 260, "a")
  For bilder = 0 To 40
    roh = "" : For i = 1 To bilder : roh + "![][r]" : Next : roh + LSet("", 1000, "`")
    MdInline(roh, @z, refs())
    Assert(Bool(Len(z\Text) <= Len(roh) * 3 + 1400), Str(bilder) + " Bilder: " + Str(Len(z\Text)) + " Zeichen bei Platz für " + Str(Len(roh) * 3 + 1400))
  Next
EndProcedureUnit
