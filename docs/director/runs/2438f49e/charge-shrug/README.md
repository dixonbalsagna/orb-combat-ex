# A charged blow shrugs off one light hit in Pile-On

Encounter Systems, 22 December 2026. `charge-shrug.patch`, sha256 `a78f7ff5fa46d054769eb266eef8298e23b09f04a8517afa98eeceeb016b6ce0`. It goes on top of both patches in `../charge-lands/`, on `5673a940f` (proof/copy2).

Switch: `charge.shrugsLight` in `data/fight/horde.json`, off. Trial row: `pile_charge_shrug`.

## The rule

Game Design, `docs/design/rulings-2026-12-22.md` section 12 (4), second part. From a charge's first flash until its blow lands, the first hit from a fodder or a speedster doesn't spoil it. The hit hurts in full and the charge goes on. These still spoil it:

- a hit before the first flash;
- a second hit;
- any bruiser's blow;
- the hit that puts the player down.

How many hits (1) and from whom are data: `charge.shrug.hits` and `charge.shrug.from`. Beam charges, taps and duels are unchanged.

## What it does to spoiled charges

QA's driver, wave 1, tier 1, 30-tick holds let go at level 2, the same six seeds as `../charge-lands/`. All three columns are Orb's state. Every seed of the driver starts in the same town with the same dice, so runs share their opening blows; each shared opening is counted once here (corrected on 22 December: the first tables counted them every time and said 54, 49 and 25.6%).

| | Today | Lands as you let go | And the shrug |
| :--- | ---: | ---: | ---: |
| Different holds | 149 | 162 | 157 |
| Spoiled in the hold | 47 | 50 | 35 |
| Let go | 102 | 112 | 122 |
| Spoiled between the release and the hit | 38 | 35 | 2 |
| Hit | 56 | 70 | 109 |
| **Swung, the enemy gone** | **6** | **6** | **10** |
| Let go, no blow recorded | 2 | 1 | 1 |
| **Spoiled from the press to the hit** | **85 (57%)** | **85 (52%)** | **37 (24%)** |

- **The bar is at most 1 in 4, and this is 37 of 157, under it.** It is well above the "too kind" line of 1 in 10.
- By seed, in the order 1017191, 6773231, 2210477, 3390181, 5550123, 8812309, without what each shares with the ones before it: 9 of 37, 9 of 34, 5 of 23, 0 of 12, 2 of 17 and 12 of 34. The last seed alone is over the bar.
- What spoiled the 37: 34 were hit before the first flash, 3 by a second hit. (The 34 are what is left by the rule: every hit was a fodder's and only 3 were a second one.)
- 56 hits were shrugged off, 41 in the hold and 15 after the release.
- The first flash is 12 ticks in. Nothing in this rule can lower the 34.

## Is it too kind?

Game Design's row: a pad that only charges clears no faster than the mixed pad and loses no less body. One player, 90 seconds a run, six seeds, body refilled each tick and the loss summed. The runs reached the second wave.

| | Felled, mixed pad | Felled, only charging | Body lost, mixed | Body lost, only charging |
| :--- | ---: | ---: | ---: | ---: |
| Shrug off | 257 | 215 | 690 | 793 |
| Shrug on | 257 | 263 | 710 | 712 |

With it on the two pads are level. Felling 263 against 257 is just over the row's line. The pads are mine, not QA's: the mixed one is X, Y, B, X, the down strike and one 30-tick charge in turn, and neither pad ever guards or dodges.

## What the player sees

`img/shrug-normal.gif` and `img/shrug-reduced.gif`, switch off above and on below; `img/sheet.png` has four moments.

- The hit shows its white flash and sparks, the same as any hit.
- **The body hardly moves.** The flinch still plays, but the charge's held pose is drawn over it at almost full weight, so the hit reads as a flash on a still figure. A jolt from Animation would help.
- The cue to hang it on is new: `horde_charge` "shrug", its source the enemy's kind. The hit's own cue, `horde_pack` "hit", still comes first.
- The pack's own `horde_shrug` cue can't be used for a player: it cancels the flinch, and its pose skips players.

## Checks, run from the patches in clean clones

| Run | Result |
| :--- | :--- |
| T44 on the final patch, main's data and Orb's state: 12 rows are the shrug's, the rules above at 10 tries each (the hit that puts the player down: once in the hold, once in the wind-up) | 20 checks, 0 failed on main's data; 21 checks, 0 failed in Orb's state |
| All of `horde_check.gd`, main's data | 477 checks, 0 failed (*) |
| Orb's state, parts a, b and c | 176, 95 and 210 checks, 0 failed (*) |
| Negative control: the shrug taken out | 7 of its 18 checks fail, the rows where a hit should be shrugged off (*) |
| Audio's Pile-On sound check (`horde_sound_check.gd`) | exit 0, no failures. It doesn't know the new cue: see Grants |
| Switch off, against `../charge-lands/` alone | the same state hashes on three seeds, charging off and on (*) |
| CI's data job (46 steps) | 0 failed |

(*) Run before the last two rows of the check were added. The game code and the data in those runs are the same to the byte as in the final patch.

The hit that puts the player down has a second case. In Orb's copies a hit on the player's last legs falls inside the down's grace, where it is an ordinary hit, so it is shrugged off like any other. The rows cover both.

Not measured: level 3 (the ruling's bar is 2 in 5), later waves in QA's driver, and a crowd with bruisers in it.

## What moves

No golden covers Pile-On, and the public site's pin does not move. With the switch on, a Pile-On fight differs from the first hit shrugged off.

## Grants

`tools/schemas/fight-horde.schema.json` and `tools/trial-switches.json` (Tools), `net/tools/trial.gd` (Netcode).

Two things for others, not in this patch: Animation's jolt on `horde_charge` "shrug", and Audio's word on whether that cue has a sound (its table lists start, release and spoiled).
