# ci-rows: Rendering's twenty checks that CI never ran

Rendering, 2026-12-22. A grant patch for Tools: `.github/workflows/ci.yml` and `tools/ci-budgets.json` are theirs.

**Apply:** `grant-tools-ci.patch` on main (sha256 cbc5c00a883d).

It adds three jobs, all headless; none needs a graphics card:

| job | state | checks |
| :-- | :-- | :-- |
| `render-checks` | main's data | open, after, flash, flash_reg, stage, back, pane, patch |
| `render-checks-orb` | Orb's full state | the same eight, and shape, depth, drawn (with `--tiles`) |
| `render-checks-orb-b` | Orb's full state | flight, cue, horde_draw, hud_words, ground, ground_link, sky, lane, dev_keys |

Each check goes through `tools/gate.mjs`, so a SCRIPT ERROR line fails it. The deploy job waits for all three.

**Checked:** `check-workflows` and `ci-budgets-check` pass with it. **Times on a runner** (run 51070115497, one run each): 9.6, 10.4 and 20.5 minutes, inside the budget of 30.

**Not in it:** the checks' negative controls.
