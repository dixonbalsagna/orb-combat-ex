# Place names for generated planets

Owner: Narrative and Fighter Identity. **Version 2, 2026-12-10** (version 1, 2026-10-16, was written for the old six-biome planet; it is in git history). For the campaign map: every city, town and large feature on a generated planet gets a name that sounds like it belongs with the nine canon names. **Options for Orb. Legal screened the words on 2026-12-10 (RL-386, `docs/legal/place-names-screen.md`): every stem and ending is cleared and 17 finished names are struck.** Presentation only: nothing touches the sim or World's code.

| File | What it is |
|---|---|
| `data/narrative/place_names.json` | The word lists and every number below |
| `docs/narrative/place_names.py` | The reference implementation and its checks |
| `docs/narrative/place-name-samples.md` | The five sample planets, every name (generated) |
| `docs/narrative/pending/place_names_table2.json` | Every name the lists can make (5,500), for Legal's screen |
| `tools/schemas/narrative-place-names.schema.json` | The schema |

## 1. The shape of a name

The canon nine are plain English compounds that say what a place is or does: Bellgate, Kilnstead, Farwatch, Netmend, Longwater, Furrowlea, Deepholt, Sunwaste, Anvilfell. So every name is **one word of at most 12 letters: a stem (what you would see or do there) and an ending (what kind of place it is).**

| Thing | Stem from | Endings | Examples |
|---|---|---|---|
| **City** | the ground it stands on, or the planet's trade (section 3) | gate, haven, cross, ford, rise, wall, market, steps, yard, bridge | Crucibleyard, Anchorwall |
| **Town** | the ground it stands on | stead, lea, wick, field, mere, by, end, well, post, watch, fold | Cloverwell, Snipefold |
| **Ocean** (largest) | a size or mood word, or a coast word | water, sound, main, wash | Longsound |
| **Plains** (largest) | the same, or a field word | lea, sweep, flats, field | Linnetsweep |
| **Forest** (largest) | the same, or a wood word | wood, shade, weald, bough | Mossweald |
| **Desert** (largest) | the same, or a dry word | waste, sands, pan, glare | Agavepan |
| **Mountain range** | a rock or height word | fell, teeth, spine, heights, crags, rampart, steeps, edge | Cragrampart |
| **Peak** (six tallest) | a rock or height word | horn, pike, head, tooth, spur, peak, crown | Ibexspur |

**City against town** is carried by the ending alone, so a map label says its size even before the icon does: a city is built (a gate, a wall, a market), a town is settled (a lea, a well, a fold). World reports no other sizes.

**Stems by ground.** Ten banks of about 20 to 30 words each, one for every ground World reports: plains, savanna, forest, jungle, wetland (and lake), taiga, cold (tundra, ice sheet, sea ice), desert, coast (beach, ocean), high (highland, mountains, volcanic). They are mostly birds, plants, tools and rock: distinctive words, which collide with fewer real towns than colours or compass points do. There is no black, red, king, winter, river, dusk or north.

## 2. How a seed picks, and how clashes are avoided

- **The pick:** FNV-1a (32-bit, integers only) of `pn2:{seed}:{size}:{kind}:{key}:{salt}`. The low bits pick the stem; the next bits say where to start in the endings. The `key` is World's place `id` for a city or town, the ground for a region, and the rank (0 first) for a range or a peak. Nothing is stored and nothing is drawn from the sim's random stream.
- **The order is fixed,** so the same planet always gives the same names: canon names first, then regions, ranges, cities by id, towns by id, peaks.
- **No repeats.** Every name on a planet is different, and none is within one letter of another. A stem is used once while the bank has a free one, and never more than twice (only the big planet needs a second use: 10 stems of 131 names).
- **Endings stay varied:** the least used ending is taken first.
- **Refused, then the salt moves on:** a doubled letter at the join, "-by" after y or b, the same word twice, the blocklist, an unsafe substring (a rude word hiding across the join), a fighter's or a home's name as a stem, anything over 12 letters.
- **Endings that are never used:** -hold, -holt, -reach, -quay (Orb's homework answer "every place name", recorded 2026-11-13 and still to be confirmed).
- **The canon nine stand** where World's data carries them (planet 7), their stems are not reused on that planet, and no other planet can generate any of the nine.

## 3. A flavour for each planet (optional)

A hash of the planet picks one trade of five: **foundry, harbour, weaving, milling, signals**. About half of its city names then take a stem from that trade, so one planet's cities read as a world of kilns and ladles and another's as looms and bobbins. Towns and features stay with the land. It costs nothing to turn off (leave the flavour bank out of the pick).

## 4. What it covers and what it does not

- **Named:** cities, towns, the four largest regions, every mountain range in World's list, the six tallest peaks. That is 31 names on the small planet and 131 on the big one.
- **Not named:** lakes (World's summary lists them only along a ring, with no identity), roads and borders (there are none), and city landmarks (World's data has none outside canon). If landmarks come, they are two words (a stem and Tower, Bridge, Light, Rock, Stair or Falls), never a spire, chapel or bell tower.
- **Names move if the generator moves.** They are tied to World's place ids; if the planet's data changes (`dataHash`), a place may get another name. A saved campaign should keep its names (section 6).

## 5. Originality, and Legal's rule for a real place

Every word is an ordinary English word, joined by us. **Legal's screen (RL-386, 2026-12-10) cleared every stem and ending,** including the ones I was unsure of (-fell, -watch, -haven, -crown; anvil, canopy, ladle, rivet, beacon, crucible). It struck 17 finished names, now in `blocklist`, and I dropped the stem "hoar" (its names sound vulgar read aloud).

**The rule for a compound that is also a real place** (Legal's, section 3 of its screen). A name that matches a real place **stays**, unless any one of these is true; then it goes on the blocklist:

1. The place is a town or city of about 15,000 people or more.
2. The public knows it for harm or hardship (a disaster, a crime, poverty).
3. It is known for a school, hospital, prison, place of worship, or a heritage or sacred site.
4. It is a place, group or title in a well-known game, film, book or show.

Otherwise a small village or a hill with the same name is chance and is no reason to act. A name never comes with the real place's own details (county, landmarks, street layout). **Dropping a name costs one word, so when unsure, drop it.** Anything reported later is struck the same way.

**What is still owed.**
- This is enough for placeholder names in private builds and friend tests. **Before a public build or store page shows generated names,** the whole table is checked once against a list of real towns of 15,000 or more (Legal names GeoNames `cities15000.zip`, used only to check and never shipped; downloading it needs Orb's yes).
- A name used as a **title, mode name or marketing word** still gets a formal search first.
- **Everhold** (the planet-7 name) is also a town in a published role-playing game. It is fine in a private build and is never used in a title, mode name, store text or marketing; Legal recommends renaming it before the campaign map is public. It goes to Orb with the -hold question.
- **Deepholt** (canon) uses an ending Orb's answer would ban; I have not renamed it.
- Seed 7's canon landmark caption still reads "Bell Tower" in World's summary (the data key is already `clock_tower`). It should read **"Clock Tower"** before any map shows it (RL-214). Bellgate stays.

## 6. What it needs from others

- **World:** nothing in the sim. For a saved campaign, a `name` field on each place, region, range and peak in the campaign's own save, filled once when the campaign is made, so a later data change cannot rename a visited town. The summary already has `name` fields (null today) except on peaks.
- **Whoever draws the map (UI or the prototype):** call the same rules (a short GDScript or JavaScript port: FNV-1a, the order in section 2, the refusal list), or read names generated by the Python script for the five sample seeds.
- **Tools:** later, a check that a port gives the same names as `place_names.py`.
- **World:** the "Bell Tower" caption in the campaign map summary (section 5).

## 7. Questions for Orb

1. Do these sound like the same world as Bellgate and Longwater, or should they be stranger?
2. Keep the per-planet trade flavour?
3. Confirm the ban on -hold, -holt, -reach and -quay. If it holds, Deepholt and Everhold need new names. (Everhold is also a town in a published game, so it should change before the campaign map is public either way.)
