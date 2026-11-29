# The beam trial's HUD (UI & UX, 2026-11-28)

Brief 2 of the combat overhaul (`docs/director/pending/beam-trial/`). HUD changes apply only while the trial's switch is on: `data/director/interrupts.json` `beamPlays.space.enabled`, read once by `UiData.beam_trial()`. It is absent on main, and on in Orb's trial build.

## With the switch on

- **No widget between the fighters.** The tug (`ui_tug.gd`: line, diamond, ring) is never planned. In today's builds it is already hidden by the minimal HUD; the trial holds it off even with the minimal HUD off. Who is winning is the knot where the beams meet (VFX).
- **The practice prompt**, in each person's own legend (their screen edge), at every struggle's count-in. It stands where today's "Flick toward them on the beat" stands (that line describes the old rule). In a match's first three struggles it stays up after the count-in; from the fourth it goes when the count-in ends:
  - "Hold toward them to push"
  - "Practice: flick on the pulse" during the two count-in pulses, then "Flick on the pulse".
  - Which hold it asks for comes from the sim's `push_mode` cue at the struggle's start ("stick" or "face"; without one, the player's own push option). Face: "Hold the button to push" with "Practice: press on the pulse", then "Press on the pulse".
- **Count-in answers**, every struggle: a press on a practice pulse says "On time"; one off it says "Off the beat". No mark and no pad knock.
- The cue caption (an option, off by default) says "Beam struggle: hit the pulse" (one line for both holds).
- Not used by the HUD: `struggle_hold` (the knot on the beams shows it) and `beam_coming` (the trial's warning).

- **IN THE BEAM**, on the player's own plate (a person's, never the computer's), while a beam is doing them damage (`beam_touch`, then `beam_inside` every tick). A steady chip with a two-bar mark, at the far end of the pips' row where SIGNATURE sits (SIGNATURE waits for it); it stays 0.5 s after the last tick, so it does not blink. No meter and no number: there are no health bars. On a plate too narrow for the words it is the mark alone. The words are `state.in_beam` in `ui/data/terms.json`.

## Not here

- Nothing in the HUD shows **when** a pulse is: the legend's ring round the glyph comes on with the first pulse and stays lit (as it does today). The timing is read from the pulse running down the beam (VFX) and its rumble (Controls).
- Switch off: nothing changes.
