; entfernen.pbi – Kern des Optimierers: Programme deinstallieren, Papierkorb, Systemaktualisierungen (Claude, 23.12.2026; ohne Oberfläche)
; Entfernt wird immer nur das Programm selbst, seine Einstellungen und Daten bleiben (Mike, 23.12.2026). Linux: Vor jedem Entfernen läuft
; ein Probelauf der Paketverwaltung; geht etwas Wichtiges mit, wird abgelehnt. Namen kommen nie ungeprüft in einen Befehl.
; Braucht aufraeumen.pbi, pfade.pbi, posix.pbi.
EnableExplicit

Enumeration EnArt
  #En_App                   ; macOS: Programmpaket
  #En_Apt
  #En_Flatpak
  #En_Snap
EndEnumeration

Structure EnProgramm
  Name.s
  Pfad.s                    ; .app oder .desktop
  Art.i
  Kennung.s                 ; Bundle-ID, Paketname, Flatpak-ID, Snap-Name
  Wo.s                      ; Flatpak: "system" oder "user"
  Groesse.q                 ; -1 = noch nicht gezählt
  Ino.q
  Dev.q
  Fremd.i                   ; gehört nicht dem Benutzer (macOS: der Finder fragt nach dem Kennwort)
  Sperre.s                  ; "" = lässt sich entfernen, sonst der Grund
EndStructure

Structure EnLauf
  Code.i                    ; Ende-Code, -1 = nicht gestartet, -2 = abgebrochen
  Aus.s
  Fehler.s
EndStructure
Prototype EnLaufProto(programm.s, args.s, *l.EnLauf)
Global EnTestLauf.EnLaufProto                                  ; Tests: Ersatz für echte Befehle

; Startet einen Befehl und wartet. maxMs 0 = ohne Grenze und nicht abbrechbar (Kennwortfenster, Entfernen). Nur aus einem Thread rufen.
Procedure.i EnLaufen(programm.s, args.s, maxMs.i, *l.EnLauf)
  Protected p, z.s, ruhe, ende.q = ElapsedMilliseconds() + maxMs
  *l\Aus = "" : *l\Fehler = "" : *l\Code = -1
  If EnTestLauf : EnTestLauf(programm, args, *l) : ProcedureReturn *l\Code : EndIf
  p = RunProgram(programm, args, "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Error | #PB_Program_Hide | #PB_Program_UTF8)
  If p = 0 : *l\Fehler = "ließ sich nicht starten" : ProcedureReturn -1 : EndIf
  Repeat
    ruhe = #True
    While AvailableProgramOutput(p)
      z = ReadProgramString(p, #PB_UTF8) : ruhe = #False
      If Len(*l\Aus) < 400000 : *l\Aus + z + #LF$ : EndIf
    Wend
    z = ReadProgramError(p, #PB_UTF8) : If z <> "" : ruhe = #False : If Len(*l\Fehler) < 4000 : *l\Fehler + z + #LF$ : EndIf : EndIf
    If maxMs And (ElapsedMilliseconds() > ende Or ArHalt) : KillProgram(p) : CloseProgram(p) : *l\Code = -2 : *l\Fehler = "hat nicht rechtzeitig geantwortet" : ProcedureReturn -2 : EndIf
    If ruhe
      If Not ProgramRunning(p) And AvailableProgramOutput(p) = 0 : Break : EndIf
      Delay(10)
    EndIf
  ForEver
  *l\Code = ProgramExitCode(p) : CloseProgram(p)
  ProcedureReturn *l\Code
EndProcedure

; --- Namen und Sperren ---------------------------------------------------------------------------------------------------------
; Paketname, Flatpak-ID oder Snap-Name: nur Buchstaben, Ziffern und . + - _ :, beginnt nie mit einem Strich
Procedure.i EnNameGut(name.s)
  Protected i
  If name = "" Or Len(name) > 200 Or FindString("abcdefghijklmnopqrstuvwxyz0123456789", LCase(Left(name, 1))) = 0 : ProcedureReturn #False : EndIf
  For i = 1 To Len(name)
    If FindString("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.+-_:", Mid(name, i, 1)) = 0 : ProcedureReturn #False : EndIf
  Next
  ProcedureReturn #True
EndProcedure

DataSection
  ; Ohne diese Pakete startet der Rechner, die Anmeldung, der Desktop oder das Netz nicht mehr. Stern = beginnt so.
  EnWichtig:
  Data.s "apt", "bash", "dpkg", "coreutils", "sudo", "libc6", "libc-bin", "init", "login", "passwd", "util-linux", "mount", "udev", "dbus", "policykit-1", "polkitd", "pkexec"
  Data.s "systemd*", "linux-image*", "linux-generic*", "linux-modules*", "linux-base", "grub*", "shim-signed", "initramfs-tools*", "network-manager", "netplan.io", "wpasupplicant", "iwd"
  Data.s "gnome-shell", "gnome-session*", "gnome-settings-daemon", "gnome-control-center", "mutter*", "gdm3", "lightdm", "sddm", "nautilus", "nemo", "xorg", "xserver-xorg", "xserver-xorg-core", "xwayland", "xdg-desktop-portal*"
  Data.s "zorin-os-*", "ubuntu-desktop*", "ubuntu-minimal", "ubuntu-standard", "ubuntu-session", "kde-plasma-desktop", "plasma-desktop", "plasma-workspace", "cinnamon", "mint-meta*", "xfce4-session", "mate-session-manager", "debian-*", "task-*"
  Data.s "pipewire*", "pulseaudio", "wireplumber", "cups", "bluez", "gvfs", "gvfs-daemons", "libgtk-3-0*", "libwebkit2gtk*", "snapd", "flatpak", "python3", "python3-minimal", "perl-base", "ca-certificates", ""
EndDataSection

Procedure.i EnIstWichtig(paket.s)
  Protected t.s
  paket = LCase(StringField(paket, 1, ":"))
  Restore EnWichtig
  Repeat
    Read.s t
    If t = "" : ProcedureReturn #False : EndIf
    If t = paket Or (Right(t, 1) = "*" And Left(paket, Len(t) - 1) = Left(t, Len(t) - 1)) : ProcedureReturn #True : EndIf
  ForEver
EndProcedure

#En_MaxPakete = 15
; Wertet „apt-get -s remove“ aus. weg() = alles, was entfernt würde. Rückgabe "" = in Ordnung, sonst der Grund für das Nein
Procedure.s EnProbelauf(text.s, paket.s, List weg.s())
  Protected i, z.s, t.s, dabei, n = CountString(text, #LF$) + 1
  ClearList(weg()) : paket = StringField(paket, 1, ":")
  For i = 1 To n
    z = Trim(StringField(text, i, #LF$))
    If FindString(z, "essential packages") Or FindString(z, "WARNING:") : ProcedureReturn "Das würde das System beschädigen." : EndIf
    If Left(z, 5) = "Inst " Or Left(z, 5) = "Conf " : ProcedureReturn "Die Paketverwaltung würde dafür etwas anderes installieren." : EndIf
    If Left(z, 5) <> "Remv " And Left(z, 5) <> "Purg " : Continue : EndIf
    t = StringField(StringField(z, 2, " "), 1, ":")
    If Not EnNameGut(t) : ProcedureReturn "Die Antwort der Paketverwaltung ist nicht lesbar." : EndIf
    AddElement(weg()) : weg() = t : If t = paket : dabei = #True : EndIf
  Next
  If ListSize(weg()) = 0 Or Not dabei : ProcedureReturn "Das Paket ist nicht installiert." : EndIf
  ForEach weg() : If EnIstWichtig(weg()) : ProcedureReturn "„" + weg() + "“ ginge mit, und das braucht dein System." : EndIf : Next
  If ListSize(weg()) > #En_MaxPakete : ProcedureReturn "Es würden " + Str(ListSize(weg())) + " Pakete mitgehen. Das machst du besser in der Softwareverwaltung." : EndIf
  SortList(weg(), #PB_Sort_Ascending)
  ProcedureReturn ""
EndProcedure

Procedure.s EnAptText(paket.s, probe.i)                       ; Argumente für apt-get
  ProcedureReturn IIfS(probe, "-s ", "-y -o DPkg::Lock::Timeout=30 ") + "remove --no-auto-remove -- " + paket
EndProcedure

; Läuft nach dem Kennwort: Das Fenster dafür kann lange offen stehen, darum wird unmittelbar vor dem Entfernen noch einmal geprüft, ob
; genau die angezeigte Liste ginge. $1 = Paket, $2 = Liste, jeder Name mit Leerzeichen dahinter. Ende-Code 9 = inzwischen anders
Procedure.s EnAptSkript()
  ProcedureReturn ~"export LC_ALL=C; x=$(/usr/bin/apt-get " + EnAptText(~"\"$1\"", #True) + ~" | sed -nE 's/^(Remv|Purg) ([^ :]*).*/\\2/p' | sort | tr '\\n' ' '); " +
                   ~"[ \"$x\" = \"$2\" ] || exit 9; exec /usr/bin/apt-get " + EnAptText(~"\"$1\"", #False)
EndProcedure

; --- Probelauf und Entfernen, im Thread -------------------------------------------------------------------------------------------
Procedure.s EnPruefen(*p.EnProgramm, List weg.s())             ; "" = geht, weg() = was mitgeht (nur apt)
  Protected l.EnLauf, st.SysStat
  ClearList(weg())
  If *p\Sperre <> "" : ProcedureReturn *p\Sperre : EndIf
  Select *p\Art
    Case #En_App
      If LCase(Right(*p\Pfad, 4)) <> ".app" Or Not SysInfo(*p\Pfad, @st) Or SysTyp(@st) <> #SYS_S_IFDIR Or st\Ino <> *p\Ino : ProcedureReturn "Das Programm hat sich inzwischen geändert." : EndIf
      AddElement(weg()) : weg() = *p\Pfad
    Case #En_Apt
      If Not EnNameGut(*p\Kennung) : ProcedureReturn "Der Paketname ist ungewöhnlich." : EndIf
      EnLaufen("/usr/bin/env", "LC_ALL=C /usr/bin/apt-get " + EnAptText(*p\Kennung, #True), 60000, @l)
      If l\Code : ProcedureReturn "Die Paketverwaltung sagt nein: " + Trim(StringField(l\Fehler, 1, #LF$)) : EndIf
      ProcedureReturn EnProbelauf(l\Aus, *p\Kennung, weg())
    Default
      If Not EnNameGut(*p\Kennung) : ProcedureReturn "Der Name ist ungewöhnlich." : EndIf
      AddElement(weg()) : weg() = *p\Kennung
  EndSelect
  ProcedureReturn ""
EndProcedure

; erwartet() = was dem Benutzer gezeigt wurde. Rückgabe "" = entfernt, "-" = vom Benutzer abgebrochen, sonst der Grund
Procedure.s EnEntfernen(*p.EnProgramm, List erwartet.s())
  Protected NewList weg.s(), l.EnLauf, grund.s = EnPruefen(*p, weg()), gleich, st.SysStat
  If grund <> "" : ProcedureReturn grund : EndIf
  gleich = Bool(ListSize(weg()) = ListSize(erwartet()))
  If gleich : ResetList(erwartet()) : ForEach weg() : NextElement(erwartet()) : If weg() <> erwartet() : gleich = #False : Break : EndIf : Next : EndIf
  If Not gleich : ProcedureReturn "Es würde jetzt etwas anderes entfernt als eben angezeigt. Bitte noch einmal ansehen." : EndIf
  Select *p\Art
    Case #En_App
      If Not *p\Fremd
        If ArTestKorb : ArTestKorb(*p\Pfad) : Else : SysInDenPapierkorb(*p\Pfad) : EndIf
        If Not SysInfo(*p\Pfad, @st) : ProcedureReturn "" : EndIf
      EndIf
      EnLaufen("/usr/bin/osascript", "-e " + PfadArg("on run argv") + " -e " + PfadArg(~"tell application \"Finder\" to delete (POSIX file (item 1 of argv) as alias)") + " -e " + PfadArg("end run") + " " + PfadArg(*p\Pfad), 0, @l)
      If Not SysInfo(*p\Pfad, @st) : ProcedureReturn "" : EndIf
      If FindString(l\Fehler, "-1743") : ProcedureReturn "macOS erlaubt SimpliNC PB nicht, den Finder darum zu bitten. Ändern: Systemeinstellungen → Datenschutz → Automation." : EndIf
      ProcedureReturn "-"
    Case #En_Apt
      grund = "" : ForEach weg() : grund + weg() + " " : Next
      EnLaufen("/usr/bin/pkexec", "/bin/sh -c " + PfadArg(EnAptSkript()) + " sh " + PfadArg(*p\Kennung) + " " + PfadArg(grund), 0, @l)
      If l\Code = 126 Or l\Code = 127 : ProcedureReturn "-" : EndIf           ; Kennwortfenster geschlossen
      If l\Code = 9 : ProcedureReturn "Es würde jetzt etwas anderes entfernt als eben angezeigt. Bitte noch einmal ansehen." : EndIf
    Case #En_Flatpak
      EnLaufen("/usr/bin/flatpak", "uninstall --noninteractive --app " + IIfS(Bool(*p\Wo = "user"), "--user ", "--system ") + *p\Kennung, 0, @l)      ; ohne --delete-data
    Case #En_Snap
      EnLaufen("/usr/bin/pkexec", "/usr/bin/snap remove " + *p\Kennung, 0, @l)
      If l\Code = 126 Or l\Code = 127 : ProcedureReturn "-" : EndIf
  EndSelect
  If l\Code : ProcedureReturn "Das ging schief: " + Trim(StringField(IIfS(Bool(Trim(l\Fehler) <> ""), l\Fehler, l\Aus), 1, #LF$)) : EndIf
  ProcedureReturn ""
EndProcedure

; --- Programmliste, im Thread -----------------------------------------------------------------------------------------------------
Procedure EnAppsLesen(List p.EnProgramm(), wurzel.s, uid.q, eigene.s, tiefe.i = 0)
  Protected d, n.s, voll.s, st.SysStat, dict, id, NewList unter.s()
  wurzel = PfadNormal(wurzel) : d = ExamineDirectory(#PB_Any, wurzel, "*") : If d = 0 : ProcedureReturn : EndIf
  While NextDirectoryEntry(d)
    n = DirectoryEntryName(d) : If Left(n, 1) = "." : Continue : EndIf
    voll = wurzel + "/" + n
    If Not SysInfo(voll, @st) Or SysTyp(@st) <> #SYS_S_IFDIR : Continue : EndIf           ; Links nie
    If LCase(Right(n, 4)) <> ".app" : If tiefe < 1 : AddElement(unter()) : unter() = voll : EndIf : Continue : EndIf
    AddElement(p()) : p()\Name = Left(n, Len(n) - 4) : p()\Pfad = voll : p()\Art = #En_App : p()\Groesse = -1 : p()\Ino = st\Ino : p()\Dev = st\Dev
    p()\Fremd = Bool(st\Uid & $FFFFFFFF <> uid & $FFFFFFFF)
    CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
      Protected pool = CocoaMessage(0, 0, "NSAutoreleasePool new"), plist.s = voll + "/Contents/Info.plist"
      dict = CocoaMessage(0, 0, "NSDictionary dictionaryWithContentsOfFile:$", @plist)
      If dict : id = CocoaMessage(0, dict, "objectForKey:$", @"CFBundleIdentifier") : If id : p()\Kennung = PeekS(CocoaMessage(0, CocoaMessage(0, id, "description"), "UTF8String"), -1, #PB_UTF8) : EndIf : EndIf
      CocoaMessage(0, pool, "drain")
    CompilerEndIf
    ; Ausnahmen: geladene macOS-Installationsprogramme und Web-Apps, die der Benutzer in Safari angelegt hat
    If LCase(Left(p()\Kennung, 10)) = "com.apple." And FindString(LCase(p()\Kennung), "installassistant") = 0 And Left(LCase(p()\Kennung), 24) <> "com.apple.safari.webapp." : p()\Sperre = "Gehört zu macOS."
    ElseIf (eigene <> "" And LCase(p()\Kennung) = LCase(eigene)) Or FindString(LCase(n), "simplinc") : p()\Sperre = "Das ist dieses Programm." : EndIf
  Wend
  FinishDirectory(d)
  ForEach unter() : EnAppsLesen(p(), unter(), uid, eigene, tiefe + 1) : Next
EndProcedure

; „paket: /usr/share/applications/x.desktop“ und „paket\tKB“ zuordnen (Ausgaben von dpkg-query)
Procedure EnAptZuordnen(List p.EnProgramm(), besitz.s, groessen.s)
  Protected i, z.s, a, NewMap paket.s(), NewMap kb.q()
  For i = 1 To CountString(besitz, #LF$) + 1
    z = StringField(besitz, i, #LF$) : a = FindString(z, ": /") : If a : paket(Mid(z, a + 2)) = StringField(StringField(Left(z, a - 1), 1, ","), 1, ":") : EndIf
  Next
  For i = 1 To CountString(groessen, #LF$) + 1 : z = StringField(groessen, i, #LF$) : If z <> "" : kb(StringField(z, 1, #TAB$)) = Val(StringField(z, 2, #TAB$)) : EndIf : Next
  ForEach p()
    If p()\Art <> #En_Apt : Continue : EndIf
    If Not FindMapElement(paket(), p()\Pfad) : DeleteElement(p()) : Continue : EndIf           ; von Hand angelegt: gehört keinem Paket
    p()\Kennung = paket() : p()\Groesse = -1 : If FindMapElement(kb(), p()\Kennung) : p()\Groesse = kb() * 1024 : EndIf
    If EnIstWichtig(p()\Kennung) : p()\Sperre = "Braucht dein System." : EndIf
  Next
EndProcedure

Procedure EnFlatpaks(List p.EnProgramm(), text.s)              ; „id\tName\tGröße\tsystem“
  Protected i, z.s, g.s
  For i = 1 To CountString(text, #LF$) + 1
    z = StringField(text, i, #LF$) : If Not EnNameGut(StringField(z, 1, #TAB$)) Or CountString(z, #TAB$) < 3 : Continue : EndIf
    AddElement(p()) : p()\Art = #En_Flatpak : p()\Kennung = StringField(z, 1, #TAB$) : p()\Name = StringField(z, 2, #TAB$) : p()\Wo = StringField(z, 4, #TAB$)
    g = ReplaceString(StringField(z, 3, #TAB$), ",", ".") : p()\Groesse = Int(ValD(g) * IIfI(Bool(FindString(g, "GB")), 1000000000, IIfI(Bool(FindString(g, "MB")), 1000000, 1000)))
  Next
EndProcedure

Procedure EnSnaps(List p.EnProgramm(), text.s)                 ; „Name  Version  Rev …“, erste Zeile ist die Überschrift
  Protected i, n.s
  For i = 2 To CountString(text, #LF$) + 1
    n = StringField(StringField(text, i, #LF$), 1, " ")
    If Not EnNameGut(n) : Continue : EndIf
    AddElement(p()) : p()\Art = #En_Snap : p()\Kennung = n : p()\Name = n : p()\Groesse = -1
    If n = "snapd" Or n = "bare" Or Left(n, 4) = "core" Or Left(n, 6) = "gnome-" Or n = "gtk-common-themes" : p()\Sperre = "Brauchen andere Snaps." : EndIf
  Next
EndProcedure

; --- Papierkorb (nur Linux lesbar): endgültig, darum eigene Rückfrage --------------------------------------------------------------
Procedure.q EnLoeschDatum(info.s)                              ; Ortszeit aus der .trashinfo, 0 = nicht lesbar
  Protected f, z.s, d.q
  f = ReadFile(#PB_Any, info, #PB_UTF8 | #PB_File_SharedRead) : If f = 0 : ProcedureReturn 0 : EndIf
  While Not Eof(f)
    z = Trim(ReadString(f, #PB_UTF8))
    If Left(z, 13) = "DeletionDate=" : d = ParseDate("%yyyy-%mm-%ddT%hh:%ii:%ss", Mid(z, 14, 19)) : Break : EndIf
  Wend
  CloseFile(f)
  ProcedureReturn IIfI(Bool(d > 0), d, 0)
EndProcedure

Procedure.i EnMountDarin(mounts.s, pfad.s)                     ; mounts = Inhalt von /proc/self/mountinfo; das 5. Feld ist der Ort
  Protected i, m.s
  For i = 1 To CountString(mounts, #LF$) + 1
    m = StringField(StringField(mounts, i, #LF$), 5, " ") : m = ReplaceString(ReplaceString(ReplaceString(m, "\040", " "), "\011", #TAB$), "\134", "\")
    If m = pfad Or Left(m, Len(pfad) + 1) = pfad + "/" : ProcedureReturn #True : EndIf
  Next
  ProcedureReturn #False
EndProcedure

Structure EnMass            ; womit sich erkennen lässt, ob sich seit der Suche etwas getan hat
  Groesse.q
  Anzahl.i
  Neueste.q
EndStructure
Procedure.i EnBaumGut(pfad.s, dev.q, *m.EnMass)                ; alles auf demselben Laufwerk? Misst dabei
  Protected st.SysStat, d, NewList n.s()
  If Not SysInfo(pfad, @st) Or st\Dev & $FFFFFFFF <> dev & $FFFFFFFF : ProcedureReturn #False : EndIf
  *m\Anzahl + 1 : *m\Neueste = MaxI(*m\Neueste, MaxI(st\MSek, st\CSek))
  If SysTyp(@st) <> #SYS_S_IFDIR : *m\Groesse + st\Groesse : ProcedureReturn #True : EndIf
  d = ExamineDirectory(#PB_Any, pfad, "*") : If d = 0 : ProcedureReturn #False : EndIf
  While NextDirectoryEntry(d) : If DirectoryEntryName(d) <> "." And DirectoryEntryName(d) <> ".." : AddElement(n()) : n() = DirectoryEntryName(d) : EndIf : Wend
  FinishDirectory(d)
  ForEach n() : If Not EnBaumGut(pfad + "/" + n(), dev, *m) : ProcedureReturn #False : EndIf : Next
  ProcedureReturn #True
EndProcedure
Procedure.i EnBaumWeg(pfad.s, dev.q)
  Protected st.SysStat, d, NewList n.s()
  If Not SysInfo(pfad, @st) Or st\Dev & $FFFFFFFF <> dev & $FFFFFFFF : ProcedureReturn #False : EndIf
  If SysTyp(@st) <> #SYS_S_IFDIR : ProcedureReturn Bool(SysUnlink(pfad) = 0) : EndIf
  d = ExamineDirectory(#PB_Any, pfad, "*") : If d = 0 : ProcedureReturn #False : EndIf
  While NextDirectoryEntry(d) : If DirectoryEntryName(d) <> "." And DirectoryEntryName(d) <> ".." : AddElement(n()) : n() = DirectoryEntryName(d) : EndIf : Wend
  FinishDirectory(d)
  ForEach n() : If ArHalt Or Not EnBaumWeg(pfad + "/" + n(), dev) : ProcedureReturn #False : EndIf : Next
  ProcedureReturn Bool(SysRmdir(pfad) = 0)
EndProcedure

Structure EnKorb
  Name.s                    ; Name in files/, zugleich Name der .trashinfo
  Ino.q
  Groesse.q
  Anzahl.i
  Neueste.q
EndStructure
; korb = ~/.local/share/Trash. Nur, was länger als tage darin liegt und sich vollständig prüfen lässt
Procedure EnKorbSuchen(korb.s, tage.i, jetzt.q, mounts.s, List k.EnKorb())
  Protected d, n.s, dat.q, st.SysStat, ks.SysStat, b.EnMass
  ClearList(k())
  If korb = "" Or SysEchterPfad(korb + "/files") <> korb + "/files" Or Not SysInfo(korb + "/files", @ks) : ProcedureReturn : EndIf
  d = ExamineDirectory(#PB_Any, korb + "/info", "*.trashinfo") : If d = 0 : ProcedureReturn : EndIf
  While NextDirectoryEntry(d)
    If ArHalt : Break : EndIf
    n = DirectoryEntryName(d) : dat = EnLoeschDatum(korb + "/info/" + n) : n = Left(n, Len(n) - 10)
    If n = "" Or n = "." Or n = ".." Or dat = 0 Or dat > jetzt - tage * 86400 Or Not SysInfo(korb + "/files/" + n, @st) : Continue : EndIf
    ClearStructure(@b, EnMass) : If EnMountDarin(mounts, korb + "/files/" + n) Or Not EnBaumGut(korb + "/files/" + n, ks\Dev, @b) : Continue : EndIf
    AddElement(k()) : k()\Name = n : k()\Ino = st\Ino : k()\Groesse = b\Groesse : k()\Anzahl = b\Anzahl : k()\Neueste = b\Neueste
  Wend
  FinishDirectory(d)
EndProcedure
Procedure.i EnKorbLeeren(korb.s, tage.i, jetzt.q, mounts.s, List k.EnKorb())      ; Rückgabe: Anzahl gelöscht
  Protected st.SysStat, n, p.s, b.EnMass
  If SysEchterPfad(korb + "/files") <> korb + "/files" : ProcedureReturn 0 : EndIf
  ForEach k()
    p = korb + "/files/" + k()\Name
    If ArHalt : Break : EndIf
    ClearStructure(@b, EnMass)
    If FindString(k()\Name, "/") Or Not SysInfo(p, @st) Or st\Ino <> k()\Ino Or EnMountDarin(mounts, p) Or Not EnBaumGut(p, st\Dev, @b) : Continue : EndIf
    If EnLoeschDatum(korb + "/info/" + k()\Name + ".trashinfo") = 0 Or EnLoeschDatum(korb + "/info/" + k()\Name + ".trashinfo") > jetzt - tage * 86400 : Continue : EndIf
    If b\Groesse <> k()\Groesse Or b\Anzahl <> k()\Anzahl Or b\Neueste <> k()\Neueste : Continue : EndIf      ; seit der Anzeige verändert
    If EnBaumWeg(p, st\Dev) : SysUnlink(korb + "/info/" + k()\Name + ".trashinfo") : n + 1 : EndIf
  Next
  ProcedureReturn n
EndProcedure

; --- Systemaktualisierungen, Linux ----------------------------------------------------------------------------------------------------
Procedure.q EnSumme(ordner.s, muster.s, vor.q, *anzahl.Integer)       ; Größe passender Dateien direkt in ordner, deren Änderung vor „vor“ liegt (0 = alle)
  Protected d = ExamineDirectory(#PB_Any, ordner, muster), s.q, st.SysStat
  If d = 0 : ProcedureReturn 0 : EndIf
  While NextDirectoryEntry(d)
    If SysInfo(ordner + "/" + DirectoryEntryName(d), @st) And SysTyp(@st) = #SYS_S_IFREG And (vor = 0 Or st\MSek < vor) : s + st\Groesse : *anzahl\i + 1 : EndIf
  Wend
  FinishDirectory(d) : ProcedureReturn s
EndProcedure
; Fester Text, eingesetzt wird nur eine Zahl
Procedure.s EnSystemBefehl(pakete.i, protokoll.i, tage.i)
  Protected t.s
  tage = ClampI(tage, 7, 365)
  If pakete : t = "/usr/bin/apt-get clean" : EndIf
  If protokoll : t + IIfS(Bool(t <> ""), "; ", "") + "/usr/bin/journalctl --vacuum-time=" + Str(tage) + "d" : EndIf
  ProcedureReturn t
EndProcedure
