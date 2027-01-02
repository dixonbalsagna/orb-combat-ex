# The change of target: its sound (Audio and Music, 2026-12-09)

For Pile-On with the kept target on (Encounter's `docs/director/pending/w11-kept-target/`; the stand-in's feel page `docs/ep/proposals/target-feel-spec.md`, sections 2 to 5). **The sound is only a back-up to the body's own turn** (the stand-in's rule: you know who you will hit by looking at your fighter). It is heard only when a change could be a surprise. Nobody has listened to any of it, and the numbers are the feel page's first values.

Code: `audio/audio_horde.gd` (`_target`, `_allowed`). Numbers: `audio/data/horde_cues.json` (`horde_target`, `target_limit`, the sounds `horde.target` and `horde.letgo`). Check: `audio/tools/horde_sound_check.gd`, the section "the change of target". The switch is the sim's: with `target.enabled` false the sim sends no `horde_target` cue and nothing here sounds.

## Which change sounds

The cue is `horde_target`; its text is the cause and its source is `keys|had|own` (the new target's keys, 1 if the player had a target, 1 if their own blow felled it).

| Cause | The player had a target | Sound | Why |
| :--- | :--- | :--- | :--- |
| `point` | no | none | the swing that follows carries it |
| `point` | yes: one enemy to another | **the knock** | a stick held to move can choose by accident: this is the one place a surprise can happen |
| `press` | no | none | it fires nearly once a second in a run, so a sound would chatter |
| `press` | yes: the enemy on you, the target far | **the knock** | one living enemy to another |
| `fall`, their own blow felled it | yes | none | the knock-out's own sound carries it (about twice a second in a run) |
| `fall`, someone else felled it, or it left | yes | **the knock**, even to nobody (then at the player) | they did not cause it |
| `leash` | yes | **a soft let-go**: one falling thump, 15 dB under a light blow, no caption | rare, and they flew away themselves |
| `escape` | yes | none | the escape has its own sound |
| `horde_blow` "air" from `kept` (a kept press dropped after a knock-out) | | none, **and no `[miss]` caption** | it happens on about two knock-outs in three for a masher; a whiff would read as a miss the player did not make |

The refused shot (`press_refused` with `horde_none`) is Audio's coop set (`audio_coop.gd`), which is off in the build today; nothing here changes it.

## The knock

- **Low, short and round,** like a knuckle on a heavy door: two tones (250 to 190 Hz and 110 to 80 Hz) and a tick of low noise, 54 ms long, audible to about 30 ms, no ring. Its heard centroid is 283 Hz (limit 340, in `tone_check`).
- **About 10 dB under a landed light blow** (raised 0.8 dB on 2026-12-12, to -9.2 dB in the rules, so it sits there beside the chunky light as well: beside the thin light 9.2 dB under by peak and 9.9 by its first 120 ms, beside the chunky light 10.2 and 12.4; it was 10.0 and 10.7, and 11.0 and 13.2): before the raise its peak was 10.0 dB under `impact.light`'s, and its average level over the first 120 ms 10.7 dB under. 68% of its energy is above 180 Hz, where a small speaker plays (the light blow's 50%), so it is not lost on a laptop.
- **From the new target's side,** at the new target's place, its pan held to 60% (`far.pan`; the distance does not take it down). With nobody, at the player.
- **Caption:** `[new target]` when somebody was taken, and `[target gone]` when nobody was (the same knock). On screen: "New target" and "Target gone", by UI's rules for `horde.target` and `horde.target.gone` in `ui/data/sound_captions.json`. The let-go has none.
- **A player's own knock replaces their last:** one voice a player (`horde.target.<slot>`).

## The rations (`target_limit`, in sim ticks, a player at a time)

- At most **one knock in 30 ticks** (half a second).
- A change nobody caused (a fall someone else made, or the target leaving) **skips that gap, but two knocks are never closer than 15 ticks.**
- **No player hears more than 2 knocks in any second (60 ticks).** The check proves it on a seeded storm of changes and on the real matches.
- A change that is not heard still has its body cue; the sound is only ever the back-up. The let-go is counted among the knocks.

## For Orb's later listen

`target-knock-vs-light.wav` (in the park, not in the patch): a landed light blow, the knock, again three times, then the let-go and a light blow, at the game's level. And `horde-target-knocks-in-play.wav`: the knocks of a real match. To judge: is the knock easy to miss, or does it ever compete with a hit?
