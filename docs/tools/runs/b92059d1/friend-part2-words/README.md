# Friend's copy, part 2 (words and platforms): Windows first, both from one command

Tools, 2026-12-20. For the EP's brief on Legal's RL-443 and RL-444. Cut on b92059d15. One patch (`friend-part2-words.patch`, sha1 444bcdb2), Tools' paths only. It does **not** need Netcode's online path: the build stays refused while the list's `online` is null. The rest of part 2 (`net/` packed, the add-on, `online` in the list, the real export) still waits for Netcode's (b).

## What it does

- **Legal's pairs and lines, in code** (`tools/desktop-package.mjs`: `FRIEND_PAIRS`, `FRIEND_WIN_LINES`, `FRIEND_MAC_STEP1`, `FRIEND_MAC_ASK`, `runLines`, `friendNotice`). The seven find-and-replace pairs of `docs/legal/friend-readme-words.md` (README "Who this build is for" and "What you may do"; the permission page `WHAT-YOU-MAY-DO.txt`) are made in `friendNotice`: "your own computer" on Windows, "your own Mac" on a Mac, a download link not a key, no Steam Deck. A find line that is not there exactly once refuses the build. The Windows run steps take Legal's six friend-only lines straight after the SmartScreen steps (Smart App Control, antivirus, firewall alert with Private networks only, removing the permission). The Mac run steps take Legal's step 1 and the "Ask Orb before you use this step" line.
- **`verify` reads them back.** The README and the permission page are held to the friend's words word for word; a README missing one friend line, or a permission page that is the testers' own, is refused. A testers' package is unchanged.
- **Windows first, both from one command** (`tools/desktop-local-build.mjs`): the friend's default platform is now `windows` (was `macos`); `--platform both` for the friend means a Windows zip and a Mac .tar.gz (never Linux); the words are read for each platform before anything is built (they were read for the first only).
- **The firewall remover is not packed.** Nothing in the friend's path packs it (`--lan` is refused for the friend); the self-test and `desktop-builds.md` say so.
- `docs/tools/desktop-builds.md`: the friend section.

## Checked (clean clone at 8de520cb6 plus the patch)

- `desktop-package-selftest`: 266 checks ok (was 257; 9 new: the Windows pairs, the Mac pairs and step 1, the run-step lines and the Mac line are Legal's page word for word, read from the page; a Windows README with the six lines straight after the warning and no key or Steam Deck; a Mac README with step 1, the Ask Orb line and no Windows lines; the permission page for each; a wrong permission page or a README missing a line refused; a moved block refused).
- `desktop-local-build-selftest`: 65 checks, 0 failed (one new: both, the default, the per-platform words read).
- Data job 43/43.

## Not done, not checked

- No friend package was built: it is refused until the online path is in, the testers' words are final and Orb's recorded yes is there. The README and the page are checked on synthetic packages and against Legal's page only.
- Legal's page is the source: a later change to it fails the self-test until the code is changed too (by design).
- Part 2 proper (below) is still ahead.

## Still ahead in part 2 (waits for Netcode's online path (b))

`net/` packed without `net/tools/` for this preset; the package manifest allowing the Windows .dll (and the Mac framework) beside the program; `online` in `tools/friend-switches.json`; a real export with the add-on (no one has done one yet); the aura page words later; freeze the list; Legal's RL-444: one flash reading per program (Windows and Mac) on a CI runner, which needs a workflow for the Windows program as `mac-check` is for the Mac.
