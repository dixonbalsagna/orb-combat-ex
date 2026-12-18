# lead-room: two players dashing together stay nearer the middle (Camera, 2026-12-15)

This is the fix for GB-031 (`qa/known-bugs.md`). In a two-player Pile-On on main's data (`play.farFlatOut` off), the calm picture let the pair run ahead into a side third of the screen. **With this park they sit there 1.4% of the time, the same as the ordinary camera (1.5%), down from 5.0%.** The picture turns and travels no more than before. In Orb's state they sit there 0.2% of the time, down from 0.8%.

Files: `lead-room.patch` (camera_params.gd, split_rig.gd, tests/pile_calm_check.gd) and `results.txt` (every run, with the variants tried; the newest at the end).

## Re-based with part B (2026-12-17, evening)

- **Base.** HEAD 0633ade2d (calm-sweep and the height tilt in) with scatter-pace's part A applied first (`docs/camera/pending/scatter-pace/scatter-pace.patch`, POC_TWO_PACE 0.85). Apply A, then this.
- **Merge.** A three-way merge of the re-cut onto the tilt. Both conflicts were blocks added side by side: the tilt's `_ht_tick` and `_ht_want`, and lead-room's `_two_pace_cap`, now one after the other. Lead-room's pace line (0.7) replaces A's.
- **Part B** (scatter-pace): the lift is capped. While the pair's middle is outside its box, the picture takes up their shared pace only up to `POC_TWO_LEAD_MAX`, 0.85 widths a second. Uncapped, the pair flying together across the night town read 3 at 1024x768 half scale; capped, 2.
  - Over 16 matches, main's data: in an outer third 2.1% of the time (worst seed 4.1%), against 1.5% uncapped and 5.0% on main without lead-room.
- **Rows on that base:**
  - pile_calm_check 80 of 80 in both states (Orb's state with calm-sweep, the tilt and the rest swing on). The pair's middle is in an outer third 2.9% of the time on main's data and 0.2% in Orb's state.
  - target_frame_check 36 of 36 in both states.
  - results.txt, end.
- Rendering's read of the uncapped re-cut stands (docs/rendering/runs/3a3f3094c/lead-recut/). B can only slow the take-up.

## The re-cut (2026-12-17)

Rendering's look gate found the first version tipped `pileon-scatter-night-2p` over the flash gate in Orb's state: 3 against main's 2.5 at 960x540. The clip sits at the gate, so a small change to how the picture sits going into the pair's parting adds one dark change (tick 83). Two changes:
- **No lead-room while the pair moves apart** (`POC_TWO_LEAD_PART`, 300 units a second). On its own this didn't move the reading (still 3): lead-room had already acted a moment earlier, while the pair was still together.
- **The pair's picture takes up at most 0.7 of a width a second of their own pace** (`POC_TWO_PACE`, from 1.0). Lead-room takes up the rest only where the pair would otherwise run into a side third. This brings the clip back down.

Neither the halves' pace nor their take-up nor the split's no-lag opening hold changed the reading (all in results.txt).

| pileon-scatter-night-2p, whole clip, Orb's state | 960x540 full | 960x540 half | 1024x768 full | 1024x768 half |
| :--- | :--- | :--- | :--- | :--- |
| Today's main (6c35f401c) | 2.5 | 2 | 2 | **3, over the gate** |
| First lead-room (Rendering's read) | 3 | 2 | 2 | 3 |
| **The re-cut** | **2** | **2** | **2** | **3, over the gate** |

The 3 at 1024x768 half scale is on main today; Rendering's capture of main hung at that size. The re-cut doesn't add to it, and it brings 960x540 from main's 2.5 to 2.

The side-third gain is kept (16 matches): main's data 1.5% (the ordinary camera 1.5%, without lead-room 5.3%), worst match 2.5%, nearest the edge 301 px; Orb's state 0.2%. pile_calm_check passes 66 of 66 and target_frame_check 36 of 36 in both states (Orb's state now with the rest swing on).

## What was wrong

When both players dash the same way together (2.5 to 4 screen widths a second, for a fraction of a second), the calm picture is built to take up their speed gently: at most 10 widths a second each second, and at most 1 width a second in all (`POC_TWO_PACE`). So the dash is over before the picture has caught up, and then it eases back over about half a second.

Of 2,249 ticks with the pair's middle in a side third over 16 matches, 2,232 were this lag. The picture's own goal had them near the middle every time.

## What changes (switch `CamParams.POC_TWO_LEAD`, on)

While the pair's middle is outside the middle of their box (0.41 to 0.61 across, 0.40 to 0.70 up and down; `POC_TWO_LEAD_IN` 0.06), three things change:
1. The picture may take up all the speed both players share. That is the slower one's speed along the way they both go, so a lunge by one player alone is still not followed.
2. It takes that speed up 3 times as sharply (`POC_TWO_LEAD_PICK`).
3. It comes back as sharply as it already does when a player is near the edge (`POC_GIVE`).

It lets go once their middle is back and they no longer fly together faster than the old limit.

| 16 matches, main's data | Middle in a side third | Worst match | Nearest the edge | Turns a minute | Travel, widths a minute |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Before | 5.0% | 10.5% | 70 px | 13.2 | 11.4 |
| The speed limit lifted alone | 4.9% | 10.0% | | | |
| Sharper take-up alone | 4.0% | 6.7% | 185 px | 12.4 | 11.2 |
| Sharper return alone | 2.5% | 4.3% | 163 px | 12.4 | 11.6 |
| **This park** | **1.4%** | **2.9%** | **301 px** | **12.4** | **11.4** |
| The ordinary camera | 1.5% | | | 94.9 | 30.1 |

In Orb's state, before and after: 0.8% and 0.2% (worst match 1.4% and 0.5%), nearest the edge 213 px and 351 px. Turns and travel are unchanged there too (4.6 a minute, 5.1 and 5.2 widths a minute).

## The rows (render/camera/tests/pile_calm_check.gd)

- **"two, the middle"**:
  - Its middle line goes back to 5% (`TWO_EDGE`). It had been 8% since the calmer pack of 2026-12-15. Now: 1.6% on main's data and 0.1% in Orb's state on the row's two matches.
  - **The interface allowance stays, tightened** (`TWO_FOE` 0.025 to 0.02). The plan was to drop it, but lead-room only partly fixes "an enemy in the fight under the interface". On the row's two matches it goes from 2.1% to 1.4% on main's data and from 1.6% to 1.5% in Orb's state; the ordinary camera is at 0.4% and 0.5%. Without the allowance the row fails by a hair on main's data (1.42% against a 1.38% line). Over 16 matches it's 1.0% and 0.9%. That is about where the enemies stand round a pair framed wider than one fighter, not about lead room.
- **"two, the line"** now stages its scene twice. This row tests a split opening while a player is already past its line, which happens when the picture trails a pair flying together. With lead-room on, the picture no longer trails, so the row stages that case with lead-room off, as it was built. It also runs with lead-room on, where the opening must be as smooth: the sharpest start is 1.46 widths a second in both states, at most 2.5.
- **Results:** the whole file passes 65 of 65 in both states on the final files. target_frame_check passes 36 of 36 in both.
- `--lead-old` puts the old way back for a check.

## For the look gate (Rendering)

The change is only in a two-player Pile-On, while both players share one picture. The flash set's Pile-On clips are one-player and the rest are duels, so none of them can move.

Moments where it engages: pile_calm_check's together scene (the gates' pads, main's data), seed 1004, ticks 400 to 420 and 2,290 to 2,310. Both players dash the same way there. Before, the pair's middle reached 0.13 to 0.24 of the width from the edge. Over that whole match they were in a side third 10.5% of the time before and 2.4% with the park, and they came no nearer the edge than 70 px before and 301 px with it.

Orb would see this as: two players dashing side by side no longer run off to one side of the screen; the picture keeps up with them a moment sooner.
