; menueordnung.pbi – Reihenfolge und Auswahl der Punkte im Rechtsklick-Menü (Claude, 23.12.2026; ohne Oberfläche)
; Gespeichert werden nur Schlüssel: folge() = Reihenfolge, aus() = ausgeblendete. Leere folge() = Reihenfolge ab Werk.
; Trennstriche heißen „-1“, „-2“ …. Punkte, die eine spätere Version mitbringt, kommen hinter ihren Nachbarn ab Werk.
EnableExplicit

Structure MoZeile
  Schluessel.s
  An.i
EndStructure

DataSection
  MoPunkte:
  Data.s "oeffnen", "Öffnen", "vorschau", "Vorschau", "info", "Anzeigen / Eigenschaften", "bearbeiten", "Bearbeiten", "umbenennen", "Umbenennen"
  Data.s "ausfuehrbar", "Ausführbar (bei Skripten und Programmen)", "imterminal", "Im Terminal ausführen (bei Skripten)", "-1", ""
  Data.s "kopieren", "Kopieren", "verschieben", "Verschieben", "zielverschieben", "Verschieben nach ›", "zielkopieren", "Kopieren nach ›"
  Data.s "umwandeln", "Umwandeln (bei Bildern und Videos)", "auswahlordner", "Neuer Ordner mit Auswahl", "rueckgaengig", "Rückgängig (nach dem Verschieben)", "-2", ""
  Data.s "loeschen", "Löschen", "-3", "", "pfad", "Pfad kopieren", "imordner", "In seinem Ordner zeigen (in der Suche)", "-4", ""
  Data.s "codex", "KI: Codex (wenn installiert)", "claude", "KI: Claude (wenn installiert)", "agy", "KI: Antigravity (wenn installiert)"
  Data.s "opencode", "KI: OpenCode (wenn installiert)", "pi", "KI: Pi (wenn installiert)", "-5", ""
  Data.s "neuedatei", "Neue Datei", "neuerordner", "Neuer Ordner"
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    Data.s "paket", "Paketinhalt zeigen (bei Programmen)"
  CompilerEndIf
  Data.s "link", "Symbolischen Link erstellen", "-6", "", "steg", "Seitenleiste, Aufträge, Einstellungen (ohne Mittelsteg)", "-7", ""
  Data.s "git", "Git › (in Git-Projekten)", "sortieren", "Sortieren nach ›", "-8", "", "anpassen", "Menü anpassen", "", ""
EndDataSection

Procedure.i MoIstStrich(schluessel.s)
  ProcedureReturn Bool(Left(schluessel, 1) = "-")
EndProcedure

Procedure MoStandard(List z.MoZeile())
  Protected s.s, t.s
  ClearList(z())
  Restore MoPunkte
  Repeat
    Read.s s : Read.s t
    If s = "" : Break : EndIf
    AddElement(z()) : z()\Schluessel = s : z()\An = #True
  ForEver
EndProcedure

Procedure.s MoTitel(schluessel.s)                              ; "" = unbekannt
  Protected s.s, t.s
  If MoIstStrich(schluessel) : ProcedureReturn "──────────" : EndIf
  Restore MoPunkte
  Repeat
    Read.s s : Read.s t
    If s = "" : ProcedureReturn "" : EndIf
    If s = schluessel : ProcedureReturn t : EndIf
  ForEver
EndProcedure

Procedure.i MoStelle(List z.MoZeile(), schluessel.s)           ; macht den Treffer zum laufenden Element, -1 = nicht da
  ForEach z() : If z()\Schluessel = schluessel : ProcedureReturn ListIndex(z()) : EndIf : Next
  ProcedureReturn -1
EndProcedure

; Gespeicherter Stand → vollständige Zeilen. Unbekanntes und Doppeltes fällt weg, Fehlendes kommt an seinen Platz ab Werk.
Procedure MoAufbauen(List folge.s(), List aus.s(), List z.MoZeile())
  Protected NewList std.MoZeile(), vor.s
  MoStandard(std()) : ClearList(z())
  ForEach folge()
    If MoTitel(folge()) = "" Or MoStelle(z(), folge()) >= 0 : Continue : EndIf
    LastElement(z()) : AddElement(z()) : z()\Schluessel = folge() : z()\An = #True
  Next
  If ListSize(z()) = 0
    CopyList(std(), z())
  Else
    ForEach std()
      If MoIstStrich(std()\Schluessel) : Continue : EndIf
      If MoStelle(z(), std()\Schluessel) < 0
        If vor = "" Or MoStelle(z(), vor) < 0 : ResetList(z()) : EndIf
        AddElement(z()) : z()\Schluessel = std()\Schluessel : z()\An = #True
      EndIf
      vor = std()\Schluessel
    Next
  EndIf
  ForEach aus() : If MoStelle(z(), aus()) >= 0 And Not MoIstStrich(aus()) : z()\An = #False : EndIf : Next
EndProcedure

; Zeilen → gespeicherter Stand. Abgewählte Trennstriche verschwinden ganz.
Procedure MoAblegen(List z.MoZeile(), List folge.s(), List aus.s())
  Protected NewList std.MoZeile(), gleich = #True
  ClearList(folge()) : ClearList(aus()) : MoStandard(std())
  ForEach z()
    If MoIstStrich(z()\Schluessel)
      If Not z()\An : Continue : EndIf
    ElseIf Not z()\An
      AddElement(aus()) : aus() = z()\Schluessel
    EndIf
    AddElement(folge()) : folge() = z()\Schluessel
  Next
  If ListSize(folge()) = ListSize(std())
    ForEach folge()
      SelectElement(std(), ListIndex(folge()))
      If std()\Schluessel <> folge() : gleich = #False : Break : EndIf
    Next
    If gleich : ClearList(folge()) : EndIf                     ; wie ab Werk: nichts merken, dann gelten spätere Verbesserungen
  EndIf
EndProcedure

; Verschiebt Zeile von auf den Platz nach (0 … Anzahl-1). Rückgabe: neuer Platz, -1 = geht nicht
Procedure.i MoVerschieben(List z.MoZeile(), von.i, nach.i)
  Protected *ziel
  If von < 0 Or von >= ListSize(z()) Or nach < 0 Or nach >= ListSize(z()) Or von = nach : ProcedureReturn -1 : EndIf
  *ziel = SelectElement(z(), nach) : SelectElement(z(), von)
  MoveElement(z(), IIfI(Bool(nach > von), #PB_List_After, #PB_List_Before), *ziel)
  ProcedureReturn nach
EndProcedure

; Neuer Trennstrich unter Zeile hinter (-1 = ganz oben). Rückgabe: sein Platz
Procedure.i MoStrichNeu(List z.MoZeile(), hinter.i)
  Protected n = 1
  While MoStelle(z(), "-" + Str(n)) >= 0 : n + 1 : Wend
  If hinter < 0 Or SelectElement(z(), hinter) = 0 : ResetList(z()) : EndIf
  AddElement(z()) : z()\Schluessel = "-" + Str(n) : z()\An = #True
  ProcedureReturn ListIndex(z())
EndProcedure
