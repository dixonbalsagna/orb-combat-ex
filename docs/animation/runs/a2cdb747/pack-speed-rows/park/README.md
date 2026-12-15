# pack-speed-rows (Animation, 2026-12-15)

Park for CI run 49571455580 (e86c642b, Orb's state, animation check's push set, 4 failed). Test-only: one file, `render/anim/tools/anim_check.gd`. No picture changes, so no look gate.

## What failed and why

All four are rows tied to the old pack speed and timing (Game Design's steering push 0.35 and 30-tick refill, Encounter's entrance ease and far-flat-out, in `data/fight/horde.json`). Bisected by putting the old values back: steering alone clears the strikes row and the roof rows, steering plus the refill/ease/far-flat-out clears the fodder row (all four pass with all of it back).

| Row | What the new pace did | Fault Orb would see? |
|---|---|---|
| horde strikes: B, near | The test teleports a pack body next to the seat. The body steers to its circle place at up to 1,175 u/s, flew through the seat, and the heavy blow's lunge landed 38 units past it, the target behind the striker. The contact solve (rightly) does not reach backward, so it read nothing | No. A staged body crossing the seat; a real circling body does not start there |
| horde poses: roof send, both flight states | The sim chooses a roof send by score (ration and a house in reach let it offer one, it is not forced). The fall staged on seed 7 now draws a plain send (26 ticks, head never above 7.3), so the roof arc is not what is read | No. The roof send is a rate, not a promise per fall |
| horde poses: fodder fists | The tell is fitted to the wind-up and where it stands when the swing starts depends on the arrival. The old row read one tick (the first highest), where the fists were 14 or more apart in depth; now 8.0 there; at the widest while overhead 12.9 in Orb's state and 9.2 on main (about 15 in the sequence's last pose). Overhead height unchanged (16.8). Depth only, so the side-on view cannot show it | No. Same fists, same height, same x (shoulders stay 10 either side, so it is not the body turning) |

## Changes (all in anim_check.gd)

- Fodder row: reads the widest depth spread while the fists are overhead (8 or more; the message says the sequence's last pose is about 15). Main state reads 9.2 on HEAD, so the old 14 failed there too instead of one tick.
- Roof row: `_hz_fall` and `_hz_fall_run` take a seed; the roof fall is tried on seeds 7, 11, 21, 39, 5, 9, 13, 17 until the sim sends it over a roof, and the row reads that send (the message says which try).
- Strikes: `_hs_blow` holds the staged body where it was put until the blow lands, as the old pace did in effect.

## Checked

The two sections in Orb's state: 0 failed (was 4). The whole push set in Orb's state: 0 failed (with the threshold at 10; it is now 8, a looser number, and the poses section was rerun clean in both states). Main state, the two sections: strikes and roof clean, fodder 9.2 against 8 (poses section 0 failed).

## Not checked

The whole anim_check (46 minutes), and a person's play. Nothing in render/anim or the sim changed, only rows.
