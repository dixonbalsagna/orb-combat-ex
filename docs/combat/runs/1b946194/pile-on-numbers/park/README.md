# pile-on-numbers: Combat's numbers and pieces for Pile-On (Game Design rulings 2026-12-20)

Combat, 2026-12-20, on the EP's brief: every number in Game Design's `docs/design/rulings-2026-12-20.md` that's Combat's, the juggle and slam pieces, and the slam's look. **It matches the ruling as committed (b231f9908),** which took Combat's first read the same day. Where the ruling names a number, this park repeats it. Where it names none, or asks Combat for one, the number is Combat's and says so.

Encounter builds sections 1 to 5 in `horde.gd`, and Simulation does the flight, the hang, the bounce and the crater. Each switch is off on main.

## 1. The numbers (`pile-numbers.json`)

These are rows by `horde.json` path, for Encounter to lay in as it builds. Each row is marked `gd` (the ruling's) or `combat` (mine).
- **Units:** bh is body heights; speeds are units a second; angles are degrees of rise above level; ticks are 60 a second.
- **A share** (the planner's breaks only) is `power.json`'s, as today's heavy fall uses it.

| What | Number | Whose | Notes |
| :--- | :--- | :--- | :--- |
| Toughness, wave 1 | fodder 6, speedster 8, bruiser 12 (was 3, 4, 6) | GD | |
| Each wave after | +0.1 of wave 1's, up to ×2 (wave 11) | GD | fodder 6, 6.6, 7.2, 7.8, 8.4, 9 over waves 1 to 6 |
| Two players | the count ×1.5 (as today), toughness ×1.25 | GD | `twoPlayers.toughMul` |
| Bruiser's guard | from wave 3, a blow from in front counts ×0.5 | GD | heavy, charged (any level), beam, slam, side and behind go through whole; no guard while winding up |
| "From in front" | within 60° of its facing, either side | Combat | |
| The send (any blow on a body in the air; any break or catch) | light 1 bh at 900, 35°; medium 2 bh at 1,300, 35°; heavy 3 bh at 1,800, 25° | GD | the stick's quick strike sends as a medium. Bearing within 20° of the blow's line |
| The stick's up strike | the weight's send, at 60° | Combat | "sends up" |
| The stick's down strike | on an unbroken body in the air, 45° down; on a standing body, as toward (the weight's own rise) | Combat | never a flat slide (QA's row). On a juggled body it's the slam |
| A light that breaks a standing body | pops it 0.5 bh, at 70° (up and a little back) | GD, the angle Combat's | |
| A heavy break, or a charged one | the planner's launch (wall slam and ladder): heavy and level 1 at 0.5 (today's heavy fall), level 2 at 0.75, level 3 at 1.0 | GD, the shares Combat's | the juggle starts at its first catch. Level 2 is "further": the halving ladder has no step between 0.5 and 1, so it takes the middle |
| The juggle's window | 45 ticks after each send, re-armed by each hit | GD | |
| Each re-hit | the nth catch sends at its weight's send × 0.85^(n−1) | GD, the reading Combat's | the 6th catch at 0.44 |
| The hang | gravity ×0.6, never under a quarter of the send's pace | GD | |
| Rise after rise | a stick-up blow right after a stick-up send goes along the line, with no added rise | GD | s05 |
| The cap | 6 blows or 150 ticks (2.5 s) in the air, whichever comes first; then it falls along its arc, and a blow that catches it slams it | GD | |
| The cap, at the press | judged when the blow is pressed, so a slamming blow is drawn from a slam pool from its first frame | Combat | Animation's item 3 |
| The slam | B, or the stick's down strike, on a juggled body: 6 bh down at 2,000, the drive-down bury, a crater by tier. It's down | GD | straight down within 20°, turned toward the blow's side (Combat's) |
| The ground window | after a landing that wasn't a slam: 30 ticks, up to 3 blows, each bouncing it 0.5 bh into a fresh juggle; one window a body | GD | |
| A fresh juggle | its cap counts again from 0 | Combat | |
| A blow that doesn't break a standing body | knocks it 0.3 / 1 / 2 bh (light, medium, heavy) | GD | |
| The knock's line | face button 8°, stick up +45°, stick down −45°, toward level | Combat (Encounter's slice A angles, taken) | on the ground a downward line slides it the whole distance |
| Charge worth | quick stick 2.5, quick B 6; levels 6 / 9 / 12 | GD | |
| A charged catch | a charged stick blow on a juggled body sends as a heavy; a charged B there is the slam | Combat | |
| Beam | worth 2 × the stage (2 to 12), through a guard whole | GD | |
| A beam break | sent along the beam's line at the heavy's send (3 bh at 1,800), broken | Combat | |
| Energy for a knock-out | fodder 2, grunt 4 (as now), and a slam pays 2 more | GD | |
| The pack's gap | unchanged first (Medium 125 ticks) | Combat | **the lever** if QA's body loss at Medium alone leaves 20 to 45%: over 45%, Medium 144, then 165, then 190 (×1.15 a step); under 20%, Medium 109, then 95, then 82 (×0.87 a step). Easy and Hard keep their ratio to Medium. Toughness and the pack's blows stay |

**The ruling's own rebound numbers** (0.6 of the speed, slopes of 30° or more, two in a row, `ricochet.json`) and its backstop (180 s a wave) aren't repeated here.

## 2. The juggle and slam pieces (`pile-pieces.patch`, Combat's `data/combat/recipes.json`)

Four pools for each fighter, and four keys in the brawl map. **Encounter's picker draws from them when the blow is pressed:**
- `airJuggle` → `brawl.juggle.air`: a blow on a broken body in the air.
- `groundJuggle` → `brawl.juggle.ground`: a blow in the ground window.
- `slam` → `brawl.slam`: B on a juggled body, or a B catch after the cap.
- `slamDown` → `brawl.slam.down`: the stick's down strike, or any other blow that slams after the cap.

| Fighter | In the air | On the ground | B's slam | The down strike's slam |
| :--- | :--- | :--- | :--- | :--- |
| The Protagonist | palm heel, short elbow, back chop, knife-hand chop, spinning back kick | low kick, knee hook, sweep | **axe kick, `su_drive`** (Animation's), `su_blade_fall` | **`spike_heel`** (Animation's), axe kick |
| The Rival | straight fist, short elbow, spear fist, hook, knee hook, backfist | low kick, sweep, fist sweep | **`su_heel`** (Animation's), dropping elbow, `su_plate_arm` | **`spike_knee`** (Animation's), dropping elbow |
| The reference fighter | short elbow, palm heel, front kick | low kick, knee hook, sweep | axe kick, dropping elbow | dropping elbow, axe kick |

- **Animation's picks come first** in each slam pool: an uncharged B draws the axe kick, a charged one `su_drive` (Protagonist); `su_heel` (Rival). The second piece is there so a picker that never repeats one of its last two pieces always has another drop.
- **`spike_heel` and `spike_knee`** are Animation's, posed in waves protag13 and rival10: a heel and a knee driven straight down onto the chest. They get rows in the pieces table, as their manifest rows say.
- **Every other piece** is posed and already in its fighter's pools. None is Legal's `fist_drop`, `plate_hammer` or `palm_heave`.
- **The ground pool** is torso and limbs only, never a stomp and never a drop (RL-134, the creative rulebook's s09). The slams are drops onto the chest or an arm, never the head, never a stomp, and never a clasped two-hand overhead (s06).
- **The rules hold by construction** for any string the picker draws, if it never repeats one of its last two pieces. The build script checks each:
  - **s05:** no rising piece in an air or ground pool.
  - **s02:** across the two juggle pools, at most two pieces aim at one target, one at the gut, and one at a target a slam also hits.
  - **s01:** at most two pieces of one limb and path (the pieces table has no tip; the screen below adds it).
- **Screened** with the movegen generator's own sequence rules (`screen_pools.py`): every string of 3 and 4 blows the picker can draw from the air and ground pools, with a slam last or not, breaks none (Protagonist and Rival; the reference fighter has no movegen set, so the build's checks are its screen).

**Changed since the first cut:**
- The Rival's body ram became the backfist, and the Protagonist's hook kick the short elbow. Two chest blows then a chest slam made three to one target (s02).
- The reference fighter's stomp is out of its slam pools.
- The ground pool is new, for the ruling's ground window.

| Patch | File | Owner | sha1 | sha256 starts |
| :--- | :--- | :--- | :--- | :--- |
| `pile-pieces.patch` | `data/combat/recipes.json`: the four pools for each fighter, the four brawl-map keys, and the two spikes' rows in the pieces table | Combat | `1c9cb3a798fbfa4a656838bfdd56e44ace9814ea` | `755158c7d258` |
| `grant-tools-recipes-schema.patch` | `tools/schemas/combat-recipes.schema.json`: `airJuggle`, `groundJuggle`, `slam` and `slamDown` in the brawl map, which is closed. **Lands with the data** | Tools | `1c288a0d33c02540c7f17ab0a445b7dadc3a4413` | `023216abfa86` |
| `movegen-coverage.patch` | `docs/combat/pending/movegen/coverage.md`: the movegen build's own record, regenerated (`node tools/movegen/movegen.mjs`) with the four new pools among the hand-kept ones. **Lands with the data:** the data job's movegen test fails with the pools and the old record | Combat | `53e4e5c70e2740a30baf03c02360a28bfb824a26` | `5b08dc6ef2c8` |

All three apply to HEAD 2a1741938. **On a shallow clone of main (197cca33c) with all three:**
- **the CI data job:** all 41 node steps pass;
- **`validate --xref`:** 0 errors. Without the schema patch the four keys are refused, and without the spikes' rows the pools are;
- **the golden check passed** (every per-tick digest and checkpoint identical): nothing reads the new pools or rows until Encounter's code does.

## 3. The slam's look (for Animation, VFX, Audio and Camera, through the EP)

- **The striker:** a slam piece's drop, drawn up and brought down through the body: `spike_heel` or `spike_knee` for the down strike, B's drop otherwise. Each piece's own key set; no new pose.
- **The body:**
  - driven 6 bh down within 20° of straight down, belly up with its limbs streaming above (Animation's pose), turning with the blow's side and no faster than a launch's tumble;
  - it meets the ground on its back, never head first, and the drive-down bury holds it in the crater;
  - it lies where it fell, knocked out and never faded (Game Design §2).
- **The impact:**
  - World's crater by tier;
  - the dust ring and debris a landing of that size throws;
  - Audio's heavier cue (low and chunky, as Orb asked of the brawl);
  - a heavy's hit-stop.
  - No full-screen flash, no white frame and nothing over the fighters (ADR 0010, Reduce flashing on by default), and the impact counts in the flash register like any hit.
- **The juggle's hits:** each catch is the air piece's contact and a small burst of the blow's weight. The body tumbles along its new line at once and never hangs still (the quarter-pace floor).
- **Camera:** frames a juggle as it frames a launch (Game Design §6).

## For others (the EP routes it)

- **Encounter:**
  - the numbers above into `horde.json` under its switches;
  - the four pools by the brawl-map keys, picked at the press, with the picker never repeating one of its last two pieces;
  - the guard's 60° front;
  - the charge's planner shares by level;
  - the beam's worth by stage.
- **Simulation:**
  - the window, the hang and its floor;
  - the 0.85 re-hit;
  - the ground window's bounce;
  - the slam's bury and crater;
  - four flight slots a seat.
- **Game Design:** one reading to confirm, not a change. "At 0.85 of the last send for each re-hit" is read as each catch's own send × 0.85 for each catch before it.
- **QA:** Game Design's §6 rows. If the body's loss at Medium alone leaves 20 to 45%, Combat moves the gap one step at a time, as the table says.
