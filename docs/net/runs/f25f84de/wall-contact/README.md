# Wall contact proved across rollbacks (Netcode, 2026-12-19; re-cut 2026-12-21 on today's main)

**What it's for:** proving the walls (ADR 0015) over the network checks before the `walls` row goes on in Orb's copy. A body that is against a building when a rollback restores and re-runs that tick must meet the same face again, on both PCs. Check only; nothing in the game changes.

| Patch | Files | Applies on |
| :--- | :--- | :--- |
| `wall-contact.patch` | `net/tools/trial.gd`, `net/tools/rollback_check.gd`, `docs/net/trial-setup.md` | main af27d5cf6 **after** `docs/net/pending/walls-trial/walls-trial.patch`. 0 CR bytes |

**Re-cut:** the 19 December park's code with new context (World's heap records, heap count and Simulation's walls are on main now) and one change to the heap verdict (below). Tools' `walls-ci` carries its two CI lines unchanged.

**It doesn't pass on main yet, and the fault is the sim's, not this check's:** with the walls on, a state stepped alone and two states stepped in turn in one process play differently (below). Hold this and Tools' `walls-ci` until Simulation's fix, or CI goes red.

## Why the trial's own world can't prove it

On the trial's world no building crosses the fighters' line. The nearest footprint edge is 57.9 units off it, against a body's half width of 37.5. So `--setup=trial` with the walls on meets no wall. Field planet 7 at touch 1 has 15 buildings across the line (Simulation's stress read used it).

## What it does

- **`rollback_check --setup=walls`** is new. It's the trial (every trial switch, and `"walls": true`) on `WALLS_WORLD` = field planet 7, touch 1.
  - **The start:** before tick 0, on every run of it and in the straight run, the two start either side of the building across the line nearest the first fighter, three body widths past its ends, on the ground (`_townStart`). It is not an input, so the replay check passes it, as it does `--near`.
  - **No house falls** (the heap recipe is off here), so the building stays.
- **`NetTrial.atWall(S)`** gives one bit per body: against a standing building's side within 1 unit along the line, or standing on its roof. It uses World's `along` and `sweep` at the body's half extents and depth, which read and write nothing.
  - `tally` counts the body-ticks at a wall, and the summary says so while the walls are on.
  - `Flights.walled` counts the rollbacks that re-ran a tick at whose start a body was at a wall.
- **The verdict for `--setup=walls`** fails if no body was ever at a wall, or if the sessions rolled back and none re-ran such a tick.
- **`--setup=trial` and `--setup=pileon`** print the same count while the walls are on, and don't fail on it.

## Runs (scratch copies of main af27d5cf6 + `walls-trial` + this + Tools' `walls-row` as parked; one Godot at a time, below normal; records in `docs/net/runs/af27d5cf/walls/`)

| Run | Main's data | Orb's state |
| :--- | :--- | :--- |
| `rollback_check --setup=walls --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120` | **FAIL** | **FAIL**, the same |
| its negative control (`--ticks=600 --profiles=p120,far`) | PASS, 8 caught, 0 missed | PASS, 8 caught, 0 missed |

**What fails, and it's not in this check:** on both profiles, the peers' state differs from the straight run's after tick 270. That includes the LAN profile, which has no rollbacks. The check itself works: 210 body-ticks at a wall, and a body at a wall in 59 of p120's 629 rollbacks on each peer. On 19 December, on Simulation's first cut, the same check passed.

- **One value differs:** RIVAL's `y`, 344.308 in the straight run and 345.315 on both peers, at tick 270. It's 1 value of 12,696 in the hash, and the feed and effects match on every tick up to it.
- **It's the walls:** with `"walls": false` and the same start, it passes.
- **It's process state:** the straight run steps one state alone, and the loopback steps two (one per peer) in turn. When the straight run also steps a twin state (same seed, setup, start and inputs) in turn with its own, it matches the peers: PASS. The two states share no array (`bIdx`, `bDir`, `bX`, buildings, hold, base, `bBound`, `fieldRecs`, `frame0`: none the same object), and `bIdx` is replaced whole, never written in place.
- **Ruled out:** my wall count (`NetTrial.atWall`, off: the same); the snapshot copy (a straight-run snapshot hashed 3 ticks after it was taken: unchanged); `SimField.buildingGround`'s memo (`_bKey`, `_bbK`, `_bwSid`), `SimSwing`'s standing cache (`_stOn`, never left on) and the swing index's cells (`_ixDir`), each forced fresh every tick in the straight run: the same.
- **So:** with the walls on, a match's result depends on whether another state was stepped in the same process between its ticks. Some memo keyed on the last state read goes stale for a state stepped alone. In play, a PC that rolls back reads memos differently from one that doesn't, so this can desync two PCs wherever the line crosses a building. It's Simulation's to find (`sim/core`, or World's memos in `sim/core/field.gd`).
- **The probe:** `docs/net/runs/af27d5cf/walls/walls-twin-probe.mjs.txt` (scratch only). Its outputs are `probe-alone.txt` and `probe-twin.txt`.

**One change from the 19 December cut, in `_trialVerdict`:** the heap records' verdict ("laid N in the straight runs, and none inside any rollback") now fails only when the check's own recipe fells the houses (`fellAt`). Here no house is felled by the check, but with the walls on the fight now lays heap records itself (3 in these runs), and whether one falls inside a rollback is chance. It prints a note instead. `--setup=trial` and `--setup=pileon` keep the verdict (both fell houses from tick 300) and pass as before.

## For the EP and Tools

- **Landing order:** `walls-trial` (with Tools' `walls-row`), then this, then Tools' `walls-ci`. This doesn't apply without `walls-trial`.
- **Not before Simulation's fix:** `--setup=walls` fails on main as it stands, so landing it, or Tools' `walls-ci`, turns CI red. Once Simulation has a fix, I re-run these two lines on it and report.
- **CI** (Tools' `walls-ci`, unchanged): `rollback_check.gd -- --setup=walls --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120`, and `... --ticks=600 --profiles=p120,far --negative-control`.
- **For Orb's copy:** in Orb's own matches the default world's line meets no building. So walls on in Orb's copy changes play only where the line crosses buildings: a turned course, or another world.

## Not done
- Only `rollback_check` starts in a town; `desync_check` and `enet_check` don't.
- No planted fault keeps a wall contact wrongly across a rollback. The hash comparisons at every confirmed tick cover the bodies' positions.
- Encounter's `walls-director` and `walls-sends` are not on main and not in these runs.
