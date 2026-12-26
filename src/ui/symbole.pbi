; symbole.pbi – selbst gezeichnete Linien-Symbole für Knöpfe und Seitenleiste (Claude, 22.12.2026)
; SVG-Pfade in einem 24×24-Raster, gezeichnet mit der Vektorbibliothek: scharf in jeder Größe, gleich auf jedem System.
; Nur innerhalb von StartVectorDrawing() … StopVectorDrawing() mit Einheit Pixel aufrufen.
EnableExplicit

Enumeration Symbole
  #Sym_Keins
  #Sym_Stopp
  #Sym_Kopieren
  #Sym_Verschieben
  #Sym_Anfang
  #Sym_Ende
  #Sym_Stern
  #Sym_Liste
  #Sym_Papierkorb
  #Sym_Zahnrad
  #Sym_Unter
  #Sym_Neben
  #Sym_Laufwerk
  #Sym_Haus
  #Sym_Dokument
  #Sym_Bild
  #Sym_Musik
  #Sym_Film
  #Sym_Schreibtisch
  #Sym_Laden
  #Sym_Wolke
  #Sym_Abgleich
  #Sym_Wurzel
  #Sym_Ordner
  #Sym_Netz
  #Sym_Auswerfen
  #Sym_Rechner
  #Sym_Zurueck
  #Sym_EigenesFenster
  #Sym_Plus
  #Sym_Programm
  #Sym_Brief
  #Sym_Umwandeln
  #Sym_Vergleich
  #Sym_Einrasten
  #Sym_Sichern
  #Sym_Werkzeug
  #Sym_Besen
  #Sym_Terminal
  #Sym_Abspielen
  #Sym_Pause
  #Sym_Ton
  #Sym_TonAus
  #Sym_Vollbild
  #Sym_VollbildAus
  #Sym_Anzahl
EndEnumeration

Global Dim SymbolPfad.s(#Sym_Anzahl)
SymbolPfad(#Sym_Werkzeug) = "M 5.2 8.5 L 18.8 8.5 C 19.7 8.5 20.5 9.3 20.5 10.2 L 20.5 17.8 C 20.5 18.7 19.7 19.5 18.8 19.5 L 5.2 19.5 C 4.3 19.5 3.5 18.7 3.5 17.8 L 3.5 10.2 C 3.5 9.3 4.3 8.5 5.2 8.5 Z M 8.7 8.5 L 8.7 6.2 C 8.7 5.4 9.3 4.8 10.1 4.8 L 13.9 4.8 C 14.7 4.8 15.3 5.4 15.3 6.2 L 15.3 8.5 M 3.5 13.2 L 20.5 13.2 M 9 12 L 9 14.6 M 15 12 L 15 14.6"      ; Werkzeugkasten
SymbolPfad(#Sym_Besen) = "M 20 4 L 13.2 10.8 M 11 8.8 L 15.2 13 C 14.4 16.6 11.4 19.8 6.6 20.6 L 3.4 17.4 C 7.4 16.8 10.2 13 11 8.8 Z M 7.4 16.2 L 10 18.8"
SymbolPfad(#Sym_Terminal) = "M 5.1 4.5 L 18.9 4.5 C 20 4.5 20.9 5.4 20.9 6.5 L 20.9 17.5 C 20.9 18.6 20 19.5 18.9 19.5 L 5.1 19.5 C 4 19.5 3.1 18.6 3.1 17.5 L 3.1 6.5 C 3.1 5.4 4 4.5 5.1 4.5 Z M 7 9 L 10.2 12 L 7 15 M 12.2 15.4 L 16.8 15.4"
SymbolPfad(#Sym_Stopp) = "M 6 6 L 18 18 M 18 6 L 6 18"
SymbolPfad(#Sym_Kopieren) = "M 10.5 8.5 L 18.5 8.5 C 19.6 8.5 20.5 9.4 20.5 10.5 L 20.5 18.5 C 20.5 19.6 19.6 20.5 18.5 20.5 L 10.5 20.5 C 9.4 20.5 8.5 19.6 8.5 18.5 L 8.5 10.5 C 8.5 9.4 9.4 8.5 10.5 8.5 Z M 5.5 15.5 C 4.3 15.5 3.5 14.7 3.5 13.5 L 3.5 5.5 C 3.5 4.3 4.3 3.5 5.5 3.5 L 13.5 3.5 C 14.7 3.5 15.5 4.3 15.5 5.5"
SymbolPfad(#Sym_Verschieben) = "M 12 3 L 12 21 M 3 12 L 21 12 M 9.4 5.6 L 12 3 L 14.6 5.6 M 9.4 18.4 L 12 21 L 14.6 18.4 M 5.6 9.4 L 3 12 L 5.6 14.6 M 18.4 9.4 L 21 12 L 18.4 14.6"
SymbolPfad(#Sym_Anfang) = "M 5 4 L 19 4 M 12 20.5 L 12 8.5 M 7 13.5 L 12 8.5 L 17 13.5"
SymbolPfad(#Sym_Ende) = "M 5 20 L 19 20 M 12 3.5 L 12 15.5 M 7 10.5 L 12 15.5 L 17 10.5"
SymbolPfad(#Sym_Stern) = "M 12 3.5 L 14.35 9.56 L 20.84 9.93 L 15.8 14.04 L 17.47 20.32 L 12 16.8 L 6.53 20.32 L 8.2 14.04 L 3.16 9.93 L 9.65 9.56 Z"
SymbolPfad(#Sym_Liste) = "M 8.5 6.5 L 20 6.5 M 8.5 12 L 20 12 M 8.5 17.5 L 20 17.5 M 4 6.5 L 4.6 6.5 M 4 12 L 4.6 12 M 4 17.5 L 4.6 17.5"
SymbolPfad(#Sym_Papierkorb) = "M 4 6.8 L 20 6.8 M 9 6.8 L 9 4 L 15 4 L 15 6.8 M 6.2 6.8 L 7.2 20.3 L 16.8 20.3 L 17.8 6.8 M 10.2 10.5 L 10.5 16.7 M 13.8 10.5 L 13.5 16.7"
SymbolPfad(#Sym_Zahnrad) = "M 18.46 10.21 L 21.26 10.41 L 21.26 13.59 L 18.46 13.79 L 17.83 15.3 L 19.68 17.43 L 17.43 19.68 L 15.3 17.83 L 13.79 18.46 L 13.59 21.26 L 10.41 21.26 L 10.21 18.46 L 8.7 17.83 L 6.57 19.68 L 4.32 17.43 L 6.17 15.3 L 5.54 13.79 L 2.74 13.59 L 2.74 10.41 L 5.54 10.21 L 6.17 8.7 L 4.32 6.57 L 6.57 4.32 L 8.7 6.17 L 10.21 5.54 L 10.41 2.74 L 13.59 2.74 L 13.79 5.54 L 15.3 6.17 L 17.43 4.32 L 19.68 6.57 L 17.83 8.7 Z M 15 12 C 15 13.66 13.66 15 12 15 C 10.34 15 9 13.66 9 12 C 9 10.34 10.34 9 12 9 C 13.66 9 15 10.34 15 12 Z"
SymbolPfad(#Sym_Unter) = "M 5.6 3.5 L 18.4 3.5 C 19.28 3.5 20 4.22 20 5.1 L 20 9.1 C 20 9.98 19.28 10.7 18.4 10.7 L 5.6 10.7 C 4.72 10.7 4 9.98 4 9.1 L 4 5.1 C 4 4.22 4.72 3.5 5.6 3.5 Z M 5.6 13.3 L 18.4 13.3 C 19.28 13.3 20 14.02 20 14.9 L 20 18.9 C 20 19.78 19.28 20.5 18.4 20.5 L 5.6 20.5 C 4.72 20.5 4 19.78 4 18.9 L 4 14.9 C 4 14.02 4.72 13.3 5.6 13.3 Z"
SymbolPfad(#Sym_Neben) = "M 5.1 4 L 9.1 4 C 9.98 4 10.7 4.72 10.7 5.6 L 10.7 18.4 C 10.7 19.28 9.98 20 9.1 20 L 5.1 20 C 4.22 20 3.5 19.28 3.5 18.4 L 3.5 5.6 C 3.5 4.72 4.22 4 5.1 4 Z M 14.9 4 L 18.9 4 C 19.78 4 20.5 4.72 20.5 5.6 L 20.5 18.4 C 20.5 19.28 19.78 20 18.9 20 L 14.9 20 C 14.02 20 13.3 19.28 13.3 18.4 L 13.3 5.6 C 13.3 4.72 14.02 4 14.9 4 Z"
SymbolPfad(#Sym_Laufwerk) = "M 5.2 7 L 18.8 7 C 20.02 7 21 7.98 21 9.2 L 21 14.8 C 21 16.02 20.02 17 18.8 17 L 5.2 17 C 3.98 17 3 16.02 3 14.8 L 3 9.2 C 3 7.98 3.98 7 5.2 7 Z M 6.5 13.5 L 12 13.5 M 16.8 13.5 L 17.2 13.5"
SymbolPfad(#Sym_Haus) = "M 3.5 11.5 L 12 4 L 20.5 11.5 M 5.8 9.8 L 5.8 20 L 18.2 20 L 18.2 9.8 M 10 20 L 10 14 L 14 14 L 14 20"
SymbolPfad(#Sym_Dokument) = "M 6 3.5 L 14 3.5 L 18.5 8 L 18.5 20.5 L 6 20.5 Z M 14 3.5 L 14 8 L 18.5 8 M 9 12.5 L 15.5 12.5 M 9 16 L 15.5 16"
SymbolPfad(#Sym_Bild) = "M 5.5 5 L 18.5 5 C 19.6 5 20.5 5.9 20.5 7 L 20.5 17 C 20.5 18.1 19.6 19 18.5 19 L 5.5 19 C 4.4 19 3.5 18.1 3.5 17 L 3.5 7 C 3.5 5.9 4.4 5 5.5 5 Z M 4 16.5 L 9 11.5 L 13 15.5 L 15.5 13 L 20 17 M 16.7 9.3 C 16.7 9.96 16.16 10.5 15.5 10.5 C 14.84 10.5 14.3 9.96 14.3 9.3 C 14.3 8.64 14.84 8.1 15.5 8.1 C 16.16 8.1 16.7 8.64 16.7 9.3 Z"
SymbolPfad(#Sym_Musik) = "M 9 17.5 L 9 5.5 L 19 3.8 L 19 15.5 M 9 17.5 C 9 18.83 7.93 19.9 6.6 19.9 C 5.27 19.9 4.2 18.83 4.2 17.5 C 4.2 16.17 5.27 15.1 6.6 15.1 C 7.93 15.1 9 16.17 9 17.5 Z M 19 15.5 C 19 16.83 17.93 17.9 16.6 17.9 C 15.27 17.9 14.2 16.83 14.2 15.5 C 14.2 14.17 15.27 13.1 16.6 13.1 C 17.93 13.1 19 14.17 19 15.5 Z"
SymbolPfad(#Sym_Film) = "M 5.5 5 L 18.5 5 C 19.6 5 20.5 5.9 20.5 7 L 20.5 17 C 20.5 18.1 19.6 19 18.5 19 L 5.5 19 C 4.4 19 3.5 18.1 3.5 17 L 3.5 7 C 3.5 5.9 4.4 5 5.5 5 Z M 10 9 L 15 12 L 10 15 Z"
SymbolPfad(#Sym_Abspielen) = "M 7 4.5 L 20 12 L 7 19.5 Z"
SymbolPfad(#Sym_Pause) = "M 6.5 5 L 9.5 5 L 9.5 19 L 6.5 19 Z M 14.5 5 L 17.5 5 L 17.5 19 L 14.5 19 Z"
SymbolPfad(#Sym_Ton) = "M 3.5 9.5 L 7.5 9.5 L 12.5 5.5 L 12.5 18.5 L 7.5 14.5 L 3.5 14.5 Z M 16 9.2 C 17.6 10.7 17.6 13.3 16 14.8 M 18.6 6.8 C 21.6 9.7 21.6 14.3 18.6 17.2"
SymbolPfad(#Sym_TonAus) = "M 3.5 9.5 L 7.5 9.5 L 12.5 5.5 L 12.5 18.5 L 7.5 14.5 L 3.5 14.5 Z M 16 9.5 L 21 14.5 M 21 9.5 L 16 14.5"
SymbolPfad(#Sym_Vollbild) = "M 4.5 9 L 4.5 4.5 L 9 4.5 M 15 4.5 L 19.5 4.5 L 19.5 9 M 19.5 15 L 19.5 19.5 L 15 19.5 M 9 19.5 L 4.5 19.5 L 4.5 15"
SymbolPfad(#Sym_VollbildAus) = "M 9 4.5 L 9 9 L 4.5 9 M 19.5 9 L 15 9 L 15 4.5 M 15 19.5 L 15 15 L 19.5 15 M 4.5 15 L 9 15 L 9 19.5"
SymbolPfad(#Sym_Schreibtisch) = "M 4.8 4.5 L 19.2 4.5 C 20.19 4.5 21 5.31 21 6.3 L 21 14.2 C 21 15.19 20.19 16 19.2 16 L 4.8 16 C 3.81 16 3 15.19 3 14.2 L 3 6.3 C 3 5.31 3.81 4.5 4.8 4.5 Z M 12 16 L 12 20 M 8 20 L 16 20"
SymbolPfad(#Sym_Laden) = "M 12 3.5 L 12 14.5 M 7.5 10.2 L 12 14.5 L 16.5 10.2 M 4 15.5 L 4 20 L 20 20 L 20 15.5"
SymbolPfad(#Sym_Wolke) = "M 7 18.5 C 4.5 18.5 2.8 16.8 2.8 14.6 C 2.8 12.5 4.4 10.9 6.5 10.8 C 7 7.8 9.3 5.8 12.2 5.8 C 15.2 5.8 17.5 7.9 17.8 10.8 C 19.8 10.9 21.2 12.5 21.2 14.6 C 21.2 16.8 19.6 18.5 17.3 18.5 Z"
SymbolPfad(#Sym_Abgleich) = "M 19.5 10 C 18.6 6.7 15.6 4.5 12 4.5 C 9.3 4.5 7 5.8 5.6 7.8 M 5 4 L 5.4 8 L 9.3 7.6 M 4.5 14 C 5.4 17.3 8.4 19.5 12 19.5 C 14.7 19.5 17 18.2 18.4 16.2 M 19 20 L 18.6 16 L 14.7 16.4"
SymbolPfad(#Sym_Wurzel) = "M 10 3.5 L 14 3.5 C 14.55 3.5 15 3.95 15 4.5 L 15 7.5 C 15 8.05 14.55 8.5 14 8.5 L 10 8.5 C 9.45 8.5 9 8.05 9 7.5 L 9 4.5 C 9 3.95 9.45 3.5 10 3.5 Z M 4 15.5 L 8 15.5 C 8.55 15.5 9 15.95 9 16.5 L 9 19.5 C 9 20.05 8.55 20.5 8 20.5 L 4 20.5 C 3.45 20.5 3 20.05 3 19.5 L 3 16.5 C 3 15.95 3.45 15.5 4 15.5 Z M 16 15.5 L 20 15.5 C 20.55 15.5 21 15.95 21 16.5 L 21 19.5 C 21 20.05 20.55 20.5 20 20.5 L 16 20.5 C 15.45 20.5 15 20.05 15 19.5 L 15 16.5 C 15 15.95 15.45 15.5 16 15.5 Z M 12 8.5 L 12 12 M 6 15.5 L 6 12 L 18 12 L 18 15.5"
SymbolPfad(#Sym_Ordner) = "M 3.5 18 L 3.5 6.5 C 3.5 5.7 4.2 5 5 5 L 9.5 5 L 11.5 7.5 L 19 7.5 C 19.8 7.5 20.5 8.2 20.5 9 L 20.5 18 C 20.5 18.8 19.8 19.5 19 19.5 L 5 19.5 C 4.2 19.5 3.5 18.8 3.5 18 Z"
SymbolPfad(#Sym_Netz) = "M 20.5 12 C 20.5 16.69 16.69 20.5 12 20.5 C 7.31 20.5 3.5 16.69 3.5 12 C 3.5 7.31 7.31 3.5 12 3.5 C 16.69 3.5 20.5 7.31 20.5 12 Z M 3.5 12 L 20.5 12 M 12 3.5 C 7.3 8 7.3 16 12 20.5 M 12 3.5 C 16.7 8 16.7 16 12 20.5"
SymbolPfad(#Sym_Rechner) = "M 7 3.5 L 17 3.5 C 18.1 3.5 19 4.4 19 5.5 L 19 18.5 C 19 19.6 18.1 20.5 17 20.5 L 7 20.5 C 5.9 20.5 5 19.6 5 18.5 L 5 5.5 C 5 4.4 5.9 3.5 7 3.5 Z M 8 7.5 L 16 7.5 M 8.5 12 L 9 12 M 12 12 L 12.5 12 M 15.5 12 L 16 12 M 8.5 16.5 L 9 16.5 M 12 16.5 L 12.5 16.5 M 15.5 16.5 L 16 16.5"
SymbolPfad(#Sym_Zurueck) = "M 14.5 5.5 L 8 12 L 14.5 18.5"
SymbolPfad(#Sym_EigenesFenster) = "M 13.5 4.5 L 19.5 4.5 L 19.5 10.5 M 19.5 4.5 L 11.5 12.5 M 10 6 L 6 6 C 5.2 6 4.5 6.7 4.5 7.5 L 4.5 18 C 4.5 18.8 5.2 19.5 6 19.5 L 16.5 19.5 C 17.3 19.5 18 18.8 18 18 L 18 14"
SymbolPfad(#Sym_Sichern) = "M 12 3.5 L 12 13.5 M 8 9.8 L 12 13.8 L 16 9.8 M 4 13 L 4 18 C 4 19.1 4.9 20 6 20 L 18 20 C 19.1 20 20 19.1 20 18 L 20 13"
SymbolPfad(#Sym_Einrasten) = "M 5 4.5 L 19 4.5 C 20.1 4.5 21 5.4 21 6.5 L 21 17.5 C 21 18.6 20.1 19.5 19 19.5 L 5 19.5 C 3.9 19.5 3 18.6 3 17.5 L 3 6.5 C 3 5.4 3.9 4.5 5 4.5 Z M 8.5 4.5 L 8.5 19.5 M 18 12 L 12 12 M 14.7 9.2 L 12 12 L 14.7 14.8"
SymbolPfad(#Sym_Plus) = "M 12 5 L 12 19 M 5 12 L 19 12"
SymbolPfad(#Sym_Programm) = "M 6 4 L 18 4 C 19.1 4 20 4.9 20 6 L 20 18 C 20 19.1 19.1 20 18 20 L 6 20 C 4.9 20 4 19.1 4 18 L 4 6 C 4 4.9 4.9 4 6 4 Z M 4 8.5 L 20 8.5"
SymbolPfad(#Sym_Brief) = "M 5 5.5 L 19 5.5 C 20.1 5.5 21 6.4 21 7.5 L 21 16.5 C 21 17.6 20.1 18.5 19 18.5 L 5 18.5 C 3.9 18.5 3 17.6 3 16.5 L 3 7.5 C 3 6.4 3.9 5.5 5 5.5 Z M 3.6 7 L 12 13 L 20.4 7"
SymbolPfad(#Sym_Umwandeln) = "M 4.8 3.5 L 11.2 3.5 C 11.9 3.5 12.5 4.1 12.5 4.8 L 12.5 11.2 C 12.5 11.9 11.9 12.5 11.2 12.5 L 4.8 12.5 C 4.1 12.5 3.5 11.9 3.5 11.2 L 3.5 4.8 C 3.5 4.1 4.1 3.5 4.8 3.5 Z M 12.8 14.5 L 19.2 14.5 C 19.9 14.5 20.5 15.1 20.5 15.8 L 20.5 19.2 C 20.5 19.9 19.9 20.5 19.2 20.5 L 12.8 20.5 C 12.1 20.5 11.5 19.9 11.5 19.2 L 11.5 15.8 C 11.5 15.1 12.1 14.5 12.8 14.5 Z M 15.5 5.5 C 17.8 5.7 18.3 7 18.3 11 M 16 8.9 L 18.3 11.2 L 20.6 8.9"
SymbolPfad(#Sym_Vergleich) = "M 4.8 4.5 L 9 4.5 L 9 19.5 L 4.8 19.5 C 4.1 19.5 3.5 18.9 3.5 18.2 L 3.5 5.8 C 3.5 5.1 4.1 4.5 4.8 4.5 Z M 15 4.5 L 19.2 4.5 C 19.9 4.5 20.5 5.1 20.5 5.8 L 20.5 18.2 C 20.5 18.9 19.9 19.5 19.2 19.5 L 15 19.5 Z M 12 2.8 L 12 21.2"
SymbolPfad(#Sym_Auswerfen) = "M 5.5 14 L 12 6 L 18.5 14 Z M 5.5 18.3 L 18.5 18.3"

; Farbe (RGB) mit voller Deckkraft für die Vektorbibliothek
Procedure.i SymFarbe(rgb.i)
  ProcedureReturn RGBA(Red(rgb), Green(rgb), Blue(rgb), 255)
EndProcedure

; Symbol in das Quadrat x, y, groesse (Pixel) zeichnen. fuellung: #True = Fläche statt Linie (z. B. voller Stern)
Procedure SymbolMalen(nr.i, x.d, y.d, groesse.d, farbe.i, strich.d = 1.7, fuellung.i = #False)
  If nr <= #Sym_Keins Or nr >= #Sym_Anzahl Or groesse <= 0 : ProcedureReturn : EndIf
  SaveVectorState()
  TranslateCoordinates(x, y)
  ScaleCoordinates(groesse / 24.0, groesse / 24.0)
  AddPathSegments(SymbolPfad(nr))
  VectorSourceColor(SymFarbe(farbe))
  If fuellung
    FillPath(#PB_Path_Preserve)
  EndIf
  StrokePath(strich, #PB_Path_RoundEnd | #PB_Path_RoundCorner)
  RestoreVectorState()
EndProcedure

; Rechteck mit runden Ecken als Pfad (danach FillPath oder StrokePath)
Procedure SymRundPfad(x.d, y.d, b.d, h.d, r.d)
  If r > h / 2 : r = h / 2 : EndIf
  If r > b / 2 : r = b / 2 : EndIf
  MovePathCursor(x + r, y)
  AddPathArc(x + b, y, x + b, y + h, r)
  AddPathArc(x + b, y + h, x, y + h, r)
  AddPathArc(x, y + h, x, y, r)
  AddPathArc(x, y, x + b, y, r)
  ClosePath()
EndProcedure
