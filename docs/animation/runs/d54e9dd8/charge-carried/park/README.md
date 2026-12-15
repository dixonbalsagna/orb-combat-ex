# A carried charge, drawn properly (Animation, 2026-12-13)

**Passes; nothing has been seen on screen yet (the look gate's stills are still to come).** Encounter's `stick-charge` keeps a held charge alive after its brawl ends. This draws it. Render only: nothing here writes the sim.

## Apply

In this order (`full-mark` is on main):

    git -c core.autocrlf=false -c core.eol=lf apply docs/director/pending/stick-charge/stick-charge.patch
    git -c core.autocrlf=false -c core.eol=lf apply docs/animation/pending/charge-carried/grant-tools-charge-carried.patch
    git -c core.autocrlf=false -c core.eol=lf apply docs/animation/pending/charge-carried/charge-carried.patch

| Patch | Owner | Files |
| :--- | :--- | :--- |
| `grant-tools-charge-carried.patch` | **Tools** (said yes) | `tools/schemas/anim-agency.schema.json`, with its value in `data/anim/agency.json`: `charge_plant.cut_ticks` 2 |
| `charge-carried.patch` | Animation | `render/anim/anim_fighter.gd`, `render_anim.gd`, `tools/anim_check.gd`, `docs/animation/charge-plant.md` |

## What changes on screen

`grabCharge` off (main): **nothing**, the planted charge is never drawn there.

`grabCharge` on (Orb's copy):

| | Before | Now | Needs stick-charge |
| :--- | :--- | :--- | :--- |
| A charge carried out of a brawl | B: an idle fighter. Stick: the charge was lost | Shows at once: 6 ticks from the brawl's pose into the planted one, on the brawl's side | Yes |
| A planted stick charge when full | Never trembled | Trembles, as B does | **No** |
| A charge taken from him (stagger, dodge, guard, burst, grab) | Faded over 6 ticks, on top of what took over | Gone in 2 | **No** |
| His rival's exchange while he charges | Dropped to idle though still charging | Stays drawn charging | **No** |

A release still eases over 6. The last three are look changes on their own.

## With charge-causes (lands after)

It works without it. When its `windup` `end` arrives for a planted charge: `k` 0, 2 and 3 give way in 2 ticks, 1 and 4 ease away. A `k` 0 end (he ended it by doing something else) is not kept as the last wind-up cue, so it can't take the press pose off the very press that ended the charge.

## Checks

`anim_check`: one new section, `_test_charge_held` (about a minute), both fighters, B and the stick (up and toward), on the real sim: carried without straying from the brawl's pose, the brawl's side (and the mirrored one), trembling once full (measured against a run with the tremble off), a stagger, a dodge and a guard gone within 2 ticks, a release eased, the sim's hash the same with the drawing off; and the end numbers read directly. The carried rows run only where the sim can carry a stick's charge.

**Against the old drawing those rows fail:** no carried pose (the stick strays 31 to 65 units from the charge it goes to), no tremble, the wrong side, still drawn 2 ticks after being taken. One row can't tell for B: B's pose changes more at the carry (36 units for the Protagonist, 80 for the Anti-hero) than the old sag did, so only the stick rows catch a sag.

**The whole `anim_check`** (`full-mark` and `stick-charge`'s first version under this patch, on `7e32a58c`): main's data **12,129 checks, 0 failed** (2,176 s); Orb's full state **11,789, 0 failed** (2,220 s). One Godot process each. The patches also apply on `4309a896` with the re-cut `stick-charge`; its short checks are run with the hand-over patch that follows.

## Not checked

Nothing has been seen on screen. Play by a person. B's change of pose at the carry (the heavy's wind-up into the held coil) is the thing to look at first.
