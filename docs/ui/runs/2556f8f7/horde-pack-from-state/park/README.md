# horde-two-followups

Two patches, in this order. Patch 1 is committed (`2556f8f7f`). Patch 2 is cut on top of it.

| Patch | sha1 | What |
| :--- | :--- | :--- |
| `1-lifted-legend.patch` | `a130b968010d` | Player two's control hints sit under their own plate |
| `1-grant-tools-schema.patch` | `7dddbb3e6351` | One optional number in the hints schema (Tools' file). Lands with patch 1 |
| `2-pack-from-state.patch` | `757029fc6a3d` | The pack's places read from the match's state. UI files only |

## Patch 1: player two's hints

While both seats of a Pile-On are played on this screen and Control hints are not Off:

- Player two's legend is directly under their nameplate, lined up with its outer edge, in two columns.
- Their wound cards, prompt row and form chip start under it.
- It keeps every key for 15 seconds, where the usual full list goes compact at 12.

It is anchored to the plate, so it does not depend on where the camera puts anyone. On a network match the joiner has it. One player, Versus, touch and portrait are unchanged. No new words.

**Why two columns.** A single column of eight keys reached player two's own head at 1280 by 720, and a legend is never drawn over a body.

### Both standing still, first 14 s

Orb's full state, the start menu's two-player Start. Keyboard. Ticks of the first 840 on which player two's legend was drawn (`runs/`).

| Screen | Control hints: Auto | Always | Before this patch |
| :--- | ---: | ---: | ---: |
| 1280 by 720 | 840 | 819 | about 1 in 6 |
| 1280 by 800 | 840 | 840 | |
| 1920 by 1080 | 840 | 840 | under half |

- Each match has its own planet, so 720p (the tightest) was also run on eight fixed seeds: 817 to 840 every time.
- The "before" figures are from `horde-plate-two`'s count, by frames. The new 14-second row run without this patch: 32 of 840 ticks.
- "Both legend styles" is read here as Control hints Auto and Always. Keys and controller layouts are both covered by the layout rows, not by the count.

### Rows

- `_lifted_legend_rules`: three sizes, three text steps, keys and controller, Auto and Always. Under the plate, every key shown, every word inside its box, no collision with plate, cards, prompts, face, speech lane, damage chip or wave banner. Who gets it, and the 15 seconds.
- `_horde_real_start_rules`: one more row counts the first 14 s through the real Start. These rows now load the shipped control switches and features.
- `hud_check` 9,182 checks, 0 failed. `text_size_check` 2,702, 0 failed. `overflow_check` 0 new. Data validation 0 errors. Pseudo files regenerated (one line).

### Stills

`img/legend-720.png`, `legend-800.png`, `legend-1080.png`: the real web build, two-player Pile-On, cropped above the fighters. Full frames are git-ignored in `docs/ui/img/run/horde-two-followups/`.

## Patch 2: the pack's places from the state

`UiSimBridge.patch` now hands every body's away flag (`fighters[i].out`) to `hub.set_horde_in` (was `set_horde_seats`), so a place or flight slot is in or out as the sim has it, on every patch. Before, the HUD learnt the pack only from `horde_arrive` and `horde_fall`, so a rollback, which sends no cue, could leave a marker on an empty place.

- One new row through the real start: a snapshot from before the first wave and one from after it, restored in turn with the match held, and the HUD's places must match the state each time. Without the change it fails: a marker stays after the rollback (`runs/pack-row-without-the-change.txt`).
- `hud_check` 9,183 checks, 0 failed (`runs/pack-hud-check.txt`). In Orb's state the horde and legend rows 46 of 46 and `frame_cost_check` 14 of 14.
- The cues still do their other work (the flying state of a launched body, the carry to a flight slot).

## Not covered

- **Later matches.** The full list shows at the start of the first match of a session only, as before. A two-player Pile-On after a one-player match shows it again (the "joined" note does that); after another two-player match it does not, unless Control hints is Always.
- **Player one's list was not touched.** It is drawn about 77 to 86% of the same 14 s, depending on the planet, and at 1280 by 720 it has room for only six of its keys (the planet map is above it).
- **A pack enemy can stand under a legend.** The body rule looks at the two players only. Older than this patch.
- In the pseudo-language (padded test words) the longest rows run up to 35 px past the box at 1280 by 720, and at Large text the box meets the wave banner. English fits.
- Scripted and standing still. No controller, no second PC.
