# Parked: window 9b's old-opening pins for hub_test and touch_glue_test (test-only, golden-neutral)

Controls, 2026-12-08, on the EP's brief (window 9b blocker). Records: `docs/controls/runs/0f61490d/w9b-input-pins/`.

## Verdict

**The input is fine. The shipped opening has changed what a first tap does.**

On 9b's default match (planet 7, touch-down 3; random planets are off, so every default match plays it) the second fighter stands 781 units higher than the first. The pair is 15.9 body heights apart, in the far band (the middle band ends at 12.5). On main it is 12.0, in the middle band.

| First press on the default match | 9b | main f27e3e6eb |
| :--- | :--- | :--- |
| X, Y or B tap | **no exchange and no approach: the far taunt** (45 ticks) | approach, then the exchange (16 to 20 ticks) |
| X held | flies in, exchange at tick 24 | approach, exchange at tick 16 |
| Y held | flies in, exchange at tick 44 | approach, exchange at tick 20 |

No press is refused or swallowed, from the first tick on, with or without the intro. The taunt is the far band's own rule (`bands.taunt`), already on main, and the held press still closes the gap. No 9b code causes it: main's code with only 9b's `data/biomes/planet.json` and `sizes.json` fails the same rows.

**The opening itself is a question for World and Game Design.** The pair always starts 900 units apart along the ground, which is 12.0 body heights, just inside the middle band. A height difference of more than about 260 units puts them in the far band. Nothing in the opening band limits it. Across 45 openings (5 planets, 3 touch-downs, 3 sizes) 11 are far on 9b and 12 on main, so this isn't new; 9b moved it onto the default match.

Against the computer, it usually moves first: after 80 ticks, 28 of 30 matches on 9b were already out of the far band.

## The change

| Patch | What | sha1 (of the file) | sha256 |
| :--- | :--- | :--- | :--- |
| `w9b-input-pins.patch` | `sim/input/test/hub_test.gd`, `touch_glue_test.gd` | acfc58fe76e566d62ca59d4f477120b78755d83a | 991fb7bb3690bbddf0baf108a030018fee30054bf72080905e70c578c891cffa |

- Both tests call `WorldPin.oldOpening()`, as Camera's and Encounter's 9b pins do. Their attack rows were written for a pair standing level.
- `hub_test` gains two rows that run **before** the pin, on the opening the data ships: a first X tap is answered (approach, exchange or taunt), and X held closes the gap into an exchange. So the pin doesn't hide a dead first press. With the press moved to an unbound key, both rows fail.
- No data and no shipped code changes, so the golden can't move.

## Results

| Run | hub_test | touch_glue_test |
| :--- | :--- | :--- |
| 9b as it is | 1 of 60 failed | 3 of 16 failed |
| main as it is | 60 passed | 16 passed |
| main's code with 9b's two world files | 1 of 60 failed | 3 of 16 failed |
| fresh 9b copy with the patch | 62 passed | 16 passed |
| main with the patch | 62 passed | 16 passed |

No run had a SCRIPT ERROR line. The determinism lint is ok.

**Landing.** `git -c core.autocrlf=false apply` on land-w9b (0f61490d1). It also applies on main f27e3e6eb. 0 CRLF.
