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


## Addendum, 2026-12-21 (revised the same day after the stand-in's review): through a skyscraper on the High tier

Paper only. The outcome table above is the **Low tier** (Compatibility) and stays as it is. This is what the High tier (Forward+) adds to the crash-through, and what is the same on both. The body's path waits for the physics stack; the look can be planned now, and it reads only the cue (`building_hit`, `outcome`, `ratio`, `tier`, `class`, `n`, `side`) and World's records. Reviewed in `docs/ep/reviews/vfx-native-plans-review-2026-12-21.md`; the saved-aura rule of `aura-body-plan.md` (identity equal on both tiers, richness only adds) applies here to a wreck.

### What Orb sees on the High tier

1. **A tier step you can tell at a glance.** Counts grew 1.15 a tier (the top tier about 1.5 times the base); that is too timid for "destruction that grows through the transformations". The step is now **1.5 a tier in count and 1.1 in piece size** (the top tier about 3.4 times the base count, with larger pieces), as data, and the look gate's base and top pictures must be told apart without a caption. If they cannot, raise the step again before raising the High tier's multiplier. (The EP's note read "top tier about 1.5 times base"; I took it as the problem described, not a target. If 1.5 was the target, 1.15 a tier already gives it.)
2. **Big pieces big; many more small ones.** Not five times the pieces for its own sake: **floor plates and slabs the size of a fighter**, falling with weight, among hundreds of small ones. A size spread, before the tier step, for a tall tower at the top ratio:

   | Kind | Size (body heights) | Count (tall tower, top ratio) | Both tiers? |
   | :--- | :--- | ---: | :--- |
   | Floor plates, slabs | 0.8 to 1.4 across, 0.15 thick | 3 to 8 | **Yes: identity.** Same count, size, path and landing tick |
   | Steel beams, wall panels | 0.3 to 0.8 | 20 to 40 | Low gets the first half |
   | Glass sheets that break in flight into shards | 0.25 to 0.4, then 0.03 to 0.08 | 30 to 60 sheets, hundreds of shards | Low draws sheets and fewer shards |
   | Chunks and grit | 0.02 to 0.1 | hundreds | High only, richness |

   The big pieces are meshes with a visible tumble and a landing that shakes the dust at their feet. **Each big piece's landing is a cue to Audio** (`rubble_land`: size class, material, weight, x, y, tick), drawn from the same landing the picture shows, routed to Audio's building-impact plan (`docs/audio/building-impact-plan.md`) so a plate that lands is heard as a plate. The big pieces are identity, so the cues are equal on both tiers.
3. **Dust lit by the fighters' energy, with the same cover on both tiers.** The dust hanging in the hole and trailing the body takes a two-band light from the nearest energy (emission table in `aura-body-plan.md`: Rendering owns every light and its Low twin, the energy-tint uniform, from the same emit data; VFX names what each energy emits and adds no light node or lighting term of its own). **The dust's footprint, opacity and life are identity**: equal on both tiers, a few seconds, thinning by breaking into smaller puffs and not by fading to nothing; only the light is richness. So a fighter lodged in a tower is hidden, or seen, the same on both.
4. **Rubble that lies there for the match.** World's heap record (`KIND_HEAP`, a cone at a planet point; `docs/world/heaps-as-records.md`) says where and how big. VFX keeps no pieces: each resting piece is placed on the cone by a function of the record's place, height, material and the match seed, so the same pile appears after a rollback, a loop round the planet or a course turn.

### From flying pieces to the lasting heap: no pop, no fade

**Every resting piece was thrown, and every thrown piece comes to rest where its slot is.** The count thrown and the count lying are one number, N, from the heap's final volume. Piece k has a slot k on the cone (the placement function above), and at the throw its flight is solved to **land in slot k**, at a landing tick that is a function of the cue's tick and k. So the piece that flies is the piece that lies, and nothing is swapped, removed or faded.

- **The heap rises as pieces land.** The part of the heap that is ground (World's cone, drawn by Rendering) is the record's; the pieces on it come in by landing. Dust of each landing covers the very small ones, which are placed at the landing tick, never earlier.
- **Late and out-of-view heaps.** A heap seen after its landing ticks (a loop round the planet, a rollback, a reload) is drawn from the same function with every piece at rest; no animation is needed and nothing pops, because nothing was in the air to begin with.
- **Needs from World:** the heap's final size must be known at the first meeting (a record written with a `since` tick, or a pure function of the cue's inputs I can call), so N is fixed when the pieces are thrown. Nothing writes a heap record yet. If the record can only be written at the end, the piece count follows the record's growth instead, and the landings are slotted as it does.
- **Low twin:** the same N for the big pieces (identity), the rest as fewer, bigger, flat quads; the pile as a few slabs and a mound silhouette that fills the same footprint. Same wreck, same place, less detail. The same flight-to-slot rule.

### Nothing over a fighter: a spawn rule, not a bubble

Dropping pieces in flight that would cover a fighter leaves a clean bubble round the body, which with hundreds of pieces reads as a marker. So the rule is at the **throw**, and **the Low tier follows it too**: no piece is thrown toward the camera side of a fighter. Every piece's depth is chosen at or behind the deepest fighter's plane (plus its box's depth), and entry-side pieces are thrown along the face and up, not toward the camera. A piece may cross a fighter's box in x and y behind it, never in front. The cover check of `aura-body-plan.md` runs on a still with the opponent one lane deeper and one lane nearer.

### Settled across the plans (the stand-in's combined review, 21 December)

- **Dust and smoke in a broken tower are VFX's banded, lit puffs: no volumetric fog** (it is soft by nature; one owner, VFX).
- **My two-band light on dust, rocks and cracks uses Rendering's shared band function**, not a ramp of my own, so there is one kind of banding in the scene.
- **The many pieces are VFX's instanced meshes in a second pool**, which Rendering agrees in its revision. **Big slabs and big rocks may cast shadows on High: Rendering decides**; I ask for none and the pieces are drawn right either way (a shadow is richness, never identity, and never falls on a fighter's box in a way that hides it).

### Reading, limits, cost first

- **New brightness** is the lit dust and the rim on the pieces. Both are capped at the fighters' existing aura peak, rise over 6 ticks or more, are steady (no flicker), and make no flash at the exit; the exit ring stays the thin existing one. The flash register counts their area at its own size (RL-318). Flash both modes on a scripted four-skyscraper chain at top tier, day and night; the analyser at 2.5; a three-picture side-by-side (reference, High, Low) at base and at top tier. Chain: two rings, as above (RL-246).
- **Pools.** The 460 pool and the 260 and 200 per-tick spawn limits belong to the Low tier. The High pieces are a separate instanced pool; its size (my first guess was about 1,500, **a guess**) comes from **Performance's reading before the first look**, since no effect may cost frame rate. A four-tower chain spawns across its second, not in one tick; settled heap pieces are drawn only within the camera's reach and never stored.
- **Sim writes nothing from here.** Where a body goes through or stops is the sim's answer; the heap is World's record; the landing cues to Audio are presentation only.

### Order, and who waits on whom

1. Tools' native capture. 2. Simulation's projectiles park on main (the cue); World's heap writes (and the heap fix for the course turn). 3. Performance's reading of a four-tower chain and a heap of 1,000 pieces. 4. The Low-tier mapping of the table above (one park), with the throw rule and the flight-to-slot rule, since the Low tier follows both. 5. The High-tier pieces and the lit dust (one park). 6. The heap's drawn pieces after World writes records. Each: patch, `effects_check` rows (identity equal on both tiers first; the cover row; N thrown equals N lying), flash both modes, a number from Performance, and a base and top picture a viewer can tell apart.
