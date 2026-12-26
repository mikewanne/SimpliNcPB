; PureUnit-Tests für src/kern/svg.pbi – ausführen: pb test tests/test_svg.pb
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/svg.pbi"
PureUnitOptions(ThreadOnly, MainCode)

; --- Helfer ----------------------------------------------------------------------------------------------------------
; Legt den Text als UTF-8 in den Speicher und ruft SvgAufwand auf. n = -1 heißt ganzer Text, sonst nur n Bytes.
Procedure.i SvgText(text.s, n.i = -1)
  Protected bytes = StringByteLength(text, #PB_UTF8)
  If n < 0 Or n > bytes : n = bytes : EndIf
  Protected *p = UTF8(text)
  Protected wert = SvgAufwand(*p, n)
  If *p : FreeMemory(*p) : EndIf
  ProcedureReturn wert
EndProcedure

; Neun Ebenen, jede mit zehn Verweisen auf die Ebene darunter: 10^9 Rechtecke.
Procedure.s ZehnUse()
  Protected i, j, s.s = "<svg><defs><g id='g0'><rect/></g>"
  For i = 1 To 9
    s + "<g id='g" + Str(i) + "'>"
    For j = 1 To 10 : s + "<use href='#g" + Str(i - 1) + "'/>" : Next
    s + "</g>"
  Next
  s + "</defs><use href='#g9'/></svg>"
  ProcedureReturn s
EndProcedure

; Dasselbe über pattern: p0 ist der Grund, p1…p8 und p sind die neun Ebenen.
Procedure.s ZehnPattern(art.s)
  Protected i, j, q.s = Chr(34), s.s = "<svg><defs><pattern id='p0'><rect/></pattern>"
  For i = 1 To 8
    s + "<pattern id='p" + Str(i) + "'>"
    For j = 1 To 10 : s + "<use href='#p" + Str(i - 1) + "'/>" : Next
    s + "</pattern>"
  Next
  s + "<pattern id='p'>"
  For j = 1 To 10 : s + "<use href='#p8'/>" : Next
  s + "</pattern></defs>"
  If art = "fill"
    s + "<rect fill=" + q + "url(#p)" + q + "/>"
  Else
    s + "<rect style='fill:url(" + q + "#p" + q + ")'/>"
  EndIf
  ProcedureReturn s + "</svg>"
EndProcedure

Procedure Datei(pfad.s, inhalt.s)
  Protected f = CreateFile(#PB_Any, pfad)
  If f : WriteString(f, inhalt, #PB_UTF8) : CloseFile(f) : EndIf
EndProcedure

; --- SvgAufwand ------------------------------------------------------------------------------------------------------
ProcedureUnit SvgAufwand_einfache_Elemente_genau_gezaehlt()
  Assert(SvgText("<svg/>") = 1, "ein leeres Wurzelelement ist eins")
  Assert(SvgText("<svg><g><rect/></g></svg>") = 3, "svg, g und rect sind drei")
  Assert(SvgText("<svg><g><rect/><circle/><path/></g></svg>") = 5, "drei Formen in g sind fünf Elemente")
EndProcedureUnit

ProcedureUnit SvgAufwand_use_zaehlt_sein_Ziel_mit()
  Assert(SvgText("<svg><defs><g id='a'><rect/></g></defs></svg>") = 4, "ohne use: svg, defs, g und rect")
  Assert(SvgText("<svg><defs><g id='a'><rect/></g></defs><use href='#a'/></svg>") = 7, "use zählt sich und das Ziel g+rect noch einmal")
EndProcedureUnit

ProcedureUnit SvgAufwand_zehnfach_use_und_pattern_ist_zu_viel()
  Assert(SvgText(ZehnUse()) = #Svg_Grenze + 1, "zehn use je Ebene über neun Ebenen")
  Assert(SvgText(ZehnPattern("fill")) = #Svg_Grenze + 1, "dasselbe über pattern mit fill-url")
  Assert(SvgText(ZehnPattern("style")) = #Svg_Grenze + 1, "dasselbe über pattern mit style-url")
EndProcedureUnit

ProcedureUnit SvgAufwand_Kreis_ist_zu_viel()
  Assert(SvgText("<svg><g id='a'><use href='#b'/></g><g id='b'><use href='#a'/></g></svg>") = #Svg_Grenze + 1, "zwei Gruppen verweisen im Kreis")
  Assert(SvgText("<svg><use id='a' href='#a'/></svg>") = #Svg_Grenze + 1, "use verweist auf sich selbst")
EndProcedureUnit

ProcedureUnit SvgAufwand_fehlende_id_ist_harmlos()
  Assert(SvgText("<svg><use href='#fehlt'/></svg>") = 2, "use auf fehlende id zählt nur sich selbst")
  Assert(SvgText("<svg><rect fill='url(#nirgends)'/></svg>") = 2, "fill auf fehlende id zählt nur das Rechteck")
EndProcedureUnit

ProcedureUnit SvgAufwand_a_href_zaehlt_nicht_als_Verweis()
  Assert(SvgText("<svg><a href='#x'><rect/></a><g id='x'><rect/></g></svg>") = 5, "a href wird nicht als Verweis gezählt")
EndProcedureUnit

ProcedureUnit SvgAufwand_Verweis_auf_spaetere_id()
  Assert(SvgText("<svg><use href='#x'/><g id='x'><rect/></g></svg>") = 6, "use vor der Definition zählt das Ziel mit")
  Assert(SvgText("<svg><g id='x'><rect/></g><use href='#x'/></svg>") = 6, "die Reihenfolge ändert die Zahl nicht")
EndProcedureUnit

ProcedureUnit SvgAufwand_Praefix_svg_use()
  Assert(SvgText("<svg><defs><g id='a'><rect/></g></defs><svg:use href='#a'/></svg>") = 7, "svg:use zählt wie use")
EndProcedureUnit

ProcedureUnit SvgAufwand_Kommentar_und_CDATA_werden_uebersprungen()
  Assert(SvgText("<svg><!-- <rect/> <use href='#a'/> --><g id='a'><rect/></g></svg>") = 3, "Kommentar mit < darin wird übersprungen")
  Assert(SvgText("<svg><style><![CDATA[ x < rect ]]> </style><rect/></svg>") = 3, "CDATA mit < darin wird übersprungen")
EndProcedureUnit

ProcedureUnit SvgAufwand_DOCTYPE_mit_Namensraum_Entity_ist_harmlos()
  Protected q.s = Chr(34)
  Assert(SvgText("<!DOCTYPE svg [ <!ENTITY ns " + q + "http://www.w3.org/2000/svg" + q + "> ]><svg xmlns='&ns;'><rect/></svg>") = 2, "Namensraum-Entity im DOCTYPE ist harmlos")
EndProcedureUnit

ProcedureUnit SvgAufwand_Entity_mit_Element_oder_href_Entity_ist_zu_viel()
  Protected q.s = Chr(34)
  Assert(SvgText("<!DOCTYPE svg [ <!ENTITY e " + q + "<rect/>" + q + "> ]><svg>&e;</svg>") = #Svg_Grenze + 1, "Entity mit Element darin ist zu viel")
  Assert(SvgText("<svg><use href=" + q + "&#35;a" + q + "/></svg>") = #Svg_Grenze + 1, "href mit &#35; statt # ist zu viel")
  Assert(SvgText("<!DOCTYPE svg [ <!ENTITY e " + q + "#a" + q + "> ]><svg>&e;</svg>") = #Svg_Grenze + 1, "Entity-Wert mit # am Anfang ist zu viel")
EndProcedureUnit

ProcedureUnit SvgAufwand_UTF16_Kennung_ist_zu_viel()
  Protected *p = AllocateMemory(8)
  If *p = 0 : Assert(#False, "Speicher für UTF-16-Probe") : ProcedureReturn : EndIf
  PokeA(*p, $FF) : PokeA(*p + 1, $FE) : PokeA(*p + 2, '<') : PokeA(*p + 3, 's')
  Assert(SvgAufwand(*p, 4) = #Svg_Grenze + 1, "UTF-16 mit FF FE ist zu viel")
  PokeA(*p, $FE) : PokeA(*p + 1, $FF)
  Assert(SvgAufwand(*p, 4) = #Svg_Grenze + 1, "UTF-16 mit FE FF ist zu viel")
  FreeMemory(*p)
EndProcedureUnit

ProcedureUnit SvgAufwand_abgeschnittene_und_leere_Texte_stuerzen_nicht_ab()
  Protected i, n, wert, beispiel.s
  Assert(SvgText("") = 0, "leerer Text ergibt 0")
  Assert(SvgText("   ") = 0, "nur Leerzeichen ergibt 0")
  beispiel = "<?xml version='1.0'?><!DOCTYPE svg [ <!ENTITY ns 'http://www.w3.org/2000/svg'> ]><!-- <rect/> ä --><svg xmlns='&ns;'><defs><pattern id='p'><use href='#q'/></pattern><g id='q'><path d='M0 0'/></g></defs><style><![CDATA[ .a { fill: url(" + Chr(34) + "#p" + Chr(34) + "); } <rect/> ]]></style><rect fill='url(#p)' style='fill:url(" + Chr(34) + "#p" + Chr(34) + ")'/><a href='#q'><circle r='1'/></a><use href='#q'/></svg>"
  n = StringByteLength(beispiel, #PB_UTF8)
  For i = 0 To n
    wert = SvgText(beispiel, i)
    Assert(wert >= 0 And wert <= #Svg_Grenze + 1, "Kürzung auf " + Str(i) + " Bytes bleibt im Bereich")
  Next
  Assert(SvgText(beispiel) > 0, "voller Beispieltext wird gezählt")
EndProcedureUnit

; --- SvgZuViel -------------------------------------------------------------------------------------------------------
ProcedureUnit SvgZuViel_Datei_und_fehlende_Datei()
  Protected W.s = GetTemporaryDirectory() + "simplinc-pb-svg-" + Hex(Random($7FFFFFFF)) + Hex(ElapsedMilliseconds()) + "/"
  If StartsWith(W, GetTemporaryDirectory() + "simplinc-pb-svg-")
    Assert(CreateDirectory(W) <> 0, "Wegwerf-Ordner unter /tmp anlegen")
    Datei(W + "gut.svg", "<svg><g><rect/></g></svg>")
    Assert(SvgZuViel(W + "gut.svg") = #False, "kleine Datei ist nicht zu viel")
    Datei(W + "kreis.svg", "<svg><g id='a'><use href='#a'/></g></svg>")
    Assert(SvgZuViel(W + "kreis.svg") = #True, "Kreis in Datei ist zu viel")
    Assert(SvgZuViel(W + "fehlt.svg") = #True, "fehlende Datei gilt als zu viel")
    DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  Else
    Assert(#False, "Wegwerf-Ordner muss unter /tmp liegen")
  EndIf
EndProcedureUnit
