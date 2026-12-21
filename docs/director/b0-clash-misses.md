# B0: why beam clashes are missed in duels, measured

Encounter, 21 December. This is the read for Game Design's co-op-setups.md, section 11 (piece B0). The probe changes nothing in the game: it reads the sim from outside (`sim/director/tools/clash_probe.gd`, in this park).

It ran on main d33d4fb7e in two kinds of data:
- **Orb's state** (`node tools/orb-state.mjs`): the beam trial and the beam stream are on.
- **Plain data:** the travelling beam.

## How it was measured

**The grid.** One fighter fires a beam at stage 1, 2 or 3 from 10 to 60 body heights, in one of two places:
- **level, in open air**;
- **down at 30 degrees** at a fighter standing on flat ground, so the ground stops the beam just past them.

The other fighter answers with RB and the stick toward the shooter. Their first push comes k ticks from the shooter's fire, scanned every 6 ticks, and each edge between met and missed is then found to the tick. In Orb's state they push again until the hold starts, then let go at stage 1; in plain data the push is the stick's fire-back press. Both fighters are at tier 4 with full power and ki.

**The duels.** Computer against computer, 40 matches at Medium and 20 at Easy (seeds 1 and up), with no Pile-On. Every beam fired at a fighter is counted, with what came of it.

## 1. The answer window (Orb's state)

**Any push during their charge meets.** That is every push from the start of their hold (20, 36 and 40 ticks before the fire at stages 1, 2 and 3) up to the window's end. Pushes after the fire meet until:

| Latest push that meets (ticks after their fire) | 10 bh | 20 bh | 30 bh | 40 bh | 50 bh | 60 bh |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Stage 1 | 5 | 13 | 21 | 28 | 36 | 39 |
| Stage 2 | 28 | 34 | 40 | 45 | 50 | 56 |
| Stage 3 | 45 | 50 | 54 | 58 | 63 | 67 |
| Their front arrives, stage 1 | 6 | 15 | 22 | 30 | 37 | never (past its reach) |
| Their front arrives, stage 2 | 4 | 10 | 16 | 21 | 26 | 32 |
| Their front arrives, stage 3 | 3 | 8 | 12 | 16 | 20 | 25 |

- **Stopped by the ground, the window is the same.** Every cell matches open air to the tick, except stage 3 at 50 bh (64 instead of 63).
- **Their beam is out longer than its window.** It stays out 70, 82 and 98 ticks in open air at stages 1, 2 and 3. Stopped by the ground it lasts 42 to 69, 54 to 78 and 69 to 89 ticks, longer with range. The window always closes first.
- **Your answer fires 19 ticks after your push:** 12 to reach stage 1, the 6-tick tell, and 1. It fires at 28 when their front's hit-stop falls inside your hold. Your hold always starts on the tick you push.

**So, reacting to their fire** with the 15 to 20 ticks GD assumed:
- a stage-1 beam can't be answered from 20 bh or closer (5 and 13 ticks), and only just from 30 bh (21);
- stages 2 and 3 can be answered at every range.

Reacting to their charge instead, every answer meets.

**What closes the window** is new, not one of section 11's five. With the stream on, their beam is a train of pieces flying away from their hands. An answer meets only the front, or a piece still in flight between the two fighters. Once the stream's tail has gone past you, your answer's front has nothing to meet, even though their beam is still out. The probe calls this **passed**.

## 2. The answer window (plain data, the travelling beam)

At every stage, a fire-back press meets from 7 ticks before their fire until:

| Latest press that meets (ticks after their fire) | 10 bh | 20 bh | 30 bh | 40 bh | 50 bh | 60 bh |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Open air | 43 | 48 | 54 | 60 | 61 | 61 |
| Stopped by the ground | 42 | 47 | 52 | 56 | 61 | 61 |

- An earlier press is refused as too soon.
- A later press isn't taken as an answer. It starts the presser's own beam, and their hit takes it.
- Range moves the window only by the beam's travel time.

## 3. Misses by cause

### The grid, against GD's five (Orb's state)

| GD's cause | Measured |
| :--- | :--- |
| 1. The incoming beam stops your answer | **Not inside the window.** A hold started during their charge or after their front is never taken. "Taken by their beam" appears only for pushes 36 to 98 ticks after their fire, long after the window closed: their whole beam's end launches you. |
| 2. Their beam is dark by then | **Not what closes the window.** The stream's tail passing you comes first (above). "Dark" appears only past that. |
| 3. Both beams fully out | **Never seen.** 0 in the grid, 0 in the duels. |
| 4. Another exchange blocks it | **0 in the grid.** 3 of 291 in the Medium duels (1%), always a light. |
| 5. The computer answers only 30 to 40% | **The biggest cause in computer duels** (below). |

The probe also shows **2 one-tick edges** ("geometry"): a push on the very tick their front touches.

### Computer duels (beams fired at a fighter whose own beam wasn't already out)

| What came of it | Orb's state, Medium (291) | Orb's state, Easy (146) | Plain data, Medium (274) |
| :--- | ---: | ---: | ---: |
| **Met** | 56 (19%) | 27 (18%) | 116 (42%) |
| No answer: the computer's draw said no | 89 (31%) | 66 (45%) | 151 (55%), its draw with ki to pay |
| No answer: the draw said step out | 91 (31%) | 25 (17%) | n/a |
| No answer: under 40 ki | n/a | n/a | 5 (2%) |
| No answer: fire-back drawn but couldn't start | 14 (5%) | 14 (10%) | n/a |
| Answer started, never fired | 28 (10%) | 10 (7%) | n/a |
| Answered, no clash | n/a | n/a | 2 (1%) |
| Exchange (a light) | 3 (1%) | 0 | n/a |
| Passed | 2 (1%) | 1 (1%) | n/a |
| Geometry | 6 (2%) | 3 (2%) | n/a |
| Taken by their beam | 1 | 0 | n/a |
| Taken, something else | 1 | 0 | n/a |
| Dark, or both out | 0 | 0 | n/a |
| **Clashes a match** | **1.7** (67 in 40) | **1.8** (36 in 20) | **2.9** (116 in 40) |

**"Answer started, never fired"** at Medium in Orb's state (28):
- 20 were the computer's own beam, already charging when the rival fired: 10 still held as the rival's beam ended, 9 ended with no fire, 1 refused as too close;
- 5 were its fire-back: 4 still held, 1 ended with no fire;
- 3 were its own beam started after the rival's fire, still held.

At Easy (10), all were its own beam, still held as the rival's beam ended: 5 already charging at the rival's fire, 5 started after it.

Beams fired as an answer while the rival's beam was out: 79 of 90 met (Medium, Orb's state). In the other 11, the rival's beam was gone first.

## 4. The front's real hit-stop

- **9 ticks (0.15 s)** at every stage and range, in open air and on the ground. The fight's clock stands still, and the stream with it. GD guessed 0.14 s.
- The touch leaves **no stun** on the fighter it hits (stun 0 just after).
- In plain data the beam's hit is the exchange's, so the probe reads no front there.

## 5. What it says for B2 (the data, for GD's call)

- **Answer under fire (12.1) is already true for the hold.** A beam's touch doesn't take a beam hold, whenever it started (the "lit meets" rule keeps it). What fails is the meeting, not the hold.
- **The floor (12.3) should be set on the stream.** Section 11 aimed it at the beam's lit time, but the window is set by the stream's tail passing you. That comes well before the beam goes dark, and the ground changes nothing. Keeping a beam answerable for 0.75 s means the answer must still meet when the tail has passed.
- **Head-on (12.2)** would answer the 2% "geometry" edge. It wasn't measured further.
- **In computer duels the computer is most of it.**
  - Its draw says no or step out on 62% of beams.
  - Another 14% (Medium) to 16% (Easy) are answers it drew or began and never fired. Most of those are its own beam already charging and held past the rival's.
  - Orb's state makes 1.7 clashes a match, against 2.9 in plain data.

## Re-running it

```
godot --headless --path . --script res://sim/director/tools/clash_probe.gd -- --grid [--step=6] [--stages=1,2,3] [--ranges=10,20,30,40,50,60] [--out=file.json]
godot --headless --path . --script res://sim/director/tools/clash_probe.gd -- --matches=40 [--level=medium] [--out=file.json]
```

- Run through `tools/godot-run.sh`, in plain data or after `node tools/orb-state.mjs <tree>`.
- On a busy machine the whole grid took 16 minutes in Orb's state and 19 in plain data; 40 Medium duels took 13 to 15.
- The grid's cause counts come from the 6-tick scan; its edges are exact to the tick.
- It's a probe, not a check, and isn't in CI. B2's before-and-after read (section 14, the second row) re-runs it.
