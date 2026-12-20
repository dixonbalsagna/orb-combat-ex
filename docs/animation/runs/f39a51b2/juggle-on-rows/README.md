# juggle-on-rows: animation checks that hold with the juggle switch on

EP ask, 2026-12-20. Lands with the trial rows that turn `juggle.enabled` on.

`juggle-on-rows.patch` applies on 3ce1cd569 (`git apply`, no grant needed): `render/anim/tools/anim_check.gd` and one line of `render/anim/anim_fighter.gd`.

- Horde carry (2 rows): the slot count follows the switch (`SimHorde.perSeatOf`: 9 slots with it off, 13 with it on). The rows' other conditions are unchanged.
- Pack reel (4 rows): a body is spent when it falls or, with the juggle on, when it breaks open (`DirHorde.broken`). The reel pictures of the first two lights are checked as before.
- "No juggle from the sim" (1 row): its two matches are started with the juggle off in the setup.
- That last row then found a real slip in the drawing: the airborne reel read the data file's switch, not the match's (`S.jugOn`), so a match set up without the juggle still drew it. Fixed in `anim_fighter.gd`; the air reel row sets `S.jugOn` to match.

Checked: the whole anim_check in Orb's state with the juggle on ran 126 sections with 1 failure, the last row above, before the drawing fix. After the fix, the carry, reel and juggle sections pass with the switch on and off.
