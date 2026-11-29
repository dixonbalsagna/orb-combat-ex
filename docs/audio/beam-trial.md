# The beam trial's sounds (Audio and Music, 2026-11-28)

For Encounter's brief 2, "the beam you can read" (`docs/director/pending/beam-trial/`). **Nobody has heard it.** Orb's sheet: `listening-sheet-beams.md`.

## The switch

On only when **both** are true: `audio/data/beam_trial_cues.json` `enabled`, and the trial's own switch (`data/director/interrupts.json` `beamPlays.space.enabled`, read as the sim reads it). With either off nothing new is made, heard or rendered, and the cue list is what it was. The set does not need Encounter's park to build or load: it only listens for cues.

## What you hear

| Moment | Cue | Sound |
| :--- | :--- | :--- |
| A body inside a beam | `beam_inside` (every tick, with the amount) | **One** looped roar per body (`amb.drain`), swelling about 6 dB and rising in pitch the longer it stays; lower and 5 dB quieter while guarding. The sim's damage for those ticks makes **no hit sound**; the front's touch and the launch still do |
| Count-in | `beam_pulse` `countin` | A wooden knock, not the pulse |
| A press in the count-in | `beam_surge` `countin` | Only a person hears it: a higher knock if on the beat, a dull thud if off. No push sound |
| A caught flick | `beam_surge` | The struggle's whump, plus a push **up** if it is the listener's, **down** if the rival's |
| A stick held toward the rival | `struggle_hold` | A steady grind at the meeting point (`amb.press`), higher when the listener pushes, lower when the rival does, 2 dB up when both hold. Both holding with the point unmoved (equal power): its own pitch |

## Who is winning

Heard from the one human in the struggle (else the lower slot), three ways at once:

1. **The beat's note** rises as the listener gains and falls as they lose (about 7 semitones each way).
2. **The struggle's bed** rises and falls with it (it used to rise toward either end, which said how close, not who).
3. **A double heartbeat thump** on each beat while the listener is behind by half or more.

Plus the up or down push and the grind's pitch.

## Safety and levels

- A loop that nothing feeds for 0.6 s is silenced (`ttl_ms` on a looped cue), so a pause, a rematch or a missed end cue leaves no drone; fed again it comes back. With the `loop-keep` patch this covers the drain, the grind, the struggle's bed and the coil.
- Measured on Encounter's real trial through the real voices (headless): a stage 3 beam stood in peaks at -4.9 dBFS before the limiter, a struggle at -7.2: inside the mix's usual range (the limiter starts at -6).
- All our own synthesis, low (limits in `tone_check.gd`). `beam.danger` is the deepest; a laptop speaker may barely carry it.

## Checked

`audio/tools/beam_sound_check.gd` (staged cues, off and on). On a scratch copy with Encounter's grab-charge and beam-trial parks applied and the switch on: a stage 3 beam (55 ticks inside) made one drain voice and no per-tick hit sound; struggles against Medium and Hard, and six computer matches, produced the cues above.

## Known gaps

- The grind for **equal power** relies on Encounter sending `struggle_hold` "both" with the point unmoved (Encounter's re-cut); tried on staged cues only.
- Nothing for `beam_meet`, `beam_miss` or `beam_warn` (not asked).
