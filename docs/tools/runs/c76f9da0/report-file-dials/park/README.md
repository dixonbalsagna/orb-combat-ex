# F9 gives a file with the dials moved, and the file carries a Settings line

Tools, 2026-12-15. EP's two follow-ups from QA's smoke of Orb's copy:

1. **After F5 moves off its start step, F9 wrote no file.** I had switched the recorder off for that match (`armed = false`), so the player got "report failed" and nothing else.
2. **The F9 file had no Settings line,** so it could not say where the dials (or any setting) were. Only Copy report and the match record carried it.

## What it does

- **F9 (and Save this match, and the panel's Save report) now writes its file with a dial moved.** The replay stays in the file but the file says `"replayExact": false`: it would not play back on the data. Nothing is dropped; a new match is exact again.
- **Every report file now has a `"settings"` field:** the same Settings line the copied report prints (`UiFeedback.settings_line`), so a dial off its start step shows there (`dial_arrival=1`). A field is written only when the line is not empty.
- **Nothing changes without the dev keys:** `exact` stays true and the line is the player's own settings, as the match record already carries it.

## Files

| Patch | sha1 (12) | Files | Owner |
| :-- | :-- | :-- | :-- |
| `grant-rendering.patch` | `51437e220570` | `render/core/match_recorder.gd` (two vars, two lines in `save`, one in `arm`), `render/core/main.gd` (one line in `_record_report`), `render/core/dev_dials.gd` (flags, no longer disarms), `render/tools/dev_keys_check.gd`, `render/tools/match_recorder_check.gd` | **Rendering** grant |

Cut on `c76f9da05`, applies clean (`git -c core.autocrlf=false apply`). **UI's `ui_feedback.gd` needs no change**, so no grant to UI. `docs/tools/dev-dials.md` (mine, **not yet committed on main**: it was never added) is edited in place for the new behaviour; it wants committing with this.

## Checks (scratch clone at `c76f9da05`)

- `dev_keys_check`: **70 rows, 0 failed** (one changed: replay flagged, not dropped; two new: a new match is exact again; **F9 with the arrival moved writes a file whose Settings line says `dial_arrival=1` and `replayExact` false**).
- `match_recorder_check`: **27 checks, 0 failed** (two new: a plain file has neither field; a file made inexact keeps its replay, with the settings and `replayExact` false).
- determinism lint ok; no sim file touched, so the golden stands; 0 CRLF.
- Not run: `hud_check` (UI's; I changed no HUD file, and `report_now` is untouched: it already shows "saved" when the host returns a file name).

## Risks

- A tool that reads these files and does not know `replayExact` would try to play the replay and get a different final hash. Only a copy with the dev dials moved writes it. The field is there so a reader can skip it.
- `settings` is the player's option line (the same words as Copy report). It lives in the player's own reports folder like the rest of the file; nothing leaves the PC.
