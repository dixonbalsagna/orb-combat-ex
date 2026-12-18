# The narration tripwire (Tools, 2026-12-18)

**The rule.** Narration on the setup page must speak the flashing notice in full first, and hold "I understand, start" until it finishes (Legal RL-410 condition (d); Accessibility's note).

Nothing in the game speaks or names anything for a screen reader today (Accessibility searched at 2db78dae0 and found nothing; this check found nothing either). So the rule has nothing to hold yet. The tripwire makes the day somebody adds speech or accessibility names a deliberate one, not a quiet one.

`node tools/lint-narration.mjs` fails if `tts_speak`, or any `accessibility_*` call or property (`accessibility_name`, `accessibility_description`, `accessibility_live`, `accessibility_role`, `set_accessibility_name` and the like), appears in `ui/`, `render/` or `audio/`. It runs in CI's `data` job, with its self-test, as two steps and no new job. The failure message names the rule.

## What it reads

- The text files of `ui/`, `render/` and `audio/`: `.gd`, `.tscn`, `.tres`, `.cfg`, `.json`, `.gdshader`, `.gdshaderinc`. Tracked files and files not yet tracked, so a developer sees it before the commit.
- GDScript comments are cut out (a `#` outside a string); a line of a `.tscn`, `.tres` or `.cfg` starting with `;` is a comment. A hit inside a string still counts, because `set("accessibility_name", ...)` is a call.
- A near word (`accessible`, `tts`, `speak`, `a11y_name`) is not a hit.

## When narration is meant to land

The file's owner adds it to `allow` in `tools/narration-tripwire.json` as `{ "path": "ui/...", "reason": "..." }`, on the EP's word. The reason says how the setup page meets the rule: the flashing notice is spoken in full first, and "I understand, start" is held until it finishes. An entry with no reason fails. An entry whose file has no hit now only warns (take it out).

## Reading it

- `--list`: every hit as `path:line  word  text`, allowed or not.
- `--json`: the same as data.
- Self-test (`node tools/lint-narration-selftest.mjs`, 25 checks): each of the words, a scene and a resource file, a call through a string, a comment, files outside the three folders, the allow list with and without a reason, the near words, and the real tree clean.
