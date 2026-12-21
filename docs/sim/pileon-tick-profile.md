# The dense-city Pile-On tick: where it goes (Simulation, 2026-12-22)

The EP asked what dominates the sim tick of a dense-city Pile-On: bodies, the swing, buildings or the director. The tick is about 2 ms there, paid twice a frame at 30 fps and again on every rollback re-run (Performance's `docs/perf/light-setup-2026-12-20.md` section 3b: 1.74 ms, and 1.82 ms with the six Pile-On rows). This note gives the answer and the two exact cuts parked in `docs/sim/pending/tick-cuts/`.

## How it was measured

- **The scene.** Main at 87d913a1b, in Orb's full state (`tools/orb-state.mjs`, 45 keys). It's a one-player Pile-On on planet 4: seat 1 is a human pressing nothing, with its health topped up each tick so the run goes on, and seat 2 is empty. The fight is moved at tick 120 to the densest block of buildings on the ring (3,372 buildings on the planet), with 600 ticks for the pack to come. Then 3,000 ticks are measured.
- **The bodies.** 9 bodies: 1 seat, 3 pack bodies in play, 5 away. With the juggle on there are 13 (its four flight slots, all away here). The line didn't swing in the measured ticks.
- **The timers.** Part timers went into a scratch copy of `sim.gd`, `exchange.gd`, `bands.gd` and `fighter.gd`. The scripts are in `docs/sim/runs/87d913a1b/tick-cuts/scripts/`. The timers add about 5% and the readings move about 5% from run to run, so take the numbers as ±5%. The clean means at the end come from a tree with no timers.
- Every run went through `tools/godot-run.sh`, headless, at below-normal priority, one Godot process at a time, on a quiet machine (CPU 21% before the runs).

## Where the tick goes (main, 9 bodies)

A tick is 1.96 to 2.08 ms with the timers in.

| Part | µs a tick | Share |
| :--- | ---: | ---: |
| **The director** (`DirExchange.dirUpdate`) | 915 to 955 | 47% |
| ... its `_update`: approach bands 242, chase 75, beam trial 71, zip 47, the queues 26, the rest under 20 each | 596 to 624 | 31% |
| ... the pack's run (`DirHorde.tick`) | 124 | 6% |
| ... the right stick (`DirStick.tick`) | 96 | 5% |
| ... the swing director (`DirSwing.tick`) | 59 | 3% |
| **The bodies' own step** (`SimFighter.stepFighter`): 3 pack bodies | 480 to 555 | 25% |
| ... the seat | 222 to 250 | 12% |
| **The pack's play** (`SimControl.control`, the pack's input) | 125 | 6% |
| Mood, catastrophe and forms | 34 | 2% |
| Effects, the field's warm-up, water, collateral (buildings), shots and beams, the swing's turntable | 4 to 15 each | 3% in all |

So **the director is about half, and the bodies' movement about a third.** Inside a body's step, 75% is the free flight: `flightSpeed`, the kick's steer, World's floor (`floorFor`) and Encounter's arrival. Most of that time is again director calls (`SimDir.holdMove`, `SimDir.arrive`). **Buildings and the swing are almost nothing here:** collateral is 4 µs and the turntable 6 µs (the line didn't swing).

**An away body costs about 70 µs a tick.** The 13-body run is 0.27 ms slower than the 9-body one, for four more away bodies. That cost is in the director's per-body loops: the approach bands 25 µs a body, the stick 9, chase about 7, beam trial and zip about 5 each, and the rest small. Those calls do nothing for an away body; they cost what they cost because of the first finding.

## Two causes

1. **The director's slot bases walk a chain on every read.** Each block of a fighter's director slots (`f.act.dirI`) finds its start by calling the block before it, `return DirX._b() + DirX.N`, down a chain up to 25 calls deep. Reading one flag in `DirBands` costs 4 µs, and the tick makes about a hundred such reads. Encounter already keeps eight of the bases once (`DirChase._base`: "a constant: the chain is walked once"); 28 don't. **Keeping them once cuts about 16% of the tick and nearly all of an away body's cost.**
2. **The beam trial's switches re-read their data on every call.** `DirBeamSpace.on()` takes 14 µs and `planted()` 20, because each one walks `DirBeamMove.on`, `DirBeamAim.on`, `DirBeamPlay.stationary`, `frontOn` and `on` through nested dictionary reads. `SimDir.holdMove` asks it, and every free body's step asks `holdMove` twice. **Reading the chain once (scratch only) cut about 12%.** The data, `DirData.templatesProfile`, five tool overrides and the player's right-stick setting all feed it, so an exact cache has to key on them, as `DirData.perfectBlock` already does. That's Encounter's design, not parked here.

With both (scratch), the tick fell from 2.08 to 1.45 ms (−30%). With 13 bodies it fell from 2.32 to 1.43: the away bodies stopped costing.

## The two cuts (landed in 9364d5f50; exact: every hash the same)

- **Encounter's bases (a grant):** the 28 bases are kept once, in Encounter's own form. The values are the same constants, so nothing a match does changes.
- **Simulation's held move:** a free body's step reads `holdMove` once and hands it to `flightSpeed`. Before, it asked once in `flightSpeed` and again for the kick's steer, on the same tick, with nothing between.

**The clean timing of the two cuts alone.** Trees with no timers, main at 87d913a1b in Orb's state, before and after the cuts, the same scene as above. Each row is the mean of the runs (three at 9 bodies, two at 13), one Godot process at a time at below-normal priority, run only after the CPU had stayed under 40% for three readings a minute apart (30% before the runs, 40% after). Every run's gameplay hash is the same before and after (9 bodies `9c1db37ed4615dfb`, 13 bodies `2fcfebb4018c53ef`).

| Bodies | | Before (µs) | After (µs) | Change |
| :--- | :--- | ---: | ---: | ---: |
| 9 | mean | 1,622 | 1,211 | −25% |
| | median | 1,413 | 1,037 | −27% |
| | p95 | 2,431 | 1,938 | −20% |
| 13 (juggle on) | mean | 1,973 | 1,401 | −29% |
| | median | 1,788 | 1,252 | −30% |
| | p95 | 2,889 | 2,160 | −25% |

Run by run, the mean fell 22%, 25% and 29% at 9 bodies, and 28% and 30% at 13. That's more than the bases' 16% above because the held move counts too: each free body's step skips one beam-switch read (about 34 µs), which comes to roughly 8% more with four free bodies. The extra cost of four away bodies fell from about 350 to about 190 µs. The first reading of these cuts, taken while the machine was at 94 to 100% CPU, was void and isn't used. The raw lines are in `docs/sim/runs/9364d5f50/tick-timing/`.

## What's left after the cuts (scratch, with the beam switches read once too)

1.45 ms:
- the director 0.66 ms: the pack's run 0.115, approach bands 0.10, stick 0.063, swing director 0.061, zip 0.047;
- the bodies' step 0.48 ms: about 0.11 ms a pack body. Flight speed is 8 to 14 µs a call, World's floor 15 (`WorldWater.floorAt` 7 to 11, `seaTop` 4 to 5), Encounter's arrival 5;
- the pack's play 0.12 ms.

Nothing else is above 0.035 ms. The next cuts would be:
- Encounter's beam-switch cache (about 12%);
- then the pack's run and play (0.24 ms between them);
- then World's water floor, read twice a free step (`floorFor` and `flightSpeed`'s `seaTop`).
