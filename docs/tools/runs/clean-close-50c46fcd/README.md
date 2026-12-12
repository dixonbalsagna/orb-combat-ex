# Does the built game crash when it is closed? (Tools, 2026-12-12)

**No, headless. Every quit of Orb's build `50c46fcd` that ran to its end exited 0 (9 of 9), and a plain export of main `7f6ee8df1` in Orb's state did too (3 of 3).** Settings and reports were on disk after each. What a real window, graphics card and sound device do at close was **not** tested.

## Runs

The shipped program, unzipped into scratch (zip checksum checked), headless, one at a time, below normal priority, with every data folder moved off the real ones.

| Build | How it was closed | Match before it | Exit |
| :--- | :--- | :--- | ---: |
| `50c46fcd` | the engine's own `--quit-after` (nothing of ours added) | none | 0 |
| `50c46fcd` | the game's scripted `--frames` quit (nothing added) | none | 0 |
| `50c46fcd` | menu: Quit, Close the game | none | 0 |
| `50c46fcd` | the window's close (the X button's signal) | none | 0 |
| `50c46fcd` | Main menu, Quit, Close the game | Pile-On, 30 s | 0 |
| `50c46fcd` | pause list: Quit, Close the game | Pile-On, 30 s | 0 |
| `50c46fcd` | the window's close, mid-match | Pile-On, 30 s | 0 |
| `50c46fcd` | the window's close, mid-match | Pile-On, 240 s | 0 |
| `50c46fcd` | Main menu, Quit, Close the game | against the computer, 240 s | 0 |
| main `7f6ee8df1` | menu: Quit, Close the game | none | 0 |
| main `7f6ee8df1` | Main menu, Quit, Close the game | Pile-On, 30 s | 0 |
| main `7f6ee8df1` | the window's close, mid-match | Pile-On, 240 s | 0 |

One more run has no result: a one-on-one "to a knockout" had not reached one after 300 s, and **my own time limit killed it** (its exit 1 and its left-over marker are from that).

## Saved before or after?

- **Settings are written the moment they change** (`ui_hud.settings_set` writes `user://ui_prefs.json` at once), so a crash at close could not lose them. In every probe run the changed setting was in the file afterwards.
- **Reports** are written when saved; each run with a match saved one, and it was there afterwards.
- **The "closed properly" marker** was gone after every run that closed. The game removes it as its scene closes, before the engine tears itself down.

## What Windows shows the player

**Nothing to show: there was no crash.** If there were one in a windowed close, **headless can't tell**: it has no window, and its graphics and sound drivers are stand-ins, so their shutdown never runs. Two things were read, both weak:

- Orb's real data folder holds **no left-over run marker**, so the last run of a built program there reached the game's own close. It says nothing about the engine's teardown after that.
- Windows' Application log has no crash entry naming the game in 30 days. The log holds only one crash of any program in that time, and Godot has its own crash handler, so this proves little.

**To settle the windowed case:** Orb closing the game and saying whether anything appeared.

## Performance's exit 139

Their programs were scratch exports with timing hooks and a bot driver (`docs/perf/tools/pileon-chase/`). Neither Orb's build nor a plain export of the same main commit crashes, so the difference is in what the hooks or driver add. **Which part, I did not test.** Older builds were not run: the brief asked for that only if the current one failed.

## Files

- `results.json`: each run's exit code, time, marker, setting and report.
- `run.mjs.txt`: the harness (`node run.mjs <repo> <program.exe> <out folder> <label> <scenario>`).
- `close_probe.gd.txt`: the autoload an `override.cfg` beside the program adds. It extends `qa/smoke/modes_probe.gd`, copied next to it, so the menus are pressed with pad events as QA's smoke does. The program and its pack are untouched.

Orb's real data folder was listed before and after: unchanged. No window was opened, the network page was never entered, and nothing of mine is running.
