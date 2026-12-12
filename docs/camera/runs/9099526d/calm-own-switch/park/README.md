# calm-own-switch: the idle row says which run has the flight slots (Camera, 2026-12-12)

`pile_calm_check`'s idle row compares the picture with Simulation's flight slots made and nothing carried against the picture with none. Its "with none" run only left the setup's `hordeFlight` unsaid, so with fall-flight on in the data (Orb's build) that run had the slots too, and really carried bodies. The camera was right and the row was stale.

**One test file, no grant:** `render/camera/tests/pile_calm_check.gd`. Cut on 193f6d161; it applies to 9099526d9. It stands alone: `windup-nod` goes on top of it.

## What changed

- The row tells each run outright: `hordeFlight` false for "with none", true for "made". Every other row still follows the data, so on Orb's state they still read Orb's camera.
- **The row now checks its own staging:** 5 bodies against 9, and nothing carried in either run. It can't pass on a run that isn't what it claims.
- **It plays two seeds, 1000 and 1004.** On main's data the old row could not fail. The fault it was written for (the bodies' middle counting the parked slots, `SplitRig._pair_mid`) is read only by the landscape and angled shots, and seed 1000 has none in its 20 s. Seed 1004 has one from the first second.
- `--idle` runs the row alone (about half a minute).

## Proof (results.txt)

Orb's full state is every row of `tools/trial-switches.json` plus `--lan`'s three, set in a scratch copy with Simulation's scripts.

| | Main's data | Orb's full state |
| :--- | :--- | :--- |
| the old row | passes | **fails** |
| the new row | passes | passes |
| the new row, its fault put back | **fails** (seed 1004, tick 36) | **fails** (both seeds, tick 51) |
| the whole check | **41 passed** | 40 of 41: the wind-up row fails |

**The wind-up row failing in Orb's state is right, and this patch doesn't touch it.** It's a real finding about the picture, fixed by `docs/camera/pending/windup-nod/`. A run of this check on Orb's state stays red until that lands.

## Apply

    git -c core.autocrlf=false apply docs/camera/pending/calm-own-switch/calm-own-switch.patch
