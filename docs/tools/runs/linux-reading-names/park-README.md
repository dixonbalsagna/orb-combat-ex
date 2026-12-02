# linux-reading-names: name the machine, keep the stills, keep the saved match

Owner: Tools. Parked 2026-12-01. Patch: `linux-reading-names.patch` (apply from the repo root with `git apply`).

## What changes

1. **The record names the machine it ran on.** "a Linux live system", "a Linux computer not recognised as a live system", or "an online build machine (not a counted reading, RL-299)". It used to say "a Linux live system" everywhere. On an online build machine the first-start line ends "an online build machine, no person: not a G23 record" instead of "a Linux x86_64 desktop".
2. **Stills from launch to the match are kept** (Legal, RL-321): the first picture, one a second, the list of modes, the warning and the match's first picture, in `reading/match-N/stills/`. The record says how many. `counted-reading.mjs` makes one sheet of them (`stills-sheet.png`, a quarter size, in time order) and a match without all of them does not count. They stay with the recording and never go into the project.
3. **The online trial keeps the saved match** (`match.json`: the seed and the keys) in its one-day artifact, so a stretch can be made again on another PC. It keeps no frame or still (RL-299).

## Checked

- `linux-usb-kit-selftest.mjs`: 31 checks under dash with `GITHUB_ACTIONS=true`, as CI runs it.
- `linux-first-start-selftest.mjs` 16; `counted-reading-selftest.mjs` 12.

## Not proven

- How a real Ubuntu live system is recognised (by `casper` or `boot=live` on the kernel's line, or an overlay root) has not been tried on one. If it fails, the record says "not recognised", which is true but less than it should.
- The stills have not been made from a real recording; nobody has looked at a sheet of one.
- The workflow file was not parsed by a YAML tool here.
- The run that already happened (46648525387) needs no re-run for its saved match: its log holds it on the "match record:" line.
