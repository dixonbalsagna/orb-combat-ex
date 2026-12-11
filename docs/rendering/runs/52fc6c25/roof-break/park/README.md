# Park: the roof break (Rendering; the EP's part 2 brief, 2026-12-11; Game Design's rulings 2026-12-11 section 1, World's roof send and pack landing)

What a house looks like when a felled pack body is sent down into it, and what a holed house (`WorldBrunt.holed`) looks like after. Behind World's switch, `data/biomes/roof.json` `enabled` (**off** on main): every new line runs only while `WorldBrunt.roofOn()` is true, so main's picture is unchanged with it off. The pack landing's switch (`packland.json`) changes no picture of mine: the holed state comes from the roof send.

| Patch | Files | sha1 |
| :--- | :--- | :--- |
| `roof-break.patch` | `render/core/look.gd`, `pane_world.gd`, `planet_view.gd`, `sim_host.gd`, `render/shaders/building.gdshader` | `d95ff261bf36e0e74d8cb8dbc4f6c7468da78bf0` |

It applies on `2b4bdff07` (`git apply --check`, 410 lines, 0 carriage returns). No sim, data or other director's file. A note for whoever lands it beside carry-view (`docs/rendering/pending/carry-view/`): both touch `pane_world.gd` and `sim_host.gd`, in different places, and apply in either order.

## What the player sees (roof send on)

1. **He meets the roof as drawn.** The tile lift (the offset that stands a body on the drawn ground) is measured from the strip's ground. On a hillside that ground can be near a house's roof, so the lift drew the body sunk into the roof before he reached it: 253 units on main at the worst. A body on a roof send now takes none of the lift on his way in, and all of it by the ground, as he falls.
2. **The house he is in stays whole round him.** World's flight drops his aim at the roof, so the occlusion took him for a fighter hidden behind the house and cut a dithered hole (or a stub) through it for the frames he was inside. A body sent into a roof keeps that house as his aimed building for the rest of the launch. The occlusion always leaves an aimed building whole.
3. **The house breaks where he went in.** A holed house (tiers 1 and 2) has a ragged hole in its roof's top over his entry. It opens over 3 ticks (6 with reduced flashing, the stage spread's pace), with a broken edge in the house's own debris colour (World's `#8a6a4a`) so it reads on a dark roof. The hole is dark, the house's inside colour, so it never shows a lit room. It replaces stage 2's corner, which was sheared off on a side picked by hash; the rest of stage 2's look (soot, cracks, broken bays) stays.
4. **A house he brings down comes down with him.** On main, a roof send's collapse hid the house in one frame. Now its top falls as he does: from where he went in, at his speed down, under the sim's gravity. The gap over him closes in 3 ticks, so he passes over what is left of it to the street. It sinks into its footprint, as an implode does, and is gone once it is under the lowest ground beneath it (at most 0.8 s). The roof is broken where he went in as it comes down.
5. **The debris and dust come from the house.** World's roof hit throws 6 bits from his entry, and a falling house throws bits from its middle and dust from its base. They were made on the fighter plane, up to 400 units in front of the house. The host now hands its particle consumers copies of those events at the house's own depth: the bits in its middle, the dust along its front. It already does the same for the clash's sparks. VFX's earth effects, on in Orb's build, draw an event at its depth. The street crater's own dust and ring are the landing's, as before.

There are no markers, slow motion, zoom punch or cut-ins, and nothing new flashes. World's `stopSeconds` is 0, so there is no hit-stop.

## Proof

**Probe** (scratch `zz_roof_probe.gd`: World's staging, `roof_send_check`'s spots, in the game's main, headless; 7 sends, tiers 1 and 3, the default planet, seed 4), main `52fc6c252` against the park:

| | Main | Park |
| :--- | ---: | ---: |
| Worst gap between his drawn feet and the roof at contact | 253 (sunk in) | 35 (a real entry through the top third of the near wall) |
| Frames a falling house is drawn, of a collapse send | 0 (gone at contact) | 104 |
| Frames his middle is drawn inside a falling house | n/a | 0 |
| Houses holed, brought down | 2, 5 | 2, 5 (the sim's, unchanged) |

**Gates** on the park's tree (`52fc6c252` plus the patch), one job at a time: Rendering's 27 checks from `docs/ep/gate/render-gates.sh` exit 0, `validate` exits 0, and the golden regenerates the same as HEAD's. The rim colour came after that run: three shader lines and two lines of `look.gd` and `planet_view.gd`. With it in, `flash_reg_check`, `stage_check`, `shape_check` and `horde_draw_check` were run again and exit 0 (headless Godot compiles no shaders).

## Look gate

Stills come from scratch web exports of main `52fc6c252` and of the park, with the same staged scene: a scratch `roof` scene in the capture hook with World's roof switch on, five sends 240 ticks apart. They are send 1 (tier 1, house 492 holed at tick 149), send 2 (a second try at house 492, which misses), send 3 (tier 3, house 479 brought down at 615), send 4 (tier 1, house 109, already a shell, holed at 869) and send 5 (house 109 brought down at 1109). The stills use Orb's look: VFX's destruction effects off, the default (`rfvfx=0`, scratch). The camera follows the sim alone, so both sides frame alike. They have fighters in them, so they stay out of the repo, in `docs/rendering/img/roof-break/` (git-ignored).

| Still | Ticks | Pixels that differ | What differs |
| :--- | :--- | ---: | :--- |
| `pair-t0147.png` | 147 | 1,666 | Before contact: main draws him sunk into the roof; the park has him on it |
| `pair-t0150.png` | 150 | 9,247 | Main cuts a dithered hole through the house round him; the park keeps it whole |
| `holed-house-t153-162.png` | 153 to 162 | 3,067 at 153 | The hole at the roof's top where he went in, against main's hashed corner shear |
| `pair-t0621.png`, `pair-t0625.png` | 621, 625 | 19,037, 25,031 | Tier 3: main's house is gone at contact; the park's comes down under him |
| `pair-t0870.png` | 870 | 6,615 | The shell house: main sinks him into it and cuts a patch; the park has him at its top, the house whole |
| `pair-t1114.png` | 1114 | 17,536 | The holed house brought down by the second send |

All the pairs are in `pairs-sheet.png`. In the fight's framing a house is small, so the hole is a modest mark. The fall and the kept house are the clear changes.

**Flash, both modes** (Tools' `run-pixels.mjs`, the same scene as a 1200-tick clip with the hook's own settings, VFX's destruction on, both sizes, four readings each; one capture at a time):

| Clip | Main, primary / 2 s memory | Park, primary / 2 s memory |
| :--- | :--- | :--- |
| roof-normal | 4 / 1.5 | 4 / 2 |
| roof-reduced | 4 / 2 | 4 / 2.5 |

- **The scene fails on main as well.** Every stretch over the gate is at ticks 721 to 747 on both sides, in both modes, at both sizes: the scene moves the pair to the third house there, a camera cut. Nothing in a roof break's window (ticks 147 to 200, 612 to 660, 866 to 900, 1106 to 1160) is over the gate on either side.
- **The 2 s memory reading** (a sensitivity reading; its limit is 3) is half a point higher on the park at 960 by 540, in both modes, and the same at 1024 by 768. The two extra counted changes are at ticks 632 and 634, where the two pictures differ by under 1,000 pixels (0.2% of the frame). The real difference is the falling house in view at ticks 616 to 631 (6,000 to 11,000 pixels a tick) while the camera pans, and it changes which pixels the analyser has already counted. That is the pooling, not a new flash. Ending the fall under the lowest ground, rather than at the base, changed nothing.

## For World (NEEDS FROM EP)

**A holed house: the body passes out through its front wall in 7 of 8 sends.** `roofHit` ends the flight (`endFlight` drops the aim), so `stepZ` eases his depth back toward the plane (to a thousandth of it each second) while he falls. He enters at the house's middle depth (-415). By about 8 frames in he is in front of its front face (-187) while still under its roof, then lands in the street in front: 13 of 15 sends land outside the footprint's depth (all 15 land inside it in x). With the house brought down this reads as falling forward out of the wreck. With a holed house left standing, he is drawn passing through its front wall. The ruling says he goes to the house's own depth. A depth hold from the roof to the landing, as a wall hold keeps it, would end it. That's a sim line, not mine. In Pile-On the felled body's lying picture stays where it landed, so it doesn't drift after the landing as a seat does.

## Risks and not done

- **Game Design's `2b4bdff07`** lets a roof send take a house in the nearest row, bent up to 45 degrees, and says the look gate decides. My gate covers row-1 houses only. A house in front of the plane that the body is inside is kept whole for his own occlusion; a seat behind that house would still need it opened. That wants its own look once World's data has such sends.
- The landing gap (his feet 20 to 40 units over the drawn ground inside a house on a slope) is main's, unchanged: the lift fades with depth there.
- A seek or a late join, which never saw the roof hit's event, draws a holed house's hole at its roof's middle.
