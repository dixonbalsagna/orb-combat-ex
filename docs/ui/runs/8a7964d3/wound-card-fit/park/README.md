# The finishing-move line on the wound card (UI, 2026-12-12)

**`wound-card-fit.patch`** (UI's files): `ui/widgets/ui_cards.gd`, `ui/tools/hud_check.gd`, two lines in `docs/ui/hud-spec.md`.
**`grant-accessibility.patch`** (Accessibility's files, for the EP to pass on): `tools/l10n/overflow_check.gd` and `overflow_known.json`. Land both together: the check fails if a fixed line stays listed, and, unchanged, it cannot see the fix.

No words changed; nothing drawn smaller than the smallest text.

## What was wrong (more than the check showed)

A card's second line ("A finishing move can end it.", and LAST STAND's "Free signature") was drawn **on one line, with no width test**. It ran past the card:

| Size | English | Longer text |
|---|---|---|
| 1024 by 576 and smaller | past the card | past the card |
| 1280 by 720, 1920 by 1080 | fits | past the card |

`overflow_check` measured those words as a card **title** (wrapped to two lines), which is not how they are drawn, so it passed 1280 by 720 and 1920 by 1080.

## The fix

The second line wraps at its own size where it does not fit, and the card grows downward in its column, away from the fighters. The glyph keeps its size. **A line that fits is drawn as before.**

**One cost, and the rule for it** (the EP's and Accessibility's yes). Where two cards no longer fit above the column's foot, **the card with the finisher warning (NEARLY BEATEN) goes on top and the other wound card gives way** while it shows. That happens in longer text at 1024 by 576 (the ARMS: BROKEN card in the stills), with two wrapped cards in longer text at 1280 by 720 to 1920 by 1080, and on a phone held sideways. The wound itself still reads on the fighter.

**Changed from the first park.** It put the *taller* card on top, so a wrapped RATTLED list could push the warning out (in longer text at 1280 by 720 with the game's own words, not only in a made-up case). Order is now by the card (`key == "brink"`), not by height. With no warning among them, the hub's order stands.

A phone held upright shows one card a side, as before: which one is the hub's choice, and this patch does not change it.

## Stills (before / after; English and longer text; fighters cropped out)

- `img/wound-card-1024x576.png`
- `img/wound-card-1280x720.png`

From a scratch web build of the HUD demo with the two cards held up. Taken before the order change, which draws these four cases the same.

## Checks

- `hud_check`: **9,131 checks, 0 failed**, no script errors (9,087 before, plus 44). The new rows are `_card_second_line_rules` (six sizes, English and longer text, two cards in both orders) and `_card_warning_first_rules` (a one-line warning under a three-line RATTLED list, and both wrapped in longer text, each in both orders).
- On main, 10 of the 36 line rows fail (`runs/rows-main.txt`). On the first park, 5 of the 8 warning rows fail (`runs/rows-first-park.txt`).
- `overflow_check` with the grant: 41 recorded, 41 found, 0 new, 0 fixed and still listed. The four lines taken off: "A finishing move can end it." at 1024x576, 360x640 and 390x844, and "Free signature, 9 s" at 360x640.
- The check now lays a second line out with the card's own `UiCards.plan`, so the two cannot drift.
