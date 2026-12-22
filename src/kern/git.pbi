; git.pbi – Git-Stand eines Ordners als reiner Text (SimpliNC PB). Keine Prozessaufrufe, keine GUI.
; Den Aufruf von git macht der Aufrufer. Alle Prozeduren beginnen mit "Git".
;
;   GitWurzel(pfad)           "/a/repo/src" → "/a/repo" (Ordner oder Datei .git), sonst ""
;   GitAuswerten(text, *g)    Ausgabe von "git status --porcelain=v2 --branch" → GitStand
;   GitKurztext(*g)           "main ↑2 ↓1 ⚠1 ●3", ohne Zweig ""
;   GitLangtext(*g)           "3 geändert, 1 neu, 2 Commits voraus" oder "alles gesichert", ohne Zweig ""

EnableExplicit
XIncludeFile "pfade.pbi"

#GIT_EBENEN = 40                    ; so viele Ordner prüft GitWurzel höchstens (den Startordner mitgezählt)

Structure GitStand
  Wurzel.s
  Zweig.s
  Fern.s
  Voraus.i
  Zurueck.i
  Geaendert.i
  Neu.i
  Konflikte.i
  Fehler.s
EndStructure

; Von pfad nach oben bis zum ersten Ordner mit einem Eintrag ".git". Bei Worktrees und Submodulen ist ".git" eine Datei.
Procedure.s GitWurzel(pfad.s)
  Protected ordner.s = PfadNormal(pfad), eltern.s, i.i
  For i = 1 To #GIT_EBENEN
    If ordner = "" : Break : EndIf
    If FileSize(PfadVerbinden(ordner, ".git")) <> -1 : ProcedureReturn ordner : EndIf
    eltern = PfadEltern(ordner)
    If eltern = ordner : Break : EndIf
    ordner = eltern
  Next
  ProcedureReturn ""
EndProcedure

; Eine Zeile der Ausgabe in den Stand übernehmen.
Procedure GitZeile(zeile.s, *g.GitStand)
  Protected wert.s
  Select Left(zeile, 2)
    Case "1 ", "2 " : *g\Geaendert + 1
    Case "u "       : *g\Konflikte + 1
    Case "? "       : *g\Neu + 1
    Case "# "
      If Left(zeile, 14) = "# branch.head "
        wert = Mid(zeile, 15)
        If wert = "(detached)" : wert = "ohne Zweig" : EndIf
        *g\Zweig = wert
      ElseIf Left(zeile, 18) = "# branch.upstream "
        *g\Fern = Mid(zeile, 19)
      ElseIf Left(zeile, 12) = "# branch.ab "
        *g\Voraus = Val(Mid(StringField(zeile, 3, " "), 2))     ; "+2" → 2
        *g\Zurueck = Val(Mid(StringField(zeile, 4, " "), 2))    ; "-1" → 1
      EndIf
  EndSelect
EndProcedure

; Wertet die ganze Ausgabe aus. Alles außer Wurzel wird vorher geleert, damit nichts vom alten Stand stehen bleibt.
; Die Zeilen werden in einem Durchgang gesucht (StringField je Zeile wäre bei vielen Dateien quadratisch langsam).
Procedure GitAuswerten(text.s, *g.GitStand)
  Protected *z.Character = @text, *anfang = @text, zeile.s, ende.i
  *g\Zweig = "" : *g\Fern = "" : *g\Fehler = ""
  *g\Voraus = 0 : *g\Zurueck = 0 : *g\Geaendert = 0 : *g\Neu = 0 : *g\Konflikte = 0
  If *z = 0 : ProcedureReturn : EndIf
  Repeat
    If *z\c = 10 Or *z\c = 0
      ende = *z\c
      zeile = PeekS(*anfang, (*z - *anfang) / SizeOf(Character))
      GitZeile(RTrim(zeile, #CR$), *g)
      *anfang = *z + SizeOf(Character)
    Else
      ende = 1
    EndIf
    *z + SizeOf(Character)
  Until ende = 0
EndProcedure

; Kurz für die Statuszeile: Zweig, dann nur das, was nicht 0 ist. ● zählt alle offenen Dateien, auch die Konflikte.
Procedure.s GitKurztext(*g.GitStand)
  Protected aus.s = *g\Zweig, offen.i = *g\Geaendert + *g\Neu + *g\Konflikte
  If aus = "" : ProcedureReturn "" : EndIf
  If *g\Voraus > 0 : aus + " ↑" + Str(*g\Voraus) : EndIf
  If *g\Zurueck > 0 : aus + " ↓" + Str(*g\Zurueck) : EndIf
  If *g\Konflikte > 0 : aus + " ⚠" + Str(*g\Konflikte) : EndIf
  If offen > 0 : aus + " ●" + Str(offen) : EndIf
  ProcedureReturn aus
EndProcedure

; Hängt ein Stück mit ", " an.
Procedure.s GitDazu(bisher.s, stueck.s)
  If bisher = "" : ProcedureReturn stueck : EndIf
  ProcedureReturn bisher + ", " + stueck
EndProcedure

; "1 Commit" / "2 Commits"
Procedure.s GitAnzahl(n.i, einzahl.s, mehrzahl.s)
  If n = 1 : ProcedureReturn "1 " + einzahl : EndIf
  ProcedureReturn Str(n) + " " + mehrzahl
EndProcedure

; Deutscher Satzteil. Ohne Zweig ist nichts bekannt, dann "" (nicht "alles gesichert").
Procedure.s GitLangtext(*g.GitStand)
  Protected aus.s
  If *g\Zweig = "" : ProcedureReturn "" : EndIf
  If *g\Konflikte > 0 : aus = GitDazu(aus, GitAnzahl(*g\Konflikte, "Konflikt", "Konflikte")) : EndIf
  If *g\Geaendert > 0 : aus = GitDazu(aus, Str(*g\Geaendert) + " geändert") : EndIf
  If *g\Neu > 0 : aus = GitDazu(aus, Str(*g\Neu) + " neu") : EndIf
  If *g\Voraus > 0 : aus = GitDazu(aus, GitAnzahl(*g\Voraus, "Commit", "Commits") + " voraus") : EndIf
  If *g\Zurueck > 0 : aus = GitDazu(aus, GitAnzahl(*g\Zurueck, "Commit", "Commits") + " zurück") : EndIf
  If aus = "" : ProcedureReturn "alles gesichert" : EndIf
  ProcedureReturn aus
EndProcedure
