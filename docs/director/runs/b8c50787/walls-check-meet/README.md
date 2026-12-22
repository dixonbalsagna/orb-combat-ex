# The walls check, with bodies meeting buildings on

Encounter, 21 December, for the EP: with the walls and the projectile meeting both on in Orb's state, `sim/director/tools/walls_check.gd` failed nine rows (eleven with Simulation's meet-without-walls in). Are the rows out of date, or is the game wrong?

**Eight rows were out of date. One was a real fault, and it's fixed here.** Neither changes the next copy's play, where the solid walls are off.

| Row | What it said | Verdict |
| :--- | :--- | :--- |
| W7, the meeting after a dare | The two rush at each other over a building between them | **Real fault, walls and meeting both on.** The meeting took that rush for a send and read its straight way, not its arc over the roof. The fighter glanced off the face and came down at its foot. Fixed: a closing rush is never a send, so it arcs |
| W9, no flight reaching; W10, three rows; W11, the knock; W12; W13; W14 | A send stops a skin short of the face, cut when it's planned | **Out of date.** That's the rule with the meeting off. With it on, a send keeps its whole way and meets the face when it gets there |
| W11's two controls, walls off | The body goes into the building | **Out of date once Simulation's grant is in.** The meeting now works with the walls off, so the body meets the face there too |

**The rows now set the meeting themselves, both ways,** in every state, so the check no longer depends on the data's switch.

- With it off, they ask what they asked. Two got stricter: W9's tier 3 and W11's Pile-On send now fail if the send isn't cut (both passed on a send that ended past the face).
- With it on, nine new rows ask that the send keeps its whole way, meets that building, ends past the face only if it went through, and is never left inside.

## Runs

On main `03e87c3b4` with Simulation's three meet-without-walls patches. Logs are in my scratch folder, named here.

| Run | Result |
| :--- | :--- |
| Orb's state, meeting on in the data, before (`wko-w0`) | 11 failed |
| The same, after (`wko-w1`) | 0 failed of 48 |
| Main's data, after (`wk-w1`) | 0 failed of 48 |
| Fault put back: the meeting does nothing (`wko-w1x`, W9 to W14) | 8 of the 9 new rows fail, and nothing else. The ninth only asks that the send isn't cut |
| Simulation's `sim/core/tools/walls_check.gd` and `meet_check.gd` (`wk-core`, `wk-meet`) | 0 failed |

## To know

- **An ordinary knock now breaks a house.** A tier-1 knock's slide (926 units a second) and Pile-On's medium send both went through the start-town house they met. That's Combat's numbers doing what they say, but it's what players will see most.
- **With the solid walls on, a body stopped at a face steps back 15 units (0.2 bh) on the next tick,** because the walls keep a wider margin round a body than the meeting does. It isn't drawn inside the building. It can't happen in the next copy.

## Landing

- `walls-check-meet.patch` is all Encounter's: `sim/director/walls.gd` (one line) and `sim/director/tools/walls_check.gd`.
- It goes **on top of `docs/sim/pending/meet-without-walls/`**, in the same push.
- **Encounter says yes to `grant-encounter-sends.patch`.** I read every place in `sim/` that makes a rush. Every blow's send is marked, and no approach, zip, dodge or chase is. One thing is marked that isn't a blow's: the recoil flip, a fighter's own move, which is off everywhere.
