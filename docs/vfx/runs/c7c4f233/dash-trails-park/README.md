# dash-trails: fast moves leave a record (option A)

VFX, 16 December 2026, for Orb's playtest item 1. Spec: `docs/ep/proposals/ground-speed-view-2026-12-16.md`, "Speed you can see". Built on b8cb321a1; both patches still apply on 82030d6ed (checked, not applied).

## What Orb sees

- **Your lunge in Pile-On, and the zip in Versus:** three solid copies of the pose you really had (the crouch you took off from, then two along the way), popping off back to front after you arrive; and a hard tapered tracer from where you left, pulled into you.
- **The one pack body about to hit you:** a short tracer behind it from its wind-up, one a player.

Everything is in the lane colour, opaque, behind the fighters, gone in hard steps, and drawn at the lowest picture quality too.

## Apply

| Patch | Owner | What |
| :--- | :--- | :--- |
| `apply.patch` | VFX | `render/vfx/dash.gd` and `dash_view.gd` (new), the shader's hard wedge, the hub, layer, shots view, ghost count, effects rows, `data/vfx/dash.json` and its schema |
| `grant-tools-schema.patch` | Tools | the schema's row in `tools/schemas/map.json` and four cases in `tools/fixtures/cases.json` |

No Animation patch is needed: the copies are the ten capsules the pane already draws (`AnimCapsules`).

## Switches

`data/vfx/dash.json` `switches`: `copies`, `tracer`, `threat`, all on. To try them, `--dash=` or `?dash=` with `off`, `all` or a list, only where the game honours its bypass words. There is no developer key yet (that is `main.gd`).

## A fault found by the EP's gate, fixed

The first cut failed `determinism --intro` for seed 2 from tick 60. Cause: the module read each player's zip state every tick with `DirZip.read`, which sizes the fighter's hashed integers (`DirZip._size`) if the sim hasn't. The sim-alone run never called it, so the rendered runs' hash moved. The module now skips the read while `f.act.dirI.size() < DirZip.END` (a fighter whose zip integers are unsized has never zipped), and a new effects row consumes a tick with the trails on, on a fresh match whose integers are emptied, and checks they stay empty and `SimHash.stateHash` does not move. The same trap sits in any view that calls `DirZip.read`, `zipping`, or another `_g` getter; the EP is asking the owner whether the read should stop sizing.

## Two changes beyond the trails

1. **The thin outline after-images of a lunge are no longer drawn.** With the copies they would pass the limit of five ghosts a fighter.
2. **A counting fault is fixed.** The pack's after-images were charged to your five ghost places. In Pile-On that starved your other ghost effects (the heavy's stack, the zip's smear), so those now show more often.

## Checks

| Check | Result |
| :--- | :--- |
| `effects_check`, main's settings and Orb's (again after the last data change) | 1414 ok, 0 failed, 0 script errors in each |
| `hash_check` (default seeds) | passed |
| `after_check`, `determinism`, `drawn_place_check`, `capsule_check`, `match_recorder_check` | passed |
| `tools/validate.js` and its self-test (with the grant) | 0 errors; 10609 of 10609 |
| `determinism --intro --seeds=2 --ticks=900`, `--intro --seeds=12345,4,2 --ticks=900`, plain `--seeds=12345,4` | passed (the EP's gate failed seed 2 from tick 60 on the first cut) |

## Look gate

`docs/vfx/img/dash-trails/` (git-ignored: fighters). Before on the left, after on the right, web build in Orb's settings, scripted Pile-On, seed 1, Reduce flashing on: `final-noon-lunges.png` and `final-night-lunges.png` (the same four frames, ticks 56, 62, 68, 106: two lunges), `final-noon-incoming.png` (the pack's tracer, ticks 84 and 122). **No picture of the Versus zip:** an AI-against-AI match in Orb's settings has computer seats that never lunge or zip, so both builds came out identical. The zip is covered by the effects rows (a real zip leaves one record on its way in and one on its way out) and nothing else.

## Flash

Analyser, 960x540 full size and the half-size default, 1500 ticks, before and after, one capture at a time. All pass.

| Clip | Before: general / area-15% | After: general / area-15% |
| :--- | :--- | :--- |
| Noon, normal | 1.5 / 1.5 | 1.5 / 1.5 |
| Noon, Reduce flashing | 1.5 / 2 | 1.5 / 1.5 |
| Night, normal | 1 / 2 | 1.5 / 2 |
| Night, Reduce flashing | 1 / 1.5 | 1.5 / 1.5 |

**The margin, and the dimmer trail.** The first build (copies at the lane colour, a bright tracer core) read 2.5 on the noon Reduce-flashing clip, the limit; before it read 1.5. Each of the three parts alone read 1.5, the player's two together read 2.5 (the pack's tracer made no difference). 200-tick clips of that stretch with the data changed:

| Change | Noon Reduce flashing |
| :--- | :--- |
| none (copies `copy_dark` 0.18, core lightened 0.25) | 2.5 |
| thinner tracer (17 to 12) | 2.5 |
| shorter life (hold 2, pop 2, retract 3) | 2.5 |
| **dimmer: copies darker (`copy_dark` 0.35), no lightening of the tracer core, core thinner** | **1.5** |
| two copies instead of three | 1.5 |
| shorter life, dimmer and two copies | 2.5 |

The dimmer one is in the data now, and the table of four clips above is on it (the variant table is 200-tick clips of the first build with one change each). It keeps three copies and the read in the stills: the copies are darker silhouettes of your own pose, the tracer is the lane colour alone. Two copies would also do; the stand-in's spec names three. A shorter trail did not help. The reading is a threshold that tips on a little brightness over dark sky while the camera pans, not a steady function of size: I would read it again after any later change to the trail or the camera.

## Cost

Script side, headless, a two-player Pile-On (up to six pack bodies), 5400 ticks: with records up, the view takes 0.13 ms a frame on average and 0.28 at the 95th percentile; the module 0.02. At most 256 quads, in one MultiMesh of its own. The drawing and the browser were not timed. Timed on a PC the other sessions were also using: ratios, not figures.
