; PureUnit-Tests für src/kern/pfade.pbi – ausführen: pb test tests/test_pfade.pb
XIncludeFile "../src/kern/pfade.pbi"

ProcedureUnit Normal_doppelte_und_abschliessende_Schraegstriche()
  AssertString(PfadNormal("/a//b///c"), "/a/b/c")
  AssertString(PfadNormal("/a/b/"), "/a/b")
  AssertString(PfadNormal("/a/b//"), "/a/b", "mehrere am Ende")
  AssertString(PfadNormal("//a"), "/a", "doppelt am Anfang")
EndProcedureUnit

ProcedureUnit Normal_Wurzel_leer_unveraendert()
  AssertString(PfadNormal("/"), "/")
  AssertString(PfadNormal("///"), "/", "nur Schrägstriche")
  AssertString(PfadNormal(""), "")
  AssertString(PfadNormal("/a/b"), "/a/b", "schon normal")
  AssertString(PfadNormal("/a/../b/./c"), "/a/../b/./c", "kein Auflösen von . und ..")
  AssertString(PfadNormal("/Users/Mike/Übungen/ä ö"), "/Users/Mike/Übungen/ä ö", "Umlaute und Leerzeichen")
EndProcedureUnit

ProcedureUnit Eltern_normale_Faelle()
  AssertString(PfadEltern("/a/b"), "/a")
  AssertString(PfadEltern("/a/b/c.txt"), "/a/b")
  AssertString(PfadEltern("/a/b/"), "/a", "abschließender Schrägstrich stört nicht")
  AssertString(PfadEltern("/a//b"), "/a", "doppelter Schrägstrich stört nicht")
EndProcedureUnit

ProcedureUnit Eltern_Wurzel_und_Sonderfaelle()
  AssertString(PfadEltern("/"), "/", "Wurzel bleibt Wurzel")
  AssertString(PfadEltern("/a"), "/", "direkt unter der Wurzel")
  AssertString(PfadEltern("//"), "/")
  AssertString(PfadEltern("abc"), "", "relativ ohne Eltern")
  AssertString(PfadEltern("a/b"), "a", "relativ")
  AssertString(PfadEltern(""), "")
EndProcedureUnit

ProcedureUnit Verbinden_einfach()
  AssertString(PfadVerbinden("/a", "b"), "/a/b")
  AssertString(PfadVerbinden("/a/", "b"), "/a/b", "kein doppelter Schrägstrich")
  AssertString(PfadVerbinden("/", "b"), "/b", "unter der Wurzel")
  AssertString(PfadVerbinden("/a", "b/c"), "/a/b/c")
  AssertString(PfadVerbinden("/a", "b/"), "/a/b", "abschließender Schrägstrich fällt weg")
  AssertString(PfadVerbinden("/a", "Übung ä.txt"), "/a/Übung ä.txt")
EndProcedureUnit

ProcedureUnit Verbinden_leer_und_absolut()
  AssertString(PfadVerbinden("", "b"), "b")
  AssertString(PfadVerbinden("/a", ""), "/a")
  AssertString(PfadVerbinden("/a/", ""), "/a")
  AssertString(PfadVerbinden("", ""), "")
  AssertString(PfadVerbinden("/a", "/b"), "/b", "absolutes b ersetzt a, wie os.path.join")
EndProcedureUnit

ProcedureUnit Name_letzter_Teil()
  AssertString(PfadName("/a/b.txt"), "b.txt")
  AssertString(PfadName("/a/b/"), "b", "abschließender Schrägstrich")
  AssertString(PfadName("/a"), "a")
  AssertString(PfadName("abc"), "abc", "relativ ohne Schrägstrich")
  AssertString(PfadName("/"), "", "Wurzel hat keinen Namen")
  AssertString(PfadName(""), "")
  AssertString(PfadName("/Users/Mike/Übung ä.txt"), "Übung ä.txt", "Umlaute")
EndProcedureUnit

ProcedureUnit Anzeige_Home_wird_Tilde()
  AssertString(PfadAnzeige("/Users/mike/Doku", "/Users/mike"), "~/Doku")
  AssertString(PfadAnzeige("/Users/mike", "/Users/mike"), "~", "Home selbst")
  AssertString(PfadAnzeige("/Users/mike/", "/Users/mike/"), "~", "abschließende Schrägstriche egal")
  AssertString(PfadAnzeige("/Users/mike/a/b", "/Users/mike"), "~/a/b")
EndProcedureUnit

ProcedureUnit Anzeige_nur_ganze_Ordnernamen_und_Sonderfaelle()
  AssertString(PfadAnzeige("/Users/mikey/Doku", "/Users/mike"), "/Users/mikey/Doku", "mikey ist nicht mike")
  AssertString(PfadAnzeige("/Users", "/Users/mike"), "/Users", "über Home")
  AssertString(PfadAnzeige("/Volumes/X", "/Users/mike"), "/Volumes/X", "anderer Ort")
  AssertString(PfadAnzeige("/Users/mike/Doku", ""), "/Users/mike/Doku", "kein Home bekannt")
  AssertString(PfadAnzeige("/etc/hosts", "/"), "/etc/hosts", "Home = Wurzel ergibt kein ~")
  AssertString(PfadAnzeige("/users/mike/Doku", "/Users/mike"), "/users/mike/Doku", "Schreibweise zählt")
EndProcedureUnit
