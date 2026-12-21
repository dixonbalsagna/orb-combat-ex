# Stepped world, round 2

Round 1 (docs/world/stepped-world.md) cut the match world into stages the host can run a slice at a time. Its longest single piece at Big was 742 ms (a lake) and 37 pieces ran over 50 ms. Round 2 cuts those pieces too, so the loading bar keeps moving on the biggest planets.

## What changed

All four items are the same code run in smaller steps. Each whole call (`lakeOf`, `_digLake`, `_footprint`, `_spillFlood`, `layFree`, `lotRecords`) is now its job run to the end, so the stepped and whole results are the same statements in the same order.

1. **Lake flood and dig.** `WorldWaterRec.LakeJob`, `DigJob`, `FootJob` and `FloodJob` run the spill flood, stack flood, footprint, dig and far claim in chunks. The sorted lists keep their tie order. A binary heap with an explicit order key was built and gave the same lakes in 10 setups, but no speed-up (the cost is node reads, not the list), so it was dropped.
2. **First ring's lots.** `WorldField.LotJob` does one lot a step, then the blends. GenJob stages 11 and 12 (far lots, install).
3. **City chords.** Not split. The worst piece left is one chord, about 113 ms (geometry 84 ms, loop 64 ms). A `LayJob` would be the next cut if 115 ms is too much.
4. **Cold far places.** `WorldPlan.LayFreeJob`: a geometry step, then 16 buildings a step, then the claims.

The loading bar is now stage-weighted (`GenJob.progress()`: weights per stage, never goes back, under 1 until the start) instead of counting steps. The Simulation grant's `progress()` already maps it into the bar.

## Proof

- `dig_probe` (ten setups: all three generations, small to Big, planets with 15 and 17 lakes): ground, town and state digests, lake count, lake nodes and record sizes are identical to round 1, in plain data and in Orb's state.
- `world_step_check`: 0 failed (whole against stepped with another match ticking between steps), new setup with four dug lakes, new bar row, negative control still differs.
- parity golden, `load_split`, and 28 World checks: 0 failed (plain). Six in Orb's state (epoch, lake_pool, lake_dig, pack_land, places_cache, world_step): 0 failed.
- Big: about 2,100 pieces, longest world piece 115 ms, 4 over 50 ms. Huge not re-measured. The PC was busy (10 to 14 other Godot processes), so times are upper bounds, plus or minus 25 percent.

## Apply

On top of round 1 (stepped-world.patch, then the Simulation grant). Re-run `world_step_check` and parity after Simulation's walls and projectiles land.
