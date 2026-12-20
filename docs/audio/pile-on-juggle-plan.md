# Pile-On: sounds for the juggle, the slam and the beam in a crowd (plan)

Audio, 2026-12-20. A plan for Game Design's [rulings of 20 December](../design/rulings-2026-12-20.md), sections 1, 2 and 5. Nothing is built or measured yet. All levels and counts below are first values.

**The idea:** your hits stay the fight's hits. A juggle climbs in pitch so you can hear the count, and the slam is the loudest, lowest thing in Pile-On short of a knock-out. All of it is our own synthesis, low and chunky.

## Reused and new

| Moment | Sound | New? |
| :--- | :--- | :--- |
| A blow that doesn't break | the fight's light, medium and heavy hits | reused |
| **The break** (toughness spent, body open) | a short low crunch over the blow that did it | **new: `horde.break`** |
| **Juggle hits** | the fight's own hit, a little higher and louder each time: blow 1 as normal, blow 8 about 3 semitones up and 3 dB louder | reused, a rule |
| The low bounce (left alone) | the felled thud (`horde.fell`), quiet and a little higher | reused |
| **The slam** | a deep body hit with dirt and grit, over the crater's own sound (sized by the blow) | **new: `horde.slam`** |
| Down for good (second landing) | the felled thud at its normal level. A light no longer drops a body, so the thud moves here | reused |
| Bruiser guards | the guard thud, lower for a bigger body | reused |
| Charged strikes | the fight's charge hum and full-charge tick, and a new spoil sound (see below) | reused, **new: `horde.spoil`** |
| Beam: charge, fire, the column, the signature | the fight's beam sounds | reused |
| **Beam through a crowd** | one tearing rush for the beam, then a small thud for each body after the first, not a heavy hit a body (built: the front reaches the bodies on different ticks, so a rush a tick would have been a rush a body) | **new: `horde.sweep`** |
| Waves row, result card, knock-out energy | the menu sounds that exist; no sound for energy | reused |

## Charged strikes (built on 3ce1cd569; as built: [horde-sounds.md](horde-sounds.md))

What the park does: B and the right stick's strike are held and thrown at release. A hold climbs the fight's stages (live ticks 12, 28, 46) and says `horde_charge` "start", "release" (the level) or "spoiled".

**The screen's stage cues are not heard today.** `stick_stage` only sounds through the co-op set (`coop_cues.json` `enabled`), which is off on main and not a trial switch. So a hold in Pile-On would be silent unless this adds it.

| Moment | Cue | Sound |
| :--- | :--- | :--- |
| The press | `horde_charge` "start" | **none**, so a tap sounds as it does today |
| Level 1 reached (12 ticks) | `stick_stage` 1 | the fight's charge hum (`charge.hum`) starts |
| Level 2, when the hold can go higher | `stick_stage` 2 | one quiet tick (`charge.tick.light`) |
| Top: level 3, or the most the fighter has | `stick_stage` at min(count, 3) | the fight's full-charge tick (`charge.tick.heavy`), once a hold, "[charged]" |
| A stage the energy can't pay | `stick_stage` "capped" | the dull knock (`grip.refuse`) |
| Release | `horde_charge` "release" | the hum is cut. No sound of its own: the blow is the sound |
| The charged blow lands | its damage | level 1 as a heavy is now; level 2 +1 dB and a little lower; level 3 +2 dB, lower still, with a second low hit under it |
| Spoiled | `horde_charge` "spoiled" | the hum is cut; **new `horde.spoil`**, a short falling fizzle and a dull thump, "[charge lost]" |

- The hum is under a second long. A longer hold goes quiet after the full tick, as a fight's does.
- If the co-op set is ever switched on, its stage ticks play and these two ticks stand down.
- Everything sits in a `charge` block of `horde_cues.json` (a Tools schema grant). With `charge.enabled` off, no cue comes and nothing changes.
- Checks, on real voices: a tap adds no sound; one hum, one full tick and one spoil a hold; no hum left after a release or spoil; a level 3 hit measures louder than a tap; main unchanged.
- **UI needs** a string for "[charge lost]" (class `horde.spoil`).

## Keeping a crowd readable

With toughness doubled and up to 8 blows a juggle, there are far more hits a second than today.

- **Hits** stay under the fight's existing voice caps.
- **Break:** at most 2 voices, at least 4 ticks apart. A beam that breaks five bodies at once is one crunch or two.
- **Slam:** at most 2 voices, ranked just under the rear warning (64 against 66), so it never takes that voice.
- **Bounce and guard:** 2 voices each, quiet.
- **Nothing ducks the mix.** The dip stays the rear warning's signal.
- **A rule with two layers gets a cap of at least 2**, so no layer is lost.

## What I need from Encounter and Simulation

Cues in the sim's usual shape (actor, text, source). Without these I can't tell a juggle hit from a standing one.

| When | Cue | actor | text | source |
| :--- | :--- | :--- | :--- | :--- |
| The blow that breaks a body | `horde_break` | the body | its kind | the seat ("p1", "p2") |
| A blow on a broken body in the air, same tick as its damage | `horde_juggle` | the seat | the count, 1 to 8 | the body's keys |
| First landing, left alone | `horde_bounce` | the body | | |
| The landing of a slam (the landing, not the swing) | `horde_slam` | the body | the blow's level | the seat |
| Down for good | `horde_fall` "down" | the body | "down" | its kind |
| A bruiser's guard | damage of kind `guard`, or a cue | | | |
| Beam on a pack body | damage of kind `beam`, one a body | | | |

If the break reuses `horde_fall` "sent" and "launched" instead, say so: today's code treats a second "sent" as the landing, and that rule would have to change.

## How it ships

- Everything sits in a `juggle` block of `horde_cues.json`, read only while Encounter's `juggle.enabled` and `beams.enabled` are on. With them off, nothing changes. The schema needs a Tools grant.
- `horde_sound_check` gets rows on real voices: one sound for each break, bounce, slam and down; the juggle's pitch climbs; a stage-6 beam in a crowd keeps within its voices; main unchanged with the switches off.
- Two clips off the game's own players for Orb: a juggle into a slam, and a beam through a crowd.

## Open

- **The felled thud is still Orb's pick** (old or new, `fell-vs-chunky`). It now also carries the bounce and the down, so the pick matters more.
- **For Orb after the first build:** does the climbing pitch read as a combo, or as a toy? If a toy, the steps come out and only the level rises.
- **Checked against the park:** a charged strike in Pile-On does not send the fight's B-charge cues (`windup` "charge", `charge_full`), so the Pile-On mapper plays the hum and tick itself, from the cues above.
