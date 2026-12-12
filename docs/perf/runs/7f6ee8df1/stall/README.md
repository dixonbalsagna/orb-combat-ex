# The 1p brawl stall (2026-12-12)

Question (EP brief): where do the single 60 to 130 ms frames of the 1p brawl come from, and if it is a first-played sound, which sounds are not ready before the fight?

## Answer

- **It is the HUD, not audio.** The slow time is in `ui_hud.advance`, in `_update_layers`, in the edge-pointer block, at the call `chips = UiSplit.pointers(layout, _split, _anchors, layout.s, _chip_big)` (`ui/hud/ui_hud.gd`; the function is in `ui/widgets/ui_split.gd`). **Owner: UI.** No fix is proposed here.
- **What it looks like:** a burst, not one frame. Between match ticks 5769 and 5831 (about 96 s in) 21 to 37 frames in a run spend over 8 ms in the HUD and audio part (normal is 0.6 ms); in the pointer call itself, 4 to 31 ms, median 17 ms (22 frames over 4 ms in the last run). A smaller burst shows near tick 9170 in some runs (not split further).
- **A likely mechanism, read from the code and not measured:** `pointers` places each chip with `_dodge`, which steps along the edge looking for a spot clear of both fighters and the touch buttons. Its reach grows with the fighter's drawn height (`h * 2.5`), so when a fighter is drawn very large it can try hundreds of spots each frame, and all of them when none is clear. UI should check this before believing it.
- **Audio:** no sound was rendered at a first play during any match (the bank's render count never grew), every cue played was ready, captions and `audio.play` together were under 0.3 ms in the slow frames, nothing was skipped or queued.

## Method

- main 7f6ee8df1 in Orb's full state (`tools/orb-state.mjs` on a scratch tree: 26 keys of 23 rows, 0 wrong), release export, headless, 1p brawl bot, seed 77, planet 7.
- `tools/pileon-chase/hook-stall.mjs` to `hook-stall4.mjs` (scratch only): the end of the frame split into HUD advance, captions and audio plays, with cue ids and any new sound render; then timers inside `_advance`, `_update_layers` and the pointer block.
- The PC was busy with other sessions. The times here are for locating the cost, not for comparing builds. One run was void (my own hook had cut the scratch HUD file short) and is not used. The programs end with exit 139 after writing their output, on every run of this build.

## Limits

- **Headless cannot test the async audio warm-up.** With no screen, `AudioBank.warm` renders every sound in one block at boot. Whether the warm-up finishes before the fight on a real screen is not answered here (`warm_async_check` covers it).
- **The single 60 to 130 ms frames of the older builds did not reproduce.** On this main the worst frames with timers were 41 to 55 ms, made of this burst. The older ones were also in the HUD and audio part, but I cannot say they were this call.
- Headless, CPU side only; no claim about any particular PC.

## Correction, 2026-12-12: the screen was 64 by 64

The headless display is 64 by 64 unless a size is set, and every run above used it. UI traced the burst (fixed on main, 813f2cfa6): the pointer search grows with a parked, unseen second seat that falls behind the camera, and on a 64 pixel screen a chip is wider than the screen, so no spot is clear and it walks thousands of places. At 1280 by 720 the first spot is clear. **The burst is not something a player at a normal screen size sees.** The numbers above stand as what the 64 by 64 runs did.

- The "likely mechanism" above was half right: the search's reach is the cost, but the tall body is the parked second seat, not a fighter in the picture.
- **The older single 60 to 130 ms frames:** one later run of c404cde05 at each size, 115 s of 1p brawl. At 1280 by 720: no frame over 8 ms in the HUD and audio part (worst 1.9 ms). At 64 by 64: the same burst (37 frames over 8 ms, worst 20 ms), but no single frame over 40 ms in either. So the old single frames did not reproduce even at 64 by 64. They are probably the same walk (same part, same stretch of the match, sizes inside the 10 to 93 ms UI measured for the call), but that is not proven.
- The exit code 139 noted above was caused by the timing hooks, not the game (Tools, 291d88a3e).
