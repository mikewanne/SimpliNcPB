; zipschreiben.pbi – schreibt ZIP-Archive selbst, mit der zlib des Systems (Claude, 22.12.2026)
; Warum nicht der Packer von PureBasic: AddPackFile/ClosePack melden ein volles Laufwerk nicht, dann bliebe ein kaputtes ZIP liegen.
; Hier wird jeder Schreibbefehl geprüft. Was sich nicht verdichten lässt (Filme, Fotos, Archive), wird nur durchgereicht.
; ZIP64 ab 4 GB oder 65535 Einträgen. Namen UTF-8, Unix-Rechte und Zeiten sind dabei. Ohne Oberfläche, je Auftrag ein ZipSchreiber.
;   *z = ZipNeu(fd, stufe)                fd: leere, zum Schreiben offene Datei; bleibt beim Aufrufer
;   ZipOrdner / ZipLink / ZipDatei        #False = etwas ging schief: *z\Fehler (Ziel, endgültig) oder *z\LeseFehler (nur diese Datei)
;   ZipFertig(*z, kommentar)              Verzeichnis ans Ende; #False = Fehler
;   ZipPruefen(*z, pfad)                  liest alles zurück und vergleicht die Prüfsummen
;   ZipFrei(*z) · ZipKommentar(pfad)
EnableExplicit

#Zip_Block = 1048576
#Zip_Gross = $F0000000                    ; ab hier bekommt eine Datei 64-Bit-Größen (Luft für schlecht verdichtbare Daten)
#Zip_Max32 = $FFFFFFFF

Structure ZStrom                          ; z_stream, 64 Bit, 112 Bytes
  *next_in
  avail_in.l : p1.l
  total_in.i
  *next_out
  avail_out.l : p2.l
  total_out.i
  *msg
  *state
  *zalloc
  *zfree
  *opaque
  data_type.l : p3.l
  adler.i
  reserved.i
EndStructure

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS          ; dort tragen C-Namen einen Unterstrich
  ImportC "-lz"
    ZlibVersion.i() As "_zlibVersion"
    ZlibCrc.i(crc.i, *p, n.l) As "_crc32"
    ZlibPackenNeu.l(*s, stufe.l, methode.l, fenster.l, speicher.l, art.l, *version, groesse.l) As "_deflateInit2_"
    ZlibPacken.l(*s, ende.l) As "_deflate"
    ZlibPackenVonVorn.l(*s) As "_deflateReset"
    ZlibPackenEnde.l(*s) As "_deflateEnd"
    ZlibLesenNeu.l(*s, fenster.l, *version, groesse.l) As "_inflateInit2_"
    ZlibLesen.l(*s, art.l) As "_inflate"
    ZlibLesenVonVorn.l(*s) As "_inflateReset"
    ZlibLesenEnde.l(*s) As "_inflateEnd"
  EndImport
  ImportC ""
    ZipPWrite.i(fd.l, *p, n.i, wo.q) As "_pwrite"
    ZipPRead.i(fd.l, *p, n.i, wo.q) As "_pread"
  EndImport
CompilerElse
  ImportC "-lz"
    ZlibVersion.i() As "zlibVersion"
    ZlibCrc.i(crc.i, *p, n.l) As "crc32"
    ZlibPackenNeu.l(*s, stufe.l, methode.l, fenster.l, speicher.l, art.l, *version, groesse.l) As "deflateInit2_"
    ZlibPacken.l(*s, ende.l) As "deflate"
    ZlibPackenVonVorn.l(*s) As "deflateReset"
    ZlibPackenEnde.l(*s) As "deflateEnd"
    ZlibLesenNeu.l(*s, fenster.l, *version, groesse.l) As "inflateInit2_"
    ZlibLesen.l(*s, art.l) As "inflate"
    ZlibLesenVonVorn.l(*s) As "inflateReset"
    ZlibLesenEnde.l(*s) As "inflateEnd"
  EndImport
  ImportC ""
    ZipPWrite.i(fd.l, *p, n.i, wo.q) As "pwrite"
    ZipPRead.i(fd.l, *p, n.i, wo.q) As "pread"
  EndImport
CompilerEndIf

Structure ZipEintrag
  Name.s
  Modus.i                                 ; st_mode samt Dateiart
  Sek.q                                   ; Änderungszeit, UTC
  Crc.q
  Groesse.q
  Gepackt.q
  Versatz.q
  Methode.i                               ; 0 = durchgereicht, 8 = verdichtet
  Gross.i                                 ; lokaler Kopf hat 64-Bit-Größen
EndStructure

Prototype ZipMeldenProto(*wer)

Structure ZipSchreiber
  Fd.i
  Fehler.i                                ; errno beim Schreiben ins Ziel: Archiv ist unbrauchbar
  LeseFehler.i                            ; errno der letzten Quelldatei
  *Aus                                    ; Schreibpuffer
  AusN.i
  Raus.q                                  ; so viele Bytes stehen schon in der Datei
  *Ein
  *Mini                                   ; Ergebnis der Verdichtung
  P.ZStrom
  PDa.i
  List E.ZipEintrag()
  VerzCrc.q                               ; Prüfsumme des Verzeichnisses am Ende
  VerzAb.q
  *Zaehler.Quad                           ; Fortschritt: gelesene Bytes werden hier addiert
  *Halt.Integer
  Melden.ZipMeldenProto
  *Wer
EndStructure

Procedure ZipFrei(*z.ZipSchreiber)
  If *z = 0 : ProcedureReturn : EndIf
  If *z\PDa : ZlibPackenEnde(@*z\P) : EndIf
  If *z\Aus : FreeMemory(*z\Aus) : EndIf
  If *z\Ein : FreeMemory(*z\Ein) : EndIf
  If *z\Mini : FreeMemory(*z\Mini) : EndIf
  FreeStructure(*z)
EndProcedure

Procedure.i ZipNeu(fd.i, stufe.i)
  Protected *z.ZipSchreiber = AllocateStructure(ZipSchreiber)
  *z\Fd = fd
  *z\Aus = AllocateMemory(#Zip_Block, #PB_Memory_NoClear) : *z\Ein = AllocateMemory(#Zip_Block, #PB_Memory_NoClear)
  *z\Mini = AllocateMemory(#Zip_Block + 65536, #PB_Memory_NoClear)
  If *z\Aus And *z\Ein And *z\Mini
    *z\PDa = Bool(ZlibPackenNeu(@*z\P, ClampI(stufe, 1, 9), 8, -15, 9, 0, ZlibVersion(), SizeOf(ZStrom)) = 0)
  EndIf
  If Not *z\PDa : ZipFrei(*z) : ProcedureReturn 0 : EndIf
  ProcedureReturn *z
EndProcedure

; --- Schreiben ---------------------------------------------------------------------------------------------------------
Procedure.i ZipSpuelen(*z.ZipSchreiber)
  If *z\Fehler : ProcedureReturn #False : EndIf
  If *z\AusN
    If Not SysAllesSchreiben(*z\Fd, *z\Aus, *z\AusN) : *z\Fehler = MaxI(1, SysErrno()) : ProcedureReturn #False : EndIf
    *z\Raus + *z\AusN : *z\AusN = 0
  EndIf
  ProcedureReturn #True
EndProcedure

Procedure.i ZipRaus(*z.ZipSchreiber, *p, n.i)
  Protected k
  While n > 0
    If *z\AusN = #Zip_Block And Not ZipSpuelen(*z) : ProcedureReturn #False : EndIf
    k = MinI(n, #Zip_Block - *z\AusN)
    CopyMemory(*p, *z\Aus + *z\AusN, k)
    *z\AusN + k : *p + k : n - k
  Wend
  ProcedureReturn Bool(*z\Fehler = 0)
EndProcedure

Procedure.q ZipPos(*z.ZipSchreiber) : ProcedureReturn *z\Raus + *z\AusN : EndProcedure

Procedure.i ZipNachtragen(*z.ZipSchreiber, wo.q, *p, n.i)      ; schon Geschriebenes ändern (Größen im Kopf einer Datei)
  Protected k, weg
  If wo >= *z\Raus : CopyMemory(*p, *z\Aus + (wo - *z\Raus), n) : ProcedureReturn #True : EndIf
  If wo + n > *z\Raus And Not ZipSpuelen(*z) : ProcedureReturn #False : EndIf
  While weg < n
    k = ZipPWrite(*z\Fd, *p + weg, n - weg, wo + weg)
    If k <= 0 : *z\Fehler = MaxI(1, SysErrno()) : ProcedureReturn #False : EndIf
    weg + k
  Wend
  ProcedureReturn #True
EndProcedure

Procedure.l ZipDosZeit(sek.q)                                  ; Ortszeit, Datum in den oberen 16 Bit
  Protected d.q = SysOrtszeit(sek), j = Year(d)
  If j < 1980 : ProcedureReturn $00210000 : EndIf
  If j > 2107 : j = 2107 : EndIf
  ProcedureReturn (((j - 1980) << 9 | Month(d) << 5 | Day(d)) << 16) | (Hour(d) << 11 | Minute(d) << 5 | (Second(d) / 2))
EndProcedure

; Zusatzfeld mit der genauen Zeit (UTC); Rückgabe Länge, 0 = passt nicht in 32 Bit
Procedure.i ZipZeitFeld(*p, sek.q)
  If sek < -2147483648 Or sek > 2147483647 : ProcedureReturn 0 : EndIf
  PokeU(*p, $5455) : PokeU(*p + 2, 5) : PokeB(*p + 4, 1) : PokeL(*p + 5, sek)
  ProcedureReturn 9
EndProcedure

Procedure.i ZipKopf(*z.ZipSchreiber)                           ; lokaler Kopf für *z\E()
  Protected *u = UTF8(*z\E()\Name), n = MemorySize(*u) - 1, *k = AllocateMemory(80), x = 30, ok
  *z\E()\Versatz = ZipPos(*z)
  PokeL(*k, $04034B50) : PokeU(*k + 4, IIfI(*z\E()\Gross, 45, 20)) : PokeU(*k + 6, $0800) : PokeU(*k + 8, *z\E()\Methode)
  PokeL(*k + 10, ZipDosZeit(*z\E()\Sek)) : PokeL(*k + 14, *z\E()\Crc)
  PokeU(*k + 26, n)
  If *z\E()\Gross
    PokeL(*k + 18, $FFFFFFFF) : PokeL(*k + 22, $FFFFFFFF)
    PokeU(*k + 30, 1) : PokeU(*k + 32, 16) : PokeQ(*k + 34, *z\E()\Groesse) : PokeQ(*k + 42, *z\E()\Gepackt) : x = 50
  Else
    PokeL(*k + 18, *z\E()\Gepackt) : PokeL(*k + 22, *z\E()\Groesse)
  EndIf
  x + ZipZeitFeld(*k + x, *z\E()\Sek)
  PokeU(*k + 28, x - 30)
  ok = Bool(n > 0 And n <= $FFFF)
  If Not ok : *z\Fehler = #SYS_ENAMETOOLONG : EndIf
  If ok : ok = Bool(ZipRaus(*z, *k, 30) And ZipRaus(*z, *u, n) And ZipRaus(*z, *k + 30, x - 30)) : EndIf
  FreeMemory(*k) : FreeMemory(*u)
  ProcedureReturn ok
EndProcedure

Procedure ZipEintragNeu(*z.ZipSchreiber, name.s, modus.i, sek.q)
  LastElement(*z\E()) : AddElement(*z\E())
  *z\E()\Name = name : *z\E()\Modus = modus & $FFFF : *z\E()\Sek = sek
EndProcedure

Procedure.i ZipOrdner(*z.ZipSchreiber, name.s, modus.i, sek.q)
  ZipEintragNeu(*z, RTrim(name, "/") + "/", (modus & $FFF) | #SYS_S_IFDIR, sek)
  ProcedureReturn ZipKopf(*z)
EndProcedure

Procedure.i ZipLink(*z.ZipSchreiber, name.s, ziel.s, sek.q)   ; Inhalt eines Links ist sein Ziel, wie bei Info-ZIP
  Protected *u = UTF8(ziel), n = MemorySize(*u) - 1, ok
  ZipEintragNeu(*z, name, $1FF | #SYS_S_IFLNK, sek)
  *z\E()\Groesse = n : *z\E()\Gepackt = n : *z\E()\Crc = ZlibCrc(0, *u, n) & $FFFFFFFF
  ok = Bool(ZipKopf(*z) And ZipRaus(*z, *u, n))
  FreeMemory(*u)
  ProcedureReturn ok
EndProcedure

; Verdichtet n Bytes; ende: Datei ist zu Ende. Mini fasst einen Block samt Zuschlag, die Schleife deckt den Rest ab.
Procedure.i ZipDichten(*z.ZipSchreiber, *p, n.i, ende.i)
  Protected k
  *z\P\next_in = *p : *z\P\avail_in = n
  Repeat
    *z\P\next_out = *z\Mini : *z\P\avail_out = MemorySize(*z\Mini)
    ZlibPacken(@*z\P, IIfI(ende, 4, 0))
    k = MemorySize(*z\Mini) - *z\P\avail_out
    If k And Not ZipRaus(*z, *z\Mini, k) : ProcedureReturn #False : EndIf
    *z\E()\Gepackt + k
  Until *z\P\avail_out > 0
  ProcedureReturn #True
EndProcedure

Procedure.i ZipVoll(fd.i, *p, n.i)                             ; liest n Bytes oder bis zum Ende, -1 = Fehler
  Protected da, k
  While da < n
    k = SysRead(fd, *p + da, n - da)
    If k < 0 : ProcedureReturn -1 : EndIf
    If k = 0 : Break : EndIf
    da + k
  Wend
  ProcedureReturn da
EndProcedure

; Lohnt sich das Verdichten? Vier Proben zu 64 KB, verteilt über die Datei (Tempo: Filme und Fotos gehen dann ungebremst durch)
Procedure.i ZipLohnt(*z.ZipSchreiber, fd.i, groesse.q)
  Protected i, n, roh, fest
  For i = 0 To 3
    n = ZipPRead(fd, *z\Ein, 65536, (groesse - 65536) / 3 * i)
    If n <= 0 : Break : EndIf
    ZlibPackenVonVorn(@*z\P)
    *z\P\next_in = *z\Ein : *z\P\avail_in = n : *z\P\next_out = *z\Mini : *z\P\avail_out = MemorySize(*z\Mini)
    ZlibPacken(@*z\P, 4)
    roh + n : fest + MemorySize(*z\Mini) - *z\P\avail_out
  Next
  ProcedureReturn Bool(fest < roh * 0.95)
EndProcedure

Procedure ZipWeiter(*z.ZipSchreiber, n.i)
  If *z\Zaehler : *z\Zaehler\q + n : EndIf
  If *z\Melden : *z\Melden(*z\Wer) : EndIf
EndProcedure

; fd: zum Lesen offene Datei (Anfang), groesse laut fstat. Es wird höchstens groesse gelesen: Eine Datei, die gerade wächst, hört sonst nie auf.
; #False und *z\Fehler = 0: LeseFehler oder angehalten; das Archiv ist dann nicht mehr zu gebrauchen (halber Eintrag).
Procedure.i ZipDatei(*z.ZipSchreiber, name.s, fd.i, groesse.q, modus.i, sek.q)
  Protected n, da.q, kopf.q, k.q, *k8
  ZipEintragNeu(*z, name, (modus & $FFF) | #SYS_S_IFREG, sek)
  *z\LeseFehler = 0
  If groesse <= #Zip_Block                                    ; kleine Datei: am Stück, die Größen stehen gleich richtig im Kopf
    n = ZipVoll(fd, *z\Ein, groesse)
    If n < 0 : *z\LeseFehler = MaxI(1, SysErrno()) : DeleteElement(*z\E()) : ProcedureReturn #False : EndIf
    *z\E()\Groesse = n : *z\E()\Gepackt = n : *z\E()\Crc = ZlibCrc(0, *z\Ein, n) & $FFFFFFFF
    If n > 32
      ZlibPackenVonVorn(@*z\P)
      *z\P\next_in = *z\Ein : *z\P\avail_in = n : *z\P\next_out = *z\Mini : *z\P\avail_out = MemorySize(*z\Mini)
      If ZlibPacken(@*z\P, 4) = 1 And MemorySize(*z\Mini) - *z\P\avail_out < n
        *z\E()\Methode = 8 : *z\E()\Gepackt = MemorySize(*z\Mini) - *z\P\avail_out
      EndIf
    EndIf
    If Not ZipKopf(*z) : ProcedureReturn #False : EndIf
    ZipWeiter(*z, n)
    ProcedureReturn ZipRaus(*z, IIfI(*z\E()\Methode, *z\Mini, *z\Ein), *z\E()\Gepackt)
  EndIf
  *z\E()\Gross = Bool(groesse >= #Zip_Gross)
  *z\E()\Methode = IIfI(ZipLohnt(*z, fd, groesse), 8, 0)
  If Not ZipKopf(*z) : ProcedureReturn #False : EndIf
  ZlibPackenVonVorn(@*z\P)
  Repeat
    If *z\Halt And *z\Halt\i : ProcedureReturn #False : EndIf
    n = 0 : If da < groesse : n = ZipVoll(fd, *z\Ein, MinI(#Zip_Block, groesse - da)) : EndIf
    If n < 0 : *z\LeseFehler = MaxI(1, SysErrno()) : ProcedureReturn #False : EndIf
    da + n
    *z\E()\Crc = ZlibCrc(*z\E()\Crc, *z\Ein, n) & $FFFFFFFF
    If *z\E()\Methode
      If Not ZipDichten(*z, *z\Ein, n, Bool(n = 0)) : ProcedureReturn #False : EndIf
    Else
      If Not ZipRaus(*z, *z\Ein, n) : ProcedureReturn #False : EndIf
      *z\E()\Gepackt + n
    EndIf
    ZipWeiter(*z, n)
  Until n = 0
  *z\E()\Groesse = da
  ; Prüfsumme und Größen im Kopf nachtragen
  kopf = *z\E()\Versatz : *k8 = AllocateMemory(16)
  PokeL(*k8, *z\E()\Crc) : n = 4
  If Not *z\E()\Gross : PokeL(*k8 + 4, *z\E()\Gepackt) : PokeL(*k8 + 8, da) : n = 12 : EndIf
  ZipNachtragen(*z, kopf + 14, *k8, n)
  If *z\E()\Gross
    PokeQ(*k8, da) : PokeQ(*k8 + 8, *z\E()\Gepackt)
    ZipNachtragen(*z, kopf + 30 + StringByteLength(name, #PB_UTF8) + 4, *k8, 16)
  EndIf
  FreeMemory(*k8)
  ProcedureReturn Bool(*z\Fehler = 0)
EndProcedure

Procedure.i ZipFertig(*z.ZipSchreiber, kommentar.s = "")
  Protected *k = AllocateMemory(160), *u, n, x, ab.q, lang.q, zahl = ListSize(*z\E()), z64, crc.q
  If *z\Fehler : FreeMemory(*k) : ProcedureReturn #False : EndIf
  ab = ZipPos(*z)
  ForEach *z\E()
    FillMemory(*k, 160)
    *u = UTF8(*z\E()\Name) : n = MemorySize(*u) - 1 : x = 46
    PokeL(*k, $02014B50)
    PokeU(*k + 8, $0800) : PokeU(*k + 10, *z\E()\Methode) : PokeL(*k + 12, ZipDosZeit(*z\E()\Sek)) : PokeL(*k + 16, *z\E()\Crc)
    PokeL(*k + 20, MinI(*z\E()\Gepackt, #Zip_Max32)) : PokeL(*k + 24, MinI(*z\E()\Groesse, #Zip_Max32)) : PokeU(*k + 28, n)
    PokeL(*k + 38, (*z\E()\Modus << 16) | IIfI(Bool(*z\E()\Modus & #SYS_S_IFMT = #SYS_S_IFDIR), $10, 0))
    PokeL(*k + 42, MinI(*z\E()\Versatz, #Zip_Max32))
    If *z\E()\Groesse >= #Zip_Max32 Or *z\E()\Gepackt >= #Zip_Max32 Or *z\E()\Versatz >= #Zip_Max32
      x = 50                                                  ; nur die Felder, die oben mit FFFFFFFF stehen, in dieser Reihenfolge
      If *z\E()\Groesse >= #Zip_Max32 : PokeQ(*k + x, *z\E()\Groesse) : x + 8 : EndIf
      If *z\E()\Gepackt >= #Zip_Max32 : PokeQ(*k + x, *z\E()\Gepackt) : x + 8 : EndIf
      If *z\E()\Versatz >= #Zip_Max32 : PokeQ(*k + x, *z\E()\Versatz) : x + 8 : EndIf
      PokeU(*k + 46, 1) : PokeU(*k + 48, x - 50)
    EndIf
    PokeU(*k + 4, 3 << 8 | IIfI(Bool(x > 46 Or *z\E()\Gross), 45, 30)) : PokeU(*k + 6, IIfI(Bool(x > 46 Or *z\E()\Gross), 45, 20))
    x + ZipZeitFeld(*k + x, *z\E()\Sek) : PokeU(*k + 30, x - 46)
    crc = ZlibCrc(ZlibCrc(ZlibCrc(crc, *k, 46) & $FFFFFFFF, *u, n) & $FFFFFFFF, *k + 46, x - 46) & $FFFFFFFF
    ZipRaus(*z, *k, 46) : ZipRaus(*z, *u, n) : ZipRaus(*z, *k + 46, x - 46)
    FreeMemory(*u)
    If *z\Fehler : FreeMemory(*k) : ProcedureReturn #False : EndIf
  Next
  lang = ZipPos(*z) - ab : *z\VerzCrc = crc : *z\VerzAb = ab
  z64 = Bool(zahl >= $FFFF Or ab >= #Zip_Max32 Or lang >= #Zip_Max32)
  FillMemory(*k, 160)
  If z64
    PokeL(*k, $06064B50) : PokeQ(*k + 4, 44) : PokeU(*k + 12, 3 << 8 | 45) : PokeU(*k + 14, 45)
    PokeQ(*k + 24, zahl) : PokeQ(*k + 32, zahl) : PokeQ(*k + 40, lang) : PokeQ(*k + 48, ab)
    PokeL(*k + 56, $07064B50) : PokeQ(*k + 64, ab + lang) : PokeL(*k + 72, 1)
    ZipRaus(*z, *k, 76)
    FillMemory(*k, 160)
  EndIf
  *u = UTF8(kommentar) : n = MinI(MemorySize(*u) - 1, 1000)
  PokeL(*k, $06054B50) : PokeU(*k + 8, MinI(zahl, $FFFF)) : PokeU(*k + 10, MinI(zahl, $FFFF))
  PokeL(*k + 12, MinI(lang, #Zip_Max32)) : PokeL(*k + 16, MinI(ab, #Zip_Max32)) : PokeU(*k + 20, n)
  ZipRaus(*z, *k, 22) : ZipRaus(*z, *u, n)
  FreeMemory(*u) : FreeMemory(*k)
  ProcedureReturn ZipSpuelen(*z)
EndProcedure

; --- Zurücklesen -------------------------------------------------------------------------------------------------------
; Liest die fertige Datei Eintrag für Eintrag und vergleicht mit dem, was beim Packen gezählt wurde. Zaehler läuft über die Rohgröße.
Procedure.i ZipPruefen(*z.ZipSchreiber, pfad.s)
  Protected fd = SysOeffnenLesen(pfad), s.ZStrom, st.SysStat, ok = #True, n, k, rest.q, crc.q, roh.q, r, da, wo.q
  If fd < 0 : ProcedureReturn #False : EndIf
  If ZlibLesenNeu(@s, -15, ZlibVersion(), SizeOf(ZStrom)) <> 0 : SysClose(fd) : ProcedureReturn #False : EndIf
  If SysFstat(fd, @st) <> 0 Or st\Groesse <> ZipPos(*z) : ok = #False : EndIf
  ForEach *z\E()
    If Not ok Or (*z\Halt And *z\Halt\i) : ok = #False : Break : EndIf
    With *z\E()
      If ZipPRead(fd, *z\Ein, 30, \Versatz) <> 30 Or PeekL(*z\Ein) <> $04034B50 Or PeekU(*z\Ein + 8) <> \Methode Or PeekL(*z\Ein + 14) & $FFFFFFFF <> \Crc : ok = #False : Break : EndIf
      wo = \Versatz + 30 + PeekU(*z\Ein + 26) + PeekU(*z\Ein + 28) : rest = \Gepackt : crc = 0 : roh = 0 : r = 0
      If \Methode : ZlibLesenVonVorn(@s) : EndIf
      While rest > 0
        If *z\Halt And *z\Halt\i : ok = #False : Break : EndIf
        n = ZipPRead(fd, *z\Ein, MinI(rest, #Zip_Block), wo) : If n <= 0 : ok = #False : Break : EndIf
        rest - n : wo + n : da = 0
        If \Methode = 0
          crc = ZlibCrc(crc, *z\Ein, n) & $FFFFFFFF : roh + n : da = n
        Else
          s\next_in = *z\Ein : s\avail_in = n
          Repeat
            s\next_out = *z\Mini : s\avail_out = MemorySize(*z\Mini)
            r = ZlibLesen(@s, 0) : k = MemorySize(*z\Mini) - s\avail_out
            crc = ZlibCrc(crc, *z\Mini, k) & $FFFFFFFF : roh + k : da + k
            If r <> 0 And r <> 1 And r <> -5 : ok = #False : Break : EndIf       ; -5 = braucht mehr Eingabe
          Until s\avail_out > 0 Or r = 1
        EndIf
        If Not ok : Break : EndIf
        ZipWeiter(*z, da)
      Wend
      If ok And (crc <> \Crc Or roh <> \Groesse Or (\Methode And r <> 1)) : ok = #False : EndIf
    EndWith
  Next
  If ok                                                      ; das Verzeichnis am Ende
    wo = *z\VerzAb : crc = 0 : rest = 0
    ForEach *z\E()
      If ZipPRead(fd, *z\Ein, 46, wo) <> 46 : ok = #False : Break : EndIf
      n = 46 + PeekU(*z\Ein + 28) + PeekU(*z\Ein + 30)
      If ZipPRead(fd, *z\Ein, n, wo) <> n : ok = #False : Break : EndIf
      crc = ZlibCrc(crc, *z\Ein, n) & $FFFFFFFF : wo + n
    Next
    If crc <> *z\VerzCrc : ok = #False : EndIf
  EndIf
  ZlibLesenEnde(@s) : SysClose(fd)
  ProcedureReturn ok
EndProcedure

; Kommentar am Ende eines ZIP, "" = keiner oder kein vollständiges ZIP
Procedure.s ZipKommentar(pfad.s)
  Protected fd = SysOeffnenLesen(pfad), st.SysStat, *p, n, i, k.s
  If fd < 0 : ProcedureReturn "" : EndIf
  If SysFstat(fd, @st) = 0 And SysTyp(@st) = #SYS_S_IFREG And st\Groesse >= 22
    n = MinI(st\Groesse, 1022) : *p = AllocateMemory(n)
    If ZipPRead(fd, *p, n, st\Groesse - n) = n
      For i = n - 22 To 0 Step -1
        If PeekL(*p + i) = $06054B50 And PeekU(*p + i + 20) = n - i - 22
          If n - i > 22 : k = PeekS(*p + i + 22, n - i - 22, #PB_UTF8 | #PB_ByteLength) : EndIf
          Break
        EndIf
      Next
    EndIf
    FreeMemory(*p)
  EndIf
  SysClose(fd)
  ProcedureReturn k
EndProcedure
