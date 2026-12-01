# The carve split read: falls by how each beam ends (Encounter, 2026-12-01)

Game Design's ask, through the EP (2026-11-30):
- falls per ending, the trial against the old beam's same ending;
- what each ending crosses on screen;
- the struggle's ending first: "only an overwhelm carves today, while a time-out and a detonation fell nothing, though both play out on screen at full power";
- air endings that cross nothing are the fight's place, not a fault.

The reach lever's rule is set: a beam carves what the player sees it cross, up to where it's stopped, never past a stopped front, and falls are won back by the beam only.

**Bottom line:**
1. Struggle lines cross almost nothing on screen. Letting time-outs and detonations carve what they cross would add 0.2 to 0.75 buildings a match on the trial.
2. Most of the trial's beam falls (79 to 85%) come from its carve-on, which runs past where the front stopped. That's the part the reach rule says a beam shouldn't carve.

Game Design's call. The numbers are below.

## What was read

**Builds:** three, with the same 24 seeds a level (Easy, Medium, Hard, computer against computer, default arm).
- The old beam: the five switches off.
- The trial: the switches on, carve-tiers' knee [1.25, 2.0, 1.7, 1.9].
- The stream: as the trial, plus Simulation's stream-carve park, with `beam_segments` on.

All three are on main 9822a08f (sim and data as 08dd9d5e), the base of the carve-tiers count.

**The probe** reads only; it draws nothing and writes no sim state.
- Each beam's falls are split into its own line and its carve-on: the trial's carry-on past where its front stopped (`_carveOn`, the stream's `_streamOn`).
- It records how each beam ended. The first that holds wins:
  - struggle;
  - stopped on a body;
  - answered (a rival's beam out with it, no struggle);
  - cut short;
  - carve-on (its front stopped at the ground);
  - all in the air (its front reached its reach);
  - whole line (the old beam, which flies its full line).
- **What it crosses on screen:** the first ring's buildings, standing when it fired, that the beam's drawn line passes through, below their roofs and within the beam's drawn half-width. The line runs from its hands to its front (or to where it stopped), and its whole line for the old beam. The probe also records whether that line meets the ground.
- **A struggle's two lines** run from each fighter's hands to the meeting point at its start. The probe records what they cross, whether either meets the ground, every building fallen while the struggle lasts (by any cause), and how it ended.
- Records: `docs/director/runs/9822a08f/carve-split/`.

## 1. Struggles: what their lines cross, and what they fell

A match each, by how the struggle ended:

| Level | Build | Time-outs | Detonations | Overwhelms | Their lines cross (A + D, buildings a struggle) | Lines meet the ground | Falls while it lasts, a struggle |
| :--- | :--- | ---: | ---: | ---: | :--- | :--- | :--- |
| Easy | old | 1.67 | 0.96 | 0.33 | time 0.45, detonate 0.13, overwhelm 0.38 | 0 to 4% | time 0, detonate 0.96, overwhelm 0.88 |
| Easy | trial | 2.88 | 0.96 | 0 | time 0.12, detonate 0.09 | 0% | time 0, detonate 0.35 |
| Easy | stream | 1.96 | 0.67 | 0 | time 0.06, detonate 0 | 0% | time 0, detonate 3.44 |
| Medium | old | 2.83 | 1.33 | 0.46 | time 0.32, detonate 0.72, overwhelm 0.18 | 0 to 1% | time 0, detonate 1.38, overwhelm 2.45 |
| Medium | trial | 4.21 | 0.29 | 0.04 | time 0.18, detonate 0 | 0% | time 0, detonate 0.43, overwhelm 2.0 |
| Medium | stream | 3.29 | 0.33 | 0.04 | time 0.10, detonate 0 | 0% | time 0, detonate 2.25, overwhelm 3.0 |
| Hard | old | 5.29 | 3.12 | 0.08 | time 0.21, detonate 0.28 | 3 to 7% | time 0.08, detonate 1.75, overwhelm 3.5 |
| Hard | trial | 2.25 | 1.25 | 0 | time 0.09, detonate 0 | 0% | time 0, detonate 0.87 |
| Hard | stream | 3.33 | 0.83 | 0 | time 0.06, detonate 0 | 0% | time 0, detonate 0.45 |

- **A struggle is fought in the air.** The lines from the hands to the meeting point cross at most 0.7 buildings, and they almost never meet the ground (7% at most, the old beam's on Hard).
- **Time-outs fell nothing, on every build.** Detonations fell 0.35 to 3.4 a struggle, from their blast. Overwhelms fell during the struggle too, and the old beam's overwhelm then fires a beam that falls 3 to 9 more.
- **The most a "carve what it crosses" rule could add from time-outs and detonations, a match:**
  - trial: 0.42 (Easy), 0.75 (Medium), 0.21 (Hard);
  - stream: 0.1 to 0.3;
  - old beam: 0.9 to 2.0.
- **Overwhelms are rare under the trial:** 0.04 a match at Medium, against the old beam's 0.46. With the old beam, an overwhelm's own beam was a real source of falls (9.1 a beam at Medium). Under the trial it nearly never happens.

## 2. Beams: falls and crossings by ending

A match, falls a beam (its line + its carve-on), and the buildings its drawn line crosses on screen. Medium:

| Build | Ending | A match | Falls a beam (line + carve-on) | Crossed on screen a beam | Line meets the ground |
| :--- | :--- | ---: | :--- | ---: | ---: |
| old | whole line | 11.62 | 5.83 (5.83 + 0) | 2.34 | 47% |
| old | answered | 0.96 | 3.78 | 2.35 | 22% |
| old | cut short | 1.46 | 0.74 | 0.09 | 3% |
| old | an overwhelm's beam | 0.46 | 9.09 | 4.91 | 64% |
| trial | struggle | 9.08 | 1.85 (0.39 + 1.46) | 0.11 | 0% |
| trial | all in the air | 8.17 | 3.76 (0.72 + 3.04) | 0.49 | 0% |
| trial | carve-on | 3.92 | 11.67 (1.23 + 10.44) | 0.39 | 31% |
| trial | answered | 1.79 | 3.65 (0.21 + 3.44) | 0.00 | 37% |

Easy and Hard read the same way. All three levels are in the records.

- **The one ending both builds share, "answered", falls about the same a beam:** 3.8 old and 3.7 trial at Medium, 7.3 and 7.0 at Hard.
- **The trial's drawn line crosses little:** 0.0 to 0.7 buildings a beam. Its falls come from the carve-on, past where its front stopped.
- **The old beam's whole line is drawn on screen** (it flies its full length). It crosses 2.3 to 2.9 buildings at its drawn width and meets the ground about half the time. It falls 5.8 to 8.0 a beam, because its carve's radius ((26 + 8 × power) × WS) is wider than the beam as drawn.

### The carve-on's share of every beam's falls, a match

| Level | Old beam: beam falls a match | Trial: beam falls a match, of it past the stopped front | Stream: the same |
| :--- | ---: | :--- | :--- |
| Easy | 108.1 | 67.5, 54.1 (80%) | 68.4, 52.4 (77%) |
| Medium | 76.6 | 100.5, 85.2 (85%) | 81.0, 60.4 (74%) |
| Hard | 68.3 | 72.9, 57.3 (79%) | 77.4, 58.6 (76%) |

The old beam has no carve-on: its line runs its whole length on screen.

## 3. The stream: held against turned

A stream counts as turned when its line bent more than 2 degrees. Each cell is a match, then falls a beam (line + carve-on).

| Level | Ending | Held | Turned |
| :--- | :--- | :--- | :--- |
| Easy | carve-on | 0.79, 6.74 | 2.42, 9.67 |
| Easy | all in the air | 1.75, 5.50 | 3.88, 3.11 |
| Medium | carve-on | 0.54, 5.62 (1.92 + 3.69) | 2.12, 13.45 (1.96 + 11.49) |
| Medium | all in the air | 1.75, 3.88 | 6.54, 3.99 |
| Medium | struggle | 7.17, 1.37 | 0.17, 6.25 |
| Hard | carve-on | 0.33, 3.75 (1.00 + 2.75) | 2.88, 10.29 (2.00 + 8.29) |
| Hard | all in the air | 1.46, 6.54 | 4.50, 4.31 |
| Hard | struggle | 8.17, 1.52 | 0.17, 7.25 |

- **A stream that ends with its front at the ground has usually turned:** 2.1 to 2.9 of them a match, against 0.3 to 0.8 held. A turned one falls 2 to 3 times as much a beam, mostly from its carry-on along its newest line.
- A struggle's streams are nearly always held.
- **Its line on screen is a chain of segments.** The probe draws it as one line, from the hands toward the front, so the stream's crossings and ground share are rough.

## What it means for the reach rule (no recommendation: Game Design's call)

- **Struggles can't win much back by carving what they cross.** Their lines are in the air: 0.2 to 0.75 buildings a match on the trial.
- **"Never past a stopped front" would take most of the trial's falls with it.**
  - The carve-on, Encounter's `carve.through`, is 79 to 85% of the trial beams' own falls. It runs after the front stops at the ground or its reach, out to the old beam's length.
  - The old beam never needed it, because its whole line is drawn.
  - So the trial's carve would only stand on what's seen if its drawn line reached that far. That's a look question (Rendering and VFX) or a reach question (the beam's own length), not a bite question.
