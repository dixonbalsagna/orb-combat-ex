# What a Pile-On body costs a rollback snapshot (Simulation, 2026-12-22, for Netcode)

Netcode's sitting (Performance's `docs/perf/light-setup-2026-12-20.md`, section 3b) found that a dense Pile-On with 13 bodies costs 1.28 ms to save (`NetSnapshot.take`) and 0.99 ms to restore, and that each body adds about 955 fields. This note says where a body's cost goes, whether parked bodies can be skipped or made slimmer without moving a hash, and which exact cuts there are. Short answer:
- **The cost per body is 950 numbers, 714 of them in one table** (the style tracker). There are also ten small objects, each paying the copier's full overhead.
- **Parked bodies can't be skipped exactly today.** Each one changes two hashed numbers every tick.
- **Three exact cuts take about 42% off a save and 56% off a restore**: one is mine, and two are in Netcode's copier. Every gameplay hash stays the same.

## How it was measured

- **The scene.** Main at 7e562fa7a in Orb's full state (`tools/orb-state.mjs`, 54 keys). It's the dense-city Pile-On of `docs/sim/pileon-tick-profile.md`, moved to the densest block at tick 120 with 600 ticks for the pack to come. There are 13 bodies: 2 seats, 3 pack bodies in play and 8 parked (`f.out`: away, or the juggle's flight slots).
- **The probe** (`docs/sim/runs/7e562fa7a/snapshot-cost/scripts/snap.gd.txt`) saves the state every tick as the session does: pooled, a ring of 8. It restores every tenth tick, as `net/tools/rollback_bench.gd` does, over 600 ticks. It also times:
  - each body's own copy, with the other fighters left as they are;
  - the state without its bodies;
  - the copy time of each of a body's fields;
  - which numbers of each body change from one tick to the next.
- **Every build** is main plus scratch edits made by the scripts in the same folder. All runs went through `tools/godot-run.sh`, headless, one Godot process at a time, at below-normal priority.
- **Two kinds of figure.** The first readings were taken while other sessions held the CPU at about 50%. They compare builds run side by side in one queue (`busy-readings.txt`), not clean times. The clean table below comes from a quiet-window run.

## Where a snapshot's time goes (main)

| Part | Cost |
| :--- | ---: |
| One body's copy | about 52 µs |
| The 13 bodies | about 85 to 90% of a save |
| Everything else in the state (mostly 452 KB of packed arrays, each copied in one block) | about 66 µs |

**A body is 949 numbers, and 714 of them are one table.** It's the style tracker's (SimMood's `StyleState`) 60 one-second buckets of 11 counters, plus its sums. They sit in plain `Array`s, so the copier walks them element by element: 14 to 20 µs a body. The rest:
- **Ten small objects**: the act state, intent, kick, horde body, well, brake, flee, AI and so on. Each costs about 3 µs of copier overhead whatever its size: the identity map, the pool, the class lookup and the call.
- **The fighter's own 136 fields.**

**Restore costs more than a save.** A restore fills new objects taken from the pool and drops the live ones. The pool then runs dry, so the next saves allocate: a new fighter alone is 16 to 26 µs.

## Can parked bodies be skipped or made slimmer, keeping the hash?

**Not today.** Over 60 tick pairs, every body changed on every tick:
- **A parked body changes in exactly two numbers each tick, both hashed:**
  - the director's "last live tick" stamp (`DirAlchemy.LIVE_AT`, slot 162 of `act.dirI`; Encounter's);
  - its style tracker's stance count (`style.cur[0]`; SimMood, mine).
- **A seat** adds its power and `menaceQuiet`.
- **A body in play** changes about 9 numbers a tick (its position and speed, the flee state, its input).

So a per-body "changed since the last save" flag would fire for every body on every tick. Parked bodies could be skipped only if both writes stopped for them. That moves the gameplay hash, so the golden would be regenerated. It also needs a rule, with a check, that nothing writes a parked body.

After the exact cuts below, a parked body costs about 23 µs to save, so skipping all 8 would save about 0.18 ms more. That's a bigger change, for later. It belongs to Encounter, Simulation and Netcode together.

A slimmer parked body (no full fighter until it arrives) would change the bodies' list and its order. That moves the hash too, and touches every per-body loop. I don't recommend it.

## Three exact cuts (scratch prototypes; the same gameplay hash at the end of every run)

1. **The style tracker's counters packed** (Simulation's: `sim/core/state.gd` and `sim/core/mood.gd`; `scripts/p1_style.py.txt`). The six arrays become `PackedInt64Array`. Every value is a whole number, and the hash reads each one as `float(x)`, so no hash can move. A snapshot then copies each array in one block. A body drops from 949 numbers to 244 plus 8 packed arrays, and its copy from about 52 to 43 µs.
2. **A fighter's own sub-objects copied in place** (Netcode's generator in `net/snapshot.gd`, plus an `"owned"` entry in `Fighter`'s `SNAPSHOT` rule in `sim/core/state.gd`; `scripts/p4_owned.py.txt`).
   - **What it does:** `act`, `input`, `style`, `kik`, `hd`, `jug`, `wel`, `brk`, `fle`, `form`, `flt`, `ai` and `lastSeen` are each held by one fighter alone. The generated copier copies each one straight into the destination fighter's own object of that class, making one only when it's missing: no identity map, no pool and no class lookup. With cut 1, **a body's copy is about 23 µs**.
   - **Ownership audit:** I checked that each of these objects is reached exactly once in the whole state:
     - 200 times over 4,000 ticks of this Pile-On;
     - 200 times more with both seats played by the AI.

     No object was reached twice. `jug`, `form`, `flt` and `lastSeen` were never set in these runs. By the code, each is made new for its body and kept only there:
     - `SimHiding` makes a new `LastSeen` each time;
     - a place's set-up makes its own objects;
     - `net/ai_driver.gd` lends `f.ai` on its own copy and puts it back.
   - **The lasting guard** belongs in `NetSnapshot.aliasAudit`, so `rollback_check` checks it for every setup it runs.
3. **Restore writes into the live objects** (Netcode's: `net/snapshot.gd`; `scripts/p3_reuse.py.txt`). A snapshot keeps, for each copy, the live object it came from. Restore fills that object (every field is written) instead of a pooled or new one. A rollback then allocates no objects and leaves the pool to the saves. As a side effect, a host's reference to a fighter stays good across a rollback.

**Not worth it:** looking up the class by a dictionary instead of the generated chain of `is` tests (`scripts/p2_dispatch.py.txt`) saves only about 2 µs a body.

### Busy-machine comparison (CPU about 50%; one queue; 600 ticks, a restore every tenth)

| Build | A body's copy | Save, median | Save, mean | Restore, mean |
| :--- | ---: | ---: | ---: | ---: |
| Main | 52 µs | 820 µs | 979 µs | 1,156 µs |
| Cut 1 | 43 µs | 723 µs | 843 µs | 1,003 µs |
| Cut 3 alone | 52 µs | 876 µs | 1,028 µs | 947 µs |
| Cuts 1 and 2 | 23 µs | 419 µs | 528 µs | 700 µs |
| Cuts 1, 2 and 3 | 23 µs | 415 µs | 524 µs | 466 µs |

The gameplay hash at the end of every run is the same in every build (`9b0acbf7919d35a8` at tick 1,320).

### The quiet-window timing (the figures to use)

The run waited for CPU under 40% on three readings a minute apart (28, 31 and 23%). The load then read 62% as the queue began and 27% at its end. So take these as fair rather than perfect: they agree with the busy run within about 10%.

The four builds ran in three interleaved rounds, and each row is the mean of the three runs (`quiet-readings.txt`). Every run ends with the same gameplay hash, `9b0acbf7919d35a8`.

| Build | A body's copy | Save, mean | Save, median | Save, p95 | Restore, mean | Restore, p95 |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Main | 53 µs | 996 µs | 838 µs | 1,278 µs | 1,194 µs | 1,563 µs |
| Cut 1 | 44 µs | 865 µs (−13%) | 717 µs (−14%) | 1,161 µs | 1,083 µs (−9%) | 1,411 µs |
| Cuts 1 and 2 | 23 µs | 549 µs (−45%) | 438 µs (−48%) | 747 µs | 725 µs (−39%) | 1,032 µs |
| Cuts 1, 2 and 3 | 23 µs | 575 µs (−42%) | 454 µs (−46%) | 851 µs | 521 µs (−56%) | 707 µs (−55%) |

So with all three, a save costs a little over half what it does now, and a restore a little under half. Netcode's sitting would read them against its own frame, but at those shares, its 13-body take of 1.28 ms would come to about 0.74 ms and its restore of 0.99 ms to about 0.44 ms.

## What I'd do

- **Simulation (mine):** park cut 1 and the `"owned"` rule, with the full gates (it changes a SimState class's field types, so it runs the whole godot-sim job). The rule changes nothing until Netcode's generator reads it.
- **Netcode:** cuts 2 and 3 in `net/snapshot.gd`, with the owned objects added to `aliasAudit`. The scratch prototypes are in the records and pass this scene with the same hash. They're Netcode's to design and gate, through `rollback_check`, `desync_check` and the two-PC checks.
- **Later, a hash move:** let parked bodies skip the two per-tick writes. Encounter would stop the `LIVE_AT` stamp and Simulation the stance count. Then a save could reuse a parked body's last copy.

One thing seen in passing: a save made right after a restore was about 0.3 ms slower than one after a plain tick, in every build. That was with a restore every tick (`busy-readings.txt`, `o_e1`, `pa_e1`, `f4`). It's probably the cache: a restore touches the whole state. It's worth Netcode's look when it sizes rollbacks.
