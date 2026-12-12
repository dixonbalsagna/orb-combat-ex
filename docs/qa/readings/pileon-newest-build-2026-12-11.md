# Pile-On as Orb's newest build plays it, flight off and on (QA, 2026-12-11)

**For:** the EP, Game Design, Encounter. **Tree:** main `e3e708949` with every trial row on as in build e3e70894 (roof send, pack landing, kept target, calm camera; the flurry is on in the data), the planet dials and Pile-On on. **Before:** `pileon-reread-2026-12-12.md` (`e7c933a0d`). **Records:** `docs/qa/runs/e3e708949/pileon-newest/`. A reading; no human played.

**How.** Two trees from the same commit: **(a) as shipped** (`horde.json` flight.enabled false) and **(b) flight on** (the one switch changed, in a scratch copy). Scripted pads, all flying to their kept target: the **mixed pad** (60% light, 20% medium, 20% heavy, defends half), the **heavy pad** (20 / 20 / 60), the **light-only Medium pad** (defends half) and the **masher** (light only, 6 a second, never defends). Medium alone and with two (10 runs a cell; masher with two and the light-only pad 6), Easy alone (mixed and heavy 10, others 6). **200 runs.** 2 jobs, below normal. **0 script errors, every run cleared wave 8, nobody went down in any run.**

## Recommendation: flight ON in Orb's next build

It fixes the empty field and costs health. The cost is the part to watch.

| | (a) flight off | (b) flight on |
| :--- | :--- | :--- |
| Field with two, mixed pad: two or more in the fight | mean 50%, **68 of 80 waves under 60%**; nobody in the fight 14% | mean 92%, 0 of 80 under; none 1% |
| Field alone, heavy pad, Medium | two-in 39%, none 19% | 85% and 2% |
| Field with two, heavy pad | two-in 15%, none **41%** | 70% and 5% (14 of 80 waves under 60%) |
| Body lost alone, mixed pad | 41% (34 to 46) | **47% (44 to 50), 8 of 10 runs over 45** |
| Body lost, two, mixed pad (each) | 15% (11 to 18) | 27% (24 to 32) |
| Run alone, mixed pad | 7:42 | 7:40 |
| Run with two, mixed pad | 6:51 | 6:25 |

What gets worse with flight on:

1. **GB-021's trigger is met, and Game Design's move lands it.** The mixed pad alone loses 47% on the mean (the line is 45%, judged on the mean). With `gapTicks` medium 125 (the follow-up below) it loses **41%** (40 to 43, 0 of 10 over 45) at 7:27.
2. **Health with two** rises 12 points each (15 to 27%), inside 10 to 35%.
3. **Heavy play clears faster** (alone 6:51 to 6:27; with two 8:05 to 5:55): a full field gives a heavy-heavy player more to hit. It is the extreme pad, not the mixed one.
4. Nothing else moved the wrong way: hard rows read 0 (below).

## 1 and 2. Field, body, masher, clear rate, run length, deaths

Rows are per cell, 10 runs (6 for the masher with two and the light-only pad).

### The mixed pad, targets 1 to 5 (Medium)

| # | Target | (a) flight off | (b) flight on |
| ---: | :--- | :--- | :--- |
| 1 | Twelve fodder 8 to 16 s alone | 11.7 s (10.4 to 13.7): IN | 12.2 s (8.4 to 15.5): IN |
| 1 | A grunt takes 1 heavy or 3 (bruiser) / 2 (speedster) presses | 0 felled by fewer: IN | 0: IN |
| 2 | Falls: half by a medium or heavy, a third by a heavy | 63% / 40%: IN | 64% / 40%: IN |
| 3 | Body lost alone 20 to 45% (the mean) | 41% (34 to 46): IN | **47% (44 to 50): OUT** |
| 3 | At least 30 wind-ups a minute | 68: IN | 70: IN |
| 3 | Mash loses at least as much as the mixed pad | 57% against 41%: IN | 57% against 47%: IN |
| 3 | Mash clears at most 20% faster | 18%: IN | 17%: IN |
| 4 | Run 6 to 9 minutes, aim 7:30 to 8:00 | 7:42: IN | 7:40: IN |
| 4 | Waves (s) | 36 39 43 47 48 56 57 67 | 35 38 42 45 49 56 58 67 (wave 2 at the edge) |
| 4 | Two or more in the fight 60% of each wave, none at most 10% | mean 79%, 1 of 80 waves under 60%: IN | mean 95%, 0 of 80, none 1%: IN |
| 5 | Two: each loses 10 to 35% | 15% (11 to 18): IN | 27% (24 to 32): IN |
| 5 | Two: nobody in reach at most 35% of a wave | worst wave 25%: IN | worst 4%: IN |
| 5 | Two: two or more in the fight 60%, none at most 10% | **mean 50%, 68 of 80 under 60%; none over 10% in 56 of 80: OUT** | mean 92%, 0 of 80 under 60%: IN |
| 5 | Two: run 6 to 8 minutes | 6:51: IN | 6:25: IN |
| 5 | Two: waves | 32 34 36 41 44 47 50 57 | 29 31 34 38 40 43 46 54: waves 2 to 4 and 8 short of 40 to 60 / 60 to 80, as off |

### How long the field stands empty after heavies (all pads, Medium)

Share of wave time with **nobody** in the fight, then with **fewer than two**; and the share of empty stretches (0.2 s or more) that begin within 3 s of a heavy fall. Cells with no heavies sit at the baseline (0.5 to 0.8%, the opening of each wave).

| Cell | (a) none / fewer than two / after a heavy | (b) none / fewer than two / after a heavy | longest fewer-than-two, off to on |
| :--- | :--- | :--- | :--- |
| mixed, alone | 2.5% / 20% / 68% | 0.6% / 4.3% / 4% | 6.3 s to 3.2 s |
| mixed, two | 13% / 50% / 92% | 0.9% / 7.1% / 25% | 7.3 s to 3.4 s |
| heavy, alone | 19% / 61% / 92% | 1.8% / 14.5% / 55% | 9.3 s to 4.5 s |
| heavy, two | 40% / 85% / 97% | 5.0% / 29% / 81% | 11.9 s to 7.1 s |
| Easy mixed, alone | 4.9% / 29% / 78% | 0.7% / 6.1% / 10% | 7.0 s to 3.8 s |
| Easy heavy, alone | 25% / 68% / 93% | 4.3% / 27% / 74% | 11.5 s to 5.1 s |

So flight takes the empty stretches from "after every heavy" to "after some heavies", and cuts the longest stretch with fewer than two in the fight to about half. On the heavy pad it is not enough with two (5% empty, 14 of 80 waves under 60%): the pad throws 60% heavies, which no player does for seven minutes.

### Body lost alone, per run (GB-021 judged on the mean)

| Pad | (a) flight off | (b) flight on |
| :--- | :--- | :--- |
| mixed | 42 39 42 39 46 43 34 45 43 40: mean 41, 1 of 10 over 45 | 47 46 44 50 48 47 48 46 44 46: mean **47, 8 of 10 over 45** |
| heavy | mean 22 (19 to 25) | mean 32 (30 to 34) |
| light-only Medium pad | 63 (61 to 65), no heavies, same in both | same |
| masher | 57 (55 to 60), same in both | same |

### The masher against mixed play (GB-020, judged with flight on)

| Medium | masher faster than the mixed pad | masher loses | mixed pad loses |
| :--- | :--- | :--- | :--- |
| alone, flight on | **17%** (6:21 against 7:40): IN | 57% | 47%: IN |
| two, flight on | **17%** (5:20 against 6:25): IN | 29% | 27%: IN (2 points) |
| alone, flight off | 18%: IN | 57% | 41%: IN |
| two, flight off | 22%: OUT by 2 points | 29% | 15%: IN |

Against the heavy pad the masher is only 1% faster alone and 10% with two (flight on); against the light-only pad 29% alone and 25% with two. The masher is slower than on the last read (5:17 alone): the flurry (lights within 12 ticks of the last count half on a grunt) is what slowed it; its half-worth lights read 7,592 over ten runs and **0 on a fodder**.

### Clear rate, run length, deaths per wave

**200 of 200 runs cleared wave 8. Downs: 0 in every wave of every cell.** Run lengths (flight on): Easy mixed 6:39, Easy heavy 5:36, Easy light-only 8:02, Easy masher 6:19; Medium mixed 7:40 / 6:25 (alone / two), heavy 6:27 / 5:55, light-only 8:54 / 7:04, masher 6:21 / 5:20. Easy bodies lost, mixed pad alone 17% on, 15% off; the light-only Easy pad 25% (target 20 to 45: IN). The light-only Medium pad alone loses **63%** (it read 57% on the last read), clears 8:54, no downs: reported, outside target 3.

## Follow-up: gapTicks medium 113 to 125, flight on (EP, same day)

A scratch copy of the flight-on tree with `data/fight/horde.json` gapTicks.medium 125 (two players read 100, the data's own 0.8). Same seeds, the pads and setup of the rest of this read. No data change in the repo.

| Cell | 113 (the read) | 125 |
| :--- | :--- | :--- |
| Mixed alone: body lost | 47% (44 to 50), 8 of 10 over 45 | **41% (40 to 43), 0 of 10 over 45** |
| Mixed alone: run (aim 7:30 to 8:00) | 7:40 (7:28 to 7:48) | **7:27 (7:14 to 7:40)**, 3 s under the aim, inside 6 to 9 |
| Mixed alone: waves (s) | 35 38 42 45 49 56 58 67 | 33 38 40 44 49 53 55 65 |
| Mixed alone: two or more in the fight / none | 95% (worst 87) / 1% (2) | 95% (87) / 1% (2) |
| Mixed alone: wind-ups a minute (at least 30) | 70 | 64 |
| Mixed, two: each loses (10 to 35%) / run (6 to 8) | 27% / 6:25 | 25% / 6:20 |
| Mash alone: loses / run | 57% / 6:21 | 52% / 6:20 |
| Mash, two: loses / run | 29% / 5:20 | 29% / 5:23 |
| **Mash against mixed, alone** (at most 20% faster; loses at least as much) | 17% faster; 57 against 47 | **15% faster; 52 against 41** |
| **Mash against mixed, two** | 17% faster; 29 against 27 | **15% faster; 29 against 25** |

**125 lands GB-021 and keeps GB-020's pair** (the masher still loses more and is under 20% faster, alone and with two). It shortens the run by about 13 s, 7:27 against the aim of 7:30 to 8:00, 3 s under. No downs, 0 script errors, the field unchanged. The masher with two players stays 15% faster and loses 29 against 25.

## 3. Roofs: share of heavy falls through a roof (reported only)

Game Design's band is 25 to 45% of heavy falls with a standing house in roof reach below. Counted from the sim: the body was **sent by ROOF SMASH** (the planner's candidate, picked), and **struck a building** within 240 ticks. The "house in reach" count is the band's: 30 bh in x, at least 1 bh below the body (and, for the cap, within 10 bh aside and below the sender).

| Cell (flight on) | heavy falls a run | house in reach | house inside the cap | **ROOF SMASH sent, of all heavy falls** | of those with a house in reach | sends whose body struck a building |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| mixed, alone | 132 | 93% | 76% | **10%** | 10% | 100% |
| mixed, two | 189 | 98% | 91% | **8%** | 8% | 100% |
| heavy, alone | 284 | 94% | 80% | **5%** | 5% | 100% |
| heavy, two | 418 | 98% | 91% | **4%** | 4% | 100% |
| Easy mixed, alone | 159 | 94% | 81% | 9% | 10% | 100% |

Flight off reads the same (9 to 10% mixed, 4 to 5% heavy). **The share is 4 to 10%, under the band's 25% in every cell.**

> ~~It is not supply: a house is in reach for 93 to 100% of heavy falls and inside the cap for 76 to 91%. It is the pick: ROOF SMASH is offered on 10 to 12% of mixed-pad heavy falls and, when sent, hits a building every time. The planner's score for ROOF SMASH is the lever.~~ **Withdrawn 2026-12-12** (see the note below). The roof ration line stands: a seat sends about 14 a run against room for far more.

**Correction, 2026-12-12 (Game Design's check, rulings §9, read against my collector and logs).** The withdrawn claim does not hold, for three reasons, all checked:

1. **The "house inside the cap" column has no depth test.** The collector (`pileon_read4.gd`, the loop over buildings) tests only the distance along the ground (750 units) and the height below the sender. It never looks at which row a house is in, so it counts houses in every row. A roof send may take only the nearest row (rulings §6), so 76 to 91% overstates the supply. The "house in reach" column (93 to 100%) has the same blindness, and the 30 bh reach it uses is wider than the cap. Neither number says how many houses a roof send could actually take.
2. **My own offered and sent numbers contradict "it is the pick".** ROOF SMASH was offered on 10 to 12% of mixed-pad heavy falls and sent on 8 to 10%, so it is picked almost every time it is offered. A bigger score bonus can't win more than the 1 to 2 points left. What limits the share is how often it is offered, which is the supply of houses it can take. (The offered count is a floor: it counts ROOF SMASH in the plan feed's printed top three, so a candidate scored lower down is not in it.)
3. **Sends per run hardly move with the number of heavy falls:** heavy falls a run times the sent share gives about 13 (mixed alone, 132 falls), 15 (mixed two, 189), 14 (heavy alone, 284) and 17 (heavy two, 418). A supply that is used up reads like this. A pick that is merely too low would grow with the falls. This matches section 4: about 7 houses fall a run (6 to 7 houses and 1 tower), and at two sends a house that is about 14 sends. The sender's tier was 1 or 2 at every fall. I did not log what felled each house, so "two sends a house" is consistent with my data but not shown by it.

So the lever is not the score. Game Design's account (§9) fits my data better than the one I wrote. I have **no count of the supply by row**, and nothing in my logs can give one (see "What is open").

## 4. The start town with pack landing on (corrected after the EP's check)

**The first version of this section was wrong.** It counted the houses of the one place nearest the start (43 houses, every one standing in all 200 runs). The start spot sits where five places overlap, and Game Design's rulings count **the houses in roof reach of the start spot** and name the whole place as the number that hides the fault (rulings §1c (4)). The counter itself was never blind: a control felled one start-town house on purpose at tick 120 (before 43, after 42, the house's alive flag false, the world's structures lost 0 to 1, still 42 and 1 at tick 600), on both setups. It was counting the wrong set. Read again with the right set (the roof-reach set the roof planner uses, 12 houses at the start spot, as World's park reads), 84 runs, flight on and off:

| Cell (flight on) | standing at wave 1 to 8 start, % | end of wave 2 (rule: at least half) | at the end | runs that lose half | first house lost, s | half gone, s |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| mixed, alone | 100 98 96 90 88 80 77 76 | 96% (lowest 92) | 70% (50) | 3 of 10 | 74 | 338 |
| mixed, two | 100 92 87 78 68 63 58 57 | 87% (67) | 55% (50) | 8 of 10 | 22 | 162 |
| heavy, alone | 100 83 75 74 72 69 63 60 | 75% (50) | 60% (50) | 4 of 6 | 8.5 | 117 |
| heavy, two | 100 79 64 54 53 50 50 50 | 64% (50) | 50% (50) | 6 of 6 | 5.8 | 98 |
| Easy mixed, alone | 100 96 90 86 78 65 61 54 | 90% (75) | 51% (50) | 5 of 6 | 67 | 329 |
| light-only, mash, alone | 100 all run | 100% | 100% | 0 of 4 | - | - |

Flight off reads the same shape (mixed alone 66% at the end, two 50%, heavy 50 to 57%). **It never goes below half: the lowest of any run is 6 of 12**, and the 26 houses within 10 bh of the start spot all stand at the end of every run. The whole place reads 100% beside it, as Game Design said it would. Game Design's end-of-wave-2 row (at least half) holds in every cell. The mixed pad with two players loses half by 2:42 at the median.

**Structures of any kind that fall, a run** (flight on, Medium): **7 to 8** (mixed alone 7.0, range 2 to 11; two 7.4; heavy 8.2), about 6 to 7 houses and 1 tower, no other kinds. That matches Performance's 7 a run in their 3-minute brawls. Where, over all falls:

- **51 to 75% are in roof reach of the start spot** (alone 51 to 58%, with two 73%). The rest are in other towns the pad flew to: the 90th-percentile distance from the start is 174 bh alone.
- **From the start spot the median fall is 26 to 29 bh away**, the edge of roof reach, not the middle. From the player when it fell the median is **7 to 8 bh** (90th: 10 to 20 bh), from the nearest pack body **5 to 6 bh** (90th: 10 to 20).
- By wave: alone mixed 3 5 10 9 15 10 5 13 over ten runs, so the falls are spread through the run; with two they come early (13 10 16 14 10 6 2 3).
- **The sender's tier at every fall was 1 or 2.** No seat reached tier 3 in any of the 100 runs of these cells, so pack landing's tier 3 bowl never applied; every house that fell fell at base tier. I did not log what took each house down (a second roof send into a holed house, the player's own launch or a blast), so the cause is not attributed. It is the open question behind "how the town feels": the town is worn down at its edge by the fight, not flattened where the player starts.
- **Light-only and masher pads fell none.**
- The LAN build's setup (planet 7, touch 3, travel, dash, slip, ring baked) read **identically** to the setup of the rest of this read, run for run, so Orb's two-PC build and these runs play the same world.

## Hard rows (all 200 runs)

| Row | Reads |
| :--- | :--- |
| A felled body holding its place while a flight slot is free before the tick | **0** |
| A felled body held for a flier landing that same tick (GB-023) | **0** (was 15 on the last read; Encounter's retry is in) |
| A light spoiling a grunt's wind-up | **0** of about 13,750 lights on a winding grunt |
| A grunt felled by fewer presses than its row | **0** |
| A fodder's light counted half | **0** |
| Fliers a seat | **at most 2** (flight on), 0 flight off |
| Script errors | **0** |

Not checked this read: "a light counted half more than 12 ticks after the same seat's last light" and "from another seat" (the collector counts the half cues per source, not the gap); the last read did not have them either. Settings read back: Medium 3 lanes and `gapTicks` 113 alone / 90 with two; Easy 2 lanes, 170; kept target on in every cell.

## What is open

- **GB-021:** the trigger is met with flight on (47%, 8 of 10 over 45); `gapTicks` medium 125 reads 41% (0 of 10 over 45), run 7:27, GB-020's pair holds. Simulation parks the number if the EP takes it.
- **GB-019:** closes when the switch is on in Orb's build.
- **GB-020:** both halves hold with flight on (17% faster, loses more). Closes on the same switch. With flight off, two players: 22%, 2 points over.
- **GB-022 and GB-023:** closed on this read.
- **Roof share:** 4 to 10%, band 25 to 45%: reported for Game Design. My "it is the pick, not supply" is withdrawn (section 3, 2026-12-12); supply is the limit.
- **Standing start-town houses by row:** not in my logs. The collector kept the roof-reach set as building indices and each fall's distances and tier, never a house's row or depth, so no count by row can be made from this read. It needs a new run (log each reach house's depth at the start and at the end) and is only worth it if Orb says rooftop smashes are too few. Not run.
- **Start town:** half the roof-reach houses are gone by 2:42 (mixed, two) to 5:38 (mixed alone); never fewer than 6 of 12, the 26 within 10 bh never fall; every fall at tier 1 or 2, cause not logged.
- **Light-only Medium pad:** 63% alone, up from 57%: reported.

## Cost

200 runs and the follow-ups (about 190 more), 2 jobs, below normal; no data changes.
