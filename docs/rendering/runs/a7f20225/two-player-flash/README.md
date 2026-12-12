# Why a two-player Pile-On fails the flash check (Rendering, 2026-12-12)

EP brief: the two-player brawl reads 4.5 flashes a second on main (our gate is 2.5, the limit 3). Is it the camera moving past pale houses, or something that really flickers?

**It is the camera, and nothing flickers.** Hold the camera still in the same fight and the reading is 1. Draw the scenery alone with the camera moving and it is 4.5 again.

## Setup

- Main at `a7f202259`, all 20 trial rows on (Orb's next build's state), Orb's look (no building debris from VFX), Reduce flashing on.
- Two scripted players, seed 1, planet 7's start town, 1,500 ticks at 1280 by 720, unless a row says otherwise.
- One capture at a time through Tools' launcher, below normal. The variants are page words in a scratch copy; nothing here is in the game. The base taken again with the words built in reads the same 4.5.
- Main has since changed the Pile-On fight (Encounter's flurry fix), so today's fight differs in its details.

## 1. The motion tool

`analyse-frames.js --set-aside`, ticks 1060 to 1400: it sets aside **0%** and still reads 4.5. Why the changed pixels count: layers moving against each other 46%, the movement reversing 27%, no match 22%, too large a step 5%.

So this isn't the smooth one-way drift Legal's rule describes. The tool doesn't say what causes a reading. The tests below do.

## 2. The cause

| What is drawn | Reading | Counted changes | |
| :--- | ---: | ---: | :--- |
| The game as it is | **4.5** | 56 | FAIL |
| The same fight, the camera held still from ticks 110, 610 and 1110 | **1** | 4 | pass |
| The same camera, scenery only (no fighters, effects, interface or opened houses) | **4.5** | 56 | FAIL |
| The camera's panning only, the zoom held | **3.5** | | FAIL |
| The camera's zoom only, the place held | **1** | | pass |

**Where.** Three stretches are over our gate: ticks 179 to 257, 678 to 731 and 1180 to 1290 (the worst). They hold 28 counted changes.

| Worst stretch, 14 changes | |
| :--- | :--- |
| In the picture | All 14 centre in the lower half, on the front rows of houses round the fight; three of them at the right edge (my own measure: the analyser-sized window that holds the most change) |
| What changes | House outlines: pale walls against dark roofs, windows and ground, one counted change every 3 to 23 ticks, light then dark by turns |

**Camera against real changes: 28 to 0.** With the camera held, none of the 28 remains as an alternation. Two single brightenings are left inside the stretches (693 and 1211), with no darkening after them. They are fighters' dark outlines moving off pale ground.

## 3. Is it this place?

| Fight | Where it happens | Reading | |
| :--- | :--- | ---: | :--- |
| Planet 7, seed 1 | Among pale houses, night | **4.5** | FAIL |
| Planet 7, seed 1, noon sky | The same | **3.5** | FAIL |
| Planet 7, seed 2 | The same town, another fight | **4** | FAIL |
| Planet 3 | Between pale towers | **4** | FAIL |
| Planet 12 | Mostly open sky | **2** | pass |
| Planet 12, noon sky | Mostly open sky | **2** | pass |
| Planet 13 | A hillside with few houses | **2** | pass |

It is general to fights down among pale buildings, not one town or only night. One fight on each planet, so the place and the fight aren't separated.

At the two standard sizes the base scene reads **3.5** (960 by 540) and **5** (1024 by 768).

## 4. The calm camera

| Camera | Reading | |
| :--- | ---: | :--- |
| One player, same town, calm camera on (as in Orb's next build) | **2** | pass |
| One player, the same fight, calm camera off | **3** | over our gate |
| Two players, main (the calm camera stays off with two) | **4.5**, and **5** at 1024 by 768 | FAIL |
| Two players, the same fight, the calm camera forced on in scratch | **2**, and **2** at 1024 by 768 | pass |

The calm camera doesn't act with two players: `SplitRig._poc_on` asks for exactly one (`docs/camera/pile-on-camera.md`, fix 2).

## Proposal: the fix

**Camera's fix 2, calming two players, with this reading as one of its pass lines:** at most 2.5 in this scene at both standard sizes.

- **Not by lifting the one-player limit.** The last row is a probe. Camera tried two players once and found the picture worse: five times the jerk, a player off the picture for about 10 ticks a run, and the split flipping 9 times a minute against 2.
- **Look cost:** none to the world. The camera follows less eagerly, so more of the pack can be off screen at times. Camera would show that in its own pair.
- **Not by dimming houses or ground.** Noon's lower contrast still fails. My earlier calmer windows and calmer ground helped some scenes and not others, and both change the default look.

## Proposal: the gate (for QA; nothing changed here)

1. **Leave the reading and the limits alone.** Legal ruled that scenery sweeping past isn't exempt (RL-373), and the set-aside takes nothing off here. This is a fail, with a known cause.
2. **Read a Pile-On.** No clip in `tools/flash/sources.json` or the nightly plays one. Add two players and one player in a town. The staging would go in `render/tools/flash_capture.gd`, which is mine.
3. **Name the cause of a fail.** When a clip fails, take it again with the camera held. If that passes, record "camera" and send it to Camera. If it still fails, something really flickers, and that goes first. It names an owner and never turns a fail into a pass.

This joins a known kind. In Tools' table, 63 of 67 over-limit stretches in one-on-one clips are camera-driven (`docs/tools/g4-plan.md`, cause F).

## Village ground (a look question for Orb, later)

1. **What it looks like now:** every village stands on the same grey street ground as a city (`#6c7079`), on 9 to 16% of the way round each planet; its own colour, an olive green (`#7c8e4b`), shows only on scraps baked before a match's first tick.
2. **What putting it right would change:** that ground would turn from grey to green under and round the houses, with cities unchanged. It is one lookup in `tile_field.gd` (the place's name from the plan), but a visible change to the default look, so it needs Orb's yes, a side-by-side and both flash modes.

## Limits

Headless Chrome's drawing, scripted players, our own analyser (not a recognised one), and mostly one size of three. Stills are git-ignored because they show fighters: `docs/rendering/img/two-player-flash/`.
