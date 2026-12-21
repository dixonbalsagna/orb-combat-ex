# loading-no-back-build: no Back while the match builds

Parked by UI, 2026-12-21, after QA's smoke of Orb's copy 790c2477 (docs/qa/runs/790c2477/smoke/). Frozen until the EP confirms.

## The fault

Press B (or Esc, or click) just after Start while the planet builds: the loading screen's Back runs `_on_loading_back` (render/core/main.gd). That drops a planet load, which is right while the planet is being made (Game Design's ruling of 2026-10-26: the screen has a Back). But once the planet is made, the screen stays up with a full bar while the match's own stepped build runs (`_step_build`), and there is nothing to drop: Back still opens the list of modes (`show_start_menu(false)`, so no "Back to the match" row), the build finishes behind it and the menu stays up over a held match.

## The fix (UI only)

- `ui/hud/ui_hud.gd` `_loading_input`: Back counts only while the bar is under full (`_load_state.progress < 1.0`). A full bar is the host's match build (`show_loading(phase, 1.0)`); the press is swallowed like every other press on the screen.
- `ui/widgets/ui_loading.gd`: `plan` gains `back_on` (false at a full bar); `hit_back` is false then; `sig` carries it; `draw` leaves the button out (nothing else moves: the line and the bar stay where they were), so no visible button goes unanswered.
- `ui/tools/hud_check.gd`: one new block after the Back rows: Start pressed from the setup page, then a full bar: Esc, a pad's B and a click on the old button's place send nothing and open nothing (Start's own close, `hide_photo_notice`, not `_menu_start`: that one files the choices and marks the first match played, which later rules read); no button (not drawn, not hit); just under full it is there; making the planet (0.99) still goes back on Esc.

No words change (no pseudo-localisation, no Legal row). Nothing in render/core/main.gd changes, no Rendering grant needed. A host that wants Back during the build later passes progress under 1.0 or asks UI for a flag.

## Gates run (scratch tree from HEAD cae0a7229)

- hud_check, plain state: 9,337 checks, 0 failed (HEAD's 9,334 plus the three new rows). Orb's state (tools/orb-state.mjs, 57 keys read back): 9,337 checks, 0 failed.
- frame_cost_check: 14 checks, 0 failed. The loading rules alone: 1,087 checks, 0 failed. `pseudo.mjs --check`: current (no words changed).

## Apply

`git -c core.autocrlf=false apply docs/ui/pending/loading-no-back-build/loading-no-back-build.patch` (3 files, LF).
