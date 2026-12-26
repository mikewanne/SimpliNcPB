; webansicht.pbi – eine Internetseite im eigenen Programm zeigen (Claude, 23.12.2026)
; Es gibt immer nur EINE Ansicht. Nur im Hauptthread.
; Der Seitenteil des Systems (macOS: WebKit · Linux: WebKitGTK 4.1) wird erst mit WaNeu() geladen, nicht beim Programmstart:
; Wer keine Seite öffnet, zahlt weder Startzeit noch Speicher, und unter Linux startet das Programm auch ohne das Paket.
; Erlaubt sind nur http und https. Neue Fenster gehen in derselben Ansicht auf, Downloads, Kamera und Mikrofon sind aus.
;
;   WaNeu(behaelter, ordner)   Ansicht in ein ContainerGadget setzen, #False = System kann es nicht (WaGrund)
;   Zu heißt zu (Mike, 23.12.2026): Nur die gezeigte Seite liegt im Speicher, keine frühere. Etwa 1 s nach WaWeg() muss der Aufrufer
;   WaRest() rufen: Das beendet auch den letzten Prozess von WebKit. Nach WaDatenLoeschen() ohne offene Seite ebenso, etwa 3 s später.
;   WaLaden(adresse) · WaZurueck() · WaVor() · WaNeuLaden() · WaStand(@s) · WaPlatz(b, h) · WaUmhaengen(behaelter) · WaWeg()
EnableExplicit

Structure WaStand
  Titel.s
  Adresse.s
  Laedt.i
  Anteil.d                   ; 0 bis 1
  Zurueck.i
  Vor.i
  Fehler.s                   ; "" = keiner
EndStructure

Global WaSicht.i                                              ; 0 = keine Ansicht
Global HvSicht.i                                              ; die zweite, getrennte Ansicht für HTML-Dateien (htmlansicht.pbi)
Global WaFehlerAdresse.s                                     ; die Adresse, die nicht ging
Global WaFehler.s, WaMeldung.s                                ; WaMeldung: einmaliger Hinweis („Herunterladen …“), der Aufrufer leert ihn
Global WaGrund.s                                              ; warum WaNeu() nicht ging
Global WaFluechtig.i                                          ; #True (Tests): nichts auf der Platte behalten

#Wa_NurHier$ = "Dieser Link gehört zu einem anderen Programm. Öffne die Seite dafür im Browser."
#Wa_Laden$ = "Herunterladen geht nur im Browser."

Global WaCookies.i                                            ; vor WaNeu() setzen: Cookie-Hinweise der Seiten selbst wegklicken (cookies.js)
DataSection
  WaCookieSkript:
  IncludeBinary #PB_Compiler_FilePath + "cookies.js"
  Data.b 0
EndDataSection

Procedure.i WaErlaubt(adresse.s)                              ; Hauptseite: nur Netzseiten
  Protected a.s = LCase(Left(adresse, 8))
  ProcedureReturn Bool(Left(a, 7) = "http://" Or a = "https://" Or LCase(adresse) = "about:blank")
EndProcedure

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS

  Global WaVorrat, WaSpeicher                                  ; Prozessgruppe und Cookies der zuletzt geschlossenen Ansicht, nur bis WaRest()
  PrototypeC WaBlockZahl(block.i, wert.i)
  Structure WaBlock                                           ; Aufbau eines Objective-C-Blocks
    isa.i
    flags.l
    frei.l
    aufruf.i
    beschreibung.i
  EndStructure
  Structure WaBlockArt
    frei.i
    groesse.i
  EndStructure
  Global WaHelfer.i, WaBibliothek.i, WaLeer.WaBlock, WaLeerArt.WaBlockArt

  Procedure.s WaText(ns.i)
    Protected p
    If ns : p = CocoaMessage(0, ns, "UTF8String") : EndIf
    If p : ProcedureReturn PeekS(p, -1, #PB_UTF8) : EndIf
    ProcedureReturn ""
  EndProcedure
  Procedure.s WaUrlText(url.i)
    If url = 0 : ProcedureReturn "" : EndIf                    ; Empfänger 0 hieße in PureBasic „Klasse suchen“
    ProcedureReturn WaText(CocoaMessage(0, url, "absoluteString"))
  EndProcedure
  Procedure WaAntwort(block.i, wert.i)
    Protected ruf.WaBlockZahl
    If block : ruf = PeekI(block + OffsetOf(WaBlock\aufruf)) : ruf(block, wert) : EndIf
  EndProcedure
  ProcedureC WaNichts(block.i) : EndProcedure

  ; Vor jedem Seitenwechsel: 0 = nein, 1 = ja
  ProcedureC WaDarfHin(self.i, cmd.i, sicht.i, aktion.i, block.i)
    Protected rahmen = CocoaMessage(0, aktion, "targetFrame"), haupt, a.s = WaUrlText(CocoaMessage(0, CocoaMessage(0, aktion, "request"), "URL"))
    haupt = Bool(rahmen = 0) : If rahmen : haupt = CocoaMessage(0, rahmen, "isMainFrame") & $FF : EndIf
    If CocoaMessage(0, aktion, "shouldPerformDownload") & $FF
      WaMeldung = #Wa_Laden$ : WaAntwort(block, 0)
    ElseIf (haupt And Not WaErlaubt(a)) Or LCase(Left(a, 5)) = "file:"
      WaMeldung = #Wa_NurHier$ : WaAntwort(block, 0)
    Else
      WaAntwort(block, 1)
    EndIf
  EndProcedure
  ProcedureC WaDarfZeigen(self.i, cmd.i, sicht.i, antwort.i, block.i)
    If CocoaMessage(0, antwort, "canShowMIMEType") & $FF : WaAntwort(block, 1) : Else : WaMeldung = #Wa_Laden$ : WaAntwort(block, 0) : EndIf
  EndProcedure
  ProcedureC.i WaNeuesFenster(self.i, cmd.i, sicht.i, einst.i, aktion.i, merkmale.i)      ; Link „in neuem Tab“: hier öffnen
    Protected bitte = CocoaMessage(0, aktion, "request")
    If WaErlaubt(WaUrlText(CocoaMessage(0, bitte, "URL"))) : CocoaMessage(0, sicht, "loadRequest:", bitte) : EndIf
    ProcedureReturn 0
  EndProcedure
  Procedure.s WaFehlerText(nr.i, sonst.s)                      ; das System meldet sich hier nur englisch
    Select nr
      Case -1009 : ProcedureReturn "Es besteht keine Verbindung zum Internet."
      Case -1003, -1006 : ProcedureReturn "Diesen Rechner gibt es nicht. Ist die Adresse richtig geschrieben?"
      Case -1004 : ProcedureReturn "Der Rechner nimmt keine Verbindung an."
      Case -1001 : ProcedureReturn "Die Seite antwortet nicht."
      Case -1005 : ProcedureReturn "Die Verbindung ist abgebrochen."
      Case -1007 : ProcedureReturn "Die Seite leitet endlos im Kreis weiter."
      Case -1022 : ProcedureReturn "Die Seite ist unverschlüsselt und wird vom System abgelehnt."
      Case -1206 To -1200 : ProcedureReturn "Die sichere Verbindung klappt nicht, das Zertifikat der Seite ist ungültig. Sie wird nicht geladen."
    EndSelect
    ProcedureReturn sonst
  EndProcedure
  ProcedureC WaMisslungen(self.i, cmd.i, sicht.i, weg.i, fehler.i)
    Protected nr = CocoaMessage(0, fehler, "code")
    If nr = -999 Or nr = 102 Or nr = 204 : ProcedureReturn : EndIf      ; abgebrochen, von uns abgelehnt, Mediendatei
    WaFehler = WaFehlerText(nr, WaText(CocoaMessage(0, fehler, "localizedDescription")))
    Protected mehr = CocoaMessage(0, fehler, "userInfo"), schluessel.s = "NSErrorFailingURLKey"
    WaFehlerAdresse = "" : If mehr : WaFehlerAdresse = WaUrlText(CocoaMessage(0, mehr, "objectForKey:$", @schluessel)) : EndIf
  EndProcedure
  ProcedureC WaAngekommen(self.i, cmd.i, sicht.i, weg.i) : WaFehler = "" : EndProcedure
  ProcedureC WaAbgestuerzt(self.i, cmd.i, sicht.i) : WaFehlerAdresse = "" : WaFehler = "Die Seite ist abgestürzt. „Neu laden“ holt sie zurück." : EndProcedure
  ProcedureC WaKeineAufnahme(self.i, cmd.i, sicht.i, herkunft.i, rahmen.i, art.i, block.i) : WaAntwort(block, 2) : EndProcedure

  Procedure.i WaBereit()
    Protected cls
    If WaHelfer : ProcedureReturn #True : EndIf
    If WaBibliothek = 0 : WaBibliothek = OpenLibrary(#PB_Any, "/System/Library/Frameworks/WebKit.framework/WebKit") : EndIf
    If WaBibliothek = 0 Or MacObjcGetClass("WKWebView") = 0 : WaGrund = "WebKit lässt sich nicht laden." : ProcedureReturn #False : EndIf
    cls = MacObjcAllocateClassPair(MacObjcGetClass("NSObject"), "SimpliNcPbWebHelfer", 0)
    If cls = 0 : ProcedureReturn #False : EndIf
    MacClassAddMethod(cls, MacSelRegister("webView:decidePolicyForNavigationAction:decisionHandler:"), @WaDarfHin(), "v@:@@@?")
    MacClassAddMethod(cls, MacSelRegister("webView:decidePolicyForNavigationResponse:decisionHandler:"), @WaDarfZeigen(), "v@:@@@?")
    MacClassAddMethod(cls, MacSelRegister("webView:createWebViewWithConfiguration:forNavigationAction:windowFeatures:"), @WaNeuesFenster(), "@@:@@@@")
    ; Nur Fehler, bevor etwas da ist. Bricht die Verbindung mitten in der Seite ab, bleibt der geladene Teil stehen wie in jedem Browser
    MacClassAddMethod(cls, MacSelRegister("webView:didFailProvisionalNavigation:withError:"), @WaMisslungen(), "v@:@@@")
    MacClassAddMethod(cls, MacSelRegister("webView:didCommitNavigation:"), @WaAngekommen(), "v@:@@")
    MacClassAddMethod(cls, MacSelRegister("webViewWebContentProcessDidTerminate:"), @WaAbgestuerzt(), "v@:@")
    MacClassAddMethod(cls, MacSelRegister("webView:requestMediaCapturePermissionForOrigin:initiatedByFrame:type:decisionHandler:"), @WaKeineAufnahme(), "v@:@@@q@?")
    MacObjcRegisterClassPair(cls)
    WaHelfer = CocoaMessage(0, CocoaMessage(0, cls, "alloc"), "init")
    ProcedureReturn Bool(WaHelfer <> 0)
  EndProcedure

  Procedure.i WaLeerBlock()                                    ; „fertig, danke“ für Aufrufe, die eine Rückmeldung verlangen
    Protected isa = GetFunction(WaBibliothek, "_NSConcreteGlobalBlock")
    If isa = 0 : ProcedureReturn 0 : EndIf
    WaLeerArt\groesse = SizeOf(WaBlock) : WaLeer\isa = isa : WaLeer\flags = 1 << 28 : WaLeer\aufruf = @WaNichts() : WaLeer\beschreibung = @WaLeerArt
    ProcedureReturn @WaLeer
  EndProcedure
  Procedure.i WaKann(objekt.i, methode.s) : ProcedureReturn Bool(objekt And CocoaMessage(0, objekt, "respondsToSelector:", MacSelRegister(methode)) & $FF) : EndProcedure

  ; Speicher für Cookies und Zwischenablage der Seiten. Mit eigener Kennung (ab macOS 14) gehört er nur der Ansicht: Geht sie, endet auch
  ; der Netzwerk-Prozess. Den gemeinsamen Speicher (defaultDataStore) gäbe WebKit nie wieder frei, der Prozess liefe bis zum Programmende.
  Procedure.i WaLager()
    Protected klasse = MacObjcGetClass("WKWebsiteDataStore"), kennung, name.s = "5C0B6C0E-53D1-4E0B-9B8E-1A5D3F1C7A31"
    If WaFluechtig : ProcedureReturn CocoaMessage(0, 0, "WKWebsiteDataStore nonPersistentDataStore") : EndIf
    If WaKann(klasse, "dataStoreForIdentifier:")
      kennung = CocoaMessage(0, CocoaMessage(0, CocoaMessage(0, 0, "NSUUID alloc"), "initWithUUIDString:$", @name), "autorelease")
      If kennung : ProcedureReturn CocoaMessage(0, klasse, "dataStoreForIdentifier:", kennung) : EndIf
    EndIf
    ProcedureReturn CocoaMessage(0, 0, "WKWebsiteDataStore defaultDataStore")
  EndProcedure

  Procedure WaSkriptDazu(sammlung.i)                           ; cookies.js in jeden Rahmen, in einer eigenen Welt: Die Seite sieht und ändert es nicht
    Protected js.s = PeekS(?WaCookieSkript, -1, #PB_UTF8), skript, welt = MacObjcGetClass("WKContentWorld")
    If sammlung = 0 Or welt = 0 : ProcedureReturn : EndIf
    skript = CocoaMessage(0, CocoaMessage(0, 0, "WKUserScript alloc"), "initWithSource:$", @js, "injectionTime:", 1, "forMainFrameOnly:", #NO, "inContentWorld:", CocoaMessage(0, welt, "defaultClientWorld"))
    If skript : CocoaMessage(0, sammlung, "addUserScript:", skript) : CocoaMessage(0, skript, "release") : EndIf
  EndProcedure
  Declare WaRest()
  Procedure WaBeenden(nr.i) : If nr > 1 And nr <= 9999999 : SysKill(nr, 9) : EndIf : EndProcedure
  Procedure.i WaNeu(behaelter.i, ordner.s)
    Protected einst, r.NSRect, wahl, topf
    If WaSicht : ProcedureReturn #True : EndIf
    If Not WaBereit() : ProcedureReturn #False : EndIf
    topf = CocoaMessage(0, 0, "NSAutoreleasePool new")          ; sonst hält das System Seite und Speicher noch lange fest
    WaRest()                                                    ; gleich wieder geöffnet: erst den Rest der vorigen Seite beenden
    WaFehler = "" : WaMeldung = ""
    einst = CocoaMessage(0, 0, "WKWebViewConfiguration new")
    CocoaMessage(0, einst, "setWebsiteDataStore:", WaLager())
    wahl = CocoaMessage(0, einst, "preferences")                ; frühere Seiten nicht im Speicher aufheben, „Zurück“ lädt neu
    If WaKann(wahl, "_setUsesPageCache:") : CocoaMessage(0, wahl, "_setUsesPageCache:", #NO) : EndIf
    If WaCookies : WaSkriptDazu(CocoaMessage(0, einst, "userContentController")) : EndIf
    r\size\width = GadgetWidth(behaelter) : r\size\height = GadgetHeight(behaelter)
    WaSicht = CocoaMessage(0, CocoaMessage(0, 0, "WKWebView alloc"), "initWithFrame:@", @r, "configuration:", einst)
    CocoaMessage(0, einst, "release")
    If WaSicht = 0 : CocoaMessage(0, topf, "drain") : WaGrund = "WebKit gibt keine Ansicht her." : ProcedureReturn #False : EndIf
    CocoaMessage(0, WaSicht, "setNavigationDelegate:", WaHelfer) : CocoaMessage(0, WaSicht, "setUIDelegate:", WaHelfer)
    CocoaMessage(0, WaSicht, "setAllowsBackForwardNavigationGestures:", #YES) : CocoaMessage(0, WaSicht, "setAllowsMagnification:", #YES)
    CocoaMessage(0, WaSicht, "setAutoresizingMask:", 18)
    CocoaMessage(0, WaSicht, "unregisterDraggedTypes")           ; Dateien lassen sich nicht in die Seite ziehen: Hochladen gehört in den Browser
    CocoaMessage(0, GadgetID(behaelter), "addSubview:", WaSicht)
    CocoaMessage(0, topf, "drain") : ProcedureReturn #True
  EndProcedure

  Procedure WaPlatz(b.i, h.i)
    Protected r.NSRect
    If WaSicht : r\size\width = b : r\size\height = h : CocoaMessage(0, WaSicht, "setFrame:@", @r) : EndIf
  EndProcedure
  Procedure WaUmhaengen(behaelter.i)                           ; in ein anderes Fenster, die Seite bleibt stehen
    If WaSicht : CocoaMessage(0, GadgetID(behaelter), "addSubview:", WaSicht) : WaPlatz(GadgetWidth(behaelter), GadgetHeight(behaelter)) : EndIf
  EndProcedure
  Procedure WaWeg()
    Protected topf, einst, kekse
    If WaSicht = 0 : ProcedureReturn : EndIf
    topf = CocoaMessage(0, 0, "NSAutoreleasePool new")
    CocoaMessage(0, WaSicht, "stopLoading") : CocoaMessage(0, WaSicht, "setNavigationDelegate:", 0) : CocoaMessage(0, WaSicht, "setUIDelegate:", 0)
    WaRest()
    einst = CocoaMessage(0, WaSicht, "configuration")            ; beides nur bis WaRest()
    If einst : WaVorrat = CocoaMessage(0, einst, "processPool") : WaSpeicher = CocoaMessage(0, einst, "websiteDataStore") : EndIf
    If WaVorrat : CocoaMessage(0, WaVorrat, "retain") : EndIf
    If WaSpeicher                                               ; Cookies sofort auf die Platte: Der Netzwerk-Prozess endet gleich, sonst gingen die letzten verloren
      CocoaMessage(0, WaSpeicher, "retain") : kekse = CocoaMessage(0, WaSpeicher, "httpCookieStore")
      If Not WaFluechtig And WaKann(kekse, "_flushCookiesToDiskWithCompletionHandler:") And WaLeerBlock() : CocoaMessage(0, kekse, "_flushCookiesToDiskWithCompletionHandler:", WaLeerBlock()) : EndIf
    EndIf
    CocoaMessage(0, WaSicht, "removeFromSuperview")
    If WaKann(WaSicht, "_close") : CocoaMessage(0, WaSicht, "_close") : EndIf     ; sofort zu, auch wenn das System die Ansicht noch festhält
    CocoaMessage(0, WaSicht, "release") : WaSicht = 0
    CocoaMessage(0, topf, "drain")
  EndProcedure
  ; Den Grafik-Prozess lässt WebKit sonst bis zum Programmende stehen, den Netzwerk-Prozess manchmal auch. Beide Nummern werden erst hier
  ; erfragt, es sind also sicher noch unsere. Die Cookies sind da schon gesichert (WaWeg).
  Procedure WaRest()
    If WaSicht = 0 And HvSicht = 0                             ; beide Ansichten teilen sich diese Prozesse
      If WaKann(WaVorrat, "_gpuProcessIdentifier") : WaBeenden(CocoaMessage(0, WaVorrat, "_gpuProcessIdentifier") & $FFFFFFFF) : EndIf
      If WaKann(WaSpeicher, "_networkProcessIdentifier") : WaBeenden(CocoaMessage(0, WaSpeicher, "_networkProcessIdentifier") & $FFFFFFFF) : EndIf
    EndIf
    If WaVorrat : CocoaMessage(0, WaVorrat, "release") : WaVorrat = 0 : EndIf
    If WaSpeicher : CocoaMessage(0, WaSpeicher, "release") : WaSpeicher = 0 : EndIf
  EndProcedure
  Procedure WaLaden(adresse.s)
    Protected url, topf
    If WaSicht = 0 Or Not WaErlaubt(adresse) : ProcedureReturn : EndIf
    topf = CocoaMessage(0, 0, "NSAutoreleasePool new")
    WaFehler = "" : url = CocoaMessage(0, 0, "NSURL URLWithString:$", @adresse)
    If url : CocoaMessage(0, WaSicht, "loadRequest:", CocoaMessage(0, 0, "NSURLRequest requestWithURL:", url)) : Else : WaFehler = "Diese Adresse ist ungültig." : EndIf
    CocoaMessage(0, topf, "drain")
  EndProcedure
  Procedure WaZurueck() : If WaSicht : WaFehler = "" : CocoaMessage(0, WaSicht, "goBack") : EndIf : EndProcedure
  Procedure WaVor() : If WaSicht : WaFehler = "" : CocoaMessage(0, WaSicht, "goForward") : EndIf : EndProcedure
  Procedure WaNeuLaden() : If WaSicht : WaFehler = "" : CocoaMessage(0, WaSicht, "reload") : EndIf : EndProcedure
  Procedure WaFokus() : If WaSicht : CocoaMessage(0, CocoaMessage(0, WaSicht, "window"), "makeFirstResponder:", WaSicht) : EndIf : EndProcedure
  Procedure.i WaHatFokus()                                     ; tippt man gerade in der Seite?
    Protected v
    If WaSicht = 0 : ProcedureReturn #False : EndIf
    v = CocoaMessage(0, CocoaMessage(0, WaSicht, "window"), "firstResponder")
    If v = WaSicht : ProcedureReturn #True : EndIf
    If v = 0 Or Not CocoaMessage(0, v, "isKindOfClass:", MacObjcGetClass("NSView")) & $FF : ProcedureReturn #False : EndIf
    ProcedureReturn Bool(CocoaMessage(0, v, "isDescendantOf:", WaSicht) & $FF)
  EndProcedure
  Procedure WaStand(*s.WaStand)
    Protected topf
    ClearStructure(*s, WaStand) : InitializeStructure(*s, WaStand)
    *s\Fehler = WaFehler : If WaSicht = 0 : ProcedureReturn : EndIf
    topf = CocoaMessage(0, 0, "NSAutoreleasePool new")
    *s\Titel = WaText(CocoaMessage(0, WaSicht, "title")) : *s\Adresse = WaUrlText(CocoaMessage(0, WaSicht, "URL"))
    *s\Laedt = CocoaMessage(0, WaSicht, "isLoading") & $FF : CocoaMessage(@*s\Anteil, WaSicht, "estimatedProgress")
    *s\Zurueck = CocoaMessage(0, WaSicht, "canGoBack") & $FF : *s\Vor = CocoaMessage(0, WaSicht, "canGoForward") & $FF
    CocoaMessage(0, topf, "drain")
  EndProcedure
  Procedure WaDatenLoeschen(ordner.s)                          ; Cookies und Zwischenspeicher aller Seiten
    Protected topf
    If Not WaBereit() Or WaFluechtig Or WaLeerBlock() = 0 : ProcedureReturn : EndIf
    topf = CocoaMessage(0, 0, "NSAutoreleasePool new")
    ; Auch das startet einen Prozess, WaRest() beendet ihn. Steht der von der letzten Seite noch, löscht er: ihn jetzt zu beenden hieße, nichts zu löschen
    If WaSicht = 0 And WaSpeicher = 0 : WaSpeicher = CocoaMessage(0, WaLager(), "retain") : EndIf
    CocoaMessage(0, WaLager(), "removeDataOfTypes:", CocoaMessage(0, 0, "WKWebsiteDataStore allWebsiteDataTypes"), "modifiedSince:", CocoaMessage(0, 0, "NSDate distantPast"), "completionHandler:", WaLeerBlock())
    CocoaMessage(0, topf, "drain")
  EndProcedure

CompilerElse

  ImportC "-lgobject-2.0"
    WaVerbinden.i(*objekt, name.p-ascii, *ruf, daten.i, *weg, art.l) As "g_signal_connect_data"
    WaHalten.i(*objekt) As "g_object_ref"
    WaVersenken.i(*objekt) As "g_object_ref_sink"
    WaLoslassen(*objekt) As "g_object_unref"
  EndImport
  ImportC "-lgtk-3"
    WaGtkDazu(*behaelter, *teil) As "gtk_container_add"
    WaGtkHeraus(*behaelter, *teil) As "gtk_container_remove"
    WaGtkEltern.i(*teil) As "gtk_widget_get_parent"
    WaGtkZeigen(*teil) As "gtk_widget_show"
    WaGtkMass(*teil, b.l, h.l) As "gtk_widget_set_size_request"
    WaGtkFokus(*teil) As "gtk_widget_grab_focus"
    WaGtkHatFokus.l(*teil) As "gtk_widget_has_focus"
    WaGtkZerstoeren(*teil) As "gtk_widget_destroy"
    WaGtkNichtsAblegen(*teil) As "gtk_drag_dest_unset"
  EndImport
  PrototypeC.i WaF1(*a)
  PrototypeC.i WaF2(*a, *b)
  PrototypeC.i WaF3(*a, *b, c.i)
  PrototypeC.i WaF4(*a, *b, c.i, *d)
  PrototypeC.i WaF5(*a, *b, *c, *d, *e)
  PrototypeC.d WaFd(*a)
  PrototypeC WaFWahl(*a, wert.l)
  PrototypeC.i WaFSkript(*text, rahmen.l, wann.l, welt.p-ascii, *nur, *nicht)
  PrototypeC.i WaFText(*a, text.p-utf8)
  PrototypeC.i WaFOrte(n1.p-ascii, w1.p-utf8, n2.p-ascii, w2.p-utf8, ende.i)
  PrototypeC.i WaFDatei(*a, text.p-utf8, art.l)
  Global WaBibliothek.i, WaUmgebung.i
  Global Wa_neu.WaF1, Wa_laden.WaFText, Wa_zurueck.WaF1, Wa_vor.WaF1, Wa_neuladen.WaF1, Wa_halt.WaF1, Wa_titel.WaF1, Wa_uri.WaF1, Wa_laedt.WaF1, Wa_anteil.WaFd, Wa_kannz.WaF1, Wa_kannv.WaF1
  Global Wa_aktion.WaF1, Wa_bitte.WaF1, Wa_bitteuri.WaF1, Wa_nein.WaF1, Wa_abbruch.WaF1, Wa_zeigbar.WaF1

  Procedure.s WaText(*p) : If *p : ProcedureReturn PeekS(*p, -1, #PB_UTF8) : EndIf : ProcedureReturn "" : EndProcedure

  ProcedureC.i WaDarf(*sicht, *entscheidung, art.l, daten.i)   ; 0 Seitenwechsel, 1 neues Fenster, 2 Antwort des Servers
    Protected a.s
    If art = 2
      If Wa_zeigbar(*entscheidung) & $FFFFFFFF : ProcedureReturn #False : EndIf
      WaMeldung = #Wa_Laden$ : Wa_nein(*entscheidung) : ProcedureReturn #True
    EndIf
    a = WaText(Wa_bitteuri(Wa_bitte(Wa_aktion(*entscheidung))))
    If art = 1                                                 ; Link „in neuem Tab“: hier öffnen
      Wa_nein(*entscheidung) : If WaErlaubt(a) : Wa_laden(*sicht, a) : EndIf
      ProcedureReturn #True
    EndIf
    ; Eingebettete Rahmen melden sich hier ebenfalls: about:, data: und blob: gehören dazu
    If WaErlaubt(a) Or LCase(Left(a, 6)) = "about:" Or LCase(Left(a, 5)) = "data:" Or LCase(Left(a, 5)) = "blob:" : ProcedureReturn #False : EndIf
    WaMeldung = #Wa_NurHier$ : Wa_nein(*entscheidung) : ProcedureReturn #True
  EndProcedure
  ProcedureC.i WaMisslungen(*sicht, ereignis.l, *uri, *fehler, daten.i)
    Protected nr = PeekL(*fehler + 4)
    If nr = 302 Or nr = 102 Or nr = 204 Or ereignis = 2 : ProcedureReturn #True : EndIf      ; abgebrochen, von uns abgelehnt, Mediendatei; 2 = ein Teil steht schon da, der bleibt stehen
    WaFehler = WaText(PeekI(*fehler + 8)) : WaFehlerAdresse = WaText(*uri) : ProcedureReturn #True
  EndProcedure
  ProcedureC.i WaUnsicher(*sicht, *uri, *zertifikat, was.l, daten.i)
    WaFehler = "Das Zertifikat der Seite ist ungültig. Sie wird nicht geladen." : WaFehlerAdresse = WaText(*uri) : ProcedureReturn #True
  EndProcedure
  ProcedureC WaSchritt(*sicht, ereignis.l, daten.i) : If ereignis = 2 : WaFehler = "" : EndIf : EndProcedure      ; angekommen
  ProcedureC WaAbgestuerzt(*sicht, grund.l, daten.i) : WaFehlerAdresse = "" : WaFehler = "Die Seite ist abgestürzt. „Neu laden“ holt sie zurück." : EndProcedure
  ProcedureC.i WaNeuesFenster(*sicht, *aktion, daten.i)        ; window.open(): hier öffnen
    Protected a.s = WaText(Wa_bitteuri(Wa_bitte(*aktion)))
    If WaErlaubt(a) : Wa_laden(*sicht, a) : EndIf
    ProcedureReturn 0
  EndProcedure
  ProcedureC.i WaKeinDialog(*sicht, *dialog, daten.i) : ProcedureReturn #True : EndProcedure      ; alert() und Verwandte: wie auf dem Mac stumm übergehen
  ProcedureC.i WaKeinDruck(*sicht, *druck, daten.i) : WaMeldung = "Drucken geht nur im Browser." : ProcedureReturn #True : EndProcedure      ; window.print(): kein Dialog, auch nicht „In Datei drucken“
  ProcedureC.i WaKeinHochladen(*sicht, *frage, daten.i)
    Protected ab.WaF1 = GetFunction(WaBibliothek, "webkit_file_chooser_request_cancel")
    If ab : ab(*frage) : EndIf : ProcedureReturn #True
  EndProcedure
  ProcedureC WaKeinDownload(*umgebung, *download, daten.i) : WaMeldung = #Wa_Laden$ : Wa_abbruch(*download) : EndProcedure

  Procedure.i WaBereit()
    Protected b
    If WaBibliothek : ProcedureReturn #True : EndIf
    b = OpenLibrary(#PB_Any, "libwebkit2gtk-4.1.so.0")
    If b = 0 : WaGrund = "Dafür fehlt das Paket „libwebkit2gtk-4.1-0“. Im Terminal: sudo apt install libwebkit2gtk-4.1-0" : ProcedureReturn #False : EndIf
    Wa_neu = GetFunction(b, "webkit_web_view_new_with_context") : Wa_laden = GetFunction(b, "webkit_web_view_load_uri")
    Wa_zurueck = GetFunction(b, "webkit_web_view_go_back") : Wa_vor = GetFunction(b, "webkit_web_view_go_forward")
    Wa_neuladen = GetFunction(b, "webkit_web_view_reload") : Wa_halt = GetFunction(b, "webkit_web_view_stop_loading")
    Wa_titel = GetFunction(b, "webkit_web_view_get_title") : Wa_uri = GetFunction(b, "webkit_web_view_get_uri")
    Wa_laedt = GetFunction(b, "webkit_web_view_is_loading") : Wa_anteil = GetFunction(b, "webkit_web_view_get_estimated_load_progress")
    Wa_kannz = GetFunction(b, "webkit_web_view_can_go_back") : Wa_kannv = GetFunction(b, "webkit_web_view_can_go_forward")
    Wa_aktion = GetFunction(b, "webkit_navigation_policy_decision_get_navigation_action") : Wa_bitte = GetFunction(b, "webkit_navigation_action_get_request")
    Wa_bitteuri = GetFunction(b, "webkit_uri_request_get_uri") : Wa_nein = GetFunction(b, "webkit_policy_decision_ignore")
    Wa_abbruch = GetFunction(b, "webkit_download_cancel") : Wa_zeigbar = GetFunction(b, "webkit_response_policy_decision_is_mime_type_supported")
    If Wa_neu = 0 Or Wa_laden = 0 Or Wa_zurueck = 0 Or Wa_vor = 0 Or Wa_neuladen = 0 Or Wa_halt = 0 Or Wa_titel = 0 Or Wa_uri = 0 Or Wa_laedt = 0 Or Wa_anteil = 0 Or Wa_kannz = 0 Or Wa_kannv = 0 Or Wa_aktion = 0 Or Wa_bitte = 0 Or Wa_bitteuri = 0 Or Wa_nein = 0 Or Wa_abbruch = 0 Or Wa_zeigbar = 0
      CloseLibrary(b) : WaGrund = "Das Paket „libwebkit2gtk-4.1-0“ ist zu alt." : ProcedureReturn #False
    EndIf
    WaBibliothek = b : ProcedureReturn #True
  EndProcedure

  Procedure.i WaAbschotten()                                   ; WebKit darf seine Seiten einsperren, wenn bubblewrap hier läuft
    Static gut = -1
    Protected p
    If gut >= 0 : ProcedureReturn gut : EndIf
    gut = #False : p = RunProgram("bwrap", "--ro-bind / / --unshare-user --unshare-pid --proc /proc true", "", #PB_Program_Open)
    If p : If WaitProgram(p, 1500) : gut = Bool(ProgramExitCode(p) = 0) : Else : KillProgram(p) : EndIf : CloseProgram(p) : EndIf
    ProcedureReturn gut
  EndProcedure

  Procedure.i WaUmgebungNeu(ordner.s)
    Protected lager, neu.WaF1, orte.WaFOrte, keks.WaF1, datei.WaFDatei, schutz.WaF2, streng.WaF2
    If WaUmgebung : ProcedureReturn #True : EndIf
    schutz = GetFunction(WaBibliothek, "webkit_web_context_set_sandbox_enabled")      ; ohne Abschottung keine fremde Seite in einem Dateimanager
    If schutz = 0 Or Not WaAbschotten()
      WaGrund = "Auf diesem Rechner lassen sich Internetseiten nicht vom Rest abschotten. Dafür braucht es das Paket „bubblewrap“ und die Erlaubnis des Systems, es zu benutzen."
      ProcedureReturn #False
    EndIf
    If WaFluechtig
      neu = GetFunction(WaBibliothek, "webkit_web_context_new_ephemeral") : If neu : WaUmgebung = neu(0) : EndIf
    Else
      orte = GetFunction(WaBibliothek, "webkit_website_data_manager_new") : neu = GetFunction(WaBibliothek, "webkit_web_context_new_with_website_data_manager")
      If orte And neu
        lager = orte("base-data-directory", ordner + "web", "base-cache-directory", ordner + "web/cache", 0)
        If lager
          WaUmgebung = neu(lager) : WaLoslassen(lager)           ; die Umgebung hält ihn selbst
          keks = GetFunction(WaBibliothek, "webkit_website_data_manager_get_cookie_manager") : datei = GetFunction(WaBibliothek, "webkit_cookie_manager_set_persistent_storage")
          If keks And datei : CreateDirectory(ordner + "web") : datei(keks(lager), ordner + "web/cookies.sqlite", 1) : EndIf
          streng = GetFunction(WaBibliothek, "webkit_website_data_manager_set_itp_enabled") : If streng : streng(lager, 1) : EndIf
        EndIf
      EndIf
    EndIf
    If WaUmgebung = 0 : WaGrund = "WebKitGTK gibt keine Umgebung her." : ProcedureReturn #False : EndIf
    schutz(WaUmgebung, 1)
    WaVerbinden(WaUmgebung, "download-started", @WaKeinDownload(), 0, 0, 0)
    ProcedureReturn #True
  EndProcedure

  Procedure.i WaNeu(behaelter.i, ordner.s)
    If WaSicht : ProcedureReturn #True : EndIf
    If Not WaBereit() Or Not WaUmgebungNeu(ordner) : ProcedureReturn #False : EndIf
    WaFehler = "" : WaMeldung = ""
    WaSicht = Wa_neu(WaUmgebung) : If WaSicht = 0 : WaGrund = "WebKitGTK gibt keine Ansicht her." : ProcedureReturn #False : EndIf
    WaVersenken(WaSicht)
    Protected holen.WaF1 = GetFunction(WaBibliothek, "webkit_web_view_get_settings"), merken.WaFWahl = GetFunction(WaBibliothek, "webkit_settings_set_enable_page_cache")
    If holen And merken : merken(holen(WaSicht), 0) : EndIf    ; frühere Seiten nicht im Speicher aufheben, „Zurück“ lädt neu
    If WaCookies                                                ; cookies.js in jeden Rahmen, in einer eigenen Welt: Die Seite sieht und ändert es nicht
      Protected sammlung.WaF1 = GetFunction(WaBibliothek, "webkit_web_view_get_user_content_manager"), skript.WaFSkript = GetFunction(WaBibliothek, "webkit_user_script_new_for_world")
      Protected dazu.WaF2 = GetFunction(WaBibliothek, "webkit_user_content_manager_add_script"), weg.WaF1 = GetFunction(WaBibliothek, "webkit_user_script_unref"), js
      If sammlung And skript And dazu And weg : js = skript(?WaCookieSkript, 0, 1, "spb", 0, 0) : If js : dazu(sammlung(WaSicht), js) : weg(js) : EndIf : EndIf
    EndIf
    WaVerbinden(WaSicht, "decide-policy", @WaDarf(), 0, 0, 0) : WaVerbinden(WaSicht, "load-failed", @WaMisslungen(), 0, 0, 0)
    WaVerbinden(WaSicht, "load-failed-with-tls-errors", @WaUnsicher(), 0, 0, 0) : WaVerbinden(WaSicht, "load-changed", @WaSchritt(), 0, 0, 0)
    WaVerbinden(WaSicht, "web-process-terminated", @WaAbgestuerzt(), 0, 0, 0) : WaVerbinden(WaSicht, "create", @WaNeuesFenster(), 0, 0, 0)
    WaVerbinden(WaSicht, "script-dialog", @WaKeinDialog(), 0, 0, 0) : WaVerbinden(WaSicht, "run-file-chooser", @WaKeinHochladen(), 0, 0, 0)
    WaVerbinden(WaSicht, "print", @WaKeinDruck(), 0, 0, 0)
    WaGtkMass(WaSicht, GadgetWidth(behaelter), GadgetHeight(behaelter))
    WaGtkDazu(GadgetID(behaelter), WaSicht) : WaGtkZeigen(WaSicht)
    WaGtkNichtsAblegen(WaSicht)                                ; Dateien lassen sich nicht in die Seite ziehen: Hochladen gehört in den Browser
    ProcedureReturn #True
  EndProcedure

  Procedure WaPlatz(b.i, h.i) : If WaSicht : WaGtkMass(WaSicht, b, h) : EndIf : EndProcedure
  Procedure WaUmhaengen(behaelter.i)
    If WaSicht = 0 : ProcedureReturn : EndIf
    WaGtkHeraus(WaGtkEltern(WaSicht), WaSicht)
    WaGtkMass(WaSicht, GadgetWidth(behaelter), GadgetHeight(behaelter)) : WaGtkDazu(GadgetID(behaelter), WaSicht) : WaGtkZeigen(WaSicht)
  EndProcedure
  Procedure WaWeg()
    Protected v = WaSicht
    If v = 0 : ProcedureReturn : EndIf
    WaSicht = 0 : Wa_halt(v) : WaGtkZerstoeren(v) : WaLoslassen(v)
    If WaUmgebung : WaLoslassen(WaUmgebung) : WaUmgebung = 0 : EndIf      ; damit endet auch der Netzwerk-Prozess
  EndProcedure
  Procedure WaRest() : If WaSicht = 0 And WaUmgebung : WaLoslassen(WaUmgebung) : WaUmgebung = 0 : EndIf : EndProcedure    ; mit der Umgebung enden alle Prozesse
  Procedure WaLaden(adresse.s) : If WaSicht And WaErlaubt(adresse) : WaFehler = "" : Wa_laden(WaSicht, adresse) : EndIf : EndProcedure
  Procedure WaZurueck() : If WaSicht : WaFehler = "" : Wa_zurueck(WaSicht) : EndIf : EndProcedure
  Procedure WaVor() : If WaSicht : WaFehler = "" : Wa_vor(WaSicht) : EndIf : EndProcedure
  Procedure WaNeuLaden() : If WaSicht : WaFehler = "" : Wa_neuladen(WaSicht) : EndIf : EndProcedure
  Procedure WaFokus() : If WaSicht : WaGtkFokus(WaSicht) : EndIf : EndProcedure
  Procedure.i WaHatFokus() : If WaSicht : ProcedureReturn Bool(WaGtkHatFokus(WaSicht) <> 0) : EndIf : ProcedureReturn #False : EndProcedure
  Procedure WaStand(*s.WaStand)
    ClearStructure(*s, WaStand) : InitializeStructure(*s, WaStand)
    *s\Fehler = WaFehler : If WaSicht = 0 : ProcedureReturn : EndIf
    *s\Titel = WaText(Wa_titel(WaSicht)) : *s\Adresse = WaText(Wa_uri(WaSicht))
    *s\Laedt = Bool(Wa_laedt(WaSicht) & $FFFFFFFF) : *s\Anteil = Wa_anteil(WaSicht)
    *s\Zurueck = Bool(Wa_kannz(WaSicht) & $FFFFFFFF) : *s\Vor = Bool(Wa_kannv(WaSicht) & $FFFFFFFF)
  EndProcedure
  Procedure WaDatenLoeschen(ordner.s)
    Protected lager.WaF1, leeren.WaF5
    If Not WaBereit() Or WaFluechtig Or Not WaUmgebungNeu(ordner) : ProcedureReturn : EndIf
    lager = GetFunction(WaBibliothek, "webkit_web_context_get_website_data_manager") : leeren = GetFunction(WaBibliothek, "webkit_website_data_manager_clear")
    If lager And leeren : CallCFunctionFast(leeren, lager(WaUmgebung), $FFFF, 0, 0, 0, 0) : EndIf
  EndProcedure

CompilerEndIf
