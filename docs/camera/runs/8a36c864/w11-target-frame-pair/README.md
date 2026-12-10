# w11-target-frame: the look pair with the inputs drawn

Camera, 2026-12-09 evening. Main 8a36c8644.

**Builds.** Two scratch web exports, both with the kept target on: `pr_b` (frame off) and `pr_a` (`pieces.hordeTargetFrame` on). Seed 39 Pile-On, the scratch page word `horde` (seat 0 played, seat 1 away).

**Input drawing.** Tools' clip kit on main (`tools/clips/make.mjs`: the guarded launcher, one tick a picture, the hook's pad log, the button strip under the picture; `encode.py` draws it). A scratch driver (`rec.mjs.txt`) calls the kit's own functions so it can record both modes (the kit's recipes record normal only). Each mode is recorded one at a time, then composed side by side (`sbs.py.txt`), with a label band above the pictures and nothing over them.

**Stills and GIFs.** In `docs/camera/img/default-view-stack/w11-target-frame-pair/` (git-ignored: they show fighters). `v1-opening/` is the first try; `v2/` is the pair.

## v1: cut 2's staged scene. Not usable

- The strip works: the stick is drawn pushed from tick 60, and X lights blue with "tap" at 102 (`v2/strip_zoom.png`).
- **The scene doesn't show the rule:**
  - its ticks (60 to 140) sit inside the opening keep (the first 3 s centre the pair);
  - the stick's would-be pick was two other pack bodies on the line, and the press landed on one of them;
  - the staged body rose about 12 bh off the line.
- The halves differ (68 of 91 pictures, from tick 62), but the staged body is never in either picture. The headless probe (`tf_stage_probe.gd.txt`) confirms all three points.

## v2: restaged (`scratch-page-word-staged-v2.diff.txt`)

- The stick is held from tick 260 and X is pressed at 300, after the opening.
- The last pack body is held 14 bh in front; the rest of the pack is held 35 bh behind, so the line is clear.
- Headless, at 14 bh: the stick picks the staged body, the press lands on it, and it is out of the picture 16 ticks of 81 with the frame on against 46 off.
- In the web build: the halves differ on 50 of 61 pictures (ticks 262 to 360), in both modes.

**Finding: the frame-on half looks worse.**
- From about tick 264 the frame-on picture pulls up toward the target, which floats above the line in the web match.
- The player is pushed to the bottom edge: cut off at 264, 272, 320 and 328, and low to 360. At 330 only the head shows.
- The target is a sliver at the top-right corner until about 336.
- The frame-off half keeps the player in the lower middle the whole time.
- **The cause:** the target's held weight pulls the one view's vertical focus. When the span can't fit, nothing puts the player first, so the player's chest goes past the one view's bottom keep (`VKEEP_BOT`).
- The headless rows never had a target well above the seat, so none of them caught it.

## Limits

- One seed and one staged scene. The staged body's float upward may be a staging artefact, but a target high above the seat is reachable in play (fliers, launches). How often play hits this hasn't been measured.
- The clip is unfit to show Orb: it shows the fault, not the rule.
