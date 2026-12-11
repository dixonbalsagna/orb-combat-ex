# pile-on-calm-2: the calm Pile-On camera's focus with the kept target off, the half-second after a knock-out, and Simulation's read (Camera, 2026-12-11)

A follow-up to pile-on-calm (landed as ce732cecd). Built on main 9ac13a3b1. It is render only, under the same switch (`data/camera/swing.json` pieces.`pileOnCalm`, off on main), and the switch-off picture is unchanged.

**`pile-on-calm-2.patch`** (sha1 9ef92219275d5b7b92eeba560f992ba5ee413e3b) changes three of Camera's files. It applies with `git -c core.autocrlf=false apply` to 9ac13a3b1 and matches the tested tree:
- `render/camera/split_rig.gd`: the focus pick, and the half-second after a knock-out;
- `render/camera/tests/pile_calm_check.gd`: line 1 counts the unearned changes;
- `render/camera/tests/horde_view_read.gd`: the read's calm rule (Simulation's ask, through the EP).

## What was wrong in the landed cut

`DirHorde.wouldPick` returns -1 whenever the kept target is off (`targetOn()`). So with the kept target off, the focus was always empty, and the calm picture held your fighter alone. The kept-target-off numbers I reported for pile-on-calm were therefore "frame the player only", not "you and your focus".
- With the kept target on, as in Orb's build, the pick worked and those numbers stand.
- Found while folding the focus rule into `horde_view_read`: its one-player runs watched no focus at all, 0 ticks of 0.

## What it changes

1. **The focus with the kept target off** is the body you face, your mark (`S.horde.mark`), which a press goes at (`DirBrawl.rivalOf`). With it on, as before: your target, or the press's pick (`wouldPick`).
2. **The half-second after a knock-out.** A focus that leaves the fight (down, away, or past 12 bh) leaves no focus for `POC_FOCUS_DWELL` (0.5 s). Then the next pick is taken. The knock-out is seen with the picture still, as the stand-in's page asks.
3. **Line 1 in the check counts only the changes you didn't cause.** That is a nearer pick taking over while the old focus is still in the fight. A hand-off after a knock-out, or to a target you took, is earned: counted apart and shown in the row.
   - The "calmer" row asks two thirds of the switch-off drift turns, not half.
4. **`horde_view_read --calm`** runs the rig with the switch on. While it acts (a Pile-On with one seat in it), the pack rule is the calm picture's: a seat's focus enemy, in the fight within REACH of that seat, out of every drawn picture at most OFF_LIMIT ticks in a row. Other pack bodies get no rule. Without `--calm`, or with two players, the rule is as before. Parked, seat and pop are unchanged.

## Results (`results.txt`)

**The kept target off,** six runs of the gates' pad, the switch on (switch off from pile-on-calm's records):
- **Line 1:** changes you didn't cause that move the picture 0.5 a minute (at most 3, none within 2 s of the last); earned hand-offs 1.8 a minute. **Pass.**
- **Line 5:** at most 3 drift turns in any 10 s (switch off: up to 16). **Pass.**
- **Line 6:** zoom at most 20% in a second and at most 2 turns in any 10 s (off: up to 59% and 28). **Pass.**
- **Line 10:** no wind-up began outside the picture; the exception fired 0.2 a minute.
- **The picture still** 27.7% of the time (off: 13.4%); the 5 s still rule never broke (off: 16.8 ticks a run).
- **Sideways reversals** 37 a minute (off: 300); zoom reversals 1.0 a minute (off: 147).

**The kept target on,** three runs:
- line 1: 0 unearned changes; 3.0 earned a minute;
- line 5: at most 3 turns;
- line 6: at most 19%;
- line 7: your target in the picture 99.2% of the time;
- the 5 s still row: 0 breaks.

**Stand-and-fight,** three runs: still 32% of the time, at most 2 drift turns in 10 s, no zoom turns.

**The checks:**
- `pile_calm_check`: 31 checks passed.
- `horde_view_read --calm`: 60 checks passed. In the one-player runs the focus is in the picture 99.9% of 9,303 ticks.
- `horde_view_read` without the switch: 60 checks passed, the same read as before.
- The switch-off picture hashes the same as main's rig (seed 1000).
- The rest of the camera suite and the gates ran on the landed cut (pile-on-calm's records). This patch touches only the switch-on path.

## Not changed

- The look pair (pile-on-calm's) was recorded with the kept target on, where the focus already worked.
- Two players (fix 2) waits for Orb's play.
