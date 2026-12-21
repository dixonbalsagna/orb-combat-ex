# orb-state-rows: two effects_check rows that failed in Orb's state (check only, no game change)

CI 9d7431f2a, job "VFX effects check, in Orb's state": 2 FAIL. Reproduced on a scratch clone of main c61064d70 with `node tools/orb-state.mjs`; both rows fail there, both pass with this patch, and the plain state also passes (1616 lines, "effects check passed" in both).

1. `horde: a felled body moves to a flight slot`: "with the flight switch on a Pile-On has nine slots (13), the flight slots from 5". Orb's state turns the juggle on, and a seat then has `flight.perSeatJuggle` (4) flight slots, so 13. The row is about nine; the setup now says `"juggle": false` (the setup's own key, `SimHorde` line 105), as the other rows say what they are about.
2. `the full pick: smear, speed lines, bursts, dust`, second step: "the second step draws none of it" failed on `dust0 == 0` (16 puffs). Those puffs come from the sim's own `dust` events (`earth.on_dust` from the hub's `dust` case), which Orb's state now lays in 3600 ticks of a Pile-On (a juggle slam, a building's feet), not from the speed pick (`dash.asks` stays empty, smears, lines and bursts are 0). The row now adds up the puffs the sim's `dust` events may lay (`min(n, 6)` each) and asks `dust0 <= that`; the claim "the pick adds none" still holds (its asks list is empty and nothing it draws is above 0).

No change to anything the game plays. One file: `render/vfx/tools/effects_check.gd` (+6 -3). `git apply --check` clean on c61064d70.
