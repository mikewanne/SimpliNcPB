; Tests für cache.pbi und groessen.pbi (Vorrat: Symbole, gemerkte Größen, Programmbündel).
; Alles liegt in einem Wegwerf-Ordner unter GetTemporaryDirectory() mit Präfix simplinc-pb-vorrat-.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/eintraege.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/kern/leser.pbi"
XIncludeFile "../src/kern/cache.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/groessen.pbi"
PureUnitOptions(ThreadOnly, MainCode)

Global T.s

; --- Helfer ----------------------------------------------------------------------------------------------------------
Procedure Datei(pfad.s, inhalt.s)
  Protected f = CreateFile(#PB_Any, pfad)
  Assert(Bool(f <> 0), "anlegen: " + pfad)
  If inhalt <> "" : WriteString(f, inhalt, #PB_Ascii) : EndIf
  CloseFile(f)
EndProcedure

Procedure Merken(pfad.s, bytes.q, mehr.i = #False)
  Protected *e.GroeErgebnis = AllocateStructure(GroeErgebnis)
  *e\Pfad = pfad : *e\Bytes = bytes : *e\Mehr = mehr
  Assert(GroeFertig(*e), "GroeFertig: neu zeichnen")
EndProcedure

Procedure.i CacheHat(pfad.s)
  Protected NewList g.CacheGroesse()
  ProcedureReturn CacheGroessenLesen("", g(), #True, pfad)
EndProcedure

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Ordner()
  CacheSchliessen()
  ClearMap(GroeBekannt())
  T = GetTemporaryDirectory() + "simplinc-pb-vorrat-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + "/"
  CreateDirectory(T)
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  CacheSchliessen()
  If StartsWith(T, GetTemporaryDirectory() + "simplinc-pb-vorrat-")
    DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

; === Programmsymbole im Cache ==========================================================================================
ProcedureUnit CacheSymbol_Bytes_Marke_und_Sonderzeichen()
  Protected *daten, *zurueck, marke.String
  Assert(CacheOeffnen(T), "Cache geöffnet")
  *daten = AllocateMemory(6)
  Assert(*daten <> 0, "Speicher für Testbytes")
  PokeB(*daten + 0, 0) : PokeB(*daten + 1, 255) : PokeB(*daten + 2, 128)
  PokeB(*daten + 3, 65) : PokeB(*daten + 4, 0) : PokeB(*daten + 5, 7)
  CacheSymbolSchreiben("Öl's $schlüssel", "Marke's Ä 1", *daten, 6)
  *zurueck = CacheSymbolLesen("Öl's $schlüssel", 6, @marke)
  Assert(*zurueck <> 0, "Symbol zurückgelesen")
  If *zurueck
    Assert(CompareMemory(*zurueck, *daten, 6) <> 0, "gleiche Bytes zurück")
    FreeMemory(*zurueck)
  EndIf
  Assert(marke\s = "Marke's Ä 1", "Marke: " + marke\s)
  FreeMemory(*daten)
EndProcedureUnit

ProcedureUnit CacheSymbol_Falsche_Bytezahl_und_Ueberschreiben()
  Protected *alt, *neu, *zurueck, marke.String
  Assert(CacheOeffnen(T), "Cache geöffnet")
  *alt = AllocateMemory(4) : *neu = AllocateMemory(3)
  PokeB(*alt + 0, 1) : PokeB(*alt + 1, 2) : PokeB(*alt + 2, 3) : PokeB(*alt + 3, 4)
  CacheSymbolSchreiben("Öl's $schlüssel", "alt", *alt, 4)
  Assert(CacheSymbolLesen("Öl's $schlüssel", 3, @marke) = 0, "falsche Bytezahl liefert 0")
  Assert(CacheSymbolLesen("Öl's $schlüssel", 5, @marke) = 0, "zu lange Bytezahl liefert 0")
  PokeB(*neu + 0, 9) : PokeB(*neu + 1, 8) : PokeB(*neu + 2, 7)
  CacheSymbolSchreiben("Öl's $schlüssel", "Marke neu", *neu, 3)
  *zurueck = CacheSymbolLesen("Öl's $schlüssel", 3, @marke)
  Assert(*zurueck <> 0 And CompareMemory(*zurueck, *neu, 3) <> 0, "überschrieben mit neuer Länge")
  Assert(marke\s = "Marke neu", "neue Marke: " + marke\s)
  If *zurueck : FreeMemory(*zurueck) : EndIf
  Assert(CacheSymbolLesen("Öl's $schlüssel", 4, @marke) = 0, "alte Länge passt nicht mehr")
  FreeMemory(*alt) : FreeMemory(*neu)
EndProcedureUnit

ProcedureUnit CacheSymbol_Neustart_und_ohne_offene_Datenbank()
  Protected *daten, *zurueck, marke.String
  Assert(CacheOeffnen(T), "Cache geöffnet")
  *daten = AllocateMemory(4)
  PokeB(*daten + 0, 11) : PokeB(*daten + 1, 22) : PokeB(*daten + 2, 33) : PokeB(*daten + 3, 44)
  CacheSymbolSchreiben("Bleibt's über", "Märke", *daten, 4)
  CacheSchliessen()
  Assert(CacheSymbolLesen("Bleibt's über", 4, @marke) = 0, "ohne Datenbank liefert Lesen 0")
  CacheSymbolSchreiben("Bleibt's über", "kaputt", *daten, 4)     ; darf nicht abstürzen und nichts ändern
  Assert(CacheSymbolLesen("Bleibt's über", 4, @marke) = 0, "Schreiben ohne Datenbank stürzt nicht ab")
  Assert(CacheOeffnen(T), "Cache wieder geöffnet")
  *zurueck = CacheSymbolLesen("Bleibt's über", 4, @marke)
  Assert(*zurueck <> 0 And CompareMemory(*zurueck, *daten, 4) <> 0, "nach Schließen und Öffnen noch da")
  Assert(marke\s = "Märke", "Marke nach Neustart: " + marke\s)
  If *zurueck : FreeMemory(*zurueck) : EndIf
  FreeMemory(*daten)
EndProcedureUnit

; === Gemerkte Größen im Cache ==========================================================================================
ProcedureUnit CacheGroessen_Nur_direkte_Kinder_Gross_Mehr_Alter()
  Protected NewList g.CacheGroesse(), gefunden = 0, gross = 0, klein = 0
  Assert(CacheOeffnen(T), "Cache geöffnet")
  CacheGroesseSchreiben("/Test/Eltern", "", 7, #False)
  CacheGroesseSchreiben("/Test/Eltern/Kind", "M1", 5000000000, #True)
  CacheGroesseSchreiben("/Test/Eltern/Kind2", "M2", 42, #False)
  CacheGroesseSchreiben("/Test/Eltern/Kind/Enkel", "", 999, #False)
  CacheGroesseSchreiben("/Test/ElternZwei/Kind", "", 888, #False)
  Assert(CacheGroessenLesen("/Test/Eltern", g()), "Einträge gelesen")
  Assert(ListSize(g()) = 2, "nur direkte Kinder: " + Str(ListSize(g())))
  ForEach g()
    If g()\Pfad = "/Test/Eltern/Kind"
      gefunden + 1
      Assert(g()\Marke = "M1" And g()\Bytes = 5000000000 And g()\Mehr = #True, "Bytes über 4 GB und Mehr")
      Assert(g()\Alter >= 0 And g()\Alter <= 5, "Alter klein: " + Str(g()\Alter))
      gross = 1
    ElseIf g()\Pfad = "/Test/Eltern/Kind2"
      gefunden + 1
      Assert(g()\Marke = "M2" And g()\Bytes = 42 And g()\Mehr = #False, "kleiner Wert ohne Mehr")
      Assert(g()\Alter >= 0 And g()\Alter <= 5, "Alter klein: " + Str(g()\Alter))
      klein = 1
    EndIf
  Next
  Assert(gefunden = 2 And gross And klein, "beide direkten Kinder gefunden")
EndProcedureUnit

ProcedureUnit CacheGroessenWeg_Nur_unterhalb()
  Assert(CacheOeffnen(T), "Cache geöffnet")
  CacheGroesseSchreiben("/W/b", "", 1, #False)
  CacheGroesseSchreiben("/W/b/kind", "", 2, #False)
  CacheGroesseSchreiben("/W/b/kind/tief", "", 3, #False)
  CacheGroesseSchreiben("/W/bc", "", 4, #False)
  CacheGroesseSchreiben("/W/bc/kind", "", 5, #False)
  CacheGroesseSchreiben("/W", "", 6, #False)
  CacheGroessenWeg("/W/b/")
  Assert(CacheHat("/W/b"), "/W/b selbst bleibt")
  Assert(Not CacheHat("/W/b/kind"), "/W/b/kind gelöscht")
  Assert(Not CacheHat("/W/b/kind/tief"), "/W/b/kind/tief gelöscht")
  Assert(CacheHat("/W/bc"), "/W/b trifft nicht /W/bc")
  Assert(CacheHat("/W/bc/kind"), "/W/bc/kind bleibt")
  Assert(CacheHat("/W"), "/W bleibt")
EndProcedureUnit

; === Programmbündel-Marke ==============================================================================================
ProcedureUnit SysBuendelMarke_Leer_bei_Ordner_und_fehlendem_Pfad()
  CreateDirectory(T + "normal")
  Assert(SysBuendelMarke(T + "normal") = "", "normaler Ordner: leer")
  Assert(SysBuendelMarke(T + "fehlt.app") = "", "fehlender Pfad: leer")
  Assert(SysBuendelMarke(T + "fehlt") = "", "fehlender Ordner: leer")
EndProcedureUnit

ProcedureUnit SysBuendelMarke_Aendert_sich_mit_Info_plist()
  Protected m1.s, m2.s, b.s = T + "B.app"
  CreateDirectory(b) : CreateDirectory(b + "/Contents")
  Datei(b + "/Contents/Info.plist", "<plist>eins</plist>")
  m1 = SysBuendelMarke(b)
  Assert(m1 <> "", "Bündel hat Marke")
  Datei(b + "/Contents/Info.plist", "<plist>zwei und länger</plist>")
  m2 = SysBuendelMarke(b)
  Assert(m2 <> "" And m2 <> m1, "Marke ändert sich: " + m1 + " -> " + m2)
EndProcedureUnit

; === GroeEinen =========================================================================================================
ProcedureUnit GroeEinen_Zaehlt_Buendel_und_nutzt_Gemerktes()
  Protected e.GroeErgebnis, x.s = T + "X.app", info.s = "<plist>eins</plist>", erwartet.q
  Protected marke.s
  Assert(CacheOeffnen(T), "Cache geöffnet")
  CreateDirectory(x) : CreateDirectory(x + "/Contents")
  Datei(x + "/Contents/Info.plist", info)
  Datei(x + "/Contents/Daten", "1234567890")
  erwartet = Len(info) + 10
  Assert(GroeEinen(x, @e, 0), "Bündel gezählt")
  Assert(e\Bytes = erwartet, "Bytes: " + Str(e\Bytes) + " soll " + Str(erwartet))
  marke = SysBuendelMarke(x)
  Assert(marke <> "", "Marke vorhanden")
  CacheGroesseSchreiben(x, marke, 424242, #False)
  e\Bytes = 0 : e\Mehr = #True
  Assert(GroeEinen(x, @e, 0), "zweiter Aufruf")
  Assert(e\Bytes = 424242 And e\Mehr = #False, "Gemerkte Datenbankzahl genommen: " + Str(e\Bytes))
EndProcedureUnit

ProcedureUnit GroeEinen_Zaehlt_nach_geaenderter_Info_plist_neu()
  Protected e.GroeErgebnis, x.s = T + "Neu.app", info1.s = "<plist>eins</plist>", info2.s = "<plist>zwei und länger</plist>"
  Protected m1.s, m2.s
  Assert(CacheOeffnen(T), "Cache geöffnet")
  CreateDirectory(x) : CreateDirectory(x + "/Contents")
  Datei(x + "/Contents/Info.plist", info1)
  Datei(x + "/Contents/Daten", "1234567890")
  Assert(GroeEinen(x, @e, 0), "erste Zählung")
  Assert(e\Bytes = Len(info1) + 10, "alte Größe: " + Str(e\Bytes))
  m1 = SysBuendelMarke(x)
  Datei(x + "/Contents/Info.plist", info2)
  m2 = SysBuendelMarke(x)
  Assert(m2 <> m1, "Marke hat sich geändert")
  Assert(GroeEinen(x, @e, 0), "zweite Zählung")
  Assert(e\Bytes = Len(info2) + 10, "neue Größe gezählt: " + Str(e\Bytes) + " soll " + Str(Len(info2) + 10))
EndProcedureUnit

ProcedureUnit GroeEinen_Links_auf_Ordner_und_Buendel()
  Protected e.GroeErgebnis, x.s = T + "Ziel.app", linkOrdner.s = T + "OrdnerLink", linkApp.s = T + "Link.app"
  Protected ordner.s = T + "Ordner", info.s = "<plist>eins</plist>", erwartet.q
  Assert(CacheOeffnen(T), "Cache geöffnet")
  CreateDirectory(ordner)
  Datei(ordner + "/datei", "123456789012")
  Assert(SysSymlink(ordner, linkOrdner) = 0, "Link auf Ordner angelegt")
  Assert(GroeEinen(linkOrdner, @e, 0), "Link auf Ordner läuft durch")
  Assert(e\Bytes = -1 And e\Mehr = #False, "Link auf normalen Ordner: Bytes -1")
  CreateDirectory(x) : CreateDirectory(x + "/Contents")
  Datei(x + "/Contents/Info.plist", info)
  Datei(x + "/Contents/Daten", "1234567890")
  erwartet = Len(info) + 10
  Assert(SysSymlink(x, linkApp) = 0, "Link auf Bündel angelegt")
  Assert(GroeEinen(linkApp, @e, 0), "Link auf Bündel läuft durch")
  Assert(e\Bytes = erwartet, "Link auf Bündel zählt das Ziel: " + Str(e\Bytes))
EndProcedureUnit

; === GroeVonPlatte und GroeVergessen ===================================================================================
ProcedureUnit GroeVonPlatte_Uebernimmt_nur_Unbekanntes()
  Protected mehr.Integer, base.s = T + "Ordner"
  Assert(CacheOeffnen(T), "Cache geöffnet")
  CreateDirectory(base)
  CacheGroesseSchreiben(base + "/eins", "", 111, #False)
  CacheGroesseSchreiben(base + "/zwei", "", 222, #True)
  CacheGroesseSchreiben(base + "/drei", "", 333, #False)
  Merken(base + "/eins", 999, #False)
  GroeVonPlatte(base)
  Assert(GroeLesen(base + "/eins", @mehr) = 999 And mehr\i = #False, "Bekanntes bleibt: " + Str(GroeLesen(base + "/eins", @mehr)))
  Assert(GroeLesen(base + "/zwei", @mehr) = 222 And mehr\i = #True, "Unbekanntes übernommen: " + Str(GroeLesen(base + "/zwei", @mehr)))
  Assert(GroeLesen(base + "/drei", @mehr) = 333 And mehr\i = #False, "zweites Unbekanntes: " + Str(GroeLesen(base + "/drei", @mehr)))
  Assert(GroeLesen(base + "/weg", @mehr) = -1, "nicht Gemerktes bleibt unbekannt")
EndProcedureUnit

ProcedureUnit GroeVergessen_Loescht_auch_auf_der_Platte()
  Protected mehr.Integer, base.s = T + "Ordner", anders.s = T + "Anders"
  Assert(CacheOeffnen(T), "Cache geöffnet")
  CreateDirectory(base) : CreateDirectory(anders)
  CacheGroesseSchreiben(base + "/eins", "", 11, #False)
  CacheGroesseSchreiben(base + "/tief/zwei", "", 22, #True)
  CacheGroesseSchreiben(anders + "/bleibt", "", 33, #False)
  Merken(base + "/eins", 11)
  Merken(base + "/tief/zwei", 22, #True)
  Merken(anders + "/bleibt", 33)
  GroeVergessen(base)
  Assert(GroeLesen(base + "/eins", @mehr) = -1, "aus der Karte gelöscht")
  Assert(GroeLesen(base + "/tief/zwei", @mehr) = -1, "tief aus der Karte gelöscht")
  Assert(Not CacheHat(base + "/eins"), "auch auf der Platte gelöscht")
  Assert(Not CacheHat(base + "/tief/zwei"), "tief auch auf der Platte gelöscht")
  Assert(GroeLesen(anders + "/bleibt", @mehr) = 33, "Anderes bleibt in der Karte")
  Assert(CacheHat(anders + "/bleibt"), "Anderes bleibt auf der Platte")
EndProcedureUnit
