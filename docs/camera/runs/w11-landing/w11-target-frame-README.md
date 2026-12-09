# w11-target-frame: the picture holds your target (the target spec's step 3, S9)

Camera, 2026-12-09.

**Base:** main 5806fbb96, with Encounter's three kept-target parks applied first.

**Switch:** behind its own switch, off on main: `data/camera/swing.json` `pieces.hordeTargetFrame` false. Not applied to main.

## What it does with the switch on

The switch only acts in Pile-On with Encounter's kept target on (`data/director/interrupts.json` `target.enabled`). Each seat's picture then holds two bodies:
- **its target**: the seat's mark while `DirHorde.hasTarget` says it has one;
- **the body its next face press would go at**, as the sim says it now: `DirHorde.wouldPick`, read only (grant below).

With no stick pushed, the would-be pick is the target, or with no target the near or in-front pick. With the stick pushed, it is the body pointed at, so the frame turns to that body before the press, not after it.

Both are read from the sim once a tick and never written. The rig re-derives nothing: it reads who the sim says.

How the picture holds a body:

| Distance from the seat | Weight in the picture |
| :-- | :-- |
| up to `TARGET_FULL_BH` 18 bh | full, as a body in reach is |
| 18 bh to `TARGET_FAR_BH` 30 bh (the leash) | falls smoothly to 0, so the frame leans toward the body and never cuts to it |

18 bh is past the press's 17.8 bh reach, so any body a tap can lunge at is held. Past 18 bh the frame only leans.

- **The weight eases.** It moves at most `TARGET_RATE` 0.1 a tick: 10 ticks to come in, the rate a body coming into reach already uses. The zoom and the focus then ease after it at their own rates, so a change of target never snaps.
- **One view** (`_many_set`). A held body counts in the framing set at its weight, including above the marker height.
  - `_target_keep` has the last say on the focus. It is the least move that keeps the seats and the held bodies inside 0.42 of the width, centred when they can't all fit, and scaled by the body's weight.
  - Without it, the landscape lean, the swing lean and the anticipation (which keep only the two seats inside) left a held target 16 bh off out of the picture.
  - It moves the target the camera eases to, never the camera.
- **Split panes** (`_many_pane_tick`).
  - A held body joins its seat's pane even when it is fighting the partner (S9). Its weight goes by distance whatever the zoom.
  - The pane's zoom stops at the pixel floor as before.
  - The pane's focus may lean toward the set by up to `TARGET_PANE_PULL` 0.3 of the pane's width, against 0.15 otherwise.

**With the switch off,** every changed line takes the old path: the same branches, rates and pulls. Outside a horde match the rig holds no body.

## Files

| Patch | What | Owner, apply |
| :-- | :-- | :-- |
| `w11-target-frame.patch` (sha1 50fdd179; split_rig +91 / −6, the check +317) | `render/camera/split_rig.gd`, `camera_params.gd` (4 constants), `data/camera/swing.json` (the switch), the new `render/camera/tests/target_frame_check.gd` and its `.uid` | Camera |
| `grant-tools-schema.patch` (sha1 ac3193aa) | `tools/schemas/camera-swing.schema.json`: one row, `hordeTargetFrame` boolean | Tools' file, a grant |
| `grant-sim-horde.patch` (sha1 1f716e9a) | `sim/director/horde.gd`: `DirHorde.wouldPick(S, A)`, 18 lines, read only | Encounter's file (on Encounter's cut 4), a grant |

`wouldPick` runs `_choose`'s order with no side effect, using `_pointPick`, `_live` and `_near`, which already exist:
1. the left stick's point;
2. else the kept target in reach, or past reach the enemy within 2 bh;
3. else near, then in front;
4. else -1.

The sim never calls it, so nothing hashed reads it.

Apply in this order, each with `git -c core.autocrlf=false apply`:
1. Encounter's `w11-kept-target.patch` and `grant-tools-schema.patch`;
2. `w11-kept-target-cut3.patch`;
3. `w11-kept-target-cut4.patch`;
4. then these three.

All seven applied cleanly to a fresh 5806fbb96 and give the proven tree byte for byte. All three patches have 0 CRLF.

## The rows (`render/camera/tests/target_frame_check.gd`, 16 checks, 0 failed)

Staged as horde_check's T13 stages its scenes, with the rig stepped after each tick, the switch on and then off as the control. Each scene runs 200 ticks before its action, which is past the opening's 3 s, where the one view keeps the pair centred and opens no split.

| Row | On | Off (the control) |
| :-- | :-- | :-- |
| **S9**: panes split, your partner 30 bh off, a body set on your partner 15 bh from you, the body on you 3 bh behind is your target. The stick at the far body and X on the same tick: `point`, a lunge landing 23 ticks later | the target is in your picture 15 ticks after the change and every tick to the landing | out of your picture 18 ticks before the landing |
| **S9, the stick 20 ticks before the press** (point, then press) | in your picture 15 ticks after the push, so **before the press**, and the last 10 ticks to the landing. Out 8 ticks between the press and the landing, at the panes' divider while the pane widens at its eased rate | not in your picture before the press; out 17 ticks |
| **near**: one player, the target 8 bh off | in the picture every tick | also in it (in reach) |
| **near**: one player, the target 16 bh off (inside the press's reach) | in the picture every tick | out every tick |
| **split**: your target 10 bh off, the panes split | in your pane every tick | out every tick |
| **change**: the target goes from 6 bh one side to 14 bh the other | in the picture 23 ticks after, then held | never |
| **far**: a target 24 bh off (past 18 bh) | the focus leans 538 units its way | 0 |

Every row: 0 cuts. The largest pane step is 0.12 of the width a tick and the largest jolt 0.093, inside chase_rush_check's limits for a rush (0.30, 0.10). "In the picture" is own_pane_check's rule: the chest drawn in your pane, at least half its pixel.

## Proof (the switch off on main's data, the tree above)

Records: `docs/camera/runs/5806fbb9/w11-target-frame/results.txt`. All runs were below normal priority, with at most 3 Godot processes.

| Check | Result |
| :-- | :-- |
| Camera suite: every `render/camera/tests/*_check.gd`, the new one included | 20 of 20 exit 0 |
| split_sweep | passed |
| Rendering's gates | 26 of 26 exit 0; validate 0 |
| Golden | regenerated byte for byte the same as main's |
| Encounter's horde_check | 179 checks, 0 failed (as on cut 4) |
| The sim never reads the camera | a Pile-On match (seed 39, the kept target on) with the rig stepped after each tick, the switch off then on: the sim's gameplay hash is the same at every 60th tick of 1,200 |

**Golden and hashes:** the camera change writes nothing in the sim. `wouldPick` is never called by the sim. Both switches are off.

## The look gate

Two web exports of the same tree, both with the kept target on:
- before: the frame switch off;
- after: the frame switch on.

The match is seed 39 in Pile-On, through a scratch page word `horde` in `render/tools/flash_capture.gd` (seat 0 played and idle, seat 1 away; not parked; `scratch-page-word.diff.txt`). It was read for 1,200 ticks in both modes through run-pixels, one capture at a time. The before build captured twice is identical frame for frame, so every difference below is the change.

- **Where the rule engages:** ticks 31 to 38, as the first body of wave 1 comes in 15.6 bh off. It is the would-be pick: in front, within reach. The after frame leans toward it and holds it nearer the middle, with the player lower left. Up to 17% of the pixels differ.
- **Side-by-side:** stills at ticks 36, 70 and 100, and a GIF of ticks 20 to 120, in `docs/camera/img/default-view-stack/w11-target-frame/normal/` and `reduced/` (git-ignored; they show fighters). The halves differ.
- **Flash, both modes:**
  - The verdict is the same: before FAIL 3, after FAIL 3, each mode. The clip already fails on main plus Encounter's parks, at its opening stretch (ticks 127 to 174).
  - **The after build adds one over-line stretch, ticks 620 to 674, at 3, in both modes.** The camera there is framed the same in both builds, and the 50 px pan at 618 to 621 is in both. The frames that differ (626 to 633, 640 to 645) show the ground's detail drawn differently under the same framing, and the player drawn at another height on it.
  - Headless, the camera's motion over 600 to 680 is the same tick for tick with the switch on and off. So the likely cause is the tile ground filling at another moment, after the camera's different path at 31 to 38. That is Rendering's tile fill, not this rule, and I haven't traced it in the tile code. Either way, the after clip has one more stretch over the line than the before.

## Known limits

- **S9 with the stick pushed on the press's own tick.** The pane has to widen from showing you and the enemy on you to showing a body 15 bh off as well. It widens at its eased zoom rate, and the 23-tick lunge closes most of the gap first. So the target enters your picture 15 ticks after the press against 18 with the switch off. The real gain comes when the stick leads the press, as a player points and then presses: the would-be pick brings the body into the picture before the press. A faster widening would be a faster zoom-out: more motion on screen (the flash count) and against Orb's easing rule, so it isn't done.
- **The would-be pick has no hysteresis of its own.** It may change from tick to tick while bodies jostle. Only a body past 8 bh shows it (nearer ones are framed as in reach already), and the weight's easing (10 ticks) absorbs a flicker. If a play shows a sway, the next step is a short hold on a new pick.
- **The look gate's extra stretch** (above): one more over-line stretch in the after clip, in both modes. It looks like the tile ground filling at another time after the camera's path changed, but that isn't proven. It should be read before the switch goes on: Rendering for the tile fill, or a fresh flash read of the Pile-On clips with the switch on.
- **What the stills show.** The look-gate clip's seat 0 is idle (the scratch page word plays no presses), so it shows the would-be pick held, not a pressed target. The pressed target is proven by the headless rows.
