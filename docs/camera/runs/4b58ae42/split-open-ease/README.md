# split-open-ease: tried and stopped, not parked (main 4b58ae42)

Camera, 2026-11-30, the EP's brief: slow the new pane's chase when a split opens, keep the fighter in his pane, and check the flash reading on signaturedummy RIVAL normal. The brief said to stop and say so if this couldn't keep the fighter in view while slowing enough to matter. It couldn't slow enough to matter, so this is a record, not a park. Nothing here changes main.

## What the chase was (`opening-travel.txt`)

- When the split opens, each pane blends from the shared camera to its own: w = 1 - smootherstep(sep).
- At signaturedummy's opening (5005), the launched fighter's pane (pane 0) moved 0.016 to 0.039 of the width a tick, then **0.085 at 5011**, as the blend crossed its middle.
- The fighter is flying off at 0.03 to 0.05 of the width a tick. He is already at the screen's edge when the split opens: x 1253 to 1280 of 1280 at 5005 to 5008.

## The try (`split-open-ease.try.patch`, against 4b58ae42)

- **What it does.** Each tick the pane's aim heads straight for the opening's own, from last tick's aim. Its step may grow by at most 0.0015 of the width a tick, up to 0.045, and it never brakes a faster pace it already had.
- **Never losing the fighter.** When the held aim would bring his chest within 4% of his pane's edge (the screen's or the divider), it goes the least further that keeps him in.
- **When it applies.** Openings only, with no shot, slam, cut-in, swing or fold.
- **Earlier cuts that didn't work:**
  - Holding the blend's weight carried the pane the wrong way when the shared camera moved. That was a 0.044 jolt in chase_rush.
  - Measuring against the drawn camera counted the blend's raw zoom.
  - Easing the soft catch's room changed nothing.

## Result

- **The pace at signaturedummy's opening:**
  - Main: 0.039 to 0.085 in one tick.
  - The try: 0.038, 0.056, 0.070, 0.075, then down. The peak is 12% lower and builds over three ticks.
  - The fighter stays in: 183 fighter-ticks outside the picture over the clip, against main's 186.
- **Flash, one guarded capture, below normal (`flash-signaturedummy.txt`):**
  - The try reads **3.5 / 4.5 / 3, FAIL**, the same as main.
  - The worst second's counted changes are the same, with 5013 moved to 5014.
  - **Why it can't help:**
    - 4987 to 5007 come before or at the opening: the beam's brightening and the one view's calm pan.
    - The ease acts only from 5009.
    - The fighter's own speed sets a floor of about 0.07 a tick, if he's to stay in his pane.
- **Gates (`gates-partial.txt`, stopped once the flash said no):**
  - Passed:
    - chase_rush, cross_ko, cut_register, launch_shots and own_pane;
    - all of the struggle, swing, split and peak checks;
    - split_sweep at standard.
  - **flight_shots failed:** "reveal 6.0 s: a jolt of 0.093 (tick 205 pane 1: closing)". A hold cut off when the split turns to close lets go in one tick. That is fixable, but not worth it given the flash result.

## Main's own reading

The game code is unchanged from 23aa0098 to 4b58ae42 (docs and the prototype only), so main's reading is 23aa0098's: `docs/camera/runs/23aa0098/signaturedummy/`.
