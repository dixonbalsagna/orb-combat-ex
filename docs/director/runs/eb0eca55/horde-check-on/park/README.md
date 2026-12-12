# horde-check-on: horde_check passes with the switches off and on

Encounter, 2026-12-12, for the EP. `horde_check` failed 19 of its 281 rows on Orb's next build's data. No row showed a fault in the game: each took its "off" side from the data, or looked where the body used to be. With this patch each row sets the switches it is about.

One file, `sim/director/tools/horde_check.gd`: a check, so no game code and no data change. Cut on `eb0eca552`, no grant needed. **Landed in `193f6d161`.**

## Result

| State of the data | Before | After |
|---|---|---|
| Main | 282 of 282 | 283 of 283 (577 s) |
| Flight, roof and pack landing on | 265 of 281 | 283 of 283 (644 s) |
| **Orb's build** (20 trial rows and `--lan`'s three), run with `--trial` | **262 of 281** | **284 of 284** (745 s) |
| T16 with the old gap, 113, and the three on | 1 row failed | 45 of 45 |

0 script errors. The times are with three runs at once on Orb's PC.

## The rows

(a) the row takes "off" from the data; (b) stale staging. (c), a fault a player could meet: none.

| Row | Class | Now |
|---|---|---|
| T1: the data's switch is off | a | off on main; on with `--trial` |
| T1: switch off, no horde state | a | the setup says `"horde": false`. A new row checks that a setup saying nothing follows the data |
| T1: the file in the data hash | a | the same, and the silent setup's hash follows the data |
| T1: five slots | a | both are asked for: 5 with flight off, 9 with it on |
| Reading 4, reading 15: five slots | a | 5 or 9, as the data's flight switch says |
| T8a, two rows | b | the streak flies level, with no ground in its way, to 0.96 of the punch's reach when the wind-up ends |
| T15: never reaches the target's block; a press sizes it | a | roof off for the first; both sizes asked for, roof off (4) and on (14) |
| T16 state | a | all four sizes: hold off and on, roof off and on |
| T16 runs (at 113 only) | b | the gap is taken as the leash read it, before the hold's first step on the same tick: 2,252 against 2,250, where the row read 2,242 |
| T18 offer, ration, fight | b | the sent body is found wherever its fall left it |
| T20 counting, off, seeded | a | the "off" side says `"hordeFlight": false` |
| T21 staged, two rows | b | as T18; the second must also have found a launch to read |

Two rows passed without testing anything, and now they do:
- **T18 force** was skipped when no offer was found. It now fails.
- **T15's one-on-one** was a Pile-On run in Orb's state, because its setup didn't say otherwise. It now says so and checks it.

**Sections no longer leak.** Each one starts from the data's own switches. Before, T18 left the roof off for T19, T20, T22 and T23.

## The punch is shorter in Orb's build

In Pile-On a punch flies 1,333 units (17.8 body heights) on main and **1,167 (15.6)** in Orb's build. The trial row that does it is **`grab_charge`** (grab and charges).

- **Why:** the row sets the lunge's speed to 2,600 units a second where main has 4,000 (`bands.lunge.speed` in `interrupts.json`). Pile-On uses the faster of that and flat-out flight, which is 3,500. A lunge lasts at most 20 ticks, so 3,500 gives 1,167 and 4,000 gives 1,333.
- **A close punch also lands later.** The row raises the shortest lunge from 3 ticks to 8. At an enemy 2 body heights away, a light punch lands 14 ticks after the press, not 9 (0.23 s, not 0.15).
- **Proof:** T8 with only that row flipped. Turned on over main's data it gives Orb's numbers; turned off in Orb's state it gives main's.
- **On purpose or not:** Game Design chose 2,600 and 8 for the one-on-one (C1 in [grab-and-charges.md](../../../../../design/grab-and-charges.md)). That page doesn't mention Pile-On, which reads the same two values.
- **QA's newest Pile-On read had the row on** ([its switches](../../../../../qa/runs/e3e708949/pileon-newest/switches-flight-on.txt)), so its numbers are for the shorter punch.

## Can the rows still fail?

Yes. I put each row's fault back in the game's code, in scratch copies ([faults.py](../faults.py)), and every row in the table failed, in Orb's state. The row for the data's switch fails when `--trial` is used on main's data, or left out on Orb's. Every run is in [gates.txt](../gates.txt).

## For Tools: the CI job

Every push, as its own job:
1. Import the project as the other jobs do.
2. Put the checkout in Orb's state: `node docs/director/runs/eb0eca55/horde-check-on/park/set-trial-state.mjs . .` Move it into `tools/` first, or use your own. It reads the two lists the build uses (`trial-switches.json`, `LAN_ROWS`) and reads every key back; on `50c46fcdc` it gave exactly the data the runs above used. Never run it on a tree you keep.
3. `node tools/gate.mjs -- "$GODOT" --headless --path . --script res://sim/director/tools/horde_check.gd -- --trial`

Leave out `--verdict`, as main's step does: it can't read this check's last line. The check's own exit code fails the job.

- **`--trial` guards the job.** It fails unless every key in the trial list, and Pile-On, is on in the data. So the job can't pass on main's data by mistake, and a row added to or taken off the list needs no edit here.
- **Time:** Orb's state takes 1.3 times as long as main's. `horde_check` has taken 10 to 16 minutes on CI, so allow 13 to 21 plus the import.
- **If that is too long,** `--only=t14,t16,...` runs the named sections alone, so it can be split. A wrong name fails.

## What this doesn't cover

`horde_check` only. Simulation's rows landed in `a7f202259`; the World, Camera, Audio and Animation rows in their [table](../../../../../sim/runs/a959d9817/switches-on/README.md) are their own.
