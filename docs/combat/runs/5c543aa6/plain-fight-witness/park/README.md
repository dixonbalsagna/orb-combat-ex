# plain-fight-witness: Witness's guard fill, its rows, and the pillar 5 notes

Combat, 2026-12-18, on the EP's brief (pillar 5 leaves the fight: ADR 0014's amendment; Game Design's `docs/design/rulings-2026-12-18.md` sections 1, 6 and 6.1). The switch is Encounter's `plain_fight` (`DirPlainFight.on()`). Simulation writes the fill in `sim/core/forms.gd` under its own grant. **The park lands as one set with those two, through the EP's gate. Nothing here changes a fight with the switch off.**

## The number: `guardFill` 0.002 (Game Design §6.1)

With `plain_fight` on, each hit the Protagonist guards adds 0.002 × the damage it would have done unguarded to Witness, and a guard break takes it back. Game Design set the number on Trial's own scale (§6.1). QA's line: Witness takes 35 to 65% of branch picks at Medium and Hard, and halving or doubling the rate moves the share by under 10 points.

**Live probe, Simulation's fill rule exactly, computer against computer, 60 duels a level:**

| Rate | Medium | Hard | Against 0.002 |
| :--- | ---: | ---: | :--- |
| 0.001 (half) | 47.5% (57 of 120) | 44.2% (53 of 120) | −4.2, −4.1 |
| **0.002** | **51.7%** (62 of 120) | **48.3%** (58 of 120) | **inside 35 to 65** |
| 0.004 (double) | 54.2% (65 of 120) | 53.3% (64 of 120) | +2.5, +5.0 |

The ±95% spread is about 9 points a cell. **Both of QA's lines hold.**

- **The two fills are on one scale here.** At the first pick Witness's median fill is 1.36 at 0.002, against Trial's 0.33. Both are small because the computer takes a form almost as soon as it's ready.
- **Guard breaks rarely matter:** 0.85 a match, in 66 of 120 matches. He guards about 1,200 points of unguarded damage a match, net.
- **Today, for reference** (before the switch, on 8578ea515): Witness took 20.4% of picks, from wrecks near him. Game Design ruled (§6.1) that this was never the aim.

### How it was measured (`probe/`)

- **The tree:** a scratch copy of main 74cd8da56 in Orb's full state (`tools/orb-state.mjs`), with forms on and the horde off (forms don't step in the Pile-On). Seeds 1 to 60 a level; even seeds put him in slot 0, odd seeds in slot 1. A match ends at its KO or once both branch steps are behind him (two picks a match). Three jobs at below-normal priority, through `tools/godot-run.sh`, after the EP's quiet window.
- **The fill is Simulation's rule, through a stand-in** (`probe/stub_damage.py`, scratch only):
  - every `SimDamage.hit` in the guard family (the stance `hit()` reads is the guard, and the hit doesn't ignore the stance) fills rate × `dmg × m` at once;
  - at the tick's end, each `guard_break` cue whose actor is him (from `brawl.gd`'s blocked heavy and `zip.gd`'s blocked zip heavy) takes back, once, the fill of his last guarded hit before it, floored at 0;
  - a reversed heavy sends no cue and keeps its fill.
  The stub only logs hits and cues in order, and `witness_probe.gd` settles the log, so nothing the sim reads changes. The probe also keeps his care at 0 in a Witness form. **Nothing else of the switch is modelled, so QA's read with the real switch is the test.**
- **`records.jsonl`:** the 360 matches above. `analyse.py` reads it.
- **Two faults in earlier rounds, both corrected:**
  - the first batch didn't drain the sim's per-tick events as a host does, which inflated Trial's fill;
  - the first stand-in counted a brawl's blocked heavy that breaks the guard (Simulation's catch).
  `records-first-stub.jsonl` is that earlier round, kept for the record. Its figures (0.00003 at 22.5%, the cliff) led Game Design to §6.1 and are superseded.

## The data, with the switch off unchanged

| Patch | File | Owner | sha1 | sha256 starts |
| :--- | :--- | :--- | :--- | :--- |
| `grant-narrative-forms.patch` | `data/fighters/PROTAGONIST/forms.json`: `branches.witness.guardFill` 0.002 and `_guardFill` ("…on Trial's scale, rulings-2026-12-18 §6.1"); `_branches` and `witness._perMass` in Game Design's words | Narrative (the EP's grant) | `7a96a13e6029e54745c4d0712bf396448395804b` | `9f31f0a3c22d` |
| `grant-tools-schema.patch` | `tools/schemas/fighters-forms.schema.json`: `guardFill` in `branches.witness` (0 to 100, required like every key there). **Lands with the data.** The closed schema refuses it otherwise | Tools | `e343b74be467bc639f688b358627d55c03b093df` | `b862ab35fbd6` |
| `sigvariants-notes.patch` | `data/combat/sigvariants.json`: the village row's "every person killed" note (stale since RL-257) and the two personality notes, reworded to pillar 5. Words only; `byPersonality.enabled` stays `false` | Combat | `60f7d40e3b7161108220dab60f6952589a7d177b` | `a1efbc95d3b1` |
| `grant-encounter-checks-row.patch` | `docs/director/tools/director-checks.json`: the row for `witness_rows_check` (`keep`, CI by the runner) | Encounter | `18c87000b063e8c97e9c9bf75912a8cc6cbfb09b` | `86f59894b99c` |

All four apply to HEAD b61bddc91.

- **`care` stays as it is in the data.** Both fighters' `stats.care` is already 0. Witness's `care` 0.5 stays, because Game Design's words read it only with `plain_fight` off, and `parity.gd`'s branch row pins it. With the switch on, Simulation's `forms.gd` doesn't add it; the rows check tests that.
- **`byPersonality`** is already off. The notes now say nothing reads it with the switch on.
- **The finisher note "feeds on collateral"** is on the line `rival-finisher-words` (31876017) rewrites, and that park lands with plain_fight's new goldens.
- **The combat parity profile** (`templates.json`, `finishers.json`) isn't touched, so `loader_check`'s frozen copy needs nothing.

## The rows: `witness_rows_check.gd`

Game Design's three rows, plus care, for `sim/director/tools/witness_rows_check.gd` (Encounter's runner; the row above). It reads only what any fill must show (`SimDamage.hit`, the Witness fill, `SimForms.wrecked`), and it lands after the switch and the fill.

- **With the switch on:**
  - a guarded heavy fills more than a guarded light, in proportion to the unguarded damage;
  - a template's guard break (a hit that ignores the stance) fills nothing;
  - an unguarded blow fills nothing;
  - a building near him fills nothing, whether his rival or he brings it down;
  - his care is 0 in a Witness form.
- **With the switch off, as today:**
  - guarded blows fill nothing;
  - a building near him fills by perMass, and one he brings down costs ownMass;
  - his care is 0.5 in a Witness form.
- **A brawl's blocked heavy is Simulation's to cover.** Its fill is taken back at the tick's end by the `guard_break` cue. This check stages template hits, not a brawl.
- **Tried on a scratch tree with stand-ins for the switch and the fill** (`probe/stub_switch.py`, never for landing):
  - 13 of 13 pass, in 22 s;
  - with `guardFill` 0 the first two rows fail, so the check can fail;
  - setting a building's `x` doesn't move it, so the check moves him beside it.

## Checked

| Check | Result |
| :--- | :--- |
| The CI data job, all 39 node steps, on a clone of main with the three data patches | **0 failed** (validate 0 errors; self-test passed) |
| Without the schema patch | `guardFill` is refused, so they land together |
| `check-scripts-table --check` with the check tracked at its path | needs the row: 1 unreviewed without it, 0 with it (337 in CI) |
| `lint-city-ai`, `lint-horde-default`, `lint-determinism` with the check at its path | ok |
| `parity.gd` (golden) on the clone with the data, switch off | **passed:** all 9 matches identical at every per-tick digest and checkpoint, with its forms rows (Witness's care 0.5 among them). Golden-neutral with the switch off |
| Content screen | 0 failing hits |

The data job and the golden ran with the earlier `guardFill` value. The value isn't read with the switch off, and the schema allows 0 to 100, so 0.002 changes neither.
