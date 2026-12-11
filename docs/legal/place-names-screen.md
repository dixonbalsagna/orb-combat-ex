# Generated place names: the screen (RL-386)

Legal, 2026-12-10. A screen, not legal advice. Read for this: `docs/narrative/place-names.md`, `place-name-samples.md`, `data/narrative/place_names.json`, and by script the whole table (`docs/narrative/pending/place_names_table2.json`, 5,537 names).

**Verdict.** Every stem and every ending is cleared. No word comes out of the lists. **17 finished names are struck:** add them to `blocklist`.

## 1. Narrative's unsure list

| Item | Ruling |
| :--- | :--- |
| Endings -fell, -watch, -haven, -crown | Cleared. Ordinary words. The risk is in particular joins, listed below |
| Stems anvil, canopy, ladle, rivet, beacon, crucible | Cleared. A brand or a game using the plain word does not reach a longer invented town name. None of these words alone is ever a name |
| Compounds that are real villages | The rule in section 3 |
| Bell Tower | The data key is already `clock_tower`. The caption **"Bell Tower"** still stands in `docs/world/campaign-map-data/planet-7-medium.json` (and the README): change it to **"Clock Tower"** before any map shows it (RL-214). **Bellgate stays** |

## 2. Struck: add to `blocklist`

| Names | Why |
| :--- | :--- |
| `cloverfield`, `sunwell`, `anvilgate`, `thornwatch`, `greywater`, `larkrise` | A well-known title or place in a film series, games, a board game, a fantasy series or a TV drama. (`greywater` is also the word for waste water) |
| `signalgate` | The nickname of a recent political scandal |
| `shoalhaven`, `stillwater`, `ridgefield`, `branford`, `longwood` | Real towns or cities of about 15,000 people or more |
| `jaywick` | A real village in the news for hardship |
| `harefield`, `millhaven`, `thorncross` | Real places known for a hospital or a prison |
| `sunwatch` | A real Native American heritage site |

**Three are on the sample planets now** and change when the samples are regenerated: Jaywick (planet 7), Cloverfield and Longwood (planet 12). Planet 7 is the one the campaign toy draws, so strike before the toy shows names.

Checked on the web 2026-12-10: Anvil Gate (a novel in a major shooter series), Thornwatch (a published board game). The others are from my own knowledge, not searched again.

**Recommended, Narrative's call, not a strike:** drop the cold stem `hoar`. Its names ("Hoarwell", "Hoarfold") sound like a vulgar word when read aloud.

## 3. The rule for a compound that is also a real place

A name that matches a real place **stays**, unless any one of these is true. Then it goes on the blocklist.

1. The place is a town or city of about 15,000 people or more.
2. The public knows it for harm or hardship (a disaster, a crime, poverty).
3. It is known for a school, hospital, prison, place of worship, or a heritage or sacred site.
4. It is a place, group or title in a well-known game, film, book or show.

Otherwise a small village or a hill with the same name is chance: harmless, and no reason to act. A name never comes with the real place's own details (county, landmarks, street layout). Dropping a name costs one word, so when unsure, drop it. Anything reported later is struck the same way.

## 4. Is a full table screen needed?

**A rule plus these strikes is enough for now:** placeholder names in private builds and friend tests.

**Before a public build or store page shows generated names,** run the whole table once against a list of real towns of 15,000 or more. I have no such list here. The usual one is GeoNames `cities15000.zip` (download.geonames.org, a few MB, CC BY 4.0), used only to check and never shipped. Downloading it needs Orb's yes.

**What the table has already had:** a script search for death, religious, school, slur and rude strings (only `hoar` turned up), and a match against a hand list of real and fictional places from memory. A hand list misses things. That is what the town list is for.

**A name used as a title, mode name or marketing word** still gets a formal search first.

## 5. One canon name: Everhold

Everhold, the planet-7 name, is also a town in Square Enix's *Octopath Traveler* (checked on the web 2026-12-10, fan sources). My earlier screen passed it as a plain compound and did not find this.

It is not a bar to using it in a private build: an ordinary two-part word, one town among many in another game. **Never in a title, mode name, store text or marketing.** I recommend renaming it before the campaign map is public. Narrative already asks Orb to confirm a ban on "-hold" endings (their question 3); if Orb confirms, the rename settles this too.
