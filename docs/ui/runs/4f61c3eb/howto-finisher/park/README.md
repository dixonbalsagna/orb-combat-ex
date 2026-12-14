# howto-finisher: two lines that weren't true

`howto-finisher.patch`, sha1 `7d54c298c7a8`, cut on `4f61c3eb5`. UI files only. No new words.

## What changed

The How to play page "Reading the fight" loses both of its finishing-move lines:

- Fuller screen: "Finishing-move rings: hold or slip. Guard a launch, dodge a close-up attack, press to answer a beam."
- Quiet screen: "Against a finishing move: guard a launch, dodge a close-up attack, press to answer a beam."

The rings are never drawn, and no press counts while a finisher plays (`docs/design/rulings-2026-12-13.md` section 2). `localization/pseudo/ui/data/howto.json` is regenerated. One row added to `hud_check`: neither text says a press answers a finishing move.

## Checks

- `img/`: the page at 1280 by 720 in both texts, from a web build (the card only). Both lay out cleanly.
- `hud_check` 9,184, 0 failed. `text_size_check` 2,702, 0 failed. `overflow_check` 39 of 39, 0 new. Data validation 0 errors.

## Does anything else tell a player to press during a finisher?

Nothing that shows in the game today.

| Where | What it says or does | Shown? |
| :--- | :--- | :--- |
| The finisher panel (`ui/widgets/ui_reads.gd`, `ui/data/reads.json` `finisher_counter`, `ui/data/stances.json` `_counters`) | "FINISHER: …" with the answer: Guard, Dodge or press | No: it needs a `kind` on `finisher_start`, and the sim sends none |
| Guided first match hint b8 (`ui/data/reads.json`, `data/narrative/hints_fix.json`) | "A finisher is coming. Guard, dodge or attack to answer it." | No: there is no tutorial |
| The finisher's rings | press prompts | No: nothing sends `struggle_open`, and the quiet screen draws no rings |
| Loading screen, captions, control hints, rumble | nothing about answering a finisher | |

**The first two would start saying it again** if a `kind` were ever sent or the tutorial built. Whoever does either needs these lines.

Two neighbours that don't tell anyone to press, left as they are:

- The same page: "Watch your rival: their stance and their finishing move." With nothing to do about the move, the second half says less than it did.
- Settings, "Show prompts" help: "Button prompts on the parry ring, the finisher rings and under your nameplate." It names rings that are never drawn.

`docs/ui/orb-words-sheet.md` row 42 still quotes the cut line, and `docs/ui/strings.md` (generated) will catch up at its next run.
