# The throw: right stick toward, held to the top, on a rival on the ground

Encounter, 22 December 2026. Game Design's [rulings-2026-12-22.md](../../../design/rulings-2026-12-22.md) sections 4, 7 and 8 (item 3); Combat's [the-throw.md](../../../combat/the-throw.md); Controls' [the-throw-press.md](../../../controls/the-throw-press.md); QA's [throw-acceptance.md](../../../qa/throw-acceptance.md). **Behind `fullSend.groundThrow.enabled` in `data/director/stick.json`, off.** The dig-in (LT on the ground) isn't here: it's Simulation's and World's.

## What it does

| The rival | Toward, held to the top stage |
| :--- | :--- |
| Within 1 bh of the ground and not flying: up, staggered, lying down or getting up | Thrown along the ground, 20 degrees below the ground ahead, at every tier |
| The same, with a building ahead that World's plan arrives at, its near wall within 15 bh of the thrower as the stick is let go | Into the building, as today |
| The same, with the wall further off | Along the ground. The slide breaks the building if it gets there |
| In the air: over 1 bh up, sent (bouncing and sliding too), dropped or juggled. Also over the sea, or buried | Across, as today |
| Just thrown, and not up and in control since | Across, as today |

- **The angle is taken from the ground,** not from level: its slope over the next 2 bh (`slopeBh`), 45 degrees at most.
- **"In control"** is a tick on which the rival is free and unstunned. Only a throw takes it away, so no other send bars the next throw.
- **On the ground counts at either moment:** as the stick is let go, or as the blow lands. The sea, a crater and "just thrown" are read as it lands.
- **The 15 bh is measured from where the thrower stood as the stick was let go,** because a held strike closes in after that.
- **Quick flicks, shorter holds, up, down, away and B are as they were.**

| Key | Value | Is |
| :--- | :--- | :--- |
| `enabled` | false | the switch |
| `deg` | 20 | degrees below the ground ahead |
| `slopeBh` | 2 | how much of the ground ahead gives the slope |
| `buildingBh` | 15 | how close a building's near wall must be to count; 0, never |

## The patches

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `ground-throw.patch` | `sim/director/` `stick.gd`, `launch.gd`, `melee.gd`, `horde.gd` (three slots' numbers); `data/director/stick.json`; `sim/director/tools/ground_throw_check.gd` (new) | Encounter's |
| `grant-tools-schema-ci.patch` | `tools/schemas/director-stick.schema.json`; `.github/workflows/ci.yml` | **Tools' (a grant)** |

They land together. The cue `stick_full_send` says family `throw` for it, building or not. Haptics has no row for that word and plays the one it plays for `across`.

## State, 22 December, 04:51: a draft, handed to Combat

- **Nothing here has been run.** It has never been imported or started, so there may be script errors. The patches apply to ce1c50555.
- **It still says 15 bh.** Game Design changed the throw's limit to 10 the same day (section 8, item 3). To change: `buildingBh` and its note in `data/director/stick.json`, and the 14 and 16 bh rows of `ground_throw_check.gd`, which become 9 and 11.
- **Still to do:** a first run of the check, the same playing hash with the switch off, `full_send_check`, `stick_check`, `stick_lunge_check`, a `.uid` for the check, and QA's throw-acceptance rows.
- **Where it meets the aimed smash** (`aimed-smash/`, Pile-On only): both patches add lines to `DirLaunch.chooseLaunch`, in different places, and slots to `horde.gd` (80 to 82 here, 58 there). `_fullSend` is only touched here.
