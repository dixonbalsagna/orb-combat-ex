# Park: Tools' part of Camera's pile-on-calm (2026-12-11)

Lands in the same commit as `docs/camera/pending/pile-on-calm/`. Built on 68853effa.

## What to apply

| Patch | From | |
| :--- | :--- | :--- |
| `pile-on-calm.patch` | Camera's folder | |
| `grant-tools-schema.patch` | Camera's folder | agreed as it is |
| `grant-netcode-trial.patch` | Camera's folder | Netcode's |
| `trial-row.patch` | **here** | replaces Camera's `grant-tools-trial-row.patch`; only the plain-words line differs |
| `ci-pile-calm-check.patch` | **here** | new: without it CI fails |

**The line.** "Calm Pile-On camera (one player): the picture holds you and the enemy you're fighting, and stays still while you both stay near the middle." The EP's wording ended "and stays still unless you move". That is not quite true: the picture also moves when that enemy leaves the middle while you stand, so Orb could read a working camera as broken.

**The CI line.** `pile_calm_check.gd` is a new check script that nothing runs, so `node tools/check-scripts-table.mjs --check` fails once it is committed (55 unreviewed, 54 allowed). The step goes at the end of the camera job, `godot-parity-d`. It took 77 s here; that job took 16 minutes of its 30 on the last green run.

## Checked (scratch copy of 68853effa with the five patches)

- Data validator 0 errors, its self-test 10547 of 10547.
- Trial switches: 17 rows fit and Netcode's setup knows each. Desktop build self-test 53 (with Camera's version of the row).
- Check script table: passes with the CI step (273 in CI, 54 unreviewed), fails without it.
- `pile_calm_check` through the gate: 31 checks passed, no script errors.
- The held rooftop row (`docs/tools/pending/roof-send-row/`) still applies on top.
- Not run: the other camera checks, parity, a build, and CI itself.
