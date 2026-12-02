# Press-to-picture latency on the exported desktop program (A-CONTROLS-08)

Performance and Platform, 2026-12-01. **Built and tried headless for a few presses; not read yet** (it needs a quiet PC for about 5 minutes: the EP's slot). The old record (`../input-latency-2026-10-22.md`) timed the browser build with keyboard presses before the right-stick scheme. Nothing timed a pad or the desktop program.

## What this measures

`ocx_latency.gd` runs inside a COPY of the exported program (an `override.cfg` beside it loads it as an autoload, the way the Deck bench does; the program, the player's settings and saves are not touched). It starts a match (player one human, player two idle), claims player one's slot with a pad press, then presses each action 24 times: **guard** (LB held), **dash** (LT pulled) and **strike** (the right stick flicked right). The presses are pad events (`InputEventJoypadButton` / `InputEventJoypadMotion`, device 0) given to `Input.parse_input_event`, so they take the game's own `_input` path, the same one a real pad's events take after the operating system and the driver.

Per press it records, from `Time.get_ticks_usec()`:

- the game's input handling (the wait for the next frame's input flush);
- the first sim tick whose state differs (guard, dash and rush state, the press queue, the stick's velocity) and how many ticks after the press that is;
- the frame that ran that tick, at the end of its processing (what the renderer is handed next), or, with a window, `frame_pre_draw` and `frame_post_draw` of that frame;
- the game's own press mark (`press_ack` cue), where it gives one.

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
