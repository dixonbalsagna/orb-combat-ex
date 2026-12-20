# Orb's 19 December playtest: World's bugs, causes and fixes

Measured on main with a probe over six medium planets (seeds 7, 11, 23, 3, 5, 13; touch 3): [runs/playtest-1219/probe.gd.txt](runs/playtest-1219/probe.gd.txt), [numbers.txt](runs/playtest-1219/numbers.txt).

## 16 and 18: flat buildings (the largest fault)

**Cause.** Buildings are laid on a flat map of the planet measured from the match's first line: `x` along the line, `z` across it. A width in `x` covers less and less ground the farther a building is from that line (by the cosine of `z / R`, as longitude narrows toward a map's poles). Places are laid over the whole planet, so their widths are squeezed while their depths are true. The picture and the sim both use that map, so both see slivers.
**Size:** of about 3,400 buildings a planet, **2,600 to 2,900 are a little narrowed, 600 to 1,100 are under 70% of their width, 200 to 525 under half, and 8 to 62 under a fifth.** Seen only after the course turns or the fight travels, which is why it appears late.
**Fix (park first).** Give each building beyond the first line's own lanes a map width of `w / cos(z / R)` (held at 10 times) when it is laid, so its true width is what was drawn up. No renderer or sim change. It changes those buildings in the hashed state, so the planet-world golden moves.

## 7: buildings standing in water

**Cause.** A street building is checked for dry, level ground **only along the line** (`WorldTerrain._footOk` reads the strip), not at its own spot up to 2,200 units across it. The far-plan buildings are checked at their own spot; the street ones are not. **5 to 48 street buildings a planet stand in the sea.** Lakes are not it: none stands in one (the lake drain works).
**Fix.** The same check the far buildings have: leave a street building out if the ground at its own point is at or under the sea. Fewer buildings on coasts (people move with them), and goldens move.

## Roads in lakes, and 8: roads on the polar ice

**Roads on the ice: already fixed on main.** No painted road on the laid line touches ice on any of the six planets, and no place is chosen on ice. Orb's copy predates `streets_laid`: the old paint moved with the turned course (their minimap shows a sharp turn).
**Roads in water:** the paint covers a district's whole stretch, so where a coast or a lake cuts a district the road runs into it (4 to 147 of 1,300 to 2,500 sampled points in the sea; lake points on two planets, 2 and 20). The shader hides paint under the sea, not under a lake. **Fix (Rendering):** no street paint where there is standing water; World can cut the stretch at water if Rendering prefers data.

## 4: the same skyscrapers over and over

**Cause, twofold.** A city's plan lays **five bands**, and **each band lays the whole archetype with its landmarks**: about 4 copies of every landmark tower a city (most 5). And every city on every planet is the one archetype.
**Fix (quick):** landmarks in the middle band only. **Fix (next):** each city draws its own mix from the seed: its height scale, its shapes' shares, which landmarks it has. That is the variety the generation tool needs too. Both move goldens. Art should say which shapes may share a city.

## Order

1. The squeeze (16, 18). 2. Sea buildings (7). 3. One set of landmarks a city (4). Each parked alone, with a check. Per-city variety goes in the generator work.
