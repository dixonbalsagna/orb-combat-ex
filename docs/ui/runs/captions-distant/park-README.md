# captions-distant (UI & UX, 2026-12-01): captions for Audio's distant impact

Parked, not landed. `captions-distant.patch`, sha1 **1f31190ebcf0**, 7 files, all UI's (`ui/`, `docs/ui/`, `localization/pseudo/ui/data/`). **No grant, nothing under `tools/`.** Cut on top of Audio's `carryon-impact` (docs/audio/pending/carryon-impact/): apply it **after** that park. Without it `hud_check` fails on purpose, because the new rows name a class and sounds only that park adds.

## What it does

Audio's distant impact (class `distant`: the far-off sound at the end of a beam's carry-on) gets a line when Captions is on. Words are in terms.json; the sound's own name decides which:

| Sound | Line | Priority |
| :--- | :--- | ---: |
| `beam.far.blast` (nothing fell) | Distant blast | 60 |
| `beam.far.crumble` (something fell) | Distant crumble | 61 |
| `beam.far.collapse` (many fell) | Distant collapse | 62 |

Each says **(off screen, left)** or **right** when it sounded off the screen.

- The blast is captioned **only when it is off the screen**: Audio skips it when the carry-on ended in sight, so there is nothing to hear and nothing to caption.
- The crumble and the collapse always sound, so they are always captioned; the side shows only when they are off the screen.
- The side is where the sound is, against the camera: the strip's own view (`cam_x`, `cam_w`), the width Audio tests a far sound against. The two rules that have no fighter (`who` absent) read it that way; no other rule changed. No schema change: `side` and `off_only` already existed.

## Choice for the EP

Audio's own cue text says "[distant collapse]" for **both** the crumble and the collapse (their `caption_falls`). Here they are two words ("Distant crumble", "Distant collapse"), named like the sounds. If you prefer Audio's pairing, the crumble row's word becomes `snd_far_collapse` (one line of data).

## Proof

- `hud_check` 8890 checks, 0 failed (four new: which sound gets which row; in view; off to each side; no camera known); `text_size_check` 2594, 0 failed (it measures every caption word, the new ones too); `restart_check` 0 failed.
- The new checks fail when the code is broken on purpose (`runs/mutation.txt`).
- All 30 commands of CI's data job exit 0 on a fresh export plus `carryon-impact` plus this patch (`runs/gates.txt`); pseudo-locale current; `strings.md` matches.

## Look gate

No before and after pictures. The distant sound exists only while the beam trial is on, which is off, and its caption only with Captions on, also off: no ordinary match can show it, and the line is the same plain pill as every other caption line (`docs/ui/img/run/captions/` shows that style). The cue's fields and positions are the ones Audio's own check stages (`beam_sound_check.gd` section 8). Say if you want a staged picture.

## Not changed

`ui/data/sound_captions.json`'s note says what `side` and `off_only` read for a rule with no fighter.
