# Parked: the swinging ring's check, repaired, renamed and on its way into CI

Encounter, 2026-12-12, on `8e1433514`. A check script and docs, all mine. No game code changes, so nothing a player sees changes and the golden can't move.

    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/ring-check/ring-check.patch
    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/ring-check/grant-tools-table.patch

**The second is Tools' grant, and CI needs it in the same commit.** With the check run by my runner, one fewer script is unreviewed, and `check-scripts-table.mjs --check` fails until the ratchet says 16. If the table has moved by then: set `unreviewedMax` to the number the tool names, then `node tools/check-scripts-table.mjs --write`.

## No game fault

| | Main's data | Orb's full state | Orb's state, Pile-On off |
| :--- | :--- | :--- | :--- |
| As it was (`swing_check`) | all pass | 2 red | all pass |
| Now (`ring_check`) | all pass | all pass | |

The 2 red rows were stale: "swings ran (0)", because it named no mode and played a Pile-On. The ring not tilting there is by design at Orb's switches, as Performance showed (`ffd3ed8ab`).

## What changed

- **Renamed** from `swing_check.gd` to `ring_check.gd`, so it can't be taken for `net/tools/swing_check.gd` again. Same uid. Its last line is now `RING: n check(s) failed`.
- **Every setup names its mode.**
- **Both rings.** The whole fights run with the landmark swing off, as main plays the ring, and on, as Orb's builds do. So each CI job tests both.
- **A new row:** no swing is asked under that ring's least, 2 degrees on main and 20 in Orb's builds. The least asked was 2.4 and 21.6.
- **A row that couldn't fail now can.** It checked the turn's angle with the same function that made the turn. With every turn 8 degrees out it still passed. It now works the angle out for itself, and 8 rows notice.
- `director-checks.json` has it as `keep`, so the CI steps that are already there run it. It takes about 90 to 105 s here.
- The README and the November answers say what really happened to `swing_check`.

The numbers and the three faults put back are in [runs.md](../../runs/8e143351/ring-check/runs.md).

## Other checks that share a name

I looked once over every check and test script in the live folders. There are six more pairs:

| Name | One | The other |
| :--- | :--- | :--- |
| **`coop_check`** | `audio/tools`: in CI | **`sim/core/tools` (Simulation's): runs nowhere** |
| `host_check` | `audio/tools`: in CI | `sim/world/tools`: in CI |
| `props_check` | `render/tools`: in CI | `sim/world/tools`: in CI |
| `after_check`, `ground_check`, `lane_check` | `render/tools`: in the landing gate | `sim/world/tools`: in CI |

- `coop_check` is the only other one where a copy runs nowhere. Tools' table already says so (unreviewed). It tests two against two, and Simulation had it passing today in both states (`docs/sim/runs/d29f797f2/cross-shot/`).
- Tools' table takes a script as "in the landing gate" when the gate names its **file name**, with no folder. A pair could hide there the way this one hid from me. None does today: I checked each pair against the gate scripts by hand.

**One mention left alone, as it isn't mine:** `docs/architecture/two-v-two-lines.md` names `swing_check` among the gates for a 2v2 line. It means this one.
