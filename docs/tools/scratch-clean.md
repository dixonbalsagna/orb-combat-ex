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

## Where copies go, and how many

New test copies go to `E:/OrbCombat-dev/work/<code>/`, the code being the first 8 characters of the session id (the EP, 2026-12-27). Run data (`ORB_RUN_DATA`) goes there too. At most **two** whole copies per session there, and **four** in a scratchpad on C: (over 500 had piled up, about 400 GB). Make copies as `git clone --shared` or a sparse checkout where you can.

This tool cleans the session's own folder there with its scratchpad, under the same rules (12 hours, `--keep`, `.keep` files, running programs, links). It reads nothing else on that drive.

A whole copy is a folder with `project.godot`, `tools`, `docs` and `render`, one or two folders down. With too many, this tool says so, and so does every run through `godot-run.sh`; neither stops a run or deletes anything for it. A run never waits for the count: it says the last count noted, and a new one starts behind it when that is over 10 minutes old. So a session's first run says nothing, and after a hand delete the line can stay for 10 minutes (a clean by this tool clears it). It does not see a copy made deeper than two folders, or outside those two places. To ask by hand:

```
node tools/machine/scratch-clean.mjs --copies --scratch "<your scratchpad folder>"
```

## Borrowed history

A copy made with `git clone --shared` keeps no history of its own: it reads it from the copy it was made from. Deleting that one breaks it. So a folder that another copy still borrows from (its `alternates` file, or a linked tree's `.git` file) is **named and left**, and a borrower that is going too goes first. Every scratchpad and work folder is looked at for borrowers, one and two folders down. A delete typed by hand checks nothing: look first.

## Not beside running tests

Every deleted file draws a virus check, and a few deletes side by side starve every Godot job on the drive. So **nothing on the system drive is deleted while a Godot job runs from it**: the folder is left and said so. A job counts unless its `--path` names another drive, so give `--path` in full. The E: work folder is cleaned at any time.

## One clean-up at a time

A run that deletes holds `~/.orb-clean-lock` until it ends. A second one says who holds it and exits 75, having deleted nothing. A dead holder's lock is taken over. A dry run needs no lock. A delete typed by hand (`rmdir /s /q`) does not take it.

## At once, by name

```
node tools/machine/scratch-clean.mjs --mine --scratch "<your scratchpad folder>" --now w50,w51
```

Exactly those, from the scratchpad or the work folder: no walk, so no size and **no 12-hour protection**. The shape rules, `.keep` files and running programs still hold.

## An import that does not exit

On 2026-12-27 two imports did all their work and then sat for 19 minutes without exiting. The launcher now watches an import on a person's PC: when this run has written `.godot/uid_cache.bin` and nothing in `.godot` has changed for 5 minutes, it stops the engine, says so, and exits 0. `ORB_IMPORT_STILL=0` turns it off.

## Why the delete is fast, and safe

A folder is removed by Windows' own `rmdir /s /q`, which removes a junction or a link without following it (a self-test row proves it for a junction). The slow part that remains in an ordinary clean is the walk before it, which reads every file for the 12-hour rule and the size. `--now` skips it.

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
