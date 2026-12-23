# The copy checklist (QA)

What a copy goes through before it's handed out, and how any feature gets its last check.

## The standing rule (Executive Producer, 22 December 2026)

**Every feature's last check starts the way the game starts:** the menu, then the entrance, played or skipped, then the feature from wherever that leaves the fighters, with a real press.

- A check that begins with `"intro": false`, or stages the fighters on open ground, can be green while the game is broken: the entrance digs a crater under each fighter, and on 22 December the first throw failed from inside it (`docs/combat/the-throw.md` section 8). Staged checks still count for what they measure. They aren't the last one.
- Fresh data folder, so the first match plays what a new player's first match plays.
- Played once and skipped once: both leave craters, and they're two paths through the code.
- A match over the network starts differently (no entrance), so it's its own check.

## Before the copy is handed out

1. The zip's `sha256` matches, and what's switched on is read from the build's own data, not from a list.
2. `bash docs/qa/pending/copy-smoke/run.sh <commit> <work folder outside the repo> <zip>`, then `page.mjs`. A script error is read from a run on the tree: the built program doesn't print them.
3. New features in the copy: one row each, under the rule above, in the built program where it can be driven.
4. A scripted pilot's figure says how many seeds it has and that each had its own dice and its own planet and landing place (`QSEED`; `QOLD=1` repeats how the pilot ran before 22 December, with the same dice and the same town for every seed).
5. What wasn't checked is written down beside what passed.
