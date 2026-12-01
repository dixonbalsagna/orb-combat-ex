# captions (UI & UX, 2026-11-30): CD-14, captions for voices and key sounds

Parked, not landed. Cut on e3050aa0; both patches apply on 6094eb05, alone or after `about-quit`. **Off by default**, so the default screen does not change.

| Patch | sha1 | Files |
| :--- | :--- | :--- |
| `captions.patch` | 2fb7df05a501 | 17, all UI's (`ui/`, `docs/ui/`, `localization/pseudo/ui/data/`) |
| `captions-grant.patch` | ef9275c6d216 | 5, **not UI's** (below) |

**Apply both together** (`git -c core.autocrlf=false apply`).

**The grant:**
- `render/core/main.gd` (Rendering), one line before the cues are played and cleared: `ui_hud.sound_captions(host.pending_cues, host.S)`. It only reads. Without it the sound lines never appear.
- `tools/schemas/ui-sound-captions.schema.json` (new) and its entry in `tools/schemas/map.json` (Tools): the new data file's shape.
- `tools/l10n/strings.mjs` (Tools): `sound_captions.json` joins the files that hold no player text, so the translation twin is not made for ids and class names.
- `tools/fixtures/cases.json` (Tools): six invalid cases for the new schema (re-cut after gate s466: the validator's self-test wants at least three per schema; the first cut had none, and UI's own gate list did not run the self-test).

## What it does

The full account is `docs/ui/sound-captions.md` (in the patch).

- The Accessibility row **Cue captions** becomes **Captions**. It is the same saved setting, so a player who had it on keeps it. Off by default (checklist row H3).
- On, short lines at the bottom edge name voices (with the fighter's name) and the sounds that carry information: a beam charging or fired (with "off screen, left" or right), the struggle's pulse, the brink, a knock-out, heavy hits, blocks, a heavy wind-up and more. At most two sounds, above the moment's own line.
- A line appears on a tick and goes on a tick. No fade.
- Lines move to the left or right of the foot if a fighter or a pointer chip is under them.
- Audio's cues are the source, so captions show at any volume. Which sound gets which line is data (`ui/data/sound_captions.json`).

## Words for Orb

- The row: **Captions**. Help: "Short lines at the bottom edge say what you would hear: voices, heavy hits, a beam charging, a struggle's pulse, and moments such as an opening. Nothing is drawn on the fighters."
- The hidden row for tags on spoken lines is renamed **Sound tags on lines**, and the start menu's box for it **Sound tags**, so two rows are not both called Captions.
- With a name: "{name}: effort", "grunt", "cry of pain", "indignant cry", "sigh", "static effort", "static cry", "fan spinning down", "nearly beaten", "beam charging", "beam fired", "fully charged", "heavy blow coming", "energy gathering", "left open", "form ready", "energy bolt".
- Without: "Knock-out", "Huge impact", "Beam: danger", "Beam: pulse", "Beam: count-in", "Perfect block", "Parry", "Grab", "Energy blast", "Double hit", "Heavy hit", "Blocked", "Building collapses", "Miss".
- Off screen: "{line} (off screen, left)" and "(off screen, right)".

## Choices made here

- Light and medium hits and rushes get no line: they happen constantly and are seen. A probe of a real match showed "rushing in" filling both lines.
- The brink has no sound of its own in a solo match (Audio's call for it belongs to the 2v2 set, which is off), so its line comes from the sim's own brink moment.
- The beam trial's burning hum has no line: the plate already says IN THE BEAM.
- Craters and window or wall breaks have no line: they are seen. A stretch of a real match made only those sounds for two seconds and showed nothing, as meant.
- The start menu's first card gets no Captions box. Not asked; easy to add.

## Proof

- `hud_check` 8860 checks, 0 failed; `text_size_check` 2474, 0 failed (every caption word with the longest name and the off-screen words, at every size and step); `restart_check` 0 failed (`edge_captions` is one of its saved rows).
- A real match through Audio's own mapper (seed 4, 90 s): 19 different lines, none missing a word, no line place changing more than three times in a second.
- `determinism` (plain, and with the intro) and the golden parity check passed.
- The new checks fail when the code is broken on purpose (`runs/mutation.txt`).
- Repository gates all exit 0 on a fresh export plus both patches (`runs/gates.txt`).
- With `about-quit` applied first: `hud_check` 8877 and `text_size_check` 2546, 0 failed; gates all 0; pseudo-locale current and `strings.md` matches.

## Look gate

Before and after, in the git-ignored `docs/ui/img/run/captions/`, from the real game in reduced mode (the default), seed 4, with captions on in both:
- `beam-fired-before-after.png`: "Loupe: beam fired" (the shooter is the fighter named).
- `struggle-before-after.png` and `pulse-before-after.png`: two sound lines above the struggle's own line.
- `voices-before-after.png`: "Loupe: grunt" and "Grist: cry of pain".
- `blocked-before-after.png`: "Blocked".

"Before" is main with the older Cue captions setting on, so it already has the struggle's line. In all five pairs the only pixels that differ are the caption lines at the bottom centre; no fighter is under one. Lines cut in and out. Readings: `runs/look.txt`.

The pictures do not show the off-screen words or the move to a side; `hud_check` covers both.

## Known, not fixed here

With `struggle.pushMode` switched off in the sim, the HUD still shows the player's chosen push. Written up as `docs/ui/hud-spec.md` section 90, on the EP's brief.
