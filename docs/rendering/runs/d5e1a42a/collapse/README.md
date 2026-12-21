# Park: collapse (Rendering, 2026-12-20)

Orb's playtest of 19 December (shots 6 and 17): a felled tower sank straight down in half a second and read as culled. With this park on, a fallen building comes down in pieces on VFX's schedule, with VFX's chunks and dust (`docs/vfx/pending/collapse-debris`) keeping time with it.

## What it does

- A building that falls (the sim's `building_fall` event) takes VFX's plan, `VfxCollapse.plan(height, width, delay, away)`: tiers top first, 1.5 s for a house (2 tiers) to 2.0 s for a tall tower (up to 6), `VfxCollapse.G` 1,000.
- Each tier breaks at its time. It drops under G and tips away from the blast about its bottom edge on that side, then is gone as it lands on World's heap. Its windows and damage go with it as they were drawn.
- The part below the broken tiers stands whole. It is cut off (not squashed) at the top of the highest tier still standing, and is cut lower as each tier breaks.
- The tiers in the air are drawn from a pool of the building shader's own instances: 48 behind the fighters' plane and 12 in front (`RenderLook.COLLAPSE_POOL`, `COLLAPSE_POOL0`), enough for eight towers at once. Past that a tier is not drawn, but the standing part still comes down.
- Read only: it reads the sim's event and writes nothing.
- **A rollback** that undoes a fall (online: the restored state has the building standing; a re-run's events never reach the picture) ends it: the next frame the building is whole, no tier left in the air. The same now holds for today's sink with the switch off (`planet_view._set_building`'s implode branch ends on `b.alive`). Before, a rolled-back fall went on sinking for the rest of its half second, then popped back up whole.
- **Switch.** `data/render/collapse.json` `enabled`, false on main. It is the `building_collapse` trial row. `main.gd` sets `RenderCollapse.on` from it, and VFX's `VfxHub.collapse_on` with it, so the building and its chunks and dust are on or off together. VFX's word `?collapse=1` / `--collapse=1` (=0 off) tries it on a local page. With it off, nothing changes: today's half-second sink.

## Files

| Patch | Files |
|---|---|
| `apply.patch` (Rendering's, 8 files) | `render/core/building_collapse.gd` (new, `RenderCollapse`, with its `.uid`), `data/render/collapse.json` (new), `render/core/planet_view.gd` (the fall, the pool, `_coll_tiers`, `_tier_texels`, `_coll_end`; the sink's rollback end), `render/core/look.gd` (the pool sizes), `render/core/main.gd` (the switch), `render/shaders/building.gdshader` (a tier is drawn as it stood: `INSTANCE_CUSTOM.w` 2), `render/tools/shape_check.gd` (collapse rows) |
| `grant-tools.patch` (Tools', 4 files) | `tools/schemas/render-collapse.schema.json` (new), `tools/schemas/map.json` (its entry), `tools/fixtures/cases.json` (3 cases), `tools/trial-switches.json` (the `building_collapse` row) |
| `grant-netcode.patch` (Netcode's, 1 file) | `net/tools/trial.gd`: `building_collapse` in `NOT_SIM` (render only) |

All three are cut against VFX's collapse-debris park on the stepped-build tree, and need VFX's park first (`VfxCollapse`, `VfxHub.collapse_on`). Apply order: VFX's `apply.patch` and `grant-tools-schema.patch`, then these three. Checked (`git apply --check`, then applied) on HEAD `522bf5ea4` with World's heap-records, my unlanded parks through the stepped build, and VFX's two.

## Checks

On the tree (stepped build + VFX's two patches + these), in main's data and in Orb's state:

- `shape_check`'s new rows pass in both states. A tower 4,875 high comes down in 6 tiers over 2.00 s. Its standing part is drawn cut at 4,100 of 4,913 just after the first break, and lower tier by tier, never higher. A house 301 high comes down in 2 tiers over 1.50 s. Each tier in the air drops and tips away from the blast, something is still drawn past half a second, and nothing is left and the pool is given back by the plan's end. The control (off) is today's sink.
- `shape_check`'s rollback rows pass in both states: the tallest building falls, and 2 or 18 ticks on the sim stands it up again. With the collapse on and off, the next frame it is drawn whole at its old top (4,913) with nothing of the fall left. Without the sink's fix, the off rows leave it sinking (a scratch probe: 4,928, then 3,021).
- Every render gate passes in both states, as do drawn, determinism (default and `--intro`), effects_check, dev_keys and horde_draw. In Orb's state the two exceptions are already there on main: crater_still's edges at 14.44, and dev_keys' F6 row (answered by the gate-rows-orb park).
- CI's data job: 41 of 41. Content screen: exit 0.

## Look

Orb's state, the flash set's `collapse` scene (seed 1), one web build, the word `?collapse=1` against `=0`. In Orb's state the tower that comes down in view is the third staged blast's: it falls at tick 393. Read at ticks 301 to 600, which hold that fall (ticks 1 to 300, the nightly's window, hold no fall in view in Orb's state). 960x540, one capture at a time, below normal priority. Readings are general / red / area / 2 s memory, the gate 2.5; the worst of scale 1 and 2 counts.

| Mode | Off (today) | On |
|---|---|---|
| Normal | 2.5 / 0 / 2.5 / 1 | 2.5 / 0 / 2.5 / 1 |
| Reduce flashing | 0.5 / 0 / 0.5 / 0.5 | 1.5 / 0 / 1.5 / 1 |

All PASS. Normal is unchanged at its worst. Reduce flashing rises by one change, from 0.5 to 1.5, still under the gate. The cause is the tower itself, close to the camera. A falling tier's dark mass passes over its lower part (window tick 121), then the cut drops and uncovers the bright water below (123 to 124). With the collapse off, the same reveal is a single change, because the tower sinks whole. Nothing in it is a light or a flash: it is the building's own mass moving. If the EP wants Reduce flashing back at 0.5, the lever is the fall's pace in that mode (a slower drop), not a fade.

Stills and side-by-sides are in my scratch, because they show fighters.
- The side-by-side at ticks 400, 412, 424, 450 and 490, both modes (today left, the collapse right).
- The dense stills, every 6 ticks from 396 to 534, on and off.

What they show:
- With it on, the tower is still standing in tiers at the moment the old sink has removed it (424). The top breaks first, each tier drops and tips away from the blast, and the part below stands with its top cut, lower tier by tier, until the last tier lands at about 498.
- The tiers keep their windows and broken facades.
- The fighters stay drawn in front of it.
- No fade, dissolve or blur: each tier is solid until it lands and goes in one step.

## Left open

- The pool is the building shader's own instances, so a tier is the body's box (no taper or lean of its own). A tower drawn tapered comes down as straight-sided tiers.
- Debris that stays (World's heap) is unchanged: a tier is gone as it lands on the heap the sim lays.
