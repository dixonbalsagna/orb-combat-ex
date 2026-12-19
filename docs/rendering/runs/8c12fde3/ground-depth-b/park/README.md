# G2b park A: the five-step haze and the mountains' strata (off on main)

Rendering, 18 December 2026. This is ground B's G2b, Art's cues 3 and 5 (`docs/art/ground-depth.md`, with Art's G2b rulings), on the EP's brief.

G2b comes in two parks:
- **A (this one):** the haze and the land detail, shader only. Of the land detail, the desert's ripples and the city's paving already come from G2a's pattern; the mountains' strata are new.
- **B (next):** the sized details with contact feet, which need instanced geometry fixed to the planet.

G2b has its own switch, because G2a is already on in Orb's state. A trial row for Orb's state follows after Art's word.

## The change (switch `data/render/ground-depth.json` `g2b.enabled`, page words `gdepthb` and `nogdepthb`; it draws only while G2a does)

**Haze (cue 3), as Art ruled:**
- **Distance:** counted along the ground behind the fighters' plane only. In front of the plane it's 0, so the fighters and the ground they stand on are never hazed.
- **Steps:** under 750 units 0%, then 12% to 2,000, 28% to 5,000, 48% to 12,000, and 70% beyond. Hard steps, no ramp.
- **Colour:** toward the horizon band at 0.6 of its value and 0.7 of its saturation (data `hazeValue` and `hazeSat`, the old haze's target). It's never darker than the ground's own base tone in the same light, so the haze only ever lifts the far ground.
- **Scope:** it replaces the old haze ramp on the near land. The far edge still goes into the sky as before, and the far land's ridge ladder and the sea keep their own haze.

**Strata (cue 5):**
- **Where:** on Art's mountains family (mountains, highland and volcanic).
- **Bands:** a tone step every 20 units of height above 40. The step doubles until a band is at least 6 px tall on screen, the octave rule G2a's pattern uses, so each coarser band's edges are a finer one's. Alternate bands take 0.9 of the cell's colour, with hard edges.
- **Old lines:** the old rock strata lines are left out there.

**Code:**
- `render/core/ground_depth.gd`: the uniforms, and a seventh texel per palette column carrying the strata flag.
- `render/shaders/ground_depth.gdshaderinc`: `gb_haze`, `gb_toward`, `gb_strata_on`.
- `render/shaders/terrain.gdshaderinc`: the hooks.
- `render/core/main.gd`: the switch.
- `data/render/ground-depth.json`: the `g2b` block, with every number in data.

| Patch | Owner | Files |
| :--- | :--- | :--- |
| `ground-depth-b.patch` | Rendering | `data/render/ground-depth.json`, `render/core/ground_depth.gd`, `render/shaders/ground_depth.gdshaderinc`, `render/shaders/terrain.gdshaderinc`, `render/core/main.gd` |
| `grant-tools.patch` | Tools | `tools/schemas/render-ground-depth.schema.json`: the closed `g2b` block |

Both apply on 8c12fde3a, checked on a clean copy of HEAD's files.

## Checks

These ran on a scratch copy of 65c34d355; none of the park's files changed up to 8c12fde3a. One Godot job at a time, below normal priority.

- **Rendering's 23 gates with the switch off:** all pass, with 0 SCRIPT ERROR.
- **The tile ground's set with G2a and G2b on** (`--gdepth --gdepthb`): tile, crater_still, fore_line, ground, ground_link, ground_marks, drawn_place, shadow_share and drawn `--tiles` all pass, with 0 SCRIPT ERROR. Headless runs don't compile the shader, so the web build proves it: its stills render and the console shows no shader error.
- **CI's data job:** passes, 41 of 41. The git-listing steps ran with a throwaway scratch repo.
- **Flash** (Orb's state with G2b on, pileon1 seed 12345, ticks 1 to 400, 1,024x768): both modes PASS. Reduced read 2/2/0.5 at scale 1 and scale 2; normal 2/2/0.5 at scale 1 and 2/2/0.5 at scale 2 (general / area / 2 s memory). The captures ran at 5.6 and 6.1 frames a second, both valid.

**Stills** (Orb's state, web build, 1280x720, reduced flashing; off and on, with G2a on in both). They're in scratch and routed to Art through the EP, since they show fighters.
- **The hill** (pileon1 seed 12345) and **the town** (planet 7 touch 3): only far ground behind the fight changes, by a few thousand pixels a frame. The near ground and the fighters are untouched.
- **The posed mountain** (x 78,700): no change. That's because the tile ground drew city ground there (see below), not because the strata are missing.

## Seen on the way: the place mask

The tile ground draws a place's ground near the line: a town's palette, and without World's lots, the strip's heights. Its mask read a building's x only. With World's places everywhere, it marked all 4,800 columns, so the whole near band was drawn in city greys over mountains, plains and forest. The strata (and G2a's biome patterns) could hardly show near a fight. The fix is its own park (`docs/rendering/pending/place-mask`), on the EP's go.
