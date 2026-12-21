# CI fix: the Light offer's question moves out of the wound-card words

**Why CI is red.** `tools/l10n/overflow_check.gd` lays out every `terms.json` `card.*` word as a wound-card title. `card.light_ask` ("This computer is running the game slowly. Use the Light setup?") is the pause card's question, not a wound card, so it was measured against a card it never appears on and failed at five sizes, in English (5 new overflows).

**Fix.** The question is `prompt.pause_light_ask`, next to `pause_quit_ask`, which the Quit question already uses. `ui/widgets/ui_pause.gd` reads it from there (two places); the words are the same, and Legal's cleared line (RL-460) is unchanged. `light_yes`, `light_no` and `light_chosen` stay in `card.*` (they fit). The pseudo-locale is regenerated.

**Checked** on a scratch tree of main 5d048bdfa: before, `OVERFLOW: 5 failed`; after, `OVERFLOW: 0 failed` (39 recorded, 39 found, 0 new); `pseudo.mjs --check` current; `hud_check` 9,334 checks, 0 failed. The patch is LF and applies to main.
