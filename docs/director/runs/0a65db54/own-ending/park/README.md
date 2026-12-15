# Ready for main: your own full-charge blow can end the match

Encounter, 2026-12-15. Run in full on main 4042bd841 with charge-chase, computer-sees and hold-is-a-charge under it, on main's data and in Orb's state. Every check passes: [the record](../../runs/4042bd84/own-ending/runs.md).

Game Design's spec: [finisher-choice.md](../../../design/finisher-choice.md), its smallest first version. Behind `interrupts.json` `ownEnding.enabled`, off on main.

## Landing it

1. [charge-chase](../charge-chase/), [computer-sees](../computer-sees/), [hold-is-a-charge](../hold-is-a-charge/), then this. All four apply in that order on 271c6f60e, and the result is file for file the copy the checks ran on.
2. **One commit:** `own-ending.patch` (my code, check and the `ownEnding` data), `grant-tools.patch` (Tools' schema and bad-data cases), `grant-netcode.patch` (Netcode's line) and `grant-simulation.patch` (Simulation's line). `net/tools/trial.gd` calls `DirExchange.setOwnForce` and `sim/core/sim.gd` calls `DirExchange.koSlow`, so neither compiles without my code.
3. **`grant-tools-trial-row.patch` is apart, as the EP asked.** It's the one row in `tools/trial-switches.json` that puts own-ending in a two-PC copy and in Orb's state. Hold it back and nothing else changes: my check turns the switch on itself, and Netcode's line is only read when the row is there. Land it when the EP decides; the runs below had it in.

## What you press and what happens

Your rival is nearly beaten, and you've opened them up.

| You land | What happens |
| :--- | :--- |
| **B held to full, or the right stick held to its top stage** | No finishing move. Your blow lands, they fly the way you sent them, and it's the knockout. Or they hold on, and you have to open them again |
| Anything else | Your finishing move, as now |

- **They hold on up to 35 times in 100.** Nothing raises it. What lowers it is what lowers it for a finisher: a match past 6 minutes, a Rally they've used, your flow, and running away. Past the time cap nobody holds on.
- **Two against two is covered.** The blow puts that fighter out, and the match goes on until their partner is out too. Pile-On has no brink, so it isn't in it.
- **Only a person's blow does this.** The computer always uses its finisher, so computer matches and the golden don't move.

## What changed since the first version

Only the check. The game code is as it was.

- **The opening.** The check opened the rival by a flag, and the first blow's wounds closed it again. It now breaks one of the regions the wounds read, as a fight does.
- **The save row in Orb's state.** It ran its tries in a copy of the state, and a copy shares the buildings with the live one, so a restore into it never put a building's damage back. It now restores the live state between tries, as a session does. Restoring a live session was always clean; this was the check, not the game.
- **The network row.** On one seed the computer rival leaned out of reach and the blow met nothing. The row now plays up to 8 seeds for 4 that land, and counts the misses (both PCs agree on those too).

## How it's built

- `DirBrawl._send` is the one function both full charges go through. It marks them, and `DirExchange.decisive` answers "this is the ending" where it would have started the finisher.
- The draw and the K.O. wait until the brawl has closed, because a K.O. also ends the exchange the blow is still being worked through in.
- The finisher's contest and this one share the code for the chance, the draw and "holds on". It moved into two small functions, with the sums in the same order.

## The cue

**`own_ending`,** whose actor is the fighter who threw the blow. It's only sent with the switch on.

| Text | When | For |
| :--- | :--- | :--- |
| `open` | Right after `brink_open`, when the fighter who did the opening is a person | UI: the card's longer line |
| `ko` | The blow was the knockout. The `ko` event follows on the same tick, and the body is already flying | Camera, Audio |
| `held` | They hold on. `finisher_contest` is sent just before it, as for a finisher | UI, Audio |

**Don't time anything from this cue.** It's an event, and an event can be dropped when a tick is run again.

## What the state says

**`DirExchange.ownKo(S, f)`** is true while `f` lies knocked out by their rival's own blow, and false for everyone else. UI's match-over card and Camera's flight read this.

- **It turns true** on the same tick as the K.O.
- **It turns false** when that K.O. goes: a late press takes it back, the last two standing in two against two are paired to fight on, or a new match starts.
- **In two against two,** a fighter who is out never comes back. It's the last two standing who are paired, and from then on it's true of nobody until the next K.O.
- `f` can be in either fight; it finds them.
- **It only reads.** UI and Camera ask it on one PC, so it never grows the list, draws a number or changes which fight is held. The mark is written only once the K.O. has taken.
- **The pairing clears one fight's K.O. only, the first fight's.** The other fighter who was out still has theirs. `ownKo` is false for them anyway, because both in that fight are out by then. The rows play it both ways.
- **It's one number at the end of the director's own list for each fighter,** `f.act.dirI`, which is already hashed, saved and restored. Nothing else in `sim/core` changes.
- **It's only written by an own ending.** With the switch off the list doesn't grow, so no hash moves.
- The Pile-On keeps its own numbers at the same place. It has no brink, so the two never meet, and `ownKo` says no in a Pile-On.

There's no `finisher_start` on this path, so anything that waits for it stays quiet: the banner, the freeze and the zoom, as the spec asks.

## The slow motion

Game Design's ruling ([finisher-choice.md](../../../design/finisher-choice.md), "How the K.O. plays"): an own ending's K.O. slows the fight for **0.6 s of fight time**, about 1.7 s on screen, at the same third of full speed. Every other K.O. keeps its 2.2.

- **The number** is `ownEnding.koSlowSec` in `interrupts.json`. The schema takes 0 to 2.2.
- **`DirExchange.koSlow(S)`** picks between the two, by asking `ownKo`. With the switch off it always says 2.2.
- **Simulation's line** (`grant-simulation.patch`): `sim/core/sim.gd` asks it where 2.2 was written in. It's asked for each fight on its own, so in two against two the partner's fight never slows.
- **Four things run on the K.O.'s clock, so they come sooner after an own ending** (Simulation's finding, seconds on screen): the winner's pose at 1.9, the close-up's end at 2.9, the partner's picture at 2.9, and the pairing of the last two from 3.3.
- **Not in this version:** the camera's early turn to the winner, and the press that skips.

## Where the others are

- **Tools** (`grant-tools.patch`, `grant-tools-trial-row.patch`): yes. `validate.js` and the trial-switch checks pass.
- **Netcode** (`grant-netcode.patch`): yes, and they said they'd read it again once it was parked. Their two rows pass: a rival who guards or dodges just before the blow, and the winner leaving with the charge full, where both PCs start the computer's finisher.
- **UI:** the card and How to play words, clear with Legal (RL-400); the card fix landed in e765941c6. UI's `hud_check` passes with this in, on main's data and in Orb's state.
- **Camera:** the K.O. shot on a long flight. It reads `DirExchange.ownKo`, not the cue.
- **Simulation** (`grant-simulation.patch`): yes to the line and to the number in the list, final once they've read `koSlow`, `ownKo` and the writer here. That read is owed now.
- **QA:** `pending-tests.js` W2. Every K.O. follows a `finisher_start`, or with this on an `own_ending`.
