; eintraege.pbi – Dateieinträge: Struktur, Sortieren, Art, Filter (SimpliNC PB, Vorbild ui/filemodel.py)
; Ohne GUI. Alle Prozeduren beginnen mit "Etr", Konstanten mit #Typ_ und #Spalte_.
;
;   EtrVergleichNatuerlich(a, b)            -1/0/1, ohne Groß/klein, Zahlenfolgen numerisch ("datei2" < "datei10")
;   EtrSortieren(List e.Eintrag(), spalte, aufsteigend)
;   EtrArt(*e.Eintrag)                      "DIR", Endung in Großbuchstaben oder ""
;   EtrFilterPasst(name, muster)            leer = alles; mit * oder ? über den ganzen Namen, sonst "enthält"

EnableExplicit

Enumeration Eintragstyp
  #Typ_Hoch      ; die Zeile ".."
  #Typ_Ordner
  #Typ_Datei
  #Typ_Link
EndEnumeration

Enumeration Sortierspalte
  #Spalte_Name
  #Spalte_Art
  #Spalte_Groesse
  #Spalte_Datum
EndEnumeration

Structure Eintrag
  Name.s
  Typ.i
  Groesse.q
  Datum.q
  Versteckt.i
  App.i          ; macOS-App-Bündel (Ordner „*.app“): wie eine Datei behandelt, nicht betretbar (Original P-13)
  VollPfad.s     ; optionaler abweichender Realpfad (z. B. /System/Applications/… in /Applications wie im Finder), Treffer der Suche
  Ort.s          ; nur Treffer der Suche: Unterordner unter dem Startordner
EndStructure

; --- Natürlicher Vergleich ---------------------------------------------------------------------------------------------

Procedure.i EtrIstZiffer(c.i)
  ProcedureReturn Bool(c >= '0' And c <= '9')
EndProcedure

; Vergleicht zwei Namen ohne Groß/klein; Ziffernfolgen zählen als Zahl (beliebig lang, ohne Überlauf, weil Ziffer für
; Ziffer verglichen wird). Gleicher Zahlenwert mit verschieden vielen führenden Nullen: weniger Nullen zuerst
; ("a1" < "a01"), damit die Ordnung eindeutig bleibt. Ergebnis 0 nur, wenn die Namen bis auf Groß/klein gleich sind.
; Kern: beide Texte sind schon kleingeschrieben (Zeiger auf die Zeichen; 0 = leerer Text). Das Sortieren ruft ihn mit
; einmal vorbereiteten Schlüsseln – sonst entstünden je Vergleich zwei neue Texte (gemessen 20.12.2026).
Procedure.i EtrVergleichKlein(*pa.Character, *pb.Character)
  Protected *sa.Character, *sb.Character
  Protected nullenA.i, nullenB.i, laengeA.i, laengeB.i, nullenUnterschied.i, i.i
  Protected ca.i, cb.i

  If *pa = 0 Or *pb = 0
    If *pa And *pa\c <> 0 : ProcedureReturn 1 : EndIf
    If *pb And *pb\c <> 0 : ProcedureReturn -1 : EndIf
    ProcedureReturn 0
  EndIf
  While *pa\c <> 0 And *pb\c <> 0
    If EtrIstZiffer(*pa\c) And EtrIstZiffer(*pb\c)
      nullenA = 0 : nullenB = 0
      While *pa\c = '0' : nullenA + 1 : *pa + SizeOf(Character) : Wend
      While *pb\c = '0' : nullenB + 1 : *pb + SizeOf(Character) : Wend
      *sa = *pa : *sb = *pb
      laengeA = 0 : laengeB = 0
      While EtrIstZiffer(*sa\c) : laengeA + 1 : *sa + SizeOf(Character) : Wend
      While EtrIstZiffer(*sb\c) : laengeB + 1 : *sb + SizeOf(Character) : Wend
      If laengeA <> laengeB
        If laengeA < laengeB : ProcedureReturn -1 : EndIf
        ProcedureReturn 1
      EndIf
      For i = 1 To laengeA
        If *pa\c <> *pb\c
          If *pa\c < *pb\c : ProcedureReturn -1 : EndIf
          ProcedureReturn 1
        EndIf
        *pa + SizeOf(Character) : *pb + SizeOf(Character)
      Next
      If nullenUnterschied = 0 And nullenA <> nullenB
        If nullenA < nullenB : nullenUnterschied = -1 : Else : nullenUnterschied = 1 : EndIf
      EndIf
    Else
      ca = *pa\c : cb = *pb\c
      If ca <> cb
        If ca < cb : ProcedureReturn -1 : EndIf
        ProcedureReturn 1
      EndIf
      *pa + SizeOf(Character) : *pb + SizeOf(Character)
    EndIf
  Wend
  If *pa\c = 0 And *pb\c <> 0 : ProcedureReturn -1 : EndIf
  If *pa\c <> 0 And *pb\c = 0 : ProcedureReturn 1 : EndIf
  ProcedureReturn nullenUnterschied
EndProcedure

Procedure.i EtrVergleichNatuerlich(a.s, b.s)
  Protected la.s = LCase(a), lb.s = LCase(b)
  ProcedureReturn EtrVergleichKlein(@la, @lb)
EndProcedure

; --- Art ---------------------------------------------------------------------------------------------------------------

; "DIR" für Ordner, sonst die Endung in Großbuchstaben ohne Punkt. Keine Endung (".bashrc", "datei.", "Makefile") und
; die ".."-Zeile ergeben "". Bei "a.tar.gz" zählt nur "GZ".
Procedure.s EtrArt(*e.Eintrag)
  Protected name.s, punkt.i, i.i
  ; wie Original P-12: „..“ leer · App „App“ · Ordner „DIR“ · Datei: Endung klein, ohne Endung „Datei“
  If *e\Typ = #Typ_Hoch : ProcedureReturn "" : EndIf
  If *e\App : ProcedureReturn "App" : EndIf
  If *e\Typ = #Typ_Ordner : ProcedureReturn "DIR" : EndIf
  name = *e\Name
  For i = Len(name) To 1 Step -1
    If Mid(name, i, 1) = "."
      punkt = i
      Break
    EndIf
  Next
  If punkt > 1 And punkt < Len(name)
    ProcedureReturn LCase(Mid(name, punkt + 1))
  EndIf
  ProcedureReturn "Datei"
EndProcedure

; --- Sortieren ---------------------------------------------------------------------------------------------------------

; Rang: ".." = 0, Ordner = 1, alles andere = 2. Unabhängig von Spalte und Richtung.
Procedure.i EtrRang(*e.Eintrag)
  If *e\Typ = #Typ_Hoch Or *e\Name = ".." : ProcedureReturn 0 : EndIf
  If *e\Typ = #Typ_Ordner : ProcedureReturn 1 : EndIf
  ProcedureReturn 2
EndProcedure

Procedure.i EtrVergleichQuad(a.q, b.q)
  If a < b : ProcedureReturn -1 : EndIf
  If a > b : ProcedureReturn 1 : EndIf
  ProcedureReturn 0
EndProcedure

; Vergleich zweier Einträge für die gewählte Spalte; Ergebnis -1/0/1 inklusive Richtung. Wie im Vorbild kehrt "absteigend"
; die ganze Reihenfolge innerhalb der Gruppe um, also auch den Namen als zweiten Schlüssel. ".." und Ordner-vor-Dateien
; bleiben davon unberührt. Größe zählt bei Ordnern nicht (Ordner stehen dann nach Name), Art ist bei Ordnern "DIR".
Procedure.i EtrVergleichEintraege(*a.Eintrag, *b.Eintrag, spalte.i, aufsteigend.i)
  Protected rangA.i = EtrRang(*a), rangB.i = EtrRang(*b), erg.i
  If rangA <> rangB
    If rangA < rangB : ProcedureReturn -1 : EndIf
    ProcedureReturn 1
  EndIf
  If rangA = 0 : ProcedureReturn 0 : EndIf
  Select spalte
    Case #Spalte_Art
      erg = EtrVergleichNatuerlich(EtrArt(*a), EtrArt(*b))
    Case #Spalte_Groesse
      If rangA = 2
        erg = EtrVergleichQuad(*a\Groesse, *b\Groesse)
      EndIf
    Case #Spalte_Datum
      erg = EtrVergleichQuad(*a\Datum, *b\Datum)
  EndSelect
  If erg = 0
    erg = EtrVergleichNatuerlich(*a\Name, *b\Name)
  EndIf
  If Not aufsteigend : erg = -erg : EndIf
  ProcedureReturn erg
EndProcedure

; Wie EtrVergleichEintraege, aber über die beim Sortieren vorbereiteten Schlüssel (gleiche Reihenfolge, viel schneller).
Procedure.i EtrVergleichIndex(Array alle.Eintrag(1), Array klein.s(1), Array art.s(1), Array rang.i(1), a.i, b.i, spalte.i, aufsteigend.i)
  Protected erg.i
  If rang(a) <> rang(b)
    If rang(a) < rang(b) : ProcedureReturn -1 : EndIf
    ProcedureReturn 1
  EndIf
  If rang(a) = 0 : ProcedureReturn 0 : EndIf
  Select spalte
    Case #Spalte_Art
      erg = EtrVergleichKlein(@art(a), @art(b))
    Case #Spalte_Groesse
      If rang(a) = 2 : erg = EtrVergleichQuad(alle(a)\Groesse, alle(b)\Groesse) : EndIf
    Case #Spalte_Datum
      erg = EtrVergleichQuad(alle(a)\Datum, alle(b)\Datum)
  EndSelect
  If erg = 0 : erg = EtrVergleichKlein(@klein(a), @klein(b)) : EndIf
  If Not aufsteigend : erg = -erg : EndIf
  ProcedureReturn erg
EndProcedure

; Sortiert stabil (Mischen von Teilfolgen über ein Indexfeld). SortStructuredList taugt hier nicht: es kennt nur einen
; Schlüssel, keine natürliche Reihenfolge und keine Gruppen.
Procedure EtrSortieren(List e.Eintrag(), spalte.i, aufsteigend.i)
  Protected n.i = ListSize(e()), i.i, breite.i, von.i, mitte.i, bis.i, l.i, r.i, k.i
  If n < 2 : ProcedureReturn : EndIf
  Dim alle.Eintrag(n - 1)
  Dim idx.i(n - 1)
  Dim hilf.i(n - 1)
  Dim klein.s(n - 1)                    ; Name kleingeschrieben – einmal je Eintrag statt je Vergleich
  Dim art.s(n - 1)                      ; Art kleingeschrieben (nur beim Sortieren nach Art gefüllt)
  Dim rang.i(n - 1)
  i = 0
  ForEach e()
    alle(i) = e()
    idx(i) = i
    klein(i) = LCase(e()\Name)
    rang(i) = EtrRang(@e())
    If spalte = #Spalte_Art : art(i) = LCase(EtrArt(@e())) : EndIf
    i + 1
  Next
  breite = 1
  While breite < n
    von = 0
    While von < n
      mitte = von + breite
      bis = von + 2 * breite
      If mitte > n : mitte = n : EndIf
      If bis > n : bis = n : EndIf
      l = von : r = mitte : k = von
      While l < mitte And r < bis
        If EtrVergleichIndex(alle(), klein(), art(), rang(), idx(r), idx(l), spalte, aufsteigend) < 0
          hilf(k) = idx(r) : r + 1
        Else
          hilf(k) = idx(l) : l + 1
        EndIf
        k + 1
      Wend
      While l < mitte : hilf(k) = idx(l) : l + 1 : k + 1 : Wend
      While r < bis : hilf(k) = idx(r) : r + 1 : k + 1 : Wend
      von = bis
    Wend
    For i = 0 To n - 1 : idx(i) = hilf(i) : Next
    breite * 2
  Wend
  ClearList(e())
  For i = 0 To n - 1
    AddElement(e())
    e() = alle(idx(i))
  Next
EndProcedure

; --- Filter ------------------------------------------------------------------------------------------------------------

; Joker * (beliebig viele Zeichen) und ? (genau eins) über den ganzen Text; beide Texte schon kleingeschrieben.
; Gierig mit Rücksprung zum letzten *, ohne Rekursion.
Procedure.i EtrJokerPasst(text.s, muster.s)
  Protected *t.Character = @text, *m.Character = @muster
  Protected *stern.Character = 0, *rest.Character = 0
  While *t\c <> 0
    If *m\c = '*'
      *stern = *m : *m + SizeOf(Character)
      *rest = *t
    ElseIf *m\c = '?' Or (*m\c = *t\c And *m\c <> 0)
      *m + SizeOf(Character) : *t + SizeOf(Character)
    ElseIf *stern
      *m = *stern + SizeOf(Character)
      *rest + SizeOf(Character)
      *t = *rest
    Else
      ProcedureReturn #False
    EndIf
  Wend
  While *m\c = '*' : *m + SizeOf(Character) : Wend
  ProcedureReturn Bool(*m\c = 0)
EndProcedure

; Dasselbe für viele Namen: Muster einmal vorbereiten (*joker = enthält * oder ?), dann je kleingeschriebenem Namen nur vergleichen
Procedure.s EtrMuster(muster.s, *joker.Integer)
  *joker\i = Bool(FindString(muster, "*") Or FindString(muster, "?"))
  ProcedureReturn LCase(Trim(muster))
EndProcedure

Procedure.i EtrMusterPasst(nameKlein.s, musterKlein.s, joker.i)
  If joker : ProcedureReturn EtrJokerPasst(nameKlein, musterKlein) : EndIf
  ProcedureReturn Bool(FindString(nameKlein, musterKlein) > 0)
EndProcedure

; Schnellfilter wie name_matches: leeres Muster (auch nur Leerzeichen) passt auf alles. Mit * oder ? gilt das Muster für
; den ganzen Namen, sonst reicht "enthält". Groß/klein egal. "[abc]" gibt es hier nicht (anders als fnmatch in Python).
Procedure.i EtrFilterPasst(name.s, muster.s)
  Protected joker, m.s = EtrMuster(muster, @joker)
  ProcedureReturn Bool(m = "" Or EtrMusterPasst(LCase(name), m, joker))
EndProcedure
