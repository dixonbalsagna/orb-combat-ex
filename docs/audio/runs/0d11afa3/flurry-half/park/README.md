# flurry-half: a light that counts half sounds lighter (Audio and Music, 2026-12-11)

Brief: the EP, for Encounter's `gb020-flurry` (docs/director/pending/gb020-flurry/, Game Design's rulings section 7). Built on main 53aec029f; applies to main 0d11afa38 and to main plus Encounter's three flurry patches.

## What changes

1. **The `half` entry.** `horde_blow` text `half` is in the horde cue data, so `horde_sound_check`'s "every cue the sim sends is in the data" row passes when the flurry is on. It lands with Encounter's park (or before it: with the flurry off the cue never comes).
2. **The lighter hit.** On a half, the light's own hit (the brawl's `impact.light`) is made lighter. The half cue has no voice of its own, because a second voice on top would be louder, not lighter. `audio_horde.gd` keeps the batch's halves; `audio_brawl.gd` asks, for each plain light hit, whether it is one (the seat's light on the body with the cue's keys). If so it plays the new `horde.half` at -3 dB and pitch 0.9 in place of the light's sound, in the light's own class, cap and rank, so the caps are the plain light's.

`horde.half` (new recipe, 4 takes): the light's two falling bodies and a low noise, with the click and the bright noise left out, and shorter.

| (plain light against half, 3 seeds) | Plain light | Half |
| :--- | ---: | ---: |
| Peak | -9.3 to -10.9 dB | 7.0 dB under it |
| First 250 ms | -26.9 to -28.5 dB | 8.1 dB under it |
| Heard centroid (the check's ear weighting) | 1018 to 1066 Hz | 539 to 542 Hz |
| Audible | 65 to 67 ms | 30 to 31 ms |
| Share above 2 kHz (tone_check, first 64 ms) | 3.9% | 1.4% |

In a run of lights (the brawl's rattle from the fourth light in a second, the quieter `lite` sound) each half is still at least 2 dB under the plain light of its place (worst place: 4.9 dB under on the peak, 3.1 dB on the first 250 ms). A masher's real match: 76 halves in 409 grunt lights, each heard as exactly one lighter hit.

Nothing else changes: guarded lights, mediums, heavies, bolts, falls, captions. With the flurry off nothing changes at all, and `horde.half` is warmed only when `blow.flurry.enabled` is on.

## Listening pair (`wav/`, not in the patch; 1.9 MB)

| File | What |
| :--- | :--- |
| `light-then-half.wav` | Three plain lights, three halves, then plain and half alternating, one every 3/4 second (no rattle). The clearest A/B of the two sounds. |
| `masher-before.wav` / `masher-after.wav` | The same ten seconds of a seeded Pile-On, a masher on X (seat 0 only): before, every light plain; after, each half lightened. Hits, falls and swings only. |

Rendered at the same gain, no limiter, no levelling (the masher pair peaks at about -1 dB, the other at -6 dB); nothing else of the game is in them.

## Files

| File | What |
| :--- | :--- |
| `flurry-half.patch` (sha1 1c1590a70b67, +186 -4, 0 CRLF) | `audio/audio_horde.gd`, `audio/audio_brawl.gd`, `audio/audio_bank.gd` (warm only with the flurry on), `audio/data/horde_cues.json` (the rule and the recipe), `audio/tools/horde_sound_check.gd` (section "the flurry's half", and its real-match part), `audio/tools/tone_check.gd` (limit 650 Hz), `audio/audio_proof.gd` (the sound's row), `docs/audio/horde-sounds.md` |
| `records/` | the new rows, the 21-check run, the plain-main run; no user paths |

No grant, no sim file, no schema change (the rule's numbers sit in the existing rule keys; the schema is closed to new top-level keys, so none was added).

## Checks

| Check | Result |
| :--- | :--- |
| All 21 audio checks, on main plus Encounter's three flurry patches plus this | exit 0, 0 FAIL, 0 script errors (`warm_async` and `host` included) |
| `horde_sound_check` | 0 failed; 15 new rows plus the contract row for `half`. On plain main plus this patch also 0 failed (the real-match flurry rows skip: no flurry in that build) |
| `validate.js` | 354 files, 0 errors, the same 2 no-schema warnings as main |
| `git apply --check` on the repo | passes |

## Not proven, and left out

- **Nobody has listened.** "Lighter" is judged by level, length, pitch and brightness only. The `light-then-half.wav` pair is the one to hear first.
- **Bolts are not lightened.** A bolt that counts half says `half` too, but a bolt's hit does not go through the brawl's light hit (it goes through the shot's damage and the blast rules), and I did not follow how a bolt on a pack body sounds today. Its sound is unchanged and the cue is unused for it. If Orb wants bolt halves lighter too, that is a second small piece of work.
- **Two lights by one seat on one body in one tick** get one lighter hit between them if one half is said (the staged row). If the sim says a half for each, both are lightened. I did not see a real run with two lights on one body in a tick.
- The look gate is not mine: this is sound only. The picture of a half (the smaller spark) is VFX's and Animation's.
