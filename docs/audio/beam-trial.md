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

## The distant impact (2026-12-01)

Game Design's wave-1 balance read, section 6 item 6: a beam that meets the ground carries on and knocks buildings down where nobody can see, so the ear tells what the eye cannot. **Nobody has heard it.**

At the end of a carry-on (cue `carry_on`, `end` or `cut`) one low, far-off blast plays at that end:

| What its line knocked down | Sound | Level before distance |
| :--- | :--- | :--- |
| Nothing | `beam.far.blast`: a muffled thud and its echo (1.1 s) | -7 dB |
| A little (weight 1 to 5) | `beam.far.crumble`: the thud, falling rubble (1.5 s) | -5 to -2.6 dB |
| A lot (6 or more) | `beam.far.collapse`: a deep boom, a long rumble, late thumps (2.3 s) | -1.3 to 0 dB |

- **Weight:** each building on the line counted once at the worst it got to while the carry-on ran (part gone 1, shell 2, down 3). Heavier is also a little lower in pitch.
- **The whole line is counted, not only its end.** In 24 computer matches (27 carry-ons) the falls lay along lines 20 to 8,355 units long; only 4 had a fall within 400 units of the end.
- **Distance:** its own rule, since the ends lay 1,800 to 9,300 units from the fight (middle about 4,900) and the game plays nothing past 2,600. No loss up to 2,600, then quieter down to -9 dB at 10,000 and no further. Panned to its side, never hard over.
- **Silent** only when the end is on screen **and** nothing fell. "On screen" is by the main view's width, across only (height is not tested).
- At most 2 at once (`cls` `distant`, priority 62: under a near building's collapse). About one a computer match: only a beam that carries on makes one.
- The switch: `audio/data/beam_trial_cues.json` `distant.enabled`, and the trial's own switch.
- Captions: the cues say `[distant blast]` or `[distant collapse]`; UI's edge captions have no row for `cls` `distant` yet.

## Safety and levels

- A loop that nothing feeds for 0.6 s is silenced (`ttl_ms` on a looped cue), so a pause, a rematch or a missed end cue leaves no drone; fed again it comes back. With the `loop-keep` patch this covers the drain, the grind, the struggle's bed and the coil.
- Measured on Encounter's real trial through the real voices (headless): a stage 3 beam stood in peaks at -4.9 dBFS before the limiter, a struggle at -7.2: inside the mix's usual range (the limiter starts at -6).
- All our own synthesis, low (limits in `tone_check.gd`). `beam.danger` is the deepest; a laptop speaker may barely carry it.

## Checked

`audio/tools/beam_sound_check.gd` (staged cues, off and on). On a scratch copy with Encounter's grab-charge and beam-trial parks applied and the switch on: a stage 3 beam (55 ticks inside) made one drain voice and no per-tick hit sound; struggles against Medium and Hard, and six computer matches, produced the cues above.

## Known gaps

- The grind for **equal power** relies on Encounter sending `struggle_hold` "both" with the point unmoved (Encounter's re-cut); tried on staged cues only.
- Nothing for `beam_meet`, `beam_miss` or `beam_warn` (not asked).
- The distant impact's `on screen` test uses the main view; in a split an end seen only in the second pane, with nothing down, still sounds.
