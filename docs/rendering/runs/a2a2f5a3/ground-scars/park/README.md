# Ground scars: a beam's scorch, scar and glow, and a slide's cracks, stay where they were made

Rendering, 18 December 2026. This is ground B's step 3 (the damage map), on the EP's go for P1. Art's look check is in `docs/art/crack-tones.md` section 6.

## The fault

On a field world, World's store keeps these at planet points:
- a beam's scorch (`KIND_SCORCH`, one record per ground sample, 36 x WS apart along the beam);
- a slide's paving crack (`KIND_CRACK`, a segment);
- every crater (`KIND_CRATER`).

Their heights were already fixed to the planet: the tiles carry the store's grooves, and the bowls come from the store. Their colours were not. The tile ground drew them from the strip's columns along the fight's line:
- the scorch band and Art's scar (`S.scorch`, `scar_tex` by column);
- the glow (ImpactFx's heat by column, for scorch and beam craters);
- the slide cracks (`S.crack`).

The sim lays those columns again from the store (`data/fight/swing.json` `layNear*`): during a turn, every 5 to 10 ticks within 120 columns (3,840 units) of a fighter, and the rest after it rests. In a turn, then:
- **near the fighters**, the marks slid with the line and snapped back every few ticks;
- **farther out**, they slid for the whole turn, then got swept back;
- **after it**, the strip kept only where the old run crosses the new line.

## The change (switch `data/render/ground-scars.json` `enabled`; the `ground_scars` trial row turns it on in Orb's copy)

**No raster.** A beam can't fire while the line turns (`SimSwing.ask` refuses), so every beam's samples lie on one great circle: the line as it was when it fired.

**`RenderGroundScars`** (`render/core/ground_scars.gd`) reads the store each time it changes:
- **Scorch:** the samples, joined into runs: the same owner, within 1.6 sample steps and 1 second of each other. Each run becomes an arc of the circle through its first and last samples. The arc keeps its first sample, its heading, its side, its length, its strongest burn, its widest half width, its first and last samples' times, and its glow's start (ImpactFx's formula).
- **Slide cracks:** each crack segment.
- **Beam craters:** each beam's crater (cause 1) while it still glows (under 5 x `HEAT_TAU`).
- **Sending:** the nearest 12 arcs, 8 cracks and 6 glowing craters to the camera go in a small RGBAF table, 4 texels a row and 40 rows (`gs_tex`). They're picked again after the camera moves `pickStep` (1,000 units), or when a glow starts or ends.

**The shader** (`render/shaders/ground_scars.gdshaderinc` `gs_eval`) reads each pixel's planet direction against that table:
- **burn:** the run's burn along it (falling off past its end samples), times the across falloff, as the strip's column times its depth profile.
- **heat:** the glow's start × exp(-age / `HEAT_TAU`), taking the time the beam's front passed that point.
- **crack:** World's `crackAt`.
- **Art's scar:** the same band, edge, fringe, taper and wobble as the strip drew per column. The wobble is keyed to the distance along the run instead of the strip's column, so it stays where the run lies.

**What it replaces:** `terrain.gdshaderinc` reads these in place of the strip's `v_scorch`, `v_heat` and `v_crack`, and draws the slide cracks in the planet-keyed pattern (F5's). The strip's columns aren't read on the tile ground while it's on. Off a field world, and with the switch off, nothing changes.

**Art's section 6:**
- Keep the edge as built.
- **The char core lifts to `#302a2b`.** The core is the biome's scar fill in Art's `data/art/biomes.json`, which was `#221c18` (L* about 11) for the 10 biomes that use the char. `grant-art.patch` makes those `#302a2b`, and the render's own fallback (`RenderBiomeLook.SCAR_DEFAULT`) follows. The stripes are the core ±8% (`crater_steps.z`), which lands at about `#2c2728` to `#342d2e`, Art's `#352f30` step.
- **Cracks inside the scar's core draw their throat only.** G1's lip is told this is the fighters' band (`pv_y` 0) wherever the scar's core or edge is drawn.

**Art's question: why the core was warm brown in stills 1 and 3.** It is neither the biome's scorch tone nor a crater:
- In stills 1 and 3 the band lies in front of the fighters' plane.
- There, the tile ground mixes the near ground toward one tone: `FORE_TONE_K` 0.55 of the biome's shade colour, over `FORE_TONE_RAMP`.
- A crater is spared that by its dent. A scar has no dent, so its core took 55% of the warm ground shade. Behind the plane (still 5) it was the biome's fill, near-black.

So with ground scars on, the scar's core, edge and fringe are spared the near ground's one tone, as a crater is. Measured in the final build's stills:
- **Behind the plane** the core reads `(43, 37, 38)` with stripes `(51, 44, 45)`: Art's `#302a2b` and its stripe step under the night's light.
- **In front** it's `(87, 76, 78)`, neutral, where it was `(92, 76, 65)` brown. The rest of its lightness there is the near band's own depth value step, which all ground takes (×1.8 here).

| Patch | Owner | Files |
| :--- | :--- | :--- |
| `ground-scars.patch` | Rendering | `render/core/ground_scars.gd` (+uid), `tile_ground.gd`, `main.gd` (the switch; page words `gscars` and `nogscars`), `biome_look.gd` (the fallback fill), `render/shaders/ground_scars.gdshaderinc` (+uid), `terrain.gdshaderinc`, `render/tools/ground_scars_check.gd` (+uid), `data/render/ground-scars.json` |
| `grant-art.patch` | Art | `data/art/biomes.json`: the 10 char scar fills `#221c18` to `#302a2b` (section 6) |
| `grant-tools.patch` | Tools | `tools/schemas/render-ground-scars.schema.json`, its `map.json` entry, three cases, the `ground_scars` row in `tools/trial-switches.json` |
| `grant-netcode.patch` | Netcode | `net/tools/trial.gd`: `ground_scars` in NOT_SIM (only the render reads it) |
| `grant-ci.patch` | Tools (CI) | `.github/workflows/ci.yml`: the check and its negative control (exactly 3 rows fail) |

All five apply on a2a2f5a3d, checked on a clean copy of HEAD's files. Nothing in the sim or any golden moves: no sim code reads `data/art/biomes.json`.

## Checks

**`render/tools/ground_scars_check.gd`** (new; about a minute) has four rows:
1. **off:** with the switch off, there's no table and the tile ground reads the strip's columns.
2. **records:** the check makes a run of eight beam samples, a slide crack and a beam crater, each as the sim makes them. The twin's burn across the run at its 32 sample places equals World's `scorchAt` to 0.0000, and its crack equals `crackAt` to 0.0000. The beam crater glows 1.57.
3. **still:** a run laid at a forced rest swing's start reads 0.000000 apart a frame at fixed planet points for 192 frames. Meanwhile the strip's own reading there (its column, falling off across the line now) drops from 0.77 to nothing: the line took it away.
4. **pick:** of 20 runs, the 12 sent are the nearest. The farthest sent is 29,480 units off; the nearest left is 32,732.

With `--negative-control` (switch off), rows 2 to 4 fail, exactly 3.

**Gates** (scratch copies of 1d6271642; none of the park's files changed up to a2a2f5a3d):
- On main's data and in Orb's state (43 keys of 40 rows, 0 wrong), crater_still, tile, fore_line, ground, drawn_place, drawn `--tiles` and the scars check pass: 14 of 14 on the final code, with Art's changes, and 0 SCRIPT ERROR.
- CI's workflow check passes, and so does CI's data job (41 node steps). Its git-listing steps ran with a throwaway scratch repo.

**Look stills** (Orb's state, web build, 1280x720, reduced flashing, planet 7 touch 3, pileon1 seed 1). They're in scratch and routed to Art through the EP; they have fighters in them.
- **The fixture:** scratch-only. It lays a power-3 beam run at tick 120 (10 samples through `WorldCrater.scorch`, as a beam does, and a beam crater) and asks a 60° turn at tick 480.
- **Stills 1 to 5** (old against new) are what Art judged.
- **Still 6** (tick 450) and **still 7** (tick 675) compare the earlier cut with the final one. The core is lifted to the neutral char, the near band's core is no longer brown, and the lit lips inside the core are gone.

**Flash** (the final build, Orb's state, pileon1 seed 12345, ticks 1 to 600, 1,024x768, with the beam run and the turn):

| Mode | Read (scale 1; scale 2) |
| :--- | :--- |
| reduced | PASS (2/2/1; 2/2/1) |
| normal | PASS (1.5/2/1; 1.5/1.5/1.5) |

Each read gives general / area / 2 s memory. The captures ran at 6.7 and 6.3 frames a second, both valid. The cut before Art's changes read the same.

**Frame cost** (web, Performance's frame-bench, scars off against on over the beam run and the turn): no measurable cost.

| Run | p50 | p95 | p99 ms |
| :--- | :--- | :--- | :--- |
| off a | 2.2 | 2.5 | 2.9 |
| on a | 2.1 | 2.4 | 2.5 |
| off b | 2.0 | 2.3 | 2.4 |
| on b | 2.1 | 2.3 | 2.5 |

All four are valid by the load rule. The setting was Orb's state at 1,280x720 with no throttle: pileon1 seed 1, planet 7 touch 3, the beam run and the turn, 600 ticks after 300 of warm-up. The shader's loop runs on every ground pixel while a run is in the table.

## Left for later

- **Glancing furrows:** on a field world the store holds the crater, so the rows skip its S.craters entry (GroundField.held), and the furrow of a glancing impact isn't drawn at all. That needs World to record the furrow (EP: raise with World later).
- **Rubble heaps:** they still ride the line in the sim and the render. That's P2, World's heaps as planet records.
