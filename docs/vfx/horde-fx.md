# Horde, first size: the effects (VFX, 2026-12-06)

The EP's brief, for Simulation's park `docs/sim/pending/horde-first-size/` ("What playable in Orb's build still needs"): the pack's entrance streak, the worn read's effect side, and what the fall needs. **Behind the horde's own switch**: every mark is made by one of the horde's cues, and those come only in a horde match, so with the switch off nothing here runs and no picture changes (`render/vfx/horde.gd`, drawn by `shots_view.gd` `_horde`; numbers in `data/vfx/horde.json`).

## What is drawn
| Cue (actor, text) | Effect | Never |
| :--- | :--- | :--- |
| `horde_arrive` (the pack body, its kind) | **The entrance.** For the 16 ticks of the entrance the body trails two thin tapering bands along the straight line it flew in (head and hip height), in its own lane colour. They are at full strength while it comes in and shorten and fade as it slows at the end. The body already carries the generic flight streak; these are two thin bands beside it. | a disc, a ring, a flash |
| `horde_worn` (the seat; `half` or `quarter`) and `horde_last` (the seat) | **The worn read's effect side.** While a seat's body is worn it sheds small motes in its lane colour that come off to the sides of the body and fall: 4, 8 and 14 a second at half, a quarter and the last legs (half as many in reduced motion). `horde_up`, `horde_down` and `horde_over` end it. | a bar, a ring, a marker over the fighter: the motes are behind and beside him, and the same tick draws the same motes |
| `horde_blow` "half" (actor the seat, source the body's keys; the flurry rule) | **A lighter hit.** The light that counted half draws a smaller spark than a whole light's: `half.spark_share` of its bits (at least `spark_min`) at `speed_k` of their speed, and a bolt's hit flash, ring and burst at `bolt_k` of their size (`horde.gd` `lighten`, `half_shots`). The sim's events are never touched: the reference consumer is given copies. Nothing on the fighters. | a glow, outline or marker on the fighter, a number, a flash |
| `horde_fall` (the pack body, how it went) | **The fall.** For a drop in place or a short send: one puff of dust (the debris pool's) and three short low streaks fanning up off the place it fell. **A heavy's `launched` fall adds nothing here:** the body is a launched fighter, so the world's own ground-contact events (`land`, `bounce`: dust by biome, `earth.gd`) and its water events (`splash`: a splash over water, `water.gd`) already draw where it lands. **When that body comes down** the sim sends `horde_fall` again (`sent`) and parks it at once, so it gets the same puff and streaks there, on top of the world's own. On a drop and on any landing the marks are laid where the body stood at the end of the last tick, which is where Rendering leaves its fallen picture (`horde.gd` `_where`). | red, a fade or a dissolve, anything that reads as a death: the fallen body is Rendering's, it lies where it fell and is taken away once it is out of view |

The generic send-off for a launched body (the `launch` event) is the existing one (`reach.gd`); the fall adds only the puff and streaks. **Bystanders** bouncing or scattering when a launched body goes through a building is the world's rule and already runs on the launch; this adds nothing of it.

## The aimed finisher's blow (2026-12-25)
The director's cue `horde_finish` (fields: `docs/director/pending/aimed-finish/README.md`) comes once, at the blow that finishes a juggle. Without this it looks like any other hit of the juggle.

| Cue | Effect | Never |
| :--- | :--- | :--- |
| `horde_finish` (actor the finished body; `attacker` the seat; `text` the way it is sent; `stage` the charge; `cause` `low` along the ground) | **Two beats.** At the blow: five short hard strokes tight at the point of contact, at the waist, standing still through the director's stop (the blow's `n`; a shot has none). The tick the body leaves (its `launch`, or the spike's `juggle_slam`): **a spray the way the body goes.** Hard-edged streaks in the striker's lane colour, fanned round the way (`up`, `upAway`, `across`, `downAway`, `into`), longest in the middle: 5, 7 and 9 of them, 2.6, 3.6 and 4.8 body heights long, by the charge. They run out along themselves and are gone in 16 ticks. **Near the ground** (under 2 body heights, or `low`): clods of that ground's own earth and its dust, thrown the same way. | a disc, ring, white flash or marker over a fighter; anything that comes back once gone |
| `horde_blow` `start` with `cause` `spike`, then `horde_slam` | **The spike's landing:** clods and dust thrown out to both sides of where the body lands. The mark left in the ground is World's. | |

Under Reduce flashing or Reduced motion: fewer, shorter and fainter streaks (`calm_k` 0.6, `calm_alpha` 0.55) and fewer clods. Numbers: `data/vfx/horde.json` group `finish`.

## What it reads, for Rendering and Animation (agreed through the EP)
- **The cues**, as Simulation's director draft says them: `SimFx.cue(S, f, name, text, bark)`; `actor` is the body's slot in `S.fighters` (the pack bodies are slots past the seats).
- **A body's place**, `host.fighter_x`, `fighter_pose(i, a).y` and `fighter_z` for any slot, as for any fighter. So **Rendering's horde-draw** must keep every drawn pack body in the host's captured positions (an away body is parked 30,000 up and is not drawn; this reads `out` only to end an entrance early).
- **Not needed from Animation:** no pose, no rig name. The worn motes start beside the body, not from a joint.

## Numbers (`data/vfx/horde.json`; closed schema `tools/schemas/vfx-horde.schema.json`, map entry in Tools' grant)
`arrive`: `life` 16, `trail_bh` 6 (the longest the bands run), `band_w`, `head_k` and `hip_k` (the bands' heights as a share of a body), `alpha` 0.7, `min_travel` 40 (under this nothing is drawn). `worn`: `half_per_s` 4, `quarter_per_s` 8, `last_per_s` 14, `life_s` 0.9, `fall_bh` 0.9, `size` 10, `alpha` 0.75, `spread_bh` 0.5, `reduced_k` 0.5. `fall`: `life` 12, `streaks` 3, `streak_bh` 0.8, `puff_size` 22, `puff_life` 0.7, `alpha` 0.6. Every alpha is 0.8 at most.

## Checks
`effects_check` `_horde_fx`: idle with no horde cue; other cues make nothing; an entrance lasts 16 ticks and a held sim holds it; the worn stages (half, a quarter, the last legs, never down on their own, ended by up, down and over); more motes at each stage, fewer in reduced motion; a mote is a pure function of its seat, number and the clock; a fall makes its streaks and one puff; the data and the defaults name the same keys; every alpha at most 0.8; the draw code has no disc, ring or hoop and never asks the flash register.

## Open for Orb
How the entrance looks is Orb's question 8 (`docs/design/horde-first-size.md` section 2): this is the first value, thin bands beside the body's own streak. The worn read's motes are the first value too: if they are not enough to tell a worn seat, the lever is `size` and the rates, in data.
