# lan-pileon-trial (Netcode, 2026-12-11)

**The EP's brief.** Orb's next sitting is Pile-On over the network with every trial switch on. The in-memory LAN checks now play that match: the horde on, every trial row of `tools/trial-switches.json` on (the kept target included), as `lan_play` plays it. Tonight's horde flee/well bug (fixed in 6e4c8a93f) is the kind of thing it catches.

## Patch

| file | sha1 (first 12) | base |
|---|---|---|
| lan-pileon-trial.patch | 327f7628787c | main 3477d8748 (it is cut on trial-ui-rows, landed as 286a4d8d1) |

It touches only `net/tools/` (check helpers no match loads) and `docs/net/`. No sim, data or golden file, so the golden cannot move. Tools' new landing check (`netProblems` in `tools/trial-switches.mjs`) reads the patched `trial.gd` with 0 problems. The kept target is now a match arm of its own.

**`net/tools/trial.gd` (NetTrial)**
- `pileOnSetup()`: the LAN folder's setup (`NetLan.SETUP`), the trial's setup keys and `"horde": true`. Orb's build names the horde from the menu's mode (`main.gd` `lan_match`). It has the per-match switches on in its data rather than in the setup, and the sim reads a setup key first and the data's switch without one, so the match is the same.
- `apply(on, pileOn)`: with `pileOn`, it turns the kept target on too, then puts the data's value back. There is no tool force for the kept target, so it sets `target.enabled` in the data's dictionary in this process, as Encounter's `horde_check` and Controls' `target_tap_test` do. Without `pileOn`, it works as before: the Pile-On only guard stands.
- `tally()` also counts kept-target changes (the `horde_target` cue, by its reason).
- `NEEDS_PILE_ON = ["targets", "ballistic"]`. A Pile-On has no exchange, so it has no grab (`DirGrapple.press` refuses one, "horde_grab") and no beam stream. The bots' 1,500 straight ticks on seeds 2 and 3 had neither.
- `line(pileOn)`, `summary(c, pileOn)` and `missing(c, pileOn)` say which. Their one-on-one output is unchanged.

**`net/tools/lan_check.gd`: the Pile-On rows (in the default run, so CI's existing lan_check step runs them)**
- The host offers `pileOnSetup()` at seed 2 and the joiner adopts it, over the in-memory link with NetLan as the game runs it.
- Both seats are people (`NetLan.AI`), played by the network checks' bots (`NetBot`, its trial presses on). There are no scripted hit-stops. The run is 1,320 frames.
- **On lan and p120:**
  - both PCs play the Pile-On (the joiner built the host's match by its key), both seats people;
  - at least 1,200 ticks;
  - the digests match at every checkpoint, and so does the full `SimHash` at every checkpoint both PCs hold (at least 15 of each).
- **On lan:** kept-target changes and ballistic shots happened. On p120, the freeze rule holds some presses past a frozen tick, so its events are read, not required.
- **`--negative-control`:** the kept target is off on the second PC alone (its ticks run with the switch off, like a PC whose build differs), and then the ballistic shots the same way. Each time, the PCs must be found out of step within 360 frames.
- `_run` gains three test options: `bots` (a seed), `tally` (the first PC's events) and `differ` (a switch off around one PC's ticks).

**`net/tools/rollback_check.gd`: `--setup=pileon`**, the same match against a straight run, tick for tick. It fails if no kept-target change or ballistic shot happened.

**Docs:** `docs/net/trial-setup.md` gains a "Pile-On for two" section, and `docs/net/lan-v1.md` gains one row.

## Checks

The checks ran on scratch archives:
- main 0ca12f322 with the first cut, before trial-ui-rows existed;
- db533e3c0 with trial-ui-rows and this patch, the control then at 1,320 frames;
- 3477d8748 with this patch, final.

Every run went through `tools/godot-run.sh --fresh`, below normal, with at most 3 Godot runs at once. Every run exited 0 with 0 SCRIPT ERROR lines. The records are in `docs/net/runs/3477d874/lan-pileon-trial/` (lanes.txt says which tree each ran on).

| check | result |
|---|---|
| `lan_check --ticks=1200` (CI's line) | 0 failed. Pile-On, lan: 1,302 and 1,303 ticks, digests matched at 21 checkpoints, full SimHash the same at 21, 0 not; 61 ballistic shots, 48 kept-target changes (press 16, fall 22, point 7, leash 2, escape 1). p120: 1,286 ticks each, 408 and 461 rollbacks, 21 and 21. Every other row passes as before. |
| `lan_check --ticks=1200 --negative-control` (CI's line), final | 0 failed. Kept target off on the second PC: out of step at tick 120 on both. Ballistic shots off there: at tick 60 on both |
| `rollback_check --setup=pileon --seeds=2 --ticks=1200 --hash-every=30 --profiles=lan,p120` | PASS: 2 sessions, 160 hash comparisons, 0 failures; p120 832 rollbacks; 50 ballistic shots, 58 kept-target changes (all five reasons) |
| the same, `--ticks=600 --profiles=p120,far --negative-control` | PASS: 4 breaks caught, 0 missed |
| the one-on-one trial rows (net 2's rollback 900, net 7's desync lan) with the patch | PASS, unchanged: rollback 900 gives 120 hash comparisons with 3 streams, 2 grabs and 3 ballistic shots; desync lan picks seed 26 with 11 checkpoints matched |
| the probe (straight Pile-On, trials on, seeds 2 and 3, and the plain light-pressers) | Two runs give the same digests. 3.0 ms a tick, 8 s to build. Kept-target changes by every reason; 79 and 33 ballistic shots; no stream, no grab |

**Would it have caught tonight's bug?** Yes, in CI. On 0ca12f322 with Simulation's horde-body fix taken back out of `sim/core/horde.gd`, the Pile-On rows' own checks still pass: both PCs hit the same null the same way and stay in step. But the run prints 29,212 SCRIPT ERROR lines:
- 21,515 at flee.gd:243 and 7,382 at well.gd:154, the bug's two families;
- 315 at net/desync.gd:235, the digest reading the same missing flee and well state.

CI runs lan_check through `tools/gate.mjs`, which fails a run on any SCRIPT ERROR line, so the job goes red. With the fix there are 0.

**Determinism and golden.** No match loads anything this patch touches. The one-on-one trial rows give the same events and pick the same seed (26) as before.

## CI cost, and a find for Encounter

Measured alone on this PC, with other sessions' gates running:
- The positive rows take about 6 minutes: lan 167 s and p120 176 s.
- The shortened control takes about 1.5 minutes.

At CI's usual 1.25 times this PC, that adds about 9 to 10 minutes to Network checks 4: from about 19 to about 28 or 29 of its 30-minute budget (limit 45).

**Why it is that slow.** 95% of each run is `SimCore.step`: about 60 ms a step, against 1.4 ms in a straight run. The cause is the landmark swing's warm-up (`sim/director/swing.gd` `DirSwing._warm`). It runs World's one-off landmark work once per match, keyed by the state's instance id. A check that steps two or three states in turn (each PC's, the straight run's) redoes that work on every step:

| two match states stepped in turn, LAN 1v1 setup, one trial switch on | step, median / 95th percentile |
|---|---|
| none | 1.52 / 3.13 ms |
| landmark_swing | **79.73 / 125.80 ms** |
| every other trial switch (beam trial, grab charge, ballistic shots, flee, beam stream, well) | 1.25 to 1.56 / 3.1 to 4.3 ms |

- **The game pays none of this.** A PC has one state. A rollback restores into the same state, and the checkpoint hash on its snapshot doesn't step. The comment says the work changes no answer and no state, and every check above agrees.
- **The checks pay it all,** in every net check that steps peers in turn with the landmark swing on. That includes the one-on-one trial rows: net 7's pair took 28 minutes in CI. This is likely most of those minutes too, though I haven't measured it.
- **If Encounter keyed the warm by the world** rather than the state object, the Pile-On rows would take about a minute. The trial rows would probably drop a long way too. That's Encounter's line (or Simulation's), not Netcode's, so this patch doesn't touch it.

## Not covered yet

- `enet_check` has no Pile-On setup (it runs in CI only).
- `desync_check` has no Pile-On injection. The digest already reads `S.horde.mark` and every fighter's director integers, where the kept target lives.
- There are no rematch rows: a Pile-On ends only when the horde is over.
- No CI line is proposed for `rollback_check --setup=pileon`: about 7 minutes locally until the warm is keyed by the world.
