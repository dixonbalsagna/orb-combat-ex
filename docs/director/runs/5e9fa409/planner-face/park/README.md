# Ready for main: the planner check flies at building faces wherever the fight is

Encounter, 2026-12-15. **Check only:** one file, `sim/director/tools/planner_reads_check.gd`, all mine, no grants. The game doesn't change. It applies on `5e9fa4092`.

**The record:** [runs.md](../../runs/e86c642b/planner-face/runs.md).

## What failed on CI (e86c642b)

The row compares World's quick flight to a building with the same flight flown step by step. It wants at least 300 flights compared, none different, and at least 5 that meet a building's face.

- **1 seat:** 2,904 flights, 0 different, 4 met a face.
- **2 seats:** 1,272 flights, 0 different, 0 met a face.

**Not a fault in the game:** no flight came out different. The floor of 5 failed.

## Why

Game Design's calmer Pile-On (14 December: slower pack, refill after half a second) moves where these scripted fights go. On main's data they now stay in the uplands, 4,000 to 6,000 units from the nearest houses. Those houses stand below the ground round them, so no flight from the fight can reach a face at all.

With `horde.json` put back as it was before that change, the same check passes (18 and 11 meet a face).

## The fix

- **Six more buildings per sample, in turn round the whole planet,** each flown at from 500 units in front of its face, at half its height, on the fight's own ground. Wherever the fight is, some of these meet a face.
- **Samples every 23 ticks, not 37.** In Orb's state one seat made 37 plans twice, where the row wants 40.
- The rows and their floors are unchanged.

## Results

| Run | Flights | Meet a face | Different | Verdict |
| :--- | ---: | ---: | ---: | :--- |
| Main's data, 1 seat | 9,756 | 3,576 | 0 | Pass |
| Main's data, 2 seats | 5,700 | 2,164 | 0 | Pass |
| Orb's state, 1 seat | 6,912 | 3,246 | 0 | Pass |
| Orb's state, 2 seats | 7,992 | 2,829 | 0 | Pass |
| Main's data, the plain flight nudged (a planted fault) | 9,756 and 5,700 | | 3,581 and 2,166 | Both rows fail, as they should |

- Before the fix, the same planted fault was caught by only 9 flights.
- The negative control (`--negative-control`) passes.
- The run takes 38 s, against 32 s before.
