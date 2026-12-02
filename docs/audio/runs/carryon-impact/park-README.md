# The distant impact at a carry-on's end (Audio and Music, 2026-12-01; parked)

The EP's brief (Game Design `wave1-balance-read.md` section 6 item 6). What it does, its numbers and its gaps: `docs/audio/beam-trial.md`, new section "The distant impact" (in the patch). **Nobody has heard it.** Off with the beam trial: it plays only while `beam_trial_cues.json` `enabled`, its `distant.enabled` **and** the trial's own switch are on.

## Apply

Together, in one commit, on main `de0e4cd5` (checked with `git apply --check` on both):

| Piece | Owner | What |
| :--- | :--- | :--- |
| `carryon-impact.patch` | Audio | the mapper (`audio_beam_trial.gd`), the far-sound path in `audio_voices.gd` and `audio_cues.gd`, the data block and three recipes in `beam_trial_cues.json`, the checks (`beam_sound_check.gd` section 8, three limits in `tone_check.gd`), the docs |
| `grant/tools-schema-and-cases.patch` | Tools (grant asked) | the schema for the new `distant` block, two fixture cases |
| `wav/*.wav` | Audio | listening renders of the three sounds (made from the recipes by the game's own synth; **the game does not load them**: it makes the sounds at run time). The brief asks for them to be committed: `git add` them at `docs/audio/carryon-impact/` (the folder `docs/audio/clips/` stays out of git, so not there). 0.4 MB in all |

No new CI step: the checks are sections of `beam_sound_check.gd` and `tone_check.gd`, which CI already runs. The WAVs are our own synthesis, no Suno.

## For UI

Captions: the cues carry `[distant blast]` and `[distant collapse]` and the class `distant`. `ui/data/sound_captions.json` has no row for them, so no line shows until UI adds one (`hud_check` does not fail on a class with no row).

## Checked (a scratch copy of main `27ea18fa` with these)

All 19 audio checks pass including `warm_async` and `host`, with no script errors; `beam_sound_check` section 8 (staged carry-ons, the player, and a real fired beam and stream through Encounter's shot). Across 24 computer matches (seeds 1 to 24): 27 carry-on ends, 27 distant sounds (11 blast, 10 crumble, 6 collapse). Not tried: the web build, a real device, a split-screen match.
