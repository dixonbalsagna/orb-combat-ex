# Pile-On's checks with Orb's NP switches on (the trial-row fixes)

Encounter, 20 December. Tools' trial rows (`docs/tools/pending/np-trial-rows/`) turn on Game Design's six 12-20 switches in Orb's state: toughByWave, juggle, knock, charge, beams and energyOnFall. With them on, the full `horde_check --trial` failed 31 of 449 checks. This park makes it green. Most of the failures were rows written before NP that assumed the switches off. Five were real interactions between the juggle and the kept target and its hold. Those are fixed in the code, behind the juggle, so with it off nothing changes.

## The code (`sim/director/horde.gd`, all behind the juggle: a broken body exists only with it on)

- **A carried body keeps its seats' references** (`_carryRefs`). When a broken body is carried into a flight slot, `SimHorde._swap` moves the marks, the shots and the events, but not the director's own per-seat slots: the hold's target, the blow's body (the kept target's and the juggle press's) and the kept flick. These now follow the body. Before this, a hold read the carry as its target changing and stopped short.
- **A broken body stays the target until it's down.** Between its hit windows a juggled body reads as gone (`_gone`). Several places then dropped it as if it had fallen. Now:
  - the per-tick check (`_hold`) keeps it, and its down's fall moves the target on;
  - a press's order (`_choose`, and the view's `wouldPick`) keeps it (`_keptBroken`): a press in reach goes at it, and only whiffs in the brief gap before it's hittable again;
  - a kept press after a blow steps on only from a body really going down (`_downward`: away, sent, or being slammed);
  - the hold's leash rule treats it as standing: the leash lets it go and the hold carries on with nobody, rather than ending as "fell";
  - the hold's take skips a juggled body past the leash (it would be let go at once) and turns to the nearest in the fight.

## The check (`sim/director/tools/horde_check.gd`)

- **Sections written before NP run with NP's switches off, and say so** (`PRE_NP`, `_npOff`). That's T1 to T35 except T14 and T16, plus T36 (falls) and auto-target's T47. The six are turned off in the data, where Orb's state has them, as well as by the forces. The section loop sets them, not `_own()`, since several sections call `_own()` mid-way to reset their own settings. Those rows test other features. Main's data has the switches off anyway, so nothing changes there.
- **T14 and T16's invariants run with the state's switches** ("no target change unexplained", "no hold that goes nowhere"):
  - a body carried into a flight slot as it broke is the same target (`_carried`);
  - a charge's release is a press, and a held stick strike's release points (`_released`);
  - a press from a juggled target between windows is a press from nobody (`_between`);
  - a slammed body is out (`_outOf`);
  - a hold's take that skips a juggled body past the leash is the hold's own (`_pastLeashBroken`).
- **T16's block-size rows** run with NP off: they measure the blocks written before NP's slots.
- **T45** counts "over the ceiling" by the game's own exact line (`DirHorde._overCeiling`), not half a unit under it.

## Why the trial check is slower, and the CI split

A one-minute Pile-On match, computer against computer, on a busy machine, so the times are indicative and the comparisons are what counts:

| | Fighters | µs a tick |
| :--- | ---: | ---: |
| NP's switches off | 9 | 1,834 and 1,759 |
| NP's six on | 13 | 2,310 and 2,268 (+26% and +29%) |
| NP's six on, the juggle's flight slots cut to fall flight's 2 a seat | 9 | 1,916 and 2,062 (+4% and +17%) |

Two runs, each in one process. Most of the slowdown is the bodies: the juggle's 4 flight slots a seat (13 fighters, not 9) cost about a quarter more a tick, even while parked. The NP paths themselves cost 4 to 17%: the machine was busy, so take the range. That holds for Orb's frame rate in Pile-On too, so it's Performance's to weigh. The computer broke no bodies in that minute, so the juggle's own paths aren't in these numbers.

CI's Orb-state horde halves have a 45-minute limit. With the six on, the check runs in three parts, each well under it: T1 to T13 (about 9 minutes), T14 to T22 (about 15), and T23 to T47 (about 23).

## A finding for Game Design and Combat

The flurry's hard row (T23: no light counts half past 12 ticks between presses) broke once in a seeded masher run with the juggle on: 1 half past 12 ticks, in 211 lights. T23 tests the flurry with NP's switches off, so the row stays green. The interaction is worth a look, though: with the juggle on, presses at a kept broken body can whiff, and that may be where a half-count's timing slips.

## The patch

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `np-trial-fixes.patch` | `sim/director/horde.gd`; `sim/director/tools/horde_check.gd` | Encounter's |

It applies on today's main (1d3a2bba7). Tools' trial rows (with their batch 2) land with it or after.

## Gates

On 1d3a2bba7 (today's main, with auto-target off landed) with the patch:
- `git apply`: clean. 0 CR bytes. No leaked paths.
- **Juggle off, nothing changes.** 12 AI matches: a duel on the default world (with no key and with `"walls": false`), gen 2 and field planet 7; Pile-On on the default world and on field planet 7; seeds 4 and 12345; 3,600 ticks each. Every gameplay hash at 1,200, 2,400 and 3,600 ticks matches clean 1d3a2bba7, line for line, on main's data and in Orb's state as it is today (the six off), with no script errors.
- **The full horde_check, main's data:** 452 checks, 0 failed (1,724 s).
- **The full horde_check in Orb's state with the six on** (Tools' six rows as data on main's trial list), in three parts:
  - T1 to T13: 176 checks, 0 failed, 559 s;
  - T14 to T22: 95 checks, 0 failed, 871 s;
  - T23 to T47: 185 checks, 0 failed, 1,393 s.
  - So 456 checks, 0 failed, each part well under CI's 45-minute limit. One run of the whole check passed 3,000 s.
- The data job: 44 steps, 0 failed.

Before: 449 checks, 31 failed (with the six on, no fixes).
