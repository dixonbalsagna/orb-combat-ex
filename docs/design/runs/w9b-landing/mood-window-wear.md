# The mood window's wear (Game Design park, 2026-12-06)

Ruling: `docs/design/rulings-2026-12-05.md`, "Length under the mood". Data only, and it moves the golden, so it rides the mood window (R1 + R2a + in-bed) through Simulation. It applies on main 05850176 (`git -c core.autocrlf=false apply --check --cached`, checked) and has 0 CRLF.

| Patch | File (owner) | Change | sha1 |
| :--- | :--- | :--- | :--- |
| `mood-wear.patch` | `data/fight/wounds.json` (Simulation) | `wearPerDamage` 260 → 250, with its history line | e52fe29f |

**The in-window read covers Medium and Hard, both arms. The pick:**
1. If Hard on passes 510 or Hard off passes 480: 255.
2. If Medium is still under 360 / 300 and, by QA's scale (length goes with 1 / wear), 245 keeps Hard inside both lines: 245.
3. Otherwise it comes back to Game Design with the read.

For 255 or 245, edit the two numbers in the patch's lines (the value and the head of the history line).
