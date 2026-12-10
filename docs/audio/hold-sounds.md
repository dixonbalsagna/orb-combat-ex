# Hold to go: its sounds (Audio and Music, 2026-12-09)

For Pile-On with the kept target and `target.hold` on (Encounter's landing 020c684d0, `sim/director/horde.gd`; the record is `docs/director/runs/b16fc0a3e/w12-hold-to-go/`). Both switches are off on main, so none of this is heard today. Nobody has listened to it; the levels are first values, judged on paper.

Code: none new. `audio/audio_horde.gd` already reads a rule by the cue's text and source, and the knock's rules are the ones from [target-sounds.md](target-sounds.md). Numbers: `audio/data/horde_cues.json` (`horde_target` key `hold`, and the new cue `horde_hold`). Check: `audio/tools/horde_sound_check.gd`, the sections "hold to go" and "hold to go in the real sim".

## What sounds

| Cue | Sound | Why |
| :--- | :--- | :--- |
| `horde_target` `hold` (the held press took whom it turned you to face) | **the knock**, the same rule and the same rations as a press that changes target: 10 dB under a light blow, caption `[new target]`, one in 30 ticks, never more than 2 in a second | Game Design asked for "the change's sound". Unlike a press taking a target from nobody, nothing carries it: the swing was ten ticks ago |
| `horde_hold` `go` (a flight starts, at your kept target or at the one just taken) | **one low whoosh** at the flier: the existing `rush.whoosh`, a little lower (pitch 0.78), set 11 dB down (a peak 15 dB under a landed light blow; about half a second long at that pitch), no caption, class `horde.hold`, one at a time | The flight is otherwise silent (the sim parks it as a still rush and sends no rush event), so with a kept target nothing says the hold took. With a take it comes on the same tick as the knock |
| `horde_hold` `stop` (any of the 15 causes) | **nothing** | Each cause already has the sound of what ended it: the blow's own sounds on arrival and a block, the hit's, the dodge's, the guard's. A let-go or a fall is something the player did or saw |

A take with the body already in reach (no flight, the lunge takes over) sounds the knock and no whoosh. A tap sends no cue and makes no sound.

## What the checks prove

- Every start and stop the sim can send (2 and 15 causes) is in the data; the stops are silent, each with its reason.
- In the real sim, staged as Encounter's T16 does: nobody as the target, X held 16 ticks, the take on tick 10 sounds the knock then the whoosh; with a target kept, the start sounds the whoosh alone; the stop and the arrival sound nothing; the hold off, or a tap, nothing.
- In six seeded matches of a player who holds a press every 200 ticks: every start heard once, at most 2 whooshes in any second (the records say the closest two starts).
- In the mashing match (the kept target's check), the hold on changes no knock count (the most still 2 a second), and the sim's state is the same with the sound read or not.
- With either switch off: no hold cue, no whoosh, no hold knock.

## What the sound could not prove

How it sounds. The whoosh is an old sound at a new level, the knock is Orb's to judge at the first switch-on build, as before. If a run of holds ever chatters, the fix is a gap rule like the knock's (a small Tools grant for the schema key); the physical floor is a fresh press and ten ticks held per flight, and the measured closest two starts are in the records.
