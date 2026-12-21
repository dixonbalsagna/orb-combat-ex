# fall_flight_check's rows 1 and 4 in Orb's state (Simulation, 2026-12-21; urgent, for main's CI)

**The failure.** CI's "Orb's full state 2 of 2" job is red on 2fd696494 with five rows of `sim/core/tools/fall_flight_check.gd`. The cause is the same as juggle_check's (d5e1a42ab). Since Tools turned the six Pile-On rows on in Orb's state (ff7ef3276), that state's data has the juggle on, and the juggle gives a seat `flight.perSeatJuggle` flight slots: four, so 13 bodies. Rows 1 and 4 assumed the fall flight's `perSeat`: two, so 9 bodies.
- **Row 1** expected 4 slots past the five, in two places: "on: 4 flight slots past the five" and "a setup that says nothing follows the data's switch".
- **Row 4** tests the fall flight's cap on one seat: three bodies felled at once fill the seat's two slots and the third keeps its place. With four slots a seat, all three fly, so its three rows fail.

**The fix (`fall-flight-orb.patch`, one file of mine).**
- **Row 1** counts the slots the setup makes: `perSeatJuggle` a seat when the match has the juggle on, `perSeat` when it doesn't. Its line says "the juggle on" when it is.
- **Row 4** plays with the juggle off (`"juggle": false` in its setup). It tests the fall flight's own cap, and the juggle's four a seat leave the three places nothing to overflow.
- **Every other row** is as it was, so rows 2, 3, 5 and 6 still run with the juggle on in Orb's state. In main's data the juggle is off, so neither change does anything there.

**Gates** (`docs/sim/runs/16bf1e139/fall-flight-orb/gates.txt`). The trees were main at 16bf1e139 (after a37b0e39f's chain) and the same in Orb's state (`tools/orb-state.mjs`, 57 keys), each with and without the patch. Every run used `tools/gate.mjs` and `tools/godot-run.sh`, headless, at below-normal priority, with the two commands CI runs (the plain run and `--negative-control`).

| Run | Main's data | Orb's state |
| :--- | :--- | :--- |
| Before the patch | (running) | **FAIL: CI's five rows exactly** |
| After the patch | PASS (row 1: "4 flight slots past the five (9 slots)") | PASS, 0 failed (row 1: "8 flight slots past the five (13 slots, the juggle on)"; row 4: `[5, 6, -1]`) |
| `--negative-control`, after | PASS | PASS |

**To land:** `git apply docs/sim/pending/fall-flight-orb/fall-flight-orb.patch` on main (it applies on eb972f41a). Nothing else moves: no hash, no data, no other check.
