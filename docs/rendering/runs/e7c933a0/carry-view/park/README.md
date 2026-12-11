# Park: carry-view, a carried Pile-On body keeps its picture (Rendering; the EP's brief, 2026-12-11; Simulation's fall flight 63e7e4eab, Encounter's wiring 877399502)

With the fall flight on (`data/fight/horde.json` `flight.enabled`, **off** on main), a felled pack body moves from its place to a flight slot (5 to 8) and stays the same `Fighter` object (`docs/sim/fall-flight-api.md`). This park hands the render's own per-slot state to the new slot on the cue `horde_carry`, so the body's picture goes on with nothing popped, restarted or doubled. That includes the tick a landing frees a slot and a new body is carried into it (Audio's case) and the body's after-images (Animation's dots). It also keeps the render's loops safe with nine slots. Main is unchanged with the switch off: without a `horde_carry` cue, and with `S.fallOn` false, none of the new lines does anything.

| Patch | Files | sha1 |
| :--- | :--- | :--- |
| `carry-view.patch` | `render/core/pane_world.gd`, `sim_host.gd`, `particle_view.gd`, `tile_ground.gd`, `render/tools/horde_draw_check.gd` | `8fe1327c4883a9cbfe94ab096703eaac46bfd6dc` |

It applies on `e7c933a0d` (`git apply --check`, 247 lines, 0 carriage returns), with Encounter's wiring, World's depth hold, roof-break and VFX's, Audio's and Camera's own carry work in. No sim, data or other director's file.

## What it does

- **The host** (`sim_host.gd`) reads `horde_carry` first, before the tick's other events, as Simulation asks (its swap renames every event of the tick, and `horde_carry` comes after them).
  - Its last capture (`_cur`, so the next `_prev`) has the two slots swapped as the bodies were. A fall that tick, such as a landing renamed to the place, reads its own body's place, and the flier is interpolated on from where it was.
  - It keeps a list of carries (`SimHost.carried`), each with the number of falls before it.
- **Each pane** (`pane_world.gd`) takes the falls before a carry first, then swaps the two slots' fighter views and shadows, as the sim swapped their bodies.
  - It swaps the view objects whole, so everything a view eases or holds goes with the body: turn and pose angle (`_turn`, `_pose`: Animation's point 1), damage marks, palette, aura colour, animation body.
  - The place takes the flight slot's spare view, which stays away until its refill.
  - Each view's head flashes answer to its new slot (`FlashView.actor` and its pulse callback).
  - The tile ground's water marks swap too (`tile_ground.gd carry_marks`).
- **After-images** (`particle_view.gd`) are owned by the nearest view in their colour.
  - With the views swapped, a carried body's trail is owned by its own view, as in place.
  - With the switch on, a view that isn't drawn (an away body's, standing where it was last drawn) owns none, so a landed or carried body's old spot can't hide a trail.
- **Nine slots:**
  - The fallen pictures are built from the last place's body, not the last slot's.
  - `horde_draw_check`'s "a horde match of five slots" now asks for the places plus the flight slots.
  - Every other loop of mine walks `S.fighters.size()`.

## Proof

All on `e7c933a0d`. "Main" is the same tree with the patch taken off. The seed 11 rows and Audio's case were read before the after-image owner rule went in; it changes nothing they count (views, steps, facing, falls). The seed 4 rows are the final patch.

**Carried flights** (scratch `zz_carry_probe.gd`, the game's main, headless, fall_flight_check's setup on planet 7). Seat 0 fells each pack body ten ticks after it is ready, and Encounter's wiring carries it. Every frame from 10 before to 40 after each carry, until it lands:

| Seed, blow | | A carried body drawn by another view | A step over twice its travel (a tick early, then held) | Facing snapped to the spare view's | After-images drawn near it |
| :--- | :--- | ---: | ---: | ---: | ---: |
| 11, heavies (8 flights) | Main | 8 | 2 | 5 | |
| | Park | 0 | 0 | 0 | |
| 4, heavies (8) | Main | 8 | 0 | 6 | 39 |
| | Park | 0 | 0 | 0 | 39 |
| 4, mediums (8; their 1 bh send trails after-images) | In place (flight off) | | | | 74 |
| | Main | 8 | 0 | 4 | 72 |
| | Park | 0 | 0 | 0 | 69 |

- A heavy run has one step on main and one on the park, the same: a bounce 14 ticks into a flight. The in-place run's two are the launches themselves.
- A carry never touches a trail's count in my runs. Animation's missing dots came from a carried body drawn by the spare view: its aura colour wasn't the body's, so the trail went to the hidden view at the place and was hidden there. The whole-view swap and the drawn-only owner close both routes.

**Audio's case** (scratch `zz_carry_same.gd`, Simulation's row 6 staged: one flight slot a seat, seed 41, 4 cases). The host's network hook stands in for the step, so the drive runs between the step and the host's read of the tick, as row 6's does. On the tick seat 0's flier lands, a place body is felled and Encounter's wiring carries it into the freed slot.

| | Main | Park |
| :--- | ---: | ---: |
| The two slots' views swapped | 0 | 4 |
| The landing's lying picture at the landed body's own place a tick before | 0 (taken at the other body's, up to 2,800 units off) | 4 |
| The new flier drawn on from where it was | 0 (jumped 430 to 2,804 units) | 4 |

**Nine slots:** `horde_draw_check` with flight switched on in a scratch copy of `e7c933a0d` plus the patch (its pads fell bodies, and Encounter's wiring carries the sent ones): 94,243 checks, 0 failed. Before the fix, its five-slot row failed and nothing else did. No script error in any run with nine or seven slots.

**Gates** on `e7c933a0d` plus the patch, flight off as main ships it, one job at a time: Rendering's 27 checks from `docs/ep/gate/render-gates.sh` exit 0, `validate` exits 0, and the golden regenerates the same as HEAD's.

## Look gate

Scratch web exports of main (`52fc6c252`) and of main plus the park run the same staged scene: a scratch `carry` scene in the capture hook, fall_flight_check's setup, with seat 0 felling and carrying bodies (the hook calls `SimHorde.carry` itself, as it predates Encounter's wiring). The camera follows the sim alone, so both sides frame alike. The two pictures are identical except in the 10 frames after each carry (ticks 83 to 92 and 102 to 111), where the rule engages.

| Still | Pixels that differ | What differs |
| :--- | ---: | :--- |
| `pair-t0083.png`, `pair-t0084.png`, `pair-t0086.png`, `pair-t0090.png` | 1,465, 1,514, 1,320, 880 | The first carry: main draws the flying body turned the other way (the spare view's facing) and a tick ahead; the park's flies on as it was |
| `pair-t0102.png`, `pair-t0103.png`, `pair-t0106.png` | 2,499, 2,386, 1,906 | The second carry, the same |

They are in `docs/rendering/img/carry-view/` (git-ignored: they show fighters), with `pairs-sheet.png`. Nothing popped: no frame of either carry shows a body jump, vanish or appear twice.

**Flash, both modes** (Tools' `run-pixels.mjs`, the carry scene as a 900-tick clip, both sizes, four readings each):

| Clip | Main, primary / 2 s memory | Park, primary / 2 s memory |
| :--- | :--- | :--- |
| carry-normal | 2 / 2, PASS | 2 / 2, PASS |
| carry-reduced | 2 / 1.5, PASS | 2 / 1.5, PASS |

## Risks and not done

- The stills' scene predates Encounter's wiring and carries by hand. The probes on the newest main use the wiring.
- Animation, Camera, VFX, UI and Audio keep their own state. Animation's solve is keyed by the Fighter object, and the swap gives it the same mesh.
