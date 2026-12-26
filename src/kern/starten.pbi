; starten.pbi – Was macht ein Doppelklick? Darf eine Datei ausgeführt werden? (Claude, 23.12.2026; ohne Oberfläche)
; Braucht vorschau.pbi (Art einer Datei), film.pbi, html.pbi, stl.pbi (was NC selbst zeigt) und posix.pbi. Alles ohne globalen Zustand, darf im Thread laufen.
;
;   StaWas(pfad, ausArchiv)        #Sta_…: anzeigen, mit dem zugehörigen Programm öffnen oder starten
;   StaKennung(pfad)               #StaK_…: Skript, Programm für dieses System, fremdes Programm
;   StaRecht(pfad, an)             Ausführrecht setzen oder nehmen; 0 = gilt jetzt, sonst Fehler (StaRechtText)
;   StaLohnt(pfad, modus), StaTerminal(pfad, modus)     welche Punkte im Rechtsklick-Menü passen
;
; Regel: Skripte startet ein Doppelklick nie, er zeigt sie. Gestartet werden nur Programme mit Ausführrecht, nie etwas aus einem Archiv.
EnableExplicit

Enumeration
  #Sta_Zeigen
  #Sta_Programm                    ; mit dem Programm, das das System dafür vorsieht (auch .app)
  #Sta_Starten                     ; Linux: das Programm selbst
  #Sta_Verknuepfung                ; Linux: .desktop mit Ausführrecht
  #Sta_OhneRecht                   ; Programm, aber ohne Ausführrecht
EndEnumeration
Enumeration
  #StaK_Keine
  #StaK_Skript                     ; beginnt mit #!
  #StaK_Programm                   ; läuft auf diesem System
  #StaK_Fremd                      ; Bibliothek, Objektdatei oder Programm für ein anderes System
  #StaK_Windows                    ; Windows-Programm: läuft nur, wenn das System etwas dafür hat (Wine)
EndEnumeration
#StaR_KeineDatei = -2
#StaR_Vergessen = -3               ; Laufwerk merkt sich keine Rechte (FAT, exFAT, manche Netzlaufwerke)

; Das ist zwar Text, zeigt sich aber erst im passenden Programm richtig
#Sta_EndProgramm$ = "|html|htm|xhtml|mht|rtf|ics|vcf|gpx|kml|eml|webloc|url|"
#Sta_EndSkript$ = "|sh|bash|zsh|fish|ksh|command|tool|run|py|pl|rb|lua|php|"
; Startet oder installiert etwas: aus einem Archiv nur anzeigen
#Sta_EndNieArchiv$ = "|exe|com|scr|msi|jar|appimage|run|bin|deb|rpm|flatpak|flatpakref|snap|pkg|mpkg|dmg|"
#Sta_EndShell$ = "|sh|bash|zsh|ksh|command|tool|run|"

HeaderSection
  #include <sys/types.h>
  #include <sys/stat.h>
  #include <fcntl.h>
  #include <unistd.h>
  #include <errno.h>
  /* Ausführrecht wie „chmod +x“ (nur für die, die auch lesen dürfen) bzw. „chmod a-x“. Folgt keinem Link, wartet nicht auf
     ein FIFO, lässt setuid, setgid und sticky stehen und sieht danach nach, ob das Laufwerk es wirklich übernommen hat. */
  static int sta_recht(const char *p, int an) {
    struct stat s; int e = 0, neu, fd = open(p, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC);
    if (fd < 0) return errno ? errno : EIO;
    if (fstat(fd, &s) != 0) e = errno;
    else if (!S_ISREG(s.st_mode)) e = -2;
    else {
      neu = s.st_mode & 07777;
      neu = an ? (neu | ((neu & 0444) >> 2)) : (neu & ~0111);
      if (neu != (int)(s.st_mode & 07777)) {
        if (fchmod(fd, neu) != 0) e = errno;
        else if (fstat(fd, &s) != 0) e = errno;
        else if ((int)(s.st_mode & 0111) != (neu & 0111)) e = -3;
      }
    }
    close(fd);
    return e;
  }
EndHeaderSection

Procedure.i StaRecht(pfad.s, an.i)
  Protected *u, e.l
  If pfad = "" : ProcedureReturn #StaR_KeineDatei : EndIf
  *u = UTF8(pfad)
  ! v_e = sta_recht((const char*)p_u, (int)v_an);
  FreeMemory(*u)
  ProcedureReturn e
EndProcedure

Procedure.s StaRechtText(e.i)
  Select e
    Case 0 : ProcedureReturn ""
    Case #StaR_KeineDatei : ProcedureReturn "Das ist keine normale Datei."
    Case #StaR_Vergessen : ProcedureReturn "Dieses Laufwerk kann sich das nicht merken (zum Beispiel FAT oder exFAT)."
  EndSelect
  ProcedureReturn SysFehlerText(e)
EndProcedure

Procedure.i StaModus(pfad.s)                                       ; Rechte der Datei hinter einem Link, 0 = keine normale Datei
  Protected st.SysStat
  pfad = SysEchterPfad(pfad)
  If pfad = "" Or Not SysInfo(pfad, @st) Or SysTyp(@st) <> #SYS_S_IFREG : ProcedureReturn 0 : EndIf
  ProcedureReturn st\Mode & $FFF
EndProcedure

Procedure.s StaEndung(pfad.s)
  ProcedureReturn "|" + LCase(GetExtensionPart(pfad)) + "|"
EndProcedure

Procedure.i StaKennung(pfad.s)
  Protected *p, n.i, g.q, k = #StaK_Keine, m, name.s = LCase(GetFilePart(pfad))
  *p = VorLesen(pfad, 64, @n, @g)
  If *p = 0 : ProcedureReturn #StaK_Keine : EndIf
  If VorBytes(*p, n, 0, "#!") : k = #StaK_Skript
  ElseIf VorBytes(*p, n, 0, "MZ") : k = #StaK_Windows
  ElseIf n >= 20
    m = PeekL(*p) & $FFFFFFFF
    If m = $464C457F                                               ; ELF: 2 = festes, 3 = verschiebbares Programm oder Bibliothek
      k = #StaK_Fremd
      CompilerIf #PB_Compiler_OS = #PB_OS_Linux
        If (PeekU(*p + 16) = 2 Or PeekU(*p + 16) = 3) And Right(name, 3) <> ".so" And FindString(name, ".so.") = 0 : k = #StaK_Programm : EndIf
      CompilerEndIf
    ElseIf m = $FEEDFACF Or m = $FEEDFACE                          ; Mach-O: 2 = Programm
      k = #StaK_Fremd
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        If PeekL(*p + 12) = 2 : k = #StaK_Programm : EndIf
      CompilerEndIf
    ElseIf m = $BEBAFECA And Right(name, 6) <> ".class"            ; mehrere Prozessoren in einer Datei
      k = #StaK_Fremd
      CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
        If Right(name, 6) <> ".dylib" And Right(name, 2) <> ".a" And Right(name, 3) <> ".so" : k = #StaK_Programm : EndIf
      CompilerEndIf
    EndIf
  EndIf
  FreeMemory(*p)
  ProcedureReturn k
EndProcedure

Procedure.i StaWas(pfad.s, ausArchiv.i = #False)
  Protected art = VorArtErkennen(pfad), e.s = StaEndung(pfad)
  If ausArchiv And FindString(#Sta_EndNieArchiv$, e) : ProcedureReturn #Sta_Zeigen : EndIf
  Select art
    Case #Vor_Bild, #Vor_Pdf, #Vor_Nichts : ProcedureReturn #Sta_Zeigen
    Case #Vor_Medien : If FilmGeht(e) : ProcedureReturn #Sta_Zeigen : EndIf      ; scheitert der Player doch, übernimmt das Programm des Systems (ui/film.pbi)
    Case #Vor_Modell : If StlAn : ProcedureReturn #Sta_Zeigen : EndIf            ; unlesbar: ebenso (ui/modell.pbi)
    Case #Vor_Text
      CompilerIf #PB_Compiler_OS = #PB_OS_Linux
        If e = "|desktop|" And Not ausArchiv And StaModus(pfad) & $49 : ProcedureReturn #Sta_Verknuepfung : EndIf
      CompilerEndIf
      If HtmIst(e) : ProcedureReturn #Sta_Zeigen : EndIf       ; kann das System keine Seite zeigen, übernimmt der Browser (ui/html.pbi)
      If FindString(#Sta_EndProgramm$, e) And StaKennung(pfad) <> #StaK_Skript : ProcedureReturn #Sta_Programm : EndIf
      ProcedureReturn #Sta_Zeigen
    Case #Vor_Hex
      Select StaKennung(pfad)
        Case #StaK_Windows : If ausArchiv : ProcedureReturn #Sta_Zeigen : EndIf
        Case #StaK_Fremd, #StaK_Skript : ProcedureReturn #Sta_Zeigen
        Case #StaK_Programm
          If ausArchiv : ProcedureReturn #Sta_Zeigen : EndIf
          If StaModus(pfad) & $49 = 0 : ProcedureReturn #Sta_OhneRecht : EndIf
          CompilerIf #PB_Compiler_OS = #PB_OS_Linux
            ProcedureReturn #Sta_Starten
          CompilerEndIf
      EndSelect
  EndSelect
  ProcedureReturn #Sta_Programm
EndProcedure

; --- Rechtsklick -----------------------------------------------------------------------------------------------------
; Lohnt der Punkt „Ausführbar“? modus = Rechte der Datei. Nur bei Namen ohne Endung wird hineingesehen.
Procedure.i StaLohnt(pfad.s, modus.i)
  Protected e.s = StaEndung(pfad), k
  If modus & $49 Or FindString(#Sta_EndSkript$, e) Or e = "|appimage|" Or e = "|bin|" : ProcedureReturn #True : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    If e = "|desktop|" : ProcedureReturn #True : EndIf
  CompilerEndIf
  If e <> "||" : ProcedureReturn #False : EndIf
  k = StaKennung(pfad)
  ProcedureReturn Bool(k = #StaK_Skript Or k = #StaK_Programm)
EndProcedure

; Steuerzeichen (auch in Datei- und Ordnernamen erlaubt!) wirken im Terminal wie Tasten: Strg+C bricht ab, danach liefe der Rest als Befehl
Procedure.i StaTextSicher(text.s)
  Protected i, c
  For i = 1 To Len(text)
    c = Asc(Mid(text, i, 1))
    If c < 32 Or (c >= 127 And c < 160) Or c = $2028 Or c = $2029 : ProcedureReturn #False : EndIf
  Next
  ProcedureReturn #True
EndProcedure
Procedure.s ShellQuote(s.s)
  ProcedureReturn "'" + ReplaceString(s, "'", "'\''") + "'"
EndProcedure
Procedure.i StaNameSicher(pfad.s)
  ProcedureReturn Bool(Left(pfad, 1) = "/" And StaTextSicher(pfad))
EndProcedure
; „Im Terminal ausführen“: Ausführrecht da, und die Shell weiß, womit
Procedure.i StaTerminal(pfad.s, modus.i)
  Protected k
  If modus & $49 = 0 Or Not StaNameSicher(pfad) : ProcedureReturn #False : EndIf
  If FindString(#Sta_EndShell$, StaEndung(pfad)) And VorArtErkennen(pfad) = #Vor_Text : ProcedureReturn #True : EndIf
  k = StaKennung(pfad)
  ProcedureReturn Bool(k = #StaK_Skript Or k = #StaK_Programm)
EndProcedure
