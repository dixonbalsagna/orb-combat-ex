# windup-nod: the calm picture no longer moves for an enemy's wind-up (Camera, 2026-12-12)

**In plain words:** in a one-player Pile-On, the picture would now and then jolt downward for no clear reason. It was making room for an enemy that had begun a blow from just off the bottom edge. It no longer moves for that. Nothing is lost that a player could use: the enemy flies into the picture by itself before its blow lands.

Render and test only, all Camera's files, no grant. It acts only inside the `pileOnCalm` piece, so nothing changes while that is off. Cut on 193f6d161 plus calm-own-switch (landed); it applies to 1c4754e78.

## What it did (Orb's state, 50c46fcd: every trial row plus `--lan`'s three, the kept target on, one player)

Read on 36 runs of 60 s against a second camera on the same matches, copied the tick before each move and never making it. With the move left on in both, the two never differ.

| | |
| :--- | :--- |
| How often | 52 in 36 minutes: **1.44 a minute** (likely range 1.1 to 1.9). Easy 0.67, medium 2.17, hard 1.50; waves 5 to 8, 2.04 |
| How far | median 18% of the picture's height, 27% at the 90th percentile, 32% at most |
| How fast | 90% of it in **0.13 s** (median): the aim's jump was taken as pace, which has no limit |
| Then | it mostly stays (28 of the 43 with a full path); in 13 it has given back two thirds within 2 s |
| Two within 5 s | 7 of 52 |
| Why | 50 of 52 for an enemy at the **bottom** edge, about 2 body heights below the player. 38 of 52 were already back inside on the first tick |
| Cause | **Not fall-flight:** 1.67 a minute without it, 1.58 with it, on the same 12 runs. The other causes weren't read (the EP, 2026-12-12: once the move is gone they don't matter) |

## Why no move, and not a gentler one

Six cameras on the same matches, every enemy blow checked against each picture: 48 minutes, **2,462 blows**, half of them in waves 5 to 8, where the fast enemies are.

| | Old move | Eased | Only after 6 ticks out | Only if it would still be out | **No move** |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Moves a minute, waves 1-2 / 5-8 | 1.50 / 2.04 | 1.50 / 2.04 | 0.38 / 0.46 | 0.42 / 0.33 | **0** |
| **Blows from an enemy never in the picture** | 0 | 0 | 0 | 0 | **0** |
| Enemy in the picture under 6 ticks first | 1 | 1 | 2 | 2 | **3** |

- **The cost, accepted by the EP:** in waves 5 to 8, 2 of 1,378 blows came from a fast enemy that had been in the picture for only **2 and 3 ticks** (0.03 and 0.05 s), where the old move gave at least 6.
- **Why it holds:** a blow needs its enemy within 1.5 body heights of the player (4 for a speedster), the camera keeps the player well inside the picture, and a wind-up lasts 12 to 20 ticks. An eased move takes about 48.
- The player is never off the picture, the target's share in view is 98.6% against 98.7%, and the drift is unchanged.

## The patch

| File | Change |
| :--- | :--- |
| `render/camera/split_rig.gd` | A wind-up begun outside the picture is still noted (`_poc_wind`, which `horde_view_read` reads) but no longer moves it. `wind_move` and `wind_moves` are for the checks |
| `render/camera/camera_params.gd` | `POC_WIND_MOVE` false |
| `render/camera/tests/pile_calm_check.gd` | **wind-up:** the picture never moves for one (it was "at most 2 a minute"). **blows:** no blow from an enemy never in the picture. Both on gate 1000 to 1002 and 1011; on main's data only 1011 has such a wind-up. `--wind` runs them alone; `--wind-move` puts the old move back. **The gate, stand and two-player rows now follow the data's kept target** |
| `render/camera/tests/horde_view_read.gd` | words only |
| `docs/camera/pile-on-camera.md` | the exception struck out, and a section on why |

**About following the data's target:** those rows forced it off, so on Orb's state they judged a camera Orb never sees. It came up because match 1001, with the target off, read 3 zoom turns in 10 s against the limit of 2: the same three turns as before, one of them later in the match. With the target on, the old and new cameras zoom alike on all six matches read. No limit was changed, and on main's data these rows play exactly as before.

## Proof (results.txt)

| | Main's data | Orb's full state |
| :--- | :--- | :--- |
| the whole check | **42 passed** | **42 passed** |
| the old move put back | the wind-up row fails | the wind-up row fails |
| the player held at the bottom edge on purpose | (not run) | the blows row fails |

`target_frame_check`, `horde_view_read --calm` and the roof read were run on this patch plus focus-ease: see that park.

**The look gate is still owed:** Rendering's side-by-side covers this and focus-ease together.

## Apply (calm-own-switch is on main)

    git -c core.autocrlf=false apply docs/camera/pending/windup-nod/windup-nod.patch
