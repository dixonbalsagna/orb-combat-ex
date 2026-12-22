# The trench a skidding body leaves

World and Environment, 21 December 2026. `sim/world/trench.gd`, `data/biomes/trench.json` (**off**), check `trench_check`. Numbers from Game Design (`docs/design/ground-that-breaks.md` section 1.9). It moves hashes when on, so it is for after Orb's copy.

## Why slides never looked right

Every skid cut the same trench whatever the blow: 64 units wide, narrower than a body (75), and narrower than the ground's mesh. A skid across an older crater cut nothing at all (QA's TR-7 and TR-8).

## What the switch does

| | Off (today) | On |
| :--- | :--- | :--- |
| Width | 64 units | by the force the body landed with: 3.1, 3.7, 4.6, 5.9 body heights at forces 5.9, 12, 23, 45 on soil |
| Depth | by speed, at its limit of 2 body heights from the second form | 0.8, 1.2, 1.6, 2.2 at the same forces; at most 4.5 |
| Along it | one width | a scoop twice as wide where the body touched; narrows to two thirds and halves its depth as it slows |
| A low hop | `stayDown`: a skid whose hop would never rise higher above the ground than the trench is deep there stays down, and the trench runs through; a higher one still leaves the ground |
| Ground | one size | rock narrower, sand wider and half as deep, ice scarcely cut, streets narrower and shallower |
| Across an old crater | nothing | cuts down from the crater's floor. A newer crater takes the grooves under it with it, fading out to its edge |
| Where it stops | a lip on the strip, left behind when the line turns (TR-10) | a heap record on the planet, half as high as the trench is deep where the body touched (on sand, ash, shingle, rubble and snow, as high as on soil) |
| Feet pushed back | a trench as deep as the fighter | a scuff: 0.02, 0.05, 0.1, 0.2 body heights by form on soil, twice on sand, snow and mud, none on rock, ice or paving (the cracks stay) |

**No side reaches 45°** (`maxSide` 0.95). A skid stops dead at ground steeper than 45° over one step, so a trench deeper than its table width allows is made wider, not shallower, and the heap starts at the stopped body, where the trench's end ramp ends. On soil that takes the two hardest landings from 4.6 and 5.9 body heights wide to 5.1 and 7.1; bare rock loses its narrower trench there. **The condition:** until `contact.gd` reads that slope over two body heights (`docs/world/pending/wall-span/`), no ground ships a steep edge or a ledge, and this stays on. After it, `maxSide` can be 0.

Force is (landing speed ÷ 900)², as Combat reads it. It needs no new number in any record: each piece of trench already stores its width and depth.

## It opens behind the body (revision of 21 December, not run)

Combat's first check found two faults, and the first `trench_check` two failing rows.

| Fault | Cause, from reading | Now |
| :--- | :--- | :--- |
| The body rode down into its own trench: all 12 skids changed way, one lasting 119 steps instead of 38 | A piece's ends are round and reach half its width past them; at one column that hardly showed | Each piece ends its own half width behind the body, never before the touch |
| A bowl over a skid's own trench was cut short or refused; a newer crater over a trench stood 17 off in its middle | A dig reads the ground for how deep the spot already is, and counted the trench it is about to take away | With the trench on, a dig is measured without the grooves |
| A fought match showed no trench wider than a column | Not known. The 12 records were probably crater furrows, which are always one column; the row couldn't tell them from skids | The row counts only records made while a body skids, over three matches, and prints what it saw. Thrown bodies are checked beside it |

The last row may still fail: then real play skids on its feet or too lightly, and the sizes are the question.

## What it does not do

- **One record for the whole trench** (two ends, forces, kind of touch) is Simulation's record design; this still lays the short pieces.
- **The pictures:** slabs thrown forward, the fan past the heap, two separate lines under feet (one narrow scuff here), and drawing a trench the same at every distance (Rendering, TR-7).
- **Rubble:** the groove still cuts into a fallen house's heap (TR-9).
- **The strip-only slide** (`sim/world/slide.gd`, used with ground contact off) is unchanged.
