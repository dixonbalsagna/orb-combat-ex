# Unlocks: cosmetics earned through play

Owner: Game Design. Orb wants a vast assortment of cosmetics across the four fighters, unlocked through play (`docs/ep/vision.md`, "Moveset scope and cosmetics"). Art owns the categories and the items (`docs/art/cosmetics-plan.md`). This page owns the unlock tracks, the pacing and the save.

## 1. The rules

1. **Only cosmetics unlock.** Everything that changes play is open from the start (Orb, questionnaire 3): fighters, modes, planets, specials, signatures, world-change picks and transformations. The campaign's made fighter is the one exception: it grows by the campaign's own rules (§7). When a moveset grows by data, the new moves reach everyone at once. The first fighter's moveset is no longer the Lean one: it starts at 8 specials, 8 signatures and 16 showcases (`docs/combat/m0-rich.md`).
2. **Earned through play only.**
   - There are no purchases, loot boxes, paid currency or random reward rolls.
   - Every item has a named condition the player can see, except a few secrets, which show a hint.
   - Art's `rarity` field is display only: it says how showy an item is, never its odds.
   - Paid items would need a new decision from Orb and a Legal review.
3. **Nothing is missable.** Challenges never expire, and no item is ever withdrawn.
4. **Cosmetics never touch balance** (§5).
5. **What you wear is never behind a count of matches** (rulings 2026-12-19 §10.2).
   - **Wardrobe** is anything on the fighter or in the fight: hair, outfits, colours, aura pieces, a form's look, trails, beam tints, patterns, victory poses, taunt variants and intros. Its showiest pieces may still be long: feats, challenges, late mastery levels.
   - **Trophies** are anything on a menu, a card or a results screen: titles, frames, nameplates, postcards, banners, card badges, backdrops, music and lore. A count of matches may pay a trophy, never wardrobe.
6. **The pace promise** (rulings 2026-12-19 §10.3): by about 5 hours a player holds what they need to make the fighter they pictured. What's left after that is the strange and the showy.

## 2. What earns unlocks

| Source | How it works |
| :--- | :--- |
| **Play** | Every finished match in Versus, Versus CPU, Arcade, Survival or Team Battle gives mastery points to the fighter used (§3). A losing player still progresses. Training and replays give nothing |
| **The run** (`run-mode.md` §4.4) | Every fight won in a run gives half again a match's mastery points and a keepsake. The run's end pays a haul: points by fights won and styles, the feats met, and on a won run a pick of three items. Each final arc's first clear is a showpiece, styles in a run give items and titles, and challenge tiers give borders and aura tints. The seed of the day gives a weekly item |
| **Per-fighter mastery** | 60 levels per fighter, and each level gives one item from that fighter's pool. Every level offers a choice of 3 (rulings 2026-12-19 §10.3), so players steer toward what they want without a currency. The two items not picked stay in the pool for later levels. Levels 10, 30 and 60 give a showpiece: an outfit set, a victory pose or a scene |
| **Milestones** | Per fighter: the first win and the Arcade clear (a showpiece). Account-wide: the first Team Battle win, every mode played, every fighter's Arcade clear, and one per biome class. **Counts of matches pay trophies only** (rule 5): 25 and 100 matches a fighter, and 10, 50, 100, 250 and 500 for the account, give titles, frames and postcards |
| **Style labels** | Finishing a match with a style label (turtle, rusher, runner, charger, sniper or mixer; `docs/narrative/style-thresholds.md`) counts toward that label for that fighter. 3 finishes unlock an item and 10 unlock a title. All six labels on one fighter is a showpiece. It rewards trying every way to play |
| **Set pieces (feats)** | First-time moments, per fighter (list below) |
| **Challenges** | Three challenges are open at a time, drawn from one fixed, seeded sequence, so they are the same for everyone and work offline. Finishing one opens the next, and a skipped challenge goes to the back of the sequence. Examples: win at tier 1 only; land 3 signatures in one match. (Nothing is earned for civilians: pillar 5, ADR 0014.) Authored challenges join with the `scenarios` mode after 1.0 |
| **Secrets** | A few, each with a hint: for example, win without entering DEFENSIVE, or win a beam struggle at tier 1 |

**The feats**, 24 per fighter:
- the first crippling moment dealt;
- a win while crippled;
- each world change used (8 per fighter, `moveset-rules.md` §9);
- up to 4 form stages reached, where the final stage is a showpiece: the Empress's Final Approved, the Protagonist's Open Hand, the Anti-hero's Apex, the Cyborg going Online;
- a won beam struggle;
- a Rally;
- a comeback win;
- a full 5-link chain;
- a time-cap ending;
- **the signature log:** 10%, 25%, 50%, 75% and 100% of that fighter's signature variants seen, by biome, altitude and stance. This rewards pillar 7. The thresholds are shares, so they scale as movesets grow.

**What goals never ask for:**
- civilian casualties. Pillar 5 is personality, not a scoreboard. Protecting goals are fine;
- losing on purpose, quitting, or anything that spoils the match for the other player;
- the hardest AI difficulty, except for one showpiece per fighter;
- online play. Every item can be earned offline.

## 3. The curve, fitted to Art's pool

**The pool, deduplicated.** Art plans about 160 items per fighter. Patterns (10), trails (10), beam tints (12) and victory scenes (6) are shared across the fighters, so:
- each fighter has **122 items of its own**;
- **38 items are shared**;
- the total is **526 items**: 4 × 122 + 38.

UI's roughly 40 titles, frames and nameplates come on top.

**Where the items come from:**

| Track | Per fighter (122) | Shared (38) | Total | Share |
| :--- | ---: | ---: | ---: | ---: |
| Mastery | 60 | 0 | 240 | 46% |
| Challenges | 27 | 25 | 133 | 25% |
| Feats | 24 | 0 | 96 | 18% |
| Milestones | 2 | 9 | 17 | 3% |
| Style labels (3 finishes, and all six) | 7 | 0 | 28 | 5% |
| Secrets | 2 | 4 | 12 | 2% |

- The shared milestones assume 6 biome classes. The challenge count absorbs any difference.
- The match-count milestones' wearable items moved to the challenges (2 a fighter, 5 shared) when counts of matches became trophies only (rulings 2026-12-19 §10.3).
- UI's marks go to the 24 style-label titles (10 finishes), one mastery-60 nameplate per fighter, and the match-count milestones' titles and frames (2 a fighter, 5 for the account); their postcards are Rendering's.

**The mastery curve.**
- *Points:* a finished match gives 12 points per minute played (up to 12 minutes), plus up to 15 for events (exchanges won, chains, clashes). A win adds 15%. So a typical 7-minute match gives about 95 points for a loss and 110 for a win.
- *Cost* (rulings 2026-12-19 §10.3): levels 1 to 20 cost a flat 100 points. From level 21 the rise starts again: level n costs 100 + 15 × (n − 20), capped at 535 from level 49 on.
- *Total:* levels 1 to 20 cost 2,000 points, levels 21 to 48 cost 8,890 and levels 49 to 60 cost 6,420, so 17,310 in all. That is about 175 matches, or about 24 hours at about 7 matches an hour with menus (it was 36).

**The pace, checked:**

| Stage | Pace |
| :--- | :--- |
| **Match 1** | An item: mastery level 1 costs 100 points |
| **First 3 hours** (about 20 matches) | Mastery 20 on the fighter played: an item, and a pick of three, every match. Early feats and challenges land |
| **By about 5 hours** | The fighter the player pictured: every kind of wardrobe piece they need, every colour, and every aura kind but the showiest (rule 6). Mastery is about level 28 on the fighter played |
| **First 10 hours** (about 70 matches) | Mastery about level 40 on the fighter played. From level 21 the cost rises again, so the drip eases from one item a match toward one every two |
| **10 to 100 hours** | One item every 2 to 3 matches when rotating fighters (their early levels are cheap), or every 3 to 4 when sticking to one. Most of the collection is owned well before 100 hours |
| **The long tail** | Mastery 60 on one fighter comes at about 24 hours, which finishes most of that fighter's pool. 100% takes about 100 hours (about 700 matches), set by mastery 60 on every fighter (four today) |

- **Tuning.** The points, costs and allocation are data (`data/unlocks/`). QA checks the pace table from AI-vs-AI batches using the same event log. The target bands are: first item in match 1; mastery 20 within about 3 hours; the pictured fighter by about 5 hours (rule 6); one fighter's mastery in 20 to 30 hours; 100% in 100 to 150 hours at four fighters (§3b).
- **Growth.** New items from updates slot into the existing tracks: mastery levels past 60, new feats, new challenges, and a signature log that grows as movesets grow. Returning players always have something new to earn.
- **No duplicates.** A reward is never an item the player already owns.

### 3b. Re-fitting for another roster size

Nothing in the tracks names a fighter count. The rules are data, and the allocation is computed from Art's item list.

**The inputs:**
- `N`, the number of fighters (4 today);
- `F`, the items per fighter (122);
- `S`, the shared items (38);
- each fighter's feat count, which comes from their content (24 today: 7 fixed moments, 8 world changes, up to 4 form stages and 5 signature-log thresholds).

**The rules:**
1. **Per fighter:**
   - mastery levels are about half of `F` (60 of 122);
   - the feats are whatever that fighter's content gives;
   - there are 2 milestones, 7 style-label items and 2 secrets;
   - challenges take the rest.
2. **Shared:** the milestones and secrets above; shared challenges take the rest. Roster-wide milestones say "every fighter", never a number.
3. **Level costs:** the curve keeps its shape: a flat third, then a rise to just past three quarters of the levels, then flat. One factor scales it so a fighter's mastery takes 20 to 30 hours, which is about 17,000 points at about 100 points a match and 7 matches an hour.
4. **The fixed target is per fighter:** one fighter's pool is mostly done in 20 to 30 hours. The full collection takes about `N` × 25 hours, so the 100 to 150 hour band holds only for 4 to 6 fighters. With a bigger roster the full collection simply takes longer, and no player needs every fighter at max mastery.

At Art's current sizes:

| Fighters | Items | Full collection |
| ---: | ---: | ---: |
| 4 | 526 | About 100 hours |
| 6 | 770 | About 150 hours |
| 8 | 1,014 | About 200 hours |

## 4. The save: offline now, online later

- **A local profile.** One versioned JSON file in Godot's `user://`, holding:
  - the owned item ids;
  - goal counters, mastery points and the challenge position;
  - the equipped cosmetics;
  - the schema version.

  It is written atomically, with one backup copy.
- **Stable ids.** Each item's track sits in Art's loadout data (`data/art/cosmetics/`), and the goals and the curve sit in `data/unlocks/`. Both use stable string ids that are never reused, with schemas in `tools/schemas/`. A removed item stays owned, and an unknown id is kept and ignored, so old saves always load.
- **Outside the sim.** The meta layer checks unlocks after the match, from the match's event log. The sim never reads the profile, and replays never award anything, so determinism and replays are untouched.
- **Portability.** The profile can be exported and imported as a file. This matters most in the browser, where storage can be wiped, and for moving between devices.
- **Online, later.**
  - The local profile stays the source of truth. Cosmetics can't change balance, so there is nothing to cheat and no server check is needed.
  - In a lobby, each side sends its equipped cosmetic ids. An item the other player's build lacks shows as the default.
  - Account sync can come later as a convenience, not a requirement.
- **Unlock all cosmetics** (Orb: yes, 2026-09-30). This is a plain setting, off by default. Anyone can edit their save in an open-source game, and this is the honest version of that.
  - It makes every item equippable, but it doesn't mark anything as earned. Progress keeps counting underneath, so switching the setting off returns the player's earned collection exactly.
  - The collection screen marks items the player earned, so the earned collection stays meaningful.
  - It changes nothing else: cosmetics can't touch balance, and online opponents see equipped items as usual.
- **Player-made palettes** (Orb: later).
  - Players build a palette in an editor. Art's palette validator checks it against the lane rules and every readability lock in §5.
  - A player-made palette is stored in the profile as data. It is a tool, not a reward: it is open from the start when it lands, and it doesn't count toward the collection.
  - Online, it travels as palette data in the lobby. The receiving side validates it again and shows the default if it fails, or if that player has chosen to show opponents in default cosmetics.

## 5. Cosmetics never touch balance

- **The sim never reads cosmetic data.** A cosmetic has no stats, hurtboxes, size, speed, timing or AI behaviour. Cosmetics live only in the render and UI layers.
- **Readability locks.** A cosmetic can't hide, recolour or replace:
  - the wound readout on the body, or the brink call-out (`spec-wounds.md` §3);
  - transformation tells: the Empress's revision tells and number, the Protagonist's heat seams and steam, the Anti-hero's regalia, the Cyborg's form stages;
  - telegraphs: signature wind-ups, parry and chain cues, hazard warnings, and the info flashes (`docs/art/cosmetics-plan.md`);
  - the silhouette, beyond Art's envelope.
- **Colour rules.** Each fighter stays distinct from every biome and from the rival. If both sides pick near-identical colours or auras, the second side shifts automatically, so beam struggles stay readable. Team colours stay locked in Team Battle.
- **Sound.** Cosmetic sounds, such as a victory sting, never replace or mask a gameplay cue.
- **A setting** shows opponents in their default cosmetics, for readability or taste.

## 6. Generous, and always something new (Orb, homework 30, 2026-10-18)

Orb: "rewards should feel generous, there should be tons of different rewards so players feel like there's always something new." The rules of §1 hold: earned through play, no purchases, no random rolls, nothing missable, nothing for a death (Legal c08), and nothing that touches balance.

**Something new after every fight.** In a run, a won fight gives one item the player doesn't own yet, and every second loss in a row gives one (`run-mode.md` §4.4). In every other mode, mastery's levels (§3) and the feats keep the drip.

**More kinds of reward.** Beside Art's pool (outfits, patterns, trails, beam tints, victory scenes) and the run's (titles, keepsakes, finisher styles):

| Kind | What it is | Whose |
| :--- | :--- | :--- |
| Taunts and emotes | Variants of each fighter's taunt, and short emotes for the results screen | Animation, Narrative |
| Victory poses and KO cameras | The pose after a win, and the camera's style for the last blow | Animation, Camera |
| Intro variants | For Orb's dynamic introductions | Narrative, Animation, Camera |
| Voice-line variants | Alternate lines for the same moments, by Orb's voice rules | Narrative, Audio |
| HUD themes and menu backdrops | A backdrop for every planet played | UI, Rendering |
| Music tracks | Each arena theme as it is made, played in the menu | Audio |
| Postcards | A still of every place defended, kept in the atlas | Rendering, UI |
| Aura tints | Inside Legal's palette | VFX, Legal |
| Card badges and banners | For the fighter-select card and the results | UI, Art |
| **Lore entries** | A codex filled by events in runs and matches, written with Orb's universe | Narrative |

**The size: about 1,000 items** across the first four fighters. Art's pool (122 items a fighter of its own and 38 shared) is about 530. The run's kinds and the new ones above add the rest.

**How "always something new" works without chance:** every source draws from long seeded sequences with choices in them (every mastery level a pick of three, the haul's pick of three, the seed of the day). So a player always has something next, and never a roll.

## 7. The campaign's pace (rulings 2026-12-19 §10)

The campaign grows a made fighter (`campaign.md`), on top of the tracks above. Orb, 19 December: players shouldn't "feel coerced to play 100 games". The stand-in's measured page is `docs/ep/proposals/campaign-rewards-pacing.md`, and its promise (§2) is the target:

| After | A player has |
| :--- | :--- |
| One playthrough (about 45 minutes) | A fighter that no longer looks or fights like the starter: four picks of their own and a colour they earned |
| Three playthroughs | The main moves they wanted, and their first transformation with a look they shaped |
| Five playthroughs | All three transformations, each look shaped; every colour; every kind of aura piece but the showiest |
| After that | Nothing they need is still locked. What's left is the strange and the showy |

**How it gets there:**
- **Asking:** at every place that teaches a move, the player may name what they came for, free, one ask a visit. An asked-for card that changes a kind doesn't use up the visit: the place then lays out its usual three, with the Temple's glimpse and the Lab's wildcard, and the player takes one more (rulings 2026-12-19 §10.4).
- **A new transformation level may be offered at any place,** not only the Dojo, which always offers one.
- **A form brings its look.** Its hair shapes, motions, glow and body pieces open with the level, not on a separate card.
- **Looks follow what you're after.** After a won fight, the player may pin a kind (hair, outfit, aura, a form's look), and one of the three looks offered is always that kind. It's still a pick and never a roll, and the ladder of how showy each slot is stays.
- **Longer stories open after two finished stories** of any length, in place of about five hours. Orb confirms by playing.
- **The reward "Take all three Look branches" is now "Take a perk at every level",** with the same title.

**Orb's set rules hold:** no transforming in the first playthrough, level 1 behind a feat, and pale hair colours only from boss wins.
