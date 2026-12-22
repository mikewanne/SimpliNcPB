# HANDOFF — SimpliNcPB (`SimpliNC PB`)

- **Date:** 2026-12-22 · **Version:** `0.4.23` · **Repo:** `https://github.com/mikewanne/SimpliNcPB` (MIT, public)
- **Last request:** Mike (2026-12-22): tell panes apart, manual height until folder change, tidy settings (`0.4.19`); file preview + root directory entry (`0.4.20`). Then: preview in place of a pane (setting), open/save/print (`0.4.21`); preview must cover all panes (`0.4.22`); panes easier to tell apart, switchable (`0.4.23`). Built and started (Claude).

## Goal & decisions
- **Objective:** Native PureBasic 6.50 (C-backend, arm64) replacement for Python/PySide6 `SimpliNC` (~3.3 MB app, 0 external libs, ~3.5 ms redraw for 1,000 files), keeping new modules Linux-portable (Zorin OS / Ubuntu).
- **Locked decisions:**
  - Custom-drawn `CanvasGadget` lists/sidebar/progress cards (`-da` Retina pixels), native Cocoa `NSDraggingSession`, `NSTitlebarAccessoryViewController` progress pill.
  - Settings dialog: live preview (`EinstLiveHandler`) + unsaved-changes guard (`#EI_FrageFenster`); ~182 system fonts lazy-load only when unchecking system font.
  - Transfers run in background by default; progress pill toggles non-modal `#Fenster_Auftraege`; conflict dialog remains **modal**.
  - `/Applications[/Utilities]` merge `/System/Applications[/Utilities]` (Finder parity) via per-entry `VollPfad` and `realpath`/`stat` for symlink `.app` bundles.
  - **Approved roadmap (P1–P9):** P1–P3 done; P4–P9 queued under *Next*.
  - **Explicitly rejected (do not re-propose):** Multi-Rename, Folder Compare, `Cmd+K` Command Palette, Folder Tabs, non-modal Conflict Dialog, built-in SFTP client, embedding a browser inside SimpliNcPB (browser+mail stays a separate future project).
- **Constraints:**
  - Bump `#VERSION$` (`simplinc_pb.pb`) before every user build; build with `./build.sh` (updates `./SimpliNC PB.app`, icon, ad-hoc sign); verify `~/Library/Application Support/SimpliNC PB/journal.json` has `"Dateien":[]` before restarting `./SimpliNC PB.app`.
  - PB 6.50 rules: preserve UTF-8 BOM, wrap arg comparisons in `Bool()`, no unary `+`, case-insensitive names, `Declare` before forward calls, avoid `IIfI`/`IIfS` on possibly invalid gadgets/windows. Check `~/Projects/Wissen/programmieren/purebasic/` (`FALLSTRICKE.md`, `PROBLEME.md`, `bausteine/README.md`) first; add solved PB issues to `PROBLEME.md` + run `~/bin/wissen-sichern`.
  - Never test on real user data; copy-engine (`src/kern/auftraege.pbi`) edits require tests + DeepSeek Flash review; never push or commit secrets/personal data without explicit instruction.

## State & changes
- **Implemented (`0.4.16`, local `HEAD` `db86a45`):**
  - `0.4.6–0.4.11`: Natural-width bottom bar (`AnoKnopfleiste`), dynamic stacked heights (`AnoHoehenPassen`), Cocoa `NSDraggingSession`, custom `.icns` icon, background queue window (`#Fenster_Auftraege`), detachable titlebar pill, public GitHub showcase (`README.md`, MIT `LICENSE`, `docs/Vergleich-PureBasic-vs-Python.pdf`, 7 neutral screenshots via `MacFensterFoto`).
  - `0.4.12` (`929c573`): `/System/Applications[/Utilities]` merge + symlink `.app` detection (`VollPfad`).
  - `0.4.13` (`c365cd1`): Settings live preview + 3-way unsaved guard (`#EI_FrageFenster`) with rollback.
  - `0.4.14` (`c14b5ce`, P1+P2): Compact icons (`11×9 pt`), `Map Korb.q()` byte-sum in footer, colored disk-usage bar (`LFreiBelegt`), live macOS Dark/Light follow, lazy font loading, clickable breadcrumbs (`~ › A › B`), inline path input (`Cmd+L`/right click, `#G_PfadEingabe`), path context menu.
  - `0.4.15` (`174e325`): Responsive `MitteKnoepfe()` shrinking gaps/buttons (`≥24 px`) so `⚙`/`↔` never clip on narrow windows.
  - `0.4.16` (`db86a45`, P3): Live mount detection (`OrtLaufwerkeSignatur` every 2 s), sidebar context menu (active/other pane, Finder, async `diskutil eject`/`umount` leaving volume first, favorite rename/remove/add, refresh, `DialogEingabe` Connect-to-Server `smb://…`), all `~/Library/CloudStorage/*` + Linux cloud dirs (`OrtCloudName`), draggable `#G_LeisteGriff` (120–420 px, `CATransaction`), hover + ellipsis.
  - `0.4.17` (Claude): pixel scrolling (`MacRadEinhaengen` replaces `scrollWheel:`; `RadGerollt` → `ListeRollen` → `ListeZeichnen(*l, #True)` shifts the canvas via `DrawingBuffer`/`MoveMemory`, draws only the new strip); SF system font with monospaced digits (`Schrift\Id` goes straight to `DrawingFont`, never `FontID(SchriftNormal)`); width cache `LKurz` (clear via `LKurzLeeren()` on font change); calmer list (rounded rows, hover, faint lines, folders show no `?`); portrait monitor fit (`SchirmPruefen`, `AnoSchirmWechsel`, `FensterQuerB/H`), start position accepts negative coordinates; filter names prepared once (`Such()`/`SuchOk`); cache written in reader thread under `CacheMutex`; `statfs` instead of `df`; folder check pauses 50× its duration (max 30 s, `SigPause`).
  - `0.4.18`: three stacked panes (`#G_ListeM`, side numbers 0 = left/top, 1 = right/bottom, 2 = **middle**; order 0→2→1), one-pane mode, target pane chosen by the user (`ZielFragen`, `KontextFensterPunkte`), never silently.
  - `0.4.19`: frame on every pane, number badge + path line with 3 panes (`PfadBeiDrei`), handle bars (`GriffMalen`), hand-dragged heights kept until `Gehe()` really changes folder (`HoehenVonHand`, `StapelZiehen`, setting `HoehenHandHalten`), settings dialog in 6 tabs (Aussehen, Fenster, Dateiliste, Seitenleiste, Kopieren, Programme).
  - `0.4.20`: preview window `src/ui/vorschau.pbi` (`Vs*`, `#Fenster_Vorschau`, Space/F3) on `src/kern/vorschau.pbi` (type, text, hex, archive), `src/plattform/bild.pbi` (ImageIO / PB decoders), `src/plattform/pdf.pbi` (CoreGraphics / Poppler). One thread per request, bookkeeping in main thread only, stale `Nr` dropped, max. 3 when hung. Place "Wurzelverzeichnis" (`/`). `posix.pbi` now includes `<fcntl.h>` instead of declaring `open` itself.
  - `0.4.21`: preview in place of one pane (`VsPlatz` = covered side, counts as not visible; `VsAnpassen` switches modes live). Covered target → `ZielUnklar()` asks. Header buttons/menu: open any file (`VsDateiZeigen`, sticks until list cursor moves), save copy (`VsKopieThread`: temp file + rename), print (`src/plattform/drucken.pbi`, PDFKit/NSPrintOperation; Linux `lp`, untested).
  - `0.4.22`: `Einst\VorschauFenster` 0 = over all panes + button bars (default, `VsAlle()`, canvas owns the keyboard, `FokusListe()` routes focus, folder change in `Gehe()` closes it), 1 = own window, 2 = in place of one pane.
  - `0.4.23`: `Einst\FensterDeutlich` (default on; Aussehen → Barrierefreiheit) → `ThemaDeutlich` → `ThemaAbheben()` derives darker gaps, lighter panes, `Band*` header colours from any scheme; `GriffB` 12 instead of 7 (now a variable). WCAG ≥ 4.5 for header text checked in `tests/dialog_probe.pb`. Bright borders on native buttons appear when macOS "Increase contrast" is on; they are not drawn by the app. Open idea: draw the buttons ourselves; text fields and dialogs stay native.
- **Planned (P4–P9):**
  - **P4:** Cached real system/app icons (`NSWorkspace iconForFile:`, visible rows, <1 MB LRU, settings toggle).
  - **P5:** Drag & drop live target frame ("Verschieben/Kopieren nach …") + 1 s spring-loaded folders (`NSDraggingDestination`).
  - **P6:** Subtle `.git` status indicator (toggleable) + click menu (`git fetch`, `git pull --ff-only`, safe discard via confirmation + `git stash push`).
  - **P7:** Single-toggle automatic folder-size background thread (`src/kern/groessen.pbi`, plain text cache, 1.5 s idle, 2 h cooldown + own-op invalidation, slow/system guards).
  - **P8:** viewer done in `0.4.20`; still open: virtual ZIP browsing (`Enter` into `.zip`, copy/preview single files).
  - **P9:** Linux platform branches in `src/plattform/posix.pbi` & `mac.pbi` (`struct stat`, `renameat2`, FreeDesktop Trash, `CompilerIf`).
- **Key files:** `simplinc_pb.pb`, `build.sh`, `src/kern/{orte,leser,auftraege,anordnung}.pbi`, `src/plattform/{mac,posix}.pbi`, `src/ui/{liste,seitenleiste,einstellungen_dialog,aktionen,dialoge}.pbi`, `tests/{selbsttest.sh,dialog_probe.pb,test_orte.pb}`.
- **Git & deployment:** `0.4.17`–`0.4.23` committed together; `main` pushed to `origin/main` on 2026-12-22 (Mike's request). Obsolete `HANDOVER.md` replaced by `HANDOFF.md`. Local app `./SimpliNC PB.app` is `0.4.23`, ad-hoc signed, running.

## Checks & blockers
- **Verified (`0.4.23`):** all 161 PureUnit tests, `dialog_probe.pb` (ALLES OK), GUI self-test passed incl. 3 panes, hand-dragged heights and all preview checks (content types, over all panes/own window/one pane, keyboard focus, save copy incl. overwrite rules, printing into PDF files); photos of panes, settings and preview viewed; DeepSeek visual review `allow`, no findings.
- **Unverified:** open/save/print dialogs and a real printout, header button clicks, real key presses/mouse in the preview (self-test calls the procedures), trackpad feel, image panning by mouse, settings tab labels (unreadable only in `MacFensterFoto` photos, presumably capture artefact), hung network drive, NAS, `FUNKTIONSLISTE.md` Sec. 11 still at `0.3.0`; Linux build untested.
- **Retained pitfalls (Wiki `PROBLEME.md`):** Canvas `DragFiles()` broken on macOS → native `NSDraggingSession` + `DragEventSent` reset; `NSTitlebarAccessoryViewController` white box → detach when idle; modal-in-modal `#D_Fenster` clash → `#EI_FrageFenster` + `CopyStructure` before live preview; `DialogName()` rejects `/` and `:` → `DialogEingabe()`.
- **Blockers:** None. `UEBERGABE.md` intentionally retained (active refs in `simplinc_pb.pb`, `PLAN.md`, `FUNKTIONSLISTE.md`, Wiki `README.md`).

## Next
1. Mike checks `0.4.23` (preview with Space, 3 panes, settings).
2. Virtual ZIP browsing (`Enter`), then flat themed buttons, real file icons (P4), sidebar icons.
