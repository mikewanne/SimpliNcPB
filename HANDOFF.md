# HANDOFF — SimpliNC PB

- **Date:** 2026-12-24 · **Version:** `1.5.0` · **Repo:** `https://github.com/mikewanne/SimpliNcPB` (MIT, **public**)
- **Last request (2026-12-24):** commit and push 1.4.4 (undo for deleting) and 1.5.0 (one built-in terminal), copy to the Sync folder. **No release requested.**
- **Read next:** `CLAUDE.md` (rules, checks), `UEBERGABE.md` "Stand" (per-version notes, architecture, dead ends), `PLAN.md` "Offene Punkte". Longer previous handoff with all check results of 1.2.x–1.3.x: `git show 307d841:HANDOFF.md`.

## Goal & decisions
- Native PureBasic 6.50 file manager replacing the Python/Qt `SimpliNC`; macOS arm64 + Linux x86_64 (Zorin, GTK3).
- **Optimizer, settled in an interview (answers in `PLAN.md`):** one entry under "Eingebaut"; nothing runs by itself; only harmless groups are ticked; downloads, browsers, mail are never touched; uninstalling keeps settings and data; files go to the trash with "Zurücklegen". Stages: 1.4.0 clean up + uninstall · 1.6.0 duplicates + photo folders · 1.7.0 system switches + background services (1.5.0 is the terminal). Mike tests after each stage.
- **Backup jobs, settled:** oldest of 3 ZIPs is deleted BEFORE packing; limit 15 GB (max 25); fastest compression, no setting; never a half backup; no schedule.
- **Rejected, do not re-propose:** multi-rename, Cmd+K palette, folder tabs, non-modal conflict dialog, SFTP client, user scripts, listening tests, macOS notifications for backups, full browser, "free up RAM".
- **Constraints:** commit/push/release only on request. No host names, addresses or private data in the repo. Never test on real data, never really print, never clean or change Mike's machines. `auftraege.pbi`, `aufraeumen.pbi`, `entfernen.pbi` need tests + `deepseek-flash` review. Bump `#VERSION$` before every build for Mike.

## State & changes
- **1.5.0:** exactly one built-in terminal. New: `src/fremd/libvterm-0.3.3/` (MIT, upstream), `src/plattform/{termkern.c,termkern.h,termkern_bauen.sh,terminal.pbi}`, `src/kern/terminalwahl.pbi`, `src/ui/terminal.pbi`, `tests/{termkern_probe.c,termkern_pruefen.sh,test_terminalwahl.pb}`; changed: settings, dialog, tools bar, context menu, `tasten.pbi`, `build.sh`, `tests/{linux_pruefen.sh (maus6),tempo_start.sh,dialog_probe.pb,test_ki.pb,test_einstellungen.pb}`. Design in `UEBERGABE.md` "Stand".
- **1.5.0 rules:** never several terminals (Mike: no Simpliterm replacement); a command never goes into a program already running there; tests with dummies only, never a real AI; test runs use their own clipboard (`TmProbeAblage`).
- **1.4.4:** undo for deleting and moving, up to 20 steps, in memory only. New `tests/test_rueckgaengig.pb`; changed `src/plattform/{posix,posix_linux,mac,linux,textfeld}.pbi`, `src/kern/auftraege.pbi` (`KorbStueck`, `KorbKennung`, `#Art_AusKorb`), `src/ui/{kontext,aktionen,liste,tasten}.pbi`, `simplinc_pb.pb`, `tests/linux_pruefen.sh` (`maus5`). Details in `UEBERGABE.md` "Stand".
- **1.4.4 rules:** only the identical entry comes back (device, inode, type, birth time, for files size and mtime); never overwrites, never recreates folders; on any doubt it stays in the trash with a message.
- **1.4.3:** new `src/kern/{ki,tippen}.pbi`, `src/ui/tasten.pbi`, `tests/test_{ki,tippen}.pb`; changed `src/kern/{einstellungen,format,menueordnung,starten}.pbi`, `src/ui/{dialoge,einstellungen_dialog,kontext,liste}.pbi`, `simplinc_pb.pb`, `tests/{dialog_probe.pb,linux_pruefen.sh,test_format.pb}` (`maus5`). Details in `UEBERGABE.md` "Stand".
- **1.4.3 rules:** deleting by key asks, the mouse button does not. The AI menu passes file names only, asks the agent to ask first, and lists installed programs only. Old Linux bug fixed on the way: every dialog left the list without keyboard focus.
- **1.4.2:** new `src/kern/{markdown,starten}.pbi`, `src/ui/{markdown,starten}.pbi`, `tests/test_{markdown,starten}.pb`; changed `src/ui/{vorschau,kontext,liste,thema,einstellungen_dialog}.pbi`, `src/kern/{einstellungen,menueordnung}.pbi`, `src/plattform/programme.pbi` (`PrgProbe`), `simplinc_pb.pb`, `tests/linux_pruefen.sh` (`maus4`), `tests/test_menueordnung.pb`.
- **Rules for starting things:** a double-click never starts a script and nothing out of an archive; Enter and "Öffnen" still hand the file to the system. Links in Markdown open http/https/mailto, everything else is only displayed. `TerminalMitBefehl` rejects control characters.
- **1.4.1:** new `src/ui/reiter.pbi` (self-drawn two-row tab bar); `einstellungen_dialog.pbi` keeps the `PanelGadget` for the pages with its own tabs hidden. Switch tabs only through `EinstReiterZeigen`. `linux.pbi` (two GTK imports, dead CSS rule removed), `tests/dialog_probe.pb`, `tests/linux_pruefen.sh` (dialog clicks are now relative to the dialog window).
- **New files (1.4.0):** `src/kern/{aufraeumen,entfernen,menueordnung}.pbi`, `src/ui/optimierer.pbi`, `tests/test_{aufraeumen,entfernen,menueordnung}.pb`. Main changes: `simplinc_pb.pb`, `src/ui/{kontext,einstellungen_dialog,werkzeuge,internet,briefe}.pbi`, `src/kern/einstellungen.pbi`, `tests/linux_pruefen.sh` (`maus3`).
- **Only place that removes files:** `ArWegraeumen` (allow list, re-check right before, rename into a staging folder, then one trash entry). Final deletion only in `EnKorbLeeren` (Linux trash) and `EnSystemBefehl` (apt cache, journal), each with its own question.
- **apt:** dry run when shown, before the password and again after it (`EnAptSkript`, exit 9 = list changed).
- **Developer caches** are counted by a second silent pass (`#Op_Zaehlen`) so the page opens in 0.16 s instead of 20 s.
- **Left out on purpose:** apt "rc" leftovers, autoremove, unused Flatpak runtimes, AppImage.
- **Git:** 1.4.4 and 1.5.0 are one joint commit on `main`, pushed (see `git log`).
- **Deployment:** 1.5.0 runs on Mike's Mac and is installed on the Zorin machine (2026-12-24, installed file = checked build). GitHub releases still end at `v0.5.7`; the README says so.

## Checks & blockers
- **1.5.0 on macOS, passed 2026-12-24:** 45 suites / 553 tests, self-test 467, `dialog_probe.pb`, web probe, window positions, terminal core 78 checks (zsh + bash, address/UB sanitizer). Start 230 ms vs 225 ms for `0.5.7`, resting memory 123 vs 126 MB, app 4.8 vs 3.6 MB (`TEMPO OK`), measured under load; an earlier run under very heavy load gave 362 vs 321 ms.
- **1.5.0 on Linux, passed 2026-12-24:** 45 suites / 549 tests, self-test 429, web probe, mouse runs `maus`–`maus6` 77 checks, photos looked at.
- **Code review 1.5.0 `deepseek-flash`, 5 findings:** adopted: session check before SIGKILL, first command waits while the shell's startup file asks something (reproduced with a test), multi-line paste asks on Linux in simple shells. Rejected: wrong key modifiers (tests show `~`, `@`), programs that ignore HUP after their shell died (same as every terminal). The fixes had no second external review (two phases used), they have tests.
- **Unverified in 1.5.0:** a real Claude or Codex session inside it, real keyboard and mouse on macOS (the self-test sends events in the background), the login hint in the settings with a logged-out program.
- **1.4.4 on macOS, passed 2026-12-24:** 44 suites / 544 tests, self-test 438, `dialog_probe.pb`, web probe, window positions. Start 248 ms vs 230 ms for `0.5.7`, resting memory 127 vs 130 MB, app 4.7 vs 3.6 MB (`TEMPO OK`), measured under moderate load; the calm figures in the README are from 1.4.3.
- **1.4.4 on Linux, passed 2026-12-24:** 44 suites / 540 tests, self-test 403, web probe, mouse runs `maus`–`maus5` 64 checks, photos looked at.
- **1.4.4 Cmd+Z on macOS:** a real key event worked twice in a throwaway copy brought to the front. The normal self-test stays in the background, where the menu item has no target, so it sends `undo:` to the list directly. One self-test run under heavy load (three jobs at once) lost all key events; the repeat runs passed.
- **Review 1.4.4 `deepseek-flash`, 3 findings:** adopted: birth time in the identity check. Rejected: GIO naming (`Brief.2.tar.gz` proven on Zorin, now a test). Known and documented: no atomic "rename if free" on some exFAT/network drives, same as every move.
- **Plan review 1.5.0 `deepseek-flash`, "revise", 3 findings:** adopted: no `shell -c "cmd; exec shell"` (a job stopped with Ctrl+Z would be lost), instead a fresh shell with the command as first input. Already covered by `ShellQuote`, now with a test: quotes in file names. Rejected: prompt visible in the process list (it holds file names only, interactive agents take no stdin).
- **Unverified in 1.4.4:** undo on external drives with their own trash (`.Trash-<uid>` on Linux, exFAT on macOS), network drives, a real mouse on macOS.
- **1.4.3 on macOS, passed 2026-12-24:** 43 suites / 528 tests, self-test 425 (real key events), `dialog_probe.pb`, web probe, window positions. Start 155 ms vs 163 ms for `0.5.7`, resting memory 79 vs 80 MB, app 4.6 vs 3.6 MB; an earlier run under heavy load gave 223 vs 201 ms.
- **1.4.3 on Linux, passed 2026-12-24:** 43 suites / 524 tests, self-test 396, web probe, mouse runs `maus`–`maus5` 62 checks, photos looked at.
- **AI start, tried once in a throwaway folder on macOS:** codex, opencode and pi received the text; claude and agy started without a parameter error but stopped at their trust question first. The app check only records the command.
- **Unverified in 1.4.3:** F-keys on Mike's own keyboard, the AI menu in a real terminal window started from the app.
- **1.4.2 on macOS, passed 2026-12-23:** 41 suites / 509 tests, self-test 406, `dialog_probe.pb`, web probe; execute bit on FAT and exFAT disk images. Start 177 ms vs 175 ms for `0.5.7`, resting memory 87 vs 89 MB, app 4.6 vs 3.6 MB (`TEMPO OK`); this settles the slow start flagged for 1.4.1.
- **1.4.2 on Linux, passed 2026-12-24:** 41 suites / 505 tests, self-test 378, web probe, mouse runs `maus`–`maus4` 52 checks, photos looked at. One self-test expectation was wrong, not the feature: it demanded mode 755, but Zorin has umask 002, so 775 is right. The check now only tests the execute bits.
- **Review `deepseek-flash`, 4 findings:** adopted: buffer overflow in `MdInline` (reproduced with a test first), Windows programs and installers from archives, control characters in folder names reaching the terminal (older bug). Rejected: executable `.desktop` with a shebang (it is a launcher by design and never goes through a shell). The fixes had no second external review.
- **Unverified in 1.4.2:** real start of a program by double-click on Linux and "Im Terminal ausführen" in a real terminal window on both systems (the checks only record the command), real mouse on macOS.
- **1.4.0 and 1.4.1** passed all checks on both systems (numbers: `git show ed790df:HANDOFF.md`).
- **Reviews of 1.4.0 `deepseek-flash`, both "revise":** plan 3 findings adopted; code 5 findings adopted except counting partial apt downloads (folder is not readable for normal users). The fixes made after the code review had no second external review (limit is two phases per task), they have tests.
- **Unverified in 1.4.0:** really cleaning or uninstalling on a real system (only throwaway folders, fake commands and an apt dry run), the Finder permission prompt, `pkexec` password window, dragging entries in the "Rechtsklick" tab with a real mouse on macOS.
- **Unverified, older:** ejecting a real stick, real printing, full-length films, network drives.
- **Test note:** `test_auftraege.pb` briefly mounts a RAM disk; the self-test ignores it now.
- **Blockers:** none.

## Next
1. Last item of the plan: a small read-only MCP server ("what is marked", "show this"). No chat and no API keys inside the app.
2. Mike tries 1.5.0 (terminal with Claude or Codex, F-keys, paste, own window), 1.4.4 (Cmd+Z after deleting, the button in the footer), 1.4.3 (keys, typing, AI menu), 1.4.2 (double-click, Markdown, "Ausführbar") and 1.4.0 by hand (clean up, uninstall one unneeded program, right-click tab); feedback "sehr gut" on 2026-12-23, details not named.
3. Stage 1.6.0 (duplicates, two photo folders): detailed plan, plan review, then code. Copies on the same APFS volume are often clones, do not promise freed space.
4. On "veröffentlichen": all checks from `CLAUDE.md`, `linux_paket.sh`, release, remove the README note that the package is still `0.5.7`.
5. Open, undecided: create links safely when unpacking archives.
