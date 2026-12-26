; PureUnit-Tests für src/kern/html.pbi – ausführen: pb test tests/test_html.pb
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/html.pbi"
PureUnitOptions(ThreadOnly, MainCode)

; --- HtmIst ----------------------------------------------------------------------------------------------------------
ProcedureUnit HtmIst_Gross_klein_mit_und_ohne_Strich()
  Assert(HtmIst("html") = #True And HtmIst("HTML") = #True And HtmIst("HtMl") = #True, "html groß und klein")
  Assert(HtmIst("|html|") = #True And HtmIst("htm") = #True And HtmIst("xhtml") = #True, "mit Strichen, htm und xhtml")
  Assert(HtmIst("html|") = #True And HtmIst("|HTML") = #True, "ein Strich vorn oder hinten")
EndProcedureUnit

ProcedureUnit HtmIst_leer_svg_mht_und_HtmAn()
  Assert(HtmIst("") = #False And HtmIst("|") = #False, "leer ist keine Seite")
  Assert(HtmIst("svg") = #False And HtmIst("mht") = #False, "svg und mht sind keine Seite")
  Assert(HtmIst("txt") = #False And HtmIst("htmlx") = #False, "txt und htmlx sind keine Seite")
  Protected aus.i
  HtmAn = #False
  aus = Bool(HtmIst("html") = #False And HtmIst("htm") = #False)
  HtmAn = #True
  Assert(aus, "HtmAn = #False schaltet alles ab")
  Assert(HtmIst("html") = #True, "nach HtmAn = #True wieder an")
EndProcedureUnit

; --- HtmAdresse und HtmPfad ------------------------------------------------------------------------------------------
ProcedureUnit HtmAdresse_Hin_und_Rueckweg()
  Protected pfad.s = "/tmp/Grüße ä #1 100% +?.html 😀"
  Protected adresse.s = "file:///tmp/Gr%C3%BC%C3%9Fe%20%C3%A4%20%231%20100%25%20%2B%3F.html%20%F0%9F%98%80"
  AssertString(HtmAdresse(pfad), adresse, "Leerzeichen, Umlaute, #, ?, %, +, Emoji")
  AssertString(HtmPfad(adresse), pfad, "zurück zum Pfad")
EndProcedureUnit

ProcedureUnit HtmAdresse_mit_Anker()
  AssertString(HtmAdresse("/tmp/eine Datei.html", "#oben"), "file:///tmp/eine%20Datei.html#oben", "Anker wird angehängt")
  AssertString(HtmAdresse("/tmp/a#b.html", "#c"), "file:///tmp/a%23b.html#c", "Raute im Pfad wird verschlüsselt")
  AssertString(HtmPfad(HtmAdresse("/tmp/eine Datei.html", "#oben")), "/tmp/eine Datei.html", "Anker fällt beim Pfad weg")
EndProcedureUnit

ProcedureUnit HtmPfad_localhost_und_fremder_Rechner()
  AssertString(HtmPfad("file:///tmp/a%20b.html"), "/tmp/a b.html", "file:/// ist dieser Rechner")
  AssertString(HtmPfad("file://localhost/tmp/a%20b.html"), "/tmp/a b.html", "localhost ist dieser Rechner")
  AssertString(HtmPfad("file://LOCALHOST/tmp/a.html"), "/tmp/a.html", "localhost groß geschrieben")
  AssertString(HtmPfad("file://fremder/tmp/a.html"), "", "fremder Rechner ergibt leer")
  AssertString(HtmPfad("file://example.org/tmp/a.html"), "", "Beispielrechner ergibt leer")
EndProcedureUnit

ProcedureUnit HtmPfad_http_und_ohne_Schema()
  AssertString(HtmPfad("http://localhost/tmp/a.html"), "", "http ist keine Datei")
  AssertString(HtmPfad("https://example.org/a.html"), "", "https ist keine Datei")
  AssertString(HtmPfad("/tmp/a.html"), "", "Pfad ohne file:// ergibt leer")
  AssertString(HtmPfad("file://"), "", "file:// ohne Pfad ergibt leer")
  AssertString(HtmPfad("file://localhost"), "", "file://localhost ohne Pfad ergibt leer")
EndProcedureUnit

ProcedureUnit HtmPfad_Nullbyte_ist_leer()
  AssertString(HtmPfad("file:///tmp/a%00b.html"), "", "%00 mitten im Pfad ergibt leer")
  AssertString(HtmPfad("file:///tmp/%00"), "", "%00 allein ergibt leer")
EndProcedureUnit

ProcedureUnit HtmPfad_halbe_Prozentzeichen_bleiben()
  AssertString(HtmPfad("file:///tmp/100%.html"), "/tmp/100%.html", "100%.html bleibt stehen")
  AssertString(HtmPfad("file:///tmp/%zz.html"), "/tmp/%zz.html", "%zz bleibt stehen")
  AssertString(HtmPfad("file:///tmp/a%2"), "/tmp/a%2", "halbes Prozentzeichen am Ende bleibt")
EndProcedureUnit

; --- HtmZiel ---------------------------------------------------------------------------------------------------------
ProcedureUnit HtmZiel_Netz_http_https_mailto()
  Protected p.String, a.String
  p\s = "alt" : a\s = "alt"
  Assert(HtmZiel("http://example.org/x", @p, @a) = #HtmZ_Netz, "http ist Netz")
  Assert(Bool(p\s = "" And a\s = ""), "Netz leert Pfad und Anker")
  Assert(HtmZiel("HTTP://example.org/x", @p, @a) = #HtmZ_Netz, "HTTP groß ist Netz")
  Assert(HtmZiel("https://example.org/x", @p, @a) = #HtmZ_Netz, "https ist Netz")
  Assert(HtmZiel("HTTPS://example.org/x", @p, @a) = #HtmZ_Netz, "HTTPS groß ist Netz")
  Assert(HtmZiel("mailto:a@example.org", @p, @a) = #HtmZ_Netz, "mailto ist Netz")
EndProcedureUnit

ProcedureUnit HtmZiel_Nie_javascript_data_ftp_leer()
  Protected p.String, a.String
  Assert(HtmZiel("javascript:alert(1)", @p, @a) = #HtmZ_Nie, "javascript ist Nie")
  Assert(HtmZiel("data:text/html,x", @p, @a) = #HtmZ_Nie, "data ist Nie")
  Assert(HtmZiel("ftp://example.org/a", @p, @a) = #HtmZ_Nie, "ftp ist Nie")
  Assert(HtmZiel("", @p, @a) = #HtmZ_Nie, "leer ist Nie")
  Assert(HtmZiel("   ", @p, @a) = #HtmZ_Nie, "nur Leerzeichen ist Nie")
  Assert(HtmZiel("file://fremder/tmp/a.html", @p, @a) = #HtmZ_Nie, "fremder Rechner ist Nie")
EndProcedureUnit

ProcedureUnit HtmZiel_Zeilenumbruch_ist_Nie()
  Protected p.String, a.String
  Assert(HtmZiel("file:///tmp/a" + Chr(10) + "b.html", @p, @a) = #HtmZ_Nie, "Zeilenumbruch im Text ist Nie")
  Assert(HtmZiel("http://example.org/a" + Chr(13) + "b", @p, @a) = #HtmZ_Nie, "Wagenrücklauf im Text ist Nie")
  Assert(HtmZiel("file:///tmp/a" + Chr(9) + "b.html", @p, @a) = #HtmZ_Nie, "Tabulator im Text ist Nie")
EndProcedureUnit

ProcedureUnit HtmZiel_Datei_mit_Anker()
  Protected p.String, a.String
  Assert(HtmZiel("file:///tmp/Ordner%20%C3%A4.html#unten", @p, @a) = #HtmZ_Datei, "Datei mit Anker ist Datei")
  AssertString(p\s, "/tmp/Ordner ä.html", "Pfad entschlüsselt")
  AssertString(a\s, "#unten", "Anker mit Raute")
  Assert(HtmZiel("  file:///tmp/a.html  ", @p, @a) = #HtmZ_Datei, "Leerzeichen außen stören nicht")
  AssertString(p\s, "/tmp/a.html", "Pfad ohne Anker")
  AssertString(a\s, "", "kein Anker bleibt leer")
EndProcedureUnit

; --- HtmGleich -------------------------------------------------------------------------------------------------------
ProcedureUnit HtmGleich_nur_Anker_verschieden()
  Assert(HtmGleich("file:///tmp/a.html#eins", "file:///tmp/a.html#zwei") = #True, "nur der Anker verschieden")
  Assert(HtmGleich("file:///tmp/a.html", "file:///tmp/a.html#zwei") = #True, "einer mit Anker, einer ohne")
  Assert(HtmGleich("file:///tmp/a.html#eins", "file:///tmp/b.html#eins") = #False, "verschiedene Dateien")
EndProcedureUnit

ProcedureUnit HtmGleich_verschluesselt_und_leer()
  Assert(HtmGleich(HtmAdresse("/tmp/eine Datei.html"), "file:///tmp/eine%20Datei.html") = #True, "verschlüsselt dieselbe Datei")
  Assert(HtmGleich(HtmAdresse("/tmp/Grüße.html"), "file:///tmp/Gr%c3%bc%c3%9fe.html") = #True, "kleine und große Hexziffern")
  Assert(HtmGleich("", "file:///tmp/a.html") = #False, "leer links ist nicht gleich")
  Assert(HtmGleich("file:///tmp/a.html", "") = #False, "leer rechts ist nicht gleich")
  Assert(HtmGleich("", "") = #False, "beide leer ist nicht gleich")
  Assert(HtmGleich("#eins", "file:///tmp/a.html") = #False, "nur Anker ist leer")
  Assert(HtmGleich("#eins", "#zwei") = #False, "nur verschiedene Anker sind leer")
EndProcedureUnit
