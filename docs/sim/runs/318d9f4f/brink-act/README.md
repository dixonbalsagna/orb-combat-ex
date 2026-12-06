# The brink is an act beat: the raise only (Simulation; re-cut 2026-12-04 on main 318d9f4f, window 5 in)

> **Landed in window 6** (3673327c `brink-act.patch`, f080027f Tools' grant; window 6 merged at d493a7f1, golden 2d3a2e23). The park folder `docs/sim/pending/brink-act/` was deleted after landing; its proof records are kept here. The patches named below are in git history.

**Game Design's rulings:**
- `docs/design/rulings-2026-12-03.md`, "The Medium mood read";
- `docs/design/rulings-2026-12-04.md`, item 2.

**The rule:** entering the brink raises the act to its top (4), if it isn't there already. The brink is the climax, so it plays in act 4.

**The scope:**
- It goes into the next golden window (window 6) with its check and Tools' grant.
- **The raise only.** The lift (a rise to act 4's mood floor, then a `brinkEnter` impulse of 900) stays Game Design's pre-set and isn't here.
- **The row:** the brink plays in act 4, in every match with a brink, counted on its own tick.

**No golden is certified here** (the EP's word: window 6 may also take L4 275, and one certification comes then). The beat moves the golden by design. With `toTop` empty or left out, nothing changes.

## The change

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `brink-act.patch` | Simulation | `sim/core/mood.gd`, `sim/core/wounds.gd`, `data/fight/mood.json`, `sim/core/tools/brink_act_check.gd` (new) | ee9f8f82 |
| `grant-tools-brink-act.patch` | **Tools** (granted by the EP) | `tools/schemas/fight-mood.schema.json` (`actBeats.toTop`: an array of "brink"); `.github/workflows/ci.yml` (the check's line, through `tools/gate.mjs --verdict`, after the gravity well check) | f60dc000 |

Both apply on main 318d9f4f, and on today's main (nothing they touch has moved), with `git -c core.autocrlf=false apply`.

### What the patch does

- **`data/fight/mood.json` `actBeats.toTop`:** `["brink"]`, with a note naming both rulings and saying the lift isn't here.
- **`SimMood.onBrink(S, f)`:**
  - with `toTop` listing the brink, a principal's brink sets a once-a-match bit in `S.mood.onceMask` (already hashed), with the cause "brink";
  - from then on `act()` is the top, so act 4's aggression and its mood floor hold from the brink's tick;
  - the floor is a floor for the decay: it doesn't raise the mood;
  - the tick announces `act_change` kind "brink". An act already at 4 stays, and nothing is announced.
- **An empty `toTop` stays out of the mood's data hash.**
- **`SimWounds.updateStages`:** one line where a fighter enters the brink, beside `SimFx.brinkEnter`.

### What changed from the park of 2026-12-03

- Only words, nothing that runs.
- The check's row "lift" is now "raise".
- The comments, the data note and the schema's description say "the raise only" and cite item 2. "Lift" is now Game Design's word for the pre-set.

## Proof (`records/`)

The trees: main 318d9f4f, and the same with both patches. The runs went through the tree's own `godot-run.sh`, headless, below-normal priority, with a new data folder each.

| Run | Result |
| :--- | :--- |
| `brink_act_check` through `gate.mjs --verdict`, as CI runs it | **5 of 5, "BRINK ACT: 0 check(s) failed"**. Raise: act 1 to 4 on the next tick, announced "brink", aggression 1,300 (the rule 1,300). Matches: seeds 1 and 2 at Medium, first brink at 258.5 and 301.4 s in act 4 |
| the same check on main's code (the check alone added) | **fails 2 rows, as it should:** data (no `toTop`); raise (act 3, announced "coreBruised"). The off and top rows pass |
| `tools/validate.js` with the grant | 0 errors |
| the same data with main's schema | **1 error**: `actBeats` has no `toTop`. The grant is needed |
| the determinism lint, the two-fighter ratchet | ok; 365 against 365 |

### The brink row (QA's window 5 setup)

The setup:
- `qa/godot/records.gd`, Medium, computer against computer;
- `QA_PLANET` as `docs/qa/runs/4d920283/w5-mood/w5mood.sh` sets it;
- seeds 41 to 50, which hold QA's failing seed 48;
- scored by `qa/godot/bands.js`'s own `evaluate()`.

Records: `records/brink-row.txt`, with each match's acts and its first brink.

| Tree | `mood.brinkAct4` | Seed 48 |
| :--- | :--- | :--- |
| main 318d9f4f | **FAIL, 9 of 10** | the first brink at 177.0 s in act 3: act 2 at 118.7 s; the region break at 177.0 s gives 3; act 4 at 184.6 s, as QA read it |
| main + brink-act | **PASS, 10 of 10** | act 4 at 177.0 s, announced "brink" |

**Every match is the same length and its first brink comes at the same time in both trees.** The raise changes the act, and what reads it, from the brink on.

## For QA

- **Some announcements change name.** Where the first brink lands on the tick a region break would have raised the act to 4 (seeds 41, 42, 44 to 47 and 50 here), the `act_change` on that tick is now kind "brink", not "regionBreak". The act and its time are the same.
- **The row as `bands.js` counts it is the rule's:** the act at the first brink's tick, 0.05 s allowed.

## Records

- `records/p_check.txt`, `records/m_check.txt`: the check with the patch, and on main's code.
- `records/p_validate.txt`, `records/v_nogrant.txt`: validate with the grant, and the same data with main's schema.
- `records/m_rec.json`, `records/p_rec.json`, with their logs: QA's batch records, seeds 41 to 50.
- `records/brink-row.txt`: the row, by seed.
- `records/scripts/`: the lane runner and the row's summary.
