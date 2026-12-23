; Tests für groessen.pbi (Ordnergrößen): erlaubte Ordner, Zählen, Abbruch und der Ergebnisspeicher.
; Alles liegt in einem Wegwerf-Ordner unter GetTemporaryDirectory() mit Präfix simplinc-pb-.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/eintraege.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/kern/leser.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/cache.pbi"
XIncludeFile "../src/kern/groessen.pbi"
PureUnitOptions(ThreadOnly, MainCode)

Global T.s

; --- Helfer ----------------------------------------------------------------------------------------------------------
; Datei mit genau n Bytes
Procedure Datei(pfad.s, n.i)
  Protected f = CreateFile(#PB_Any, pfad)
  Assert(Bool(f <> 0), "anlegen: " + pfad)
  If n > 0 : WriteString(f, LSet("", n, "x"), #PB_Ascii) : EndIf
  CloseFile(f)
EndProcedure

Procedure Sh(befehl.s)
  Protected p = RunProgram("/bin/sh", "-c " + Chr(34) + befehl + Chr(34), "", #PB_Program_Open | #PB_Program_Hide), code = -1
  If p : WaitProgram(p) : code = ProgramExitCode(p) : CloseProgram(p) : EndIf
  Assert(Bool(code = 0), "sh: " + befehl)
EndProcedure

; Zählt und liefert „rückgabe bytes mehr“
Procedure.s Zaehlen(pfad.s, runde.i = 0)
  Protected g.GroeErgebnis, ok
  g\Bytes = 999 : g\Mehr = 7
  ok = GroeZaehlen(pfad, @g, runde)
  ProcedureReturn Str(ok) + " " + Str(g\Bytes) + " " + Str(g\Mehr)
EndProcedure

Procedure Gleich(ist.s, soll.s, was.s)
  Assert(Bool(ist = soll), was + ": ist [" + ist + "] soll [" + soll + "]")
EndProcedure

Procedure Merken(pfad.s, bytes.q, mehr.i = #False)
  Protected *e.GroeErgebnis = AllocateStructure(GroeErgebnis)
  *e\Pfad = pfad : *e\Bytes = bytes : *e\Mehr = mehr
  Assert(GroeFertig(*e), "GroeFertig: neu zeichnen")
EndProcedure

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Ordner()
  T = GetTemporaryDirectory() + "simplinc-pb-groetest-" + Str(ElapsedMilliseconds()) + "-" + Str(Random(99999)) + "/"
  CreateDirectory(T)
  ClearMap(GroeBekannt())
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  If StartsWith(T, GetTemporaryDirectory() + "simplinc-pb-")
    Sh("chmod -R u+rwx '" + T + "'")
    DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

; === Erlaubnis ===========================================================================================================
ProcedureUnit Verbotene_und_erlaubte_Ordner()
  Protected h.s = "/Users/test", i, p.s
  For i = 1 To 10
    p = StringField("/|/System/x|/Users/test/Library/x|/Users/test/Library|/Users/test|/Users/test/|/Users/test/Dropbox/x|/Volumes|/Volumes/|//System//x", i, "|")
    Assert(Bool(GroeErlaubt(p, h) = #False), "verboten: " + p)
  Next
  For i = 1 To 4
    p = StringField("/Users/test/Projects|/Applications|/Volumes/Stick/x|/Users/test/Library2", i, "|")
    Assert(GroeErlaubt(p, h), "erlaubt: " + p)
  Next
EndProcedureUnit

; === Zählen ==============================================================================================================
ProcedureUnit Verschachtelt_und_versteckt()
  CreateDirectory(T + "a") : CreateDirectory(T + "a/b") : CreateDirectory(T + "a/b/c Ü") : CreateDirectory(T + ".h")
  Datei(T + "eins", 1) : Datei(T + "a/zwei", 20) : Datei(T + "a/b/drei", 300) : Datei(T + "a/b/c Ü/vier", 4000)
  Datei(T + ".geheim", 50000) : Datei(T + ".h/x", 600000) : Datei(T + "a/leer", 0)
  Gleich(Zaehlen(T), "1 654321 0", "alles samt versteckten")
  Gleich(Zaehlen(Left(T, Len(T) - 1) + "/a"), "1 4320 0", "Unterordner")
EndProcedureUnit

ProcedureUnit Symlinks_zaehlen_nicht()
  CreateDirectory(T + "q") : CreateDirectory(T + "draussen")
  Datei(T + "q/echt", 10) : Datei(T + "draussen/gross", 5000)
  Sh("cd '" + T + "q' && ln -s ../draussen/gross aufdatei && ln -s ../draussen aufordner && ln -s . selbst && ln -s .. hoch && ln -s fehlt tot")
  Gleich(Zaehlen(T + "q"), "1 10 0", "nur die echte Datei")
EndProcedureUnit

ProcedureUnit Leer_fehlend_und_keine_Ordner()
  CreateDirectory(T + "leer")
  Datei(T + "datei", 5)
  Gleich(Zaehlen(T + "leer"), "1 0 0", "leerer Ordner")
  Gleich(Zaehlen(T + "gibtsnicht"), "1 0 0", "fehlender Ordner")
  Gleich(Zaehlen(T + "datei"), "1 0 0", "Datei statt Ordner")
EndProcedureUnit

ProcedureUnit Ohne_Leserecht_mindestens()
  CreateDirectory(T + "zu")
  Datei(T + "offen", 10) : Datei(T + "zu/drin", 100)
  Sh("chmod 000 '" + T + "zu'")
  Gleich(Zaehlen(T), "1 10 1", "gesperrter Unterordner")
  Gleich(Zaehlen(T + "zu"), "1 0 1", "gesperrter Ordner selbst")
EndProcedureUnit

ProcedureUnit Neue_Runde_bricht_ab()
  Protected alt, g.GroeErgebnis
  NewList leer.s()
  Datei(T + "x", 3)
  GroeStarten(leer()) : alt = GroeRunde
  Gleich(Zaehlen(T, alt), "1 3 0", "laufende Runde zählt")
  GroeStarten(leer())
  Assert(Bool(GroeZaehlen(T, @g, alt) = #False), "alte Runde: abgebrochen")
  Gleich(Zaehlen(T, 0), "1 3 0", "runde 0 bricht nie ab")
  Assert(Bool(Not GroeBeschaeftigt()), "leere Liste startet keinen Thread")
EndProcedureUnit

; === Ergebnisse ==========================================================================================================
ProcedureUnit Fertig_Lesen_Fehlt()
  Protected mehr.Integer
  Assert(GroeFehlt("/a/b"), "unbekannt fehlt")
  Assert(Bool(GroeLesen("/a/b", @mehr) = -1), "unbekannt: -1")
  Merken("/a/b", 5000000000, #True)
  Assert(Bool(Not GroeFehlt("/a/b")), "frisch gezählt")
  Assert(Bool(GroeLesen("/a/b", @mehr) = 5000000000 And mehr\i), "Bytes über 4 GB und Mehr")
  Merken("/a/b", 7)
  Assert(Bool(GroeLesen("/a/b", @mehr) = 7 And Not mehr\i), "neues Ergebnis ersetzt das alte")
  GroeBekannt("/a/b")\Stand = ElapsedMilliseconds() - #GROE_GILT_MS - 1000
  Assert(GroeFehlt("/a/b"), "nach 2 Stunden neu zählen")
  Assert(Bool(GroeLesen("/a/b", @mehr) = 7), "bis dahin noch lesbar")
EndProcedureUnit

ProcedureUnit Vergessen_nur_unterhalb()
  Protected mehr.Integer
  Merken("/a", 1) : Merken("/a/b", 2) : Merken("/a/b/c", 3) : Merken("/a/b/c/d", 4) : Merken("/a/bc", 5) : Merken("/a/bc/d", 6)
  GroeVergessen("/a/b/")
  Assert(Bool(GroeLesen("/a/b/c", @mehr) = -1 And GroeLesen("/a/b/c/d", @mehr) = -1), "darunter vergessen")
  Assert(Bool(GroeLesen("/a/bc", @mehr) = 5 And GroeLesen("/a/bc/d", @mehr) = 6), "/a/bc bleibt")
  Assert(Bool(GroeLesen("/a", @mehr) = 1), "darüber bleibt")
  GroeVergessen("/")
  Assert(Bool(MapSize(GroeBekannt()) = 0), "/ vergisst alles")
EndProcedureUnit
