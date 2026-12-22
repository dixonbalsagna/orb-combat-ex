# Parked: captions for a body hitting a building

UI & UX, 2026-12-21, base 8f7bffde2. Parked off: the lines only appear when `data/fight/meet.json` is on (it is off today), and only with Captions on.

## What the player sees

| What happens | Caption |
| :--- | :--- |
| A sent body glances off, goes through, bounces off or stops at a building | Building hit |
| A sent body ends up stuck in a building | Wall smash (it replaces "Building hit" if that line is up) |

Off the screen, the line adds the side, as the other captions do.

The two lines are read from the sim's `building_hit` event (its `text`: glance, through, embed, bounce, stop), not from a sound, because no embed sound exists yet. UI writes nothing to the sim.

## Patches

| Patch | Owner | sha1 |
| :--- | :--- | :--- |
| `body-captions.patch` | UI | 2652185c9d45 |
| `grant-tools-caption-events-schema.patch` | Tools | 299b22706549 |

Apply both together: the schema is closed, so the data fails validation without the grant.

## Words for Legal

None new. "Wall smash" and "Building hit" were cleared in RL-462.

## Gates

| Gate | Result |
| :--- | :--- |
| `node tools/validate.js --self-test`, then `validate.js` | 10,819 of 10,819; 372 files, 0 errors |
| `tools/l10n/pseudo.mjs --check` | current |
| hud_check, the caption rules only | 86 checks, 0 failed |
| hud_check, full, plain | **stopped at its 25-minute limit** (17 to 32 Godot jobs on the PC). No failure printed up to and including the bridge check; the last groups (sim untouched, switches on, horde real start, partner view) did not run |
| hud_check, Orb's state | **not run**, held for the EP's call |
| frame_cost_check | **not run**: a timing taken on a full PC is invalid |

**The long run (2026-12-21), all the next-copy parks and `up-partner-picture` together:** main's state passed `hud_check`, `frame_cost_check` (on its second go: the first failed one wall-clock row on a full PC), the LAN cards check and its negative control, pane, text size, loading, overflow and D-pad. Orb's state passed the same but the negative control and overflow, which were not run there; its three `hud_check` rows that failed are the remap screen under `up-partner-picture`, fixed by `remap-partner-view`.
