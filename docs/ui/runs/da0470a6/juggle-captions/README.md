# Parked: captions for the juggle's two sounds

UI & UX, 2026-12-20, on the EP's brief. **Lands with or after Audio's `np-b-sounds`** (and its Tools grant): my check that each caption rule names a class Audio has fails without it. No grant of its own.

| Patch | Owner | What | sha1 |
| :--- | :--- | :--- | :--- |
| `juggle-captions.patch` | UI | two rules, two words, one check, pseudo-locale, the captions page | 11425de63549 |

With Captions on: a slam says **Slam** (priority 64), a body broken open says **Broken open** (56), one second each, ranked as Audio ranks the sounds: under the rear warning (82), over a heavy hit (45). No name: the body is not a fighter. **Behind the juggle switch:** the sim sends neither cue with `juggle.enabled` off, so no line can appear; the UI reads no switch of its own.

## Gates

`ui/tools/hud_check.gd` 9,244 checks, 0 failed; `frame_cost_check.gd` 14, 0 failed; `node tools/validate.js` 0 errors; the data job fails the one step main's copy fails in a scratch tree. Applies in order with every other pending UI park. Not seen in a match or as a still.

## Words for Legal

"Slam", "Broken open".
