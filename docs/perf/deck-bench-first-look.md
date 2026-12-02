# Deck bench: the first look on a real screen

For Orb or Orb 2, once, before any friend gets the bench (Legal RL-319, condition 5). About 25 minutes.

**Safety:** the game flashes. If you or anyone in your household has photosensitive epilepsy, don't do this. You can stop at any time: look away first, then Steam button, **Exit game**.

## You need

- A Steam Deck. A Linux PC with a screen and a controller can check rows 1 to 9 (leave 10 and 11 blank), but **a PC run is not a Deck reading**: it can't say whether 30 are held on the Deck. Docked play (the Deck on a TV) is not part of this look.
- When you add the bench to Steam, **leave the controller layout Steam gives it as it is** (its default), so rows 9 to 11 test the bench and not a layout someone changed.
- The game's Linux package, `orb-combat-ex-linux-x86_64.tar.gz`, unpacked.
- The bench, `orb-deck-bench.tar.gz`, unpacked **inside** the game folder.
- In Desktop Mode: right-click `run-bench.sh`, **Add to Steam**. Then start it from Game Mode. (On a Linux PC without Steam, run `run-bench.sh`; rows 10 and 11 need Steam, so leave them blank there.)

## Write down first (in your message; the bench doesn't record these)

They change what the reading means. None is a name.

1. Which Deck: the 7 inch screen (the first model, 60 Hz at most) or the 7.4 inch OLED screen (up to 90 Hz).
2. The SteamOS version (Steam button, Settings, System).
3. Plugged in or on battery.
4. In Steam's quick menu (the "..." button), under Performance: the frame limit, the refresh rate, and whether the power limit (TDP limit) was changed from its default.
5. Whether the Deck had just been playing something heavy (yes or no).

## Run 1: let it finish (about 10 minutes)

| # | Do | Look for | Yes / No |
| --: | :-- | :-- | :-- |
| 1 | Start the bench. Close the How to play card if one is up. | The bench's own words are at the top left. They don't cover any of the game's words or buttons. | |
| 2 | Choose **Against the computer** (A). | The whole warning ("Read this first") can be read. The bench's words don't touch it. **I understand, start** is visible. | |
| 3 | Choose **I understand, start** (A). Press nothing else. | The top left now says "BENCH: running. Press nothing unless you want to stop." It doesn't hide anything you need. | |
| 4 | Wait. | The match plays by itself. It starts over twice along the way; that is the bench. | |
| 5 | Wait. | It says it is done, closes, opens once more by itself, and closes again. | |
| 6 | In Desktop Mode, open `orb-bench-result.txt` in the bench folder. | No line says STOPPED. No name, account or folder path. | |
| 7 | Look in the bench folder. | No folder whose name starts with `work.` is left. | |

**Keep this file** and send it to the team: it is the first real Deck reading. (The next runs overwrite it, so copy it out first.)

**If you can, do run 1 a second time** (same settings, same day) and keep that file too. One file is one number; two files show how much a run varies, and without that a result near the line can't be called either way. (On a PC the same two runs can show the spread, but not a Deck's number.)

## Sound (Audio and Music; optional, after run 1, about 5 minutes)

Start the game from Game Mode (not the bench, which asks you to press nothing), choose **Against the computer**, and let the match play. These four rows are for that (`docs/audio/desktop-sound.md`).

| # | Do | Look for | Yes / No |
| --: | :-- | :-- | :-- |
| S1 | Listen through the Deck's own speakers for a minute. | Hits, a beam and the wind come out of the speakers. Nothing crackles or stutters. | |
| S2 | Plug in headphones (or pair Bluetooth ones) in the middle of the match. | The sound moves to them and carries on; nothing loud and sudden. | |
| S3 | Press the Deck's volume buttons. | The sound gets louder and quieter; at the lowest it is silent. | |
| S4 | Put the Deck to sleep for a minute and wake it. | The sound comes back. | |

## Runs 2 to 4: stopping

After each, **wait 30 seconds**. Nothing may open again.

| # | Do | Look for | Yes / No |
| --: | :-- | :-- | :-- |
| 8 | **Quit at the warning.** Start the bench, choose Against the computer, then **B** (back), **Quit**, **Close the game**. | The game closes and stays closed. | |
| 9 | **Quit from pause.** Start the bench, choose Start as in run 1, wait until the fighters are moving, press the **menu button**, then **Quit**, **Close the game**. | The pause menu appears (the menu button must not do anything else). The game closes and stays closed. | |
| 10 | **Steam's way out.** Start the bench, wait until the fighters are moving, **Steam button**, **Exit game**. | The game closes and stays closed. | |
| 11 | **Steam's way out, at the warning.** Start the bench, and at the warning: **Steam button**, **Exit game**. | The game closes and stays closed. | |

A `work.` folder left after runs 10 or 11 is allowed (delete it). Note if you see one.

## What to send back

The number of any row that is **No**, with a few words on what you saw, and the result file from run 1.
