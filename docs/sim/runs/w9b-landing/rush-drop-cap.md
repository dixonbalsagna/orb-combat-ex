# A rush comes down off a ridge no faster than its own step (Simulation, 2026-12-06; rides the mood window)

**Why:** window 9's horde G3 found one step over 600 units that was neither a lunge nor a placement. In run 598 an arriving henchman's entrance rush drops **539 units in one tick** off a cliff edge, a step of 604 (`docs/sim/pending/horde-first-size/README.md`, "The 8 jumps").
- It is the core's, not the horde's: any rush on a planet can do it.
- **The EP's ruling (2026-12-06):** cap a rush's downward step at its own speed on planet worlds, as its own park. It moves the golden, so it rides the mood window (in-bed, mood, wear and this), which is already a golden window. Simulation certifies that window's golden once.
- G8b's line is 650 for window 9 because of this one case. It goes back to 600 with this park (the two small patches below).

## How a ridge drop happens

`SimFighter.stepRush` moves a straight rush by easing toward its end: each tick, `y += (end − y) × dt / time left`.
- **On a planet** (`S.frame != null`), the floor then holds the body up: `y = max(y, floor)`. Over a ridge the floor lifts it above the rush's own line, tick after tick, and the gap grows.
- **Past the edge** the floor falls away, and the next ease step takes back a share of the whole gap in one tick. Near the rush's end that share is large: half the gap with two ticks left.
- **Run 598:** the body ran along the ground over the ridge (the floor held it every tick, its height equal to the ground's), and dropped 539 on the tick past the edge.
- Bowed rushes and loops can do the same: they follow a path worked out from their start, and the floor lifts them off it.

## The fix

`rush-drop-cap.patch`, sha1 **314c40cd**: `sim/core/fighter.gd`, `sim/core/state.gd` and `sim/core/hash.gd`, all Simulation's. +17, −0, no CRLF.
- **`Rush.ly`, the rush's own height:** where its steps put the body with no floor under it.
  - Set at the rush's first step, and when a loop is made.
  - Stepped as the body's own height is: the same ease for a straight rush, the path's height for a bowed rush or a loop.
- **The cap, on a planet only:** if the floor held the body above the rush's own height when the tick began, the body comes down this tick no further than the rush's own step (its own height's change and the body's sideways move, together).
  - On the rush's last tick the same holds, so a body still held up may end the rush **above its end point**, free from there.
  - The floor still holds it up as before: the cap only lifts.
- **A rush the floor never lifted plays exactly as before.** Its own height and the body's height are the same number, so the cap never acts.
- **The hash:** `Rush.ly` is hashed on a planet only, as the field-world line already is. A rollback snapshot copies it, as it copies every field of a rush.

## What it moves

Measured on main dcffd79e plus this patch alone (records: `docs/sim/runs/dcffd79e/rush-drop-cap/`).

| Check | Result |
| :--- | :--- |
| the golden, cold then warm | **one file**, sha256 `ae48687d…` (main: `2d3a2e23…`) |
| parity through `tools/gate.mjs`, this golden in place | **exit 0, 89 rows, 0 FAIL** |
| `validate.js`, the determinism lint, the two-fighter ratchet, the fighter-specific ratchet | 0 errors; ok; 364 against 365; 0 |

**The golden's moves against main:**

| What | Moves? |
| :--- | :--- |
| the two arena matches (default seeds 1 and 11), both replays, the planet slices, the planet tick-0 states | **unchanged** |
| the 7 planet matches and the planet match | they move (`moves_vs_main.txt`) |
| `introComposed` | it moves |

**Hash, or play?** `viewcam_vs_main.txt` compares each checkpoint's view and camera, leaving out the state hash:
- **5 of the 7 planet matches, and the planet match, play exactly as on main.** Only the new hashed field differs, at the 1 to 10 checkpoints where a rush was in flight.
- **Two play differently:**
  - swap-flip seed 2: view and camera at 10 checkpoints from tick 7,920; its light record and final state move;
  - mirror-hero-flip seed 2: view and camera at 4 checkpoints; its light record moves.

  Those are fights where a rush held up by the floor met a drop.

**The horde** (the 8 jump runs of window 9's G3, on a scratch tree with this patch and G8b's line at 600; records `docs/sim/runs/dcffd79e/horde-w9/rush-drop-cap-horde/`):
- **Run 598's largest step is 380**, not 604. It passes at 600.
- The lodges are placements (window 9's rule). The two seats that came back under the ground jump only on a tree without Encounter's floor (ae99b752 has it).
- 4 of the 8 runs play exactly as without the cap; 45, 598, 671 and 934 play differently.

**Not run here:**
- Rendering's 15 and render determinism;
- World's checks;
- the full horde G3.

The mood window's certification runs them on the whole window.

## G8b back to 600

These two apply only after window 9 (the horde) has landed:
- `g8b-600.patch`, sha1 **6b678ed3**: `sim/core/tools/horde_gates.gd` (Simulation's). `JUMP` goes back to 600, with its note. +3, −4.
- `grant-tools-ci-600.patch`, sha1 **5d41ca38**: `.github/workflows/ci.yml` (Tools' file, a grant). The jump row's step name says 600 again. +1, −1.

Both apply on the final window 9 chain (`docs/sim/pending/horde-first-size/`), and so does `rush-drop-cap.patch`.

## How to apply

- **Where:** on main dcffd79e, or anywhere in the mood window, with `git -c core.autocrlf=false apply`.
- **No overlap:** none of `mood-wear` (e52fe29f), `in-bed` (0f02679e), `mood-r1-r2a` (9bfd1b54, its Tools grant 173112ff) or `mood-chains-cases` (51054cd1) touches `fighter.gd`, `state.gd` or `hash.gd`.
- **The two G8b patches:** with it, if window 9 has landed by then; otherwise in the first window after both.

## NEEDS FROM EP

- A place in the mood window's chain, and the window's golden certification (Simulation).
- Tools' consent to the one-line CI name grant (5d41ca38).
