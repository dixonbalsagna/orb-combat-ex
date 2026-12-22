# Rollback with buildings met, not walled

**Parsed, never run: don't land.** Made with AI assistance. Netcode's `net/tools/rollback_check.gd` only. Stacks with `blows-landed` in either order.

**Why.** The next copy has `meet` on and `walls` off: bodies crash into buildings that aren't solid. No rollback row plays that pairing. `NetTrial.pileOnSetup` turns the walls on, so a run must set them off itself.

| Option | What it does |
|---|---|
| `--no-walls` | `walls` false, `meet` true; no house is felled by the check |
| `--touch=N` | the meeting's touch |
| `--pace=slower` | the Pile-On's attack speed; fails if the match doesn't play it (needs Combat's `game-speed`) |

Each straight run prints how many buildings were met and when the first was. A run with none **fails**, except a duel (the line may never reach the town), which prints "NOT TESTED". Rollbacks that never re-ran a meeting fail too.

**To run, once the sim's meet parks and Director's are in the commit** (all with `--seeds=1 --profiles=p120 --hash-every=60`):

1. `--setup=walls --no-walls`
2. `--setup=pileon --no-walls --ticks=14400 --pace=slower`
3. `--setup=trial --no-walls --ticks=16200`

The Pile-On row is long on purpose: with this check's bots no building stands near the pair before about 140 s (one seed) or 170 s (another).
