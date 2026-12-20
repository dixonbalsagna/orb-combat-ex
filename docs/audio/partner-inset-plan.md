# The partner inset: two low cues (plan)

Audio, 2026-12-20. A plan for Game Design's [rulings of 20 December](../design/rulings-2026-12-20.md), section 8: a strip opens on your screen to show your partner's big moment, and Audio gives it "a short, low cue as it opens, one for stakes and one for awesome, never over a tell's sound". Nothing is built or measured yet. All numbers below are first values.

**The idea:** the picture does the telling. The cue only says "look at the strip, and which kind", so it is short, low and sits under the fight. Our own synthesis, low and chunky (Orb, 2026-10-16), never tinny.

## The two cues

| Kind | Meaning | Sound | Length | Level |
| :--- | :--- | :--- | ---: | :--- |
| **Stakes** (partner in danger) | the partner is knocked out, in a last stand, in a beam struggle or about to be hit at under a fifth | **`inset.stakes`, new**: a low swell that settles into one soft, heavy thump, like a pulse that slows. It falls, so it does not read as good news | about 0.5 s | -14 dB at the listener, under the fight's hits |
| **Awesome** (partner's big moment) | a transformation, a beam through five bodies, a big launch, a long juggle's slam | **`inset.awesome`, new**: a low, warm rise with a little body, which opens up rather than falling. It is lower and slower than the ready form's chime so the two are never mixed up | about 0.5 s | -14 dB at the listener |

- **At the listener, not at the partner.** The partner may be across the planet, and the strip is a picture of them, so the cue is in the middle and not panned.
- **One voice each**, in classes `inset.stakes` and `inset.awesome`, ranked under the fight's hits and under every tell.
- **Never over a tell.** If a tell (a sound of rank 66 or more: the rear warning, the brink call, the charge's full tick) sounded in the last 20 ticks, the cue waits up to 20 ticks and is then dropped. Nothing dips the rest of the mix.
- **Rate:** Camera's rules already keep them apart (an awesome one every 20 s, two stakes 6 s apart), so Audio adds only a floor of 3 s between two cues of one kind.
- **No caption of its own.** The strip is the picture. If Accessibility wants a line, the class is there for UI.

## What I need

The inset is drawn by the render side and never touches the sim, so there is no sim cue to read. Two things from the EP's side:

1. **A call, not an event.** When the strip opens (on a confirmed tick, online), the host calls `AudioCues.partner_inset(S, kind, partner_slot)` with `kind` "stakes" or "awesome", as it calls `AudioCues.flash` today, and plays what it returns. Camera's cue names, when set, are the `kind` words. Audio builds this and a check for it (a stand-in host call).
2. **The setting.** "Partner inset: all / stakes only / off" is the render's: the host calls only for strips it opens, so Audio has no setting of its own.

## How it ships

- A `partner_inset` block in a new `audio/data/inset_cues.json`, with its own `enabled` (off on main, on in Orb's build with `partnerInset`), and a schema grant for Tools.
- Checks on real voices: one voice a cue, the wait behind a tell and the drop, the floor between two of a kind, the level under a fight's heavy hit measured, silence with the switch off.
- A clip off the game's players for Orb: a fight with both cues in it, the second after a rear warning.

## Open

- **Orb to judge, once heard:** are the two kinds tellable apart without looking, and low enough?
- **Camera's cue names** and the host's call site. Everything else can be built before.
