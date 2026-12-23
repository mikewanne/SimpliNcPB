; aufraeumen.pbi – Kern des Optimierers, Bereich „Aufräumen“ (Claude, 23.12.2026; ohne Oberfläche)
; Suchen und Wegräumen sind getrennt. Weggeräumt wird nur an EINER Stelle, ArWegraeumen(): Sie prüft jeden Pfad neu, verschiebt nie
; über etwas Vorhandenes und nur, was seit der Suche unverändert ist. Alles landet zuerst in einem Sammelordner mit gespiegelten Pfaden,
; der dann als ein einziger Eintrag in den Papierkorb geht. Alle Ordner kommen von außen (ArOrte), Tests sehen nur Wegwerf-Ordner.
; Plan-Review DeepSeek 23.12.2026: nichts überschreiben, nach dem Verschieben vergleichen, Zurücklegen auch ohne Zugriff auf den Papierkorb.
EnableExplicit

Enumeration ArGruppe
  #Ar_Protokolle
  #Ar_Zwischen
  #Ar_Temp
  #Ar_Reste                 ; Zwischenspeicher und Protokolle entfernter Programme
  #Ar_Updates
  #Ar_Papierkorb
  #Ar_Entwickler            ; ab hier: nie vorab angehakt
  #Ar_ResteDaten            ; Einstellungen und Daten entfernter Programme
  #Ar_Gruppen
EndEnumeration

Enumeration ArArt
  #ArA_Dateien              ; einzelne alte Dateien, stehen in Datei()
  #ArA_Ganz                 ; der ganze Ordner oder die ganze Datei
  #ArA_Befehl               ; macht das System (Paketverwaltung, Finder), nicht diese Datei
EndEnumeration

#Ar_MaxDateien = 300000                   ; Schutz vor uferlosen Ordnern; danach steht „mindestens“ da
#Ar_FrischSek = 600                       ; in den letzten 10 Minuten benutzt: Finger weg
#Ar_ResteTage = 7                         ; Reste, die jüngst beschrieben wurden, sind keine
#Ar_Marke$ = ".simplinc-aufgeraeumt"      ; liegt im Sammelordner; ohne sie wird nichts zurückgelegt
#Ar_SammelName$ = "SimpliNC aufgeräumt "

Structure ArDatei
  Pfad.s
  Dev.q
  Ino.q
  Groesse.q
  MSek.q
  MNano.q
  CSek.q
  CNano.q
EndStructure

Structure ArEintrag
  Gruppe.i
  Art.i
  Name.s
  Pfad.s                    ; Ordner (oder Datei) direkt unter der Wurzel
  Hinweis.s
  An.i
  Anzahl.i
  Groesse.q
  Mehr.i                    ; konnte nicht alles zählen
  Neueste.q                 ; jüngste Änderung darin
  List Datei.ArDatei()      ; bei #ArA_Ganz genau eine: der Ordner selbst
EndStructure

Structure ArOrte
  Home.s                    ; ohne / am Ende, aufgelöst
  Temp.s                    ; Linux: "/tmp", macOS: der eigene unter /private/var/folders
  Temp2.s                   ; Linux: "/var/tmp"
  Mac.i                     ; Regeln für macOS statt Linux
  Uid.q
  Jetzt.q                   ; UTC-Sekunden
  Tage.i
  Ablage.s                  ; hier entstehen die Sammelordner (gleiches Laufwerk wie Home)
  Map Programm.i()          ; Kennungen installierter Programme, klein. Linux: „snap:name“, dazu „flatpak:“ und „snap:“, wenn die Liste gelesen wurde
EndStructure

Prototype.i ArPfadProto(pfad.s)
Global ArTestKorb.ArPfadProto                                  ; Tests: Ersatz für den Papierkorb
Global ArTestVorher.ArPfadProto                                ; Tests: läuft unmittelbar vor dem Verschieben
Prototype.i ArProgrammProto(kennung.s)
Global ArProgrammDa.ArProgrammProto                            ; fragt das System, ob es ein Programm mit dieser Kennung gibt
Global ArHalt.i, ArGezaehlt.i, ArWo.s, ArMutex.i = CreateMutex()     ; Abbruch und Fortschritt, Schreiben unter ArMutex

; --- Regeln ------------------------------------------------------------------------------------------------------------------
DataSection
  ; Anfang des Ordnernamens (klein). Diese Ordner werden nie angefasst: Browser, Cloud, Mail, Passwörter, KI-Modelle, Virtuelle Rechner,
  ; und Programme, die unter „Caches“ Unersetzliches ablegen (JetBrains: örtlicher Verlauf, Poetry: Umgebungen, rclone: noch nicht Hochgeladenes).
  ArGesperrt:
  Data.s "com.apple.", "geoservices", "cloudkit", "familycircle", "gamekit", "passkit", "askpermission", "siri", "assistant", "knowledge", "org.cups", "org.python", "org.webkit", "com.breakpad"
  Data.s "google", "com.google.chrome", "chromium", "org.chromium", "brave", "com.brave", "mozilla", "org.mozilla", "firefox", "librewolf", "com.microsoft.edge", "microsoft edge", "microsoft-edge"
  Data.s "opera", "com.operasoftware", "vivaldi", "com.vivaldi", "safari", "com.kagi", "orion", "arc", "company.thebrowser", "zen", "duckduckgo", "com.duckduckgo", "epiphany", "org.gnome.epiphany", "falkon", "midori", "tor browser", "torbrowser"
  Data.s "dropbox", "com.dropbox", "com.getdropbox", "com.google.drive", "onedrive", "com.microsoft.onedrive", "com.microsoft.skydrive", "nextcloud", "com.nextcloud", "owncloud", "syncthing", "com.box", "box", "mega", "megasync", "megacmd", "com.mega", "nz.co.mega", "pcloud", "com.pcloud", "insync", "seafile", "resilio", "rclone", "gvfs", "google-drive"
  Data.s "thunderbird", "outlook", "com.microsoft.outlook", "evolution", "geary", "org.gnome.geary", "airmail", "com.readdle", "mimestream", "mailspring", "goa-1.0"
  Data.s "1password", "com.1password", "com.agilebits", "bitwarden", "com.bitwarden", "keepass", "org.keepass", "enpass", "lastpass", "gnupg", "keyring"
  Data.s "huggingface", "torch", "whisper", "ollama", "com.electron.ollama", "lm-studio", "lmstudio", "mlx", "modelscope", "clip", "gpt4all", "llama", "suno", "coqui", "tts"
  Data.s "docker", "com.docker", "com.utmapp", "com.parallels", "vmware", "com.vmware", "virtualbox", "vagrant", "containers", "flatpak"
  Data.s "jetbrains", "androidstudio", "adobe", "com.adobe", "pypoetry", "ms-playwright", "borg", "restic", "duplicity", "bazel", "simplinc", ""
  ; Bausteine der Entwickler-Werkzeuge: genauer Name, wird ganz geleert, weil die Werkzeuge alles bei Bedarf neu laden
  ArEntwickler:
  Data.s "pip", "homebrew", "electron", "electron-builder", "node-gyp", "go-build", "yarn", "cocoapods", "pnpm", "composer", "deno", "uv", "pre-commit", ""
EndDataSection

Procedure.i ArIstGesperrt(name.s)                              ; Name direkt unter der Wurzel
  Protected t.s
  name = LCase(name)
  If name = "" Or name = "." Or name = ".." Or FindString(name, "simplinc") : ProcedureReturn #True : EndIf
  If Left(name, 6) = "group." : name = Mid(name, 7) : EndIf
  Restore ArGesperrt
  Repeat
    Read.s t
    If t = "" : ProcedureReturn #False : EndIf
    If Left(name, Len(t)) = t
      If Len(t) > 4 Or Len(name) = Len(t) : ProcedureReturn #True : EndIf         ; kurze Wörter wie „arc“, „zen“, „box“ nur ganz
      If FindString("abcdefghijklmnopqrstuvwxyz0123456789", Mid(name, Len(t) + 1, 1)) = 0 : ProcedureReturn #True : EndIf
    EndIf
  ForEver
EndProcedure

Procedure.i ArIstEntwickler(name.s)
  Protected t.s
  name = LCase(name)
  Restore ArEntwickler
  Repeat
    Read.s t
    If t = "" : ProcedureReturn #False : EndIf
    If name = t : ProcedureReturn #True : EndIf
  ForEver
EndProcedure

; Datenbanken und Verzeichnisse von Zwischenspeichern: Der Ordner, in dem so etwas liegt, wird mit allem darunter ausgelassen,
; denn die Dateien daneben gehören dazu.
Procedure.i ArIstDatenbank(name.s)
  name = LCase(name)
  Select name
    Case "current", "lock", "index", "local state" : ProcedureReturn #True
  EndSelect
  If Left(name, 6) = "index." Or Left(name, 9) = "manifest-" : ProcedureReturn #True : EndIf
  If EndsWith(name, ".db") Or EndsWith(name, ".sqlite") Or EndsWith(name, ".sqlite3") Or EndsWith(name, ".realm") Or EndsWith(name, ".ldb") Or EndsWith(name, ".mdb") : ProcedureReturn #True : EndIf
  If EndsWith(name, "-wal") Or EndsWith(name, "-shm") Or EndsWith(name, "-journal") : ProcedureReturn #True : EndIf
  ProcedureReturn #False
EndProcedure
Procedure.i ArDateiGesperrt(name.s)
  name = LCase(name)
  If EndsWith(name, ".lock") Or EndsWith(name, ".lck") Or EndsWith(name, ".pid") Or EndsWith(name, ".plist") Or name = "cachedir.tag" Or name = #Ar_Marke$ : ProcedureReturn #True : EndIf
  ProcedureReturn #False
EndProcedure

; Form „de.firma.programm“?
Procedure.i ArIstKennung(name.s)
  Protected i, t.s, c.s, n = CountString(name, ".") + 1
  If n < 3 : ProcedureReturn #False : EndIf
  For i = 1 To n : If StringField(name, i, ".") = "" : ProcedureReturn #False : EndIf : Next
  t = LCase(StringField(name, 1, ".")) : If Len(t) < 2 Or Len(t) > 6 : ProcedureReturn #False : EndIf
  For i = 1 To Len(t) : If FindString("abcdefghijklmnopqrstuvwxyz", Mid(t, i, 1)) = 0 : ProcedureReturn #False : EndIf : Next      ; „WSJT-X.ini.alt“ ist keine Kennung
  For i = 1 To Len(name)
    c = LCase(Mid(name, i, 1))
    If FindString("abcdefghijklmnopqrstuvwxyz0123456789.-_", c) = 0 : ProcedureReturn #False : EndIf
  Next
  ProcedureReturn #True
EndProcedure

; Gehört name sicher zu keinem installierten Programm? macOS: Schon ein Programm desselben Herstellers macht es unsicher (Updater, Helfer).
; Linux: Unter ~/.var/app heißt der Ordner genau wie das Flatpak-Programm.
Procedure.i ArVerwaist(*o.ArOrte, name.s)
  Protected k.s = LCase(name), h.s, i
  If Left(k, 6) = "group." : k = Mid(k, 7) : EndIf
  For i = 1 To 3 : If EndsWith(k, StringField(".plist|.savedstate|.binarycookies", i, "|")) : k = Left(k, Len(k) - Len(StringField(".plist|.savedstate|.binarycookies", i, "|"))) : EndIf : Next
  If Not ArIstKennung(k) Or ArIstGesperrt(k) Or MapSize(*o\Programm()) = 0 : ProcedureReturn #False : EndIf      ; ohne Programmliste nie raten
  If Not *o\Mac And Not FindMapElement(*o\Programm(), "flatpak:") : ProcedureReturn #False : EndIf
  h = StringField(k, 1, ".") + "." + StringField(k, 2, ".") + "."
  ForEach *o\Programm()
    If MapKey(*o\Programm()) = k Or (*o\Mac And Left(MapKey(*o\Programm()) + ".", Len(h)) = h) : ProcedureReturn #False : EndIf
  Next
  If ArProgrammDa And ArProgrammDa(k) : ProcedureReturn #False : EndIf
  ProcedureReturn #True
EndProcedure

; Die Wurzel einer Gruppe, nr ab 0, "" = keine weitere
Procedure.s ArWurzel(*o.ArOrte, gruppe.i, nr.i)
  Protected t.s
  If *o\Home = "" Or *o\Home = "/" : ProcedureReturn "" : EndIf
  Select gruppe
    Case #Ar_Protokolle : If *o\Mac : t = "Library/Logs" : EndIf
    Case #Ar_Zwischen : t = IIfS(*o\Mac, "Library/Caches", ".cache")
    Case #Ar_Entwickler : t = IIfS(*o\Mac, "Library/Caches|.cache|.npm", ".cache|.npm")
    Case #Ar_Temp : ProcedureReturn StringField(*o\Temp + IIfS(Bool(*o\Temp2 <> ""), "|" + *o\Temp2, ""), nr + 1, "|")
    Case #Ar_Reste : t = IIfS(*o\Mac, "Library/Caches|Library/Logs", ".var/app")
    Case #Ar_ResteDaten : t = IIfS(*o\Mac, "Library/Application Support|Library/Preferences|Library/Saved Application State|Library/HTTPStorages|Library/WebKit", ".var/app|snap")
    Case #Ar_Updates : If *o\Mac : t = "Library/iTunes/iPhone Software Updates|Library/iTunes/iPad Software Updates" : EndIf
  EndSelect
  t = StringField(t, nr + 1, "|")
  ProcedureReturn IIfS(Bool(t = ""), "", *o\Home + "/" + t)
EndProcedure

; Darf dieser Pfad in dieser Gruppe weg? Reiner Text, wird vor dem Verschieben noch einmal gefragt.
Procedure.i ArErlaubt(*o.ArOrte, gruppe.i, art.i, pfad.s)
  Protected nr, w.s, rest.s, oben.s, tief
  If pfad = "" Or Left(pfad, 1) <> "/" Or PfadNormal(pfad) <> pfad Or FindString(pfad + "/", "/../") Or FindString(pfad + "/", "/./") : ProcedureReturn #False : EndIf
  Repeat
    w = ArWurzel(*o, gruppe, nr) : nr + 1
    If w = "" : ProcedureReturn #False : EndIf
  Until Left(pfad, Len(w) + 1) = w + "/"
  rest = Mid(pfad, Len(w) + 2) : oben = StringField(rest, 1, "/") : tief = CountString(rest, "/") + 1
  If ArIstGesperrt(oben) : ProcedureReturn #False : EndIf
  Select gruppe
    Case #Ar_Protokolle, #Ar_Temp
      ProcedureReturn Bool(art = #ArA_Dateien And Not ArDateiGesperrt(PfadName(pfad)))
    Case #Ar_Zwischen
      ProcedureReturn Bool(art = #ArA_Dateien And Not ArIstEntwickler(oben) And Not ArDateiGesperrt(PfadName(pfad)))
    Case #Ar_Entwickler
      If art <> #ArA_Ganz Or tief <> 1 : ProcedureReturn #False : EndIf
      If EndsWith(w, "/.npm") : ProcedureReturn Bool(oben = "_cacache") : EndIf
      ProcedureReturn ArIstEntwickler(oben)
    Case #Ar_Reste
      If *o\Mac : ProcedureReturn Bool(art = #ArA_Ganz And tief = 1 And ArVerwaist(*o, oben)) : EndIf
      ProcedureReturn Bool(art = #ArA_Ganz And tief = 2 And StringField(rest, 2, "/") = "cache" And ArVerwaist(*o, oben))
    Case #Ar_ResteDaten
      If EndsWith(w, "/snap") : ProcedureReturn Bool(art = #ArA_Ganz And tief = 1 And Not FindMapElement(*o\Programm(), "snap:" + LCase(oben)) And FindMapElement(*o\Programm(), "snap:")) : EndIf
      If EndsWith(w, "/Library/Preferences") And LCase(Right(oben, 6)) <> ".plist" : ProcedureReturn #False : EndIf      ; von Hand angelegte Kopien
      ProcedureReturn Bool(art = #ArA_Ganz And tief = 1 And ArVerwaist(*o, oben))
    Case #Ar_Updates
      ProcedureReturn Bool(art = #ArA_Ganz And tief = 1 And LCase(Right(oben, 5)) = ".ipsw")
  EndSelect
  ProcedureReturn #False
EndProcedure

; --- Suche -------------------------------------------------------------------------------------------------------------------
Procedure ArFortschritt(wo.s, dazu.i)
  LockMutex(ArMutex) : ArWo = wo : ArGezaehlt + dazu : UnlockMutex(ArMutex)
EndProcedure

Procedure ArMerken(*d.ArDatei, pfad.s, *st.SysStat)
  *d\Pfad = pfad : *d\Dev = *st\Dev : *d\Ino = *st\Ino : *d\Groesse = *st\Groesse
  *d\MSek = *st\MSek : *d\MNano = *st\MNano : *d\CSek = *st\CSek : *d\CNano = *st\CNano
EndProcedure

; Geht einen Ordner durch. alt <> 0: sammelt eigene, gewöhnliche Dateien, deren letzte Änderung vor alt liegt, und lässt Ordner mit
; Datenbanken samt Inhalt aus. alt = 0: zählt nur. Folgt keinen Links, verlässt das Laufwerk nicht. #False = abgebrochen
Procedure.i ArBaum(*o.ArOrte, *e.ArEintrag, pfad.s, dev.q, alt.q, tiefe.i = 0)
  Protected d, name.s, p.s, st.SysStat, n, zuletzt.q, NewList unter.s(), NewList fund.ArDatei(), db
  If ArHalt : ProcedureReturn #False : EndIf
  If tiefe > 60 Or *e\Anzahl > #Ar_MaxDateien And alt : *e\Mehr = #True : ProcedureReturn #True : EndIf
  d = ExamineDirectory(#PB_Any, pfad, "*")
  If d = 0 : *e\Mehr = #True : ProcedureReturn #True : EndIf
  While NextDirectoryEntry(d)
    name = DirectoryEntryName(d) : If name = "." Or name = ".." : Continue : EndIf
    n + 1 : If n % 200 = 0 : ArFortschritt(pfad, 200) : If n % 1000 = 0 : Delay(1) : EndIf : If ArHalt : FinishDirectory(d) : ProcedureReturn #False : EndIf : EndIf
    p = pfad + "/" + name
    If Not SysInfo(p, @st) Or st\Dev & $FFFFFFFF <> dev & $FFFFFFFF : Continue : EndIf
    Select SysTyp(@st)
      Case #SYS_S_IFDIR : If alt = 0 Or st\Uid & $FFFFFFFF = *o\Uid & $FFFFFFFF : AddElement(unter()) : unter() = p : EndIf      ; in /tmp nie in fremde Ordner
      Case #SYS_S_IFREG
        zuletzt = st\MSek : If st\CSek > zuletzt : zuletzt = st\CSek : EndIf
        If zuletzt > *e\Neueste : *e\Neueste = zuletzt : EndIf
        If alt = 0
          *e\Anzahl + 1 : *e\Groesse + st\Groesse
        Else
          If ArIstDatenbank(name) : db = #True : Break : EndIf
          If zuletzt < alt And st\Uid & $FFFFFFFF = *o\Uid & $FFFFFFFF And st\NLink & $FFFF = 1 And Not ArDateiGesperrt(name)
            AddElement(fund()) : ArMerken(@fund(), p, @st)
          EndIf
        EndIf
    EndSelect
  Wend
  FinishDirectory(d) : ArFortschritt(pfad, n % 200)
  If db : ProcedureReturn #True : EndIf
  ForEach fund() : *e\Anzahl + 1 : *e\Groesse + fund()\Groesse : LastElement(*e\Datei()) : AddElement(*e\Datei()) : CopyStructure(@fund(), @*e\Datei(), ArDatei) : Next
  ForEach unter() : If Not ArBaum(*o, *e, unter(), dev, alt, tiefe + 1) : ProcedureReturn #False : EndIf : Next
  ProcedureReturn #True
EndProcedure

Procedure.i ArAlleWege(*o.ArOrte, List e.ArEintrag(), gruppe.i, tage.i)       ; alte Dateien unter den Wurzeln, je Unterordner ein Eintrag
  Protected nr, w.s, d, st.SysStat, dev.q, NewList namen.s(), alt.q = *o\Jetzt - tage * 86400, lose.ArEintrag, zuletzt.q
  Repeat
    w = ArWurzel(*o, gruppe, nr) : nr + 1
    If w = "" : ProcedureReturn #True : EndIf
    If SysEchterPfad(w) <> w Or Not SysInfo(w, @st) Or SysTyp(@st) <> #SYS_S_IFDIR : Continue : EndIf     ; Wurzel ist ein Link: nicht anfassen
    dev = st\Dev : d = ExamineDirectory(#PB_Any, w, "*") : If d = 0 : Continue : EndIf
    ClearList(namen())
    While NextDirectoryEntry(d) : AddElement(namen()) : namen() = DirectoryEntryName(d) : Wend
    FinishDirectory(d)
    ClearStructure(@lose, ArEintrag) : InitializeStructure(@lose, ArEintrag)
    ForEach namen()
      If ArHalt : ProcedureReturn #False : EndIf
      If ArIstGesperrt(namen()) Or (gruppe = #Ar_Zwischen And ArIstEntwickler(namen())) : Continue : EndIf
      If Not SysInfo(w + "/" + namen(), @st) Or st\Dev & $FFFFFFFF <> dev & $FFFFFFFF : Continue : EndIf
      If SysTyp(@st) = #SYS_S_IFDIR
        If st\Uid & $FFFFFFFF <> *o\Uid & $FFFFFFFF : Continue : EndIf
        If gruppe = #Ar_Zwischen And *o\Mac And ArVerwaist(*o, namen()) : Continue : EndIf          ; steht unter „Reste“
        LastElement(e()) : AddElement(e()) : e()\Gruppe = gruppe : e()\Art = #ArA_Dateien : e()\Name = namen() : e()\Pfad = w + "/" + namen()
        If Not ArBaum(*o, @e(), e()\Pfad, dev, alt) : ProcedureReturn #False : EndIf
        If e()\Anzahl = 0 : DeleteElement(e()) : EndIf
      ElseIf SysTyp(@st) = #SYS_S_IFREG
        zuletzt = st\MSek : If st\CSek > zuletzt : zuletzt = st\CSek : EndIf
        If zuletzt < alt And st\Uid & $FFFFFFFF = *o\Uid & $FFFFFFFF And st\NLink & $FFFF = 1 And Not ArDateiGesperrt(namen()) And Not ArIstDatenbank(namen())
          AddElement(lose\Datei()) : ArMerken(@lose\Datei(), w + "/" + namen(), @st) : lose\Anzahl + 1 : lose\Groesse + st\Groesse
        EndIf
      EndIf
    Next
    If lose\Anzahl
      LastElement(e()) : AddElement(e()) : CopyStructure(@lose, @e(), ArEintrag)
      e()\Gruppe = gruppe : e()\Art = #ArA_Dateien : e()\Name = "Einzelne Dateien" : e()\Pfad = w
    EndIf
  ForEver
EndProcedure

; Ganzer Ordner oder ganze Datei als ein Eintrag. #False = abgebrochen
Procedure.i ArGanz(*o.ArOrte, List e.ArEintrag(), gruppe.i, name.s, pfad.s, mindestAlt.i)
  Protected st.SysStat
  If Not ArErlaubt(*o, gruppe, #ArA_Ganz, pfad) Or Not SysInfo(pfad, @st) Or st\Uid & $FFFFFFFF <> *o\Uid & $FFFFFFFF : ProcedureReturn #True : EndIf
  If SysTyp(@st) <> #SYS_S_IFDIR And SysTyp(@st) <> #SYS_S_IFREG : ProcedureReturn #True : EndIf
  LastElement(e()) : AddElement(e()) : e()\Gruppe = gruppe : e()\Art = #ArA_Ganz : e()\Name = name : e()\Pfad = pfad
  AddElement(e()\Datei()) : ArMerken(@e()\Datei(), pfad, @st)
  If SysTyp(@st) = #SYS_S_IFDIR
    If Not ArBaum(*o, @e(), pfad, st\Dev, 0) : ProcedureReturn #False : EndIf
  Else
    e()\Anzahl = 1 : e()\Groesse = st\Groesse : e()\Neueste = st\MSek
  EndIf
  If e()\Anzahl = 0 Or e()\Neueste > *o\Jetzt - mindestAlt : DeleteElement(e()) : EndIf          ; leer oder gerade benutzt
  ProcedureReturn #True
EndProcedure

; Eine Einstellungsdatei allein beweist kein Programm: So etwas legen auch Skripte an, die nie als Programm installiert waren.
; Erst wenn macOS für dieselbe Kennung noch etwas anderes angelegt hat, war es eines.
Procedure.i ArWarProgramm(*o.ArOrte, datei.s)
  Protected k.s = Left(datei, Len(datei) - 6), i
  For i = 1 To 6
    If FileSize(*o\Home + "/Library/" + StringField("Application Support/|HTTPStorages/|WebKit/|Caches/|Containers/|Saved Application State/", i, "|") + k + IIfS(Bool(i = 6), ".savedState", "")) = -2 : ProcedureReturn #True : EndIf
  Next
  ProcedureReturn #False
EndProcedure

Procedure.i ArGanze(*o.ArOrte, List e.ArEintrag(), gruppe.i)
  Protected nr, w.s, d, NewList namen.s(), p.s, alt = IIfI(Bool(gruppe = #Ar_Entwickler Or gruppe = #Ar_Updates), #Ar_FrischSek, #Ar_ResteTage * 86400)
  Repeat
    w = ArWurzel(*o, gruppe, nr) : nr + 1
    If w = "" : ProcedureReturn #True : EndIf
    If SysEchterPfad(w) <> w : Continue : EndIf
    d = ExamineDirectory(#PB_Any, w, "*") : If d = 0 : Continue : EndIf
    ClearList(namen())
    While NextDirectoryEntry(d) : AddElement(namen()) : namen() = DirectoryEntryName(d) : Wend
    FinishDirectory(d)
    ForEach namen()
      If ArHalt : ProcedureReturn #False : EndIf
      p = w + "/" + namen() : If gruppe = #Ar_Reste And Not *o\Mac : p + "/cache" : EndIf
      If Not ArErlaubt(*o, gruppe, #ArA_Ganz, p) : Continue : EndIf
      If gruppe = #Ar_ResteDaten And EndsWith(w, "/Library/Preferences") And Not ArWarProgramm(*o, namen()) : Continue : EndIf
      If Not ArGanz(*o, e(), gruppe, IIfS(Bool(namen() = "_cacache"), "npm", namen()), p, alt) : ProcedureReturn #False : EndIf
    Next
  ForEver
EndProcedure

; Sucht eine Gruppe ab. Rückgabe #False = abgebrochen
Procedure.i ArSuchen(*o.ArOrte, List e.ArEintrag(), gruppe.i)
  Select gruppe
    Case #Ar_Protokolle, #Ar_Zwischen : ProcedureReturn ArAlleWege(*o, e(), gruppe, MaxI(1, *o\Tage))
    Case #Ar_Temp : ProcedureReturn ArAlleWege(*o, e(), gruppe, MaxI(7, *o\Tage))
    Case #Ar_Entwickler, #Ar_Reste, #Ar_ResteDaten, #Ar_Updates : ProcedureReturn ArGanze(*o, e(), gruppe)
  EndSelect
  ProcedureReturn #True
EndProcedure

; --- Wegräumen ---------------------------------------------------------------------------------------------------------------
Structure ArErgebnis
  Sammel.s                  ; Sammelordner, "" = keiner angelegt
  Weg.i
  Groesse.q
  Gelassen.i                ; seit der Suche geändert, nicht mehr da, nicht erlaubt …
  Grund.s                   ; der erste Grund
  Stopp.i                   ; etwas passte nach dem Verschieben nicht zusammen: Sammelordner bleibt, nichts geht in den Papierkorb
EndStructure

; Ordner bis zu pfad anlegen, nur unterhalb von basis
Procedure.i ArOrdnerAnlegen(basis.s, pfad.s)
  Protected rest.s, i, p.s = basis, st.SysStat
  If Left(pfad, Len(basis) + 1) <> basis + "/" : ProcedureReturn Bool(pfad = basis) : EndIf
  rest = Mid(pfad, Len(basis) + 2)
  For i = 1 To CountString(rest, "/") + 1
    p + "/" + StringField(rest, i, "/")
    If SysMkdir(p, $1C0) <> 0 And (Not SysInfo(p, @st) Or SysTyp(@st) <> #SYS_S_IFDIR) : ProcedureReturn #False : EndIf
  Next
  ProcedureReturn #True
EndProcedure

Procedure.i ArMarke(sammel.s)
  Protected f = CreateFile(#PB_Any, sammel + "/" + #Ar_Marke$, #PB_UTF8)
  If f = 0 : ProcedureReturn #False : EndIf
  WriteStringN(f, "Von SimpliNC PB aufgeräumt. Die Ordner hier drin zeigen den alten Ort jeder Datei.")
  WriteStringN(f, "Zurücklegen: diesen Ordner aus dem Papierkorb ziehen, im Optimierer auf „Zurücklegen“ klicken und ihn auswählen.")
  CloseFile(f) : ProcedureReturn #True
EndProcedure

Procedure.i ArSammelAnlegen(*o.ArOrte, *r.ArErgebnis)
  Protected i, p.s, st.SysStat, name.s = #Ar_SammelName$ + FormatDate("%yyyy-%mm-%dd %hh.%ii.%ss", SysOrtszeit(*o\Jetzt))
  If *r\Sammel <> "" : ProcedureReturn #True : EndIf
  If *o\Ablage = "" Or Left(*o\Ablage, 1) <> "/" : ProcedureReturn #False : EndIf
  SysMkdir(*o\Ablage, $1C0)
  If Not SysInfo(*o\Ablage, @st) Or SysTyp(@st) <> #SYS_S_IFDIR : ProcedureReturn #False : EndIf
  For i = 1 To 99                                             ; mkdir legt nur neu an, nie einen vorhandenen noch einmal
    p = *o\Ablage + "/" + name + IIfS(Bool(i > 1), " (" + Str(i) + ")", "")
    If SysMkdir(p, $1C0) = 0
      If Not ArMarke(p) : SysRmdir(p) : ProcedureReturn #False : EndIf
      *r\Sammel = p : ProcedureReturn #True
    EndIf
    If SysErrno() <> #SYS_EEXIST : ProcedureReturn #False : EndIf
  Next
  ProcedureReturn #False
EndProcedure

Procedure ArLassen(*r.ArErgebnis, grund.s)
  *r\Gelassen + 1 : If *r\Grund = "" : *r\Grund = grund : EndIf
EndProcedure

; Gehört der Ordner dem Benutzer? Sonst könnte ihn ein anderer Benutzer in /tmp zwischen Prüfung und Verschieben austauschen.
; /tmp und /var/tmp selbst gehören dem System, dort schützt das Sticky-Bit eigene Einträge.
Procedure.i ArElternGut(*o.ArOrte, eltern.s)
  Protected st.SysStat
  If SysEchterPfad(eltern) <> eltern Or Not SysInfo(eltern, @st) Or SysTyp(@st) <> #SYS_S_IFDIR : ProcedureReturn #False : EndIf
  If eltern = *o\Temp Or eltern = *o\Temp2 : ProcedureReturn #True : EndIf
  ProcedureReturn Bool(st\Uid & $FFFFFFFF = *o\Uid & $FFFFFFFF)
EndProcedure

; Ist ein ganzer Ordner noch genau so, wie er angezeigt wurde? Zählt neu, das kann bei sehr großen einige Sekunden dauern.
Procedure.i ArUnveraendert(*o.ArOrte, *e.ArEintrag, *d.ArDatei)
  Protected neu.ArEintrag, st.SysStat
  If Not SysInfo(*d\Pfad, @st) Or st\Ino <> *d\Ino Or st\Dev <> *d\Dev : ProcedureReturn #False : EndIf
  If SysTyp(@st) = #SYS_S_IFREG : ProcedureReturn Bool(st\Groesse = *d\Groesse And st\MSek = *d\MSek And st\MNano = *d\MNano) : EndIf
  If SysTyp(@st) <> #SYS_S_IFDIR Or Not ArBaum(*o, @neu, *d\Pfad, st\Dev, 0) : ProcedureReturn #False : EndIf
  ProcedureReturn Bool(neu\Anzahl = *e\Anzahl And neu\Groesse = *e\Groesse And neu\Neueste = *e\Neueste)
EndProcedure

; Die einzige Stelle, die etwas wegräumt: ein Fund, eine Datei oder ein ganzer Ordner
Procedure ArWegraeumen(*o.ArOrte, *e.ArEintrag, *d.ArDatei, *r.ArErgebnis)
  Protected st.SysStat, eltern.s = PfadEltern(*d\Pfad), ziel.s, e, gleich
  If *r\Stopp : ProcedureReturn : EndIf
  If Not ArErlaubt(*o, *e\Gruppe, *e\Art, *d\Pfad) : ArLassen(*r, "nicht erlaubt: " + *d\Pfad) : ProcedureReturn : EndIf
  If Not ArElternGut(*o, eltern) : ArLassen(*r, "der Ordner hat sich geändert: " + eltern) : ProcedureReturn : EndIf
  If Not SysInfo(*d\Pfad, @st) : ArLassen(*r, "nicht mehr da: " + PfadName(*d\Pfad)) : ProcedureReturn : EndIf
  gleich = Bool(st\Ino = *d\Ino And st\Dev = *d\Dev)
  If gleich And *e\Art = #ArA_Ganz : gleich = ArUnveraendert(*o, *e, *d) : If ArHalt : ProcedureReturn : EndIf : EndIf
  If *e\Art = #ArA_Dateien
    gleich = Bool(gleich And SysTyp(@st) = #SYS_S_IFREG And st\Groesse = *d\Groesse And st\MSek = *d\MSek And st\MNano = *d\MNano And st\CSek = *d\CSek And st\CNano = *d\CNano)
  EndIf
  If Not gleich : ArLassen(*r, "inzwischen geändert: " + PfadName(*d\Pfad)) : ProcedureReturn : EndIf
  If Not ArSammelAnlegen(*o, *r) : *r\Stopp = #True : ArLassen(*r, "der Sammelordner lässt sich nicht anlegen") : ProcedureReturn : EndIf
  ziel = *r\Sammel + *d\Pfad
  If Not ArOrdnerAnlegen(*r\Sammel, PfadEltern(ziel)) : ArLassen(*r, "kein Platz im Sammelordner für " + PfadName(*d\Pfad)) : ProcedureReturn : EndIf
  If ArTestVorher : ArTestVorher(*d\Pfad) : EndIf
  e = SysUmbenennenOhneUeberschreiben(*d\Pfad, ziel)
  If e : ArLassen(*r, SysFehlerText(e) + ": " + PfadName(*d\Pfad)) : ProcedureReturn : EndIf
  ; Ist es wirklich das, was gefunden wurde? (ctime ändert sich durch das Verschieben selbst und zählt hier nicht)
  gleich = Bool(SysInfo(ziel, @st) And st\Ino = *d\Ino)
  If gleich And SysTyp(@st) <> #SYS_S_IFDIR : gleich = Bool(SysTyp(@st) = #SYS_S_IFREG And st\Groesse = *d\Groesse And st\MSek = *d\MSek And st\MNano = *d\MNano) : EndIf
  If Not gleich
    If Not ArElternGut(*o, eltern) Or SysUmbenennenOhneUeberschreiben(ziel, *d\Pfad) : *r\Stopp = #True : EndIf
    ArLassen(*r, "wurde gerade geändert: " + PfadName(*d\Pfad)) : ProcedureReturn
  EndIf
  *r\Weg + 1 : *r\Groesse + IIfI(Bool(*e\Art = #ArA_Ganz), *e\Groesse, *d\Groesse)
EndProcedure

; Räumt alle angehakten Einträge weg. Abbruch mittendrin ist unschädlich: Was schon im Sammelordner liegt, bleibt dort heil.
Procedure ArAusfuehren(*o.ArOrte, List e.ArEintrag(), *r.ArErgebnis)
  ForEach e()
    If Not e()\An Or e()\Art = #ArA_Befehl : Continue : EndIf
    ForEach e()\Datei()
      If ArHalt Or *r\Stopp : ProcedureReturn : EndIf
      ArWegraeumen(*o, @e(), @e()\Datei(), *r)
      If ListIndex(e()\Datei()) % 100 = 0 : ArFortschritt(e()\Pfad, 100) : EndIf
    Next
  Next
EndProcedure

Procedure.i ArIstSammel(*o.ArOrte, pfad.s)                    ; Ordner von uns, egal wo er gerade liegt
  Protected st.SysStat
  ProcedureReturn Bool(SysInfo(pfad, @st) And SysTyp(@st) = #SYS_S_IFDIR And SysInfo(pfad + "/" + #Ar_Marke$, @st) And SysTyp(@st) = #SYS_S_IFREG)
EndProcedure

; Sammelordner in den Papierkorb. Nur eigene, nur aus der Ablage.
Procedure.i ArInKorb(*o.ArOrte, sammel.s)
  If PfadEltern(sammel) <> *o\Ablage Or Not ArIstSammel(*o, sammel) : ProcedureReturn #False : EndIf
  If ArTestKorb : ProcedureReturn ArTestKorb(sammel) : EndIf
  ProcedureReturn SysInDenPapierkorb(sammel)
EndProcedure

Procedure ArLiegenGeblieben(*o.ArOrte, List s.s())             ; Sammelordner in der Ablage: Absturz, Abbruch oder aus dem Papierkorb zurückgelegt
  Protected d = ExamineDirectory(#PB_Any, *o\Ablage, #Ar_SammelName$ + "*")
  ClearList(s()) : If d = 0 : ProcedureReturn : EndIf
  While NextDirectoryEntry(d)
    If ArIstSammel(*o, *o\Ablage + "/" + DirectoryEntryName(d)) : AddElement(s()) : s() = *o\Ablage + "/" + DirectoryEntryName(d) : EndIf
  Wend
  FinishDirectory(d) : SortList(s(), #PB_Sort_Ascending)
EndProcedure

; --- Zurücklegen: überschreibt nie, legt nur unter die bekannten Wurzeln ------------------------------------------------------
Procedure.i ArZielErlaubt(*o.ArOrte, pfad.s)                   ; liegt pfad in oder über einer Wurzel?
  Protected g, nr, w.s
  For g = 0 To #Ar_Gruppen - 1
    nr = 0
    Repeat
      w = ArWurzel(*o, g, nr) : nr + 1 : If w = "" : Break : EndIf
      If Left(pfad, Len(w) + 1) = w + "/" : ProcedureReturn 2 : EndIf
      If Left(w + "/", Len(pfad) + 1) = pfad + "/" : ProcedureReturn 1 : EndIf
    ForEver
  Next
  ProcedureReturn 0
EndProcedure

Procedure ArZurueckBaum(*o.ArOrte, sammel.s, pfad.s, *r.ArErgebnis)      ; pfad = alter Ort
  Protected d, NewList namen.s(), st.SysStat, zst.SysStat, von.s = sammel + pfad, p.s, e, da
  d = ExamineDirectory(#PB_Any, von, "*") : If d = 0 : ProcedureReturn : EndIf
  While NextDirectoryEntry(d) : If DirectoryEntryName(d) <> "." And DirectoryEntryName(d) <> ".." : AddElement(namen()) : namen() = DirectoryEntryName(d) : EndIf : Wend
  FinishDirectory(d)
  ForEach namen()
    p = pfad + "/" + namen()
    If p = "/" + #Ar_Marke$ : Continue : EndIf
    If Not SysInfo(sammel + p, @st) : Continue : EndIf
    da = ArZielErlaubt(*o, p)
    If da = 0 : ArLassen(*r, "gehört nicht hierher: " + p) : Continue : EndIf
    If SysInfo(p, @zst)
      If SysTyp(@st) = #SYS_S_IFDIR And SysTyp(@zst) = #SYS_S_IFDIR : ArZurueckBaum(*o, sammel, p, *r)
      Else : ArLassen(*r, "dort liegt schon etwas Neues: " + p) : EndIf
      Continue
    EndIf
    If da <> 2 Or Not ArElternGut(*o, PfadEltern(p)) : ArLassen(*r, "der alte Ordner fehlt: " + PfadEltern(p)) : Continue : EndIf
    e = SysUmbenennenOhneUeberschreiben(sammel + p, p)
    If e : ArLassen(*r, SysFehlerText(e) + ": " + p) : Else : *r\Weg + 1 : EndIf
  Next
  SysRmdir(von)                                                ; nur, wenn leer
EndProcedure

; Rückgabe #True = alles liegt wieder am alten Platz, der Sammelordner ist weg
Procedure.i ArZuruecklegen(*o.ArOrte, sammel.s, *r.ArErgebnis)
  sammel = PfadNormal(sammel)
  If Not ArIstSammel(*o, sammel) : *r\Grund = "Das ist kein Ordner vom Aufräumen." : ProcedureReturn #False : EndIf
  ArZurueckBaum(*o, sammel, "", *r)
  If *r\Gelassen = 0 : SysUnlink(sammel + "/" + #Ar_Marke$) : SysRmdir(sammel) : EndIf
  ProcedureReturn Bool(*r\Gelassen = 0)
EndProcedure
