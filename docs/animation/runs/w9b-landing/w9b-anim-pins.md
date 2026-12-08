# w9b-anim-pins: anim_check on the mood window's opening (Animation, 2026-12-07)

**Patch:** `w9b-anim-pins.patch`, sha1 `f73d26e4`, 0 CRLF. Check-only: one file, `render/anim/tools/anim_check.gd` (+15, -2).
**Apply:** after window 9b's patch 13 (`zip-lead-cap`), with `git -c core.autocrlf=false apply`. It goes anywhere after 13.

## The call: a pin, for all seven. No limit loosened, one row tightened

**The tightened row** (the negative control found it): the horde flinch row, added in window 9, **passed with the flinch switched off**. It asked for the head to be more than 3 units from where it was, and idle drift alone moves it about 4 forward. It now asks for the head thrown **back** more than 5 units for at least 3 ticks: with the flinch on, all three pack kinds pass; with it off, it reads 0 ticks for all three. The reel row was checked the same way and already caught its own absence.

All seven rows failed because of how their scenes are staged. None found a fault in the animation.

| Row | What the new opening does to the scene |
| :--- | :--- |
| follow-through, `su_heel` | The hand-staged body stands at y = 0. That was 307 units over the sea; at the town's edge it is **146 units inside the ground** |
| solve carry, `su_hammer` | The same buried body |
| horde flinch (fodder, bruiser) | The scene moves a pack body beside the seat, but it keeps its speed (up to about 2,000 a second there). It is out of reach when it strikes, so **the blow misses** and there is nothing to flinch at |
| horde strikes, X near and B near | The same: the target leaves while the seat's blow is on its way |
| horde reel | The pack body is caught climbing fast, already leaning back, so the reel adds little to the pose the row measures from |
| per-tick work | The two staged launches hit the ground early: 31 launched samples, 40 wanted. The two code paths still matched bit for bit |

**Which tests are pinned:** every test after the seeded matches, not only the failing ones. Others that stage a body at y = 0 passed at the new opening while testing a buried body, which is not what they are for. The seeded matches (four modes a seed: the contact solve, NaN, the gameplay hash) stay on the shipped opening.

**Which opening:** `touchClear` 4876, `touchReach` 6600, the one main has today and the one these rows were written on. Not `WorldPin.oldOpening()` (`touchClear` 0): the horde rows are newer than that opening, and two of them fail on it. The values are set in memory; the data file is untouched.

**Why not a re-stage:** I tried it. The pack's own computer drives a held body back to full speed within a tick, and the ground 60 units from the seat is 100 units higher there. Making the scenes independent of the opening means pinning movement and terrain too: more to go wrong than the pin.

**Why not a re-tune:** any limit loose enough to pass these scenes (a flinch on 0 ticks, a strike 13 units short, an upper arm turning 66 degrees in a tick) would let real faults through.

## Is a real fault hiding behind the pin? Checked: no

Horde matches in ordinary play, 6 seeds, the first seat pressing, at both openings:

| | the new opening | main's |
| :--- | ---: | ---: |
| drawn blows within reach | 147 | 150 |
| of those, ending over 3 units short | 0 | 1 (15.4) |
| pack blows taken / flinch playing | 95 / 95 | 83 / 83 |

- Against the same ticks with the horde layer off, a pack blow that lands moves the seat's head back about 16 units at both openings, and at the new one the reel takes a pack body's head back 17.
- The follow-through and solve-carry limits are for a body in the air, at either opening. Standing on the ground, `su_heel`'s pelvis barely moves with or without the follow-through, and `su_plate`'s arm turns 30 degrees a tick against 23 without (the cap is 36). That is how main reads today too, not something the window changes.
- The one blow ending short on main's opening is older than this window; it is noted, not chased here.

## Proof, on the window tree (main f27e3e6eb + patches 1 to 14)

| | |
| :--- | :--- |
| `anim_check` without this patch | 7 failed (Simulation's record; the same seven reproduced by running just those tests) |
| `anim_check` with it | **exit 0, 11,595 checks passed** |
| negative control: flinch weight 0, reel weight 0 and every follow-through drive 0, in a scratch copy | exit 1, **6 failed**: the flinch row, the reel row and the four solve-carry drive rows |
| `lead_scan --strict` | passed: 48,000 fighter-frames, **0** feet first outside a tumble |
| the golden (`golden.gd`, a fresh data folder) | **`0db715f4`**, unmoved |
| content screen | 0 failing hits, 0 warnings |

## Trade-off

From the pin on, `anim_check` no longer sees the shipped opening. Live play on shipped data is still covered by its seeded matches, `lead_scan`, `joint_scan`, `held_scan` and `guard_scan`. When the hand-staged tests are next reworked they should choose their own ground instead of a world position.
