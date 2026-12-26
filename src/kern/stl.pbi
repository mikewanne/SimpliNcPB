; stl.pbi – 3D-Modelle im Format STL lesen und selbst malen, ohne OpenGL und ohne Zusatzprogramm (Claude, 26.12.2026)
; STL kennt nur Dreiecke, keine Einheit (üblich: mm) und keine Farbe. Es gibt zwei Fassungen: binär (84 Bytes Kopf, dann 50 je Dreieck) und Text.
; Beide liegen danach gleich im Speicher: je Dreieck 50 Bytes, 12 Zahlen (.f): Normale, Ecke 1, 2, 3; dazu 2 unbenutzte Bytes. Die Normale wird
; immer selbst gerechnet, viele Programme schreiben dort Nullen.
;   StlMasse(*m)                               "80 × 45 × 30 mm"
;   StlLesen(pfad, *m, *fehler, *halt)         #True = Modell in *m; *halt zeigt auf eine Zahl: wird sie <> 0, bricht es ab
;   StlFrei(*m)
;   StlFlaeche(*f, b, h) / StlFlaecheWeg(*f)   Speicher für ein Bild samt Tiefe
;   StlEinpassen(*m, *a, b, h)                 Maßstab so wählen, dass das Modell in dieser Ansicht hineinpasst
;   StlMalen(*m, *a, *f, *halt)                malt das Modell; Ergebnis in *f\Punkte
;   StlKanten(*f, mass, breit)                 danach: dunkle Linien an den Kanten
;   StlGlaetten(*f)                            danach: aus der doppelten Größe ein glattes Bild in einfacher
; Kein Gadget, kein Fenster: läuft in jedem Thread, aber eine Fläche gehört immer nur einem.
EnableExplicit

#Stl_Satz = 50
#Stl_MaxDreiecke = 6000000           ; 300 MB
#Stl_Weit = 1000000.0                ; so viele Punkte neben dem Bild wird nicht mehr gerechnet
#Stl_Schub = 1000000000              ; macht aus Int() ein Abrunden, auch unter null
#Stl_MaxText = 500000000            ; Bytes einer Textfassung

Structure StlModell
  *Daten
  Anzahl.i
  Binaer.i
  MinX.f : MinY.f : MinZ.f
  MaxX.f : MaxY.f : MaxZ.f
EndStructure
Structure StlAnsicht
  Dreh.d                             ; Grad um die senkrechte Achse; 0 = von vorn
  Kipp.d                             ; Grad von oben: 0 = waagerecht, 90 = genau von oben
  Mass.d                             ; Pixel je mm
  X.d                                ; Verschiebung in Pixeln
  Y.d
  Farbe.i                            ; RGB des Modells
  Grund.i                            ; RGB dahinter
EndStructure
Structure StlFlaeche
  B.i
  H.i
  *Punkte                            ; je Punkt 4 Bytes: B, G, R, 255, oben links beginnend
  *Tiefe                             ; je Punkt .f, größer = näher
EndStructure
Structure StlSatz                    ; so liegt ein Dreieck im Speicher
  NX.f : NY.f : NZ.f
  AX.f : AY.f : AZ.f
  BX.f : BY.f : BZ.f
  CX.f : CY.f : CZ.f
EndStructure

Global StlAn.i = #True               ; Einstellung: zeigt NC Modelle selbst?

Procedure.s StlZahl(w.d)                                     ; höchstens zwei Stellen, ohne Nullen am Ende
  Protected t.s = ReplaceString(StrD(w, IIfI(Bool(w < 100), 2, 1)), ".", ",")
  While Right(t, 1) = "0" : t = Left(t, Len(t) - 1) : Wend
  ProcedureReturn RTrim(t, ",")
EndProcedure
Procedure.s StlMasse(*m.StlModell)
  ProcedureReturn StlZahl(*m\MaxX - *m\MinX) + " × " + StlZahl(*m\MaxY - *m\MinY) + " × " + StlZahl(*m\MaxZ - *m\MinZ) + " mm"
EndProcedure

Procedure StlFrei(*m.StlModell)
  If *m\Daten : FreeMemory(*m\Daten) : EndIf
  *m\Daten = 0 : *m\Anzahl = 0
EndProcedure

; Grenzen und Normalen; wirft Dreiecke mit unbrauchbaren Zahlen hinaus. #False = nichts übrig
Procedure.i StlOrdnen(*m.StlModell, *halt.Integer)
  Protected *s.StlSatz = *m\Daten, *z = *m\Daten, i, n = *m\Anzahl, gut, x.f, y.f, z.f, ax.f, ay.f, az.f, bx.f, by.f, bz.f, l.f
  Protected x1.f = 1e30, y1.f = 1e30, z1.f = 1e30, x2.f = -1e30, y2.f = -1e30, z2.f = -1e30, a.f, b.f
  For i = 1 To n
    If i & $FFFF = 0 And *halt And *halt\i : ProcedureReturn #False : EndIf
    a = *s\AX : b = *s\AX : If *s\BX < a : a = *s\BX : EndIf : If *s\BX > b : b = *s\BX : EndIf : If *s\CX < a : a = *s\CX : EndIf : If *s\CX > b : b = *s\CX : EndIf
    x = a : ax = b
    a = *s\AY : b = *s\AY : If *s\BY < a : a = *s\BY : EndIf : If *s\BY > b : b = *s\BY : EndIf : If *s\CY < a : a = *s\CY : EndIf : If *s\CY > b : b = *s\CY : EndIf
    y = a : ay = b
    a = *s\AZ : b = *s\AZ : If *s\BZ < a : a = *s\BZ : EndIf : If *s\BZ > b : b = *s\BZ : EndIf : If *s\CZ < a : a = *s\CZ : EndIf : If *s\CZ > b : b = *s\CZ : EndIf
    z = a : az = b
    ; NaN fällt bei jedem Vergleich durch, darum so herum gefragt
    If x > -1e9 And ax < 1e9 And y > -1e9 And ay < 1e9 And z > -1e9 And az < 1e9 And Not IsNAN(*s\AX + *s\BX + *s\CX + *s\AY + *s\BY + *s\CY + *s\AZ + *s\BZ + *s\CZ)
      If x < x1 : x1 = x : EndIf : If y < y1 : y1 = y : EndIf : If z < z1 : z1 = z : EndIf
      If ax > x2 : x2 = ax : EndIf : If ay > y2 : y2 = ay : EndIf : If az > z2 : z2 = az : EndIf
      ax = *s\BX - *s\AX : ay = *s\BY - *s\AY : az = *s\BZ - *s\AZ : bx = *s\CX - *s\AX : by = *s\CY - *s\AY : bz = *s\CZ - *s\AZ
      x = ay * bz - az * by : y = az * bx - ax * bz : z = ax * by - ay * bx : l = Sqr(x * x + y * y + z * z)
      If l > 0 : l = 1 / l : *s\NX = x * l : *s\NY = y * l : *s\NZ = z * l : Else : *s\NX = 0 : *s\NY = 0 : *s\NZ = 1 : EndIf
      If *z <> *s : CopyMemory(*s, *z, #Stl_Satz) : EndIf
      *z + #Stl_Satz : gut + 1
    EndIf
    *s + #Stl_Satz
  Next
  *m\Anzahl = gut : If gut = 0 : ProcedureReturn #False : EndIf
  *m\MinX = x1 : *m\MinY = y1 : *m\MinZ = z1 : *m\MaxX = x2 : *m\MaxY = y2 : *m\MaxZ = z2
  ProcedureReturn #True
EndProcedure

Procedure StlFlaecheWeg(*f.StlFlaeche)
  If *f\Punkte : FreeMemory(*f\Punkte) : EndIf
  If *f\Tiefe : FreeMemory(*f\Tiefe) : EndIf
  *f\Punkte = 0 : *f\Tiefe = 0 : *f\B = 0 : *f\H = 0
EndProcedure
Procedure.i StlFlaeche(*f.StlFlaeche, b.i, h.i)
  If *f\B = b And *f\H = h And *f\Punkte : ProcedureReturn #True : EndIf
  StlFlaecheWeg(*f) : If b < 1 Or h < 1 : ProcedureReturn #False : EndIf
  *f\Punkte = AllocateMemory(b * h * 4, #PB_Memory_NoClear) : *f\Tiefe = AllocateMemory(b * h * 4, #PB_Memory_NoClear)
  If *f\Punkte = 0 Or *f\Tiefe = 0 : StlFlaecheWeg(*f) : ProcedureReturn #False : EndIf
  *f\B = b : *f\H = h : ProcedureReturn #True
EndProcedure

Procedure StlEinpassen(*m.StlModell, *a.StlAnsicht, b.i, h.i)
  Protected i, c.d = Cos(Radian(*a\Dreh)), s.d = Sin(Radian(*a\Dreh)), cp.d = Cos(Radian(*a\Kipp)), sp.d = Sin(Radian(*a\Kipp))
  Protected hx.d = (*m\MaxX - *m\MinX) / 2, hy.d = (*m\MaxY - *m\MinY) / 2, hz.d = (*m\MaxZ - *m\MinZ) / 2, u.d, v.d
  u = Abs(c) * hx + Abs(s) * hy : v = cp * hz + sp * (Abs(s) * hx + Abs(c) * hy)
  If u < 1e-9 And v < 1e-9 : u = 1 : v = 1 : EndIf
  *a\Mass = 0.44 * MinD(b / MaxD(u, 1e-9), h / MaxD(v, 1e-9)) : *a\X = 0 : *a\Y = 0
EndProcedure

Procedure.i StlMalen(*m.StlModell, *a.StlAnsicht, *f.StlFlaeche, *halt.Integer = 0)      ; #False = abgebrochen
  Protected *s.StlSatz, i, b = *f\B, h = *f\H, *punkte = *f\Punkte, *tiefe = *f\Tiefe
  Protected c.f = Cos(Radian(*a\Dreh)), s.f = Sin(Radian(*a\Dreh)), cp.f = Cos(Radian(*a\Kipp)), sp.f = Sin(Radian(*a\Kipp)), mass.f = *a\Mass
  Protected mx.f = (*m\MinX + *m\MaxX) / 2, my.f = (*m\MinY + *m\MaxY) / 2, mz.f = (*m\MinZ + *m\MaxZ) / 2
  ; Bild: rechts = r·(x,y,z), oben = o·(x,y,z), zum Betrachter = t·(x,y,z)
  Protected rx.f = c * mass, ry.f = -s * mass, ox.f = s * sp * mass, oy.f = c * sp * mass, oz.f = cp * mass, tx.f = -s * cp, ty.f = -c * cp, tz.f = sp
  Protected bx0.f = b / 2 + *a\X - (rx * mx + ry * my), by0.f = h / 2 + *a\Y + (ox * mx + oy * my + oz * mz), t0.f = -(tx * mx + ty * my + tz * mz)
  Protected x1.f, y1.f, t1.f, x2.f, y2.f, t2.f, x3.f, y3.f, t3.f, minX.f, maxX.f, minY.f, maxY.f, px1, px2, py1, py2, x, y, k, von, bis, l.f, l2.f, hell.f
  Protected ix1, iy1, ix2, iy2, ix3, iy3, fl, a1, a2, a3, c1, c2, c3, e1, e2, e3, w1, w2, w3, ft.d, t.f, tdx.f, tdy.f, tz1.f, *z.Float, *p.Long, farbe.l
  Protected fr.f = Red(*a\Farbe), fg.f = Green(*a\Farbe), fb.f = Blue(*a\Farbe), grund.l = (Red(*a\Grund) << 16) | (Green(*a\Grund) << 8) | Blue(*a\Grund) | $FF000000
  ; Licht steht beim Betrachter: links oben vorn, dazu ein schwaches von rechts. In die Lage des Modells zurückgedreht
  Protected lr.f = -0.45, lo.f = 0.62, lt.f = 0.64, lx.f = lr * c + lo * s * sp + lt * tx, ly.f = -lr * s + lo * c * sp + lt * ty, lz.f = lo * cp + lt * tz
  Protected mr.f = 0.75, mo.f = 0.10, mt.f = 0.65, kx.f = mr * c + mo * s * sp + mt * tx, ky.f = -mr * s + mo * c * sp + mt * ty, kz.f = mo * cp + mt * tz
  FillMemory(*punkte, b * h * 4, grund, #PB_Long)
  t = -1e30 : FillMemory(*tiefe, b * h * 4, PeekL(@t), #PB_Long)
  *s = *m\Daten
  For i = 1 To *m\Anzahl
    If i & $FFFF = 0 And *halt And *halt\i : ProcedureReturn #False : EndIf
    x1 = rx * *s\AX + ry * *s\AY + bx0 : x2 = rx * *s\BX + ry * *s\BY + bx0 : x3 = rx * *s\CX + ry * *s\CY + bx0
    y1 = by0 - ox * *s\AX - oy * *s\AY - oz * *s\AZ : y2 = by0 - ox * *s\BX - oy * *s\BY - oz * *s\BZ : y3 = by0 - ox * *s\CX - oy * *s\CY - oz * *s\CZ
    minX = x1 : maxX = x1 : If x2 < minX : minX = x2 : EndIf : If x2 > maxX : maxX = x2 : EndIf : If x3 < minX : minX = x3 : EndIf : If x3 > maxX : maxX = x3 : EndIf
    minY = y1 : maxY = y1 : If y2 < minY : minY = y2 : EndIf : If y2 > maxY : maxY = y2 : EndIf : If y3 < minY : minY = y3 : EndIf : If y3 > maxY : maxY = y3 : EndIf
    If maxX > 0 And minX < b And maxY > 0 And minY < h And minX > -#Stl_Weit And maxX < #Stl_Weit And minY > -#Stl_Weit And maxY < #Stl_Weit
      ; Ecken auf 1/256 Punkt gerundet, ab hier ganze Zahlen: Zwei Dreiecke mit gemeinsamer Kante teilen die Punkte genau unter sich auf, ohne Lücke
      ix1 = Int(x1 * 256 + #Stl_Schub) - #Stl_Schub : iy1 = Int(y1 * 256 + #Stl_Schub) - #Stl_Schub : ix2 = Int(x2 * 256 + #Stl_Schub) - #Stl_Schub : iy2 = Int(y2 * 256 + #Stl_Schub) - #Stl_Schub : ix3 = Int(x3 * 256 + #Stl_Schub) - #Stl_Schub : iy3 = Int(y3 * 256 + #Stl_Schub) - #Stl_Schub
      fl = (ix2 - ix1) * (iy3 - iy1) - (ix3 - ix1) * (iy2 - iy1)
      If minX < 0 : px1 = 0 : Else : px1 = Int(minX) : EndIf
      If maxX >= b : px2 = b - 1 : Else : px2 = Int(maxX) : EndIf
      If minY < 0 : py1 = 0 : Else : py1 = Int(minY) : EndIf
      If maxY >= h : py2 = h - 1 : Else : py2 = Int(maxY) : EndIf
      If fl <> 0
        t1 = tx * *s\AX + ty * *s\AY + tz * *s\AZ + t0 : t2 = tx * *s\BX + ty * *s\BY + tz * *s\BZ + t0 : t3 = tx * *s\CX + ty * *s\CY + tz * *s\CZ + t0
        If fl < 0 : fl = -fl : Swap ix2, ix3 : Swap iy2, iy3 : Swap t2, t3 : EndIf
        ; e1 bis e3: auf welcher Seite der drei Kanten liegt der Punkt? Wächst je Punkt um a, je Zeile um c. Genau auf der Kante gehört er nur dem Dreieck rechts oder unter ihr
        a1 = (iy2 - iy3) << 8 : c1 = (ix3 - ix2) << 8 : a2 = (iy3 - iy1) << 8 : c2 = (ix1 - ix3) << 8 : a3 = (iy1 - iy2) << 8 : c3 = (ix2 - ix1) << 8
        x = (px1 << 8) + 128 : y = (py1 << 8) + 128
        e1 = (ix3 - ix2) * (y - iy2) - (iy3 - iy2) * (x - ix2) : e2 = (ix1 - ix3) * (y - iy3) - (iy1 - iy3) * (x - ix3) : e3 = (ix2 - ix1) * (y - iy1) - (iy2 - iy1) * (x - ix1)
        ft = 1 / fl : tdx = (a2 * (t2 - t1) + a3 * (t3 - t1)) * ft : tdy = (c2 * (t2 - t1) + c3 * (t3 - t1)) * ft : tz1 = t1 + (e2 * (t2 - t1) + e3 * (t3 - t1)) * ft
        If a1 < 0 Or (a1 = 0 And c1 < 0) : e1 - 1 : EndIf : If a2 < 0 Or (a2 = 0 And c2 < 0) : e2 - 1 : EndIf : If a3 < 0 Or (a3 = 0 And c3 < 0) : e3 - 1 : EndIf
        l = *s\NX * lx + *s\NY * ly + *s\NZ * lz : l2 = *s\NX * kx + *s\NY * ky + *s\NZ * kz
        If *s\NX * tx + *s\NY * ty + *s\NZ * tz < 0 : l = -l : l2 = -l2 : EndIf      ; Rückseite: offene oder verdrehte Modelle bleiben sichtbar
        If l < 0 : l = 0 : EndIf : If l2 < 0 : l2 = 0 : EndIf
        hell = 0.38 + 0.55 * l + 0.20 * l2 : If hell > 1.1 : hell = 1.1 : EndIf
        x = fr * hell : y = fg * hell : farbe = fb * hell : If x > 255 : x = 255 : EndIf : If y > 255 : y = 255 : EndIf : If farbe > 255 : farbe = 255 : EndIf
        farbe | (x << 16) | (y << 8) | $FF000000
        For y = py1 To py2
          von = 0 : bis = px2 - px1
          If bis < 6                                            ; schmal: jeden Punkt fragen
            w1 = e1 : w2 = e2 : w3 = e3 : t = tz1 : x = (y * b + px1) * 4 : *z = *tiefe + x : *p = *punkte + x
            For x = von To bis
              If (w1 | w2 | w3) >= 0 And t > *z\f : *z\f = t : *p\l = farbe : EndIf
              w1 + a1 : w2 + a2 : w3 + a3 : t + tdx : *z + 4 : *p + 4
            Next
          Else                                                  ; breit: Anfang und Ende der Zeile ausrechnen, dann nur noch die Tiefe vergleichen
            If a1 > 0 : If e1 < 0 : k = (a1 - 1 - e1) / a1 : If k > von : von = k : EndIf : EndIf : ElseIf e1 < 0 : bis = -1 : ElseIf a1 < 0 : k = e1 / -a1 : If k < bis : bis = k : EndIf : EndIf
            If a2 > 0 : If e2 < 0 : k = (a2 - 1 - e2) / a2 : If k > von : von = k : EndIf : EndIf : ElseIf e2 < 0 : bis = -1 : ElseIf a2 < 0 : k = e2 / -a2 : If k < bis : bis = k : EndIf : EndIf
            If a3 > 0 : If e3 < 0 : k = (a3 - 1 - e3) / a3 : If k > von : von = k : EndIf : EndIf : ElseIf e3 < 0 : bis = -1 : ElseIf a3 < 0 : k = e3 / -a3 : If k < bis : bis = k : EndIf : EndIf
            t = tz1 + von * tdx : x = (y * b + px1 + von) * 4 : *z = *tiefe + x : *p = *punkte + x
            For x = von To bis
              If t > *z\f : *z\f = t : *p\l = farbe : EndIf
              t + tdx : *z + 4 : *p + 4
            Next
          EndIf
          e1 + c1 : e2 + c2 : e3 + c3 : tz1 + tdy
        Next
      EndIf
    EndIf
    *s + #Stl_Satz
  Next
  ProcedureReturn #True
EndProcedure

; Dunkle Linien, wo etwas vor etwas anderem liegt oder eine Fläche abknickt; breit = Punkte
Procedure StlKanten(*f.StlFlaeche, mass.d, breit.i = 1)
  Protected x, y, b = *f\B, h = *f\H, *p.Long, *r.Long, *u.Long, *z.Float, *zr.Float, *zl.Float, *zu.Float, *zo.Float, c.l, d, e, g, kante, grenze.f = 2.5 * breit / mass, zeile = b * 4 * breit, w = 4 * breit, k.f
  ; Liegen Körper aneinander, blitzt an der Naht manchmal ein einzelner Punkt der Innenwand durch: wie seine vier Nachbarn malen
  For y = 1 To h - 2
    *p = *f\Punkte + (y * b + 1) * 4 : *z = *f\Tiefe + (y * b + 1) * 4
    For x = 1 To b - 2
      If *p\l <> PeekL(*p - 4) : c = PeekL(*p - 4)
        If c = PeekL(*p + 4) And c = PeekL(*p - b * 4) And c = PeekL(*p + b * 4)
          k = PeekF(*z - 4) - *z\f : If k < grenze And k > -grenze : *p\l = c : EndIf
        EndIf
      EndIf
      *p + 4 : *z + 4
    Next
  Next
  For y = breit To h - 1 - breit
    *p = *f\Punkte + (y * b + breit) * 4 : *r = *p + w : *u = *p + zeile : *z = *f\Tiefe + (y * b + breit) * 4 : *zr = *z + w : *zl = *z - w : *zu = *z + zeile : *zo = *z - zeile
    For x = breit To b - 1 - breit
      If *z\f > -1e29
        kante = #False : c = *p\l
        If *r\l <> c Or *u\l <> c Or *zl\f < -1e29 Or *zo\f < -1e29
          g = (c >> 8) & 255 : d = g - ((*r\l >> 8) & 255) : e = g - ((*u\l >> 8) & 255)
          If *zr\f < -1e29 Or *zu\f < -1e29 Or *zl\f < -1e29 Or *zo\f < -1e29 : kante = #True
          ElseIf d > 22 Or d < -22 Or e > 22 Or e < -22 : kante = #True : EndIf
        EndIf
        If Not kante                                            ; Tiefe springt, auch wenn beide Flächen gleich hell sind
          k = *zl\f + *zr\f - 2 * *z\f : If k < 0 : k = -k : EndIf : If k > grenze And k < 1e29 : kante = #True : EndIf
          k = *zo\f + *zu\f - 2 * *z\f : If k < 0 : k = -k : EndIf : If k > grenze And k < 1e29 : kante = #True : EndIf
        EndIf
        If kante : *p\l = ((c >> 1) & $7F7F7F) - ((c >> 3) & $1F1F1F) | $FF000000 : EndIf
      EndIf
      *p + 4 : *r + 4 : *u + 4 : *z + 4 : *zr + 4 : *zl + 4 : *zu + 4 : *zo + 4
    Next
  Next
EndProcedure

; Doppelt so groß gemalt, je vier Punkte zu einem gemittelt: glatte Kanten. Ergebnis steht vorn in *f\Punkte, halb so breit und hoch
Procedure StlGlaetten(*f.StlFlaeche)
  Protected x, y, b = *f\B, *z.Long = *f\Punkte, *o.Long, *u.Long, c1, c2, c3, c4
  For y = 0 To *f\H / 2 - 1
    *o = *f\Punkte + y * 2 * b * 4 : *u = *o + b * 4
    For x = 1 To b / 2
      c1 = *o\l & $FFFFFF : *o + 4 : c2 = *o\l & $FFFFFF : *o + 4 : c3 = *u\l & $FFFFFF : *u + 4 : c4 = *u\l & $FFFFFF : *u + 4
      *z\l = ((((c1 & $FF00FF) + (c2 & $FF00FF) + (c3 & $FF00FF) + (c4 & $FF00FF)) >> 2) & $FF00FF) | ((((c1 & $FF00) + (c2 & $FF00) + (c3 & $FF00) + (c4 & $FF00)) >> 2) & $FF00) | $FF000000
      *z + 4
    Next
  Next
EndProcedure

; --- Lesen -----------------------------------------------------------------------------------------------------------
Procedure.i StlTextLesen(*m.StlModell, *p, laenge.i, *halt.Integer)      ; „vertex x y z“, je drei ein Dreieck
  Protected *a.Ascii = *p, *ende = *p + laenge, platz = 1024, *d, *neu, n, ecke, k, wert.d, zehn.d, teil, minus, ex, exMinus, ziffern, *w.Float
  *d = AllocateMemory(platz * #Stl_Satz, #PB_Memory_NoClear) : If *d = 0 : ProcedureReturn #False : EndIf
  While *a + 6 < *ende
    If (*a\a | 32) = 'f' And (PeekA(*a + 1) | 32) = 'a' And (PeekA(*a + 2) | 32) = 'c' And (PeekA(*a + 4) | 32) = 't' : ecke = 0 : *a + 5 : Continue : EndIf      ; „facet“, „endfacet“: neues Dreieck, auch wenn dem davor eine Ecke fehlt
    If (*a\a | 32) <> 'v' Or (PeekA(*a + 1) | 32) <> 'e' Or (PeekA(*a + 5) | 32) <> 'x' Or PeekA(*a + 6) > 32 : *a + 1 : Continue : EndIf
    *a + 6
    If ecke = 0 And n >= platz
      If n >= #Stl_MaxDreiecke : Break : EndIf
      platz * 2 : *neu = ReAllocateMemory(*d, platz * #Stl_Satz, #PB_Memory_NoClear) : If *neu = 0 : FreeMemory(*d) : ProcedureReturn #False : EndIf
      *d = *neu : If *halt And *halt\i : FreeMemory(*d) : ProcedureReturn #False : EndIf
    EndIf
    *w = *d + n * #Stl_Satz + 12 + ecke * 12
    For k = 1 To 3
      While *a < *ende And *a\a <= 32 : *a + 1 : Wend
      minus = #False : wert = 0 : teil = 0 : ziffern = 0 : zehn = 1
      If *a < *ende And (*a\a = '-' Or *a\a = '+') : minus = Bool(*a\a = '-') : *a + 1 : EndIf
      While *a < *ende
        If *a\a >= '0' And *a\a <= '9' : wert = wert * 10 + (*a\a - '0') : ziffern + 1 : If teil : zehn * 10 : EndIf
        ElseIf *a\a = '.' And teil = 0 : teil = 1 : Else : Break : EndIf
        *a + 1
      Wend
      If ziffern = 0 : Break 1 : EndIf
      wert / zehn
      If *a < *ende And (*a\a | 32) = 'e'
        *a + 1 : ex = 0 : exMinus = #False : If *a < *ende And (*a\a = '-' Or *a\a = '+') : exMinus = Bool(*a\a = '-') : *a + 1 : EndIf
        While *a < *ende And *a\a >= '0' And *a\a <= '9' : If ex < 1000 : ex = ex * 10 + *a\a - '0' : EndIf : *a + 1 : Wend
        If exMinus : ex = -ex : EndIf : wert * Pow(10, ex)
      EndIf
      If minus : wert = -wert : EndIf
      *w\f = wert : *w + 4
    Next
    If k <= 3 : Continue : EndIf                                 ; keine drei Zahlen: diese Ecke gibt es nicht
    ecke + 1 : If ecke = 3 : ecke = 0 : n + 1 : EndIf
  Wend
  If n = 0 : FreeMemory(*d) : ProcedureReturn #False : EndIf
  *m\Daten = *d : *m\Anzahl = n : ProcedureReturn #True
EndProcedure

Procedure.i StlLesen(pfad.s, *m.StlModell, *fehler.String, *halt.Integer = 0)
  Protected f, gr.q, n.q, *p, *d, gelesen, stueck, wo.q
  ClearStructure(*m, StlModell) : *fehler\s = ""
  f = ReadFile(#PB_Any, pfad, #PB_File_SharedRead) : If f = 0 : *fehler\s = "Die Datei lässt sich nicht lesen." : ProcedureReturn #False : EndIf
  gr = Lof(f)
  If gr >= 84
    FileSeek(f, 80) : n = ReadLong(f) & $FFFFFFFF
    If n > 0 And 84 + n * #Stl_Satz <= gr : *m\Binaer = #True : EndIf      ; „solid“ am Anfang sagt nichts, das schreiben auch manche in die binäre Fassung
  EndIf
  If *m\Binaer
    If n > #Stl_MaxDreiecke : CloseFile(f) : *fehler\s = "Das Modell hat " + Str(n / 1000000) + " Millionen Dreiecke, das ist hier zu viel." : ProcedureReturn #False : EndIf
    *d = AllocateMemory(n * #Stl_Satz, #PB_Memory_NoClear) : gr = n * #Stl_Satz
  ElseIf gr > #Stl_MaxText : CloseFile(f) : *fehler\s = "Die Datei ist zu groß." : ProcedureReturn #False
  ElseIf gr > 0 : *d = AllocateMemory(gr, #PB_Memory_NoClear) : FileSeek(f, 0) : EndIf
  If *d = 0 : CloseFile(f) : *fehler\s = IIfS(Bool(gr = 0), "Die Datei ist leer.", "Dafür reicht der Speicher nicht.") : ProcedureReturn #False : EndIf
  While wo < gr                                                ; in Stücken: Abbrechen geht auch auf einem langsamen Laufwerk
    stueck = ReadData(f, *d + wo, MinI(gr - wo, 8388608)) : If stueck <= 0 : Break : EndIf
    wo + stueck : If *halt And *halt\i : Break : EndIf
  Wend
  CloseFile(f)
  If wo < gr : FreeMemory(*d) : *fehler\s = "Die Datei lässt sich nicht ganz lesen." : ProcedureReturn #False : EndIf
  If *m\Binaer : *m\Daten = *d : *m\Anzahl = n
  Else
    n = StlTextLesen(*m, *d, gr, *halt) : FreeMemory(*d)
    If n = 0 : *fehler\s = "Das ist kein STL-Modell." : ProcedureReturn #False : EndIf
  EndIf
  If Not StlOrdnen(*m, *halt) : StlFrei(*m) : *fehler\s = "In der Datei steht kein brauchbares Dreieck." : ProcedureReturn #False : EndIf
  ProcedureReturn #True
EndProcedure
