# skid-tear: the long tear of a skid, on VFX's step list (off; checks pass)

Audio, 22 December 2026. What plays and why: [ground-breaks.md](../../ground-breaks.md) section 9. The mock clip it is built to: `../ground-breaks/clips/throw-tier3-folded-range.wav`.

## The patches

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `skid-tear.patch` | `audio/audio_tear.gd` (new), `audio/synth/tear_synth.gd` (new), `audio/data/tear_cues.json` (new), `audio/tools/tear_check.gd` (new), and a few lines in `audio_bank.gd`, `audio_cues.gd`, `audio_world.gd` | Audio's |
| `grant-tools-tear-schema.patch` | `tools/schemas/audio-tear-cues.schema.json` (new), its line in `map.json`, 4 cases in `fixtures/cases.json` | **Tools' (a grant)** |

Both apply to main, with or without VFX's `skid-slabs` applied first. Land the two together.

## What it does

- Off by `enabled` in `tear_cues.json`. It also stays off while `render/vfx/skid_steps.gd` is not in the build, so it is safe to land before `skid-slabs`; it is silent until both are there.
- Follows each sliding body with the same `begin` and `advance` calls VFX makes, so one step is one slab and one sound.
- A loop under the body (level and pitch follow the speed, 6 dB down for a moment under a hit or a voice), a crack-and-thud on each step, the heap where the body stops, the ground settling and three last pieces. It thins over the last 4 body heights (by speed share), before the heap.
- A skid on the feet, a hop off an edge and a slow bump raise no heap; feet are silent here.
- At most 2 tears at once. While one is heard, the world's ordinary slide sound stands down there.
- Reads the fighters and the ground; writes nothing.

## Not in it

- **The touch** (the ground's break where the body lands): today's crater sound plays. The break recipes are the ground-breaking park still to come.
- The other seven rocks' own pieces: every rock plays the folded range's slab until the planet says which rock it is.
- Ground change mid-skid cross-fades the bed by time (120 ms), not over 2 body heights.

## Gates (22 December, 03:03)

On a copy of main with VFX's `skid-slabs` and these two patches: import, `tear_check.gd`, `scene_check.gd` and `warm_check.gd` all pass with no script errors; `validate.js` 0 errors and its self-test 10855 of 10855; content screen 0. The staged skid gave 8 pieces at ticks 5, 14, 20, 26, 33, 41, 52 and 70, the clip's own steps one tick on. The check stages a skid by writing the slide's fields, so it is **not proof of a skid in a fight** (VFX could not drive the sim's own slide from a posed fighter either); Combat's `throw_probe.gd` is the way to get that, one run shared with VFX.

Not run: the other audio checks, and the check with the switch off on main without `skid-slabs` (the tear is silent there by the same switch).
