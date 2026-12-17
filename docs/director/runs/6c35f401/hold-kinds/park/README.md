# A hold keeps the hold when you answer a taunt, meet a rival on the way back, fly in, or lunge beside your rival

Encounter, 2026-12-15. Game Design's [rulings of 13 December, section 7](../../../design/rulings-2026-12-13.md), its last part (15 December), on the EP's brief, and its addendum "A third kind" (17 December). QA's joint read on 77bd10806 ([its record](../../../qa/runs/77bd1080/charge-joint/README.md)) traced 43 holds that still went to a planned exchange. With `grabCharge` on (Orb's copy) only. Nothing changes on main.

## What changes

"Let go and it's quick, keep holding and it charges" now holds in four more places, for B and the right stick:

| | Let go before the line | Still held at the line |
| :--- | :--- | :--- |
| **Answering the rival's taunt** (1 of QA's 43) | The meeting starts as you let go. The answer counts from the push, so it stands even if the taunt has ended by then | You plant and charge where you stand. The challenge goes unanswered, and the rival keeps the taunt's credit, as when it's ignored |
| **Meeting the rival on the way back from a send** (24) | The push claims the meeting, and the rival keeps flying. Let go before they arrive: you meet in the middle of what's left of the gap, on the tick you let go. Let go after they land: you meet beside them, and they wait on landing for at most 4 ticks (B 2) | You charge where you stand, the meeting is off, and the rival comes in as if you'd never pressed, their first blow back with its 10-tick tell |
| **Flying in at a rival who's down** (10) | Let go before you arrive, the exchange starts on arrival, as now. Let go after arriving, it starts as you let go | You charge beside the rival, and the opening passes |
| **A lunge whose crouch ends beside the rival** (1, the stick at 2.5 bh) | The exchange starts as you let go | You plant and charge |

The line is 12 ticks for the stick and 10 for B. For the meeting on the way back it counts from the push: the rival was at least 8 ticks out then (`return.meetMinTicks`, judged at the push), so the wait on landing is short. A push under 8 ticks out still waits, as now. While the claim is pending, the rival doesn't start their first blow. For the flight in, it counts from the arrival, not from the push, so nobody is planted short of the rival mid-flight.

**QA's other 7 ("queued, still held") aren't holds that were spent.** In each one, an earlier press, already let go, ends its flight and starts its own exchange. The pad's next press of the same hand is down at that moment, waiting in the queue behind it. QA's reader credits that exchange to the new hold. No game change is needed. The reader needs to tie an exchange to the press that began it.

**QA's 25 "answering the challenge" were mostly the third kind.** 24 were a press meeting a rival on the way back from a send, which uses the taunt answer's meeting, its feed line and its cue; 1 was a true taunt answer. QA now counts the two apart.

**The "on the way" fault** (stick, walking in, seed 38): a stick charge let go early lunged on a snap, and the rival flew clear of it. A charge let go that a snap misses now ends as a miss, "out of reach" (or "dodged" when the rival slipped it), not as an unexplained loss.

## How it's built

- A press that began an approach is "still held" only if it's the same press: the stick's push not let go, or B down with no B pressed since. That keeps a new press from being read as the old one.
- **Taunt:** the answer waits where you stand, in the same wait a press beside the rival uses, and the taunt is kept open until it's decided.
- **On the way back:** at the push, a held press claims the meeting (`DirBands.returnHold`) and waits where you stand. The rival flies on, and on landing waits while the claim is pending (`_claimed`). On the release the meeting starts on that tick (`_metReturn`); at the line, you plant and charge, and the meeting is dropped.
- **Flight in:** at the arrival, a press still held waits there, with its line from the arrival.
- **Lunge:** at the crouch's end, if the rival is now within reach and the press is still held, it waits there on the press's clock.
- **Snap miss:** a released charge that a snap misses is ended as a miss before the approach drops.
- All of it is in `sim/director/` (bands, brawl, exchange, and the press log), behind `grabCharge`. No data, and no other owner's files.

## What fires later now (Orb's copy only)

With a press held into the rival's approach, the meeting starts on the release instead of the push, so everything the meeting sends goes out then too. The meeting is the taunt answer's, so the readers are the same:

| Output | Who keys on it in code today |
| :--- | :--- |
| `return_met` cue | Nobody in the game. Only QA's probe (`qa/godot/ret.gd`) counts it. VFX's multi-fight plan and Animation's combat-pieces note list it as Camera's and VFX's, but neither reads it yet, and Audio doesn't either |
| `challenge_answered` cue | Animation: it ends the held agency pose (`data/anim/agency.json` end_kinds, with a row in `anim_check`) |
| The two `rush` events | Animation (the rush pose), Camera (`split_rig`), Audio (`audio_cues`, `audio_carry`) |
| The feed line "ANSWERS THE CHALLENGE" | The debug feed |

Nothing changes for a quick press (let go before the line): it's the same meeting, a few ticks later. Held to the line, none of them fire, and the rival's own approach cues (`return`, the tell) play as if nothing had been pressed.

## The files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `hold-kinds.patch` | Encounter | `sim/director/bands.gd`, `brawl.gd`, `exchange.gd`, `alchemy.gd`, and `grab_charge_check`'s new rows (the third kind's: 30 ticks out let go at 6; 9 out let go at 9 and, for the stick, 11; 30 out held past the line, against a control with nothing pressed; 7 out; the switch off) |

## Results

Run with `hold-count` on top, as they land together: see [hold-count's checks](../hold-count/README.md#the-checks-over-both-parks).
- `grab_charge_check`: 0 failed in both states, the third kind's rows included. Held past the line, the rival's own exchange starts on the same tick as with nothing pressed (tick 29 for both hands).
- QA's spent-hold probe: the meetings with a rival on the way back go from 16 to 0. The fly-ins, the lunge and the true taunt answer stay at 0. The 16 left are the probe's queued case.
- All of it is behind `grabCharge`, which is off on main. The duel replays' hashes with both parks are the ones hold-count's README gives, unchanged by the third kind.
