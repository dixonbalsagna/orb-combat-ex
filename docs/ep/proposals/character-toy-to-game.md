# From the character toy to the game

2026-11-30. From Orb's stand-in, for the EP. One page: where each thing in the toy (`prototype/character-toy/`) would live in the game, in what shape, and who owns it, so implementation briefs can start here. Design only. Nothing here moves the alpha plan: own moves stay after the alpha (`look-profile-spec.md`, section 13).

**The toy's save is already the game's shape:** one made-fighter record holding a look (`look.profile/1`, drawn only, never in a match's hash) and a build (`fighter.build/1`, checked, bounded, inside the setup and its hash). The toy's catalogue block (`id="toy"`) is the first draft of each catalogue below.

## Track by track

| In the toy | In the game: data and schema | Exists today | Owners |
| :--- | :--- | :--- | :--- |
| Energy look (aura, beam, blast from one recipe) | `look.parts.energy`; `data/look/energy-catalogue.json`, `data/look/presets/`; `tools/schemas/vfx-look-profile.schema.json` | Landed behind `look_profiles`, off on main | VFX, Rendering, UI |
| Hair: a style with its own options, and a block per form | `look.parts.hair` (reserved in the schema): `picks`, `tune`, and `forms`, one block a transformation level | Nothing: no hair pieces, no schema for the part | Art, Animation, Rendering; Legal screens new pieces (RL-310) |
| A form's aura change and body pieces (ki armour, crystals) | A per-form block in the look. The toy keeps it at `look.parts._forms` | Nothing drawn. The sim's forms are in `data/fighters/<id>/forms.json` | VFX, Art, Animation |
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
| The look the game never picks itself | A rule as data, a lint on presets, default fighters, the random roll and computer picks; a player's own mix is never refused (Orb, 2026-12-01) | Legal RL-310, RL-332 | Legal owns the list; the validator lints the game's own picks |

## What the toy found out about the save format

1. **Flat picks are not enough.** Section 13 sketched one id a slot. Three grabs, a list of techniques, and a part that is "locked or not" need lists and small objects. The toy nests them, still ids, whole numbers and true or false only.
2. **A form's look belongs beside the parts, not inside the energy part.** The spec reserved `parts.energy.forms`. A level now changes hair and adds body pieces too, so the block sits at the level of the parts. Hair carries its own per-form block because its options depend on the style.
3. **The campaign's record is a third thing.** The transformation level, the shelf, the route and the history are neither look nor build. The toy keeps them in a block of their own. In the game they are the campaign's save.
4. **A track's budget is one more thing the validator sums,** the same way it sums the beam's steps. Up to two over is valid and costs energy; more is refused.
5. **Size is build.** It is a table worked out when the fighter is made, so a match only looks a number up.

## What stays where it is

- **Nothing new in the tick.** Every derivation in the toy (the beam from the aura, the size table, the budget sums, the look the game never picks itself) runs when a fighter is made or loaded, never in a match.
- **The four fighters are untouched.** They are the same record with nothing grown: size 1.0, their own beam, their own kit.
- **Pillar 2 holds.** The build says what a fighter can do. The director still chooses which blow plays and in what order. The toy's Moves tab only acts out the parts.

## A first order for briefs, all after the alpha

1. **The build's schema and validator** (section 13's stage 3.0), with nested picks, budgets, the size table and the per-form look block agreed first. Owners: Simulation, Tools, Game Design, Netcode.
2. **Catalogues from the toy's block,** one a track, each with its owner's real numbers: Combat's parts, Game Design's prices.
3. **The card screen and the campaign's dealing,** which need the campaign switched on. Owners: UI, Game Design.
4. **Poses the toy showed are missing:** the bearhug and the ankle swing. Owner: Animation.
5. **Hair and form looks,** one piece on one fighter first. Owners: Art, Animation, Rendering.

## Open

- **Does a grown fighter go into versus as they are?** With Orb. It decides whether budgets may grow across playthroughs.
- **Which feat opens level 1.** With Orb. The toy uses "beat the boss".
- **Do techniques' damage factors hold?** The toy's factors are the stand-in's reading of Combat's words.
