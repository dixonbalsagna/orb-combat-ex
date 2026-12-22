# Parked: cut the `stuck` beat from the live barks

Narrative, 2026-12-21, on the EP's yes to the situation audit (`docs/narrative/voice-lab/situations-that-happen.md`, section 3). **Built on main 8f7bffde2.** One file, Narrative's own.

| Patch | What | sha1 |
| :--- | :--- | :--- |
| `cut-stuck.patch` | `data/narrative/live_barks.json`: the `stuck` beat is removed and its 21 lines move to `excluded_lines`, each with its speaker, text, source and reason; the `_about` text says 15 beats | 239065607614 |

Apply: `git -c core.autocrlf=false apply --whitespace=nowarn docs/narrative/pending/cut-stuck/cut-stuck.patch` (0 CR).

**Why.** `stuck` is heard in about one match in thirty and the lodge holds the body only 0.5 to 0.9 s, while its lines promise a longer scene. 354 lines become 333.

**What stays.** The sim's `lodge` event and the emitter's read of it. With no `stuck` beat in the data nothing is offered for it. A later "through a wall" beat can use it.

**Gates, on a scratch export of HEAD with the patch:** `tools/validate.js` 0 errors (two warnings, both about audio files with no schema); `validate.js --self-test` 10,819 of 10,819; `ui/tools/bark_check.gd` 0 failed (333 lines, 15 beats, 60 cases); `line-lint.py --live` 0 failing (8 waivers, unchanged). Barks are still switched off in every build, so no player sees a change.
