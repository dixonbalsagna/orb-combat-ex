# prefs-memory: the preferences are read once and written off the HUD's tick (UI, 2026-12-15)

**Fixes the 1 to 2 s hitch after player two joins** (Performance's record: `docs/perf/runs/e86c642b/join-hitch/`). `UiPrefs` opened, read and wrote `ui_prefs.json` on the main thread inside the HUD's tick: about 140 reads and 7 writes in 45 s on a fresh data folder (the "how to report a problem" hint read the file every frame while another line showed), one call 151 ms. Nothing on screen changes.

## What changes (`ui/core/ui_prefs.gd`)
- **Reads come from memory.** The file is read the first time anything asks, and again only if `UiPrefs.path` changes. `get_value` and `load_all` hand back copies, so a caller that edits what it got does not change what is remembered (the file used to be read afresh each time).
- **Writes leave the tick.** `set_value` updates the memory at once and a worker thread writes the file (the newest text wins; a burst of writes costs one or two file writes). The thread is joined by a one-shot frame check as soon as it has finished. The web build has no threads by default, so there the write is the old, immediate one.
- **`UiPrefs.forget()`** drops the memory (after finishing any write), for tests that delete or swap the file. `UiPrefs.flush()` finishes a waiting write; `UiHud._exit_tree` calls it.
- **`UiPrefs.background`** (default true): tests set it false, so the file is written at once and a check can read it back or delete it with nothing in flight. `hud_check` sets it false at the start of `_run`, and `text_size_check` at its prefs section.

## Checks
- `hud_check`: 61 file deletions now call `UiPrefs.forget()` after them, as Performance said (about 200 test lines touch the file). New `_prefs_memory_rules` (4 rows): a write reaches the file, a read is answered from memory with the file deleted, forget() reads the file again; a changed copy does not change the memory, another path reads its own file and the first is back with its path; a burst of 40 writes is answered at once, joined within 8 frames and the last one is in the file; forget() finishes a write in flight.
- Both states: **hud_check 9232 checks, 0 failed, in the plain tree and in Orb's state** (`tools/orb-state.mjs`); text_size_check 2702, 0 failed (`runs/checks.txt`).
- File calls in the game's own scene: Performance can re-run their probe. My own count, through the real-start rule's matches (two players from the start over four starts, one player, a join, a leave and a return): **1 read (frame 0) and 23 writes, all on the worker thread, none on the main thread after frame 0** (`runs/file-calls-in-the-real-start.txt`). That is the check's own flow, not Performance's join scene.

## Things to know
- Not changed: who calls `UiPrefs` (the 230 call sites) and the file's format. `tools/first-run` still reads `ui_prefs.json` after a run; it is there a frame or so after a write (the HUD's `_exit_tree` flushes on quit).
- Other tools that set `UiPrefs.path` to a file of their own (`tools/l10n/overflow_check.gd`, `net/tools/lan_cards_check.gd`) are untouched: a new path reads its own file, and they delete the file before first use. They still write on the worker thread; they are not mine to edit, so no `background = false` there. If one of them ever reads the file straight from disk right after a write, it should call `UiPrefs.flush()` first.
- A write that is still in flight when the process is killed is lost: the same as before (the card shows again), but the window is a few milliseconds rather than none.
- No new words, no data, no grant.

## Apply
`git apply prefs-memory.patch` on main (`2dab433f0`): `ui/core/ui_prefs.gd`, `ui/hud/ui_hud.gd`, `ui/tools/hud_check.gd`, `ui/tools/text_size_check.gd`. Independent of my other parks: it applies cleanly on main and on top of `hints-off-body` (both edit `hud_check.gd`, in different places).
