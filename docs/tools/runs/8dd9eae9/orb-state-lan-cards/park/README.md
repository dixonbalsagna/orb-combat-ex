# LAN cards check joins Orb's full state (orb-state-e)

Tools, 2026-12-15. EP's ask: Netcode's `lan_cards_check` now passes in Orb's state; run it in CI there too.

## What it does

Two steps in `orb-state-e`, after the input tests: the check, and its negative control (the same two commands the `net` job runs on main's data; each through `tools/gate.mjs`, so a SCRIPT ERROR under exit 0 fails it). The job's name and its note in `tools/ci-budgets.json` say so.

| Patch | sha1 (12) | Files | Owner |
| :-- | :-- | :-- | :-- |
| `orb-state-lan-cards.patch` | `2613063084d8` | `.github/workflows/ci.yml` (two steps, the name and the time note), `tools/ci-budgets.json` (the job's note) | **Tools** (CI lines) |

Cut on `8dd9eae94`.

## Why orb-state-e, and the time

It was about 8 of its 20-minute budget (the 51 input tests about 4, set-up about 4). The check took **64 s** and its negative control **25 s** on my PC, in Orb's full state (Netcode measured 66 s): about 3 minutes added with the slower runner, **about 11 of 20**, limit 30. Room left.

## Checks (scratch clone at `8dd9eae94`, put in Orb's full state by `orb-state.mjs`: 28 keys of 25 rows, 0 wrong, read back)

- `lan_cards_check`: **0 checks failed**, exit 0, 0 SCRIPT ERROR lines (64 s).
- `lan_cards_check --negative-control`: **PASS** (with the states held back, the host's code, the list and the failure card were missed; with the host's link opened on its first tick only, the held host was missed), exit 0, 0 SCRIPT ERROR lines (25 s). The FAIL rows it prints are the control working.
- `check-workflows`, `check-workflow-paths`, `check-workflow-shell` (536 scripts parse), `ci-budgets-check` ok; 0 CRLF.

## Risks

- The first CI run measures the job; if it comes in near 20 minutes I will split it.
