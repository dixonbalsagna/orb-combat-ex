# Parked: the Deck bench's two new lines and the shader-cache redirect (Legal RL-336)

Performance and Platform, 2026-12-01. From Research's seven questions (answers: `../../deck-bench-2026-11-30.md`). **Ready to land** after the EP's look. Apply with `git -c core.autocrlf=false apply deck-bench-state.patch`. Files: `deck/kit/run-bench.sh`, `deck/kit/ocx_bench.gd`, `deck/selftest.mjs`, `deck-bench-2026-11-30.md`.

## What changes

1. **`slowest second began at match time M:SS`**, after each pass's `slowest whole second` line. The time is inside the match (sim ticks / 60), never a clock time or a date. It says which stretch to look at, not what was on screen; a PC can replay seed 12345 to that second.
2. **`bench shader cache folder empty at the start: yes/no`**, at each start. `run-bench.sh` looks only inside its own work folder (`$XDG_CACHE_HOME`, a fresh folder it made) before it launches, and passes yes or no to the script. No names, no paths, and the player's own cache folders are never listed or read.
3. **The redirect** (required by RL-336 for line 2): `MESA_SHADER_CACHE_DIR` points at the bench's cache folder and `MESA_GLSL_CACHE_DIR` is unset, so the driver's cache goes into the work folder (removed at the end) and nothing of the player's is read or filled.

**Neither figure is proof of a cold start, and neither is published as one.** The first start's folder is empty by construction; the second start's line shows whether anything was written there.

## Tested

- `selftest.mjs` with the patch applied, on an exported Windows release (the owner's own 8da9da50 build, used only on this PC), headless: **40 of 40** (`selftest-windows.txt`), two new checks among them.
- The empty-folder test in `run-bench.sh` answers both ways (an empty folder: yes; with one file: no), tried by hand.
- **Not tested:** Linux and Mesa (the CI job `deck-bench-selftest.yml` proves the script on Linux after landing). Headless compiles no shaders, so the second start also reads yes there; on a Deck it should read no, and if it reads yes the cache is going somewhere else: that is the first Deck run's question.

## For Legal, through the EP

The kit's own `README.txt` says what the file holds: "the game's version, the Deck's system, processor and graphics names, the screen size, loading times and frame times". Line 2 is none of these. RL-336 added it to RL-319 (6)'s field list; whether the README's sentence should name it is Legal's, and I have not changed their words.
