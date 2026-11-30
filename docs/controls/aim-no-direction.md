# "No direction" for the beam's aim: what it would take (paper)

Controls, 2026-11-30, from the EP's note on Encounter's neutral-aim fix (`docs/director/pending/neutral-aim/`, "Not reached"). No code changed. Probe: `runs/4dd4ab9e/aim-let-go-early.txt` (main 4dd4ab9e with `neutral-aim.diff`).

## What actually goes wrong

Case: the shared keyboard (or a pad's strike button), a direction held with the strike key, the direction let go first.

| | Shown while held (the arm, `beam_aim`) | Where it throws |
|---|---|---|
| Up, let go 30 ticks before the strike key | up, then **swings to right** | up (correct) |
| Left, let go 1 or 30 ticks before | left, then **swings to right** | left (correct) |
| Down, let go 30 ticks before | down, then **swings to right** | down (correct) |

**The throw is already right**: the reader latches the last direction held (`strike_read.gd`, `_latched_aim`). Only the aim shown during the hold is wrong, because `strike_read.gd:161` writes 0 whenever the vector is zero, even with the strike key still down.

## Option A: keep the last aim while the key is down (recommended)

- **Change:** `sim/input/strike_read.gd:161`: write the sector when there is a vector, write 0 when the stick is up, and otherwise (down with no vector) leave the aim as it is. One line, Controls' file.
- **Who sees a difference:** only the strike-key forms. A pad's stick or the arrow keys with a zero vector are not "down", so they read 0 as today.
- **Nothing else:** no new value, no change to the intent word, replays, netcode or `PROTO`. Old replays play as before (they store the intent).
- **Golden: does not move.** No golden run goes through the strike reader: `golden_recipes.gd` builds no layout, its human inputs carry no second word, and the computer writes its intents itself.
- **To run:** `strike_read_test`, `beam_aim_test`, `strike_gate_test`, `stick_feel_test`, `push_stick_test`, plus one new row (the table above).
- **What it leaves:** a hold started with **no** direction and then pointed **exactly right** still reads as no direction under Encounter's rule (it goes at him). It needs the rival on the left and a deliberate shot away from him.

## Option B: send "no direction" as its own value

The aim's 5 bits are all used (32 sectors), so it needs a new bit in the second word, for example bit 27, "no direction" (set means none, so every old record keeps today's meaning).

| What | Where | Owner |
|---|---|---|
| The field, clear, copy, `pack2`, `unpack2`, `BITS2` 27 to 28 | `sim/input/intent.gd` | Controls |
| Set it and carry it | `strike_read.gd`, `layout.gd` | Controls |
| Read it in place of the "rsDir 0 and rsAim 0" rule | `sim/director/beam_aim.gd` | Encounter |
| A prediction keeps it while held | `net/session.gd` `WORD_HELD` | Netcode |
| A new protocol number (7 is taken by trial-setup, so 8 or fold in) | `net/handshake.gd` | Netcode |
| The word's own checks | `net/tools/word_check.gd`, `sim/input/test/strike_hub_test.gd`, `dodge_held_test.gd` | Netcode, Controls |

- **Golden: does not move**, as long as the computer never sets the bit. The state hash includes the whole word, but the bit is 0 in every golden run.
- **Replays:** old ones read unchanged; ones recorded after it can't be read by older builds.
- **Gain over A:** only the neutral-start-then-exactly-right case.

## Recommendation

**A.** It cures what a player can see, costs one line and moves nothing. Take B only if another reason to widen the word comes along.
