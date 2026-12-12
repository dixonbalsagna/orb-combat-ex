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
