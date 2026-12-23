; brief.pbi – Briefe und Notizen: Text, Formatdatei, Vorlage, sicheres Speichern (Claude, 22.12.2026; ohne Oberfläche)
; Der Text liegt als normales TXT (UTF-8) im Briefordner. Schrift, Größe, Tabweite und rechtsbündige Zeilen stehen daneben in
; „.Name.txt.format“ (JSON). Fehlt sie oder ist sie kaputt, gelten Vorgaben; der Text ist davon nie betroffen.
; Braucht werkzeugkasten, pfade, vorschau (Text dekodieren) und posix.
EnableExplicit
UseCRC32Fingerprint()

#Bf_MaxBytes = 2 * 1024 * 1024
#Bf_PlatzName$ = "Name des Empfängers"
#Bf_PlatzStrasse$ = "Straße und Hausnummer"
#Bf_PlatzOrt$ = "PLZ Ort"
#Bf_PlatzBetreff$ = "Betreff"
#Bf_PlatzAbsender$ = "Dein Name"           ; solange kein Absender eingestellt ist

Enumeration BfErgebnis
  #Bf_Ok
  #Bf_Gibtsschon            ; neuer Name ist belegt
  #Bf_Geaendert             ; die Datei wurde inzwischen von jemand anderem geändert (oder gelöscht)
  #Bf_Fehler
EndEnumeration

Structure BriefRechts
  Zeile.i                   ; ab 0
  Pruef.s                   ; CRC32 des Zeilentexts: findet die Zeile wieder, wenn der Text woanders bearbeitet wurde
EndStructure

Structure BriefFormat
  Art.i                     ; 0 Notiz, 1 Brief (Anschriftfeld nach DIN 5008)
  Schrift.s                 ; "sans" | "serif" | "mono"
  Groesse.i                 ; Punkt
  Tab.i                     ; Millimeter
  List Rechts.BriefRechts()
EndStructure

Procedure BfVorgaben(*f.BriefFormat)
  *f\Art = 0 : *f\Schrift = "sans" : *f\Groesse = 11 : *f\Tab = 20
  ClearList(*f\Rechts())
EndProcedure

Procedure BfPruefen(*f.BriefFormat)                        ; unbekannte Werte aus fremden Dateien auf Erlaubtes bringen
  *f\Art = Bool(*f\Art = 1)
  If *f\Schrift <> "serif" And *f\Schrift <> "mono" : *f\Schrift = "sans" : EndIf
  If *f\Groesse <> 10 And *f\Groesse <> 12 And *f\Groesse <> 14 : *f\Groesse = 11 : EndIf
  If *f\Tab <> 10 And *f\Tab <> 30 And *f\Tab <> 40 : *f\Tab = 20 : EndIf
EndProcedure

Procedure.s BfNorm(text.s)                                 ; nur LF als Zeilenende
  ProcedureReturn ReplaceString(ReplaceString(text, #CRLF$, #LF$), #CR$, #LF$)
EndProcedure

Procedure BfZeilen(text.s, List z.s())
  ClearList(z()) : StringSplit(BfNorm(text), #LF$, z())
EndProcedure

Procedure.s BfPruefsumme(zeile.s)
  ProcedureReturn StringFingerprint(zeile, #PB_Cipher_CRC32, 0, #PB_UTF8)
EndProcedure

; Merkt die rechtsbündigen Zeilen (Nummern ab 0) samt Prüfsumme
Procedure BfRechtsMerken(*f.BriefFormat, text.s, Map rechts.i())
  Protected NewList z.s(), i
  ClearList(*f\Rechts()) : BfZeilen(text, z())
  ForEach z()
    If FindMapElement(rechts(), Str(i)) : AddElement(*f\Rechts()) : *f\Rechts()\Zeile = i : *f\Rechts()\Pruef = BfPruefsumme(z()) : EndIf
    i + 1
  Next
EndProcedure

; Welche Zeilen des (vielleicht anderswo geänderten) Texts sind rechtsbündig? Stimmt die Prüfsumme nicht, gilt die nächstgelegene
; Zeile mit demselben Inhalt; gibt es keine, wird die Zeile links gesetzt. Leere Zeilen werden nicht gesucht.
Procedure BfRechtsFinden(*f.BriefFormat, text.s, Map rechts.i())
  Protected NewList z.s(), n, i, k, leer.s = BfPruefsumme("")
  ClearMap(rechts()) : BfZeilen(text, z()) : n = ListSize(z())
  Protected Dim p.s(n)
  ForEach z() : p(i) = BfPruefsumme(z()) : i + 1 : Next
  ForEach *f\Rechts()
    i = *f\Rechts()\Zeile
    If i >= 0 And i < n And p(i) = *f\Rechts()\Pruef And Not FindMapElement(rechts(), Str(i)) : rechts(Str(i)) = 1 : Continue : EndIf
    If *f\Rechts()\Pruef = leer Or i < 0 Or i > 1000000 : Continue : EndIf
    For k = 1 To MaxI(i, n)
      If i - k >= 0 And i - k < n And p(i - k) = *f\Rechts()\Pruef And Not FindMapElement(rechts(), Str(i - k)) : rechts(Str(i - k)) = 1 : Break : EndIf
      If i + k < n And p(i + k) = *f\Rechts()\Pruef And Not FindMapElement(rechts(), Str(i + k)) : rechts(Str(i + k)) = 1 : Break : EndIf
    Next
  Next
EndProcedure

Procedure.s BfFormatText(*f.BriefFormat)
  Protected j = CreateJSON(#PB_Any), t.s
  If j : InsertJSONStructure(JSONValue(j), *f, BriefFormat) : t = ComposeJSON(j, #PB_JSON_PrettyPrint) : FreeJSON(j) : EndIf
  ProcedureReturn t
EndProcedure

Procedure.i BfFormatLesen(t.s, *f.BriefFormat)             ; #False = nicht lesbar, dann stehen Vorgaben drin
  Protected j, ok
  BfVorgaben(*f)
  If t <> "" : j = ParseJSON(#PB_Any, t) : EndIf
  If j
    If JSONType(JSONValue(j)) = #PB_JSON_Object : ExtractJSONStructure(JSONValue(j), *f, BriefFormat, #PB_JSON_NoClear) : ok = #True : EndIf
    FreeJSON(j)
  EndIf
  BfPruefen(*f)
  ProcedureReturn ok
EndProcedure

Procedure.s BfDatum(d.q)
  ProcedureReturn Str(Day(d)) + ". " + StringField("Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember", Month(d), "|") + " " + Str(Year(d))
EndProcedure

; Leerer Brief. *von/*laenge: Zeichenbereich, der gleich markiert sein soll (Empfänger)
Procedure.s BfVorlage(absender.s, d.q, *f.BriefFormat, *von.Integer, *laenge.Integer)
  Protected t.s, name.s, NewMap r.i(), NewList z.s(), i, datum.s = BfDatum(d)
  absender = Trim(BfNorm(absender), #LF$)
  While FindString(absender, #LF$ + #LF$) : absender = ReplaceString(absender, #LF$ + #LF$, #LF$) : Wend     ; eine Leerzeile beendet den Absender
  If Trim(absender) = "" : absender = #Bf_PlatzAbsender$ + #LF$ + "Straße 1" + #LF$ + "12345 Ort" : EndIf
  name = StringField(absender, 1, #LF$)
  t = absender + #LF$ + #LF$
  *von\i = Len(t)
  t + #Bf_PlatzName$ + #LF$ + #Bf_PlatzStrasse$ + #LF$ + #Bf_PlatzOrt$
  *laenge\i = Len(t) - *von\i
  t + #LF$ + #LF$ + datum + #LF$ + #LF$ + #Bf_PlatzBetreff$ + #LF$ + #LF$ + "Sehr geehrte Damen und Herren," + #LF$ + #LF$ + #LF$ + #LF$
  t + "Mit freundlichen Grüßen" + #LF$ + #LF$ + #LF$ + name + #LF$
  BfZeilen(t, z())
  ForEach z() : If z() = datum : r(Str(i)) = 1 : EndIf : i + 1 : Next
  *f\Art = 1 : BfRechtsMerken(*f, t, r())
  ProcedureReturn t
EndProcedure

; Teile eines Briefs als Zeilennummern: Absender 0 … *absBis, Empfänger *empVon … *empBis, Rest ab *rest (jeweils -1 = fehlt).
; Der Empfänger ist der zweite Block, aber nie eine rechtsbündige Zeile (das ist das Datum).
Procedure BfTeile(List z.s(), Map rechts.i(), *absBis.Integer, *empVon.Integer, *empBis.Integer, *rest.Integer)
  Protected i, n = ListSize(z()), Dim t.s(n)
  *absBis\i = -1 : *empVon\i = -1 : *empBis\i = -1 : *rest\i = 0
  ForEach z() : t(i) = Trim(ReplaceString(z(), #TAB$, " ")) : i + 1 : Next
  i = 0
  While i < n And t(i) = "" : i + 1 : Wend
  While i < n And t(i) <> "" : *absBis\i = i : i + 1 : Wend
  While i < n And t(i) = "" : i + 1 : Wend
  *rest\i = i
  If i < n And Not FindMapElement(rechts(), Str(i))
    *empVon\i = i
    While i < n And t(i) <> "" And Not FindMapElement(rechts(), Str(i)) : *empBis\i = i : i + 1 : Wend
    While i < n And t(i) = "" : i + 1 : Wend
    *rest\i = i
  EndIf
EndProcedure

Procedure.i BfPlatzhalterDrin(text.s)                      ; hat jemand vergessen, etwas auszufüllen?
  Protected NewList z.s()
  BfZeilen(text, z())
  ForEach z()
    Select Trim(z()) : Case #Bf_PlatzAbsender$, #Bf_PlatzName$, #Bf_PlatzStrasse$, #Bf_PlatzOrt$, #Bf_PlatzBetreff$ : ProcedureReturn #True : EndSelect
  Next
  ProcedureReturn #False
EndProcedure

; Dateiname aus Betreff (Brief) oder erster Zeile (Notiz), ohne Endung
Procedure.s BfNamensvorschlag(text.s, *f.BriefFormat, d.q)
  Protected NewList z.s(), NewMap r.i(), a, ev, eb, rest, t.s, i, k, c, aus.s
  BfZeilen(text, z())
  If *f\Art = 1
    BfRechtsFinden(*f, text, r()) : BfTeile(z(), r(), @a, @ev, @eb, @rest)
    If SelectElement(z(), rest)
      i = rest
      Repeat
        If Trim(z()) <> "" And Not FindMapElement(r(), Str(i)) : t = Trim(z()) : Break : EndIf
        i + 1
      Until NextElement(z()) = 0
    EndIf
    If Left(t, 8) = "Betreff:" : t = Trim(Mid(t, 9)) : EndIf
    If t = #Bf_PlatzBetreff$ : t = "" : EndIf
  Else
    ForEach z() : If Trim(z()) <> "" : t = Trim(z()) : Break : EndIf : Next
  EndIf
  For k = 1 To Len(t)
    c = Asc(Mid(t, k, 1))
    Select c
      Case '/', ':', '\' : aus + "-"
      Case 0 To 31 : aus + " "
      Case '"', '*', '?', '<', '>', '|', '„', '“' : ; auf USB-Sticks nicht erlaubt oder störend
      Default : aus + Chr(c)
    EndSelect
    If Len(aus) >= 60 And (c = ' ' Or Len(aus) >= 80) : Break : EndIf
  Next
  While FindString(aus, "  ") : aus = ReplaceString(aus, "  ", " ") : Wend
  While Left(aus, 1) = "." Or Left(aus, 1) = " " : aus = Mid(aus, 2) : Wend        ; ein Punkt vorn macht die Datei unsichtbar
  While Right(aus, 1) = "." Or Right(aus, 1) = " " : aus = Left(aus, Len(aus) - 1) : Wend
  If aus = "" : aus = IIfS(*f\Art, "Brief ", "Notiz ") + FormatDate("%yyyy-%mm-%dd", d) : EndIf
  ProcedureReturn aus
EndProcedure

Procedure.s BfFormatPfad(pfad.s)
  ProcedureReturn PfadVerbinden(PfadEltern(pfad), "." + PfadName(pfad) + ".format")
EndProcedure

; --- Lesen ---------------------------------------------------------------------------------------------------------------
; Text ohne Verlust lesen: UTF-8, UTF-16 mit Kennung, sonst Windows-1252. "" und *fehler gesetzt = nicht bearbeitbar.
Procedure.s BfTextLesen(pfad.s, *stand.SysStat, *fehler.String, grenze.i = #Bf_MaxBytes)
  Protected fd, *p, *z, n.q, gelesen, k, zeichen, t.s, ab
  *fehler\s = ""
  fd = SysOeffnenLesen(SysEchterPfad(pfad))                ; über einen Link zur echten Datei
  If fd < 0 Or SysFstat(fd, *stand) <> 0 : *fehler\s = "Die Datei ist nicht lesbar." : If fd >= 0 : SysClose(fd) : EndIf : ProcedureReturn "" : EndIf
  n = *stand\Groesse
  If SysTyp(*stand) <> #SYS_S_IFREG Or n > grenze : *fehler\s = "Zu groß oder keine Textdatei." : SysClose(fd) : ProcedureReturn "" : EndIf
  *p = AllocateMemory(n + 8) : *z = AllocateMemory(n * 2 + 16)
  While gelesen < n
    k = SysRead(fd, *p + gelesen, n - gelesen) : If k <= 0 : Break : EndIf
    gelesen + k
  Wend
  SysClose(fd)
  If gelesen < n
    *fehler\s = "Die Datei ließ sich nicht ganz lesen."
  ElseIf n >= 2 And ((PeekA(*p) = $FF And PeekA(*p + 1) = $FE) Or (PeekA(*p) = $FE And PeekA(*p + 1) = $FF))
    zeichen = VorAusUtf16(*p + 2, n - 2, *z, Bool(PeekA(*p) = $FE), 0)
  Else
    For k = 0 To n - 1 : If PeekA(*p + k) = 0 : *fehler\s = "Das ist keine Textdatei." : Break : EndIf : Next
    If n >= 3 And PeekA(*p) = $EF And PeekA(*p + 1) = $BB And PeekA(*p + 2) = $BF : ab = 3 : EndIf
    zeichen = VorAusUtf8(*p + ab, n - ab, *z, #False, #False)
    If zeichen < 0 : zeichen = VorAus1252(*p, n, *z) : EndIf
  EndIf
  If *fehler\s = "" And zeichen > 0 : t = BfNorm(PeekS(*z, zeichen, #PB_Unicode)) : EndIf
  FreeMemory(*p) : FreeMemory(*z)
  ProcedureReturn t
EndProcedure

Procedure.i BfFormatLaden(pfad.s, *f.BriefFormat)
  Protected fehler.String, st.SysStat
  ProcedureReturn BfFormatLesen(BfTextLesen(BfFormatPfad(pfad), @st, @fehler), *f)
EndProcedure

; --- Schreiben: immer über eine Zwischendatei, nie still überschreiben ------------------------------------------------------
Procedure.i BfZwischen(ordner.s, text.s, *tmp.String, modus.i)      ; 0 = ok, sonst Fehlernummer
  Protected fd, *p, n, e
  *tmp\s = PfadVerbinden(ordner, SysZwischenName())
  fd = SysAnlegenExklusiv(*tmp\s, modus)
  If fd < 0 : ProcedureReturn MaxI(1, SysErrno()) : EndIf
  n = StringByteLength(text, #PB_UTF8) : *p = AllocateMemory(n + 4) : PokeS(*p, text, -1, #PB_UTF8)
  If n And Not SysAllesSchreiben(fd, *p, n) : e = MaxI(1, SysErrno()) : EndIf
  If e = 0 And SysFsync(fd) <> 0 : e = MaxI(1, SysErrno()) : EndIf
  SysClose(fd) : FreeMemory(*p)
  If e : SysUnlink(*tmp\s) : EndIf
  ProcedureReturn e
EndProcedure

; Kleine eigene Hilfsdateien (Format, Entwurf) atomar ersetzen
Procedure.i BfHilfsdatei(pfad.s, text.s, modus.i = $1A4)
  Protected tmp.String, st.SysStat
  If SysInfo(pfad, @st) And SysTyp(@st) <> #SYS_S_IFREG : ProcedureReturn #False : EndIf
  If BfZwischen(PfadEltern(pfad), text, @tmp, modus) : ProcedureReturn #False : EndIf
  If SysUmbenennenErsetzen(tmp\s, pfad) : SysUnlink(tmp\s) : ProcedureReturn #False : EndIf
  ProcedureReturn #True
EndProcedure

; Unter neuem Namen anlegen (*stand = 0) oder die bekannte Datei erneuern (*stand = Stand beim Laden/letzten Speichern).
; *neu bekommt den Stand der geschriebenen Datei. ersetzen (nur nach Zustimmung, *stand = 0): Was dort liegt, kommt in den Papierkorb,
; aber erst, wenn die neue Fassung vollständig auf der Platte ist.
Procedure.i BfSpeichern(pfad.s, text.s, *f.BriefFormat, *stand.SysStat, *neu.SysStat, *fehler.String, ersetzen.i = #False)
  Protected tmp.String, e, st.SysStat, vorher.SysStat, echt.s = pfad
  *fehler\s = ""
  If StringByteLength(text, #PB_UTF8) > #Bf_MaxBytes          ; sonst ließe er sich speichern, aber nie wieder öffnen
    *fehler\s = "Der Text ist zu lang (höchstens 2 MB)." : ProcedureReturn #Bf_Fehler
  EndIf
  If *stand
    echt = SysEchterPfad(pfad)                             ; ein Link bleibt ein Link
    If echt = "" Or Not SysInfo(echt, @st) : ProcedureReturn #Bf_Geaendert : EndIf
    If st\Ino <> *stand\Ino Or st\Groesse <> *stand\Groesse Or st\MSek <> *stand\MSek Or st\MNano <> *stand\MNano : ProcedureReturn #Bf_Geaendert : EndIf
    CopyStructure(@st, @vorher, SysStat)
  ElseIf Not ersetzen And SysInfo(pfad, @st)
    ProcedureReturn #Bf_Gibtsschon
  EndIf
  e = BfZwischen(PfadEltern(echt), text, @tmp, $1A4)
  If e : *fehler\s = SysFehlerText(e) : ProcedureReturn #Bf_Fehler : EndIf
  If *stand
    SysCopyfile(echt, tmp\s, 0, #SYS_COPYFILE_METADATA) : SetFileDate(tmp\s, #PB_Date_Modified, Date())
    If Not SysInfo(echt, @st) Or st\Ino <> vorher\Ino Or st\Dev <> vorher\Dev Or st\Groesse <> vorher\Groesse Or st\MSek <> vorher\MSek Or st\MNano <> vorher\MNano Or st\CSek <> vorher\CSek Or st\CNano <> vorher\CNano
      SysZwischenWeg(tmp\s) : ProcedureReturn #Bf_Geaendert
    EndIf
    e = SysUmbenennenErsetzen(tmp\s, echt)
  Else
    If ersetzen And SysInfo(echt, @st) And Not SysInDenPapierkorb(echt)
      SysUnlink(tmp\s) : *fehler\s = "Die vorhandene Fassung ließ sich nicht in den Papierkorb legen. Es wurde nichts geändert." : ProcedureReturn #Bf_Fehler
    EndIf
    e = SysUmbenennenOhneUeberschreiben(tmp\s, echt)
  EndIf
  If e
    SysZwischenWeg(tmp\s)
    If e = #SYS_EEXIST : ProcedureReturn #Bf_Gibtsschon : EndIf
    *fehler\s = SysFehlerText(e) : ProcedureReturn #Bf_Fehler
  EndIf
  SysInfo(echt, *neu)
  BfHilfsdatei(BfFormatPfad(pfad), BfFormatText(*f))       ; misslingt das, fehlt nur das Aussehen
  ProcedureReturn #Bf_Ok
EndProcedure

; Umbenennen im selben Ordner, Formatdatei geht mit. 0 = ok, sonst Fehlernummer
Procedure.i BfUmbenennen(alt.s, neu.s)
  Protected e = SysUmbenennenOhneUeberschreiben(alt, neu), st.SysStat
  If e = 0 And SysInfo(BfFormatPfad(alt), @st) : SysUmbenennenErsetzen(BfFormatPfad(alt), BfFormatPfad(neu)) : EndIf
  ProcedureReturn e
EndProcedure

Procedure.s BfFreierName(ordner.s, name.s)                 ; „Name“, „Name 2“, … ohne Endung
  Protected i = 2, st.SysStat, n.s = name
  While SysInfo(PfadVerbinden(ordner, n + ".txt"), @st) : n = name + " " + Str(i) : i + 1 : Wend
  ProcedureReturn n
EndProcedure

; --- Liste des Briefordners -------------------------------------------------------------------------------------------------
Structure BriefEintrag
  Name.s                    ; ohne .txt
  Pfad.s
  Datum.q
EndStructure

Procedure.i BfListe(ordner.s, List b.BriefEintrag())       ; neueste zuerst; #False = Ordner fehlt oder ist nicht lesbar
  Protected d = ExamineDirectory(#PB_Any, ordner, "*"), n.s
  ClearList(b())
  If d = 0 : ProcedureReturn #False : EndIf
  While NextDirectoryEntry(d)
    n = DirectoryEntryName(d)
    If DirectoryEntryType(d) <> #PB_DirectoryEntry_File Or Left(n, 1) = "." Or LCase(Right(n, 4)) <> ".txt" : Continue : EndIf
    AddElement(b()) : b()\Name = SysNFC(Left(n, Len(n) - 4)) : b()\Pfad = PfadVerbinden(ordner, n) : b()\Datum = DirectoryEntryDate(d, #PB_Date_Modified)
  Wend
  FinishDirectory(d)
  SortStructuredList(b(), #PB_Sort_Ascending | #PB_Sort_NoCase, OffsetOf(BriefEintrag\Name), TypeOf(BriefEintrag\Name))
  SortStructuredList(b(), #PB_Sort_Descending, OffsetOf(BriefEintrag\Datum), TypeOf(BriefEintrag\Datum))
  ProcedureReturn #True
EndProcedure

; --- Zwischensicherung: ein Entwurf, der Absturz und Beenden übersteht -------------------------------------------------------
Structure BriefEntwurf
  Pfad.s                    ; "" = noch nie gespeichert
  Text.s
  Stand.s                   ; Ino:Größe:Sekunden:Nano der Datei, auf der der Entwurf aufbaut
  Format.BriefFormat
EndStructure

Procedure.s BfStandText(*s.SysStat)
  ProcedureReturn Str(*s\Ino) + ":" + Str(*s\Groesse) + ":" + Str(*s\MSek) + ":" + Str(*s\MNano)
EndProcedure

Procedure BfStandLesen(t.s, *s.SysStat)
  *s\Ino = Val(StringField(t, 1, ":")) : *s\Groesse = Val(StringField(t, 2, ":")) : *s\MSek = Val(StringField(t, 3, ":")) : *s\MNano = Val(StringField(t, 4, ":"))
EndProcedure

Procedure.i BfEntwurfSchreiben(datei.s, *e.BriefEntwurf)
  Protected j = CreateJSON(#PB_Any), t.s
  If j = 0 : ProcedureReturn #False : EndIf
  InsertJSONStructure(JSONValue(j), *e, BriefEntwurf) : t = ComposeJSON(j) : FreeJSON(j)
  ProcedureReturn BfHilfsdatei(datei, t, $180)             ; 0600: nur für den Benutzer
EndProcedure

Procedure.i BfEntwurfLesen(datei.s, *e.BriefEntwurf)
  Protected fehler.String, st.SysStat, t.s, j, ok
  If FileSize(datei) <= 0 : ProcedureReturn #False : EndIf
  t = BfTextLesen(datei, @st, @fehler, 16 * #Bf_MaxBytes)      ; JSON macht aus manchem Zeichen sechs
  If t <> "" : j = ParseJSON(#PB_Any, t) : EndIf
  If j
    BfVorgaben(*e\Format)
    If JSONType(JSONValue(j)) = #PB_JSON_Object : ExtractJSONStructure(JSONValue(j), *e, BriefEntwurf, #PB_JSON_NoClear) : ok = Bool(*e\Text <> "") : EndIf
    FreeJSON(j) : BfPruefen(*e\Format)
  EndIf
  ProcedureReturn ok
EndProcedure
