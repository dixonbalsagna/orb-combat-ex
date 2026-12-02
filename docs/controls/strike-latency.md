# Why a strike answers a tick later than guard and dash, and the one 8-tick press

Controls, 2026-12-02, from the EP's brief on Performance's record (`docs/perf/latency/README.md`, build 8da9da50). Trace: `runs/8da9da50/strike-latency-trace.txt` (Performance's probe, copied with a per-press trace, on a scratch tree of 8da9da50 with the trial switches on). **Both are by design. No fix is parked.**

## 1. One tick later: the stick's direction read

- The strike stick starts a request `strike.settleQuick` ticks (**1**) after the push crosses the line, so the direction can be read once the stick is further out: `sim/input/strike_read.gd:77` (the number), `:262-264` (`_try_start`: `tick < _cross_tick + settle` waits). Data: `data/input/timing.json` `strike.settleQuick` 1, under `switches.quickRead`.
- Guard and dash are buttons: they act on the tick they are read.
- **Game Design's ruling** is settle 1 (`responsiveness.md` section 6); settle 0 is built, tested (`stick_feel_test`) and left as one number to try (section 7).

## 2. The 8 ticks: the first strike, from range, crouching

- All 24 strikes in the trace: **strike 1 was pressed from 12.00 body heights** (the match's starting gap), the other 23 from 1.53 (in reach, where the first strike's lunge left him).
- From the middle band (3 to 12.5 body heights) a strike asks for the light lunge, which **crouches for 6 ticks before it moves**: `data/director/interrupts.json` `bands.lunge.windupTicks.light` 6, read at `sim/director/bands.gd` `begin` (melee-press-feel.md section 2b: "a crouch the defender can read"). 2 ticks to the request plus 6 of crouch is tick 8.
- **The game answers that press as fast as the others**: `press_ack` and the `lunge_light` cue are on tick 2, and the crouch pose is on by the next frame (`render/anim/anim_fighter.gd:652` `on_lunge_crouch`).
- Performance's probe reads the first change in state, rush, queue, guard, dodge or speed. A standing fighter's crouch changes none of them, so it sees only the rush that follows. This is why it is once a run (and one of four in the self-test): only the first strike starts from range.

## What settle 0 would give (not changed)

Same trace with `settleQuick` 0 in the scratch copy:

| | Settle 1 (today) | Settle 0 |
|---|---|---|
| In reach: first change | tick 2 | **tick 1**, as guard and dash |
| In reach: the blow lands | tick 12 | tick 11 |
| From range: cues, then the rush | 2, 8 | 1, 7 |

- **Expected on Performance's record** (one tick is 16.7 ms; my own runs were on a busy PC, so their milliseconds aren't quoted): strike press to frame, middle about 29-31 to about 12-14 ms, 95th about 40-47 to about 24-30 ms.
- **Cost:** this said the 2026-11-01 study found none. That was wrong: it never tested settle 0 as built. Re-run on 2026-12-02, settle 0 fails with slow and curving thumbs (up to 15 points): `settle-study.md`.
- **Golden: neutral.** No golden run goes through the stick reader. No replay or netcode change.
- It is Game Design's number. If ruled, the change is one line in `data/input/timing.json` plus the tests that pin the settle.

## Not covered

The probe pushes the stick to full in one event. A real thumb takes ticks to cross the line, which adds to every figure above (`responsiveness.md` section 1) and is when the early lean pose (`hub.strike_pre`) is meant to show; with the instant push that pose never showed in this trace.
