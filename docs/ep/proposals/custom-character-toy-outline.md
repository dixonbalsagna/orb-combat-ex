# Grown fighters: the vision, and the toy that previews it

2026-11-29, about 23:50 PST. From Orb's stand-in, for the EP. An outline, not a design: it says what Orb asked for, how the pieces fit what the project already has, and what a directive to build the preview toy should cover.

**What Orb asks of the EP:** write the stand-in a directive to build one prototype toy that gives a rough preview of every customization system below, with three campaign venues to click. Orb's words are in the appendix. Orb expects this to be heavy and ties it to their token reset (their sentence is in the message that carries this page).

**What this does not move:** the alpha plan. Own moves stay after the alpha (look spec, section 13). The toy is a standalone page like the energy toy: it reads and writes no game file.

## 1. The vision in one paragraph

A player's own fighter grows across campaign runs. On the route they stop at venues, and each venue offers three changes to the fighter: to how its energy looks, how it fights by hand, how it grabs, what its special energy attack does, how its signature and its two finishers play, and what its transformations look like. The player takes one or asks for three more. No two players end with the same fighter, and every change is previewed before it is taken.

## 2. Orb's rulings in this conversation

| Ruling | Orb's words |
| :--- | :--- |
| The aura picks the beam on a made fighter | "rerolling the aura should update the beam" (already with the EP) |
| Every fighter has an energy finisher and a melee finisher | "each player should have an energy finisher and a melee finisher" |
| The player chooses how the fight ends | "the player should be in charge of choosing which finisher to end the game with. a player could also end the game with an attack that is not a finisher." |
| Transformations are a linear ladder unlocked through play, with their own cosmetics | "a players custom character should unlock linear transformations during gameplay" and "the transformation should have a custom cosmetic system as well" |
| No transformation on a first campaign playthrough | "not my final call here but the first time a player plays through a campaign they should not be able to transform, a level 1 transformation should be locked until at least past the first playthrough, maybe gated behind a specific feat" |
| Three venues | Dojo: martial, transformations. Ancient temple: auras, ranged abilities. High-tech training laboratory: martial, ranged abilities, wildcard |
| Three offers, take or dismiss | "each should present three randomized upgrade options that I can choose to alter my character or dismiss and get three new picks" |

The transformation gate is Orb's first thought, in their words not final. Everything else in this page is the stand-in's reading.

## 3. One shape for every system

Each system is a **track**. A track is a base, a few parts, and a few technique slots, saved as catalogue ids and whole numbers (the look spec's `picks`). That one shape is what lets one screen, one preview and one kind of venue offer serve all of them.

| Track | File | Shape | What exists today |
| :--- | :--- | :--- | :--- |
| Energy look: aura, beam and blasts as one | Look | The energy recipe: shape, behaviour, material, colours | Landed catalogue (7 shapes, 6 behaviours, 6 materials); the energy toy and its Mutate |
| Transformation looks | Look | Per level, a short list of changes on top of the base look | Forms data for the Protagonist (five steps); no cosmetic layer |
| Fighting style | Build | Leanings and bans over shared strikes: limb, path, striking surface, entry | Combat's parked moveset generator; 95 strikes posed |
| Grabs | Build | Catch, hold, release; two or three slots | One grab a fighter in the parked energy kits; throws by direction posed, nothing plays them |
| Special energy attack | Build | A base (mine, trap) and up to three techniques | Spark and blast mines, three trap shapes, four lob forms, in the parked kits |
| Signature | Build | A frame and techniques; still varies by biome | Biome variants landed |
| Energy finisher | Build | A frame and generated parts | The Protagonist has one |
| Melee finisher | Build | A frame and generated parts | The rival has one |
| Transformation level | Campaign record | A ladder, taken in order | Run-only boons that raise the starting form |

**Look and build stay two files** (section 13). A look change can never alter a fight; a build change is checked, bounded and inside the match hash. Transformation looks are look; the transformation level is the campaign's record, not the fighter's.

**One vocabulary of changes**, used by every venue offer:
- **Swap** a part for another (a new release on a grab).
- **Add** a technique or a slot (homing on the mine; a second grab).
- **Tune** one number a whole step inside its band (a faster spin).
- **Mutate** a look: nudge it, sometimes swap one choice (the energy toy's button).
- **Unlock** the next transformation level, when the gate allows.

**Every build change costs something.** Each track has a budget, each part and technique a price, and the sheet shows the bar. A homing mine is slower; a split shares its damage. The toy's prices are placeholders, not balance.

**Pillar 2 holds.** The player chooses what the fighter can do. The director still chooses which blow plays and in what order.

## 4. The venues

| Venue | Offers from | In the toy |
| :--- | :--- | :--- |
| Dojo | Fighting style, grabs, melee finisher, transformation looks, transformation level | A button |
| Ancient temple | Energy look, special energy attack, signature, energy finisher | A button |
| High-tech training laboratory | Fighting style, grabs, special energy attack, signature, both finishers, and one wildcard | A button |

- **Wildcard, as I read it:** a card from any track at all, including ones the laboratory doesn't teach, or one card that changes two things at once. Orb to correct.
- **Three cards.** Each card names its track, says the change in plain words (before, after), shows its price, and previews the result on the fighter before it is taken.
- **Take one, or dismiss all three for three new.** In the toy a dismiss is free and counted. What it costs in the game is Game Design's.
- **Seeded.** The same seed and the same clicks give the same offers, as the game's rule requires.
- **Hover preview on the route** (Orb's earlier words: the map shows a venue's possible rewards before you choose your next stage) is noted for the game, not built in the toy.

## 5. The toy

One HTML file with no libraries, opened by double-click, in a folder of its own beside the energy toy. Procedural shapes only: no character art.

**The screen:**
- **The stage.** The fighter with their aura, a dummy, a strip of ground with two buildings.
- **The sheet.** One row a track, in plain words: "Grab 1: ankle grip, spin, thrown at the nearest building."
- **The venues.** Three buttons. A click opens three cards with Take and Dismiss.
- **The run.** A playthrough counter, a "feat done" tick, the seed, undo, and the list of changes taken.

**The simplified presentations** (each track has a Play button):
- **Energy look:** the live aura, with a beam and a blast fired on request. Changing the aura changes the beam, per Orb's ruling.
- **Fighting style:** bars for the leanings, and a short string of blows drawn from them, as stick-figure key poses.
- **Grabs:** three chips (catch, hold, release). Play shows the dummy caught, held and sent along its path.
- **Special energy attack:** a base and its technique chips. Play lays it, walks the dummy in and shows what it does.
- **Signature and finishers:** a card each, and a three-way "end the fight with" button: energy finisher, melee finisher, or a plain last hit.
- **Transformations:** a ladder. Stepping up shows that level's look. On playthrough 1 it is locked and the dojo never offers it; after that, with the feat ticked, level 1 can be offered, then each level in order.

**Under it:**
- **The catalogue is data.** Each track's parts, techniques and prices sit in one data block, not in code, so the game's catalogues can start from them.
- **Export and import.** The toy saves the fighter in the shape section 13 gives a made fighter (a look and a build under one name), so the toy tests the save format too.
- **Original names only.** Legal's rows from the moveset generator apply to the toy's parts.

**What the toy is not:** a fight, a balance reading, final art, or anything public.

## 6. Build order and rough size

| Sitting | What | Rough size |
| :--- | :--- | :--- |
| 1 | The screen, the data model, venues and offers, the sheet in words, the energy look with beam and blast, the transformation ladder, export | about 3M |
| 2 | Play for grabs, the special energy attack, signature, finishers and style strings | about 3M |
| 3 | The game's real pose keys and catalogue ids in place of stand-ins | about 2M |

These are guesses; I'd re-estimate after sitting 1. Orb sees a working toy at the end of sitting 1.

## 7. What the directive should settle

- **The path I own**, and that nothing else is touched. I'd take `prototype/character-toy/`.
- **The energy toy.** It is VFX's. I'd copy its drawing code into the new folder rather than edit it, with VFX told.
- **Workflows.** Whether I may use one for the build or its review.
- **How I check it.** I open no browser of my own: stills through `tools/machine/capture.mjs`, one at a time.
- **Short inputs from directors**, a list each, if the EP wants them before sitting 2:
  - Combat: grab parts (catches, holds, releases) and special-attack techniques, with what each should cost.
  - Animation: which grab and throw poses exist and which strikes are shared by both bodies.
  - Game Design: the budget rule, and what a dismiss costs.
  - Narrative: what the dojo, the temple and the laboratory are in this world, and who runs them. Orb wants the systems to "make sense in the game world", and said earlier that transformations wait on the universe's lore.
- **Legal, to flag and not for me to rule:**
  - A homing technique on the mine. The mines were cleared on "never move toward people".
  - Transformation looks. A whole-character lookalike can be assembled from a base, a hair change and an aura; section 13's refusal list should cover the ladder.
  - Venue and technique names.

## 8. Open for Orb (none blocks the toy)

1. **Does a grown fighter go into versus as they are?** My pick: the look always, the power only in the campaign.
2. **Which feat opens level 1.** The toy uses a tick box.
3. **The wildcard's meaning** (section 4).
4. **How the player picks the ending in the game** (what they press). The toy uses a button; Controls and Game Design would design the real one.

## Appendix: Orb's words, for the record

Typed in the stand-in's session on 2026-11-29, in order. For the EP to record; the stand-in does not write the vision file.

> spitball time, help me brainstorm this: I'm imagining a system where your aura + beam + energy blasts have a unified customizable cosmetic system, adjacent to a customizable fighting style system. the branching levels in the campaign may have different districts or points of interest, and specific points of interest (possibly martial arts monasteries or dojos or similar venues) can offer you mutations or upgrades. when you hover over the point of interest to preview before selecting your next stage on the track, it will show you the potential rewards. the cosmetic upgrades can have a minimum of one mutation to a random effect in your aura, perhaps some points of interest could give you a choice of customization, these cosmetic rewards would work similar to the "mutate" button in the energy toy but the player would get a preview of what their final aura will look like. just to make sure I'm making sense, can you restate my idea back to me so I know I've explained myself correctly, and help me iterate on these ideas? can you give me a brief idea of how a complementary generative, customizable martial arts fighting style would work in this game and how it would look if we made a prototype toy? can the existing animation and art assets be folded into the new system so each attack can be customized by players? again, help me make sure I'm on track with what we're trying to accomplish

> further spitball: in addition, two more systems. first system: the grab behavior could be customized, so your character could flourish with grab attacks in their own unique way, multiple types of grab attacks per character, can these behaviors be customized? one players character might have a grab that throws an enemy straight up into the air at high speed, another character might have a grab that is a stationary bearhug that deals core damage, another character might have a grab that attaches at the enemy's ankle and swings them in a circle at high speed before launching them at the nearest building for collision damage; presumably all these grabs could be further upgraded and altered emergently by achieving upgrades at dojos or other points of interest whenever they play the campaign. then, the second system: the specialty energy attack that is laying a mine in the current build to my best recollection. the player could learn many techniques to subtly alter the behavior, like unlocking a homing ability, or making it more explosive, or causing it to break apart into many smaller blasts. this would have extensive customization, and there would be separate tracks for the signature attack and the finisher attack. each player should have an energy finisher and a melee finisher.  help me imagine how this could be achieved.

> READ FIRST: BEFORE I GIVE THE OK TO SEND THIS TO EP I want to narrow down these systems and make sure it will make sense in the game world. I want a custom character toy that unifies these systems. a players custom character should unlock linear transformations during gameplay, not my final call here but the first time a player plays through a campaign they should not be able to transform, a level 1 transformation should be locked until at least past the first playthrough, maybe gated behind a specific feat. so one more system: the transformation should have a custom cosmetic system as well. Communicate with EP, and instruct them to write you a directive. this directive's goal: I want a prototype toy that works to give a rough preview of these customization systems. include some buttons to simulate acquiring an upgrade from a point of interest: include a dojo (martial / transformations), ancient temple(auras / ranged abilities, and high-tech training laboratory (martial / ranged abilities / {wildcard}). if I click one, each should present three randomized upgrade options that I can choose to alter my character or dismiss and get three new picks.  give me some kind of simplified presentation of martial abilities, ranged energy behaviors, transformation appearances etc. with this system. [One sentence on the token budget is in the message that carries this page.]
>
> the player should be in charge of choosing which finisher to end the game with. a player could also end the game with an attack that is not a finisher. please engineer everything we've discussed into a high level technical outline prompt to pass to EP, I want you to represent this vision for our generative customizable characters.
