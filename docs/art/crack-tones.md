# Crack tones, edges and the three rough edges: Art's rulings (Art, 2026-12-18)

Brief: the EP's, for Rendering's G1 (docs/rendering/ground-b-plan.md, "Art" items 1 and 2) and the stand-in's ground toy (prototype/ground-toy/, its "Rough edges"). Rules, numbers, nothing drawn: there is no new sheet, and I have not seen the toy's stills beyond its README and its tone table.

## 1. The throat and the lip, per material, as numbers

**Rule, one for every material.** Take the material's own tones from `data/art/biomes.json`:
- **Throat** (the dark inside of the crack) = the material's shade source mixed **55% toward `#0d0f18`**.
- **Lip** (the lit edge) = the material's lit source mixed toward `#fff4dc` by the share in the table.
- **Seam** (the tone for a line only 1 px wide: item 3) = the ground's base mixed 50% toward the throat.

The shade and lit sources: rock from its own `rock[2]` and `rock[0]`; soil from the biome's `subsoil` (lip lifted 60%); sand from the desert's `subsoil` and `ground[0]`; ice from `ground[2]` and `ground[0]`; pavement from the city's own greys (ground-depth sheets: plot `#3a3d48`, kerb `#9a9eab`, pavement `#767a88`). Biomes that have the material take their own row; the rows below are the ones for the five biomes whose crack looks Orb asked about, and the formula covers the rest.

| Material (biome) | Base it cuts | Throat | Seam | Lip | Throat vs base (L*) | Lip vs base (L*) |
|---|---|---|---|---|---|---|
| **Pavement** (city) | `#767a88` | `#21242e` | `#4c4f5b` | `#bdbcbc` (35%) | 37 | 25 |
| **Soil** (plains) | `#70a246` | `#372e26` | `#546836` | `#c4b49a` (60%) | 42 | 13 |
| Soil (forest) | `#487a38` | `#2a221f` | `#394e2c` | `#b8aa94` | 32 | 24 |
| Soil (tundra, mountains) | `#738868` | `#302e2e` | `#525b4b` | `#bdb4a1` | 35 | 19 to 25 |
| **Rock** (plains) | `#7e7a6e` | `#302f30` | `#57554f` | `#b7af9a` (35%) | 32 | 20 |
| Rock (mountains) | `#7e786c` | `#2c2b2d` | `#55524d` | `#cabfa7` | 33 | 27 |
| Rock (tundra) | `#777472` | `#2b2b30` | `#515051` | `#b4aa96` | 31 | 21 |
| **Sand** (desert) | `#d8b868` | `#4f3f2c` | `#947c4a` | `#f7e6bc` (60%) | 48 | 16 |
| **Ice** (ice sheet) | `#ebe8e2` | `#282f3b` | `#8a8c8f` | `#f7efde` (60%), or `#ffffff` | 73 | 3 |

**What each row says.**
- **Throat is the job.** Every throat is at least 31 L* under its base, and none is darker than L* 14 (pavement, forest soil). Keep that floor: **no throat below L* 14**, so a dark-clothed fighter in the crack band is still darker (the same rule as the crater's floor).
- **The lip is the second cue and is weaker by design,** 13 to 27 L* over the base. Two weak cases, named: **soil on plains grass and sand on desert dunes** (lip 13 and 16): earth against grass reads by hue, sand against sand by the shade band beside it. Don't push the lip brighter to fix this; a bright lip turns into an outline (my crater ruling). **Ice** is the extreme: the lip is white on near-white (3 L*), so an ice crack reads by its throat alone plus the shaded band on its far side. That is right for ice.
- **The toy's own tones differ from these:** its pavement base is `#8f9197` (the city's is `#767a88`), its rock lip `#c2bbb1` and its throats are near-black. The toy is a prototype; Rendering uses this table. Where a biome has its own `subsoil` or `rock` the formula wins over every hex here.
- **Haze applies to the crack as to the ground it cuts:** the throat and lip take the same flat haze step as the ground by its distance (`docs/art/ground-depth.md`: 0, 12, 28, 48, 70%). Throat vs base falls to 15 to 36 L* at 48% haze, which still reads; at 70% it is about half that, so beyond 12,000 units draw no cracks at all (the pattern's own octave rule drops them).

## 2. The two questions

**May a crack edge be antialiased over 1 px (not blurred)? Yes, on these terms:**
- The ramp is **exactly one screen pixel**, in coverage (the line's edge pixel takes its share of throat and base). No wider ramp, no blur, no soft shoulder, no glow.
- It applies to **crack, seam and lip lines only.** Ground cells, patches, strata, slope steps and the keyline keep hard, unsmoothed edges, as in ADR 0010 and the ground-depth sheets.
- It is **static in planet space:** the edge only moves with the camera. It never fades in or out with time, with distance, or with power; nothing about it is a dissolve.
- A line is **never drawn thinner than 1 px**, and a line is **never faded to look thinner** (item 3). Rendering runs the flash check on it as on any edge; it adds no change from frame to frame beyond the motion itself.

**Does the lip's light follow the sun, fixed to the world? Yes, the stand-in's choice stands.** It is the same light as the slope shading of the ground-depth sheets (direction -0.50, 0.80, -0.30, from the left and above for the fight's usual view), one light for the whole picture. Rules:
- A crack's lit side is decided by the wall's facing against that light, in planet coordinates, so it **never changes while the view only moves or tilts**. It flips only if the light itself changes, and the light is fixed for the planet.
- **When the course swings and the sun ends up on the other side of the screen,** every lit face on the picture moves with it: slopes, craters and lips alike. That is correct and consistent; do not hold the lip to screen-left while the hills use the sun. The look I will not accept is the lip on one rule and the slopes on another.
- **A crack running along the light has no lit side:** draw throat only, no lip, where the wall's facing against the light is within the stand-in's 0.15 threshold. Do not light it for "completeness".
- **Check** (for Rendering's still set): the same crack, three camera headings, 0, 90 and 180 degrees. Its lip stays on the same wall of the crack, and the lit wall matches the lit face of the nearest hill.

## 3. The other two rough edges

**Hard edges crawl (thin lines far away flicker as the view moves).** My rule, three parts:
1. **Everything is fixed to planet coordinates and decided by a hash of the cell,** never by screen position. The pattern cannot slide when the camera moves; it can only be sampled at a different place (already the ground-depth rule).
2. **A line has two flat widths, not a fade.** A crack at least **2 px** wide on screen is drawn in the **throat** tone; a crack **1 px** wide is drawn in the **seam** tone (the table's half-way tone). Never under 1 px, never in a tone between. Two flat steps are not a fade; a half-covered thin line (the usual cause of crawl) is what this removes.
3. **A crack disappears by whole octaves, not by thinning:** it follows the pattern's octave rule (nearest two octaves, under 2,400 units, are drawn; beyond, the crack is dropped at the octave change). Seams under 7 px wide are dropped by the same rule (ground-depth). At the change, what remains must be the larger shape (the throat band of the big fault), not a smaller copy.
- **If it still crawls** after the 1 px edge: widen the line to 2 px in the seam tone at that distance; do not blur and do not lower the contrast.
- **Check:** pan the camera at the game's speed (a fighter's dash) over a crack field at 1,500 to 3,000 units, record two seconds, and count the pixels of a line that change between frames at rest and while moving. The flash analyser's count half is enough; no new tool.

**Cracks that run toward the camera after a turn.** **Acceptable, and wanted:** a crack running toward the camera is the same cue as the road's centre line in the city sheet, converging to the horizon. It reads as depth. Four rules:
1. **Draw it at its real width, as a wedge** that widens toward the camera. Do not hold a screen width constant to keep it tidy; a crack that stays one width at every depth reads as standing up, not lying down.
2. **Its far end follows the 1 px rule above,** and is dropped by octave, not narrowed to a point.
3. **No crack is drawn on the line between the fighters and the camera darker than L* 14** (the floor above), and none brighter at the lip than the table's value. Cracks never become a marker or a lead-in to anything: ADR 0010's "no markers over the fighters". If one lies straight through the fighters' band the throat is the only part drawn there; its lip stops.
4. **The same crack, seen again after the next turn from the side, shows its other face.** That is correct; it is one object in the planet, and nothing is regenerated.

## 3a. A slide's trench floor differs from a crater's (18 December)

**Yes, one step lighter.** A crater is a pit the blow punched, with a deep dark floor (the toy's `#2f2219`, lifted by the 0.88 ruling in `docs/art/crater-look.md`, about L* 15). A slide trench is a shallow scrape in the surface that stays open to the light, so its floor is the disturbed subsoil, not the pit's shadow.
- **Trench floor = the biome's `subsoil` mixed 35% toward `#0d0f18`** (plains: `#4a3b2d`, about L* 26; rock and ice by the same formula from their own shade source in the table above). Crater floor unchanged.
- **One wall step per side** (lit on the sun side, shade on the other, from the table's lip and throat tones), not the crater's two rings: a trench is a groove, not a hole.
- **Never the beam scar's char** (`#262021`): a trench is earth, a scar is burn. Keep the 14 L* throat floor.

## 5. Rendering's G1 cracks: keep, with three number changes (18 December)

Read in place: the town stills at ticks 160, 200 and 262 (a big bowl in a night street), the rock crop and the village flight still. I could not play the GIF, so growth over time is read from the stills only.

**Keep:** the tones (throat, lip, seam: they match section 1), the 1 px edge, the lip on the sun side and none along the light, the slabs and tipped plates on paving, the star spokes on rock (each reads as a break with a lit wall, not a drawn line), the cracks stopping at the bowl's rim and growing out by the tip, and the widths. The paving joints with lit lips are the look Orb asked for.

**Rendering's risk is real: at the largest blow the street goes busy.** At tick 262 the whole lower third of the picture is dark lines, across the full width, and the throats are the darkest thing on the ground, so the fighters' dark legs compete with them. Numbers to change (all in `data/render/ground-cracks.json`):
1. **`reach.radii`: [1.25, 1.5, 1.8] to [1.2, 1.35, 1.5]** (the top tier from about 860 to about 720 units at energy 9). The crack still outruns the bowl's rim by half a radius, which is what makes it read as a break, but stops short of the buildings.
2. **`slabs_tilted.shatterLines`: [1, 2, 3] to [1, 2, 2]**: the third line is the one that makes the foreground a mesh.
3. **`lines.bandNoLip`: 150 to 220:** no lip within 220 units of a fighter, throat only, so the lit edges never sit behind a fighter's silhouette.

**Do not change:** `throatMinL` 14, `throatMix` 0.55, `lipShare`; lowering the contrast would only turn a crack into a stain. If it is still busy after the three changes, cap the number of crack lines drawn in the nearest fifth of the picture (below the fighters) rather than thinning the lines: the near lines are the widest and carry the most weight.

**Verdict:** go into Orb's copy once the three numbers are in and Rendering's both-modes flash check has passed (growth is by the tip, no fade, so I expect it to).

## 6. The planet-fixed beam scar's edge: keep, with two changes and one question (18 December)

Read in place: stills 1, 3 and 5 (old on the left, new on the right; 2 and 4 not opened). The scar look is `docs/art/crater-look.md`, "A scar takes the look below".

**Keep:** the edge as built (the hard 1.5 px edge, the singe fringe at 1.33x and 0.72, the outline's variation keyed to distance along the run, the taper). It runs unbroken along the beam's track, the pale wedges are gone, and it stays put on the ground through the turn, which is the point. The width reads as a beam's and a fighter can stand on its edge. The taper's ends are not in the stills I opened.

**Change:**
1. **Lift the char core from `#262021` (L* 13) to `#302a2b` (about L* 18).** In still 5 the near-black band is wide and a fighter's dark legs stand on it; this is the same floor rule as the crater's and the throat's (nothing on the ground darker than L* 14, with a little margin because the band is large). The stripes move with it (`#2a2425` to `#352f30`).
2. **Cracks inside the scar core draw throat only, no lip.** In still 5 the lit lips inside the black read as loose sticks lying on it. On the fringe and outside, cracks as normal.

**Question for Rendering:** in stills 1 and 3 the core is a warm brown, not the char. If that is the biome's scorch tone replacing `#262021` (the rule allows it), it must stay cool or neutral and not read as earth, because a brown core reads as a pit; if instead it is the crater look on a beam trench with `deform` above 0, it is right as it is and these two changes apply only to the flat scar.

## 4. G2a's first stills

Send them when ready. I will read them against the ground-depth sheets (`art/concepts/ground-depth/`) for: the pattern's real size and its convergence, the haze steps, slope shading and the details, and this page's tones, edge and lip. They were drawn from a camera model, so the look gate tunes them; where the game and a sheet differ I will say which should move.

## Ruling (21 December): throats a step lighter

**No throat is darker than L\* 22** (it was 14). The EP, on the layered rock picture: a crack beside a fighter read as dark as the fighter's outline (about L\* 9 to 11). A crack that lightened only near a body would move with the fighter and read as a marker, so every throat is lifted instead. Where a row in the table above is darker than 22, mix it toward `#b8a898` until it reaches 22.
