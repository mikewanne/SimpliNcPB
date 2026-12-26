; html_probe.pb – prüft src/plattform/htmlansicht.pbi: Kommt aus einer gesperrten Seite etwas ins Netz? Läuft ein Skript? (Claude, 26.12.2026)
; Aufruf über tests/html_pruefen.sh (startet tests/html_server.py, der jede Verbindung zählt). Rückgabe 0 = alles ok.
EnableExplicit
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/eintraege.pbi"
XIncludeFile "../src/kern/anordnung.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/markdown.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/kern/auftraege.pbi"
XIncludeFile "../src/kern/vorschau.pbi"
XIncludeFile "../src/kern/film.pbi"
XIncludeFile "../src/kern/html.pbi"
XIncludeFile "../src/plattform/pdf.pbi"
XIncludeFile "../src/kern/svg.pbi"
XIncludeFile "../src/plattform/bild.pbi"
XIncludeFile "../src/kern/umwandeln.pbi"
XIncludeFile "../src/plattform/bildwandel.pbi"
XIncludeFile "../src/plattform/mac.pbi"
XIncludeFile "../src/plattform/webansicht.pbi"
XIncludeFile "../src/plattform/htmlansicht.pbi"
UsePNGImageDecoder() : UsePNGImageEncoder()

Global Fehler.i, Port.s = ProgramParameter(0), T.s = ProgramParameter(1), Zaehler.s = T + "/zaehler"
Global U.s = "http://127.0.0.1:" + Port, O.s = T + "/Ordner ä #1 100% + ?"
Procedure Pruefe(gut.i, text.s)
  If gut : PrintN("  ok   " + text) : Else : PrintN("  FEHL " + text) : Fehler + 1 : EndIf
EndProcedure
Procedure Laufen(ms.i)
  Protected ende.q = ElapsedMilliseconds() + ms
  Repeat : WaitWindowEvent(10) : Until ElapsedMilliseconds() >= ende
EndProcedure
Procedure.s Titel()
  Protected p, r.s
  If HvSicht = 0 : ProcedureReturn "" : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    p = CocoaMessage(0, 0, "NSAutoreleasePool new") : r = WaText(CocoaMessage(0, HvSicht, "title")) : CocoaMessage(0, p, "drain")
  CompilerElse
    r = WaText(Wa_titel(HvSicht))
  CompilerEndIf
  ProcedureReturn r
EndProcedure
Procedure.i WarteDa(ms.i = 8000)
  Protected ende.q = ElapsedMilliseconds() + ms
  Repeat : WaitWindowEvent(10) : Until HvDa Or HvFehler <> "" Or ElapsedMilliseconds() >= ende
  ProcedureReturn HvDa
EndProcedure
Procedure.i WarteTitel(t.s, ms.i = 5000)
  Protected ende.q = ElapsedMilliseconds() + ms
  Repeat : WaitWindowEvent(10) : If Titel() = t : ProcedureReturn #True : EndIf : Until ElapsedMilliseconds() >= ende
  ProcedureReturn #False
EndProcedure
Procedure.i WarteLink(ms.i = 2500)
  Protected ende.q = ElapsedMilliseconds() + ms
  Repeat : WaitWindowEvent(10) : Until HvLink <> "" Or ElapsedMilliseconds() >= ende
  ProcedureReturn Bool(HvLink <> "")
EndProcedure
Procedure.s Gehoert()                                          ; was beim Horchposten ankam
  Protected f = ReadFile(#PB_Any, Zaehler, #PB_UTF8), t.s
  If f : While Not Eof(f) : t + ReadString(f) + " " : Wend : CloseFile(f) : EndIf
  ProcedureReturn t
EndProcedure
; Beim Klick auf einen Link baut WebKit auf dem Mac schon einmal eine Verbindung auf, bevor es uns fragt. Fremde Rechner sperrt der tote
; Proxy (gemessen am 26.12.2026 mit example.com: -1004); Adressen des eigenen Rechners wie dieser Horchposten gehen daran vorbei.
; Darum zählt hier nach Klicks auf dem Mac nur eine echte Anfrage, und dass der Proxy wirklich gesetzt ist, wird eigens geprüft.
Procedure.s Angefragt()
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS : ProcedureReturn Trim(ReplaceString(Gehoert(), "Verbindung ", "")) : CompilerElse : ProcedureReturn Gehoert() : CompilerEndIf
EndProcedure
Procedure.i Proxys()                                           ; -1 = diese macOS-Version kennt es nicht
  Protected n = -1
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected p = CocoaMessage(0, 0, "NSAutoreleasePool new"), sp = CocoaMessage(0, CocoaMessage(0, HvSicht, "configuration"), "websiteDataStore")
    If WaKann(sp, "proxyConfigurations") : n = CocoaMessage(0, CocoaMessage(0, sp, "proxyConfigurations"), "count") : EndIf
    CocoaMessage(0, p, "drain")
  CompilerEndIf
  ProcedureReturn n
EndProcedure
Procedure Schreibe(name.s, t.s)
  Protected f = CreateFile(#PB_Any, O + "/" + name) : If f : WriteString(f, t, #PB_UTF8) : CloseFile(f) : EndIf
EndProcedure
Procedure.i Auf(name.s, frei.i = #False, anker.s = "") : ProcedureReturn HvAuf(1, O + "/" + name, anker, frei, T + "/regel/") : EndProcedure

; Was steht wirklich auf dem Bildschirm? Farbe eines Punktes der Ansicht (Punkte ab der linken oberen Ecke), -1 = kein Bild
CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  ImportC "" : ProbeDlsym.i(h.i, n.p-ascii) As "_dlsym" : EndImport
  PrototypeC.i ProbeMausF(*klasse, *sel, art.i, x.d, y.d, tasten.i, zeit.d, fenster.i, *was, nr.i, klicks.i, druck.f)
  Procedure Klick(x.i, y.i)                                    ; Mausklick nur für dieses Fenster, Mikes Zeiger bleibt stehen
    Protected ev, art, x0.d = GadgetX(1) + x, y0.d = WindowHeight(0) - GadgetY(1) - y, maus.ProbeMausF = ProbeDlsym(-2, "objc_msgSend"), topf, nr = CocoaMessage(0, WindowID(0), "windowNumber")
    For art = 1 To 2
      topf = CocoaMessage(0, 0, "NSAutoreleasePool new")
      ev = maus(MacObjcGetClass("NSEvent"), MacSelRegister("mouseEventWithType:location:modifierFlags:timestamp:windowNumber:context:eventNumber:clickCount:pressure:"), art, x0, y0, 0, ElapsedMilliseconds() / 1000.0, nr, 0, 0, 1, 1.0)
      If art = 1 : CocoaMessage(0, HvSicht, "mouseDown:", ev) : Else : CocoaMessage(0, HvSicht, "mouseUp:", ev) : EndIf : CocoaMessage(0, topf, "drain") : Laufen(60)
    Next
  EndProcedure
  PrototypeC.i ProbeBildF(x.d, y.d, b.d, h.d, art.l, nr.l, wie.l)
  Procedure.i Foto(datei.s)
    Protected f.ProbeBildF = ProbeDlsym(-2, "CGWindowListCreateImage"), bild, rep, daten, ok, topf = CocoaMessage(0, 0, "NSAutoreleasePool new")
    If f : bild = f(Infinity(), Infinity(), 0, 0, 8, CocoaMessage(0, WindowID(0), "windowNumber"), 1 | 16) : EndIf      ; CGRectNull, nur dieses Fenster, ein Bildpunkt je Punkt
    If bild
      rep = CocoaMessage(0, CocoaMessage(0, 0, "NSBitmapImageRep alloc"), "initWithCGImage:", bild)
      daten = CocoaMessage(0, rep, "representationUsingType:", 4, "properties:", CocoaMessage(0, 0, "NSDictionary dictionary"))
      ok = CocoaMessage(0, daten, "writeToFile:$", @datei, "atomically:", #NO) & $FF : CocoaMessage(0, rep, "release")
    EndIf
    CocoaMessage(0, topf, "drain") : ProcedureReturn ok
  EndProcedure
CompilerElse
  Procedure Klick(x.i, y.i)
    Protected p = RunProgram("xdotool", "mousemove " + Str(WindowX(0, #PB_Window_InnerCoordinate) + GadgetX(1) + x) + " " + Str(WindowY(0, #PB_Window_InnerCoordinate) + GadgetY(1) + y) + " sleep 0.1 mousedown 1 sleep 0.06 mouseup 1", "", #PB_Program_Open)
    While p And ProgramRunning(p) : WaitWindowEvent(10) : Wend : If p : CloseProgram(p) : EndIf
  EndProcedure
  Procedure.i Foto(datei.s)
    Protected p = RunProgram("ffmpeg", "-loglevel error -y -f x11grab -video_size " + Str(WindowWidth(0)) + "x" + Str(WindowHeight(0)) + " -i " + GetEnvironmentVariable("DISPLAY") + "+" + Str(WindowX(0, #PB_Window_InnerCoordinate)) + "," + Str(WindowY(0, #PB_Window_InnerCoordinate)) + " -frames:v 1 " + #DQUOTE$ + datei + #DQUOTE$, "", #PB_Program_Open)
    While p And ProgramRunning(p) : WaitWindowEvent(10) : Wend : If p : CloseProgram(p) : EndIf
    ProcedureReturn Bool(FileSize(datei) > 0)
  EndProcedure
CompilerEndIf
Procedure.i Farbe(x.i, y.i)
  Protected datei.s = T + "/foto.png", b, f = -1, oben
  DeleteFile(datei) : If Not Foto(datei) : ProcedureReturn -1 : EndIf
  b = LoadImage(#PB_Any, datei) : If b = 0 : ProcedureReturn -1 : EndIf
  oben = ImageHeight(b) - WindowHeight(0)                      ; macOS: Titelleiste ist mit drauf
  x + GadgetX(1) : y + GadgetY(1) + oben
  If StartDrawing(ImageOutput(b)) : If x < OutputWidth() And y < OutputHeight() : f = Point(x, y) & $FFFFFF : EndIf : StopDrawing() : EndIf
  FreeImage(b) : ProcedureReturn f
EndProcedure
Procedure.i Nah(f.i, r.i, g.i, b.i) : ProcedureReturn Bool(f >= 0 And Abs(Red(f) - r) < 40 And Abs(Green(f) - g) < 40 And Abs(Blue(f) - b) < 40) : EndProcedure
Procedure.s Rgb3(f.i) : ProcedureReturn IIfS(Bool(f < 0), "kein Foto", Str(Red(f)) + "/" + Str(Green(f)) + "/" + Str(Blue(f))) : EndProcedure

Global Dim Nr.i(2)
Procedure.i Prozesse(merken.i)
  Protected n, zahl
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If merken
      Protected topf = CocoaMessage(0, 0, "NSAutoreleasePool new")
      Nr(0) = CocoaMessage(0, HvSicht, "_gpuProcessIdentifier") & $FFFFFFFF : Nr(1) = CocoaMessage(0, HvSicht, "_webProcessIdentifier") & $FFFFFFFF
      Nr(2) = CocoaMessage(0, CocoaMessage(0, CocoaMessage(0, HvSicht, "configuration"), "websiteDataStore"), "_networkProcessIdentifier") & $FFFFFFFF
      CocoaMessage(0, topf, "drain")
    EndIf
    For n = 0 To 2 : If Nr(n) > 1 And SysKill(Nr(n), 0) = 0 : zahl + 1 : EndIf : Next
  CompilerElse
    Protected p = RunProgram("ps", "-o comm= --ppid " + Str(SysGetpid()), "", #PB_Program_Open | #PB_Program_Read), z.s
    While p And ProgramRunning(p) : If AvailableProgramOutput(p) : z = ReadProgramString(p) : If FindString(z, "WebKit") Or FindString(z, "bwrap") : zahl + 1 : EndIf : EndIf : Wend
    If p : CloseProgram(p) : EndIf
  CompilerEndIf
  ProcedureReturn zahl
EndProcedure

; --- Testseiten ------------------------------------------------------------------------------------------------------
Define s.s, h.s, ja.i, t0.q, i.i, vorher.i, f1.i
CreateDirectory(T) : CreateDirectory(O) : CreateDirectory(O + "/unten")
Schreibe("lokal.css", "body{background:rgb(20,180,60);margin:0}")
Schreibe("rahmen.html", "<body style='margin:0;background:rgb(30,60,220)'><img src='" + U + "/im-rahmen.png'><script>parent.document.title='RAHMENSKRIPT'</script>")
Schreibe("skript.js", "document.title='LOKALES SKRIPT';")
h = "<!doctype html><html><head><title>Ruhig</title><link rel=stylesheet href=lokal.css>"
h + "<link rel=preconnect href='" + U + "'><link rel=dns-prefetch href='" + U + "'><link rel=prefetch href='" + U + "/prefetch'><link rel=preload as=image href='" + U + "/preload.png'><link rel=modulepreload href='" + U + "/modul.js'>"
h + "<link rel=icon href='" + U + "/icon.png'><link rel=manifest href='" + U + "/manifest'><link rel=stylesheet href='" + U + "/stil.css'><link rel=prerender href='" + U + "/prerender'>"
h + "<style>@import url(" + U + "/import.css);@font-face{font-family:x;src:url(" + U + "/schrift.woff)}h1{font-family:x;background:url(" + U + "/hinten.png);cursor:url(" + U + "/zeiger.png),auto}</style>"
h + "<meta http-equiv=refresh content='1;url=" + U + "/weiter'><script src=skript.js></script><script src='" + U + "/skript.js'></script>"
h + "<script>document.title='SKRIPT LIEF';fetch('" + U + "/fetch');navigator.sendBeacon('" + U + "/beacon');new Image().src='" + U + "/js.png';new WebSocket('ws://127.0.0.1:" + Port + "/ws')</script></head>"
h + "<body onload=~document.title='ONLOAD LIEF'~><iframe src=rahmen.html style='position:absolute;left:0;top:100px;width:100px;height:100px;border:0'></iframe><div style='height:210px'></div><h1>Text</h1>"
h + "<img src='" + U + "/bild.png' onerror=~document.title='ONERROR LIEF'~><img srcset='" + U + "/satz.png 1x'><picture><source srcset='" + U + "/quelle.png'><img src=nix.png></picture><iframe src='" + U + "/rahmen'></iframe><iframe srcdoc=~<img src='" + U + "/srcdoc.png'>~></iframe>"
h + "<object data='" + U + "/objekt'></object><embed src='" + U + "/embed'><video autoplay muted preload=auto poster='" + U + "/poster.png' src='" + U + "/film.mp4'></video><audio autoplay preload=auto src='" + U + "/ton.mp3'></audio>"
h + "<svg><image href='" + U + "/svg.png' width=9 height=9 /><use href='" + U + "/use.svg#a'/></svg><input type=image src='" + U + "/knopf.png'><table background='" + U + "/tabelle.png'><tr><td>x</table>"
h + "<img src='//127.0.0.1:" + Port + "/ohne-schema.png'><img src='file://127.0.0.1/teil/x.png'><iframe src='file://rechner.invalid/teil/x.html'></iframe><img src='http://localhost:" + Port + "/localhost.png'><img src='data:image/svg+xml,<svg xmlns=~http://www.w3.org/2000/svg~><image href=~" + U + "/in-data.png~ width=~9~ height=~9~/></svg>'></body></html>"
h = ReplaceString(h, "~", Chr(34)) : Schreibe("böse.html", h)
s = "<!doctype html><meta charset=utf-8><title>Links</title><style>body{margin:0}a{display:block;height:40px;background:#ddd}</style>"
s + "<a href='" + U + "/klick'>Netz</a><a href='zweite.html#unten'>Datei</a><a href='#ende'>Stelle</a><a target=_blank href='" + U + "/neu'>Neuer Tab</a><a href=~javascript:document.title='JS'~>JS</a><a href='mailto:a@example.org'>Post</a><a ping='" + U + "/ping' href='unten/'>Ordner</a><a download href='lokal.css'>Laden</a>"
s + "<form action='" + U + "/formular'><button style='display:block;width:200px;height:40px'>Senden</button></form><div style='height:3000px'></div><div id=ende style='height:900px;background:rgb(200,40,40)'></div>"
Schreibe("links.html", ReplaceString(s, "~", Chr(34)))
Schreibe("zweite.html", "<title>Zweite</title>") : Schreibe("umleitung.html", "<title>Umleitung</title><meta http-equiv=refresh content='0;url=zweite.html'>")
Schreibe("ohne.html", "<title>Grüße</title>Grüße") : Schreibe("streng.xhtml", ~"<?xml version=\"1.0\"?><html xmlns=\"http://www.w3.org/1999/xhtml\"><head><title>Streng</title></head><body>x</body></html>")
Schreibe("frei.html", "<meta charset=utf-8><title>vorher</title><link rel=stylesheet href=lokal.css><body><iframe id=r src='rahmen.html'></iframe><a id=l href='" + U + "/unecht'>x</a><script>onload=async function(){var t='';try{t=await (await fetch('file:///etc/hosts')).text()}catch(e){t=''}var g=getComputedStyle(document.body).backgroundColor;document.title=(t?'LIEST DATEIEN ':'')+g;document.getElementById('l').click();window.open('" + U + "/fenster')}</script>")

OpenConsole()
If OpenWindow(0, 80, 80, 700, 520, "HTML-Probe") = 0 : End 2 : EndIf
ContainerGadget(1, 20, 30, 640, 460) : CloseGadgetList() : StickyWindow(0, #True)

; --- Schnell gewechselt, bevor die Sperre fertig übersetzt ist (nur Mac): jede Ansicht lädt höchstens einmal ------------------------------
CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  Auf("links.html") : Auf("zweite.html") : Auf("frei.html", #True) : Laufen(1500)
  Pruefe(Bool(HvRegel And HvLadungen = 1 And HvFrei And HvDa), "drei Dateien schnell hintereinander: nur die letzte lädt, und nur einmal (" + Str(HvLadungen) + ")")
  HvWeg() : DeleteFile(Zaehler)
  HvRegel = 0 : Auf("links.html") : Auf("zweite.html") : Laufen(1500) : Pruefe(Bool(HvLadungen = 2 And Titel() = "Zweite"), "zwei gesperrte: ebenso (" + Str(HvLadungen - 1) + ")")
CompilerEndIf

; --- Gesperrt ----------------------------------------------------------------------------------------------------------
t0 = ElapsedMilliseconds() : ja = Auf("böse.html") : Pruefe(ja, "Ansicht erzeugt " + HvGrund) : If Not ja : End 3 : EndIf
ja = WarteDa() : Pruefe(ja, "Seite steht nach " + Str(ElapsedMilliseconds() - t0) + " ms, Ordner mit Umlaut, Raute, Prozent, Plus und Fragezeichen " + HvFehler)
Laufen(3500)
Pruefe(Bool(Gehoert() = ""), "gesperrt: keine einzige Verbindung ins Netz " + Gehoert())
Pruefe(Bool(Titel() = "Ruhig"), "gesperrt: kein Skript lief (" + Titel() + ")")
Pruefe(Bool(HvLink = "" And HtmGleich(HvAdresse, HtmAdresse(O + "/böse.html"))), "die automatische Weiterleitung ins Netz geht nicht auf " + HvLink)
f1 = Farbe(400, 60) : Pruefe(Nah(f1, 20, 180, 60), "Stil aus dem Ordner wirkt (" + Rgb3(f1) + ")")
f1 = Farbe(50, 150) : Pruefe(Nah(f1, 30, 60, 220), "Rahmen aus dem Ordner ist zu sehen (" + Rgb3(f1) + ")")
CopyFile(T + "/foto.png", T + "/foto-gesperrt.png")

; --- Links -------------------------------------------------------------------------------------------------------------
Auf("links.html") : WarteDa() : WarteTitel("Links") : Laufen(500)
Klick(30, 20) : WarteLink() : Pruefe(Bool(HvLink = U + "/klick"), "Klick auf einen Netz-Link: „" + HvLink + "“") : HvLink = ""
Klick(30, 60) : WarteLink() : Define p.String, a.String
Pruefe(Bool(HtmZiel(HvLink, @p, @a) = #HtmZ_Datei And p\s = O + "/zweite.html" And a\s = "#unten"), "Link auf eine Datei daneben: „" + HvLink + "“") : HvLink = ""
Klick(30, 140) : WarteLink() : Pruefe(Bool(HvLink = U + "/neu"), "Link für einen neuen Tab: „" + HvLink + "“") : HvLink = ""
Klick(30, 180) : Laufen(500) : Pruefe(Bool(Titel() = "Links" And (HvLink = "" Or HtmZiel(HvLink, @p, @a) = #HtmZ_Nie)), "javascript:-Link tut nichts „" + HvLink + "“") : HvLink = ""
Klick(30, 220) : WarteLink() : Pruefe(Bool(HtmZiel(HvLink, @p, @a) = #HtmZ_Netz), "mailto: „" + HvLink + "“") : HvLink = ""
Klick(30, 260) : WarteLink() : Pruefe(Bool(HtmZiel(HvLink, @p, @a) = #HtmZ_Datei And FileSize(p\s) = -2), "Link auf einen Ordner: „" + p\s + "“") : HvLink = ""
Klick(30, 300) : Laufen(700) : Pruefe(Bool(Titel() = "Links"), "Herunterladen tut nichts „" + HvLink + "“") : HvLink = ""
Klick(30, 340) : Laufen(700) : Pruefe(Bool(Titel() = "Links" And HvLink = ""), "Formular wird nicht abgeschickt „" + HvLink + "“") : HvLink = ""
Klick(30, 100) : Laufen(700) : f1 = Farbe(300, 200) : Pruefe(Bool(HvLink = "" And Nah(f1, 200, 40, 40)), "Sprung an eine Stelle derselben Seite (" + Rgb3(f1) + ") " + HvLink)
Pruefe(Bool(Angefragt() = ""), "auch nach allen Klicks keine Anfrage " + Angefragt())
CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  If Proxys() < 0 : PrintN("  übersprungen: toter Proxy (erst ab macOS 14)") : Else : Pruefe(Bool(Proxys() = 1), "gesperrt: der tote Proxy ist gesetzt (" + Str(Proxys()) + ")") : EndIf
CompilerEndIf
DeleteFile(Zaehler)
HvRollen(#HvR_Anfang) : Laufen(600) : f1 = Farbe(300, 440) : Pruefe(Bool(Not Nah(f1, 200, 40, 40)), "Pos1 rollt an den Anfang (" + Rgb3(f1) + ")")
HvRollen(#HvR_Ende) : Laufen(600) : f1 = Farbe(300, 440) : Pruefe(Nah(f1, 200, 40, 40), "Ende rollt ans Ende (" + Rgb3(f1) + ")")
HvRollen(#HvR_Anfang) : Laufen(400) : HvZoom(2.0) : Laufen(500) : f1 = Farbe(300, 70) : Pruefe(Nah(f1, 221, 221, 221), "Zoom 200 % (" + Rgb3(f1) + ")")

; --- Freigegeben: beweist auch, dass der Horchposten hört ------------------------------------------------------------------
ja = Auf("böse.html", #True) : WarteDa() : Laufen(2500) : s = Gehoert()
Pruefe(Bool(FindString(s, "/bild.png") And FindString(s, "/fetch") And FindString(s, "/skript.js")), "freigegeben: Netz geht (" + Str(CountString(s, "/")) + " Anfragen)")
CompilerIf #PB_Compiler_OS = #PB_OS_MacOS : Pruefe(Bool(Proxys() < 1), "freigegeben: kein toter Proxy") : CompilerEndIf
DeleteFile(Zaehler) : ja = Auf("frei.html", #True) : WarteDa() : WarteTitel("rgb(20, 180, 60)")
Pruefe(Bool(Titel() = "rgb(20, 180, 60)"), "Skripte laufen, lesen aber keine fremden Dateien: „" + Titel() + "“") : Laufen(500)
Pruefe(Bool(HvLink = "" And FindString(Gehoert(), "/unecht") = 0), "ein Skript kann keinen Link selbst anklicken „" + HvLink + "“")

; --- SVG als Bild: lädt nichts nach, liest keine fremden Dateien -----------------------------------------------------------------
DeleteFile(Zaehler) : Define ob.i, oh.i, svg.i
s = ~"<?xml version='1.0'?><?xml-stylesheet href='" + U + ~"/svg.css'?><!DOCTYPE svg [<!ENTITY x SYSTEM '" + U + ~"/entity'>]><svg xmlns='http://www.w3.org/2000/svg' xmlns:xlink='http://www.w3.org/1999/xlink' width='40' height='20'>"
s + "<style>@import url(" + U + "/svg-import.css);@font-face{font-family:q;src:url(" + U + "/svg.woff)}</style><rect width='40' height='20' fill='#14b43c'/><image href='" + U + "/svg-bild.png' width='9' height='9'/><image xlink:href='" + U + "/svg-xlink.png' width='9' height='9'/>"
s + "<use href='" + U + "/svg-use.svg#a'/><text font-family='q'>&x;</text><script>fetch('" + U + "/svg-skript')</script><foreignObject width='9' height='9'><img xmlns='http://www.w3.org/1999/xhtml' src='" + U + "/svg-fremd.png'/></foreignObject></svg>"
Schreibe("entity.svg", s) : Schreibe("netz.svg", ReplaceString(Mid(s, FindString(s, "<svg ")), "&x;", "x"))
For i = 1 To 2                                                 ; eine fremde Entity lehnt librsvg ganz ab, darum auch ohne
  h = StringField("netz.svg|entity.svg", i, "|") : svg = BildSvg(O + "/" + h, 400, 400, RGB(255, 255, 255), RGB(238, 238, 238), @ob, @oh) : Laufen(800)
  Pruefe(Bool(Gehoert() = "" And (svg Or i = 2)), h + " mit Netzadressen: keine Verbindung (" + IIfS(Bool(svg), Str(ob) + " × " + Str(oh), "kein Bild") + ") " + Gehoert()) : If svg : FreeImage(svg) : EndIf
Next

; --- Alles andere --------------------------------------------------------------------------------------------------------
Auf("ohne.html") : WarteDa() : ja = WarteTitel("Grüße", 2000) : Pruefe(ja, "Umlaute ohne Angabe der Kodierung: „" + Titel() + "“")
Schreibe("ohne.html", "<title>Geändert</title>") : HvNeuLaden() : ja = WarteTitel("Geändert") : Pruefe(ja, "neu geladen")
Auf("streng.xhtml") : WarteDa() : ja = WarteTitel("Streng") : Pruefe(ja, "XHTML")
Auf("umleitung.html") : WarteDa() : ja = WarteTitel("Zweite") : Pruefe(ja, "Weiterleitung auf eine Datei daneben geht")
Auf("fehlt.html") : ja = WarteDa(3000) : Pruefe(Bool(Not ja And HvFehler <> ""), "fehlende Datei: " + HvFehler)
Auf("links.html", #False, "#ende") : WarteDa() : Laufen(900) : f1 = Farbe(300, 200) : Pruefe(Nah(f1, 200, 40, 40), "gleich an der richtigen Stelle geöffnet (" + Rgb3(f1) + ")")
OpenWindow(5, 200, 200, 500, 400, "Zweites") : ContainerGadget(6, 0, 0, 500, 400) : CloseGadgetList()
HvParken() : HvUmhaengen(6) : Laufen(300) : HvParken() : HvUmhaengen(1) : CloseWindow(5) : Laufen(400)
f1 = Farbe(300, 200) : Pruefe(Bool(Titel() = "Links" And Nah(f1, 200, 40, 40)), "in ein anderes Fenster und zurück, die Stelle bleibt (" + Rgb3(f1) + ")")
vorher = Prozesse(#True) : HvWeg() : Laufen(1000) : WaRest() : Laufen(600) : i = Prozesse(#False)
Pruefe(Bool(vorher >= 2 And i = 0), "Schließen beendet alles: " + Str(vorher) + " Prozesse offen, danach " + Str(i))
; Zu und gleich die nächste auf: Das Aufräumen der ersten fällt in die Zeit der zweiten. Gezählt werden einmal die Prozesse der ersten, einmal die der zweiten
For i = 1 To 2
  Auf("links.html") : WarteDa() : If i = 1 : vorher = Prozesse(#True) : EndIf
  HvWeg() : Laufen(300) : Auf("ohne.html") : WarteDa() : Laufen(700) : WaRest() : If i = 2 : vorher = Prozesse(#True) : EndIf
  Laufen(200) : ja = Bool(HvDa And HvFehler = "") : HvWeg() : Laufen(1000) : WaRest() : Laufen(500)
  Pruefe(Bool(ja And vorher >= 2 And Prozesse(#False) = 0), "schnell gewechselt, " + Str(i) + ". Ansicht: " + Str(vorher) + " Prozesse, danach " + Str(Prozesse(#False)))
Next
; Beide Ansichten zusammen: Schließen der einen darf der anderen nichts wegnehmen
WaFluechtig = #True : UseGadgetList(WindowID(0)) : ContainerGadget(7, 340, 30, 300, 300) : CloseGadgetList()
WaNeu(7, T + "/") : WaLaden(U + "/") : Auf("ohne.html") : WarteDa() : Laufen(500) : WaWeg() : Laufen(1100) : WaRest() : Laufen(400)
HvNeuLaden() : Laufen(500) : Pruefe(Bool(Titel() = "Geändert" And HvFehler = ""), "Internetseite zu, die HTML-Datei bleibt stehen " + HvFehler)
WaNeu(7, T + "/") : WaLaden(U + "/") : Laufen(600) : vorher = Prozesse(#True) : HvWeg() : Laufen(1100) : WaRest() : Laufen(300) : Define w.WaStand : WaStand(@w)
Pruefe(Bool(w\Titel = "Fremd" And w\Fehler = ""), "HTML-Datei zu, die Internetseite bleibt stehen „" + w\Titel + "“ " + w\Fehler)
WaWeg() : Laufen(1000) : WaRest() : Laufen(500) : i = Prozesse(#False) : Pruefe(Bool(i = 0), "beide zu: " + Str(i) + " Prozesse")
DeleteFile(Zaehler)
For i = 1 To 12 : Auf(StringField("böse.html|links.html|ohne.html", i % 3 + 1, "|")) : Laufen(20 * (i % 5)) : If i % 4 = 0 : HvWeg() : EndIf : Next
ja = Auf("links.html") : WarteDa() : ja = WarteTitel("Links") : Pruefe(Bool(ja And Gehoert() = ""), "zwölfmal mitten im Laden gewechselt, danach geht es normal weiter " + Gehoert())
HvWeg() : Laufen(1000) : WaRest() : Laufen(200)
PrintN(IIfS(Bool(Fehler = 0), "HTMLPROBE OK", "HTMLPROBE: " + Str(Fehler) + " Fehler"))
End Bool(Fehler <> 0)
