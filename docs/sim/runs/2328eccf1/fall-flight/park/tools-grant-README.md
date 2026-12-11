# Park: Tools' part of Simulation's fall-flight (2026-12-11)

`tools-fall-flight.patch` **replaces** `docs/sim/pending/fall-flight/grant-tools-fall-flight.patch`. Land it with Simulation's `fall-flight.patch`. Built on 625fe3b6e.

| File | What |
| :--- | :--- |
| `tools/schemas/fight-horde.schema.json` | Simulation's `flight` block, unchanged. Not required: with no block the game makes no flight slot |
| `.github/workflows/ci.yml` | The same two steps, **moved** to the end of `godot-parity-c` |
| `tools/ci-budgets.json` | `godot-parity-c`'s measured times |

**Why that job.** `godot-sim-b` took 18 to 28 minutes on the last four green runs against a budget of 30; these steps would have taken it over. `godot-parity-c` took 7 to 10. The job is not renamed.

## Checked (scratch copy of 625fe3b6e with Simulation's patch and this one)

- Data validator 0 errors, self-test 10547 of 10547.
- Trial switches 17 rows, desktop build self-test 53, check script table (274 in CI, 54 unreviewed), check-workflows, ci-budgets-check.
- `fall_flight_check` through the gate: 0 failed (441 s). Its negative control: 0 failed (130 s). No script errors.
- Encounter's three roof-send-horde patches still apply on top, and so does `docs/tools/pending/horde-roof-required/`.
- Not run: parity, horde_check, CI itself.
