# The walk's climb limit

Game Design's ruling: `docs/design/rulings-2026-12-22.md` section 14. Code: `sim/core/walk.gd`. Data: `data/fight/walk.json`. Check: `sim/core/tools/walk_check.gd`. Off.

## The rule

A fighter on their feet never climbs more than 7.5 units a tick, or their own stride if that is longer. So ground of 45 degrees or less slows nobody, at any tier or stance. The sideways step of a tick is cut to the share that keeps the climb within the limit. Their velocity is kept, so a take-off, a dash or flat ground is at full speed at once. Nothing is stored.

It is read in one place, the free-flight step of `SimFighter.stepFighter`, before the step moves the fighter.

| Cut | Not cut |
| :--- | :--- |
| A walk or a run on foot, players and rivals | A dash |
| The pack going round a player on foot | The pack's step in to a blow |
| | The stick up past `liftAbove` |
| | More than `onFootWithin` over the ground (in the air) |
| | A lunge, a brawl's drift, a send, a skid, a take-off (they never reach this step) |

## Speeds it gives

At the plain walking speed (7.17 a tick): nothing changes at 45 degrees or less, about half speed on a slope of 2 (63 degrees), about a quarter on a slope of 4. A faster walker climbs at most their own stride, so on a slope of 2 they are at half their own speed.

**The dash is the fast way out** of a steep hole: it is not slowed on any slope. The stick up lifts off at once, as before, but plain flight is no faster than a walk.

`freeSlope` in the data is 1 (Game Design). At 0 the limit is 7.5 a tick for everybody, which slows a tier-4 walker (9.3 a tick) from a slope of 0.8 (39 degrees).

## What must hold

The check prints a line for each: the climb in a tick on slopes of 1 to 4; the walk the same on and off up to 45 degrees; out of the largest ordinary crater and the meteor's on foot at most 0.25 s longer; out of the hole three heavy blows on one spot leave at most 1 s longer; with the dash held the same on and off, at the rim within 1 s (the meteor's 2 s); with the stick up off the ground on the same tick. Blows that arrive, within 2 in 100, are measured with `--arrive`.

## The switch

`data/fight/walk.json` `enabled`, or the match setup's `"walk"`. Trial row `walk_climb`. On, the file is part of the replay's data stamp. Off, nothing is called and no stamp changes. Turning it on changes matches, so test recordings are made again.
