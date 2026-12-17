# Park: the charge reader counts two cases apart (QA, 17 December)

EP's two reader notes after the c66d2c3ab gate read:
- **A full B charge that reaches its own limit** (`grabCharge` maxTicks) and goes by itself with the button still down (feed `<name> LETS GO FULL`) is by design, not a spend: counted as "a full charge that went by itself at its limit".
- **A slipped snap** (rulings section 7, "A snap he slipped"): a lunge whose planned exchange is the rival's DODGE exchange (feed line sub starting `DODGE`: DODGE & READ, DODGE & COUNTER, DODGE — CLEAN) is counted as "a snap he slipped with a dodge", expected and not 0. Any other lunge stays spent, a miss of section 7.

Neither is in `spent` or `spentKinds` any more; both are printed apart on the spent-holds line of the table.

Files: `qa/godot/charge_players.gd` (`_marks`, `_tally`, the per-match counters `selfFull`, `slipped`) and `qa/charge-read.js` (sums them; table line). `charge-reader-apart.patch` is the diff against HEAD `bfe74ff1a`; **the two files are already changed in the working tree** (the read in `docs/qa/runs/bfe74ff1/stick-read/` ran with them), so the EP stages those two files, or applies the patch to a clean checkout (`git apply --check` passes there). `node qa/charge-read.js --self-test` passes (13 checks). Patch has 0 CR.

Check run: the read in `docs/qa/runs/bfe74ff1/stick-read/` (60 matches, walk-in stick): 11 snaps he slipped, 1 full charge by itself, 9 spent holds left. A re-count of the c66d2c3ab arms with the new reader was not done.
