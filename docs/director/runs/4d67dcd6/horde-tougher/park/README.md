# horde-tougher: Pile-On's weak enemies a little tougher

Encounter, 2026-12-10. Built on main 4d67dcd63. None of the three files below has changed on main since; every patch applies to 12fb38ace (`git -c core.autocrlf=false apply --check`). Records: `docs/director/runs/4d67dcd6/horde-tougher/`.

**The brief.** Orb says Pile-On's weak enemies "could be a little tougher". Knocking them into buildings and craters with heavies must stay. Wanted:
- a first value, data only if possible;
- before and after numbers: wave time, hits per enemy, and how often a heavy sends one into a structure;
- determinism holds, and whether the golden moves.

**The value: fodder toughness (`pack.fodder.worth`) 1 to 1.5.** It's one number in `data/fight/horde.json`.
- Alone, a light no longer fells a fodder: two lights do, or one medium, or one heavy.
- With two players the toughness is × 1.5, so 2.25: three lights, a medium, or a heavy.
- A heavy still fells a fodder in one blow, and a fall's launch is chosen as before.

## The parts

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `grant-simulation-horde-data.patch` | **Simulation (a grant: `data/fight/horde.json` was landed by Simulation)** | `pack.fodder.worth` 1 to 1.5 | a9c269865071c05610c35b82b741d499201a60bb |
| `horde-tougher.patch` | Encounter | `sim/director/tools/horde_check.gd`: three test-only fixes (below). It passes at toughness 1, 1.5, and 3 with grunts at 8 | e53830cf7e032831a84f8e754dbb31a77687c3ec |
| `needs-simulation-build-check.patch` | **Simulation (exact lines, not applied)** | `sim/core/tools/horde_build_check.gd`, two lines. The bolt row and the charged-shot row stage their body at the first size's toughness (1 and 4), so they read what a shot counts rather than `pack.<kind>.worth`. Needed for 1.5: without it, "a bolt that lands on a fodder fells it" fails | a40820abad7609fc75e18b60b4d46f56505b590d |
| `alt-grant-simulation-horde-data-gd.patch` | Simulation (a grant), **only with Game Design's change 2** | Game Design's change 1 instead: fodder 3, grunts (bruiser, speedster) 8. **Not for landing alone:** with today's wave counts the run hits the 12:00 time limit (below) | 3b099bc0c2ad5e6ed22c325dacb2f081e461aad2 |

Apply the first three in any order. The fourth replaces the first.

## How it was measured

A scratch batch (`zz_htprobe.gd.txt`) plays the game's own Pile-On setup: the one Simulation's horde gates use, which is SimHub's setup plus WorldDefault's world for the seed, at Medium.
- The pad is the horde probe's medium pad (4 presses a second, defends half the blows due), with its presses mixed by a keyed draw: 60% X, 20% Y, 20% B. Heavies are what Orb enjoyed.
- Eight seeds per arm for waves 1 and 2, and four seeds per arm for whole runs.
- Values are set in memory per arm. The real data file at 1.5 gives every line equal to the in-memory 1.5 arm, and a rerun gives every line equal again.
- A note on the reference: Game Design's tuning page reads QA's Medium pad. This pad presses more heavies, so it loses less body: 16% on today's data against the page's 29 to 35%.

## Before and after

### Alone, waves 1 and 2 (8 seeds)

| | Today (1) | **1.5 (this park)** | 3 | 3, grunts 8 (Game Design's change 1) |
| :--- | ---: | ---: | ---: | ---: |
| Twelve fodder felled (Game Design target 1: 8 to 16 s) | 4.9 s | **7.5 s** | 9.7 s | 9.7 s |
| Wave 1 (target 4: 30 to 40 s) | 21.2 s | **34.4 s** | 47.5 s | 47.5 s |
| Wave 2 | 29.0 s | **42.0 s** | 54.7 s | 59.1 s |
| Landed blows per felled fodder | 1.00 | **1.65** | 2.25 | 2.25 |
| Falls by a light / medium / heavy (target 2: half or more medium or heavy, a third or more heavy) | 62 / 18 / 20% | **44 / 30 / 25%** | 41 / 25 / 34% | 40 / 26 / 33% |
| Heavy launches a run | 23.8 | **29.6** | 40.0 | 39.5 |
| Of the heavy launches: into the ground (a crater) / into a prop, cliff or building | 49 / 24% | **49 / 24%** | 51 / 22% | 51 / 22% |
| The pack's hits on the player a run | 8.6 | **20.1** | 32.8 | 34.9 |
| Body lost over the two waves | 1.8% | **4.0%** | 6.2% | 6.7% |

### Alone, whole runs (4 seeds)

| | Today | **1.5** | 3 | 3, grunts 8 |
| :--- | ---: | ---: | ---: | ---: |
| The run (target 4: 6 to 9 min; the time limit is 12:00) | 7:38 (7:28 to 7:52), cleared | **9:07 (8:41 to 9:29), cleared** | 11:12 (10:27 to 11:41), cleared | **12:00 in all four: the time limit** |
| Body lost (target 3: 20 to 45%) | 16% | **25%** | 35% | 45% |
| Heavy launches a run | 159 | **187** | 212 | 215 |

### Two players, waves 1 and 2 (8 seeds)

| | Today | **1.5** | 3 | 3, grunts 8 |
| :--- | ---: | ---: | ---: | ---: |
| Twelve fodder | 4.8 s | **5.8 s** | 7.5 s | 7.5 s |
| Wave 1 / wave 2 | 27.9 / 37.9 s | **32.6 / 44.9 s** | 42.7 / 54.7 s | 42.7 / 59.3 s |
| Landed blows per felled fodder | 1.71 | **2.15** | 2.98 | 3.01 |
| Falls by a light / medium / heavy | 42 / 28 / 30% | **27 / 40 / 33%** | 26 / 29 / 45% | 26 / 29 / 45% |
| Heavy launches a run | 42.9 | **46.2** | 63.1 | 63.1 |
| The pack's hits on the player a run | 3.2 | **7.1** | 12.8 | 13.8 |

## Reading the numbers

- **A weak enemy lasts longer.** Alone, a fodder takes 1.65 landed blows instead of 1. Wave 1 goes from 21 to 34 s, which lands inside target 4's 30 to 40 s with today's counts.
- **It pushes back a little.** A fodder that lives through a light reels, then swings again. The pack lands 20 hits a run instead of 9 over two waves. Body lost over a whole run goes from 16 to 25%, inside target 3's band.
- **Heavy knock-outs aren't rarer; there are more of them.** A heavy still fells a fodder in one blow, and fewer fodder die to lights first, so heavy launches go up: 24 to 30 a run over two waves, and 159 to 187 over a whole run.
  - The toughness only decides whether a blow fells. Where a fall goes is the launch planner's choice, and its split doesn't move: 49% into the ground (a crater) and 24% into a prop, cliff or building, before and after.
- **No building hits, before or after.** In these headless runs the planner chose BUILDING SMASH for a felled pack body 0 times in about 4,000 heavy launches across every arm, though the default world has 386 to 569 buildings within 10,000 units of the start. There were 2 building hits in today's whole runs and 0 elsewhere. So building hits can't be compared here; the crater and prop rows stand in for them. Why Orb sees buildings in play and the batch doesn't is outside this park.

## Against Game Design's tuning page (`docs/design/pile-on-tuning.md`, committed 22:43)

1.5 is the small first value the brief asked for. **It doesn't meet target 1 as written:**
- A fodder should survive one medium; at 1.5 a medium fells it.
- It should fall to three lights; it falls to two.
- Twelve fodder take 7.5 s, just under the band's 8.
- Heavies make a quarter of falls, under target 2's third.
- The whole run is 9:07, a little over target 4's 9.

The page says that unless Encounter's value meets target 1, Game Design's change 1 is used: fodder 3, grunts 8 (`alt-grant-simulation-horde-data-gd.patch`). That value meets targets 1 and 2 (9.7 s; 59% of falls medium or heavy; 33% heavy). But **with today's 621 bodies every whole run hits the 12:00 limit**, as the page warns. It needs change 2 (fewer bodies, shaped waves) landed with it. Change 2 isn't in this park.

## Checks

- **The golden doesn't move.** `golden.json` holds no Pile-On match. Regenerated on the 1.5 tree it is **byte-equal** to main's. Parity: golden check passed. No Simulation grant is needed for the golden.
- **Determinism.** Determinism lint ok (self-test ok). The batch's data-file and in-memory arms are equal, and so are two runs of the same arm. horde_check's replay rows reproduce, and so do the horde gates' recorded replays.
- Validate: 351 files, 0 errors (`worth` is a number in the schema; no schema change). Ratchet ok.
- On the 1.5 tree, all pass:
  - Simulation's horde gates on the first block of twelve runs (every level and seating): 0 failed;
  - horde_lone_check: 0 failed;
  - wave1_levers_check: 0 failed;
  - horde_refusals_test, target_tap_test, Camera's target_frame_check.
- **horde_check: 224 of 224 with this park's rows**, at 1 (main's data), 1.5, and 3 with grunts 8. Main's own rows fail 10 at 1.5 and pass on main.
- **horde_build_check:**
  - on main's file it fails 1 row at 1.5 (the bolt) and 2 rows at 3 with grunts 8 (the bolt and a grunt's second charged shot);
  - with Simulation's two lines it passes at all three values, and its negative control still catches a shot that counts nothing.

## The three horde_check fixes (Encounter's own file, test-only)

1. **Staged scenes keep their fodder at toughness 1** (`_stage`). The T13 rows stage a fall and the kept press after it: "the target falls to the first blow". At 1.5 the first blow didn't fell, so 8 T13 rows failed. The data's toughness is still what every seeded run reads.
2. **Reading 15's downed seat leaves and comes back within 40 ticks, with no wave end between.** At 1.5 the wave happened to end 100 ticks after the seat went down. A wave end lifts a downed seat by itself (`down.backAtWaveEnd`), so the old window (300 and 400 ticks) no longer tested the leave. The row now also requires that no wave ended in between.
3. **T16 runs' control (the release blind) runs 4,000 ticks, as the runs do.** In 1,500 ticks at 1.5 its one seed had no release mid-flight, so the control proved nothing.

## Limits

- One pad, a scripted mix of presses; QA's Medium pad would read differently (it loses more body).
- The heavy-into-building measure is zero in every arm (above), so only craters, props and cliffs show.
- Two players were read for waves 1 and 2 only, not whole runs.
- The probe sets values in memory; the file was checked only at 1.5.
