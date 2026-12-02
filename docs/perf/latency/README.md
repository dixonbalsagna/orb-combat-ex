# Press-to-picture latency on the exported desktop program (A-CONTROLS-08)

Performance and Platform, 2026-12-01; **read 2026-12-02** in the EP's quiet window. The old record (`../input-latency-2026-10-22.md`) timed the browser build with keyboard presses before the right-stick scheme. Nothing had timed a pad or the desktop program.

## The record (2026-12-02)

The Windows program, build 0.1.2 8da9da50 (the owner's trial build, its switches on), headless, 60 frames a second, 24 presses an action, two runs, both valid (load 8% at most, no other Godot process). Pad events down the game's own input path (method below). AMD Ryzen 7 9800X3D.

**From a press at a random moment (modelled, see below) to the frame that holds the first changed state being handed to the renderer, in ms** (run 1 / run 2):

| Action | Sim ticks to the change | Middle | 95th | Worst |
| :-- | :-- | --: | --: | --: |
| Guard (LB) | 1, every press | 14.5 / 12.0 | 20.6 / 20.8 | 35.0 / 21.3 |
| Dash (LT) | 1, every press | 10.6 / 10.8 | 18.2 / 18.2 | 20.2 / 25.6 |
| Strike (right stick flick) | 2 usually, 8 at worst | 29.1 / 30.6 | 40.2 / 46.8 | 124 / 121 |

- **Every one of the 144 presses changed the game's state.**
- **Guard and dash answer on the next tick.** The strike answers one tick later; the game's own press mark comes about 19 ms after its input handling.
- **One strike in each run took 8 ticks** (about 118 ms from input handling), and one of four did in the self-test. **Traced by Controls** (`../../controls/strike-latency.md`): it is the first strike, from range, where the lunge crouches 6 ticks before anything in the state moves; the game's cue and the crouch pose come on tick 2. The one-tick lag of every strike is the stick's settle tick. Both are by design.
- **So the 8-tick figure above understates the answer.** The probe now also reports the **first answer** (the changed state, or the game's `press_ack` or lunge cue if sooner). Self-tried 2026-12-02: strike tick 2 on 4 of 4. To be re-read in the next quiet slot; the table above is the old measure.
- **Against Controls' budget** (press to first visible reaction at most 50 ms before the display): **this record cannot settle it.** It stops before the frame is drawn, and a changed state is not proof of a changed picture. Guard and dash leave about 29 ms for the draw at the 95th; the strike leaves 3 to 10 ms.
- Not comparable with the October browser figures (other input, other path, other end point).
- Runs: `../runs/8da9da50/latency/`.

## The re-read with the first-answer measure (2026-12-02, second quiet window)

The same build (8da9da50, strike settle 1: **before** Game Design's settle 0), two runs of 24 presses an action, both valid (load 6% at most). **This supersedes the table above for "how soon does the game answer".**

**From a press at a random moment (modelled) to the frame with the first answer handed to the renderer, in ms** (run 1 / run 2):

| Action | Ticks to the answer | Middle | 95th | Worst |
| :-- | :-- | --: | --: | --: |
| Guard | 1, every press | 14.6 / 15.0 | 24.0 / 23.8 | 24.3 / 24.3 |
| Dash | 1, every press | 11.6 / 11.9 | 19.6 / 20.1 | 20.5 / 20.2 |
| Strike | **2, every press** | 31.1 / 29.8 | 38.7 / 38.8 | **39.1 / 39.5** |

- The 120 ms strike is gone from this measure: that press is answered on tick 2 by the lunge's cue (one in each run); the other 23 by the state and `press_ack` together.
- Against Controls' 50 ms before the display: the strike's worst leaves about 11 ms for the draw, which this record does not see.
- Runs: `../runs/8da9da50/latency/result-first-answer-run{1,2}.txt`.

## What this measures

`ocx_latency.gd` runs inside a COPY of the exported program (an `override.cfg` beside it loads it as an autoload, the way the Deck bench does; the program, the player's settings and saves are not touched). It starts a match (player one human, player two idle), claims player one's slot with a pad press, then presses each action 24 times: **guard** (LB held), **dash** (LT pulled) and **strike** (the right stick flicked right). The presses are pad events (`InputEventJoypadButton` / `InputEventJoypadMotion`, device 0) given to `Input.parse_input_event`, so they take the game's own `_input` path, the same one a real pad's events take after the operating system and the driver.

Per press it records, from `Time.get_ticks_usec()`:

- the game's input handling (the wait for the next frame's input flush);
- the first sim tick whose state differs (guard, dash and rush state, the press queue, the stick's velocity) and how many ticks after the press that is;
- the frame that ran that tick, at the end of its processing (what the renderer is handed next), or, with a window, `frame_pre_draw` and `frame_post_draw` of that frame;
- the game's own press mark (`press_ack` cue), where it gives one, and the **first answer**: the earlier of the changed state and the `press_ack` or lunge cue (a cue is the game's order to draw; the drawn pose itself is not read).

A real press lands at a random moment of the frame and waits 0 to one frame for the input flush. The probe gives its events at a frame boundary (each waits a whole frame), so it reports the stages **from the game's input handling on** (the same for any press) and then **a real press at a random moment**, with the wait replaced by a random one (fixed generator).

## What it does not see

The operating system, the pad's own polling and the driver (before the game sees the event); the display's refresh, the compositor and the panel (after the frame is submitted). A high-speed camera is the only measure of button to photon (Controls' phone checklist). **Headless nothing is drawn**: the frame loop runs at the paced rate (60 a second, standing in for the display) and the view update runs, but the draw and its cost are not timed. A drawn reading needs a window.

## Windowed, for a person (not run by Performance: the machine's rule is headless only)

The same file prints the extra lines (`frame_post_draw`) when it finds a display. A person starts the program as the Deck kit does and sends the file. Before this goes to a friend: the result holds only today's fields (Legal, RL-319), so the new fields (the stage lines above) go to Legal first; and it is its own download, never inside the testers' package. **Ruling (EP, 2026-12-01):** no windowed run on Orb's PC while Orb is away; whether to allow one is Orb's call. Until then the drawn half is a by-hand row for a person on a PC or a Deck, and any new result line goes to Legal through the EP.

## Commands

```
node docs/perf/latency/run-latency.mjs --game <exported program or its zip> --work <NEW scratch folder, no spaces> [--trials 24] [--pace 60] [--actions guard,dash,strike]
```

It runs through `tools/godot-run.sh --program` (data in the scratch folder), writes `<work>/orb-latency-result.txt` and `machine.txt`, and marks the run INVALID if the machine is loaded (load over 60% or 8 or more Godot processes, before or after): such a reading is not reported. `--selftest` takes 4 presses an action.
