# Character Toy

A one-page toy that gives a rough preview of a fighter who grows across campaign runs. Open `index.html` in Chrome by double-click. Nothing to install, nothing leaves the PC, and it reads and writes no game file.

Built for Orb's asks of 2026-11-29 and 2026-11-30 (`docs/ep/vision.md`: the grown-fighter words; hair, transformation cosmetics and size; the campaign map and progression), to the EP's directive `docs/ep/briefs/character-toy-directive.md` and the outline `docs/ep/proposals/custom-character-toy-outline.md`. Made with AI assistance (Claude).

**Every name, price, budget, gate and fight result in it is a placeholder for Orb to react to. None of it is balance, and none of it is in the game.** Where it would live in the game is in `docs/ep/proposals/character-toy-to-game.md`.

## The three tabs

| Tab | What it shows | What you do there |
| :--- | :--- | :--- |
| **Campaign** | A branching route from the first mission to the boss, and a table of every playthrough so far | Click a lit place to go there, or let the toy play by its rule |
| **Fighter** | Your fighter with their aura, a beam and a blast; the hair controls; three places to try freely | Change the hair; try cards outside the campaign; step through the transformation levels |
| **Moves** | Two stick figures and two buildings | Press a move to see it acted out on a dummy |

The right-hand side is always there: the run, the transformation ladder, the sheet (the fighter in plain words), how you end a fight, and save and load.

## Playing the campaign

1. **Click the first mission.** A fight is settled at once by one roll: the more your fighter has grown, the better the chance. The toy says what the chance was.
2. **A win gives a reward:** a choice of two cards for one system. Take one, or take nothing.
3. **Then choose where to go next.** Each place leads to the ones beside it in the next column. Point at any place to see what it may give.
   - **A fight (F):** two cards for the system it names, if you win.
   - **The Dojo (D):** fighting style, grabs, the melee finisher, each transformation level's look, size, and the next transformation level.
   - **The Ancient temple (T):** the energy look, the special energy attack, the signature, the energy finisher.
   - **The High-tech training laboratory (L):** style, grabs, the special attack, the signature, both finishers, and a wildcard as its third card.
4. **At a place, three cards.** Point at one to see it on your fighter. Take one, press **Dismiss all three** for three new ones, or **Leave**.
5. **The boss (B)** ends the playthrough, won or lost. A win gives three cards from any system. The next playthrough then starts on a new route, harder than the last for the first nine playthroughs.

**Automatic play.** "Auto: one step", "Auto: finish this playthrough" and "Auto: play N more" let the toy play by a stated rule: go where there is most room to grow; take a transformation level when it is offered; otherwise take the card that adds most to a budget without straining it; otherwise a look; otherwise nothing. It is seeded, so the same seed plays out the same way.

**The table under the map** has one row a playthrough: the route taken, what was taken at each stop (point at a mark), whether the boss was beaten, the transformation level, and how much of the budget is used. **See the fighter** shows that playthrough's fighter as they stood at the boss; **Back to now** returns.

**Transformations and the campaign.** Nothing to do with transforming is offered on a first playthrough. Level 1 also needs **the feat**, and the toy has two candidates to try, chosen under "The feat is" in The run:
- **Beat the boss.** The stand-in's first guess.
- **Beat the boss, and win a fight from the brink.** Game Design's proposal: a comeback, which can be earned from the first playthrough. In the toy a won fight is sometimes "won from the brink", more often the worse its odds were, and the toy says so.

With the feat done, the Dojo offers level 1 from playthrough 2, level 2 from playthrough 3 and level 3 from playthrough 4. Orb's words on the gate were "not my final call".

## The build: budgets, strain and the shelf

Game Design's rules (`docs/design/character-toy-budget.md`) and Combat's parts and prices (`docs/combat/character-toy-lists.md`):

- **One budget a build track:** fighting style and size 10, grabs 14, special energy attack 10, signature 8, each finisher 6. Every part has a price from 1 to 4. The sheet shows "uses 7 of 14" on each row.
- **A card is never hidden for costing too much.** It says "over by 1".
- **Up to two points over is carried strained:** that track's moves would cost 10% more energy a point. The sheet says so, and offers ways to ease it.
- **More than two over: make room first.** The card lists what can be shelved in that track. A part or technique you shelve is kept on **the shelf** (a row on the sheet) and can be put back later if it fits inside the budget; the sheet then also offers what to shelve to free its place. A size step, a leaning or a lock is given up, not shelved.
- **Grabs** are one catch, one hold and one release. The ankle wheel needs the leg catch or the dive catch; the building send needs the wheel. Up to three grabs.
- **The special energy attack** is a base (two mines, four traps, four thrown shots) and up to three techniques. One way of moving and one way of multiplying at most, and the techniques' trade-offs may not stack past Game Design's bounds.
- **The signature and the finishers** are a kind and a few parts. A re-roll of a part is free; locking a part costs 1; every kind costs the same.
- **The fighting style** costs a point for each leaning moved away from its base style. **Size** shares its budget: a step is 1, and it is offered only at the Dojo, once level 1 is open.

## The look

- **Energy:** one recipe draws the aura, the beam and the blast. A new aura can mean a new beam, unless you tick **Pin the beam**.
- **Hair:** four styles as a proof of concept (Spiked, Curls, Tied tail, Long and loose). Each has its own options at base. At each transformation level it has its own shape from that style's list (spikes fan out or gather into a crest; the tail splits or comes loose; curls bloom; long hair gathers into a crown), its own motion, colour, glow, and a step or two either way on its own sliders. The strip of four heads shows base to level 3 side by side; click one to change that level.
- **Each transformation level** also has one change to the aura and up to three body pieces: glowing ki armour, crystals growing from the shoulders, forearms or brow, marks, shining eyes, a mantle, a broken ring behind the head.
- **Size** is how big the last form gets: up to 15% bigger, with each rise from level to level half the one before. **On screen only.** Size in the fight is possible and comes after the alpha.

## Any mix is the player's own

Orb's decision of 2026-12-01 (`docs/ep/vision.md`: "lift the block"): a player may combine any hair colour, style and aura at any level. Hair colours, styles and auras are separate choices, and what a player makes of them is theirs.

- **The toy takes every pick you make.** No hair choice is greyed out, and a loaded file is kept exactly as it was saved.
- **Legal's whole-look check stays on what the team ships or shows:** presets, the default fighters, marketing and store pages, and anything named (RL-332). It is not a rule on a player's own mix.
- **What the toy itself picks is still checked** (Legal's reading in RL-332: the game chose it, the player did not). The whole look Legal checks is gold, white or silver hair, standing up or grown longer, with a matching flame-like aura (RL-310, RL-317). A random starting fighter never has it, and a card the toy rolls never newly creates it: such a roll is quietly drawn again. Nothing on screen mentions it, and it never touches a look you made yourself. The rule is data (`guard` in the catalogue), and the same check (`lint` in the engine) is what a preset or a default fighter would be run through.

## The Moves tab

Tick **Slow** to read each beat. Each button plays one move, put together from the parts the sheet lists: the fighting style (five blows drawn from its leanings), each grab (its catch, its hold, its release), the special energy attack with its techniques, the signature, and the two finishers. Change a part and the same button plays differently. The caption says what each beat is, and says so where a kind of move has no use for one of its parts. The figures wear the fighter's hair colour and size. A thrown body tumbles and lands in a heap; a spinning blow turns. The poses are the toy's own stand-ins, a few numbers each; they are not the game's animation.

## Other controls

- **Playthrough and Feat done** can be set by hand, to skip ahead. Turning them back locks the levels again.
- **Seed, New run, Undo:** the same seed and the same clicks give the same cards and the same fights. Undo steps back one click.
- **End the fight with:** energy finisher, melee finisher or a plain last hit. The player chooses; any attack may end a fight. The next fight you win on the map ends that way.
- **Save and load** (closed until you click it): Save file, the file chooser, Use this text and Copy. The file carries the fighter, the route, the shelf and every finished playthrough.

Adding `?seed=7` to the address opens on that seed; `?tab=fighter` or `?tab=play` opens on that tab.

## The save format

The look spec's made fighter (a look and a build under one name), plus the campaign's own record:

```json
{
  "schema": "fighter.made/1", "id": "made_00001", "name": "Unnamed fighter", "base": "PROTAGONIST", "beamFrom": "aura",
  "look":  { "schema": "look.profile/1", "id": "lp_0a1b2c3d", "parts": {
               "energy": { "v": 1, "trail": 0.25, "layers": [ ] },
               "hair":   { "v": 1, "picks": { "style": "hair_spiked", "parting": "part_none", "colour": "hc_black", "highlight": "none" }, "tune": { "length": 1, "volume": 2, "spikes": 3 },
                           "forms": [ { "level": 1, "shape": "spiked_fan", "tune": { "length": 0, "volume": 1, "spikes": 0 }, "colour": "same", "glow": 1, "motion": "motion_flicker" } ] },
               "_forms": { "v": 1, "levels": [ { "level": 1, "aura": "form_aura_swell", "layers": [ "form_layer_ki_chest" ] } ] } } },
  "build": { "schema": "fighter.build/1", "base": "PROTAGONIST",
             "picks": { "style": { }, "grabs": [ { "catch": "catch_leg", "hold": "hold_wheel", "release": "release_building" } ],
                        "special": { "base": "special_spark_mine", "tech": [ "tech_seeker" ] },
                        "signature": { "frame": "sig_held_line", "parts": { "path": { "v": "path_level", "lock": false } } },
                        "finisherEnergy": { }, "finisherMelee": { }, "beam": "beam_lance", "rally": "second_wind" },
             "tune": { "health": 0, "speed": 0, "damage": 0, "beam": { "width": -1, "reach": 1, "sweep": 0 }, "size": { "steps": 1, "table": [1000, 1029, 1043, 1050] } } },
  "toy":   { "seed": 1, "playthrough": 2, "feat": true, "level": 1, "shelf": [ ], "map": { }, "history": [ ] }
}
```

- **Loading checks the build and refuses it with a plain reason:** an unknown id or key, a decimal, a number outside its band, a part without the part it needs, techniques that can't share a move, a size table that doesn't match its step, or a track more than two over its budget.
- **A look is never refused or changed on loading:** an unknown piece falls back, and nothing else is touched.
- **The look fits the landed look profile's shape** (`tools/schemas/vfx-look-profile.schema.json`).
- **Saved while cards are open at a place on the route,** the file steps back to before that place.
- What the toy found out about the format is in `docs/ep/proposals/character-toy-to-game.md`.

## How it is put together

- **One file, three data blocks.** `id="catalog"` is the energy toy's catalogue, unchanged. `id="toy"` is this toy's catalogue: places, tracks, parts, prices, budgets, hair, the size curve, the check on the toy's own rolls, the campaign's numbers and the aura-to-beam table. Changing a price or adding a part is an edit to that block only.
- **The engine (`id="engine"`) touches no page element,** so the same code runs in the page and in a plain script that checks it.
- **Seeded.** One stream of random numbers a run. Every card, every fight roll and every choice of the automatic rule draws from it in order.
- **A card holds the whole fighter as they would be.** Pointing at it shows that fighter; taking it swaps them in.
- **Nothing is worked out in a fight.** The beam from the aura, the size table, and the budget sums all run when a fighter changes or a file is loaded.

## Copied from the energy toy

From `prototype/energy-toy/index.html` at commit 31e7813d (VFX's; not edited):

- **The energy catalogue:** unchanged.
- **The shaders** (`VERT`, `COMMON`, `LAYERS`, `COMPOSITE`): unchanged except for two marked additions. `uBeam` and `beamBody` let the beam's outline show the family, width and reach the aura picked. `uFig` and `figBig` let the large figure grow with its feet on the ground.
- **The recipe code** (`rangeOf`, `pick`, `newLayer`, `randomLayer`, `mutate`, `clean`): `Math.random` became the run's seeded stream; `mutate` no longer renames the look and reports which layer it removed; `clean` returns the look profile's `trail` and `layers`.
- **The drawing code** (buffers, `pack`, the brightness limiter): unchanged except for the two uniforms, the easing toward a new look, and a loop that keeps the rest of the page alive if the picture can't start.

## Checked

Run the checks yourself with `node prototype/character-toy/check.mjs` (plain Node, no dependencies, about a minute).

- **The engine, with no browser:** six seeds of 150 clicks at the three places, run twice: the same clicks gave the same cards and fighter; every card that can be taken gives a build that passes the check; making room always worked; export then import gave the same fighter and run at every step.
- **Combat's and Game Design's sums:** the base fighter spends what Game Design says; the ankle swing is 10; with the bearhug it is 15, one over, carried strained; all three of Orb's grabs (19) are refused; Orb's three mine wishes on a spark mine are 10 of 10; two ways of moving, two ways of multiplying, and low glow with wide trip and chain are refused.
- **The campaign:** four seeds of twelve playthroughs by the automatic rule, run twice, identical; three playthroughs by hand; every playthrough runs from the first mission to the boss; nothing to do with transforming on playthrough 1; every stored fighter is valid; a save made with cards open steps back.
- **Every player pick is taken:** every hair colour with every style, and every shape, motion and glow at every level, over a gold flame aura, by the controls and by a loaded file. Nothing is refused or changed.
- **The toy's own rolls are clean:** 3,000 random starters, and every card dealt to forty fighters over sixty visits and three automatic playthroughs each: none lands on the look Legal checks. A player who has made that look themselves is still dealt three cards everywhere.
- **Sloppy and hostile files:** refused with a reason, or loaded into a state that works.
- **In headless Chrome through the team's capture tool:** no errors; a fight, a reward, automatic playthroughs, a move played, a look back and a save and load all ran.
- **Four reviews by readers** (2026-11-30): the first sitting (eight readers, 23 points confirmed), the hair, guard, size and save code (six readers, 12 points), the campaign, budgets, Moves and stricter guard (eight readers, 26 points), and the Moves tab after its polish (four readers, 11 points). All confirmed points were fixed. The fixes after the last review, the second feat and the clinging lob's correction have had the engine checks, every move played to its end on 36 fighters, and the stills, not a further review. The rule on one hair-and-aura combination, which the second and third reviews covered, was lifted for players' own mixes on 2026-12-01 at Orb's decision and kept only as a check on the toy's own rolls; that change has had the engine checks, not a review.
- Stills are in `img/` on Orb's PC only (git-ignored). They are procedural shapes, and are not for publishing.

## Known rough edges

- **A fight is one roll.** It stands in for a fight so the route can be played; it says nothing about the game's balance.
- **The stick figures are rough.** A held body is one limp pose, and a body swung round a thrower swaps sides in one frame at each edge-on moment.
- **The hair is procedural:** tapered locks with a lit and a shaded side on a plain front-facing stand-in body. It shows four styles that read apart and change by level; it is a proof of concept, not a hair design.
- **The techniques' damage and arming factors** were the stand-in's reading of Combat's words; Combat has since confirmed them.
- Some energy behaviours (a crest that floats over the beam, rain shed from it) still run the beam's old full length.
- Hair, body pieces and size are drawn on the large figure only, not on the small one firing the beam.
- Typed fighter names are not screened. The toy never leaves the PC; in the game, typed names are one of the flags with Legal.
- The game's real pose names and catalogue ids are not in yet (the directive's third sitting).
