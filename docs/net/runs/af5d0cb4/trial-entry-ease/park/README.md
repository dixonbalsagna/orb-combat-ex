# Parked: entry_ease in the network checks

Netcode, 2026-12-15. This adds Tools' trial row `entry_ease` to the network checks. The row is for Encounter's eased entrance (`docs/director/pending/entry-ease/`): an arriving Pile-On pack body slows evenly to its stop over its last 8 ticks, set by `play.entryEaseTicks` in `data/fight/horde.json` (0 on main, 8 in Orb's copy). This patch goes on top of [trial-far-flat-out](../trial-far-flat-out/README.md). Records: [runs/04cfa627/trial-entry-ease](../../runs/04cfa627/trial-entry-ease/lanes.txt).

## Can it make two PCs part?

**No, if both copies are built the same way.**
- **The ease is worked out inside each tick from the match's own state:** where the body and its player are, the tick and the clock. Nothing new goes over the network.
- **Its state is in two fields:** the body's arrival tick (`hd.t`) and the rush's end. A rollback's snapshot copies every field, so it restores both. On the laggy line (p120), 129 and 140 rollbacks restored a body in the middle of its ease, and both PCs still agreed at every checkpoint.
- **Encounter's rounding fault** (a body that never quite arrived) comes from the same sums on the same clock, so it would have happened alike on both PCs: a hang, not a parting. This is by reading; it's fixed in their park either way.
- **Two copies that differ in it** (one at 0, one at 8) refuse each other's Pile-On at the hello, on the "different game files" card, because `horde.json` is in a Pile-On's data hash. A one-on-one never reads it.
- **Tools' F5 arrival dial** writes the pack's refill speed, which the ease also reads to decide when to start slowing. In a network match the dial puts itself back to the file's own numbers (`render/core/dev_dials.gd`, by reading), so both PCs read the same.

## The patch

| Patch | sha1 | Lands with | What |
| :--- | :--- | :--- | :--- |
| `trial-entry-ease.patch` | `35db66eb294f` | **Encounter's entry-ease park and Tools' `entry_ease` row**, after both trial-far-flat-out patches | `entry_ease` in `PILE_ON_ONLY`. The Pile-On rows set it to the row's own value (`NetTrial.entryEase`: the data and the file's hash). The hello refuses a copy at 0. The negative control sets it to 0 on one PC mid-match. Each Pile-On run must show eased arrivals, and on p120 a rollback must restore one. It also lengthens the far flat out's control (below). Touches `net/tools/trial.gd`, `lan_check.gd`, `rollback_check.gd` and `docs/net/trial-setup.md`. |

**All of these must go in one push:** this patch, Encounter's entry-ease park and Tools' row.
- **Without Tools' row,** nothing turns the ease on: the Pile-On rows fail ("none of eased"), and the hello row has no value to set.
- **Without this patch,** Tools' row fails `trial-switches --check`.
- **Without Encounter's code,** `trial.gd` calls `DirHorde.entryEase()`, which doesn't exist yet.
- **Tools' row isn't parked yet.** I tested with a stand-in row, `entry_ease`, `play.entryEaseTicks` from 0 to 8. If Tools picks another id, the `PILE_ON_ONLY` entry must match it. The value isn't fixed in my code: the checks read it from the row.

**Apply order** on `04cfa6272`, checked:
1. Encounter's far-flat-out park (its three files).
2. Encounter's entry-ease park (its three files).
3. Tools' two rows.
4. `trial-far-flat-out.patch`, then `far-flat-out-rows.patch`, then this patch.

After these, `net/` is identical to the tested tree. Game Design's two data patches can go in or stay out: both were tested.

## A fix to my own far flat out control

The far flat out's negative control used to stop after the bots' first flight (520 frames). With the eased entrance on, the pack's arrivals come a few ticks later, and in that first flight no body got beyond 19 bh. The switch never acted, so the control couldn't make the PCs part, and the row failed. Nothing was wrong with the game. The control now runs both flights, as its own rows do: 1,100 frames. Here the three sets of rows took 129 s before and 135 s after, so it adds only a few seconds to CI's `lan_check --negative-control`. It then parted at tick 720 on main's data and at tick 300 on Orb's copy data. This patch carries that change; patch 2 itself is unchanged.

## Runs

These are scratch copies of `04cfa6272` with everything above. One Godot at a time, below normal priority, while other sessions' runs were on the PC too, so no time here is a measurement. There were 0 script errors in every run.

| Data | Run | Result |
| :--- | :--- | :--- |
| main's (the ease and the far flat out turned on by the trial) | Pile-On rows, far rows, control | **0 failed.** Pile-On, lan: 21 checkpoints matched, 360 ticks of an eased entrance. p120: 21 matched through 449 and 502 rollbacks, and 129 and 140 of them restored an eased entrance. A copy with the ease at 0 is refused at the hello ("files"). Ease at 0 on one PC from frame 60: parted, found at tick 60. Far rows: 18 and 17 matched, with 390 and 900 ticks beyond 19 bh. |
| main's | `rollback_check --setup=pileon` (seed 2, 1,200 ticks, lan and p120) | **PASS,** 160 comparisons. 129 and 133 rollbacks restored an eased entrance. |
| Orb's copy (with Game Design's two changes) | Pile-On rows, far rows, control | **0 failed.** The same checks: 335 eased ticks on lan; on p120, 100 and 130 rollbacks restored one. The ease at 0 on one PC parted at tick 60, the far flat out off at tick 300. |
| Orb's copy | `rollback_check --setup=pileon` | **PASS,** 160 comparisons. 100 and 99 rollbacks restored an eased entrance. |
| main's, first cut (far control 520 frames) | Pile-On rows, far rows, control | 1 failed: the far flat out's control, as above. Every eased entrance row passed. |

`trial-switches --check`: 22 rows ok. `trial-switches-selftest`: 17 checks ok.

**Not run:** the whole `lan_check`, `lan_cards_check` and `desync_check`. No enet, discovery or address check on this PC. CI's `lan_check` covers the Pile-On rows and their control.
