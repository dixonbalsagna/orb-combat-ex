# landmarks-coast: the coast kind

World & Environment, 2026-12-17. The EP's brief, from Game Design's [rulings-2026-12-15 §6.3](../../../design/rulings-2026-12-15.md): a kind after the cities, towns and peaks; land and sea both in the lens, never open sea, one point to a headland or a stretch of shore. Behind no switch: nothing reads it until a caller adds it.

| Patch | Files | sha1 |
| :--- | :--- | :--- |
| [landmarks-coast.patch](landmarks-coast.patch) | World's: `sim/world/landmarks.gd`, `data/biomes/landmarks.json`, the new `sim/world/tools/landmarks_coast_check.gd` (and its .uid), `docs/world/runs/landmarks-coast/` (two csv files). **Tools' grant:** `tools/schemas/biomes-landmarks.schema.json`, `tools/world-checks.json` | c6f68da2eb538ee78f4b502986609f265326a45f |

Applies with `git -c core.autocrlf=false -c core.eol=lf apply` (checked with `--check`; 0 CRLF). `inView` and the landed `sees` answer exactly as before.

## What it adds

- **`WorldLandmarks.coasts(P)`:** the planet's coasts, placed once for a world from the field's bake nodes, as the peaks are. A shore point is where the ground crosses sea level between a land node (at or over 0) and a sea node (20 or more under it). A node with land and sea both round it ranks first (a headland), then the straight stretches; **a one-node speck of land or a lagoon's rim does not**. No two are nearer than `coasts.apart` (2,500 units); at most `coasts.max` (32). On the small planet (generator 3) it fills all 32.
- **`coastsInView(S, eye, eyeAlt)`:** the coasts in range of an eye, in inView's format (kind "coast", top 0 or `coasts.rise`, count 0, rad, seenTo), plus `own`: the arc before the point where the picture test doesn't ask the ground (the shore is at the ground's level).
- **`inSight(S, M, N, eyeAlt, withCoasts = false)`:** with `true`, the coasts the picture shows come last, after the cities, towns and peaks, each with its elevation. Without it the list is as landed.
- **Ids:** a coast's id is a planet's place count plus `peaks.max` (32) plus its index, so its bit in the shown list is the same for the whole match and no place or peak shares it.
- **Data:** `landmarks.json` `coasts` (seaBelow, apart, max, footprint, rise). The ground is the bake's, without a fight's marks, as for `sees`.

## The finding: with the lens as it is, a coast almost never shows

I asked the same picture rule of the 221 views of Encounter's view read ([views.csv](../../../director/runs/c66d2c3a/view-read/views.csv); [coast-views.csv](../../runs/landmarks-coast/coast-views.csv) has every entry's verdict).

| | Views with a coast in the lens | Views where one shows |
| :--- | ---: | ---: |
| As shipped (the shore at its own height) | 50 (23%) | **1 (0.5%)** |
| The shore aimed 60 or 150 units up | 50 | 4 (2%) |
| 150 up, and the frame's edge two degrees looser | 50 | 8 (4%) |

Rendering found sea in the picture in 32 of 128 views (25%), so **the coasts are put where the sea is: a coast sits in the lens in 23% of views.** But the picture shows few of them:

- **A point of the shore is at sea level, and sea level is at or under the frame's bottom edge.** At a lens height of 900 units the horizon dips 21 degrees below level; the frame ends at -21. Every point of sea is lower than the horizon, so none is in the frame. A lens under about 800 units puts a thin band of sea at the bottom edge.
- **The coastal ground hides the rest.** In most of the views where the shore is in the frame, a hill on the line from the lens stands over the shore point. (The same ground test passes Rendering's 51 landmarks with no false shows.)
- **The sea Rendering saw is mostly that thin band** (and the nearer water), not a shore the swing could turn the world to.

So a coast kind as ruled is cheap and correct, and it will make **very few of a rest's swings land on a coast** (about one view in 200). If Game Design wants it to matter, one of three things must change, and none is World's alone: the lens (the camera sits lower when the pair is low), the rule (a coast counts when it is in the lens and the sea is near it, not when the picture shows its shore point) or the claim (sea fills the picture only as a band). Rendering can settle which: [coasts.csv](../../runs/landmarks-coast/coasts.csv) is the 32 points of this planet, and [coast-views.csv](../../runs/landmarks-coast/coast-views.csv) is the 52 in-lens entries with what my rule says. **The truth for coasts isn't in Rendering's read** (it has sea in 32 pictures, not shore points); my rule was fitted on towns and peaks.

## Proof

[results.txt](results.txt).

- **The check** (`landmarks_coast_check`, 11 s): 0 failed. Rows: 8 to 32 coasts, unit vectors, spaced, the same twice; each a shore (land and sea within 700 units, none in open sea: 32 of 32); the ids; `coastsInView`'s fields; `inSight` asks for coasts only when told to and the picture rule bites (4 of 52 in range of these views are shown); pure; the hand-made world has none.
- **Its negative control** (ground test and frame's edge out) fails the "picture rule bites" row (52 of 52 shown). **Two faults in the data:** coasts spaced 0 (the picture rule row fails), a sea 100,000 under (three rows fail).
- `landmarks_check` and `landmarks_sight_check` pass; `world-checks --verify`, `validate.js` and the horde lint are clean; parity: see results.

## Needs

- **Tools:** the grant for the schema (a required `coasts` object) and the check's line.
- **Encounter, when it adds the kind:** call `inSight(..., true)`; give the shown list room for a coast's id (a planet's places plus 32 peaks plus 32 coasts); coasts come last in the order.
- **Game Design:** whether to leave it, given about 1 view in 200.
- **Rendering:** the coasts' truth in the stills, if the kind is to be used.
