# HANDOFF — SimpliNC PB

- **Date:** 2026-12-26 · **Version:** `1.6.1` · **Repo:** `https://github.com/mikewanne/SimpliNcPB` (MIT, **public**)
- **Last request:** build the viewer in stages (videos, music, images, then HTML/SVG, then STL), using only PureBasic or what the system ships; anything else opens in the system program. Stages 1 (`1.6.0`, Mike: "video geht") and 2 (`1.6.1` HTML/SVG plus a Shift-click marking fix) are built, tested and committed together on 2026-12-26 at Mike's request.
- **Read next:** `CLAUDE.md` (rules, checks) → `UEBERGABE.md` "Stand" (design, traps and reviews per version) → `PLAN.md` "Offene Punkte". Full check history 1.4.0–1.5.0: `git show f33d45b:HANDOFF.md`; 1.2.x–1.3.x: `git show 307d841:HANDOFF.md`.

## Goal & decisions
- Native PureBasic 6.50 file manager replacing the Python/Qt `SimpliNC`; macOS arm64 + Linux x86_64 (Zorin, GTK3).
- **Terminal:** exactly one, never several (no Simpliterm replacement). Starts a shell, Codex or Claude, only what is installed. A command always gets a fresh shell, never goes into a running program.
- **Undo:** only the identical entry comes back, nothing is overwritten; on doubt it stays in the trash.
- **Optimizer (interview in `PLAN.md`):** nothing runs by itself, only harmless groups are ticked, uninstalling keeps settings and data.
- **Backup jobs:** oldest of 3 ZIPs is deleted before packing; 15 GB limit (max 25); fastest compression, no setting; never a half backup; no schedule.
- **Rejected, do not re-propose:** multi-rename, Cmd+K palette, folder tabs, non-modal conflict dialog, SFTP client, user scripts, listening tests, macOS notifications for backups, full browser, "free up RAM".
- **Viewer rule (Mike):** NC installs nothing and asks for nothing. No ffmpeg detour for unsupported formats.
- **Constraints:** commit, push, release only on request. No host names, addresses or private data in the repo. Never test on real data, never print, never clean or change Mike's machines, terminal tests with dummies only (no real AI). `auftraege.pbi`, `aufraeumen.pbi`, `entfernen.pbi` need tests + `deepseek-flash` review. Bump `#VERSION$` before every build for Mike.

## State & changes
- **Git:** `main` = GitHub at 1.6.1 (check with `git log -1`, `git status`); before that `f33d45b` (1.5.0). New files in 1.6.x: `src/{kern,plattform,ui}/film.pbi`, `src/kern/{html,svg}.pbi`, `src/plattform/htmlansicht.pbi`, `src/ui/html.pbi`, `tests/film/`, `tests/{film,html}_probe.pb`, `tests/{film,html}_pruefen.sh`, `tests/html_server.py`, `tests/test_{film,html,svg}.pb`.
- **1.6.1 HTML:** `Hv…` in `src/plattform/htmlansicht.pbi` (WebKit view), `Hs…` in `src/ui/html.pbi` (links, "Quelltext", "Netz erlauben" for the shown file only, never saved). Locked = no scripts, content rules/CSP plus dead proxy; without a working WebKitGTK sandbox the browser takes over. **SVG:** `BildSvg`, guarded by `src/kern/svg.pbi` against exponential `<use>`. **Marking:** `ListeUmschaltKlick`. Design and limits: `UEBERGABE.md` "1.6.1".
- **1.6.0 player:** interface `Fp…` in `src/plattform/film.pbi` (macOS AVPlayer; Linux GStreamer, one worker thread per film, main thread never waits), bar and fallback `Fi…` in `src/ui/film.pbi`, full screen in `src/ui/vorschau.pbi` (`VsVollbild`). Also: rotate images, animated GIFs, WebP/HEIC on Linux via gdk-pixbuf. Traps: `UEBERGABE.md` "1.6.0".
- **Fixed in 1.6.0, present in 1.5.0:** Linux crash when the terminal restarted with the pointer over it (`TmSichtWeg`).
- **1.5.0 terminal:** `src/plattform/{terminal.pbi,termkern.c}`, `src/kern/terminalwahl.pbi`, `src/ui/terminal.pbi`, `src/fremd/libvterm-0.3.3/`. macOS draws itself, Linux embeds the system's libvte.
- **1.4.4 undo:** `src/kern/auftraege.pbi` (`#Art_AusKorb`, `KorbKennung`), `src/ui/kontext.pbi` (`RueckSchritte`, 20 steps, in memory only).
- **The optimizer removes files only in** `ArWegraeumen` (to the trash, allow list); for good only in `EnKorbLeeren` and `EnSystemBefehl`, each with its own question. Normal deleting goes through `auftraege.pbi` into the trash.
- **Deployment:** 1.6.1 runs on Mike's Mac and is installed on the Zorin machine. The Sync copy (source) is still `f33d45b`. GitHub releases end at `v0.5.7`; the README says so.
- **Planned, not built:** 1.6.2, 1.7.0, 1.8.0, MCP server (see Next).

## Checks & blockers
- **1.6.1 passed 2026-12-26, macOS:** 48 suites / 593 tests, self-test 531, dialog, web, player, terminal core, window position and HTML probe (43). **Linux:** 48 suites, self-test 493 (two parallel parts), web, player and HTML probe (39), mouse runs `maus`–`maus9` 104, no GTK errors.
- **Tempo 1.6.1** vs `0.5.7`: start 211/198 ms, resting memory 125/127 MB, app 4.9/3.6 MB (`TEMPO OK`).
- **Review 1.6.1 (`deepseek-flash`, code):** 5 points; SVG bombs, `file://host/`, encoded path tricks and device files fixed, link restriction to the own folder and a helper process rejected, leftover processes disproved by measurement. The SVG guard itself had no external review.
- **Reviews 1.6.0 (`deepseek-flash`):** plan 3 findings adopted (separate helper process rejected); code 2 findings, 1 adopted. Later fixes (main-loop ownership, load retry) had no external review; both phases are used up.
- **Unverified:** 1.6.1 by hand (real HTML files, real mouse on the Mac); extreme SVG filters take long on Linux; 1.6.0 with real, long films, sound by ear, real mouse on the Mac video, films on network drives; a real Claude/Codex session in the terminal, real keyboard and mouse on macOS (F-keys, Cmd+V, `^ ~ @`), login hint in the settings; undo on external and network drives; AI menu and "Im Terminal ausführen" in a real terminal window; real cleaning/uninstalling, `pkexec` window; ejecting a stick, printing, full-length films.
- **Test traps:** `tests/selbsttest.sh` runs `build.sh` and replaces `./SimpliNC PB.app`. A new entry in the tools bar shifts the click positions in `tests/linux_pruefen.sh`. `pb check` on macOS does not see Linux branches (use `linux_pruefen.sh bau`). Heavy load can lose key events in the self-test: repeat it alone.
- **Open bugs / blockers:** none known.

## Next
1. Mike tries 1.6.1 by hand; fix reported problems first. Commit and push only on request.
2. **1.6.2** STL: drawn by ourselves without OpenGL; measure speed with large models first.
3. **1.7.0** duplicates and photo folders (APFS copies are often clones: never promise freed space) · **1.8.0** system switches and background services · last a small read-only MCP server. No chat, no API keys in the app.
4. On "veröffentlichen": all checks from `CLAUDE.md`, `linux_paket.sh`, release, remove the README note about `0.5.7`.
