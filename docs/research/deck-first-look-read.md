# The Deck's first look: what it can and can't prove

Research & Prototyping, 2026-12-01, for next-jobs Research 1. Supports X-24 (30 fps held on the Deck, 40 the aim) and X-26 (loading). Read against Performance's checklist (`docs/perf/deck-bench-first-look.md`), the bench record (`docs/perf/deck-bench-2026-11-30.md`), the bench script (`docs/perf/deck/kit/run-bench.sh`), Legal's RL-319 and Valve's published Deck review criteria.

**In short:** the first look proves the bench is fit to hand to a friend: its words clear of the game's, the four ways out, and a clean file. On top of that it gives **one reading, on one Deck, in a state nobody writes down.** That is what A2 asks for (X-24's "first real reading"), and no more: it can't pass or fail X-24 or X-26, and five things that move the reading go unrecorded.

## What it can prove

| What | Rows | For |
| :--- | :---: | :--- |
| The bench's words sit clear of the game's words and of the whole warning, on a real 1280x800 screen | 1-3 | RL-319 condition 5 |
| Each of the four ways out closes the game, and nothing reopens | 8-11 | RL-319 |
| The file has no STOPPED line, no name or path, and no `work.` folder is left | 6, 7 | RL-319 |
| One seeded computer match (seed 12345): up to 5 minutes as played, and its first 2 minutes with screen sync off | 4, 5 | X-24, a first reading |
| One first start with empty data, settings and cache folders (`run-bench.sh` line 43), and one later start reusing what the first left | 4, 5 | X-26, one reading for each proposed limit |

## What it can't prove

- **A spread.** One full run is one number. Nobody knows yet how far two runs of the same seed differ, so a reading near the line (1 frame in 100 over 34 ms) can't be called either way.
- **The game beyond one match.** One planet, one pairing, the computer's own choices, no human input, no second player, nothing past 5 minutes (Orb's matches run 5 or more). The file doesn't say *which* stretch was slow or what was on screen then, so a bad reading wouldn't say what to fix.
- **The Deck's state.** The file doesn't record which Deck (the LCD model or the OLED model, with different screens and refresh rates), the frame-limit and refresh settings in Steam's quick menu, a lowered power limit, battery or charger, or whether it had just been working hard. One review found no throttling under load, so settings may matter more than warmth, but nobody has measured our game.
- **A Deck at all, on the PC route.** The checklist allows "a Linux PC with a screen and a controller". That run still proves the RL-319 rows, apart from 10 and 11, but gives no Deck reading.
- **A later start after real use.** The later start reuses one match's caches. It can't show a start after weeks of play or after an update. As far as I know, Steam's shader pre-caching serves Vulkan games, and our Compatibility renderer is OpenGL, so a player's first start is as cold as the bench's. Performance should confirm that.
- **The controls a release would have.** "Add to Steam" gives the bench a shortcut with whatever layout Steam assigns to shortcuts. Rows 9-11 prove the ways out under *that* layout. Valve's Verified review also asks that the default layout reach all content, with no setup, matching button pictures and the on-screen keyboard for text. The first look tests none of that, because nobody presses anything during the match.
- **Legibility.** Rows 1-3 check overlap, not size. Valve's review asks that no text be under **9 pixels tall at 1280x800** and recommends 12. Nobody has measured our smallest text at that size. That's UI's and Accessibility's row, not the first look's.
- **Docked play, sleep and resume, sound, a friend's own Deck and SteamOS version.** None is in the first look. Docked play and sleep aren't in Valve's review either.

## Questions the checklist leaves open, for Performance

1. **Record the state.** Add a few lines to fill in by hand (Deck model, SteamOS version, charger or battery, frame limit and refresh rate, power limit if changed, "just used: yes or no"), or have the bench read what it can itself. None of these is a name, but RL-319 governs what the file holds, so Legal should see any new line.
2. **Measure the spread first, on the PC.** Two runs of seed 12345 on Orb's PC say how wide the spread is before anyone reads the Deck's one number against the line. Better still, ask for two full runs on the Deck.
3. **Name the worst stretch.** Can the file give the second with the worst frames and a few words on what was happening (level, a beam, craters so far)?
4. **Confirm the cold start.** Does the Compatibility renderer's shader cache on Linux live under the bench's own folders? If so, the first start is truly cold and the later start truly warm.
5. **Say what a PC run is worth.** A line in the checklist: a Linux PC run passes the RL-319 rows (not 10 or 11) and gives no X-24 reading.
6. **Fix the layout.** Add "use Steam's default layout for the shortcut" to the list of what you need, so row 9 tests the bench and not a layout someone changed.
7. **Leave docked play out,** and note it as untested.
