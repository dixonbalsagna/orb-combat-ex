# The charge players (Game Design, 2026-12-13 §1)

Written 2026-12-13, **not yet run**: no Godot until Orb has finished playing. Scripts: [`qa/godot/charge_players.gd`](../../qa/godot/charge_players.gd) (the players), [`qa/charge-read.js`](../../qa/charge-read.js) (runs every arm and makes the tables; its own sums pass `--self-test`).

## The arms

One pad against the computer that only charges: no guard, no dodge, no burst. It holds 50 ticks, lets go, rests 40 to 60.

| Place | What it does | What it reads |
| :--- | :--- | :--- |
| `plain` | Walks at the rival all the time | The cost line. On B this is the old charge-only pad |
| `room` | Begins only 4 to 12 bh away, stands still while holding | Spacing |
| `close` | Begins only inside 1 bh, stands still while holding | Spacing |

Each is run with B and with the right stick, at Easy and Medium, 60 matches an arm: 12 arms, 720 matches. Even seeds swap the fighters' slots. The same seeds go to every arm.

## Met a flight strike (rulings section 3)

A stick charge spent stopping a flight strike has its own line: landed, never stopped. For the stick the tables give how many a match, how many at the top stage, and their share of the player's damage. The last table flags what goes back to Game Design: the stick's player over 80% (Easy) or 55% (Medium) while B's is not, or more than a quarter of the counters at the top stage (counted over every stick arm).

- It is read from the sim's feed line, "COUNTERS THE FLIGHT STRIKE, with a charged stick strike": there is no cue for it.
- "Top stage" is the sim's own rule: the last stage of his count, or stage 3 where the stages are off.
- A charge that met one before full is left out of the "reach full" share.

## Releases his signature drops, and faults (rulings section 4)

- **Dropped by a signature:** a blow already let go, ended by the rival's signature starting, in a brawl or on its way in (`exchange.gd` 361). Shown as a share of released charges; over 1 in 50 goes back to Game Design.
- **Faults:** a lost charge whose cause is "let go" or "on the way" is listed apart, to flag. Neither can appear on stick-charge alone; they come with Encounter's cause patch.

## Choices I made

- **A gap** is body heights past striking distance, as the grab's reach is measured.
- **The stick is full** when the sim says so (`DirBeamMove.fullNow`), or at stage 2 where the stages are off.
- **Stopped** means lost before the let-go. A cause is, in order: a grab in the last second, a blow in the last 3 ticks, then the sim's own word.
- **A lost charge is seen from the sim's state,** not only from its cues: several ways of losing one send no cue (below).

## To run it

A throwaway tree of main with the stick-charge patches, put in Orb's full state and imported once:

    node tools/orb-state.mjs <tree>
    bash tools/godot-run.sh --path <tree> --import
    node qa/charge-read.js run --root=<tree> --out=<dir> --procs=2
    node qa/charge-read.js table <dir>

First a pilot of one match per hand, since the script has never been parsed by the engine.

## A gap in my two older readers

With `grab_charge` on, a charge carried out of a brawl can end with no wind-up end: a dodge or guard (B sends only `charge_drop`), "something took him" (no cue), a burst or an exchange of his own (no cue). `combat_core.gd` and `charge_trace.gd` then drop that charge or leave it open. **So the interrupted share of the 28 November batch may be low.** It does not affect these players' tables. To fix in the two readers after Encounter's grant has landed.
