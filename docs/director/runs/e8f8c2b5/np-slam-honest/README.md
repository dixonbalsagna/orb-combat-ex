# The slam is kept: a press that says "slam" slams (Pile-On juggle)

Encounter, 20 December, from Animation's juggle run: about 80 presses a match said "slam" (`horde_blow` "start", source "slam"), and only about 55 slams landed. On the rest the seat played a slam piece and nothing was spiked. Animation also found the picker's record (drawn at contact) could name a piece other than the one drawn at the press. Both are fixed here. Everything is behind slice B's switch (`juggle.enabled`, S.jugOn), off on main and in Orb's state, so with it off nothing changes.

## Why the slams went missing

A probe on seeded two-seat runs with the juggle on (T41's pad, four seeds, 60 s each) followed each press that said "slam" to its blow's contact. Of 399 such presses, 240 slammed, 120 whiffed, 26 were spoiled by a pack blow, 8 were replaced by the seat's next press and 1 became a catch. A lunge's wind-up and flight take typically 30 to 40 ticks from press to contact, about one whole arc of the body's flight. In that time the body landed, its window closed and it went down, or the partner slammed it first. Without a kept target, the blow could also go at whatever body was the seat's mark by contact.

## What it does (`sim/director/horde.gd`)

- **A press that says "slam" claims the slam.** It's judged at the press as before (`_slams`: B or the stick's down strike, or a body past its cap), and the claim is kept on the body (`T_JC`, `T_JCT`). Until the contact:
  - the body waits for its slam: hittable, with no ground window closing and no down, in the air or where it lies;
  - the other seat's blows on it are ordinary catches or hops, and none of them slams it;
  - its contact slams it (`_claimSlam`). A body that has landed is spiked where it lies: the core drives it down and it lands at once.
  - A pack blow that spoils the seat's blow lets the claim go, and the body goes on by the rules. If the seat's kept press is thrown at once at the same body and doesn't slam, it clears the old claim too. A 300-tick limit is a safety only, since the contact tick is fixed at the press.
- **A seat's blow does what its press said.** A press that didn't say "slam" catches at contact, never slams. That covers a press at a standing body the partner broke meanwhile, and a press made just before the cap. The cap's clock is read at the blow's contact tick, so a blow that lands past it says "slam" at its press. If the partner's catches reach the cap's count between a press and its contact, the blow hits and sends nowhere: past its cap the body falls (GD's rule), and the next press says "slam".
- **A blow pressed at a broken body keeps that body** (`T_JB`), as a kept target's blow does. Its piece and its claim were drawn for that body.
- **The piece is drawn once, at the press** (`_pressJug`). It comes from the pool the press decided (air, ground, slam or slam down), and the picker's record (Combat's never one of the last two) takes it then. The contact draws nothing, unless a shot or a blow pressed at a standing body arrives with none.
- **`DirHorde.pressPiece(S, A)`** returns that piece's id from the press until the contact ("" for a blow at a body that isn't broken). `DirHorde.willSlam(S, A)` is now true exactly when the seat's press claimed a slam, so it says only what will happen.

## For Animation (through the EP)

Play the piece `DirHorde.pressPiece(S, A)` names at the press (the `horde_blow` "start" tick), instead of drawing one. It's the record's, so the never-the-last-two rule holds on screen too. `willSlam` and the cue's "slam" source now always end in that seat's slam, or in a spoiling pack blow, which is the seat's visible flinch.

## The patch

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `np-slam-honest.patch` | `sim/director/horde.gd`; `sim/director/tools/horde_check.gd` (T43) | Encounter's |

No data or schema change. New body and seat slots (`T_JC`, `T_JCT`, `T_PP`, `T_JB`; `T_JN` 54) are written only with the juggle on.

## The rows

- **T43, two seeded two-seat runs with the juggle on** (T41's pad): every press that said "slam" ended in that seat's slam or a spoiling pack blow, or was still open when the run ended. No slam came from a press that said otherwise. Every piece read at a press is the picker's record for that seat and body.
  - Main's data, seed 5: 63 presses said slam; 57 slammed, 6 spoiled; 209 pieces read, all the record's. Seed 9: 68; 64 slammed, 3 spoiled, 1 open at the end; 203 pieces, all the record's.
  - Orb's state, seed 5: 62 presses said slam; 59 slammed, 3 spoiled; 167 pieces, all the record's. Seed 9: 67; 59 slammed, 7 spoiled, 1 open at the end; 174 pieces, all the record's.
  - A first cut failed both in Orb's state: a seat's kept press, thrown at once after its slam's blow was spoiled, inherited the old claim (9 slams no press said), and partner catches carried bodies past the cap (T41). Both are fixed above.
- The probe again on the four seeds: 253 presses said slam, 236 slammed, 16 spoiled and 1 was open at the end.
- T39 to T41 still pass in both states, with no broken body past its cap.

## Gates

On f0c230c2f with the patch (it applies unchanged on e8f8c2b51):
- `git apply`: clean. 0 CR bytes. No leaked paths.
- **The juggle off changes nothing.** 12 AI matches: a duel on the default world (with no key and with `"walls": false`), gen 2 and field planet 7; Pile-On on the default world and on field planet 7; seeds 4 and 12345; 3,600 ticks each. Every gameplay hash at 1,200, 2,400 and 3,600 ticks matches clean main, line for line, on main's data and in Orb's state, with no script errors.
- horde_check `--only=t39,t40,t41,t43`: 14 checks, 0 failed on main's data; 15, 0 failed in Orb's state (`--trial`).
- The full horde_check: 434 checks, 0 failed on main's data; 436, 0 failed in Orb's state.
- The data job: 43 steps, 0 failed.
