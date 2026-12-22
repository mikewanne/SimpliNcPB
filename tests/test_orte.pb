; Tests für orte.pbi (nur lesend; df auf dem Temp-Ordner)
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/orte.pbi"

ProcedureUnit Df_normale_Zeile()
  Protected frei.q, gesamt.q
  Protected a.s = "Filesystem   1024-blocks      Used Available Capacity  Mounted on" + #LF$ +
                  "/dev/disk3s5   482797652 388756108  61962212    87%    /System/Volumes/Data" + #LF$
  Assert(OrtDfAuswerten(a, @frei, @gesamt))
  Assert(frei = 61962212 * 1024 And gesamt = 482797652 * 1024)
EndProcedureUnit

ProcedureUnit Df_Leerzeichen_in_Namen()
  Protected frei.q, gesamt.q
  Protected a.s = "Filesystem 1024-blocks Used Available Capacity Mounted on" + #LF$ +
                  "map auto home   100   40   60    40%    /Volumes/USB Karte mit 5% Rabatt" + #LF$
  Assert(OrtDfAuswerten(a, @frei, @gesamt), "erstes %-Feld zählt")
  Assert(frei = 60 * 1024 And gesamt = 100 * 1024)
EndProcedureUnit

ProcedureUnit Df_Unfug_wird_abgelehnt()
  Protected frei.q = -1, gesamt.q = -1
  Assert(Not OrtDfAuswerten("", @frei, @gesamt))
  Assert(Not OrtDfAuswerten("nur Kopf" + #LF$, @frei, @gesamt))
  Assert(Not OrtDfAuswerten("Kopf" + #LF$ + "x 1 2 3" + #LF$, @frei, @gesamt), "ohne %")
  Assert(Not OrtDfAuswerten("Kopf" + #LF$ + "x a b c 5% /" + #LF$, @frei, @gesamt), "keine Zahlen")
  Assert(frei = -1 And gesamt = -1, "bei Fehler unverändert")
EndProcedureUnit

ProcedureUnit Df_echt_auf_Temp()
  Protected frei.q, gesamt.q
  Assert(OrtFreiErmitteln(GetTemporaryDirectory(), @frei, @gesamt))
  Assert(gesamt > 0 And frei > 0 And frei <= gesamt)
EndProcedureUnit

ProcedureUnit Orte_und_Laufwerke()
  NewList o.Ort()
  Protected heim = #False, wurzel = #False, ort = #False
  OrtStandard(o())
  OrtLaufwerke(o())
  ForEach o()
    If o()\Name = "Persönlicher Ordner" And o()\Pfad = GetHomeDirectory() And o()\Gruppe = #Gruppe_Orte : heim = #True : EndIf
    If o()\Pfad = "/" And o()\Gruppe = #Gruppe_Laufwerke : wurzel = #True : EndIf
    If o()\Pfad = "/" And o()\Gruppe = #Gruppe_Orte And o()\Name = "Wurzelverzeichnis" : ort = #True : EndIf
    Assert(Left(o()\Name, 1) <> ".", "keine versteckten Laufwerke")
  Next
  Assert(heim, "Persönlicher Ordner vorhanden")
  Assert(wurzel, "Startlaufwerk zeigt auf /")
  Assert(ort, "Wurzelverzeichnis steht bei den Orten")
EndProcedureUnit

ProcedureUnit Cloud_Namen_und_Laufwerk_Signatur()
  Assert(OrtCloudName("GoogleDrive-mike@example.com") = "Google Drive (mike@example.com)")
  Assert(OrtCloudName("OneDrive-Personal") = "OneDrive")
  Assert(OrtCloudName("OneDrive-Firma") = "OneDrive (Firma)")
  Assert(OrtCloudName("Dropbox") = "Dropbox")
  Assert(OrtCloudName("Nextcloud-Privat") = "Nextcloud")
  Assert(OrtCloudName("EigeneCloud") = "EigeneCloud")
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS                 ; Linux: ohne eingehängte Datenträger zu Recht leer
    Assert(OrtLaufwerkeSignatur() <> "", "Laufwerks-Signatur nicht leer")
  CompilerEndIf
  Assert(OrtLaufwerkeSignatur() = OrtLaufwerkeSignatur(), "Laufwerks-Signatur gleichbleibend")
EndProcedureUnit
