# ADR 0018: the flash check is the last gate before a public release, not a gate for every copy

Status: accepted (Orb, 2026-12-26). Replaces the flashing pass line for Orb's, Orb 2's and trusted friends' copies (docs/legal/flash-reading-rulings.md, section 10).

## Context

Copies for Orb had to read three flashes a second or fewer on our strictest counts. The limit itself is real: [WCAG 2.3.1](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html), [ITU-R BT.1702-3](https://www.itu.int/dms_pubrec/itu-r/rec/bt/R-REC-BT.1702-3-202311-I!!PDF-E.pdf) and [Xbox Accessibility Guideline 118](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/118). But our counts judge every point of the picture alone, so bodies and scenery crossing it add up as flashes. The maker of the Harding analyser says it looks for transitions [after compensation for motion and noise](https://www.hardingfpa.com/technical-support/how-to-interpret-hardingfpa-results/), and BT.1702-3's example framework (Annex 3) does the same. Our Research team said so on 2026-12-01 (docs/research/flash-standards-read.md).

An outside reading, 2026-12-26: EA's IRIS 1.1.0, its own settings with the pattern test on, over 13 of our 60-a-second recordings (Pile-On brawls, a house breaking at night, hard throws on savanna and beach, a beam struggle and its end, lone signature beams). All 13 pass, with nothing past one brightness change in a second. Two controls behaved: a made-up 10-a-second strobe fails, one white flash passes. Its limits: it judges the average of the whole picture, so it can miss flashing in a small area, and its maker says it certifies nothing. No professional analyser has read the game.

## Decision

1. No copy for Orb, Orb 2 or a trusted friend waits for a flash count.
2. A proper outside check is the last step before the game goes on Steam or any other public store or site. Any professional test costs money, so Orb decides then.
3. Copies for friends carry a short seizure warning.
4. Common sense while we build: no full-screen strobing, and Reduce flashing stays on by default.
5. Our own counters stay in the repo as tools. A high count is a hint, never a hold.

## Consequences

The calmer ground, houses and waterlines already made stay, because they look fine. The wider Pile-On view and darker houses are dropped. Mends that only served the strict count stop.
