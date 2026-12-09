# w11-target-words: the words for the kept target (the target spec's step 2, UI part)

UI & UX, 2026-12-09, for the EP's brief. Against main 83b52b84c; Encounter's `docs/director/pending/w11-kept-target/` is not needed to apply it or to run its checks (the checks feed the sim's cues in by hand). **Not applied to main.** Nothing reaches the sim; no file outside UI's paths changes.

## What it does

1. **A shot with nobody to shoot at says "No target".** Encounter's kept target (switch off on main) refuses the press and sends `press_refused`, source `horde_none`. The HUD already turns a `press_refused` source into `prompt.refuse_<source>` in the legend's teaching row (1.5 s, the first three times per match, never over a fighter, never to a computer's seat), so the whole change is the word: `prompt.refuse_horde_none` = **No target** (9 characters; the longest refusal word, "Too many presses", is 16).
2. **A change of target has a caption, "New target".** It is a rule in `ui/data/sound_captions.json` on the voice class **`horde.target`**, priority 28 (under a bolt's 30 and far under any heavy hit's 45; over a grunt's 25 and a miss's 22), 0.7 s, no fighter's name, no side. The captions system draws a line only from Audio's own cues, so it shows **only when Audio's knock plays and only with Captions on**; Audio's limit (one knock per player in 30 ticks) is its limit too. The sim's own `horde_target` cue draws nothing in the HUD (it already falls through the horde cues UI ignores), and `horde_blow air` from `kept` has no line: the spec says no whiff, no `[miss]`.
3. Nothing is drawn on, over or around a fighter, and there is no text mid-fight beyond the existing refusal style.

## Files (all UI's; 8, patch sha1 aaca1bfd, 0 CRLF)

| File | Change |
| :--- | :--- |
| `ui/data/terms.json` | `prompt.refuse_horde_none` "No target"; `caption.snd_horde_target` "New target" |
| `ui/data/sound_captions.json` | the `horde_target` rule |
| `ui/tools/hud_check.gd` | `_horde_target_words_rules` (6 rows); `TARGET_CAPTION_WAITS` (below) |
| `localization/pseudo/ui/data/terms.json` | regenerated (`node tools/l10n/pseudo.mjs --write`; CI checks it) |
| `docs/ui/horde-ui.md`, `hud-spec.md`, `refusal-reasons.md`, `sound-captions.md` | the two words, where each shows |

After applying, regenerate `docs/ui/strings.md` (`python ui/tools/strings_inventory.py > docs/ui/strings.md`); it is left out of the patch because it renumbers.

## The one catch: Audio's class name

`hud_check` has a row that fails when a caption rule names a class Audio's data doesn't have. Audio's knock isn't built, so the rule would fail it today. The patch adds a list in `hud_check` (`TARGET_CAPTION_WAITS = ["horde.target"]`) that the row skips, so the check passes now and nothing plays the rule until Audio's data has the class. **Audio must name the knock's class `horde.target`** (in `audio/data/horde_cues.json`, with its `caption` "[new target]", as the other horde sounds carry theirs). If Audio picks another name, it is one word in the rule's `cls`. When Audio's data has the class, UI drops it from the list (a one-line change; the row then checks it like the others).

The caption's text is "New target", without brackets: the other captions in the system have none ("Miss", "Attack from behind"); the brackets in Audio's `caption` field are Audio's own spelling.

## The rows (`hud_check`, 6 new)

| Row | Without the patch |
| :--- | :--- |
| a `press_refused` `horde_none` says No target in the teaching row and is not counted as unread | fails (no word) |
| the first three times per match, then nothing; a computer's seat is never told | fails |
| the word is no longer than the longest refusal word; no death word, no "yet", "soon" or "later" (RL-381) | fails |
| the knock's class has the rule: New target, below a hit, above a miss, no name | fails |
| the sim's `horde_target` cue draws no line; Audio's knock draws New target with Captions on and nothing with them off | fails |
| the caption is plain words | fails |

Checked by running the six rows against main's data (6 of 6 fail) and against the patched data (0 fail).

## Gates

See `runs/checks.txt`.

## Words for Legal (through the EP)

Two new player-facing lines, both placeholders, plain words in the voice of the refusal words and sound captions: **No target** (the refusal) and **New target** (the caption). Neither names a death, a franchise or a promise.

## Not covered

Audio's knock itself, its rate limit and the match-time look of the line on a screen with a pad in hand are Audio's and Orb's; this park only proves the words and the rule.
