# Ruling: Hit pause (`hitstop_scale`) is not a view setting (checklist row M7)

Accessibility, 2026-12-02. Checked on main 3c7752c6.

## What I found

- The pause after a blow is **the sim's clock**, not the picture. `sim/core/clock.gd`: every hit-stop goes through `SimClock.hold`, and `S.dirS.stop` holds the whole sim. `sim/core/hitstop.gd` sets its length in ticks and keeps a budget over a ten-second window. It is part of the match state, so it is part of replays, rollback and the golden.
- The saved option `hitstop_scale` (0.5 to 1.0) is read by nothing, and its row is hidden. `ui/data/options.json` calls it "Controls' accessibility option".

## Ruling

**Do not wire it as a view setting.** A shorter hit pause is a shorter freeze in the sim: it changes when the next press lands, what the director does and therefore who wins. Anything view-only could only change how the frozen picture looks, which is not what the setting promises.

**What serves the players it was meant for already exists:** Camera shake (down to none), Reduced motion, Panel cut-ins off and the calmer Launch camera choices. A frozen picture is the calmest moment on the screen, so shortening it is not a comfort win.

**If Orb wants it anyway, it is a gameplay assist,** not an option: a match-setup value beside `S.hitstopOn` (for example `hitstopScale`), applied where `SimHitstop` turns a weight into ticks, whole ticks, with the decisive and KO holds left alone; recorded in the match settings and the replay header; the same for both fighters; offered in solo, co-op and training; versus by setup only. That work is Simulation's (about M, with a golden that moves only when the value is not 1) and Game Design rules the floors. I do not recommend it for the alpha.

## Follow-up (small)

UI: remove `hitstop_scale` from `ui/data/options.json`, `settings.json` (`hidden`) and `ui_hud.gd`, or leave it hidden with its note changed to point here. Nothing a player sees changes either way, so it can wait.

Checklist: M7 is marked **N/A (ruled)** and leaves the list of blockers.
