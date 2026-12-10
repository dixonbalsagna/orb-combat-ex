# w12-trial-kept-target (Netcode, 2026-12-09)

Main is red since Tools' trial row `kept_target` (b16fc0a3e). `net/tools/trial.gd` didn't know the row, so every `--setup=trial` check stopped at its start with "the trial setup doesn't know trial switch(es) kept_target". The four failing jobs were Network checks 2, 5, 7 and 8.

`w12-trial-kept-target.patch` (built on main 332fa3d25; applies there with `git apply --check`; 0 CRLF) changes Netcode's own files only:
- `net/tools/trial.gd`
- `docs/net/trial-setup.md`

## What it does

The row goes in a new list, `PILE_ON_ONLY`, with its reason in the comment. It is not in `NOT_SIM`.
- **Why not NOT_SIM.** The kept target is a sim switch.
- **Why it changes nothing in these matches.** The sim reads it only in DirHorde, behind `S.hordeOn`, and the kept target's per-fighter integers are sized only in a horde match. The trial setup's matches are one-on-one: `SETUP` names no `"horde"`, and `data/fight/horde.json` is off on main.
- **The row's other three keys are no match's:**
  - the pad's tap (`switches.hapticTarget`: this PC's rumble from the `horde_target` cue);
  - the camera's target frame (`pieces.hordeTargetFrame`);
  - the Settings rows (`target_tap_live`).
- **The guard keeps the list honest.** `apply()` accepts a Pile-On only switch only while these matches are one-on-one. It reads `SETUP.get("horde", SimHorde.enabled())`, exactly as `SimCore.newMatch` does. If the trial setup ever plays Pile-On (the horde switch on, or `"horde": true` in `SETUP`), the check fails again and names `kept_target`. It then has to be turned on and tried.
- **The log line** now ends "Pile-On only, not in these one-on-one matches: kept_target", so a run's own log says what it didn't try.

`SETUP`, the per-match keys, the forces, `tally` and `NEEDS` are unchanged. So the match keys and the seeds the checks pick don't move, and the golden doesn't move (no sim, data or golden file is touched).

## Checks

The checks ran on a scratch archive of main 332fa3d25 with the patch applied.
- Each run went through `tools/godot-run.sh --fresh`, below normal, with at most 3 Godot runs at once.
- The run records are in `docs/net/runs/332fa3d2/w12-trial-kept-target/`.
- They ran 23:10 to 23:26, and every run exited 0.

**The failing jobs' commands, run locally:**

| Job | Command | Result |
|---|---|---|
| Network checks 2 | `rollback_check --setup=trial --seeds=2 --ticks=900 --hash-every=30 --profiles=lan,p120` | PASS: 2 sessions, 120 hash comparisons, 0 failures; 3 streams, 2 grabs, 3 ballistic shots |
| Network checks 2 | the same check's negative control (`--ticks=600 --profiles=p120,far --negative-control`) | PASS: 4 breaks caught, 0 missed |
| Network checks 7 | `desync_check --setup=trial --seeds=auto --ticks=720 --profiles=lan` | PASS: 5 runs, 11 checkpoints matched, 0 failures; the check picked seed 26 |
| Network checks 7 | the same check's negative control (`--negative-control`) | PASS: 2 breaks caught, 0 missed |
| Network checks 8 | `desync_check --setup=trial --seeds=auto --ticks=720 --profiles=p120` | PASS: 5 runs, 11 checkpoints matched, 0 failures; seed 26 |

- **Seed 26 is the seed the last green CI picked before the break** (run 48480671395, Network checks 8, on 3063c9d8e). So the trial setup's matches didn't move.
- **Network checks 5** (`enet_check --setup=trial`, both rows) was not run here: ENet runs only in CI.

**The probe** (`zz_trial_kt.gd`, scratch only, kept in the run records) passed 6 of 6:
- `apply(true)` handles every row of main's list.
- Main's data has the kept target off.
- The trial setup's straight run (seed 2, 600 ticks, delay 2, the trial's bots) is the same with the kept target off and on: every confirmed tick's digest and output, all 10 SimHash checkpoints, and the final hash.
- With the horde switch on in the process, `apply()` fails `kept_target`.

**The golden doesn't move.** The patch touches only `net/tools/trial.gd` (a check's helper, which no match loads) and a doc.

## Trying the kept target over the network in Pile-On (not built)

What it would take:
1. **A Pile-On trial row.** A setup with `"horde": true` (two seats, three places), with the kept target on in each process, under `rollback_check` and `desync_check` (and `enet_check` in CI).
   - Today the only way to turn the kept target on in a process is to poke `DirInterrupt.data().target.enabled`, as Controls' `target_tap_test` does.
   - A tool force like the other trial switches have (`DirBeamSpace.setForce`, `DirInterrupt.setGrabChargeForce`) would be Encounter's line in `sim/director/horde.gd`, so it needs a small grant.
2. **Bots that change their target.** `net/bot.gd` (mine) points the right stick at another enemy now and then, and the runs must see the target change for each reason: a point, a fall, the leash (30 body heights) and an escape.
   - Count `horde_target` cues by their source in `NetTrial.tally`, and add a `retargets` item to `NEEDS`, so a row that never changed a target fails.
3. **No digest work.** `net/desync.gd` already covers `S.horde.mark` and every fighter's director integers, where the kept target lives. The desync row needs one injection on the kept target's integers, plus its blind-digest control.
4. **Horde's known limits apply.**
   - A run ends only when the horde is over, never by a KO, so no rematch rows.
   - Two-fight setups already name `"horde": false` (window 9b).
5. **Cost.**
   - Netcode: about one window.
   - The force: a grant to Encounter.
   - CI: two rows, roughly 10 to 15 minutes. That would be a new job, because net-7 and net-8 are near their budgets.
