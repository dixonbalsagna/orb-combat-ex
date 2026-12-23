# A random planet each quick match

World, 22 December 2026, on the EP's ask. Applies to `proof/throw` at `6c9bedf06`, in this order. `random.enabled` stays false on main; the trial row turns it on.

| Patch | Owner | What it does |
| :--- | :--- | :--- |
| `random-planet.patch` | World, and the row in Tools' table | pool `[7, 4, 5, 9]`; `WorldDefault.unlike` (never the planet just played); two rows in `world_default_check`; the `random_planet` trial row; `world-default.md` |
| `grant-net-trial.patch` | Netcode (granted) | `random_planet` in `net/tools/trial.gd` `NOT_SIM`. Without it `trial-switches --check` fails |
| `grant-main-new-match.patch` | Rendering (needs a grant) | New match on the pause card draws a planet; every host seed passes over the planet just played |

The row: "After your first match, each quick match is on one of four planets, and never the one you just played." It needs `starts` and `trench`.

## From the real menu, in Orb's state

A headless run with a pad's presses on the title menu. "Start again" is Main menu on the pause card, then Start.

| | Without the `main.gd` patch | With it |
| :--- | :--- | :--- |
| First match ever | 7 | 7 |
| Start again, five times | 7 7 9 7 9 | 9 4 5 7 4 |
| New match on the pause card, five times | **7 7 7 7 7** | 5 4 5 4 5 |
| Play again, five times | 5 7 4 7 9 | 9 7 4 9 4 |

- **Why New match gave 7:** `render/core/main.gd` `_match_setup` names no planet for it, so `WorldDefault.apply(su, seed, true)` gave the first-match planet.
- **Repeats:** none in 6000 draws on the game's own time seeds; each planet came 1489 to 1530 times. The planet before last comes back about a third of the time, as by chance.
- **Over a network:** Play again copies the last setup (`net/lan.gd` `_rematch`), so the planet stays. Read, not run.

## Start to control

Headless, the planet named for the run, three seconds on the menu first. Five to seven other Godot jobs were running, so read these as rough (two runs on the same planet differ by up to 2 s in the entrance alone).

| Planet | Match up, first visit on a PC | Match up, later visits | Control, first | Control, later |
| :--- | :--- | :--- | :--- | :--- |
| 7 | 1.0 s | 0.8 s | 8.2 s | 10.0 s |
| 4 | 7.9 s | 3.1 s | 19.3 s | 14.0 s |
| 5 | 5.7 s | 2.4 s | 13.9 s | 13.1 s |
| 9 | 5.4 s | 1.5 s | 15.6 s | 11.5 s |

- **7 is already made** when Start is pressed: the match behind the menu is on it.
- **Another planet** is made at Start, or while the player sits on the menu. The first time ever it is generated; after that it comes from the disk cache (`sim/world/planet_cache.gd`).
- The rest of the time to control is the entrance, the same on every planet.

## The planets

7 is today's. 4, 5 and 9 each have a baked first-fight start where all eight first throws were good, a rift, and a town 43 to 75 body heights off. A picked start names its own ring, so the touch is not read while `starts` is on.
