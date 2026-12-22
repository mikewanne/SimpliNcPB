; verknuepfung.pbi – eigene Programme in der Werkzeugleiste: reine Listenlogik (Claude, 22.12.2026; ohne Oberfläche)
; Einträge anderer Systeme bleiben gespeichert, werden aber nicht gezeigt. Fehlende Programme verschwinden nur aus der Anzeige.
EnableExplicit

Structure Verknuepfung
  System.s                  ; "mac" | "linux"
  Name.s
  Pfad.s                    ; .app, .desktop oder ausführbare Datei
  Gemeldet.i                ; auf das Fehlen wurde schon hingewiesen
EndStructure

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  #VK_SYSTEM$ = "mac"
CompilerElse
  #VK_SYSTEM$ = "linux"
CompilerEndIf

; Laufwerke, die einfach abgezogen sein können: kein Hinweis auf fehlende Programme
Procedure.i VkWechsellaufwerk(pfad.s)
  Protected i
  For i = 1 To 4
    If StartsWith(pfad, StringField("/Volumes/|/media/|/mnt/|/run/media/", i, "|")) : ProcedureReturn #True : EndIf
  Next
  ProcedureReturn #False
EndProcedure

Procedure.s VkName(pfad.s)                                 ; Name aus dem Pfad, falls das System keinen nennt
  Protected n.s = PfadName(pfad)
  If LCase(Right(n, 4)) = ".app" : n = Left(n, Len(n) - 4) : EndIf
  If LCase(Right(n, 8)) = ".desktop" : n = Left(n, Len(n) - 8) : EndIf
  ProcedureReturn n
EndProcedure

Procedure.i VkFinden(List v.Verknuepfung(), system.s, pfad.s)     ; #True: v() steht auf dem Eintrag
  ForEach v()
    If v()\System = system And v()\Pfad = pfad : ProcedureReturn #True : EndIf
  Next
  ProcedureReturn #False
EndProcedure

; #False, wenn es den Eintrag schon gibt
Procedure.i VkDazu(List v.Verknuepfung(), system.s, name.s, pfad.s)
  If pfad = "" Or VkFinden(v(), system, pfad) : ProcedureReturn #False : EndIf
  LastElement(v()) : AddElement(v())
  v()\System = system : v()\Pfad = pfad : v()\Name = IIfS(Bool(Trim(name) = ""), VkName(pfad), Trim(name)) : v()\Gemeldet = #False
  ProcedureReturn #True
EndProcedure

Procedure.i VkWeg(List v.Verknuepfung(), system.s, pfad.s)
  If Not VkFinden(v(), system, pfad) : ProcedureReturn #False : EndIf
  DeleteElement(v())
  ProcedureReturn #True
EndProcedure

; Tauscht mit dem nächsten Eintrag desselben Systems darüber (-1) oder darunter (+1), der sichtbar ist (nicht in fehlt())
Procedure.i VkSchieben(List v.Verknuepfung(), system.s, pfad.s, richtung.i, Map fehlt.i())
  Protected *eins, *zwei
  If Not VkFinden(v(), system, pfad) : ProcedureReturn #False : EndIf
  *eins = @v()
  Repeat
    If richtung < 0
      If PreviousElement(v()) = 0 : ProcedureReturn #False : EndIf
    Else
      If NextElement(v()) = 0 : ProcedureReturn #False : EndIf
    EndIf
  Until v()\System = system And Not FindMapElement(fehlt(), v()\Pfad)
  *zwei = @v()
  SwapElements(v(), *eins, *zwei)
  ProcedureReturn #True
EndProcedure

; Ergebnis einer Prüfung übernehmen: fehlt() enthält die Pfade ohne Programm. Rückgabe: Namen, auf die jetzt (einmal) hinzuweisen
; ist, durch Komma getrennt. *geaendert = #True: speichern.
Procedure.s VkGeprueft(List v.Verknuepfung(), system.s, Map fehlt.i(), *geaendert.Integer)
  Protected t.s
  *geaendert\i = #False
  ForEach v()
    If v()\System <> system : Continue : EndIf
    If FindMapElement(fehlt(), v()\Pfad)
      If Not v()\Gemeldet And Not VkWechsellaufwerk(v()\Pfad)
        v()\Gemeldet = #True : *geaendert\i = #True
        t + IIfS(Bool(t = ""), "", ", ") + "„" + v()\Name + "“"
      EndIf
    ElseIf v()\Gemeldet
      v()\Gemeldet = #False : *geaendert\i = #True
    EndIf
  Next
  ProcedureReturn t
EndProcedure
