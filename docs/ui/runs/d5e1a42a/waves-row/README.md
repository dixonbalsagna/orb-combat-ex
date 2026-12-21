# Parked: the host's Waves row

UI & UX, 2026-12-20, from Game Design's `rulings-2026-12-20.md` section 4. **Lands after `aura-step`** (its words sit on the line after that patch's). Shows nothing until Encounter's `play.hostWaves` is in `data/fight/horde.json`. The page: `docs/ui/waves-row.md` (in the patch).

## The patch (`git -c core.autocrlf=false apply --whitespace=nowarn`; 0 CR)

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `waves-row.patch` | UI | the row on the solo Pile-On and Host pages, the joiner's card, the result card's line, the run's total in the banner; checks; pseudo-locale | c510bc5081f9 |

It applies with `aura-step/grant-netcode-cards-after-aura.patch` in either order, and with the earlier UI parks.

## Gates

| Gate | Result |
| :--- | :--- |
| `ui/tools/hud_check.gd` | 9,270 checks, 0 failed |
| `ui/tools/frame_cost_check.gd` | 14 checks, 0 failed |
| `node tools/validate.js` | 0 errors |
| Data job (41 steps) | one step fails, the same one main's copy fails in a scratch tree (`check-scripts-table`, untracked files) |

Not run: a still of the page, Orb's state, a real pad.

## What the others do

- **Rendering (host):** pass `waves` (1 to 12) from the menu's choices to the match. **Netcode:** send it in the setup and hash, and give the joiner `match_info.waves`. **Encounter:** `play.hostWaves`, read the count, and hold the run's total in `S.horde.count`.
- **Legal, Narrative:** "Waves"; "Waves cleared: {n} of {total}".

One change to a page's look: at 1280 by 720 the two-player Pile-On setup has no room for one more row, so there the "Set up your match" heading goes.
