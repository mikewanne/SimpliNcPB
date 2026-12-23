# HANDOFF — SimpliNC PB

- **Date:** 2026-12-23 · **Version:** `1.4.0` · **Repo:** `https://github.com/mikewanne/SimpliNcPB` (MIT, **public**)
- **Last request (2026-12-23):** build optimizer stage 1 (clean up + uninstall) and let the user choose and reorder the right-click menu entries. Both done. Then: commit, push and bring the GitHub page up to date (texts, two new screenshots with sample data). **No release requested.**
- **Read next:** `CLAUDE.md` (rules, checks), `UEBERGABE.md` "Stand" (per-version notes, architecture, dead ends), `PLAN.md` "Offene Punkte". Longer previous handoff with all check results of 1.2.x–1.3.x: `git show 307d841:HANDOFF.md`.

## Goal & decisions
- Native PureBasic 6.50 file manager replacing the Python/Qt `SimpliNC`; macOS arm64 + Linux x86_64 (Zorin, GTK3).
- **Optimizer, settled in an interview (answers in `PLAN.md`):** one entry under "Eingebaut"; nothing runs by itself; only harmless groups are ticked; downloads, browsers, mail are never touched; uninstalling keeps settings and data; files go to the trash with "Zurücklegen". Stages: 1.4.0 clean up + uninstall · 1.5.0 duplicates + photo folders · 1.6.0 system switches + background services. Mike tests after each stage.
- **Backup jobs, settled:** oldest of 3 ZIPs is deleted BEFORE packing; limit 15 GB (max 25); fastest compression, no setting; never a half backup; no schedule.
- **Rejected, do not re-propose:** multi-rename, Cmd+K palette, folder tabs, non-modal conflict dialog, SFTP client, user scripts, listening tests, macOS notifications for backups, full browser, "free up RAM".
- **Constraints:** commit/push/release only on request. No host names, addresses or private data in the repo. Never test on real data, never really print, never clean or change Mike's machines. `auftraege.pbi`, `aufraeumen.pbi`, `entfernen.pbi` need tests + `deepseek-flash` review. Bump `#VERSION$` before every build for Mike.

## State & changes
- **New files (1.4.0):** `src/kern/{aufraeumen,entfernen,menueordnung}.pbi`, `src/ui/optimierer.pbi`, `tests/test_{aufraeumen,entfernen,menueordnung}.pb`. Main changes: `simplinc_pb.pb`, `src/ui/{kontext,einstellungen_dialog,werkzeuge,internet,briefe}.pbi`, `src/kern/einstellungen.pbi`, `tests/linux_pruefen.sh` (`maus3`).
- **Only place that removes files:** `ArWegraeumen` (allow list, re-check right before, rename into a staging folder, then one trash entry). Final deletion only in `EnKorbLeeren` (Linux trash) and `EnSystemBefehl` (apt cache, journal), each with its own question.
- **apt:** dry run when shown, before the password and again after it (`EnAptSkript`, exit 9 = list changed).
- **Developer caches** are counted by a second silent pass (`#Op_Zaehlen`) so the page opens in 0.16 s instead of 20 s.
- **Left out on purpose:** apt "rc" leftovers, autoremove, unused Flatpak runtimes, AppImage.
- **Git:** 1.4.0 is one commit on top of `307d841` (1.3.2), pushed to `main`; check `git status -sb` against `origin/main`.
- **Deployment:** 1.4.0 runs on Mike's Mac and is installed on the Zorin machine. GitHub releases still end at `v0.5.7`; the README says so.

## Checks & blockers
- **1.4.0 passed 2026-12-23:** macOS 39 suites / 481 tests, self-test 390 checks, `dialog_probe.pb`, `web_pruefen.sh`; Linux 39 suites / 477 tests, self-test 359 checks, web probe, all three mouse runs (44 checks). Four mutation checks on the delete code were caught. Photos looked at: Mac light, dark, narrow; Linux.
- **Speed vs `0.5.7`:** start 226 → 244 ms, resting memory 126 → 124 MB, app 3.6 → 4.5 MB.
- **Reviews `deepseek-flash`, both "revise":** plan 3 findings adopted; code 5 findings adopted except counting partial apt downloads (folder is not readable for normal users). The fixes made after the code review had no second external review (limit is two phases per task), they have tests.
- **Unverified in 1.4.0:** really cleaning or uninstalling on a real system (only throwaway folders, fake commands and an apt dry run), the Finder permission prompt, `pkexec` password window, dragging entries in the "Rechtsklick" tab with a real mouse on macOS.
- **Unverified, older:** ejecting a real stick, real printing, full-length films, network drives.
- **Test note:** `test_auftraege.pb` briefly mounts a RAM disk; the self-test ignores it now.
- **Blockers:** none.

## Next
1. Mike tries 1.4.0 by hand (clean up, uninstall one unneeded program, right-click tab); feedback "sehr gut" on 2026-12-23, details not named.
2. Stage 1.5.0 (duplicates, two photo folders): detailed plan, plan review, then code. Copies on the same APFS volume are often clones, do not promise freed space.
3. On "veröffentlichen": all checks from `CLAUDE.md`, `linux_paket.sh`, release, remove the README note that the package is still `0.5.7`.
4. Open, undecided: create links safely when unpacking archives.
