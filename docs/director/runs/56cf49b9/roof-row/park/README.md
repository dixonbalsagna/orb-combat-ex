# roof-row: the nearest row's allowance for a roof send (Game Design's §6)

Encounter, 2026-12-11. Built on main 56cf49b98 plus GB-019, which has since landed (877399502, e7c933a0d). **Both patches apply to main e7c933a0d,** with files identical to the tree I tested. Records: `docs/director/runs/56cf49b9/roof-row/`.

**The ruling** (`docs/design/rulings-2026-12-11.md` §6):
- A roof send only may take a house in the nearest row to the fight's line, in front or behind: at most 600 units off the blow's line in depth, and bent at most 45° in plan.
- Every other send and every other row keeps the 20° cone.
- The read records which row each "outside the cone" house stood in, and reads the band with pack landing on only, alone and with two apart.
- Hard rows:
  - a roof send more than 600 off, or bent more than 45°: 0;
  - any other aimed send bent more than 20°: 0.
- **The look gate decides:** the still pair must read as "knocked down into the street below", not "flung off behind the fight". If it reads as a fling, the allowance goes and the cone is 20° again. Nothing goes to Orb before the still pair.

## The parts

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `roof-row.patch` | Encounter | `sim/director/launch.gd`, `sim/director/horde.gd` (its tests-only log), `data/director/launch.json` (`roofRow`), `sim/director/tools/horde_check.gd` (T21, 5 rows) | 1042192954ee23b57fb76def888466a5b25b449f |
| `grant-tools-roof-row.patch` | **Tools (a grant)** | `tools/schemas/director-launch.schema.json` (`roofRow`, required, closed), `tools/fixtures/cases.json` (two bent cases), `tools/fixtures/virtual/data/director/launch.json` (the self-test's copy) | ade99719070a66c0e1eac7719e75f8574b5663af |

## What it does (only with World's roof switch on, and only for a felled pack body's ROOF SMASH)

- **`DirLaunch._roofRow`** (launch.json `roofRow`: `enabled` true, `depthMax` 600, `coneDeg` 45): in `_roofOffer`, a house that fails the 20° cone (`knockBack.wall.wallCone`) is still kept when its centre is within `depthMax` of the blow's line in depth and it's bent at most `coneDeg` in plan.
  - The bend is measured as the cone measures it (`_inConeDeg` on `_coneAt`'s along and off).
  - The depth is the house's centre off the line. `_coneAt` now also returns it, as a fourth value; its other callers read the first three.
  - Row 1 stands about 440 to 490 off and row 2 about 1,450, so the 600 cap is the row test. Roof targets on a settled world are rows 1 and 2 only.
  - "Never back through the launcher", the reach, the 10° to 70° downward plan and the care order are all unchanged.
- **Every other send keeps the cone:** BUILDING SMASH, the wall knock and the landmark don't call `_roofRow`. launch_cone_check passes.
- **Tests and reads only:** `DirLaunch.roofConeLogOn` logs each house the cone turned away or the allowance let in (its row, centre depth, off, along). `roofLast` holds the offered house, and DirHorde's no-offer log carries the house of each roof send taken.

## The rows (horde_check T21, 5 rows, all pass)

- **Staged:** a felled fodder by the start town is sent into a row-1 house 437 off the blow's line, bent tan 0.68 (20° is 0.36, 45° is 1.00): the allowance lets it in. With the allowance off, the same fall takes no house past the 20° cone: it chose DRIVE DOWN, "outside the cone".
- **Bounds:** every house the allowance let in was within 600 and 45°. Houses past a bound were turned away.
- **The hard row, with pack landing on** (seed 33, 5,400 ticks): 16 roof sends, 0 past 600 or 45°; 9 of them bent past 20° by the allowance. The cone's refusals by row: row 2 225, row 1 20.
- **The hard row, the allowance off:** 15 roof sends, none past 20°; refusals row 2 248, row 1 61.

## The read (`summary.txt`; pack landing on only; the mixed pad, whole runs, 6 seeds alone, 4 with two)

| Pack landing on | Allowance on | Allowance off |
| :--- | :--- | :--- |
| **The band, alone** | **13%** (94 roof sends of 727 falls with a house in reach) | 14% (97 of 695) |
| **The band, with two** | **8%** (63 of 832) | 8% (64 of 820) |
| First 30 s, alone / with two | 41% / 45% | 40% / 36% |
| No offer, alone: outside the cone / no house ahead / no arc plan / ration / offered, passed over | 59% / 12% / 4% / 5% / 7% | 57% / 18% / 2% / 4% / 5% |
| No offer, with two: outside the cone | 70% | 70% |
| **Houses the cone turned away, by row, alone** | row 1: 144, **row 2: 2,660** | row 1: 332, row 2: 2,501 |
| Houses the cone turned away, by row, with two | row 1: 72, row 2: 3,035 | row 1: 200, row 2: 3,020 |
| Let in by the allowance | row 1: 133 alone, 81 with two | (none) |
| Roof sends bent past 20° | 47 of 94 alone, 38 of 63 with two | 0 |
| **Past 600 or 45° (hard row)** | **0** | 0 |
| Aimed roofs with a plan (reported) | 82% alone, 86% with two | 92%, 93% |

1. **The allowance doesn't move the band:** 13% against 14% alone, and 8% either way with two.
   - Half the roof sends now go into a row-1 house bent past 20°. They replace in-cone sends, because the care order often comes to a row-1 house first; they don't add sends.
   - The first 30 s rise with two (36% to 45%), but not over the run.
2. **"Outside the cone" is row 2.** About 95% of the houses the cone turns away stand in row 2 (centres about 1,450 off), which the ruling keeps out. Row 1's refusals fall from 332 to 144 alone and from 200 to 72 with two.
3. **The hard rows hold:** no roof send past 600 or 45°. With the allowance off, none past 20°.

**For Game Design (§6: "if the band is still short after the allowance, the band is mine to re-judge after Orb plays").** It's still short.

What the allowance changes is the picture, not the count: about half of all roof sends go into a front-row house at 20 to 45°, instead of a house nearer the blow's line. If the still pair reads as a fling, turning it off (`roofRow.enabled` false) costs no roof sends.

## Checks

On main 56cf49b98 plus GB-019 plus these two patches (records: `gates.txt`):
- **The golden doesn't move:** regenerated, it's byte-equal to main's (World's roof switch is off). Parity: golden check passed.
- Validate: 0 errors. Its self-test passes 10,552 of 10,552, with the two bent cases refused (`additionalProperties`, `maximum`).
- Determinism lint ok. Ratchet 334.
- **horde_check: 263 of 263** (T21's 5 among them).
- **launch_cone_check passes:** every other send keeps the 20° cone.
- These all pass:
  - World's roof_send_check (it reads `_coneAt`'s first three values), brunt_check and pack_land_check;
  - launch_cuts_check, horde_build_check, and horde_gates runs 0 to 12.

## The look gate (before Orb)

**Not taken here:** the still pair is Rendering's roof-send look on the web build, with World's roof switch and pack landing on. **The scene,** from `summary.txt` (`zz_rawide.gd`):
- **Seed 1, alone,** the game's own Pile-On setup, the mixed pad, pack landing on. The first heavy fall, **run tick 105**, is a roof send either way.
  - **Allowance on:** seat 0 sends the body in slot 3 into a **row-1 house whose centre is 404 off the blow's line, bent tan 0.49 (about 26°).**
  - **Allowance off:** the same fall takes a house inside the 20° cone.
  - That's the pair: the same fall, the one house changed.
- More allowance sends on that seed, all row 1, 348 to 433 off, tan 0.43 to 0.63 (23° to 32°), at run ticks 385, 1,604, 2,567, 3,191, 9,874 and 11,354. The runs diverge after tick 105, so only the first is a clean pair.

## Limits

- One scripted pad. Pack landing is World's switch set in memory, as Orb's build will have it.
- No new art. The look is Rendering's roof send, landed behind World's switch (c7d8ecec6); this park changes which houses a roof send may take.
