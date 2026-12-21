# brunt-meet-grant (World, 2026-12-20): steps 1 and 2 of the brunt's grant for the projectile meeting

Game Design's `rulings-2026-12-19.md` section 2 (a sent body is a projectile) and Simulation's interface `docs/architecture/projectile-meet.md`. This is the part of World's grant that needs nothing from `SimMeet`; **B2 lifted (step 3) waits for Simulation's park**. Off or on, a match that does not call these plays the same to the bit.

    git -c core.autocrlf=false apply docs/world/pending/brunt-meet-grant/brunt-meet-grant.patch

Applies on main c875b33df (re-cut after the ratchet). 0 CR. No grant needed: World's files only (`sim/world/brunt.gd`, `crater.gd`, the schema, `data/biomes/brunt.json`, checks).

## What it adds (`sim/world/brunt.gd`)

| Call | What |
| :--- | :--- |
| `strength(S, b, y)` | The mass a body has to beat at height y: a house 1, a low tower 5, a tall tower 15, less the building's marks, the upper floors' share and the crown's floor. Cut out of `_outcomePower`, which now calls the same helper, so the ladder and the strength cannot drift apart. 0 where the floors there are gone. Pure. |
| `strengthClass(b)` | 0 a house, 1 a low tower, 2 a tall tower or skyscraper. |
| `lodgeSecs(tier = 1, special = false)` | An embed's hold in seconds: the lodge's, by tier (0.5 to 0.9), so a higher tier holds a body longer. |
| `take(S, f, b, y, outcome, lost)` | The building takes `lost` (the energy unit of `strength`): **through** takes its strength (a house collapses; a tower is punched at the covered floors and pancakes or wears out as today); **embed** is the held hit (a crack or dent, heldMul, the occupants' share held to heldDeathShare); **bounce** and **glance** dent in proportion to the loss; **stop** (0) does nothing. Every impact that takes energy adds a mark (at most `repeatMarks` count). Splash, occupants and debris as the brunt's own hit. **It moves no body, hurts none, sends no `building_hit` or `lodge`.** A building gone through goes on `f.splashed`. |
| `holdBody(S, f, seconds)` | The embed's hold: stunned, depth held at the face (`wallZ`), **always body-only**, whatever `lodgeHold` says, so the meeting needs no data row for `lodgeHold`, `wallStop` or `wallDepthHold`. |

`hit()` and `through()`'s building half is now one function (`_applyHit`), so `take` and the brunt's own hit cannot disagree. The legacy `buildingHitB2` event stays on the meet-off path.

## The split: `repeatCraters` (`crater.gd`, schema, data)

`repeatMarks` did two jobs: the building's memory and the old crater repeat on the strip world (gen 1 and 2). The crater repeat is now `repeatCraters` (0, off), so Orb's `repeatMarks` 2 is the building's memory only (Game Design's "never the old crater repeat"). Shipped data is unchanged (both 0).

**Orb's state is a trial row (Tools', through the EP): `repeatMarks` 2 beside `meet.enabled`, not a flip on main**, because 2 on main would move meet-off hashes (marks are counted).

## Checked (a scratch copy of dc6644ca with the patch)

- `strength_take_check` (new, in `tools/world-checks.json`): 0 failed. Rows: strength is the mass less marks (house, low, tall); `strength` is the number the ladder goes through at (90 probes on, off the upper-floor share); take through house and tower (floors as the ladder's own hit does on a twin), embed clears nothing, bounce damage is proportional, marks, no body moved, no `building_hit`; `holdBody` under `lodgeHold` world and body. Negative control: 3 rows fail.
- With the data as shipped: `brunt`, `wall`, `through`, `interior`, `memory_model`, `upper_floor`, `repeat`, `switchon`, `collateral`, `wall_hold` checks, 0 failed; **`parity.gd`: golden check passed** (the golden does not move).
- With `repeatMarks` 2 in the data (what the trial row sets): `repeat`, `strength_take`, `memory_model`, `brunt`, `through`, `collateral`, `wall_hold`, 0 failed. The pins that held `repeatMarks` at 0 (`repeat_check`, `wall_hold_check`) now take 0 or 2.
- CI's data job: all node steps ok on a copy of c875b33df with the patch (the content screen ok too). **The two-fighter ratchet: 364 against the baseline's 365** (the first cut added a `SimRoster.opp`: 366). The brunt's four `launchBy else SimRoster.opp` lines are now one helper, `_sender(S, f)`, so the count goes down by two; run `--write` after the landing.

## Measured, to know

A low tower hit again and again by embeds of 0.7 of its strength: **gone after 19 hits.** Marks cut its strength to 0.26 after two, but each held hit's damage is small, so repeats fell a tower slowly. The tuning (`heldMul`, a running `taken` number) is Game Design's and QA's read, not decided here.

## Not here (waits for Simulation's projectiles park)

Step 3, B2 lifted: with meet on, the launched flight sweeps any building on its move and calls `SimMeet.meet`. Step 4, the fall rule for a holed skyscraper, measured at each tier against `power-scale.md`'s row before any tuning.
