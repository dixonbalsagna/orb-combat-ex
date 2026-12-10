# w12-hold-cue: the sounds of hold to go (Audio and Music, 2026-12-09)

Brief: the EP, 9 Dec ~23:30. Encounter's landing 020c684d0 (`sim/director/horde.gd`, behind `target.hold`, off on main). Built on main as of 8763da056.

## What it does

- **The take's knock:** `horde_target` with text `hold` (a held press took whom it turned you to face) sounds the knock, by the same rule and the same rations as a press that changes target (one in 30 ticks, never more than 2 in a second, 10 dB under a light blow, `[new target]`).
- **A flight's start sounds one low whoosh** (`horde_hold` `go`, both causes `target` and `take`): the existing `rush.whoosh` at pitch 0.78, a peak 15 dB under a landed light blow, no caption, one at a time. With a take it lands on the same tick as the knock.
- **A flight's stop is silent** (`horde_hold` `stop`, all 15 causes): each already has the sound of what ended it.

**Which I chose, and why:** the knock alone would leave a hold at a kept target without any sound at all (the sim parks the flight as a still rush and sends no rush event, so no other sound says it took), and a held button is the one input whose result arrives ten ticks late. So the whoosh adds a thing. The stops add nothing: a let-go, a dodge, a guard, a hit, a fall and a blow are each heard already.

Docs: `docs/audio/hold-sounds.md` (new, to be committed with the park).

## Files

| File | Owner | What |
| :--- | :--- | :--- |
| `w12-hold-cue.patch` (sha1 255d6df70f09, +304 -8, 0 CRLF) | Audio | `audio/data/horde_cues.json`: the `hold` rule under `horde_target`, the new `horde_hold` cue. `audio/tools/horde_sound_check.gd`: the new sections |
| `wav/hold-take-and-flight-vs-light.wav` (sha1 31051f62679a) | Audio | For Orb's later listen: a light blow, a take (knock and whoosh), light, a start at a kept target (whoosh alone), again. Not carried by git apply; keep it with the EP's backup |
| `records/` | Audio | The checks' output, user paths removed |

No Tools grant: the schema already accepts the new cue and key (`validate.js` 351 files, 0 errors; self-test 10,510 of 10,510). No new sound recipe, so `tone_check` and the proof rows are unchanged. No sim file, no `ci.yml`.

## Acceptance

| Row | Result |
| :--- | :--- |
| `horde_sound_check` | 0 failed (81 rows ok) |
| The other audio checks (babble, sets, beat, brawl, carry, coop, moments, status, tone, tug, warm, warm_async, web_policy, world, scene, beam_sound, score, chunk, snap, host) and the sound proof | all pass |
| The golden unchanged | no sim file touched; `host_check` on main and on main + the patch: the same three seeds' sim hashes and the same cue logs (88b4ebd6b45ece89 / 295cb13be8e67f98 for seed 4, and the other two), line for line |
| The switch off, nothing new plays | the real mashing horde match with the kept target off, and with it on and `hold` off: no hold cue is sent, no whoosh, no hold knock. And `host_check`'s cue logs (matches without the horde) are identical to main's, line for line |
| The sim's state | the same with the sound read or not, `hold` off and on |
| Rate | six seeded matches of a player who holds a press every 200 ticks: 4 flight starts, 4 whooshes, 6 takes (2 had the body in reach, so no flight and a knock only), the most whooshes in any second 1, the closest two starts 1,030 ticks apart. In the staged sim (Encounter's T16 layout): the take sounds the knock then the whoosh, a kept target the whoosh alone, the stop and arrival nothing, a tap or the switch off nothing |
| Other gates | content screen 0 failing hits; record-paths 0; determinism lint ok; `git apply --check` of the patch on the live tree passes |

## Apply

`git apply w12-hold-cue.patch` at the repo root (never point an apply script at the root; `--check` is fine). Then commit `docs/audio/hold-sounds.md` with it. Nothing needs the `ci.yml`.

## Not proven

- How it sounds. The whoosh is quiet and the knock is as before; Orb's listen at the first switch-on build decides. The levels are one number each in `audio/data/horde_cues.json`.
- A masher never flies (a mash restarts the hold), so the real mashing match sends no flight; the flights above come from a held-press player. A hold-heavy human may produce faster runs of starts: the physical floor is a fresh press and 10 ticks held per flight. If it chatters, a gap rule like the knock's is the fix and needs a small Tools grant for the schema key.
- Hold to go with 2v2 or Team Battle, a pad, or the web build.
