; PureUnit-Tests für src/kern/git.pbi – ausführen: pb test tests/test_git.pb
XIncludeFile "../src/kern/git.pbi"

Procedure.s TestOrdner()
  ProcedureReturn PfadVerbinden(GetTemporaryDirectory(), "simplinc_test_git_" + Str(Random(999999999)))
EndProcedure

Procedure TestDatei(pfad.s)
  Protected nr.i = CreateFile(#PB_Any, pfad)
  If nr : CloseFile(nr) : EndIf
EndProcedure

ProcedureUnit Wurzel_mit_Git_Ordner()
  Protected basis.s = TestOrdner()
  CreateDirectory(basis)
  CreateDirectory(basis + "/.git")
  CreateDirectory(basis + "/a")
  CreateDirectory(basis + "/a/ä ö")
  TestDatei(basis + "/a/datei.txt")
  Protected oben.s = GitWurzel(basis), tief.s = GitWurzel(basis + "/a/ä ö/"), datei.s = GitWurzel(basis + "/a/datei.txt")
  DeleteDirectory(basis, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  AssertString(oben, basis)
  AssertString(tief, basis, "von unten, ohne Schrägstrich am Ende")
  AssertString(datei, basis, "Start bei einer Datei")
EndProcedureUnit

ProcedureUnit Wurzel_mit_Git_Datei_und_ohne_Git()
  Protected basis.s = TestOrdner()
  CreateDirectory(basis)
  CreateDirectory(basis + "/baum")
  CreateDirectory(basis + "/baum/src")
  Protected ohne.s = GitWurzel(basis + "/baum/src")
  TestDatei(basis + "/baum/.git")
  Protected mit.s = GitWurzel(basis + "/baum/src")
  DeleteDirectory(basis, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  AssertString(ohne, "")
  AssertString(mit, basis + "/baum", ".git als Datei (Worktree, Submodul)")
  AssertString(GitWurzel(""), "")
EndProcedureUnit

ProcedureUnit Wurzel_hoechstens_40_Ebenen()
  Protected basis.s = TestOrdner(), p.s, p39.s, i.i
  CreateDirectory(basis)
  CreateDirectory(basis + "/.git")
  p = basis
  For i = 1 To 40
    p + "/d"
    CreateDirectory(p)
    If i = 39 : p39 = p : EndIf
  Next
  Protected innen.s = GitWurzel(p39), aussen.s = GitWurzel(p)
  DeleteDirectory(basis, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force)
  AssertString(innen, basis, "40. Ordner zählt noch")
  AssertString(aussen, "", "41. Ordner nicht mehr")
EndProcedureUnit

ProcedureUnit Auswerten_Kopf_und_Zeilen()
  Protected g.GitStand
  g\Wurzel = "/w"
  GitAuswerten("# branch.oid 1234" + #LF$ + "# branch.head main" + #LF$ + "# branch.upstream origin/main" + #LF$ +
               "# branch.ab +2 -1" + #LF$ + "1 .M N... a" + #LF$ + "2 R. N... b" + #LF$ + "u UU N... c" + #LF$ +
               "? neu.txt" + #LF$ + "! bau/" + #LF$, @g)
  AssertString(g\Zweig, "main")
  AssertString(g\Fern, "origin/main")
  AssertString(g\Wurzel, "/w")
  Assert(g\Voraus = 2 And g\Zurueck = 1)
  Assert(g\Geaendert = 2 And g\Konflikte = 1 And g\Neu = 1)
EndProcedureUnit

ProcedureUnit Auswerten_setzt_zurueck()
  Protected g.GitStand
  g\Wurzel = "/w" : g\Fern = "alt" : g\Fehler = "alt"
  g\Voraus = 9 : g\Zurueck = 9 : g\Geaendert = 9 : g\Neu = 9 : g\Konflikte = 9
  GitAuswerten("", @g)
  Assert(g\Voraus = 0 And g\Zurueck = 0 And g\Geaendert = 0 And g\Neu = 0 And g\Konflikte = 0)
  Assert(g\Zweig = "" And g\Fern = "" And g\Fehler = "")
  AssertString(g\Wurzel, "/w")
EndProcedureUnit

ProcedureUnit Auswerten_ohne_Zweig_CRLF_ohne_Zeilenende()
  Protected g.GitStand
  GitAuswerten("# branch.head (detached)" + #CRLF$ + "? a" + #CRLF$ + "? b", @g)
  AssertString(g\Zweig, "ohne Zweig")
  Assert(g\Neu = 2, "letzte Zeile ohne Zeilenende zählt")
EndProcedureUnit

ProcedureUnit Kurztext_Formen()
  Protected g.GitStand
  g\Geaendert = 1
  AssertString(GitKurztext(@g), "", "ohne Zweig leer")
  g\Zweig = "main" : g\Geaendert = 0
  AssertString(GitKurztext(@g), "main")
  g\Geaendert = 2 : g\Neu = 1
  AssertString(GitKurztext(@g), "main ●3")
  g\Voraus = 2 : g\Zurueck = 1
  AssertString(GitKurztext(@g), "main ↑2 ↓1 ●3")
  g\Voraus = 0 : g\Zurueck = 0 : g\Geaendert = 1 : g\Konflikte = 1
  AssertString(GitKurztext(@g), "main ⚠1 ●3")
EndProcedureUnit

ProcedureUnit Langtext_Formen()
  Protected g.GitStand
  AssertString(GitLangtext(@g), "", "unbekannter Stand")
  g\Zweig = "main"
  AssertString(GitLangtext(@g), "alles gesichert")
  g\Geaendert = 3 : g\Neu = 1 : g\Voraus = 2
  AssertString(GitLangtext(@g), "3 geändert, 1 neu, 2 Commits voraus")
  g\Geaendert = 0 : g\Neu = 0 : g\Voraus = 1 : g\Zurueck = 1 : g\Konflikte = 1
  AssertString(GitLangtext(@g), "1 Konflikt, 1 Commit voraus, 1 Commit zurück")
EndProcedureUnit
