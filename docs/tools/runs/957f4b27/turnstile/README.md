# turnstile: at most 10 Godot jobs at once on this PC (Tools, 2026-12-21)

`turnstile.patch` (sha1 14549c77). **Apply after `launcher-tree-kill`** (both edit `tools/godot-run.sh`). It takes effect for every session the moment it is in the working tree. How to use it: `docs/tools/turnstile.md` (in the patch).

- `tools/godot-run.sh`: `--class gate|normal|short` (or `ORB_RUN_CLASS`), `--status`, and a place taken before a Godot run starts. The time limit's clock starts after the wait.
- `tools/machine/turnstile.mjs`, `turnstile.json` (limit 10), `turnstile-selftest.mjs`.
- CI is untouched: nothing queues there, and `ci.yml` is not changed.

## Checked (Windows)

- `turnstile-selftest` 21 ok: the order, the share, a dead and a killed job's place, the waiting not counted against the limit, `--status`, runs started from Node.
- With the real engine at a limit of 1: the second run printed its place, ran after the first, and `--status` showed both.
- Launcher guard self-test 36 ok; data job 46/46.
- Not run on Linux.

## Say to every session when it lands

Gates add `--class gate` (or `ORB_RUN_CLASS=gate`); short checks add `--class short`. A `timeout` wrapped around the launcher now counts the waiting: use `--time-limit`.
