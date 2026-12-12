# Six checks that ran nowhere (UI, 2026-12-12)

**`loose-checks.patch`** (UI's files): `ui/tools/difficulty_check.gd`, `frame_cost_check.gd`, `read_ahead_check.gd`, one line in `docs/ui/frame-cost.md`.
**`grant-ci.patch`** (Tools' files): the CI steps in `.github/workflows/ci.yml`, and `unreviewedMax` 16 to 11 in `tools/check-scripts.json`. Both apply to 473fbc457. With both, `check-scripts-table.mjs --check` passes (316 in CI, 11 unreviewed); if another owner wires a check first, set the ratchet to the number it prints.

## Verdicts

Times are local, below normal priority on a busy PC; a CI runner's will differ.

| Check | Verdict | Time | Why |
|---|---|---|---|
| `difficulty_check` | **CI**, main and Orb's state | 80 to 90 s | The only check that the menu's computer level reaches a started match. One stale row, repaired. |
| `frame_cost_check` | **CI**, main and Orb's state | 50 to 55 s | The HUD's savings must not change the picture, and a sim change by anyone can break that. Repaired. |
| `load_check` | **CI**, main | 16 s | The planet's loading screen never touches the sim. |
| `pseudo_switch_check` | **CI**, main (run twice) | 7 s | The only proof the pseudo-locale build reads its own tables. |
| `read_ahead_check` | **CI**, main | 80 s | The host's read-ahead must change no state (determinism). |
| `tools/l10n/overflow_check` (Accessibility's) | **still needed** | 13 s | The only layout check with longer-language text (`text_size_check` is English). It is a report that always exits 0 (32 layouts now), so as written it is not a CI check: Accessibility gives it a reason, or a ratchet on the count. |

None to retire.

## Red rows: one, stale

`difficulty_check` in Orb's full state: "Easy, Medium and Hard play three different matches". **Stale, not a fault.** The check named no mode, so there it played a Pile-On, and in a Pile-On a computer seat stands still: the three runs were byte-identical over 60 s on four seeds. Named one-on-one, the levels differ from tick 120. A Pile-On with a player in the seat also differs by level (the level sets the pack's pace).

## The repairs

- `difficulty_check`: every setup names its mode; new rows for a Pile-On (Medium is the run with no level; three levels, three runs) and for the host with Pile-On picked.
- `frame_cost_check`: the HUD is now laid out at 1280 by 720, with a row that says so. It was **1344 by 784**, not 64 by 64: it set the HUD's size before adding it, and the full-screen anchors added the headless window to it. Modes named, and a one-player Pile-On pass added with a scripted player, since that is where the HUD does most.
- `read_ahead_check`: its mode named (one-on-one); in Orb's state it had been a Pile-On of two still bodies, and took 167 s against 86 now.

## For others

A computer seat in a Pile-On does nothing (both seats computer: no movement, no kills, no damage taken over 3,600 ticks). Nobody playing sees it, but a headless Pile-On run with computer seats measures a still match.
