# The gravity well: the core's hooks (Simulation, 2026-12-01)

**What this is:** the core's half of the well (`sim/core/well.gd`, `SimWell`, and `data/fight/well.json`), built for main behind a switch.
- The spec is Game Design's `docs/design/gravity-well-reading.md`: "The numbers that make it true", S2's five rulings and Research's three questions.
- **The snap and its rules are Encounter's, on top.** This page names what Encounter reads and calls. S2's scratch patches (`docs/sim/s2/`) were the spike; this is a new build for main and borrows their shape.

## The switch

| | |
| :--- | :--- |
| **Data** | `data/fight/well.json` `enabled`: false on main, true in Orb's build through the trial row `well` (`tools/trial-switches.json`) |
| **A match** | `S.wellOn`, from the setup's `"well"` or else the data's switch (`SimCore.newMatch`) |
| **The draw's arm** | `S.wellDraw`: `SimWell.DRAW_OFF` 0, `DRAW_REST` 1 (the default), `DRAW_CAPPED` 2. From the setup's `"wellDraw"` (`"off"`, `"rest"` or `"capped"`) or else the data's `draw.mode`. QA reads the arms with this setup word |
| **Off** | No well state (`f.wel` is null), nothing hashed, and `well.json` isn't in the replay's key. The golden is unchanged |
| **On** | `f.wel` (`SimState.WellState`, all whole numbers) is in the gameplay hash and the desync digest, with `S.wellDraw`. The replay's key folds `well.json`, and also `power.json` when the energy model is off, because the snap reads flat out |

## What Encounter reads

Each fighter's `f.wel` is written once a live tick by `SimWell.tick(S)`. That runs after the control loop and before the bodies step, so **a press reads last tick's zone**, as it reads last tick's band.

| Read | What it is |
| :--- | :--- |
| `f.wel.zone` | f's zone against **the rival's** well: `SimWell.IN` 0, `EDGE` 1 (the 3 bh band past it), `OUT` 2; -1 before the first write. The edges have the bands' hysteresis (0.5 bh). Wells differ in size, so the two fighters can be in different zones |
| `SimWell.zoneNow(S, A, D)` | A's zone against D's well, straight from the distance and with no hysteresis: for a press before the first write (`zone` -1) |
| `f.wel.r` | f's own well's radius, whole units: 12.5 bh × √(heft ÷ 100) × (1 + 0.1 × (tier − 1)) × (1 + 0.25 × charge), held between 4.5 and 20 bh |
| `SimWell.radius(S, f)` | the same, unrounded |
| `SimWell.dist(a, b)` | the distance the wells use: `DirBands.dist`'s measure, the shortest arc and the height, and the depth when one is set |
| `SimWell.heft(S, f)` | 100, plus 25 for each form step taken (forms on). Heft isn't on a fighter yet; this stands in until the physics packet lands |
| `SimPower.flatFor(S, f)` | flat out for f's level and build, whatever his stance or range. **The snap's speed** is `maxf(well.json snap.floorSpeed, flatFor)` (S2's ruling 1) |
| `SimWell.cfg().snap` | the snap's numbers, as data for Encounter (`docs/director/snap-rules-spec.md`): `enabled` true, `floorSpeed` 4,000, `maxStepBh` 3 (m02), `trackMax` 1.5 bh (Research's question 1, golden) and `missSlackBh` 0.5 (golden). The core doesn't read them. S2's `outrun` and `graceTicks` aren't reserved: that option was never ruled, and capped homing replaced it |
| `SimWell.heldAway(f, o)` | f's stick is held away from o (beyond `awayDead` 0.3, at least half of it away). The same test fits Research's question 2, "a press with the stick held away doesn't snap", if Encounter wants one reading of "away" |

## What Encounter calls

| Call | Where | What it does |
| :--- | :--- | :--- |
| `SimWell.sent(f)` | where the director moves a fighter without a rush or a state of its own, such as a knock-back's shove (S2 used `DirRecoil.knocked` and `DirLaunch.knockBack`) | No draw on him, or on the fighter who sent him, until he makes an input of his own (S2's ruling 2) |
| `SimWell.charged(f)` | once a tick while f holds a charge the core can't see: B's hold, a strike's stages | His well swells from the next tick, as for a power-up or a beam's gather, which the core sees itself |

Both are no-ops with the well off, so they can be called unconditionally.

**The draw waits for the director's moves:**
- **Both arms** wait while either fighter's approach is in hand (`SimDir.approaching`, which is `DirBands.pending`) or either fighter is zipping (`SimDir.zipping`).
- **The capped arm:** a defender is drawn to meet the rival's approach unless he holds away or guards, and is never drawn during his own approach or zip.
- **So the snap needs no hook of its own** if it flies as an approach (`DirBands` APPR_LEFT). If it flies some other way, the draw needs to see it: ask me for a `SimDir` forward.

## Not in this build

- **The snap itself:** its speed, `trackMax`, the slip that commits it, the stick-away rule and the far tap. Encounter builds these on top.
- **The snap's anchor** lives in director slots (Encounter's plan). If those fall short, two `SimState.Rush` fields, hashed, are a Simulation grant: ask through the EP.
- **The own-body close fight** (S2's `close.mode` `"own"`, the lone walk-out). It waits for Orb's yes on question 2.
- **The edge pulse** (at most once every 2 s a pair). The view can take it from `f.wel.zone` changing to `EDGE` or `IN`; no sim event is needed. It belongs to Audio or Controls when they're briefed.
- **2v2:** a body past the pair reads no well (`OUT`) and is never drawn. Game Design's 2v2 rule (the deepest rival's well, draws summed under one cap) comes with the 2v2 work.
- **The draw moves the height and along the line, not depth.** A depth gap still counts in the distance.

## Checks

`sim/core/tools/well_check.gd`: `godot --headless --path . --script res://sim/core/tools/well_check.gd`, through `tools/godot-run.sh`. It covers:
- the sizes by tier, heft and charge, the cap, and the snap's speed by tier;
- the switch: off is the same as no word of it; on, the state and arm are hashed and the key folds the data;
- the zones, hysteresis, the seam and the mirror;
- each arm: rest (cap, stop, the stick and hands ending it, the latch, outside the well), capped (halving), and off (nobody moved, zones still written);
- the director's charge, and the defender during an approach in both arms;
- slot order;
- for each arm: two runs the same, a rollback, and a recorded match replayed from its file.
