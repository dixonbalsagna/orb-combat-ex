# rival-finisher-words: the Rival's finisher, re-cut to today's rules

Combat, 2026-12-01, on the EP's word. A **words and cue-id** change to Combat's `data/combat/finishers.json` (the `rival` finisher and the cue vocabulary). No tick, damage, launch or contest number moves.

**Apply:** `git -c core.autocrlf=false -c core.eol=lf apply docs/combat/pending/rival-finisher-words/rival-finisher-words.patch`. Re-cut 2026-12-21: it applies to HEAD b47d5bd9f. The 1 December cut stopped applying on 13 December (4f61c3eb5 added the brink's `person` line beside its first hunk). The changed lines are the same, and no number changes. sha1 starts `392a17d5`. `narrative-vorr-row.patch` still applies as it was.

**Second patch, `narrative-vorr-row.patch`** (the EP's grant on Narrative's `docs/narrative/finishers.md`, 2026-12-01): the `vorr` row (the Rival's finisher, The Display) matches this re-cut. He seizes an arm, lands a blow to the body, slams the foe down and drives a heavy blow into the body. Then he lets go, steps back and squares up while the foe rises free, and the last blow sends the foe the long way. Nothing turns toward a town. No throat, headbutt or settlement is left in the table. The name stays (it's on Narrative's naming list), and the barks are Orb's voice work, untouched. sha1 `dbf6d2eb2d7c2eef5aee62b4dd56c468115ceb4b`, sha256 starts `850810446867`. It applies to HEAD 332a0694, where the data patch also still applies. Both land together in window 5.

## What changes

| Where | Before | After |
| :--- | :--- | :--- |
| Cue at tick 24 | `grab_throat`: "a brutal one-handed seize" | **`seize_arm`**: a hard one-handed seize of the upper arm (arms, torso or body; never the throat, face or hair) |
| Cue at tick 138 | `lift_and_display`: the winner hoists the loser and turns toward the nearest settlement | **`stand_back`**: the winner lets go and steps back. The loser rises, staggered and free. The winner squares up and waits (Pride's pause), with the same bark. Nothing turns toward a town or a crowd |
| Camera hint at tick 138 | `wide_settlement` | **`wide_pair`**: frames the two fighters, chosen by nothing in the town |
| `character` | "care -0.8, feeds on collateral … seizes by the throat, headbutts … hoists them toward the nearest settlement … the villain's personality term seeks population" | Seizes an arm, a blow to the body, slams him down and drives a heavy blow into his body as he lies there. Then he lets go, lets him rise free, and squares up. The last blow goes the long way, picked from terrain and standing buildings only; nothing reads people or turns toward a town |
| `bends.noSettlementInReach` | "'lift_and_display' turns toward the largest structure instead" (documented, never active) | **Removed**, since there's no settlement turn left |
| The contest's timing note | "(final_windup, ascend_charge, lift_and_display)" | "(… stand_back)" |

**The rules it follows:** holds take arms, torso or body, never the throat, face or hair. Nothing aims at a town or a crowd, and the computer reads terrain and standing buildings only, never people (RL-213 to RL-217, RL-231). No taunt is staged over a held fighter: the pause now comes after he lets go, so the last blow lands on a free fighter. The blow on the ground is to the body (RL-134).

## For Rendering, Animation and Camera (the EP routes it)

- **Cue ids renamed:** `grab_throat` → `seize_arm`, and `lift_and_display` → `stand_back`. The camera hint `wide_settlement` → `wide_pair`.
- **Nobody reads the old ids today.** `git grep` finds them only in `data/combat/finishers.json` and the frozen test copy below: no cue map, no animation, no camera rig. Mapping the new ids is new work for whoever wants a look for them, not a fix.
- **The frozen test copy** `sim/director/test/combat-parity/finishers.json` (Encounter's, for `loader_check`) keeps the old words. It's a fixture that runs only the parity profile, and it's never shown. Encounter can refresh it if the old words should leave the repo.

## Unchanged, on purpose

- **The last blow's launch** (`finalBlow`, `planner_long`, force 3000). It already reads no people: the planner's people term is `-care × livedNear` (`sim/director/launch.gd:292` and `:337`), and the Rival's `care` is 0.0 (`data/fighters/RIVAL/fighter.json`).
- **For Encounter, flagged:** that term is dormant, not gone. If any fighter's `care` goes below 0 again, the planner reads people near the landing point. RL-213 to RL-217 say the computer never does. It's Encounter's code to remove or guard.
- **The name "The Display"** is Narrative's placeholder (`docs/narrative/finishers.md`). It was named for the hoist that's now gone. Narrative may want a new one.

## Checked (scratch copy of HEAD de06fef5 with the patch)

| Check | Result |
| :--- | :--- |
| `node tools/validate.js` (schema and cue cross-references) | 0 errors, 2 warnings (Audio's two files with no schema, the same as HEAD) |
| JSON parses | yes |
| `git apply --check` on HEAD | clean |
| `parity.gd` (golden), unchanged HEAD | passed |
| `parity.gd` (golden), with the patch | **Fails in one place, on names only:** match seed 11. The gameplay hash folds a live exchange's beat arguments (`sim/core/hash.gd:145-149`), cue names included, and the light digest folds the cue events |
| The golden regenerated with the patch, against HEAD's | Only match seed 11 differs, and only its light digest and checkpoints 226 and 227, which fall inside the Rival's finisher. The view and camera slices are identical. So are checkpoints 228 to 231, the final state, and the match length (27758 ticks both). **Nothing plays differently** |

**The golden moves, by name only.** It needs regenerating in the landing commit. Simulation is already re-certifying window 4's golden (the protagonist-dmg park moves it anyway). The regenerated file isn't shipped here, because `sim/core/test/golden.json` is Simulation's.
