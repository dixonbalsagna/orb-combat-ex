# The view read's views, for Rendering's inView check

Encounter, 17 December. This is the data behind Game Design's §3.1 view read ([rulings-2026-12-15.md](../../../../design/rulings-2026-12-15.md) §3 to §5), so Rendering can check `WorldLandmarks.inView` against the picture (§4.3).

These are fresh runs of the same play, recorded with `SimReplay` so the web build can replay them. Their counts differ a little from the first read's: 22 of 56 rest swings end with a landmark in the lens here, against 21 there.

## The files

| File | What |
| :--- | :--- |
| `views.csv` | One row per landmark in sight per view. A view with nothing in sight has one row with the landmark columns empty (there are none here: every view has something in sight) |
| `replays/replay-seed<N>-swing-<on/off>.json` | Each run as a `meridian-replay` v4 file (`SimReplay`), 16 in all |
| `view-read.patch` | The read, added to `sim/director/tools/horde_check.gd` (`_viewKeys`, `_viewRead`, the views recorded in `_t30run`) |
| `probe.patch` | The export mode on top of it (`--vexport=<seeds>:<folder>`, in a copy of the check named `vexport_probe.gd`) |

The tree the runs came from: d5cc70489, plus Encounter's rear-third park (`docs/director/pending/rear-third-arrival/`, its code and fodder, not its trial row), plus `view-read.patch` and `probe.patch`, put in Orb's state with `node tools/orb-state.mjs <tree>`. The check's `--trial` applies the trial rows' runtime switches as well.

## How each run was played

- **The setup:** `{"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "planetSize": "small", "aiLevel": "medium"}`. It's in each replay's header, with the seed.
- **Seeds:** 7, 11, 23, 3, 5, 13, 17 and 19.
- **Slots:**
  - slot 0 is the player, on `horde_check`'s hunter pad (`_hunter(S, 0, t, "xyb")`), recorded as intents;
  - slot 1 is the empty second seat (AI flag on, parked);
  - the pack is the computer, at Medium.
- **The rest swing:** on (`horde.json` `rest.swing.enabled`, the trial row's value) or off (set false in memory before the match). The setup can't name it, so a replay of an "off" run needs it off in the data.
- **One write outside the intents:** before every step, slot 0's `hp` is set to its `maxhp`, so the player stays up for all eight waves, as T30's runs do. A replay must make the same write, or the run turns aside at the first blow the player takes. Each replay's `checkpoints` (every 60 ticks) and `final` hash say whether it still matches.
- **The command** (headless, from the repo root):

  ```
  bash tools/godot-run.sh --headless --path <tree> --script res://sim/director/tools/vexport_probe.gd -- --trial --vexport=7,11,23,3,5,13,17,19:<an output folder with no colon in its path>
  ```

  `render/tools/flash_capture.gd` doesn't have this pad. Its Pile-On clips have pads of their own, so the replays are the way in.

## When a view is taken

On the tick of each `horde_wave` cue (a wave starts) and each `horde_rest` cue (a wave ends), and on the run's last tick. `wave` counts the starts.

## What "straight behind" means

- The frame is the swing's own, read off the sim at the player's strip position: `DirSwing._frame(S, player_x)`. It's the line the camera frames on that tick, after any swing has turned it.
  - `M` (Mx, My, Mz) is the player's point on the planet, a unit vector.
  - `T` is the line's forward direction there.
  - `N` = T × M points toward the camera's side.
- A landmark's bearing `phi_deg` = atan2(q·N, q·T) in degrees: 0 along the line forward, +90 toward the camera, -90 **straight behind the fight**, away from the camera.
- `off_behind_deg` = |phi + 90|. `in_lens` is 1 when phi < 0 and off_behind_deg ≤ `landmark.viewHalfDeg` (25.5, `data/director/swing.json`), the read's test, as the landmark swing filters its list.
- **The eye:** `inView` is asked from M at `eye_alt` = max(0, the player's height), units above sea level. The landmark swing asks from the higher of the pair. In Pile-On that's the player.
- **The landmark columns** are `inView`'s own:
  - `kind` (city, town or peak) and `id` (a place's index, or the planet's place count plus a peak's index);
  - `q`, its centre or summit as a unit vector;
  - `top`, its highest point above sea level;
  - `seenTo`, how far along the surface it can be seen from this eye;
  - `count`, standing buildings;
  - `biome`, the field's biome at q.
- **inView doesn't look at the terrain between the eye and the landmark** (its own note). A ridge that hides a town in the picture is one thing this check can find.

## What the views hold

| Seed | Swing on: views with a landmark in the lens | Rests that end with one | Swing off |
| ---: | ---: | ---: | ---: |
| 7 | 7 of 16 | 4 of 7 | 0 of 16 |
| 11 | 7 of 16 | 4 of 7 | 0 of 16 |
| 23 | 4 of 16 | 3 of 7 | 0 of 16 |
| 3 | 6 of 16 | 4 of 7 | 0 of 16 |
| 5 | 4 of 16 | 2 of 7 | 0 of 16 |
| 13 | 2 of 16 | 1 of 7 | 0 of 16 |
| 17 | 8 of 16 | 4 of 7 | 0 of 16 |
| 19 | 0 of 16 | 0 of 7 | 0 of 16 |
| **All** | **38 of 128** | **22 of 56** | **0 of 128** |

Every view has at least one landmark in sight somewhere round the player. Behind the fight is where they're scarce. The 12 landmarks in sight in these runs have ids 4, 5, 7, 8, 10, 12, 13, 14, 17, 22, 23 and 26.
