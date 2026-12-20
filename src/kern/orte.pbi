; orte.pbi – Seitenleiste: Laufwerke, Orte, Favoriten · freier Speicher über df (Claude, 20.12.2026)
; Kein Zugriff auf Inhalte von Laufwerken: /Volumes bzw. /proc/mounts werden nur gelistet (Netzlaufwerke können
; hängen). Der freie Speicher (df) läuft im Aufrufer-Thread – darum OrtFreiErmitteln nur aus einem Thread aufrufen.
EnableExplicit
XIncludeFile "pfade.pbi"            ; PfadArg für den df-Aufruf

Enumeration OrtGruppe
  #Gruppe_Laufwerke
  #Gruppe_Orte
  #Gruppe_Favoriten
EndEnumeration

Structure Ort
  Name.s
  Pfad.s
  Gruppe.i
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

; Laufwerke. macOS: Einträge in /Volumes (ohne versteckte; „Macintosh HD“ zeigt auf /).
; Linux: Einhängepunkte unter /media, /run/media und /mnt aus /proc/mounts, dazu /.
Procedure OrtLaufwerke(List o.Ort())
  Protected name.s, zeile.s, punkt.s
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    If ExamineDirectory(0, "/Volumes/", "*")
      While NextDirectoryEntry(0)
        name = DirectoryEntryName(0)
        If Left(name, 1) <> "."
          If name = "Macintosh HD"
            OrtHinzu(o(), name, "/", #Gruppe_Laufwerke, #False)
          Else
            OrtHinzu(o(), name, "/Volumes/" + name, #Gruppe_Laufwerke, #False)
          EndIf
        EndIf
      Wend
      FinishDirectory(0)
    EndIf
    SortStructuredList(o(), #PB_Sort_Ascending | #PB_Sort_NoCase, OffsetOf(Ort\Name), TypeOf(Ort\Name))
    ForEach o()
      If o()\Pfad = "/" : MoveElement(o(), #PB_List_First) : Break : EndIf
    Next
  CompilerElse
    OrtHinzu(o(), "System", "/", #Gruppe_Laufwerke, #False)
    If ReadFile(0, "/proc/mounts")
      While Not Eof(0)
        zeile = ReadString(0)
        punkt = StringField(zeile, 2, " ")
        punkt = ReplaceString(punkt, "\040", " ")          ; Leerzeichen sind in /proc/mounts kodiert
        If StartsWith(punkt, "/media/") Or StartsWith(punkt, "/run/media/") Or StartsWith(punkt, "/mnt/")
          OrtHinzu(o(), GetFilePart(punkt), punkt, #Gruppe_Laufwerke, #False)
        EndIf
      Wend
      CloseFile(0)
    EndIf
  CompilerEndIf
EndProcedure

; Feste Orte (nur, wenn vorhanden) und die Favoriten aus den Einstellungen.
Procedure OrtStandard(List o.Ort())
  Protected heim.s = GetHomeDirectory(), p.s, name.s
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
    ; Dropbox liegt seit dem FileProvider unter ~/Library/CloudStorage/Dropbox…
    If ExamineDirectory(1, heim + "Library/CloudStorage/", "Dropbox*")
      While NextDirectoryEntry(1)
        name = DirectoryEntryName(1)
        OrtHinzu(o(), "Dropbox", heim + "Library/CloudStorage/" + name + "/", #Gruppe_Orte)
      Wend
      FinishDirectory(1)
    EndIf
  CompilerEndIf
  OrtHinzu(o(), "Dropbox", heim + "Dropbox/", #Gruppe_Orte)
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

; Ermittelt den freien Speicher für pfad (blockiert bis df fertig ist – nur aus einem Thread aufrufen).
Procedure.i OrtFreiErmitteln(pfad.s, *frei.Quad, *gesamt.Quad)
  Protected p, ausgabe.s, ok = #False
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
