; drucken.pbi – Inhalt der Vorschau drucken (Claude, 22.12.2026). Nur im Hauptthread aufrufen, zeigt den Druckdialog.
; macOS: Druckdialog des Systems (PDF als Vektor über PDFKit, Text und Bild über eigene Ansichten).
; Sonst: lp (CUPS) mit der Originaldatei auf dem Standarddrucker – ungetestet. Mit „ausgabe“ wird dort nie gedruckt.
;
;   DruckStarten(art, pfad, bild, text, titel, @fehler)            #True = gedruckt; #False und fehler = "" → abgebrochen
;   … , "", #True)                                                Originalgröße statt einpassen (Briefe: das Anschriftfeld muss passen)
;   … , ausgabe)                                                   Test: ohne Dialog und Drucker in eine PDF-Datei
EnableExplicit

CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
  HeaderSection
    extern void *sp_druckziel __asm__("_NSPrintJobSavingURL");      /* der Text dahinter heißt anders als die Konstante */
  EndHeaderSection
  ImportC "-framework PDFKit"
  EndImport

  Procedure.i DruckStarten(art.i, pfad.s, bild.i, text.s, titel.s, *fehler.String, ausgabe.s = "", original.i = #False)
    Protected pool = CocoaMessage(0, 0, "NSAutoreleasePool new"), info, op, doc, view, ok, r.NSRect, g.NSSize, rand.d = 36, gr.d = 9, ziel
    *fehler\s = ""
    info = CocoaMessage(0, CocoaMessage(0, CocoaMessage(0, 0, "NSPrintInfo sharedPrintInfo"), "copy"), "autorelease")
    CocoaMessage(0, info, "setTopMargin:@", @rand) : CocoaMessage(0, info, "setBottomMargin:@", @rand)
    CocoaMessage(0, info, "setLeftMargin:@", @rand) : CocoaMessage(0, info, "setRightMargin:@", @rand)
    If ausgabe <> ""
      CocoaMessage(0, info, "setJobDisposition:$", @"NSPrintSaveJob")
      ! v_ziel = (integer)sp_druckziel;
      CocoaMessage(0, CocoaMessage(0, info, "dictionary"), "setObject:", CocoaMessage(0, 0, "NSURL fileURLWithPath:$", @ausgabe), "forKey:", ziel)
    EndIf
    If art = #Vor_Pdf
      doc = CocoaMessage(0, CocoaMessage(0, 0, "PDFDocument alloc"), "initWithURL:", CocoaMessage(0, 0, "NSURL fileURLWithPath:$", @pfad))
      If doc = 0
        *fehler\s = "Das PDF ist nicht lesbar."
      ElseIf CocoaMessage(0, doc, "allowsPrinting") & $FF = 0
        *fehler\s = "Das PDF erlaubt kein Drucken."
      Else
        op = CocoaMessage(0, doc, "printOperationForPrintInfo:", info, "scalingMode:", IIfI(original, 0, 1), "autoRotate:", #YES)     ; 0 = Originalgröße, 1 = einpassen
      EndIf
    Else
      If art = #Vor_Bild And ImageWidth(bild) > ImageHeight(bild) : CocoaMessage(0, info, "setOrientation:", 1) : EndIf
      CocoaMessage(@g, info, "paperSize")
      r\size\width = g\width - 2 * rand : r\size\height = g\height - 2 * rand
      If art = #Vor_Bild
        view = CocoaMessage(0, CocoaMessage(0, 0, "NSImageView alloc"), "initWithFrame:@", @r)
        CocoaMessage(0, view, "setImageScaling:", 0)                          ; nur verkleinern
        CocoaMessage(0, view, "setImage:", ImageID(bild))
      Else
        view = CocoaMessage(0, CocoaMessage(0, 0, "NSTextView alloc"), "initWithFrame:@", @r)
        CocoaMessage(0, view, "setRichText:", #NO)
        CocoaMessage(0, view, "setString:$", @text)
        CocoaMessage(0, view, "setFont:", CocoaMessage(0, 0, "NSFont userFixedPitchFontOfSize:@", @gr))
        CocoaMessage(0, view, "setTextColor:", CocoaMessage(0, 0, "NSColor blackColor"))   ; auch im dunklen Modus
        CocoaMessage(0, view, "setBackgroundColor:", CocoaMessage(0, 0, "NSColor whiteColor"))
        CocoaMessage(0, view, "sizeToFit")
      EndIf
      op = CocoaMessage(0, 0, "NSPrintOperation printOperationWithView:", view, "printInfo:", info)
    EndIf
    If op
      CocoaMessage(0, op, "setJobTitle:$", @titel)
      If ausgabe <> "" : CocoaMessage(0, op, "setShowsPrintPanel:", #NO) : CocoaMessage(0, op, "setShowsProgressPanel:", #NO) : EndIf
      ok = Bool(CocoaMessage(0, op, "runOperation") & $FF)
    ElseIf *fehler\s = ""
      *fehler\s = "Der Druck ließ sich nicht vorbereiten."
    EndIf
    If view : CocoaMessage(0, view, "release") : EndIf
    If doc : CocoaMessage(0, doc, "release") : EndIf
    CocoaMessage(0, pool, "drain")
    ProcedureReturn ok
  EndProcedure
CompilerElse
  Procedure.i DruckStarten(art.i, pfad.s, bild.i, text.s, titel.s, *fehler.String, ausgabe.s = "", original.i = #False)
    Protected p, t.s
    *fehler\s = ""
    If ausgabe <> "" : *fehler\s = "Drucken in eine Datei gibt es hier nicht." : ProcedureReturn #False : EndIf    ; Tests: nie den Drucker nehmen
    If art <> #Vor_Pdf And art <> #Vor_Bild And art <> #Vor_Text : *fehler\s = "Das lässt sich hier nicht drucken." : ProcedureReturn #False : EndIf
    p = RunProgram("lp", IIfS(original, "-o print-scaling=none ", "") + PfadArg(pfad), "", #PB_Program_Open | #PB_Program_Error)
    If p = 0 : *fehler\s = "Der Befehl „lp“ (CUPS) fehlt." : ProcedureReturn #False : EndIf
    If WaitProgram(p, 5000) And ProgramExitCode(p) <> 0       ; lp nimmt den Auftrag nur an und ist sofort fertig
      t = Trim(ReadProgramError(p)) : *fehler\s = "Der Drucker hat den Auftrag nicht angenommen" + IIfS(Bool(t <> ""), ": " + t, ". Ist ein Standarddrucker eingerichtet?")
    EndIf
    CloseProgram(p)
    ProcedureReturn Bool(*fehler\s = "")
  EndProcedure
CompilerEndIf
