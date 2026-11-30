# Character Toy

A one-page toy that gives a rough preview of a fighter who grows across campaign runs. Open `index.html` in Chrome by double-click. Nothing to install, nothing leaves the PC, and it reads and writes no game file.

Built for Orb's ask of 2026-11-29 (`docs/ep/vision.md`, the grown-fighter words), to the EP's directive `docs/ep/briefs/character-toy-directive.md` and the outline `docs/ep/proposals/custom-character-toy-outline.md`. Made with AI assistance (Claude). This is sitting 1 of 3.

**Every name, price, budget and gate in it is a placeholder for Orb to react to. None of it is balance, and none of it is in the game.**

## What you do with it

1. **Visit a place.** Three buttons under the picture: the Dojo, the Ancient temple and the High-tech training laboratory. Each offers three cards.
2. **Point at a card.** The picture and the sheet show your fighter as they would be with that change. Rows that would change are marked on the sheet.
3. **Take one,** or press **Dismiss all three** to be shown three new ones, or **Leave**. Leaving counts as a dismiss, because coming back shows three new cards. While cards are open the three places are greyed out.
4. **Watch the sheet.** It lists the fighter in plain words, one row a system.

| Place | Offers changes to |
| :--- | :--- |
| Dojo (Chalkline Hall) | Fighting style, grabs, the melee finisher, transformation looks, the next transformation level |
| Ancient temple (The Still Terrace) | The energy look (aura, beam and blast), the special energy attack, the signature, the energy finisher |
| High-tech training laboratory (The Gauge House) | Fighting style, grabs, the special energy attack, the signature, both finishers. Its third card is always a wildcard |

The names in brackets are Narrative's placeholders, not canon.

**The wildcard** is either a card from any system at all (including ones the laboratory doesn't teach), or one card that makes two changes at once. That is the stand-in's reading, not Orb's ruling.

## The other controls

- **Playthrough** and **Feat done:** pretend how far the player is. On playthrough 1 no place offers anything to do with transforming. From playthrough 2, with the feat ticked, the Dojo always offers level 1. Levels 2 and 3 open on playthroughs 3 and 4. Turning the playthrough back, or unticking the feat, locks the levels again and closes any open cards. When each level opens is a placeholder: Orb's words were "not my final call".
- **Transformations:** the ladder. Press an unlocked level to see its look on the fighter. A level's look is one change to the aura and one to the body.
- **Seed, New run, Undo:** the same seed and the same clicks always give the same offers. Undo steps back one click at a time, and brings back the cards that were open.
- **Pin the beam:** unticked, the aura picks the beam, so a new aura can mean a new beam. Ticked, the beam keeps its shape and takes only the new look, and you may choose the shape yourself. Changing either closes any open cards.
- **End the fight with:** energy finisher, melee finisher, or a plain last hit. The player chooses; any attack may end a fight.
- **Save file, the file chooser, Use this text, Copy:** the fighter as a small text file. Save it, pick a saved file to load it, or edit the text in the box and press Use this text.

Adding `?seed=7` to the address opens on that seed.

## What sitting 1 does not have

- **No Play buttons.** Grabs, the special attack, the signature, the finishers and the fighting style are shown in words and bars. Acting them out on a dummy is sitting 2.
- **No dummy and no buildings on the stage** yet, for the same reason.
- **No lists from the directors.** Every part and price is the stand-in's placeholder. Combat's, Animation's, Game Design's and Narrative's lists replace them in sitting 2.
- **No preview on a route map.** The toy has three buttons, not a map.

## How it is put together

- **One shape for every system.** A track is a base, a few parts and a few technique slots, saved as catalogue ids and whole numbers. The Dojo's cards and the temple's cards are made by the same code from different tracks.
- **The catalogue is data.** The block marked `id="toy"` in `index.html` holds the venues, tracks, parts, techniques, prices, budgets, gates and the aura-to-beam table. Changing a price or adding a part is an edit to that block only.
- **Look and build are kept apart** (look spec, section 13). The look is drawn only. The build is what the fighter can do, inside a budget. The transformation level and any extra budget belong to the campaign's record, not the fighter.
- **Offers are seeded.** One stream of random numbers per run; every card, and every random choice inside a card, draws from it in order.
- **A card holds the whole fighter as they would be.** Pointing at it shows that fighter; taking it swaps them in.
- **The beam follows the aura.** Each energy shape and behaviour leans toward beam families and toward steps of width, reach and sweep. The leans of the recipe's layers are added up, the highest family wins, and the steps are made to sum to zero. No random draw. Colours and materials don't count.
- **Budgets.** Each grab, the special attack, the signature and each finisher has a budget. A part or technique has a price, a tuned step up costs a point, a step down frees one. A "deeper training" card adds a point of budget; it is marked as campaign power, because whether that carries into versus is an open question.
- **The fighting style costs nothing.** A lean toward one thing is a lean away from another.

## The save format

The file is the look spec's made fighter (a look and a build under one name), plus a block of the toy's own:

```json
{
  "schema": "fighter.made/1", "id": "made_00001", "name": "Unnamed fighter", "base": "PROTAGONIST", "beamFrom": "aura",
  "look":  { "schema": "look.profile/1", "id": "lp_0a1b2c3d", "parts": { "energy": { "v": 1, "trail": 0.25, "layers": [ ], "_forms": { "v": 1, "levels": [ ] } } } },
  "build": { "schema": "fighter.build/1", "base": "PROTAGONIST", "picks": { }, "tune": { } },
  "toy":   { "seed": 1, "playthrough": 1, "feat": false, "level": 0, "grown": { }, "taken": [ ] }
}
```

- **Loading checks the build and refuses it with a plain reason** if an id or a key is unknown, a number is a decimal or outside its band, the beam's steps don't sum to zero, or a track is over budget. **A look is never refused:** an unknown piece falls back.
- **The look is in the landed look profile's shape** (`tools/schemas/vfx-look-profile.schema.json`): an id, and `parts.energy` with `v`, `trail` and `layers`.
- **A level the file claims but the playthrough and feat don't allow is lowered on loading.**
- **Where it differs from section 13's sketch**, as findings for the real format:
  - Section 13's `picks` is flat (one id a slot). Several grabs, and a list of techniques on one attack, don't fit that; the toy nests them.
  - The toy keeps each attack's tuned steps beside its parts, not in one `tune` block.
  - The landed look schema has no place for transformation looks, so the toy keeps them at `parts.energy._forms` (an underscore key, which the schema lets through). The spec reserves `parts.energy.forms`.
  - The look's layers carry decimals, as the landed schema allows; only the build is ids and whole numbers.
  - The transformation level and the extra budgets are in `toy`, standing in for the campaign's record.

## Copied from the energy toy

From `prototype/energy-toy/index.html` at commit 31e7813d (VFX's; not edited):

- **The energy catalogue** (`id="catalog"`): unchanged.
- **The shaders** (`VERT`, `COMMON`, `LAYERS`, `COMPOSITE`): unchanged except for one marked addition, `uBeam` and `beamBody`, so the beam's outline shows the family, width and reach the aura picked.
- **The recipe code** (`rangeOf`, `pick`, `newLayer`, `randomLayer`, `mutate`, `clean`): `Math.random` became the run's seeded stream; `mutate` no longer renames the look and reports which layer it removed; `clean` returns the look profile's `trail` and `layers` and no name.
- **The drawing code** (buffers, `pack`, `frame`, the brightness limiter): unchanged except for the `uBeam` uniform and where the recipe comes from.

The energy toy's own README describes the recipe, the catalogue's tiers and how the picture is drawn.

## Checked

- The engine was run with no browser: seven seeds, 160 clicks each, twice over. The same clicks gave the same offers and the same fighter; every card gave a build that passes the check; export then import gave the same fighter at every step; no transformation card appeared on playthrough 1, or after the levels were locked again; tampered files were refused; the saved look fits the landed schema's keys.
- Opened from disk in headless Chrome through the team's capture tool: no errors.
- One review by eight readers against the directive and the outline (2026-11-30): 23 points confirmed, all fixed in this sitting except three wording choices left for sitting 2 (the word "Frame" on signature and finisher cards among them).
- Stills are in `img/`. They are procedural shapes only, and are not for publishing.

## Known rough edges

- Some energy behaviours (a crest that floats over the beam, rain shed from it) still run the beam's old full length, past where a shorter beam ends.
- A sweeping beam's sweep step shows as how far it bends. On other families the sweep step is on the sheet and not in the picture.
- Across forty seeds every beam family turned up, but unevenly: straight, split and wide often, twin and sweeping seldom. The table is a first guess.
- The body pieces a transformation adds are drawn on the large figure only, not on the small one firing the beam.
- A level's look that adds a layer to a look already holding five takes the place of the last layer.
- A two-change wildcard card can be long; the left side scrolls.
- Typed fighter names are not screened. The toy never leaves the PC; in the game, typed names are one of the flags with Legal.
