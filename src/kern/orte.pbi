; orte.pbi – Seitenleiste: Laufwerke, Orte, Favoriten · freier Speicher über df (Claude, 20.12.2026)
; Kein Zugriff auf Inhalte von Laufwerken: /Volumes bzw. /proc/mounts werden nur gelistet (Netzlaufwerke können
; hängen). Der freie Speicher (df) läuft im Aufrufer-Thread – darum OrtFreiErmitteln nur aus einem Thread aufrufen.
EnableExplicit
XIncludeFile "pfade.pbi"            ; PfadArg für den df-Aufruf

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS And #PB_Compiler_Processor = #PB_Processor_Arm64
  #ORT_STATFS = #True
  ; struct statfs (macOS arm64, 2168 Bytes): f_bsize uint32 @0, f_blocks uint64 @8, f_bavail uint64 @24
  ImportC ""
    OrtStatfs.l(pfad.p-utf8, *puffer) As "_statfs"
    OrtGetfsstat.l(*puffer, groesse.l, modus.l) As "_getfsstat"
  EndImport
CompilerElse
  #ORT_STATFS = #False
CompilerEndIf

Enumeration OrtGruppe
  #Gruppe_Laufwerke
  #Gruppe_Orte
  #Gruppe_Favoriten
EndEnumeration

Structure Ort
  Name.s
  Pfad.s
  Gruppe.i
  Auswerfbar.i              ; Laufwerk mit Auswurf-Symbol in der Seitenleiste
EndStructure

Procedure OrtHinzu(List o.Ort(), name.s, pfad.s, gruppe.i, nurWennDa.i = #True)
  If nurWennDa And FileSize(pfad) <> -2 : ProcedureReturn : EndIf
  ForEach o()
    If o()\Gruppe = gruppe And (o()\Name = name Or o()\Pfad = pfad) : ProcedureReturn : EndIf
  Next
  LastElement(o())
  AddElement(o())
  o()\Name = name
  o()\Pfad = pfad
  o()\Gruppe = gruppe
EndProcedure

; Gehört das Laufwerk zu denen, die man auswerfen kann? geraet = „/dev/disk8s1“, „//nas/daten“ …, start = Gerät von „/“.
; Nein bei allem, was auf der Startplatte liegt (z. B. „Recovery“) oder was macOS selbst versteckt.
Procedure.i OrtDarfRaus(geraet.s, start.s, versteckt.i)
  Protected g.s = geraet, s.s = start, i
  If versteckt Or geraet = "" Or geraet = start : ProcedureReturn #False : EndIf
  If Not StartsWith(g, "/dev/disk") : ProcedureReturn #True : EndIf          ; Netzlaufwerk
  g = StringField(Mid(g, 10), 1, "s") : s = StringField(Mid(s, 10), 1, "s")  ; „8s1“ → Platte 8
  ProcedureReturn Bool(g <> s)
EndProcedure

; Einhängepunkte, die ein Auswurf-Symbol bekommen. Fragt nur den Kern (MNT_NOWAIT), nie die Laufwerke: hängt nicht.
Procedure OrtAuswerfbare(Map raus.i())
  CompilerIf #ORT_STATFS
    ; struct statfs: f_flags uint32 @64, f_mntonname @88, f_mntfromname @1112
    Protected n = OrtGetfsstat(0, 0, 2), i, *p, start.s
    If n <= 0 : ProcedureReturn : EndIf
    n + 8 : *p = AllocateMemory(n * 2168) : If *p = 0 : ProcedureReturn : EndIf
    n = OrtGetfsstat(*p, n * 2168, 2)
    For i = 0 To n - 1
      If PeekS(*p + i * 2168 + 88, -1, #PB_UTF8) = "/" : start = PeekS(*p + i * 2168 + 1112, -1, #PB_UTF8) : EndIf
    Next
    If StartsWith(start, "/dev/disk")
      For i = 0 To n - 1
        If OrtDarfRaus(PeekS(*p + i * 2168 + 1112, -1, #PB_UTF8), start, PeekL(*p + i * 2168 + 64) & $100000) : raus(PeekS(*p + i * 2168 + 88, -1, #PB_UTF8)) = 1 : EndIf
      Next
    EndIf
    FreeMemory(*p)
  CompilerEndIf
EndProcedure

; Laufwerke. macOS: Einträge in /Volumes (ohne versteckte; „Macintosh HD“ zeigt auf /).
; Linux: Einhängepunkte unter /media, /run/media und /mnt aus /proc/mounts, dazu /.
Procedure OrtLaufwerke(List o.Ort())
  Protected name.s, zeile.s, punkt.s, d
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    d = ExamineDirectory(#PB_Any, "/Volumes/", "*")
    If d
      While NextDirectoryEntry(d)
        name = DirectoryEntryName(d)
        If Left(name, 1) <> "."
          If name = "Macintosh HD"
            OrtHinzu(o(), name, "/", #Gruppe_Laufwerke, #False)
          Else
            OrtHinzu(o(), name, "/Volumes/" + name, #Gruppe_Laufwerke, #False)
          EndIf
        EndIf
      Wend
      FinishDirectory(d)
    EndIf
    SortStructuredList(o(), #PB_Sort_Ascending | #PB_Sort_NoCase, OffsetOf(Ort\Name), TypeOf(Ort\Name))
    ForEach o()
      If o()\Pfad = "/" : MoveElement(o(), #PB_List_First) : Break : EndIf
    Next
    Protected NewMap raus.i()
    OrtAuswerfbare(raus())
    ForEach o() : If o()\Gruppe = #Gruppe_Laufwerke : o()\Auswerfbar = Bool(FindMapElement(raus(), o()\Pfad) <> 0) : EndIf : Next
  CompilerElse
    OrtHinzu(o(), "System", "/", #Gruppe_Laufwerke, #False)
    d = ReadFile(#PB_Any, "/proc/mounts")
    If d
      While Not Eof(d)
        zeile = ReadString(d)
        punkt = StringField(zeile, 2, " ")
        punkt = ReplaceString(punkt, "\040", " ")          ; Leerzeichen sind in /proc/mounts kodiert
        If StartsWith(punkt, "/media/") Or StartsWith(punkt, "/run/media/") Or StartsWith(punkt, "/mnt/")
          OrtHinzu(o(), GetFilePart(punkt), punkt, #Gruppe_Laufwerke, #False)
          If o()\Pfad = punkt : o()\Auswerfbar = Bool(Not StartsWith(punkt, "/mnt/")) : EndIf      ; /mnt hängt der Verwalter fest ein
        EndIf
      Wend
      CloseFile(d)
    EndIf
  CompilerEndIf
EndProcedure

; Schnelle Signatur der aktuell eingehängten Laufwerke (ohne Inhalte der Laufwerke anzufassen → hängt nie bei NAS).
Procedure.s OrtLaufwerkeSignatur()
  Protected NewList namen.s(), name.s, zeile.s, punkt.s, d, sig.s
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    d = ExamineDirectory(#PB_Any, "/Volumes/", "*")
    If d
      While NextDirectoryEntry(d)
        name = DirectoryEntryName(d)
        If Left(name, 1) <> "."
          AddElement(namen()) : namen() = name
        EndIf
      Wend
      FinishDirectory(d)
    EndIf
  CompilerElse
    d = ReadFile(#PB_Any, "/proc/mounts")
    If d
      While Not Eof(d)
        zeile = ReadString(d)
        punkt = ReplaceString(StringField(zeile, 2, " "), "\040", " ")
        If StartsWith(punkt, "/media/") Or StartsWith(punkt, "/run/media/") Or StartsWith(punkt, "/mnt/")
          AddElement(namen()) : namen() = punkt
        EndIf
      Wend
      CloseFile(d)
    EndIf
  CompilerEndIf
  SortList(namen(), #PB_Sort_Ascending | #PB_Sort_NoCase)
  ForEach namen()
    sig + namen() + #LF$
  Next
  ProcedureReturn sig
EndProcedure

; Schöner Anzeigename für Ordner in ~/Library/CloudStorage/ (GoogleDrive-..., OneDrive-..., Dropbox..., Nextcloud...).
Procedure.s OrtCloudName(ordnerName.s)
  Protected rest.s
  If StartsWithNC(ordnerName, "GoogleDrive-")
    rest = Mid(ordnerName, 13)
    If rest <> "" : ProcedureReturn "Google Drive (" + rest + ")" : EndIf
    ProcedureReturn "Google Drive"
  ElseIf StartsWithNC(ordnerName, "OneDrive-")
    rest = Mid(ordnerName, 10)
    If rest <> "" And LCase(rest) <> "personal" : ProcedureReturn "OneDrive (" + rest + ")" : EndIf
    ProcedureReturn "OneDrive"
  ElseIf StartsWithNC(ordnerName, "Dropbox")
    rest = Trim(Mid(ordnerName, 8), "-_ ")
    If rest <> "" : ProcedureReturn "Dropbox (" + rest + ")" : EndIf
    ProcedureReturn "Dropbox"
  ElseIf StartsWithNC(ordnerName, "Nextcloud")
    ProcedureReturn "Nextcloud"
  ElseIf StartsWithNC(ordnerName, "pCloud")
    ProcedureReturn "pCloud"
  ElseIf StartsWithNC(ordnerName, "Box")
    ProcedureReturn "Box"
  EndIf
  ProcedureReturn ordnerName
EndProcedure

; Feste Orte (nur, wenn vorhanden) und alle Cloud-Ordner (macOS ~/Library/CloudStorage/* + Linux-Standardorte).
Procedure OrtStandard(List o.Ort())
  Protected heim.s = GetHomeDirectory(), p.s, name.s, d
  OrtHinzu(o(), "Wurzelverzeichnis", "/", #Gruppe_Orte)            ; Mike 22.12.2026
  OrtHinzu(o(), "Persönlicher Ordner", heim, #Gruppe_Orte)
  OrtHinzu(o(), "Dokumente", GetUserDirectory(#PB_Directory_Documents), #Gruppe_Orte)
  OrtHinzu(o(), "Bilder", GetUserDirectory(#PB_Directory_Pictures), #Gruppe_Orte)
  OrtHinzu(o(), "Musik", GetUserDirectory(#PB_Directory_Musics), #Gruppe_Orte)
  OrtHinzu(o(), "Videos", GetUserDirectory(#PB_Directory_Videos), #Gruppe_Orte)
  OrtHinzu(o(), "Schreibtisch", GetUserDirectory(#PB_Directory_Desktop), #Gruppe_Orte)
  OrtHinzu(o(), "Downloads", GetUserDirectory(#PB_Directory_Downloads), #Gruppe_Orte)
  OrtHinzu(o(), "Sync (Syncthing)", heim + "Sync/", #Gruppe_Orte)
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    OrtHinzu(o(), "iCloud Drive", heim + "Library/Mobile Documents/com~apple~CloudDocs/", #Gruppe_Orte)
    ; Alle FileProvider-Cloud-Ordner unter ~/Library/CloudStorage/* (Dropbox, Google Drive, OneDrive, Nextcloud, pCloud …)
    d = ExamineDirectory(#PB_Any, heim + "Library/CloudStorage/", "*")
    If d
      Protected NewList clouds.s()
      While NextDirectoryEntry(d)
        name = DirectoryEntryName(d)
        If Left(name, 1) <> "." And DirectoryEntryType(d) = #PB_DirectoryEntry_Directory
          AddElement(clouds()) : clouds() = name
        EndIf
      Wend
      FinishDirectory(d)
      SortList(clouds(), #PB_Sort_Ascending | #PB_Sort_NoCase)
      ForEach clouds()
        OrtHinzu(o(), OrtCloudName(clouds()), heim + "Library/CloudStorage/" + clouds() + "/", #Gruppe_Orte)
      Next
    EndIf
  CompilerElse
    OrtHinzu(o(), "Nextcloud", heim + "Nextcloud/", #Gruppe_Orte)
    OrtHinzu(o(), "pCloud", heim + "pCloudDrive/", #Gruppe_Orte)
    OrtHinzu(o(), "OneDrive", heim + "OneDrive/", #Gruppe_Orte)
    OrtHinzu(o(), "Google Drive", heim + "Google Drive/", #Gruppe_Orte)
  CompilerEndIf
  OrtHinzu(o(), "Dropbox", heim + "Dropbox/", #Gruppe_Orte)
EndProcedure

; Wirft ein externes Laufwerk / DMG / Netzlaufwerk aus (blockiert bis fertig – im Hintergrund-Thread aufrufen).
Procedure.i OrtAuswerfen(pfad.s, *fehler.String)
  Protected p, ausgabe.s, err.s, ok = #False
  *fehler\s = ""
  If PfadNormal(pfad) = "/" Or pfad = ""
    *fehler\s = "Das Startlaufwerk kann nicht ausgeworfen werden."
    ProcedureReturn #False
  EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    p = RunProgram("/usr/sbin/diskutil", "eject " + PfadArg(pfad), "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Error | #PB_Program_Hide)
  CompilerElse
    p = RunProgram("/bin/umount", PfadArg(pfad), "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Error | #PB_Program_Hide)
  CompilerEndIf
  If p = 0
    *fehler\s = "Auswerfen-Befehl konnte nicht gestartet werden."
    ProcedureReturn #False
  EndIf
  While ProgramRunning(p) Or AvailableProgramOutput(p)
    If AvailableProgramOutput(p)
      ausgabe + ReadProgramString(p) + #LF$
    Else
      err = ReadProgramError(p)
      If err <> "" : *fehler\s + err + " " : Else : Delay(10) : EndIf
    EndIf
  Wend
  While #True
    err = ReadProgramError(p)
    If err = "" : Break : EndIf
    *fehler\s + err + " "
  Wend
  ok = Bool(ProgramExitCode(p) = 0)
  CloseProgram(p)
  *fehler\s = Trim(*fehler\s)
  If Not ok And *fehler\s = "" : *fehler\s = Trim(ausgabe) : EndIf
  ProcedureReturn ok
EndProcedure

; Wertet die Ausgabe von `df -Pk <pfad>` aus (Kopfzeile + eine Datenzeile). Dateisystem- und Einhängenamen dürfen
; Leerzeichen enthalten: maßgeblich ist das Feld mit „%“, davor stehen Gesamt, Belegt, Verfügbar (1-KiB-Blöcke).
Procedure.i OrtDfAuswerten(ausgabe.s, *frei.Quad, *gesamt.Quad)
  Protected zeile.s, i, n, feld.s, prozentFeld = 0
  Protected NewList felder.s()
  zeile = Trim(StringField(ausgabe, 2, #LF$))
  If zeile = "" : ProcedureReturn #False : EndIf
  n = CountString(zeile, " ") + 1
  For i = 1 To n
    feld = StringField(zeile, i, " ")
    If feld <> ""
      AddElement(felder()) : felder() = feld
      If Right(feld, 1) = "%" And prozentFeld = 0 : prozentFeld = ListSize(felder()) : EndIf
    EndIf
  Next
  If prozentFeld < 4 : ProcedureReturn #False : EndIf
  SelectElement(felder(), prozentFeld - 2)
  If Not IsInteger(felder()) : ProcedureReturn #False : EndIf
  *frei\q = Val(felder()) * 1024
  SelectElement(felder(), prozentFeld - 4)
  If Not IsInteger(felder()) : ProcedureReturn #False : EndIf
  *gesamt\q = Val(felder()) * 1024
  ProcedureReturn #True
EndProcedure

; Freier Speicher über den Systemaufruf statfs: gleiche Werte wie df, aber ohne ein Programm zu starten
; (gemessen 22.12.2026: 0,0005 ms statt 10 ms). Kann bei hängenden Netzlaufwerken blockieren wie df.
Procedure.i OrtFreiSystem(pfad.s, *frei.Quad, *gesamt.Quad)
  Protected ok = #False
  CompilerIf #ORT_STATFS
    Protected *p = AllocateMemory(4096), block.q
    If *p
      If OrtStatfs(pfad, *p) = 0
        block = PeekL(*p) & $FFFFFFFF
        *gesamt\q = PeekQ(*p + 8) * block
        *frei\q = PeekQ(*p + 24) * block
        ok = Bool(block > 0)
      EndIf
      FreeMemory(*p)
    EndIf
  CompilerEndIf
  ProcedureReturn ok
EndProcedure

; Ermittelt den freien Speicher für pfad (kann blockieren – nur aus einem Thread aufrufen).
Procedure.i OrtFreiErmitteln(pfad.s, *frei.Quad, *gesamt.Quad)
  Protected p, ausgabe.s, ok = #False
  CompilerIf #ORT_STATFS
    ProcedureReturn OrtFreiSystem(pfad, *frei, *gesamt)
  CompilerEndIf
  p = RunProgram("/bin/df", "-Pk " + PfadArg(pfad), "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Error | #PB_Program_Hide)
  If p = 0 : ProcedureReturn #False : EndIf
  While ProgramRunning(p) Or AvailableProgramOutput(p)
    If AvailableProgramOutput(p)
      ausgabe + ReadProgramString(p) + #LF$
    ElseIf ReadProgramError(p) <> ""
      ; Fehlermeldung von df (z. B. Ordner fehlt) verwerfen
    Else
      Delay(5)
    EndIf
  Wend
  If ProgramExitCode(p) = 0
    ok = OrtDfAuswerten(ausgabe, *frei, *gesamt)
  EndIf
  CloseProgram(p)
  ProcedureReturn ok
EndProcedure
