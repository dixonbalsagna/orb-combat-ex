# Horde, first size: three weak fighters at a time

Owner: Game Design. 2026-12-06. Orb: "a one or two player co-op horde mode where respawning weak enemies can swarm you", and the first size, "three weak enemies at a time": "GO" (`docs/ep/vision.md`, Alpha audit answer 8).

These are the rules Simulation and Encounter build against. The mechanics and code hooks are in the stand-in's design (`docs/ep/proposals/horde-trial-design.md`, §3 and §6). The trial's numbers are in Encounter's trial data (`docs/director/horde-trial/src/horde.json`). The rulings that set them are in `docs/design/horde-trial.md`. Where this page differs from the design, this page wins.

**Two rules over everything:**
- **Nobody in the world dies.**
- **Nothing takes the controller from the player** (Orb: "PLAYER AGENCY MUST BE RESPECTED").

## 1. The three

- **Three places, always the same three slots** (2, 3 and 4). The players are slots 0 and 1, so two players and three weak fighters fit the engine's five-body limit with nothing lifted.
- **Kinds, in two grades:**
  - **fodder:** toughness 1, blow 2, wind-up 14 ticks, reach 1.5 bh, flies at 0.8 of flat out;
  - **bruiser:** toughness 4, blow 4, wind-up 18 ticks, reach 1.5 bh, flies at 0.7 of flat out;
  - **speedster:** toughness 4, blow 2, wind-up 12 ticks, reach 4 bh, flies at flat out.

  Toughness counts the worth of the blows that land: a light 1, a medium 2.5, a heavy 6, and a blast like a blow of its weight (a bolt 1, a charged shot 2.5). It doesn't count damage. They have no names, emblems or stories, and use the training fighter's body until Art's weak-fighter body exists. Their power stays at zero.
- **What they do:** circle their mark at 2 to 4 bh, never standing still. When a lane is free, one winds up where the player can see it (a step in and a cocked arm, with a sound) and swings.
  - **Lanes:** 3 a player at Medium and Hard, 2 at Easy. A lane is free again a gap after its blow: 125 ticks at Medium (113 until 2026-12-12; GB-021, [rulings-2026-12-11.md](rulings-2026-12-11.md) section 7), 170 at Easy, 68 at Hard.
  - **Spacing:** two pack blows never land on one player within 8 ticks.
  - **Tells:** they never shorten with the level, and a wind-up from behind is never under 20 ticks. *(Ruled 2026-12-13, not built: 30 ticks from the rear third, one at a time and at least 8 s apart at Medium, each with its warning. `rulings-2026-12-13.md` §5.)*
  - **The limit is on the pack, never a cooldown on the player.**
- **The player's answers:**
  - **Strike first:** a body struck during its wind-up loses its swing. *(Amended 2026-12-11, GB-020: a grunt's wind-up shrugs a light or a bolt; a medium, a heavy, a charged shot or a blast spoils it. Fodder unchanged. `rulings-2026-12-11.md` §2.)*
  - **Dodge it** with a clean tap: no other dodge tap in the 30 ticks before.
  - **Strong-block it** with a guard in the blow's window: fodder falls, a grunt reels.
  - **Hold the guard:** the blow does × 0.38 and the body is open 4 ticks longer.
- **A blow that lands is a flinch.** It spoils the blow the player was throwing and nothing else.
- **They fall** when their toughness is spent:
  - a light drops one where it stands;
  - a medium sends it 1 bh;
  - a heavy launches it for real, through buildings, by the launch that exists.

## 2. How they arrive

- **A fallen place refills 2 ticks later** while the wave has bodies left. The slot is made fresh in place. A keyed draw over what the wave has left picks its kind, and another keyed draw picks its side.
- **The entrance:** it streaks in from 40 bh away, straight at its mark, at 3.2 × flat out, for 16 ticks. From then on it flies slower than the player. It can't wind up for 30 ticks after arriving. A player may strike it once it's inside the lunge's reach, since meeting an arrival is its own small reward.
- **Its mark** is the seated player with fewer pack bodies on them, then the nearer. It changes only when that player goes down, leaves, or flies more than 30 bh away, and never during the body's own wind-up.
- How the entrance looks is Orb's question 8 and waits for a clip. This is the first value.

## 3. Waves and the end

- **A run is eight waves,** with 621 bodies alone (the design's §3.7 table), and ten seconds between waves in which nothing arrives and nothing is paused.
  - **With two players:** the count × 1.2, the pack's toughness × 1.5, and its gap × 0.8.
  - **While only one of two is up:** the pack plays one-player values at once. That means the gap goes back to the one-player value, new arrivals come at one-player toughness, and the wave's remaining count drops by 1 / 1.2. Live bodies keep the toughness they have.
- **A win: the eighth wave cleared with at least one player up.** With two players both share it, so a partner who is down at the end still wins.
- **The run also ends, without a win:**
  - when every seated player is down ("Down in wave 6");
  - at the 12:00 backstop ("Time"). It's a stop for a run that has stalled, not an ending anyone plays for.
- **The result screen** is the match-over card that exists, with:
  - the result;
  - the time;
  - hits taken (each player's own);
  - the town (structures and craters only).

  The knock-out count is always kept by the run, for QA. Its line shows only after Orb's question 7 and Legal's reading of the words: `result.felled` ships false, though the trial's file had it true.

## 4. What the player's fighter gains and loses

| Loses | Gains |
| :--- | :--- |
| **The body** (the deep health, 1,600). A pack blow that lands takes its damage from the body in full (`down.bodyShare` 1.0), and nothing refills it in a run, between waves included. Medium is meant to lose 20 to 45% of it alone | **Stamina** back on blows that land, by the stamina loop's own rule, when that loop is on |
| **The last legs:** when the body is spent (or the core is broken), a cue says so. The next pack blow that lands, unguarded, puts the fighter down. There's no finisher and nothing pauses | **Power and tiers** run as in any fight. A tier doesn't fell the pack faster, because toughness counts blows, not damage. It's the look and the world's damage (pillar 4) |
| **Down:** the fighter drops where they are, reads no input and can't be hit. Alone, the run ends. With two, they're up when the wave is cleared, with 400 of the body back. Leaving and rejoining never heals and never lifts a downed fighter | **A partner back on their feet** at each cleared wave |
| **A heavy in a crowd:** a pack blow that lands first spoils a winding B, with no armour in the first size. B is a commitment | **Energy for a knock-out** (fodder 2, a grunt 4): in the data, **off** until Orb answers question 6 |
| **For now:** the signature, the right stick's beam and the grab are refused, each with its said reason (`horde_sig`, `horde_grab`). The beam comes back with A3's beam in space, and the grab with the second step | |

## 5. Nobody dies

- **Weak fighters are knocked out, never killed.** They drop, lie where they fell, and are never faded or dissolved. The fallen picture is taken away once it's out of view.
- **Players go down.** They don't die.
- **Bystanders bounce or scatter,** by the world's rule (Orb, 2026-11-07). A weak fighter launched through a building damages the building and nobody in it. Nothing in Horde counts a death.
- **The words are "knocked out" and "down",** never "kill", "dead" or "death". Legal reads the result card before it ships.

## 6. Nothing takes the controller

- **No whole-screen pause:** only the struck body holds (`hold.wholeFight` false). Orb's question 3 is open, and this is the recommended answer.
- **A flinch sets nothing that gates input.** The player's stick and next press are untouched.
- **No pack body moves a player.** It never launches, knocks back or grabs them. Its only effect is a blow landing.
- **A pack body is never solid to a player,** so three of them can't pen anyone in.
- **A press reaches as far as the lunge (17.8 bh at base).** *(15.6 bh with `grab_charge` on, as in Orb's builds; kept 2026-12-12, `rulings-2026-12-11.md` §10.)* Past that a tap is a swing at the air. *(Amended 2026-12-07, applies once the target spec's step 5 is built: holding the press 10 ticks flies the fighter after their own target, no faster than flat-out flight, into the ordinary lunge, and letting go, a dodge or a guard stops it at once at no cost; `rulings-2026-12-07.md`.)* Nothing else flies the fighter round the field for the player. A dodge or a guard press calls the lunge off at no cost.
- **The string steps to the next body only on a press,** within 1.5 bh, never on its own.
- **A second player's fighter is theirs from the tick they join,** and nothing flies it in for them.
- **Going down is the one state without input.** It's the loss that comes from play, not a lever.

## 7. Acceptance rows

**Build gates (Simulation, with Encounter for the pack's play):**

| # | Row | How it's read |
| ---: | :--- | :--- |
| G1 | **Behind one switch:** `data/fight/horde.json` `enabled` false, and a match's setup can turn it on for that match. With it off, no horde state exists or is hashed, no horde event is sent, and the file isn't in a replay's data hash. Its schema (`tools/schemas/fight-horde.schema.json`, entry in `tools/schemas/map.json`) lands in the same commit | CI's data job; a grep of the hash and replay lines for the switch's guard |
| G2 | **Golden unchanged with it off:** the golden record is byte-identical, and parity and determinism pass | `sim/core/tools/golden.gd`, `parity.gd` |
| G3 | **1,000 seeded runs clean with it on:** split evenly over alone and with two (half of the two-player runs with the second player joining mid-run), and over Easy, Medium and Hard. Every run ends by a ruled end (cleared, all down, or Time) with no error, assert or timeout | A headless batch at below-normal priority (it's a long run), within the machine's process cap |
| G4 | **Replays reproduce:** 20 runs from G3, including mid-run joins and leaves, replay to the same hash | The replay checker |
| G5 | **Keyed draws only:** the pack never draws from the match's stream | G2 holding with the switch off, plus a code read of every draw |
| G6 | **No exchange ever starts in a Horde match:** 0 across G3 | A counter (the design's reading 19) |
| G7 | **An away slot is inert:** never stepped, never hit, and a place's power is 0, across G3 | The design's reading 20 |
| G8 | **Agency, across G3:** 0 pack blows that gate input, 0 launches, knock-backs or grabs with a pack body as the actor, 0 whole-fight pauses, and 0 pack bodies solid to a player | Counters on the run |
| G9 | **Nobody dies, across G3:** 0 bystander deaths, and no death word in any Horde cue or result line | The world's existing count; a word check of the cues and the card |

**Balance rows (QA, read after the build, for tuning, not build gates):**
- **Medium, alone:**
  - loses 20 to 45% of the body;
  - the run takes 5 to 10 minutes;
  - two or three weak fighters are in the fight for most of each wave;
  - twelve fodder fall in 4 to 8 s.
- **Two Medium players:**
  - each loses 10 to 35%;
  - nobody has a weak fighter in reach for at most 35% of a wave;
  - the run takes 6 to 8 minutes.
- **A lone Medium player left up** clears the rest of a wave in at most 30 s, in at least 9 of 10 runs.
- **A pad that only mashes X** is reported only. The second step's band applies then: it loses at least as much as the Medium player and clears no more than 20% faster.

## 8. Not in the first size

- weak fighters thrown into each other;
- grabbing and throwing them;
- striking one already sent flying (the in-air chain, the first thing the second step builds);
- weak fighters who shoot;
- the grades' own answers to mashing;
- more than three at a time;
- a computer partner;
- an endless run.

**Orb's open questions** (`docs/ep/proposals/horde-questions-after-clip.md`) are each one key in the data, so an answer is a change of value, not a rebuild:

| Question | Built as | Key |
| :--- | :--- | :--- |
| 1. Eight waves or endless | eight | — |
| 2. A downed partner | up when the wave is cleared | `down.backAtWaveEnd` |
| 3. The hit pause | the struck body only | `hold.wholeFight` |
| 6. Energy for a knock-out | off | `energyOnFall.enabled` |
| 7. The knock-out count on the result screen | kept, not shown | `result.felled` |

Endless, if Orb picks it, is a later row built from the same waves.
