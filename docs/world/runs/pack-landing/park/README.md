# Park: a felled pack body's landing, and the holed house (World; Game Design's rulings 2026-12-11 section 1c)

| Part | Switch | What |
| :--- | :--- | :--- |
| (a) The landing | `data/biomes/packland.json` `enabled`, **off** (new, its own, for Orb to judge) | A felled pack body's landing by the sender's tier: tiers 1 and 2 break no building, tier 3 only what the bowl reaches, tier 4 as today |
| (b) The holed house | `data/biomes/roof.json` (off), with the roof send | Below tier 3 a first roof send holes a house; the next one, or any hit that finishes it, brings it down |
| The start pick | `roof.json` | Section 1c's last clause: where no spot has 10 houses in reach, the most hittable, then the nearest |

| Patch | Whose | Files |
| :--- | :--- | :--- |
| `pack-landing.patch` | World | `sim/world/brunt.gd`, `structures.gd`, `contact.gd`, `data/biomes/packland.json` (new), `roof.json`, `sim/world/tools/pack_land_check.gd` (new, with its `.uid`), `roof_send_check.gd` |
| `grant-tools-pack-landing.patch` | Tools (grant) | `tools/schemas/biomes-packland.schema.json` (new), `biomes-roof.schema.json` (two keys), `map.json`, `tools/fixtures/cases.json` (four cases), `tools/world-checks.json` (the new check, last in `run`) |

Land them together. Both apply on `949df3d55`. No `sim/core` or director line.

## What it does for the town

The start town at the end of wave 2, one player, six runs on planet 7 (`docs/world/runs/pack-landing/town.txt`):

| | Houses within reach of the start spot (12) | The whole place (105) |
| :--- | :--- | :--- |
| Today (rule off) | **0 standing, all six runs** | 87 |
| Rule on | 11 or 12 | 104 or 105 |
| Rule on, with roof sends | **8 to 12** | 101 to 105 |

**"At least half standing at the end of wave 2" passes** on the houses in reach of the spot, which is the count that matters: the whole place read 87 of 105 even today, so it would not have caught the problem. With the rule off, every house lost in a traced run fell to a pack landing's blast.

The roof sends in the third row are my scratch stand-in for Encounter's offer (taken whenever there is a plan). Encounter's build, with its score and lean, re-reads it.

## The rows

| Row | Result |
| :--- | :--- |
| Tiers 1-2: start-town houses lost to anything but a body entering them | **0** (79 buildings damaged by the same test falls today) |
| Tier 3: a building broken outside the bowl's reach | **0** (123 damaged today, 103 of them outside it; 20 now) |
| Tiers 1-2: a house brought down by its first roof send | **0** (47 of 47 holed, standing; the second send downs 47 of 47) |
| From tier 3, one body brings it down | 45 of 45 |
| Tier 4, and a fighter's own landing | as today |

## How I read the ruling (say if any is wrong)

1. **The sender's tier** is the row of `tierFactorOf` nearest to level × 3 + 1. At tiers 1 to 4, power empty and full, that gives 1, 2, 2, 2, 3, 3, 3, 4: a tier 4 fighter counts as 3 until his power is over about three eighths.
2. **The splash is part of (a).** A building smash or roof send splashes the buildings beside it, which breaks houses no body entered. At tiers 1 and 2, with (a) on, a pack body's hit splashes nothing.
3. **The skid counts as the landing.** A pack body that skids does the same damage along its trench; it follows the same rule, with the trench's half width as the "bowl".
4. **A holing hit never splashes, and its own landing spares that house** (with (b), whether or not (a) is on). Without that, the body's street landing wore the house it had just holed down to a shell.
5. **The holed state:** the house stands at half its hit points (`holeKeep`), at damage stage 2, and a little shorter, as any hurt house is drawn. `WorldBrunt.holed(b)` says it is holed (a spare high bit of `fmask`, so it is saved and hashed). **Rendering reads that for the look.** The `building_hit` event for it carries the word "punch" (he went through and it stands).

## Not done

- **§6.2's warning on a tier 3 collapse does not exist in the sim**, for any collapse: there is no delayed or warned fall to reuse. A tier 3 collapse happens as today. It is a separate piece of work if Game Design wants it.
- The old no-contact landing in `sim/core/fighter.gd` is unchanged: ground contact is on in the game, so it never runs.
- The dust and glass off a house beside a landing is Rendering's and VFX's.

## Proof

- `pack_land_check` ("PACKLAND: 0 check(s) failed"): the rows above, the same craters at tier 1 with the rule on and off, the data hash as before while off. Its negative control fails the tier 1 and tier 3 rows.
- `roof_send_check`: 0 failed, with the holed rows; its negative control fails.
- Both switches off (on `8d8bf6193` plus the park): the GDScript parity golden check passes; `brunt_check`, `b_check`, `stagecheck` and `horde_check` (229 of 229) pass. The data validator, its self-test and the check list pass.
- If the horde golden moves, it is with a switch on only: Simulation's to certify.
