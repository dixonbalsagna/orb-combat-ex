# lan_cards_check's Play again rows in Orb's state (Netcode, 2026-12-15)

**What this park is:** a fix to the check's rows only. Nothing in the game changes. Play again after a Pile-On run already works in tonight's copy (e86c642b).

## What went wrong

On e86c642b in Orb's full state (`node tools/orb-state.mjs`), three rows of `net/tools/lan_cards_check.gd` failed. With main's data, they passed.
- "play again: the match over on both …"
- "play again: both pressed …"
- "held play again: …"

**Why: the rows were stale.**
- `_againRow` and `_heldAgainRow` start a match whose setup names no mode. A setup like that reads the horde switch (`data/fight/horde.json`). In Orb's state the switch is on, so the match was a Pile-On.
- The rows then ended it with a one-on-one K.O. at tick 100 (`SimDamage.ko`).
- A K.O. never ends a Pile-On. `SimCore.ended` (sim/core/sim.gd:488) is the run's own end in a horde match, so the match never ended.
- The first value of each failing row is that: `ended` false. Everything after it failed because no match-over card was ever reached.

**Play again after a real Pile-On end already passed on the EP's same run.** The corrected-end rows in Pile-On mode end the run the horde's way: both players down, `DirHorde._end` "down". Then both cards come up, one Play again alone starts nothing, and both presses start the next match, which agrees.

## The fix (one file, the check)

| Patch | sha1 | Applies to |
| :--- | :--- | :--- |
| `cards-again.patch` | `148e8e124e21e9dbd31452c2627ae7c035ede2a1` | `net/tools/lan_cards_check.gd`, the same at e86c642b and at main `a2e517930` (`git apply --check` on a copy of main: clean). 0 CRLF |

- **Named modes.** Two constants, `ONE_ON_ONE` (`{"horde": false}`) and `PILE_ON` (`{"horde": true}`), so a row's mode is the same in every state.
- **Both modes in each row.** The play again row (two checks) and the held play again row (one check) each run once in each mode. Their names now say which: "play again, one-on-one: …", "play again, Pile-On: …", "held play again, one-on-one: …" and "held play again, Pile-On: …".
- **Each mode ends its own way** (`_endHook`):
  - one-on-one: the K.O. at tick 100, as before;
  - Pile-On: the run's own end, reached by the sim. From tick 100 both players are on their last legs (no body left). Nobody presses. The pack's next blow that lands unguarded on each puts him down (`DirHorde._down`, horde.json `down.onLastBlow`). With both down, the run is over ("down"). Nothing else ends it.
- **Each row checks it ended as its mode ends** (`_endedAs`): a Pile-On with `horde.over` 2 and both players down, or a one-on-one with its K.O.
- **A line before each row** says how many frames the end took and how it ended.
- **The corrected-end and missed-end rows** name their one-on-one too (they ran a Pile-On under the name "one-on-one" in Orb's state, and passed, because their staged end handles both).
- **The negative control's held play again row** is a named one-on-one. In Orb's state it would otherwise have been a Pile-On that never ended, and it would have "failed" for the wrong reason, so the control would pass with nothing tested.

## Runs

Scratch copies of e86c642b, one Godot at a time, below normal priority, headless, each through `tools/godot-run.sh --fresh`. Records: `docs/net/runs/e86c642b/cards-again-pile-on/`.

| Run | State | Result |
| :--- | :--- | :--- |
| `lan_cards_check` | Orb's full state (`orb-state.mjs`: 28 keys of 25 rows, 0 wrong) | exit 0, 66 s: **LAN CARDS: 0 check(s) failed**. The Pile-On rows ended 130 and 131 frames after both were in the match: run over 2 (both players down), after 2 pack blows on the players. Play again then started the next match on both, and the cards closed |
| `lan_cards_check --negative-control` | Orb's full state | exit 0, 27 s: PASS. Every control row failed as it should (10 FAIL lines). The held play again control is the one-on-one, and it failed for its own reason: ended, held and again true; closed, runs and quiet false |
| `lan_cards_check` | main's data | exit 0, 54 s: **LAN CARDS: 0 check(s) failed**. The Pile-On rows ended 127 and 128 frames in, the same way |
| `lan_cards_check --negative-control` | main's data | exit 0, 24 s: PASS, the same 10 FAIL lines |

Each run also prints Godot's exit-time leak lines (ObjectDB, resources still in use) with exit 0, as `lan_cards_check` did in `docs/net/runs/26180fe2/play-again-sure/`.

## Not done
- CI runs `lan_cards_check` on main's data only (the `net` job). It doesn't run it in Orb's state (the `orb-state` jobs). That's Tools' file.
- No two-PC run: this is the check's own two stand-in PCs in one process. Nothing in the game changed, so tonight's build needs no rebuild for this.
- The Pile-On rows don't check that the next match is a Pile-On too. It is built from the same setup (`lan_match` adds the mode each time), but the rows don't read it.
