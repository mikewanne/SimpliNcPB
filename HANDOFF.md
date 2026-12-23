# HANDOFF — SimpliNC PB

- **Date:** 2026-12-23 · **Version:** `1.2.1` (not committed) · **Repo:** `https://github.com/mikewanne/SimpliNcPB` (MIT, **public**)
- **Last request:** Mike: hold the release, go through the whole app for bugs and slow or awkward spots in code, flow and GUI, fix them autonomously (6 h). Done and checked on macOS and Linux. **No commit, push or release was requested.** "veröffentlichen" is the go for a release.
- **Read next:** `CLAUDE.md` (rules, checks), `UEBERGABE.md` (architecture, per-version notes incl. 1.2.1, dead ends; "macOS only" in it is outdated), `PLAN.md` (specs 0.5.7–1.2.0). Longer previous handoff: `git show 93cd93a:HANDOFF.md`.

## Goal & decisions
- Native PureBasic 6.50 file manager replacing the Python/Qt `SimpliNC`; macOS arm64 + Linux x86_64 (Zorin, GTK3).
- **Backup jobs ("Ordner sichern"), settled, do not reopen:** oldest of 3 ZIPs is deleted BEFORE packing, all checks come first; limit 15 GB (max 25); fastest compression, no setting; never a half backup; no schedule, not a backup replacement.
- Copy conflict dialog stays modal. Converting: MP4 H.264 ≤ 1080p, stereo with levelled speech, no user scripts, no listening tests.
- **Rejected, do not re-propose:** multi-rename, Cmd+K palette, folder tabs, non-modal conflict dialog, SFTP client, embedded browser, user scripts.
- **Constraints:** commit/push/release only on request. No host names, addresses or private data in the repo (Linux host name lives in `~/.config/simplinc-pb-linux`). Never test on real data, never really print. `src/kern/auftraege.pbi` changes need tests + `deepseek-flash` review. Bump `#VERSION$` before every build for Mike. Window positions only via `MacFensterY`/`MacFensterSetzen`/`MacMausFensterY`. Mouse tests on Linux only under `bwrap`.

## State & changes
- **Implemented since the last release (`0.5.7`):** search, tool panel (calculator, own programs), CPU/RAM light, letters on an A4 sheet, image/video converting, folder compare, eject icon, backup jobs.
- **Key files (1.2.0):** `src/kern/{sichern,zipschreiben,auftraege}.pbi`, `src/ui/{sichern,werkzeuge,briefe}.pbi`, `src/plattform/{textfeld,briefsatz,posix}.pbi`; main program `simplinc_pb.pb`.
- **Fixed in 1.2.0:** leftovers after a drive is unplugged mid-write (`JournalWegwerfen`, `JournalAlt`, `ResteSuchen`; cause: `st_dev` changes on remount); macOS ZIP listing stopped at the first UTF-8-flagged umlaut (own `iconv_open`); broken ZIP on a full drive (`ClosePack` reports nothing → own ZIP writer).
- **1.2.1 (uncommitted, about 50 findings):** see `UEBERGABE.md` "Stand". Engine: `clonefile` copies, protected files/ACLs, correct unpacking via `src/kern/archivinfo.pbi` (calls the embedded libarchive directly), re-ask when a target appears meanwhile. Errors that used to be swallowed are reported. Rows shown while a new folder loads belong to the old one (`ListenPfad`/`ListeOrdner`). Cursor moves to the next entry after deleting. Linux: cache moved to `~/.cache/simplinc-pb`, agent terminals start, system theme is restored.
- **New files:** `src/kern/archivinfo.pbi`, `tests/test_{klon,auspacken,leser,stille_fehler}.pb`.
- **Git:** `main` = `origin/main` = `93cd93a`; everything of 1.2.1 is uncommitted.
- **Deployment:** `./SimpliNC PB.app` 1.2.1 runs on Mike's Mac and is installed on the Zorin machine (2026-12-23). GitHub releases still end at `v0.5.7` (pre-release); the README says so.

## Checks & blockers
- **1.2.1 passed on macOS 2026-12-22:** 33 suites / 397 tests, GUI self-test 289 checks, `dialog_probe.pb`, `fensterlage_pruefen.sh`; by hand copying protected files to APFS, FAT32 and ExFAT images. With `SPB_TEST_KLON=1` four checks in `test_auftraege`/`test_haertung` fail by design (they interrupt a slow block copy).
- **1.2.1 passed on Linux 2026-12-23:** build incl. direct libarchive calls, 33 suites / 393 tests (4 are macOS-only), self-test 269 checks (also with the installed binary), simulated mouse run, photos looked at. `test_vorschau` measures time (< 30 ms) and failed once while other jobs ran in parallel; 8 of 8 repeats passed.
- **1.2.0 passed on both systems:** 29 suites / 351 tests, self-test, Linux mouse run.
- **Speed (`tests/tempo_start.sh`, run before every new version):** `0.5.7` → `1.2.1`: start 163 → 165 ms, resting memory 80 → 80 MB, app 3.6 → 4.2 MB. Copying on the same APFS drive: 1 GB 2.7 → 0.08 s, 3000 small files 1.65 → 0.40 s. Idle load about 1 %.
- **Reviews `deepseek-flash` (plan + code, both "revise"):** 3 of 5 code findings adopted, 2 refuted by mutation checks (see `PLAN.md`).
- **Review `deepseek-flash` (1.2.1 engine):** 5 findings: 2 adopted with tests, 1 partly, 1 refuted by measurement (ACL is carried over), 1 rejected (microsecond window when saving a letter).
- **Unverified:** backup to a real SSD, ejecting a real stick, real printing, full-length films, ffmpeg install in a terminal, network drives, hands-on use of most features since 0.6 on both systems.
- **Known limits:** ExFAT/FAT on Linux may keep an orphaned temp file after a power cut; NC does not recreate links when copying out of a ZIP (`unzip` does); on Linux a word at the line edge can wrap differently from print.
- **Blockers:** none; waiting for Mike's tests.

## Next
1. Ask Mike whether to commit 1.2.1 (offered, not answered yet).
2. On "veröffentlichen": all checks from `CLAUDE.md`, Linux package (`linux_paket.sh`), release `v1.2.1`, remove the README note that the package is still `0.5.7`.
3. Mike by hand: backup job to his SSD, eject a stick, print a letter, convert a long film.
4. Proposed, not decided: create links safely when unpacking (needed for Mac apps with frameworks inside TAR/ZIP). Known and left alone: the settings dialog is cut off on screens lower than about 700 pt.
