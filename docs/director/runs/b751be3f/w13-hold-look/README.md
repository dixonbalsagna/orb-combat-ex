# w13-hold-look: the look pair for hold to go

Encounter, 2026-12-10. Main b751be3f0. Records only: **no park**. The pair needed no data or code change, so `docs/director/pending/w13-hold-look/` was not made.

## Builds

Two scratch web exports of b751be3f0. Both have the kept-target trial row applied by Tools' own `applyRows` (the same as `desktop-local-build.mjs --trial kept_target`), which turns on four keys:
- `target.enabled`
- `switches.hapticTarget`
- `pieces.hordeTargetFrame`
- `features.target_tap_live`

The two builds:
- **before** (`w13b`): `target.hold.enabled` false (main's value);
- **after** (`w13a`): `target.hold.enabled` true.

Checks on the builds (`builds-readback.txt`, `export.txt`):
- The two trees differ in that one key only (`diff -r`).
- Read back out of each built pack: the trial row is on in both (Tools' `readBack`), and the hold is false in one and true in the other.
- Each export had its own TEMP, no `tmpproject` line, and Tools' export guard found no problems.

Both trees also carry two scratch-only pieces, not parked:
- the `holdgo` page word in `render/tools/flash_capture.gd` (`scratch-page-word.diff.txt`);
- the staged scene, `zz_h13stage.gd`.

## The scene (`zz_h13stage.gd.txt`)

Seed 39, Pile-On. Seat 0 is played by the scene's intents; seat 1 is as Camera's look pairs had it.

| Tick | What happens |
| --: | :--- |
| 250 | The last live pack body (M) is set 1.5 bh in front of the player and the rest of the pack 40 bh behind, all reeling. No blow fells them (their worth is held up, a staging shortcut, so the target stays). |
| 256 | X is tapped: M is hit and becomes the target (said press). |
| 290 | M is set 25 bh in front. The target is kept (the leash is 30 bh). |
| 300 to 350 | X is pressed and held. **Row A: a flight that lands its blow.** |
| 380 | M is set 25 bh in front again. |
| 390 to 440 | X is pressed and held. At 408 a pack body set 1 bh behind the player strikes him (`DirHorde._strike`, as horde_check's T16 hit row does). **Row B: a flight ended by a hit.** |

**Row C (press down, then hold, to the partner) isn't in this build.**
- The partner action is the D-pad's down in Controls' parked `w12-target-actions`, which is held until after Orb's co-op test.
- Even with its switch on, that park records the partner press and does nothing with it until step 6.
- Nothing on main or in the trial takes a partner as a target, so there is no row to stage.

## What each half does

These are the web pages' own events and stage rows (`results.txt`). They match the headless probe one tick later, because the page counts from 1.

**Before:**
- The presses at 300 and 390 swing at the air.
- The player stands with X held.
- The hit at 408 lands where he stands.

**After, row A:**
- The press at 300 swings at the air, then the hold counts 10 ticks.
- He flies from 311 (cue `horde_hold` go, "target"; feed "HOLDS TO GO").
- He reaches lunge reach at 322 (stop, "arrived").
- The lunge's blow starts there and lands on M at 348, with no whiff.

**After, row B:**
- He flies from 401.
- The hit lands at 408, and he doesn't move after that tick.
- The flight stops at 409 (stop, "hit").
- X stays held to 440 with no flight again.

## The pair

Recorded with Tools' clip kit (`tools/clips/make.mjs`): the guarded launcher, one tick a picture, the hook's pad log, and the button strip under the picture.
- The strip shows X lit with "tap" at 256, and "hold" from 300 and from 390.
- 111 pictures a mode: ticks 240 to 460, every second tick.
- Each half and mode was recorded alone, one browser at a time.
- The halves are composed side by side with a label band above, and nothing drawn over the pictures (`h13_sbs.py.txt`).

What the pixels say (`results.txt`):
- **The halves are pixel-identical from 240 to 310** (36 pictures) in both modes.
- **They differ from 312 to 460** (75 of 111), starting at the flight's first step on screen. Nothing differs before the rule engages.
- **The difference builds up over several ticks:** 3.9, 18.2, 31.0, 37.6 and 42.6% of pixels at 312, 314, 316, 318 and 320. The view eases with the flight; there is no step.
- **Reduced against normal**, each half: at most 0.54% of pixels differ. This scene has no flash of its own beyond the hit flashes.

## How it looks (the after half, both modes)

- **The flight.** The fighter glides straight at his target in his standing pose. Behind him are the game's rush afterimages: the sim's `after` events, at most five thin outlines (Legal's m12), the same trail a lunge has. Where the ground rises he climbs with it (row B). In reach, the lunge takes over with its own dive pose, and the blow lands with the usual hit flash.
- **The hit.** The flight stops dead on the hit tick, with the player's usual hit flash. The trail's last outlines are gone within five ticks.
- **The target.** In both halves, the target 25 bh off isn't in the picture during the hold's flight (the kept-target frame is on in both). It comes into the picture during the lunge, from about tick 336.
- **Nothing new is drawn:**
  - no dissolve, fade, blur or marker over a fighter;
  - the off-screen pointers (1, 2, 3) and the hint box are the HUD's own and the same in both halves.

## Camera (the headless rig, `zz_h13probe.gd.txt`)

The same scene, with the target frame on as in the trial:
- No cut in either half.
- With the hold on, the largest step a tick is 0.048 of the width in row A and 0.045 in row B; the largest jolt is 0.012 and 0.022.
- Camera's limits for a rush are 0.30 and 0.10 (`target_frame_check`).
- With the hold off, the steps are 0.023 and 0.002.
- The largest jolt anywhere (0.094 at 252) is the staging's own move, the same in both halves.
- In the web after half, the drawn camera eases out after the hit stops the player: 74367, 74307, 74236, 74168, 74111, 74065, 74031.

## Flash

**The collapse clip** (`check-clip --clip collapse-normal,collapse-reduced --jobs 1`, 1024x768): the after build, and then the before build for comparison.

| Clip | After (hold on) | Before (hold off) |
| :--- | :--- | :--- |
| collapse-normal | primary 3, area-15% 3.5, 2 s memory 2.5: not PASS | primary 3, area-15% 3.5, 2 s memory 2.5: not PASS |
| collapse-reduced | primary 2.5, area-15% 3.5, 2 s memory 2.5: not PASS | primary 2.5, area-15% 3.5, 2 s memory 2.5: not PASS |

The numbers are identical with the hold on and off. The collapse scene is AI against AI, not Pile-On, so the hold cannot run in it.
- Main without the trial wasn't measured. The trial's four keys act only in Pile-On.
- VFX's biome-fx park (2026-10-30) recorded the same collapse-normal numbers (primary 3, area-15% 3.5) on its base, and Tools' candidate rehearsal notes the flash nightly is red on main. This is a baseline matter, not this switch (`collapse-after.txt`, `collapse-before.txt`).

**The staged clip's own halves**, through Tools' analyser. This isn't a gate clip: it's a looping GIF with one picture every second tick.
- Whole clip: the after half reads 1.5 in both modes (pass). The before half reads 2.5, and 3.5 with the 2-second memory.
- Split, in normal mode:
  - The part both halves share, 240 to 310, reads 2.5. It is pixel-identical in both, and its jumps are the staging's own (at 252, 41% of the picture changes in one step).
  - The rule's part, 312 to 460, reads 0.5 before and 1.0 after. Both pass.

## Verdict

**The pair passes: target.hold can go on in the kept-target trial build as far as the look goes.**
- The halves are identical to the pixel until the rule engages, and differ from the flight's first drawn step on, in both modes.
- Nothing new is drawn: the flight uses the rush afterimages the game already has, with no dissolve, fade, blur or marker.
- The camera eases: no cut, the steps are inside Camera's rush limits, and the difference builds up over several ticks.
- Flash: the hold's own part of the staged clip reads 1.0 against 0.5, both passing. The collapse clip reads the same with the hold on and off.

Two notes for the EP, not gate failures:
1. The flight is an upright glide with the trail, not a dive. A flight pose would be Animation's.
2. With the target 25 bh off, the target isn't in the picture during the hold's 11-tick flight. It comes in during the lunge.

## Limits

- One seed, staged. Bodies are moved at once and held reeling, no blow fells them, and the hitter is put behind the player just before it strikes.
- The flight is short here: from 25 bh to 17.6 bh, 11 ticks. The lunge's reach is 17.8 bh, so the hold flies only the gap past it.
- The pose is an upright glide. A flight pose would be Animation's call; it's a note, not a gate rule.
- The stills and GIFs show fighters, so they are in scratch only, not in the repo: `docs/director/` has no git-ignored image folder.
