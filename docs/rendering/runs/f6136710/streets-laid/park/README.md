# Streets-laid: roads stay where the towns were laid

Rendering, 18 December 2026. This answers two bugs from Orb's playtest of a6e1b168 ([orb-playtest-2026-12-18.md](../../../ep/reviews/orb-playtest-2026-12-18.md)), on the EP's go for parts a, b and c. World's finding is [docs/world/road-paint.md](../../../world/road-paint.md). Its read of the laid line is `WorldLanes.laid(S)` (8475b721f), and its seam fix is lanes-seam (46e189283).

## What Orb saw, and why

- **"Roads buried under the dirt, like I was digging up roads"**, on green hills far from any town.
- **"The direction I was heading was aligned perfectly with a long road."**
- **"All the roads and textures seem to wave and flutter when there is a turn"**, in a city along a tight U-turn.

There is no road layer. The streets are World's lane table (`S.lanes`): bands in depth, with each district's stretch along the line. The tile ground painted them in the fight line's own frame (`v_px`, from `S.frame`). The buildings stand where the towns were laid, on the line at the match's start (`S.frame0`).

The headless probes, run in Orb's state on 41ad68fa4, found four things:

1. **The paint slides in a turn.** Through a rest swing, a fixed planet point moved up to 9.1 units a frame in the paint's coordinates: 1,222 units over one swing and 4,272 over two. On the laid line it moved 0.01.
   - Dashes are 120 units apart and sidewalk joints 75, so the streets slid and waved.
2. **After the course turns, the paint follows the heading.** After two swings the course was 50° and then 176° off the laid line, and the lines were 1,000 to 1,600 units apart.
   - The painted carriageway (depth -67.5 to 67.5) still ran under the fighters along the new heading. That is Orb's "long road".
3. **One district covered the whole planet.** District 49 (settlement 6) ran from x 180 to 153,204 of W = 153,600, which is 99.6% of the line.
   - The town straddles the seam: 63 buildings lie within 2,000 units after it and 55 within 2,000 before it.
   - `sim/world/plan.gd` took a district's stretch as the min and max of its buildings' wrapped x. World has fixed that in lanes-seam; World found the same on about 1 planet in 10.
   - Until then, the street paint ran along the fight's line almost everywhere on the planet.
4. **Craters uncovered it.** The paint is left off slopes steeper than 0.45 (`rock_slope.x`), but the test read the slope after the bowls' walls and the near-ground hold were added in.
   - On a hill the whole-planet street was hidden. A crater's wall, or the held ground in front of the fighters, flattened the slope locally and the road showed. That is Orb's "digging up roads".

Two more findings:
- **Most real towns got no streets.** The strip ground sends the shader 16 districts, the widest of the table's 374, once a match. 314 of the 374 are places off the ring, which World writes as no stretch (x0 1, x1 0).
- **Other marks still slide in turns.** The strip's own marks (beam grooves, scars, furrows, the rubble's amount and its old paving cracks) are also read in the line's frame. They're a separate item, as the EP decided.

## The change (switch `data/render/streets.json` `laid`; the `streets_laid` trial row turns it on in Orb's copy)

**a. Paint on the laid line.**
- The tile ground sends World's read of the laid line once a match (`WorldLanes.laid(S)`: `p`, `t`, `n`, `x0`, `r`, as `laid_p`, `laid_t`, `laid_n`, `laid_x0` and `laid_r`). A turn sends nothing.
- The vertex stage reads each point's place on that line as World defines it: z = r asin(q · n), and x = x0 + r atan2(q · t, q · p), wrapped (`v_spx`).
- `street_weight`, `street_paint` and `block_paint` read that place.
- Off a field world, World's read is `{}` and the streets are painted as before.

**b. The nearest districts, and World's stretches.**
- The tile ground picks the 16 districts and 24 avenues nearest the camera's ground on the laid line. It picks again after every `RenderLook.STREET_PICK_STEP` (1,000 units) the camera moves along it.
- Stretches follow World's lanes-seam convention: [x0, x1] with x0 < x1, and x1 past W for a town over the seam.
  - A cross street is written on its district's side, so over the seam it can start below 0 or end past W.
  - x0 > x1 is no stretch.
- The shader asks `mod(x - x0, W) <= x1 - x0`, as World specified. The ends' smoothsteps run on that distance, in `street_weight`, `block_paint` and the cross streets in `street_paint`.
  - For a stretch inside the world, that reads the same as before.
- A stretch wider than half the world is also left out, as a guard; none is left on today's main.
- `RenderLanes.near_districts`, `near_avenues`, `stretch` and `span_gap` do the picking.

**c. Damage never uncovers a road.** The paint's slope test reads the ground's own slope (`v_gs`), taken before the bowls, the marks and the hold. A crater can now remove road but never add it.

| Patch | Owner | Files |
| :--- | :--- | :--- |
| `streets-laid.patch` | Rendering | `render/core/lanes.gd`, `tile_ground.gd`, `look.gd` (`STREET_PICK_STEP`), `main.gd` (the switch; page words `streetlaid` and `nostreetlaid`), `render/shaders/tile_vertex.gdshaderinc`, `terrain.gdshaderinc`, `ground.gdshaderinc`, `render/tools/streets_check.gd` (+uid), `data/render/streets.json` |
| `grant-tools.patch` | Tools | `tools/schemas/render-streets.schema.json`, its `map.json` entry, three cases in `tools/fixtures/cases.json`, the `streets_laid` row in `tools/trial-switches.json` |
| `grant-netcode.patch` | Netcode | `net/tools/trial.gd`: `streets_laid` in NOT_SIM (only the render reads it) |
| `grant-ci.patch` | Tools (CI) | `.github/workflows/ci.yml`: the streets check and its negative control (exactly 2 rows fail) |

All four apply on f61367102, checked on a clean copy of HEAD's files. Nothing in the sim, World's data or any golden moves.

## Checks

These ran on scratch copies of 0e5f4ed25 with World's `laid` (8475b721f) and lanes-seam (46e189283) files, which equals today's code. One job at a time, below normal priority.

**`render/tools/streets_check.gd`** (new; about a minute) has four rows:
1. **off:** with the switch off, the tile ground paints in the strip's frame and takes the strip ground's districts.
2. **pick:** 16 sent of 374, with 314 no-stretch places left out. On today's main none is wider than half the world. They're nearest the camera first, and the widest is 3,245 units.
3. **seam:** a stretch over the seam (x1 past W), and a cross street starting below 0, each cover both sides of it and no more. No stretch (x0 > x1, either way round) is no street.
4. **laid:** through a forced rest swing, three fixed planet points move 0.000 units a frame on the laid line, and up to 7.1 in the strip's frame. Their place equals World's `laid` reading to 0.000 units.

With `--negative-control` (switch off), rows 2 and 4 fail, exactly 2. In that run the old paint sits 779.5 units off World's line mid-swing.

**Gates**, on main's data and in Orb's state (42 keys of 39 rows, 0 wrong):
- crater_still, tile, fore_line, ground, drawn_place and drawn `--tiles` all pass with 0 SCRIPT ERROR, as does the streets check in Orb's state.
- All of these ran again on the final code (World's convention, World's laid numbers, World's two commits in the tree): 13 of 13 pass, 0 SCRIPT ERROR.
- **CI's data job** (41 node steps) passes. Its git-listing steps ran with a throwaway scratch repo.

**Look stills** (Orb's state, web build, 1280x720, reduced).
- **The planet:** planet 7, the default, which had a whole-planet district (district 49, settlement 6). The "before" stills were taken before World's lanes-seam, so they show both faults together.
- **The fixtures:** scratch-only. One dug a crater at the camera's ground every 90 ticks; one asked a single 60° turn of the course at tick 150.
- **No fighter pictures here:** the stills have fighters in them, so they stay in scratch.
- **Hill crater** (pileon1 seed 12345, tick 1,400; 43,919 px differ): with the switch off, the crater floors on the rocky slope show the street's yellow bay and dash marks. With it on, they're gone.
- **City turn** (touch 3, pileon1 seed 1):
  - Before the turn (tick 100), the pair differs by 422 px at the frame's edge.
  - After the turn (tick 300; 25,139 px differ), with the switch off a dark carriageway with centre dashes runs along the new heading across the open hill past the fighters. With it on, the hill is bare: no town was laid there.
- **The final build's "on" stills** match both earlier cuts' pixel for pixel (15 and 16 frames, 0 px).
  - On planet 7 the fight starts half a planet from the seam, so no stretch here reached it. A town over the seam is covered by the check's row 3 and World's lanes-seam check.
- **The web shader compiles:** the console shows no shader error, and the ground draws.

**Flash** (the final build, Orb's state, pileon1 seed 12345, ticks 1 to 400, 1,024x768, with the crater and turn fixtures):

| Mode | Read (scale 1; scale 2) |
| :--- | :--- |
| reduced | PASS (1.5/1.5/1; 1.5/2/1) |
| normal | PASS (1.5/1.5/1; 1.5/2/1) |

Each read gives general / area / 2 s memory. The captures ran at 5.3 and 5.4 frames a second, both valid. The cut before the convention change read the same.

## Turn flutter after this

After this park, these are fixed to the planet through a turn:
- the streets, kerbs, sidewalks, avenues and lots;
- G2a's ground pattern, G1's cracks and the store's crater bowls;
- the biome borders, the rubble's stones, the buildings and the trees.

What still moves with the fight's line in a turn is the strip's own marks: beam grooves, scars, furrows, the rubble's amount and the old paving cracks. They show only where a fight has cut the strip. The EP holds that as a separate item.

The near ground's value steps by depth are drawn from the view, by design, so they turn with it.
