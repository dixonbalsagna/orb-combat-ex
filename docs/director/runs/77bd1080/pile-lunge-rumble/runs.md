# Pile-lunge-rumble: the full run, 2026-12-15

Encounter. The park: [pending/pile-lunge-rumble](../../../pending/pile-lunge-rumble/). Every run was headless, one Godot run at a time, through `tools/godot-run.sh` with a fresh data folder each time.

## The copies

Two scratch copies of main 77bd10806 with both patches applied.

- **Main's data:** as applied.
- **Orb's state:** the same, then `node tools/orb-state.mjs <tree>` (28 keys, 0 wrong; own-ending's trial row is held back, so its switch stays off).

Main has moved to f87bd6e5e since. The commits in between touch CI's file, CLAUDE.md, docs, parks, `director-checks.json` and the push set in `anim_check.gd`, and none of the files these patches change. Both patches apply on f87bd6e5e.

## T27, the new rows in horde_check

| State | Rows | Failed | Time |
| :--- | ---: | ---: | ---: |
| Main's data, T27 alone | 14 | 0 | 29 s |
| Main's data, all of horde_check | 306 | 0 | 812 s |
| Orb's state, all of horde_check (`--trial`) | 307 | 0 | 841 s |

- A still body at 0.9 body heights (68 units, inside the step in's 87): a step in, and nothing is said.
- At 2.0, 3.5 and 6.0 body heights: a lunge. `horde_lunge` is said once at the press, seat 0's, with the text 2, 3 and 6, after the blow's start. Nothing more is said as it flies, no `rush` event is sent, and the blow lands.
- A minute of the hunter's pad, two ways:

| State | Pad | Lunges of blows started | Gaps | At 3 body heights or more |
| :--- | :--- | ---: | :--- | ---: |
| Main's data | x | 47 of 197 | 1 to 17 | 27 |
| Main's data | x, y, b | 54 of 182 | 1 to 17 | 36 |
| Orb's state | x | 54 of 182 | 1 to 15 | 24 |
| Orb's state | x, y, b | 47 of 174 | 1 to 15 | 29 |

Every `horde_lunge` comes with its seat's blow start on the same tick, none come from the pack, and no seat sends a `rush` event. The last column is what Controls' surge would answer at its minimum of 3 body heights: about one surge every 2 seconds for a player who keeps pressing.

### Planted faults (main's data, one at a time, the file put back after each)

| Fault | Rows that fail |
| :--- | ---: |
| The lunge says nothing | 5 of T27's |
| A step in says it too | 3 of T27's |
| The gap is said in units, not body heights | 5 of T27's |
| Audio's data doesn't list the cue | Audio's row "every horde cue the sim sent is in the data" |

## The cue's readers

| Check | Main's data | Orb's state |
| :--- | :--- | :--- |
| Audio's horde_sound_check | 0 failed (174 s) | 7 failed (245 s), the same 7 as without the change (241 s) |
| effects_check | passed (241 s) | |
| horde_draw_check | | 112556 rows, 0 failed (123 s) |
| haptics_test | 81 rows, 0 failed (7 s) | |
| bark_check | 0 failed (40 s) | |
| coop_check | | passed (35 s) |
| pile_calm_check | | 65 rows passed (761 s) |
| target_frame_check | | 36 rows passed (90 s) |
| anim_check `--set=push` | | 0 failed (451 s) |
| hud_check | 9232 rows, 0 failed (503 s) | 9232 rows, 0 failed (528 s) |

The 7 in Orb's state are the felling and half-blow loudness rows Audio already has red there (its CI note: it joins CI when Orb has listened). None of them is the "in the data" row.

Audio's line in these runs said "the lunge's wind-up, swing and blow already carry its sound". The grant says "the blow's start on the same tick already plays its whoosh, and the blow its hit", which is what the data does (`horde_blow` `start` plays `rush.whoosh`). Only that reason text differs. `validate.js` passes with the grant's line (355 files, 0 errors), and horde_sound_check run again with it on main's data: 0 failed (173 s).

## Gates, main's data

| Gate | Result | Time |
| :--- | :--- | ---: |
| Parity | golden check passed | 894 s |
| Determinism | passed | 418 s |
| Cross-process | 6 replays from 2 recording processes pass: Hard 73ea32118c5d533a, Easy 95bcdab8c4e55050, Medium ea377f00d52091ca | 108 s |
| Fights | 0 failed | 48 s |
| Rollback | 120 hash comparisons, 0 failures | 46 s |

The hashes are own-ending's, unchanged: a cue isn't in the state hash, and no recipe plays Pile-On.
