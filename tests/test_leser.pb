; Tests für leser.pbi, eintraege.pbi (Muster/Filter) und anordnung.pbi (AnoAnteileDrei):
; Ordner lesen, versteckte Dateien, Links, Fehlerfälle, Groß/klein im Dateisystem und Grenzwerte.
; Alles liegt in einem Wegwerf-Ordner unter GetTemporaryDirectory() mit Präfix simplinc-pb-leser-.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/eintraege.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/kern/leser.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/anordnung.pbi"
PureUnitOptions(ThreadOnly, MainCode)

Global W.s, ShCode.i

; --- Helfer ----------------------------------------------------------------------------------------------------------
Procedure Gleich(ist.s, soll.s, was.s)
  Assert(Bool(ist = soll), was + ": ist [" + ist + "] soll [" + soll + "]")
EndProcedure

Procedure Datei(rel.s, inhalt.s = "")
  Protected f = CreateFile(#PB_Any, W + "/" + rel)
  Assert(Bool(f <> 0), "anlegen: " + rel)
  If f : WriteString(f, inhalt, #PB_UTF8) : CloseFile(f) : EndIf
EndProcedure

Procedure.s Sh(befehl.s)
  Protected p = RunProgram("/bin/sh", "-c " + Chr(34) + befehl + " 2>&1" + Chr(34), "", #PB_Program_Open | #PB_Program_Read | #PB_Program_Hide), s.s
  ShCode = -1
  If p = 0 : ProcedureReturn "nicht startbar" : EndIf
  While ProgramRunning(p) Or AvailableProgramOutput(p)
    If AvailableProgramOutput(p) : s + ReadProgramString(p) + #LF$ : Else : Delay(5) : EndIf
  Wend
  ShCode = ProgramExitCode(p)
  CloseProgram(p)
  ProcedureReturn s
EndProcedure

; Ordnerinhalt über LeserLesen, sortiert: „D name|F name|L name“; bei Fehler "" und *fehler\s gesetzt
Procedure.s Lesen(pfad.s, versteckt.i, *fehler.String)
  Protected *a.LeseAuftrag = AllocateStructure(LeseAuftrag), aus.s, NewList z.s()
  *a\Pfad = pfad
  *a\Versteckte = versteckt
  LeserLesen(*a)
  *fehler\s = *a\Fehler
  If *fehler\s = ""
    ForEach *a\Eintraege()
      Select *a\Eintraege()\Typ
        Case #Typ_Ordner : AddElement(z()) : z() = "D " + *a\Eintraege()\Name
        Case #Typ_Datei : AddElement(z()) : z() = "F " + *a\Eintraege()\Name
        Case #Typ_Link : AddElement(z()) : z() = "L " + *a\Eintraege()\Name
        Default : AddElement(z()) : z() = "? " + *a\Eintraege()\Name
      EndSelect
    Next
    SortList(z(), #PB_Sort_Ascending)
    ForEach z() : aus + IIfS(Bool(aus <> ""), "|", "") + z() : Next
  EndIf
  FreeStructure(*a)
  ProcedureReturn aus
EndProcedure

; --- Rahmen ----------------------------------------------------------------------------------------------------------
ProcedureUnitBefore Ordner()
  W = PfadNormal(GetTemporaryDirectory()) + "/simplinc-pb-leser-" + Hex(Random($7FFFFFFF)) + Hex(ElapsedMilliseconds())
  Assert(Bool(CreateDirectory(W) <> 0), "Wegwerf-Ordner")
  W = SysEchterPfad(W)
EndProcedureUnit

ProcedureUnitAfter Aufraeumen()
  If FindString(W, "simplinc-pb-leser-")
    Sh("chmod -R u+rwx " + PfadArg(W))
    DeleteDirectory(W, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  EndIf
EndProcedureUnit

; === LeserLesen ==========================================================================================================
ProcedureUnit Normaler_Ordner_mit_und_ohne_Versteckte()
  Protected s.s, fehler.String
  CreateDirectory(W + "/ord") : CreateDirectory(W + "/ord/unter") : CreateDirectory(W + "/ord/.versteckt")
  Datei("ord/a.txt", "A") : Datei("ord/.geheim", "G") : Datei("ord/unter/b.txt", "B")
  s = Lesen(W + "/ord", #False, @fehler)
  Gleich(fehler\s, "", "ohne Versteckte kein Fehler")
  Gleich(s, "D unter|F a.txt", "versteckte Datei und Ordner ausgelassen")
  s = Lesen(W + "/ord", #True, @fehler)
  Gleich(fehler\s, "", "mit Versteckten kein Fehler")
  Gleich(s, "D .versteckt|D unter|F .geheim|F a.txt", "versteckte Datei und Ordner dabei")
EndProcedureUnit

ProcedureUnit Fehlender_Ordner_und_Datei_statt_Ordner()
  Protected s.s, fehler.String
  Datei("datei.txt", "x")
  s = Lesen(W + "/gibtsnicht", #False, @fehler)
  Assert(fehler\s <> "", "fehlender Ordner liefert Fehlertext: [" + fehler\s + "]")
  Gleich(s, "", "keine Einträge bei fehlendem Ordner")
  s = Lesen(W + "/datei.txt", #False, @fehler)
  Assert(fehler\s <> "", "Datei statt Ordner liefert Fehlertext: [" + fehler\s + "]")
  Gleich(s, "", "keine Einträge bei Datei statt Ordner")
EndProcedureUnit

ProcedureUnit Link_auf_Ordner_ist_Ordner()
  Protected s.s, fehler.String
  CreateDirectory(W + "/zielordner")
  Datei("ziel.txt", "Z")
  Assert(SysSymlink(W + "/zielordner", W + "/linkordner") = 0, "Link auf Ordner angelegt")
  Assert(SysSymlink(W + "/ziel.txt", W + "/linkdatei") = 0, "Link auf Datei angelegt")
  s = Lesen(W, #False, @fehler)
  Gleich(fehler\s, "", "kein Fehler")
  Gleich(s, "D linkordner|D zielordner|F ziel.txt|L linkdatei", "Link auf Ordner ist #Typ_Ordner, Link auf Datei bleibt #Typ_Link")
EndProcedureUnit

ProcedureUnit Ordner_ohne_Leserecht_meldet_Fehler()
  Protected s.s, fehler.String
  If Trim(Sh("id -u")) = "0" : Assert(#True, "als root übersprungen") : ProcedureReturn : EndIf
  CreateDirectory(W + "/gesperrt")
  Datei("gesperrt/geheim.txt", "G")
  Sh("chmod 000 " + PfadArg(W + "/gesperrt"))
  s = Lesen(W + "/gesperrt", #False, @fehler)
  Sh("chmod 700 " + PfadArg(W + "/gesperrt"))
  Assert(fehler\s <> "", "gesperrter Ordner liefert Fehlertext: [" + fehler\s + "]")
  Gleich(s, "", "keine Einträge bei gesperrtem Ordner")
EndProcedureUnit

ProcedureUnit Foto_und_foto_nebeneinander()
  Protected s.s, fehler.String
  CreateDirectory(W + "/fall")
  Datei("fall/Foto", "1")
  If FileSize(W + "/fall/foto") <> -1
    Assert(#True, "Laufwerk unterscheidet Groß/klein nicht – Test übersprungen")
    ProcedureReturn
  EndIf
  Datei("fall/foto", "2")
  s = Lesen(W + "/fall", #False, @fehler)
  Gleich(fehler\s, "", "kein Fehler")
  Assert(Bool(Contains(s, "F Foto") And Contains(s, "F foto")) And Bool(CountString(s, "|") = 1), "beide Namen sichtbar: " + s)
EndProcedureUnit

; === Muster und Filter ===================================================================================================
ProcedureUnit Muster_und_Filter_gleiche_Ergebnisse()
  Protected Dim namen.s(5), Dim muster.s(9)
  Protected i.i, j.i, joker.i, m.s, a.i, b.i
  namen(0) = "Foto.jpg" : namen(1) = "Urlaubsfoto.JPG" : namen(2) = "Größe.txt"
  namen(3) = "abc" : namen(4) = "[abc]" : namen(5) = ""
  muster(0) = "" : muster(1) = "   " : muster(2) = "foto" : muster(3) = "FOTO" : muster(4) = "*.jpg"
  muster(5) = "a?c" : muster(6) = "*" : muster(7) = "?" : muster(8) = "grö" : muster(9) = "[abc]"
  For i = 0 To 5
    For j = 0 To 9
      joker = 0
      m = EtrMuster(muster(j), @joker)
      If m = ""                               ; leer = alles, das fängt EtrFilterPasst selbst ab (wie liste.pbi)
        Assert(EtrFilterPasst(namen(i), muster(j)), "leeres Muster passt auf [" + namen(i) + "]")
      Else
        a = EtrMusterPasst(LCase(namen(i)), m, joker)
        b = EtrFilterPasst(namen(i), muster(j))
        Assert(Bool(a = b), "Muster [" + muster(j) + "] auf [" + namen(i) + "]: Muster=" + Str(a) + " Filter=" + Str(b))
      EndIf
    Next
  Next
  Assert(EtrFilterPasst("Urlaubsfoto.JPG", "foto"), "enthält, ohne Groß/klein")
  Assert(EtrFilterPasst("Urlaubsfoto.JPG", "*.jpg"), "Joker über den ganzen Namen")
  Assert(EtrFilterPasst("abc", "   "), "leeres Muster passt auf alles")
  Assert(Bool(Not EtrFilterPasst("abc", "a?d")), "? passt nicht auf c")
EndProcedureUnit

; === AnoAnteileDrei ======================================================================================================
ProcedureUnit Anteile_Drei_Grenzwerte()
  Protected i.i, o.d, m.d
  Protected Dim vorO.d(3), Dim vorM.d(3)
  vorO(0) = 0.99 : vorM(0) = 0.99
  vorO(1) = 0.5 : vorM(1) = 0.5
  vorO(2) = -1 : vorM(2) = 0.3
  vorO(3) = 0.94 : vorM(3) = 0.05
  For i = 0 To 3
    o = vorO(i) : m = vorM(i)
    AnoAnteileDrei(@o, @m)
    Assert(Bool(o >= #ANO_MIN_ANTEIL And m >= #ANO_MIN_ANTEIL), "Fall " + Str(i) + ": beide >= 0.06, ist " + StrD(o, 4) + "/" + StrD(m, 4))
    Assert(Bool(o + m <= 0.94 + 0.0001), "Fall " + Str(i) + ": Summe <= 0.94, ist " + StrD(o + m, 6))
  Next
EndProcedureUnit
