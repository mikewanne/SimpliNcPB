; film_probe.pb – prüft den Player-Baustein auf diesem System mit echten kleinen Filmen (stumm), ohne NC zu starten
; Aufruf: ./tests/film_pruefen.sh   (Linux: unter xvfb, siehe linux_pruefen.sh). Rückgabe 0 = alles OK
EnableExplicit
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/vorschau.pbi"
XIncludeFile "../src/kern/film.pbi"
XIncludeFile "../src/plattform/film.pbi"
Global Schlecht.i, Gut.i, Ordner.s = ProgramParameter(0), Bild.s = ProgramParameter(1)
Procedure Pruefe(ok.i, was.s)
  If ok : Gut + 1 : Else : Schlecht + 1 : EndIf
  PrintN(IIfS(Bool(ok), "  ok      ", "  FEHLER  ") + was)
EndProcedure
Procedure Warte(ms.i, bis.i = -1)                  ; bis = Zustand, auf den gewartet wird
  Protected t.q = ElapsedMilliseconds()
  Repeat
    WaitWindowEvent(10) : FpTakt()
    If bis >= 0 And FpJetzt\Zustand = bis : Break : EndIf
  Until ElapsedMilliseconds() - t > ms
EndProcedure
Procedure.s S() : ProcedureReturn "Zustand " + Str(FpJetzt\Zustand) + ", " + StrD(FpJetzt\Zeit, 2) + " von " + StrD(FpJetzt\Dauer, 2) + " s, " + Str(FpJetzt\B) + "x" + Str(FpJetzt\H) + " " + FpJetzt\Fehler : EndProcedure
Procedure Raum() : Protected t.q = ElapsedMilliseconds() : FpWeg() : While FpRest() And ElapsedMilliseconds() - t < 3000 : WaitWindowEvent(5) : Wend : EndProcedure
Procedure Waechter(x) : Delay(40000) : PrintN("  FEHLER  hängt") : kill_(getpid_(), 9) : EndProcedure
Define t.q, z.d, i, n, laengster.q, vor.q
OpenConsole() : CreateThread(@Waechter(), 0)
OpenWindow(0, 40, 60, 420, 300, "NC Filmprobe", #PB_Window_SystemMenu | #PB_Window_NoActivate)
CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  CanvasGadget(1, 10, 10, 400, 225) : CanvasGadget(2, 0, 0, 200, 112)
CompilerElse
  ContainerGadget(1, 10, 10, 400, 225, #PB_Container_BorderLess) : CloseGadgetList() : ContainerGadget(2, 0, 0, 200, 112, #PB_Container_BorderLess) : CloseGadgetList()
CompilerEndIf
Pruefe(Bool(FpAuf(1, Ordner + "/klein.mp4", #True, 0) = #False), "ohne FpBereit() geht nichts auf")
t = ElapsedMilliseconds() : n = FpBereit() : PrintN("  Player geladen in " + Str(ElapsedMilliseconds() - t) + " ms " + FpGrund)
Pruefe(n, "Player des Systems gefunden")
If n = 0 : End 2 : EndIf
t = ElapsedMilliseconds()
Pruefe(FpAuf(1, Ordner + "/klein.mp4", #True, 0), "Film geöffnet, der Aufruf dauert " + Str(ElapsedMilliseconds() - t) + " ms")
Warte(4000, #Fp_Spielt) : Pruefe(Bool(FpJetzt\Zustand = #Fp_Spielt), "spielt sofort nach " + Str(ElapsedMilliseconds() - t) + " ms: " + S())
Warte(700) : Pruefe(Bool(FpJetzt\HatBild And FpJetzt\B = 160 And FpJetzt\H = 90 And Abs(FpJetzt\Dauer - 3) < 0.2 And FpJetzt\Zeit > 0.2), "Bild, Größe, Länge und Zeit stimmen: " + S())
If Bild <> "" : PrintN("FOTO") : Warte(1200) : EndIf
FpPause() : Warte(300) : z = FpJetzt\Zeit : Warte(400) : Pruefe(Bool(FpJetzt\Zustand = #Fp_Steht And Abs(FpJetzt\Zeit - z) < 0.01), "Pause hält an: " + S())
FpSpringen(2, #True) : Warte(700) : Pruefe(Bool(FpJetzt\Zustand = #Fp_Steht And Abs(FpJetzt\Zeit - 2) < 0.1), "Springen in der Pause: " + S())
FpUmhaengen(2) : Warte(200) : FpUmhaengen(1) : Warte(300) : Pruefe(Bool(FpJetzt\Zustand = #Fp_Steht And Abs(FpJetzt\Zeit - 2) < 0.1), "Umhängen in ein anderes Gadget ändert nichts: " + S())
FpSpielen() : Warte(4000, #Fp_Ende) : Pruefe(Bool(FpJetzt\Zustand = #Fp_Ende And Abs(FpJetzt\Zeit - FpJetzt\Dauer) < 0.1), "läuft bis zum Ende: " + S())
FpSpielen() : Warte(3000, #Fp_Spielt) : Warte(400) : Pruefe(Bool(FpJetzt\Zustand = #Fp_Spielt And FpJetzt\Zeit < 1.5), "Start nach dem Ende beginnt von vorn: " + S())
For i = 0 To 20 : FpSpringen(i * 0.12, #False) : vor = ElapsedMilliseconds() : WaitWindowEvent(5) : FpTakt() : If ElapsedMilliseconds() - vor > laengster : laengster = ElapsedMilliseconds() - vor : EndIf : Next
FpSpringen(1, #True) : FpPause() : Warte(900) : Pruefe(Bool(Abs(FpJetzt\Zeit - 1) < 0.12 And laengster < 250), "21 schnelle Sprünge, der letzte gilt, längste Wartezeit " + Str(laengster) + " ms: " + S())
Raum() : Pruefe(Bool(FpJetzt\Zustand = #Fp_Aus And Not FpRest()), "zu heißt zu")
FpAuf(1, Ordner + "/klein.mp4", #False, 0) : Warte(4000, #Fp_Steht) : Warte(500) : Pruefe(Bool(FpJetzt\Zustand = #Fp_Steht And FpJetzt\Zeit < 0.05), "ohne „spielen“ steht nur das erste Bild: " + S())
FpAuf(1, Ordner + "/ton.mp3", #True, 0) : Warte(4000, #Fp_Spielt) : Warte(500) : Pruefe(Bool(FpJetzt\Zustand = #Fp_Spielt And Not FpJetzt\HatBild And Abs(FpJetzt\Dauer - 3) < 0.3 And FpJetzt\Zeit > 0.1), "Musik: Länge und Zeit bekannt, kein Bild: " + S())
FpSpringen(2, #True) : Warte(500) : Pruefe(Bool(FpJetzt\Zeit >= 1.9), "Musik: Springen geht: " + S())
FpAuf(1, Ordner + "/kaputt.mp4", #True, 0) : Warte(5000, #Fp_Fehler) : Pruefe(Bool(FpJetzt\Zustand = #Fp_Fehler And FpJetzt\Fehler <> ""), "kaputte Datei: " + S())
FpAuf(1, Ordner + "/gibt es nicht ü#%.mp4", #True, 0) : Warte(5000, #Fp_Fehler) : Pruefe(Bool(FpJetzt\Zustand = #Fp_Fehler), "fehlende Datei: " + S())
CopyFile(Ordner + "/klein.mp4", Ordner + "/ä b#c%20'd.mp4") : FpAuf(1, Ordner + "/ä b#c%20'd.mp4", #True, 0) : Warte(4000, #Fp_Spielt) : Pruefe(Bool(FpJetzt\Zustand = #Fp_Spielt), "Sonderzeichen im Namen: " + S())
For i = 1 To 40 : FpAuf(1, Ordner + "/klein.mp4", #True, 0) : WaitWindowEvent(1 + (i * 7) % 60) : FpTakt() : FpRest() : Next
Raum() : Pruefe(Bool(Not FpRest()), "40-mal schnell gewechselt, nichts bleibt übrig")
CompilerIf #PB_Compiler_OS = #PB_OS_Linux
  FpAuf(1, Ordner + "/rohr.mp4", #True, 0) : Warte(300) : t = ElapsedMilliseconds() : FpWeg() : WaitWindowEvent(5)      ; ein FIFO ohne Schreiber: wie ein Laufwerk, das nie antwortet
  Pruefe(Bool(ElapsedMilliseconds() - t < 100), "hängende Quelle: Schließen dauert " + Str(ElapsedMilliseconds() - t) + " ms")
  t = ElapsedMilliseconds() : FpEnde() : Pruefe(Bool(ElapsedMilliseconds() - t < 1000), "… und das Programmende " + Str(ElapsedMilliseconds() - t) + " ms")
CompilerElse
  FpEnde()
CompilerEndIf
PrintN(IIfS(Bool(Schlecht = 0), "FILM OK", "FILM FEHLER") + " (" + Str(Gut) + " gut, " + Str(Schlecht) + " schlecht)")
End Bool(Schlecht > 0)
