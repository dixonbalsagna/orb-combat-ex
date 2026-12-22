# Four waves unless the host picks, and five minutes a wave

Encounter, 21 December, for the EP's next-copy list. Game Design set both numbers (`docs/design/rulings-2026-12-20.md` section 4, `docs/design/pile-on-waves.md`), while the old waves ship.

**What the player sees.** A Pile-On starts at 4 waves instead of 6. The time limit is 5 minutes a wave instead of 3, so a lone player isn't stopped in the last wave. The host can still pick 1 to 12.

## The patches

| Patch | Files | Whose |
| :--- | :--- | :--- |
| `waves-default.patch` | `data/fight/horde.json`: `play.hostWavesDefault` 6 to 4, `play.capPerWave` 180 to 300, and the note | Encounter's file in practice; the numbers are Game Design's |
| `grant-ui-waves-default.patch` | `ui/core/ui_data.gd` (`WAVES_DEFAULT` 6 to 4); `ui/tools/hud_check.gd` (its two waves rows) | **UI's (a grant)** |

**Both are needed for the player to see 4.** The host's page always sends its own count, and that starts at `UiData.WAVES_DEFAULT`. With the data alone, the page still says 6. The new time limit works with the data alone.

## What moves

- With `play.hostWaves` off (main's data) neither number is read. The run stays at 8 waves and 720 s.
- Four waves play rows 1, 3, 6 and 8 of the old list. The last wave is still the last row's mix.
- The limit of a default run goes from 18:00 (6 x 180 s) to 20:00 (4 x 300 s).
- `horde.json` is part of a Pile-On's data hash, so a copy with this and one without refuse to play together, as after any data change.
- The core golden doesn't read `horde.json` (its fight hash is mood, pause, intro and shots), so nothing is regenerated.

## Checked

On ccdbe18cc with both patches (today's `sim/` and `data/` are the same on f1e40be96):

| Check | Where | Result |
| :--- | :--- | :--- |
| `horde_check --only=t42` (the counts, the rows of each, the limit; its control with the switch off) | main's data | 3 rows, 0 failed |
| The same with `--trial` | Orb's state | 4 rows, 0 failed |
| `ui/tools/hud_check.gd`, whole | Orb's state | 9,354 checks, 0 failed |
| CI's data job | main's data | 46 steps, 0 failed |

`hud_check` on main's data is queued and not finished. The page's waves rows switch the row on themselves, so they run in both.

## Not measured

- No whole run was played at 4 waves. QA's two-player read decides whether 4 stays.
- How often the 300 s limit ends a run: Game Design asks QA for it.
