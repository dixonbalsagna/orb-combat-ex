# The partner inset: two low cues (plan)

Audio, 2026-12-20. A plan for Game Design's [rulings of 20 December](../design/rulings-2026-12-20.md), section 8: a strip opens on your screen to show your partner's big moment, and Audio gives it "a short, low cue as it opens, one for stakes and one for awesome, never over a tell's sound". Built 20 December (what plays: [horde-sounds.md](horde-sounds.md), "The partner inset"). Numbers below were the first values; the file's own `inset` block has the ones that ship.

**The idea:** the picture does the telling. The cue only says "look at the strip, and which kind", so it is short, low and sits under the fight. Our own synthesis, low and chunky (Orb, 2026-10-16), never tinny.

## The two cues

| Kind | Meaning | Sound | Length | Level |
| :--- | :--- | :--- | ---: | :--- |
| **Stakes** (partner in danger) | the partner is knocked out, in a last stand, in a beam struggle or about to be hit at under a fifth | **`inset.stakes`, new**: a low swell that settles into one soft, heavy thump, like a pulse that slows. It falls, so it does not read as good news | about 0.5 s | -14 dB at the listener, under the fight's hits |
| **Awesome** (partner's big moment) | a transformation, a beam through five bodies, a big launch, a long juggle's slam | **`inset.awesome`, new**: a low, warm rise with a little body, which opens up rather than falling. It is lower and slower than the ready form's chime so the two are never mixed up | about 0.5 s | -14 dB at the listener |

- **At the listener, not at the partner.** The partner may be across the planet, and the strip is a picture of them, so the cue is in the middle and not panned.
- **One voice each**, in classes `inset.stakes` and `inset.awesome`, ranked under the fight's hits and under every tell.
- **Never over a tell.** If a tell (a one-shot sound of rank 66 or more: the rear warning, the brink call, a perfect block, the wave's horn, a knock-out) sounded in the last 20 ticks, the cue waits until 20 ticks after the last one, checked every tick, and is dropped after 90. Nothing dips the rest of the mix.
- **Rate:** Camera's rules already keep them apart (an awesome one every 20 s, two stakes 6 s apart), so Audio adds only a floor of 3 s between two cues of one kind.
- **Captions are UI's.** The rule is by class (`inset.stakes`, `inset.awesome`); the cue's group is `inset.<partner slot>`, so UI names the partner (it is heard at the listener, so the nearest fighter would be wrong). A stakes moment with no strip still plays its cue and caption, unless it is in your own picture; an awesome one only with its strip.

## What I need

The inset is drawn by the render side and never touches the sim, so there is no sim cue to read. Two things from the EP's side:

1. **A call, not an event.** For every stakes moment of the partner (on a confirmed tick, online), and for an awesome one only when its strip opens, the host calls `AudioCues.partner_inset(S, kind, partner_slot)` with `kind` "stakes" or "awesome", as it calls `AudioCues.flash` today, and plays what it returns. Camera's cue names, when set, are the `kind` words. Audio builds this and a check for it (a stand-in host call).
2. **The setting.** "Partner inset: all / stakes only / off" is the render's: the host calls only for strips it opens, so Audio has no setting of its own.

## How it ships

- As built: an `inset` block in `horde_cues.json` (no file of its own, and no switch of its own: the host's call is the switch, behind `partnerInset`), and a schema grant for Tools.
- Checks on real voices: one voice a cue, the wait behind a tell and the drop, the floor between two of a kind, the level under a fight's heavy hit measured, silence with the switch off.
- A clip off the game's players for Orb: a fight with both cues in it, the second after a rear warning.

## Open

- **Orb to judge, once heard:** are the two kinds tellable apart without looking, and low enough?
- **Camera's cue names** and the host's call site. Everything else can be built before.
