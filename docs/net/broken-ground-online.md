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
