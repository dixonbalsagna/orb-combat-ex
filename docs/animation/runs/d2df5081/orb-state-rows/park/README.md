# orb-state-rows (Animation, 2026-12-12): anim_check passes in Orb's full state and on main's data

One patch, `orb-state-rows.patch` (`render/anim/tools/anim_check.gd` only; tests only, no render, data or sim change). Cut against main d2df50811; applies to it, 0 CR bytes.

## Result

Full `anim_check`, the patch applied, one Godot process each:

| State | Checks | Result |
|---|---|---|
| Orb's full state (`tools/orb-state.mjs`: 26 keys of 23 rows) | 11732 | passed |
| main's data | 12072 | passed |

Both ran on main 06562e3bf; the test script is byte-identical at d2df50811.

## Why it failed: all staging, no fault found

**A (the 95).** The script's one-on-one matches named no mode, so with the horde switch on they played a Pile-On. Every match it starts now goes through `_sm`, which adds `"horde": false` unless the setup names the mode (94 sites). Three direct `SimCore.newMatch` calls (charge plant, brawl charge, brawl enders) say it too.

**B (the 10)**, found by flipping rows one at a time in Orb's state:

| Rows | Cause | What a player sees | Fix |
|---|---|---|---|
| seed 4 contact pose 0.1500 rad (3 modes) | `beam_trial` and `ballistic_shots` together; either alone passes | With both on, that seed's fight has a flurry of 3 or 4 mashed lights. A flurry's blow twists the body a little more than a single one (press_styles.json `burst.twist` 0.16) | a burst blow's limit is its own twist times 1.25 (0.2), as the super has its own |
| charge plant: "stands up between the plant and the look" (P and R stick) | `well` | A fighter near the rival drifts, and the steps bob the pelvis about 3 units. The charge's crouch is unchanged: the row's "crouch" reference was a low point of a step | the plant probe sets `"well": false` |
| launched pack body stays limp (flight off and on) | `roof_send` | A grunt sent at a roof flies a longer arc (38 ticks against 20) and turns end over end, limp, then lands flat | the plain rows set the roof send off; a new row covers the roof arc (below) |
| horde strikes: X, Y, B near, and the string of three | `kept_target` | Nothing: the press went at the seat's kept target, another body than the one the row had staged | the blows are thrown at the staged body |

## The new roof row (flight off and on)

`_hz_fall(..., roof = true)`: a launched body with the roof send on is fallen 28 ticks or more, its head passes above 30 mid-arc (so the roof arc really happened), and on the last 4 fallen ticks the drawn head is 16 or lower.

## Faults put back (scratch flags, none in the patch), in Orb's state

| Fault | Rows that fail |
|---|---|
| contact solve held at half weight | all the strikes rows and the string (9 fails) |
| pelvis lifted 6 units between plant and look | the charge plant row, "stands up" for all four (P and R, B and stick) |
| 0.3 rad more twist on a burst blow | the three seed 4 contact rows (0.45 against 0.20) |
| fall poses off | the four plain fall rows and the two roof rows |

## Limits

- The burst limit follows the style of the blow with the largest error. A plain blow off by 0.12 beside a burst blow off by 0.15 would not show; narrowing that needs a per-style figure in the animator's debug.
- The plant row no longer runs with the well on. Nothing now checks the planted charge while the well drifts the fighter.
