; web_probe.pb – prüft src/plattform/webansicht.pbi mit einem eigenen Webserver, ohne Internet (Claude, 23.12.2026)
; Aufruf über tests/web_pruefen.sh (startet tests/web_server.py). Rückgabe 0 = alles ok.
EnableExplicit
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/eintraege.pbi"
XIncludeFile "../src/kern/anordnung.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/plattform/mac.pbi"
XIncludeFile "../src/plattform/webansicht.pbi"

Global Fehler.i, S.WaStand, Basis.s = ProgramParameter(0), Ordner.s = ProgramParameter(1)
Procedure Pruefe(gut.i, text.s)
  If gut : PrintN("  ok   " + text) : Else : PrintN("  FEHL " + text) : Fehler + 1 : EndIf
EndProcedure
Procedure Laufen(ms.i)
  Protected ende.q = ElapsedMilliseconds() + ms
  Repeat : WaitWindowEvent(10) : Until ElapsedMilliseconds() >= ende
EndProcedure
Procedure.i WarteAuf(titel.s, ms.i = 6000)                     ; bis die Seite mit diesem Titel fertig ist
  Protected ende.q = ElapsedMilliseconds() + ms
  Repeat : WaitWindowEvent(10) : WaStand(@S) : If S\Titel = titel And Not S\Laedt : ProcedureReturn #True : EndIf : Until ElapsedMilliseconds() >= ende
  ProcedureReturn #False
EndProcedure
Procedure.i WarteFehler(ms.i = 6000)
  Protected ende.q = ElapsedMilliseconds() + ms
  Repeat : WaitWindowEvent(10) : Until WaFehler <> "" Or WaMeldung <> "" Or ElapsedMilliseconds() >= ende
  ProcedureReturn Bool(WaFehler <> "" Or WaMeldung <> "")
EndProcedure
Procedure Skript(js.s)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    CocoaMessage(0, WaSicht, "evaluateJavaScript:$", @js, "completionHandler:", 0)
  CompilerElse
    Protected *f = GetFunction(WaBibliothek, "webkit_web_view_evaluate_javascript"), *t = UTF8(js)
    CallCFunctionFast(*f, WaSicht, *t, -1, 0, 0, 0, 0, 0) : FreeMemory(*t)
  CompilerEndIf
EndProcedure

; Welche Prozesse gehören zur offenen Seite, und welche davon leben noch? Mac: Nummern von WebKit erfragen, Linux: Kinder dieses Programms
Global Dim Nr.i(2)
Procedure.i Prozesse(merken.i)
  Protected n, zahl
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If merken
      Protected topf = CocoaMessage(0, 0, "NSAutoreleasePool new")      ; sonst hält die Probe selbst den Netzwerk-Prozess fest
      Nr(0) = CocoaMessage(0, WaSicht, "_gpuProcessIdentifier") & $FFFFFFFF : Nr(1) = CocoaMessage(0, WaSicht, "_webProcessIdentifier") & $FFFFFFFF
      Nr(2) = CocoaMessage(0, CocoaMessage(0, CocoaMessage(0, WaSicht, "configuration"), "websiteDataStore"), "_networkProcessIdentifier") & $FFFFFFFF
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
Procedure Zu(text.s)                                          ; schließen wie im Programm: danach darf nichts mehr laufen
  Protected vorher = Prozesse(#True), danach
  WaWeg() : Laufen(1000) : WaRest() : Laufen(600) : danach = Prozesse(#False)
  Pruefe(Bool(vorher >= 2 And danach = 0), text + ": " + Str(vorher) + " Prozesse offen, danach " + Str(danach))
EndProcedure

CompilerIf #PB_Compiler_OS = #PB_OS_Linux
  ImportC "-lgtk-3" : ProbeZiele.i(*teil) As "gtk_drag_dest_get_target_list" : EndImport
CompilerEndIf
Procedure.i ZiehZiele(sicht.i)                                 ; wie viele Teile der Ansicht nehmen Gezogenes an?
  Protected zahl
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Protected teile = CocoaMessage(0, sicht, "subviews"), n, i
    zahl = Bool(CocoaMessage(0, CocoaMessage(0, sicht, "registeredDraggedTypes"), "count") > 0)
    n = CocoaMessage(0, teile, "count") : For i = 0 To n - 1 : zahl + ZiehZiele(CocoaMessage(0, teile, "objectAtIndex:", i)) : Next
  CompilerElse
    zahl = Bool(ProbeZiele(sicht) <> 0)
  CompilerEndIf
  ProcedureReturn zahl
EndProcedure

OpenConsole()
If OpenWindow(0, 60, 60, 700, 500, "Probe") = 0 : End 2 : EndIf
ContainerGadget(1, 10, 10, 600, 400) : CloseGadgetList()
WaFluechtig = Bool(Ordner = "") : If Ordner = "" : Ordner = GetTemporaryDirectory() : EndIf
Define t.q = ElapsedMilliseconds(), ja.i
ja = WaNeu(1, Ordner) : Pruefe(ja, "Ansicht erzeugt (" + Str(ElapsedMilliseconds() - t) + " ms) " + WaGrund)
If WaSicht = 0 : End 3 : EndIf
t = ElapsedMilliseconds() : WaLaden(Basis + "/")
ja = WarteAuf("Startseite") : Pruefe(ja, "Seite geladen (" + Str(ElapsedMilliseconds() - t) + " ms), Adresse " + S\Adresse)
Pruefe(Bool(Not S\Zurueck And Not S\Vor), "noch kein Zurück")
Skript("document.getElementById('zwei').click()")
ja = Bool(WarteAuf("Seite zwei") And S\Zurueck) : Pruefe(ja, "Link geöffnet, Zurück geht")
WaZurueck() : ja = Bool(WarteAuf("Startseite") And S\Vor) : Pruefe(ja, "Zurück, danach geht Vor")
Skript("document.getElementById('neu').click()")
ja = WarteAuf("Neuer Tab") : Pruefe(ja, "Link für einen neuen Tab geht in derselben Ansicht auf")
WaZurueck() : WarteAuf("Startseite")
CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  Skript("window.open('/neu')")
CompilerElse                                                    ; ohne echten Klick sperrt WebKitGTK window.open
  Laufen(300) : RunProgram("sh", "-c " + #DQUOTE$ + "eval $(xdotool search --name ^Probe$ getwindowgeometry --shell); xdotool mousemove $((X+60)) $((Y+370)) click 1" + #DQUOTE$, "")
CompilerEndIf
ja = WarteAuf("Neuer Tab") : Pruefe(ja, "window.open ebenso")
WaZurueck() : WarteAuf("Startseite") : WaMeldung = ""
Skript("document.getElementById('datei').click()") : WarteFehler(3000)
Pruefe(Bool(WaMeldung = #Wa_Laden$ And S\Titel = "Startseite"), "Download abgelehnt: " + WaMeldung) : WaMeldung = ""
Skript("document.getElementById('zip').click()") : WarteFehler(3000)
Pruefe(Bool(WaMeldung = #Wa_Laden$), "Datei, die der Browser nicht zeigen kann, abgelehnt: " + WaMeldung) : WaMeldung = "" : WaFehler = ""
Skript("document.getElementById('post').click()") : WarteFehler(3000)
Pruefe(Bool(WaMeldung = #Wa_NurHier$), "mailto abgelehnt: " + WaMeldung) : WaMeldung = ""
Skript("location.href = 'file:///etc/hosts'") : Laufen(600) : WaStand(@S)
Pruefe(Bool(S\Adresse = Basis + "/"), "Datei vom Rechner bleibt zu: " + S\Adresse) : WaMeldung = "" : WaFehler = ""
WaLaden("file:///etc/hosts") : WaLaden("javascript:alert(1)") : Laufen(300) : WaStand(@S)
Pruefe(Bool(S\Adresse = Basis + "/"), "auch beim Aufruf aus dem Programm")
Skript("document.getElementById('rahmen').src='/zwei'") : Laufen(500) : Pruefe(Bool(WaMeldung = "" And WaFehler = ""), "Rahmen in der Seite stört nicht " + WaMeldung + WaFehler)
Skript("alert('x'); document.title = 'nach alert'") : ja = WarteAuf("nach alert", 3000) : Pruefe(ja, "alert() blockiert das Programm nicht")
Skript("navigator.mediaDevices ? navigator.mediaDevices.getUserMedia({audio:true}).then(()=>{document.title='AN'},()=>{document.title='AUS'}) : document.title='AUS'")
ja = WarteAuf("AUS", 3000) : Pruefe(ja, "Mikrofon bleibt zu (" + S\Titel + ")")
OpenWindow(5, 200, 200, 500, 400, "Eigenes Fenster") : ContainerGadget(6, 0, 0, 500, 400) : CloseGadgetList()
Skript("document.title = 'umgezogen'") : WarteAuf("umgezogen", 2000)
WaUmhaengen(6) : Laufen(500) : WaStand(@S) : Pruefe(Bool(S\Titel = "umgezogen"), "in ein anderes Fenster gehängt, Seite bleibt stehen")
WaPlatz(500, 380) : WaUmhaengen(1) : CloseWindow(5) : Laufen(400) : WaStand(@S) : Pruefe(Bool(S\Titel = "umgezogen"), "und wieder zurück")
WaFokus() : Laufen(200) : ja = WaHatFokus() : Pruefe(ja, "Tastatur gehört der Seite")
WaLaden("http://127.0.0.1:59998/") : ja = Bool(WarteFehler() And WaFehler <> "") : Pruefe(ja, "nicht erreichbar: " + WaFehler)
WaLaden(Basis + "/keks") : ja = WarteAuf("Keks 0") : Pruefe(ja, "erster Besuch: " + S\Titel + " " + S\Fehler)
WaNeuLaden() : ja = WarteAuf("Keks 1") : Pruefe(ja, "Cookie kommt beim Neuladen zurück: " + S\Titel)
If ProgramParameter(2) = "halten" : WaLaden(Basis + "/") : Laufen(3000) : EndIf
Zu("Schließen beendet alles") : Pruefe(Bool(WaSicht = 0), "Ansicht weg")
WaStand(@S) : Pruefe(Bool(S\Titel = ""), "Stand ohne Ansicht ist leer")
ja = WaNeu(1, Ordner) : Pruefe(ja, "zweites Mal öffnen") : WaLaden(Basis + "/keks")
WarteAuf("Keks 1", 3000)
Pruefe(Bool(S\Titel = IIfS(WaFluechtig, "Keks 0", "Keks 1")), "Cookies " + IIfS(WaFluechtig, "vergessen", "behalten") + ": " + S\Titel)
If Not WaFluechtig
  Laufen(500) : WaDatenLoeschen(Ordner) : Laufen(1200) : WaLaden(Basis + "/keks") : WarteAuf("Keks 0", 3000)
  Pruefe(Bool(S\Titel = "Keks 0"), "„Internet-Daten löschen“ vergisst Cookies: " + S\Titel)
EndIf
; Verbindung reißt mitten in der Seite ab: Der geladene Teil bleibt stehen, „Zurück“ führt zur Seite davor
WaLaden(Basis + "/zwei") : WarteAuf("Seite zwei") : WaLaden(Basis + "/abbruch") : ja = WarteAuf("Abbruch") : Laufen(300) : WaStand(@S)
Pruefe(Bool(ja And S\Fehler = "" And S\Zurueck), "Abbruch mitten in der Seite: der Anfang bleibt lesbar " + S\Fehler)
WaZurueck() : ja = WarteAuf("Seite zwei") : Pruefe(ja, "danach führt Zurück zur vorigen Seite: " + S\Titel)
; Drucken und Dateien hineinziehen
WaMeldung = "" : Skript("window.print()") : Laufen(500)
CompilerIf #PB_Compiler_OS = #PB_OS_Linux
  Pruefe(Bool(WaMeldung <> ""), "window.print() öffnet keinen Druckdialog: " + WaMeldung) : WaMeldung = ""
CompilerEndIf
ja = ZiehZiele(WaSicht) : Pruefe(Bool(ja = 0), "nichts in der Seite nimmt gezogene Dateien an (" + Str(ja) + " Ziele)")
; Cookie-Hinweise: aus = nichts passiert, an = nur der richtige Knopf
Define seite.s, k
WaLaden(Basis + "/hinweis1") : WarteAuf("Hinweis") : Laufen(1200) : WaStand(@S) : Pruefe(Bool(S\Titel = "Hinweis"), "Cookie-Hinweis bleibt stehen, solange es nicht eingeschaltet ist")
WaWeg() : WaCookies = #True : ja = WaNeu(1, Ordner)
For k = 1 To 3
  seite = StringField("im Fenster|spät im Schattenbaum|in einem fremden Rahmen", k, "|")
  WaLaden(Basis + "/hinweis" + Str(k)) : ja = WarteAuf("Angenommen", 5000) : Pruefe(ja, "Cookie-Hinweis angenommen, " + seite + ": " + S\Titel)
Next
WaLaden(Basis + "/vertrag") : WarteAuf("Vertrag") : Laufen(2500) : WaStand(@S) : Pruefe(Bool(S\Titel = "Vertrag"), "Vertrag, Bestellung, Abo und Formular bleiben unberührt: " + S\Titel)
WaCookies = #False
; Belastung: mitten im Laden umhängen und schließen, Rückmeldungen dürfen danach nichts mehr treffen
OpenWindow(5, 200, 200, 500, 400, "Eigenes Fenster") : ContainerGadget(6, 0, 0, 500, 400) : CloseGadgetList()
Define runde
For runde = 1 To 12
  WaWeg() : If Not WaNeu(IIfI(runde % 2, 1, 6), Ordner) : Break : EndIf
  WaLaden(Basis + "/langsam") : Laufen(15 * (runde % 4)) : WaUmhaengen(IIfI(runde % 2, 6, 1)) : Laufen(10 * (runde % 3)) : WaUmhaengen(IIfI(runde % 2, 1, 6))
  If runde % 3 = 0 : WaZurueck() : WaNeuLaden() : EndIf
Next
WaWeg() : Laufen(900) : Pruefe(Bool(runde = 13 And WaSicht = 0), "zwölfmal mitten im Laden umgehängt und geschlossen")
ja = WaNeu(1, Ordner) : WaLaden(Basis + "/zwei") : ja = Bool(ja And WarteAuf("Seite zwei")) : Pruefe(ja, "danach geht es ganz normal weiter")
CloseWindow(5)
Zu("nach der Belastung") : ja = WaNeu(1, Ordner) : WaLaden(Basis + "/langsam") : Laufen(400) : Zu("mitten im Laden geschlossen")
If Not WaFluechtig                                            ; löschen, während die letzte Seite gerade zugeht: gelöscht muss es trotzdem sein
  ja = WaNeu(1, Ordner) : WaLaden(Basis + "/keks") : WarteAuf("Keks 0", 3000) : WaLaden(Basis + "/keks") : WarteAuf("Keks 1", 3000) : seite = S\Titel
  WaWeg() : WaDatenLoeschen(Ordner) : Laufen(3000) : WaRest() : Laufen(300)
  ja = WaNeu(1, Ordner) : WaLaden(Basis + "/keks") : WarteAuf("Keks 0", 3000)
  Pruefe(Bool(seite = "Keks 1" And S\Titel = "Keks 0"), "löschen direkt nach dem Schließen: vorher " + seite + ", nachher " + S\Titel)
  Zu("auch danach läuft nichts weiter")
EndIf
PrintN(IIfS(Bool(Fehler = 0), "WEBPROBE OK", "WEBPROBE: " + Str(Fehler) + " Fehler"))
End Bool(Fehler <> 0)
