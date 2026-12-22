# hold-older: scratch clones' older turnstiles wait behind the first in line (Tools, 2026-12-22)

Patch: `hold-older.patch` (sha1 be07e099). Applies on 33f9253e7. `tools/machine/turnstile.mjs`, its self-test, `docs/tools/turnstile.md`. Only the `.mjs` changes what runs: safe to swap in by git.

## The fault

Clones carry their own older `turnstile.mjs`, which checks memory without the line.

## The change

No clone is touched and no code is shared. An older copy believes `memory.json` for 5 s before asking Windows, so the first in line, while it waits for memory, keeps writing a figure under the floor there. The new code's own reading moves to `memory-real.json`. It goes stale by itself if the head leaves or dies.

## What it does not cover

- **Only while the new code is first in line.** If the head is an older copy (or a named session running from one), the others can still pass it. So the named session must run the main folder's launcher.
- **Clones with no memory check at all** (made before 2026-12-21 22:50), or with no turnstile: nothing can hold them.
- An older clone's `--status` reads about 3.5 GB free while this is holding.

**For every session, one change:** from a clone, run the main folder's launcher by its full path instead of the clone's own; the rest of the command is the same, and it runs the clone's project: `bash "<main folder>/tools/godot-run.sh" --class gate --path . --script ...`

## Checked

Self-test 57 of 57. The real previous copy, from git, queued behind a new first in line: still waiting after 12 s; alone, with the same figures, it got in.
