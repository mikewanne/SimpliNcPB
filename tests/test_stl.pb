; PureUnit-Tests für src/kern/stl.pbi – ausführen: pb test tests/test_stl.pb
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/stl.pbi"
PureUnitOptions(ThreadOnly, MainCode)

; --- Helfer ----------------------------------------------------------------------------------------------------------
Procedure.s Ordner()
  Protected W.s = GetTemporaryDirectory() + "simplinc-pb-stl-" + Hex(Random($7FFFFFFF)) + Hex(ElapsedMilliseconds()) + "/"
  If StartsWith(W, GetTemporaryDirectory() + "simplinc-pb-stl-") And CreateDirectory(W) <> 0 : ProcedureReturn W : EndIf
  ProcedureReturn ""
EndProcedure

Procedure SetzeDreieck(*d.StlSatz, index.i, ax.f, ay.f, az.f, bx.f, by.f, bz.f, cx.f, cy.f, cz.f)
  Protected *s.StlSatz = *d + index * SizeOf(StlSatz)
  *s\NX = 0 : *s\NY = 0 : *s\NZ = 0
  *s\AX = ax : *s\AY = ay : *s\AZ = az
  *s\BX = bx : *s\BY = by : *s\BZ = bz
  *s\CX = cx : *s\CY = cy : *s\CZ = cz
EndProcedure

; Geschlossener Quader von (x0, y0, z0) bis (x0+dx, y0+dy, z0+dz), zwölf Dreiecke, ab Platz start
Procedure.i SetzeQuader(*d.StlSatz, start.i, x0.f, y0.f, z0.f, dx.f, dy.f, dz.f)
  Protected i = start
  Protected x1.f = x0, y1.f = y0, z1.f = z0, x2.f = x0 + dx, y2.f = y0 + dy, z2.f = z0 + dz
  SetzeDreieck(*d, i, x1, y1, z1, x2, y1, z1, x2, y2, z1) : i + 1
  SetzeDreieck(*d, i, x1, y1, z1, x2, y2, z1, x1, y2, z1) : i + 1
  SetzeDreieck(*d, i, x1, y1, z2, x2, y2, z2, x2, y1, z2) : i + 1
  SetzeDreieck(*d, i, x1, y1, z2, x1, y2, z2, x2, y2, z2) : i + 1
  SetzeDreieck(*d, i, x1, y1, z1, x1, y2, z1, x1, y2, z2) : i + 1
  SetzeDreieck(*d, i, x1, y1, z1, x1, y2, z2, x1, y1, z2) : i + 1
  SetzeDreieck(*d, i, x2, y1, z1, x2, y1, z2, x2, y2, z2) : i + 1
  SetzeDreieck(*d, i, x2, y1, z1, x2, y2, z2, x2, y2, z1) : i + 1
  SetzeDreieck(*d, i, x1, y1, z1, x1, y1, z2, x2, y1, z2) : i + 1
  SetzeDreieck(*d, i, x1, y1, z1, x2, y1, z2, x2, y1, z1) : i + 1
  SetzeDreieck(*d, i, x1, y2, z1, x2, y2, z1, x2, y2, z2) : i + 1
  SetzeDreieck(*d, i, x1, y2, z1, x2, y2, z2, x1, y2, z2) : i + 1
  ProcedureReturn i - start
EndProcedure

; 80 Bytes Kopf, .l Anzahl, je Dreieck 48 Bytes (zwölf .f) und 2 Bytes Anhang
Procedure.i SchreibeBinaer(pfad.s, *d.StlSatz, anzahl.i, kopf.s)
  Protected f = CreateFile(#PB_Any, pfad), i, *s.StlSatz, *k
  If f = 0 : ProcedureReturn #False : EndIf
  *k = AllocateMemory(80)
  If *k = 0 : CloseFile(f) : ProcedureReturn #False : EndIf
  FillMemory(*k, 80, 0)
  If Len(kopf) > 79 : kopf = Left(kopf, 79) : EndIf
  If Len(kopf) > 0 : PokeS(*k, kopf, -1, #PB_Ascii) : EndIf
  WriteData(f, *k, 80)
  WriteLong(f, anzahl)
  For i = 1 To anzahl
    *s = *d + (i - 1) * SizeOf(StlSatz)
    WriteData(f, *s, 48)
    WriteWord(f, 0)
  Next
  CloseFile(f) : FreeMemory(*k)
  ProcedureReturn #True
EndProcedure

; Zahl für das Text-STL: normal mit drei Stellen oder mit Vorzeichen und Exponent
Procedure.s ZahlText(w.f, expo.i)
  Protected m.f = w, e, vor.s
  If expo = 0 : ProcedureReturn StrF(w, 3) : EndIf
  If w = 0 : ProcedureReturn "-0e0" : EndIf
  e = 0
  While Abs(m) >= 10 : m / 10 : e + 1 : Wend
  While Abs(m) < 1 : m * 10 : e - 1 : Wend
  If m < 0 : vor = "-" : m = -m : Else : vor = "+" : EndIf
  ProcedureReturn vor + StrF(m, 2) + "E" + IIfS(Bool(e >= 0), "+", "-") + Str(Abs(e))
EndProcedure

Procedure.i SchreibeText(pfad.s, *d.StlSatz, anzahl.i, kopf.s, expo.i = 0)
  Protected f = CreateFile(#PB_Any, pfad), i, *s.StlSatz
  If f = 0 : ProcedureReturn #False : EndIf
  WriteString(f, "solid " + kopf + Chr(10), #PB_UTF8)
  For i = 1 To anzahl
    *s = *d + (i - 1) * SizeOf(StlSatz)
    WriteString(f, "facet normal 0 0 0" + Chr(10) + "outer loop" + Chr(10), #PB_UTF8)
    WriteString(f, "vertex " + ZahlText(*s\AX, expo) + " " + ZahlText(*s\AY, expo) + " " + ZahlText(*s\AZ, expo) + Chr(10), #PB_UTF8)
    WriteString(f, "vertex " + ZahlText(*s\BX, expo) + " " + ZahlText(*s\BY, expo) + " " + ZahlText(*s\BZ, expo) + Chr(10), #PB_UTF8)
    WriteString(f, "vertex " + ZahlText(*s\CX, expo) + " " + ZahlText(*s\CY, expo) + " " + ZahlText(*s\CZ, expo) + Chr(10), #PB_UTF8)
    WriteString(f, "endloop" + Chr(10) + "endfacet" + Chr(10), #PB_UTF8)
  Next
  WriteString(f, "endsolid " + kopf + Chr(10), #PB_UTF8)
  CloseFile(f)
  ProcedureReturn #True
EndProcedure

Procedure.i QuaderBinaer(pfad.s, kopf.s, x0.f, y0.f, z0.f, dx.f, dy.f, dz.f)
  Protected *d = AllocateMemory(12 * SizeOf(StlSatz)), ok
  If *d = 0 : ProcedureReturn #False : EndIf
  SetzeQuader(*d, 0, x0, y0, z0, dx, dy, dz)
  ok = SchreibeBinaer(pfad, *d, 12, kopf)
  FreeMemory(*d)
  ProcedureReturn ok
EndProcedure

Procedure.i QuaderText(pfad.s, kopf.s, x0.f, y0.f, z0.f, dx.f, dy.f, dz.f, expo.i = 0)
  Protected *d = AllocateMemory(12 * SizeOf(StlSatz)), ok
  If *d = 0 : ProcedureReturn #False : EndIf
  SetzeQuader(*d, 0, x0, y0, z0, dx, dy, dz)
  ok = SchreibeText(pfad, *d, 12, kopf, expo)
  FreeMemory(*d)
  ProcedureReturn ok
EndProcedure

Procedure SchreibeRohtext(pfad.s, text.s)
  Protected f = CreateFile(#PB_Any, pfad)
  If f : WriteString(f, text, #PB_UTF8) : CloseFile(f) : EndIf
EndProcedure

; Viele kollineare Dreiecke (50 Bytes je Satz): schnell gezeichnet, aber lang genug für den Halt-Test
Procedure.i SchreibeViele(pfad.s, anzahl.i)
  Protected gesamt = 84 + anzahl * 50, *p, *s.StlSatz, i, f
  *p = AllocateMemory(gesamt)
  If *p = 0 : ProcedureReturn #False : EndIf
  FillMemory(*p, gesamt, 0)
  PokeS(*p, "viele", -1, #PB_Ascii)
  PokeL(*p + 80, anzahl)
  For i = 0 To anzahl - 1
    *s = *p + 84 + i * 50
    *s\BX = 1 : *s\CX = 2
  Next
  f = CreateFile(#PB_Any, pfad)
  If f = 0 : FreeMemory(*p) : ProcedureReturn #False : EndIf
  WriteData(f, *p, gesamt)
  CloseFile(f) : FreeMemory(*p)
  ProcedureReturn #True
EndProcedure

Procedure.i Punkt(*f.StlFlaeche, x.i, y.i)
  ProcedureReturn PeekL(*f\Punkte + (y * *f\B + x) * 4) & $FFFFFF
EndProcedure

; Umriss der Punkte ungleich Grund; #False = kein Punkt
Procedure.i Umriss(*f.StlFlaeche, grund.i, *x1.Integer, *y1.Integer, *x2.Integer, *y2.Integer)
  Protected x, y, p, ax = -1, ay = -1, bx = -1, by = -1
  For y = 0 To *f\H - 1
    For x = 0 To *f\B - 1
      p = PeekL(*f\Punkte + (y * *f\B + x) * 4) & $FFFFFF
      If p <> grund
        If ax < 0 Or x < ax : ax = x : EndIf
        If ay < 0 Or y < ay : ay = y : EndIf
        If x > bx : bx = x : EndIf
        If y > by : by = y : EndIf
      EndIf
    Next
  Next
  If ax < 0 : ProcedureReturn #False : EndIf
  *x1\i = ax : *y1\i = ay : *x2\i = bx : *y2\i = by
  ProcedureReturn #True
EndProcedure

; --- StlMasse und Lesen ----------------------------------------------------------------------------------------------
ProcedureUnit StlMasse_binaer_und_Text_gleich()
  Protected W.s = Ordner(), m1.StlModell, m2.StlModell, f1.String, f2.String, ok1, ok2
  If W = "" : Assert(#False, "Wegwerf-Ordner anlegen") : ProcedureReturn : EndIf
  Assert(QuaderBinaer(W + "q.stl", "test", 0, 0, 0, 40, 20, 12.5), "binäre Datei schreiben")
  Assert(QuaderText(W + "q.txt.stl", "test", 0, 0, 0, 40, 20, 12.5), "Textdatei schreiben")
  ok1 = StlLesen(W + "q.stl", @m1, @f1)
  ok2 = StlLesen(W + "q.txt.stl", @m2, @f2)
  Assert(ok1 And ok2, "beide Fassungen lesbar: " + f1\s + " " + f2\s)
  Assert(m1\Anzahl = 12 And m2\Anzahl = 12, "beide 12 Dreiecke")
  Assert(m1\Binaer = #True And m2\Binaer = #False, "einmal binär, einmal Text")
  AssertString(StlMasse(@m1), "40 × 20 × 12,5 mm", "Masse binär mit deutschem Komma")
  AssertString(StlMasse(@m2), "40 × 20 × 12,5 mm", "Masse Text gleich")
  StlFrei(@m1) : StlFrei(@m2)
  DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
EndProcedureUnit

ProcedureUnit StlLesen_binaer_trotz_solid_im_Kopf()
  Protected W.s = Ordner(), m.StlModell, f.String
  If W = "" : Assert(#False, "Wegwerf-Ordner anlegen") : ProcedureReturn : EndIf
  Assert(QuaderBinaer(W + "s.stl", "solid Testmodell", 0, 0, 0, 40, 20, 12.5), "binäre Datei mit solid im Kopf schreiben")
  Assert(StlLesen(W + "s.stl", @m, @f) = #True, "trotzdem gelesen: " + f\s)
  Assert(m\Binaer = #True, "als binär erkannt")
  Assert(m\Anzahl = 12, "zwölf Dreiecke")
  AssertString(StlMasse(@m), "40 × 20 × 12,5 mm", "Masse stimmt")
  StlFrei(@m)
  DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
EndProcedureUnit

ProcedureUnit StlLesen_Text_mit_Exponent_und_Vorzeichen()
  Protected W.s = Ordner(), m.StlModell, f.String
  If W = "" : Assert(#False, "Wegwerf-Ordner anlegen") : ProcedureReturn : EndIf
  Assert(QuaderText(W + "e.stl", "expo", -40, -20, 0, 40, 20, 12.5, 1), "Text mit Exponent und Vorzeichen schreiben")
  Assert(StlLesen(W + "e.stl", @m, @f) = #True, "gelesen: " + f\s)
  Assert(m\Binaer = #False, "als Text erkannt")
  Assert(m\Anzahl = 12, "zwölf Dreiecke")
  AssertString(StlMasse(@m), "40 × 20 × 12,5 mm", "Masse aus Exponent und Vorzeichen")
  Assert(m\MinX < -39 And m\MinY < -19, "negative Ecken richtig gelesen")
  StlFrei(@m)
  DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
EndProcedureUnit

ProcedureUnit StlLesen_verwirft_nur_das_eine_kaputte_Dreieck()
  Protected W.s = Ordner(), m.StlModell, f.String, text.s
  If W = "" : Assert(#False, "Wegwerf-Ordner anlegen") : ProcedureReturn : EndIf
  text = "solid test" + Chr(10)
  text + "facet normal 0 0 0" + Chr(10) + "outer loop" + Chr(10)
  text + "vertex 0 0 0" + Chr(10) + "vertex 10 0 0" + Chr(10) + "vertex 0 10 0" + Chr(10)
  text + "endloop" + Chr(10) + "endfacet" + Chr(10)
  text + "facet normal 0 0 0" + Chr(10) + "outer loop" + Chr(10)                        ; fehlende dritte Ecke
  text + "vertex 50 50 0" + Chr(10) + "vertex 60 50 0" + Chr(10)
  text + "endloop" + Chr(10) + "endfacet" + Chr(10)
  text + "facet normal 0 0 0" + Chr(10) + "outer loop" + Chr(10)
  text + "vertex 100 0 0" + Chr(10) + "vertex 0 100 0" + Chr(10) + "vertex 7 xx 7" + Chr(10)   ; unlesbare dritte Ecke
  text + "endloop" + Chr(10) + "endfacet" + Chr(10)
  text + "facet normal 0 0 0" + Chr(10) + "outer loop" + Chr(10)
  text + "vertex 0 0 0" + Chr(10) + "vertex 30 0 0" + Chr(10) + "vertex 0 30 0" + Chr(10)
  text + "endloop" + Chr(10) + "endfacet" + Chr(10)
  text + "endsolid test" + Chr(10)
  SchreibeRohtext(W + "k.stl", text)
  Assert(StlLesen(W + "k.stl", @m, @f) = #True, "die zwei heilen Dreiecke bleiben: " + f\s)
  Assert(m\Anzahl = 2, "nur die zwei heilen Dreiecke gezählt: " + Str(m\Anzahl))
  AssertString(StlMasse(@m), "30 × 30 × 0 mm", "Grenzen nur aus den heilen Dreiecken")
  StlFrei(@m)
  DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
EndProcedureUnit

ProcedureUnit StlLesen_verwirft_NaN_und_Unendlich_binaer()
  Protected W.s = Ordner(), m.StlModell, f.String, *d, *s.StlSatz, ok
  If W = "" : Assert(#False, "Wegwerf-Ordner anlegen") : ProcedureReturn : EndIf
  *d = AllocateMemory(4 * SizeOf(StlSatz))
  If *d = 0 : Assert(#False, "Speicher für vier Dreiecke") : DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : ProcedureReturn : EndIf
  SetzeDreieck(*d, 0, 0, 0, 0, 10, 0, 0, 0, 10, 10)                                    ; heil, 10 × 10 × 10
  SetzeDreieck(*d, 1, 0, 0, 0, 10, 0, 0, 0, 5, 5)
  *s = *d + 1 * SizeOf(StlSatz) : PokeL(@*s\AX, $7FC00000)                              ; NaN
  SetzeDreieck(*d, 2, 0, 0, 0, 10, 0, 0, 0, 5, 5)
  *s = *d + 2 * SizeOf(StlSatz) : PokeL(@*s\BX, $7F800000)                              ; +Unendlich
  SetzeDreieck(*d, 3, 0, 0, 0, 10, 0, 0, 0, 5, 5)
  *s = *d + 3 * SizeOf(StlSatz) : PokeL(@*s\CZ, $FF800000)                              ; -Unendlich
  Assert(SchreibeBinaer(W + "n.stl", *d, 4, "nan"), "Datei mit NaN und Unendlich schreiben")
  Assert(StlLesen(W + "n.stl", @m, @f) = #True, "das heile Dreieck bleibt: " + f\s)
  Assert(m\Anzahl = 1, "nur das heile Dreieck gezählt")
  AssertString(StlMasse(@m), "10 × 10 × 10 mm", "Grenzen ohne NaN und Unendlich")
  StlFrei(@m)
  ; Nur kaputte Dreiecke: #False mit Fehlertext
  Assert(SchreibeBinaer(W + "nur.stl", *d + SizeOf(StlSatz), 3, "nan"), "Datei nur mit kaputten Dreiecken schreiben")
  ok = StlLesen(W + "nur.stl", @m, @f)
  Assert(ok = #False And Len(f\s) > 0, "lauter NaN und Unendlich ergibt Fehlertext")
  FreeMemory(*d)
  DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
EndProcedureUnit

ProcedureUnit StlLesen_leer_Text_abgeschnitten_gelogen_fehlt()
  Protected W.s = Ordner(), m.StlModell, f.String, ffile, ok, *k, *g
  If W = "" : Assert(#False, "Wegwerf-Ordner anlegen") : ProcedureReturn : EndIf
  ; leere Datei
  ffile = CreateFile(#PB_Any, W + "leer.stl") : If ffile : CloseFile(ffile) : EndIf
  ok = StlLesen(W + "leer.stl", @m, @f)
  Assert(ok = #False And Len(f\s) > 0, "leere Datei mit Fehlertext: " + f\s)
  ; reiner Text ohne Dreiecke
  SchreibeRohtext(W + "text.stl", "solid leer" + Chr(10) + "endsolid leer" + Chr(10))
  ok = StlLesen(W + "text.stl", @m, @f)
  Assert(ok = #False And Len(f\s) > 0, "reiner Text mit Fehlertext: " + f\s)
  ; abgeschnittene binäre Datei: Kopf sagt 12 Dreiecke, es folgen nur 3 Bytes
  ffile = CreateFile(#PB_Any, W + "kurz.stl")
  If ffile
    *k = AllocateMemory(84)
    If *k : FillMemory(*k, 84, 0) : PokeS(*k, "kurz", -1, #PB_Ascii) : PokeL(*k + 80, 12) : WriteData(ffile, *k, 84) : FreeMemory(*k) : EndIf
    WriteByte(ffile, 1) : WriteByte(ffile, 2) : WriteByte(ffile, 3)
    CloseFile(ffile)
  EndIf
  ok = StlLesen(W + "kurz.stl", @m, @f)
  Assert(ok = #False And Len(f\s) > 0, "abgeschnittene binäre Datei mit Fehlertext: " + f\s)
  ; gelogene Dreieckszahl $FFFFFFFF
  ffile = CreateFile(#PB_Any, W + "viele.stl")
  If ffile
    *g = AllocateMemory(84 + 100)
    If *g : FillMemory(*g, 184, 0) : PokeS(*g, "viele", -1, #PB_Ascii) : PokeL(*g + 80, -1) : WriteData(ffile, *g, 184) : FreeMemory(*g) : EndIf
    CloseFile(ffile)
  EndIf
  ok = StlLesen(W + "viele.stl", @m, @f)
  Assert(ok = #False And Len(f\s) > 0, "Dreieckszahl $FFFFFFFF mit Fehlertext: " + f\s)
  ; fehlende Datei
  ok = StlLesen(W + "fehlt.stl", @m, @f)
  Assert(ok = #False And Len(f\s) > 0, "fehlende Datei mit Fehlertext: " + f\s)
  DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
EndProcedureUnit

ProcedureUnit StlLesen_und_Malen_abbrechen_bei_halt()
  Protected W.s = Ordner(), m.StlModell, f.String, a.StlAnsicht, fl.StlFlaeche, halt.Integer
  If W = "" : Assert(#False, "Wegwerf-Ordner anlegen") : ProcedureReturn : EndIf
  If SchreibeViele(W + "viel.stl", 70000) = #False : Assert(#False, "viele Dreiecke schreiben") : DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : ProcedureReturn : EndIf
  halt\i = 1
  Assert(StlLesen(W + "viel.stl", @m, @f, @halt) = #False, "halt bricht das Lesen ab")
  Assert(Len(f\s) > 0, "Abbruch beim Lesen mit Fehlertext")
  halt\i = 0
  Assert(StlLesen(W + "viel.stl", @m, @f, @halt) = #True, "ohne halt gelesen")
  Assert(m\Anzahl = 70000, "alle 70000 Dreiecke gelesen")
  Assert(StlFlaeche(@fl, 100, 80), "Fläche 100 x 80")
  a\Dreh = 0 : a\Kipp = 0 : a\Farbe = $FFFFFF : a\Grund = 0
  StlEinpassen(@m, @a, 100, 80)
  halt\i = 1
  Assert(StlMalen(@m, @a, @fl, @halt) = #False, "halt bricht das Malen ab")
  halt\i = 0
  Assert(StlMalen(@m, @a, @fl, @halt) = #True, "ohne halt gemalt")
  StlFrei(@m) : StlFlaecheWeg(@fl)
  DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
EndProcedureUnit

; --- Malen -----------------------------------------------------------------------------------------------------------
ProcedureUnit StlMalen_Mitte_Modellfarbe_Ecken_Grund()
  Protected W.s = Ordner(), m.StlModell, f.String, a.StlAnsicht, fl.StlFlaeche, grund.i, mitte.i
  If W = "" : Assert(#False, "Wegwerf-Ordner anlegen") : ProcedureReturn : EndIf
  QuaderBinaer(W + "q.stl", "test", 0, 0, 0, 40, 20, 12.5)
  If StlLesen(W + "q.stl", @m, @f) = #False : Assert(#False, "Quader lesen: " + f\s) : DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : ProcedureReturn : EndIf
  Assert(StlFlaeche(@fl, 200, 150), "Fläche 200 x 150")
  a\Dreh = 0 : a\Kipp = 90 : a\Farbe = RGB(192, 64, 32) : a\Grund = RGB(48, 32, 64)
  StlEinpassen(@m, @a, 200, 150)
  Assert(StlMalen(@m, @a, @fl) = #True, "gemalt")
  grund = (Red(a\Grund) << 16) | (Green(a\Grund) << 8) | Blue(a\Grund)
  mitte = Punkt(@fl, 100, 75)
  Assert(mitte <> grund, "Mitte trägt Modellfarbe, nicht Grund")
  Assert((mitte >> 16 & $FF) > (mitte >> 8 & $FF) And (mitte >> 8 & $FF) > (mitte & $FF), "Mitte in der Farbrichtung des Modells")
  Assert(Punkt(@fl, 0, 0) = grund And Punkt(@fl, 199, 0) = grund And Punkt(@fl, 0, 149) = grund And Punkt(@fl, 199, 149) = grund, "alle vier Ecken sind Grund")
  StlFrei(@m) : StlFlaecheWeg(@fl)
  DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
EndProcedureUnit

ProcedureUnit StlMalen_Seitenverhaeltnis_oben_und_vorn()
  Protected W.s = Ordner(), m.StlModell, f.String, a.StlAnsicht, fl.StlFlaeche
  Protected x1.Integer, y1.Integer, x2.Integer, y2.Integer, w1, h1, w2, h2
  If W = "" : Assert(#False, "Wegwerf-Ordner anlegen") : ProcedureReturn : EndIf
  QuaderBinaer(W + "q.stl", "test", 0, 0, 0, 40, 20, 10)
  If StlLesen(W + "q.stl", @m, @f) = #False : Assert(#False, "Quader lesen: " + f\s) : DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : ProcedureReturn : EndIf
  a\Farbe = $FFFFFF : a\Grund = 0
  Assert(StlFlaeche(@fl, 200, 150), "Fläche 200 x 150")
  ; von oben: 40 breit, 20 tief -> Verhältnis 2
  a\Dreh = 0 : a\Kipp = 90
  StlEinpassen(@m, @a, 200, 150)
  Assert(StlMalen(@m, @a, @fl) = #True, "von oben gemalt")
  Assert(Umriss(@fl, 0, @x1, @y1, @x2, @y2), "Umriss von oben gefunden")
  w1 = x2\i - x1\i + 1 : h1 = y2\i - y1\i + 1
  Assert(Abs(w1 * 1.0 / h1 - 2.0) <= 0.1, "von oben 40 x 20, Verhältnis 2: " + Str(w1) + " x " + Str(h1))
  ; von vorn: 40 breit, 10 hoch -> Verhältnis 4
  a\Dreh = 0 : a\Kipp = 0
  StlEinpassen(@m, @a, 200, 150)
  Assert(StlMalen(@m, @a, @fl) = #True, "von vorn gemalt")
  Assert(Umriss(@fl, 0, @x1, @y1, @x2, @y2), "Umriss von vorn gefunden")
  w2 = x2\i - x1\i + 1 : h2 = y2\i - y1\i + 1
  Assert(Abs(w2 * 1.0 / h2 - 4.0) <= 0.2, "von vorn 40 x 10, Verhältnis 4: " + Str(w2) + " x " + Str(h2))
  StlFrei(@m) : StlFlaecheWeg(@fl)
  DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
EndProcedureUnit

ProcedureUnit StlMalen_vorderes_Teil_verdeckt_hinteres()
  Protected W.s = Ordner(), m.StlModell, f.String, a.StlAnsicht, fl.StlFlaeche
  Protected *d, dMitte.f, dFarbe.i, idx
  If W = "" : Assert(#False, "Wegwerf-Ordner anlegen") : ProcedureReturn : EndIf
  *d = AllocateMemory(24 * SizeOf(StlSatz))
  If *d = 0 : Assert(#False, "Speicher für zwei Quader") : DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : ProcedureReturn : EndIf
  SetzeQuader(*d, 0, 0, -20, 0, 40, 20, 10)      ; vorn zuerst gemalt (kleines y ist näher)
  SetzeQuader(*d, 12, 0, 0, 0, 40, 20, 10)        ; hinten danach
  Assert(SchreibeBinaer(W + "beide.stl", *d, 24, "zwei"), "zwei Quader schreiben")
  FreeMemory(*d)
  If StlLesen(W + "beide.stl", @m, @f) = #False
    Assert(#False, "Modell lesen: " + f\s)
    DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : ProcedureReturn
  EndIf
  Assert(m\Anzahl = 24, "beide Quader zusammen 24 Dreiecke")
  a\Dreh = 0 : a\Kipp = 0 : a\Farbe = $FFFFFF : a\Grund = 0
  StlEinpassen(@m, @a, 200, 150)
  Assert(StlFlaeche(@fl, 200, 150), "Fläche 200 x 150")
  Assert(StlMalen(@m, @a, @fl) = #True, "gemalt")
  idx = (75 * 200 + 100) * 4
  dMitte = PeekF(fl\Tiefe + idx)
  dFarbe = Punkt(@fl, 100, 75)
  ; Mitte des Modells liegt bei y = 0; vorn ist die Fläche bei y = -20, also Tiefe 20, hinten bei y = 0, also Tiefe 0
  Assert(Abs(dMitte - 20.0) < 0.001, "Tiefe an der Mitte ist die des vorderen Quaders: " + StrF(dMitte, 3))
  Assert(dFarbe <> 0, "Mitte ist bemalt")
  StlFrei(@m) : StlFlaecheWeg(@fl)
  DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
EndProcedureUnit

ProcedureUnit StlMalen_geschlossener_Quader_ohne_Luecken()
  Protected W.s = Ordner(), m.StlModell, f.String, a.StlAnsicht, fl.StlFlaeche
  Protected x1.Integer, y1.Integer, x2.Integer, y2.Integer, x, y, luecken, innen
  If W = "" : Assert(#False, "Wegwerf-Ordner anlegen") : ProcedureReturn : EndIf
  QuaderBinaer(W + "q.stl", "test", 0, 0, 0, 40, 20, 10)
  If StlLesen(W + "q.stl", @m, @f) = #False : Assert(#False, "Quader lesen: " + f\s) : DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : ProcedureReturn : EndIf
  Assert(StlFlaeche(@fl, 200, 150), "Fläche 200 x 150")
  a\Dreh = 0 : a\Kipp = 90 : a\Farbe = $FFFFFF : a\Grund = 0
  StlEinpassen(@m, @a, 200, 150)
  Assert(StlMalen(@m, @a, @fl) = #True, "gemalt")
  Assert(Umriss(@fl, 0, @x1, @y1, @x2, @y2), "Umriss gefunden")
  luecken = 0 : innen = 0
  For y = y1\i To y2\i
    For x = x1\i To x2\i
      innen + 1
      If Punkt(@fl, x, y) = 0 : luecken + 1 : EndIf
    Next
  Next
  Assert(innen > 1000, "Umrissfläche groß genug: " + Str(innen))
  Assert(luecken = 0, "keine Löcher im Umriss: " + Str(luecken) + " von " + Str(innen))
  StlFrei(@m) : StlFlaecheWeg(@fl)
  DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
EndProcedureUnit

ProcedureUnit StlMalen_riesiger_Massstab_und_weit_ausserhalb()
  Protected W.s = Ordner(), m.StlModell, f.String, a.StlAnsicht, fl.StlFlaeche
  If W = "" : Assert(#False, "Wegwerf-Ordner anlegen") : ProcedureReturn : EndIf
  QuaderBinaer(W + "q.stl", "test", 0, 0, 0, 40, 20, 10)
  If StlLesen(W + "q.stl", @m, @f) = #False : Assert(#False, "Quader lesen: " + f\s) : DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : ProcedureReturn : EndIf
  Assert(StlFlaeche(@fl, 200, 150), "Fläche 200 x 150")
  a\Dreh = 0 : a\Kipp = 0 : a\Farbe = $FFFFFF : a\Grund = 0
  ; riesiger Maßstab: alles außerhalb der Zeichengrenze, wird übersprungen
  a\Mass = 1e12 : a\X = 0 : a\Y = 0
  Assert(StlMalen(@m, @a, @fl) = #True, "riesiger Maßstab stürzt nicht ab")
  Assert(Punkt(@fl, 100, 75) = 0, "bei riesigem Maßstab bleibt der Grund")
  ; normaler Maßstab, Modell weit außerhalb des Bildes
  StlEinpassen(@m, @a, 200, 150)
  a\X = 1e9 : a\Y = -1e9
  Assert(StlMalen(@m, @a, @fl) = #True, "weit außerhalb stürzt nicht ab")
  Assert(Punkt(@fl, 100, 75) = 0 And Punkt(@fl, 0, 0) = 0, "weit außerhalb bleibt der Grund")
  StlFrei(@m) : StlFlaecheWeg(@fl)
  DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
EndProcedureUnit

; --- StlGlaetten -----------------------------------------------------------------------------------------------------
ProcedureUnit StlGlaetten_halbiert_die_Groesse()
  Protected fl.StlFlaeche, x, y, x2, y2, i, j, q, soll, ist, sR, sG, sB, richtig, falsch
  Assert(StlFlaeche(@fl, 8, 6), "Fläche 8 x 6")
  For y = 0 To 5
    For x = 0 To 7
      ; R, G und B je nach Lage verschieden, damit die Mittelung geprüft werden kann
      PokeL(fl\Punkte + (y * 8 + x) * 4, $FF000000 | ((40 + x * 8) << 16) | ((20 + y * 10) << 8) | (50 + y * 7))
    Next
  Next
  StlGlaetten(@fl)
  ; Ergebnis steht als 4 x 3-Bild vorn im Speicher
  richtig = 0 : falsch = 0
  For y2 = 0 To 2
    For x2 = 0 To 3
      sR = 0 : sG = 0 : sB = 0
      For j = 0 To 1
        For i = 0 To 1
          q = 40 + (x2 * 2 + i) * 8 : sR + q
          q = 20 + (y2 * 2 + j) * 10 : sG + q
          q = 50 + (y2 * 2 + j) * 7 : sB + q
        Next
      Next
      soll = ((sR / 4) << 16) | ((sG / 4) << 8) | (sB / 4)
      ist = PeekL(fl\Punkte + (y2 * 4 + x2) * 4) & $FFFFFF
      If ist = soll : richtig + 1 : Else : falsch + 1 : EndIf
    Next
  Next
  Assert(richtig = 12 And falsch = 0, "halbe Größe 4 x 3 mit gemittelten Farben: " + Str(richtig) + " von 12")
  StlFlaecheWeg(@fl)
EndProcedureUnit

; Eine Platte ohne Rückseite: Was zwischen zwei Dreiecken fehlt, zeigt den Grund. n = Felder je Seite (1 = zwei große Dreiecke)
Procedure.i PlatteLuecken(n.i, dreh.d, kipp.d, *bemalt.Integer)
  Protected m.StlModell, a.StlAnsicht, fl.StlFlaeche, *s.StlSatz, x, y, k, erster, letzter, luecken, halt, u.f = 40.0 / n, v.f = 20.0 / n
  m\Anzahl = n * n * 2 : m\Daten = AllocateMemory(m\Anzahl * #Stl_Satz) : *s = m\Daten
  For y = 0 To n - 1 : For x = 0 To n - 1 : For k = 0 To 1
    *s\AX = x * u : *s\AY = y * v
    If k : *s\BX = (x + 1) * u : *s\BY = (y + 1) * v : *s\CX = x * u : *s\CY = (y + 1) * v
    Else : *s\BX = (x + 1) * u : *s\BY = y * v : *s\CX = (x + 1) * u : *s\CY = (y + 1) * v : EndIf
    *s + #Stl_Satz
  Next : Next : Next
  StlOrdnen(@m, @halt) : a\Dreh = dreh : a\Kipp = kipp : a\Farbe = $FFFFFF : a\Grund = 0
  StlEinpassen(@m, @a, 300, 200) : StlFlaeche(@fl, 300, 200) : StlMalen(@m, @a, @fl) : *bemalt\i = 0
  For y = 0 To 199                                              ; das Viereck ist gewölbt: Je Zeile muss die Farbe an einem Stück stehen
    erster = -1 : letzter = -1 : k = 0
    For x = 0 To 299 : If PeekL(fl\Punkte + (y * 300 + x) * 4) & $FFFFFF : If erster < 0 : erster = x : EndIf : letzter = x : k + 1 : EndIf : Next
    If erster >= 0 : luecken + letzter - erster + 1 - k : *bemalt\i + k : EndIf
  Next
  StlFrei(@m) : StlFlaecheWeg(@fl) : ProcedureReturn luecken
EndProcedure

ProcedureUnit StlMalen_Naehte_ohne_Luecken()
  Protected i, gross, klein, l1, l2
  For i = 0 To 11
    l1 = PlatteLuecken(1, i * 31 + 7, 35 + i * 4, @gross) : l2 = PlatteLuecken(40, i * 31 + 7, 35 + i * 4, @klein)
    Assert(l1 = 0, "zwei große Dreiecke, Blick " + Str(i) + ": " + Str(l1) + " Lücken")
    Assert(l2 = 0, "3200 kleine Dreiecke, Blick " + Str(i) + ": " + Str(l2) + " Lücken")
    Assert(gross > 3000 And Abs(gross - klein) * 100 < gross, "beide Wege malen dieselbe Fläche (" + Str(gross) + ", " + Str(klein) + ")")
  Next
EndProcedureUnit
