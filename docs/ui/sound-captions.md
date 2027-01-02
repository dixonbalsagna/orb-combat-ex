# Captions for sounds (UI & UX, 2026-11-30; CD-14, the EP's brief)

**The setting:** Settings, Accessibility, **Captions** (`edge_captions`, off by default, saved with the options). The start menu has a **Captions** box for the same key (the setup page and the single screen), so it can be turned on before the first match. It was called Cue captions and named a beam struggle and an open launch; it still does, and now names sounds too. The row for tags on spoken lines (`captions`, listed only while Narrative's live barks are on) is now **Sound tags on lines**, and the start menu's box for it **Sound tags**.

## What it shows

Short lines at the bottom edge: the moment's own line lowest, then at most two sounds. A line appears on a tick and goes on a tick: no fade, no slide.

| Heard | Line | Priority |
| :--- | :--- | ---: |
| a knock-out; the meteor's landing | Knock-out; Huge impact | 100; 98 |
| the horde: a player goes down | {name}: down | 96 |
| the brink (the sim's own moment; Audio's call for it in 2v2 when that is on) | {name}: nearly beaten | 95 |
| a beam charging; fired (which takes the charging line down) | {name}: beam charging; beam fired | 92; 90 |
| the beam trial's danger knock | Beam: danger | 88 |
| the horde: a player is back up; a pack body's blow winding up from behind; a player's body wearing down (the last legs say "nearly beaten", the brink's line) | {name}: back up; Attack from behind (with its side); {name}: wearing down | 84; 82; 72 |
| a struggle's pulse; the trial's count-in | Beam: pulse; Beam: count-in | 80 |
| a held blow full | {name}: fully charged | 70 |
| a heavy wind-up; energy gathering | {name}: heavy blow coming; energy gathering | 66; 60 |
| the launcher's ping, when the open line is not already up | {name}: left open | 62 |
| a form ready | {name}: form ready | 60 |
| a perfect block, a parry, a grab | Perfect block; Parry; Grab | 58 to 50 |
| an energy blast, a double hit, a heavy hit | Energy blast; Double hit; Heavy hit | 48 to 45 |
| a guarded hit; a building's fall | Blocked; Building collapses | 35; 33 |
| a beam carry-on's far-off blast; a crumble; a collapse (Audio's distant impact) | Distant blast (only when it is off the screen); Distant crumble; Distant collapse | 60; 61; 62 |
| an energy bolt, only from a fighter off the screen | {name}: energy bolt | 30 |
| a change of target in Pile-On (Audio's change knock, class `horde.target`; with the kept target on) | New target | 28 |
| your target fell and nobody took its place (the same knock, class `horde.target.gone`; the same line's place) | Target gone | 28 |
| Pile-On's held strike spoiled by a pack blow (Audio's class `horde.spoil`, on only with `charge.enabled`; under "fully charged", over the juggle's two) | {name}: charge lost | 68 |
| Pile-On's juggle (on only with `juggle.enabled`, the sim sending no cue otherwise): a body slammed down; a body broken open (Audio's classes `horde.slam`, `horde.break`, ranked as Audio ranks the sounds; no name, the body is not a fighter) | Slam; Broken open | 64; 56 |
| a body meeting a building (only with data/fight/meet.json on): it embeds; it goes through, bounces, glances off or stops | Wall smash; Building hit (with its side when off the screen; an embed takes down the hit line) | 47; 34 |
| every grunt Audio captions | {name}: effort, grunt, cry of pain, indignant cry, sigh, static effort, static cry, fan spinning down | 25 |
| a whiff | Miss | 22 |

Charging, firing, winding up, bolts, voices and a ready form also say **(off screen, left)** or **right** when that fighter is off the screen. The distant sounds have no fighter, so the side is where they sound against the camera (the strip's own view, the width Audio tests a far sound against): the blast Audio skips because the carry-on ended in sight is not captioned either.

**No line:** light and medium hits (too many to read, and seen), rushes (constant in a fight, and seen), loops (their start is enough or the plate says it, as with IN THE BEAM), menu sounds, ambience, footsteps and surfaces, window and wall breaks, and the struggle's own lock sound (the moment's line says it). The horde's wave, rest, end, a join and the pack's arrivals, wind-ups and falls have no line either: the banner, the result card and the plates show them, or there are too many (`docs/ui/horde-ui.md`).

The two building lines are the only ones read from the sim's events (`building_hit` with its outcome in `text`) rather than from a sound: Audio has no sound of its own for an embed yet.

Which sound gets which word is data: `ui/data/sound_captions.json`, matched on Audio's voice class and sound. A sound Audio adds has no line until it is added there. `hud_check` fails if a rule names a class or sound Audio no longer has, or a grunt caption has no word.

## When lines are short of room

- The same sound again keeps its line up longer.
- With both places taken, a more urgent sound takes one, once that line has been up half a second; a knock-out, the meteor, the brink and a beam take it at once. A less urgent sound is not shown.
- A line keeps its place until it goes. A beat that repeats under half a second apart stays lit and does not blink.
- While the game is held (pause, a transformation), lines stay as they were. A new match starts with none.

## Where they are

Bottom centre. If a fighter's body or a pointer chip comes under them they move to the left or right quarter of the foot, at most twice a second; with nowhere clear they stay. In a letterboxed moment the sound lines stand on the bar.

## The host's part

One line in `render/core/main.gd` (a grant): `ui_hud.sound_captions(host.pending_cues, host.S)` before the cues are played and cleared. The sim is only read (a fighter's x and y, to say who made a sound). Captions come from the same cues as the sound, so they show whatever the volume is.
