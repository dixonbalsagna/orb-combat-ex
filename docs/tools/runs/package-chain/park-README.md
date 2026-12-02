# package-chain: the package refuses what it should, and the build proves its switches (A2 job 4)

Owner: Tools. Parked 2026-12-01. Patch: `package-chain.patch` (apply from the repo root with `git apply`; made on main 4e592594, applies clean on f5649140). Legal RL-320 (1), RL-326.

## What changes

- `tools/desktop-package.mjs`: `manifestOf`, `extraFileProblems`. `verify` refuses any file beyond the package's manifest (the program, README.txt, NOTICES.txt, build_info.json, and for the testers the permission page): an added `override.cfg`, a `.pck` or `.zip`, a script, a library, a program, or anything else, by name with the reason, in any case or folder (RL-320 (1)). A Mac app's own parts are allowed; inside it only an `override.cfg`, code or another pack is refused (the Mac export was not built here).
- `tools/desktop-local-build.mjs`: after each export, `switchReadback` reads `lock_reduce_flashing`, `capture_hook`, `testers_package` and `dev_keys` out of the built program's own packed data and refuses a program that differs from the audience's need or from the tree it was exported from; the record prints them and lists the unpacked folder's files and sizes. The import and the exports now run with their own data folders, with the templates they need copied in (`templatesNeeded`).
- `tools/lib/userdata.mjs`: `linkTemplates(..., { only })`. This PC's AppData allows no hard link (`EUNKNOWN`), so `userdataEnv` silently placed no template and an isolated export failed; the build copies just `version.txt` and the two Windows templates (about 210 MB), not all 2 GB.
- Self-tests: `desktop-package-selftest.mjs` 184 to 204 checks, `desktop-local-build-selftest.mjs` 26 to 36. A negative-control row for each extra-file kind on Windows and Linux (override.cfg, any-case override.cfg, nested override.cfg, the program's own-named pack, another pack, script, library, program, zip, any other file, the permission page in an owner package), on the Mac app and on the testers' package; the read-back rows; the preflight-before-import order. Taking the verify call out fails 15 of the package self-test's rows; taking the isolation out fails 2 of the builder's. Both are already CI lines (ci.yml): no new CI step, no new script, `check-scripts.json` unchanged.
- `docs/tools/desktop-builds.md`: the manifest, the read-back, and the table of ways the program takes files from outside the package (RL-320 (2) inventory).

## Checked (scratch repository of main 4e592594 plus this patch; APPDATA, LOCALAPPDATA and HOME inside the scratch folder; below normal priority; one Godot job at a time)

- A real Windows package, owner-private audience: import, the project's own bench, the export (122,054,536 bytes), the program's own bench printing **the same gameplay hash** as the project's (tick 600: 854dfeb1e49de94d), the zip, unzipped somewhere new, `verify` ok. The switches read back out of the built program's own data: `lock_reduce_flashing true`, `capture_hook false`, `testers_package false`, `dev_keys false`. Record: `build-record-owner-private.txt` (the unpacked folder: NOTICES.txt, README.txt, build_info.json, orb-combat-ex.exe; nothing else).
- The same unpacked real folder with an `override.cfg` added: **refused** ("override.cfg makes the program load any script it names ... (Legal RL-320)"); with `orb-combat-ex.pck` added: refused; with `mods/extra.pck` and `mod.gd` added: both refused. Taken away again: ok.
- The testers audience, through the real builder, in the scratch repository: refused with no committed yes from Orb ("no committed docs/ep/approvals/desktop-test-builds.txt"); with a stand-in approval file in the scratch repository, **refused while the words are a draft** (also with a good channel line given); with the words set final there, **refused with no report-channel line** and **refused with the placeholder line**. Each stops before the import.
- A scratch rehearsal with the words final and a made-up channel line in the scratch repository only: the testers' program built and **verified** (testers_package true, dev_keys false read back from the program, the permission page present, `verify --testers` ok); with `override.cfg` added: refused; with `orb-combat-ex.pck` added: refused; with the README's channel put back to the placeholder: refused. Record: `build-record-testers-REHEARSAL.txt`. **It is not a testers package**: the zip was deleted, nothing was copied to the real `homework/` folder, no tester gets it.
- `node tools/check-workflows.mjs` ok (17 files); `node tools/ci-budgets-check.mjs` ok; `node tools/check-scripts-table.mjs --check` 54 of 54; `node tools/lint-godot-launch-selftest.mjs` ok (20); `node tools/clips/trial-clips-selftest.mjs` ok (it uses `linkTemplates`); both self-tests above.

## Not proven

- Linux and macOS packages were not built here (the Linux one needs a Linux machine to play; the Mac one a Mac). Their manifest rows are the self-test's synthetic packages.
- A real testers' package: the words are still a draft, there is no report-channel line and no recorded yes. What ran is the refusal, and a scratch rehearsal.
- RL-320 (2): the engine's own search for a pack named like the program was not tested (listed in the doc).
- verify's last line still says "a Windows build cannot be started on this machine", true for a Linux runner, not on this PC (an old wording; left alone).

## Needs

- Orb/Legal: the testers' words are final (set `draft` false in `tools/site-tester.json`, one commit), Orb's report-channel line in `.private/testers/report-channel.txt`, and Orb's recorded yes (`docs/ep/approvals/desktop-test-builds.txt`). Until then no testers' package can be made, which is the refusal working.
