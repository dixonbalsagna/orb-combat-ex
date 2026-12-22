# Which hits go through a building, and three knocks that shouldn't

Combat, 21 December 2026, for the EP. On paper, from `data/fight/power.json`, `meet.json`, `launch.json` and `horde.json`, with the projectile meeting on. No runs.

A body's force is (speed ÷ 900)². A house takes 1, a low tower 5, a tall tower 15. **Anything shallower than 40° to the face glances off,** whatever its weight. The table is for a hit straight into the face.

| | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
| :--- | :--- | :--- | :--- | :--- |
| **Light, medium** (duel) | send nobody | the same | the same | the same |
| **Light, medium** (Pile-On's knock) | bounce off everything | the same | the same | the same |
| **Heavy: the duel's knock-back** (926, 1,100, 1,250, 1,450) | **1 house, by 3%**; bounces off towers | 1 house; bounces off towers | 1 house; bounces off towers | 2 houses; bounces off towers |
| **Heavy: Pile-On's knock** (1,000 at every tier) | **1 house**; bounces off towers | the same | the same | the same |
| **Launch** (1,414, 2,157, 3,246, 4,951) | 2 houses; bounces off towers | 5 houses, or 1 low tower; bounces off a tall one | 13 houses, or 2 low towers and sticks in the third; sticks in a tall one | 30 houses, 6 low towers or 2 tall ones |
| **Smash: B held to full** (2,000, 3,051, 4,590, 7,001) | 4 houses; sticks in a low tower; bounces off a tall one | 11 houses, or 2 low towers; sticks in a tall one | 26 houses, 5 low towers, or 1 tall one and sticks in the next | 60 houses, 12 low towers or 4 tall ones |

- The house counts are what the force could pay for. A flight usually ends before it meets that many, as VFX's 5 to 13 shows.
- Tier 1 is with an empty meter, tier 2 at 35%, tier 3 at 65%, tier 4 full, as in `power-scale.md`. A knock-back in the air is a little different: at tier 1 it stops at a house.
- Pile-On's B that breaks an enemy sends it at 707 at tier 1 (a tap: it stops at a house) up to 1,414 (level 3: 2 houses).

## Is it the ladder I meant?

**Launches and smashes, yes.** They match Game Design's row in `power-scale.md`. Houses are the bottom rung, so any real launch goes through one. The growth Orb asked for is in the towers: a base fighter's best hit sticks in a low one, and a full transformation goes through four skyscrapers.

**Ordinary knocks, no. That's my slip.** The rule was that a knock stops at the face. I wrote that knocks top out near 800 (`ballistic-numbers/`), and missed three that sit on or just over 900, a house's strength. One of them, Pile-On's B, knocks an enemy back faster (1,000) than the B that beats it sends it (707).

## The fix: three numbers

| Key | From | To | Speed | Then |
| :--- | :--- | :--- | :--- | :--- |
| `data/fight/horde.json` `knock.ticks.heavy` | 10 | **12** | 1,000 → 818 | Pile-On's B knock bounces off a house |
| `data/fight/horde.json` `blow.sendBh.medium` | 1 | **0.9** | 900 → 810 | Pile-On's medium send bounces off a house. Only with the juggle off: with it on, that send isn't used |
| `data/director/launch.json` `knockBack.slideTicks` | 18 | **20** | 926 → 829 | A tier-1 knock-back stops at a house. Tier 2's still breaks one, so that's the first thing powering up buys |

The distances stay, apart from the medium's (a tenth shorter). The knocks take a thirtieth of a second longer.

**Why not make a house stronger instead?** One number (`absorb.house` 1 to 1.25) would do it too, but it would cut every launch: a base smash would go through 3 houses, not Orb's and Game Design's 4.

## Landing

- `horde.patch` (sha1 62b0fd5f178c) and `slide.patch` (71189274cacf), cut from f6c3a7d42. Both files are Encounter's. No code and no schema change. `../game-speed/` applies on top.
- **`slide.patch` moves duels,** so the golden check has to be regenerated with it. The pass that lands Encounter's endEx fix is the place. `horde.patch` changes `horde.json`'s hash, as any edit to it does, and moves nothing in a duel.
- **Nothing here has been run.** Gates still to do: `horde_check`, Encounter's `walls_check` (W11 names both sends), and QA's read of houses broken a minute.
