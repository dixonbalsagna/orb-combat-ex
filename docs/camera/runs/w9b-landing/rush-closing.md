# rush-closing: the picture eases back onto its aim when a split opens or closes

Built on main fdc0ed4dc. One file: `render/camera/split_rig.gd` (Camera's own). Apply from the repo root with
`git -c core.autocrlf=false apply docs/camera/pending/rush-closing/rush-closing.patch`.

## The jolt

`launch_shots_check` fails AI fights 1 and 3 of the energy model on the old opening (touchClear 0), with release
jolts of 0.059 and 0.078 of the width against 0.05. On the shipping opening those fights pass, so the jolt is
latent there but the mechanism is the same.

The cause:

1. During a blow's hit-stop the fighters freeze for about 3 ticks.
2. A pane on the mass path keeps coasting, about 80 units past its aim.
3. When the split then starts to open or close, the mass stage switches off (it runs only at sep 0 or 1).
4. With the stage off, the pane's picture is set to its aim in a single tick. That is a jump of 0.054 of the width, then 0.024 back on the next tick.

## The fix

The stage still lets go during the opening or closing, but the offset is no longer dropped. It is eased out instead
(`_mass_ease_out`):

- The offset keeps the velocity it had relative to the aim at the moment the stage let go.
- Each tick that velocity changes by at most MASS_ACC.
- It brakes in time to land on the aim. This is the same law that lag-in-pane's ease uses.
- The offset never strays further than MASS_DEV from the aim.
- The aim's own motion passes through unchanged, whether it comes from the split's blend or from a rush that carries on after the hit-stop.
- Once the picture is back on its aim, the ease stops.

It doesn't apply to building sends, their stage relays or hand-overs (those have their own eased step), reduced
motion, the intro, cuts, slams or overlays, exactly as with the stage itself. No new numbers.

## Proof (scratch trees: rj = fdc0ed4dc, rjf5 = rj + the patch)

| | main | fix |
|---|---|---|
| launch_shots AI fights on the old opening (3 fights, 3600 ticks) | 2 failed (0.059, 0.078) | 0 of 390 failed (fight 3 release 0.036, fight 1 0.031) |
| camera suite, 20 checks as CI | | all pass (launch_shots 1081, swing_read 14420, chase_rush 254, split_sweep passed) |
| Rendering's gates, 25 plus horde_draw_check | | all pass (see below) |

`feet_check --size=big --split` failed once in the gate run, while the machine was loaded (seed 8: 41 over 8 units,
worst 29.1). Run alone on both trees, it gives identical numbers on each: passed, 35 of 1253 over, worst 24.0,
seed 8 at 28 over and worst 11.2. It's the same as main, not the fix.

The two-fighter ratchet is ok. Records are in `docs/camera/runs/fdc0ed4d/rush-closing/results.txt`.

## Where it engages in the page's AI matches

From flash_worst `--only=ai`, with a print at each ease's start:

- Seed 4: 51.05 s. The split opens, both panes 9 units off.
- Seed 39: 14.30 s. The split opens with the panes 61 and 59 units off; the closing follows at 15.5 s.
- Seed 106: 13.7, 33.4 and 55.5 s.
- Seed 104: none.

The ease also engages on the shipping opening. It is visible there only as a smooth settle where there used to be a
snap of a few units.

## Look gate

Web exports of rj and rjf5 were captured with run-pixels: ai-39, `--skip 820 --ticks 140`, both modes. The flash read passes on both sides and is the same: 1.5 / 1.5 / 0.5 in each mode.

The halves differ only where the ease engages, identically in both modes:

- Frames 38 to 51 (ticks 858 to 871): the split opens.
- Frames 118 to 137: the closing.

Side-by-sides (main left, fix right) are in `docs/camera/img/default-view-stack/rush-closing/` (git-ignored): stills at 38, 41, 44, 120 and 128 plus a GIF, normal and reduced.

What to look for:

- **Main, frames 38 to 41.** The left pane jumps about 45 px, taking its fighter from half off the pane's edge to well inside in one move.
- **Fix, same frames.** The pane slides there over about six frames. The fighter sits at the edge for those frames, but he's never further out than on main.
- **Closing, frames 118 to 137.** The fix's panes land on the same picture without the snap.
