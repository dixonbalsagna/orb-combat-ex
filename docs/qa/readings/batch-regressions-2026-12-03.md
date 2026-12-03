# Batch rows that passed on 14 November and fail now, sorted (QA, 2026-12-03)

**For:** the EP; Encounter and Game Design for the (c) and (b) rows. **Trees:** `cf909e93` (14 November, `docs/qa/runs/cf909e93/`) against `913f3587` (window 4). Records: `docs/qa/runs/913f3587/regression-sort/` and `.../w4-read/5c-rows-easy.md`.

**How.** The 60-match batch at Easy on 913f3587, against the 14 November rows. No other full batch exists between them, so the dates come from 12-match probes at `cf909e93`, `17a8dd6c`, `74c03fdb`, `c741c4ec`, `23f4848b`, `af3c46a8`, `02fc5163` and `913f3587` (`probes-easy.txt`). A 12-match probe places a large step; it can't place a small one. **GW1a** below means the landing of 20 November (`6bb03b08..17a8dd6c`; nothing moved between `cf909e93` and `6bb03b08`).

**A first list I gave the EP was wrong:** it was taken from a batch run at Medium. `10.end.launch` (19.4%), `8.lock.perMatch` (1.13, the floor is 1) and `swing.causes3` all pass at Easy.

## (a) Known, intended

| Rows | Now | Landing |
| :--- | :--- | :--- |
| `5c.bounces.cap`, `5c.firstContacts.low` (new rows) | 205 of 1,067; 176 of 345 | GW1a's energy model replaced the settle cap; World's window 5 fix (Game Design §7 item 7) |

## (b) The tool or the bar is out of date

| Rows | Now | Why | Whose |
| :--- | :--- | :--- | :--- |
| `zip.price`, `zip.table`, `zip.reach`, `zip.kiShare` | 2,625 and 2,632 of 2,632 off the table; ki share 50.7% | Flight strikes came on with GW1a (`c3507bfc`) under the zip's cue names (`zip_light`, `zip_heavy`). The rows hold the old zip's table: 20 and 30 ki, its tell and reach. The ki share prices every flight strike as the old zip | QA: split the rows by `flightStrikes` and read each against its own table. Game Design for a ki-share bar, if one is wanted |
| `zip.travel` | 1 of 2,632 | The row compares the ticks planned at the press with the distance measured after that tick, and the target moves. All the cases seen are 4 ticks planned over 12 to 13.3 bh. But see the note below | QA |
| `15.str.t3`, `15.str.t4` | 0.40 and 1.50% of structures a minute (bands 2 to 10, 6 to 20) | GW1a built settlements round the whole ring (`field.json` `everywhere`): 244 structures became about 3,400, and the row is a share of all of them. In buildings a minute the rate is up, not down: tier 3 9.7 to 13.9, tier 4 19.6 to 51.5 | Game Design: a bar in buildings a minute, or a share of the places the fight reached. The tier 4 rate is worth a look by itself |
| `5c.tumble`, `10.gap10` | 57.4% (30 to 60); 96.7% (at least 95) | The figure is inside the bar; the tool marks FAIL on the interval alone. No change shown | none |

**Note for Art, Animation and Encounter (not a row).** On the real positions, a flight strike's fastest tick on the way in was over 3 bh in 36 of 1,920 (up to 4.8), and on the way out in 2 (up to 5.4). The spec says 3 bh a tick at most. RL-076 has been in the creative rulebook since 7 November, so this blocks no gate; the row still calls it a Legal hard test, which QA will fix.

## (c) Unexplained, or a possible fault

| # | What | Figures | Range | Whose |
| :--- | :--- | :--- | :--- | :--- |
| 1 | **A chained flight strike is paid for and dies a tick later.** The rival's brawl starts on the same tick as the new link, which ends "stopped" after 1 tick; the 15 to 34 ki is not returned. Seen through `zip.brawl` | 8 of 2,632 at Easy, 36 of 3,154 at Medium (33 counted by the row at Medium). In the probe, every counted case was this | Since flight strikes came on, GW1a | Encounter |
| 2 | **Flight strikes end inside buildings** (`zip.exit`). The old zip slid its exit clear (`melee-press-feel.md` §2c); the flight strike's exit (`zip.gd` `_fsExit`) holds it above the ground only | Exit point inside: 254 of 1,844 at Easy. Probe: 126 of 1,170 finished strikes left him with his middle inside, by the same test. The test counts a building within a blast's reach in depth, so not every case need look like a body in a wall. No design line says which way a flight strike should go | GW1a | Encounter; Game Design for the rule; Camera or Rendering to say what it looks like |
| 3 | **Blows land across a large height difference on flat ground** (`10.reach.height`) | 277 of 68,545 strikes. 253 are flight strikes, which hit from over or under by design (that part is (b)). **24 are ordinary brawl blows 150 to 300 units apart in height** (up to 4 bh), 21 with both fighters off the ground. None on 14 November. Example: seed 1, tick 4606 | GW1a | Encounter |
| 4 | **Mood runs late and rarely peaks** (`mood.calm`, `tense`, `frenzied`, `frenziedAct4`, `act2`, `act3`) | Act 2 at 158 s (was 101), act 3 at 282 (was 170), Frenzied 1.8% (was 16.7), Calm 60.2% (was 29.9), Tense 38.0% (was 53.3). The mood data is unchanged | Two steps. Late acts and no Frenzied: GW1a. Calm's further rise (about 44 to 60%): windows 2 and 3 (`23f4848b..02fc5163`), which shortened matches, so act 1 is a bigger share of each; that part looks like a side effect of the length levers, not shown | Game Design; Simulation if the points are wrong |
| 5 | `10.energy.share` 5.1 to 4.3% (floor 5) | The computer throws fewer energy blows for each brawl blow; flight strikes add to the count of blows but don't explain all of it (4.4% without them) | GW1a | Encounter |
| 6 | `8.limbBreaks` 0.32 to 0.22 a match (0.3 to 0.5) | 19 breaks against 13 in 60 matches: within counting noise. No cause claimed | not placed | none yet |

**Not a regression:** `5b.propSmash` reads 50.0% against 5 to 30%. It had no data on 14 November (the biome launches came on with GW1a), so this is its first reading. Encounter.

## Limits

- Computer against computer, one planet list, one level (Easy) for the rows.
- The flight-strike probe ran at Medium; items 1 and 2 are the director's mechanics and showed at both levels in the batch.
- No cause above is proved by switching the thing off and re-reading, except where the code is named (items 1 and 2, and the (b) rows).
