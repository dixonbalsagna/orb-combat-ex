# Window 6 brawl lengths: no long-tail regression (Encounter, 2026-12-05)

This is the EP's brief, after VFX's report: on 8 seeds, window 6's longest brawl was 2,682 ticks, against main's 1,622.

**Verdict: window 6 brawls are in band. Land.** There's no fix and no park.

## Method

- QA's mood-read setup (`docs/qa/runs/4d920283/w5-mood/`): `records.gd`, Medium, computer against computer.
  - The planet ring: planets 3, 7, 11, 13, 17, 19, 23, 25, 37 and 31, touches 0 to 3, cols 4800.
  - Seeds 1 to 30, each in both seatings (`--arm=default` and `--arm=swap`), so 60 matches a tree.
- **A scratch probe** (`zz_bl_make.py`, never in the repo) keeps each brawl as [live ticks, why].
  - It also catches a brawl that ends with no `brawl_end` cue, measured by its exchange clock on its last tick as a brawl. On main that's a finisher taking it over; `brawl-end-cue` fixes that.
  - QA's own `lens` drops those brawls, so its main figures leave them out.
- **Trees:**
  - main 59ddae54;
  - window 6 (a copy of the EP's s478);
  - s478 with Medium `perfectMul` back at 0.15;
  - s478 with L4 (`wounds.json` `wearPerDamage`) back at 300.
- All runs went through `tools/godot-run.sh` with fresh data folders, below normal priority, 3 at a time. 240 matches, no errors, none timed out.

## The table

| | main 59ddae54 | window 6 (s478) | w6, perfectMul 0.15 | w6, L4 300 |
| :--- | ---: | ---: | ---: | ---: |
| match length median, s | 305 | 337 | 350 | 297 |
| brawls | 1,129 | 1,290 | 1,243 | 1,094 |
| of them with no `brawl_end` cue | **27** | **0** | 0 | 0 |
| brawl length p50 / p90 / p99 / max, s | 5.9 / 19.1 / 39.0 / 55.3 | 5.9 / 19.7 / 35.9 / 47.6 | 6.3 / 19.2 / 35.8 / 54.5 | 5.8 / 19.3 / 35.8 / 47.6 |
| brawl mean, s | 8.2 | 8.3 | 8.5 | 8.2 |
| brawls over 30 s / over 45 s | 27 / 5 | 25 / 1 | 28 / 2 | 23 / 3 |
| finisher-ended brawls: n, p50, max s | 27, 1.9, 11.4 (no cue) | 28, 2.0, 9.5 | 15, 1.1, 9.2 | 17, 1.7, 13.3 |
| how brawls over 30 s end | signature 12, launch 9, knockback 3, flight 2, break 1 | signature 10, launch 8, knockback 3, flight 2, idle 1, break 1 | signature 13, launch 10, knockback 2, break 2, idle 1 | launch 12, signature 8, knockback 2, break 1 |

**By seating** (p50 / p90 / max, s):

| | default | swap |
| :--- | :--- | :--- |
| main | 6.0 / 18.0 / 54.5 | 5.3 / 20.7 / 55.3 |
| window 6 | 5.9 / 18.8 / 41.6 | 5.9 / 20.1 / 47.6 |

## Reading

- **The tail doesn't grow:**
  - p50 and p90 are the same within 0.6 s.
  - p99 drops from 39.0 to 35.9 s, and the longest from 55.3 to 47.6 s.
  - Brawls over 45 s: 1 against 5.
- **VFX's 45 s brawl is inside main's own range.** Main reaches 55 s on these seeds, and QA's window-5 read reached 54 s. A max taken from 8 seeds is noise.
- **Neither piece moves the tail:**
  - With `perfectMul` 0.15 or with L4 300, p99 stays at 35.8 s, and the max moves with the sample (54.5 and 47.6 s).
  - `perfectMul` does change how many brawls a finisher takes over: 15 at 0.15, 28 at 0.35. I didn't trace why; all of them are short.
- **`brawl-end-cue` fires in every brawl a finisher takes over:** 28 ends of "finisher", and no brawl without a cue.
  - The finisher brawls are short (median 2 s, longest 9.5 s).
  - The long brawls end by signature, launch and knockback, which always sent their cue.
- **Window 6 has about 14% more brawls** (1,290 against 1,129), because its matches run longer (median 337 s against 305). The brawls themselves aren't longer.

Records: `blrec/` (the table, the job log, the probe's generator, the job script and the summary script).
