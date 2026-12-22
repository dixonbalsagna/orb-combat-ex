# Look gate: Encounter's B2, an answered beam waits (docs/director/pending/b2-answers/)

Rendering, 2026-12-21, on 8f7bffde2 with B2's four patches, in Orb's state, a duel. Judged against docs/ep/taste.md.

## Verdict: no, as parked

**It doesn't look like two beams meeting, or like a beam that stuck. The beam goes out, and then a clash lights up out of empty air.**

- **While the beam is still on the answerer it looks right.** It ends at their body and sprays, where main's goes straight through them. Pushed 4 ticks after the shot, that's nearly all you see.
- **Then the tail arrives and nothing is left to draw.** The waiting pieces sit on one spot, so the stream is 0 units long. A stage-1 beam pours for 20 ticks, so any later answer waits on a beam that has already left its shooter.
- **The clash then brings back a full beam from the shooter's hands,** though they stopped pouring long before.
- If the front had already gone past, the only lit beam is behind the answerer.

| Stage 1, B2 as parked | Pushed after the shot | Ticks with no beam in front of the answerer |
| :--- | ---: | ---: |
| Close, 10 bh | 4 | 0 |
| Close, 10 bh | 20 | 6 |
| Far, 40 bh | 45 | 8 |
| Down at the ground, 20 bh | 35 | 14 |
| Held and never let go, 20 bh | 6 | 21 |

After each of these, the clash's own beams take about 6 more ticks to come up.

## What fixes it

**Keep the shooter pouring while their beam is caught.** The beam then runs from hand to hand, presses on the answerer, and the clash starts at their hands on a beam that's still lit. I built it as a prototype and it reads as two beams meeting close, far and on the ground: **with this, my answer is yes.**

1. **The pour is held (Encounter, on Game Design's word).** A beam caught while it's pouring pours on until the answer fires or the wait runs out. `prototype.diff`, `beam_space.gd`.
2. **A longer stage-1 pour, 0.33 s to 0.55 s (Game Design's fallback).** It's needed as well. The catch now needs a beam that's still pouring, and 20 ticks is too short to react to.
3. **A caught beam is drawn in two (VFX):** what stops at the answerer, and what had already gone past. `beam_stream.gd`.
4. **The clash takes over beams that are already lit (mine).** `beam_view.gd`.

**What it costs in play, for Game Design:**

- The window becomes the pour: about 33 ticks after the shot at stage 1, by its rule; I haven't run Encounter's grid on it. As parked it's 50 to 64 in the air up to 50 bh. Main has 5 at 10 bh and 28 at 40 bh.
- The shooter pours longer when answered, about 20 ticks more at stage 1.
- Every stage-1 beam lasts 13 ticks longer, answered or not.
- I haven't read damage, balance or the clash rate. The prototype's cap on the wait is a stand-in.

**Tried and rejected:** keeping only the beam's end lit at the answerer's hands. It fixes the gap, but a loose bar of light hangs in front of them. That is the beam that stuck.

## Also found, on main today

**Whenever two beams meet, both go dark and take about 6 ticks to come back** (`b2-meeting-goes-dark.png`, top row). Part 4 fixes that too, and it stands without B2. It could be its own small park.

## Pictures

Rows: main, B2 as parked, the prototype. Columns count from the clash's start (on main, from the answer firing). The HUD is hidden.

- `b2-close.png` (10 bh, pushed 20 ticks after the shot in all three rows)
- `b2-far.png` (40 bh) and `b2-ground.png` (20 bh, down at 30 degrees). The prototype's push is earlier here, 28 and 25 ticks against 45 and 35, because it has to land while the beam pours.
- `b2-close-half-speed.gif`: the close case, moving
- `b2-meeting-goes-dark.png`: two beams meeting in the air, main above the prototype

## Flash, both modes

The analyser's worst figures in any second. The limit is 3. Taken through the hidden window at 960x540, tier low, every launcher proof held. A comparison only, not a G4 reading (frames kept).

| | Normal | Reduce flashing |
| :--- | ---: | ---: |
| Main (close, far, ground) | 1.0 | 0.5 |
| B2 as parked (close, far, ground) | 1.5 | 1.5 |
| The prototype (close, far, ground, meeting) | 1.0 | 1.0 |

Red flashes and the two-second count were 0 everywhere. "Held and never let go" was read in normal mode only: 1.5 as parked, 0.5 on the prototype.

## How it was made

A scratch-only scene in Tools' `flash_worst.gd`, which places the two fighters as Encounter's check does. **`prototype.diff` goes on top of B2 and is a picture-maker, not a park:** no gate has run on it, and it must not land as it is. Only stage 1 was looked at in pictures; by the numbers, a stage-3 beam at 10 bh answered 60 ticks after the shot goes dark for about 15 ticks as parked.
