; PureUnit-Tests für src/kern/entfernen.pbi – ausführen: pb test tests/test_entfernen.pb
; Kein echter Befehl läuft: EnTestLauf ist immer eine Attrappe, die Programm und Argumente mitschreibt und
; vorbereitete Antworten liefert. ArTestKorb benennt nur innerhalb des Wegwerf-Ordners um.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/aufraeumen.pbi"
XIncludeFile "../src/kern/entfernen.pbi"
PureUnitOptions(ThreadOnly, MainCode)

Structure TestAufruf
  Programm.s
  Args.s
EndStructure

Structure TestAntwort
  Code.i
  Aus.s
  Fehler.s
EndStructure

Global T.s
Global NewList TestAufrufe.TestAufruf()
Global NewList TestPlan.TestAntwort()
Global KorbAnzahl.i, KorbPfade.s

; --- Test-Attrappen und Helfer -------------------------------------------------------------------------------------------
Procedure TestLauf(programm.s, args.s, *l.EnLauf)
  AddElement(TestAufrufe()) : TestAufrufe()\Programm = programm : TestAufrufe()\Args = args
  If ListSize(TestPlan()) > 0
    FirstElement(TestPlan())
    *l\Code = TestPlan()\Code : *l\Aus = TestPlan()\Aus : *l\Fehler = TestPlan()\Fehler
    DeleteElement(TestPlan())
  Else
    *l\Code = 0 : *l\Aus = "" : *l\Fehler = ""
  EndIf
EndProcedure

Procedure Antwort(code.i, aus.s = "", fehler.s = "")
  LastElement(TestPlan()) : AddElement(TestPlan())
  TestPlan()\Code = code : TestPlan()\Aus = aus : TestPlan()\Fehler = fehler
EndProcedure

Procedure.i TestKorb(pfad.s)
  Protected ziel.s
  KorbAnzahl + 1 : KorbPfade + IIfS(Bool(KorbPfade <> ""), "|", "") + pfad
  If PfadNormal(pfad) <> pfad Or Left(pfad, Len(T) + 1) <> T + "/" Or FindString(pfad, "/../") : ProcedureReturn #False : EndIf
  CreateDirectory(T + "/korb")
  ziel = T + "/korb/" + PfadName(pfad)
  ProcedureReturn Bool(SysUmbenennenErsetzen(pfad, ziel) = 0)
EndProcedure

Procedure Datei(pfad.s, inhalt.s = "")
  Protected f = CreateFile(#PB_Any, pfad)
  Assert(Bool(f <> 0), "Datei anlegen: " + pfad)
  If f : WriteString(f, inhalt, #PB_UTF8) : CloseFile(f) : EndIf
EndProcedure

Procedure.s Inhalt(pfad.s)
  Protected f = ReadFile(#PB_Any, pfad), t.s
  If f = 0 : ProcedureReturn "<fehlt>" : EndIf
  t = ReadString(f, #PB_UTF8 | #PB_File_IgnoreEOL) : CloseFile(f)
  ProcedureReturn t
EndProcedure

Procedure.s AufrufProg(nr.i)
  If ListSize(TestAufrufe()) >= nr
    SelectElement(TestAufrufe(), nr - 1)
    ProcedureReturn TestAufrufe()\Programm
  EndIf
  ProcedureReturn "<kein Aufruf " + Str(nr) + ">"
EndProcedure

Procedure.s AufrufArgs(nr.i)
  If ListSize(TestAufrufe()) >= nr
    SelectElement(TestAufrufe(), nr - 1)
    ProcedureReturn TestAufrufe()\Args
  EndIf
  ProcedureReturn "<kein Aufruf " + Str(nr) + ">"
EndProcedure

Procedure.s ListeText(List l.s())
  Protected t.s
  ForEach l() : t + IIfS(Bool(t <> ""), "|", "") + l() : Next
  ProcedureReturn t
EndProcedure

Procedure.s ProbeGimp()
  ProcedureReturn "Reading package lists..." + #LF$ +
                   "Building dependency tree..." + #LF$ +
                   "Reading state information..." + #LF$ +
                   "The following packages will be REMOVED:" + #LF$ +
                   "  gimp gimp-gmic gimp-plugin-registry" + #LF$ +
                   "0 upgraded, 0 newly installed, 3 to remove and 0 not upgraded." + #LF$ +
                   "Remv gimp-gmic [2.9.4-4build11]" + #LF$ +
                   "Remv gimp-plugin-registry [9.20140610-4ubuntu1]" + #LF$ +
                   "Remv gimp [2.10.30-1build1]" + #LF$
EndProcedure

; --- Rahmen ---------------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Ordner()
  T = PfadNormal(GetTemporaryDirectory()) + "/simplinc-pb-entfernen-" + Hex(Random($7FFFFFFF)) + Hex(ElapsedMilliseconds())
  Assert(Bool(CreateDirectory(T) <> 0), "Wegwerf-Ordner anlegen: " + T)
  T = SysEchterPfad(T)
  Assert(Bool(T <> "" And FindString(T, "simplinc-pb-entfernen-") > 0), "Wegwerf-Ordner aufgelöst: " + T)
  ClearList(TestPlan()) : ClearList(TestAufrufe())
  KorbAnzahl = 0 : KorbPfade = ""
  EnTestLauf = @TestLauf() : ArTestKorb = @TestKorb() : ArHalt = #False
EndProcedureUnit

ProcedureUnitAfter Weg()
  EnTestLauf = 0 : ArTestKorb = 0 : ArHalt = #False
  If T <> "" And FindString(T, "simplinc-pb-entfernen-") > 0
    DeleteDirectory(T, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

; === (1) EnNameGut ========================================================================================================
ProcedureUnit EnNameGut_Regeln()
  Assert(EnNameGut("gimp"), "gimp")
  Assert(EnNameGut("libc6"), "libc6")
  Assert(EnNameGut("org.videolan.VLC"), "org.videolan.VLC")
  Assert(EnNameGut("g++"), "g++")
  Assert(EnNameGut("foo:amd64"), "foo:amd64")
  Assert(Not EnNameGut(""), "leer")
  Assert(Not EnNameGut("-y"), "beginnt mit Strich")
  Assert(Not EnNameGut("a b"), "Leerzeichen")
  Assert(Not EnNameGut("a;b"), "Semikolon")
  Assert(Not EnNameGut("$(x)"), "Befehlssubstitution")
  Assert(Not EnNameGut("a/b"), "Schrägstrich")
  Assert(Not EnNameGut("müller"), "Umlaut")
EndProcedureUnit

; === (2) EnIstWichtig =====================================================================================================
ProcedureUnit EnIstWichtig_Regeln()
  Assert(EnIstWichtig("systemd-sysv"), "systemd-sysv")
  Assert(EnIstWichtig("linux-image-7.0.0-44-generic"), "linux-image")
  Assert(EnIstWichtig("gnome-shell"), "gnome-shell")
  Assert(EnIstWichtig("network-manager:amd64"), "network-manager mit Architektur")
  Assert(EnIstWichtig("zorin-os-desktop"), "zorin-os-desktop")
  Assert(EnIstWichtig("systemd"), "systemd selbst")
  Assert(Not EnIstWichtig("gimp"), "gimp")
  Assert(Not EnIstWichtig("sys"), "sys ist nicht systemd")
  Assert(Not EnIstWichtig("vlc"), "vlc")
EndProcedureUnit

; === (3) EnProbelauf ======================================================================================================
ProcedureUnit EnProbelauf_echter_Text_sortiert()
  Protected NewList liste.s()
  Protected s.s = EnProbelauf(ProbeGimp(), "gimp", liste())
  AssertString(s, "", "guter Probelauf")
  AssertString(ListeText(liste()), "gimp|gimp-gmic|gimp-plugin-registry", "sortierte Liste")
EndProcedureUnit

ProcedureUnit EnProbelauf_Gruende()
  Protected NewList liste.s(), i, t.s
  AssertString(EnProbelauf("Remv gimp [2.0]" + #LF$ + "Remv network-manager [1.0]" + #LF$, "gimp", liste()),
               "„network-manager“ ginge mit, und das braucht dein System.", "wichtiges Paket")
  AssertString(EnProbelauf("WARNING: The following essential packages will be removed" + #LF$ + "Remv gimp [2.0]" + #LF$, "gimp", liste()),
               "Das würde das System beschädigen.", "Warnung")
  AssertString(EnProbelauf("Remv gimp [2.0]" + #LF$ + "Inst libneu [1.0] (1.0 test)" + #LF$, "gimp", liste()),
               "Die Paketverwaltung würde dafür etwas anderes installieren.", "Inst-Zeile")
  AssertString(EnProbelauf("Remv gimp-gmic [2.0]" + #LF$, "gimp", liste()),
               "Das Paket ist nicht installiert.", "gewünschtes Paket fehlt")
  AssertString(EnProbelauf("", "gimp", liste()), "Das Paket ist nicht installiert.", "leerer Text")
  For i = 1 To 15 : t + "Remv paket" + Str(i) + " [1.0]" + #LF$ : Next
  t + "Remv gimp [2.0]" + #LF$
  AssertString(EnProbelauf(t, "gimp", liste()),
               "Es würden 16 Pakete mitgehen. Das machst du besser in der Softwareverwaltung.", "mehr als 15 Pakete")
EndProcedureUnit

; === (4) EnEntfernen apt ==================================================================================================
ProcedureUnit EnEntfernen_apt_Probelauf_dann_pkexec()
  Protected p.EnProgramm, NewList erwartet.s()
  p\Name = "GIMP" : p\Pfad = "/usr/share/applications/gimp.desktop" : p\Art = #En_Apt : p\Kennung = "gimp"
  Antwort(0, "Remv gimp-gmic [2.0]" + #LF$ + "Remv gimp [2.0]" + #LF$)
  Antwort(0, "", "")
  AddElement(erwartet()) : erwartet() = "gimp"
  AddElement(erwartet()) : erwartet() = "gimp-gmic"
  AssertString(EnEntfernen(@p, erwartet()), "", "erfolgreich entfernt")
  Assert(ListSize(TestAufrufe()) = 2, "zwei Aufrufe: " + Str(ListSize(TestAufrufe())))
  AssertString(AufrufProg(1), "/usr/bin/env", "erst Probelauf über env")
  AssertString(AufrufArgs(1), "LC_ALL=C /usr/bin/apt-get -s remove --no-auto-remove -- gimp", "Probelauf-Argumente")
  AssertString(AufrufProg(2), "/usr/bin/pkexec", "dann pkexec")
  AssertString(AufrufArgs(2), "/bin/sh -c " + PfadArg(EnAptSkript()) + ~" sh \"gimp\" \"gimp gimp-gmic \"", "Entfernen-Argumente")
  AssertString(EnAptText("gimp", #False), "-y -o DPkg::Lock::Timeout=30 remove --no-auto-remove -- gimp", "apt-Argumente")
EndProcedureUnit

ProcedureUnit EnEntfernen_apt_Ablehnung_und_Fehlercodes()
  Protected p.EnProgramm, NewList erwartet.s(), code
  p\Name = "GIMP" : p\Pfad = "/usr/share/applications/gimp.desktop" : p\Art = #En_Apt : p\Kennung = "gimp"

  ; Liste hat sich seit der Anzeige geändert
  Antwort(0, "Remv gimp [2.0]" + #LF$ + "Remv gimp-gmic [2.0]" + #LF$)
  AddElement(erwartet()) : erwartet() = "gimp"
  AssertString(EnEntfernen(@p, erwartet()), "Es würde jetzt etwas anderes entfernt als eben angezeigt. Bitte noch einmal ansehen.", "geänderte Liste")
  Assert(ListSize(TestAufrufe()) = 1, "kein pkexec bei geänderter Liste: " + Str(ListSize(TestAufrufe())))

  ; Probelauf lehnt ab
  ClearList(TestPlan()) : ClearList(TestAufrufe())
  Antwort(0, "WARNING: The following essential packages will be removed" + #LF$ + "Remv gimp [2.0]" + #LF$)
  AssertString(EnEntfernen(@p, erwartet()), "Das würde das System beschädigen.", "abgelehnter Probelauf")
  Assert(ListSize(TestAufrufe()) = 1, "kein pkexec bei Ablehnung: " + Str(ListSize(TestAufrufe())))

  ; Code 126 und 127: Kennwortfenster geschlossen
  For code = 126 To 127
    ClearList(TestPlan()) : ClearList(TestAufrufe())
    Antwort(0, "Remv gimp [2.0]" + #LF$) : Antwort(code, "", "Abbruch")
    AssertString(EnEntfernen(@p, erwartet()), "-", "Code " + Str(code))
    Assert(ListSize(TestAufrufe()) = 2, "pkexec versucht bei Code " + Str(code))
  Next

  ; anderer Fehlercode: Text
  ClearList(TestPlan()) : ClearList(TestAufrufe())
  Antwort(0, "Remv gimp [2.0]" + #LF$) : Antwort(1, "", "E: Paket kaputt" + #LF$ + "weitere Zeile")
  AssertString(EnEntfernen(@p, erwartet()), "Das ging schief: E: Paket kaputt", "Fehlertext")
EndProcedureUnit

; === (5) EnEntfernen Flatpak und Snap =====================================================================================
ProcedureUnit EnEntfernen_flatpak_und_snap()
  Protected p.EnProgramm, NewList erwartet.s()

  p\Art = #En_Flatpak : p\Kennung = "org.videolan.VLC" : p\Wo = "user"
  Antwort(0, "", "")
  AddElement(erwartet()) : erwartet() = "org.videolan.VLC"
  AssertString(EnEntfernen(@p, erwartet()), "", "Flatpak entfernt")
  AssertString(AufrufProg(1), "/usr/bin/flatpak", "Flatpak-Programm")
  AssertString(AufrufArgs(1), "uninstall --noninteractive --app --user org.videolan.VLC", "Flatpak-Argumente user")
  Assert(FindString(AufrufArgs(1), "--delete-data") = 0, "ohne --delete-data")

  ClearList(TestPlan()) : ClearList(TestAufrufe())
  p\Wo = "system"
  Antwort(0, "", "")
  AssertString(EnEntfernen(@p, erwartet()), "", "Flatpak system entfernt")
  AssertString(AufrufArgs(1), "uninstall --noninteractive --app --system org.videolan.VLC", "Flatpak-Argumente system")

  p\Art = #En_Snap : p\Kennung = "firefox"
  ClearList(TestPlan()) : ClearList(TestAufrufe()) : ClearList(erwartet())
  AddElement(erwartet()) : erwartet() = "firefox"
  Antwort(0, "", "")
  AssertString(EnEntfernen(@p, erwartet()), "", "Snap entfernt")
  AssertString(AufrufProg(1), "/usr/bin/pkexec", "Snap über pkexec")
  AssertString(AufrufArgs(1), "/usr/bin/snap remove firefox", "Snap-Argumente")
  Assert(FindString(AufrufArgs(1), "--purge") = 0, "Snap ohne --purge")
EndProcedureUnit

; === (6) macOS-Programmpaket ===============================================================================================
ProcedureUnit EnEntfernen_app_Testkorb()
  Protected p.EnProgramm, NewList erwartet.s(), st.SysStat
  p\Name = "Test" : p\Pfad = T + "/Test.app" : p\Art = #En_App : p\Fremd = 0
  CreateDirectory(p\Pfad)
  Assert(SysInfo(p\Pfad, @st) And SysTyp(@st) = #SYS_S_IFDIR, "App-Ordner angelegt")
  p\Ino = st\Ino : p\Dev = st\Dev
  AddElement(erwartet()) : erwartet() = p\Pfad
  AssertString(EnEntfernen(@p, erwartet()), "", "eigenes Paket entfernt")
  Assert(KorbAnzahl = 1 And KorbPfade = p\Pfad, "über ArTestKorb: " + Str(KorbAnzahl) + " " + KorbPfade)
  Assert(Not SysInfo(p\Pfad, @st), "App aus dem Ordner verschwunden")
  Assert(SysInfo(T + "/korb/Test.app", @st), "App liegt im Testkorb")
  Assert(ListSize(TestAufrufe()) = 0, "kein Befehl nötig")
EndProcedureUnit

ProcedureUnit EnEntfernen_app_geaendert_und_gesperrt()
  Protected p.EnProgramm, NewList erwartet.s(), st.SysStat, grund.s

  CreateDirectory(T + "/Geaendert.app")
  Assert(SysInfo(T + "/Geaendert.app", @st) And SysTyp(@st) = #SYS_S_IFDIR, "App für Ino-Wechsel")
  p\Name = "Geändert" : p\Pfad = T + "/Geaendert.app" : p\Art = #En_App : p\Ino = st\Ino : p\Dev = st\Dev
  Assert(RenameFile(p\Pfad, T + "/Alt.app"), "alte App wegbenannt")
  CreateDirectory(p\Pfad)
  AddElement(erwartet()) : erwartet() = p\Pfad
  AssertString(EnEntfernen(@p, erwartet()), "Das Programm hat sich inzwischen geändert.", "geänderte Ino")
  Assert(KorbAnzahl = 0, "nichts in den Testkorb")
  Assert(SysInfo(p\Pfad, @st), "App bleibt stehen")
  Assert(ListSize(TestAufrufe()) = 0, "kein Befehl bei geänderter Ino")

  CreateDirectory(T + "/Gesperrt.app")
  Assert(SysInfo(T + "/Gesperrt.app", @st), "gesperrte App")
  p\Pfad = T + "/Gesperrt.app" : p\Ino = st\Ino : p\Dev = st\Dev : p\Sperre = "Das ist dieses Programm."
  ClearList(erwartet()) : AddElement(erwartet()) : erwartet() = p\Pfad
  grund = EnEntfernen(@p, erwartet())
  AssertString(grund, "Das ist dieses Programm.", "Sperre ist der Grund")
  Assert(KorbAnzahl = 0 And SysInfo(T + "/Gesperrt.app", @st), "nichts passiert")
  Assert(ListSize(TestAufrufe()) = 0, "kein Befehl bei Sperre")
EndProcedureUnit

; === (7) EnAppsLesen ======================================================================================================
ProcedureUnit EnAppsLesen_findet_Programme()
  Protected NewList p.EnProgramm(), NewList namen.s(), st.SysStat, anzahl = 0
  CreateDirectory(T + "/apps")
  CreateDirectory(T + "/apps/Gute.app")
  CreateDirectory(T + "/apps/Unter")
  CreateDirectory(T + "/apps/Unter/Tief.app")
  CreateDirectory(T + "/apps/.Versteckt.app")
  CreateDirectory(T + "/apps/Unter/.AuchVersteckt.app")
  CreateDirectory(T + "/apps/SimpliNC PB.app")
  Datei(T + "/apps/Datei.app", "x")
  Assert(SysSymlink(T + "/apps/Gute.app", T + "/apps/Link.app") = 0, "Link auf App")
  Assert(SysInfo(T + "/apps", @st), "apps-Ordner")
  EnAppsLesen(p(), T + "/apps", st\Uid, "")
  Assert(ListSize(p()) = 3, "drei Programme gefunden: " + Str(ListSize(p())))
  ForEach p()
    anzahl + 1 : AddElement(namen()) : namen() = p()\Name
    Assert(p()\Art = #En_App And p()\Groesse = -1 And p()\Ino > 0, "Felder: " + p()\Name)
    Assert(Not p()\Fremd, "eigenes Programm: " + p()\Name)
    If p()\Name = "SimpliNC PB"
      Assert(p()\Sperre <> "", "SimpliNC PB ist gesperrt")
    Else
      AssertString(p()\Sperre, "", "nicht gesperrt: " + p()\Name)
    EndIf
  Next
  SortList(namen(), #PB_Sort_Ascending)
  AssertString(ListeText(namen()), "Gute|SimpliNC PB|Tief", "Namen ohne Links und Verstecktes")
EndProcedureUnit

; === (8) EnAptZuordnen ====================================================================================================
ProcedureUnit EnAptZuordnen_Pakete_und_Groessen()
  Protected NewList p.EnProgramm()
  AddElement(p()) : p()\Pfad = "/usr/share/applications/gimp.desktop" : p()\Art = #En_Apt
  AddElement(p()) : p()\Pfad = "/usr/share/applications/vlc.desktop" : p()\Art = #En_Apt
  AddElement(p()) : p()\Pfad = "/usr/share/applications/hand.desktop" : p()\Art = #En_Apt
  EnAptZuordnen(p(), "gimp: /usr/share/applications/gimp.desktop" + #LF$ + "vlc:amd64: /usr/share/applications/vlc.desktop" + #LF$,
                "gimp" + #TAB$ + "1234" + #LF$ + "vlc" + #TAB$ + "2048" + #LF$)
  Assert(ListSize(p()) = 2, "ohne Paket fällt weg: " + Str(ListSize(p())))
  ForEach p()
    Select p()\Pfad
      Case "/usr/share/applications/gimp.desktop"
        AssertString(p()\Kennung, "gimp", "Paket ohne :amd64")
        Assert(p()\Groesse = 1234 * 1024, "Größe in Bytes: " + Str(p()\Groesse))
      Case "/usr/share/applications/vlc.desktop"
        AssertString(p()\Kennung, "vlc", "Paket mit :amd64")
        Assert(p()\Groesse = 2048 * 1024, "Größe in Bytes: " + Str(p()\Groesse))
      Default
        Assert(#False, "unerwarteter Pfad: " + p()\Pfad)
    EndSelect
  Next
EndProcedureUnit

; === (9) EnFlatpaks und EnSnaps ===========================================================================================
ProcedureUnit EnFlatpaks_und_EnSnaps()
  Protected NewList f.EnProgramm(), NewList s.EnProgramm(), NewList namen.s()
  Protected text.s
  text = "org.gnome.Calculator" + #TAB$ + "Rechner" + #TAB$ + "10.8 MB" + #TAB$ + "system" + #LF$
  text + "org.gnome.Kalk" + #TAB$ + "Kalk" + #TAB$ + "10.8" + Chr($A0) + "MB" + #TAB$ + "user" + #LF$
  text + "org.videolan.VLC" + #TAB$ + "VLC" + #TAB$ + "1,2 GB" + #TAB$ + "user" + #LF$
  EnFlatpaks(f(), text)
  Assert(ListSize(f()) = 3, "drei Flatpaks: " + Str(ListSize(f())))
  ForEach f()
    AddElement(namen()) : namen() = f()\Kennung
    Select f()\Kennung
      Case "org.gnome.Calculator"
        Assert(f()\Groesse = 10800000 And f()\Wo = "system" And f()\Name = "Rechner", "10.8 MB: " + Str(f()\Groesse))
      Case "org.gnome.Kalk"
        Assert(f()\Groesse = 10800000 And f()\Wo = "user", "10.8 MB mit geschütztem Leerzeichen: " + Str(f()\Groesse))
      Case "org.videolan.VLC"
        Assert(f()\Groesse = 1200000000 And f()\Wo = "user", "1,2 GB: " + Str(f()\Groesse))
      Default : Assert(#False, "unerwartetes Flatpak: " + f()\Kennung)
    EndSelect
    Assert(f()\Art = #En_Flatpak, "Art Flatpak")
  Next

  ClearList(namen())
  text = "Name  Version  Rev  Tracking  Publisher  Notes" + #LF$
  text + "core22  20250612  2045  latest/stable  canonical  base" + #LF$
  text + "firefox  141.0  6310  latest/stable  mozilla  -" + #LF$
  text + "vlc  3.0.21  3804  latest/stable  videolan  -" + #LF$
  EnSnaps(s(), text)
  Assert(ListSize(s()) = 3, "drei Snaps, Überschrift weg: " + Str(ListSize(s())))
  ForEach s()
    AddElement(namen()) : namen() = s()\Name
    Assert(s()\Art = #En_Snap And s()\Groesse = -1 And s()\Kennung = s()\Name, "Snap-Felder: " + s()\Name)
    If s()\Name = "core22"
      Assert(s()\Sperre <> "", "core22 gesperrt")
    Else
      AssertString(s()\Sperre, "", "nicht gesperrt: " + s()\Name)
    EndIf
  Next
  SortList(namen(), #PB_Sort_Ascending)
  AssertString(ListeText(namen()), "core22|firefox|vlc", "Snap-Namen")
EndProcedureUnit

; === (10) EnMountDarin ====================================================================================================
ProcedureUnit EnMountDarin_Pfadgrenzen()
  Protected m.s, m2.s
  m = "36 35 0:32 / / rw,relatime shared:1 - ext4 /dev/root rw" + #LF$
  m + "37 36 0:33 / /a/b rw,nosuid,nodev shared:2 - ext4 /dev/sda1 rw" + #LF$
  m + "38 36 0:34 / /medien/Mein\040Ordner rw shared:3 - ext4 /dev/sdb1 rw" + #LF$
  Assert(EnMountDarin(m, "/a/b"), "Mountpunkt /a/b")
  Assert(EnMountDarin(m, "/a"), "Mount liegt in /a")
  Assert(Not EnMountDarin(m, "/a/b/unter"), "kein Mount unter /a/b/unter")
  Assert(Not EnMountDarin(m, "/a/bc"), "/a/bc ist nicht /a/b oder darunter")
  Assert(EnMountDarin(m, "/medien/Mein Ordner"), "Leerzeichen als \\040")
  Assert(EnMountDarin(m, "/medien"), "Mount liegt in /medien")
  Assert(Not EnMountDarin(m, "/medien/Mein"), "halber Name mit Leerzeichen")
  Assert(Not EnMountDarin("", "/a/b"), "leere mounts")
  m2 = "39 36 0:33 / /a/bc rw shared:4 - ext4 /dev/sda1 rw" + #LF$
  Assert(Not EnMountDarin(m2, "/a/b"), "/a/bc liegt nicht in /a/b")
EndProcedureUnit

; === (11) Papierkorb ======================================================================================================
ProcedureUnit EnKorbSuchen_alter_Eintraege()
  Protected korb.s, jetzt.q, mounts.s, NewList k.EnKorb(), NewList namen.s(), st.SysStat
  CreateDirectory(T + "/trash") : CreateDirectory(T + "/trash/files") : CreateDirectory(T + "/trash/info")
  korb = SysEchterPfad(T + "/trash")
  Assert(korb <> "" And korb + "/files" = SysEchterPfad(korb + "/files"), "Korb aufgelöst: " + korb)
  jetzt = ParseDate("%yyyy-%mm-%ddT%hh:%ii:%ss", "2030-06-01T12:00:00")
  CreateDirectory(korb + "/files/altordner") : Datei(korb + "/files/altordner/a.txt", "12345") : Datei(korb + "/files/altordner/b.txt", "abc")
  Datei(korb + "/files/altdatei.txt", "1234567")
  CreateDirectory(korb + "/files/neuordner") : Datei(korb + "/files/neuordner/n.txt", "n")
  CreateDirectory(korb + "/files/mountordner") : Datei(korb + "/files/mountordner/m.txt", "m")
  CreateDirectory(korb + "/files/ohneinfo")
  Datei(korb + "/files/kaputt.txt", "k")
  Datei(korb + "/info/altordner.trashinfo", "[Trash Info]" + #LF$ + "Path=/x/altordner" + #LF$ + "DeletionDate=2030-01-01T00:00:00" + #LF$)
  Datei(korb + "/info/altdatei.txt.trashinfo", "[Trash Info]" + #LF$ + "Path=/x/altdatei.txt" + #LF$ + "DeletionDate=2030-01-01T00:00:00" + #LF$)
  Datei(korb + "/info/neuordner.trashinfo", "[Trash Info]" + #LF$ + "Path=/x/neuordner" + #LF$ + "DeletionDate=2030-05-30T12:00:00" + #LF$)
  Datei(korb + "/info/mountordner.trashinfo", "[Trash Info]" + #LF$ + "Path=/x/mountordner" + #LF$ + "DeletionDate=2030-01-01T00:00:00" + #LF$)
  Datei(korb + "/info/kaputt.txt.trashinfo", "[Trash Info]" + #LF$ + "Path=/x/kaputt.txt" + #LF$ + "DeletionDate=2030-99-99T99:99:99" + #LF$)
  Datei(korb + "/info/fehlt.txt.trashinfo", "[Trash Info]" + #LF$ + "Path=/x/fehlt.txt" + #LF$ + "DeletionDate=2030-01-01T00:00:00" + #LF$)

  EnKorbSuchen(korb, 7, jetzt, "", k())
  Assert(ListSize(k()) = 3, "drei alte Einträge: " + Str(ListSize(k())))
  ForEach k() : AddElement(namen()) : namen() = k()\Name : Next
  SortList(namen(), #PB_Sort_Ascending)
  AssertString(ListeText(namen()), "altdatei.txt|altordner|mountordner", "Namen der alten Einträge")
  ForEach k()
    If k()\Name = "altordner"
      Assert(k()\Groesse = 8, "Ordnergröße: " + Str(k()\Groesse))
      Assert(SysInfo(korb + "/files/altordner", @st) And k()\Ino = st\Ino, "Ino des Ordners")
    ElseIf k()\Name = "altdatei.txt"
      Assert(k()\Groesse = 7, "Dateigröße: " + Str(k()\Groesse))
      Assert(SysInfo(korb + "/files/altdatei.txt", @st) And k()\Ino = st\Ino, "Ino der Datei")
    EndIf
  Next

  mounts = "100 1 8:1 / " + korb + "/files/mountordner rw - ext4 /dev/sda1 rw"
  ClearList(k())
  EnKorbSuchen(korb, 7, jetzt, mounts, k())
  Assert(ListSize(k()) = 2, "Mount-Eintrag übersprungen: " + Str(ListSize(k())))
  ClearList(namen())
  ForEach k() : AddElement(namen()) : namen() = k()\Name : Next
  SortList(namen(), #PB_Sort_Ascending)
  AssertString(ListeText(namen()), "altdatei.txt|altordner", "Namen ohne Mount-Eintrag")
EndProcedureUnit

ProcedureUnit EnKorbLeeren_mit_Links_Mount_und_Ino()
  Protected korb.s, jetzt.q, mounts.s, NewList k.EnKorb(), st.SysStat, n
  CreateDirectory(T + "/trash") : CreateDirectory(T + "/trash/files") : CreateDirectory(T + "/trash/info")
  korb = SysEchterPfad(T + "/trash")
  jetzt = ParseDate("%yyyy-%mm-%ddT%hh:%ii:%ss", "2030-06-01T12:00:00")
  Datei(T + "/ziel.txt", "BLEIBT")
  CreateDirectory(korb + "/files/ordner") : Datei(korb + "/files/ordner/a.txt", "A")
  Assert(SysSymlink(T + "/ziel.txt", korb + "/files/ordner/zeiger") = 0, "Link im Korb-Ordner")
  Datei(korb + "/files/datei.txt", "D")
  CreateDirectory(korb + "/files/mountordner") : Datei(korb + "/files/mountordner/m.txt", "M")
  Datei(korb + "/files/gewechselt.txt", "G")
  Datei(korb + "/info/ordner.trashinfo", "[Trash Info]" + #LF$ + "Path=/x/ordner" + #LF$ + "DeletionDate=2030-01-01T00:00:00" + #LF$)
  Datei(korb + "/info/datei.txt.trashinfo", "[Trash Info]" + #LF$ + "Path=/x/datei.txt" + #LF$ + "DeletionDate=2030-01-01T00:00:00" + #LF$)
  Datei(korb + "/info/mountordner.trashinfo", "[Trash Info]" + #LF$ + "Path=/x/mountordner" + #LF$ + "DeletionDate=2030-01-01T00:00:00" + #LF$)
  Datei(korb + "/info/gewechselt.txt.trashinfo", "[Trash Info]" + #LF$ + "Path=/x/gewechselt.txt" + #LF$ + "DeletionDate=2030-01-01T00:00:00" + #LF$)

  EnKorbSuchen(korb, 7, jetzt, "", k())
  Assert(ListSize(k()) = 4, "vier Einträge gefunden: " + Str(ListSize(k())))
  ForEach k()
    If k()\Name = "gewechselt.txt" : k()\Ino + 1 : EndIf      ; inzwischen durch eine andere Datei ersetzt
  Next
  mounts = "100 1 8:1 / " + korb + "/files/mountordner rw - ext4 /dev/sda1 rw"
  n = EnKorbLeeren(korb, 7, jetzt, mounts, k())
  Assert(n = 2, "zwei Einträge gelöscht: " + Str(n))
  Assert(Not SysInfo(korb + "/files/ordner", @st) And Not SysInfo(korb + "/info/ordner.trashinfo", @st), "Ordner samt .trashinfo weg")
  Assert(Not SysInfo(korb + "/files/datei.txt", @st) And Not SysInfo(korb + "/info/datei.txt.trashinfo", @st), "Datei samt .trashinfo weg")
  Assert(SysInfo(korb + "/files/mountordner", @st) And SysInfo(korb + "/info/mountordner.trashinfo", @st), "Mount-Eintrag bleibt stehen")
  Assert(SysInfo(korb + "/files/gewechselt.txt", @st) And SysInfo(korb + "/info/gewechselt.txt.trashinfo", @st), "Eintrag mit anderer Ino bleibt stehen")
  Assert(SysInfo(T + "/ziel.txt", @st) And Inhalt(T + "/ziel.txt") = "BLEIBT", "Linkziel unverändert")
EndProcedureUnit

; === (12) EnSystemBefehl ==================================================================================================
ProcedureUnit EnSystemBefehl_Teile_und_Grenzen()
  AssertString(EnSystemBefehl(0, 0, 30), "", "nichts gewünscht")
  AssertString(EnSystemBefehl(1, 0, 30), "/usr/bin/apt-get clean", "nur Pakete")
  AssertString(EnSystemBefehl(0, 1, 30), "/usr/bin/journalctl --vacuum-time=30d", "nur Protokoll")
  AssertString(EnSystemBefehl(1, 1, 30), "/usr/bin/apt-get clean; /usr/bin/journalctl --vacuum-time=30d", "beides")
  AssertString(EnSystemBefehl(0, 1, 1), "/usr/bin/journalctl --vacuum-time=7d", "zu wenig Tage: 7")
  AssertString(EnSystemBefehl(0, 1, 0), "/usr/bin/journalctl --vacuum-time=7d", "null Tage: 7")
  AssertString(EnSystemBefehl(0, 1, 1000), "/usr/bin/journalctl --vacuum-time=365d", "zu viele Tage: 365")
  AssertString(EnSystemBefehl(0, 1, 365), "/usr/bin/journalctl --vacuum-time=365d", "Grenze 365")
EndProcedureUnit

; === (13) Das Skript hinter dem Kennwortfenster, wirklich ausgeführt, aber mit einem nachgemachten apt-get ============
; Prüft zugleich, dass die Anführungszeichen heil durch RunProgram und sh kommen.
Procedure.i SkriptLauf(liste.s)
  Protected l.EnLauf, s.s = ReplaceString(EnAptSkript(), "/usr/bin/apt-get", "/bin/sh " + T + "/apt")
  EnTestLauf = 0
  EnLaufen("/bin/sh", "-c " + PfadArg(s) + " sh " + PfadArg("gimp") + " " + PfadArg(liste), 20000, @l)
  EnTestLauf = @TestLauf()
  ProcedureReturn l\Code
EndProcedure

ProcedureUnit EnAptSkript_prueft_unmittelbar_vorher()
  Datei(T + "/apt", ~"if [ \"$1\" = -s ]; then [ \"$5\" = gimp ] || exit 1; echo 'Remv gimp:amd64 [2.0]'; echo 'Remv gimp-gmic [2.0] [x:amd64 ]'; echo 'Conf anderes [1]'; else echo \"$*\" > '" + T + ~"/echt'; exit 3; fi\n")
  Assert(SkriptLauf("gimp ") = 9, "etwas ginge zusätzlich mit")
  Assert(SkriptLauf("gimp gimp-gmic weiteres ") = 9, "etwas ginge nicht mehr mit")
  Assert(SkriptLauf("") = 9, "leere Liste")
  Assert(FileSize(T + "/echt") = -1, "bis hier nichts entfernt")
  Assert(SkriptLauf("gimp gimp-gmic ") = 3, "gleiche Liste: apt-get wird aufgerufen, sein Ende-Code kommt durch")
  AssertString(Trim(ReplaceString(Inhalt(T + "/echt"), #LF$, "")), EnAptText("gimp", #False), "Argumente beim Entfernen")
EndProcedureUnit

ProcedureUnit EnEntfernen_apt_Code_9_anders()
  Protected p.EnProgramm, NewList erwartet.s()
  p\Name = "GIMP" : p\Pfad = "/usr/share/applications/gimp.desktop" : p\Art = #En_Apt : p\Kennung = "gimp"
  AddElement(erwartet()) : erwartet() = "gimp"
  Antwort(0, "Remv gimp [2.0]" + #LF$) : Antwort(9, "", "")
  AssertString(EnEntfernen(@p, erwartet()), "Es würde jetzt etwas anderes entfernt als eben angezeigt. Bitte noch einmal ansehen.", "während des Kennworts geändert")
EndProcedureUnit

; === (14) Papierkorb-Einträge, an denen sich seit der Suche etwas getan hat, bleiben ====================================
ProcedureUnit EnKorbLeeren_veraendertes_bleibt()
  Protected korb.s, jetzt.q, NewList k.EnKorb(), st.SysStat, i, n.s, f
  CreateDirectory(T + "/trash") : CreateDirectory(T + "/trash/files") : CreateDirectory(T + "/trash/info") : korb = SysEchterPfad(T + "/trash")
  jetzt = ParseDate("%yyyy-%mm-%ddT%hh:%ii:%ss", "2030-06-01T12:00:00")
  For i = 1 To 3
    n = StringField("gewachsen|gefuellt|gleich", i, "|")
    If i = 2 : CreateDirectory(korb + "/files/" + n) : Datei(korb + "/files/" + n + "/a", "A") : Else : Datei(korb + "/files/" + n, "A") : EndIf
    Datei(korb + "/info/" + n + ".trashinfo", "[Trash Info]" + #LF$ + "Path=/x/" + n + #LF$ + "DeletionDate=2030-01-01T00:00:00" + #LF$)
  Next
  EnKorbSuchen(korb, 7, jetzt, "", k()) : Assert(ListSize(k()) = 3)
  f = OpenFile(#PB_Any, korb + "/files/gewachsen") : FileSeek(f, 1) : WriteString(f, "B") : CloseFile(f)      ; gleiche Datei, neuer Inhalt
  Datei(korb + "/files/gefuellt/b", "")                                                                            ; leere Datei dazu: gleiche Größe
  Assert(EnKorbLeeren(korb, 7, jetzt, "", k()) = 1, "nur der unveränderte Eintrag geht")
  Assert(SysInfo(korb + "/files/gewachsen", @st) And SysInfo(korb + "/info/gewachsen.trashinfo", @st), "gewachsene Datei bleibt")
  Assert(SysInfo(korb + "/files/gefuellt/a", @st) And SysInfo(korb + "/files/gefuellt/b", @st), "gefüllter Ordner bleibt vollständig")
  Assert(Not SysInfo(korb + "/files/gleich", @st), "unveränderter Eintrag ist weg")
EndProcedureUnit
