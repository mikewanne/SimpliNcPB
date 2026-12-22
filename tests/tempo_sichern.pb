; Handprobe: sichert einen Ordner und nennt die Zeit. pb build -cl … && … Quelle Ziel [Stufe]. Kein Unit-Test.
XIncludeFile "../src/werkzeugkasten.pbi"
XIncludeFile "../src/kern/pfade.pbi"
XIncludeFile "../src/kern/format.pbi"
XIncludeFile "../src/kern/verknuepfung.pbi"
XIncludeFile "../src/kern/einstellungen.pbi"
XIncludeFile "../src/kern/orte.pbi"
XIncludeFile "../src/plattform/posix.pbi"
XIncludeFile "../src/kern/auftraege.pbi"
XIncludeFile "../src/kern/sichern.pbi"
UseCRC32Fingerprint() : UseZipPacker()
OpenConsole()
Define j.SicherJob, *a.Auftrag, *d.SichDaten, t.q
j\Id = "0123456789ABCDEF" : j\Name = PfadName(ProgramParameter(0)) : j\Quelle = PfadNormal(ProgramParameter(0)) : j\Ziel = PfadNormal(ProgramParameter(1))
*a = SichStarten(@j, 25) : *d = *a\Daten : t = ElapsedMilliseconds()
AuftragSofort(*a)
PrintN("Status " + Str(*a\Status) + " · " + Str(ElapsedMilliseconds() - t) + " ms · " + *d\Ergebnis + " · " + Str(*d\Groesse) + " · da " + Str(*d\Vorhanden) + " · weg " + Str(*d\Geloescht))
ForEach *a\Probleme() : PrintN("  " + *a\Probleme()) : Next
