; format.pbi – Anzeigeformate: Größe, Datum, Zähler (SimpliNC PB, Vorbild ~/Projects/SimpliNC/core/formats.py)
; Ohne GUI, nur Rechnen mit Zahlen und Text. Alle Prozeduren beginnen mit "Fmt".
;
;   FmtGroesse(bytes.q)                 1234567 → "1,2 MB", 999 → "999 B"
;   FmtDatum(datum.q, jetzt.q)          "Heute, 13:07" oder "22.07.26, 13:07", 0 → "?"
;   FmtDatumStufe(datum.q, jetzt.q, stufe)  dasselbe kürzer für schmale Spalten (0 voll, 1 kurz, 2 am kürzesten)
;   FmtZaehler(ordner, dateien, links)  "3 Ordner, 5 Dateien", Links nur wenn > 0
;
; Datum und jetzt sind PureBasic-Datumswerte (Sekunden seit 1970 in Ortszeit, wie Date() und GetFileDate()).
; Beide müssen aus derselben Quelle stammen, sonst stimmt "Heute" nicht.

EnableExplicit

; Größe wie human_size: unter 1024 "n B", sonst KB/MB/GB/TB/PB (1024er-Schritte), eine Nachkommastelle unter 100,
; sonst keine. Komma statt Punkt. Gerundet wird wie in Python (auch "1024 KB" kurz unter 1 MB, genau wie dort).
; Rechnet in .d (FALLSTRICKE 2.1, 2.2): StrD() statt Zuweisung an eine Ganzzahl.
Procedure.s FmtGroesse(bytes.q)
  Protected wert.d, i.i, einheit.s, text.s
  If bytes < 1024
    ProcedureReturn Str(bytes) + " B"
  EndIf
  wert = bytes
  For i = 1 To 5
    wert = wert / 1024.0
    einheit = StringField("KB|MB|GB|TB|PB", i, "|")
    If wert < 1024.0 Or i = 5
      Break
    EndIf
  Next
  If wert < 100.0
    text = StrD(wert, 1)
  Else
    text = StrD(wert, 0)
  EndIf
  ProcedureReturn ReplaceString(text, ".", ",") + " " + einheit
EndProcedure

; Datum wie human_date: gleicher Kalendertag wie jetzt → "Heute, HH:MM", sonst "TT.MM.JJ, HH:MM".
; 0 (unbekannt) und nicht darstellbare Werte ergeben "?".
Procedure.s FmtDatum(datum.q, jetzt.q)
  Protected text.s
  If datum = 0
    ProcedureReturn "?"
  EndIf
  text = FormatDate("%dd.%mm.%yy, %hh:%ii", datum)
  If text = ""
    ProcedureReturn "?"
  EndIf
  If Year(datum) = Year(jetzt) And Month(datum) = Month(jetzt) And Day(datum) = Day(jetzt)
    ProcedureReturn FormatDate("Heute, %hh:%ii", datum)
  EndIf
  ProcedureReturn text
EndProcedure

; Kürzere Fassungen für schmale Spalten (1.4.3; vorher stand dort „Heute, 08:…“). Nie zweideutig: Eine Uhrzeit allein heißt
; heute, ein Tag ohne Jahr heißt dieses Jahr, sonst bleibt nur die Jahreszahl.
;   0  "Heute, 13:07" · "22.07.26, 13:07"     1  "13:07" · "22.07.26"     2  "13:07" · "22.07." · "2025"
Procedure.s FmtDatumStufe(datum.q, jetzt.q, stufe.i)
  Protected voll.s = FmtDatum(datum, jetzt)
  If stufe <= 0 Or voll = "?" : ProcedureReturn voll : EndIf
  If Year(datum) = Year(jetzt) And Month(datum) = Month(jetzt) And Day(datum) = Day(jetzt) : ProcedureReturn FormatDate("%hh:%ii", datum) : EndIf
  If stufe = 1 : ProcedureReturn FormatDate("%dd.%mm.%yy", datum) : EndIf
  If Year(datum) = Year(jetzt) : ProcedureReturn FormatDate("%dd.%mm.", datum) : EndIf
  ProcedureReturn FormatDate("%yyyy", datum)
EndProcedure

; Zähler für die Fußzeile: "1 Ordner, 1 Datei", "3 Ordner, 5 Dateien", mit Links "…, 2 Links" (nur wenn > 0).
Procedure.s FmtZaehler(ordner.i, dateien.i, links.i)
  Protected text.s
  text = Str(ordner) + " Ordner, " + Str(dateien)
  If dateien = 1
    text + " Datei"
  Else
    text + " Dateien"
  EndIf
  If links > 0
    text + ", " + Str(links)
    If links = 1
      text + " Link"
    Else
      text + " Links"
    EndIf
  EndIf
  ProcedureReturn text
EndProcedure
