# Parked: the change of target's sound (Audio and Music, 2026-12-09)

For the target spec's step 2 (the sound part), against main plus Encounter's `docs/director/pending/w11-kept-target/`. The page for the sound (which change sounds and why, the knock, the rations, what to judge) is `docs/audio/target-sounds.md`. All of it is made by code that AI wrote; nobody has listened to it, and the numbers are the stand-in's first values (`docs/ep/proposals/target-feel-spec.md`).

## The patches

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `w11-target-cues.patch` | Audio | `audio/data/horde_cues.json` (the `horde_target` rules, `target_limit`, the sounds `horde.target` and `horde.letgo`, a silent `horde_blow` "air" from `kept`); `audio/audio_horde.gd` (the mapping by cause and the rations); `audio/tools/horde_sound_check.gd` (the change rows and a real match with the switch on); two sounds in `tone_check.gd` and the sound proof | 47680d8b7ca4 |
| `grant-tools-target-cues.patch` | **Tools (grant)** | `tools/schemas/audio-horde-cues.schema.json` (the new keys `target_limit`, `far`, `limit`, `uncaused`) and 4 self-test cases | 60c29767f5f9 |

- **Apply, from the repo root:** `git -c core.autocrlf=false apply <patch>`; both together (the data job rejects the new keys without the schema). Nothing else: no `ci.yml` line (`horde_sound_check` is in CI), no table to regenerate.
- **Base:** main `260db9503`, checked to apply there; both also apply over main plus the w11 park. **They can land before or after it,** and the data is inert until the sim sends `horde_target`: with the switch off, nothing changes. On main without w11 the real-match rows for the target skip and say so.
- **UI's caption rule** (`ui/data/sound_captions.json` `horde_target`, class `horde.target`, "New target") is already on main and keys on the class this data now has, as the EP asked; the knock's caption string is `[new target]`. The let-go has none.
- 0 CRLF in every file. The WAVs are for listening only.

## Acceptance, row by row

| # | Asked | Result |
| --: | :--- | :--- |
| 1 | `horde_target` by cause, had and own as the feel page says | **Done, 12 rows.** Quiet: `point` and `press` from nobody, your own fall, `escape`. The knock: one enemy to another by `point`, the enemy on you by `press`, a fall someone else made (also to nobody, then at the player). A soft let-go (15 dB under a light blow, no caption) for `leash`. A kept press dropped (`horde_blow` "air" from `kept`): none, and no `[miss]`; a fresh one still whiffs |
| 2 | Rations | **Done.** One knock per player in 30 ticks; a change you did not cause skips that gap but never sounds within 15 ticks of the last; **and no more than 2 in any 60 ticks.** Rows: the gaps at 0, 10, 29, 30 ticks; two players apart; a change nobody caused at 9 and 16 ticks; the window full; a seeded storm (1,100 changes over 100 seconds, two players) with the most in any second 2 and every gap kept; and in the real matches below |
| 3 | The real-match check passes with the switch on; nothing changes with it off | **Yes.** `horde_sound_check`: 65 rows, 0 failed, on main + w11 + patches. The match (two seeds, a pad leaning every way and mashing, one seat then two): 565 changes of target said (`fall` 331, `press` 154, `point` 74, `leash` 6), **every one in the data, 19 knocks heard** (the most in any second 2). With the switch off: no `horde_target` cue is sent and none is heard; `host_check`'s cue logs and sim hashes are identical on main, on main + patches, and on main + w11 + patches |
| 4 | A tone check or render of the knock against a light blow | `tone_check`: the knock's heard centroid 283 Hz (limit 340), the let-go's 136 Hz (limit 200). **Against `impact.light`: peak 10.0 dB under, average over the first 120 ms 10.7 dB under;** 54 ms long, audible to 31 ms, no ring; 68% of its energy above 180 Hz (the light blow's 50%), so a small speaker plays it. Render: `wav/target-knock-vs-light.wav` |
| 5 | 0 CRLF; content screen 0 | 0 CRLF; content screen 0 failing hits; record paths 0 |

## Listening files (`wav/`, not in the patches)

At the game's level (the limiter's +5 dB), no distance or stereo.

| File | What | sha1 |
| :--- | :--- | :--- |
| `target-knock-vs-light.wav` | a landed light blow, the knock, three times, then the let-go and a light blow | 03a1025f45a4 |
| `horde-target-knocks-in-play.wav` | the 9 knocks of the first 10 seconds of a real match after its first knock, alone (no hits under them) | e547d63565d2 |

## Proof (`records/`)

Every other audio check, the sound proof and `warm_async_check` pass on main + patches and on main + w11 + patches (`records/audio-checks-summary.txt`). The data validator (351 files, 0 errors), its self-test (10,510 of 10,510), the workflow check, the check-scripts ratchet (54 at 54) and the determinism lint are clean on a fresh copy with both patches.

**Not proven:** how it sounds; whether 10 dB under a landed light blow is right once a pad is in the hand (the feel page judged it on paper, and so did I); the 6-tick turn and the rumble tap (Animation's and Controls'); a player's play (the pad is a script); keyboard play, where the knock and the body cue must each work alone; the web build; Team Battle (the feel page's table is meant for it later, and nothing here is specific to Pile-On except the cue's name).

**Two things worth the EP's eye:**
- **A rule the page did not state:** a player can have 2 knocks in a second only; with changes nobody caused (a partner felling your targets one after another) the third is silent even though 15 ticks have passed. That is the feel page's own "no more than 2 in any second" over its "skips that gap".
- **The ear-weighted level.** By A-weighted energy over the whole knock the knock is far quieter than a light blow (it is short); by peak and by average level it is 10 dB under, as the page asks. I used the two the page names. Orb's listen decides.
