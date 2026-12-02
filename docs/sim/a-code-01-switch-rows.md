# A-CODE-01: the switch rows still different between main and Orb's build (Simulation, 2026-12-01)

**The job** (`docs/production/next-jobs-2026-12-01.md`, Simulation 2): main holds the game Orb plays. List the rows still different, each with its owner and a plan.

## What differs

**Orb's build** is `node tools/desktop-local-build.mjs --trial`: main with every row of `tools/trial-switches.json` turned on. The latest is 8da9da50 (2026-12-01, `homework/Files/desktop/8da9da50-ORB-PRIVATE-switches/build-record.txt`): all 11 rows on, read back from the built program, and no `--feature` switches.

**Every other switch is the same in both.** `ui/data/features.json`'s other false switches (hiding, planet_map, swing, forms_live and the rest) are off in Orb's build too. The safety switches (`lock_reduce_flashing`, `testers_package`, `capture_hook`) are fixed by the build itself.

`node tools/trial-switches.mjs --check`: "11 row(s) fit this tree". So none of them has been turned on on main yet.

**Golden:** of the rows' files, the sim reads only the combat ones (`data/director/*`, `data/fight/*`). The audio, look and UI rows can land in any gate; the six combat rows move the golden and need a golden window.

## The rows

| Row | Owner | What it is | Golden | Plan (my proposal; the owner and Game Design decide) |
| :--- | :--- | :--- | :--- | :--- |
| `brawl_hits` | Audio | the new hit sounds | no | **Land when Orb's listening says yes** (A-AUDIO-03's sheet); drop or redo on a no. Any gate. |
| `music` | Audio | the first-pass music | no | **Same:** on Orb's listening yes. Any gate. |
| `look_profiles` | VFX | the one-aura trial (the Protagonist's look) | no (render only) | **Land when VFX's L13 (the aura's cost at Medium) reads within budget**, with the look gate and Orb's yes. Any gate. |
| `split_line_choice` | Camera and UI | the Settings row "Split screen" (Later, Standard, Sooner) | no | **Land now:** it's a player's own option. It defaults to today's split, so it changes no one's game until chosen. Any gate. |
| `dev_keys` | Rendering | the developer keys (N, T, Y, F2 to F11 and the rest) | no | **Not a gap: keep it out of main for good.** Accessibility C15 and M3 need it off in every package. Move it from the trial list to an owner-only `--feature dev_keys=on` of the owner-private build, so the list holds only rows meant to land. |
| `beam_trial` | Encounter | the beam you can read (brief 2) | **yes** | **Land with the combat trial set (below).** |
| `grab_charge` | Encounter | grab and charges (brief 1) | **yes** | **With the set.** |
| `landmark_swing` | Encounter | taking the fight to the city (brief 3) | **yes** | **With the set.** |
| `ballistic_shots` | Simulation | shots that fly and turn | **yes** | **With the set.** No design hold of its own that I know of; it could go first alone if Game Design wants it sooner. |
| `flee_rules` | Simulation (needs `ballistic_shots`) | running away costs (wind, turned back) | **yes** | **With the set.** F6's row was recast in Game Design's section 7. |
| `beam_segments` | Simulation (needs `beam_trial`) | the beam as a stream | **yes** | **Drop the row once `beamseg-trial` lands** (it's in the EP's gate s470). From then on the stream is on whenever `beam_trial` is, so the beam_trial row carries it, and a row of its own would only flip a test switch. Tools takes the row out in that landing. |

## The combat trial set

`beam_trial`, `grab_charge`, `landmark_swing`, `ballistic_shots`, `flee_rules`, and the stream with them: QA's "on" arm, the five that become six.

**Plan:** land them together in one golden window, once the on arm is in its bands. Today the blocker is length:
- after L4 300, Hard on is still about 50 s over (Game Design section 7 item 1);
- Game Design's lever waits on the split probe (Simulation's job 2, running now).

**What landing takes:**
1. The on arm's lever, ruled and built.
2. QA's six-switch read in band.
3. A golden window: Simulation certifies; parity and Rendering's 15.
4. Tools takes the rows out of `trial-switches.json` in the same landing.

**After it:** main is Orb's game, apart from the audio, look and UI rows, which land on their own owners' yes.
