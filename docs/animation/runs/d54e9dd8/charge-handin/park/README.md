# A planted charge that a brawl takes in (Animation, 2026-12-13)

**Passes; nothing has been seen on screen.** Goes on top of [`charge-carried`](../charge-carried/), for the re-cut `stick-charge`. Render only.

    git -c core.autocrlf=false -c core.eol=lf apply docs/animation/pending/charge-handin/charge-handin.patch

Files: `render/anim/anim_fighter.gd`, `render/anim/tools/anim_check.gd`, `docs/animation/charge-plant.md`. No grant.

## What you press and what you see

You are charging in the open (B or the right stick held) and the rival starts a brawl. The charge goes on in the brawl.

| | Before | Now |
| :--- | :--- | :--- |
| **B**, charged full before the rival arrives | **He stood idle** while the game held the charge | He stays in the charge pose until the blow goes |
| **B**, not yet full | He started the punch, then pulled back into the brawl's hold | He stays in the charge pose until the blow goes |
| **The stick** | The arm sagged toward the quick blow's wind-up as the pose faded | The charged chamber is up, whole, from the hand-over |
| **Either** | The loaded arm swapped sides when the blow was an even one in its string | It stays on the side it was planted on |

All of it needs `grabCharge`: **nothing changes on main.** Both B rows happen in Orb's copy today (B was always handed in), so they are look changes without `stick-charge` too.

## Checks

`_test_charge_handin` (about a minute): 24 hand-ins (both fighters; B and the stick up and toward; four seeds, which bring the brawl early or late). Every blow of his is named for the mirrored hand, so the side has to be kept against it. The stick never strays from where it is going; the side holds; B, held in the brawl, stays within 14 units of the same run with no brawl, tick for tick; the planted pose is gone by 7 ticks after the release.

**Without the fix, on the same rows:** the other side is drawn on 11 or 12 of 12 ticks, and B sits 46 to 91 units from his own charge. With the hand left as the sim names it, the stick's arm sags 16 to 37 units.

**The whole `anim_check`**, with `full-mark` (on main), the re-cut `stick-charge`, `charge-carried` and this, on `4309a896`: **12,171 checks, 0 failed** (122 sections, main's data, 2,179 s, one Godot process). Not run in Orb's full state: the rows force the switch they are about, and `charge-carried`'s whole run in that state passed.

## Not checked

Stills (both cases go on the look gate's list). B handed in before full now holds the planted coil where the brawl would have drawn the heavy's chamber: the stills are where to judge that.
