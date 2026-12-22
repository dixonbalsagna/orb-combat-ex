# stay-down

Goes on top of `trench-nose` (and what it goes on). Behind the trench's switch, which stays off.

## What it changes

When a skidding body would leave the ground, `WorldContact` now walks the hop ahead first, as the flight would go. If it would never get higher above the ground than the trench is deep there, the body stays down and the trench runs through (Game Design, rulings section 8). A higher hop leaves the ground as before.

- `contact.gd`: `_staysDown`, one test at the leave point; `Body.E` carries the landing force (from `Fighter.slideE`, so no new sim state and nothing new in a replay).
- `trench.json`: `stayDown`, true (in the schema).
- `trench_check`: three staged rows at tier 3. A plain 6 degree slope down holds him; a crest 40 units high is cut through (102 units off its top, against a gap without `stayDown`); a ramp of 12 degrees up and down still launches him. The rows about what grooves do to the body run with `stayDown` off, since it is meant to change the body's way.

Not built (Game Design: after the milestone): the extra braking while it cuts a crest, the thrown pieces, and the softer drag on a ramp's hop.

## Measured, Combat's throws, toward and down, tiers 1 to 4 (2026-12-22)

- 15 of 16 are never off the ground. Before, 6 hopped. The one left: down, tier 4, 3 ticks.
- Throws that hopped now slide further, having lost nothing in the air. Down: tier 3, 26 to 35 body heights; tier 4, 36 to 48 and 38 to 58. Toward, tier 4: 39 to 64.
- Down, by tier, both spots: 12 and 14, 20 and 22, 30 and 35, 48 and 58 body heights (Game Design's level lengths: 14, 22, 35, 55).

Because the slide is longer until the extra braking is built, a skid may now reach further than the camera and the chase were tried at.
