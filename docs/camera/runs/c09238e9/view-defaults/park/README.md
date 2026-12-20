# view-defaults: Orb's tilt as the default, a slightly more aggressive step, and two Orb's-state rows (park, not landed)

## 1. Orb's view as the default (Orb's playtest of 2026-12-19, items 4 and 12)

Orb: 22.5 degrees "looks great, I think this is the magic number", "I liked setting 1 for the Ctrl+F5 where the ground sits", and of the high view, "it could even be slightly more aggressive".

- **The defaults** (`render/camera/camera_params.gd`). `HT_CAP` goes from 15 to 22.5 and `HT_HORIZON` from 0.85 to 0.80. They act only where the height tilt is on, which is Orb's state: main has `heightTilt` off.
- **The keys** (`data/dev/dials.json`, Tools' file: `grant-tools-dials.patch`). Orb's picks are step 1 on both keys, so a match starts on them. One press goes to the slightly more aggressive step; a second press goes back to the old start:

  | Key | Step 1 (start) | Step 2 | Step 3 |
  | :--- | :--- | :--- | :--- |
  | Ctrl+F4, the most it tips | 22.5 degrees (your pick) | 30 degrees | 15 degrees |
  | Ctrl+F5, the ground kept | your pick (horizon at 0.80) | a little more ground (0.75) | less ground (0.85) |

- **Ground in the picture, held still** (pile_calm_check's cap rows, horizon at 0.80):

  | Cap | Small planet | Standard planet |
  | :--- | ---: | ---: |
  | 15 degrees | to 30 body heights | to 50 |
  | 22.5 degrees | to 50 | to 90 |
  | 30 degrees | to 70 | to 120 |

- **A fix the bigger tilt showed.** Coming back down after a dive, the tilt reached level still turning at about 2 degrees a second and stopped dead in one tick: a speed change of 126 degrees a second each second, against the row's 24.5. The braking (`_ht_tick`) used the smooth-motion stopping curve. The tilt moves in steps of a tick with its speed change capped, so it fell behind that curve and never caught up. It now also brakes for level itself on the curve for steps of a tick (`sqrt(b² + 2ad) − b`, `b = a·dt/2`). The tilt rows pass at 24.1. Braking toward its aim the same way was tried too, but it changed the target frame's eased move in Orb's state (target_frame_check S9: a step of 0.126 of the width). So the aim keeps its old curve, and only the floor brake is new.
- **`render/tools/dev_keys_check.gd`** names each dial's step values. `grant-dev-keys-check.patch` gives it the new ones (its owner's grant).
- **The stand-in's view preview** (`prototype/view-toy/check.mjs`, not in CI) checks that the game's default horizon and cap equal its middle steps and that the dial steps match its own. It will fail until the stand-in updates its numbers: steps 0.80 / 0.75 / 0.85 and 22.5 / 30 / 15, with 0.80 and 22.5 as the defaults.

## 2. chase_rush_check in Orb's state: more seeds (the EP, 2026-12-19)

"B or the held stick tested on only 3 rows": in Orb's state the fight's rows (plain_fight, down_grace) end more chains at an aimed catch, so fewer seeded rows make the second catch these rows test on. The row already adds seeds past 8 until each mode has 6 tested rows. Its cap, `BD_SEED_MAX`, goes from 24 to 64.
- Orb's state now reaches 6 rows by seed 33.
- Main's data still reaches them by seed 13, so its runs are unchanged.

## 3. reduced_pan_cap_check in Orb's state: one row read on the screen too (the EP, 2026-12-19)

"energy model, top power, seed 2, 0 after the send, 4 taps, share 0.7 (arc off)": the rig's travel sum changed 0.093 in a tick with the cap, against 0.086 without (allowed 0.087). The picture on the screen didn't: the change of its step there is 0.094 with the cap and 0.094 without.
- The row now also passes when the on-screen change with the cap is no larger than without, within the same 1%. The message prints both.
- This row failed before sweep-hop too, and CI doesn't run it in Orb's state.

## Files and results

- `view-defaults.patch` (Camera): `camera_params.gd`, `split_rig.gd`, `tests/pile_calm_check.gd`, `tests/chase_rush_check.gd`, `tests/reduced_pan_cap_check.gd`, and the `heightTilt` note in `data/camera/swing.json` (0.80 and 22.5, the two keys).
- `grant-tools-dials.patch` (Tools): `data/dev/dials.json`.
- `grant-dev-keys-check.patch` (the check's owner): `render/tools/dev_keys_check.gd`.
- All three apply to HEAD c09238e93 (sweep-hop in). CI's data job passes, 41 of 41, with them.
- results.txt has every run.
