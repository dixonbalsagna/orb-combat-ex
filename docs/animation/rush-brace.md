# The braced stop at the end of a rush (Animation, 2026-12-18)

Owner: Animation. From the EP's attack-polish brief (Orb's 15 December playtest: "more polish needed on attacks") and VFX's Land step (`docs/vfx/speed-effects-options.md`: "a sharp stop, a braced pose"). Render only: no sim state, no contact tick, no hash moves. Switch `RenderAnim.rush_brace`; `--no-rush-brace` is the before; data `data/anim/agency.json` `rush_brace`, schema in `tools/schemas/anim-agency.schema.json`.

## What the player sees

A lunge (the seat's press at a pack body or a rival from range, or a zip that ends at a blow) used to arrive in the blow's own pose with the legs where the flight left them. Now on the arrival tick the legs, the pelvis and the lower back snap to the fighter's own braced stop, hold for 4 ticks under the blow's contact and let go over 4:

- on the ground, the skid-in pose of the air brake's landing (`ax.land_p.hold`, `ax.land_r.hold`): the lead foot dug in behind, the weight low over the bent knee;
- in the air, the air brake's plant (`ax.plant_p.hold`, `ax.plant_r.hold`): the weight dropped, one leg thrown out ahead, the other knee bent behind it.

No new pose was authored: both are the brake's, per fighter (the Protagonist's open blades, the Anti-hero's fists). The arms are not taken: the blow's own limb is the contact solve's.

Measured on a staged lunge of the first seat at a body 300 units off, on the ground: the pelvis sinks 6 units (32 to 26, about a fifth of its height) on the arrival tick and is back by 9 ticks after. The contact solve is whole on the landing tick, as before.

## How

`AnimFighter._brace_layer(end, dur, T)`, called just before the contact solve (5b): the blow's own pose keys are laid before it, so a brace put on earlier was laid over by them. The rush beat's end is read in `_exchange_layers`' rush loop (`_rb_end`, `_rb_dur`); a rush shorter than `min_ticks` (4) is not a travel to brace from. The ground or air pose is picked by the hover weight (`_air_w` over 0.3).

## Data (`agency.json` `rush_brace`)

`enter_ticks` 1 (a sharp stop), `hold_ticks` 4, `exit_ticks` 4, `w` the share of the pose, `hips_w` the share of its hips (the sink), `min_ticks`, `bones` (pelvis, both legs, `spine_1`), `fighters` by roster id: `ground` and `air` pose ids.

## Checks

`_test_rush_brace` (push set): switched off nothing is braced; on, the pelvis sinks 4 units or more on the arrival; it has let go by 9 ticks after; the contact solve is whole on the landing tick either way; the staged blow is a lunge.

## The kept poses (for VFX's copies; `RenderAnim.rush_ring`, `--no-rush-ring` is the before)

`press_pose(back)` handed VFX the last solved poses only while a styled blow played or a zip flew, so a lunge in Pile-On (a rush with no zip) had none, and VFX's copies along the path had nothing real to draw. The ring (`press_ring`, 12 poses or 0.4 s) is now filled during any rush too: each entry is the solved `q`, `hips`, `root_off`, the fighter's world position `pos` and `vface`. `press_pose(0)` is the newest, `press_pose(4)` the fifth back: five real poses a tick apart. It costs one copy of the 27 bones a tick while a rush flies. `_test_rush_ring` (push set): five poses are kept from the sixth tick of a lunge's flight, in time order, strung along the path (the oldest and newest 4 units or more apart on at least half the ticks); with the switch off a flight keeps next to nothing.

## What VFX reads (2026-12-18, VFX's three asks)

- **The kept poses as capsules.** `AnimCapsules.read_kept(view, entry, cam_basis, globe_r, out)`, `entry` one of `RenderAnim.fighter(S, f).press_pose(0)` to `(4)` (newest first; `press_ring.size()` says how many there are). It fills the same `Caps` as `read_slot`: `anchor`, `seg[10]` (ax, ay, bx, by, offsets from the anchor in the camera's right and up), `rad[10]`, `box`, `a[10]`, `b[10]`. The offsets are the body as that tick solved it, through the view's own transform: place the copy by moving it from `out.anchor` by the entry's `pos` less the fighter's now (VFX's own mapping, as the copies use today). The entry also carries `tick` (the sim tick it was solved on; -1 only if recorded by a caller that did not pass one), `T` (seconds), `vface` (compare with `AnimFighter.vface`: a copy that faced the other way is mirrored, skip it), `q`, `hips`, `curl`, `root_off`. Checked: an entry made of the pose he has now reads within 0.05 units of `read_slot` (`capsule_check.gd`).
- **The brace cue.** `RenderAnim.fighter(S, f).brace`: `on` (true from the arrival until the stop has let go), `w` (the share now), `end` (the rush's end, seconds) and `tick` (the sim tick of the arrival, -1 until it has come). `tick` is the blow's landing tick (`_test_rush_brace`: within a tick). `{}` before the first brace.
- **The switches.** `RenderAnim.rush_brace` and `RenderAnim.rush_ring` (static, default true; `--no-rush-brace`, `--no-rush-ring`). Present and on: `"rush_brace" in RenderAnim` is not valid for static vars in GDScript, so read the variable under `RenderAnim.get_script().get_script_property_list()`, or simply read `RenderAnim.rush_brace` once both parks have landed. With `rush_ring` off, `press_ring` is filled as before (styled blows and zips only).

## Not done

- A braced pose of its own. The brake's poses were authored for a brake; if the stills do not read, a wave with a dedicated stop is the next step.
- Stills at the Pile-On camera show the stop small (the striker is about 100 px tall); it reads at the sink and the leg set, not as a new silhouette.
