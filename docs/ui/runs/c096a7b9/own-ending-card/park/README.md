# own-ending-card: what UI does when your own full-charge blow can end it

| Patch | sha1 | Owner |
| :--- | :--- | :--- |
| `own-ending-card.patch` | `910b7efa7846` | UI |
| `grant-tools-schema.patch` | `cba4274ce8b1` | Tools: two optional fields (`text_own_ending` in How to play, `over_card` in the hints data) |

**Order:** after `pile-on-players` (all three patches) and `orb-state-rows`; `end-from-state` is already in. Apply the two one at a time. Tested on `4309a8968` with those in front.

Behind Encounter's `ownEnding.enabled`; with it off nothing on screen changes. It can land before Encounter's code: the card waits for the cue, and `DirExchange.ownKo` is only asked for when the sim has it.

## What it does

- **Card:** on the cue `own_ending` "open", the opened fighter's NEARLY BEATEN card says "A finishing move can end it. So can a fully charged blow." No card for the opener. Where that line would take more than four rows (a longer language, a narrow screen), the card says "A finisher or a full charge can end it." instead.
- **How to play:** the brink line says so whenever the switch is on.
- **Match-over card:** 2 s after the body lands, 11 s after the K.O. at the latest (both in `ui/data/hints.json`), timed from the state. Every other ending keeps 3 s. In 2v2 the first one out opens no card. No skipping press.

## Checks

`hud_check` 9,216 checks, 0 failed; `overflow_check` 39 of 39 recorded, 0 new; `text_size_check` 2,702, 0 failed (`runs/`). On main's data with the whole stack, not in Orb's full state.

**The five overflows the gate found.** The line's key did not end in `_sub`, so the check measured it as a card title, which never wraps the way the card draws it. It is now `card.brink_sub` and measured as drawn: English fits everywhere. The longer test language still overran at 1024x576, 390x844 and 360x640 (5 or 6 rows), which the shorter line fixes (3 rows). Nothing was added to the known list.

## Not proved yet

- **Nothing here has met Encounter's code.** The rows send the cue by hand and set the flag on the HUD directly. The first run with Encounter's patch in should play a real own ending and check that the card's line changes and the match-over card waits.
