# make-report: one press, one small clean zip, on Windows, Linux and a Deck (A-TOOLS-05)

Owner: Tools. Parked 2026-12-01. Patch: `make-report.patch` (apply from the repo root with `git apply`; made on main 3104c0f0; independent of `package-chain`). How it works: `docs/tools/make-report.md` in the patch.

## What changes

- New `tools/make-report.mjs`: gathers the game's reports folder and a LAN match's files, cleans the copies, keeps within 9 MB (4 MB a file), runs the report scan on them and writes one zip. `--write-launcher <folder>` makes the folder a person runs: `Make my report.cmd`, `make-my-report.sh` and the three files they need, with no path of this PC or the repository.
- New `tools/make-report-selftest.mjs` (19 checks) and its CI line in `.github/workflows/ci.yml`, beside the report-scan self-test.
- `tools/preview/lan-report.mjs`: the command file that named this repository is gone; `--write-cmd` writes the portable launcher. Clips are no longer part of the double-click: the team runs `lan-report.mjs --from <files>` on what comes back. `lan-clip-selftest.mjs` follows (93 checks).
- Docs: `docs/tools/make-report.md` (new), `docs/tools/lan-report.md`.

## Checked (Windows, scratch copy of main plus patch)

- Content screen 0 hits with the patch file and the patched tree (the first cut held a literal home-folder path in the self-test's made-up sample; it is now joined at run time).
- `make-report-selftest` 19 of 19, including: the launcher folder run alone with no repository; this system's own launcher script (`.cmd`) making the zip; what it prints holds no folder path and no account or machine name; the report scan on the unzipped result finds nothing; originals untouched.
- `lan-clip-selftest` 93; `sh -n` on the Linux script; `check-workflows` ok; `ci-budgets-check` ok.

## Not proven

- **The Linux half has not run.** The self-test is a CI line, so the Linux runner shows it on the first push; read that run before calling this done.
- No Steam Deck has run it. A Deck needs Node.js, which SteamOS does not ship.
- No real tester's files yet; the scan of a real match's report is the next job.

## For the EP

- "One press inside the game that writes one zip, with no outside program" (the A2 directive's criterion 4) is not this tool and not Tools' to build: it would be the game writing the zip (UI; Godot has a zip writer). This tool is the any-machine launcher Production's next-jobs page asks for.
