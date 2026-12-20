# The juggle's pictures: a broken pack body, the slam and the bruiser's guard (Animation, 2026-12-20)

For `docs/design/rulings-2026-12-20.md` sections 1 to 3. Follows the plan (`juggle-plan.md`). Render only, behind the horde switch. It draws what Encounter's cues say happened; **with the sim's juggle off, a horde match is drawn exactly as before** (checked).

## A broken body

| What the sim says | What is drawn | Pose (`hz.hold.`) |
| :--- | :--- | :--- |
| `horde_break`, the weight | popped up and back (light), or folded round the blow (medium, heavy), 12 ticks | `jg_break_up`, `jg_break_drive` |
| `horde_juggle`, "weight/direction" | a hit pose on the blow's own tick, held 9, 12 or 16 ticks by weight; two blows the same way never draw the same one running | `jg_hit_fold`, `jg_hit_arch`, `jg_hit_turn` |
| nothing: it rises or floats | limp in the air | `jg_hang` |
| nothing: it falls (over 250 a second) | back first, limbs trailing up | `jg_fall` |
| nothing: it is driven down (over 1,200 a second) | a deep V | `jg_slam_drive` |
| nothing: it is on the ground | propped on an elbow, knees up: not out | `jg_open` |
| `horde_bounce` | thrown off the ground, limp | `jg_bounce_rise` |
| `horde_slam` | flat, limbs flung, 14 ticks, then the knock-out | `jg_slam_hit`, `down.ko` |
| `horde_fall` "down" | the knock-out | `down.ko` |

- The body faces the seat nearest it when struck.
- It tumbles at 0.35 of the sim's spin in the air (none under Reduce motion, where hit poses are also at 0.85). The share is added up tick by tick: a share of the angle itself would snap as the angle wraps. On the ground, through a hit pose and through the slam it eases upright within the blend time (`blend_ticks`).
- The later body layers (flight, ground, ragdoll, the joins) are shut out, as for a knocked-out body.
- A felled body that was never juggled keeps today's fallen picture.

## Unbroken bodies and the guard

- Struck more than 12 units off the ground, a body reels with its legs hanging (`jg_air_reel_a`, `_b`). Only with `juggle.enabled` in `data/fight/horde.json`.
- A bruiser stands in its guard (`jg_guard`) while `DirHorde.guardUp(S, f)` says so, and takes a guarded blow (`horde_guard`) with `jg_guard_jolt`. Until the director has `guardUp`, only the jolt draws.

## The seat's piece

- A blow at a broken body draws the piece the director drew at its press (`DirHorde.pressPiece`, read at the cue `horde_blow` "start"): it comes from Combat's juggle pools (`data/combat/recipes.json`: `brawl.juggle.air`, `brawl.juggle.ground`, `brawl.slam`, `brawl.slam.down`), and the director's record keeps the last two pieces that seat drew at that body from coming again. Before the pieces are baked (the first seconds of a web build) the rows below stand. All pool pieces of both seats resolve to a key set, none of them rising or a stomp, and no ground or slam pool piece is aimed at the head (checked 2026-12-20).
- A press said to slam (`horde_blow` "start", source "slam") draws a drop piece: a down strike `spike_heel` or `spike_knee`, B `pr.axe_kick` or `ru.su_heel` (`data/anim/horde.json` `juggle.slam_piece`; Combat may change them).
- On a body in the air, a rising blow never follows a rising blow (rulebook s05). On a body on the ground, no stomp and nothing aimed at the head (s09).

Switch: `RenderAnim.juggle_poses`; `--no-juggle-poses` is the before. Data: `data/anim/horde.json` `juggle`. Check: `_test_horde_juggle`.

## Not proven yet

- A real run has played (two seats, two seeds, 60 s each): no joint past its limit, the drawn body never turns more than 0.4 radians in a tick while a pose holds, contact at a broken body 13 units at the middle and within 36 nine times in ten.
- The wall rebound and the landing that opens the ground window have no cue of their own: the height and fall speed cover them.
- A catch after the cap is slammed only if the press said so.
