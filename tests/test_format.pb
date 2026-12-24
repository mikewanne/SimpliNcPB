; PureUnit-Tests für src/kern/format.pbi – ausführen: pb test tests/test_format.pb
; Sollwerte aus core/formats.py (human_size, human_date) mit Python nachgerechnet.
XIncludeFile "../src/kern/format.pbi"

ProcedureUnit Groesse_unter_1024_in_Byte()
  AssertString(FmtGroesse(0), "0 B")
  AssertString(FmtGroesse(1), "1 B")
  AssertString(FmtGroesse(1023), "1023 B")
EndProcedureUnit

ProcedureUnit Groesse_Einheitenwechsel_bei_1024()
  AssertString(FmtGroesse(1024), "1,0 KB")
  AssertString(FmtGroesse(1536), "1,5 KB")
  AssertString(FmtGroesse(1048576), "1,0 MB")
  AssertString(FmtGroesse(1073741824), "1,0 GB")
  AssertString(FmtGroesse(51200), "50,0 KB", "zweistellig behält die Nachkommastelle")
EndProcedureUnit

ProcedureUnit Groesse_Beispiel_aus_der_Aufgabe()
  AssertString(FmtGroesse(1234567), "1,2 MB")
EndProcedureUnit

ProcedureUnit Groesse_ab_100_ohne_Nachkomma()
  AssertString(FmtGroesse(102400), "100 KB")
  AssertString(FmtGroesse(102912), "100 KB", "100,5 → gerade Zahl wie Python")
  AssertString(FmtGroesse(103936), "102 KB", "101,5 → 102")
  AssertString(FmtGroesse(500 * 1048576), "500 MB")
EndProcedureUnit

ProcedureUnit Groesse_Rundung_wie_Python()
  AssertString(FmtGroesse(1075), "1,0 KB", "1,0498 → 1,0")
  AssertString(FmtGroesse(1331), "1,3 KB", "1,2998 → 1,3")
  AssertString(FmtGroesse(102310), "99,9 KB", "99,91 bleibt mit Nachkomma")
  AssertString(FmtGroesse(102349), "100,0 KB", "99,95 rundet auf 100,0 (Nachkomma bleibt, wie in Python)")
  AssertString(FmtGroesse(1048575), "1024 KB", "kurz unter 1 MB bleibt KB, wie in Python")
EndProcedureUnit

ProcedureUnit Groesse_grosse_Werte_nur_mit_Quad()
  AssertString(FmtGroesse(5497558138880), "5,0 TB")
  AssertString(FmtGroesse(1125899906842624), "1,0 PB")
  AssertString(FmtGroesse(9223372036854775807), "8192 PB", "Quad-Maximum, keine Einheit über PB")
EndProcedureUnit

ProcedureUnit Datum_heute_zeigt_nur_Uhrzeit()
  Protected jetzt.q = Date(2026, 7, 22, 15, 0, 0)
  AssertString(FmtDatum(Date(2026, 7, 22, 13, 7, 0), jetzt), "Heute, 13:07")
  AssertString(FmtDatum(Date(2026, 7, 22, 0, 0, 0), jetzt), "Heute, 00:00", "Mitternacht heute")
  AssertString(FmtDatum(Date(2026, 7, 22, 23, 59, 59), jetzt), "Heute, 23:59", "später am selben Tag")
EndProcedureUnit

ProcedureUnit Datum_anderer_Tag_mit_Datum()
  Protected jetzt.q = Date(2026, 7, 22, 15, 0, 0)
  AssertString(FmtDatum(Date(2026, 7, 21, 23, 59, 0), jetzt), "21.07.26, 23:59", "gestern, eine Minute vor Mitternacht")
  AssertString(FmtDatum(Date(2026, 7, 23, 0, 0, 0), jetzt), "23.07.26, 00:00", "morgen")
  AssertString(FmtDatum(Date(2025, 7, 22, 13, 7, 0), jetzt), "22.07.25, 13:07", "gleicher Tag, anderes Jahr")
  AssertString(FmtDatum(Date(2026, 6, 22, 13, 7, 0), jetzt), "22.06.26, 13:07", "gleicher Tag, anderer Monat")
EndProcedureUnit

ProcedureUnit Datum_Beispiel_aus_der_Aufgabe()
  Protected jetzt.q = Date(2026, 12, 20, 9, 0, 0)
  AssertString(FmtDatum(Date(2026, 7, 22, 13, 7, 0), jetzt), "22.07.26, 13:07")
EndProcedureUnit

ProcedureUnit Datum_unbekannt_und_ungueltig()
  Protected jetzt.q = Date(2026, 7, 22, 15, 0, 0)
  AssertString(FmtDatum(0, jetzt), "?", "0 = unbekannt")
  AssertString(FmtDatum(Date(1999, 12, 31, 23, 59, 0), jetzt), "31.12.99, 23:59", "zweistelliges Jahr")
  AssertString(FmtDatum(Date(1960, 5, 1, 8, 5, 0), jetzt), "01.05.60, 08:05", "vor 1970 (negativer Wert)")
EndProcedureUnit

ProcedureUnit Zaehler_Mehrzahl()
  AssertString(FmtZaehler(3, 5, 0), "3 Ordner, 5 Dateien")
  AssertString(FmtZaehler(0, 0, 0), "0 Ordner, 0 Dateien")
  AssertString(FmtZaehler(1200, 1000, 0), "1200 Ordner, 1000 Dateien")
EndProcedureUnit

ProcedureUnit Zaehler_Einzahl()
  AssertString(FmtZaehler(1, 1, 0), "1 Ordner, 1 Datei")
  AssertString(FmtZaehler(2, 1, 0), "2 Ordner, 1 Datei")
  AssertString(FmtZaehler(1, 2, 0), "1 Ordner, 2 Dateien")
EndProcedureUnit

ProcedureUnit Zaehler_Links_nur_wenn_vorhanden()
  AssertString(FmtZaehler(3, 5, 1), "3 Ordner, 5 Dateien, 1 Link")
  AssertString(FmtZaehler(3, 5, 2), "3 Ordner, 5 Dateien, 2 Links")
  AssertString(FmtZaehler(0, 1, 7), "0 Ordner, 1 Datei, 7 Links")
EndProcedureUnit

ProcedureUnit DatumStufe_0_wie_FmtDatum_und_heute()
  Protected jetzt.q = Date(2026, 7, 22, 15, 0, 0)
  Protected heute.q = Date(2026, 7, 22, 13, 7, 0)
  Protected gestern.q = Date(2026, 7, 21, 23, 59, 0)
  Protected vorjahr.q = Date(2025, 7, 22, 13, 7, 0)
  AssertString(FmtDatumStufe(heute, jetzt, 0), FmtDatum(heute, jetzt), "Stufe 0 = FmtDatum heute")
  AssertString(FmtDatumStufe(gestern, jetzt, 0), FmtDatum(gestern, jetzt), "Stufe 0 = FmtDatum gestern")
  AssertString(FmtDatumStufe(vorjahr, jetzt, 0), FmtDatum(vorjahr, jetzt), "Stufe 0 = FmtDatum voriges Jahr")
  AssertString(FmtDatumStufe(heute, jetzt, 0), "Heute, 13:07", "Stufe 0 heute voll")
  AssertString(FmtDatumStufe(heute, jetzt, 1), "13:07", "heute Stufe 1 nur Uhrzeit")
  AssertString(FmtDatumStufe(heute, jetzt, 2), "13:07", "heute Stufe 2 nur Uhrzeit")
EndProcedureUnit

ProcedureUnit DatumStufe_gestern_vorjahr_Jahreswechsel_und_0()
  Protected jetzt.q = Date(2026, 7, 22, 15, 0, 0)
  Protected gestern.q = Date(2026, 7, 21, 23, 59, 0)
  Protected vorjahr.q = Date(2025, 7, 22, 13, 7, 0)
  AssertString(FmtDatumStufe(gestern, jetzt, 1), "21.07.26", "gestern Stufe 1")
  AssertString(FmtDatumStufe(gestern, jetzt, 2), "21.07.", "gestern Stufe 2 ohne Jahr")
  AssertString(FmtDatumStufe(vorjahr, jetzt, 1), "22.07.25", "voriges Jahr Stufe 1")
  AssertString(FmtDatumStufe(vorjahr, jetzt, 2), "2025", "voriges Jahr Stufe 2 nur Jahr")
  Protected neujahr.q = Date(2026, 1, 1, 0, 5, 0)
  Protected silvester.q = Date(2025, 12, 31, 23, 59, 0)
  AssertString(FmtDatumStufe(silvester, neujahr, 0), "31.12.25, 23:59", "31.12. Stufe 0")
  AssertString(FmtDatumStufe(silvester, neujahr, 1), "31.12.25", "31.12. Stufe 1")
  AssertString(FmtDatumStufe(silvester, neujahr, 2), "2025", "31.12. Stufe 2")
  AssertString(FmtDatumStufe(neujahr, neujahr, 0), "Heute, 00:05", "1.1. Stufe 0")
  AssertString(FmtDatumStufe(neujahr, neujahr, 2), "00:05", "1.1. heute Stufe 2")
  AssertString(FmtDatumStufe(0, jetzt, 0), "?", "Datum 0 Stufe 0")
  AssertString(FmtDatumStufe(0, jetzt, 1), "?", "Datum 0 Stufe 1")
  AssertString(FmtDatumStufe(0, jetzt, 2), "?", "Datum 0 Stufe 2")
EndProcedureUnit
