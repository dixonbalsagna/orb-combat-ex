# w12-target-frame-keep: the player comes first

Camera, 2026-12-10. Built on main 201722c04; no camera file or golden has changed on main since (checked at bf179f558).

**Brief.** The target's vertical pull must never take the player's chest past VKEEP_BOT. When the player and the target can't both fit, keep the player and lean toward the target, eased, with no cut. Rows: a target 14 bh off and 10 bh above the seat, and the mirror case below. Then rerun the v2 look pair in both modes. Acceptance:
- all camera checks pass;
- the golden is unchanged;
- with the frame off, the rig is as before.

**Patch.** `w12-target-frame-keep.patch` (sha1 e668dd4f7c8e6a43c466d68641a7a983757acccf) changes three files: `render/camera/split_rig.gd`, `render/camera/camera_params.gd` (one new constant) and `render/camera/tests/target_frame_check.gd`. It applies to main with `git -c core.autocrlf=false apply`.

## What the fix does (all inside the frame's switch, `pieces.hordeTargetFrame`)

1. **The frame's own move.** Each tick the rig measures how far the frame itself moves the one view's aim. It takes the larger of two things:
   - the height pull of the bodies only the frame holds in the framing set (`_tgf_vpull`, set by `_many_set`);
   - the frame's lean of the focus (`_tgf_hsh`, from `_target_keep`).

   That move over the picture momentum's room (MASS_DEV of the width) gives the keep's share, 0 to 1 (`_tgf_vpf`). A held body that the framing would hold anyway (in reach, the partner, already inside) moves nothing, so the keep stays out.
2. **In at once, out over a second.** `_tgf_pf` follows the share up at once and lets it go over `TARGET_KEEP_RELEASE` (1.0 s, new in camera_params.gd). Let go in a few ticks, the picture's momentum carried the chest to 0.91 of the height.
3. **Straight on (the one view's vertical keep).** By that share:
   - the band is measured at the tighter of the target zoom and the zoom shown (the one view zooms out at its eased rate, so it was looser than the zoom drawn);
   - the band keeps the momentum's room further in (0.089 of the height at 16:9), because `_mass_stage` runs past its aim after this keep.
4. **Pitched (no keep on main).** A held target 10 bh above pitched the view up 4 degrees, and the player's chest went to 1.30 of the height. Now, by the same share, each principal's chest is kept inside the band (`_tgf_pitch_keep`, Newton steps on the camera height).
5. **The lean puts the seats first.** `_target_keep` leans toward the target only as far as it can with every seat inside 0.42 of the width. That width is measured at the tighter of the target zoom and the zoom shown, by how far the frame leans, as the height keep does. Where they all fit, nothing changes, and nothing steps at the point they stop fitting.
6. **A jump in the lean is eased to, not led.** The merged ease leads its target by the target's own speed, so a target that jumps in a tick is followed the whole way in that tick. When the frame's lean changes its step by more than M_YJOLT of the width in a tick (a held body moved at once), the lead leaves that change out. This is the same rule the height already has.

The frame never moves the camera directly. It moves the aim the camera eases to, so nothing cuts or steps.

## How the fix got here (three cuts, each caught by the pair)

- **Cut 1** had a constant room whenever the frame was on in horde. The first pair showed the frame-on half shifted 1 to 3% of pixels before any target was taken. The `quiet` row (kept target off) catches it: the first difference is at tick 41 or 44.
- **Cut 2** gated the room on any hold. It still moved the picture whenever a body in reach was held, which in Pile-On is within a second of the start. The `quiet, held` row catches it: first difference at 41 (seed 39) and 44 (seed 21). Main's frame matches frame off on both rows.
- **Cut 3** scaled the keep by the height pull only. That brought the look-pair fault back, with the player cut off at the bottom at ticks 264 and 272. The pair's fault comes from the frame leaning toward a held body behind (`_target_keep`), which lags the zoom-out with no pull on the height. The `pair` row catches it. Counting the lean, then easing the let-go (the cut without the release reached 0.91), gave cut 4.
- **Cut 4** passed every check, the gates, the golden and the frame-off identity. Its v3 look pair then showed a sideways fault. At tick 262 the scene moves bodies the frame already holds 35 bh behind in one tick. The lean jumped 1022 units, the ease's lead followed it in that tick (a step of 0.68 of the width), and the seats-first clamp, measured at the target zoom while the shown zoom lagged, let the player off the left edge for seven ticks (to -0.30 of the width). The `pair` rows missed it because they skipped the staging's tick and only measured height. Two new pair rows now cover it: the step on the staging's tick, and the player inside 0.08 to 0.92 of the width. Points 5 and 6 above are the fix, and that is this park.

## The v2 scene had a flaw (fixed: v3)

The w11 v2 staged scene (`scratch-page-word-staged-v2.diff.txt` in fc6748b88) put the staged body on the side the seat faced, every tick. The seat turned toward it, so it swapped sides every tick: 75300, 77399, 75300... The pair records every second tick, which hid it. v3 (`scratch-page-word-staged-v3.diff.txt`, in this park) takes the side once, when the staging starts. It replaces fc6748b88's v2 for any later look pair of the frame. The fault still shows on main's rig in v3: chest 1.17 in the `pair` row.

## New rows in target_frame_check (36 checks)

- `high` (above and below): one player; a target taken 14 bh off and 10 bh above (and below). On every tick: the chest inside VKEEP_TOP..VKEEP_BOT; the frame leans toward it; no cut; step within STEP.
- `pair`: the look pair's v3 scene, headless. Four rows:
  - the chest stays in the band;
  - the target is in the picture more ticks than with the frame off;
  - eased: no cut, and the step stays within STEP both after the staging's own move at tick 60 and on that tick;
  - the player stays inside 0.08 to 0.92 of the width on every tick, the staging's move included.
- `quiet`, seeds 39 and 21: the kept target off, so the frame holds nobody. The picture on equals the picture off for 1500 ticks.
- `quiet, held`, seeds 39 and 21: the kept target on. Until the frame first holds a body of its own, the picture on equals the picture off.

Which version fails which row: see results.txt.

## The look pair (v3)

Two web builds of tk, the same in every way except the frame's switch:
- before: the kept target on, frame off;
- after: both on.

Both builds also have scratch-only changes outside the park: the v3 scene (`scratch-page-word-staged-v3.diff.txt`) and `target.enabled` true in the interrupts data. The scene is the staged Pile-On one: after the opening, the last pack body is held 14 bh in front and 10 bh above, and the rest are moved 35 bh behind. The stick is pushed at the body from tick 260 and X is pressed at 300. Each mode has 61 pictures, ticks 240 to 360, every second tick.

- **The halves differ only where the rule engages.** In both modes they are identical through tick 260 and differ from 262 to 360 (50 of 61 pictures). The difference builds up over several ticks (14%, then 40%, 49%, 54%, 58% of pixels from 262 to 272), so the view eases. Cut 4's pair had 78% at 262: the step this park removes.
- **Before (frame off):** the player sits low; the pair row has their chest down to 0.925 of the height.
- **After (frame on):** the player stays whole and higher (chest 0.72 to 0.82), and the view leans toward the held bodies, then the target.

Stills in both modes (ticks 250, 260, 262, 264, 268, 272, 280, 300, 320, 330, 350, 360) and a GIF per mode are in `docs/camera/img/default-view-stack/w12-target-frame-keep/` (git-ignored: they show fighters). Cut 4's stills at 262 and 264, with the player off the picture, are in the `cut4-fault` folder there.

## The D-pad pick note

Taken: a D-pad pick skips the 10-tick dwell (`TARGET_PICK_DWELL`). Nothing is built for step 4 until Controls' actions land. Then the D-pad pick should come to the rig as a held pick with no dwell, through the same path a press uses (`_tgf_body`). The keep in this park applies to it unchanged.

## Can the lean jump in a tick in real play?

Rarely, and never in what I measured. With a scripted player in four 4000-tick Pile-On matches (seeds 39, 11, 21 and 7), the frame held a body on about 85% of ticks but never leaned: every held body was already inside the frame, so the new lead rule never fired. From the code:
- **Taking a new target:** its weight ramps at TARGET_RATE over 10 ticks, so the lean grows; it doesn't jump.
- **A launch:** the body moves continuously, so the lean follows continuously. A hit starting the flight can fire the rule for a tick, which only leaves that tick's change out of the lead.
- **The wrap seam:** distances are shortest-arc, so crossing it is continuous. The sign flips only at the antipode, where the body's framing weight is already 0.
- **What can jump:** a held body that leaves the set at once (out, `_F_out`, its share dropped that tick), or the sim moving a held body at once (a grapple's lock moves one 300 units). Those are eased now.

## Limits

- Frame off already leaves the band in plain play: the chest reaches 0.90 to 0.92 in the quiet rows, and 0.925 in the pair scene. That comes from momentum and is on main, outside this brief. The keep holds the band only while the frame moves the aim.
- Below the seat, the target 10 bh down never gets into the picture (the zoom floor). The frame leans toward it, and the player stays inside.
- One seed for the pair scene; the rows use two seeds for quiet and staged scenes for the rest.
- The real-play survey used a scripted pad, not a person; it never made the frame lean at all. A person who takes a target well off would.
- The scene still moves held bodies at once, a staging shortcut; both halves step a little on that tick (off 0.143 of the width, on 0.160).
