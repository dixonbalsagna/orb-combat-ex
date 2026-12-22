# A held stick beam survives an exchange's end (the root fix)

Encounter, 21 December. Re-gated the same night on f3cb4adfe, with one golden for three changes: this fix, Combat's re-cut of the Rival's finisher words, and Combat's `slide.patch`. B2's trace found the bug, and the EP asked for the fix as its own park.

## The bug

`DirExchange.endEx` set its attacker's `beamCharge` to null whenever an exchange ended. A fighter still holding a stick beam (RB and the right stick, `DirStick` `ST_ON` 3) kept the hold, but with no charge. With the stationary hold (on in main's data and Orb's), letting go of a hold with no charge throws the quick blast. So the beam came out as a blast, at any stage held.

- It hits the computer most: its own beam's hold runs on through brawls it starts.
- A player meets it whenever an exchange they began ends mid-hold.

## The fix

`endEx` leaves the charge alone while its attacker's stick still holds a beam: charging, or let go and in its tell (`ST_ON` 3). Any other end drops it as before. A beam exchange's own end comes after the hold has cleared at its fire, so it drops it as before.

## The patches

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `endex-charge.patch` | `sim/director/exchange.gd` (`endEx`); `sim/director/tools/beam_move_check.gd` (the row and its negative control) | Encounter's |
| `slide-note.patch` | `data/director/launch.json`: the note beside `slideTicks` still said "Combat's 18" | Encounter's |
| `grant-simulation-golden.patch` | `sim/core/tools/golden_recipes.gd` (the planet match's seed, 4 to 11, and why); `sim/core/test/golden.json` (regenerated) | **Simulation's (a grant)**. Simulation said yes to both on the first cut's code |

`endex-charge.patch` is the first cut's, byte for byte. In the grant, the seed's comment and the golden itself changed.

**Apply in this order, in one commit:** `docs/combat/pending/rival-finisher-words/rival-finisher-words.patch`, `docs/combat/pending/knock-speeds/slide.patch`, `slide-note.patch`, `endex-charge.patch`, `grant-simulation-golden.patch`. The golden is only right with all of them in.

## Checked

On f3cb4adfe with the five patches (`sim/` and `data/` are the same on 2887ce05f). The Godot runs were made without `slide-note.patch`, which changes only a note; the data job had all five.

| Check | Where | Result |
| :--- | :--- | :--- |
| `parity.gd` with the new golden | main's data | passed: 9 matches (161,938 ticks), 3 slices, 3 tick-0 states and the planet match, all identical |
| `parity.gd` with the new golden, on the whole set for Orb's copy (below) | main's data | passed, the same |
| `beam_move_check` (the new row and its negative control) | main's data and Orb's state | 0 failed in both |
| `beam_ai_check` | main's data and Orb's state | 0 failed in both |
| `stray_beam_check --ci` | main's data | 0 failed |
| CI's data job, on 2887ce05f | main's data | 46 steps, 0 failed |

**The whole set** is this park with Simulation's three meet-without-walls patches, `waves-default`, Combat's `horde.patch` and `game-speed.patch`. They apply together, and no file is touched by both this park and one of them.

**Not a pass, and not this fix:** `stray_beam_check` in Orb's state fails 5 rows with the fix and the same 5, line for line, on clean main. It's a main-data check. It starts a match without naming a duel, which in Orb's state is a Pile-On, and with that corrected 4 rows still expect a let-go beam to wait for its target. With the beam trial on it never waits: it leaves 6 ticks after the let-go.

**Not finished:** `beam_trial_check`. It skips itself in Orb's state, and its long run on main's data was stopped to make room for the golden. It passed on the first cut (1a6cbb1f3).

- **The golden moves.** Eight match records change: seven of the nine computer matches, and the planet match, which has a new seed.
  - The fix moves those eight. The words move nothing: the golden made with them on 03e87c3b4 is the same file as the one made without them on 1a6cbb1f3.
  - Between that golden and this one, `slide.patch` went in and the base moved to f3cb4adfe. One more record changed, a recorded human-input fight, and none of the computer matches.
  - Control (first cut, 1a6cbb1f3): clean main's golden made again is unchanged, so the moves are these changes' own.
  - The planet match needed a new seed. Parity asks it for both a crater and a slide, and with the fix seed 4 plays 60 s with no crater. Seed 11 has both (slide 1005, crater 1647), with `slide.patch` in as well.
- **The new row sees the bug.** On main without the fix it fails (0 beams, 1 quick). Its negative control drops the charge by hand and gets the quick (1 quick, 0 beams).

## Withdrawn from the first version

- ~~"Seed 4's only early crater was this bug's blast."~~ **Withdrawn.** On main its first crater is at step 2651, 19 steps after a charged shot lands. I never traced it to this bug. What's measured is only that seed 4 has no crater with the fix.
- ~~"At B0 it was 9 of the computer's beams at Medium a match set."~~ **Withdrawn.** Nine beams in 40 matches "ended with no fire" while already charging. B2's trace found this bug behind that kind, but I haven't shown it for all nine.
- ~~"7 of its 9 match vectors change: the bug is in most of the computer's duels."~~ **Withdrawn.** Seven of the vectors change, which says the fix is reached in them and nothing about how often a player would see it.

## Landing

- If main's sim moves first, regenerate the golden on the landing base (`tools/godot-run.sh --headless --path . --script res://sim/core/tools/golden.gd`, about 10 minutes on a busy machine), then run `sim/core/tools/parity.gd`.
- B2 lands after this. Its own restore of the charge is out of its new cut.
