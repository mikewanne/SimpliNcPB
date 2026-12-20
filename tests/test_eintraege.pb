; PureUnit-Tests für src/kern/eintraege.pbi – ausführen: pb test tests/test_eintraege.pb
XIncludeFile "../src/kern/eintraege.pbi"

; Hängt einen Eintrag ans Ende der Liste.
Procedure TstAdd(List l.Eintrag(), name.s, typ.i, groesse.q = 0, datum.q = 0)
  LastElement(l())
  AddElement(l())
  l()\Name = name
  l()\Typ = typ
  l()\Groesse = groesse
  l()\Datum = datum
EndProcedure

; Namen der Liste in Reihenfolge, durch "|" getrennt.
Procedure.s TstNamen(List l.Eintrag())
  Protected s.s
  ForEach l()
    If s <> "" : s + "|" : EndIf
    s + l()\Name
  Next
  ProcedureReturn s
EndProcedure

Procedure.s TstArt(name.s, typ.i)
  Protected e.Eintrag
  e\Name = name
  e\Typ = typ
  ProcedureReturn EtrArt(@e)
EndProcedure

ProcedureUnit Natuerlich_Zahlen_numerisch()
  Assert(EtrVergleichNatuerlich("datei2", "datei10") = -1, "2 < 10")
  Assert(EtrVergleichNatuerlich("datei10", "datei2") = 1, "10 > 2")
  Assert(EtrVergleichNatuerlich("a9b", "a10a") = -1, "Zahl mitten im Namen")
  Assert(EtrVergleichNatuerlich("v1.2.10", "v1.2.9") = 1, "mehrere Zahlenfolgen")
EndProcedureUnit

ProcedureUnit Natuerlich_ohne_Gross_Klein()
  Assert(EtrVergleichNatuerlich("Datei", "datei") = 0, "gleich")
  Assert(EtrVergleichNatuerlich("ABC", "abd") = -1, "Unterschied entscheidet, nicht die Schreibweise")
  Assert(EtrVergleichNatuerlich("b", "A") = 1, "kleines b nach großem A")
EndProcedureUnit

ProcedureUnit Natuerlich_Gleich_Leer_Praefix()
  Assert(EtrVergleichNatuerlich("", "") = 0, "beide leer")
  Assert(EtrVergleichNatuerlich("", "a") = -1 And EtrVergleichNatuerlich("a", "") = 1, "leer zuerst")
  Assert(EtrVergleichNatuerlich("a", "a1") = -1, "Präfix kürzer zuerst")
  Assert(EtrVergleichNatuerlich("a1", "a1") = 0, "identisch")
EndProcedureUnit

ProcedureUnit Natuerlich_fuehrende_Nullen_und_lange_Zahlen()
  Assert(EtrVergleichNatuerlich("a007", "a8") = -1, "007 < 8")
  Assert(EtrVergleichNatuerlich("a1", "a01") = -1, "gleicher Wert: weniger Nullen zuerst")
  Assert(EtrVergleichNatuerlich("a01", "a1") = 1, "und umgekehrt")
  Assert(EtrVergleichNatuerlich("a01b", "a1a") = 1, "Wert gleich, dann entscheidet der Rest")
  Assert(EtrVergleichNatuerlich("x99999999999999999999", "x100000000000000000000") = -1, "20 Ziffern, über Quad hinaus")
  Assert(EtrVergleichNatuerlich("a0", "a00") = -1, "nur Nullen")
EndProcedureUnit

ProcedureUnit Natuerlich_Ziffer_gegen_Buchstabe()
  Assert(EtrVergleichNatuerlich("1a", "a1") = -1, "Ziffern vor Buchstaben")
  Assert(EtrVergleichNatuerlich("a-1", "a1") = -1, "Zeichen '-' vor Ziffer")
EndProcedureUnit

ProcedureUnit Art_Ordner_Endung_ohne_Endung()
  AssertString(TstArt("Dokumente", #Typ_Ordner), "DIR")
  AssertString(TstArt("Mein.Ordner", #Typ_Ordner), "DIR", "Punkt im Ordnernamen zählt nicht")
  AssertString(TstArt("foto.jpg", #Typ_Datei), "jpg")
  AssertString(TstArt("Foto.JpEg", #Typ_Datei), "jpeg")
  AssertString(TstArt("a.tar.gz", #Typ_Datei), "gz", "nur die letzte Endung")
  AssertString(TstArt("Makefile", #Typ_Datei), "Datei")
  AssertString(TstArt(".bashrc", #Typ_Datei), "Datei", "versteckte Datei ohne Endung")
  AssertString(TstArt("datei.", #Typ_Datei), "Datei", "Punkt am Ende")
  AssertString(TstArt("..", #Typ_Hoch), "")
  Protected app.Eintrag : app\Name = "Safari.app" : app\Typ = #Typ_Datei : app\App = #True
  AssertString(EtrArt(@app), "App", "App-Bündel (Original P-12)")
  AssertString(TstArt("notiz.txt", #Typ_Link), "txt", "Link auf Datei")
  AssertString(TstArt("bärchen.ÄÖ", #Typ_Datei), "äö", "Umlaute")
EndProcedureUnit

ProcedureUnit Sortieren_Name_Ordner_zuerst_Hoch_oben()
  NewList l.Eintrag()
  TstAdd(l(), "zeta.txt", #Typ_Datei)
  TstAdd(l(), "Beta", #Typ_Ordner)
  TstAdd(l(), "..", #Typ_Hoch)
  TstAdd(l(), "alpha.txt", #Typ_Datei)
  TstAdd(l(), "alfa", #Typ_Ordner)
  EtrSortieren(l(), #Spalte_Name, #True)
  AssertString(TstNamen(l()), "..|alfa|Beta|alpha.txt|zeta.txt")
  EtrSortieren(l(), #Spalte_Name, #False)
  AssertString(TstNamen(l()), "..|Beta|alfa|zeta.txt|alpha.txt", "absteigend: .. oben, Ordner vor Dateien")
EndProcedureUnit

ProcedureUnit Sortieren_Name_natuerlich()
  NewList l.Eintrag()
  TstAdd(l(), "datei10", #Typ_Datei)
  TstAdd(l(), "datei2", #Typ_Datei)
  TstAdd(l(), "Datei1", #Typ_Datei)
  EtrSortieren(l(), #Spalte_Name, #True)
  AssertString(TstNamen(l()), "Datei1|datei2|datei10")
EndProcedureUnit

ProcedureUnit Sortieren_Groesse_mit_Gleichstand_nach_Name()
  NewList l.Eintrag()
  TstAdd(l(), "gross", #Typ_Datei, 5000)
  TstAdd(l(), "klein_b", #Typ_Datei, 10)
  TstAdd(l(), "klein_a", #Typ_Datei, 10)
  TstAdd(l(), "mittel", #Typ_Datei, 700)
  EtrSortieren(l(), #Spalte_Groesse, #True)
  AssertString(TstNamen(l()), "klein_a|klein_b|mittel|gross")
  EtrSortieren(l(), #Spalte_Groesse, #False)
  AssertString(TstNamen(l()), "gross|mittel|klein_b|klein_a", "absteigend kehrt auch den Gleichstand um (wie das Vorbild)")
EndProcedureUnit

ProcedureUnit Sortieren_Groesse_Quad_ueber_4_GB()
  NewList l.Eintrag()
  TstAdd(l(), "vier_gb", #Typ_Datei, 4294967296)
  TstAdd(l(), "knapp", #Typ_Datei, 4294967295)
  TstAdd(l(), "zehn_gb", #Typ_Datei, 10737418240)
  EtrSortieren(l(), #Spalte_Groesse, #True)
  AssertString(TstNamen(l()), "knapp|vier_gb|zehn_gb")
EndProcedureUnit

ProcedureUnit Sortieren_Ordner_stehen_bei_Groesse_nach_Name()
  NewList l.Eintrag()
  TstAdd(l(), "datei", #Typ_Datei, 1)
  TstAdd(l(), "b_ordner", #Typ_Ordner, 9999)
  TstAdd(l(), "a_ordner", #Typ_Ordner, 4096)
  EtrSortieren(l(), #Spalte_Groesse, #False)
  AssertString(TstNamen(l()), "b_ordner|a_ordner|datei", "Ordnergröße zählt nicht; Ordner bleiben vorn")
EndProcedureUnit

ProcedureUnit Sortieren_Datum()
  NewList l.Eintrag()
  TstAdd(l(), "neu", #Typ_Datei, 0, Date(2026, 7, 22, 13, 7, 0))
  TstAdd(l(), "alt", #Typ_Datei, 0, Date(1999, 1, 1, 0, 0, 0))
  TstAdd(l(), "mitte", #Typ_Datei, 0, Date(2010, 5, 5, 5, 5, 5))
  TstAdd(l(), "ordner", #Typ_Ordner, 0, Date(2030, 1, 1, 0, 0, 0))
  EtrSortieren(l(), #Spalte_Datum, #True)
  AssertString(TstNamen(l()), "ordner|alt|mitte|neu")
  EtrSortieren(l(), #Spalte_Datum, #False)
  AssertString(TstNamen(l()), "ordner|neu|mitte|alt")
EndProcedureUnit

ProcedureUnit Sortieren_Art_leere_Endung_zuerst()
  NewList l.Eintrag()
  TstAdd(l(), "b.txt", #Typ_Datei)
  TstAdd(l(), "a.png", #Typ_Datei)
  TstAdd(l(), "README", #Typ_Datei)
  TstAdd(l(), "a.txt", #Typ_Datei)
  TstAdd(l(), "x.PNG", #Typ_Datei)
  EtrSortieren(l(), #Spalte_Art, #True)
  AssertString(TstNamen(l()), "README|a.png|x.PNG|a.txt|b.txt", "ohne Endung, PNG (a vor x), TXT (a vor b)")
EndProcedureUnit

ProcedureUnit Sortieren_leer_eins_und_viele_stabil()
  NewList l.Eintrag()
  Protected i.i, ok.i = #True
  EtrSortieren(l(), #Spalte_Name, #True)
  Assert(ListSize(l()) = 0, "leere Liste bleibt leer")
  TstAdd(l(), "einzeln", #Typ_Datei)
  EtrSortieren(l(), #Spalte_Name, #True)
  AssertString(TstNamen(l()), "einzeln")
  ClearList(l())
  For i = 1 To 500                      ; 500 Namen in absteigender Folge einfügen, Kontrolle auf Reihenfolge
    TstAdd(l(), "f" + Str(501 - i), #Typ_Datei)
  Next
  EtrSortieren(l(), #Spalte_Name, #True)
  i = 0
  ForEach l()
    i + 1
    If l()\Name <> "f" + Str(i) : ok = #False : EndIf
  Next
  Assert(ok And ListSize(l()) = 500, "500 Einträge natürlich sortiert, keiner verloren")
  ; Gleiche Schlüssel behalten die alte Reihenfolge (Namen unterscheiden sich nur in Groß/klein)
  ClearList(l())
  TstAdd(l(), "Abc", #Typ_Datei)
  TstAdd(l(), "abc", #Typ_Datei)
  EtrSortieren(l(), #Spalte_Name, #True)
  AssertString(TstNamen(l()), "Abc|abc", "stabil bei Gleichstand")
EndProcedureUnit

ProcedureUnit Sortieren_behaelt_alle_Felder()
  NewList l.Eintrag()
  TstAdd(l(), "b", #Typ_Datei, 123456789012, 42)
  l()\Versteckt = 1
  TstAdd(l(), "a", #Typ_Ordner, 7, 99)
  EtrSortieren(l(), #Spalte_Name, #True)
  FirstElement(l())
  Assert(l()\Name = "a" And l()\Typ = #Typ_Ordner And l()\Groesse = 7 And l()\Datum = 99 And l()\Versteckt = 0, "Ordner a")
  NextElement(l())
  Assert(l()\Name = "b" And l()\Groesse = 123456789012 And l()\Datum = 42 And l()\Versteckt = 1, "Datei b")
EndProcedureUnit

ProcedureUnit Filter_leer_und_enthaelt()
  Assert(EtrFilterPasst("irgendwas.txt", ""), "leer = alles")
  Assert(EtrFilterPasst("irgendwas.txt", "   "), "nur Leerzeichen = leer")
  Assert(EtrFilterPasst("Urlaubsfoto.JPG", "foto"), "enthält, ohne Groß/klein")
  Assert(EtrFilterPasst("Urlaubsfoto.JPG", "BSF"), "mitten im Namen")
  Assert(Not EtrFilterPasst("Urlaubsfoto.JPG", "bild"), "nicht enthalten")
  Assert(EtrFilterPasst("Größe.txt", "GRÖ"), "Umlaut ohne Groß/klein")
  Assert(EtrFilterPasst("a.b", "."), "Punkt ist kein Joker")
EndProcedureUnit

ProcedureUnit Filter_Joker_ueber_den_ganzen_Namen()
  Assert(EtrFilterPasst("foto.jpg", "*.jpg"), "*.jpg")
  Assert(EtrFilterPasst("FOTO.JPG", "*.jpg"), "ohne Groß/klein")
  Assert(Not EtrFilterPasst("foto.jpg.bak", "*.jpg"), "ganzer Name: Ende muss passen")
  Assert(Not EtrFilterPasst("meinfoto.jpg", "foto*"), "ganzer Name: Anfang muss passen")
  Assert(EtrFilterPasst("foto.jpg", "foto*"), "foto*")
  Assert(EtrFilterPasst("foto1.jpg", "foto?.jpg"), "? = genau ein Zeichen")
  Assert(Not EtrFilterPasst("foto.jpg", "foto?.jpg"), "? darf nicht fehlen")
  Assert(Not EtrFilterPasst("foto12.jpg", "foto?.jpg"), "? ist nur eins")
EndProcedureUnit

ProcedureUnit Filter_Joker_Randfaelle()
  Assert(EtrFilterPasst("irgendwas", "*"), "* allein")
  Assert(EtrFilterPasst("", "*"), "* passt auch auf leeren Namen")
  Assert(Not EtrFilterPasst("", "?"), "? braucht ein Zeichen")
  Assert(EtrFilterPasst("abcabc", "a*c"), "Rücksprung: a…c über beide Blöcke")
  Assert(EtrFilterPasst("aXbXXc", "a*b*c"), "mehrere Sterne")
  Assert(EtrFilterPasst("abc", "a**c"), "doppelter Stern")
  Assert(Not EtrFilterPasst("abcd", "a*c"), "Rücksprung findet kein Ende auf c")
  Assert(EtrFilterPasst("mississippi", "m*iss*ppi"), "klassischer Rücksprungfall")
  Assert(Not EtrFilterPasst("ab", "abc*"), "Muster länger als Name")
EndProcedureUnit
