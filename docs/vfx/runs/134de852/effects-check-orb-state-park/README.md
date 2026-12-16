# effects_check in Orb's state

VFX, 2026-12-15. Check only: no game code, data or look changes. Built on 134de852. Apply: `git apply docs/vfx/pending/effects-check-orb-state/apply.patch`.

## What was wrong

With `node tools/orb-state.mjs` run on the tree, `render/vfx/tools/effects_check.gd` gave 35 failed rows and 521 script errors. It is the check's setup, not a fault in Orb's copy.

| Cause | What it broke |
|---|---|
| A match that does not name `horde` is read as the switch, so the duel rows got a Pile-On | 34 rows (aura, speed lines, ground contact, intro, zip, trial beams, press and zip) and the second-fight sections |
| Some rows force a zip (`DirZip.start`), which a Pile-On never does: every attack press is asked of the Pile-On first (`DirHorde.takes`) | the errors in `brawl.gd` and `zip.gd` |
| One row read a ground field it never built; with no entrance craters it indexed crater 0 of none | 512 of the errors (`ground_field.gd:277`). The game builds the field before it reads it |
| Orb's build turns the look trial on | the 1 row that reads the switch as off |

## The fix

- The check pins the horde switch off in memory, so only a match that says `{"horde": true}` is a Pile-On. The Pile-On sections already say so.
- The crack-height row builds its ground field first.
- The look-trial row turns the switch off itself when the data has it on.

See docs/vfx/runs/134de852/effects-check-orb-state.txt.
