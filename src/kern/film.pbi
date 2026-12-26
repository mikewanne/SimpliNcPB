; film.pbi – Videos und Musik in NC: was geht, Zeiten, Sprünge, nächstes Bild (Claude, 26.12.2026; PLAN.md „Betrachter in NC“)
; Ohne Oberfläche und ohne globalen Zustand außer FilmAn. Den Player selbst liefert plattform/film.pbi.
; Braucht vorschau.pbi (#Vor_End…).
;
;   FilmGeht(endung)                 #True = einen Versuch in NC wert; sonst öffnet gleich das Programm des Systems
;   FilmNurTon(endung)               #True = Musik, kein Bild zu erwarten
;   FilmZeit(sekunden)               "0:07", "12:34", "1:02:03"; unbekannt (< 0) = "–:––"
;   FilmZiel(zeit, dauer, schritt)   Sprung um schritt Sekunden, bleibt im Film
;   FilmStelle(x, x0, breite, dauer) Mauslage in der Zeitleiste → Sekunden
;   FilmSpieltAb(zeit, dauer)        Start nach dem Ende: wieder von vorn
;   GifBilder(*p, laenge, @b, @h)   zählt die Einzelbilder eines GIF, ohne eins zu entpacken; 0 = kein GIF
;   GifPasst(b, h, bilder)           passen alle Einzelbilder in den Speicher, den wir dafür hergeben?
EnableExplicit

Global FilmAn.i = #True              ; Einstellung „Videos und Musik in NC abspielen“; auch der Thread des Doppelklicks liest sie

#Film_Sprung = 10                    ; Sekunden je Pfeiltaste
#Gif_MaxSpeicher = 268435456         ; 256 MB für alle Einzelbilder zusammen
; Das kann der Player von macOS. Alles andere geht dort gleich an das Programm des Systems.
#Film_EndMac$ = "|mp4|m4v|mov|mpg|mpeg|3gp|mp3|m4a|m4b|aac|wav|flac|aif|aiff|caf|"
#Film_EndTon$ = "|mp3|m4a|m4b|aac|wav|flac|ogg|oga|opus|aif|aiff|wma|mid|midi|caf|"

Procedure.i FilmGeht(endung.s)
  Protected e.s = "|" + LCase(Trim(endung, "|")) + "|"
  If Not FilmAn Or e = "||" Or FindString(#Vor_EndMedien$, e) = 0 : ProcedureReturn #False : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    ProcedureReturn Bool(FindString(#Film_EndMac$, e) > 0)
  CompilerElse
    ProcedureReturn Bool(e <> "|mid|" And e <> "|midi|")            ; GStreamer kennt je nach System mehr oder weniger: probieren
  CompilerEndIf
EndProcedure

Procedure.i FilmNurTon(endung.s)
  ProcedureReturn Bool(Trim(endung, "|") <> "" And FindString(#Film_EndTon$, "|" + LCase(Trim(endung, "|")) + "|") > 0)
EndProcedure

Procedure.s FilmZeit(sekunden.d)
  Protected s.q
  If IsNAN(sekunden) Or IsInfinity(sekunden) Or sekunden < 0 : ProcedureReturn "–:––" : EndIf
  s = Int(sekunden)
  If s >= 3600 : ProcedureReturn Str(s / 3600) + ":" + RSet(Str((s / 60) % 60), 2, "0") + ":" + RSet(Str(s % 60), 2, "0") : EndIf
  ProcedureReturn Str(s / 60) + ":" + RSet(Str(s % 60), 2, "0")
EndProcedure

Procedure.d FilmZiel(zeit.d, dauer.d, schritt.d)
  Protected z.d = MaxD(0, zeit) + schritt
  If z < 0 : z = 0 : EndIf
  If dauer > 0 And z > dauer - 0.2 : z = MaxD(0, dauer - 0.2) : EndIf      ; kurz vor dem Ende: es soll noch etwas zu sehen sein
  ProcedureReturn z
EndProcedure

Procedure.d FilmStelle(x.d, x0.d, breite.d, dauer.d)
  If dauer <= 0 Or breite <= 0 : ProcedureReturn 0 : EndIf
  ProcedureReturn ClampD((x - x0) / breite, 0, 1) * dauer
EndProcedure

Procedure.d FilmSpieltAb(zeit.d, dauer.d)
  If dauer > 0 And zeit >= dauer - 0.15 : ProcedureReturn 0 : EndIf
  ProcedureReturn MaxD(0, zeit)
EndProcedure

Procedure.i GifPasst(b.q, h.q, bilder.q)
  If b < 1 Or h < 1 Or bilder < 2 Or b > 20000 Or h > 20000 Or bilder > 20000 : ProcedureReturn #False : EndIf
  ProcedureReturn Bool(b * h * 4 * bilder <= #Gif_MaxSpeicher)
EndProcedure

; Läuft nur über die Blockgrenzen. Abgeschnittene oder kaputte Dateien: was bis dahin da war.
Procedure.i GifBilder(*p, laenge.q, *b.Integer, *h.Integer)
  Protected i.q, n, a
  *b\i = 0 : *h\i = 0
  If *p = 0 Or laenge < 13 : ProcedureReturn 0 : EndIf
  If PeekS(*p, 4, #PB_Ascii) <> "GIF8" : ProcedureReturn 0 : EndIf
  *b\i = PeekU(*p + 6) : *h\i = PeekU(*p + 8) : a = PeekA(*p + 10) : i = 13
  If a & $80 : i + (3 << ((a & 7) + 1)) : EndIf
  While i < laenge
    Select PeekA(*p + i)
      Case $21 : i + 2                                                ; Erweiterung: Kennung, dann Unterblöcke
      Case $2C
        If i + 10 >= laenge : Break : EndIf
        n + 1 : a = PeekA(*p + i + 9) : i + 11                        ; dahinter schon das Byte „LZW-Breite“
        If a & $80 : i + (3 << ((a & 7) + 1)) : EndIf
      Default : Break                                                 ; $3B = Ende
    EndSelect
    While i < laenge And PeekA(*p + i) : i + 1 + PeekA(*p + i) : Wend
    i + 1
  Wend
  ProcedureReturn n
EndProcedure
