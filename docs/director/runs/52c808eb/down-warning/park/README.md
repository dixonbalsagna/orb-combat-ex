# Pile-On's down warning: the stages in data, and two seconds of grace on the last legs

Encounter, 18 December. Game Design's rulings-2026-12-18.md section 8 (from the first-five-minutes walk, item 4).

## What changes

- **8.1, the stages in data, unchanged:** `data/fight/horde.json` `worn.half` 0.5 and `worn.quarter` 0.25, in place of `DirHorde._stage`'s fixed numbers. The cues are as before: `horde_worn` half and quarter, then `horde_last`, each once on the way down.
- **8.2, the grace:** `down.lastGraceTicks` 120, behind its own switch `down.lastGrace`, off on main.
  - For 120 ticks (2 s) from the tick a seat reaches its last legs (the body spent, or the core broken), no blow can put it down. A blow that lands then is an ordinary hit. After that the next unguarded blow puts it down, as before.
  - Each seat has its own grace. It starts the tick the seat is first seen on its last legs, or at a blow earlier in that tick, and clears once the seat is off them (a rest's refill, or getting up).
  - **It's kept** in one slot per seat (`DirHorde.T_GRACE`, the director's own block), written only with the switch on. Main's replays and hashes don't change.
  - Pile-On's data hash takes `horde.json` whole, so the new keys change it on main, as any edit to that file does. Duels don't read it.

## For UI: the read the plate should use

- **`DirHorde.stage(P)`** gives a Pile-On seat's stage now:
  - 0: over half;
  - 1: half or less;
  - 2: a quarter or less, which is WEARING DOWN;
  - 3: on its last legs, which is NEARLY BEATEN.
- Read it each frame for each seat. It writes nothing and sizes nothing (T35 checks that). The plate shows the stage the seat is in, so a refill or a partner getting up takes the word down with it, as section 8.1 asks.
- The cues `horde_worn` and `horde_last` say each stage once on the way down, so they can't take a word back down. The plate should read `stage`.
- **`DirHorde.graceLeft(S, P)`** gives the grace's ticks left (0 with it off, off the last legs, or spent), if UI ever wants it. It's also a read.

## Rows

- **T35 (8.1):**
  - 28% of the body is stage 1, and stage 2 with `worn.quarter` at 0.3. Half is stage 1, spent is stage 3.
  - The data reads 0.5 and 0.25.
  - `stage` and `graceLeft` size nothing.
- **T35 (8.2):** two seats standing in the pack's reach, each put on its last legs, seat 1 a second after seat 0.
  - Grace off: each goes down at its first unguarded blow on the last legs, 6 and 46 ticks after.
  - Grace on: each goes down only once its own grace is spent, 129 and 180 ticks after its own start. 3 blows per seat landed inside the grace as ordinary hits.
- **The line (8.3):** `horde_check --trial --downline=<seeds> [--levels=medium,hard] [--pad=hunter|slow]`.

## Section 8.3's line

Orb's state, 20 seeds (1 to 20) at Medium and at Hard, the grace off and on. The plate is read each tick, as UI's would be.

Two pads on seat 0:
- **The fighting pad** (`_hunter`): a press every 15 ticks, never a guard.
- **The slow pad:** the same with one press in four, so the body wears down. The fighting pad clears the pack before it wears.

| Pad, level | Grace | Downs a run | Under 2 s after NEARLY BEATEN (the closest) | Seats past a quarter that skipped WEARING DOWN | Last legs a run |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Fighting pad, Medium | off / on | 0 / 0 | none | 0 of 0 | 0 s |
| Fighting pad, Hard | off / on | 0 / 0 | none | 0 of 18 | 0 s |
| Slow pad, Medium | off / on | 0 / 0 | none | 0 of 20 | 0 s |
| **Slow pad, Hard** | **off** | 1.00 | **20 of 20** (14 ticks) | 0 of 20 | 0.6 s |
| **Slow pad, Hard** | **on** | 1.00 | **0 of 20** (121 ticks) | 0 of 20 | 2.5 s |

- **Judged: every down at least 2 s after its seat's NEARLY BEATEN first showed, with the grace on:** passes at both levels, for both pads.
- **Judged: every seat past a quarter showed WEARING DOWN before NEARLY BEATEN:** passes everywhere, grace off and on: no single blow took a seat from over a quarter to its last legs.
- **Without the grace,** every one of the 20 downs came less than a quarter of a second after NEARLY BEATEN showed, too soon to read the word and guard. With it, each comes once the two seconds are spent.
- **Downs a run don't fall.** The slow pad never guards, so the next blow after the grace still puts it down. What changes is the warning: the time on the last legs goes from 0.6 s to 2.5 s a run. A player who guards when the word shows gets that time to do it.
- One seat, so a down ends the run (1.00 a run). Each seat's own grace is T35's.

## Checks

On 87984f0a6 with this park (scratch trees; main's code is the same at 14f1264bc), main's state and Orb's state (`tools/orb-state.mjs`, the grace's row on). Two Godot jobs at most, below-normal priority.

| Check | Main's state (grace off) | Orb's state (grace on) |
| :--- | :--- | :--- |
| `horde_check`, the whole | 393 checks, 0 failed | 394, 2 failed: T15 and T16, below; after the fix, 0 |
| T15, T16, T23, T35 | 66, 0 failed | 67, 0 failed |
| Cross-process replays | main's hashes (Hard 0ab1a7d5f766bc8e, Easy 030aadec406b8a81, Medium 94504f7cc412c89e) | |
| `rollback_check --setup=trial` | 120 comparisons, 0 failures | 120, 0 |
| `desync_check --setup=trial` | 5 runs, 11 checkpoints matched | |
| `determinism.gd` | | passes |
| The line (above) | | all judged rows pass |
| CI's data job | 41 steps, 0 failed, on 14f1264bc with the grants and the trial rows | |

**T15 and T16** measure the block a seat's press sizes, feature by feature. With the grace on, the block is one slot longer (34). They already turned the shown list off while measuring, and they now turn the grace off too (`_showOff`).

## Files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `down-warning.patch` | Encounter | `sim/director/horde.gd` (the stages from data, `stage`, `graceLeft`, the grace and its slot); `sim/director/tools/horde_check.gd` (T35, `--downline`) |
| `grant-horde-data.patch` | `data/fight/horde.json`'s owner | `worn` {half 0.5, quarter 0.25} and its note; `down.lastGrace` false, `down.lastGraceTicks` 120, and the note |
| `grant-tools-schema.patch` | Tools | `tools/schemas/fight-horde.schema.json`: `worn`, and `down.lastGrace` and `lastGraceTicks` |
| `trial-row/grant-tools-down-grace.patch` | Tools | the `down_grace` row in `tools/trial-switches.json`, after `rear_third` |
| `trial-row/grant-netcode-down-grace.patch` | Netcode | `net/tools/trial.gd`: `down_grace` is Pile-On only, its switch (`DirHorde.setGraceForce`), and "down grace" in the trial line |

Everything applies on 14f1264bc (today's main), before or after [lens-medium](../lens-medium/) and [plain-fight](../plain-fight/). The trial rows of the tips, the lens, plain_fight and this park each go after `rear_third`, so whichever lands later needs a re-cut.
