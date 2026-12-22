; Tests für orte.pbi: Auswerfen (OrtDarfRaus) und Laufwerksliste (OrtLaufwerke)
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/orte.pbi"

ProcedureUnit OrtDarfRaus_externe_Platte()
  Protected start.s = "/dev/disk3s1s1"
  Assert(OrtDarfRaus("/dev/disk8s1", start, #False), "externe Platte darf raus")
  Assert(OrtDarfRaus("/dev/disk8", start, #False), "ganze externe Platte darf raus")
EndProcedureUnit

ProcedureUnit OrtDarfRaus_Startplatte_und_Bereiche()
  Protected start.s = "/dev/disk3s1s1"
  Assert(Not OrtDarfRaus("/dev/disk3s1s1", start, #False), "Startplatte selbst nicht")
  Assert(Not OrtDarfRaus("/dev/disk3s1", start, #False), "Recovery auf der Startplatte nicht")
  Assert(Not OrtDarfRaus("/dev/disk3s3", start, #False), "anderer Bereich derselben Platte nicht")
  Assert(Not OrtDarfRaus("/dev/disk3", start, #False), "ganze Startplatte nicht")
EndProcedureUnit

ProcedureUnit OrtDarfRaus_aehnliche_Nummern()
  Protected start.s = "/dev/disk3s1s1"
  Assert(OrtDarfRaus("/dev/disk31s1", start, #False), "disk31 ist nicht disk3")
  Assert(Not OrtDarfRaus("/dev/disk31s1", "/dev/disk31s1s1", #False), "Startplatte disk31 nicht")
  Assert(OrtDarfRaus("/dev/disk3s1", "/dev/disk31s1s1", #False), "disk3 ist nicht disk31")
EndProcedureUnit

ProcedureUnit OrtDarfRaus_Netz_versteckt_leer()
  Protected start.s = "/dev/disk3s1s1"
  Assert(OrtDarfRaus("//nutzer@nas/daten", start, #False), "Netzlaufwerk darf raus")
  Assert(Not OrtDarfRaus("//nutzer@nas/daten", start, #True), "versteckt immer nein")
  Assert(Not OrtDarfRaus("/dev/disk8s1", start, #True), "versteckte externe Platte nein")
  Assert(Not OrtDarfRaus("", start, #False), "leeres Gerät nein")
  Assert(Not OrtDarfRaus("", start, #True), "leeres verstecktes Gerät nein")
EndProcedureUnit

ProcedureUnit OrtLaufwerke_Startlaufwerk_nicht_auswerfbar()
  NewList o.Ort()
  Protected gefunden = #False
  OrtLaufwerke(o())
  ForEach o()
    If o()\Pfad = "/"
      gefunden = #True
      Assert(Not o()\Auswerfbar, "Startlaufwerk / ist nie auswerfbar")
    EndIf
  Next
  Assert(gefunden, "Startlaufwerk / ist in der Liste")
EndProcedureUnit
