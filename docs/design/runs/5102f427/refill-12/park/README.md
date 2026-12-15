# refill-12: a felled place refills after 12 ticks, not 30

Game Design, 2026-12-15. Ruling: `docs/design/rulings-2026-12-14.md` section 5. Evidence: Encounter's two-seat read, `docs/director/runs/e86c642b/pile-two-seats/runs.md`.

- **`refill-12.patch`** changes `data/fight/horde.json` only. `respawn.ticks` goes from 30 to 12, and the `_respawn` note says why. `spawnBh` 40 and `speedMul` 2.0 are unchanged, and so is the eased end (`play.entryEaseTicks`, Orb's state).
- **No shape change,** so no schema grant is needed. It passes `git -c core.autocrlf=false apply --check` from the repo root against main.
- **Expected, with two players at Medium in Orb's state** (Encounter's table): 13.5 and 12.5 pack blows a minute per player, 17% health lost, and an own body within 8 bh for 68% of a wave.
- **Read before the copy (Encounter's):** one seat, the mixed pad, a few seeds. Body lost inside 20 to 45%, the run 6 to 9 minutes, and a fall to the replacement entering the picture near 30 ticks.
- **Gate:** `horde_check` in full. T22's seeded control takes seeds until it finds its case. At 12 that case is more common than at 30, so it should find it sooner.
