; archivinfo.pbi – was der Packer von PureBasic verschweigt: Rechte, genaue Zeit, Links und Hardlinks (Claude, 22.12.2026)
; Der Packer liest ZIP, TAR und 7z mit libarchive, die fest im Programm steckt. Hier fragen wir sie direkt.
; Anlass: UncompressPackFile macht aus Links und Hardlinks eines TAR ohne Meldung leere Dateien, bei 7z aus einem Link eine Textdatei,
; verliert das Ausführbar-Recht und setzt die Zeit um die Zeitzone falsch.
;   AiLesen(archiv, liste(), @halt)      alle Einträge in der Reihenfolge des Archivs; #False = nicht (ganz) lesbar
EnableExplicit

UseZipPacker() : UseLzmaPacker() : UseTarPacker()      ; holt die Bibliothek ins Programm

Structure ArcInfo
  Name.s                                  ; wie PackEntryName
  Modus.i                                 ; st_mode samt Dateiart, 0 = unbekannt
  Sek.q                                   ; Änderungszeit in UTC, 0 = unbekannt
  Groesse.q
  Link.s                                  ; Ziel eines symbolischen Links
  Hart.s                                  ; Name des Eintrags, in dem der Inhalt dieses Hardlinks steht
EndStructure

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS          ; dort tragen C-Namen einen Unterstrich
  ImportC ""
    AiNeu.i() As "_archive_read_new"
    AiFilter.l(*a) As "_archive_read_support_filter_all"
    AiFormate.l(*a) As "_archive_read_support_format_all"
    AiAuf.l(*a, datei.p-utf8, block.i) As "_archive_read_open_filename"
    AiWeiter.l(*a, *eintrag) As "_archive_read_next_header"
    AiFrei.l(*a) As "_archive_read_free"
    AiEName.i(*e) As "_archive_entry_pathname"
    AiEModus.l(*e) As "_archive_entry_mode"
    AiEZeitDa.l(*e) As "_archive_entry_mtime_is_set"
    AiEZeit.q(*e) As "_archive_entry_mtime"
    AiEGroesse.q(*e) As "_archive_entry_size"
    AiELink.i(*e) As "_archive_entry_symlink"
    AiEHart.i(*e) As "_archive_entry_hardlink"
  EndImport
CompilerElse
  ImportC ""
    AiNeu.i() As "archive_read_new"
    AiFilter.l(*a) As "archive_read_support_filter_all"
    AiFormate.l(*a) As "archive_read_support_format_all"
    AiAuf.l(*a, datei.p-utf8, block.i) As "archive_read_open_filename"
    AiWeiter.l(*a, *eintrag) As "archive_read_next_header"
    AiFrei.l(*a) As "archive_read_free"
    AiEName.i(*e) As "archive_entry_pathname"
    AiEModus.l(*e) As "archive_entry_mode"
    AiEZeitDa.l(*e) As "archive_entry_mtime_is_set"
    AiEZeit.q(*e) As "archive_entry_mtime"
    AiEGroesse.q(*e) As "archive_entry_size"
    AiELink.i(*e) As "archive_entry_symlink"
    AiEHart.i(*e) As "archive_entry_hardlink"
  EndImport
CompilerEndIf

Procedure.s AiText(*p)
  If *p : ProcedureReturn PeekS(*p, -1, #PB_UTF8) : EndIf
EndProcedure

; *halt: wird es während des Lesens wahr, hört AiLesen auf (große TAR.GZ dauern). hoechstens: dann #False
Procedure.i AiLesen(archiv.s, List aus.ArcInfo(), *halt.Integer = 0, hoechstens.i = 0)
  Protected *a = AiNeu(), *e, r.l, ok
  ClearList(aus())
  If *a = 0 : ProcedureReturn #False : EndIf
  AiFilter(*a) : AiFormate(*a)
  If AiAuf(*a, archiv, 65536) = 0
    Repeat
      If *halt And *halt\i : Break : EndIf
      r = AiWeiter(*a, @*e)
      If r = 1 : ok = #True : Break : EndIf                  ; ARCHIVE_EOF
      If r <= -25 Or *e = 0 : Break : EndIf                  ; ARCHIVE_FAILED / FATAL; -20 ist nur eine Warnung
      If hoechstens And ListSize(aus()) >= hoechstens : Break : EndIf
      AddElement(aus())
      aus()\Name = AiText(AiEName(*e)) : aus()\Modus = AiEModus(*e) & $FFFF : aus()\Groesse = AiEGroesse(*e)
      If AiEZeitDa(*e) : aus()\Sek = AiEZeit(*e) : EndIf
      aus()\Link = AiText(AiELink(*e)) : aus()\Hart = AiText(AiEHart(*e))
    ForEver
  EndIf
  AiFrei(*a)
  ProcedureReturn ok
EndProcedure
