# layout-calm-normal: the layout calm in a Pile-On with Reduce flashing off too (park, not landed)

**The fault.** With Reduce flashing off, `pileon-scatter-night-2p` failed at every size: 2.5/4 at 960x540 and 3.5/4 at 1024x768 (full/half scale).
- The held-camera retake put it on the camera: 1.5 and 0.5 with the camera held. Scenery alone read 3 in the failing seconds (ticks 97 to 210).
- With Reduce flashing on, the clip passes.
- The camera's seven reduced-mode limits were each forced on alone with the effects left normal. Only one moved the clip: the layout calm (`reducedLayoutCalm`, on in Orb's state). Alone it took the clip to 1/2 and 1.5/1.5. The other six each read the baseline to the digit.

**What the calm does there.** In the clip's own scatter scene, played headless with Reduce flashing off (`render/tools/two_player_read.gd`'s scene and pads), the split opens and closes at the same moments either way. The difference is the divider:
- Without the calm, when the two cross while the split is open, the divider swings across the screen to swap their sides. Seeds 1 to 8 had 2 to 7 swings a match, each across the bright hill and the night sky.
- With the calm, the sides swap unseen once the panes are one view again: 0 swings.

**The change.**
- A new piece, `layoutCalmNormal` (`data/camera/swing.json`, off on main), read by `SplitRig.layout_calm_normal`.
- `_lc_on()` becomes `reduced_layout_calm and (flash_reduced or (layout_calm_normal and _horde))`. So:
  - the calm acts with Reduce flashing off in a Pile-On only, and only where `reducedLayoutCalm` is on;
  - never in a one-on-one;
  - nothing changes with Reduce flashing on.
- Camera only; nothing in the sim reads it.

**Files.**
- `layout-calm-normal.patch` (Camera):
  - `render/camera/split_rig.gd`;
  - `render/camera/tests/pile_calm_check.gd`, the rows below and a `--lcn` flag to run them alone;
  - `data/camera/swing.json`, the piece and its note;
  - `tools/schemas/camera-swing.schema.json`, its line (Tools' file, grant needed).
- `grant-tools-trial-row.patch` (Tools): the trial row `layout_calm_normal` in `tools/trial-switches.json`, last, which turns it on in Orb's state.
- `grant-netcode.patch` (Netcode): `layout_calm_normal` added to `net/tools/trial.gd` NOT_SIM. It's the picture only, and the trial lint wants every row known.
- All three apply to f06369b88.

**The rows** (pile_calm_check, `_lcn_rows`; Reduce flashing off, `reducedLayoutCalm` on in both arms):
- In the scatter scene, seeds 3 and 4, 1,500 ticks: the calm acts with the switch on and not off, and the open split never swings its divider.
- The negative control: with the switch off the divider does swing.
- Inert in a one-on-one: the same picture, tick for tick, with the switch on as off.

**Not covered.** `pileon-apart-night-2p` uses the calm 0 to 1 times a match, so this switch doesn't touch it. Apart is a separate read (Camera's queue).

Results: results.txt.
