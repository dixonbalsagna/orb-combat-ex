# From the character toy to the game

2026-11-30, brought up to date 2026-12-01 (the overhaul's three sittings: stacking hair, unlocks, the shareable file; then coins, the rival and the transformation tree; then the face, the outfit, the stance, titles and aura tints on rewards; then skin tone, body shape and the Moves figure wearing the look). From Orb's stand-in, for the EP. One page: where each thing in the toy (`prototype/character-toy/`) would live in the game, in what shape, and who owns it, so implementation briefs can start here. Design only. Nothing here moves the alpha plan: own moves stay after the alpha (`look-profile-spec.md`, section 13).

**The toy's save is already the game's shape:** one made-fighter record holding a look (`look.profile/1`, drawn only, never in a match's hash) and a build (`fighter.build/1`, checked, bounded, inside the setup and its hash). The toy's catalogue block (`id="toy"`) is the first draft of each catalogue below.

## Track by track

| In the toy | In the game: data and schema | Exists today | Owners |
| :--- | :--- | :--- | :--- |
| Energy look (aura, beam, blast from one recipe) | `look.parts.energy`; `data/look/energy-catalogue.json`, `data/look/presets/`; `tools/schemas/vfx-look-profile.schema.json` | Landed behind `look_profiles`, off on main | VFX, Rendering, UI |
| Hair: a style with its own options, and a block per form that **stacks** on the form before (Orb, 2026-12-01) | `look.parts.hair` (reserved in the schema): `picks`, `tune`, and `forms`, one block a transformation level. A form's block is a change, not a state: a shape id from the style's list, steps on the style's sliders, and a colour, glow and motion that may each be `same`. The catalogue gives each shape a few small operations on the style's drawing flags (set this, add that), so any order composes | Nothing: no hair pieces, no schema for the part | Art, Animation, Rendering; Legal screens new pieces (RL-310) |
| A form's aura change and body pieces (ki armour, crystals) | A per-form block in the look. The toy keeps it at `look.parts._forms` | Nothing drawn. The sim's forms are in `data/fighters/<id>/forms.json` | VFX, Art, Animation |
| Skin tone and body shape: a broad range of tones by plain colour words and six shapes that change widths only, all open from the start, starters drawn evenly | `look.parts.body`: two ids, one catalogue each. The landed look profile reserves `body` | Nothing: the four fighters are authored whole | Art, Animation, Rendering; Legal screens the words. Height stays with the transformations' size table (`build.tune.size`) |
| The face (eyes, brows, mouth, a mark), the outfit (top, legs, one extra, two colours), the stance and a title | `look.parts.face`, `look.parts.outfit`, `look.parts.stance`, `look.parts.nameplate`: ids only, one catalogue each. A title is an id from a screened list, never typed text | Nothing: the four fighters' looks are authored whole. The creative rulebook covers poses and looks | Art, Animation, Rendering, UI; Legal screens the names and any piece that is new |
| Aura tints opened by rewards (rare with the first boss win or from playthrough 4, exotic with the second, mythic at level 3) | A tier on each tint in the energy catalogue, and the reward that opens the tier in the campaign's catalogue | The tiers are in the energy catalogue today; nothing reads them in the game | VFX, Game Design |
| The beam, grown from the aura | `build.picks.beam`, `build.tune.beam`; a table of leans beside the energy catalogue | The four fighters' beams; no table | Game Design, Combat; VFX for the catalogue field |
| Fighting style: leanings and "never" over shared strikes | `build.picks.style`; the generator's `identity.json` weights and bans | Parked: `docs/combat/pending/movegen/` | Combat, Animation, Tools, Legal |
| Size by form | `build.tune.size`: a table, one number a form, written in full | Paper notes: `docs/sim/size-feasibility.md`, `docs/animation/size-scale-note.md` | Simulation, then Encounter, Combat, World, Rendering, Camera, VFX, UI |
| Grabs: catch, hold, release | `build.picks.grabs`, a list of up to three | One grab a fighter in the parked energy kits; `data/anim/throws.json`, `clinch.json`. No bearhug or ankle swing poses | Combat, Animation, Simulation; Legal (RL-314 to RL-316) |
| Special energy attack: a base and up to three techniques | `build.picks.special` | Mines and traps in the parked kits; `data/fight/shots.json` | Combat, Simulation, VFX; Legal (RL-309) |
| Signature: a kind, and parts that are re-rolled or locked | `build.picks.signature` | Biome variants: `data/combat/sigvariants.json` | Combat, the director's owner |
| The two finishers | `build.picks.finisherEnergy`, `finisherMelee` | One finisher a fighter: `data/combat/finishers.json`, with fixed and generated parts | Combat, Animation, Camera |
| The player picks the ending | Not data: an input at the end of a fight | Nothing | Controls, Game Design |
| Budgets, strain, the shelf | Budgets and prices in the build's catalogue; the shelf in the campaign's record | `docs/design/character-toy-budget.md` (all guesses) | Game Design; the validator's owners |
| Places, cards, dismiss | The campaign's host deals cards from its own seeded stream | `data/fight/campaign.json` (off), `run.json`, `boons.json`; `sim/core/campaign.gd` | Game Design, Narrative, UI, World |
| The route and playthroughs | The campaign's episode of five columns | The same five columns in `campaign.json` | Game Design, World |
| The transformation level and its gate | The campaign's record, never the fighter | Run-only boons that raise the starting form | Game Design |
| Unlocks: hair colours earned by fights won, boss wins and levels reached; hair shapes, motions and the bright glow opened level by level (the ladder's shape from the start, a second on reaching level 1, the rest with that level's Look branch); a preview switch | Unlock tags in the look catalogues. A colour names the reward that opens it. A shape's lock belongs to the level it is picked at, so the catalogue holds, for each style, the shape open at each level and the second one. What is earned sits in the campaign's save, never in the fighter | Nothing. Game Design's table: `docs/design/character-toy-campaign-numbers.md`, section 4 | UI, VFX, Art; Game Design for the table |
| Coins and prices: paid by fights by their odds, spent on a second dismiss, a fourth card, a buy-back from the shelf; at most 10 carry over | The campaign's run currency: `data/fight/run.json`, `boons.json` | Those two files, with the campaign off | Game Design, UI |
| The rival and its counters: one recurring opponent that answers the player's heaviest track, learns only when beaten, keeps three answers, and misses when the build moves on | The campaign's recurring rival. Each counter becomes a read weight in the computer's data for that opponent, the way `guardRepeat` reads a masher | Nothing | Game Design, Encounter, Narrative |
| The transformation tree: Look, Size and Perk branches at each level, one a Dojo visit | Size steps and perks in the build (`build.tune.size`, `build.tune.perks`: a level and a track each, one a level, two a track at most); which Look branches are taken in the campaign's save | The per-form look block above; no perks | Game Design, Combat, Simulation |
| The size curve: 1.086, 1.129, 1.150, each step half the one before | `build.tune.size`, the table written out in full | The toy writes the new curve, and brings an earlier file's even steps onto it when loaded | Simulation |
| The first screen, the feedback box, the file sent to friends | Toy only. The words and conditions are Legal's (`docs/legal/character-toy-friends-words.md`) | The game's own tester note (RL-322) | Legal, the stand-in |
| The look the game never picks itself | A rule as data, a lint on presets, default fighters, the random roll and computer picks; a player's own mix is never refused (Orb, 2026-12-01) | Legal RL-310, RL-332 | Legal owns the list; the validator lints the game's own picks |

## What the toy found out about the save format

1. **Flat picks are not enough.** Section 13 sketched one id a slot. Three grabs, a list of techniques, and a part that is "locked or not" need lists and small objects. The toy nests them, still ids, whole numbers and true or false only.
2. **A form's look belongs beside the parts, not inside the energy part.** The spec reserved `parts.energy.forms`. A level now changes hair and adds body pieces too, so the block sits at the level of the parts. Hair carries its own per-form block because its options depend on the style.
3. **The campaign's record is a third thing.** The transformation level, the shelf, the route and the history are neither look nor build. The toy keeps them in a block of their own. In the game they are the campaign's save.
4. **A track's budget is one more thing the validator sums,** the same way it sums the beam's steps. Up to two over is valid and costs energy; more is refused.
5. **Size is build.** It is a table worked out when the fighter is made, so a match only looks a number up.
6. **A form's hair is a change against the form before, so the look needs a resolver.** The saved blocks say what each level adds. What is drawn at level 2 is base, then level 1's change, then level 2's. The toy resolves that when the fighter is made or edited (`hairAt`), the same place the beam and the size table are worked out, and the drawing only reads the result. Shapes are data: each is a short list of set and add operations, and each style has one shape that undoes the others. The toy checks all 864 three-level chains of shapes stay in range.
7. **A lock is not a rule about looks.** Whether an option is open is the campaign's record. The validator never refuses a look for holding a locked option, so a loaded or shared look is kept as saved. Only two things read the locks: the picker, which will not take a newly chosen locked option, and the dealer, which never deals one. That keeps unlocks apart from Legal's whole-look lint (RL-332), which reads only what the game itself picks.
8. **Pale colours are tied to boss wins, never to a level** (Game Design). The toy holds that as a check, so a later change to the table cannot quietly teach that pale hair means "transformed".
9. **A perk is build, a Look branch is the campaign's record.** A perk changes what a move costs, so it sits in the build beside the size steps and the validator bounds it. A Look branch only opens choices, so it sits with the unlocks. The tree on screen is read from both.
10. **The rival needs one number the build already has.** "Heaviest track" is the share of each budget used, which the validator sums anyway. The rival's answers are a short list of track ids in the campaign's save; nothing about them enters a match's setup until the computer's reads are built from them.
11. **Coins are the campaign's, and a card never carries them.** A card is a whole fighter as it would be after taking it. Coins, dismiss counts and the fourth card belong to the stop on the route, so taking a card can never undo a purchase.
12. **A look that the toy rolls needs its own stream.** The face, outfit and stance of a new fighter are rolled from a small stream made from the seed, apart from the run's. Adding a look part then never changes what a seed deals, which matters once saved runs exist.
13. **A stance is a look, and other look parts must follow it.** The pieces a level adds to the arms, and the aura's own figure, are placed from the stance's elbow and hand, not from fixed spots. In the game that is the rig's job; the toy shows the dependency.
14. **A body shape is a set of widths, and everything worn follows it.** Cloth on the trunk is stretched by the trunk's width, sleeves and legs by the limb's, a level's pieces by the shoulders', and the aura's own figure takes the same numbers. The toy does it with five numbers a shape; in the game it is the rig and its skinning, but the list of things that must follow is the same.
15. **Drawing order is part of the look.** Forearms go on after a level's chest pieces, brows after the hair's front, sleeves after the shoulders. Each was found by a pose or a piece that looked wrong, which is the argument for a pose-and-piece sheet in the look gate when this is drawn for real.

16. **The toy's ids against the game's, read from the landed files** (the fifth sitting). Nothing in a saved fighter needed renaming: the ids the game already has were the game's own from the start, and every other id is marked in the toy and in the saved file's `game` block. A check reads the files below, so a mark that goes out of date fails. "In the game today" means a match uses it; a switch that is off makes it "written, waiting".

| In the toy | In the game | State |
| :--- | :--- | :--- |
| Base `PROTAGONIST`; comeback rule `second_wind` | `data/fighters/PROTAGONIST/fighter.json` (`rally.rule`) | In the game today |
| Energy pieces: 7 shapes, 6 behaviours, 6 materials, 5 colours, all 15 sliders | `data/look/energy-catalogue.json`, same ids; `enabled` in `data/look/look.json` is off | Written, waiting (the switch) |
| Energy pieces: the other 7 shapes, 9 behaviours, 7 materials, 13 colours | The energy toy's catalogue only | Not yet in the game's catalogue |
| `catch_collar` | The grapple's catch; pose `cl.hold.tie_reach` | In the game today |
| `hold_clinch` | The clinch as a match sends it: `cl.hold.seat`, `.ahead`, `.behind`, `.pummel_l`, `.pummel_r` (`data/anim/clinch.json`); `cs.hold.set`, `.cave` (`data/anim/grip_feed.json`) | In the game today |
| `hold_carry`; `hold_lift` | `cl.hold.carry`, `.pin`, `.pin_brace`; `zp.hold.lift`, `.lifted`. The brace (`cl.hold.brace`) is posed too, and no toy part takes it | Posed, not yet used |
| `release_across`, `release_turn`, `release_drive`, `release_sky` | The sends `across_toward`, `across_away`, `down`, `up` of `data/anim/throws.json`; poses `zq.hurl`, `zq.turn_throw`, `zq.drive_down`, `zq.lift`, each with `.load`, `.release`, `.follow` | In the game today (`grapple.enabled` is on) |
| `special_spark_mine`, `special_blast_mine` | Shot kind `mine` of `data/fight/shots.json`, laid in matches (`blast.mine` in `data/director/interrupts.json`); the spark and the blast are in the parked kits | In the game today |
| `tech_chain`, `tech_hanging` | What every mine in the game already does: it sets off the next within three body heights (`chainR`), and stays in the air where it is laid | In the game today; the techniques' own numbers are new |
| The four lobs | Shot kind `lob` of `data/fight/shots.json`, which nothing fires yet; the four forms (bounce, split, cling, roll) are in the parked kits | Written, waiting |
| `catch_tether`, `hold_ring`, `release_yank`; the four traps | The parked energy kits, `docs/combat/pending/energy/energy.*.json`: the thrown grab (net, ring, lash, cage), the ring that binds, the net that yanks, the traps | Written, waiting |
| `catch_dive` | The Anti-hero's `grab.dive_catch` in `docs/combat/pending/grabs.antihero.wave4.json` | Written, waiting |
| `fine_rise_release` | Finisher `protagonist` of `data/combat/finishers.json` | In the game today (the authored profile runs) |
| `finm_walk_down` | The Anti-hero's shape in the same file's `shapes`, written and not built. The finisher built for him today (`rival`) is another move: a grab, a slam, then a hurl | Written, waiting |
| The style's leanings: six limbs, six paths | The same twelve names in `docs/combat/pending/movegen/identity.json` | Written, waiting |
| A sample blow ("rising knee") | One of the 73 strikes the game's pools hold for the Protagonist with that limb and path: `strike.<name>` in `data/combat/recipes.json` and `data/combat/stick.json`, with poses `<prefix>.<name>.chamber`, `.contact`, `.follow` | In the game today (`recipes.enabled` in `data/director/alchemy.json` is on) |
| `catch_long`, `catch_leg`, `catch_pry`; `hold_barrel`, `hold_wheel`; `release_setdown`, `release_building`; the other 12 techniques; the signature's kinds and parts; the finishers' other kinds and every part; the four styles; the six beam families; hair, body, face, outfit, stance, title and each level's look | Nothing | New to the game |

17. **The game's strike list already carries what a fighting style needs.** Every strike has a limb and a path, the same names the toy's leanings use, so a made fighter's style can be a set of weights over the list with no new data. Fourteen of the thirty-six limb and path pairs have no strike for the Protagonist (a spinning knee, a dropping shoulder), which is where the generator would have to pose one or the leaning would have to fall back.

18. **"Landed" is not one thing, and a mark needs the switch as well as the file.** The review of this sitting found three marks wrong for the same reason: a file on the main line says what exists, and a switch elsewhere says whether a match uses it. The strike pools' own note said nothing played them when the switch that plays them is on; the energy catalogue is landed while its switch is off. Any export that claims "the game has this" should read the switch, and the toy's check now does.

19. **A finisher in the game is chosen by fighter, not by build.** `select.byFighter` picks it. A made fighter needs that choice to read the build's finisher picks, or every fighter on the Protagonist's base performs the Protagonist's.

20. **A starter preset is a designed look** (Game Design, the 4.1 fix). The toy's four presets are its own, each made of common pieces with common settings, and nothing is swapped when a fighter is made. The game's presets for made fighters want the same rule: design them inside the tier a newcomer has, and show them to Legal as looks.

21. **What a fight asks of a build** (the sixth sitting). The toy's fights now name a kind of opponent, each with one build track that is worth more against it and one worth less, and a finisher's side counts only when the player ends with that finisher. In the game this is not a number on a roll: it is who the opponent is and how its own fighting answers yours, which is the encounter's and the opponent AI's to make. What carries over is the shape, which Game Design has read and kept (`docs/design/character-toy-campaign-numbers.md`): the route shows what the next fight asks before the player commits; the boss is known from the start of a playthrough, is milder than a middle fight because no route avoids it, and is never chosen by reading the build; a map's middle fights offer at least two kinds, so routing is a real choice; each track is the strong side somewhere and the weak side somewhere else, so no build is right everywhere; and the player's choice of ending is a read of the opponent, with a plain last hit always allowed. Only the rival reads the build. The weights are first values.

22. **The fight told in beats is the debug feed, turned to face the player.** The toy says what got through, what was shrugged off and how it ended, naming the fighter's own parts, and plays those beats back. The game's director already explains each decision in its feed. A short after-fight telling built from that feed, in the player's own part names, is a small job once made fighters exist, and it is what makes a build feel like the player's. The toy stores a beat as a word and ids, never as text, so a saved fight can be said again in any wording; and it reads a file's tale back whole or not at all, which is the rule a real replay summary would want too.

## What stays where it is

- **Nothing new in the tick.** Every derivation in the toy (the beam from the aura, the size table, the budget sums, the look the game never picks itself) runs when a fighter is made or loaded, never in a match.
- **The four fighters are untouched.** They are the same record with nothing grown: size 1.0, their own beam, their own kit.
- **Pillar 2 holds.** The build says what a fighter can do. The director still chooses which blow plays and in what order. The toy's Moves tab only acts out the parts.

## A first order for briefs, all after the alpha

1. **The build's schema and validator** (section 13's stage 3.0), with nested picks, budgets, the size table and the per-form look block agreed first. Owners: Simulation, Tools, Game Design, Netcode.
2. **Catalogues from the toy's block,** one a track, each with its owner's real numbers: Combat's parts, Game Design's prices.
3. **The card screen and the campaign's dealing,** which need the campaign switched on. Owners: UI, Game Design.
4. **Poses the toy showed are missing:** the bearhug and the ankle swing; and nothing in a match sends the carry, the pin, the brace or the lift, though all are posed. Owner: Animation, then Combat.
5. **Hair and form looks,** one piece on one fighter first. Owners: Art, Animation, Rendering.

## Open

- **Does a grown fighter go into versus as they are?** With Orb. It decides whether budgets may grow across playthroughs.
- **Which feat opens level 1.** With Orb. The toy uses "beat the boss".
- **Do techniques' damage factors hold?** The toy's factors are the stand-in's reading of Combat's words.
- **Saved progress in the browser.** The toy keeps nothing in the browser, because Legal's first-screen card says so. Progress saved between visits would need that line changed first (Legal), or stays as a file the player saves.
- **What stays in the toy** (Game Design): the odds bands (the game has real fights), the coin amounts (re-tuned to real fight counts), and the rival's +2 a counter.
- **The beam and the rival: settled.** Game Design: the rival reads build tracks with budgets only, never the beam or any look, because the look is the player's own.
- **What a perk is worth in a fight.** The toy counts a perk at a reached level as 1 on its one-roll fight number (Game Design confirmed it for the toy). In the game it is an energy cost, and its worth falls out of real fights.
- **Does any outfit, face and hair combination join the whole-look check on what the game itself rolls?** With Legal. A player's own mix stays theirs either way.
- **Height, age and the build of a face** are not in the toy: a body shape changes widths only. They are Art's and Orb's to shape before any of this is drawn for the game.
