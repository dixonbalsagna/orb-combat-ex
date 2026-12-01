# Fore-relief: the near ground keeps its relief

Rendering, 2026-11-28, for GB-012, GB-013 and GB-014 (Orb's 0.1.1 notes). Landed in eeb227bd. Run record: `docs/rendering/runs/0c346c01/fore-relief.txt`.

## Orb's three faults, one cause

Orb, playing 5dbd89ca:
- "ground looks strange, like too flat in the foreground, like its being culled for the camera or something";
- "craters seem split in half";
- "terrain destruction results in jagged triangles".

**Reproduced on Orb's own replay:** `solo-5dbd89c-main-20261127-172458` (Orb's private save, planet 7, seed 14295473, 26,096 ticks). It was played back on a web export of 5dbd89ca. Orb's program is 5dbd89ca with `split_line_choice` on, and nothing else differs: its embedded pack was read file by file.

| Fault | Ticks in Orb's match | What is on screen |
| :--- | :--- | :--- |
| Flat foreground (GB-012) | 2,220 to 2,580; 18,780 to 19,860 | the ground in front of the fighters is one flat shade with no light or relief |
| Crater split (GB-013) | 3,360 | a crater is cut across at the fighter line by the edge of the held-down ground |
| Jagged triangles (GB-014) | 3,240 to 3,360; 15,540 | a sawtooth of lit and flat triangles along the edge of the held-down ground |

**The cause is the tile ground's near-ground rule** (`tile_fore` in `render/shaders/tile_read.gdshaderinc`, with its colour and light). That rule keeps the ground in front of the fighters below the camera's sight line, for flash safety. Three parts of it make the three faults:

1. **The cap's profile row jumps.** The profile is picked from one of five window rows by the vertex's depth. Neighbouring mesh rows can pick different rows, so the cap's edge folds into teeth.
2. **The lighting switches per vertex.** Held ground was lit flat or sloped per vertex, so a lit tooth sat beside a flat one.
3. **The flat shade switches on at the line.** One biome shade replaced the colour everywhere in front of the fighter plane. The foreground read flat, and a crater crossing the line was cut by colour.

## The change

One switch, `RenderLook.FORE_RELIEF` (on). The page or command-line word `noforerelief` puts the old rule back.

1. **The cap's profile is blended** between its two window rows by depth.
2. **Held ground is lit flatter the more it is held:** flat at `FORE_FLAT_SPAN` (60) under its own height.
3. **The flat shade comes in gradually.** It fades in over `FORE_TONE_RAMP` (240) of depth, at `FORE_TONE_K` (0.55) of the colour, and a mark's spare fades in over half of `dent_min`.

The cap's height, the flash-safety part, is unchanged.

**Checked 2026-11-28: the word takes effect.** Headless through main on the change's tree: without the word both tile-ground materials carry `fore_relief` 1.0; with `--noforerelief` they carry 0.0 and the shaders take the old rule's branch. The word is in both `URL_ARGS` and `LOCAL_ONLY_ARGS`, so the page word works the same way.

## Proof

- **Imports and exports:** clean. The card's page consoles show 0 shader errors.
- **Golden:** byte-identical.
- **The EP's render gates pass 24 of 24.** Feet: 0.0%, 0.0% and 0.6% (medium, small, big).
- **Collapse, worst of 4 readings, both modes** (main then the change; all PASS):

| Size | Normal | Reduced |
| :--- | :--- | :--- |
| medium | 1 / 1 | 1 / 2 |
| small | 2 / 2 | 2.5 / 2.5 |
| big | 2 / 2 | 2 / 2 |
| the default-look reel | | 1 / 2 |

  Medium in reduced mode rose by 1: 13 qualifying changes in the worst second against 11. The near ground keeps some of its lighter colour and light, so a blast's light on it counts a little more.

## Look gate

**Corrected 2026-11-28.** The first pair of reel stills (ticks 361 and 1,081) were pixel-identical: the near-ground rule does not engage in those frames, so they showed nothing. The rule engages in about a fifth of the collapse reel, while ground in front of the fighters is in view (ticks 1 to 91, 121 to 261, 471 to 531). The pairs below replace those stills. All are git-ignored, in `docs/rendering/img/sizes/fore-relief/`, and labelled before | after.

- **`orb-t15540-teeth-before-after.png`:** the sawtooth along the slope's edge becomes a smooth dark band, with a few small notches left.
- **`orb-t3360-crater-before-after.png`:** the near ledge's stepped, jagged edge becomes a smooth curve, and the ground in front keeps its slope. A dark band still crosses the crater at the cap's edge: the split is softened, not gone.
- **`collapse-t0211-before-after.png` and `collapse-t0041-before-after.png`:** the flat grey foreground slab gains its own slope shading.
- The reference build (d3f1ca0e, docs/ep/taste.md) predates the tile ground, so it has nothing to compare with here.

## Still to watch (Art, 2026-11-28)

The darkest near step can be close to black, and dark legs sink into it. This shows at main's own tick 1,081 (identical before and after) and in the band left across the crater at 3,360. If it shows in play, the fix is to lift that step or its floor, not `FORE_TONE_K`.

## How it relates to A2 job 10 and the withdrawn fix

- **Fighters sinking:** fixed by feet-ground and marks-baked (landed).
- **Three humps in a crater:** *corrected 2026-11-30:* this said "not reproduced", which was wrong. The humps do show in Orb's own replay, and they are in the sim's ground, not in this cap. See `picture-faults.md`.
- **The black diagonal line:** the split divider (proof in `picture-faults.md`).
- **Withdrawn fix 2** (`runs/74c03fdb/steady-attribution.txt`) moved the cap's height onto the bowls' rims and worsened small. This change leaves the height alone; small is unchanged.
