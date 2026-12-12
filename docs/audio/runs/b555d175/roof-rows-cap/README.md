# roof-rows-cap: the roof rows stage their spot inside World's box (Audio and Music, 2026-12-11)

Brief: the EP, urgent. On main b555d175d `horde_sound_check` logged two script errors ("Out of bounds get index" in `_roof_put` and `_roof`), so CI's gate would go red, and its roof rows never ran.

**Cause.** World's roof cap (c024d342e) limits a send to a box of 10 bh below and aside of the sending player. The check's `_roof_spot` still staged the body 1,500 to 1,900 units aside, outside that box, so no house had a plan and it returned an empty spot, which `_roof_put` then indexed.

**Fix** (`audio/tools/horde_sound_check.gd` only, +7 -2):
- `_roof_spot` stages inside the box as World's `roof_send_check` now does: 350 to 700 units aside, 200, 450 or 600 up.
- If no spot is found, the check says FAIL with the reason and stops the roof section, instead of an error.

**Checks** (scratch copy of main b555d175d plus this): `horde_sound_check` exit 0, 0 failed, 0 SCRIPT ERROR lines, and the 14 roof rows run (`records/roof-rows.txt`): the sounds, the switch off and on, two staged sends into one house, the same sim state with the sound read or not, the voice counts. `git apply --check` on the repo passes; the patch has 0 CRLF.

Not run: the other 20 audio checks (the patch touches only this check's roof helper).
