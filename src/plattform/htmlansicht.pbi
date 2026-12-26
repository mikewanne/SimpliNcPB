; htmlansicht.pbi – eine HTML-Datei von der Platte zeigen (Claude, 26.12.2026)
; Eigene Ansicht neben der Internet-Schnellwahl (webansicht.pbi), mit denselben Bausteinen des Systems: macOS WebKit, Linux WebKitGTK 4.1,
; beides erst beim ersten Mal geladen. Es gibt höchstens eine. Nur im Hauptthread.
; Gesperrt (frei = #False): keine Skripte, keine Verbindung ins Netz, nichts bleibt gespeichert. Das Netz ist doppelt dicht:
;   macOS  Inhaltsregel, die alles außer file:, data:, blob:, about: blockt; ohne fertige Regel wird nichts geladen. Dazu ab macOS 14 ein
;          toter Proxy: Beim Klick auf einen Link verbindet sich WebKit sonst schon mit dem Rechner, bevor es fragt, ob es darf
;   Linux  Verbindungen nur über einen toten Proxy, dazu eine Inhaltsrichtlinie (CSP)
; frei = #True: Netz und Skripte für genau diese Datei. Lesen darf die Seite auf dem Mac nur ihren eigenen Ordner.
;
;   HvAuf(behaelter, pfad, anker, frei, ordner)   #False = System kann es nicht (HvGrund). ordner: für die übersetzte Regel (macOS)
;   HvDa (steht etwas da?) · HvFehler · HvLink (angeklickter Link, der Aufrufer leert ihn) · HvPlatz(b, h) · HvParken() · HvUmhaengen(behaelter)
;   HvNeuLaden() · HvZoom(faktor) · HvRollen(art) · HvHatFokus() · HvWeg(), danach wie bei WaWeg() nach 1 s WaRest()
EnableExplicit

Enumeration
  #HvR_Hoch
  #HvR_Runter
  #HvR_Anfang
  #HvR_Ende
EndEnumeration
Declare HvWeg()
Global HvAdresse.s, HvFrei.i, HvDa.i, HvFehler.s, HvGrund.s, HvLink.s
#Hv_Weg$ = "Die Seite ist abgestürzt."

; Darf die Ansicht dorthin? Angeklickte Links verlassen sie nie, sie landen in HvLink. rahmen: eingebettete Seite (nur macOS weiß das sicher)
Procedure.i HvDarfHin(adresse.s, klick.i, mensch.i, rahmen.i)
  Protected a.s = LCase(Left(adresse, 8)), lokal = Bool(a = "file:///" Or Left(a, 6) = "about:" Or Left(a, 5) = "data:" Or Left(a, 5) = "blob:"), netz = Bool(Left(a, 7) = "http://" Or a = "https://")
  If HtmGleich(adresse, HvAdresse) : ProcedureReturn #True : EndIf      ; die Seite selbst, neu geladen oder eine Stelle darin
  If klick And Not (rahmen And lokal)
    If mensch : HvLink = adresse : EndIf
    ProcedureReturn #False
  EndIf
  If rahmen : ProcedureReturn Bool(lokal Or (HvFrei And netz)) : EndIf
  ProcedureReturn Bool(a = "file:///")                   ; leitet auf eine andere Seite daneben weiter; HvAdresse folgt, sobald sie da ist
EndProcedure

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS

  Global HvHelfer.i, HvRegel.i, HvPfad.s, HvBlock.WaBlock, HvBlockArt.WaBlockArt, HvWartet.i, HvLadungen.i      ; HvWartet: diese Ansicht lädt erst, wenn die Sperre übersetzt ist

  ProcedureC HvNav(self.i, cmd.i, sicht.i, aktion.i, block.i)
    Protected ziel = CocoaMessage(0, aktion, "targetFrame"), a.s = WaUrlText(CocoaMessage(0, CocoaMessage(0, aktion, "request"), "URL")), rahmen, mensch = #True
    If ziel : rahmen = Bool(CocoaMessage(0, ziel, "isMainFrame") & $FF = 0) : EndIf
    If WaKann(aktion, "_isUserInitiated") : mensch = CocoaMessage(0, aktion, "_isUserInitiated") & $FF : EndIf
    If CocoaMessage(0, aktion, "shouldPerformDownload") & $FF : WaAntwort(block, 0) : ProcedureReturn : EndIf
    WaAntwort(block, Bool(sicht = HvSicht And HvDarfHin(a, Bool(CocoaMessage(0, aktion, "navigationType") = 0), mensch, rahmen)))
  EndProcedure
  ProcedureC HvAntwort(self.i, cmd.i, sicht.i, antwort.i, block.i) : WaAntwort(block, Bool(CocoaMessage(0, antwort, "canShowMIMEType") & $FF)) : EndProcedure
  ProcedureC.i HvFenster(self.i, cmd.i, sicht.i, einst.i, aktion.i, merkmale.i)      ; Link „in neuem Tab“ oder window.open()
    Protected mensch = #True
    If WaKann(aktion, "_isUserInitiated") : mensch = CocoaMessage(0, aktion, "_isUserInitiated") & $FF : EndIf
    If mensch : HvLink = WaUrlText(CocoaMessage(0, CocoaMessage(0, aktion, "request"), "URL")) : EndIf
    ProcedureReturn 0
  EndProcedure
  ProcedureC HvMisslungen(self.i, cmd.i, sicht.i, weg.i, fehler.i)
    Protected nr = CocoaMessage(0, fehler, "code")
    If nr <> -999 And nr <> 102 And nr <> 204 And Not HvDa : HvFehler = WaText(CocoaMessage(0, fehler, "localizedDescription")) : EndIf
  EndProcedure
  ProcedureC HvAngekommen(self.i, cmd.i, sicht.i, weg.i) : HvDa = #True : HvFehler = "" : HvAdresse = WaUrlText(CocoaMessage(0, sicht, "URL")) : EndProcedure
  ProcedureC HvAbgestuerzt(self.i, cmd.i, sicht.i) : HvDa = #False : HvFehler = #Hv_Weg$ : EndProcedure

  Procedure.i HvBereit()
    Protected cls
    If HvHelfer : ProcedureReturn #True : EndIf
    If Not WaBereit() : HvGrund = WaGrund : ProcedureReturn #False : EndIf
    cls = MacObjcAllocateClassPair(MacObjcGetClass("NSObject"), "SimpliNcPbHtmlHelfer", 0) : If cls = 0 : ProcedureReturn #False : EndIf
    MacClassAddMethod(cls, MacSelRegister("webView:decidePolicyForNavigationAction:decisionHandler:"), @HvNav(), "v@:@@@?")
    MacClassAddMethod(cls, MacSelRegister("webView:decidePolicyForNavigationResponse:decisionHandler:"), @HvAntwort(), "v@:@@@?")
    MacClassAddMethod(cls, MacSelRegister("webView:createWebViewWithConfiguration:forNavigationAction:windowFeatures:"), @HvFenster(), "@@:@@@@")
    MacClassAddMethod(cls, MacSelRegister("webView:didFailProvisionalNavigation:withError:"), @HvMisslungen(), "v@:@@@")
    MacClassAddMethod(cls, MacSelRegister("webView:didCommitNavigation:"), @HvAngekommen(), "v@:@@")
    MacClassAddMethod(cls, MacSelRegister("webViewWebContentProcessDidTerminate:"), @HvAbgestuerzt(), "v@:@")
    MacClassAddMethod(cls, MacSelRegister("webView:requestMediaCapturePermissionForOrigin:initiatedByFrame:type:decisionHandler:"), @WaKeineAufnahme(), "v@:@@@q@?")
    MacObjcRegisterClassPair(cls)
    HvHelfer = CocoaMessage(0, CocoaMessage(0, cls, "alloc"), "init")
    ProcedureReturn Bool(HvHelfer <> 0)
  EndProcedure

  Procedure HvLaden()                                          ; Seite oder Fehler, erst wenn die Sperre steht
    Protected datei, url, ordner, a.s = HvAdresse, o.s = HtmAdresse(PfadEltern(HvPfad)) + "/"      ; beide gleich verschlüsselt: WebKit vergleicht die Texte
    If HvSicht = 0 : ProcedureReturn : EndIf
    If Not HvFrei
      If HvRegel = 0 : ProcedureReturn : EndIf
      CocoaMessage(0, CocoaMessage(0, CocoaMessage(0, HvSicht, "configuration"), "userContentController"), "addContentRuleList:", HvRegel)
    EndIf
    url = CocoaMessage(0, 0, "NSURL URLWithString:$", @a) : ordner = CocoaMessage(0, 0, "NSURL URLWithString:$", @o)
    If url = 0 Or ordner = 0 : HvFehler = "Dieser Pfad ergibt keine Adresse." : ProcedureReturn : EndIf
    HvLadungen + 1 : CocoaMessage(0, HvSicht, "loadFileURL:", url, "allowingReadAccessToURL:", ordner)
  EndProcedure
  ProcedureC HvRegelFertig(block.i, liste.i, fehler.i)
    If liste And HvRegel = 0 : HvRegel = CocoaMessage(0, liste, "retain") : EndIf
    If Not HvWartet : ProcedureReturn : EndIf                  ; der Rückruf gehört zu einer Ansicht, die es nicht mehr gibt
    HvWartet = #False
    If HvRegel : HvLaden() : Else : HvFehler = "Die Sperre gegen das Netz ließ sich nicht einrichten." : EndIf
  EndProcedure
  Procedure HvRegelBauen(ordner.s)
    Protected lager, name.s = "nur-lokal-2", regel.s, i, isa = GetFunction(WaBibliothek, "_NSConcreteGlobalBlock"), klasse = MacObjcGetClass("WKContentRuleListStore")
    CreateDirectory(ordner)
    If klasse And isa : lager = CocoaMessage(0, klasse, "storeWithURL:", CocoaMessage(0, 0, "NSURL fileURLWithPath:$", @ordner, "isDirectory:", #YES)) : EndIf
    If lager = 0 : HvFehler = "Die Sperre gegen das Netz gibt es auf diesem System nicht." : ProcedureReturn : EndIf
    regel = ~"[{\"trigger\":{\"url-filter\":\".*\"},\"action\":{\"type\":\"block\"}}"
    For i = 1 To 4 : regel + ~",{\"trigger\":{\"url-filter\":\"^" + StringField("file:///|data:|blob:|about:", i, "|") + ~"\"},\"action\":{\"type\":\"ignore-previous-rules\"}}" : Next
    regel + "]"
    HvBlockArt\groesse = SizeOf(WaBlock) : HvBlock\isa = isa : HvBlock\flags = 1 << 28 : HvBlock\aufruf = @HvRegelFertig() : HvBlock\beschreibung = @HvBlockArt
    CocoaMessage(0, lager, "compileContentRuleListForIdentifier:$", @name, "encodedContentRuleList:$", @regel, "completionHandler:", @HvBlock)
  EndProcedure

  PrototypeC.i HvF_Ort(rechner.p-ascii, nr.p-ascii)
  PrototypeC.i HvF_Proxy(*ort, *b, *c)
  Procedure HvTot(speicher.i)                                  ; alle Verbindungen über 127.0.0.1:9, dort hört niemand zu; auch Namen löst dann keiner mehr auf
    Static netz
    Protected ort.HvF_Ort, proxy.HvF_Proxy, *o, *p
    If Not WaKann(speicher, "setProxyConfigurations:") : ProcedureReturn : EndIf
    If netz = 0 : netz = OpenLibrary(#PB_Any, "/System/Library/Frameworks/Network.framework/Network") : EndIf
    If netz : ort = GetFunction(netz, "nw_endpoint_create_host") : proxy = GetFunction(netz, "nw_proxy_config_create_socksv5") : EndIf
    If ort And proxy : *o = ort("127.0.0.1", "9") : If *o : *p = proxy(*o, 0, 0) : CocoaMessage(0, *o, "release") : EndIf : EndIf
    If *p : CocoaMessage(0, speicher, "setProxyConfigurations:", CocoaMessage(0, 0, "NSArray arrayWithObject:", *p)) : CocoaMessage(0, *p, "release") : EndIf
  EndProcedure

  Procedure.i HvAuf(behaelter.i, pfad.s, anker.s, frei.i, ordner.s)
    Protected topf, einst, r.NSRect, seite, speicher, wahl, kod.s = "utf-8"
    HvWeg() : HvGrund = ""
    If Not HvBereit() : ProcedureReturn #False : EndIf
    topf = CocoaMessage(0, 0, "NSAutoreleasePool new")
    einst = CocoaMessage(0, 0, "WKWebViewConfiguration new") : seite = CocoaMessage(0, einst, "defaultWebpagePreferences")
    If Not WaKann(seite, "setAllowsContentJavaScript:") : HvGrund = "Skripte lassen sich auf diesem System nicht abschalten." : CocoaMessage(0, einst, "release") : CocoaMessage(0, topf, "drain") : ProcedureReturn #False : EndIf
    CocoaMessage(0, seite, "setAllowsContentJavaScript:", IIfI(frei, #YES, #NO))
    speicher = CocoaMessage(0, 0, "WKWebsiteDataStore nonPersistentDataStore") : wahl = CocoaMessage(0, einst, "preferences")
    If Not frei : HvTot(speicher) : EndIf
    CocoaMessage(0, einst, "setWebsiteDataStore:", speicher)
    If WaKann(wahl, "_setDefaultTextEncodingName:") : CocoaMessage(0, wahl, "_setDefaultTextEncodingName:$", @kod) : EndIf      ; Seiten ohne Angabe: sonst werden Umlaute zu „Ã¼“
    If WaKann(wahl, "_setDNSPrefetchingEnabled:") : CocoaMessage(0, wahl, "_setDNSPrefetchingEnabled:", #NO) : EndIf
    CocoaMessage(0, einst, "setMediaTypesRequiringUserActionForPlayback:", -1)      ; nichts plärrt von allein los
    r\size\width = GadgetWidth(behaelter) : r\size\height = GadgetHeight(behaelter)
    HvSicht = CocoaMessage(0, CocoaMessage(0, 0, "WKWebView alloc"), "initWithFrame:@", @r, "configuration:", einst)
    CocoaMessage(0, einst, "release")
    If HvSicht = 0 : HvGrund = "WebKit gibt keine Ansicht her." : CocoaMessage(0, topf, "drain") : ProcedureReturn #False : EndIf
    HvPfad = pfad : HvAdresse = HtmAdresse(pfad, anker) : HvFrei = Bool(frei)
    CocoaMessage(0, HvSicht, "setNavigationDelegate:", HvHelfer) : CocoaMessage(0, HvSicht, "setUIDelegate:", HvHelfer)
    CocoaMessage(0, HvSicht, "setAllowsMagnification:", #YES) : CocoaMessage(0, HvSicht, "setAutoresizingMask:", 18) : CocoaMessage(0, HvSicht, "unregisterDraggedTypes")
    CocoaMessage(0, GadgetID(behaelter), "addSubview:", HvSicht)
    If HvFrei Or HvRegel : HvLaden() : Else : HvWartet = #True : HvRegelBauen(ordner) : EndIf
    CocoaMessage(0, topf, "drain") : ProcedureReturn #True
  EndProcedure

  Procedure HvPlatz(b.i, h.i)
    Protected r.NSRect
    If HvSicht : r\size\width = b : r\size\height = h : CocoaMessage(0, HvSicht, "setFrame:@", @r) : EndIf
  EndProcedure
  Procedure HvParken() : If HvSicht : CocoaMessage(0, HvSicht, "removeFromSuperview") : EndIf : EndProcedure
  Procedure HvUmhaengen(behaelter.i)
    If HvSicht : CocoaMessage(0, GadgetID(behaelter), "addSubview:", HvSicht) : HvPlatz(GadgetWidth(behaelter), GadgetHeight(behaelter)) : EndIf
  EndProcedure
  Procedure HvNeuLaden() : If HvSicht : CocoaMessage(0, HvSicht, "reload") : EndIf : EndProcedure
  Procedure HvZoom(faktor.d) : If WaKann(HvSicht, "setPageZoom:") : CocoaMessage(0, HvSicht, "setPageZoom:@", @faktor) : EndIf : EndProcedure
  Procedure HvRollen(art.i)
    Protected n.s = StringField("scrollPageUp:|scrollPageDown:|scrollToBeginningOfDocument:|scrollToEndOfDocument:", art + 1, "|")
    If WaKann(HvSicht, n) : CocoaMessage(0, HvSicht, "tryToPerform:", MacSelRegister(n), "with:", 0) : EndIf
  EndProcedure
  Procedure.i HvHatFokus()
    Protected v
    If HvSicht = 0 : ProcedureReturn #False : EndIf
    v = CocoaMessage(0, HvSicht, "window") : If v = 0 : ProcedureReturn #False : EndIf
    v = CocoaMessage(0, v, "firstResponder") : If v = HvSicht : ProcedureReturn #True : EndIf
    If v = 0 Or Not CocoaMessage(0, v, "isKindOfClass:", MacObjcGetClass("NSView")) & $FF : ProcedureReturn #False : EndIf
    ProcedureReturn Bool(CocoaMessage(0, v, "isDescendantOf:", HvSicht) & $FF)
  EndProcedure
  Procedure HvWeg()
    Protected topf, einst
    HvWartet = #False : HvDa = #False : HvFehler = "" : HvLink = "" : HvAdresse = "" : If HvSicht = 0 : ProcedureReturn : EndIf
    topf = CocoaMessage(0, 0, "NSAutoreleasePool new")
    CocoaMessage(0, HvSicht, "stopLoading") : CocoaMessage(0, HvSicht, "setNavigationDelegate:", 0) : CocoaMessage(0, HvSicht, "setUIDelegate:", 0)
    WaRest()                                                    ; solange HvSicht steht, lässt das nur frühere Griffe los
    einst = CocoaMessage(0, HvSicht, "configuration")
    If einst And WaSicht = 0 : WaVorrat = CocoaMessage(0, einst, "processPool") : WaSpeicher = CocoaMessage(0, einst, "websiteDataStore") : EndIf      ; bis WaRest(), wie bei WaWeg()
    If WaVorrat : CocoaMessage(0, WaVorrat, "retain") : EndIf
    If WaSpeicher : CocoaMessage(0, WaSpeicher, "retain") : EndIf
    CocoaMessage(0, HvSicht, "removeFromSuperview")
    If WaKann(HvSicht, "_close") : CocoaMessage(0, HvSicht, "_close") : EndIf
    CocoaMessage(0, HvSicht, "release") : HvSicht = 0
    CocoaMessage(0, topf, "drain")
  EndProcedure

CompilerElse

  ImportC "-lgobject-2.0"
    HvNeuesObjekt.i(art.i, n1.p-ascii, w1.i, n2.p-ascii, w2.i, ende.i) As "g_object_new"
  EndImport
  ImportC "-lgtk-3"
    HvGtkKannFokus(*teil, an.l) As "gtk_widget_set_can_focus"
  EndImport
  PrototypeC HvF_Zahl(*a, wert.l)
  PrototypeC HvF_Zoom(*a, wert.d)
  PrototypeC HvF_Text(*a, text.p-utf8)
  PrototypeC.i HvF_Proxy(adresse.p-ascii, *ausser)
  PrototypeC HvF_Netz(*lager, art.l, *proxy)
  PrototypeC HvF_Pfad(*umgebung, pfad.p-utf8, nurlesen.l)
  PrototypeC.i HvF_Art()
  Global HvUmgebung.i, Hv_klickart.WaF1, Hv_mensch.WaF1

  Procedure.i HvEntscheid(*sicht, *entscheidung, *aktion, neu.i)
    Protected klick = Bool(Hv_klickart(*aktion) & $FFFFFFFF = 0), mensch = Bool(Hv_mensch(*aktion) & $FFFFFFFF), a.s = WaText(Wa_bitteuri(Wa_bitte(*aktion))), l.s = LCase(Left(a, 8))
    If neu : If mensch : HvLink = a : EndIf : ProcedureReturn #False : EndIf
    If HvDarfHin(a, klick, mensch, #False) : ProcedureReturn #True : EndIf
    If klick : ProcedureReturn #False : EndIf                  ; Rahmen melden sich hier genauso wie die Seite selbst
    ProcedureReturn Bool(Left(l, 6) = "about:" Or Left(l, 5) = "data:" Or Left(l, 5) = "blob:" Or (HvFrei And (Left(l, 7) = "http://" Or l = "https://")))
  EndProcedure
  ProcedureC.i HvDarf(*sicht, *entscheidung, art.l, daten.i)
    If art = 2
      If Wa_zeigbar(*entscheidung) & $FFFFFFFF : ProcedureReturn #False : EndIf
    ElseIf HvEntscheid(*sicht, *entscheidung, Wa_aktion(*entscheidung), Bool(art = 1)) : ProcedureReturn #False : EndIf
    Wa_nein(*entscheidung) : ProcedureReturn #True
  EndProcedure
  ProcedureC.i HvFenster(*sicht, *aktion, daten.i)
    If Hv_mensch(*aktion) & $FFFFFFFF : HvLink = WaText(Wa_bitteuri(Wa_bitte(*aktion))) : EndIf
    ProcedureReturn 0
  EndProcedure
  ProcedureC.i HvMisslungen(*sicht, ereignis.l, *uri, *fehler, daten.i)
    Protected nr = PeekL(*fehler + 4)
    If nr <> 302 And nr <> 102 And nr <> 204 And Not HvDa : HvFehler = WaText(PeekI(*fehler + 8)) : EndIf
    ProcedureReturn #True
  EndProcedure
  ProcedureC HvSchritt(*sicht, ereignis.l, daten.i) : If ereignis = 2 : HvDa = #True : HvFehler = "" : HvAdresse = WaText(Wa_uri(*sicht)) : EndIf : EndProcedure
  ProcedureC HvAbgestuerzt(*sicht, grund.l, daten.i) : HvDa = #False : HvFehler = #Hv_Weg$ : EndProcedure
  ProcedureC.i HvStumm(*sicht, *was, daten.i) : ProcedureReturn #True : EndProcedure      ; alert(), print()
  ProcedureC HvKeinDownload(*umgebung, *download, daten.i) : Wa_abbruch(*download) : EndProcedure

  Procedure HvWahl(*einst, name.s, wert.i)
    Protected f.HvF_Zahl = GetFunction(WaBibliothek, "webkit_settings_set_" + name) : If f : f(*einst, wert) : EndIf
  EndProcedure

  Procedure.i HvAuf(behaelter.i, pfad.s, anker.s, frei.i, ordner.s)
    Protected neu.WaF1, schutz.WaF2, lagerVon.WaF1, proxy.HvF_Proxy, netz.HvF_Netz, dazu.HvF_Pfad, art.HvF_Art, einst.WaF1, js, *p, *csp, *e, text.HvF_Text, gut
    HvWeg() : HvGrund = ""
    If Not WaBereit() : HvGrund = WaGrund : ProcedureReturn #False : EndIf
    neu = GetFunction(WaBibliothek, "webkit_web_context_new_ephemeral") : schutz = GetFunction(WaBibliothek, "webkit_web_context_set_sandbox_enabled")
    lagerVon = GetFunction(WaBibliothek, "webkit_web_context_get_website_data_manager") : proxy = GetFunction(WaBibliothek, "webkit_network_proxy_settings_new")
    netz = GetFunction(WaBibliothek, "webkit_website_data_manager_set_network_proxy_settings") : dazu = GetFunction(WaBibliothek, "webkit_web_context_add_path_to_sandbox")
    art = GetFunction(WaBibliothek, "webkit_web_view_get_type") : einst = GetFunction(WaBibliothek, "webkit_web_view_get_settings") : js = GetFunction(WaBibliothek, "webkit_settings_set_enable_javascript")
    Hv_klickart = GetFunction(WaBibliothek, "webkit_navigation_action_get_navigation_type") : Hv_mensch = GetFunction(WaBibliothek, "webkit_navigation_action_is_user_gesture")
    gut = Bool(neu And schutz And lagerVon And proxy And netz And dazu And art And einst And js And Hv_klickart And Hv_mensch And GetFunction(WaBibliothek, "webkit_settings_set_enable_webrtc"))      ; webrtc: ab 2.38, seitdem gibt es auch die CSP-Eigenschaft
    If Not gut : HvGrund = "WebKitGTK ist dafür zu alt." : ProcedureReturn #False : EndIf
    If Not WaAbschotten() : HvGrund = "Seiten lassen sich hier nicht vom Rest des Rechners abschotten." : ProcedureReturn #False : EndIf
    HvUmgebung = neu(0) : If HvUmgebung = 0 : HvGrund = "WebKitGTK gibt keine Umgebung her." : ProcedureReturn #False : EndIf
    schutz(HvUmgebung, 1) : dazu(HvUmgebung, PfadEltern(pfad), 1)
    WaVerbinden(HvUmgebung, "download-started", @HvKeinDownload(), 0, 0, 0)
    If Not frei
      *p = proxy("http://127.0.0.1:9", 0) : netz(lagerVon(HvUmgebung), 2, *p)          ; 2 = nur über diesen; dort hört niemand zu
      Protected ab.WaF1 = GetFunction(WaBibliothek, "webkit_network_proxy_settings_free") : If ab : ab(*p) : EndIf
      *csp = UTF8("default-src file: data: blob: 'unsafe-inline'; script-src 'none'; connect-src 'none'; form-action 'none'")
    EndIf
    HvSicht = HvNeuesObjekt(art(), "web-context", HvUmgebung, "default-content-security-policy", *csp, 0)
    If *csp : FreeMemory(*csp) : EndIf
    If HvSicht = 0 : HvGrund = "WebKitGTK gibt keine Ansicht her." : WaLoslassen(HvUmgebung) : HvUmgebung = 0 : ProcedureReturn #False : EndIf
    WaVersenken(HvSicht) : HvFrei = Bool(frei) : HvAdresse = HtmAdresse(pfad, anker)
    *e = einst(HvSicht)
    HvWahl(*e, "enable_javascript", HvFrei) : HvWahl(*e, "enable_dns_prefetching", 0) : HvWahl(*e, "enable_page_cache", 0)
    HvWahl(*e, "enable_webrtc", 0) : HvWahl(*e, "media_playback_requires_user_gesture", 1)
    text = GetFunction(WaBibliothek, "webkit_settings_set_default_charset") : If text : text(*e, "utf-8") : EndIf
    WaVerbinden(HvSicht, "decide-policy", @HvDarf(), 0, 0, 0) : WaVerbinden(HvSicht, "load-failed", @HvMisslungen(), 0, 0, 0) : WaVerbinden(HvSicht, "load-changed", @HvSchritt(), 0, 0, 0)
    WaVerbinden(HvSicht, "web-process-terminated", @HvAbgestuerzt(), 0, 0, 0) : WaVerbinden(HvSicht, "create", @HvFenster(), 0, 0, 0)
    WaVerbinden(HvSicht, "script-dialog", @HvStumm(), 0, 0, 0) : WaVerbinden(HvSicht, "print", @HvStumm(), 0, 0, 0) : WaVerbinden(HvSicht, "run-file-chooser", @WaKeinHochladen(), 0, 0, 0)
    If Not HvFrei : HvGtkKannFokus(HvSicht, 0) : EndIf          ; die Tasten bleiben bei der Ansicht von NC
    WaGtkMass(HvSicht, GadgetWidth(behaelter), GadgetHeight(behaelter))
    WaGtkDazu(GadgetID(behaelter), HvSicht) : WaGtkZeigen(HvSicht) : WaGtkNichtsAblegen(HvSicht)
    Wa_laden(HvSicht, HvAdresse)
    ProcedureReturn #True
  EndProcedure

  Procedure HvPlatz(b.i, h.i) : If HvSicht : WaGtkMass(HvSicht, b, h) : EndIf : EndProcedure
  Procedure HvParken() : If HvSicht : If WaGtkEltern(HvSicht) : WaGtkHeraus(WaGtkEltern(HvSicht), HvSicht) : EndIf : EndIf : EndProcedure
  Procedure HvUmhaengen(behaelter.i)
    If HvSicht = 0 : ProcedureReturn : EndIf
    HvParken() : WaGtkMass(HvSicht, GadgetWidth(behaelter), GadgetHeight(behaelter)) : WaGtkDazu(GadgetID(behaelter), HvSicht) : WaGtkZeigen(HvSicht)
  EndProcedure
  Procedure HvNeuLaden() : If HvSicht : Wa_neuladen(HvSicht) : EndIf : EndProcedure
  Procedure HvZoom(faktor.d)
    Protected f.HvF_Zoom
    If HvSicht : f = GetFunction(WaBibliothek, "webkit_web_view_set_zoom_level") : If f : f(HvSicht, faktor) : EndIf : EndIf
  EndProcedure
  Procedure HvRollen(art.i)
    Protected f.HvF_Text
    If HvSicht : f = GetFunction(WaBibliothek, "webkit_web_view_execute_editing_command") : If f : f(HvSicht, StringField("ScrollPageBackward|ScrollPageForward|ScrollToBeginningOfDocument|ScrollToEndOfDocument", art + 1, "|")) : EndIf : EndIf
  EndProcedure
  Procedure.i HvHatFokus() : If HvSicht : ProcedureReturn Bool(WaGtkHatFokus(HvSicht) <> 0) : EndIf : ProcedureReturn #False : EndProcedure
  Procedure HvWeg()
    Protected v = HvSicht
    HvDa = #False : HvFehler = "" : HvLink = "" : HvAdresse = "" : If v = 0 : ProcedureReturn : EndIf
    HvSicht = 0 : Wa_halt(v) : WaGtkZerstoeren(v) : WaLoslassen(v)
    If HvUmgebung : WaLoslassen(HvUmgebung) : HvUmgebung = 0 : EndIf      ; damit enden alle Prozesse
  EndProcedure

CompilerEndIf
