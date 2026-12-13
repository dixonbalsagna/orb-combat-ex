# horde-plate-two: player two has no plate in a two-player Pile-On

Patch `horde-plate-two.patch`, sha1 `077d8cbc3cee`, cut on `3223cf144`. UI files only, no grants, no new words.

## Confirmed on main, through the real starts

Orb's full state, the game's own scene. Numbers in `runs/reproduce-on-main.txt`. Player two's plate was drawn for the first 9 to 16 frames of each run, until the first horde cue, and not again.

| Start | Player two's plate | Player two's control hints |
| :--- | :--- | :--- |
| Start menu, two players, one PC | gone | gone |
| Network, host | gone | (the friend's: never drawn here, by design) |
| Network, joiner | gone | gone, and these are this PC's own |
| Network, the kit's `net/lan.gd` setup | gone | as above |

The same fault did two more things:

- The result line counted one player: "You cleared all eight waves." for two.
- The split's pointer and distance chip are skipped when either seat reads as away, so two-player Pile-On had neither (by reading: `ui/hud/ui_hud.gd`, the `horde_away(0) or horde_away(1)` test).

Network paths were run as the two calls the link makes (`lan_match`, `lan_start`) with no socket opened.

## Cause and fix

The hub learnt of player two only from the cue `horde_join`, which the director sends only for a seat that joins during a run. `UiSimBridge.patch` now reads each seat's own away flag (`fighters[i].out`) every time and hands it to `hub.set_horde_seats`. The cues `horde_join` and `horde_leave` no longer set anything in the hub. The HUD writes nothing to the sim.

The "joined" and "left" note was never driven by the cue: it follows the seat's computer flag, and is unchanged.

One change to know about: a Pile-On where the first seat is the computer's from the start now shows no plate for it, as for any empty seat. Before, the first seat's plate showed there.

## Rows

Twelve new rows (`_horde_real_start_rules`), run last: they load `render/main.tscn` and use the menu's own Start and the network's setups. No horde cue is sent by hand. They cover host, joiner, one player, join, leave, come back, a restored snapshot (rollback) and a HUD that has heard nothing.

- With the fix: 12 of 12. Full `hud_check` 9,176 checks, 0 failed (`runs/hud-check-fix.txt`).
- On main: 10 of 12 fail (`runs/real-start-rows-on-main.txt`). The two that pass are "unchanged behaviour" rows: one player, and join, leave, come back.
- In Orb's state: the new rows and the horde rules 27 of 27, `frame_cost_check` 14 of 14.
- The rows turn `legend_clear` off: where the camera puts a body is not what they test.
- They add about half a minute to `hud_check`.

The older rows that sent `horde_join` or `horde_leave` by hand now call `set_horde_seats`, as the bridge does. `hud_demo` too.

## Other rows that hand the HUD something the game never sends

Checked by name: every event type and cue kind `hud_check` sends, against the emitters in `sim/`, `render/`, `net/` and the barks. **Not checked:** whether the fields and timing of the ones that are sent match the rows.

No sender anywhere, so these rows pass on made-up input and the HUD code is waiting for one:

| What | Names | In the game today |
| :--- | :--- | :--- |
| Finisher struggle | `struggle_open`, `struggle_pulse` | the rings never appear (`finisher_start` and `finisher_contest` are sent) |
| Signature queue and attack weight | `sig_queued`, `weight_set`; `press_ack` kinds `sig_funded`, `sig_cancelled`, `weight_light`, `weight_medium`, `weight_heavy`, `weight_fallback` | never shown |
| Tutorial | `tutorial_beat`, `tutorial_hint` | no tutorial |
| Roster kits and wounds not built | `availability`, `boil_over`, `chip_stage`, `drop_act`, `facade_crack`, `fold_flicker`, `hatch_open`, `heat_stage`, `revision_reprint`, `revision_fill_reset`, `encore_start`, `guard_fall`, `chain_ender` | never shown |
| Covered another way | `stance_set` (the bridge reads the stance), `match_start` (the host calls `setup`), `cinematic_start` | no fault seen |

## Found on the way: player two's legend sits where their fighter spawns

With the fix, the hints are there, but `legend_clear` rightly does not draw a legend over a body. Two-player Start, both standing still, first 14 s (`runs/p2-legend-frames.txt`):

| Screen | Player two's legend drawn | Frames with a body under it |
| :--- | ---: | ---: |
| 1280 by 720 | 171 of 1,025 | 699 |
| 1920 by 1080 | 431 of 910 | 332 |

It comes back when the body leaves the spot. Players who move at once will see more of it than these idle ones. Not changed here.

## Stills

`img/before-plates.png` and `img/after-plates.png`: the top of the real web build at 1280 by 720, two-player Pile-On, cropped so no fighter is in the repo. The full frames are git-ignored in `docs/ui/img/run/horde-plate-two/`. The web builds were scratch copies in Orb's state with one added line that pressed the two-player Start and closed the How to play card.

## Not covered

- The pack's places are still learnt from cues (`horde_arrive`, `horde_fall`). A rollback or a late join could leave a marker wrong until the next cue. Reading `fighters[k].out` for them too is a few lines; not asked for, not done.
- By reading, not run: starting a two-player match right after a one-player one shows the "joined" note once, because the note compares with the last match's computer flag. Older than this patch.
- No controller, no second PC.
