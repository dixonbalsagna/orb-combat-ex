# b_no_beam_layouts_test back under 5 minutes (2026-12-15)

**Status: ready to land.** Test only. `b-no-beam-layouts-speed.patch` (sha1 2cbcd07f7b4a2d6698ca8138b5c739b949db2695, 1 file, 0 CR, `git apply --check` passes on 13e486e42).

## Why it grew

The test's matches named no world. Since GW1b (3aaac98c5, 22 November) a match that names none builds the data's planet (`data/biomes/world.json`, mode `planet`); before that it built the hand-made arena. The test starts 2,016 matches. Its 245 s was noted on 14 November.

Timing probe, mean of 11 matches, below normal priority:

| | Planet (no world named) | Arena |
|---|---|---|
| `newMatch` | 730 ms (the first 7.3 s) | 44 ms |
| 40 ticks | 30 ms | 19 ms |
| 120 ticks | 64 ms | 54 ms |
| 2,016 matches | about 28 min | about 4 min |

So the growth is the default world, not the game's tick. Whether the planet's own match start has got slower since 22 November was not checked.

## What changes

1. The full scan (2,016 runs, every preset, stance, hold and distance) names `world: "arena"`.
2. New: after each of the four switch states, 20 runs on the data's own world (the arena pad preset; no stance and each stance alone; tap and held; distance 212) must give the same answer as the arena did. 4 rows, so 8 checks where there were 4.
3. Each run watches 60 ticks after B's press, not 120. The test now prints the latest tick at which a beam was first seen; it is 0 (the press tick) in every beam found, and the counts are the same as with 120.

What the rows no longer do: the full scan is not repeated on the planet (80 of its runs are), and a beam that started more than a second after the press would be missed.

## Runs

One Godot at a time, below normal priority, `tools/godot-run.sh --fresh`.

| | Main's data | Orb's state |
|---|---|---|
| Before (120 ticks on the planet) | 29 min 19 s, 4/0 | 30 min 24 s, 4/0 |
| Arena and sample, 120 ticks | 5 min 32 s, 8/0 | 6 min 22 s, 8/0 |
| **This patch** | **4 min 16 s, 8/0** | **4 min 52 s, 8/0** |
| Beams from B: on / interim / interim 30 ticks later / off | 0 / 150 / 0 / 198 | 0 / 150 / 0 / 198 |

The counts match the old planet runs.

## The nightly

No workflow runs this test. `ci.yml` and `tools/check-scripts.json` say "the landing gate and a nightly", but none of the nightly workflows includes it; only the landing gate does. It fits a 1500 s limit again. The "245 s" in those two notes is about right once this lands.
