# The city view update: what grew since October, and what can come back (Rendering, 2026-12-21)

Asked by the EP after Performance's first native windowed bench (docs/perf/native-readings-2026-12-21.md §4): the plain AI match reads a frame p50 of 10.2 ms against 3.3 on 10-27, and a view update p50 of 7.3 against 1.5. The question was which parts of the view update grew, and what can come back before anything is threaded.

## How it was read

- Performance's Pile-On chase (docs/perf/tools/pileon-chase) in a scratch tree: HEAD cae0a7229, Orb's state, the city, 60 s, native headless at 1280x720, below-normal priority. It ran once with one player and once with two seats (`--lan`).
- Finer timers were added to the chase hooks: the planet refresh's pieces (`p_list`, `p_visit`, `p_end`), and the tile fill's jobs, tiles stored and queue sizes (`t_*`).
- The figures below are means over still frames (no swing), with the median in brackets.
- The two-seat run is VALID (peak load 60%). The one-player run touched 70%, so it is INVALID by the 60% rule, but it agrees with the two-seat run to about 15%.
- An editor build's absolute times run higher than a release build's; the shares between parts hold.

| part of the view update (ms) | two seats | one player | October (web city brawl, docs/perf/audit-2026-10-16.md) |
| :-- | --: | --: | --: |
| view update, whole (`f_view`) | 10.8 (10.4) | 9.6 (9.2) | |
| tile ground (`v_tiles`) | 2.65 (2.13) | 2.99 (2.18) | not built |
| ... the fill (`g_fill`) | 1.36 (1.10) | 1.73 (1.11) | |
| ... keep-off, sight line, feet, rest | 0.56, 0.29, 0.14, about 0.4 | 0.61, 0.21, 0.16, about 0.4 | |
| planet strip (`v_planet`) | 2.33 (2.19) | 1.89 (1.68) | 0.20 |
| ... refresh: list, visits | 0.58, 1.43 | 0.39, 1.32 | |
| the players' fighters (`v_fighters`) | 3.23 (3.25) | 2.29 (2.24) | 0.75 (both) |
| ... rig, animation | 1.13, 0.69 | 1.00, 0.64 | |
| the other bodies (`v_cues`, the horde) | 1.28 | 1.28 | none |
| VFX layer, particles, beams | 0.63 | 0.46 | 0.18 |
| HUD and audio (`f_hud_audio`) | 0.90 | 0.53 | 0.32 |

On swing frames the tile ground rises to about 6 ms (keep-off 2.7 to 2.9, sight line 1.4). That is the swing-cost item, and its two-seat A/B is running now.

## What grew

1. **The tile fill is elastic, so a light scene's frame grows to fill the room.**
   - Its budget is `750 µs + 0.5 × (16,667 − the measured frame interval)`, clamped to 0.75–6 ms (render/core/tile_ground.gd:398-401; look.gd TILE_FILL_*).
   - A job is in flight on **99.7% of still frames**: 59 jobs started in 60 s, each about 59 ms of node reads (about 26 ms a tile stored, 132 tiles stored). So the budget is always spent.
   - With vsync at 60 Hz the interval is 16.7 ms and the fill sits at its 0.75 ms floor.
   - On an uncapped run, or a display faster than 60 Hz, the interval is short, the budget grows, and the frame settles where `interval = rest + fill`. With about 6 ms of other work that gives a fill of about 4 ms and a frame of about 10 ms. **That is exactly the bench: 10.2 ms frame, tiles about 4.**
   - So about 3 ms of today's 7.3 ms view update in the plain match is the fill using room that a 60 Hz game would spend waiting. The game was built that way, but a bench can't read it as cost.
   - It also means that **on a 120 or 144 Hz display the fill holds the game to about 100 fps**, because it counts its room against a 60 Hz frame. This is worked out from the code and not yet measured on a fast display.
2. **The planet refresh grew with the buildings.**
   - Gen 3's places everywhere give 3,055 buildings on medium (6,954 on Big), against about 47 in October.
   - Each frame builds a visit list of 430 to 470 buildings (0.4 to 0.6 ms) and visits them (1.3 to 1.4 ms, about 3 µs each).
   - Performance read 0.8 to 1.0 ms in the plain match.
3. **The players' fighters cost three to four times October's.**
   - Each player fighter costs about 1.1 to 1.6 ms, against about 0.37 each in October.
   - The rig takes 1.0 to 1.1 ms and the animation 0.6 to 0.7 (Animation's richer rig since 10-01). The rest, 0.6 ms with one player and 1.4 with two seats, is not split yet. The second seat's pane drawing them again is one guess, unverified.
4. **New content.** The horde's bodies (1.3 ms) and the larger HUD and audio (0.5 to 0.9 ms) are new since October. They're the game's growth, not a regression.

## What can come back (mine unless named)

| item | where | estimate | risk |
| :-- | :-- | :-- | :-- |
| A. Count the fill's room against the display's real refresh (or the frame's own work, not the interval) | tile_ground.gd `_fill_budget` | about −3 ms on an uncapped or fast-display frame (bench 10 → about 7); nothing changes at 60 Hz | tiles arrive more slowly on fast displays; keep the urgent ×6 near-tile rule |
| B. Cheaper fill jobs: time a node read's pieces, then batch the store reads per job (World's store batch, as keep-off did) | tile_field.gd `_fill_job` / `_field_node` | let the fill go idle between jobs: up to −0.75 to −1 ms a frame at 60 Hz too | must give the same bytes (tile checks, crater_still) |
| C. The planet refresh: keep the visit list while the view moves less than a step; visit only buildings whose band or state changed | planet_view.gd refresh | −1 to −1.5 ms in a city; about −0.5 in the plain match | the stale-scene class of bug; back_check and pane_check rows |
| D. The fighters' unsplit part and the second pane | Animation's rig (render/anim) and main's fighter draw | unknown until split; one timer pass | not mine past the split |
| E. The swing frames' keep-off and sight line | the swing park | A/B running | |

Order I'd suggest: A, which is small and explains the bench; then B, measured first; then C. D only with Animation, and threading only after these.
