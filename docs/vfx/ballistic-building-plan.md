# Ballistic sends against buildings: the effects plan (2026-12-20)

For Game Design's `rulings-2026-12-19.md` section 2 (a sent body glances, crashes through, embeds or bounces by its energy against the building's strength). Paper only: no build until Simulation's events are on main.

## What exists, and is reused

`building_hit` (with `outcome`, `spd`, `ux`/`uy`, `link`), `floor_hit`, `floors_fall` and `lodge` already reach the hub. `VfxDebris.burst_through` throws glass, steel and chunks back from the face and, unless the outcome stays in (`crack`, `wall`), out of the far side, with a dust puff and a ring at each. The hole decals (`_add_hole`) and the skyscraper floor path already draw an entry hole and an exit hole. Every piece is behind the fighters in depth and every count is halved under reduced motion. So the four outcomes are mostly a new mapping, not new effects.

## The four outcomes

| Outcome | Draw | New work |
|---|---|---|
| **Crash through** (energy at or above the strength) | Entry burst, then the far side: chunks, steel, glass and a dust cloud out of the exit, flying on along the body's path. One burst per building met. | The far-side count scales with `sqrt(energy / strength)` (0.7 to 2.4) and with the sender's tier (a step of 1.15 each), so a base body's hole in a house is small and a top-tier one's through a skyscraper throws a wall of rubble. Today's `heavy` share (0.8 to 1.0) becomes this ratio. |
| **Embed** (half the strength up to the strength) | Entry burst only (the `wall` path: no far side), then a **crater in the face**: a deeper, wider hole decal than a punch, with a dust crown that keeps coming out of the breach for the lodge's seconds (`lodge`'s dust, already there). | The crater decal is the existing hole with a depth ring and cracks running from it; one data row. Cracks stay (Rendering's face cracks). |
| **Bounce** (under half the strength) | A crack on the face and a dust puff at the point; a few chips thrown back along the rebound. No hole, no far side. | The `crack` outcome with a smaller count scaled by speed into the face; the crack decal is Rendering's `fmask`. |
| **Glance** (under 40 degrees) | A short scrape: a thin dust streak and a few chips along the face in the direction of travel, 0.7 of the speed on. | A streak of dust puffs along the face, no ring. |

## Reading and limits

- **Nothing over a fighter.** All of it sits at the building's front depth or behind it, as the burst does now; the crater and the crack are on the building.
- **No new light.** None of the four draws a bright flash. The existing rings are thin and short.
- **A chain.** A body through four skyscrapers makes four bursts in about a second. The first building draws its ring in and out; the middle ones draw dust and chunks only; the last draws the exit ring. That keeps a chain to two rings, inside Legal's one catastrophe-class event rule (RL-246) and the register's one-flash-a-second line.
- **Budgets.** The pool's per-tick spawn budgets (260 and 200) and the puff area cap already hold; the far-side counts above are before them. A crash through at the top tier is the case to read.
- **Both flash modes.** Reduced halves the counts and keeps rings thin. Flash both modes with a scripted four-skyscraper chain at maximum tier (night and noon) before it lands; the look gate takes a side-by-side of each outcome at base and at top tier.

## The cue (docs/architecture/projectile-meet.md, committed 2026-12-20)

One `cue` of kind `building_hit` a meeting: `outcome` (glance, through, embed, bounce, stop), `k` the speed into the face, `speedIn` and `speedOut`, `ratio` (E over s), `tier`, `side` (end, front, back, top), `n` the place in the flight's run of throughs, `class` (0 house, 1 low tower, 2 tall tower), `hold` (an embed's seconds), `x`, `y`, `z`. It is a cue, not the old `building_hit` event type, which the brunt's hit keeps sending; the hub keys the new mapping on `e.type == "cue"` and the kind, so the two do not meet.

How the table above reads it: crash-through size from `ratio`, `tier` and `class`; the ring only when `n` is 1 (in) and on the last of the run (out; the chain's end is the next cue that is not a through); embed's crater from `hold` and `class`; bounce's chips from `k`; glance's streak from `speedOut`. `stop` (dead along the face) draws a dust puff only. `side` "top" is a roof landing: the existing roof contact dust, no hole. Nothing is built until Simulation's projectiles park is on main; then the mapping is one park (hub case, a few `debris.gd` calls, a data row, `effects_check` rows) and the flash reading above.

## Not mine

The body's tumble and the embedded pose (Animation), the camera through the building (Camera), the see-through (Rendering), the strength numbers (World, Combat).

## Addendum, 2026-12-21: through a skyscraper on the High tier (ADR 0016; the stand-in's item 2)

Paper only. The outcome table above is the **Low tier** (Compatibility) and stays as it is. This is what the High tier (Forward+) adds to the crash-through, and what is the same on both. The body's path waits for the physics stack; the look can be planned now, and it reads only the cue (`building_hit`, `outcome`, `ratio`, `tier`, `class`, `n`, `side`) and World's records.

### What Orb sees on the High tier

1. **Many more pieces.** A body through a tall tower (`class` 2, `ratio` at the top) today throws a few dozen chunks and shards a side. On the High tier it throws **hundreds**: slabs, floor plates, steel beams, curtain-wall panels, and glass in sheets that break into shards in flight. Pieces are small meshes in instanced draws (not quads), in four kinds, each in the wall tones the building was built in; the far side carries more than the near (the body pushes the wreck out). Counts scale with `sqrt(ratio)`, tier and `class` as above, times the High tier's multiplier (a first guess, to be read: about 5 times today's, capped by a second pool of about 1,500 pieces; not a measurement).
2. **Dust lit by the fighters' energy.** The dust that hangs in the hole and trails the body's path takes a **two-band light from the nearest energy**: the body's own aura or beam colour on the side facing it, the dust's own grey-brown on the far side. The lit dust follows the body through the building like a tunnel, thinning over a few seconds by breaking up into smaller puffs (not by fading to nothing). The light comes from the fighters' existing colours: no new light source is invented for it.
3. **Rubble that lies there for the match.** What falls is not gone in 1.4 seconds as the collapse's chunks are: it **comes to rest as a heap that stays**. VFX keeps **no pieces**: World's heap record (`KIND_HEAP`, a cone at a planet point; `docs/world/heaps-as-records.md`) says where and how big, and VFX **draws the pieces from the record**: each piece's place on the cone is a function of the heap's place, height, material and the match seed, so the same pile appears after a rollback, a loop round the planet or a course turn, and it moves with the planet once World's records do. Piece count follows the heap's volume.

### The same on both tiers (the saved-aura rule applied to a wreck)

- **Identity (equal on both):** the hole's size and place, the heap's place, height and footprint, the building's wall tones, the entry and exit rings (two a chain, RL-246), the order of events, the dust's colours, and the heap record itself.
- **Richness (High only, additive):** the piece count and mesh form, the light on the dust, the lit rim on the pieces near the fighters' energy, the small pieces rolling a little before they rest.
- **Low twin of each:** items 1 to 3 as the table above gives them, a few dozen quads a side; dust tinted flat with the nearest energy's colour per puff; the heap drawn as a few large slabs and a **mound silhouette that fills the same footprint** (it matches the record's cone, so the wreck is the same size and place, only less detailed). A player on Low and a player on High see the same wreck.

### Reading, limits, cost first

- **Nothing over a fighter.** The pieces fly at the building's depth or behind it; none in front of a fighter's plane. A piece in flight is dropped from the draw where it would cover a fighter's capsule box. The lit dust hangs at the building's depth.
- **New brightness is the lit dust and the rim on the pieces.** Both are capped at the fighters' existing aura peak, rise over 6 ticks or more, are steady (no flicker), and make **no flash at the exit**: the exit ring stays the thin existing one. The flash register counts their area at its own size. Flash both modes on a scripted four-skyscraper chain at top tier, day and night; the analyser at 2.5; the look gate takes a three-picture side-by-side (reference, High, Low) at base and top tier. None of this can be read on the High tier until Tools' native capture exists.
- **Pools and budgets.** The 460 pool and the 260 and 200 per-tick spawn budgets belong to the Low tier. The High tier's meshes are a separate pool (instanced, a few draw calls) with its own per-tick spawn limit (to be set from a reading); a four-tower chain spawns across its second, not in one tick. Settled heap pieces are drawn only within the camera's reach and never stored; a heap's draw cost is a function of its volume and a cap per pane.
- **No sim writes.** Where a body goes through or stops is the sim's answer alone; the heap is World's record; VFX reads both.

### Order, and who waits on whom

1. Tools' native capture (the look gate cannot see the High tier without it). 2. Simulation's projectiles park on main, for the cue; World's heap writes (nothing writes a heap record yet) and the heap-as-records fix for the course turn. 3. The Low-tier mapping of the table above (one park). 4. The High-tier pieces and the lit dust (one park), then the heap's drawn pieces (another, after World writes records). Each: patch, `effects_check` rows (identity equal on both tiers first), flash in both modes, a number from Performance.
