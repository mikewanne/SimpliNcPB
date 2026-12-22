; leistenordnung.pbi – Reihenfolge und Ausblenden der Orte in der Seitenleiste (Claude, 22.12.2026; ohne Oberfläche)
; Schlüssel ist überall der normalisierte Pfad. Es werden nur Listen geändert, nie Dateien oder Ordner.
EnableExplicit

Procedure.i LoEnthaelt(List l.s(), pfad.s)
  pfad = PfadNormal(pfad)
  ForEach l()
    If PfadNormal(l()) = pfad : ProcedureReturn #True : EndIf
  Next
  ProcedureReturn #False
EndProcedure

; Sortiert die Einträge der Gruppe Orte nach der gemerkten Reihenfolge; unbekannte bleiben in ihrer Folge am Ende.
; Andere Gruppen behalten Platz und Folge.
Procedure LoOrdnen(List o.Ort(), List folge.s())
  Protected NewList alt.Ort(), NewList neu.Ort()
  ForEach o()
    If o()\Gruppe = #Gruppe_Orte : AddElement(alt()) : CopyStructure(@o(), @alt(), Ort) : EndIf
  Next
  If ListSize(alt()) < 2 Or ListSize(folge()) = 0 : ProcedureReturn : EndIf
  ForEach folge()
    ForEach alt()
      If PfadNormal(alt()\Pfad) = PfadNormal(folge())
        AddElement(neu()) : CopyStructure(@alt(), @neu(), Ort) : DeleteElement(alt()) : Break      ; der Rest bleibt übrig
      EndIf
    Next
  Next
  ForEach alt()
    AddElement(neu()) : CopyStructure(@alt(), @neu(), Ort)
  Next
  FirstElement(neu())
  ForEach o()
    If o()\Gruppe = #Gruppe_Orte : CopyStructure(@neu(), @o(), Ort) : NextElement(neu()) : EndIf
  Next
EndProcedure

; Setzt pfad in der Reihenfolge vor vorPfad ("" = ans Ende). o() sind alle vorhandenen Orte in der jetzigen Folge, auch
; ausgeblendete. Gemerkte Orte, die gerade fehlen (Cloud abgemeldet), behalten ihren Platz. Rückgabe: #True = geändert.
Procedure.i LoVerschieben(List o.Ort(), List folge.s(), pfad.s, vorPfad.s)
  Protected p.s = PfadNormal(pfad), v.s = PfadNormal(vorPfad), gefunden
  If vorPfad = "" : v = "" : EndIf
  If p = v : ProcedureReturn #False : EndIf
  ForEach o()
    If o()\Gruppe = #Gruppe_Orte
      If PfadNormal(o()\Pfad) = p : gefunden = #True : EndIf
      If Not LoEnthaelt(folge(), o()\Pfad) : LastElement(folge()) : AddElement(folge()) : folge() = PfadNormal(o()\Pfad) : EndIf
    EndIf
  Next
  If Not gefunden : ProcedureReturn #False : EndIf
  If v <> "" And Not LoEnthaelt(folge(), v) : ProcedureReturn #False : EndIf
  ForEach folge()
    If PfadNormal(folge()) = p : DeleteElement(folge()) : EndIf
  Next
  If v <> ""
    ForEach folge()
      If PfadNormal(folge()) = v : InsertElement(folge()) : folge() = p : ProcedureReturn #True : EndIf
    Next
  EndIf
  LastElement(folge()) : AddElement(folge()) : folge() = p
  ProcedureReturn #True
EndProcedure

; Blendet einen Ort aus (an = #False) oder wieder ein
Procedure LoZeigen(List aus.s(), pfad.s, an.i)
  Protected p.s = PfadNormal(pfad)
  ForEach aus()
    If PfadNormal(aus()) = p : DeleteElement(aus()) : EndIf
  Next
  If Not an : LastElement(aus()) : AddElement(aus()) : aus() = p : EndIf
EndProcedure

; Nimmt ausgeblendete Orte aus der Anzeigeliste. Rückgabe: Anzahl der entfernten.
Procedure.i LoAusblenden(List o.Ort(), List aus.s())
  Protected n
  If ListSize(aus()) = 0 : ProcedureReturn 0 : EndIf
  ForEach o()
    If o()\Gruppe = #Gruppe_Orte And LoEnthaelt(aus(), o()\Pfad) : DeleteElement(o()) : n + 1 : EndIf
  Next
  ProcedureReturn n
EndProcedure

; Breite der Seitenleiste aus der breitesten Zeile (Punkte)
Procedure.i LoBreite(breitesteZeile.i, fensterB.i)
  ProcedureReturn ClampI(breitesteZeile, 120, MinI(420, MaxI(160, fensterB - 340)))
EndProcedure

; Kantenlänge der Mittelsteg-Knöpfe bei „Automatisch“: nach Fensterhöhe, 32 bis 48 Punkte
Procedure.i LoKnopfGroesse(fensterH.i)
  ProcedureReturn ClampI(fensterH / 18, 32, 48)
EndProcedure
