# Broken ground, kept in step on two PCs (Netcode, 2026-12-21)

A read of `docs/architecture/broken-ground-contract.md` against the code on `2b2a93816`. **Paper only: nothing run or timed.** Made with AI assistance.

**The rule holds** (same list, same ground). Four things to settle before it's safe: a cut must really cut; ground caches must not go by count; `craters.json` isn't in the match hash today; and `ground_order_check` needs two processes.

## 1. Is the count and hash enough for a rollback snapshot?

**For the records, yes, on five conditions.**

1. **A restore shortens the array** to count × 16, not only the count. `WorldStore._push` appends at the array's end, and the running hash folds what was pushed, not what a read finds. With a leftover tail, two PCs would read different ground **while their hashes agree**.
2. **Every cache of the ground keys on count and hash, never count alone.** After a rollback the count comes back with other records. `render/core/ground_marks.gd` goes by count today (as does `ground_field.gd`'s late-record look), so a PC that guessed wrong may keep a mark on screen. Picture only; Rendering's. `tile_field.gd` already does it right.
3. **The intro's swap rewrites records.** Keep the whole array while an intro runs. Network matches skip the intro, which is all that makes it safe now.
4. **A short snapshot restores only into the state it came from.** The rollback check's restore into a new state, and any future transfer, need the records.
5. **State outside the records** (the `letGo` queue, a per-box budget) goes in the snapshot and the state hash.

**The cost to watch isn't the copy.** A rollback across a record makes `WorldStore._index` rebuild from every record, and drops the ground's remembered columns. A beam writes scorch every few ticks. Ask: a `cutTo(n)` that takes out only the removed records' reach (the reverse of `storeGrew`), and a timing at 2,000 and 16,000 records.

## 2. Rejoining, or joining late

**Neither exists** (a dropped player's fighter stays the computer's). The records alone don't rebuild a match: §7's strip writes, water, buildings and trees, and also fighters, random state and queues.

| Way | Sent | Cost (rough) |
| :--- | :--- | :--- |
| **Replay the inputs** | nothing new: the other PC has them | the joiner re-runs the match: at 2 ms a tick, 80 s for 11 minutes of play, 10 minutes for 80 |
| Send the whole state | records 0.25 MiB at 2,000, 2 MiB at 16,000 (a quarter more with the new numbers), and all other state | no format for it, and no reliable chunked channel. A few seconds on a home link |

**Replay first:** nothing new to keep in step, and the joiner checks itself against the other PC's count and hash. State transfer only if long matches prove it needed. Either way the joiner builds the planet from the setup first, then catches up.

## 3. What the planet's settings add to the hello and the match hash

The match key is seed, computer players, **the setup**, and a hash of the data.

- **Every setting is a setup key**, never a menu writing a global. It's then compared, and reaches the joiner in the host's offer. `NetOffer.check` bounds each, as it does `planetSize`. The toy's 25 fit its 64 keys.
- **The data hash takes** `bones.json` when on, and each file a park turns on (`land.json` b, `rivers.json`, the dials' table).
- **Gap today: `craters.json` isn't hashed.** It holds the store's floor, ceiling, settling, heap records and cut-only. Two builds differing only there would connect and part mid-match. Fix: fold it in `SimReplay.dataHash` (Simulation's; replay headers move), and have the hello refuse a build of a different commit (mine).
- **Canonical bone columns** beside the canonical nodes, so a Mac and a Windows build that compute rock differently are refused at connect.
- **`SimField.keyHash` caches by seed, generation and size, not dials.** Once a menu sets dials, a PC that played others first would be refused as "worlds differ". Fix with World's fix A.

## 4. Would `ground_order_check` catch every way they could part?

**Not as written.**

| Misses | Add |
| :--- | :--- |
| Two peers in one process share every process-wide cache: one keyed too loosely, or left from an earlier match, looks right to both | **two processes** (the `two-screens` file link does this), one having played another planet first |
| "A fresh run" with caches cleared skips the one nobody listed | a fresh **process** |
| Equal hashes over unequal arrays (1.1) | compare the bytes **and the length**, after every rollback; a restore that doesn't shorten is a break it must catch |
| Rollbacks of 1 to 8 ticks | up to **20**, the session's limit (the lossy profile has reached 14) |
| Cases | a rollback with a slide half through its queue; a refused barred record; the store full; the box budget; the line turning between blows; a second match; the intro swap |
| Mac against Windows | not testable on one PC: the canonical columns, and the desync check in play, which only reports |

## 5. The block grid: trying to break it

A read of the contract at `52b7aaa78` (its sections 4a and 7) against the store, the stage, the session and the snapshot. **Paper only: nothing run.**

| Case | Verdict |
| :--- | :--- |
| A rollback across the tick a blow lands | **Holds, with one line** (5.1) |
| A rollback across the 15 ticks of opening | **Breaks** (5.2) |
| A rollback longer than 20 ticks | **Holds in play; breaks in checks and any later restore** (5.3) |
| A late joiner building in another order | **Holds by replaying inputs; needs one line from records** (5.4) |
| Two blows on one tick | **Holds, with one line** (5.5) |
| Records dropped or merged at the cap | **Breaks** (5.6) |
| The grid in the state hash | **Yes, one number** (5.7) |

### 5.1 Across the blow

The records are cut, and superseding undoes itself: it's worked out from the newer record's pointer, and no older record is edited. The journal undoes every rewrite stamped later than the restored tick. The gap is the kept cells: "filed under a hash of the records" would hand one group's cells to another that the same records reach.

**Line:** *Kept cells are filed under the planet, the group and the records due there, and emptied at a new match.*

### 5.2 Across the opening

1. **There's no tick to count from.** A record holds the fight's clock, `S.T`. It's one per fight (swapped in 2v2), moves by the match's time scale and stops in hit-stop. After a restore, nothing says when a group is due, and a queue kept beside the grid is restored by nothing.
2. **The ground changes while the count and hash don't.** §7 keys every ground cache on count and hash. A column remembered at the 3rd tick of the opening is still "good" at the 10th, and the PC that rolled back re-reads it where the other doesn't.

**Lines:** *Each record also holds the `S.tick` it was written on (a seventh number), and what's due is worked out from that and the tick, with no queue.* *A rewrite, and its undo, drops the remembered reads of its group, in the simulation and the picture, as a new record does.*

`S.tick` runs through hit-stop. If the ground should hold still then, it needs a counter of its own in the snapshot.

### 5.3 Longer than the journal

In play the depth is bounded: a LAN match runs at most 8 ticks ahead and saves every second tick (about 9), and the session's own limit is 20. But the rollback check restores 30 ticks back, and into a new state; a journal can do neither.

**Line:** *The journal is only a shortcut: after any restore, a grid that doesn't show the state's count, hash and tick is thrown away and rebuilt from the list.*

For whoever builds it: the snapshot copies every field of the state by reflection, so the grid and its journal go in `SimState.SNAPSHOT` as `skip`, and `S.afterRestore()` (which every restore already calls) puts them right.

### 5.4 Joining late

Replayed inputs write the same list, so the same grid. Records sent instead must keep their places: superseding points at a place in the list, and the running hash depends on the order. Without 5.2's tick a joiner would also open a half-open crater all at once.

**Line:** *The list travels as it is, in order, and the joiner checks its count and running hash before building.*

### 5.5 Two blows, one tick

The order is fixed: fight 0, then fight 1, and a set order of bodies and shots inside each. The grid comes out the same either way, being built from the whole list. But a group rewritten twice in a tick has two journal entries.

**Line:** *The journal is undone newest first* (or each group is rewritten once, at the end of the step).

### 5.6 At the cap

The contract says a crater is never refused and the strip fallback goes. The store's append refuses at 16,384 whatever the kind, so as written that crater is lost. And anything that takes records out of the array to make room breaks the cut back to a length, the supersede pointers and the running hash.

**Line:** *Nothing is ever taken out or moved: "dropped" and "absorbed" mean skipped by reads, decided from the newer records, and scorch and cracks stop short of the cap so the last places are craters'.*

### 5.7 The hash

**Yes.** "Derived" is only true while the undo, the kept cells and the rebuild are all right, and those are exactly what can be wrong on one PC alone. Unhashed, a wrong cell shows when a body first touches it, which may be minutes later.

**Line:** *The state hash takes one number, with the switch on: the XOR of a hash of every cell group (its place and its cells), updated at each rewrite and undo, an undo computing it again from the cells it put back.* Its cost should be small beside working the cells out (not measured).

### For `ground_order_check`

Add: a restore part way through an opening with the ground's caches warm; a restore further back than the journal; a restore into a new state; two groups under the same records; and the store at its cap.

## 6. Made when read: trying to break it again

A read of the revision at `14910e190` (4a) against the store and the snapshot. **Paper only: nothing run.** It holds against every rewind case below. Dropping the journal and the grid hash is right: section 5's three breaks are gone, and a cell no longer depends on how a PC got here.

| Case | Verdict |
| :--- | :--- |
| Two blows in one tick, arriving in a different order on each PC | **Holds.** Arrival only changes the guess. The simulation writes both from one step in its own order, and a cell built on a guess fails its stamp |
| A cell read during a re-run, then never again | **Holds.** Nothing walks or hashes the kept cells, and dropping one can't change a value |
| A record removed and an identical one added | **Holds.** Same bytes, same chain of hashes, so reusing the cell is correct. The written tick is in the hash, so the same blow a tick later opens again |
| The cap reached on one PC a tick early | **Holds.** A refusal is decided from the list's length; the cut puts the length back and the re-run decides again. The per-box budget must be recounted or saved, as §7 has it |
| Joining or rejoining mid-match | **Holds for the grid**, which needs only the list and `S.tick`. §7's other state is still owed |

### Sentences still missing

1. **The stamp has nothing to compare with.** The store keeps one running hash, not one per record. The two shortcuts are both wrong: the count alone misses a different record, and the newest hash re-folds every cell at every record. *The store keeps the running hash after each record, cut back with the records.*
2. **The snapshot would copy the caches.** It copies every field of the state, so a few MB every second tick on a LAN. *The caches are `skip` in `SimState.SNAPSHOT`; a state restored into starts with none.*
3. **A new record can shape a cell without changing a depth** (a crack). Checking only that the old shaping records are still there misses it. *The shaping records are worked out again from the square's list, and compared in order.*
4. **4a says two things about the picture:** no picture cache remembers a block height, and the picture keeps its own cache. *The picture's cache is checked the same way* (stamp and tick, never count).
5. **For the joiner:** *it takes the list in its own order, folds the hashes itself, and the last must equal the host's.*

### The worst rewind

A LAN rewind is at most about 9 ticks (20 is the session's own limit). Arithmetic, not measured.

| | Cells | At 25 µs |
| :--- | :--- | :--- |
| Ceiling: the tick's peak of 250, fresh on all 9 ticks (not really reachable: a body adds 3 or 4 cells a tick, a shot lands once) | 2,250 | 56 ms |
| A bad real one: a blow in the window changed, under every body's path | about 800 | 20 ms |

**In a heavily cratered square it costs more than "a few µs".** A stale corner re-folds the square's whole list, about a height read (10 to 35 µs with 37 to 363 records), and a cell re-reads two or three of them: 60 to 100 µs a cell, so **about 50 to 80 ms** for the 800.

On top come the 9 re-run steps (about 18 ms), and two costs a rewind across a record pays once: the store's index is rebuilt from every record today (ask: a `cutTo(n)` that removes only what was cut), and a very big crater's columns are read again (about 30 ms, Performance's estimate).

**So: tens of ms, up to about 100 in the worst spot, as a hitch on the PC that rewinds.** The other PC runs 8 ticks (133 ms) past what's confirmed before it waits, so it shouldn't stall. Time it at 2,000 and 16,000 records when built; the lever is the per-box budget, which caps what a corner folds.

