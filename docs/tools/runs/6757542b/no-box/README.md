# no-box: no message box from a --script run (Tools, 2026-12-21)

Apply `no-box.patch` on main (launcher-tree-kill and the turnstile are in it already).

- `tools/godot-run.sh`: a `--script` that is not a `SceneTree` or `MainLoop` is refused before the engine starts (the engine would put up a box, even headless).
- `tools/godot-run-guard-selftest.mjs`: the real-engine row that did it now runs a `SceneTree` that never quits; stand-in rows test the refusal.
- `docs/tools/godot-launcher.md`: the other engine boxes.

Checked: guard self-test 48 ok (stand-ins only, no engine), all 626 scripts the repo names with `--script` still accepted, data job 46/46. The real-engine rows have **not** run since (the PC is held).
