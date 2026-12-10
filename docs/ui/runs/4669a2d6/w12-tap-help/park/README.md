# w12-tap-help (UI & UX, 2026-12-10): the Target tap help line

Parked, not landed. Words only. **Apply one of the two patches, not both.**

| Patch | sha1 | Help line |
| :--- | :--- | :--- |
| `w12-tap-help.patch` (the brief's suggestion) | 59a8b2055640 | "A short tap on your controller when your target changes to another enemy. Off turns it off." |
| `w12-tap-help-alt.patch` (**recommended**) | 4bdda6136936 | "Your controller may give a short tap when your target changes to another enemy. Off turns it off." |

Each changes 4 files: `ui/data/options.json`, `localization/pseudo/ui/data/options.json`, `docs/ui/strings.md` (regenerated, LF), `docs/ui/target-tap-row.md`. Player two's help is unchanged and still reads right under either: "The same for player two when two people play. Player one's is the one above."

## Why there are two

The brief asks for a line saying the tap comes whenever the target changes from one enemy to another, however it happened. That is not what happens: when **your own blow** knocks your target down and you move on to the next one, there is **no tap** (`docs/controls/target-tap.md`, `fall` with `own` 1; the feel spec's table: about 685 times in 20,000 ticks of Encounter's runs, so it is the most common change of all). The tap's rate limits (one in 30 ticks, two in 60) can drop others, and a keyboard has none.

The first patch is the brief's line. It is true for pointing and for someone else's knock-out, and wrong after your own. The second says "may": true in every case, and it promises neither the tap nor its absence.

## Proof

`runs/checks.txt`. The first patch: `hud_check` 8984 checks, 0 failed; `text_size_check` 2702, 0 failed; pseudo current; content screen exit 0; 0 CR. The second: the 9 Target tap rows, `text_size_check`, pseudo, validate and content screen; not the full `hud_check`.
