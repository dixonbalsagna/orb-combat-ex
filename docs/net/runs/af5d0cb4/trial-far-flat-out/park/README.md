# Parked: far_flat_out in the network checks

Netcode, 2026-12-14. Tools' trial row `far_flat_out` (`docs/tools/pending/far-flat-out-row/`) for Encounter's follow-up (`docs/director/pending/far-flat-out/`): in a Pile-On, a circling pack body more than 19 body heights from its player flies flat out back to them. Records: [runs/a0503ab4/trial-far-flat-out](../../runs/a0503ab4/trial-far-flat-out/lanes.txt).

## Can it make two PCs part?

**No, if both copies are built the same way.**
- The rule lives in the match itself: a pack body's push is worked out inside every tick, from where it and its player are. Nothing new goes over the network.
- The switch is in `data/fight/horde.json`, which is in a Pile-On's data hash. **Two copies that differ in it refuse each other's Pile-On at the hello,** on the "different game files" card, and still play a one-on-one, where the switch does nothing.
- With it on, two PCs agreed at every checkpoint, on a good line and a bad one, while the pack flew flat out after a player.

## The two patches

| Patch | sha1 | Lands with | What |
| :--- | :--- | :--- | :--- |
| `trial-far-flat-out.patch` | `6e152f53c37b` | **Tools' row** | `far_flat_out` in `PILE_ON_ONLY`, and the Pile-On rows turn it on (`NetTrial.farFlatOut`, the data and the file's hash, as for the fall flight). A row: a copy with it off is refused at the hello. `docs/net/trial-setup.md` |
| `far-flat-out-rows.patch` | `228903272ba8` | **Encounter's own patch**, the code that reads the switch | Rows where the bots fly flat out away from the pack twice (`NetBot.roam`), so the switch acts. Both PCs must agree, and with it off on one PC they must part |

**Tools' one-line fix, `PILE_ON_ONLY` alone, would have broken CI's network checks.** `trial-switches --check` passes with it, but in the Pile-On rows `NetTrial.apply` must turn the switch on, and it fails a switch it can't. The first patch is that line plus what makes it work.

The second patch needs Encounter's code: without it the switch does nothing, so its control can't make the PCs part, and that row fails. Encounter's own patch isn't in their folder yet. **I tested with their working copy** (`DirHorde.circlePush` with `play.farBh`, as their data grant has it). If their parked patch differs, the rows need running again.

Both apply on `a3dccf50c` and on `a0503ab47`.

## Runs

Scratch copies of `a0503ab47`, with Encounter's two grants and Tools' row. One Godot at a time, below normal priority, while other sessions' runs filled the PC, so no time here is a measurement. 0 script errors.

| Tree | Run | Result |
| :--- | :--- | :--- |
| + patch 1 | `trial-switches --check` | 21 rows ok |
| + patch 1 | `lan_check`'s Pile-On rows and their control | 0 failed. Pile-On on lan and p120: 21 checkpoints matched. A copy with the switch off is refused at the hello ("files") |
| + patch 1 + patch 2 + Encounter's working code | The same, and the new far rows | 0 failed. **lan:** 18 checkpoints matched, a body beyond 19 bh on 445 ticks. **p120:** 17 matched through 268 and 293 rollbacks, beyond 19 bh on 673 ticks. **Off on one PC from frame 60:** parted, found at tick 360 |
| the same | `rollback_check --setup=pileon` | PASS, 160 comparisons |
| a first cut, which added the far count to every Pile-On row | `lan_check`'s Pile-On rows | Failed: their bots stay near the start and never leave the pack 19 bh behind. Hence the flight rows |

The other Pile-On rows' bots are unchanged: `NetBot.roam` is empty outside the far rows, and those rows' numbers are the same as before.

**Not run:** the whole `lan_check`, `lan_cards_check`, `desync_check`, and a one-on-one with the switch on (nothing in a one-on-one reads it). No enet, discovery or address check on this PC. The far rows and their control add about a minute and a half to `lan_check` in CI.
