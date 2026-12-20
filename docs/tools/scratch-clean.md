# Scratch clean-up

Tools, 2026-12-15 (the EP's brief; Orb's standing rule of 2026-12-14: no space taken that does not serve development). Sessions keep whole-repo scratch trees and game run folders in their scratchpad. They never deleted them. This does, safely.

**At the end of each job, a session runs:**

```
node tools/machine/scratch-clean.mjs --mine --scratch "<your scratchpad folder>"
```

The scratchpad is the folder the session was told to use for temporary files. Without `--scratch` the tool looks for `ORB_SCRATCH`, then for the scratchpad of this session's own id (the id `godot-run.sh` uses). If it cannot tell which one is yours, it stops and asks; it never guesses.

## What it deletes

Only the **calling session's own** things, and only what has not been touched for 12 hours (`--hours N`, at least 1):

- each thing directly inside the session's scratchpad (a tree, a file, a log);
- the game-run folders this session's `godot-run.sh --fresh` runs made, `%TEMP%\orb-run-data\<session>\fresh-*`.

## What it leaves

- Anything written to inside the hours, **even one file deep in an old tree**.
- Names given with `--keep`, and any name with a `<name>.keep` file beside it (so `bc` stays if `bc.keep` exists). Give `--keep` as many times as you like, each with one name or a list (`--keep a,b --keep c`): every name counts. It is a name in the scratchpad, not a path. On Windows the case does not matter. A name that matches nothing is noted in the output: check it.
- Everything, if the command line is wrong: an argument it does not know, a flag with no value or a path given to `--keep` stops it before anything is deleted.
- A folder a running program names in its command line (a Godot, a Chrome, node, a shell).
- The session's kept run-data folder (the one reused between runs, so a planet is not baked again): only the `fresh-*` ones go.
- A tree that is a link, or holds a link (a junction or a symlink) anywhere inside: it says so and leaves it, because a recursive delete that follows a junction takes the real folder with it. Remove it by hand.
- Anything that is not exactly `<temp>\claude\<project>\<session>\scratchpad\<one name>`, or `<temp>\orb-run-data\<session>\fresh-<name>`. The check is made after the real path of the parent is resolved, so a link in the way refuses it.

## Dry run

`--dry-run` prints each item that would go, its size and how long it has been untouched, then the total. It deletes nothing. Run it first the first time.

## The EP's sweep

```
node tools/machine/scratch-clean.mjs --all --days 3 [--dry-run]
```

Every session's scratch, and the whole `orb-run-data\<session>` folder of each session, untouched for the days. `--days` has no default. For the EP only.

## Notes

- Deletion is Node's `fs.rmSync`, never a shell `rm`.
- It reads the running programs' command lines once (PowerShell on Windows, `ps` elsewhere). A program whose folder is only its working folder shows no path there, so the 12 hours is the main protection: a running Godot or Chrome writes in its folder. Use `--keep` for a clone you are about to use again.
- **The total counts only files with a single link.** Game run folders hold the export templates as hard links (one file, hundreds of links); deleting a link frees nothing until the last one goes, so such files are not counted in the bytes and are reported apart ("plus N hard-linked file(s) removed"). The total is then what the drive really gets back.
- A first clean of a very old scratchpad reads every file it deletes, so it can take minutes.
- `node tools/machine/scratch-clean.mjs --self-test`: a fake root, no Godot, no browser (32 rows).
