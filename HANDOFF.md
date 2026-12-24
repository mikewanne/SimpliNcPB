# HANDOFF — SimpliNC PB

- **Date:** 2026-12-24 · **Version:** `1.4.2` · **Repo:** `https://github.com/mikewanne/SimpliNcPB` (MIT, **public**)
- **Last request (2026-12-23):** double-click shows files inside the app, formatted Markdown with a "Quelltext" button, "Ausführbar" and "Im Terminal ausführen" in the right-click menu. Done as 1.4.2, committed together with 1.4.1 (two-row settings tabs) and pushed on 2026-12-24 on request. **No release requested.** Next request (2026-12-24): build 1.4.3, see "Next".
- **Read next:** `CLAUDE.md` (rules, checks), `UEBERGABE.md` "Stand" (per-version notes, architecture, dead ends), `PLAN.md` "Offene Punkte". Longer previous handoff with all check results of 1.2.x–1.3.x: `git show 307d841:HANDOFF.md`.

## Goal & decisions
- Native PureBasic 6.50 file manager replacing the Python/Qt `SimpliNC`; macOS arm64 + Linux x86_64 (Zorin, GTK3).
- **Optimizer, settled in an interview (answers in `PLAN.md`):** one entry under "Eingebaut"; nothing runs by itself; only harmless groups are ticked; downloads, browsers, mail are never touched; uninstalling keeps settings and data; files go to the trash with "Zurücklegen". Stages: 1.4.0 clean up + uninstall · 1.5.0 duplicates + photo folders · 1.6.0 system switches + background services. Mike tests after each stage.
- **Backup jobs, settled:** oldest of 3 ZIPs is deleted BEFORE packing; limit 15 GB (max 25); fastest compression, no setting; never a half backup; no schedule.
- **Rejected, do not re-propose:** multi-rename, Cmd+K palette, folder tabs, non-modal conflict dialog, SFTP client, user scripts, listening tests, macOS notifications for backups, full browser, "free up RAM".
- **Constraints:** commit/push/release only on request. No host names, addresses or private data in the repo. Never test on real data, never really print, never clean or change Mike's machines. `auftraege.pbi`, `aufraeumen.pbi`, `entfernen.pbi` need tests + `deepseek-flash` review. Bump `#VERSION$` before every build for Mike.

## State & changes
- **1.4.2:** new `src/kern/{markdown,starten}.pbi`, `src/ui/{markdown,starten}.pbi`, `tests/test_{markdown,starten}.pb`; changed `src/ui/{vorschau,kontext,liste,thema,einstellungen_dialog}.pbi`, `src/kern/{einstellungen,menueordnung}.pbi`, `src/plattform/programme.pbi` (`PrgProbe`), `simplinc_pb.pb`, `tests/linux_pruefen.sh` (`maus4`), `tests/test_menueordnung.pb`.
- **Rules for starting things:** a double-click never starts a script and nothing out of an archive; Enter and "Öffnen" still hand the file to the system. Links in Markdown open http/https/mailto, everything else is only displayed. `TerminalMitBefehl` rejects control characters.
- **1.4.1:** new `src/ui/reiter.pbi` (self-drawn two-row tab bar); `einstellungen_dialog.pbi` keeps the `PanelGadget` for the pages with its own tabs hidden. Switch tabs only through `EinstReiterZeigen`. `linux.pbi` (two GTK imports, dead CSS rule removed), `tests/dialog_probe.pb`, `tests/linux_pruefen.sh` (dialog clicks are now relative to the dialog window).
- **New files (1.4.0):** `src/kern/{aufraeumen,entfernen,menueordnung}.pbi`, `src/ui/optimierer.pbi`, `tests/test_{aufraeumen,entfernen,menueordnung}.pb`. Main changes: `simplinc_pb.pb`, `src/ui/{kontext,einstellungen_dialog,werkzeuge,internet,briefe}.pbi`, `src/kern/einstellungen.pbi`, `tests/linux_pruefen.sh` (`maus3`).
- **Only place that removes files:** `ArWegraeumen` (allow list, re-check right before, rename into a staging folder, then one trash entry). Final deletion only in `EnKorbLeeren` (Linux trash) and `EnSystemBefehl` (apt cache, journal), each with its own question.
- **apt:** dry run when shown, before the password and again after it (`EnAptSkript`, exit 9 = list changed).
- **Developer caches** are counted by a second silent pass (`#Op_Zaehlen`) so the page opens in 0.16 s instead of 20 s.
- **Left out on purpose:** apt "rc" leftovers, autoremove, unused Flatpak runtimes, AppImage.
- **Git:** 1.4.1 and 1.4.2 are one commit on top of `fa33ef7` (1.4.0), pushed to `main`; check `git status -sb` against `origin/main`.
- **Deployment:** 1.4.2 runs on Mike's Mac and is installed on the Zorin machine (2026-12-24). GitHub releases still end at `v0.5.7`; the README says so.

## Checks & blockers
- **1.4.2 on macOS, passed 2026-12-23:** 41 suites / 509 tests, self-test 406, `dialog_probe.pb`, web probe; execute bit on FAT and exFAT disk images. Start 177 ms vs 175 ms for `0.5.7`, resting memory 87 vs 89 MB, app 4.6 vs 3.6 MB (`TEMPO OK`); this settles the slow start flagged for 1.4.1.
- **1.4.2 on Linux, passed 2026-12-24:** 41 suites / 505 tests, self-test 378, web probe, mouse runs `maus`–`maus4` 52 checks, photos looked at. One self-test expectation was wrong, not the feature: it demanded mode 755, but Zorin has umask 002, so 775 is right. The check now only tests the execute bits.
- **Review `deepseek-flash`, 4 findings:** adopted: buffer overflow in `MdInline` (reproduced with a test first), Windows programs and installers from archives, control characters in folder names reaching the terminal (older bug). Rejected: executable `.desktop` with a shebang (it is a launcher by design and never goes through a shell). The fixes had no second external review.
- **Unverified in 1.4.2:** real start of a program by double-click on Linux and "Im Terminal ausführen" in a real terminal window on both systems (the checks only record the command), real mouse on macOS.
- **1.4.1 passed 2026-12-23:** macOS 39 suites / 481 tests, self-test 390, `dialog_probe.pb` 95, web probe; Linux 39 suites / 477 tests, self-test 359, web probe, mouse runs 44 checks (real click on a second-row tab, then arrow key). Start 269 ms vs 285 ms for 1.4.0 in a direct comparison under load; against `0.5.7` it measured 268 vs 225 ms and the script flagged the start, with the Mac busy (load 9.2). Real mouse on macOS not tested by the agent.
- **1.4.0 passed 2026-12-23:** macOS 39 suites / 481 tests, self-test 390 checks, `dialog_probe.pb`, `web_pruefen.sh`; Linux 39 suites / 477 tests, self-test 359 checks, web probe, all three mouse runs (44 checks). Four mutation checks on the delete code were caught. Photos looked at: Mac light, dark, narrow; Linux.
- **Speed vs `0.5.7`:** start 226 → 244 ms, resting memory 126 → 124 MB, app 3.6 → 4.5 MB.
- **Reviews `deepseek-flash`, both "revise":** plan 3 findings adopted; code 5 findings adopted except counting partial apt downloads (folder is not readable for normal users). The fixes made after the code review had no second external review (limit is two phases per task), they have tests.
- **Unverified in 1.4.0:** really cleaning or uninstalling on a real system (only throwaway folders, fake commands and an apt dry run), the Finder permission prompt, `pkexec` password window, dragging entries in the "Rechtsklick" tab with a real mouse on macOS.
- **Unverified, older:** ejecting a real stick, real printing, full-length films, network drives.
- **Test note:** `test_auftraege.pb` briefly mounts a RAM disk; the self-test ignores it now.
- **Blockers:** none.

## Next
1. **1.4.3, approved 2026-12-24:** short date when the column is narrow · typing in a file list jumps to the file · keys for rename, copy, move, delete plus an overview of all keys · AI menu: drop Muse, offer the installed agents (agy, opencode, pi), hand over the marked files. Afterwards, one by one: undo for deleting (touches `auftraege.pbi`, needs tests + review), 1.5.0, last a small read-only MCP server ("what is marked", "show this"). No chat and no API keys inside the app.
2. Mike tries 1.4.2 (double-click, Markdown, "Ausführbar") and 1.4.0 by hand (clean up, uninstall one unneeded program, right-click tab); feedback "sehr gut" on 2026-12-23, details not named.
3. Stage 1.5.0 (duplicates, two photo folders): detailed plan, plan review, then code. Copies on the same APFS volume are often clones, do not promise freed space.
4. On "veröffentlichen": all checks from `CLAUDE.md`, `linux_paket.sh`, release, remove the README note that the package is still `0.5.7`.
5. Open, undecided: create links safely when unpacking archives.
