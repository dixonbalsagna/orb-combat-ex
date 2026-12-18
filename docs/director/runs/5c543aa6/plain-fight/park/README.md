# The plain fight: one switch, and fights read no towns, care or roles

Encounter, 18 December. Game Design's rulings-2026-12-18.md section 1 (4542640ac; ADR 0014 and its amendment: pillar 5 leaves the fight). The EP's brief, and the EP's note: switched off, not deleted.

## The switch

`plain_fight`: `data/director/plain_fight.json` `"enabled"`, false on main. Others read it with `DirPlainFight.on()` (`sim/director/plain_fight.gd`), and tools and the trial set it with `DirPlainFight.setForce(1 / 0 / -1)`.
- **Off is today's game.** Main's replays and goldens don't change.
- **On switches section 1 off in fights.** The old terms stay in code and data, for the campaign's events: `location.json`, the relief, `walk.ai`'s shares, `care`, and the launch's and swing's care keys.
- **The data hash** takes `plain_fight.json` only with the switch on, as the other switches' files do.
- **Simulation's part** (`forms.gd`, `mood.gd`, `damage.gd`) and **Combat's** (Witness's guard rate, `byPersonality`'s data, `care` at 0) are their own briefs, and read this switch.

## What the switch turns off (section 1's list)

| Section 1's row | With the switch on |
| :--- | :--- |
| The roam (`location.gd`, its call in `ai.gd`) | `ai.gd` doesn't ask it; its reads return 0 first. The fight's time per biome is still kept: the swing's biome room reads it, the same for both (section 4) |
| The computer's wall lean (`walk.gd` `aiLean`) | Off: the brawl doesn't ask, and the lean returns first. The walked push (a player walking anyone into a wall) stays |
| The brawl nudge's people branch (`brawl.gd` `_aiNudge`) | Off: it presses forward as it attacks and gives ground as it guards |
| The launch planner's care and lived-in terms (`launch.gd`) | `CARE_W` at the landing and for KNOCK BACK; BUILDING SMASH's lived mass by care, with the villain's tall and row bonuses; the roof send's lived-in order; the interior aim's role score; the biome candidates' flavour by role (`_persOf` is ""); the open-ground gate's lived-in read (the predictor stops a flight at the first standing building, so distance and new ground need no town gate); the knock-back wall's care roll |
| The visit, the relief | Off |
| The launcher's aim (`brawl.gd` `_aiAim`) | Off: the planner's pick, as a reference fighter's |
| The throw's aim (`grapple.gd` `_aiThrowQ`) | Across weighs alike for every fighter: no care, no people |
| The beam's width and bite by role (`sigafter.gd` `persMul`) | [1, 1] for both |
| The swing's direction care and anguish terms (`swing.gd` `_direction`) | Off: standing buildings count alike |
| The menace and anguish meters' reads in the beam (`beam.gd` power and clash, `beam_space.gd`'s menace and composure factors, `beamplay.gd`'s swat by role) | Off. The meters have been 0 since decision 6, but the composure factor and the swat's sky-or-building still read who carries which meter |

Kept, with a `# city-ai:` note: the practice dummy's role list (`ai.json` idleDummy), the roam's file in the data hash, the biome list and the fight's time per biome. Each is the same for both fighters or isn't a personality.

## Tools' city-AI lint

Every read in `sim/director` is now behind the switch or noted. The baseline falls from 88 counted reads to 15, all of them Simulation's (`forms.gd` `wrecked`, Witness's fill from a wreck). That's `grant-tools-city-ai.patch`, written by `lint-city-ai.mjs --write`.

## The rows (section 1.1)

`sim/director/tools/plain_fight_check.gd`, new:
- **In a duel beside a town,** the computer's input moves it only at its rival, or away by its retreat rules. The duel is computer against computer for 1,800 ticks at the most lived-in spot on the test field, with the Protagonist at Witness's care and the wall lean's shares forced.
  - With the switch on: the roam leads on 0 ticks, the people branch fires 0 times and the lean takes 0 targets.
  - The staging, with it off: the roam leads on 236 ticks, the people branch fires 6 times and the lean takes a target on 1,904 ticks.
- **A launch, a throw and a swing score the same whichever fighter attacks.** The attacker's care is a hero's, a villain's or none (its role then). Each attacker is on a fresh match: the planner keeps counts between asks.
  - With the switch on, every launch candidate, the computer's throws (256 draws) and a swing direction's score come out the same.
  - With it off each one moves, which proves the staging.
  - **The throw's staging** raises the throw's people weight and radius for the row. Its own radius (3 bh) finds nobody on the test field, and the most lived-in spot is 0.00024 of World's reference. So in today's game the throw's people term barely moves a draw.

`city_push_check` is rewritten: every part runs with the switch off, then on. With it on, the computer never leans whatever its share, and the turn on impact is unchanged. `location_check` runs on the old path (`setForce(0)`), since it tests the roam's tables.

## Checks

On 269c5cab2 with this park (scratch trees), with the switch off (the data as parked) and on (`plain_fight.json` "enabled" true). Two Godot jobs at most, below-normal priority.

| Check | Switch off | Switch on |
| :--- | :--- | :--- |
| `parity.gd` (the golden vectors) | golden check passes: main's goldens | moved (below) |
| Cross-process replays | pass, main's data hashes (Hard 0ab1a7d5f766bc8e, Easy 030aadec406b8a81, Medium 94504f7cc412c89e) | pass, new data hashes (Hard 4292db41dc70e113, Easy f800d8483fdc5078, Medium 954863106a4d7e6a) |
| `plain_fight_check` | 8 of 8 (it forces the switch both ways) | 8 of 8 |
| `city_push_check` | 0 failed | 0 failed |
| `location_check` | 0 failed | |
| `determinism.gd` | passes | passes |
| `rollback_check` | 120 comparisons, 0 failures | 120, 0 |
| `desync_check --seeds=1,2` | 18 runs, 22 checkpoints matched | the same |
| `swing_landmark_check`, `ring_check` | | 0 failed, 0 failed |
| `horde_check`, the whole | | 384 checks, 0 failed |
| The replay and LAN data hash (a scratch probe) | DirData 88310ef593095c0f, SimReplay 94504f7cc412c89e | DirData 13055470de9e7475, SimReplay 954863106a4d7e6a: on and off can't match |
| Tools' city-AI lint | 15 reads, all `forms.gd`, none over the new baseline | |
| CI's data job | 41 steps, 0 failed, on 4f60597c8 + park 2 (today's director code) with this park, its lint grant and the trial row; again with lens-sight, lens-medium and the lens rows | |

**What moves with the switch on** (`parity.gd`, against main's goldens):
- The duel goldens: default seed 1 (from tick 10,920), swap seed 1 (4,200), mirror-villain seed 1 (between checkpoints), mirror-hero seed 1 (8,400), default-flip seed 2 (7,440), swap-flip seed 2 (1,440), mirror-villain-flip seed 2 (between checkpoints), mirror-hero-flip seed 2 (10,320), default seed 11 (13,920).
- The planet world `{"planet":7,"planetGen":3,"touch":3}` seed 4 (between checkpoints).
- **The wired-numbers probe:** `RIVAL/meters.json` menace `effects[2].perPoint` "no effect on probe beam". With the switch on, the beam reads no meter, so that number does nothing. That's the intent, but the probe is Simulation's (`sim/core/tools/parity.gd`) and needs to know the switch before main turns it on.

## Files

| Patch | Owner | What |
| :--- | :--- | :--- |
| `plain-fight.patch` | Encounter | the switch (`plain_fight.gd`, `data/director/plain_fight.json`), its readers in 15 `sim/director` files, two test counters (`DirAI.roamLedForTests`, `DirBrawl.peopleNudgeForTests`), `plain_fight_check`, `city_push_check`, `location_check` |
| `grant-tools-city-ai.patch` | Tools | `tools/city-ai.json`: the baseline, 15 reads, all in `forms.gd` |
| `trial-row/grant-tools-plain-fight.patch` | Tools | the `plain_fight` row in `tools/trial-switches.json`, after `rear_third`. **Held** until QA's duel read (section 1.1) |
| `trial-row/grant-netcode-plain-fight.patch` | Netcode | `net/tools/trial.gd`: the row's force, and "plain fight" in the trial line. Held with it |

`plain_fight.json` carries only `schema`, `enabled` and an `_about` note, which Tools' schema (582e8a864) allows, so there's no schema grant. Everything applies on 87984f0a6 (today's main, with lens-sight landed as fe6ef8ee8), before or after [lens-medium](../lens-medium/).
