# Combat's values for meet.json (a sent body meets a building)

Combat, 2026-12-20. These are the values for Simulation's `data/fight/meet.json`, by the key names in `docs/architecture/projectile-meet.md`. They land right after Simulation's projectiles park. The why for each number is in `docs/combat/pending/ballistic-numbers/README.md`, which Game Design accepted into rulings 2026-12-19 §2.

| Key | Value |
| :--- | :--- |
| `glanceDeg` | 40 |
| `along` | 0.7 |
| `rebound` | `fighter` 0.4, `pack` 0.6 |
| `floor` | `fighter` 900, `pack` 60 (unboosted speed into the face, units a second) |
| `embedFrom` | 0.5 (Game Design, 3c312152b) |
| `embedLine` | 1,500 (Game Design, the same) |
| `hurt` | `embed` 2, `bounce` 1, `glance` 1, `throughPerStrength` 2 (HP), `stop` 0 |

**Not set here:** `enabled`, Simulation's switch.

**What the embed's two conditions change** (energy from half the strength, and 1,500 or more into the face):
- **Houses** never embed, as before.
- **Low towers** embed from 1,500 to 2,012, as before: half of 5 is 2.5, which is less than the 2.8 that 1,500 already needs.
- **Skyscrapers** now embed only from 2,465 (energy 7.5) to 3,486. A head-on hit between 1,500 and 2,465 bounces instead. A base charged B (1,992) bounces off a skyscraper at 797 for 24 HP, where it embedded before. Tiers 2 and 3 still embed (73 HP, and 30 + 72 through one).
- **Bounce hurt** now runs from 11 HP (the 900 floor) up to 30 (2,465). That's still under every embed (36 and up).
- **Two bounces in a row** are now possible for a fighter. A skyscraper bounce comes back at up to 986, over the 900 floor, so a second face can bounce it once more (at 394 or less). A third face always stops it. This replaces the ballistic note's "a fighter never bounces between two walls": now it bounces at most twice, and only when the first face is a tall tower's.

## Files

| File | What |
| :--- | :--- |
| `meet.combat.json` | The values, the untouched key and a why for each |
| `check_meet.py` | `python -I check_meet.py <tree>`. It checks the tree's `data/fight/meet.json` carries every Combat value, the two embed keys included, and that `enabled` exists. It's read-only, since meet.json is Simulation's file. Exit 0 if all match, 1 with each difference listed, 2 if there's no meet.json |

## Landing

`projectile-meet.md` already lists these values as the file's first values. So if Simulation's park carries them, this park only adds the check: run it on the tree with Simulation's park applied, and it should exit 0. If anything differs, Simulation sets it in its own file and the check is run again.

**Tested** on two stand-in trees in scratch: a file with these values exits 0. A file with the old 300 floors, a missing `throughPerStrength` and §2's old embed reading (`embedLine` 0) exits 1 and lists all four. A missing file exits 2.
