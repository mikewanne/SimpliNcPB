; archiv.pbi – Archive wie Ordner ansehen (Claude, 22.12.2026; Roadmap P8)
; Ein Pfad darf durch ein Archiv hindurchgehen: „/x/paket.zip/bilder/a.png“. Solche Pfade gibt es nur in SimpliNC PB, das
; Dateisystem kennt sie nicht. Archive werden hier NUR GELESEN; geschrieben wird ausschließlich in einen eigenen,
; privaten Zwischenordner (0700) für Vorschau und Öffnen. Herauskopieren macht der Auftrag „Auspacken“ mit Auswahl.
; Braucht pfade, eintraege, auftraege (AuftragEintragSicher, AuftragArchivPlugin), vorschau (VorArchivPlugin), posix, leser.
;
;   ArcEndung(name)               Archiv, das sich betreten lässt? (zip, 7z, tar, tar.gz/tgz, tar.bz2/tbz2)
;   ArcTeilen(pfad, @a, @i)       zerlegt in Archivdatei und Pfad darin; #False = normaler Pfad
;   ArcIst(pfad)                  liegt der Pfad in einem Archiv (oder ist er eines)?
;   ArcEchterOrdner(pfad)         der wirkliche Ordner, in dem man sich befindet
;   ArcLesen(*leseauftrag)        füllt die Einträge wie LeserLesen (Thread)
;   ArcSignatur(pfad)             ändert sich mit dem Archiv (Thread)
;   ArcArt(pfad, @groesse)        #Typ_* eines Eintrags oder -1 (Thread)
;   ArcDatei(pfad, max, @f)       packt EINE Datei in den Zwischenordner, Rückgabe deren Pfad (Thread)
;   ArcAufraeumen()               Zwischenordner löschen (beim Beenden)
EnableExplicit

#ARC_VERZEICHNISSE = 4                    ; so viele Archivverzeichnisse bleiben im Speicher
#ARC_EINTRAEGE = 300000
#ARC_ZWISCHEN_MAX = 1024 * 1024 * 1024    ; so viel darf im Zwischenordner liegen

Structure ArcEintrag
  Name.s                                  ; bereinigt, relativ, NFC, ohne „/“ am Ende
  Typ.i
  Groesse.q
  Datum.q
  Quelle.s                                ; Hardlink im TAR: der Eintrag, in dem der Inhalt steht
EndStructure

Structure ArcVerzeichnis
  Schluessel.s                            ; Pfad + Größe + Zeit
  Fehler.s
  Benutzt.q
  List E.ArcEintrag()
EndStructure

Global ArcMutex = CreateMutex()           ; ArcListe
Global NewList ArcListe.ArcVerzeichnis()
Global ArcHolMutex = CreateMutex()        ; Zwischenordner
Global ArcVorige.s                        ; voller Zwischenordner davor
Global ArcOrdner.s, ArcZaehler.i, ArcBelegt.q
Global NewMap ArcGeholt.s()

Procedure.i ArcEndung(name.s)
  Protected n.s = LCase(name)
  If Right(n, 7) = ".tar.xz" Or Right(n, 4) = ".txz" : ProcedureReturn #False : EndIf
  ProcedureReturn Bool(AuftragArchivPlugin(n) > 0)
EndProcedure

Procedure.i ArcTeilen(pfad.s, *archiv.String, *innen.String)
  Protected p.s = PfadNormal(pfad), pos = 1, teil.s
  Repeat
    pos = FindString(p, "/", pos + 1)
    If pos : teil = Left(p, pos - 1) : Else : teil = p : EndIf
    If ArcEndung(teil) And FileSize(teil) >= 0        ; ein Ordner namens „x.zip“ bleibt ein Ordner
      *archiv\s = teil
      If pos : *innen\s = Mid(p, pos + 1) : Else : *innen\s = "" : EndIf
      ProcedureReturn #True
    EndIf
  Until pos = 0
  ProcedureReturn #False
EndProcedure

Procedure.i ArcIst(pfad.s)
  Protected a.String, i.String
  ProcedureReturn ArcTeilen(pfad, @a, @i)
EndProcedure

Procedure.s ArcEchterOrdner(pfad.s)
  Protected a.String, i.String
  If ArcTeilen(pfad, @a, @i) : ProcedureReturn PfadEltern(a\s) : EndIf
  ProcedureReturn pfad
EndProcedure

Procedure.s ArcSchluessel(archiv.s)
  Protected st.SysStat
  If Not SysInfo(SysEchterPfad(archiv), @st) : ProcedureReturn "" : EndIf
  ProcedureReturn archiv + Chr(9) + Str(st\Groesse) + Chr(9) + Str(st\MSek) + "." + Str(st\MNano)
EndProcedure

Procedure.s ArcSignatur(pfad.s)
  Protected a.String, i.String
  If Not ArcTeilen(pfad, @a, @i) : ProcedureReturn "" : EndIf
  ProcedureReturn "ARC" + ArcSchluessel(a\s)
EndProcedure

; Verzeichnis eines Archivs aus dem Speicher oder frisch lesen. Nur unter ArcMutex; der Zeiger gilt bis zum Freigeben.
Procedure.i ArcVerzeichnisHolen(archiv.s)
  Protected s.s = ArcSchluessel(archiv), soll, f.String, name.s, alt.q, *alt, ganz, hart
  Protected NewList roh.ArcInfo(), NewMap groesse.q()
  ForEach ArcListe()
    If ArcListe()\Schluessel = s : ArcListe()\Benutzt = ElapsedMilliseconds() : ProcedureReturn @ArcListe() : EndIf
  Next
  If ListSize(ArcListe()) >= #ARC_VERZEICHNISSE
    alt = $7FFFFFFFFFFFFFFF
    ForEach ArcListe()
      If ArcListe()\Benutzt < alt : alt = ArcListe()\Benutzt : *alt = @ArcListe() : EndIf
    Next
    ChangeCurrentElement(ArcListe(), *alt) : DeleteElement(ArcListe())
  EndIf
  LastElement(ArcListe()) : AddElement(ArcListe())
  ArcListe()\Schluessel = s : ArcListe()\Benutzt = ElapsedMilliseconds()
  If VorArchivPlugin(archiv, @soll, @f) = 0 : ArcListe()\Fehler = f\s : ProcedureReturn @ArcListe() : EndIf
  ganz = AiLesen(archiv, roh(), @LeserHalt, #ARC_EINTRAEGE)
  ForEach roh()
    name = AuftragEintragSicher(roh()\Name)
    If name = "" : Continue : EndIf                   ; „..“ oder absolut: wird auch beim Auspacken nie angelegt
    AddElement(ArcListe()\E())
    ArcListe()\E()\Name = AuftragNfc(name)
    If roh()\Sek : ArcListe()\E()\Datum = SysOrtszeit(roh()\Sek) : EndIf
    If roh()\Modus & $F000 = $4000 Or Right(roh()\Name, 1) = "/"
      ArcListe()\E()\Typ = #Typ_Ordner
    ElseIf roh()\Modus & $F000 = $A000 Or roh()\Link <> ""
      ArcListe()\E()\Typ = #Typ_Link
    Else
      ArcListe()\E()\Typ = #Typ_Datei : ArcListe()\E()\Groesse = MaxI(0, roh()\Groesse)
      If roh()\Hart <> "" : ArcListe()\E()\Quelle = AuftragNfc(AuftragEintragSicher(roh()\Hart)) : hart = #True : Else : groesse(ArcListe()\E()\Name) = ArcListe()\E()\Groesse : EndIf
    EndIf
  Next
  If hart                                             ; zweite Namen derselben Datei: Das Archiv nennt ihre Größe mit 0
    ForEach ArcListe()\E()
      If ArcListe()\E()\Quelle <> "" And FindMapElement(groesse(), ArcListe()\E()\Quelle) : ArcListe()\E()\Groesse = groesse() : EndIf
    Next
  EndIf
  If LeserHalt : ArcListe()\Fehler = "Abgebrochen"                          ; Programmende: halbe Listen nie als ganze ausgeben
  ElseIf Not ganz And ListSize(roh()) >= #ARC_EINTRAEGE : ArcListe()\Fehler = "Das Archiv hat mehr als " + Str(#ARC_EINTRAEGE) + " Einträge"
  ElseIf Not ganz And ListSize(roh()) = 0 : ArcListe()\Fehler = "Archiv nicht lesbar (beschädigt oder verschlüsselt?)"
  ElseIf Not ganz Or ListSize(roh()) < soll : ArcListe()\Fehler = "Archiv nicht lesbar (beschädigt oder unvollständig)" : EndIf
  ProcedureReturn @ArcListe()
EndProcedure

; Direkte Einträge des Ordners innen. Zwischenordner, die das Archiv nicht eigens nennt, entstehen aus den Namen.
; Rückgabe "" oder Fehlertext
Procedure.s ArcInhalt(archiv.s, innen.s, versteckte.i, List aus.Eintrag())
  Protected *v.ArcVerzeichnis, kopf.s, rest.s, pos, fehler.s, da, NewMap gesehen.i()
  innen = AuftragNfc(innen)
  If innen <> "" : kopf = innen + "/" : EndIf
  ClearList(aus())
  LockMutex(ArcMutex)
  *v = ArcVerzeichnisHolen(archiv)
  fehler = *v\Fehler
  If fehler = ""
    da = Bool(innen = "")
    ForEach *v\E()
      If kopf <> ""
        If *v\E()\Name = innen And *v\E()\Typ = #Typ_Ordner : da = #True : Continue : EndIf
        If Left(*v\E()\Name, Len(kopf)) <> kopf : Continue : EndIf
      EndIf
      da = #True
      rest = Mid(*v\E()\Name, Len(kopf) + 1)
      pos = FindString(rest, "/")
      If pos : rest = Left(rest, pos - 1) : EndIf
      If Left(rest, 1) = "." And Not versteckte : Continue : EndIf
      If FindMapElement(gesehen(), rest)
        If pos = 0 : ChangeCurrentElement(aus(), gesehen()) : Else : Continue : EndIf      ; eigener Eintrag weiß mehr
      Else
        LastElement(aus()) : AddElement(aus()) : gesehen(rest) = @aus()
      EndIf
      aus()\Name = rest : aus()\Versteckt = Bool(Left(rest, 1) = ".")
      If pos
        aus()\Typ = #Typ_Ordner
      ElseIf Not (aus()\Typ = #Typ_Ordner And *v\E()\Typ <> #Typ_Ordner)
        aus()\Typ = *v\E()\Typ : aus()\Groesse = *v\E()\Groesse : aus()\Datum = *v\E()\Datum
      EndIf
    Next
    If Not da : fehler = "Diesen Ordner gibt es im Archiv nicht" : EndIf
  EndIf
  UnlockMutex(ArcMutex)
  ProcedureReturn fehler
EndProcedure

; #True = der Pfad gehört zu einem Archiv, der Auftrag ist erledigt
Procedure.i ArcLesen(*a.LeseAuftrag)
  Protected a.String, i.String
  If Not ArcTeilen(*a\Pfad, @a, @i) : ProcedureReturn #False : EndIf
  *a\Fehler = ArcInhalt(a\s, i\s, *a\Versteckte, *a\Eintraege())
  ProcedureReturn #True
EndProcedure

Procedure.i ArcArt(pfad.s, *groesse.Quad, *quelle.String = 0)
  Protected a.String, i.String, *v.ArcVerzeichnis, typ = -1
  If Not ArcTeilen(pfad, @a, @i) : ProcedureReturn -1 : EndIf
  If i\s = "" : ProcedureReturn #Typ_Ordner : EndIf
  i\s = AuftragNfc(i\s)
  LockMutex(ArcMutex)
  *v = ArcVerzeichnisHolen(a\s)
  ForEach *v\E()
    If *v\E()\Name = i\s : typ = *v\E()\Typ : *groesse\q = *v\E()\Groesse : If *quelle : *quelle\s = *v\E()\Quelle : EndIf : Break : EndIf
    If typ = -1 And Left(*v\E()\Name, Len(i\s) + 1) = i\s + "/" : typ = #Typ_Ordner : EndIf
  Next
  UnlockMutex(ArcMutex)
  ProcedureReturn typ
EndProcedure

; Nur unter ArcHolMutex: privater Ordner je Programmlauf. SysMkdir scheitert, wenn es ihn schon gibt (kein Unterschieben).
Procedure.i ArcOrdnerAnlegen()
  Protected i, p.s
  If ArcOrdner <> "" And FileSize(ArcOrdner) = -2 : ProcedureReturn #True : EndIf
  ArcOrdner = ""
  For i = 1 To 20
    p = GetTemporaryDirectory() + "simplinc-pb-archiv-" + Str(SysGetpid()) + "-" + Hex(Random($7FFFFFFF))
    If SysMkdir(p, $1C0) = 0 : ArcOrdner = p : ArcBelegt = 0 : ClearMap(ArcGeholt()) : ProcedureReturn #True : EndIf
  Next
  ProcedureReturn #False
EndProcedure

Procedure.s ArcDatei(pfad.s, maxBytes.q, *fehler.String)
  Protected a.String, i.String, s.s, groesse.q, typ, plugin, soll, pack, ziel.s, ok, frei.q, gesamt.q, quelle.String
  *fehler\s = ""
  typ = ArcArt(pfad, @groesse, @quelle)
  If typ <> #Typ_Datei : *fehler\s = "Das ist keine Datei im Archiv." : ProcedureReturn "" : EndIf
  If maxBytes > 0 And groesse > maxBytes
    *fehler\s = "Die Datei ist zum Zeigen aus dem Archiv zu groß (" + FmtGroesse(groesse) + ")." + #LF$ + "Bitte erst herauskopieren."
    ProcedureReturn ""
  EndIf
  ArcTeilen(pfad, @a, @i) : i\s = AuftragNfc(i\s)
  If quelle\s = "" : quelle\s = i\s : EndIf
  LockMutex(ArcHolMutex)
  s = ArcSchluessel(a\s) + Chr(9) + i\s
  If FindMapElement(ArcGeholt(), s) And FileSize(ArcGeholt()) = groesse
    ziel = ArcGeholt() : UnlockMutex(ArcHolMutex) : ProcedureReturn ziel
  EndIf
  If ArcBelegt + groesse > #ARC_ZWISCHEN_MAX And ArcOrdner <> ""
    ; Der volle Ordner bleibt noch eine Runde stehen: Eine Vorschau liest vielleicht gerade daraus (DeepSeek 22.12.2026).
    If ArcVorige <> "" : DeleteDirectory(ArcVorige, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : EndIf     ; nur unsere eigenen
    ArcVorige = ArcOrdner : ArcOrdner = ""
  EndIf
  plugin = VorArchivPlugin(a\s, @soll, *fehler)
  If plugin And Not ArcOrdnerAnlegen() : *fehler\s = "Kein Zwischenordner anlegbar." : EndIf
  If *fehler\s = "" And OrtFreiErmitteln(ArcOrdner, @frei, @gesamt) And groesse > frei
    *fehler\s = "Zu wenig Platz zum Auspacken."
  EndIf
  If *fehler\s = ""
    ArcZaehler + 1
    ziel = ArcOrdner + "/" + Str(ArcZaehler)
    pack = OpenPack(#PB_Any, a\s, plugin)
    If pack And SysMkdir(ziel, $1C0) = 0 And ExaminePack(pack)
      ziel + "/" + PfadName(i\s)
      While NextPackEntry(pack) And Not LeserHalt
        If PackEntryType(pack) <> #PB_Packer_Directory And AuftragNfc(AuftragEintragSicher(PackEntryName(pack))) = quelle\s
          ok = Bool(UncompressPackFile(pack, ziel) >= 0 And FileSize(ziel) = groesse)
          Break
        EndIf
      Wend
    EndIf
    If pack : ClosePack(pack) : EndIf
    If ok
      SysQuarantaeneUebernehmen(a\s, ziel)
      SetFileAttributes(ziel, #PB_FileSystem_ReadUser)     ; nur lesen: Änderungen an der Zwischenkopie gingen verloren
      ArcGeholt(s) = ziel : ArcBelegt + groesse
    Else
      *fehler\s = "Nicht entpackbar (verschlüsselt oder beschädigt?)."
      If FileSize(ziel) >= 0 : SysUnlink(ziel) : EndIf
      SysRmdir(ArcOrdner + "/" + Str(ArcZaehler))         ; nur, wenn leer
    EndIf
  EndIf
  UnlockMutex(ArcHolMutex)
  If *fehler\s <> "" : ProcedureReturn "" : EndIf
  ProcedureReturn ziel
EndProcedure

Procedure ArcAufraeumen()
  If TryLockMutex(ArcHolMutex) = 0 : ProcedureReturn : EndIf      ; hängt noch ein Thread daran: macOS räumt den Ordner auf
  If ArcVorige <> "" : DeleteDirectory(ArcVorige, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : ArcVorige = "" : EndIf
  If ArcOrdner <> "" : DeleteDirectory(ArcOrdner, "", #PB_FileSystem_Recursive | #PB_FileSystem_Force) : ArcOrdner = "" : EndIf
  UnlockMutex(ArcHolMutex)
EndProcedure
