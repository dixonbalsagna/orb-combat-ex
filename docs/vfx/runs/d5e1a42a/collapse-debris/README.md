# Park: collapse-debris (VFX, 2026-12-19)

Orb's playtest of 19 December (shots 6 and 17): a tower sinks in half a second and reads as culled. Rendering rebuilds the fall; this is its debris and dust, and the schedule both read. Design and numbers: `docs/vfx/collapse.md`.

## What is in the park

| File | What |
|---|---|
| `apply.patch` | 9 files, VFX's own: `render/vfx/collapse.gd` and `collapse_view.gd` (new, with their `.uid`), `vfx_hub.gd`, `vfx_layer.gd`, `tools/effects_check.gd`, `data/vfx/collapse.json` (new), `tools/schemas/vfx-collapse.schema.json` (new) |
| `grant-tools-schema.patch` | Tools' two files: `tools/schemas/map.json` (the new data file's entry) and `tools/fixtures/cases.json` (four cases) |

Both `git apply --check` clean on the HEAD named below.

## What it does

- `VfxCollapse.plan(height, width, delay, away)`, VFX's to own (Rendering's answer through the EP): `{dur, lean_dir, tiers: [{y0, y1, brk, land, lean}]}`, top first, 1.5 s for a house to 2.0 s for a tall tower, with `VfxCollapse.G` 1,000 (their ROOF_FALL_G). Rendering reads it.
- As each tier breaks, facade slabs in the building's wall tones tumble off; as each lands, flat solid cel puffs roll out along the ground. Nothing has alpha: slabs lie a moment and go in one step, puffs shrink to nothing.
- Caps for Pile-On: 8 collapses, 360 slabs, 150 puffs; the oldest gives way. A building in front of the fighters' line keeps small dust.
- **Switch.** `VfxHub.collapse_on`, false. Rendering's park sets it from `data/render/collapse.json` `enabled` in `planet_view`; until then nothing changes on screen. `?collapse=1` / `--collapse=1` tries it on a local page.
- A falling building's sim `debris` and `dust` events are not drawn as well while it is on; with it off, today's behaviour is as it was.

## Look and flash

Orb's state, the flash set's `collapse` scene (seed 1, planet 7, noon), one build, the word `?collapse=1` against `=0`. 960x540 and half size, one clip at a time, below normal priority; general / area, limit 2.5.

| Clip | Mode | Off (today) | On |
|---|---|---|---|
| collapse | normal | 1.5 / 1.5 | 1.5 / 1.5 |
| collapse | Reduce flashing | 0.5 / 1.5 | 0.5 / 1 |

All PASS. Stills (git-ignored) `docs/vfx/img/collapse/tower-mid-fall-446.png` and `-480.png`: today beside the slabs tumbling where the tower was. No dissolve, fade or marker: every piece is solid.

The first cut's dust came out as big round balls over the foreground; the puffs are now smaller (22 to 66 units), flatter (0.62) and more of them. In this scene the fallen tower's base is below the frame, so the stills show little dust.

**The stills are of my part over today's half-second sink**, because Rendering's collapse does not exist yet: the tower is gone before most of the slabs have fallen. What they can show is the slabs and the dust; how it reads as one collapse is a look gate to run when their park is in, and I will run it then.

## Checks

On a scratch tree of HEAD plus both patches: `effects_check` passes in main's data and in Orb's state (1460 ok, 0 failed, 0 script errors); `determinism --intro --seeds=12345,4,2 --ticks=900` (Orb's state) passed (computer against computer; the switch is off there); `node tools/validate.js` 0 errors and `--self-test` 10715 of 10715 with the grant; content screen exit 0. Not run: `hash_check` and the render gate set, which the EP runs.

Cut and apply-checked on `54506227e`.

## Left open

- The house: the capture's scene fells towers, not houses, so the house schedule is covered by rows only until the look gate with Rendering's fall.
- Orb's shot 24 (rubble in long strips) is Rendering's heap, not this.
