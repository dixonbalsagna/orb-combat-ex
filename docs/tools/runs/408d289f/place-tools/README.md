# place-tools: three tools outside the launcher take a turnstile place (Tools, 2026-12-21)

Apply `place-tools.patch` on main. `holdPlace()` in `tools/machine/turnstile.mjs`: one place a process, before its first engine run, held until it ends; not on CI, not with `ORB_TURNSTILE=0`, not under a parent that holds a place (so a child never queues behind its own parent). Used by `clips/trial-web`, `preview` (so `bisect`, `stack`, `blackbox-verify`) and `smoke/mode-smoke`. A self-test's stand-in engine takes none.

Checked with stand-ins, no Godot: one ticket for two engine runs, none for a stand-in or under a parent; turnstile 28, preview 186, stack, mode-smoke 11, trial-clips, data job 46/46.
