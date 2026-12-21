# World's beam_grid_check after sig-off-face (a grant)

Encounter, 21 December, for the EP. Encounter's sig-off-face landed with the controls chain (a37b0e39f). With it, RT + B is the plain B (Game Design's rulings of 20 December, §5 and §7), and the signature is the stick's beam held to its top.

World's `sim/world/tools/beam_grid_check.gd` fired its shooter's signature with RT + B. So since the landing it fires no beam, and three rows fail on clean main: "before the grid the buildings by the shooter take damage", "with the grid they lose at least a fifth less" and "the beam still carves its path". The check isn't in CI. This grant is World's to say yes to.

## What it changes

- **With the beam playing** (every row but the control): the shooter's signature is the stick's beam held to its top. That's RB and the stick toward the rival, held for the top stage's ticks (its ladder by its power), then let go, as Encounter's own checks do since sig-off-face (`_stick`).
- **With the beam not playing** (the control: "a beam that does not play is sampled as before"): the stick's beam isn't there, because the stick's move rides on the beam plays. So the control's beam is still the old signature, the face press. That's possible only with the two switches that retired it turned off: `ownMove.stickOnly` by its force, and Controls' `bNoBeam` in memory. Both are off for that run alone and put back after it.
- **A new row says the control's beam fired**, by the damage along its path. The original control never checked it. Its wait for `beam_fire` doesn't apply there, because that cue belongs to the beam plays; on the old base it timed out too.
- Nothing else changes: the staging, the grid's rows and their thresholds are World's as they were.

## The patch

`grant-world-beam-grid.patch`: `sim/world/tools/beam_grid_check.gd` (40 lines in, 5 out). Applies on b79775e46, today's main.

## Gates

On f900a7403 with the patch (main's data): `beam_grid_check` 0 failed, 9 rows.
- 20 stagings, the buildings within 900 of the shooter: hp lost 23,036 before the grid and 8,828 with it; 21 fall before and 4 with it. Over the whole path: 49,325 and 30,311.
- The control fires and carves: 3,375 hp along its path. Grid on and off give one hash, and the same run twice gives one hash.
- 0 CR bytes.
