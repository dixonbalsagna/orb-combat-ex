# scratch-clean: a tool so scratch never builds up again

Tools, 2026-12-15. EP's brief (Orb's standing rule of 2026-12-14: no space taken that does not serve development). Plain-words page: `docs/tools/scratch-clean.md` (in the patch).

## What it does

`node tools/machine/scratch-clean.mjs --mine --scratch "<your scratchpad>"` at the end of a job deletes the calling session's own scratch that nothing has touched for 12 hours (`--hours N`, least 1): each thing in its scratchpad, and its game-run folders `%TEMP%\orb-run-data\<session>\fresh-*`. `--all --days 3` is the EP's sweep over every session (`--days` has no default). `--dry-run` prints each item with its size and age and the total, and deletes nothing.

| Patch | sha1 (12) | Files | Owner |
| :-- | :-- | :-- | :-- |
| `scratch-clean.patch` | `a51c8275f82d` | `tools/machine/scratch-clean.mjs` (new), `docs/tools/scratch-clean.md` (new), `.github/workflows/ci.yml` (one self-test line) | **Tools** (no grant) |

Cut on `d59fb625c`. Apply with `git -c core.autocrlf=false apply`.

## What it will not touch

- **Only exactly** `<temp>\claude\<project>\<session>\scratchpad\<one name>` and `<temp>\orb-run-data\<session>\fresh-<name>` (`--all`: the `<session>` folder). Checked after the parent's real path is resolved, so a junction in the way refuses it.
- **Anything written to inside the hours**, even one file deep in an old tree; names given with `--keep a,b`; a name with a `<name>.keep` file beside it.
- **A folder a running process names in its command line** (PowerShell's process list on Windows; both `C:\` and Git Bash's `/c/` spellings meet).
- **A tree that is, or holds, a link** (junction or symlink): left whole and reported, because a recursive delete that follows one takes the real folder with it.
- Deletion is `fs.rmSync` only, no shell, so the safety check's refusal of `rm` in loops does not apply.
- It never guesses whose scratchpad is whose: `--scratch`, else `ORB_SCRATCH`, else the one named for `CLAUDE_CODE_SESSION_ID`; else it stops.

## godot-run.sh

No change needed. `--fresh` folders are already made inside one per-session parent (`%TEMP%\orb-run-data\<session>\fresh-<date>-...`), which is where the tool looks. The session's reused data folder (planets baked once) is left; the EP's `--all` removes a whole session folder once it is old.

## Checks

- **Self-test** (`--self-test`, a fake root, no Godot, no browser): **26 of 26**: the shape guards refuse the scratchpad itself, a grandchild, a `..` path, a session name that is not an id and anything outside the root; a dry run deletes nothing and names items with sizes; only the old tree, the old file and the old fresh folder go; a tree touched an hour ago, an old tree with one new file deep inside, a `--keep` name, a `.keep` sibling, a folder a running process names, the kept data folder and other sessions' folders stay; a tree holding a junction and a link as a child are left whole and their target is untouched; `--all` takes another session's old things and not the new ones; the command line refuses `--all` with no `--days` and `--hours 0`.
- **On the real thing** (my own scratchpad, 2026-12-15): dry run 152.42 GB in 325 items, 24 minutes (it reads every file it lists: a first clean of a long-neglected scratchpad is slow); then the real run **freed 152.42 GB in 325 items in 18 minutes, 0 errors**; 38 things kept (9 by name or `.keep`, 29 touched in the last 12 hours). My working clone was kept by its recent writes.
- `check-workflows`, `check-workflow-paths`, `check-workflow-shell` (534 scripts parse) ok; content screen 0 hits; 0 CRLF.

## Risks

- A running program whose folder is only its working folder shows no path in its command line, so the 12 hours is the main protection (a running Godot or Chrome writes in its folder). `--keep` for a clone about to be used again.
- The EP's `--all` run in an hour of a long-idle session is right; running it while a session is mid-long-job on files it has not written for 3 days is not: `--days` is the EP's judgement.
- Not run: `--all` on the real machine (the EP's own sweep is running).
