# Parked: the attack-speed switch (Part D)

Combat, 21 December 2026. The why and the numbers are in `docs/combat/game-speed.md`. One match-wide choice: today's enemy attacks in Pile-On, or slower ones. It copies the path of the host's wave count.

## The patch

`game-speed.patch` (sha1 33fa2a713df9, 13 files, no carriage returns), cut from a42d9e175; it still applies on de76ebe78. Apply with `git -c core.autocrlf=false apply --whitespace=nowarn`. It's one patch because the data and its schema have to land together.

| Owner | File | What |
| :--- | :--- | :--- |
| Simulation | `sim/core/horde.gd`, `sim.gd`, `state.gd` | A setup's `"pace"` names a set; while that match is stepped, `SimHorde.data()` is the file with the set's numbers in it. No `"pace"`: the same match to the bit |
| Simulation | `sim/core/tools/pace_check.gd` (new) | 9 rows, with a negative control |
| Encounter | `data/fight/horde.json` | The block `pace`: `offered` (false) and the set `slower`. No director code changes |
| Rendering | `render/core/main.gd` | The menu's `pace` goes into the match's setup, solo and hosted |
| Netcode | `net/offer.gd`, `net/lan.gd`, `net/tools/lan_cards_check.gd` | An unknown speed is refused; the joining card gets `match_info.pace`; two rows |
| Netcode | `net/tools/trial.gd` | `pile_attack_speed` named as a Pile-On-only row, so the data job's trial check passes |
| Tools | `tools/schemas/fight-horde.schema.json`, `tools/trial-switches.json`, `.github/workflows/ci.yml` | The block's schema; the row `pile_attack_speed`, which turns `pace.offered` on in Orb's copy; two CI steps for `pace_check` |

**One fix comes with it.** `lan_match` only passed the host's **wave count** on if a solo Pile-On had been started earlier in the same run of the game (`_waves_part` asks for `_horde`, which only a solo Start sets). Read in the code, not seen in play: a host who opened the game and went straight to Host a match would get the default 6. The patch passes both the waves and the speed.

`horde.json` changes, so its hash does: a copy with this patch and one without it refuse each other's Pile-On, and older Pile-On replays don't play. That's the same as any other change to that file.

## What UI adds (not in the patch)

A row beside **Waves**, on the same pages (solo and two-player Pile-On, Host a match), shown while `horde.json` `pace.offered` is on:

| | |
| :--- | :--- |
| Label | **Enemy attacks** |
| Values | **Today's speed**, **Slower** |
| Config key | `pace` in `_menu_cfg`: `""` for today's, `"slower"` for slower. Anything else that isn't in `pace.sets` is read as `""` |
| Starts on | Today's speed; the last choice is remembered, like Waves |
| "This match" card | the same words; the joining PC reads `lan.match_info.pace` (no key: today's) |
| Places | everywhere `"waves"` is named in `ui_menu.gd` and `ui_hud.gd` |

**The page is already full** at 1280 by 720 with two players (the Waves row cost it its heading), so UI has to find the room.

**Until the row is in, the patch does nothing a player can reach.**

## Gates

On main a42d9e175 with the whole patch, headless, one lane:

| Check | Result |
| :--- | :--- |
| `pace_check` | 9 checks, 0 failed; the control sees two rows fail when the set isn't applied |
| `lan_cards_check` | 0 failed, the two new speed rows included |
| `juggle_check`, `load_split` | 0 failed |
| `horde_check` | 458 checks, 0 failed |
| `validate.mjs` and its self-test | 372 files, 0 errors, 2 warnings that main already has; 10,819 passed |
| The data job, step by step | 46 steps, all pass |
| `parity.gd`, the golden check | Passed: 9 matches, 3 slices and a planet match, all identical. An ordinary match is unchanged |

Not run: `enet_check` (CI only) and Rendering's checks. The patch touches `render/core/main.gd` and the sim, so Rendering's checks are still owed before it lands.

## For the look gate

Nothing new is drawn, but each enemy's wind-up pose is held about twice as long in the slower set. Animation should look at the three enemies' tells at 26, 32 and 24 steps.
