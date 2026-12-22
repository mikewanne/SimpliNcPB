; Tests für verknuepfung.pbi (reine Listen, keine Dateizugriffe)
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/verknuepfung.pbi"

Procedure.s Text(List v.Verknuepfung())         ; System:Pfad(Name), mit ! = schon gemeldet
  Protected t.s
  ForEach v()
    t + v()\System + ":" + v()\Pfad + "(" + v()\Name + ")"
    If v()\Gemeldet : t + "!" : EndIf
    t + "|"
  Next
  ProcedureReturn t
EndProcedure

ProcedureUnit Dazu_ohne_Doppelte()
  NewList v.Verknuepfung()
  Assert(VkDazu(v(), "mac", "Eins", "/p/a.app"))
  Assert(VkDazu(v(), "mac", "  ", "/p/Zwei.app"), "leerer Name")
  FirstElement(v())                              ; neue Einträge kommen trotzdem ans Ende
  Assert(VkDazu(v(), "linux", " Drei ", "/p/a.app"), "gleicher Pfad, anderes System")
  Assert(Not VkDazu(v(), "mac", "Anders", "/p/a.app"), "doppelt")
  Assert(Not VkDazu(v(), "mac", "Leer", ""), "leerer Pfad")
  Assert(Text(v()) = "mac:/p/a.app(Eins)|mac:/p/Zwei.app(Zwei)|linux:/p/a.app(Drei)|", Text(v()))
EndProcedureUnit

ProcedureUnit Name_aus_dem_Pfad()
  Assert(VkName("/Applications/Text Edit.app") = "Text Edit")
  Assert(VkName("/Applications/Gross.APP/") = "Gross")
  Assert(VkName("/usr/share/applications/org.gimp.desktop") = "org.gimp")
  Assert(VkName("/usr/bin/vim") = "vim")
  Assert(VkName("/opt/tool.sh") = "tool.sh")
EndProcedureUnit

ProcedureUnit Weg_nur_im_eigenen_System()
  NewList v.Verknuepfung()
  VkDazu(v(), "mac", "A", "/a")
  VkDazu(v(), "linux", "A", "/a")
  VkDazu(v(), "mac", "B", "/b")
  Assert(Not VkWeg(v(), "mac", "/c"))
  Assert(VkWeg(v(), "mac", "/a"))
  Assert(Not VkWeg(v(), "mac", "/a"), "schon weg")
  Assert(Text(v()) = "linux:/a(A)|mac:/b(B)|", Text(v()))
EndProcedureUnit

ProcedureUnit Wechsellaufwerke()
  Assert(VkWechsellaufwerk("/Volumes/Stick/a.app"))
  Assert(VkWechsellaufwerk("/media/mike/Stick/a"))
  Assert(VkWechsellaufwerk("/mnt/a"))
  Assert(VkWechsellaufwerk("/run/media/mike/a"))
  Assert(Not VkWechsellaufwerk("/Applications/a.app"))
  Assert(Not VkWechsellaufwerk("/home/test/media/a"), "nur am Anfang")
  Assert(Not VkWechsellaufwerk("/mntx/a"))
  Assert(Not VkWechsellaufwerk(""))
EndProcedureUnit

ProcedureUnit Schieben_ueberspringt_Unsichtbare()
  NewList v.Verknuepfung()
  NewMap fehlt.i()
  VkDazu(v(), "mac", "A", "/a")
  VkDazu(v(), "linux", "L", "/l")
  VkDazu(v(), "mac", "F", "/f")
  VkDazu(v(), "mac", "B", "/b")
  VkDazu(v(), "mac", "C", "/c")
  fehlt("/f") = #True
  Assert(VkSchieben(v(), "mac", "/b", -1, fehlt()))
  Assert(Text(v()) = "mac:/b(B)|linux:/l(L)|mac:/f(F)|mac:/a(A)|mac:/c(C)|", Text(v()))
  Assert(VkSchieben(v(), "mac", "/b", 1, fehlt()))
  Assert(Text(v()) = "mac:/a(A)|linux:/l(L)|mac:/f(F)|mac:/b(B)|mac:/c(C)|", Text(v()))
EndProcedureUnit

ProcedureUnit Schieben_am_Rand()
  NewList v.Verknuepfung()
  NewMap fehlt.i()
  Protected vorher.s
  VkDazu(v(), "linux", "L", "/l")
  VkDazu(v(), "mac", "F", "/f")
  VkDazu(v(), "mac", "A", "/a")
  VkDazu(v(), "mac", "B", "/b")
  VkDazu(v(), "mac", "G", "/g")
  VkDazu(v(), "linux", "M", "/m")
  fehlt("/f") = #True : fehlt("/g") = #True
  vorher = Text(v())
  Assert(Not VkSchieben(v(), "mac", "/a", -1, fehlt()), "oben")
  Assert(Not VkSchieben(v(), "mac", "/b", 1, fehlt()), "unten")
  Assert(Not VkSchieben(v(), "mac", "/weg", 1, fehlt()), "unbekannt")
  Assert(Not VkSchieben(v(), "mac", "/l", 1, fehlt()), "fremdes System")
  Assert(Text(v()) = vorher, Text(v()))
EndProcedureUnit

ProcedureUnit Geprueft_Hinweis_genau_einmal()
  NewList v.Verknuepfung()
  NewMap fehlt.i()
  Protected g.Integer, t.s
  VkDazu(v(), "mac", "A", "/a")
  VkDazu(v(), "mac", "B", "/b")
  VkDazu(v(), "mac", "C", "/c")
  g\i = #True
  t = VkGeprueft(v(), "mac", fehlt(), @g)
  Assert(t = "" And g\i = #False, "nichts fehlt")
  fehlt("/a") = #True : fehlt("/c") = #True
  t = VkGeprueft(v(), "mac", fehlt(), @g)
  Assert(t = "„A“, „C“", t)
  Assert(g\i = #True)
  Assert(Text(v()) = "mac:/a(A)!|mac:/b(B)|mac:/c(C)!|", Text(v()))
  t = VkGeprueft(v(), "mac", fehlt(), @g)
  Assert(t = "" And g\i = #False, "zweite Prüfung")
EndProcedureUnit

ProcedureUnit Geprueft_wieder_aufgetaucht()
  NewList v.Verknuepfung()
  NewMap fehlt.i()
  Protected g.Integer, t.s
  VkDazu(v(), "mac", "A", "/a")
  fehlt("/a") = #True
  VkGeprueft(v(), "mac", fehlt(), @g)
  ClearMap(fehlt())
  t = VkGeprueft(v(), "mac", fehlt(), @g)
  Assert(t = "" And g\i = #True, "zurücksetzen muss gespeichert werden")
  Assert(Text(v()) = "mac:/a(A)|", Text(v()))
  fehlt("/a") = #True
  t = VkGeprueft(v(), "mac", fehlt(), @g)
  Assert(t = "„A“" And g\i = #True, "erneut fehlend: neuer Hinweis")
EndProcedureUnit

ProcedureUnit Geprueft_Wechsellaufwerk_und_fremdes_System()
  NewList v.Verknuepfung()
  NewMap fehlt.i()
  Protected g.Integer, t.s
  VkDazu(v(), "mac", "Stick", "/Volumes/Stick/s.app")
  VkDazu(v(), "linux", "Fehlt", "/l")
  VkDazu(v(), "linux", "War weg", "/w")
  LastElement(v()) : v()\Gemeldet = #True
  fehlt("/Volumes/Stick/s.app") = #True : fehlt("/l") = #True
  t = VkGeprueft(v(), "mac", fehlt(), @g)
  Assert(t = "" And g\i = #False, t)
  Assert(Text(v()) = "mac:/Volumes/Stick/s.app(Stick)|linux:/l(Fehlt)|linux:/w(War weg)!|", Text(v()))
EndProcedureUnit
