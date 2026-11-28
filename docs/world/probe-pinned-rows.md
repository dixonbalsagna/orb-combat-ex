# The six probe rows the old-rules pin clears: what covers them now (World, 2026-11-28)

`probe.gd` pins the arena and the pre-GW1a rules (`WorldPin.shipped()`). With only the arena pinned, six rows fail. This says, for each, whether something tests the same thing under today's rules.

**Method.** A scratch cut of the probe's water, chain and floor sections, run with the energy model on or off and the other old rules on or off; then the chain rows again with the director's own aim; then the bay's fill cause. Records: [runs/probe-pinned-rows](runs/probe-pinned-rows/). The flood sweep was run on one seed of three. None of the six depends on the contact rules.

| # | Probe row | Fails because of | Equal under today's rules | Verdict |
| :--- | :--- | :--- | :--- | :--- |
| 1 | A coastal bay fills toward the shore limit and never above the sea | new water with the model's bigger crater | `fill_check`: a trench by the sea fills to sea level | **Part gap.** One village bay fills from another body of water ("water", not "sea") and stands flat 30.99 above sea level; the row allows 28. No check holds the level of a fill from such a source |
| 2 | Every column that becomes wet has a wet neighbour and low enough ground (no inland flooding) | new water (model on or off) | `fill_check`: a desert hole far from water stays dry; a jungle hole above its table stays dry; a wetland hole seeps to its table | **Replaced by design** (water now comes from a source or the water table). **Gap:** nothing sweeps many craters over the whole planet for water with neither |
| 3 | The planned chain is the chain that happens | the probe's own aim | none runs it with the model on (`power_check`: at least 80% of aimed sends hit something) | **No fault found, but a coverage gap.** The probe computes the tier factor an old way. With the director's (`SimForms.launchMul`), 0 of 200 aimed sends differ from their plan |
| 4 | No building is hit outside the plan | the probe's own aim | none | **Same as 3:** 0 hits off the plan with the director's aim; no check holds it |
| 5 | No chain is longer than its tier's cap | the energy model | `power_world_check`: the cap is off, the energy is the budget; a base send through a house, not through a low tower; a maximum send through 4 tall towers | **Covered; the rule is gone by design** |
| 6 | A higher floor is weaker than a lower one | the energy model | none | **Gap.** With the model on, whether a send goes through is the whole building's mass against its energy. A high hit and a low one read the same (ratio 0.27, "dent", at speed 1800). Floors still have their strength gradient, but it no longer changes the result. `brunt_check` runs its tier rows with the model off and says so |

## What I'd do

| Gap | Whose call | Suggestion |
| :--- | :--- | :--- |
| 3, 4 | World | A row pair in `power_world_check` using the director's aim. Small |
| 6 | Game Design | Should upper floors still be weaker under the model? If yes, it is a rule change; if no, drop the idea and the probe row |
| 1 | World | Find the source body at that village and decide if 31 above the sea is wanted; then a row either way |
| 2 | World | A sweep under the new water: every wet column has a source or a table |
