# Horde mode: the words

Owner: Narrative and Fighter Identity. Version 1, 2026-12-06. **Drafts for Orb to mark; Legal screens them after me.** From the EP's brief for the first size (`docs/design/horde-first-size.md`, section 3 and 5). Plain words, in the voice of the existing menu and match-over card (`ui/data/modes.json`, `ui/data/terms.json`). Nothing here is in `ui/data` yet.

**Limits I wrote to** (the longest existing line of each kind; UI to confirm or give me the real numbers): mode label 24 characters, mode detail 66, banner 20, card headline 28, card line 44. A `{name}` or `{n}` counts as about 8 characters. Each line is checked against them below.

**The rules kept:** "knocked out" and "down", never a death word (none of kill, dead, death, die, slain, wiped, survive, casualty appears); a downed partner shares the win; no fighter or place name typed in (the card reads `{name}`); no franchise phrase.

## 1. The name on the mode list (Orb picks)

| Option | Chars | Why | Watch for |
|---|---:|---|---|
| **A. Swarm** (my pick) | 5 | One plain word that says what it is: many small ones at once. Fits the row and the card's headline | A common game word; Legal to screen |
| B. Pile-On | 7 | A brawl word for everyone piling in on one | Reads a little comic, and negative to some |
| C. Wave Run | 8 | Says the structure (a run of waves) and matches the banner | Plain, a little flat |

**Please change "Horde".** It is the working name today (`ui/data/modes.json`), but "Horde" is also the name of a well-known mode in a shooter and of a faction in a large online game. A mode name that matches another game's mode is the kind of thing Legal screens, so I would not keep it.

## 2. The one-line description (on the mode's row)

> Clear eight waves of weaker fighters, alone or with a friend. (61 of 66)

It replaces "You and a friend against waves of weaker fighters." (which hides that it can be played alone, and says nothing of eight). If waves change in a bigger size, the number moves with the data.

## 3. The wave banner

| When | Words | Chars |
|---|---|---:|
| Each wave begins | **WAVE {n} OF 8** | 13 |
| The last wave begins | **LAST WAVE** | 9 |
| A break begins (after waves 1 to 7) | **WAVE {n} CLEARED** | 16 |

Capitals, like the other banners ("NEARLY BEATEN"). Nothing says how many are left to beat; the banner only says where you are. "WAVE {n} CLEARED" is the one UI's first-five-small park shows at the start of each break (Legal RL-410). After the eighth wave there is no break: the result card's "Wave 8 cleared" takes its place (section 4).

## 4. The result card for each ending

The card's other lines (the time, hits taken for each player, the town's buildings and craters) stay as they are. These are the **headline** (the result) and **one line** under it.

| Ending | Headline | Line under it |
|---|---|---|
| **Wave 8 cleared, one player** | Wave 8 cleared (14) | You cleared all eight waves. (28) |
| **Wave 8 cleared, two players, both up** | Wave 8 cleared (14) | You cleared all eight together. (31) |
| **Wave 8 cleared, one of two down at the end** | Wave 8 cleared (14) | {name} was down, and shares the win. (about 44) |
| **Everyone down, one player** | Down in wave {n} (16) | You were down before the wave ended. (36) |
| **Everyone down, two players** | Down in wave {n} (16) | Both of you were down in wave {n}. (about 34) |
| **The 12:00 backstop** | Time (4) | Twelve minutes are up. The run stops here. (42) |

- **"Down in wave {n}"** is the design's own wording.
- **The backstop** is for a run that has stalled, so the line is flat and says plainly that it ends; it is not a loss and it is not a win.
- **A partner who is down at the end still wins,** and the line says so by name, so it never looks like a loss to the one who was down.
- **Held, not for now:** "Knocked out: {n}" (16). It ships off until Orb's question 7 and Legal's reading of the words (`result.felled` is false in the design). It is written so it can be switched on without a rewrite.

## 5. For Legal and for Orb

- **Legal:** read the headlines and lines for any word that could be taken as a death word or as scoring harm (none, by my check: "down", "knocked out", "cleared", "done"); screen the three names; say whether the mode label "Horde" has to change.
- **Orb:** pick the name (A, B or C, or your own), and say whether the cleared card should say more than it does (a "well done" line is easy to add; I kept it plain, and a downed partner never reads as the one who lost).

**The word is "break"** (Narrative, 2026-12-18; Legal RL-413): the pause between waves is always called a break, never a rest, on the banner, the Pile-On page and QA's guide. "Rest" is also a noun for "the remainder" ("the rest of the wave"), so it can mislead a first-time reader.
